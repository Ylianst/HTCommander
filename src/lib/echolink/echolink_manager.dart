/*
Copyright 2026 Ylian Saint-Hilaire

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

   http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
*/

//
// echolink_manager.dart - Wires the internet-only EchoLink radio (device 200)
// into the running application.
//
// This is the main-isolate glue that the unit-tested [EchoLinkClient] leaves
// out: it constructs the real dart:io network, reads the EchoLink settings,
// exposes UI commands over the Data Broker, plays received audio through the
// shared PCM player and re-emits it as AudioData* events so the existing
// CommsHandler records + transcribes it, and turns outgoing TransmitVoicePCM
// into GSM voice frames.
//
// EchoLink is deliberately NOT a physical radio: it is never added to device
// 1's `ConnectedRadios` aggregate (so the data tabs never target it) and never
// participates in the radio lock mechanism. Availability is advertised on its
// own device-1 `EchoLinkAvailable` flag so the radio panel can list it in the
// radio switcher.
//

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../radio/pcm_player.dart';
import '../services/data_broker_client.dart';
import '../utils/pcm_sample_queue.dart';
import 'echolink_client.dart';
import 'echolink_data_packet.dart';
import 'echolink_directory.dart';
import 'echolink_network.dart';
import 'echolink_network_io.dart';
import 'echolink_proxy.dart';
import 'echolink_proxy_auto_network.dart';
import 'echolink_proxy_network.dart';
import 'echolink_station.dart';

/// Owns the [EchoLinkClient] and bridges it to the app's Data Broker, audio
/// player and voice pipeline. Registered as a Data Broker handler in `main()`
/// on platforms with a dart:io audio + socket stack (desktop / mobile).
class EchoLinkManager {
  EchoLinkManager();

  /// DataBroker key (device 0, persisted) holding the last EchoLink channel the
  /// user was connected to, so it can be auto-reconnected on the next launch.
  static const String lastEchoLinkStationKey = 'LastEchoLinkStation';

  /// DataBroker key (device 0, persisted) recording whether the user had
  /// EchoLink online (connected as a radio) when the app last closed. Mirrors
  /// the Bluetooth radios' auto-reconnect behaviour: EchoLink goes online again
  /// on the next launch only when it was online before.
  static const String echoLinkWasOnlineKey = 'EchoLinkWasOnline';

  /// App audio sample rate (matches the radio audio engine / CommsHandler).
  static const int _appSampleRate = 32000;

  /// Received-audio run is considered finished after this much silence, so the
  /// recorder / speech-to-text engine gets discrete transmissions instead of
  /// one endless run for the whole QSO.
  static const int _rxRunEndMs = 400;

  final DataBrokerClient _broker = DataBrokerClient();

  EchoLinkClient? _client;
  bool _initialized = false;
  bool _opened = false;
  bool _reconciling = false;
  // Signature of the transport config the live client was opened with. When the
  // proxy settings change, this differs from the desired signature and the
  // client is torn down and reopened so the change takes effect immediately.
  String? _appliedNetworkKey;

  // Last station-info text surfaced to the Debug tab, to avoid re-logging the
  // identical roster a conference resends every few seconds.
  String? _lastStationInfo;

  // --- Received-audio playback + re-dispatch -------------------------------
  final PcmPlayer _player = PcmPlayer();
  bool _playerReady = false;
  // Guards against opening the one native audio device more than once: while an
  // initialization is in progress this holds its future so concurrent callers
  // await it instead of calling setup()/start() again (see [_initPlayer]).
  Future<void>? _playerInitFuture;
  int _bufferedFrames = 0;
  // Match NativePcmOutput's 800 ms queue on Windows.
  static final int _maxBufferedFrames = Platform.isWindows
      ? _appSampleRate * 800 ~/ 1000
      : _appSampleRate;
  bool _inRxRun = false;
  Timer? _rxEndTimer;
  int _rxRunStartMs = 0;

  // Device ID of the radio selected (preferred) in the main form, published on
  // DataBroker device 1. EchoLink audio still records/transcribes regardless,
  // but is only fed to the shared output device when EchoLink is the selected
  // device, so only one source is heard at a time.
  int _selectedRadioDeviceId = -1;

