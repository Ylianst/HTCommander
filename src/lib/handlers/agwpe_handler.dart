/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0

Ported from the C# `HTCommander.AgwpeSocketServer` command processing
(`ProcessAgwCommand`, `BroadcastFrame`, and the session helpers). This handler
owns the [AgwpeServer] transport and implements the AGWPE protocol on top of the
Flutter radio stack:

  * It starts / stops the TCP server based on the `agwpeServerEnabled` /
    `agwpeServerPort` settings (DataBroker device 0).
  * It broadcasts received and transmitted AX.25 frames to monitoring clients,
    and transmits UI frames from `M`/`V` and raw AX.25 frames from `K`.
  * It registers callsigns (`X` / `x`), toggles monitoring (`m`), answers port
    info (`G`), sends UNPROTO frames (`M` / `V`), and bridges connected-mode
    sessions (`C` / `d` / `D`) to an [AX25Session].

The AGWPE feature is desktop-only; on the web the [AgwpeServer] facade resolves
to an inert stub.
*/

import 'dart:typed_data';

import '../radio/ax25_address.dart';
import '../radio/ax25_packet.dart';
import '../radio/ax25_session.dart';
import '../radio/radio.dart' show TransmitDataFrameData;
import '../radio/tnc_data_fragment.dart';
import '../services/agwpe/agwpe_frame.dart';
import '../services/agwpe/agwpe_server.dart';
import '../services/data_broker.dart';
import '../services/data_broker_client.dart';

/// Per-client AGWPE protocol state.
class _AgwpeClientState {
  /// Callsigns this client has registered (via the `X` command).
  final Set<String> registeredCallsigns = <String>{};

  final Map<String, _AgwpeConnection> connections =
      <String, _AgwpeConnection>{};
  bool monitoring = false;
  bool rawMonitoring = false;
}

class _AgwpeConnection {
  _AgwpeConnection({
    required this.clientId,
    required this.localCall,
    required this.remoteCall,
    required this.port,
    required this.pid,
    required this.incoming,
    required this.session,
  });

  final int clientId;
  final String localCall;
  final String remoteCall;
  final int port;
  int pid;
  bool incoming;
  final AX25Session session;
}

class _HeardStation {
  _HeardStation(this.firstHeard, this.lastHeard);

  final DateTime firstHeard;
  DateTime lastHeard;
}

/// Manages the AGWPE TCP server and bridges it to the radio.
class AgwpeHandler {
  AgwpeHandler() : _broker = DataBrokerClient();

  final DataBrokerClient _broker;

  AgwpeServer? _server;
  bool _enabled = false;
  int _port = 8000;

  /// Device IDs of the currently connected radios. The first entry is used as
  /// the target radio for connected sessions and UNPROTO transmissions.
  final List<int> _connectedRadios = <int>[];

  /// Per-client protocol state keyed by the server's client id.
  final Map<int, _AgwpeClientState> _clients = <int, _AgwpeClientState>{};
  final Map<String, _HeardStation> _heardStations = <String, _HeardStation>{};
  final Map<int, int> _radioQueueLengths = <int, int>{};

  bool _disposed = false;

  /// Initializes the handler: loads settings, subscribes to changes, and starts
  /// the server if enabled.
  void init() {
    _enabled = (_broker.getValue<int>(0, 'agwpeServerEnabled', 0) ?? 0) == 1;
    _port = _broker.getValue<int>(0, 'agwpeServerPort', 8000) ?? 8000;

    _refreshConnectedRadios();

    _broker.subscribeMultiple(
      deviceId: 0,
      names: <String>['agwpeServerEnabled', 'agwpeServerPort'],
      callback: _onSettingChanged,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'ConnectedRadios',
      callback: _onConnectedRadiosChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'UniqueDataFrame',
      callback: _onUniqueDataFrame,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'DataFrame',
      callback: _onDataFrame,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'TransmitQueueLength',
      callback: _onTransmitQueueLength,
    );

    if (_enabled) _startServer();
  }

  /// The radio device used for sessions / transmissions, or `-1` if none.
  int get _targetRadioDeviceId =>
      _connectedRadios.isNotEmpty ? _connectedRadios.first : -1;

  // ---------------------------------------------------------------------------
  // Settings / radio tracking
  // ---------------------------------------------------------------------------

