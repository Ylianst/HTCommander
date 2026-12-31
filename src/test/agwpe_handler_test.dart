import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/handlers/agwpe_handler.dart';
import 'package:htcommander/radio/ax25_address.dart';
import 'package:htcommander/radio/ax25_packet.dart';
import 'package:htcommander/radio/tnc_data_fragment.dart';
import 'package:htcommander/services/agwpe/agwpe_frame.dart';
import 'package:htcommander/services/data_broker.dart';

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

class _AgwpeFixture {
  _AgwpeFixture(this.handler, this.client);

  final AgwpeHandler handler;
  final _AgwpeTestClient client;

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
    final handler = AgwpeHandler()..init();

    Socket socket;
    try {
      socket = await Socket.connect(
        InternetAddress.loopbackIPv4,
        port,
      ).timeout(const Duration(seconds: 2));
    } catch (_) {
      handler.dispose();
      rethrow;
    }
    return _AgwpeFixture(handler, _AgwpeTestClient(socket));
  }

  Future<void> dispose() async {
    handler.dispose();
    await client.dispose();
  }
}

class _AgwpeTestClient {
  _AgwpeTestClient(this._socket) : _chunks = StreamIterator(_socket);

  final Socket _socket;
  final StreamIterator<Uint8List> _chunks;
  Uint8List _buffer = Uint8List(0);

  void send(int dataKind) {
    _socket.add(AgwpeFrame(dataKind: dataKind).toBytes());
  }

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
