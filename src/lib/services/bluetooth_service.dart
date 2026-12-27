/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:flutter_blue_plus/flutter_blue_plus.dart' hide BluetoothService;
import 'package:flutter_blue_plus/flutter_blue_plus.dart' as fbp
    show BluetoothService;
import 'package:permission_handler/permission_handler.dart';

import '../radio/bluetooth_classic_transport.dart';
import '../radio/ble_generation_guard.dart';
import '../radio/ble_write_queue.dart';
import '../radio/radio.dart';
import '../radio/radio_models.dart' show RadioState;
import '../radio/radio_audio_stub.dart'
    if (dart.library.io) '../radio/radio_audio.dart';
import '../radio/radio_transport.dart';
import '../radio/websocket_transport.dart';
import '../models/aircraft.dart';
import '../aprs/aprs_events.dart';
import '../meshcore/meshcore_manager.dart' show meshCoreDeviceId;
import '../meshcore/meshcore_web_mirror.dart';
import '../models/station_info.dart';
import '../satellite/satellite_models.dart';
import '../winlink/winlink_mail.dart';
import 'bluetooth_classic_macos.dart';
import 'data_broker.dart';
import 'data_broker_client.dart';
import 'host_bridge.dart';
import 'web/host_audio_player.dart';

part 'radio_bluetooth_common.dart';
part 'radio_bluetooth_web.dart';
part 'radio_bluetooth_android.dart';
part 'radio_bluetooth_ios.dart';
part 'radio_bluetooth_linux.dart';
part 'radio_bluetooth_windows.dart';
part 'radio_bluetooth_macos.dart';

/// Result of [BluetoothService.getBluetoothAvailability].
enum BluetoothAvailability {
  available,

  /// Turned off, or its state could not be determined.
  off,

  /// The user denied this app Bluetooth access (iOS / Android).
  unauthorized,

  /// This device has no usable Bluetooth adapter.
  unsupported,
}

/// The selected Bluetooth device does not expose the radio control service.
class UnsupportedBluetoothRadioException implements Exception {
  const UnsupportedBluetoothRadioException();

  @override
  String toString() =>
      'The selected Bluetooth device does not expose the radio control service.';
}

/// BLE GATT service UUIDs the radio control channel may expose.
///
/// On the web (Web Bluetooth API) the set of GATT services an application is
/// allowed to access must be declared up-front: after the user picks a device
/// in the browser's chooser, `discoverServices()` only returns services listed
/// here. These are passed as `webOptionalServices` on every scan so the BLE
/// control channel works in the browser. Ignored on native platforms.
final List<Guid> kRadioBleOptionalServices = [
  // Benshi / UV-PRO style radio control service (and its write/indicate
  // characteristics). This is the service the HT actually exposes; it must be
  // whitelisted here or Web Bluetooth rejects GATT access with
  // "NetworkError: Unsupported device.".
  Guid('00001100-d102-11e1-9b23-00025b00a5a5'), // Radio control service
  Guid('6e400001-b5a3-f393-e0a9-e50e24dcca9e'), // Nordic UART Service
  Guid('00001101-0000-1000-8000-00805f9b34fb'), // SPP-like service
];

/// BLE GATT service UUIDs that uniquely identify a compatible radio.
///
/// Used as a scan filter on platforms that support filtered discovery and to
/// verify the standalone browser's selection after GATT service discovery.
/// Generic services are excluded because they would match unrelated devices.
final List<Guid> kRadioBleControlServices = [
  Guid('00001100-d102-11e1-9b23-00025b00a5a5'), // Radio control service
];

/// Service for managing Bluetooth radio connections
class BluetoothService {
  static final BluetoothService _instance = BluetoothService._internal();
  factory BluetoothService() => _instance;
  BluetoothService._internal();

  final DataBrokerClient _broker = DataBrokerClient();

  // Connected radios: deviceId -> RadioTransport (BLE or Classic)
  final Map<int, RadioTransport> _connectedRadios = {};

  // Hosted web build: the active WebSocket transport to the desktop host, used
  // to forward device-0 setting changes. Null when not hosted / not connected.
  WebSocketRadioTransport? _hostTransport;

  // Hosted web build: device id of the single bridged radio, or -1. The radio is
  // only listed in ConnectedRadios while the host reports it as present.
  int _hostRadioDeviceId = -1;

  // Hosted web build: plays the host's mirrored audio in the browser, and
  // whether the user has turned that on. No-op off the web.
  final HostAudioPlayer _hostAudio = HostAudioPlayer();
  bool _hostAudioEnabled = false;

  // Hosted web build: whether the mail / Winlink forwarding subscriptions have
  // been wired up (only done once for the lifetime of the process).
  bool _mailSyncSubscribed = false;

  // Radio instances: deviceId -> Radio
  final Map<int, Radio> _radioInstances = {};

  // Radio audio instances (macOS Bluetooth Classic only): deviceId -> RadioAudio
  final Map<int, RadioAudio> _radioAudioInstances = {};

  RadioAudio? radioAudioForDevice(int deviceId) =>
      _radioAudioInstances[deviceId];

  // For macOS Bluetooth Classic connections
  final Map<int, String> _classicConnections = {}; // deviceId -> macAddress

  // Per-device transport state listeners used to detect an unsolicited
  // disconnect (e.g. the radio was powered off) so the stale connection can be
  // cleaned up instead of lingering and blocking a later reconnect.
  final Map<int, StreamSubscription<TransportState>> _transportSubs = {};

  // Starting device ID for radios
  static const int _startingDeviceId = 100;

  /// DataBroker key (device 0, persisted) holding the list of MAC addresses of
  /// radios the user connected to. Used to auto-reconnect on the next launch.
  /// MAC addresses are stored upper-cased.
  static const String previouslyConnectedRadiosKey =
      'PreviouslyConnectedRadios';

  /// Check if Bluetooth is available on this platform
  /// On first call, waits for adapter to initialize
  static Future<bool> checkBluetooth() async =>
      await getBluetoothAvailability() == BluetoothAvailability.available;

  /// Like [checkBluetooth], but reports why Bluetooth is unusable so the UI
  /// can tell a turned-off adapter apart from a denied app permission.
  static Future<BluetoothAvailability> getBluetoothAvailability() async {
    BluetoothAvailability fromBool(bool ok) =>
        ok ? BluetoothAvailability.available : BluetoothAvailability.off;
    if (kIsWeb) return fromBool(await _checkBluetoothWeb());
    if (Platform.isWindows) return fromBool(await _checkBluetoothWindows());
    if (Platform.isMacOS) return fromBool(await _checkBluetoothMacos());
    if (Platform.isAndroid) return _checkBluetoothAndroid();
    if (Platform.isIOS) return _checkBluetoothIos();
    if (Platform.isLinux) return fromBool(await _checkBluetoothLinux());
    return BluetoothAvailability.unsupported;
  }

  /// Check if Bluetooth adapter is turned on
  static Future<bool> isBluetoothOn() async {
    if (kIsWeb) return _isBluetoothOnWeb();
    if (Platform.isWindows) return _isBluetoothOnWindows();
    if (Platform.isMacOS) return _isBluetoothOnMacos();
    if (Platform.isAndroid) return _isBluetoothOnAndroid();
    if (Platform.isIOS) return _isBluetoothOnIos();
    if (Platform.isLinux) return _isBluetoothOnLinux();
    return false;
  }

  /// Find compatible radio devices
  /// Returns a list of discovered devices that match known radio patterns.
  ///
  /// [onDeviceFound], when provided, is invoked once per compatible radio as
  /// soon as it is identified (before the returned future completes), so a UI
  /// can list radios progressively while the scan is still running.
  Future<List<DiscoveredDevice>> findCompatibleDevices({
    Duration timeout = const Duration(seconds: 5),
    void Function(DiscoveredDevice device)? onDeviceFound,
  }) async {
    if (kIsWeb) {
      return _findCompatibleDevicesWeb(
        timeout: timeout,
        onDeviceFound: onDeviceFound,
      );
    }
    if (Platform.isWindows) {
      return _findCompatibleDevicesWindows(
        this,
        timeout: timeout,
        onDeviceFound: onDeviceFound,
      );
    }
    if (Platform.isMacOS) {
      return _findCompatibleDevicesMacos(
        this,
        timeout: timeout,
        onDeviceFound: onDeviceFound,
      );
    }
    if (Platform.isAndroid) {
      return _findCompatibleDevicesAndroid(
        this,
        timeout: timeout,
        onDeviceFound: onDeviceFound,
      );
    }
    if (Platform.isIOS) {
      return _findCompatibleDevicesIos(
        this,
        timeout: timeout,
        onDeviceFound: onDeviceFound,
      );
    }
    if (Platform.isLinux) {
      return _findCompatibleDevicesLinux(
        this,
        timeout: timeout,
        onDeviceFound: onDeviceFound,
      );
    }
    return const [];
  }

