import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/services/mqtt/mqtt_client_facade.dart';

void main() {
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
