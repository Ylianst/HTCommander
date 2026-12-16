/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../models/station_info.dart';
import '../radio/ax25_address.dart';
import '../radio/ax25_session.dart';
import '../radio/radio.dart';
import '../radio/utils.dart';
import '../services/data_broker.dart';
import '../services/data_broker_client.dart';
import '../services/notification_service.dart';
import '../utils/station_channel_resolver.dart';
import 'mail_store.dart';
import 'winlink_mail.dart';
import 'winlink_proposal.dart';
import 'winlink_utils.dart';

enum WinlinkTransportType { x25, tcp, xara }

enum WinlinkConnectionState {
  disconnected,
  connected,
  connecting,
  disconnecting,
}

/// Holds a single debug traffic entry.
class WinlinkDebugEntry {
  WinlinkDebugEntry({
    required this.address,
    required this.outgoing,
    required this.data,
    this.isStateMessage = false,
  });

  final String address;
  final bool outgoing;
  final String data;
  final bool isStateMessage;

  Map<String, dynamic> toJson() => {
    'address': address,
    'outgoing': outgoing,
    'data': data,
    'isStateMessage': isStateMessage,
  };

  factory WinlinkDebugEntry.fromJson(Map<String, dynamic> json) =>
      WinlinkDebugEntry(
        address: json['address'] as String? ?? '',
        outgoing: json['outgoing'] as bool? ?? false,
        data: json['data'] as String? ?? '',
        isStateMessage: json['isStateMessage'] as bool? ?? false,
      );
}

/// The Winlink B2F protocol client. Supports both TCP (telnet to a CMS server)
/// and X25 (AX.25 session over radio) transports.
class WinlinkClient {
  WinlinkClient({Duration? tcpConnectTimeout})
    : _tcpConnectTimeout = tcpConnectTimeout ?? const Duration(seconds: 20) {
    _broker = DataBrokerClient();

    // Subscribe to broker events to start syncing
    _broker.subscribe(
      deviceId: 1,
      name: 'WinlinkSync',
      callback: _onWinlinkSync,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'WinlinkDisconnect',
      callback: _onWinlinkDisconnect,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'WinlinkDebugClear',
      callback: _onWinlinkDebugClearHistory,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'WinlinkDebugHistoryRequest',
      callback: _onWinlinkDebugHistoryRequest,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'ConnectedRadios',
      callback: _onConnectedRadios,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'XaraEvent',
      callback: _onXaraEvent,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'XaraDataReceived',
      callback: _onXaraData,
    );
  }

  final Duration _tcpConnectTimeout;

  late DataBrokerClient _broker;
  WinlinkTransportType _transportType = WinlinkTransportType.tcp;
  Map<String, Object?> _sessionState = <String, Object?>{};
  bool _disposed = false;

  // TCP specific fields
  Socket? _tcpSocket;
  StreamSubscription<Uint8List>? _tcpSubscription;
  bool _tcpRunning = false;
  String _remoteAddress = '';
  WinlinkConnectionState _currentState = WinlinkConnectionState.disconnected;

  // TCP retry tracking. server.winlink.org is a load-balanced pool whose
  // instances sometimes accept a connection and then drop it before sending
  // the callsign prompt. Retry a few times in that case (matches Pat/RMS).
  String _tcpServer = '';
  int _tcpPort = 0;
  bool _tcpUseTls = true;
  bool _sessionDataReceived = false;
  bool _userDisconnect = false;
  int _tcpRetryCount = 0;
  static const int _maxTcpRetries = 3;
  static const Duration _tcpRetryDelay = Duration(seconds: 2);

  // Radio lock fields for X25 transport
  int _lockedRadioId = -1;
  int _radioLockId = 0;

  // AX25Session for X25 transport
  AX25Session? _ax25Session;
  bool _pendingDisconnect = false;

  // XARA transport: lock wait, connect and disconnect watchdogs.
  Timer? _xaraTimer;
  Object? _xaraLevel;
  static const Duration _xaraLockWait = Duration(seconds: 15);
  static const Duration _xaraConnectLimit = Duration(seconds: 120);
  static const Duration _xaraDisconnectLimit = Duration(seconds: 30);

  // Debug traffic history buffer (last 1000 entries)
  static const int _maxDebugHistorySize = 1000;
  final List<WinlinkDebugEntry> _debugHistory = <WinlinkDebugEntry>[];

  void _onWinlinkSync(int deviceId, String name, Object? data) {
    if (_disposed) return;

    // Ignore if we are already busy (not disconnected)
    if (_currentState != WinlinkConnectionState.disconnected) return;

    // A new attempt replaces the error shown for the previous one.
    _broker.dispatch(deviceId: 1, name: 'WinlinkLastError', data: null);

    // Start sync - data should contain server info or radio/station info
    // Expected for TCP: { Server: "server.winlink.org", Port: 8772, UseTls: true }
    // Expected for Radio: { RadioId: int, Station: StationInfo }
    if (data is! Map) return;

    final server = data['Server'] as String?;

    if (server != null && server.isNotEmpty) {
      // TCP/Internet sync
      final port = (data['Port'] as int?) ?? 8772;
      final useTls = (data['UseTls'] as bool?) ?? true;

      _broker.logInfo(
        '[WinlinkClient] Starting TCP sync to $server:$port (TLS: $useTls)',
      );
      _transportType = WinlinkTransportType.tcp;
      // Fresh user-initiated connection: reset retry tracking.
      _tcpRetryCount = 0;
      _userDisconnect = false;
      unawaited(connectTcp(server, port, useTls: useTls));
    } else {
      // X25/Radio sync - check for RadioId and Station
      final radioId = data['RadioId'] as int?;
      final stationObj = data['Station'];

      if (radioId != null && stationObj is StationInfo) {
        _broker.logInfo(
          '[WinlinkClient] Starting X25 sync via radio $radioId to ${stationObj.callsign}',
        );
        _startRadioSync(radioId, stationObj);
      } else {
        _broker.logInfo('[WinlinkClient] Legacy X25 connection mode');
        _transportType = WinlinkTransportType.x25;
      }
    }
  }