  /// Get the next available device ID for a new radio
  int _getNextDeviceId() {
    int deviceId = _startingDeviceId;
    while (_connectedRadios.containsKey(deviceId) ||
        _classicConnections.containsKey(deviceId)) {
      deviceId++;
    }
    return deviceId;
  }

  /// Connect to a radio by MAC address
  /// Returns the device ID if successful, or null if failed
  Future<int?> connectToRadio(String macAddress, String friendlyName) async {
    final int? deviceId = await _connectToRadioPlatform(
      macAddress,
      friendlyName,
    );
    if (deviceId != null) {
      // Remember this radio so it can be auto-reconnected on the next launch.
      _rememberConnectedRadio(macAddress);
    }
    return deviceId;
  }

  /// Asks the user to select a BLE device and connects it on standalone web.
  /// A device is only returned after verifying its radio control service and
  /// connecting; picker and connection errors are reported to the caller.
  Future<DiscoveredDevice> pickAndConnectWebRadio({
    required String Function(DiscoveredDevice device) friendlyNameFor,
    Duration timeout = const Duration(seconds: 5),
  }) async {
    if (!kIsWeb || HostBridge.isHosted) {
      throw UnsupportedError('The BLE radio picker is for standalone web.');
    }

    final selected = _webDiscoveredDevice(
      await _pickWebBluetoothDevice(timeout),
    );
    final friendlyName = friendlyNameFor(selected);
    final deviceId = await _connectToRadioBleImpl(
      this,
      selected.id,
      friendlyName,
      webFastMode: true,
      propagateFailure: true,
    );
    if (deviceId == null) {
      throw StateError(
        'Bluetooth connection to "$friendlyName" did not complete.',
      );
    }
    _rememberConnectedRadio(selected.id);
    return selected;
  }

  /// Connects to the radio shared by the desktop HTCommander app that served
  /// this web build, over the `/websocket.aspx` bridge, instead of using the
  /// browser's Web Bluetooth. Only meaningful on the hosted web deployment
  /// ([HostBridge.isHosted]). Returns the device id on success, or null if the
  /// bridge is unreachable or the host is not sharing a radio.
  Future<int?> connectToHostRadio() async {
    if (!HostBridge.isHosted) return null;

    // Reuse the existing host session if one is already established.
    if (_hostTransport != null) return _hostRadioDeviceId;

    const String friendlyName = 'Host radio';
    const String macAddress = 'HOST';

    try {
      final deviceId = _getNextDeviceId();
      _hostRadioDeviceId = deviceId;
      final transport = WebSocketRadioTransport();
      transport.onDiagnostic = (message) =>
          _broker.logError('[Hosted Web] $message');
      // Seed the comms/APRS tabs with the host's history when it arrives. Set
      // before connect() so the snapshot the host sends on connect isn't missed.
      transport.onHistory = _onHostHistory;
      transport.onStoredHistory = _onHostStoredHistory;
      transport.onAprsOutbox = (json) => _onHostAprs('AprsOutbox', json);
      transport.onAprsObservations = (json) =>
          _onHostAprs('AprsObservations', json);
      transport.onAprsObservationError = (json) =>
          _onHostAprs('AprsObservationError', json);
      transport.onAprsAuthentication = (json) =>
          _onHostAprs('AprsAuthenticatedDestinations', json);
      transport.onAprsError = (json) => _onHostAprs('AprsSendError', json);
      transport.onAprsQueued = (json) => _onHostAprs('AprsMessageQueued', json);
      // Sync device-0 settings with the host instead of local storage.
      transport.onSettingsSnapshot = _onHostSettingsSnapshot;
      transport.onSetting = _onHostSetting;
      // Sync Winlink mail with the host: the host owns the mail store and runs
      // all Winlink operations; the client mirrors the host's mail and forwards
      // mutations / sync requests over the bridge.
      transport.onMail = _onHostMail;
      transport.onWinlinkState = _onHostWinlinkState;
      transport.onWinlinkError = _onHostWinlinkError;
      // Mirror the host's airplanes: only the host can reach the Dump1090 server.
      transport.onAirplanes = _onHostAirplanes;
      // Relay the host's radio state: whether it has a shared radio, and the
      // list of radios (name + selection) so the browser can show and switch it.
      transport.onRadioPresence = _onHostRadioPresence;
      transport.onRadioList = _onHostRadioList;
      transport.onMeshCore = MeshCoreWebMirror(_broker).receive;
      transport.onSatellite = _onHostSatellite;
      // Play the host's mirrored audio in the browser (when the user enables it).
      transport.onAudioFrame = _onHostAudioFrame;
      _hostTransport = transport;
      DataBroker.onDevice0Write = _forwardSettingToHost;
      _wireMailSyncForwarding();
      // Apply the browser's own (local) output volume to mirrored playback and
      // track changes; it is independent of the host's output volume.
      _hostAudio.volume =
          (_broker.getValue<double>(0, 'OutputVolume', 1.0) ?? 1.0).clamp(
            0.0,
            1.0,
          );
      _broker.subscribe(
        deviceId: 0,
        name: 'OutputVolume',
        callback: _onHostAudioVolumeChanged,
      );
      final discovered = DiscoveredDevice(
        id: HostBridge.webSocketUrl,
        name: friendlyName,
        type: BluetoothType.ble,
      );

      _broker.dispatch(
        deviceId: deviceId,
        name: 'MacAddress',
        data: macAddress,
        store: true,
      );
      _broker.dispatch(
        deviceId: deviceId,
        name: 'FriendlyName',
        data: friendlyName,
        store: true,
      );

      // Establish the persistent session (the socket keeps itself open and
      // reconnects). The radio is not shown until the host reports one present.
      await transport.connect(discovered);

      final radio = Radio(deviceId: deviceId, macAddress: macAddress);
      radio.updateFriendlyName(friendlyName);
      _radioInstances[deviceId] = radio;
      await radio.connect(transport);

      return deviceId;
    } catch (_) {
      return null;
    }
  }

  /// Hosted web: the host reports whether it currently has a shared radio. The
  /// bridged radio is added to / removed from `ConnectedRadios` accordingly,
  /// while the session (socket) stays open either way.
  void _onHostRadioPresence(bool present) {
    final deviceId = _hostRadioDeviceId;
    final transport = _hostTransport;
    if (deviceId <= 0 || transport == null) return;
    if (present) {
      _connectedRadios[deviceId] = transport;
      _broker.dispatch(
        deviceId: deviceId,
        name: 'State',
        data: 'Connected',
        store: true,
      );
    } else {
      _connectedRadios.remove(deviceId);
      _broker.dispatch(
        deviceId: deviceId,
        name: 'State',
        data: 'Disconnected',
        store: true,
      );
    }
    _publishConnectedRadios();
  }

  /// Hosted web: applies the host's radio list. Updates the bridged radio's
  /// displayed name to the host's selected radio and republishes the full list
  /// (device 1 `HostRadioList`) for the radio switcher.
  void _onHostRadioList(String json) {
    try {
      final data = jsonDecode(json);
      if (data is! Map) return;
      final selected = data['selected'];
      final radios = data['radios'];
      if (radios is List && _hostRadioDeviceId > 0) {
        for (final r in radios) {
          if (r is Map && r['deviceId'] == selected) {
            final name = r['name'];
            if (name is String && name.isNotEmpty) {
              _broker.dispatch(
                deviceId: _hostRadioDeviceId,
                name: 'FriendlyName',
                data: name,
                store: true,
              );
              _radioInstances[_hostRadioDeviceId]?.updateFriendlyName(name);
              if (_connectedRadios.containsKey(_hostRadioDeviceId)) {
                _publishConnectedRadios();
              }
            }
          }
        }
      }
      _broker.dispatch(
        deviceId: 1,
        name: 'HostRadioList',
        data: data,
        store: false,
      );
    } catch (e) {
      _broker.logError('[BT] Failed to parse host radio list: $e');
    }
  }

  /// Hosted web: asks the desktop host to disconnect the radio it is sharing.
  /// The browser session stays open.
  void requestHostDisconnect() => _hostTransport?.requestHostDisconnect();

  /// Hosted web: asks the desktop host to switch the shared (preferred) radio.
  void selectHostRadio(int hostDeviceId) =>
      _hostTransport?.selectHostRadio(hostDeviceId);

  /// Hosted web: plays a mirrored host audio frame in the browser when the user
  /// has enabled listening.
  void _onHostAudioFrame(Uint8List frame) {
    if (!_hostAudioEnabled || frame.length < 6) return;
    final channels = frame[1];
    final sampleRate = frame[2] | (frame[3] << 8);
    final pcmBytes = frame.sublist(4);
    final pcm = Int16List.view(
      pcmBytes.buffer,
      pcmBytes.offsetInBytes,
      pcmBytes.length ~/ 2,
    );
    _hostAudio.feed(pcm, sampleRate, channels);
  }

