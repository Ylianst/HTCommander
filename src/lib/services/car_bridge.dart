/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../aprs/aprs_events.dart';
import '../aprs/aprs_packet.dart';
import '../gps/gps_data.dart';
import '../utils/map_tile_source.dart';
import '../allstar/allstar_client.dart' show allStarDeviceId;
import '../echolink/echolink_client.dart' show echoLinkDeviceId;
import '../models/radio_models.dart';
import '../radio/radio_transport.dart';
import '../winlink/winlink_mail.dart';
import 'bluetooth_service.dart';
import 'car_aprs_state.dart';
import 'data_broker.dart';
import 'data_broker_client.dart';

/// Bridges the app's radio state to the native in-car UI (Android Auto on
/// Android, CarPlay on iOS).
///
/// The car surface is drawn natively (a Kotlin `CarAppService` on Android, a
/// Swift `CPTemplateApplicationSceneDelegate` on iOS) and cannot see the Dart
/// isolate directly, so this class mirrors a small, car-safe slice of state
/// over a platform [MethodChannel]:
///   - the preferred radio's current region, VFO A / VFO B channels, scan and
///     dual-watch state, plus the region and channel lists used by the pickers,
///   - a merged list of recent messages addressed to our station (APRS and
///     other on-air chat via the comms history, plus Winlink Inbox mail).
///
/// State flows Dart -> native via `updateState`. The car requests changes back
/// via `setChannel` (VFO A/B), `setRegion`, `setScan` and `setDualWatch`. The
/// state contract and control events are identical on both platforms; only the
/// channel name differs. A no-op on non-mobile platforms.
class CarBridge {
  /// Method channel name for the native car UI, selected per platform. The
  /// state payload and control events are identical on both.
  static String get _channelName => (!kIsWeb && Platform.isIOS)
      ? 'com.htcommander/carplay'
      : 'com.htcommander/android_auto';

  static final MethodChannel _channel = MethodChannel(_channelName);

  /// Broker device id the decoded-text history is published under (device 1,
  /// see [CommsHandler]).
  static const int _commsDeviceId = 1;

  /// Maximum number of messages mirrored to the car screen.
  static const int _maxMessages = 25;

  final DataBrokerClient _broker = DataBrokerClient();
  final BluetoothService _bluetoothService = BluetoothService();

  bool _active = false;
  int _preferredRadioId = -1;
  bool _scanningRadios = false;
  String _connectingRadioId = '';
  String _radioConnectionErrorId = '';
  List<DiscoveredDevice> _availableRadios = const [];

  /// Whether the EchoLink / AllStarLink pseudo-radios are currently online, so
  /// the car radio switcher can offer them alongside the physical radios. These
  /// are not part of device 1's `ConnectedRadios` aggregate.
  bool _echoLinkOnline = false;
  bool _allStarOnline = false;

  /// Whether a car (Android Auto) session is currently projecting. Incoming
  /// messages are only read aloud while this is true.
  bool _carConnected = false;
  final _aprs = CarAprsState();
  Timer? _mapUpdate;
  Timer? _mapExpiry;

  /// Last region index pushed to the car, used to suppress the continuous
  /// (RSSI-carrying) `HtStatus` updates that don't change the region.
  int _lastPushedRegion = -1000;

  /// Last power-on state pushed to the car, so a change in the radio's power
  /// state also refreshes the (otherwise region-gated) `HtStatus` updates.
  bool? _lastPushedPowerOn;

  /// Lazily created text-to-speech engine used to read incoming messages aloud
  /// through the car speaker. Null until the first message is spoken.
  FlutterTts? _tts;

  /// On-air chat messages addressed to us, derived from the comms history.
  List<Map<String, Object?>> _textMessages = const [];

  /// Winlink Inbox mail addressed to us.
  List<Map<String, Object?>> _mailMessages = const [];