  /// Starts a Winlink sync using a radio with the specified station. Locks the
  /// radio and begins the X25 connection process.
  void _startRadioSync(int radioId, StationInfo station) {
    if (radioId <= 0) return;
    final useXara =
        station.terminalProtocol.isXara ||
        station.modem.toUpperCase() == 'XARA';

    final resolution = resolveStationChannel(_broker, radioId, station);
    if ((station.channel.isEmpty && station.frequencyHz <= 0) ||
        resolution.isError) {
      _broker.logError(
        '[WinlinkClient] Station tuning could not be resolved on radio $radioId',
      );
      _errorMessage('Channel "${station.channel}" not found on the radio.');
      return;
    }
    final targetRegion = resolution.regionId;
    final channelId = resolution.channelId;
    final channelName = resolution.channelName;

    _broker.logInfo(
      '[WinlinkClient] Locking radio $radioId for Winlink, channel '
      '${channelId >= 0 ? channelId : channelName}, region $targetRegion',
    );

    // Store the radio for later unlock
    _lockedRadioId = radioId;

    // Lock the radio to Winlink usage, carrying the contact's modem so the
    // radio uses it for the duration of the lock without touching the global
    // software modem setting. 'Hardware' maps to the radio's built-in TNC.
    final lockData = SetLockData(
      usage: 'Winlink',
      regionId: targetRegion,
      channelId: channelId,
      channelName: channelName,
      frequencyHz: resolution.frequencyHz,
      modem: useXara ? 'XARA' : station.modem,
      xaraWide: station.terminalProtocol.isXara
          ? station.terminalProtocol == TerminalProtocol.xaraWide
          : null,
    );
    _broker.dispatch(
      deviceId: radioId,
      name: 'SetLock',
      data: lockData,
      store: false,
    );
    final lock = _broker.getValue<Map<String, dynamic>>(radioId, 'LockState');
    _radioLockId = lock?['usage'] == 'Winlink'
        ? (lock?['lockId'] as int? ?? 0)
        : 0;

    // Clear debug history for new session
    _broker.dispatch(
      deviceId: 1,
      name: 'WinlinkDebugClear',
      data: true,
      store: false,
    );

    if (useXara) {
      _transportType = WinlinkTransportType.xara;
      _startXara(radioId, station);
      return;
    }

    // Set up X25 transport
    _transportType = WinlinkTransportType.x25;

    _stateMessage('Connecting to ${station.callsign} via radio...');

    // Initialize the AX25Session and start the connection
    _initializeAX25Session(radioId, station);
  }

  /// Initializes an AX25Session and starts connecting to the station.
  void _initializeAX25Session(int radioId, StationInfo station) {
    // Dispose any existing session
    _disposeAX25Session();

    // Get our callsign from settings
    final myCallsign =
        _broker.getValue<String>(0, 'CallSign', 'N0CALL') ?? 'N0CALL';
    final useStationId =
        (_broker.getValue<int>(0, 'WinlinkUseStationId', 0) ?? 0) == 1;
    final myStationId = useStationId
        ? (_broker.getValue<int>(0, 'StationId', 0) ?? 0)
        : 0;

    // Parse the destination callsign
    String destCallsign;
    int destStationId;
    final destParsed = RadioUtils.parseCallsignWithId(station.callsign);
    if (destParsed == null) {
      destCallsign = station.callsign;
      destStationId = 0;
    } else {
      destCallsign = destParsed.callsign;
      destStationId = destParsed.stationId;
    }

    _broker.logInfo(
      '[WinlinkClient] Initializing AX25Session: $myCallsign-$myStationId -> $destCallsign-$destStationId',
    );

    // Create the session
    final session = AX25Session(radioId);
    session.callSignOverride = myCallsign;
    session.stationIdOverride = myStationId;
    // Outgoing client: fall silent once the link is torn down so we don't keep
    // answering the peer's retransmitted DISC after the radio is unlocked.
    session.acceptIncoming = false;

    // Subscribe to session events
    session.onStateChanged = _onAX25SessionStateChanged;
    session.onDataReceived = _onAX25SessionDataReceived;
    session.onError = _onAX25SessionError;
    _ax25Session = session;

    // Create addresses: destination, source
    final destAddress = AX25Address.getAddress(destCallsign, destStationId);
    final srcAddress = AX25Address.getAddress(myCallsign, myStationId);
    if (destAddress == null || srcAddress == null) {
      _broker.logError('[WinlinkClient] Failed to build AX25 addresses');
      _errorMessage('Invalid callsign for AX25 session.');
      return;
    }
    // Optional digipeater path (e.g. "RELAY-1,WIDE1-1") to reach the station
    // through one or more gateways. Invalid entries were rejected at
    // contact-edit time, so a null here just means no path.
    final digipeaters = AX25Address.parsePath(station.ax25Path) ?? const [];
    final addresses = <AX25Address>[destAddress, srcAddress, ...digipeaters];

    // Start the connection
    session.connect(addresses);
  }

  /// Disposes the current AX25Session and cleans up resources.
  void _disposeAX25Session() {
    final session = _ax25Session;
    if (session != null) {
      _broker.logInfo('[WinlinkClient] Disposing AX25Session');

      // Unsubscribe from events
      session.onStateChanged = null;
      session.onDataReceived = null;
      session.onError = null;

      // Disconnect if connected
      if (session.currentState == AX25ConnectionState.connected ||
          session.currentState == AX25ConnectionState.connecting) {
        session.disconnect();
      }

      // Dispose the session
      session.dispose();
      _ax25Session = null;
    }
  }

  void _onAX25SessionStateChanged(
    AX25Session sender,
    AX25ConnectionState state,
  ) {
    _broker.logInfo(
      '[WinlinkClient] AX.25 session state changed: ${_stateLabel(state)}',
    );

    switch (state) {
      case AX25ConnectionState.connected:
        final addresses = sender.addresses;
        if (addresses != null && addresses.isNotEmpty) {
          _remoteAddress = addresses[0].toString();
        }
        _setConnectionState(WinlinkConnectionState.connected);
        break;
      case AX25ConnectionState.connecting:
        final addresses = sender.addresses;
        if (addresses != null && addresses.isNotEmpty) {
          _remoteAddress = addresses[0].toString();
        }
        _setConnectionState(WinlinkConnectionState.connecting);
        break;
      case AX25ConnectionState.disconnected:
        _pendingDisconnect = false;
        _setConnectionState(WinlinkConnectionState.disconnected);
        _disposeAX25Session();
        break;
      case AX25ConnectionState.disconnecting:
        _setConnectionState(WinlinkConnectionState.disconnecting);
        break;
    }
  }

  void _onAX25SessionDataReceived(AX25Session sender, Uint8List data) {
    if (data.isEmpty) return;

    _broker.logInfo(
      '[WinlinkClient] AX25Session received ${data.length} bytes',
    );

    // Copy session state from AX25Session
    _sessionState = sender.sessionState;
    final addresses = sender.addresses;
    if (addresses != null && addresses.isNotEmpty) {
      _remoteAddress = addresses[0].toString();
    }

    // Process the received data
    _processStream(data);
  }

  void _onAX25SessionError(AX25Session sender, String error) {
    _broker.logError('[WinlinkClient] AX25Session error: $error');
    // Suppress error reporting while the session is being disconnected. Tearing
    // down a session that has not fully connected (e.g. the user hit Cancel
    // during "Connecting...") legitimately produces "Not connected" errors that
    // should not be surfaced to the user.
    if (_pendingDisconnect ||
        _userDisconnect ||
        _currentState == WinlinkConnectionState.disconnecting ||
        _currentState == WinlinkConnectionState.disconnected) {
      return;
    }
    _errorMessage('Session error: $error');
  }

