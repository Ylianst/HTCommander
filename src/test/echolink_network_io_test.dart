import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/echolink/echolink_network_io.dart';

void main() {
  test(
    'directory TCP response never exceeds the requested byte limit',
    () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final sent = Completer<void>();
      final subscription = server.listen((socket) {
        socket.listen((_) async {
          if (sent.isCompleted) return;
          sent.complete();
          socket.add(Uint8List(128));
          await socket.flush();
        });
      });
      final network = DartIoEchoLinkNetwork(directoryPort: server.port);

      try {
        final response = await network.directoryExchange(
          ['127.0.0.1'],
          Uint8List(1),
          maxBytes: 16,
        );
        expect(response, hasLength(16));
      } finally {
        await subscription.cancel();
        await server.close();
      }
    },
  );
}
