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
        expect(frame.data, received);

        final nonUiFrame = _nonUiFrameBytes();
        DataBroker.dispatch(
          deviceId: 1,
          name: 'UniqueDataFrame',
          data: _fragment(nonUiFrame, incoming: true),
          store: false,
        );
        final nonUiMonitor = await fixture.client.readFrame();
        expect(nonUiMonitor.dataKind, AgwpeDataKind.rawMonitorFrame);
        expect(nonUiMonitor.data, nonUiFrame);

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

      final response = await fixture.client.readFrame();
      final packet = fixture.transmissions.single;
      expect(response.dataKind, AgwpeDataKind.unprotoResponse);
      expect(
        String.fromCharCodes(response.data),
        contains('Via WIDE1-1,WIDE2-1'),
      );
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

      await fixture.client.readFrame();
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

  test('K rejects malformed and non-UI raw frames', () async {
    final fixture = await _AgwpeFixture.start();
    try {
      final uiFrame = _frameBytes();
      final cases = <Uint8List>[
        Uint8List.fromList(<int>[0, ..._nonUiFrameBytes(), 0, 0]),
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