  /// Hosted web: applies the browser's local output volume to mirrored playback.
  void _onHostAudioVolumeChanged(int deviceId, String name, Object? data) {
    final v = data is num ? data.toDouble() : null;
    if (v != null) _hostAudio.volume = v.clamp(0.0, 1.0);
  }

  /// Hosted web: whether browser playback of the host's audio is enabled.
  bool get hostAudioEnabled => _hostAudioEnabled;

  /// Hosted web: enables/disables playing the host's audio in the browser. Must
  /// be called from a user gesture the first time (browser autoplay policy).
  Future<void> setHostAudioEnabled(bool on) async {
    _hostAudioEnabled = on;
    if (on) {
      await _hostAudio.resume();
    } else {
      await _hostAudio.suspend();
    }
    _hostTransport?.setAudioStreaming(on);
  }

  /// Handles the host's one-shot history snapshot (JSON) by republishing it on
  /// the DataBroker so the comms/APRS handlers can seed their tabs.
  void _onHostHistory(String json) {
    try {
      final data = jsonDecode(json);
      if (data is Map) {
        _broker.dispatch(
          deviceId: 1,
          name: 'StoredChatHistoryAvailable',
          data: data['storedHistoryAvailable'] == true,
        );
        _broker.dispatch(
          deviceId: 1,
          name: 'WebHistorySnapshot',
          data: data,
          store: false,
        );
      }
    } catch (e) {
      _broker.logError('[BT] Failed to parse host history: $e');
    }
  }

  /// Applies the host's full device-0 settings snapshot (hosted web build).
  void _onHostSettingsSnapshot(String json) {
    try {
      final data = jsonDecode(json);
      if (data is! Map<String, dynamic>) {
        throw const FormatException('Expected a host settings object');
      }
      data.forEach((key, value) {
        if (HostBridge.isSyncedSetting(key)) {
          DataBroker.applyHostDevice0(key, _normalizeSetting(value));
        }
      });
      _broker.dispatch(
        deviceId: 1,
        name: HostBridge.hostSettingsReadyValue,
        data: true,
      );
    } catch (e) {
      _broker.logError('[BT] Failed to parse host settings: $e');
    }
  }

  /// Applies a single device-0 setting change pushed by the host.
  void _onHostSetting(String json) {
    try {
      final data = jsonDecode(json);
      if (data is! Map) return;
      final name = data['name'];
      if (name is! String || !HostBridge.isSyncedSetting(name)) return;
      DataBroker.applyHostDevice0(name, _normalizeSetting(data['value']));
    } catch (e) {
      _broker.logError('[BT] Failed to parse host setting: $e');
    }
  }

  /// Forwards a local device-0 write to the host (hosted web build). Transient
  /// UI selection state is kept local.
  void _forwardSettingToHost(String name, Object? data) {
    if (!HostBridge.isSyncedSetting(name)) return;
    _hostTransport?.sendSetting(name, data);
  }

  /// Subscribes to the local mail-mutation and Winlink events so the hosted web
  /// build forwards them to the desktop host instead of acting on them locally.
  /// Wired up once; the callbacks are no-ops when no host transport is active.
  void _wireMailSyncForwarding() {
    if (_mailSyncSubscribed) return;
    _mailSyncSubscribed = true;
    // The hosted web build has no MeshCore manager: forward text sends to the
    // host, which owns the companion radio.
    _broker.subscribeMultiple(
      deviceId: meshCoreDeviceId,
      names: HostBridge.meshCoreSendOps.toList(),
      callback: (_, name, data) {
        if (data is! Map) return;
        final sent = _hostTransport?.sendMeshCore({
          'op': name,
          'peer': data['peer'],
          'text': data['text'],
          'radioKey': data['radioKey'],
          'requestId': data['requestId'],
        });
        if (sent == true) return;
        _broker.logError('[BT] Host disconnected during MeshCore send');
        _broker.dispatch(
          deviceId: meshCoreDeviceId,
          name: 'MeshCoreResult',
          data: {
            'op': name == 'MeshCoreSendGroup' ? 'sendGroup' : 'sendDirect',
            'ok': false,
            'error': 'Host disconnected',
            'requestId': data['requestId'],
            'radioKey': data['radioKey'],
          },
          store: false,
        );
      },
    );
    _broker.subscribeMultiple(
      deviceId: 1,
      names: const [
        'SendAprsMessage',
        'SendAprsBulletin',
        'RetryAprsMessage',
        'StopAprsMessage',
        'RequestAprsObservations',
      ],
      callback: (_, name, data) {
        final op = data is AprsSendMessageData
            ? <String, Object?>{'op': name, 'message': data.toJson()}
            : data is AprsSendBulletinData
            ? <String, Object?>{'op': name, 'bulletin': data.toJson()}
            : <String, Object?>{'op': name, 'id': data};
        if (_hostTransport?.sendAprs(op) != true) {
          _broker.logError('[BT] Host disconnected during APRS request');
          final observation = name == 'RequestAprsObservations';
          _broker.dispatch(
            deviceId: 1,
            name: observation ? 'AprsObservationError' : 'AprsSendError',
            data: {'reason': 'host', 'detail': 'Host disconnected'},
            store: observation,
          );
        }
      },
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'RequestStoredChatHistory',
      callback: (_, _, data) {
        if (data is! Map) {
          _broker.logError('[BT] Invalid stored history request');
          return;
        }
        if (_hostTransport?.sendStoredHistory(
              Map<String, Object?>.from(data),
            ) !=
            true) {
          _broker.logError('[BT] Host disconnected during history request');
          _broker.dispatch(
            deviceId: 1,
            name: 'StoredChatHistoryPage',
            store: false,
            data: {
              'requestId': data['requestId'],
              'error': 'Host disconnected',
            },
          );
        }
      },
    );
    _broker.subscribeMultiple(
      deviceId: 0,
      names: <String>['MailAdd', 'MailUpdate', 'MailDelete', 'MailMove'],
      callback: _onLocalMailOp,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'WinlinkSync',
      callback: _onLocalWinlinkSync,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'WinlinkDisconnect',
      callback: _onLocalWinlinkDisconnect,
    );
    // History clears must also reach the host's database; otherwise the host's
    // history snapshot brings the cleared messages back on the next reload.
    _broker.subscribeMultiple(
      deviceId: 1,
      names: HostBridge.forwardedClearEvents.toList(),
      callback: _onLocalClear,
    );
  }

  void _onHostStoredHistory(String json) {
    try {
      final data = jsonDecode(json);
      if (data is! Map) throw const FormatException('Invalid history response');
      _broker.dispatch(
        deviceId: 1,
        name: 'StoredChatHistoryPage',
        data: data,
        store: false,
      );
    } catch (error) {
      _broker.logError('[BT] Failed to parse stored history: $error');
    }
  }

  void _onHostAprs(String event, String json) {
    try {
      _broker.dispatch(
        deviceId: 1,
        name: event,
        data: jsonDecode(json),
        store:
            event == 'AprsOutbox' ||
            event == 'AprsAuthenticatedDestinations' ||
            event == 'AprsObservations' ||
            event == 'AprsObservationError',
      );
    } catch (error) {
      _broker.logError('[BT] Invalid host APRS response: $error');
      final observation =
          event == 'AprsObservations' || event == 'AprsObservationError';
      _broker.dispatch(
        deviceId: 1,
        name: observation ? 'AprsObservationError' : 'AprsSendError',
        data: {'reason': 'host', 'detail': '$error'},
        store: observation,
      );
    }
  }

  /// Applies the host's authoritative mail snapshot by replacing the local
  /// (in-memory) mail store cache, so the mail tab shows the host's mail.
  void _onHostMail(String json) {
    try {
      final data = jsonDecode(json);
      if (data is! List) return;
      final mails = <WinLinkMail>[];
      for (final item in data) {
        if (item is Map) {
          mails.add(WinLinkMail.fromJson(item.cast<String, dynamic>()));
        }
      }
      _broker.dispatch(
        deviceId: 0,
        name: 'MailReplaceAll',
        data: mails,
        store: false,
      );
    } catch (e) {
      _broker.logError('[BT] Failed to parse host mail: $e');
    }
  }

  /// Applies a Winlink transfer status message pushed by the host (empty clears
  /// the status). Stored so a Mail tab built later still shows it.
  void _onHostWinlinkState(String message) {
    _broker.dispatch(
      deviceId: 1,
      name: 'WinlinkStateMessage',
      data: message.isEmpty ? null : message,
    );
  }

  /// Applies a Winlink error message pushed by the host.
  void _onHostWinlinkError(String message) {
    if (message.isEmpty) return;
    _broker.dispatch(
      deviceId: 1,
      name: 'WinlinkError',
      data: message,
      store: false,
    );
    _broker.dispatch(deviceId: 1, name: 'WinlinkLastError', data: message);
  }