  /// Initializes the bridge. Safe to call on every platform; only wires up the
  /// native channel and broker subscriptions on the platforms that have an
  /// in-car UI (Android Auto on Android, CarPlay on iOS).
  void init() {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;
    _active = true;

    _channel.setMethodCallHandler(_onNativeCall);
    if (Platform.isAndroid) {
      _broker.subscribeMultiple(
        deviceId: 1,
        names: [
          'AprsFrame',
          'AprsPacketList',
          'AprsIsPacketList',
          'AprsPacketsCleared',
          'AprsStoreReady',
          'AprsIsStoreReady',
        ],
        callback: _onCarAprs,
      );
      _broker.subscribeMultiple(
        deviceId: DataBroker.allDevices,
        names: ['Position', 'GpsData'],
        callback: (_, _, _) => _scheduleMapState(),
      );
      _broker.subscribeMultiple(
        deviceId: 0,
        names: [
          customMapEnabledKey,
          customMapUrlKey,
          customMapAttributionKey,
          'AprsShowAprsIs',
        ],
        callback: (_, _, _) => _scheduleMapState(),
      );
    }

    _preferredRadioId =
        DataBroker.getValue<int>(1, 'SelectedRadioDeviceId', -1) ?? -1;

    _broker.subscribe(
      deviceId: 1,
      name: 'SelectedRadioDeviceId',
      callback: _onPreferredRadioChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Channels',
      callback: _onRadioStateChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Settings',
      callback: _onRadioStateChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Info',
      callback: _onRadioStateChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'RegionNames',
      callback: _onRadioStateChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'HtStatus',
      callback: _onHtStatusChanged,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'ConnectedRadios',
      callback: _onRadioStateChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'FriendlyName',
      callback: _onRadioStateChanged,
    );

    // Track EchoLink / AllStarLink online state so the car radio switcher lists
    // them (as connected radios) only while they are online.
    _broker.subscribe(
      deviceId: echoLinkDeviceId,
      name: 'State',
      callback: _onEchoLinkStateChanged,
    );
    _broker.subscribe(
      deviceId: allStarDeviceId,
      name: 'State',
      callback: _onAllStarStateChanged,
    );

    // On-air chat messages (APRS + other) directed to us, from the unified
    // comms history. The full snapshot is re-dispatched after every new entry.
    _broker.subscribe(
      deviceId: _commsDeviceId,
      name: 'DecodedTextHistory',
      callback: _onDecodedTextHistory,
    );
    // Real-time single entry, used only to read a new message aloud.
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'TextReady',
      callback: _onTextReady,
    );

    // Winlink Inbox mail addressed to us.
    _broker.subscribe(
      deviceId: 0,
      name: 'MailsChanged',
      callback: _onMailsChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'MailStoreReady',
      callback: _onMailsChanged,
    );
    _broker.subscribe(deviceId: 0, name: 'MailList', callback: _onMailList);

    // The broker does not replay stored values to new subscribers, so seed the
    // message list from what is already stored, then ask for the mail list.
    final history = _broker.getValueDynamic(
      _commsDeviceId,
      'DecodedTextHistory',
    );
    if (history is List) _rebuildTextMessages(history);
    _requestMailList();

    _echoLinkOnline = _isVirtualRadioOnline(
      _broker.getValue<String>(echoLinkDeviceId, 'State'),
    );
    _allStarOnline = _isVirtualRadioOnline(
      _broker.getValue<String>(allStarDeviceId, 'State'),
    );

