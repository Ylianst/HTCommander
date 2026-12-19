import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/aprsis/aprsis_network_io.dart';

void main() {
  test('APRS-IS lines decode as UTF-8 even when split across reads', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final transport = DartIoAprsIsNetwork(
      connectTimeout: const Duration(seconds: 2),
    );
    Socket? peer;
    try {
      final accepted = server.first.timeout(const Duration(seconds: 2));
      final text = StringBuffer();
      final done = Completer<void>();
      transport.incoming.listen((chunk) {
        text.write(chunk);
        if (text.toString().endsWith('end\n') && !done.isCompleted) done.complete();
      });
      await transport.connect('127.0.0.1', server.port);
      peer = await accepted;
      final message = utf8.encode('N0CALL>APRS::W1AW     :héllo 👍{1\r\n');
      final split = message.indexOf(0xF0) + 2; // Inside the emoji.
      peer.add(message.sublist(0, split));
      await peer.flush();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      peer.add([...message.sublist(split), 0x60, 0xFF, 0x0A]);
      peer.add(utf8.encode('end\n'));
      await peer.flush();
      await done.future.timeout(const Duration(seconds: 2));
      expect(
        text.toString(),
        'N0CALL>APRS::W1AW     :héllo 👍{1\r\n`\u00FF\nend\n',
      );
    } finally {
      peer?.destroy();
      await transport.close();
      await server.close();
    }
  });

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