  void _onSettingChanged(int deviceId, String name, Object? data) {
    if (_disposed) return;
    if (name == 'agwpeServerEnabled') {
      final enabled = (data is int ? data : 0) == 1;
      if (enabled == _enabled) return;
      _enabled = enabled;
      if (_enabled) {
        _startServer();
      } else {
        _stopServer();
      }
    } else if (name == 'agwpeServerPort') {
      final port = data is int ? data : _port;
      if (port == _port) return;
      _port = port;
      // Rebind on the new port if currently running.
      if (_enabled) {
        _stopServer();
        _startServer();
      }
    }
  }

  void _onConnectedRadiosChanged(int deviceId, String name, Object? data) {
    if (_disposed) return;
    _refreshConnectedRadios();
  }

  void _refreshConnectedRadios() {
    _connectedRadios.clear();
    final radios = _broker.getValueDynamic(1, 'ConnectedRadios', null);
    if (radios is List) {
      for (final item in radios) {
        if (item is! Map) continue;
        final deviceId = item['DeviceId'] ?? item['deviceId'];
        if (deviceId is int && deviceId > 0) {
          _connectedRadios.add(deviceId);
          _radioQueueLengths[deviceId] =
              _broker.getValue<int>(deviceId, 'TransmitQueueLength', 0) ?? 0;
        }
      }
    }
  }

  void _onTransmitQueueLength(int deviceId, String name, Object? data) {
    if (data is int && data >= 0) _radioQueueLengths[deviceId] = data;
  }

  // ---------------------------------------------------------------------------
  // Server lifecycle
  // ---------------------------------------------------------------------------

  void _startServer() {
    if (_server != null) return;
    final server = AgwpeServer(_port);
    server.onClientConnected = _onClientConnected;
    server.onClientDisconnected = _onClientDisconnected;
    server.onFrameReceived = _onFrameReceived;
    _server = server;
    server.start();
  }

  void _stopServer() {
    final server = _server;
    if (server == null) return;
    _server = null;
    // Tear down any active sessions first.
    for (final state in _clients.values) {
      for (final connection in state.connections.values) {
        connection.session.dispose();
      }
    }
    _clients.clear();
    server.dispose();
  }

  void _onClientConnected(int clientId) {
    _clients[clientId] = _AgwpeClientState();
  }

  void _onClientDisconnected(int clientId) {
    final state = _clients.remove(clientId);
    if (state == null) return;
    for (final connection in state.connections.values) {
      connection.session.dispose();
    }
  }

  // ---------------------------------------------------------------------------
  // Incoming radio frames -> monitoring broadcast
  // ---------------------------------------------------------------------------

  void _onUniqueDataFrame(int deviceId, String name, Object? data) {
    if (_disposed) return;
    final server = _server;
    if (server == null || data is! TncDataFragment) return;
    if (!data.incoming || data.frameType == FragmentFrameType.xara) return;

    final packet = AX25Packet.decode(data);
    server.broadcastRawMonitorFrame(
      AgwpeFrame(
        port: 0,
        dataKind: AgwpeDataKind.rawMonitorFrame,
        callFrom: packet?.source?.toString() ?? '',
        callTo: packet?.destination?.toString() ?? '',
        data: Uint8List.fromList(<int>[0, ...data.data]),
      ),
    );
    if (packet == null || packet.addresses.length < 2) return;

    _recordHeardStations(packet, data.time);
    _routeIncomingPacket(deviceId, packet, data.encoding);
    _broadcastDecodedMonitor(server, packet, data.time);
  }

  void _onDataFrame(int deviceId, String name, Object? data) {
    if (_disposed || data is! TncDataFragment || data.incoming) return;
    if (data.frameType == FragmentFrameType.xara) return;
    final server = _server;
    if (server == null) return;

    final packet = AX25Packet.decode(data);
    server.broadcastRawMonitorFrame(
      AgwpeFrame(
        port: 0,
        dataKind: AgwpeDataKind.rawMonitorFrame,
        callFrom: packet?.source?.toString() ?? '',
        callTo: packet?.destination?.toString() ?? '',
        data: Uint8List.fromList(<int>[0, ...data.data]),
      ),
    );
    if (packet == null || packet.addresses.length < 2) return;
    _broadcastDecodedMonitor(server, packet, data.time, transmitted: true);
  }