  /// Unlocks the radio that was locked for Winlink usage.
  void _unlockRadio() {
    if (_lockedRadioId > 0) {
      _broker.logInfo('[WinlinkClient] Unlocking radio $_lockedRadioId');
      final unlockData = SetUnlockData(usage: 'Winlink');
      _broker.dispatch(
        deviceId: _lockedRadioId,
        name: 'SetUnlock',
        data: unlockData,
        store: false,
      );
      _lockedRadioId = -1;
      _radioLockId = 0;
    }
  }

  void _onWinlinkDisconnect(int deviceId, String name, Object? data) {
    if (_disposed) return;

    _broker.logInfo(
      '[WinlinkClient] Disconnect requested, transport: ${_transportType.name}',
    );

    // User-initiated disconnect: do not auto-retry.
    _userDisconnect = true;
    _disconnectTransport();
  }

  void _disconnectTransport() {
    switch (_transportType) {
      case WinlinkTransportType.tcp:
        disconnectTcp();
      case WinlinkTransportType.x25:
        _disconnectX25();
      case WinlinkTransportType.xara:
        _disconnectXara();
    }
  }

  // ---------------------------------------------------------------------------
  // XARA transport
  // ---------------------------------------------------------------------------

  /// Connects through the XARA software modem once the radio lock (which forces
  /// the XARA modem on [radioId]) is in place.
  void _startXara(int radioId, StationInfo station) {
    _userDisconnect = false;
    _pendingDisconnect = false;
    _sessionState = <String, Object?>{};
    _remoteAddress = station.callsign.trim().toUpperCase();
    if (!(_broker.getValue<bool>(radioId, 'AudioState', false) ?? false)) {
      _errorMessage('Enable the radio audio to use XARA.');
      _unlockRadio();
      return;
    }
    final path = AX25Address.parsePath(station.ax25Path);
    if (path == null || path.length > 2) {
      _errorMessage('XARA requires a valid path with up to two digipeaters.');
      _unlockRadio();
      return;
    }
    final vias = path.map((address) => address.toString()).toList();
    _setConnectionState(WinlinkConnectionState.connecting);
    _stateMessage('Connecting to $_remoteAddress via XARA...');

    final DateTime lockDeadline = DateTime.now().add(_xaraLockWait);
    _xaraTimer?.cancel();
    _xaraTimer = Timer.periodic(const Duration(milliseconds: 200), (Timer t) {
      if (_disposed || _currentState != WinlinkConnectionState.connecting) {
        t.cancel();
        return;
      }
      if (_winlinkLockApplied(radioId)) {
        t.cancel();
        _broker.logInfo(
          '[WinlinkClient] XARA connect to $_remoteAddress via radio $radioId',
        );
        _broker.dispatch(
          deviceId: radioId,
          name: 'XaraConnect',
          data: <String, Object?>{'Remote': _remoteAddress, 'Vias': vias},
          store: false,
        );
        _xaraTimer = Timer(_xaraConnectLimit, () {
          if (_currentState != WinlinkConnectionState.connecting) return;
          _errorMessage('No answer from $_remoteAddress over XARA.');
          _broker.dispatch(
            deviceId: radioId,
            name: 'XaraAbort',
            data: null,
            store: false,
          );
          _finishXara();
        });
      } else if (DateTime.now().isAfter(lockDeadline)) {
        t.cancel();
        _errorMessage('Could not switch the radio to the Winlink channel.');
        _finishXara();
      }
    });
  }

  bool _winlinkLockApplied(int radioId) {
    final Object? lock = _broker.getValue<Object>(radioId, 'LockState', null);
    if (lock is! Map) return false;
    final bool locked =
        (lock['isLocked'] ?? lock['IsLocked']) as bool? ?? false;
    final Object? usage = lock['usage'] ?? lock['Usage'];
    return locked && usage == 'Winlink';
  }

  void _onXaraEvent(int deviceId, String name, Object? data) {
    if (_disposed || _transportType != WinlinkTransportType.xara) return;
    if (deviceId != _lockedRadioId || data is! Map) return;
    switch (data['evt']) {
      case 'connected':
        _xaraTimer?.cancel();
        _xaraLevel = null;
        _sessionState = <String, Object?>{};
        _setConnectionState(WinlinkConnectionState.connected);
      case 'timedOut':
      case 'unableToConnect':
        if (_currentState == WinlinkConnectionState.connecting &&
            !_userDisconnect) {
          _errorMessage('No answer from $_remoteAddress over XARA.');
        } else if (_currentState == WinlinkConnectionState.connected) {
          _errorMessage('XARA link to $_remoteAddress timed out.');
        }
        _finishXara();
      case 'disconnected':
        _finishXara();
      case 'bitrate':
        final Object? level = data['level'];
        if (data['tx'] == false &&
            level != _xaraLevel &&
            _currentState == WinlinkConnectionState.connected) {
          _xaraLevel = level;
          _stateMessage('XARA level $level, ${data['bps']} bps');
        }
    }
  }

  void _onXaraData(int deviceId, String name, Object? data) {
    if (_disposed || _transportType != WinlinkTransportType.xara) return;
    if (deviceId != _lockedRadioId || data is! Uint8List || data.isEmpty) {
      return;
    }
    _processStream(data);
  }

  void _sendXaraBytes(Uint8List data) {
    if (_currentState != WinlinkConnectionState.connected ||
        _lockedRadioId <= 0) {
      _broker.logError('[WinlinkClient] XARA send failed: not connected');
      return;
    }
    _broker.dispatch(
      deviceId: _lockedRadioId,
      name: 'XaraSend',
      data: data,
      store: false,
    );
  }

  void _disconnectXara() {
    if (_pendingDisconnect) return;
    if (_currentState == WinlinkConnectionState.disconnected) return;
    final int radioId = _lockedRadioId;
    if (radioId <= 0) {
      _finishXara();
      return;
    }
    _pendingDisconnect = true;
    _setConnectionState(WinlinkConnectionState.disconnecting);
    _broker.dispatch(
      deviceId: radioId,
      name: 'XaraDisconnect',
      data: null,
      store: false,
    );
    _xaraTimer?.cancel();
    _xaraTimer = Timer(_xaraDisconnectLimit, () {
      _broker.dispatch(
        deviceId: radioId,
        name: 'XaraAbort',
        data: null,
        store: false,
      );
      _finishXara();
    });
  }

  void _finishXara() {
    _xaraTimer?.cancel();
    _xaraTimer = null;
    _pendingDisconnect = false;
    if (_currentState == WinlinkConnectionState.disconnected) {
      _unlockRadio();
    } else {
      _setConnectionState(WinlinkConnectionState.disconnected);
    }
  }

  /// Disconnects the X25/AX25 session.
  void _disconnectX25() {
    final session = _ax25Session;
    if (session == null) return;

    // If we're already waiting for disconnect to complete, don't do anything
    if (_pendingDisconnect) return;

    _broker.logInfo('[WinlinkClient] Disconnecting X25 session');

    if (session.currentState == AX25ConnectionState.connected ||
        session.currentState == AX25ConnectionState.connecting) {
      _pendingDisconnect = true;
      session.disconnect();
    } else {
      _disposeAX25Session();
      _setConnectionState(WinlinkConnectionState.disconnected);
    }
  }