  // --- Transmit (app -> EchoLink) ------------------------------------------
  // Voice stays at the 32 kHz app rate; the GSM codec resamples to/from 8 kHz
  // internally (natively where available).
  // Mirrors the radio's transmit indicator: true while we are sending voice.
  bool _txActive = false;
  // Real-time pacing of outgoing voice. Morse/TTS hand us the whole multi-second
  // PCM blob at once; sending every GSM packet immediately blasts a 4 s stream
  // in ~1 ms, overflowing the receiver's jitter buffer (the far end -- e.g. the
  // EchoTest server -- then drops the whole over). Instead we queue the 32 kHz
  // samples and emit exactly one 80 ms packet per timer tick, so the stream
  // leaves at real time like a live microphone would.
  final PcmSampleQueue _txPaceQueue = PcmSampleQueue();
  Timer? _txPaceTimer;
  // Set once a burst has no more audio coming (PTT release / one-shot end
  // marker); the pacer flushes the remainder and finalizes when the queue runs
  // out.
  bool _txEnding = false;
  // Consecutive ticks with no full packet available; used to auto-finalize a
  // blob that never sent an explicit end marker (e.g. spoken text).
  int _txIdleTicks = 0;
  static const int _txPacketSamples = 2560; // 80 ms at 32 kHz
  static const int _txPacketMs = 80;
  static const int _txIdleFinalizeTicks = 13; // ~1 s of silence ends the burst
  // Per-transmission byte counter, logged at the end so the Debug tab can
  // confirm voice packets actually reached the EchoLink server.
  int _txBytesSent = 0;
  bool _txHadAudio = false;

  /// Subscribes to settings + UI commands and opens the client if a callsign is
  /// configured. Safe to call once.
  void init() {
    if (_initialized) return;
    _initialized = true;

    // UI commands, all addressed to the EchoLink device.
    _broker.subscribe(
      deviceId: echoLinkDeviceId,
      name: 'EchoLinkGoOnline',
      callback: _onGoOnline,
    );
    _broker.subscribe(
      deviceId: echoLinkDeviceId,
      name: 'EchoLinkGoOffline',
      callback: _onGoOffline,
    );
    _broker.subscribe(
      deviceId: echoLinkDeviceId,
      name: 'EchoLinkRefreshStations',
      callback: _onRefreshStations,
    );
    _broker.subscribe(
      deviceId: echoLinkDeviceId,
      name: 'EchoLinkConnect',
      callback: _onConnect,
    );
    _broker.subscribe(
      deviceId: echoLinkDeviceId,
      name: 'EchoLinkDisconnect',
      callback: _onDisconnect,
    );

    // Outgoing text chat typed in the Comms tab while an EchoLink QSO is up.
    _broker.subscribe(
      deviceId: echoLinkDeviceId,
      name: 'Chat',
      callback: _onChat,
    );

    // Outgoing voice PCM (PTT / spoken text / Morse / DTMF) targeted at the
    // EchoLink device by the Comms tab and CommsHandler.
    _broker.subscribe(
      deviceId: echoLinkDeviceId,
      name: 'TransmitVoicePCM',
      callback: _onTransmitVoicePcm,
    );

    // Clear any stale channel roster/info when a QSO ends (the client publishes
    // ConnectedStation=null on disconnect / remote BYE while staying online).
    _broker.subscribe(
      deviceId: echoLinkDeviceId,
      name: 'ConnectedStation',
      callback: _onConnectedStationChanged,
    );

    // Re-check when the callsign or EchoLink password is (un)configured. Both
    // must be set for EchoLink to be enabled; clearing either disables it.
    _broker.subscribe(
      deviceId: 0,
      name: 'CallSign',
      callback: (_, _, _) => unawaited(_reconcile()),
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'EchoLinkPassword',
      callback: (_, _, _) => unawaited(_reconcile()),
    );

    // Re-open the client when the proxy transport settings change so switching
    // between direct and proxy (or editing the proxy host/port/password) takes
    // effect immediately rather than only on the next launch.
    for (final String key in const <String>[
      'EchoLinkProxyEnabled',
      'EchoLinkProxyAuto',
      'EchoLinkProxyHost',
      'EchoLinkProxyPort',
      'EchoLinkProxyPassword',
    ]) {
      _broker.subscribe(
        deviceId: 0,
        name: key,
        callback: (_, _, _) => unawaited(_reconcile()),
      );
    }

    // Track which device is selected in the main form so EchoLink audio only
    // reaches the shared output device while EchoLink is the selected device.
    _broker.subscribe(
      deviceId: 1,
      name: 'SelectedRadioDeviceId',
      callback: _onSelectedRadioChanged,
    );
    _selectedRadioDeviceId =
        _broker.getValue<int>(1, 'SelectedRadioDeviceId', -1) ?? -1;

    unawaited(_reconcile());
  }

