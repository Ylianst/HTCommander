import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/services/mqtt/mqtt_client_facade.dart';

void main() {
  test(
    'MQTT facade reports drops and reconnects with its retry policy',
    () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final acceptedSockets = <Socket>[];
      var acceptedConnections = 0;
      final reconnected = Completer<void>();
      final disconnected = Completer<void>();
      final serverSubscription = server.listen((socket) {
        acceptedSockets.add(socket);
        final attempt = ++acceptedConnections;
        final received = <int>[];
        var replied = false;
        socket.listen((chunk) {
          received.addAll(chunk);
          if (replied || received.isEmpty || received.first != 0x10) return;
          replied = true;
          socket.add(const [0x20, 0x02, 0x00, 0x00]); // Successful CONNACK.
          if (attempt == 1) {
            Timer(const Duration(milliseconds: 100), socket.destroy);
          }
        });
      });
      final facade = MqttClientFacade(url: 'mqtt://127.0.0.1:${server.port}');
      var connectedCount = 0;
      facade.onConnected = () {
        connectedCount++;
        if (connectedCount >= 2 && !reconnected.isCompleted) {
          reconnected.complete();
        }
      };
      facade.onDisconnected = () {
        if (!disconnected.isCompleted) disconnected.complete();
      };

      try {
        expect((await facade.connect()).ok, isTrue);
        await disconnected.future.timeout(const Duration(seconds: 5));
        await reconnected.future.timeout(const Duration(seconds: 10));
        expect(acceptedConnections, greaterThanOrEqualTo(2));
        expect(facade.isConnected, isTrue);
      } finally {
        facade.dispose();
        await serverSubscription.cancel();
        for (final socket in acceptedSockets) {
          socket.destroy();
        }
        await server.close();
      }
    },
  );

  test('MQTT connection test times out when broker never answers', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final acceptedSockets = <Socket>[];
    final subscription = server.listen(acceptedSockets.add);

    try {
      final stopwatch = Stopwatch()..start();
      final result = await MqttClientFacade.testConnection(
        url: 'mqtt://127.0.0.1:${server.port}',
        timeout: const Duration(seconds: 2),
      );

      expect(result.ok, isFalse);
      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 5)));
      expect(acceptedSockets, isNotEmpty);
    } finally {
      await subscription.cancel();
      for (final socket in acceptedSockets) {
        socket.destroy();
      }
      await server.close();
    }
  });
}