  /// Handles the loss of the radio that is currently locked for a Winlink X25
  /// session. If the locked radio is no longer in the connected list, tear the
  /// session down so the UI does not remain stuck on "Connecting...".
  void _onConnectedRadios(int deviceId, String name, Object? data) {
    if (_disposed) return;

    // Only relevant while a radio-based session is active.
    if (_transportType == WinlinkTransportType.tcp || _lockedRadioId <= 0) {
      return;
    }
    if (_currentState == WinlinkConnectionState.disconnected) return;

    bool stillConnected = false;
    if (data is List) {
      for (final item in data) {
        if (item is! Map) continue;
        final id = item['DeviceId'] ?? item['deviceId'];
        if (id == _lockedRadioId) {
          stillConnected = true;
          break;
        }
      }
    }

    if (!stillConnected) {
      _broker.logInfo(
        '[WinlinkClient] Radio $_lockedRadioId disconnected during Winlink; ending the session',
      );
      _userDisconnect = true;
      // The radio is gone, so we cannot cleanly disconnect the AX25 session or
      // unlock the radio; just dispose and reset to disconnected.
      _lockedRadioId = -1;
      _disposeAX25Session();
      _xaraTimer?.cancel();
      _xaraTimer = null;
      _pendingDisconnect = false;
      _errorMessage('Radio disconnected, Winlink session ended.');
      _setConnectionState(WinlinkConnectionState.disconnected);
    }
  }

  void _onWinlinkDebugClearHistory(int deviceId, String name, Object? data) {
    if (_disposed) return;
    _debugHistory.clear();
  }

  void _onWinlinkDebugHistoryRequest(int deviceId, String name, Object? data) {
    if (_disposed) return;
    final historyCopy = List<WinlinkDebugEntry>.from(_debugHistory);
    _broker.dispatch(
      deviceId: 1,
      name: 'WinlinkDebugHistory',
      data: historyCopy,
      store: false,
    );
  }

  void _addToDebugHistory(
    String address,
    bool outgoing,
    String data, {
    bool isStateMessage = false,
  }) {
    if (data.isEmpty) return;
    _debugHistory.add(
      WinlinkDebugEntry(
        address: address,
        outgoing: outgoing,
        data: data,
        isStateMessage: isStateMessage,
      ),
    );
    while (_debugHistory.length > _maxDebugHistorySize) {
      _debugHistory.removeAt(0);
    }
  }

  void _transportSendString(String output) {
    if (output.isEmpty) return;
    final dataStrs = output
        .replaceAll('\r\n', '\r')
        .replaceAll('\n', '\r')
        .split('\r');
    for (final str in dataStrs) {
      if (str.isEmpty) continue;
      final trimmedStr = str.trim();
      _addToDebugHistory(_remoteAddress, true, trimmedStr);
      _broker.dispatch(
        deviceId: 1,
        name: 'WinlinkTraffic',
        data: {'Address': _remoteAddress, 'Outgoing': true, 'Data': trimmedStr},
        store: false,
      );
    }

    if (_transportType == WinlinkTransportType.tcp) {
      _sendTcpString(output);
    } else if (_transportType == WinlinkTransportType.x25) {
      _sendX25String(output);
    } else {
      _sendXaraBytes(Uint8List.fromList(utf8.encode(output)));
    }
  }

  void _transportSendBytes(Uint8List data) {
    if (data.isEmpty) return;
    if (_transportType == WinlinkTransportType.tcp) {
      _sendTcpBytes(data);
    } else if (_transportType == WinlinkTransportType.x25) {
      _sendX25Bytes(data);
    } else {
      _sendXaraBytes(data);
    }
  }

  void _sendX25String(String data) {
    final session = _ax25Session;
    if (session != null &&
        session.currentState == AX25ConnectionState.connected) {
      _broker.logInfo('[WinlinkClient] SendX25 string: ${data.length} chars');
      session.sendString(data);
    } else {
      _broker.logError(
        '[WinlinkClient] AX.25 send failed: session is not connected (state: ${_ax25Session == null ? 'none' : _stateLabel(_ax25Session!.currentState)})',
      );
    }
  }

  void _sendX25Bytes(Uint8List data) {
    final session = _ax25Session;
    if (session != null &&
        session.currentState == AX25ConnectionState.connected) {
      _broker.logInfo('[WinlinkClient] SendX25 binary: ${data.length} bytes');
      session.send(data);
    } else {
      _broker.logError(
        '[WinlinkClient] AX.25 binary send failed: session is not connected (state: ${_ax25Session == null ? 'none' : _stateLabel(_ax25Session!.currentState)})',
      );
    }
  }

  void _sendTcpString(String data) {
    final socket = _tcpSocket;
    if (socket != null && _tcpRunning) {
      try {
        _broker.logInfo(
          '[WinlinkClient] Sending TCP text (${data.length} characters)',
        );
        socket.add(utf8.encode(data));
      } catch (ex) {
        _broker.logError('[WinlinkClient] TCP send error: $ex');
        _errorMessage('TCP Send error: $ex');
        disconnectTcp();
      }
    }
  }

  void _sendTcpBytes(Uint8List data) {
    final socket = _tcpSocket;
    if (socket != null && _tcpRunning) {
      try {
        _broker.logInfo(
          '[WinlinkClient] Sending TCP binary data (${data.length} bytes)',
        );
        socket.add(data);
      } catch (ex) {
        _broker.logError('[WinlinkClient] TCP send error: $ex');
        _errorMessage('TCP Send error: $ex');
        disconnectTcp();
      }
    }
  }

  void _radioStatus(String? msg) {
    if (_lockedRadioId <= 0 ||
        _radioLockId == 0 ||
        _transportType == WinlinkTransportType.tcp) {
      return;
    }
    _broker.dispatch(
      deviceId: _lockedRadioId,
      name: 'SetLockStatus',
      data: SetLockStatusData(
        usage: 'Winlink',
        lockId: _radioLockId,
        text: msg ?? '',
      ),
      store: false,
    );
  }

  void _stateMessage(String? msg) {
    if (msg != null && msg.isNotEmpty) {
      _addToDebugHistory(_remoteAddress, false, msg, isStateMessage: true);
    }
    // Stored so a Mail tab built after the sync started (e.g. one opened by
    // the Map's Sync mail) still shows the status and its Cancel button.
    _broker.dispatch(deviceId: 1, name: 'WinlinkStateMessage', data: msg);
    _radioStatus(msg);
  }