  void _broadcastDecodedMonitor(
    AgwpeServer server,
    AX25Packet packet,
    DateTime time, {
    bool transmitted = false,
  }) {
    final kind = packet.type == FrameType.uFrameUi
        ? (transmitted
              ? AgwpeDataKind.unprotoResponse
              : AgwpeDataKind.monitorUnproto)
        : packet.type == FrameType.iFrame
        ? AgwpeDataKind.monitorInformation
        : AgwpeDataKind.monitorSupervisory;
    final source = packet.source!.toString();
    final destination = packet.destination!.toString();
    final path = packet.path
        .map((address) => '${address.toString()}${address.crBit1 ? '*' : ''}')
        .join(',');
    final via = path.isEmpty ? '' : ' Via $path';
    final info = packet.data ?? Uint8List(0);
    final descriptor = switch (packet.type) {
      FrameType.uFrameUi =>
        'UI pid=${_pidString(packet.pid)} Len=${info.length} ',
      FrameType.iFrame =>
        'I R${packet.nr} S${packet.ns} pid=${_pidString(packet.pid)} '
            'Len=${info.length} ',
      FrameType.sFrameRr => 'RR R${packet.nr} ',
      FrameType.sFrameRnr => 'RNR R${packet.nr} ',
      FrameType.sFrameRej => 'REJ R${packet.nr} ',
      FrameType.sFrameSrej => 'SREJ R${packet.nr} ',
      FrameType.uFrameSabm => 'SABM ',
      FrameType.uFrameSabme => 'SABME ',
      FrameType.uFrameDisc => 'DISC ',
      FrameType.uFrameUa => 'UA ',
      FrameType.uFrameDm => 'DM ',
      FrameType.uFrameFrmr => 'FRMR ',
      FrameType.uFrameXid => 'XID ',
      FrameType.uFrameTest => 'TEST ',
      _ => 'U ',
    };
    final monitorHeader =
        '1:Fm $source To $destination$via <$descriptor>[${_timestamp(time)}]\r';
    final builder = BytesBuilder(copy: false)
      ..add(_asciiBytes(monitorHeader))
      ..add(info)
      ..add(const <int>[13]);
    server.broadcastMonitorFrame(
      AgwpeFrame(
        port: 0,
        dataKind: kind,
        pid: packet.pid,
        callFrom: source,
        callTo: destination,
        data: builder.takeBytes(),
      ),
    );
  }

  void _recordHeardStations(AX25Packet packet, DateTime time) {
    for (final address in packet.addresses) {
      final callsign = address.toString();
      final heard = _heardStations[callsign];
      if (heard == null) {
        _heardStations[callsign] = _HeardStation(time, time);
      } else {
        heard.lastHeard = time;
      }
    }
    if (_heardStations.length > 200) {
      final oldest = _heardStations.entries.toList()
        ..sort((a, b) => a.value.lastHeard.compareTo(b.value.lastHeard));
      for (final entry in oldest.take(_heardStations.length - 200)) {
        _heardStations.remove(entry.key);
      }
    }
  }