  /// Applies the host's airplane (Dump1090) snapshot by republishing it on the
  /// local broker so the map tab shows the same aircraft as the desktop host.
  void _onHostSatellite(String json) {
    try {
      final frame = jsonDecode(json);
      if (frame is Map<String, dynamic>) {
        final data = frame['data'];
        switch ((frame['name'], data)) {
          case ('SatelliteCatalog', final List<dynamic> catalog):
            _broker.dispatch(
              deviceId: 0,
              name: 'HostSatelliteCatalog',
              data: [
                for (final entry in catalog)
                  SatelliteInfo.fromJson(entry as Map<String, dynamic>),
              ],
              store: false,
            );
            return;
          case ('SatelliteUtc', final int milliseconds):
            _broker.dispatch(
              deviceId: 0,
              name: 'HostSatelliteUtc',
              data: DateTime.fromMillisecondsSinceEpoch(
                milliseconds,
                isUtc: true,
              ),
              store: false,
            );
            return;
          case (
            'SatelliteObserverLocation',
            {'lat': final num lat, 'lon': final num lon, 'altM': final num alt},
          ):
            _broker.dispatch(
              deviceId: 0,
              name: 'HostSatelliteObserver',
              data: {
                'lat': lat.toDouble(),
                'lon': lon.toDouble(),
                'altM': alt.toDouble(),
              },
              store: false,
            );
            return;
          case ('SatelliteObserverLocation', null):
            _broker.dispatch(
              deviceId: 0,
              name: 'HostSatelliteObserver',
              data: null,
              store: false,
            );
            return;
        }
      }
      _broker.logError('[Hosted Web] Invalid satellite frame');
    } on FormatException catch (error) {
      _broker.logError('[Hosted Web] Invalid satellite frame: $error');
    } on TypeError catch (error) {
      _broker.logError('[Hosted Web] Invalid satellite catalog: $error');
    }
  }

  void _onHostAirplanes(String json) {
    try {
      final decoded = jsonDecode(json);
      if (decoded is! List) return;
      final aircraft = decoded
          .whereType<Map>()
          .map((e) => Aircraft.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      _broker.dispatch(
        deviceId: 0,
        name: 'Airplanes',
        data: aircraft,
        store: false,
      );
    } catch (e) {
      _broker.logError('[BT] Failed to parse host airplanes: $e');
    }
  }

  /// Forwards a local mail mutation to the host (hosted web build).
  void _onLocalMailOp(int deviceId, String name, Object? data) {
    final transport = _hostTransport;
    if (transport == null) return;
    switch (name) {
      case 'MailAdd':
      case 'MailUpdate':
        if (data is WinLinkMail) {
          transport.sendMailOp(<String, Object?>{
            'op': name == 'MailAdd' ? 'add' : 'update',
            'mail': data.toJson(),
          });
        }
        break;
      case 'MailDelete':
        if (data is String && data.isNotEmpty) {
          transport.sendMailOp(<String, Object?>{'op': 'delete', 'mid': data});
        }
        break;
      case 'MailMove':
        if (data is Map) {
          final mid = data['MID'];
          final mailbox = data['Mailbox'];
          if (mid is String && mailbox is String) {
            transport.sendMailOp(<String, Object?>{
              'op': 'move',
              'mid': mid,
              'mailbox': mailbox,
            });
          }
        }
        break;
    }
  }

  /// Forwards a Winlink sync request to the host so the desktop performs the
  /// actual B2F session. Radio syncs let the host pick its own bridged radio;
  /// the [StationInfo] is serialized to JSON for the wire.
  void _onLocalWinlinkSync(int deviceId, String name, Object? data) {
    final transport = _hostTransport;
    if (transport == null || data is! Map) return;
    _broker.dispatch(deviceId: 1, name: 'WinlinkLastError', data: null);
    final server = data['Server'];
    if (server is String && server.isNotEmpty) {
      transport.sendWinlinkSync(<String, Object?>{
        'Server': server,
        'Port': data['Port'],
        'UseTls': data['UseTls'],
      });
      return;
    }
    final station = data['Station'];
    if (station is StationInfo) {
      transport.sendWinlinkSync(<String, Object?>{'Station': station.toJson()});
    }
  }

  /// Forwards a Winlink disconnect / cancel request to the host.
  void _onLocalWinlinkDisconnect(int deviceId, String name, Object? data) {
    _hostTransport?.sendWinlinkDisconnect();
  }

  /// Forwards a Comms / APRS history clear to the host (hosted web build) so it
  /// is also deleted from the host's database.
  void _onLocalClear(int deviceId, String name, Object? data) {
    final transport = _hostTransport;
    if (transport == null) return;
    final peer = data is Map ? data['peer'] : null;
    transport.sendClear(<String, Object?>{
      'event': name,
      if (peer is String) 'peer': peer,
    });
  }

  /// Restores `List<String>` typing lost when a setting round-trips through
  /// JSON, so typed reads (e.g. `getValue<List<String>>`) still match.
  static Object? _normalizeSetting(Object? value) {
    if (value is List && value.every((e) => e is String)) {
      return value.cast<String>();
    }
    return value;
  }

  Future<int?> _connectToRadioPlatform(
    String macAddress,
    String friendlyName,
  ) async {
    if (kIsWeb) {
      return _connectToRadioWeb(this, macAddress, friendlyName);
    }
    if (Platform.isWindows) {
      return _connectToRadioWindows(this, macAddress, friendlyName);
    }
    if (Platform.isMacOS) {
      return _connectToRadioMacos(this, macAddress, friendlyName);
    }
    if (Platform.isAndroid) {
      return _connectToRadioAndroid(this, macAddress, friendlyName);
    }
    if (Platform.isIOS) {
      return _connectToRadioIos(this, macAddress, friendlyName);
    }
    if (Platform.isLinux) {
      return _connectToRadioLinux(this, macAddress, friendlyName);
    }
    return null;
  }

  /// Disconnect a radio by device ID
  Future<void> disconnectRadio(int deviceId) async {
    // This is an explicit, user-initiated disconnect: forget the radio so it is
    // not auto-reconnected on the next launch. (An unexpected disconnect - radio
    // powered off / out of range - goes through _handleUnexpectedDisconnect and
    // deliberately keeps the radio in the remembered list.)
    final String? mac = _macAddressForDevice(deviceId);
    if (mac != null) _forgetConnectedRadio(mac);

    // Stop watching for an unsolicited transport disconnect; this is an
    // explicit, user-initiated disconnect.
    await _transportSubs.remove(deviceId)?.cancel();

    // Dispose of the audio instance if it exists (macOS Classic only)
    final radioAudio = _radioAudioInstances.remove(deviceId);
    if (radioAudio != null) {
      await radioAudio.dispose();
    }

    // Dispose of the Radio instance if it exists
    final radio = _radioInstances.remove(deviceId);
    radio?.dispose();

    // Check for Classic connection (macOS)
    if (_classicConnections.containsKey(deviceId)) {
      _classicConnections.remove(deviceId);
      // Transport handles the actual disconnection
      final transport = _connectedRadios.remove(deviceId);
      if (transport != null) {
        await transport.disconnect();
        await transport.dispose();
      }
      _broker.dispatch(
        deviceId: deviceId,
        name: 'State',
        data: 'Disconnected',
        store: true,
      );
      _publishConnectedRadios();
      return;
    }

    // Check for BLE connection
    final transport = _connectedRadios.remove(deviceId);
    if (transport != null) {
      await transport.disconnect();
      await transport.dispose();
      _broker.dispatch(
        deviceId: deviceId,
        name: 'State',
        data: 'Disconnected',
        store: true,
      );
      _publishConnectedRadios();
    }
  }

  /// Start watching [transport] for an unsolicited disconnect of the radio at
  /// [deviceId] (e.g. the radio was powered off or went out of range).
  ///
  /// Without this, an unexpected disconnect only updates the [Radio] instance's
  /// state while [BluetoothService] keeps the connection in its maps. The next
  /// connect attempt then hits the "already connected" early-return in the
  /// connect implementations and returns the stale device id without actually
  /// reconnecting, forcing the user to explicitly disconnect first.
  void _watchTransportDisconnect(int deviceId, RadioTransport transport) {
    _transportSubs[deviceId]?.cancel();
    _transportSubs[deviceId] = transport.stateStream.listen((state) {
      if (state == TransportState.disconnected) {
        _handleUnexpectedDisconnect(deviceId);
      }
    });
  }

  /// Cleans up the connection for [deviceId] after an unsolicited transport
  /// disconnect so the service does not hold a stale connection. Mirrors the
  /// teardown in [disconnectRadio]. Safe to call when the device has already
  /// been cleaned up (e.g. by an explicit [disconnectRadio]).
  Future<void> _handleUnexpectedDisconnect(int deviceId) async {
    // If the device is no longer tracked, cleanup already happened.
    final isTracked =
        _connectedRadios.containsKey(deviceId) ||
        _classicConnections.containsKey(deviceId) ||
        _radioInstances.containsKey(deviceId) ||
        _radioAudioInstances.containsKey(deviceId);
    if (!isTracked) {
      await _transportSubs.remove(deviceId)?.cancel();
      return;
    }

    await _transportSubs.remove(deviceId)?.cancel();

    final radioAudio = _radioAudioInstances.remove(deviceId);
    if (radioAudio != null) {
      await radioAudio.dispose();
    }

    final radio = _radioInstances.remove(deviceId);
    radio?.dispose();

    _classicConnections.remove(deviceId);

    final transport = _connectedRadios.remove(deviceId);
    if (transport != null) {
      await transport.disconnect();
      await transport.dispose();
    }

    _broker.dispatch(
      deviceId: deviceId,
      name: 'State',
      data: 'Disconnected',
      store: true,
    );
    _publishConnectedRadios();
  }

  /// Disconnect a radio by MAC address
  Future<void> disconnectRadioByMac(String macAddress) async {
    final macUpper = macAddress.toUpperCase();
    int? deviceIdToRemove;

    // Check Classic connections (macOS)
    for (final entry in _classicConnections.entries) {
      if (entry.value.toUpperCase() == macUpper) {
        deviceIdToRemove = entry.key;
        break;
      }
    }

    // Check BLE connections
    if (deviceIdToRemove == null) {
      for (final entry in _connectedRadios.entries) {
        if (entry.value.connectedDevice?.id.toUpperCase() == macUpper) {
          deviceIdToRemove = entry.key;
          break;
        }
      }
    }

    if (deviceIdToRemove != null) {
      await disconnectRadio(deviceIdToRemove);
    }
  }

  /// Get the list of connected radio device IDs.
  ///
  /// A Bluetooth Classic radio is tracked in both [_connectedRadios] and
  /// [_classicConnections] under the same device ID, so the keys are merged
  /// into a set to avoid reporting the same radio twice.
  List<int> get connectedRadioIds =>
      <int>{..._connectedRadios.keys, ..._classicConnections.keys}.toList();

  /// Get a transport by device ID (BLE only)
  RadioTransport? getTransport(int deviceId) => _connectedRadios[deviceId];

  /// Get the [Radio] instance for a connected device, or null if not connected.
  ///
  /// Exposes the full radio state (settings, BSS/beacon settings, channels) to
  /// UI that needs the complete objects rather than the partial JSON published
  /// to the DataBroker.
  Radio? radioInstance(int deviceId) => _radioInstances[deviceId];

  /// Reconnect to a radio after a firmware-update reboot.
  ///
  /// The GAIA firmware update reboots the radio partway through, dropping the
  /// Bluetooth connection. This disconnects any existing connection for
  /// [macAddress], waits [rebootDelay] for the radio to come back up, then
  /// retries [connectToRadio] until the transport is connected or [timeout]
  /// elapses. Returns the freshly-connected [Radio] (which has a new device id),
  /// or `null` on failure.
  Future<Radio?> reconnectAfterReboot(
    String macAddress,
    String friendlyName, {
    Duration rebootDelay = const Duration(seconds: 18),
    Duration timeout = const Duration(seconds: 90),
    void Function(String message)? log,
  }) async {
    await disconnectRadioByMac(macAddress);
    await Future<void>.delayed(rebootDelay);

    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      int? newId;
      try {
        newId = await connectToRadio(macAddress, friendlyName);
      } catch (error) {
        (log ?? debugPrint)('Firmware reconnect failed: $error');
        newId = null;
      }
      if (newId != null) {
        final radio = _radioInstances[newId];
        if (radio != null) {
          final readyDeadline = DateTime.now().add(const Duration(seconds: 15));
          final connectDeadline = readyDeadline.isBefore(deadline)
              ? readyDeadline
              : deadline;
          while (DateTime.now().isBefore(connectDeadline)) {
            if (radio.state == RadioState.connected) return radio;
            await Future<void>.delayed(const Duration(milliseconds: 300));
          }
        }
      }
      await disconnectRadioByMac(macAddress);
      final remaining = deadline.difference(DateTime.now());
      if (remaining > Duration.zero) {
        const retryDelay = Duration(seconds: 8);
        await Future<void>.delayed(
          remaining < retryDelay ? remaining : retryDelay,
        );
      }
    }
    return null;
  }