  /// Reports an error condition. The message is recorded in the debug history
  /// and dispatched as a transient state message, but is also dispatched as a
  /// dedicated [WinlinkError] event so that the UI can show it persistently
  /// (with a dismiss button) instead of having it cleared when the session
  /// disconnects.
  void _errorMessage(String msg) {
    if (msg.isNotEmpty) {
      _addToDebugHistory(_remoteAddress, false, msg, isStateMessage: true);
    }
    _broker.dispatch(deviceId: 1, name: 'WinlinkStateMessage', data: msg);
    _radioStatus(msg);
    _broker.dispatch(
      deviceId: 1,
      name: 'WinlinkError',
      data: msg,
      store: false,
    );
    // Stored copy for the Mail tab, which may be built only after the error
    // (e.g. a sync started from the Map); cleared on dismiss or a new sync.
    _broker.dispatch(deviceId: 1, name: 'WinlinkLastError', data: msg);
    // Without a session nothing else clears the status, which would leave the
    // Mail tab showing a busy status line after e.g. a failed XARA start.
    if (_currentState == WinlinkConnectionState.disconnected) {
      _stateMessage(null);
    }
  }

  void _setConnectionState(WinlinkConnectionState state) {
    if (state != _currentState) {
      _broker.logInfo(
        '[WinlinkClient] Connection state: ${_connectionStateLabel(_currentState)} -> ${_connectionStateLabel(state)}',
      );
      _currentState = state;
      _processTransportStateChange(state);

      _broker.dispatch(
        deviceId: 1,
        name: 'WinlinkConnectionState',
        data: state.name.toUpperCase(),
        store: false,
      );

      final isBusy = state != WinlinkConnectionState.disconnected;
      // Stored so UIs built later (e.g. the map's Sync mail button) know a
      // session is already running.
      _broker.dispatch(deviceId: 1, name: 'WinlinkBusy', data: isBusy);

      if (state == WinlinkConnectionState.disconnected) {
        _sessionState.clear();
        _remoteAddress = '';
        _unlockRadio();
      }
    }
  }

  static String _connectionStateLabel(WinlinkConnectionState state) {
    switch (state) {
      case WinlinkConnectionState.disconnected:
        return 'Disconnected';
      case WinlinkConnectionState.connecting:
        return 'Connecting';
      case WinlinkConnectionState.connected:
        return 'Connected';
      case WinlinkConnectionState.disconnecting:
        return 'Disconnecting';
    }
  }

  static String _stateLabel(AX25ConnectionState state) {
    switch (state) {
      case AX25ConnectionState.disconnected:
        return 'Disconnected';
      case AX25ConnectionState.connected:
        return 'Connected';
      case AX25ConnectionState.connecting:
        return 'Connecting';
      case AX25ConnectionState.disconnecting:
        return 'Disconnecting';
    }
  }

  /// Connects to a Winlink CMS server over TCP (optionally TLS).
  Future<bool> connectTcp(
    String server,
    int port, {
    bool useTls = false,
  }) async {
    if (_transportType != WinlinkTransportType.tcp) {
      _broker.logError(
        '[WinlinkClient] ConnectTcp called with wrong transport type: ${_transportType.name}',
      );
      _errorMessage(
        'Error: Cannot use TCP connection with X25 transport type.',
      );
      return false;
    }

    if (_currentState != WinlinkConnectionState.disconnected) {
      _broker.logError(
        '[WinlinkClient] ConnectTcp called while not disconnected: ${_currentState.name}',
      );
      _errorMessage('Error: Already connected or connecting.');
      return false;
    }

    try {
      _setConnectionState(WinlinkConnectionState.connecting);
      _remoteAddress = '$server:$port';
      _tcpServer = server;
      _tcpPort = port;
      _tcpUseTls = useTls;
      _sessionDataReceived = false;

      _broker.dispatch(
        deviceId: 1,
        name: 'WinlinkDebugClear',
        data: true,
        store: false,
      );

      _broker.logInfo('[WinlinkClient] Connecting TCP to $server:$port');
      _stateMessage('Connecting to $server...');

      if (useTls) {
        _stateMessage('Establishing a TLS connection...');
        final task = await SecureSocket.startConnect(server, port);
        try {
          _tcpSocket = await task.socket.timeout(
            _tcpConnectTimeout,
            onTimeout: () {
              task.cancel();
              throw TimeoutException(
                'Winlink TLS handshake timed out ('
                '${_tcpConnectTimeout.inSeconds > 0 ? '${_tcpConnectTimeout.inSeconds} seconds' : '${_tcpConnectTimeout.inMilliseconds} ms'})',
              );
            },
          );
        } catch (_) {
          task.cancel();
          rethrow;
        }
        _broker.logInfo('[WinlinkClient] TLS connection established');
        _stateMessage('TLS connection established.');
      } else {
        _tcpSocket = await Socket.connect(
          server,
          port,
          timeout: _tcpConnectTimeout,
        );
      }

      _setConnectionState(WinlinkConnectionState.connected);

      // Start receiving data
      _tcpRunning = true;
      _tcpSubscription = _tcpSocket!.listen(
        (data) => _processStream(data),
        onError: (Object ex) {
          if (_tcpRunning) {
            _broker.logError('[WinlinkClient] TCP receive error: $ex');
          }
          _handleTcpClosed(error: '$ex');
        },
        onDone: () {
          _handleTcpClosed();
        },
        cancelOnError: true,
      );

      return true;
    } catch (ex) {
      _broker.logError('[WinlinkClient] TCP connection failed: $ex');
      _setConnectionState(WinlinkConnectionState.disconnected);
      _cleanupTcp();
      // A failure to even connect can also be a transient pool issue; retry.
      if (_maybeRetryTcp()) return false;
      _errorMessage('TCP Connection failed: $ex');
      return false;
    }
  }

  /// Handles the TCP socket closing (remote end-of-stream or receive error).
  /// If the server dropped us before the Winlink session produced any data and
  /// the user did not request a disconnect, this is usually a transient
  /// load-balancer close on server.winlink.org, so we retry a few times.
  void _handleTcpClosed({String? error}) {
    if (!_tcpRunning) return;
    _tcpRunning = false;
    _cleanupTcp();
    _setConnectionState(WinlinkConnectionState.disconnected);

    if (_maybeRetryTcp()) return;

    if (!_userDisconnect && !_sessionDataReceived) {
      // Exhausted retries without ever establishing a session.
      _errorMessage(
        'The server repeatedly closed the connection. Please try again later.',
      );
    } else if (error != null && !_userDisconnect) {
      _errorMessage('TCP Receive error: $error');
    }
  }

  /// Schedules a reconnect attempt if the connection dropped before a session
  /// was established and retries remain. Returns true if a retry was scheduled.
  bool _maybeRetryTcp() {
    if (_disposed) return false;
    if (_userDisconnect) return false;
    if (_sessionDataReceived) return false;
    if (_tcpRetryCount >= _maxTcpRetries) return false;

    _tcpRetryCount++;
    _broker.logInfo(
      '[WinlinkClient] Server closed before session started; '
      'retry $_tcpRetryCount/$_maxTcpRetries',
    );
    _stateMessage(
      'Connection interrupted; retrying ($_tcpRetryCount/$_maxTcpRetries)...',
    );

    final server = _tcpServer;
    final port = _tcpPort;
    final useTls = _tcpUseTls;
    Future.delayed(_tcpRetryDelay, () {
      if (_disposed) return;
      if (_userDisconnect) return;
      if (_currentState != WinlinkConnectionState.disconnected) return;
      _transportType = WinlinkTransportType.tcp;
      unawaited(connectTcp(server, port, useTls: useTls));
    });
    return true;
  }