  void _routeIncomingPacket(
    int radioDeviceId,
    AX25Packet packet,
    FragmentEncodingType encoding,
  ) {
    final local = packet.destination!;
    final remote = packet.source!;
    for (final entry in _clients.entries) {
      final state = entry.value;
      final localCall = local.toString();
      final key = _connectionKey(localCall, remote.toString());
      var connection = state.connections[key];
      if (connection == null &&
          state.registeredCallsigns.contains(localCall) &&
          (packet.type == FrameType.uFrameSabm ||
              packet.type == FrameType.uFrameSabme)) {
        connection = _createConnection(
          clientId: entry.key,
          state: state,
          localCall: localCall,
          remoteCall: remote.toString(),
          port: 0,
          pid: 0xF0,
          incoming: true,
        );
      }
      if (connection != null &&
          connection.session.radioDeviceId == radioDeviceId) {
        connection.session.receive(packet, encoding: encoding);
        return;
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Incoming AGWPE commands (ported from C# ProcessAgwCommand)
  // ---------------------------------------------------------------------------

  void _onFrameReceived(int clientId, AgwpeFrame frame) {
    if (_disposed) return;
    final server = _server;
    final state = _clients[clientId];
    if (server == null || state == null) return;

    switch (frame.dataKind) {
      case AgwpeDataKind.version: // 'R'
        _handleVersion(server, clientId, frame);
        break;
      case AgwpeDataKind.getPortInfo: // 'G'
        _handleGetPortInfo(server, clientId, frame);
        break;
      case AgwpeDataKind.askPortCaps: // 'g'
        _handlePortCapabilities(server, clientId, frame);
        break;
      case AgwpeDataKind.callsignHeard: // 'H'
        _handleHeardStations(server, clientId, frame);
        break;
      case AgwpeDataKind.askPortFramesWaiting: // 'y'
        _handleFramesWaitingOnPort(server, clientId, frame);
        break;
      case AgwpeDataKind.askConnectionFramesWaiting: // 'Y'
        _handleFramesWaitingOnConnection(server, clientId, state, frame);
        break;
      case AgwpeDataKind.registerCallsign: // 'X'
        _handleRegister(server, clientId, state, frame);
        break;
      case AgwpeDataKind.unregisterCallsign: // 'x'
        _handleUnregister(state, frame);
        break;
      case AgwpeDataKind.monitorToggle: // 'm'
        _handleMonitorToggle(server, clientId, state);
        break;
      case AgwpeDataKind.rawMonitorToggle: // 'k'
        _handleRawMonitorToggle(server, clientId, state);
        break;
      case AgwpeDataKind.sendUnproto: // 'M'
        _handleSendUnproto(frame, const <AX25Address>[]);
        break;
      case AgwpeDataKind.sendUnprotoVia: // 'V'
        _handleSendUnprotoVia(frame);
        break;
      case AgwpeDataKind.rawTransmit: // 'K'
        _handleRawTransmit(frame);
        break;
      case AgwpeDataKind.connectedData: // 'D'
        _handleConnectedData(state, frame);
        break;
      case AgwpeDataKind.connect: // 'C'
      case AgwpeDataKind.connectVia: // 'v'
      case AgwpeDataKind.connectWithPid: // 'c'
        _handleConnect(server, clientId, state, frame);
        break;
      case AgwpeDataKind.disconnect: // 'd'
        _handleDisconnect(clientId, state, frame);
        break;
      default:
        _broker.logInfo(
          "[AgwpeHandler] Unknown data kind '${frame.dataKindChar}' "
          '(0x${frame.dataKind.toRadixString(16)})',
        );
        break;
    }
  }

  void _handleVersion(AgwpeServer server, int clientId, AgwpeFrame frame) {
    final data = Uint8List(8);
    ByteData.sublistView(data)
      ..setUint16(0, 1, Endian.little)
      ..setUint16(4, 0, Endian.little);
    server.sendFrameToClient(
      clientId,
      AgwpeFrame(port: frame.port, dataKind: AgwpeDataKind.version, data: data),
    );
  }

  void _handleGetPortInfo(AgwpeServer server, int clientId, AgwpeFrame frame) {
    final info = _asciiBytes('1;Port1 Handi-Talky Commander;');
    server.sendFrameToClient(
      clientId,
      AgwpeFrame(
        port: frame.port,
        dataKind: AgwpeDataKind.getPortInfo,
        data: info,
      ),
    );
  }

  void _handlePortCapabilities(
    AgwpeServer server,
    int clientId,
    AgwpeFrame frame,
  ) {
    final data = Uint8List(12);
    data[1] = 0xFF;
    server.sendFrameToClient(
      clientId,
      AgwpeFrame(
        port: frame.port,
        dataKind: AgwpeDataKind.askPortCaps,
        data: data,
      ),
    );
  }

  void _handleFramesWaitingOnPort(
    AgwpeServer server,
    int clientId,
    AgwpeFrame frame,
  ) {
    final data = Uint8List(4);
    ByteData.sublistView(data).setUint32(
      0,
      _radioQueueLengths[_targetRadioDeviceId] ?? 0,
      Endian.little,
    );
    server.sendFrameToClient(
      clientId,
      AgwpeFrame(
        port: frame.port,
        dataKind: AgwpeDataKind.askPortFramesWaiting,
        data: data,
      ),
    );
  }

  void _handleFramesWaitingOnConnection(
    AgwpeServer server,
    int clientId,
    _AgwpeClientState state,
    AgwpeFrame frame,
  ) {
    final connection =
        state.connections[_connectionKey(frame.callFrom, frame.callTo)];
    final data = Uint8List(4);
    ByteData.sublistView(
      data,
    ).setUint32(0, connection?.session.sendBufferLength ?? 0, Endian.little);
    server.sendFrameToClient(
      clientId,
      AgwpeFrame(
        port: frame.port,
        dataKind: AgwpeDataKind.askConnectionFramesWaiting,
        callFrom: frame.callFrom,
        callTo: frame.callTo,
        data: data,
      ),
    );
  }

  void _handleHeardStations(
    AgwpeServer server,
    int clientId,
    AgwpeFrame request,
  ) {
    final heard = _heardStations.entries.toList()
      ..sort((a, b) => b.value.lastHeard.compareTo(a.value.lastHeard));
    for (var index = 0; index < 20; index++) {
      final entry = index < heard.length ? heard[index] : null;
      final data = entry == null
          ? Uint8List(33)
          : _heardStationData(entry.key, entry.value);
      server.sendFrameToClient(
        clientId,
        AgwpeFrame(
          port: request.port,
          dataKind: AgwpeDataKind.callsignHeard,
          data: data,
        ),
      );
    }
  }

  static Uint8List _heardStationData(String callsign, _HeardStation heard) {
    final text = _asciiBytes(
      '$callsign ${_heardTimestamp(heard.firstHeard)} '
      '${_heardTimestamp(heard.lastHeard)} ',
    );
    final data = Uint8List(text.length + 1 + 32);
    data.setRange(0, text.length, text);
    final offset = text.length + 1;
    _writeSystemTime(data, offset, heard.firstHeard);
    _writeSystemTime(data, offset + 16, heard.lastHeard);
    return data;
  }

  static String _heardTimestamp(DateTime time) =>
      '${_weekdayNames[time.weekday % 7]},'
      '${time.day.toString().padLeft(2, '0')}'
      '${_monthNames[time.month - 1]}${time.year} '
      '${_timestamp(time)}';

  static const List<String> _weekdayNames = <String>[
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  static const List<String> _monthNames = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static void _writeSystemTime(Uint8List data, int offset, DateTime time) {
    final fields = ByteData.sublistView(data);
    fields.setUint16(offset, time.year, Endian.little);
    fields.setUint16(offset + 2, time.month, Endian.little);
    fields.setUint16(offset + 4, time.weekday % 7, Endian.little);
    fields.setUint16(offset + 6, time.day, Endian.little);
    fields.setUint16(offset + 8, time.hour, Endian.little);
    fields.setUint16(offset + 10, time.minute, Endian.little);
    fields.setUint16(offset + 12, time.second, Endian.little);
    fields.setUint16(offset + 14, time.millisecond, Endian.little);
  }

  void _handleRegister(
    AgwpeServer server,
    int clientId,
    _AgwpeClientState state,
    AgwpeFrame frame,
  ) {
    var success = false;
    final address = AX25Address.parse(frame.callFrom.trim());
    final callsign = address?.toString();
    if (callsign != null &&
        (state.registeredCallsigns.contains(callsign) ||
            !_isCallsignRegistered(callsign))) {
      state.registeredCallsigns.add(callsign);
      _broker.logInfo("[AgwpeHandler] Registered callsign '$callsign'");
      success = true;
    }
    server.sendFrameToClient(
      clientId,
      AgwpeFrame(
        port: frame.port,
        dataKind: AgwpeDataKind.registerCallsign,
        callFrom: frame.callFrom,
        data: Uint8List.fromList(<int>[success ? 1 : 0]),
      ),
    );
  }

  void _handleUnregister(_AgwpeClientState state, AgwpeFrame frame) {
    final callsign = AX25Address.parse(frame.callFrom.trim())?.toString() ?? '';
    if (callsign.isNotEmpty && state.registeredCallsigns.remove(callsign)) {
      _broker.logInfo("[AgwpeHandler] Unregistered callsign '$callsign'");
    }
  }

  void _handleMonitorToggle(
    AgwpeServer server,
    int clientId,
    _AgwpeClientState state,
  ) {
    state.monitoring = !state.monitoring;
    server.setClientMonitoring(clientId, state.monitoring);
    _broker.logInfo(
      state.monitoring
          ? '[AgwpeHandler] Enabled monitoring for client $clientId'
          : '[AgwpeHandler] Disabled monitoring for client $clientId',
    );
  }

  void _handleRawMonitorToggle(
    AgwpeServer server,
    int clientId,
    _AgwpeClientState state,
  ) {
    state.rawMonitoring = !state.rawMonitoring;
    server.setClientRawMonitoring(clientId, state.rawMonitoring);
    _broker.logInfo(
      state.rawMonitoring
          ? '[AgwpeHandler] Enabled raw monitoring for client $clientId'
          : '[AgwpeHandler] Disabled raw monitoring for client $clientId',
    );
  }

  void _handleSendUnprotoVia(AgwpeFrame frame) {
    if (frame.data.isEmpty) {
      _broker.logInfo('[AgwpeHandler] Rejecting V frame without digi count');
      return;
    }

    final digiCount = frame.data[0];
    if (digiCount > 8 || frame.data.length < 1 + (digiCount * 10)) {
      _broker.logInfo(
        '[AgwpeHandler] Rejecting V frame with invalid digi count/length',
      );
      return;
    }

    final digis = <AX25Address>[];
    for (var i = 0; i < digiCount; i++) {
      final start = 1 + (i * 10);
      final callsign = _readCallsignField(frame.data, start);
      final digi = callsign == null ? null : AX25Address.parse(callsign);
      if (digi == null) {
        _broker.logInfo(
          '[AgwpeHandler] Rejecting V frame with invalid digipeater',
        );
        return;
      }
      digis.add(digi);
    }

    final dataOffset = 1 + (digiCount * 10);
    _handleSendUnproto(
      AgwpeFrame(
        port: frame.port,
        pid: frame.pid,
        callFrom: frame.callFrom,
        callTo: frame.callTo,
        data: Uint8List.sublistView(frame.data, dataOffset),
      ),
      digis,
    );
  }

  void _handleSendUnproto(AgwpeFrame frame, List<AX25Address> digis) {
    final radioDeviceId = _targetRadioDeviceId;
    if (radioDeviceId < 0) {
      _broker.logInfo('[AgwpeHandler] Cannot transmit UNPROTO without a radio');
      return;
    }
    final dest = AX25Address.parse(frame.callTo);
    final src = AX25Address.parse(frame.callFrom);
    if (dest == null || src == null) {
      _broker.logInfo('[AgwpeHandler] Rejecting UNPROTO with invalid address');
      return;
    }

    final packet = AX25Packet.uiBytes(<AX25Address>[
      dest,
      src,
      ...digis,
    ], frame.data)..pid = _normalizePid(frame.pid);
    _broker.dispatch(
      deviceId: radioDeviceId,
      name: 'TransmitDataFrame',
      data: TransmitDataFrameData(packet: packet, channelId: -1, regionId: -1),
      store: false,
    );
  }

  void _handleRawTransmit(AgwpeFrame frame) {
    if (frame.data.isEmpty || frame.data[0] != 0) {
      _broker.logInfo('[AgwpeHandler] Rejecting K frame with invalid port');
      return;
    }
    final radioDeviceId = _targetRadioDeviceId;
    if (radioDeviceId < 0) {
      _broker.logInfo('[AgwpeHandler] Cannot transmit K frame without a radio');
      return;
    }

    final packet = _decodeRawFrame(Uint8List.sublistView(frame.data, 1));
    if (packet == null) {
      _broker.logInfo('[AgwpeHandler] Rejecting malformed raw K frame');
      return;
    }

    _broker.dispatch(
      deviceId: radioDeviceId,
      name: 'TransmitDataFrame',
      data: TransmitDataFrameData(packet: packet, channelId: -1, regionId: -1),
      store: false,
    );
  }

  AX25Packet? _decodeRawFrame(Uint8List data) {
    var offset = 0;
    var addressCount = 0;
    while (true) {
      if (offset + 7 > data.length || addressCount == 10) return null;
      final result = AX25Address.decodeAX25Address(data, offset);
      if (result.address == null) return null;
      addressCount++;
      offset += 7;
      if (result.last) break;
    }

    if (addressCount < 2 || offset >= data.length) return null;

    final fragment = TncDataFragment(
      finalFragment: true,
      fragmentId: 0,
      data: data,
      channelId: -1,
      regionId: -1,
      frameType: FragmentFrameType.ax25,
    );
    final packet = AX25Packet.decode(fragment);
    if (packet == null || packet.addresses.length < 2) {
      return null;
    }
    return packet;
  }

  void _handleConnectedData(_AgwpeClientState state, AgwpeFrame frame) {
    final connection =
        state.connections[_connectionKey(frame.callFrom, frame.callTo)];
    if (connection == null ||
        connection.session.currentState != AX25ConnectionState.connected) {
      _broker.logInfo(
        '[AgwpeHandler] Ignoring D frame without a matching connected session',
      );
      return;
    }
    if (frame.data.isEmpty) return;
    connection.session.send(frame.data, pid: connection.pid);
  }

  void _handleConnect(
    AgwpeServer server,
    int clientId,
    _AgwpeClientState state,
    AgwpeFrame frame,
  ) {
    final radioDeviceId = _targetRadioDeviceId;
    final dest = AX25Address.parse(frame.callTo);
    final src = AX25Address.parse(frame.callFrom);
    final localCall = src?.toString();
    final remoteCall = dest?.toString();
    var digis = <AX25Address>[];
    final pid = frame.dataKind == AgwpeDataKind.connectWithPid
        ? _normalizePid(frame.pid)
        : 0xF0;

    if (frame.dataKind == AgwpeDataKind.connectVia) {
      if (frame.data.isEmpty) {
        _rejectConnection(server, clientId, frame);
        return;
      }
      final digiCount = frame.data[0];
      if (digiCount == 0 ||
          digiCount > 7 ||
          frame.data.length != 1 + (digiCount * 10)) {
        _rejectConnection(server, clientId, frame);
        return;
      }
      for (var i = 0; i < digiCount; i++) {
        final callsign = _readCallsignField(frame.data, 1 + (i * 10));
        final digi = callsign == null ? null : AX25Address.parse(callsign);
        if (digi == null) {
          _rejectConnection(server, clientId, frame);
          return;
        }
        digis.add(digi);
      }
    }

    // The origin must be registered before it can accept or initiate links.
    if (radioDeviceId < 0 ||
        dest == null ||
        src == null ||
        frame.port != 0 ||
        !state.registeredCallsigns.contains(localCall) ||
        state.connections.containsKey(
          _connectionKey(localCall ?? '', remoteCall ?? ''),
        )) {
      _broker.logInfo(
        '[AgwpeHandler] Rejecting connect request from $clientId',
      );
      _rejectConnection(server, clientId, frame);
      return;
    }

    final connection = _createConnection(
      clientId: clientId,
      state: state,
      localCall: localCall!,
      remoteCall: remoteCall!,
      port: frame.port,
      pid: pid,
      incoming: false,
    );
    connection.session.acceptIncoming = false;

    _broker.logInfo(
      '[AgwpeHandler] Client $clientId is connecting through radio $radioDeviceId:'
      '${frame.callFrom} → ${frame.callTo}',
    );
    if (!connection.session.connect(<AX25Address>[dest, src, ...digis])) {
      _removeConnection(connection);
      _rejectConnection(server, clientId, frame);
    }
  }

  void _handleDisconnect(
    int clientId,
    _AgwpeClientState state,
    AgwpeFrame frame,
  ) {
    final connection =
        state.connections[_connectionKey(frame.callFrom, frame.callTo)];
    if (connection == null) {
      _broker.logInfo(
        '[AgwpeHandler] Ignoring disconnect without a matching session '
        'for client $clientId',
      );
      return;
    }
    connection.session.disconnect();
  }

  _AgwpeConnection _createConnection({
    required int clientId,
    required _AgwpeClientState state,
    required String localCall,
    required String remoteCall,
    required int port,
    required int pid,
    required bool incoming,
  }) {
    final radioDeviceId = _targetRadioDeviceId;
    final local = AX25Address.parse(localCall)!;
    final session = AX25Session(radioDeviceId, listen: false)
      ..callSignOverride = local.address
      ..stationIdOverride = local.ssid;
    final connection = _AgwpeConnection(
      clientId: clientId,
      localCall: localCall,
      remoteCall: remoteCall,
      port: port,
      pid: pid,
      incoming: incoming,
      session: session,
    );
    state.connections[_connectionKey(localCall, remoteCall)] = connection;
    session.onStateChanged = (sender, sessionState) =>
        _onSessionStateChanged(connection, sessionState);
    session.onDataReceivedWithPid = (sender, receivedPid, data) =>
        _onSessionDataReceived(connection, receivedPid, data);
    session.onError = (sender, error) => _onSessionError(connection, error);
    return connection;
  }

  // ---------------------------------------------------------------------------
  // Session -> client bridging
  // ---------------------------------------------------------------------------

  void _onSessionStateChanged(
    _AgwpeConnection connection,
    AX25ConnectionState sessionState,
  ) {
    final server = _server;
    final state = _clients[connection.clientId];
    if (server == null ||
        state == null ||
        !identical(
          state.connections[_connectionKey(
            connection.localCall,
            connection.remoteCall,
          )],
          connection,
        )) {
      return;
    }

    if (sessionState == AX25ConnectionState.connected) {
      final message = connection.incoming
          ? '*** CONNECTED To Station ${connection.remoteCall}\r'
          : '*** CONNECTED With ${connection.remoteCall}\r';
      server.sendFrameToClient(
        connection.clientId,
        AgwpeFrame(
          port: connection.port,
          dataKind: AgwpeDataKind.connect,
          callFrom: connection.remoteCall,
          callTo: connection.localCall,
          data: _asciiBytes(message),
        ),
      );
    } else if (sessionState == AX25ConnectionState.disconnected) {
      server.sendFrameToClient(
        connection.clientId,
        AgwpeFrame(
          port: connection.port,
          dataKind: AgwpeDataKind.disconnect,
          callFrom: connection.remoteCall,
          callTo: connection.localCall,
        ),
      );
      _removeConnection(connection);
    }
  }

  void _onSessionDataReceived(
    _AgwpeConnection connection,
    int pid,
    Uint8List data,
  ) {
    final server = _server;
    if (server == null || data.isEmpty) return;
    if (connection.incoming) connection.pid = pid;
    server.sendFrameToClient(
      connection.clientId,
      AgwpeFrame(
        port: connection.port,
        dataKind: AgwpeDataKind.connectedData,
        pid: pid,
        callFrom: connection.remoteCall,
        callTo: connection.localCall,
        data: Uint8List.fromList(data),
      ),
    );
  }

  void _onSessionError(_AgwpeConnection connection, String error) {
    final server = _server;
    if (server == null) return;
    server.sendFrameToClient(
      connection.clientId,
      AgwpeFrame(
        port: connection.port,
        dataKind: AgwpeDataKind.disconnect,
        callFrom: connection.remoteCall,
        callTo: connection.localCall,
        data: _asciiBytes(
          '*** DISCONNECTED RETRYOUT With ${connection.remoteCall}: $error\r',
        ),
      ),
    );
    _removeConnection(connection);
  }

  void _rejectConnection(AgwpeServer server, int clientId, AgwpeFrame request) {
    server.sendFrameToClient(
      clientId,
      AgwpeFrame(
        port: request.port,
        dataKind: AgwpeDataKind.disconnect,
        callFrom: request.callTo,
        callTo: request.callFrom,
      ),
    );
  }

  void _removeConnection(_AgwpeConnection connection) {
    final state = _clients[connection.clientId];
    final key = _connectionKey(connection.localCall, connection.remoteCall);
    if (identical(state?.connections.remove(key), connection)) {
      connection.session.dispose();
    }
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  bool _isCallsignRegistered(String callsign) {
    for (final state in _clients.values) {
      if (state.registeredCallsigns.contains(callsign)) return true;
    }
    return false;
  }

  static String _connectionKey(String localCall, String remoteCall) {
    String canonical(String callsign) =>
        AX25Address.parse(callsign)?.toString() ?? callsign.toUpperCase();
    return '${canonical(localCall)}>${canonical(remoteCall)}';
  }

  static int _normalizePid(int pid) => pid == 0 ? 0xF0 : pid;

  static String _pidString(int pid) =>
      pid.toRadixString(16).toUpperCase().padLeft(2, '0');

  static String _timestamp(DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
  }

  static String? _readCallsignField(Uint8List data, int offset) {
    final field = data.sublist(offset, offset + 10);
    final end = field.indexOf(0);
    final length = end < 0 ? field.length : end;
    if (field.take(length).any((byte) => byte > 0x7F)) return null;
    return String.fromCharCodes(field.take(length)).trim();
  }

  /// Encodes [text] as ASCII bytes, replacing any non-ASCII code unit with '?'.
  static Uint8List _asciiBytes(String text) {
    final out = Uint8List(text.length);
    for (int i = 0; i < text.length; i++) {
      final c = text.codeUnitAt(i);
      out[i] = c < 0x80 ? c : 0x3F;
    }
    return out;
  }

  /// Stops the server and releases all resources.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _stopServer();
    _broker.dispose();
  }
}