  /// Publish the connected radios list to the DataBroker.
  ///
  /// Builds exactly one entry per device ID. A Bluetooth Classic radio that has
  /// finished connecting lives in both [_connectedRadios] (its transport) and
  /// [_classicConnections] (its MAC address) under the same device ID; the two
  /// maps are merged here so the radio is published only once. The
  /// [_classicConnections] map is otherwise only needed for radios that are
  /// still connecting and not yet present in [_connectedRadios].
  void _publishConnectedRadios() {
    final byDeviceId = <int, Map<String, dynamic>>{};

    // Add radios that have an active transport (BLE, or a connected Classic
    // radio). The transport carries the most up-to-date MAC / name / state.
    for (final entry in _connectedRadios.entries) {
      final transport = entry.value;
      final device = transport.connectedDevice;
      final classicMac = _classicConnections[entry.key];
      // The hosted bridge's DiscoveredDevice name is a fixed placeholder; use
      // the broker FriendlyName, which tracks the host's selected radio name.
      final isHostRadio = entry.key == _hostRadioDeviceId;
      byDeviceId[entry.key] = {
        'DeviceId': entry.key,
        'MacAddress': device?.id ?? classicMac ?? '',
        'FriendlyName': isHostRadio
            ? (DataBroker.getValue<String>(entry.key, 'FriendlyName', '') ?? '')
            : (device?.name ??
                  DataBroker.getValue<String>(entry.key, 'FriendlyName', '') ??
                  ''),
        'State': transport.state.name,
      };
    }

    // Add Classic connections that do not yet have a transport (i.e. still
    // connecting). Anything already represented above is skipped so a radio is
    // never listed twice.
    for (final entry in _classicConnections.entries) {
      final deviceId = entry.key;
      if (byDeviceId.containsKey(deviceId)) continue;
      final macAddress = entry.value;
      final state =
          DataBroker.getValue<String>(deviceId, 'State', 'Disconnected') ??
          'Disconnected';
      final friendlyName =
          DataBroker.getValue<String>(deviceId, 'FriendlyName', macAddress) ??
          macAddress;
      byDeviceId[deviceId] = {
        'DeviceId': deviceId,
        'MacAddress': macAddress,
        'FriendlyName': friendlyName,
        'State': state,
      };
    }

    DataBroker.dispatch(
      deviceId: 1,
      name: 'ConnectedRadios',
      data: byDeviceId.values.toList(),
      store: true,
    );
  }

  // --- Auto-reconnect bookkeeping ------------------------------------------

  /// Resolve the MAC address for a connected [deviceId] from the live transport,
  /// the Classic connection map, or the last value published to the DataBroker.
  String? _macAddressForDevice(int deviceId) {
    final fromTransport = _connectedRadios[deviceId]?.connectedDevice?.id;
    if (fromTransport != null && fromTransport.isNotEmpty) return fromTransport;
    final classic = _classicConnections[deviceId];
    if (classic != null && classic.isNotEmpty) return classic;
    final stored = DataBroker.getValue<String>(deviceId, 'MacAddress', '');
    if (stored != null && stored.isNotEmpty) return stored;
    return null;
  }

  /// The upper-cased list of MAC addresses of previously connected radios.
  List<String> previouslyConnectedRadioMacs() {
    final stored = _broker.getValueDynamic(
      0,
      previouslyConnectedRadiosKey,
      null,
    );
    final result = <String>[];
    if (stored is List) {
      for (final m in stored) {
        if (m is String && m.isNotEmpty) result.add(m.toUpperCase());
      }
    }
    return result;
  }

  /// Adds [macAddress] to the persisted list of previously connected radios.
  void _rememberConnectedRadio(String macAddress) {
    final mac = macAddress.trim().toUpperCase();
    if (mac.isEmpty) return;
    final macs = previouslyConnectedRadioMacs();
    if (macs.contains(mac)) return;
    macs.add(mac);
    _broker.dispatch(
      deviceId: 0,
      name: previouslyConnectedRadiosKey,
      data: macs,
      store: true,
    );
  }

  /// Removes [macAddress] from the persisted list of previously connected radios.
  void _forgetConnectedRadio(String macAddress) {
    final mac = macAddress.trim().toUpperCase();
    if (mac.isEmpty) return;
    final macs = previouslyConnectedRadioMacs();
    if (!macs.remove(mac)) return;
    _broker.dispatch(
      deviceId: 0,
      name: previouslyConnectedRadiosKey,
      data: macs,
      store: true,
    );
  }

