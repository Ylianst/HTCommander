import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/radio/radio_transport.dart';
import 'package:htcommander/radio/websocket_transport.dart';

DiscoveredDevice _hostDevice(int port) => DiscoveredDevice(
  id: 'ws://127.0.0.1:$port/websocket.aspx',
  name: 'Test host',
  type: BluetoothType.ble,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'times out a stalled WebSocket handshake and reconnects with a cap',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      var requestCount = 0;
      final serverSub = server.listen((_) {
        // Leave the upgrade unanswered to simulate a stalled proxy or route.
        requestCount++;
      });
      final transport = WebSocketRadioTransport(
        connectTimeout: const Duration(milliseconds: 40),
        minReconnectDelay: const Duration(milliseconds: 10),
        maxReconnectDelay: const Duration(milliseconds: 20),
      );

      try {
        final watch = Stopwatch()..start();
        expect(await transport.connect(_hostDevice(server.port)), isTrue);
        watch.stop();
        expect(watch.elapsed, lessThan(const Duration(milliseconds: 500)));
        expect(transport.lastConnectionError, isNotNull);
        expect(transport.state, TransportState.connecting);

        await Future<void>.delayed(const Duration(milliseconds: 140));
        expect(requestCount, greaterThanOrEqualTo(2));

        await transport.disconnect();
        // A handshake can already be in flight when disconnect is requested;
        // allow its server-side request event to arrive before checking that
        // no subsequent retry is scheduled.
        await Future<void>.delayed(const Duration(milliseconds: 80));
        final countAfterInFlightHandshake = requestCount;
        await Future<void>.delayed(const Duration(milliseconds: 80));
        expect(requestCount, countAfterInFlightHandshake);
      } finally {
        await transport.dispose();
        await serverSub.cancel();
        await server.close(force: true);
      }
    },
  );

  test(
    'reconnects after a dropped socket and resets the connection error',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final firstSocketClosed = Completer<void>();
      var requestCount = 0;
      final serverSub = server.listen((request) async {
        requestCount++;
        final socket = await WebSocketTransformer.upgrade(request);
        socket.add('wasconnected');
        if (requestCount == 1) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await socket.close();
          if (!firstSocketClosed.isCompleted) firstSocketClosed.complete();
        }
      });
      final transport = WebSocketRadioTransport(
        connectTimeout: const Duration(seconds: 1),
        minReconnectDelay: const Duration(milliseconds: 10),
        maxReconnectDelay: const Duration(milliseconds: 20),
      );

      try {
        expect(await transport.connect(_hostDevice(server.port)), isTrue);
        await firstSocketClosed.future.timeout(const Duration(seconds: 2));
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(requestCount, greaterThanOrEqualTo(2));
        expect(transport.state, TransportState.connected);
        expect(transport.lastConnectionError, isNull);
      } finally {
        await transport.disconnect();
        await transport.dispose();
        await serverSub.cancel();
        await server.close(force: true);
      }
    },
  );
}
