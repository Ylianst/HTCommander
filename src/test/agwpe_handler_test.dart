import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/handlers/agwpe_handler.dart';
import 'package:htcommander/radio/ax25_address.dart';
import 'package:htcommander/radio/ax25_packet.dart';
import 'package:htcommander/radio/radio.dart' show TransmitDataFrameData;
import 'package:htcommander/radio/tnc_data_fragment.dart';
import 'package:htcommander/services/agwpe/agwpe_frame.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(DataBroker.reset);
  tearDown(DataBroker.reset);

  test('answers version, port capability, and queue queries', () async {
    final fixture = await _AgwpeFixture.start();
    try {
      fixture.client.send(AgwpeDataKind.version);
      final version = await fixture.client.readFrame();
      expect(version.dataKind, AgwpeDataKind.version);
      expect(version.data, hasLength(8));
      expect(ByteData.sublistView(version.data).getUint16(0, Endian.little), 1);

      fixture.client.send(AgwpeDataKind.askPortCaps);
      final caps = await fixture.client.readFrame();
      expect(caps.dataKind, AgwpeDataKind.askPortCaps);
      expect(caps.data, hasLength(12));
      expect(caps.data[1], 0xFF);

      fixture.client.send(AgwpeDataKind.askPortFramesWaiting);
      final portQueue = await fixture.client.readFrame();
      expect(portQueue.dataKind, AgwpeDataKind.askPortFramesWaiting);
      expect(
        ByteData.sublistView(portQueue.data).getUint32(0, Endian.little),
        0,
      );

      fixture.client.sendFrame(
        AgwpeFrame(
          dataKind: AgwpeDataKind.askConnectionFramesWaiting,
          callFrom: 'N0CALL',
          callTo: 'REMOTE',
        ),
      );
      final connectionQueue = await fixture.client.readFrame();
      expect(
        connectionQueue.dataKind,
        AgwpeDataKind.askConnectionFramesWaiting,
      );
      expect(
        ByteData.sublistView(connectionQueue.data).getUint32(0, Endian.little),
        0,
      );
    } finally {
      await fixture.dispose();
    }
  });

  test('returns twenty heard-station records with AX.25 timestamps', () async {
    final fixture = await _AgwpeFixture.start();
    try {
      final packet = AX25Packet.uiBytes(<AX25Address>[
        AX25Address.parse('APRS')!,
        AX25Address.parse('REMOTE')!,
      ], Uint8List.fromList('heard'.codeUnits));
      DataBroker.dispatch(
        deviceId: 42,
        name: 'UniqueDataFrame',
        data: _packetFragment(packet, incoming: true),
        store: false,
      );

      fixture.client.send(AgwpeDataKind.callsignHeard);
      final frames = <AgwpeFrame>[];
      for (var i = 0; i < 20; i++) {
        frames.add(await fixture.client.readFrame());
      }
      expect(frames, hasLength(20));
      expect(frames.every((frame) => frame.dataKind == 0x48), isTrue);
      expect(
        frames
            .take(2)
            .any(
              (frame) => String.fromCharCodes(
                frame.data.takeWhile((b) => b != 0),
              ).startsWith('REMOTE '),
            ),
        isTrue,
      );
      expect(frames.take(2).every((frame) => frame.data.length > 33), isTrue);
      expect(frames.last.data, hasLength(33));
    } finally {
      await fixture.dispose();
    }
  });

  test('monitoring emits decoded I and S frames', () async {
    final fixture = await _AgwpeFixture.start();
    try {
      fixture.client.send(AgwpeDataKind.monitorToggle);
      await fixture.client.flush();
      final info = Uint8List.fromList(<int>[0x00, 0xFF, 0x01]);
      final informationPacket = AX25Packet(
        addresses: <AX25Address>[
          AX25Address.parse('N0CALL')!,
          AX25Address.parse('REMOTE')!,
        ],
        type: FrameType.iFrame,
        nr: 3,
        ns: 2,
        data: info,
      )..pid = 0xCF;
      DataBroker.dispatch(
        deviceId: 42,
        name: 'UniqueDataFrame',
        data: _packetFragment(informationPacket, incoming: true),
        store: false,
      );

      final information = await fixture.client.readFrame();
      expect(information.dataKind, AgwpeDataKind.monitorInformation);
      expect(information.data, contains(0xFF));
      expect(
        String.fromCharCodes(information.data),
        contains('<I R3 S2 pid=CF Len=3 >'),
      );

      final supervisoryPacket = AX25Packet(
        addresses: <AX25Address>[
          AX25Address.parse('N0CALL')!,
          AX25Address.parse('REMOTE')!,
        ],
        type: FrameType.sFrameRr,
        nr: 4,
      );
      DataBroker.dispatch(
        deviceId: 42,
        name: 'UniqueDataFrame',
        data: _packetFragment(supervisoryPacket, incoming: true),
        store: false,
      );
      final supervisory = await fixture.client.readFrame();
      expect(supervisory.dataKind, AgwpeDataKind.monitorSupervisory);
      expect(String.fromCharCodes(supervisory.data), contains('<RR R4 >'));
    } finally {
      await fixture.dispose();
    }
  });

  test(
    'M transmit confirmation is emitted as monitored T with raw data',
    () async {
      final fixture = await _AgwpeFixture.start();
      try {
        fixture.client.send(AgwpeDataKind.monitorToggle);
        await fixture.client.flush();
        final payload = Uint8List.fromList(<int>[0x00, 0xFF, 0x41]);
        fixture.client.sendFrame(
          AgwpeFrame(
            dataKind: AgwpeDataKind.sendUnproto,
            pid: 0xF0,
            callFrom: 'N0CALL',
            callTo: 'APRS',
            data: payload,
          ),
        );
        await fixture.transmissionReceived;
        expect(fixture.transmissions, hasLength(1));

        DataBroker.dispatch(
          deviceId: 42,
          name: 'DataFrame',
          data: _packetFragment(fixture.transmissions.single, incoming: false),
          store: false,
        );
        final transmitted = await fixture.client.readFrame();
        expect(transmitted.dataKind, AgwpeDataKind.unprotoResponse);
        expect(transmitted.callFrom, 'N0CALL');
        expect(
          transmitted.data.sublist(
            transmitted.data.length - payload.length - 1,
          ),
          Uint8List.fromList(<int>[...payload, 13]),
        );
      } finally {
        await fixture.dispose();
      }
    },
  );

  test('registered callsigns receive incoming AX.25 connections', () async {
    final fixture = await _AgwpeFixture.start();
    try {
      fixture.client.sendFrame(
        AgwpeFrame(
          dataKind: AgwpeDataKind.registerCallsign,
          callFrom: 'N0CALL',
        ),
      );
      final registration = await fixture.client.readFrame();
      expect(registration.dataKind, AgwpeDataKind.registerCallsign);
      expect(registration.data, <int>[1]);

      final sabm = AX25Packet(
        addresses: <AX25Address>[
          AX25Address.parse('N0CALL')!,
          AX25Address.parse('REMOTE')!,
        ],
        type: FrameType.uFrameSabm,
        command: true,
        pollFinal: true,
      );
      DataBroker.dispatch(
        deviceId: 42,
        name: 'UniqueDataFrame',
        data: _packetFragment(sabm, incoming: true),
        store: false,
      );

      final connection = await fixture.client.readFrame();
      expect(connection.dataKind, AgwpeDataKind.connect);
      expect(connection.callFrom, 'REMOTE');
      expect(connection.callTo, 'N0CALL');
      expect(
        String.fromCharCodes(connection.data),
        '*** CONNECTED To Station REMOTE\r',
      );

      fixture.client.sendFrame(
        AgwpeFrame(
          dataKind: AgwpeDataKind.unregisterCallsign,
          callFrom: 'N0CALL',
        ),
      );
      await fixture.client.flush();
      final inboundData = AX25Packet(
        addresses: <AX25Address>[
          AX25Address.parse('N0CALL')!,
          AX25Address.parse('REMOTE')!,
        ],
        type: FrameType.iFrame,
        ns: 0,
        nr: 0,
        data: Uint8List.fromList('still connected'.codeUnits),
      )..pid = 0xF0;
      DataBroker.dispatch(
        deviceId: 42,
        name: 'UniqueDataFrame',
        data: _packetFragment(inboundData, incoming: true),
        store: false,
      );
      final received = await fixture.client.readFrame();
      expect(received.dataKind, AgwpeDataKind.connectedData);
      expect(received.data, 'still connected'.codeUnits);
    } finally {
      await fixture.dispose();
    }
  });

  test('c connections preserve the requested PID for connected data', () async {
    final fixture = await _AgwpeFixture.start();
    try {
      fixture.client.sendFrame(
        AgwpeFrame(
          dataKind: AgwpeDataKind.registerCallsign,
          callFrom: 'N0CALL',
        ),
      );
      await fixture.client.readFrame();

      fixture.client.sendFrame(
        AgwpeFrame(
          dataKind: AgwpeDataKind.connectWithPid,
          pid: 0xCF,
          callFrom: 'N0CALL',
          callTo: 'REMOTE',
        ),
      );
      await fixture.transmissionReceived;
      expect(fixture.transmissions.single.type, FrameType.uFrameSabm);

      final ua = AX25Packet(
        addresses: <AX25Address>[
          AX25Address.parse('N0CALL')!,
          AX25Address.parse('REMOTE')!,
        ],
        type: FrameType.uFrameUa,
        pollFinal: true,
      );
      DataBroker.dispatch(
        deviceId: 42,
        name: 'UniqueDataFrame',
        data: _packetFragment(ua, incoming: true),
        store: false,
      );
      final connected = await fixture.client.readFrame();
      expect(connected.dataKind, AgwpeDataKind.connect);

      final inboundData = AX25Packet(
        addresses: <AX25Address>[
          AX25Address.parse('N0CALL')!,
          AX25Address.parse('REMOTE')!,
        ],
        type: FrameType.iFrame,
        data: Uint8List.fromList('reply'.codeUnits),
      )..pid = 0xCF;
      DataBroker.dispatch(
        deviceId: 42,
        name: 'UniqueDataFrame',
        data: _packetFragment(inboundData, incoming: true),
        store: false,
      );
      final received = await fixture.client.readFrame();
      expect(received.dataKind, AgwpeDataKind.connectedData);
      expect(received.pid, 0xCF);
      expect(received.data, Uint8List.fromList('reply'.codeUnits));

      fixture.client.sendFrame(
        AgwpeFrame(
          dataKind: AgwpeDataKind.connectedData,
          callFrom: 'N0CALL',
          callTo: 'REMOTE',
          data: Uint8List.fromList('packet'.codeUnits),
        ),
      );
      await _expectNoResponse(fixture.client);
      expect(fixture.transmissions, hasLength(2));
      expect(fixture.transmissions.last.type, FrameType.iFrame);
      expect(fixture.transmissions.last.pid, 0xCF);
      expect(
        fixture.transmissions.last.data,
        Uint8List.fromList('packet'.codeUnits),
      );
    } finally {
      await fixture.dispose();
    }
  });

  test('v connects include the requested digipeater path', () async {
    final fixture = await _AgwpeFixture.start();
    try {
      fixture.client.sendFrame(
        AgwpeFrame(
          dataKind: AgwpeDataKind.registerCallsign,
          callFrom: 'N0CALL',
        ),
      );
      await fixture.client.readFrame();
      fixture.client.sendFrame(
        AgwpeFrame(
          dataKind: AgwpeDataKind.connectVia,
          callFrom: 'N0CALL',
          callTo: 'REMOTE',
          data: _viaPayload(<String>['RELAY-1'], ''),
        ),
      );

      await fixture.transmissionReceived;
      expect(
        fixture.transmissions.single.addresses.map(
          (address) => address.toString(),
        ),
        <String>['REMOTE', 'N0CALL', 'RELAY-1'],
      );
      expect(fixture.transmissions.single.type, FrameType.uFrameSabm);
    } finally {
      await fixture.dispose();
    }
  });

  test(
    'k mode streams the received raw AX.25 frame and ignores TX frames',
    () async {
      final fixture = await _AgwpeFixture.start();
      try {
        fixture.client.send(AgwpeDataKind.rawMonitorToggle);
        await fixture.client.flush();

        final received = _frameBytes();
        DataBroker.dispatch(
          deviceId: 1,
          name: 'UniqueDataFrame',
          data: _fragment(received, incoming: true),
          store: false,
        );

        final frame = await fixture.client.readFrame();
        expect(frame.dataKind, AgwpeDataKind.rawMonitorFrame);
        expect(frame.data, Uint8List.fromList(<int>[0, ...received]));

        final nonUiFrame = _nonUiFrameBytes();
        DataBroker.dispatch(
          deviceId: 1,
          name: 'UniqueDataFrame',
          data: _fragment(nonUiFrame, incoming: true),
          store: false,
        );
        final nonUiMonitor = await fixture.client.readFrame();
        expect(nonUiMonitor.dataKind, AgwpeDataKind.rawMonitorFrame);
        expect(nonUiMonitor.data, Uint8List.fromList(<int>[0, ...nonUiFrame]));

        DataBroker.dispatch(
          deviceId: 1,
          name: 'UniqueDataFrame',
          data: _fragment(received, incoming: false),
          store: false,
        );
        await expectLater(
          fixture.client.readFrame().timeout(const Duration(milliseconds: 100)),
          throwsA(isA<TimeoutException>()),
        );
      } finally {
        await fixture.dispose();
      }
    },
  );

  test(
    'm mode includes digipeater path and H-bit markers in U monitor text',
    () async {
      final fixture = await _AgwpeFixture.start();
      try {
        fixture.client.send(AgwpeDataKind.monitorToggle);
        await fixture.client.flush();

        final received = _frameBytes();
        DataBroker.dispatch(
          deviceId: 1,
          name: 'UniqueDataFrame',
          data: _fragment(received, incoming: true),
          store: false,
        );

        final frame = await fixture.client.readFrame();
        expect(frame.dataKind, AgwpeDataKind.monitorUnproto);
        expect(frame.pid, 0xF0);
        final text = String.fromCharCodes(frame.data);
        expect(text, contains('Fm N0CALL To APRS Via WIDE1-1*,WIDE2-1'));
        expect(text, contains('<UI pid=F0 Len=7 >'));
        expect(text, contains('\rpayload\r'));
        expect(text, isNot(contains('N0CALL-0')));
      } finally {
        await fixture.dispose();
      }
    },
  );

  test('V transmits UNPROTO with digipeater path and header PID', () async {
    final fixture = await _AgwpeFixture.start();
    try {
      fixture.client.sendFrame(
        AgwpeFrame(
          dataKind: AgwpeDataKind.sendUnprotoVia,
          pid: 0xCF,
          callFrom: 'N0CALL',
          callTo: 'APRS',
          data: _viaPayload(<String>['WIDE1-1', 'WIDE2-1'], 'payload'),
        ),
      );

      await _expectNoResponse(fixture.client);
      final packet = fixture.transmissions.single;
      expect(packet.addresses.map((address) => address.toString()), <String>[
        'APRS',
        'N0CALL',
        'WIDE1-1',
        'WIDE2-1',
      ]);
      expect(packet.pid, 0xCF);
      expect(packet.data, Uint8List.fromList('payload'.codeUnits));
    } finally {
      await fixture.dispose();
    }
  });

  test('M uses the PID in the AGWPE header', () async {
    final fixture = await _AgwpeFixture.start();
    try {
      fixture.client.sendFrame(
        AgwpeFrame(
          dataKind: AgwpeDataKind.sendUnproto,
          pid: 0xCC,
          callFrom: 'N0CALL',
          callTo: 'APRS',
          data: Uint8List.fromList('payload'.codeUnits),
        ),
      );

      await _expectNoResponse(fixture.client);
      expect(fixture.transmissions.single.pid, 0xCC);
      expect(fixture.transmissions.single.addresses, hasLength(2));
    } finally {
      await fixture.dispose();
    }
  });

  test('K transmits a raw UI frame unchanged', () async {
    final fixture = await _AgwpeFixture.start();
    try {
      final rawFrame = _frameBytes();
      fixture.client.sendFrame(
        AgwpeFrame(
          dataKind: AgwpeDataKind.rawTransmit,
          data: Uint8List.fromList(<int>[0, ...rawFrame]),
        ),
      );

      await fixture.transmissionReceived;
      final packet = fixture.transmissions.single;
      expect(packet.toByteArray(), rawFrame);
      expect(packet.type, FrameType.uFrameUi);
      expect(packet.addresses, hasLength(4));
    } finally {
      await fixture.dispose();
    }
  });

  test('K transmits valid non-UI raw frames', () async {
    final fixture = await _AgwpeFixture.start();
    try {
      final rawFrame = _nonUiFrameBytes();
      fixture.client.sendFrame(
        AgwpeFrame(
          dataKind: AgwpeDataKind.rawTransmit,
          data: Uint8List.fromList(<int>[0, ...rawFrame]),
        ),
      );

      await fixture.transmissionReceived;
      expect(fixture.transmissions.single.toByteArray(), rawFrame);
      expect(fixture.transmissions.single.type, FrameType.sFrameRr);
    } finally {
      await fixture.dispose();
    }
  });

  test('K rejects malformed raw frames and nonzero port bytes', () async {
    final fixture = await _AgwpeFixture.start();
    try {
      final uiFrame = _frameBytes();
      final cases = <Uint8List>[
        Uint8List.fromList(<int>[0, ...uiFrame.sublist(0, 15)]),
        Uint8List.fromList(<int>[1, ...uiFrame]),
      ];
      for (final data in cases) {
        fixture.client.sendFrame(
          AgwpeFrame(dataKind: AgwpeDataKind.rawTransmit, data: data),
        );
      }
      await _expectNoResponse(fixture.client);
      expect(fixture.transmissions, isEmpty);
    } finally {
      await fixture.dispose();
    }
  });

  test('V rejects a truncated digipeater list', () async {
    final fixture = await _AgwpeFixture.start();
    try {
      fixture.client.sendFrame(
        AgwpeFrame(
          dataKind: AgwpeDataKind.sendUnprotoVia,
          callFrom: 'N0CALL',
          callTo: 'APRS',
          data: Uint8List.fromList(<int>[1, ...'WIDE1-1'.codeUnits]),
        ),
      );
      await _expectNoResponse(fixture.client);
      expect(fixture.transmissions, isEmpty);
    } finally {
      await fixture.dispose();
    }
  });
}