  /// Dispose all resources
  Future<void> dispose() async {
    // Cancel transport disconnect watchers.
    for (final sub in _transportSubs.values) {
      await sub.cancel();
    }
    _transportSubs.clear();

    // Dispose Radio instances
    for (final radio in _radioInstances.values) {
      radio.dispose();
    }
    _radioInstances.clear();

    // Dispose BLE transports
    for (final transport in _connectedRadios.values) {
      await transport.disconnect();
      await transport.dispose();
    }
    _connectedRadios.clear();

    // Clear Classic connections (transports already disposed above)
    _classicConnections.clear();

    _broker.dispose();
  }
}

/// BLE implementation of RadioTransport using flutter_blue_plus
class BleRadioTransport implements RadioTransport {
  static const Duration _gattConnectionTimeout = Duration(seconds: 15);
  static const Duration _gattDiscoveryTimeout = Duration(seconds: 15);
  static const Duration _gattReadTimeout = Duration(seconds: 5);
  static const Duration _gattCleanupTimeout = Duration(seconds: 5);

  final _stateController = StreamController<TransportState>.broadcast();
  final _dataController = StreamController<Uint8List>.broadcast();
  final _scanController = StreamController<DiscoveredDevice>.broadcast();
  final bool webFastMode;

  /// Broker used to surface connection diagnostics in the Debug tab in addition
  /// to the console.
  final DataBrokerClient _broker = DataBrokerClient();
  final BleWriteQueue _txWriteQueue = BleWriteQueue();

  TransportState _state = TransportState.disconnected;
  DiscoveredDevice? _connectedDevice;
  BluetoothDevice? _bleDevice;
  BluetoothCharacteristic? _txCharacteristic;
  BluetoothCharacteristic? _altTxCharacteristic;
  BluetoothCharacteristic? _rxCharacteristic;
  StreamSubscription<List<int>>? _notifySubscription;
  StreamSubscription<BluetoothConnectionState>? _connectionSubscription;
  Future<void>? _disconnectFuture;
  Timer? _rxPollTimer;
  Timer? _notifyRetryTimer;
  bool _rxPollInFlight = false;
  int _gattGeneration = 0;
  final Map<String, List<int>> _lastPolledByChar = {};
  int _rxTraceCount = 0;
  int _txTraceCount = 0;
  bool _usingReferenceWebProfile = false;

  BleRadioTransport({this.webFastMode = false});

  // Nordic UART Service UUIDs (commonly used by radio devices)
  static const String _nordicUartServiceUuid =
      '6e400001-b5a3-f393-e0a9-e50e24dcca9e';
  static const String _nordicUartTxCharUuid =
      '6e400002-b5a3-f393-e0a9-e50e24dcca9e';
  static const String _nordicUartRxCharUuid =
      '6e400003-b5a3-f393-e0a9-e50e24dcca9e';

  // Alternative SPP-like UUIDs that some radios use
  static const String _sppServiceUuid = '00001101-0000-1000-8000-00805f9b34fb';

  // Benshi / UV-PRO style radio control service. The HT exposes a "write"
  // characteristic (commands TO the radio = our TX) and an "indicate"
  // characteristic (notifications FROM the radio = our RX).
  static const String _btRadioServiceUuid =
      '00001100-d102-11e1-9b23-00025b00a5a5';
  static const String _btRadioWriteCharUuid =
      '00001101-d102-11e1-9b23-00025b00a5a5';
  static const String _btRadioAltWriteCharUuid =
      '00001103-d102-11e1-9b23-00025b00a5a5';
  static const String _btRadioIndicateCharUuid =
      '00001102-d102-11e1-9b23-00025b00a5a5';

  @override
  TransportState get state => _state;

  @override
  Stream<TransportState> get stateStream => _stateController.stream;

  @override
  Stream<Uint8List> get dataStream => _dataController.stream;

  @override
  Stream<DiscoveredDevice> get scanStream => _scanController.stream;

  @override
  DiscoveredDevice? get connectedDevice => _connectedDevice;

  @override
  Future<void> startScan({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    try {
      await FlutterBluePlus.startScan(
        timeout: timeout,
        withServices: kIsWeb ? kRadioBleControlServices : const [],
        webOptionalServices: kRadioBleOptionalServices,
      );

      FlutterBluePlus.scanResults.listen((results) {
        for (final result in results) {
          final name = result.device.platformName.isNotEmpty
              ? result.device.platformName
              : result.advertisementData.advName;

          if (name.isEmpty) continue;

          final device = DiscoveredDevice(
            id: result.device.remoteId.str,
            name: name,
            type: BluetoothType.ble,
            rssi: result.rssi,
            serviceUuids: result.advertisementData.serviceUuids
                .map((g) => g.str)
                .toList(),
          );

          _scanController.add(device);
        }
      });
    } catch (e) {
      debugPrint('BleRadioTransport: Error starting scan: $e');
    }
  }

  @override
  Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
  }

  /// Logs an informational diagnostic to the console only.
  ///
  /// These verbose BLE connection diagnostics are intentionally kept out of
  /// the user-facing Debug tab to avoid cluttering it (especially on web).
  void _logInfo(String msg) {
    debugPrint('BleRadioTransport: $msg');
  }

  /// Logs an error diagnostic both to the console and the Debug tab.
  void _logError(String msg) {
    debugPrint('BleRadioTransport: $msg');
    _broker.logError('[BLE] $msg');
  }

  void _emitRxData(List<int> data) {
    if (data.isEmpty) return;
    _dataController.add(Uint8List.fromList(data));
  }

  // ignore: unused_element
  Future<void> _tryRearmWebNotify() async {
    if (webFastMode) {
      // Disabled in web fast mode to keep command path free of background BLE operations.
      return;
    }

    final rx = _rxCharacteristic;
    if (!kIsWeb || rx == null || _state != TransportState.connected) return;
    try {
      await rx.setNotifyValue(true, timeout: 3);
      _notifyRetryTimer?.cancel();
      _logInfo(
        'Web notify recovery succeeded; using notifications/indications.',
      );
    } catch (_) {
      // Keep retry timer running while connected.
    }
  }

  Future<void> _readAssistAfterTx() async {
    if (webFastMode) {
      // Disabled in web fast mode to avoid read/write contention on web BLE.
      return;
    }

    if (!kIsWeb || _state != TransportState.connected) {
      return;
    }

    final rx = _rxCharacteristic;
    if (rx == null || !rx.properties.read || _rxPollInFlight) return;
    final generation = _gattGeneration;
    _rxPollInFlight = true;
    try {
      final data = await _readCharacteristic(rx);
      if (data.isEmpty) return;
      final key = rx.uuid.toString().toLowerCase();
      final last = _lastPolledByChar[key];
      if (last != null && _listEquals(last, data)) return;
      _lastPolledByChar[key] = List<int>.from(data);
      _emitRxData(data);
    } catch (_) {
      // Ignore; periodic polling continues.
    } finally {
      if (generation == _gattGeneration) _rxPollInFlight = false;
    }
  }

  void _startRxPolling() {
    final candidates = <BluetoothCharacteristic>[];
    if (_rxCharacteristic != null && _rxCharacteristic!.properties.read) {
      candidates.add(_rxCharacteristic!);
    }
    if (_txCharacteristic != null && _txCharacteristic!.properties.read) {
      final txUuid = _txCharacteristic!.uuid.toString().toLowerCase();
      final exists = candidates.any(
        (c) => c.uuid.toString().toLowerCase() == txUuid,
      );
      if (!exists && !_usingReferenceWebProfile) {
        candidates.add(_txCharacteristic!);
      }
    }
    if (_altTxCharacteristic != null && _altTxCharacteristic!.properties.read) {
      final altUuid = _altTxCharacteristic!.uuid.toString().toLowerCase();
      final exists = candidates.any(
        (c) => c.uuid.toString().toLowerCase() == altUuid,
      );
      if (!exists && !_usingReferenceWebProfile) {
        candidates.add(_altTxCharacteristic!);
      }
    }

    if (candidates.isEmpty) {
      _logInfo(
        'No readable characteristic available; polling fallback unavailable.',
      );
      return;
    }

    final pollIntervalMs = kIsWeb
        ? (_usingReferenceWebProfile ? 80 : 120)
        : 200;
    _rxPollTimer?.cancel();
    _rxPollTimer = Timer.periodic(Duration(milliseconds: pollIntervalMs), (
      _,
    ) async {
      if (_rxPollInFlight || _state != TransportState.connected) return;
      final generation = _gattGeneration;
      _rxPollInFlight = true;
      try {
        for (final characteristic in candidates) {
          if (generation != _gattGeneration ||
              _state != TransportState.connected) {
            break;
          }
          final data = await _readCharacteristic(characteristic);
          if (generation != _gattGeneration) break;
          if (data.isEmpty) continue;

          final key = characteristic.uuid.toString().toLowerCase();
          // Avoid dispatching duplicates when polling the same last value from
          // a given characteristic.
          final last = _lastPolledByChar[key];
          if (last != null && _listEquals(last, data)) continue;
          _lastPolledByChar[key] = List<int>.from(data);
          if (_rxTraceCount < 12) {
            _rxTraceCount++;
            _logInfo(
              'RX poll[$_rxTraceCount] from $key: ${data.length} byte(s): '
              '${_hexPreview(data)}',
            );
          }
          _emitRxData(data);
        }
      } catch (_) {
        // Ignore transient read failures while the connection stabilizes.
      } finally {
        if (generation == _gattGeneration) _rxPollInFlight = false;
      }
    });
    final uuids = candidates
        .map((c) => c.uuid.toString().toLowerCase())
        .join(', ');
    _logInfo(
      'Receive polling fallback enabled every $pollIntervalMs ms for characteristics: $uuids',
    );
  }