    _pushState();
  }

  void dispose() {
    if (!_active) return;
    _broker.dispose();
    _channel.setMethodCallHandler(null);
    _tts?.stop();
    _mapUpdate?.cancel();
    _mapExpiry?.cancel();
    _active = false;
  }

  Future<Object?> _onNativeCall(MethodCall call) async {
    switch (call.method) {
      case 'getState':
        return _buildState();
      case 'carConnected':
        _carConnected = call.arguments as bool? ?? false;
        if (Platform.isAndroid) {
          _mapExpiry?.cancel();
          if (_carConnected) {
            _requestCarAprs();
            _scheduleMapState();
            _mapExpiry = Timer.periodic(
              const Duration(seconds: 30),
              (_) => _scheduleMapState(),
            );
          } else {
            _mapUpdate?.cancel();
            _mapUpdate = null;
          }
        }
        if (_carConnected && _preferredRadioId <= 0) {
          await _refreshAvailableRadios();
        } else if (!_carConnected) {
          _tts?.stop();
        }
        return null;
      case 'refreshRadios':
        await _refreshAvailableRadios();
        return null;
      case 'connectRadio':
        final args = call.arguments;
        if (args is Map) {
          final radioId = args['id'] as String? ?? '';
          await _connectRadio(radioId);
        }
        return null;
      case 'selectRadio':
        final id = (call.arguments as num?)?.toInt();
        if (id != null && id != _preferredRadioId) {
          _broker.dispatch(deviceId: 1, name: 'SetPreferredRadio', data: id);
        }
        return null;
      case 'setRadioPower':
        final on = call.arguments as bool?;
        if (on != null && _preferredRadioId > 0) {
          _broker.dispatch(
            deviceId: _preferredRadioId,
            name: 'SetRadioPower',
            data: on,
            store: false,
          );
        }
        return null;
      case 'disconnectRadio':
        if (_preferredRadioId > 0) {
          await _bluetoothService.disconnectRadio(_preferredRadioId);
        }
        return null;
      case 'setChannel':
        final args = call.arguments;
        if (args is Map && _preferredRadioId > 0) {
          final channelId = (args['channelId'] as num?)?.toInt();
          final vfo = args['vfo'] as String? ?? 'A';
          if (channelId != null) {
            _broker.dispatch(
              deviceId: _preferredRadioId,
              name: vfo == 'B' ? 'ChannelChangeVfoB' : 'ChannelChangeVfoA',
              data: channelId,
              store: false,
            );
          }
        }
        return null;
      case 'setRegion':
        final index = (call.arguments as num?)?.toInt();
        if (index != null && _preferredRadioId > 0) {
          _broker.dispatch(
            deviceId: _preferredRadioId,
            name: 'Region',
            data: index,
            store: false,
          );
        }
        return null;
      case 'setScan':
        final scanOn = call.arguments as bool?;
        if (scanOn != null && _preferredRadioId > 0) {
          _broker.dispatch(
            deviceId: _preferredRadioId,
            name: 'Scan',
            data: scanOn,
            store: false,
          );
        }
        return null;
      case 'setDualWatch':
        final dualOn = call.arguments as bool?;
        if (dualOn != null && _preferredRadioId > 0) {
          _broker.dispatch(
            deviceId: _preferredRadioId,
            name: 'DualWatch',
            data: dualOn,
            store: false,
          );
        }
        return null;
      default:
        throw MissingPluginException('Unknown method ${call.method}');
    }
  }

  void _onPreferredRadioChanged(int deviceId, String name, Object? data) {
    final wasConnected = _preferredRadioId > 0;
    if (data is int) _preferredRadioId = data;
    _lastPushedRegion = -1000;
    _lastPushedPowerOn = null;
    _pushState();
    _scheduleMapState();
    if (wasConnected && _preferredRadioId <= 0 && _carConnected) {
      unawaited(_refreshAvailableRadios());
    }
  }

  void _onRadioStateChanged(int deviceId, String name, Object? data) {
    _pushState();
  }

  void _requestCarAprs() {
    for (final name in ['RequestAprsPackets', 'RequestAprsIsPackets']) {
      _broker.dispatch(deviceId: 1, name: name, data: null, store: false);
    }
  }

  void _onCarAprs(int deviceId, String name, Object? data) {
    if (name == 'AprsPacketsCleared') {
      _aprs.clear();
    } else if (!_carConnected) {
      return;
    } else if (name.endsWith('StoreReady')) {
      _requestCarAprs();
      return;
    } else if (data is AprsFrameEventArgs) {
      _aprs.add(data.aprsPacket);
    } else if (data is List) {
      for (final packet in data.whereType<AprsPacket>()) {
        _aprs.add(packet);
      }
    }
    _scheduleMapState();
  }

  void _scheduleMapState() {
    if (!_active || !_carConnected || !Platform.isAndroid) return;
    _mapUpdate ??= Timer(const Duration(milliseconds: 250), () {
      _mapUpdate = null;
      unawaited(_pushMapState());
    });
  }

  Future<void> _pushMapState() async {
    MapTileSource? source;
    String? error;
    final custom =
        (DataBroker.getValue<int>(0, customMapEnabledKey, 0) ?? 0) == 1;
    final url = DataBroker.getValue<String>(0, customMapUrlKey, '') ?? '';
    if (!custom) {
      source = const MapTileSource.openStreetMap();
    } else if (MapTileSource.isValidUrl(url, requireHttps: true)) {
      source = MapTileSource.custom(
        url,
        attribution:
            DataBroker.getValue<String>(0, customMapAttributionKey, '') ?? '',
      );
    } else {
      error =
          'Car map requires a valid HTTPS XYZ source. Check Settings > Map.';
      debugPrint('CarBridge: $error');
    }
    final positionData = _broker.getValueDynamic(_preferredRadioId, 'Position');
    final position = positionData is RadioPosition
        ? positionData
        : positionData is Map
        ? RadioPosition.fromJson(Map<String, dynamic>.from(positionData))
        : null;
    final gpsData = _broker.getValueDynamic(1, 'GpsData');
    final gps = gpsData is GpsData
        ? gpsData
        : gpsData is Map
        ? GpsData.fromJson(Map<String, dynamic>.from(gpsData))
        : null;
    List<double>? ownPosition;
    if (position != null &&
        (position.locked ||
            position.latitude != 0 ||
            position.longitude != 0) &&
        CarAprsState.validPosition(position.latitude, position.longitude)) {
      ownPosition = [position.latitude, position.longitude];
    } else if (gps != null &&
        gps.isFixed &&
        CarAprsState.validPosition(gps.latitude, gps.longitude)) {
      ownPosition = [gps.latitude, gps.longitude];
    }
    try {
      await _channel.invokeMethod('updateMapState', {
        'stations': _aprs.snapshot(
          now: DateTime.now(),
          showInternet:
              (DataBroker.getValue<int>(0, 'AprsShowAprsIs', 1) ?? 1) == 1,
        ),
        'ownPosition': ownPosition,
        'tileUrl': source?.urlTemplate,
        'attribution': source?.attributionText ?? '',
        'error': error,
      });
    } on PlatformException catch (error) {
      debugPrint('CarBridge: map update failed: $error');
    }
  }

  /// True when an EchoLink / AllStarLink device `State` reports it is online
  /// (connected as a radio: logged in, connecting, or in a QSO).
  bool _isVirtualRadioOnline(String? state) =>
      state == 'Online' || state == 'Connecting' || state == 'Connected';

  void _onEchoLinkStateChanged(int deviceId, String name, Object? data) {
    final online = _isVirtualRadioOnline(data is String ? data : null);
    if (online == _echoLinkOnline) return;
    _echoLinkOnline = online;
    _pushState();
  }

  void _onAllStarStateChanged(int deviceId, String name, Object? data) {
    final online = _isVirtualRadioOnline(data is String ? data : null);
    if (online == _allStarOnline) return;
    _allStarOnline = online;
    _pushState();
  }

  /// Whether the preferred radio is a software pseudo-radio (EchoLink or
  /// AllStarLink) rather than a physical Bluetooth radio. Those don't support
  /// the radio-only Scan and Dual-Watch features.
  bool get _isVirtualRadio =>
      _preferredRadioId == echoLinkDeviceId ||
      _preferredRadioId == allStarDeviceId;

  /// The radios the car switcher can switch between: device 1's connected
  /// radios plus EchoLink / AllStarLink while they are online (de-duplicated).
  List<Map<String, Object?>> _connectedRadiosList() {
    final radios = _broker.getJsonListValue<ConnectedRadioInfo>(
      1,
      'ConnectedRadios',
      (json) => ConnectedRadioInfo.fromJson(json),
    );
    final seen = <int>{};
    final out = <Map<String, Object?>>[];
    for (final r in radios ?? const <ConnectedRadioInfo>[]) {
      if (seen.add(r.deviceId)) {
        out.add({'id': r.deviceId, 'name': r.friendlyName});
      }
    }
    if (_echoLinkOnline && seen.add(echoLinkDeviceId)) {
      out.add({'id': echoLinkDeviceId, 'name': 'EchoLink'});
    }
    if (_allStarOnline && seen.add(allStarDeviceId)) {
      out.add({'id': allStarDeviceId, 'name': 'AllStarLink'});
    }
    return out;
  }

  Future<void> _refreshAvailableRadios() async {
    if (_scanningRadios || _connectingRadioId.isNotEmpty) return;
    _scanningRadios = true;
    _radioConnectionErrorId = '';
    _pushState();
    try {
      final bluetoothAvailable = await BluetoothService.checkBluetooth();
      if (!bluetoothAvailable) {
        _availableRadios = const [];
        return;
      }
      final radios = await _bluetoothService.findCompatibleDevices(
        timeout: const Duration(seconds: 5),
      );
      _availableRadios = radios
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    } catch (error) {
      debugPrint('CarBridge: radio scan failed: $error');
      _availableRadios = const [];
    } finally {
      _scanningRadios = false;
      _pushState();
    }
  }

  Future<void> _connectRadio(String radioId) async {
    if (radioId.isEmpty || _connectingRadioId.isNotEmpty) return;
    DiscoveredDevice? selected;
    for (final radio in _availableRadios) {
      if (radio.id.toUpperCase() == radioId.toUpperCase()) {
        selected = radio;
        break;
      }
    }
    if (selected == null) return;

    _connectingRadioId = selected.id;
    _radioConnectionErrorId = '';
    _pushState();
    try {
      final deviceId = await _bluetoothService.connectToRadio(
        selected.id,
        _friendlyName(selected),
      );
      if (deviceId == null) {
        _radioConnectionErrorId = selected.id;
        return;
      }
      _preferredRadioId = deviceId;
      _broker.dispatch(
        deviceId: 1,
        name: 'SelectedRadioDeviceId',
        data: deviceId,
      );
    } catch (error) {
      debugPrint('CarBridge: radio connection failed: $error');
      _radioConnectionErrorId = selected.id;
    } finally {
      _connectingRadioId = '';
      _pushState();
    }
  }

  String _friendlyName(DiscoveredDevice radio) {
    final customNames = DataBroker.getValue<Map<String, dynamic>>(
      0,
      'DeviceFriendlyName',
    );
    if (customNames == null) return radio.name;
    final upperId = radio.id.toUpperCase();
    final compactId = upperId.replaceAll(':', '').replaceAll('-', '');
    return customNames[compactId] as String? ??
        customNames[upperId] as String? ??
        radio.name;
  }

  /// `HtStatus` updates arrive continuously (RSSI etc.). Only push when the
  /// current region actually changes so the car screen doesn't churn.
  void _onHtStatusChanged(int deviceId, String name, Object? data) {
    if (_preferredRadioId > 0 && deviceId != _preferredRadioId) return;
    final region = _currRegion();
    final powerOn = _isPoweredOn();
    if (region == _lastPushedRegion && powerOn == _lastPushedPowerOn) return;
    _lastPushedRegion = region;
    _lastPushedPowerOn = powerOn;
    _pushState();
  }

  // ---------------------------------------------------------------------------
  // Messages (on-air chat + Winlink mail) addressed to us
  // ---------------------------------------------------------------------------

  void _onDecodedTextHistory(int deviceId, String name, Object? data) {
    if (data is! List) return;
    _rebuildTextMessages(data);
    _pushState();
  }

  /// Rebuilds [_textMessages] from a full decoded-text history snapshot, keeping
  /// only received text messages directed to our station.
  void _rebuildTextMessages(List<dynamic> history) {
    final out = <Map<String, Object?>>[];
    for (final item in history) {
      if (item is! Map) continue;
      final isReceived = item['isReceived'] as bool? ?? true;
      if (!isReceived) continue;
      final text = (item['text'] as String?)?.trim() ?? '';
      if (text.isEmpty) continue;
      if (!_isDirectedToUs(item['destination'] as String?)) continue;
      final encoding = item['encoding'] as String? ?? '';
      final time = item['time'];
      out.add({
        'kind': encoding == 'APRS' ? 'APRS' : 'Comm',
        'from': (item['source'] as String?)?.trim() ?? '',
        'text': text,
        'time': time is int ? time : DateTime.now().millisecondsSinceEpoch,
      });
    }
    _textMessages = out;
  }

  /// Reads a newly arrived directed message aloud (car only). The list itself
  /// is built from [_onDecodedTextHistory]; this only handles the announcement.
  void _onTextReady(int deviceId, String name, Object? data) {
    if (data is! Map) return;
    final completed = data['completed'];
    if (completed is bool && !completed) return;
    final isReceived = data['isReceived'] as bool? ?? true;
    if (!isReceived) return;
    final text = (data['text'] as String?)?.trim() ?? '';
    if (text.isEmpty) return;
    if (!_isDirectedToUs(data['destination'] as String?)) return;
    if (_carConnected) {
      _speakMessage((data['source'] as String?)?.trim() ?? '', text);
    }
  }

  void _onMailsChanged(int deviceId, String name, Object? data) {
    _requestMailList();
  }

  void _requestMailList() {
    if (!_active) return;
    _broker.dispatch(deviceId: 0, name: 'MailGetAll', data: null, store: false);
  }

  void _onMailList(int deviceId, String name, Object? data) {
    if (data is! List) return;
    final out = <Map<String, Object?>>[];
    for (final item in data) {
      if (item is! WinLinkMail) continue;
      if (item.mailbox != 'Inbox') continue;
      final subject = item.subject?.trim() ?? '';
      out.add({
        'kind': 'Mail',
        'from': item.from?.trim() ?? '',
        'text': subject.isNotEmpty ? subject : '(no subject)',
        'time': item.dateTime.millisecondsSinceEpoch,
      });
    }
    _mailMessages = out;
    _pushState();
  }

  /// Returns true when [destination] is addressed to our station. Mirrors the
  /// "for us" filter used by [CommsHandler] for incoming-message notifications.
  bool _isDirectedToUs(String? destination) {
    final dest = destination?.trim() ?? '';
    if (dest.isEmpty) return false;
    final callsign = _broker.getValue<String>(0, 'CallSign', '') ?? '';
    if (callsign.isEmpty) return false;
    final stationId = _broker.getValue<int>(0, 'StationId', 0) ?? 0;
    final full = stationId == 0 ? callsign : '$callsign-$stationId';
    final destLower = dest.toLowerCase();
    final destBase = destLower.split('-').first;
    final callBase = callsign.toLowerCase().split('-').first;
    return destLower == full.toLowerCase() ||
        destLower == callsign.toLowerCase() ||
        destBase == callBase;
  }

  /// Reads an incoming message aloud through the car speaker. Announces the
  /// sender (when known) followed by the message text; queues rather than
  /// interrupts so back-to-back messages are all read.
  Future<void> _speakMessage(String from, String text) async {
    if (text.isEmpty) return;
    final spoken = from.isNotEmpty
        ? 'Message from $from. $text'
        : 'Message. $text';
    try {
      final tts = await _ensureTts();
      await tts.speak(spoken);
    } catch (e) {
      debugPrint('CarBridge: TTS speak failed: $e');
    }
  }

  Future<FlutterTts> _ensureTts() async {
    final existing = _tts;
    if (existing != null) return existing;
    final tts = FlutterTts();
    await tts.setQueueMode(1); // 1 = QUEUE_ADD: don't drop earlier messages.
    _tts = tts;
    return tts;
  }

  // ---------------------------------------------------------------------------
  // Preferred-radio state reads
  // ---------------------------------------------------------------------------

  List<RadioChannelInfo> _channelsForPreferred() {
    if (_preferredRadioId <= 0) return const [];
    return _broker.getJsonListValue<RadioChannelInfo>(
          _preferredRadioId,
          'Channels',
          (json) => RadioChannelInfo.fromJson(json),
        ) ??
        const [];
  }

  RadioSettings? _settings() {
    if (_preferredRadioId <= 0) return null;
    return _broker.getJsonValue<RadioSettings>(
      _preferredRadioId,
      'Settings',
      (json) => RadioSettings.fromJson(json),
    );
  }

  int _regionCount() {
    if (_preferredRadioId <= 0) return 0;
    final info = _broker.getValueDynamic(_preferredRadioId, 'Info');
    if (info is RadioDevInfo) return info.regionCount;
    if (info is Map) return (info['regionCount'] as int?) ?? 0;
    return 0;
  }

  int _currRegion() {
    if (_preferredRadioId <= 0) return 0;
    final status = _broker.getValueDynamic(_preferredRadioId, 'HtStatus');
    if (status is RadioHtStatus) return status.currRegion;
    if (status is Map) return (status['currRegion'] as int?) ?? 0;
    return 0;
  }

  /// Whether the preferred radio reports it is powered on. Assumes on until the
  /// radio's first `HtStatus` says otherwise, so a freshly connected radio is
  /// not briefly shown as off.
  bool _isPoweredOn() {
    if (_preferredRadioId <= 0) return false;
    final status = _broker.getValueDynamic(_preferredRadioId, 'HtStatus');
    if (status is RadioHtStatus) return status.isPowerOn;
    if (status is Map) return status['isPowerOn'] as bool? ?? true;
    return true;
  }

  List<String?> _regionNames() {
    if (_preferredRadioId <= 0) return const [];
    final names = _broker.getValueDynamic(_preferredRadioId, 'RegionNames');
    if (names is List) {
      return names.map((e) => e is String ? e : null).toList();
    }
    return const [];
  }

  List<Map<String, Object?>> _regions() {
    final names = _regionNames();
    final count = _regionCount();
    final total = count > 0 ? count : names.length;
    final out = <Map<String, Object?>>[];
    for (var i = 0; i < total; i++) {
      final n = i < names.length ? names[i] : null;
      out.add({
        'index': i,
        'name': (n != null && n.isNotEmpty) ? n : 'Region ${i + 1}',
      });
    }
    return out;
  }

  Map<String, Object?> _vfoState(int id) {
    if (id < 0) {
      return {'channelId': id, 'name': '', 'frequency': ''};
    }
    for (final c in _channelsForPreferred()) {
      if (c.channelId == id) {
        return {
          'channelId': id,
          'name': c.name,
          'frequency': c.rxFreq > 0 ? '${c.frequencyDisplay} MHz' : '',
        };
      }
    }
    return {'channelId': id, 'name': '', 'frequency': ''};
  }

  String _regionName() {
    final idx = _currRegion();
    final names = _regionNames();
    if (idx >= 0 && idx < names.length) {
      final n = names[idx];
      if (n != null && n.isNotEmpty) return n;
    }
    return 'Region ${idx + 1}';
  }

  String _radioName() {
    if (_preferredRadioId <= 0) return '';
    // The per-device `FriendlyName` is the live source of truth (updated when
    // the user renames the radio); fall back to the ConnectedRadios list.
    final name =
        _broker.getValue<String>(_preferredRadioId, 'FriendlyName', '') ?? '';
    if (name.isNotEmpty) return name;
    final radios = _broker.getJsonListValue<ConnectedRadioInfo>(
      1,
      'ConnectedRadios',
      (json) => ConnectedRadioInfo.fromJson(json),
    );
    for (final r in radios ?? const <ConnectedRadioInfo>[]) {
      if (r.deviceId == _preferredRadioId) return r.friendlyName;
    }
    return '';
  }

  Map<String, Object?> _buildState() {
    final settings = _settings();
    final vfoA = settings?.channelA ?? -1;
    final vfoB = settings?.channelB ?? -1;
    final merged = <Map<String, Object?>>[..._textMessages, ..._mailMessages]
      ..sort((a, b) => (b['time'] as int).compareTo(a['time'] as int));
    return {
      'connected': _preferredRadioId > 0,
      'powerOn': _isPoweredOn(),
      'scanningRadios': _scanningRadios,
      'connectingRadioId': _connectingRadioId,
      'radioConnectionErrorId': _radioConnectionErrorId,
      'availableRadios': [
        for (final radio in _availableRadios)
          {'id': radio.id, 'name': _friendlyName(radio)},
      ],
      'connectedRadios': _connectedRadiosList(),
      'selectedRadioId': _preferredRadioId,
      'isVirtualRadio': _isVirtualRadio,
      'radioName': _radioName(),
      'regionName': _regionName(),
      'regionIndex': _currRegion(),
      'regions': _regions(),
      'vfoA': _vfoState(vfoA),
      'vfoB': _vfoState(vfoB),
      'channels': [
        for (final c in _channelsForPreferred())
          {
            'id': c.channelId,
            'name': c.name,
            'frequency': c.rxFreq > 0 ? '${c.frequencyDisplay} MHz' : '',
          },
      ],
      'scan': settings?.scan ?? false,
      'dualWatch': (settings?.doubleChannel ?? 0) != 0,
      'messages': merged.take(_maxMessages).toList(),
    };
  }

  void _pushState() {
    if (!_active) return;
    _channel.invokeMethod('updateState', _buildState());
  }
}