Uint8List _viaPayload(List<String> digis, String info) {
  final data = <int>[digis.length];
  for (final digi in digis) {
    final bytes = digi.codeUnits;
    data.addAll(bytes);
    data.addAll(List<int>.filled(10 - bytes.length, 0));
  }
  data.addAll(info.codeUnits);
  return Uint8List.fromList(data);
}

Uint8List _frameBytes() {
  final destination = AX25Address.parse('APRS')!;
  final source = AX25Address.parse('N0CALL')!;
  final usedHop = AX25Address.parse('WIDE1-1')!..crBit1 = true;
  final unusedHop = AX25Address.parse('WIDE2-1')!;
  final packet = AX25Packet.uiBytes(<AX25Address>[
    destination,
    source,
    usedHop,
    unusedHop,
  ], Uint8List.fromList('payload'.codeUnits));
  return packet.toByteArray();
}

Uint8List _nonUiFrameBytes() => AX25Packet(
  addresses: <AX25Address>[
    AX25Address.parse('APRS')!,
    AX25Address.parse('N0CALL')!,
  ],
  type: FrameType.sFrameRr,
).toByteArray();

TncDataFragment _packetFragment(AX25Packet packet, {required bool incoming}) =>
    _fragment(packet.toByteArray(), incoming: incoming)..radioDeviceId = 42;