  /// Disconnects the TCP connection.
  void disconnectTcp() {
    if (_transportType != WinlinkTransportType.tcp) return;

    _broker.logInfo('[WinlinkClient] Disconnecting TCP');
    _setConnectionState(WinlinkConnectionState.disconnecting);
    _tcpRunning = false;
    _cleanupTcp();
    _setConnectionState(WinlinkConnectionState.disconnected);
  }

  void _cleanupTcp() {
    try {
      _tcpSubscription?.cancel();
      _tcpSubscription = null;
      _tcpSocket?.destroy();
      _tcpSocket = null;
    } catch (_) {
      // Ignore cleanup errors.
    }
  }

  String _checksumHex(int checksum) {
    return ((-checksum) & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase();
  }

  List<String> _parseProposalResponses(String value) {
    value = value
        .toUpperCase()
        .replaceAll('+', 'Y')
        .replaceAll('R', 'N')
        .replaceAll('-', 'N')
        .replaceAll('=', 'L')
        .replaceAll('H', 'L')
        .replaceAll('!', 'A');
    final responses = <String>[];
    String r = '';
    for (int i = 0; i < value.length; i++) {
      final ch = value[i];
      if (ch.codeUnitAt(0) >= 0x30 && ch.codeUnitAt(0) <= 0x39) {
        if (r.isNotEmpty) r += ch;
      } else {
        if (r.isNotEmpty) {
          responses.add(r);
          r = '';
        }
        r += ch;
      }
    }
    if (r.isNotEmpty) responses.add(r);
    return responses;
  }

  void _updateEmails() {
    // All good, save the new state of the mails
    if (_sessionState.containsKey('OutMails') &&
        _sessionState.containsKey('OutMailBlocks') &&
        _sessionState.containsKey('MailProposals')) {
      final proposedMails = _sessionState['OutMails'] as List<WinLinkMail>;
      final proposalResponses = _parseProposalResponses(
        _sessionState['MailProposals'] as String,
      );

      _broker.logInfo(
        '[WinlinkClient] UpdateEmails: ${proposedMails.length} proposed, ${proposalResponses.length} responses',
      );

      if (proposalResponses.length == proposedMails.length) {
        for (int j = 0; j < proposalResponses.length; j++) {
          if (proposalResponses[j] == 'Y' || proposalResponses[j] == 'N') {
            final mid = proposedMails[j].mid;
            _broker.logInfo(
              '[WinlinkClient] Moving mail $mid to Sent (response: ${proposalResponses[j]})',
            );
            _broker.dispatch(
              deviceId: 0,
              name: 'MailMove',
              data: {'MID': mid, 'Mailbox': 'Sent'},
              store: false,
            );
          }
        }
      }
    }
  }

  // Process stream data (unified for both TCP and X25)
  void _processStream(Uint8List data) {
    if (data.isEmpty) return;

    // The server sent us something, so the session is alive. This suppresses
    // the transient-drop auto-retry (which is only for connects that never
    // produce any data).
    _sessionDataReceived = true;

    // A mail failed to decode and the session is being torn down; ignore the
    // rest of its data rather than parsing binary as protocol lines.
    if (_sessionState.containsKey('wlMailFailed')) return;

    // This is embedded mail sent in compressed format
    if (_sessionState.containsKey('wlMailBinary')) {
      final blocks = _sessionState['wlMailBinary'] as BytesBuilder;
      if (data.length > maxWinlinkCompressedMailBytes - blocks.length) {
        _broker.logError(
          '[WinlinkClient] Received compressed mail exceeded 12 MiB',
        );
        _sessionState.remove('wlMailBinary');
        _sessionState.remove('wlMailProp');
        _sessionState['wlMailFailed'] = true;
        _errorMessage('Received Winlink mail exceeds the size limit.');
        _disconnectTransport();
        return;
      }
      blocks.add(data);
      _stateMessage('Receiving mail, ${blocks.length} bytes received');
      if (_extractMail(blocks)) {
        _broker.logInfo('[WinlinkClient] Mail reception complete, sending FF');
        _sessionState.remove('wlMailBinary');
        _sessionState.remove('wlMailBlocks');
        _sessionState.remove('wlMailProp');
        _transportSendString('FF\r');
      }
      return;
    }

    final dataStr = utf8.decode(data, allowMalformed: true);
    final dataStrs = dataStr
        .replaceAll('\r\n', '\r')
        .replaceAll('\n', '\r')
        .split('\r');
    for (final str in dataStrs) {
      if (str.isEmpty) continue;

      _addToDebugHistory(_remoteAddress, false, str);
      _broker.dispatch(
        deviceId: 1,
        name: 'WinlinkTraffic',
        data: {'Address': _remoteAddress, 'Outgoing': false, 'Data': str},
        store: false,
      );

      // Lines prefixed with "***" are informational status notices. When
      // connecting through a radio RMS gateway these are normal relay chatter
      // (e.g. "*** <call> Connected to CMS") and must NOT tear the session
      // down. Only notices that clearly indicate a failure (such as a bad
      // Winlink password on a CMS secure login) are treated as terminal errors.
      final trimmed = str.trimLeft();
      if (trimmed.startsWith('***')) {
        var serverMsg = trimmed
            .replaceFirst(RegExp(r'^\*+\s*'), '')
            .replaceFirst(RegExp(r'^\[\d+\]\s*'), '')
            .trim();
        final lower = serverMsg.toLowerCase();
        final isError =
            lower.contains('error') ||
            lower.contains('fail') ||
            lower.contains('bad ') ||
            lower.contains('invalid') ||
            lower.contains('denied') ||
            lower.contains('reject') ||
            lower.contains('unauthorized') ||
            lower.contains('not authorized');
        if (isError) {
          _broker.logError('[WinlinkClient] Server error notice: $str');
          if (serverMsg.isNotEmpty) _errorMessage(serverMsg);
          // Terminal error from the server. Tear the connection down
          // immediately rather than waiting for the server (or the user) to
          // close it. The error was dispatched via WinlinkError above, so the
          // UI keeps showing it (with its OK button) independently of the
          // disconnect.
          _disconnectTransport();
          return;
        }
        // Benign informational status; surface it to the user but keep the
        // session alive so the B2F handshake can proceed.
        _broker.logInfo('[WinlinkClient] Server notice: $str');
        if (serverMsg.isNotEmpty) _stateMessage(serverMsg);
        continue;
      }

      // Handle TCP callsign prompt
      if (_transportType == WinlinkTransportType.tcp &&
          str.trim().toLowerCase() == 'callsign :') {
        final callsign = _broker.getValue<String>(0, 'CallSign', '') ?? '';
        final stationId = _broker.getValue<int>(0, 'StationId', 0) ?? 0;
        final useStationId =
            (_broker.getValue<int>(0, 'WinlinkUseStationId', 0) ?? 0) == 1;

        var callsignResponse = callsign;
        if (useStationId && stationId > 0) callsignResponse += '-$stationId';
        callsignResponse += '\r';
        _broker.logInfo(
          '[WinlinkClient] Responding to callsign prompt: ${callsignResponse.trim()}',
        );
        _transportSendString(callsignResponse);
        _stateMessage('Sent callsign: ${callsignResponse.trim()}');
        continue;
      }

      // Handle TCP password prompt
      if (_transportType == WinlinkTransportType.tcp &&
          str.trim().toLowerCase() == 'password :') {
        _broker.logInfo('[WinlinkClient] Responding to password prompt');
        _transportSendString('CMSTelnet\r');
        continue;
      }

      // Remember whether the server's SID advertises the GZIP extension.
      if (!_sessionState.containsKey('SessionStart') &&
          WinlinkGzip.sidCapabilities(str) != null) {
        _sessionState['RemoteGzip'] = WinlinkGzip.sidSupportsGzip(str);
        continue;
      }

      if (str.endsWith('>') && !_sessionState.containsKey('SessionStart')) {
        _broker.logInfo('[WinlinkClient] Session start prompt received');
        _sessionState['SessionStart'] = 1;

        // GZIP is only advertised to, and used with, a server that advertised
        // it first; any other server sees the exact same SID as before.
        final useGzip =
            WinlinkGzip.isEnabled(_broker) &&
            _sessionState['RemoteGzip'] == true;
        _sessionState['WlGzip'] = useGzip;
        final compression = useGzip
            ? WinlinkCompressionType.gzip
            : WinlinkCompressionType.lzhuf;

        final sb = StringBuffer();

        // Send Information
        const sid = '[RMS Express-1.7.28.0-B2FHM\$]';
        sb.write('${useGzip ? WinlinkGzip.addGzipFlag(sid) : sid}\r');
        if (useGzip) {
          _broker.logInfo('[WinlinkClient] GZIP compression negotiated');
        }

        // Send Authentication
        if (_sessionState.containsKey('WinlinkAuth')) {
          final winlinkPassword =
              _broker.getValue<String>(0, 'WinlinkPassword', '') ?? '';
          final authResponse = WinlinkSecurity.secureLoginResponse(
            _sessionState['WinlinkAuth'] as String,
            winlinkPassword,
          );
          if (winlinkPassword.isNotEmpty) sb.write(';PR: $authResponse\r');
          _broker.logInfo('[WinlinkClient] Sending authentication response');
          _stateMessage('Authenticating...');
        }

        // Get mails from MailStore via DataBroker handler
        final mailStore = DataBroker.getDataHandler<MailStore>('MailStore');
        final mails = mailStore?.getAllMails() ?? <WinLinkMail>[];

        // Send proposals with checksum
        final proposedMails = <WinLinkMail>[];
        final proposedMailsBinary = <List<Uint8List>>[];
        int checksum = 0;
        int mailSendCount = 0;
        for (final mail in mails) {
          if (mail.mailbox != 'Outbox' ||
              mail.mid == null ||
              mail.mid!.length != 12) {
            continue;
          }

          final encoded = WinLinkMail.encodeMailToBlocks(
            mail,
            compression: compression,
          );
          final blocks = encoded.blocks;
          if (blocks != null) {
            proposedMails.add(mail);
            proposedMailsBinary.add(blocks);
            final proposal =
                '${WinlinkProposal.format(compression: compression, mid: mail.mid!, uncompressedSize: encoded.uncompressedSize, compressedSize: encoded.compressedSize)}\r';
            sb.write(proposal);
            for (final cu in ascii.encode(proposal)) {
              checksum += cu;
            }
            mailSendCount++;
          }
        }
        if (mailSendCount > 0) {
          sb.write('F> ${_checksumHex(checksum)}\r');
          _broker.logInfo(
            '[WinlinkClient] Proposing $mailSendCount mail(s), checksum: ${_checksumHex(checksum)}',
          );
          _transportSendString(sb.toString());
          _sessionState['OutMails'] = proposedMails;
          _sessionState['OutMailBlocks'] = proposedMailsBinary;
          _stateMessage('Proposing $mailSendCount mail(s) to send...');
        } else {
          sb.write('FF\r');
          _broker.logInfo(
            '[WinlinkClient] No outgoing mail, sending FF to check for incoming',
          );
          _transportSendString(sb.toString());
          _stateMessage('Checking for new mail...');
        }
      } else {
        String key = str;
        String value = '';
        final i = str.indexOf(' ');
        if (i > 0) {
          key = str.substring(0, i).toUpperCase();
          value = str.substring(i + 1);
        }

        final winlinkPassword =
            _broker.getValue<String>(0, 'WinlinkPassword', '') ?? '';

        if (key == ';PQ:' && winlinkPassword.isNotEmpty) {
          // Winlink Authentication Request
          _broker.logInfo('[WinlinkClient] Received authentication challenge');
          _sessionState['WinlinkAuth'] = value;
        } else if (key == 'FS') {
          // Winlink Mail Transfer Approvals ("FS YY")
          _broker.logInfo('[WinlinkClient] Received proposal response: $value');
          if (_sessionState.containsKey('OutMails') &&
              _sessionState.containsKey('OutMailBlocks')) {
            final proposedMails =
                _sessionState['OutMails'] as List<WinLinkMail>;
            final proposedMailsBinary =
                _sessionState['OutMailBlocks'] as List<List<Uint8List>>;
            _sessionState['MailProposals'] = value;

            int sentMails = 0;
            final proposalResponses = _parseProposalResponses(value);
            if (proposalResponses.length == proposedMails.length) {
              int totalSize = 0;
              for (int j = 0; j < proposalResponses.length; j++) {
                if (proposalResponses[j] == 'Y') {
                  sentMails++;
                  _broker.logInfo(
                    '[WinlinkClient] Sending mail ${proposedMails[j].mid} (${proposedMailsBinary[j].length} blocks)',
                  );
                  for (final block in proposedMailsBinary[j]) {
                    _transportSendBytes(block);
                    totalSize += block.length;
                  }
                }
              }
              if (sentMails == 1) {
                _stateMessage('Sending mail, $totalSize bytes...');
              } else if (sentMails > 1) {
                _stateMessage('Sending $sentMails mails, $totalSize bytes...');
              } else {
                // Winlink Session Close
                _broker.logInfo(
                  '[WinlinkClient] No mails accepted, closing session',
                );
                _updateEmails();
                _stateMessage('No emails to transfer.');
                _transportSendString('FF\r');
              }
            } else {
              // Winlink Session Close
              _broker.logError(
                '[WinlinkClient] Proposal response count mismatch: expected ${proposedMails.length}, got ${proposalResponses.length}',
              );
              _stateMessage('Incorrect proposal response.');
              _transportSendString('FQ\r');
            }
          } else {
            // Winlink Session Close
            _broker.logError(
              '[WinlinkClient] Unexpected FS received without pending proposals',
            );
            _stateMessage('Unexpected proposal response.');
            _transportSendString('FQ\r');
          }
        } else if (key == 'FF') {
          // Winlink Session Close
          _broker.logInfo('[WinlinkClient] Received FF, session complete');
          _updateEmails();
          _transportSendString('FQ\r');
        } else if (key == 'FC' || key == 'FD') {
          // Winlink Mail Proposal (FC = LZHUF, FD = GZIP)
          _broker.logInfo('[WinlinkClient] Received mail proposal: $str');
          final proposals = _sessionState.containsKey('wlMailProp')
              ? _sessionState['wlMailProp'] as List<String>
              : <String>[];
          proposals.add(str);
          _sessionState['wlMailProp'] = proposals;
        } else if (key == 'F>') {
          // Winlink Mail Proposals completed, we need to respond
          _broker.logInfo(
            '[WinlinkClient] Mail proposals complete, checksum: $value',
          );
          if (_sessionState.containsKey('wlMailProp') &&
              !_sessionState.containsKey('wlMailBinary')) {
            final proposals = _sessionState['wlMailProp'] as List<String>?;
            final proposals2 = <String>[];
            if (proposals != null && proposals.isNotEmpty) {
              // Compute the proposal checksum
              final checksum = WinlinkProposal.byteSum(proposals);
              if (_checksumHex(checksum) == value.toUpperCase()) {
                // Build a response
                String response = '';
                int acceptedProposalCount = 0;
                final gzipAllowed = _sessionState['WlGzip'] == true;
                for (final line in proposals) {
                  final proposal = WinlinkProposal.parse(line);
                  if (proposal == null ||
                      (proposal.compression == WinlinkCompressionType.gzip &&
                          !gzipAllowed)) {
                    response += 'H';
                  } else if (_weHaveEmail(proposal.mid)) {
                    // Check if we already have this email
                    _broker.logInfo(
                      '[WinlinkClient] Rejecting mail ${proposal.mid} (already have it)',
                    );
                    response += 'N';
                  } else {
                    _broker.logInfo(
                      '[WinlinkClient] Accepting mail ${proposal.mid}',
                    );
                    response += 'Y';
                    proposals2.add(line);
                    acceptedProposalCount++;
                  }
                }
                _broker.logInfo(
                  '[WinlinkClient] Sending proposal response: FS $response',
                );
                _transportSendString('FS $response\r');
                if (acceptedProposalCount > 0) {
                  _sessionState['wlMailBinary'] = BytesBuilder();
                  _sessionState['wlMailProp'] = proposals2;
                }
              } else {
                // Checksum failed
                _broker.logError(
                  '[WinlinkClient] Proposal checksum failed: expected ${_checksumHex(checksum)}, got $value',
                );
                _errorMessage('Checksum Failed');
                _disconnectTransport();
              }
            }
          }
        } else if (key == 'FQ') {
          // Winlink Session Close
          _broker.logInfo(
            '[WinlinkClient] Received FQ, remote closing session',
          );
          _updateEmails();
          _disconnectTransport();
        }
      }
    }
  }

  void _processTransportStateChange(WinlinkConnectionState state) {
    switch (state) {
      case WinlinkConnectionState.connected:
        _stateMessage('Connected to $_remoteAddress');
        break;
      case WinlinkConnectionState.disconnected:
        _stateMessage('Disconnected');
        _stateMessage(null);
        break;
      case WinlinkConnectionState.connecting:
        _stateMessage('Connecting...');
        break;
      case WinlinkConnectionState.disconnecting:
        _stateMessage('Disconnecting...');
        break;
    }
  }

  bool _extractMail(BytesBuilder blocks) {
    if (!_sessionState.containsKey('wlMailProp')) return false;
    final proposals = _sessionState['wlMailProp'] as List<String>?;
    if (proposals == null) return false;
    if (proposals.isEmpty || blocks.length == 0) return true;

    // Decode the proposal
    final proposal = WinlinkProposal.parse(proposals[0]);
    if (proposal == null) return _failMailDecode(proposals[0]);
    final mid = proposal.mid;

    // See what we got
    final blockBytes = blocks.toBytes();
    final result = WinLinkMail.decodeBlocksToEmail(
      blockBytes,
      compression: proposal.compression,
      expectedSize: proposal.uncompressedSize,
    );
    if (result.fail) return _failMailDecode(mid);
    final mail = result.mail;
    if (mail == null) return false;
    final dataConsumed = result.dataConsumed;
    blocks.clear();
    if (dataConsumed > 0) {
      if (dataConsumed < blockBytes.length) {
        blocks.add(blockBytes.sublist(dataConsumed));
      }
    } else {
      blocks.add(blockBytes);
    }
    proposals.removeAt(0);

    // Set the mailbox to Inbox for received mail
    mail.mailbox = 'Inbox';

    _broker.logInfo('[WinlinkClient] Received mail ${mail.mid} for ${mail.to}');

    // Add the received mail to the persistent store using broker event
    _broker.dispatch(deviceId: 0, name: 'MailAdd', data: mail, store: false);

    NotificationService.instance.showMessage(
      title: (mail.from != null && mail.from!.isNotEmpty)
          ? 'Winlink mail from ${mail.from}'
          : 'New Winlink mail',
      body: (mail.subject != null && mail.subject!.isNotEmpty)
          ? mail.subject!
          : 'You have new mail.',
      payload: 'mail',
    );

    _stateMessage('Got mail for ${mail.to}.');

    // Return true if all proposals have been processed
    return proposals.isEmpty;
  }

  /// Ends the session without acknowledging an undecodable mail, so that the
  /// sender keeps it and retries later instead of treating it as delivered.
  bool _failMailDecode(String mid) {
    _broker.logError('[WinlinkClient] Failed to decode mail $mid');
    _sessionState.remove('wlMailBinary');
    _sessionState.remove('wlMailProp');
    _sessionState['wlMailFailed'] = true;
    _errorMessage('Failed to decode mail.');
    _disconnectTransport();
    return false;
  }

  bool _weHaveEmail(String mid) {
    final mailStore = DataBroker.getDataHandler<MailStore>('MailStore');
    return mailStore?.mailExists(mid) ?? false;
  }

  void dispose() {
    if (!_disposed) {
      _broker.logInfo('[WinlinkClient] Disposing');

      if (_currentState != WinlinkConnectionState.disconnected) {
        if (_transportType == WinlinkTransportType.tcp) {
          disconnectTcp();
        } else if (_transportType == WinlinkTransportType.x25) {
          _disposeAX25Session();
        } else {
          _xaraTimer?.cancel();
          if (_lockedRadioId > 0) {
            _broker.dispatch(
              deviceId: _lockedRadioId,
              name: 'XaraAbort',
              data: null,
              store: false,
            );
          }
        }
      }

      _unlockRadio();

      _broker.dispose();

      _disposed = true;
    }
  }
}