  /// Enables or disables EchoLink to match the current settings. EchoLink is
  /// enabled only when both a callsign and a non-blank EchoLink password are
  /// configured; otherwise the client is closed and the feature is hidden (the
  /// app shows a "Disconnected" radio instead). Location is read when the client
  /// is opened; changing it later takes effect on the next open.
  Future<void> _reconcile() async {
    if (_reconciling) return;
    _reconciling = true;
    try {
      final String callsign =
          (_broker.getValue<String>(0, 'CallSign', '') ?? '')
              .trim()
              .toUpperCase();
      final String password =
          (_broker.getValue<String>(0, 'EchoLinkPassword', '') ?? '').trim();
      final bool shouldEnable = callsign.isNotEmpty && password.isNotEmpty;

      if (!shouldEnable) {
        // Missing callsign or password: tear down any live client and hide it.
        if (_client != null || _opened) {
          await _closeClient();
          _broker.logInfo('[EchoLink] Disabled (callsign/password cleared)');
        }
        _publishAvailable(false);
        return;
      }

      // Determine the desired transport (direct or proxy) from settings.
      final bool proxyEnabled =
          (_broker.getValue<int>(0, 'EchoLinkProxyEnabled', 0) ?? 0) == 1;
      final bool proxyAuto =
          (_broker.getValue<int>(0, 'EchoLinkProxyAuto', 1) ?? 1) == 1;
      final String proxyHost =
          (_broker.getValue<String>(0, 'EchoLinkProxyHost', '') ?? '').trim();
      final int proxyPort =
          _broker.getValue<int>(
            0,
            'EchoLinkProxyPort',
            echoLinkProxyDefaultPort,
          ) ??
          echoLinkProxyDefaultPort;
      final String proxyPassword =
          (_broker.getValue<String>(0, 'EchoLinkProxyPassword', '') ?? '')
              .trim();
      // Auto mode picks a public proxy on its own; manual mode needs a host.
      final bool useAutoProxy = proxyEnabled && proxyAuto;
      final bool useManualProxy =
          proxyEnabled && !proxyAuto && proxyHost.isNotEmpty;
      final String networkKey = useAutoProxy
          ? 'proxy-auto'
          : useManualProxy
          ? 'proxy:$proxyHost:$proxyPort:$proxyPassword'
          : 'direct';

      if (_opened) {
        // Already enabled; reopen only if the transport config changed.
        if (networkKey == _appliedNetworkKey) return;
        await _closeClient();
        _broker.logInfo('[EchoLink] Reopening for transport change');
      }

      final String location =
          _broker.getValue<String>(0, 'EchoLinkLocation', '') ?? '';

      final EchoLinkNetwork network = useAutoProxy
          ? (AutoEchoLinkProxyNetwork(
              callsign: callsign,
              password: proxyPassword.isEmpty
                  ? echoLinkProxyPublicPassword
                  : proxyPassword,
            )..onDiagnostic = _onDiagnostic)
          : useManualProxy
          ? EchoLinkProxyNetwork(
              proxyHost: proxyHost,
              proxyPort: proxyPort,
              callsign: callsign,
              password: proxyPassword.isEmpty
                  ? echoLinkProxyPublicPassword
                  : proxyPassword,
            )
          : DartIoEchoLinkNetwork();

      final EchoLinkClient client =
          EchoLinkClient(
              localCallsign: callsign,
              localPassword: password,
              localInfo: location,
              network: network,
              sampleRate: _appSampleRate,
            )
            ..onAudio = _onRxAudio
            ..onChat = _onRxChat
            ..onInfo = _onRxInfo
            ..onDiagnostic = _onDiagnostic
            ..onStateChanged = _onClientStateChanged;

      _client = client;
      try {
        await client.open();
        _opened = true;
        _appliedNetworkKey = networkKey;
        _publishAvailable(true);
        _broker.logInfo(
          '[EchoLink] Client opened for $callsign'
          '${useAutoProxy
              ? ' via automatic public proxy'
              : useManualProxy
              ? ' via proxy $proxyHost:$proxyPort'
              : ''}',
        );
        // Restore the previous session: go online (and reconnect the QSO
        // channel) if EchoLink was online when the app last closed.
        unawaited(_maybeAutoReconnectStation());
      } catch (e) {
        _client = null;
        _appliedNetworkKey = null;
        _publishAvailable(false);
        _broker.logError('[EchoLink] Failed to open client: $e');
      }
    } finally {
      _reconciling = false;
    }
  }

  /// Tears down the live client (disconnecting any QSO), releases the audio
  /// device and resets the published EchoLink state so the panel clears.
  Future<void> _closeClient() async {
    final EchoLinkClient? client = _client;
    _client = null;
    _opened = false;
    _appliedNetworkKey = null;
    _endRxRun();
    _stopTxPacing();
    _setTxActive(false);
    try {
      await client?.close();
    } catch (_) {}
    // Wait for any in-flight player initialization to settle so we don't leave a
    // half-opened native audio device (or release it while setup() is running).
    final Future<void>? initInFlight = _playerInitFuture;
    if (initInFlight != null) {
      try {
        await initInFlight;
      } catch (_) {}
    }
    if (_playerReady) {
      try {
        await _player.release();
      } catch (_) {}
      _playerReady = false;
      _bufferedFrames = 0;
    }
    // Reset the device-200 state so any stale online/QSO/list indicators clear.
    // Stored (retained) to overwrite the values the client published.
    _broker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'State',
      data: 'Disconnected',
      store: true,
    );
    _broker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'ConnectedStation',
      data: null,
      store: true,
    );
    _broker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'StationInfo',
      data: '',
      store: true,
    );
    _lastStationInfo = null;
    _broker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'StationList',
      data: const <Object?>[],
      store: true,
    );
  }

  /// Restores EchoLink's connection state from the previous session. When the
  /// user had EchoLink online (connected as a radio) at last close, it registers
  /// with the directory (central) server again. If a QSO channel was also stored
  /// it looks that station up in the fresh directory listing (its address may
  /// have changed) and reconnects to it. A no-op when EchoLink was offline and
  /// nothing was stored.
  Future<void> _maybeAutoReconnectStation() async {
    final EchoLinkClient? client = _client;
    if (client == null) return;

    final bool wasOnline =
        _broker.getValue<bool>(0, echoLinkWasOnlineKey, false) ?? false;

    final Object? stored = _broker.getValueDynamic(
      0,
      lastEchoLinkStationKey,
      null,
    );
    final StationData? target = stored is Map ? _stationFromMap(stored) : null;
    final bool hasStation =
        target != null && (target.callsign.isNotEmpty || target.id != 0);

    // Nothing to restore: EchoLink was offline and no channel was stored.
    if (!wasOnline && !hasStation) return;

    try {
      // Connect to the central (directory) server first.
      await client.goOnline();
      final DirectoryListing listing = await client.refreshStations();

      // If no QSO channel was stored, going online is all that is needed.
      if (!hasStation) return;

      // Resolve the current address from the fresh directory: EchoLink node
      // addresses change, so the stored IP may be stale.
      StationData? match;
      for (final StationData s in listing.all) {
        final bool sameId = target.id != 0 && s.id == target.id;
        final bool sameCall =
            target.callsign.isNotEmpty &&
            s.callsign.toUpperCase() == target.callsign.toUpperCase();
        if (sameId || sameCall) {
          match = s;
          break;
        }
      }

      final StationData connectTarget = (match != null && match.ip.isNotEmpty)
          ? match
          : target;
      if (connectTarget.ip.isEmpty) {
        _broker.logInfo(
          '[EchoLink] Auto-reconnect: ${target.callsign} not in directory',
        );
        return;
      }

      _broker.logInfo(
        '[EchoLink] Auto-reconnecting to ${connectTarget.callsign}...',
      );
      client.connectTo(connectTarget);
    } catch (e) {
      _broker.logError('[EchoLink] Auto-reconnect failed: $e');
    }
  }

  /// Advertises whether EchoLink is available so the radio panel can list it in
  /// the radio switcher. Kept separate from `ConnectedRadios` on purpose. Stored
  /// (retained) so components that subscribe after startup still see it.
  void _publishAvailable(bool available) {
    _broker.dispatch(
      deviceId: 1,
      name: 'EchoLinkAvailable',
      data: available,
      store: true,
    );
  }

  // --- UI command handlers -------------------------------------------------

  void _onGoOnline(int deviceId, String name, Object? data) {
    final EchoLinkClient? client = _client;
    if (client == null) return;
    // Remember that EchoLink is online so it is auto-reconnected on next launch
    // (mirrors the Bluetooth radios' previously-connected list).
    _broker.dispatch(
      deviceId: 0,
      name: echoLinkWasOnlineKey,
      data: true,
      store: true,
    );
    unawaited(() async {
      try {
        await client.goOnline();
        await client.refreshStations();
      } catch (e) {
        _broker.logError('[EchoLink] Go online failed: $e');
      }
    }());
  }

  void _onGoOffline(int deviceId, String name, Object? data) {
    final EchoLinkClient? client = _client;
    if (client == null) return;
    // Going offline is an explicit user disconnect from the EchoLink server:
    // forget the channel so it is not auto-reconnected on the next launch, and
    // record that EchoLink is no longer online.
    _broker.dispatch(
      deviceId: 0,
      name: lastEchoLinkStationKey,
      data: null,
      store: true,
    );
    _broker.dispatch(
      deviceId: 0,
      name: echoLinkWasOnlineKey,
      data: false,
      store: true,
    );
    unawaited(() async {
      try {
        client.disconnect();
        await client.goOnline(status: DirectoryStatus.offline);
      } catch (e) {
        _broker.logError('[EchoLink] Go offline failed: $e');
      }
    }());
  }

  void _onRefreshStations(int deviceId, String name, Object? data) {
    final EchoLinkClient? client = _client;
    if (client == null) return;
    unawaited(() async {
      try {
        await client.refreshStations();
      } catch (e) {
        _broker.logError('[EchoLink] Refresh stations failed: $e');
      }
    }());
  }

  void _onConnect(int deviceId, String name, Object? data) {
    final EchoLinkClient? client = _client;
    if (client == null || data is! Map) return;
    final StationData station = _stationFromMap(data);
    if (station.ip.isEmpty) {
      _broker.logError('[EchoLink] Cannot connect: station has no address');
      return;
    }
    // If already connecting to or in a QSO with another station, tear down the
    // current connection before connecting to the newly selected one.
    if (client.state == EchoLinkClientState.connecting ||
        client.state == EchoLinkClientState.inQso) {
      client.disconnect();
    }
    client.connectTo(station);
  }

  void _onDisconnect(int deviceId, String name, Object? data) {
    // Explicit user disconnect: forget the channel so it is not auto-reconnected
    // on the next launch.
    _broker.dispatch(
      deviceId: 0,
      name: lastEchoLinkStationKey,
      data: null,
      store: true,
    );
    _client?.disconnect();
  }

  // --- Text chat -----------------------------------------------------------

  /// Sends a text chat message typed in the Comms tab over the active QSO and
  /// echoes it locally so the sender sees their own message in the history.
  void _onChat(int deviceId, String name, Object? data) {
    final EchoLinkClient? client = _client;
    if (client == null) return;
    final String text = (data is String ? data : '').trim();
    if (text.isEmpty) return;
    if (client.state != EchoLinkClientState.inQso) return;
    client.sendChat(text);
    final String callsign = (_broker.getValue<String>(0, 'CallSign', '') ?? '')
        .trim()
        .toUpperCase();
    _dispatchChatText(text, source: callsign, isReceived: false);
  }

  /// Handles a chat message received from the remote station and adds it to the
  /// Comms tab history.
  void _onRxChat(EchoLinkChat chat) {
    final String text = chat.message.trim();
    if (text.isEmpty) return;
    _dispatchChatText(text, source: chat.callsign, isReceived: true);
  }

  /// Surfaces the client's inbound-packet diagnostics in the Debug tab so the
  /// user can confirm UDP packets are flowing back from the connected station
  /// (or see when they are arriving from an unexpected address).
  void _onDiagnostic(String message) {
    _broker.logInfo('[EchoLink] $message');
  }

  /// Handles a station-info text message received from the connected node.
  ///
  /// For a conference (a `*NODE*` channel) this text is the live roster of
  /// currently connected stations and, on many conference bridges, an
  /// indication of who is transmitting; for a plain link/repeater it is the
  /// node's status/description. Publishes it (retained) as the device-200
  /// `StationInfo` value so the UI can display it, and echoes it to the Debug
  /// tab whenever it changes (conferences resend it periodically).
  void _onRxInfo(String info) {
    final String text = info.trim();
    _broker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'StationInfo',
      data: text,
      store: true,
    );
    if (text.isNotEmpty && text != _lastStationInfo) {
      _lastStationInfo = text;
      _broker.logInfo('[EchoLink] Channel information:\n$text');
    }
  }

  /// Clears the retained channel info when the active QSO ends so a stale roster
  /// is not left showing after disconnecting from a conference.
  void _onConnectedStationChanged(int deviceId, String name, Object? data) {
    if (data is Map) {
      // A QSO with a station was successfully established: remember it (device
      // 0, persisted) so it can be auto-reconnected on the next app launch. Not
      // cleared on a remote BYE / app close - only on an explicit user
      // disconnect - so reopening the app reconnects to the same channel.
      _broker.dispatch(
        deviceId: 0,
        name: lastEchoLinkStationKey,
        data: Map<String, Object?>.from(data),
        store: true,
      );
      return;
    }
    if (data != null) return;
    if (_lastStationInfo == null) return;
    _lastStationInfo = null;
    _broker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'StationInfo',
      data: '',
      store: true,
    );
  }

  /// Tracks the main form's preferred-device selection. When it moves away from
  /// EchoLink, drop any playback backlog so switching sources is clean.
  void _onSelectedRadioChanged(int deviceId, String name, Object? data) {
    if (data is! int) return;
    if (data == _selectedRadioDeviceId) return;
    _selectedRadioDeviceId = data;
    if (_selectedRadioDeviceId >= 0 &&
        _selectedRadioDeviceId != echoLinkDeviceId) {
      _bufferedFrames = 0;
    }
  }

  /// Dispatches an EchoLink chat message (sent or received) as an `EchoLinkChat`
  /// event. The CommsHandler records it in the persisted decoded-text history so
  /// it survives restarts, and re-emits a `TextReady` event so the Comms tab
  /// renders it as a chat bubble (received or transmitted).
  void _dispatchChatText(
    String text, {
    required String source,
    required bool isReceived,
  }) {
    _broker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'EchoLinkChat',
      data: <String, Object?>{
        'text': text,
        'channel': '',
        'time': DateTime.now().millisecondsSinceEpoch,
        'completed': true,
        'isReceived': isReceived,
        'encoding': 'EchoLink',
        'latitude': 0,
        'longitude': 0,
        'source': source,
        'destination': null,
        'filename': null,
        'duration': 0,
      },
      store: false,
    );
  }

  static StationData _stationFromMap(Map data) {
    StationStatus status = StationStatus.unknown;
    final Object? s = data['Status'] ?? data['status'];
    if (s is String) {
      status = StationStatus.values.firstWhere(
        (v) => v.name == s,
        orElse: () => StationStatus.unknown,
      );
    }
    return StationData(
      callsign: (data['Callsign'] ?? data['callsign'] ?? '') as String,
      description: (data['Description'] ?? data['description'] ?? '') as String,
      status: status,
      time: (data['Time'] ?? data['time'] ?? '') as String,
      id: (data['Id'] ?? data['id'] ?? 0) as int,
      ip: (data['Ip'] ?? data['ip'] ?? '') as String,
    );
  }

  // --- Received audio ------------------------------------------------------

  /// Pre-warms the playback device as soon as a QSO is connecting/connected so
  /// the output stream is already running before the first inbound voice packet
  /// arrives. Opening the device lazily on that first packet (in [_playPcm])
  /// swallows its start-up ramp, which drops the first received-audio burst --
  /// e.g. the EchoTest server's first echo is never heard, but the second is.
  /// Mirrors the warm-microphone approach used for push-to-talk.
  void _onClientStateChanged(EchoLinkClientState state) {
    if (state != EchoLinkClientState.connecting &&
        state != EchoLinkClientState.inQso) {
      return;
    }
    if (_playerReady) return;
    if (_selectedRadioDeviceId >= 0 &&
        _selectedRadioDeviceId != echoLinkDeviceId) {
      return;
    }
    unawaited(_initPlayer());
  }

  /// Called with 80 ms of decoded audio at the 32 kHz app rate for each
  /// received voice packet. Plays it and re-emits it as an AudioData* run so
  /// the CommsHandler records + transcribes it.
  void _onRxAudio(Int16List pcm32) {
    if (pcm32.isEmpty) return;

    unawaited(_playPcm(pcm32));
    _publishRxLevel(pcm32);

    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    if (!_inRxRun) {
      _inRxRun = true;
      _rxRunStartMs = nowMs;
      _broker.dispatch(
        deviceId: echoLinkDeviceId,
        name: 'AudioDataStart',
        data: <String, Object?>{
          'startTime': _rxRunStartMs,
          'channelName': _rxChannelName(),
          'transmit': false,
          'muted': false,
          'usage': null,
        },
        store: false,
      );
    }

    final Uint8List bytes = pcm32.buffer.asUint8List(
      pcm32.offsetInBytes,
      pcm32.lengthInBytes,
    );
    _broker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'AudioDataAvailable',
      data: <String, Object?>{
        'data': bytes,
        'offset': 0,
        'length': bytes.length,
        'channelName': _rxChannelName(),
        'transmit': false,
        'muted': false,
        'audioRunStartTime': _rxRunStartMs,
        'usage': null,
      },
      store: false,
    );

    _rxEndTimer?.cancel();
    _rxEndTimer = Timer(const Duration(milliseconds: _rxRunEndMs), _endRxRun);
  }

  void _endRxRun() {
    _rxEndTimer?.cancel();
    _rxEndTimer = null;
    if (!_inRxRun) return;
    _inRxRun = false;
    _broker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'AudioDataEnd',
      data: <String, Object?>{
        'startTime': _rxRunStartMs,
        'transmit': false,
        'usage': null,
      },
      store: false,
    );
    // Drop the receive-level meter back to zero.
    _broker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'RxLevel',
      data: 0.0,
      store: false,
    );
  }

  /// Publishes a 0..1 receive-level (peak amplitude) so the panel can show an
  /// RSSI-style green bar that rises while audio is being received.
  void _publishRxLevel(Int16List pcm) {
    int peak = 0;
    for (final s in pcm) {
      final int a = s < 0 ? -s : s;
      if (a > peak) peak = a;
    }
    final double level = (peak / 32768.0).clamp(0.0, 1.0);
    _broker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'RxLevel',
      data: level,
      store: false,
    );
  }

  String _rxChannelName() => _client?.connectedStation?.callsign ?? 'EchoLink';

  Future<void> _playPcm(Int16List pcm) async {
    // Only play when EchoLink is the device selected in the main form. When
    // nothing is selected yet (-1), audio is allowed. Reception, recording and
    // transcription continue regardless via the AudioData* dispatches above.
    if (_selectedRadioDeviceId >= 0 &&
        _selectedRadioDeviceId != echoLinkDeviceId) {
      return;
    }
    if (!_playerReady) {
      await _initPlayer();
      if (!_playerReady) return;
    }
    // Drop excess speaker audio before feeding it to the native queue.
    if (_bufferedFrames + pcm.length > _maxBufferedFrames) return;
    _bufferedFrames += pcm.length;
    try {
      await _player.feed(pcm);
    } on PlatformException catch (e) {
      _broker.logError('[EchoLink] PCM player feed failed: $e');
    }
  }

  Future<void> _initPlayer() async {
    if (_playerReady) return;
    // Single-flight: `_onRxAudio` fires `unawaited(_playPcm(...))` for every
    // received voice packet, and a distant/busy node delivers several 80 ms
    // packets in a burst (high latency batches them). Without this guard each
    // of those concurrent calls would see `_playerReady == false` and run
    // `setup()`/`start()` on the same native PcmPlayer again -- concurrent
    // audio-device initialization deadlocks the backend and freezes the whole
    // app. Reuse the in-flight init instead of starting a second one.
    final Future<void>? inFlight = _playerInitFuture;
    if (inFlight != null) {
      await inFlight;
      return;
    }
    final Future<void> init = _doInitPlayer();
    _playerInitFuture = init;
    try {
      await init;
    } finally {
      _playerInitFuture = null;
    }
  }

  Future<void> _doInitPlayer() async {
    try {
      await _player.setLogLevelError();
      await _player.setup(sampleRate: _appSampleRate, channelCount: 1);
      await _player.setFeedThreshold(_appSampleRate ~/ 8);
      _player.setFeedCallback((remaining) => _bufferedFrames = remaining);
      _player.start();
      _playerReady = true;
    } catch (e) {
      _broker.logError('[EchoLink] PCM player init failed: $e');
    }
  }

  // --- Transmit audio ------------------------------------------------------

  /// Queues outgoing 32 kHz voice PCM (PTT / spoken text / Morse / DTMF) for
  /// real-time paced transmission. `{hold: false}` without data marks the end
  /// of a push-to-talk burst.
  void _onTransmitVoicePcm(int deviceId, String name, Object? data) {
    if (data is! Map) return;
    final bool hold = (data['hold'] ?? data['Hold']) as bool? ?? true;
    final Object? bytes = data['data'] ?? data['Data'];
    if (bytes is! Uint8List) {
      // End-of-transmission marker: let the pacer drain the remaining queue,
      // flush the trailing partial and finalize the burst.
      if (!hold) {
        _txEnding = true;
        _ensureTxPacing();
      }
      return;
    }
    if (_client == null) return;

    final Int16List pcm32 = _int16FromBytes(bytes);
    if (pcm32.isNotEmpty) {
      // Copy: the queue takes ownership and the broker buffer may be reused.
      _txPaceQueue.add(Int16List.fromList(pcm32));
      _txHadAudio = true;
      _setTxActive(true);
    }
    if (!hold) _txEnding = true;
    _ensureTxPacing();
  }

  /// Starts the real-time send pacer if it is not already running.
  void _ensureTxPacing() {
    if (_txPaceTimer != null) return;
    _txIdleTicks = 0;
    _txPaceTimer = Timer.periodic(
      const Duration(milliseconds: _txPacketMs),
      (_) => _onTxPaceTick(),
    );
  }

  /// Emits at most one 80 ms voice packet per tick so the outgoing stream
  /// leaves at real time instead of in a single burst.
  void _onTxPaceTick() {
    final EchoLinkClient? client = _client;
    if (client == null) {
      _stopTxPacing();
      return;
    }
    if (_txPaceQueue.length >= _txPacketSamples) {
      final Int16List packet = _txPaceQueue.take(_txPacketSamples);
      final int sent = client.sendAudio(packet);
      if (sent > 0 && _txBytesSent == 0) {
        _broker.logInfo(
          '[EchoLink] TX started: transmitting voice to '
          '${client.connectedStation?.callsign ?? '?'}',
        );
      }
      _txBytesSent += sent;
      _txIdleTicks = 0;
      return;
    }
    // Less than a full packet is queued this tick.
    if (_txEnding) {
      _drainPartialAndFinalize(client);
      return;
    }
    // No end marker yet (still streaming or a blob that never sent one): wait a
    // little for more audio, then finalize so the burst does not hang open.
    _txIdleTicks++;
    if (_txIdleTicks >= _txIdleFinalizeTicks) {
      _drainPartialAndFinalize(client);
    }
  }

  /// Sends any trailing partial voice buffer (zero-padded) and ends the burst.
  void _drainPartialAndFinalize(EchoLinkClient client) {
    if (_txPaceQueue.isNotEmpty) {
      _txBytesSent += client.sendAudio(_txPaceQueue.take(_txPaceQueue.length));
    }
    client.flushAudio();
    _stopTxPacing();
    _setTxActive(false);
    _finishTxLog();
  }

  /// Cancels the send pacer and clears any queued burst state.
  void _stopTxPacing() {
    _txPaceTimer?.cancel();
    _txPaceTimer = null;
    _txPaceQueue.clear();
    _txEnding = false;
    _txIdleTicks = 0;
  }

  /// Logs a per-transmission summary so the Debug tab can confirm voice packets
  /// reached the server (or that nothing was sent because we were not in a QSO).
  void _finishTxLog() {
    if (!_txHadAudio) return;
    _broker.logInfo(
      '[EchoLink] Voice transmission ended: sent $_txBytesSent bytes to ${_client?.connectedStation?.callsign ?? '?'}'
      '${_txBytesSent == 0 ? ' (not connected; no data sent)' : ''}',
    );
    _txBytesSent = 0;
    _txHadAudio = false;
  }

  /// Publishes the transmit indicator state (device-200 'TxActive'), only when
  /// it changes, so the panel can show a red bar while transmitting.
  void _setTxActive(bool active) {
    if (active == _txActive) return;
    _txActive = active;
    _broker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'TxActive',
      data: active,
      store: false,
    );
  }

  static Int16List _int16FromBytes(Uint8List bytes) {
    if (bytes.offsetInBytes.isEven && bytes.lengthInBytes.isEven) {
      return bytes.buffer.asInt16List(bytes.offsetInBytes, bytes.length ~/ 2);
    }
    final int count = bytes.length ~/ 2;
    final Int16List out = Int16List(count);
    final ByteData bd = ByteData.sublistView(bytes);
    for (int i = 0; i < count; i++) {
      out[i] = bd.getInt16(i * 2, Endian.little);
    }
    return out;
  }

  /// Releases sockets and the audio device.
  Future<void> dispose() async {
    _rxEndTimer?.cancel();
    _stopTxPacing();
    _broker.dispose();
    try {
      await _client?.close();
    } catch (_) {}
    if (_playerReady) {
      try {
        await _player.release();
      } catch (_) {}
      _playerReady = false;
    }
  }
}