TncDataFragment _fragment(Uint8List data, {required bool incoming}) =>
    TncDataFragment(
      finalFragment: true,
      fragmentId: 0,
      data: Uint8List.fromList(data),
      channelId: -1,
      regionId: -1,
      incoming: incoming,
      frameType: FragmentFrameType.ax25,
    );

Future<void> _expectNoResponse(_AgwpeTestClient client) async {
  await expectLater(
    client.readFrame().timeout(const Duration(milliseconds: 100)),
    throwsA(isA<TimeoutException>()),
  );
}

class _AgwpeFixture {
  _AgwpeFixture(
    this.handler,
    this.client,
    this._transmitBroker,
    this.transmissions,
    this._transmissionReceived,
  );

  final AgwpeHandler handler;
  final _AgwpeTestClient client;
  final DataBrokerClient _transmitBroker;
  final List<AX25Packet> transmissions;
  final Completer<void> _transmissionReceived;

  Future<void> get transmissionReceived => _transmissionReceived.future;

  static Future<_AgwpeFixture> start() async {
    final reservation = await ServerSocket.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    final port = reservation.port;
    await reservation.close();

    DataBroker.dispatch(
      deviceId: 0,
      name: 'agwpeServerPort',
      data: port,
      store: true,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'agwpeServerEnabled',
      data: 1,
      store: true,
    );
    DataBroker.dispatch(
      deviceId: 1,
      name: 'ConnectedRadios',
      data: <Map<String, int>>[
        <String, int>{'DeviceId': 42},
      ],
      store: true,
    );
    final transmitBroker = DataBrokerClient();
    final transmissions = <AX25Packet>[];
    final transmissionReceived = Completer<void>();
    transmitBroker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'TransmitDataFrame',
      callback: (_, _, data) {
        if (data is TransmitDataFrameData && data.packet != null) {
          transmissions.add(data.packet!);
          if (!transmissionReceived.isCompleted) {
            transmissionReceived.complete();
          }
        }
      },
    );
    final handler = AgwpeHandler()..init();

