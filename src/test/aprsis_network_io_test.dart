import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/aprsis/aprsis_network_io.dart';

void main() {
  test('APRS-IS TCP transport sends and receives over IPv6 loopback', () async {
    final ServerSocket server;
    try {
      server = await ServerSocket.bind(InternetAddress.loopbackIPv6, 0);
    } on SocketException catch (error) {
      markTestSkipped('IPv6 loopback is unavailable on this runner: $error');
      return;
    }

    final accepted = server.first.timeout(const Duration(seconds: 2));
    final transport = DartIoAprsIsNetwork(
      connectTimeout: const Duration(seconds: 2),
    );
    Socket? peer;
    StreamSubscription<String>? peerSubscription;
    try {
      final received = transport.incoming.first.timeout(
        const Duration(seconds: 2),
      );
      await transport.connect('::1', server.port);
      peer = await accepted;
      peer.write('# IPv6 test banner\r\n');
      expect(await received, contains('# IPv6 test banner'));

      final sent = Completer<String>();
      peerSubscription = peer
          .cast<List<int>>()
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
            if (!sent.isCompleted) sent.complete(line);
          });
      transport.sendLine('N0CALL>APRS:IPv6 test');
      expect(
        await sent.future.timeout(const Duration(seconds: 2)),
        'N0CALL>APRS:IPv6 test',
      );
    } finally {
      await peerSubscription?.cancel();
      peer?.destroy();
      await transport.close();
      await server.close();
    }
  });
}