  bool _listEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  String _hexPreview(List<int> data, {int max = 24}) {
    if (data.isEmpty) return '';
    final take = data.length < max ? data.length : max;
    final sb = StringBuffer();
    for (int i = 0; i < take; i++) {
      if (i > 0) sb.write(' ');
      sb.write(data[i].toRadixString(16).padLeft(2, '0').toUpperCase());
    }
    if (data.length > max) sb.write(' ...');
    return sb.toString();
  }

  Future<List<int>> _readCharacteristic(
    BluetoothCharacteristic characteristic,
  ) async {
    final generation = _gattGeneration;
    try {
      final data = await characteristic.read().timeout(_gattReadTimeout);
      if (generation != _gattGeneration) return const <int>[];
      return data;
    } on TimeoutException {
      _logError(
        'Bluetooth characteristic read timed out; resetting the connection to clear pending operations.',
      );
      unawaited(disconnect());
      rethrow;
    }
  }

  @override
  Future<bool> connect(DiscoveredDevice device) => _connect(device);

  Future<List<fbp.BluetoothService>?> _connectGatt(
    BluetoothDevice device,
    int generation, {
    required bool standaloneWeb,
    required void Function() onLinkEstablished,
  }) async {
    for (var attempt = 0; ; attempt++) {
      _logInfo(
        'Establishing GATT connection (timeout: ${_gattConnectionTimeout.inSeconds} seconds)...',
      );
      await device.connect(
        license: License.nonprofit,
        timeout: _gattConnectionTimeout,
        autoConnect: false,
      );
      if (!standaloneWeb) onLinkEstablished();
      if (generation != _gattGeneration) return null;
      _logInfo('GATT connected, discovering services...');

      try {
        return await device.discoverServices().timeout(
          _gattDiscoveryTimeout,
          onTimeout: () => throw TimeoutException(
            'GATT service discovery timed out (${_gattDiscoveryTimeout.inSeconds} seconds)',
          ),
        );
      } on FlutterBluePlusException catch (error) {
        if (standaloneWeb && _isWebGattServiceNotFound(error)) {
          throw const UnsupportedBluetoothRadioException();
        }
        if (!standaloneWeb ||
            attempt != 0 ||
            generation != _gattGeneration ||
            !_isWebGattDiscoveryDisconnect(error)) {
          rethrow;
        }
        _broker.logInfo(
          '[BLE] GATT link dropped during service discovery; retrying once: $error',
        );
        await device.disconnect(timeout: _gattCleanupTimeout.inSeconds);
        await Future<void>.delayed(const Duration(milliseconds: 300));
        if (generation != _gattGeneration) return null;
      }
    }
  }

  Future<bool> _connect(
    DiscoveredDevice device, {
    bool propagateFailure = false,
  }) async {
    if (_state == TransportState.connected ||
        _state == TransportState.connecting ||
        _state == TransportState.disconnecting ||
        _disconnectFuture != null) {
      return false;
    }

    final connectionGeneration = ++_gattGeneration;
    _state = TransportState.connecting;
    _stateController.add(_state);

    _logInfo(
      'Connecting to "${device.name}" (id=${device.id}, type=${device.type.name})...',
    );

    try {
      final bleDevice = _bleDevice = BluetoothDevice.fromId(device.id);
      final standaloneWeb = kIsWeb && !HostBridge.isHosted;
      var gattLinkEstablished = false;

      // Listen for connection state changes
      _connectionSubscription = bleDevice.connectionState.listen((state) {
        _logInfo('Connection state: ${state.name}');
        // flutter_blue_plus can emit the current disconnected state when a
        // listener is first attached. Ignore that initial snapshot until this
        // connection is established. On standalone web the setup owns
        // disconnect/retry until service discovery is complete.
        if (state == BluetoothConnectionState.disconnected &&
            gattLinkEstablished) {
          _handleDisconnect();
        }
      });

      final services = await _connectGatt(
        bleDevice,
        connectionGeneration,
        standaloneWeb: standaloneWeb,
        onLinkEstablished: () => gattLinkEstablished = true,
      );
      if (services == null || connectionGeneration != _gattGeneration) {
        return false;
      }
      gattLinkEstablished = true;
      if (standaloneWeb &&
          !services.any((s) => kRadioBleControlServices.contains(s.uuid))) {
        throw const UnsupportedBluetoothRadioException();
      }
      _logInfo('Discovered ${services.length} service(s).');

      // Find the UART service and characteristics
      bool foundService = false;
      bool foundBtRadioService = false;
      for (final service in services) {
        final serviceUuid = service.uuid.toString().toLowerCase();
        _logInfo(
          'Service $serviceUuid has ${service.characteristics.length} characteristics.',
        );

        if (standaloneWeb && !kRadioBleControlServices.contains(service.uuid)) {
          continue;
        }
        if (serviceUuid == _nordicUartServiceUuid.toLowerCase() ||
            serviceUuid == _sppServiceUuid.toLowerCase() ||
            serviceUuid == _btRadioServiceUuid.toLowerCase()) {
          foundBtRadioService =
              serviceUuid == _btRadioServiceUuid.toLowerCase();
          for (final char in service.characteristics) {
            final charUuid = char.uuid.toString().toLowerCase();
            _logInfo(
              '  char $charUuid '
              '(write=${char.properties.write}, '
              'writeNoResp=${char.properties.writeWithoutResponse}, '
              'read=${char.properties.read}, '
              'notify=${char.properties.notify}, '
              'indicate=${char.properties.indicate})',
            );

            if (charUuid == _nordicUartTxCharUuid.toLowerCase() ||
                charUuid == _btRadioWriteCharUuid.toLowerCase()) {
              _txCharacteristic = char;
            } else if (charUuid == _btRadioAltWriteCharUuid.toLowerCase()) {
              _altTxCharacteristic = char;
            } else if (charUuid == _nordicUartRxCharUuid.toLowerCase() ||
                charUuid == _btRadioIndicateCharUuid.toLowerCase()) {
              _rxCharacteristic = char;
            } else if (char.properties.write ||
                char.properties.writeWithoutResponse) {
              // Fallback: use any writable characteristic for TX
              if (_txCharacteristic == null) {
                _txCharacteristic = char;
              } else {
                _altTxCharacteristic ??= char;
              }
            } else if (char.properties.notify || char.properties.indicate) {
              // Fallback: use any notifiable characteristic for RX
              _rxCharacteristic ??= char;
            }
          }
          foundService = true;
          break;
        }
      }

      // If no UART service found, try to find any suitable characteristics
      if (!foundService) {
        _logInfo(
          'No Nordic UART / SPP service found; scanning all services for '
          'usable characteristics...',
        );
        for (final service in services) {
          for (final char in service.characteristics) {
            if (_txCharacteristic == null &&
                (char.properties.write ||
                    char.properties.writeWithoutResponse)) {
              if (_txCharacteristic == null) {
                _txCharacteristic = char;
              } else {
                _altTxCharacteristic ??= char;
              }
            }
            if (_rxCharacteristic == null &&
                (char.properties.notify || char.properties.indicate)) {
              _rxCharacteristic = char;
            }
          }
        }
      }

      if (_txCharacteristic == null) {
        _logError(
          'No writable characteristic found; cannot use this device as a '
          'radio transport.',
        );
        await disconnect();
        return false;
      }
      _logInfo(
        'Using TX ${_txCharacteristic!.uuid.toString().toLowerCase()}'
        '${_altTxCharacteristic != null ? ', alternate TX=${_altTxCharacteristic!.uuid.toString().toLowerCase()}' : ''}'
        '${_rxCharacteristic != null ? ', receive RX=${_rxCharacteristic!.uuid.toString().toLowerCase()}' : ' (no receive/notify characteristic)'}.',
      );

      _usingReferenceWebProfile =
          kIsWeb &&
          foundBtRadioService &&
          _txCharacteristic!.uuid.toString().toLowerCase() ==
              _btRadioWriteCharUuid.toLowerCase() &&
          _rxCharacteristic != null &&
          _rxCharacteristic!.uuid.toString().toLowerCase() ==
              _btRadioIndicateCharUuid.toLowerCase();
      if (_usingReferenceWebProfile) {
        _logInfo(
          'Web reference profile active: TX=$_btRadioWriteCharUuid '
          'RX=$_btRadioIndicateCharUuid',
        );
      }

      // Set up notifications for RX characteristic
      if (_rxCharacteristic != null) {
        // Subscribe first so values are not missed if they arrive immediately
        // after the CCCD change.
        // Some Windows Bluetooth stacks may deliver notifications already
        // queued when the old GATT link was torn down. Discard events from
        // that generation after a reconnect.
        _notifySubscription = listenWithGenerationGuard(
          _rxCharacteristic!.onValueReceived,
          generation: connectionGeneration,
          currentGeneration: () => _gattGeneration,
          onData: _emitRxData,
        );

        try {
          await _rxCharacteristic!.setNotifyValue(
            true,
            timeout: kIsWeb ? 3 : 15,
          );
          _logInfo('RX notifications/indications enabled.');
        } catch (e) {
          if (kIsWeb) {
            // Web Bluetooth can time out on setNotifyValue for some
            // indicate-only radios even though the link is otherwise usable.
            _logInfo(
              'RX notify setup timed out on web; continuing with '
              'read-poll fallback. Error: $e',
            );
            if (webFastMode) {
              // In fast mode, avoid background BLE operations that delay user commands.
            } else {
              _startRxPolling();
              _notifyRetryTimer?.cancel();
              _notifyRetryTimer = Timer.periodic(const Duration(seconds: 3), (
                _,
              ) {
                _tryRearmWebNotify();
              });
            }
          } else {
            rethrow;
          }
        }
      }

      _connectedDevice = device;
      if (connectionGeneration != _gattGeneration) {
        _connectedDevice = null;
        return false;
      }
      _state = TransportState.connected;
      _stateController.add(_state);

      _logInfo('Connected to ${device.name}');
      return true;
    } catch (e, stack) {
      // Surface the error type as well as the message: on the web, GATT
      // failures such as "NetworkError: Unsupported device" come back as
      // opaque strings, so the runtime type helps narrow down the cause.
      _logError(
        'Error connecting to "${device.name}" (id=${device.id}): '
        '$e (type: ${e.runtimeType})',
      );
      await disconnect();
      debugPrint('BLE radio transport: connection stack:\n$stack');
      if (propagateFailure) rethrow;
      return false;
    }
  }