    Socket socket;
    try {
      socket = await Socket.connect(
        InternetAddress.loopbackIPv4,
        port,
      ).timeout(const Duration(seconds: 2));
    } catch (_) {
      handler.dispose();
      transmitBroker.dispose();
      rethrow;
    }
    return _AgwpeFixture(
      handler,
      _AgwpeTestClient(socket),
      transmitBroker,
      transmissions,
      transmissionReceived,
    );
  }

  Future<void> dispose() async {
    handler.dispose();
    _transmitBroker.dispose();
    await client.dispose();
  }
}

class _AgwpeTestClient {
  _AgwpeTestClient(this._socket) : _chunks = StreamIterator(_socket);

  final Socket _socket;
  final StreamIterator<Uint8List> _chunks;
  Uint8List _buffer = Uint8List(0);

  void send(int dataKind) => sendFrame(AgwpeFrame(dataKind: dataKind));

  void sendFrame(AgwpeFrame frame) => _socket.add(frame.toBytes());

  Future<void> flush() => _socket.flush();

  Future<AgwpeFrame> readFrame() async {
    while (true) {
      final parsed = AgwpeFrame.tryParse(_buffer);
      if (parsed != null) {
        _buffer = Uint8List.fromList(
          Uint8List.sublistView(_buffer, parsed.consumed),
        );
        return parsed.frame;
      }
      if (!await _chunks.moveNext()) {
        throw StateError('AGWPE server closed the connection');
      }
      final chunk = _chunks.current;
      _buffer = Uint8List(_buffer.length + chunk.length)
        ..setRange(0, _buffer.length, _buffer)
        ..setRange(_buffer.length, _buffer.length + chunk.length, chunk);
    }
  }

  Future<void> dispose() async {
    await _chunks.cancel();
    _socket.destroy();
  }
}