  void _handleDisconnect() {
    if (_state == TransportState.disconnected && _bleDevice == null) return;

    _txWriteQueue.cancelPending();
    _gattGeneration++;
    _rxPollInFlight = false;
    _state = TransportState.disconnected;
    _connectedDevice = null;
    final device = _bleDevice;
    _bleDevice = null;
    _txCharacteristic = null;
    _altTxCharacteristic = null;
    _rxCharacteristic = null;
    _rxPollTimer?.cancel();
    _rxPollTimer = null;
    _notifyRetryTimer?.cancel();
    _notifyRetryTimer = null;
    _lastPolledByChar.clear();
    _rxTraceCount = 0;
    _txTraceCount = 0;
    _usingReferenceWebProfile = false;
    final notifySubscription = _notifySubscription;
    _notifySubscription = null;
    if (notifySubscription != null) {
      unawaited(notifySubscription.cancel().catchError((Object _) {}));
    }
    final connectionSubscription = _connectionSubscription;
    _connectionSubscription = null;
    if (connectionSubscription != null) {
      unawaited(connectionSubscription.cancel().catchError((Object _) {}));
    }
    if (device != null) {
      unawaited(
        device.disconnect().timeout(_gattCleanupTimeout).catchError((
          Object error,
        ) {
          _logError('Bluetooth connection cleanup failed or timed out: $error');
        }),
      );
    }
    _stateController.add(_state);
  }

  @override
  Future<void> disconnect() {
    final existing = _disconnectFuture;
    if (existing != null) return existing;

    late final Future<void> pending;
    pending = _disconnectImpl().whenComplete(() {
      if (identical(_disconnectFuture, pending)) _disconnectFuture = null;
    });
    _disconnectFuture = pending;
    return pending;
  }

  Future<void> _disconnectImpl() async {
    if (_state == TransportState.disconnected &&
        _bleDevice == null &&
        _notifySubscription == null &&
        _connectionSubscription == null &&
        _rxPollTimer == null &&
        _notifyRetryTimer == null) {
      return;
    }

    _txWriteQueue.cancelPending();
    _gattGeneration++;
    _rxPollInFlight = false;
    final disconnectGeneration = _gattGeneration;
    _state = TransportState.disconnecting;
    _stateController.add(_state);

    final notifySubscription = _notifySubscription;
    _notifySubscription = null;
    try {
      await notifySubscription?.cancel().timeout(_gattCleanupTimeout);
    } catch (e) {
      _logError('Failed to cancel the Bluetooth receive subscription: $e');
    }

    _rxPollTimer?.cancel();
    _rxPollTimer = null;
    _notifyRetryTimer?.cancel();
    _notifyRetryTimer = null;
    _lastPolledByChar.clear();
    _rxTraceCount = 0;
    _txTraceCount = 0;
    _usingReferenceWebProfile = false;

    final connectionSubscription = _connectionSubscription;
    _connectionSubscription = null;
    try {
      await connectionSubscription?.cancel().timeout(_gattCleanupTimeout);
    } catch (e) {
      _logError(
        'Failed to cancel the Bluetooth connection-state subscription: $e',
      );
    }

    final device = _bleDevice;
    _bleDevice = null;
    try {
      await device?.disconnect().timeout(_gattCleanupTimeout);
    } catch (e) {
      _logError('Bluetooth disconnect failed or timed out: $e');
    }

    if (disconnectGeneration != _gattGeneration) return;

    _connectedDevice = null;
    _txCharacteristic = null;
    _altTxCharacteristic = null;
    _rxCharacteristic = null;

    _state = TransportState.disconnected;
    _stateController.add(_state);
  }

  @override
  Future<bool> send(Uint8List data) async {
    if (_state != TransportState.connected || _txCharacteristic == null) {
      _logError('Bluetooth is not connected; the new frame was not sent.');
      return false;
    }
    final frame = Uint8List.fromList(data);
    try {
      final sent = await _txWriteQueue.enqueue(
        () => _sendQueued(frame),
        weight: frame.length,
      );
      return sent;
    } on BleWriteQueueFullException catch (error) {
      _logError('$error; frame not sent. Retry when the queue has recovered.');
      return false;
    }
  }

  Future<bool> _sendQueued(Uint8List data) async {
    if (_state != TransportState.connected || _txCharacteristic == null) {
      return false;
    }

    try {
      final primary = _txCharacteristic!;
      await primary.write(
        data.toList(),
        withoutResponse:
            !primary.properties.write &&
            primary.properties.writeWithoutResponse,
        timeout: 15,
      );
      await _readAssistAfterTx();

      // Web BLE radios may expose two writable characteristics where only one
      // actually processes control commands. Mirror writes to improve
      // compatibility while probing the active endpoint.
      if (kIsWeb &&
          !_usingReferenceWebProfile &&
          _altTxCharacteristic != null) {
        final alt = _altTxCharacteristic!;
        try {
          if (_txTraceCount < 20) {
            _txTraceCount++;
            _logInfo(
              'TX[$_txTraceCount] mirror -> ${alt.uuid.toString().toLowerCase()} '
              '${data.length} byte(s): ${_hexPreview(data)}',
            );
          }
          await alt.write(
            data.toList(),
            withoutResponse:
                !alt.properties.write && alt.properties.writeWithoutResponse,
            timeout: 15,
          );
        } catch (_) {
          // Ignore bootstrap mirror failures; primary write already succeeded.
        }
      }
      return true;
    } catch (e1) {
      final fallback = _altTxCharacteristic;
      if (fallback != null) {
        try {
          _logInfo(
            'Primary TX write failed (${_txCharacteristic!.uuid.toString().toLowerCase()}); '
            'retrying on ALT-TX ${fallback.uuid.toString().toLowerCase()}.',
          );
          await fallback.write(
            data.toList(),
            withoutResponse:
                !fallback.properties.write &&
                fallback.properties.writeWithoutResponse,
            timeout: 15,
          );
          await _readAssistAfterTx();
          final oldPrimary = _txCharacteristic;
          _txCharacteristic = fallback;
          _altTxCharacteristic = oldPrimary;
          return true;
        } catch (e2) {
          _logError(
            'Bluetooth write failed on both characteristics (primary: $e1; alternate: $e2)',
          );
          return false;
        }
      }
      _logError('Bluetooth send failed: $e1');
      return false;
    }
  }

  @override
  Future<int> requestMtu(int mtu) async {
    if (_bleDevice == null) return 20;

    try {
      return await _bleDevice!.requestMtu(mtu).timeout(_gattCleanupTimeout);
    } catch (e) {
      _logError('Bluetooth MTU request failed or timed out: $e');
      if (e is TimeoutException) unawaited(disconnect());
      return 20;
    }
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _stateController.close();
    await _dataController.close();
    await _scanController.close();
  }
}
