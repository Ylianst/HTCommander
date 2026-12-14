import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/echolink/echolink_network_io.dart';

void main() {
  test('releases the audio socket when control socket binding fails', () async {
    RawDatagramSocket? firstSocket;
    int? firstSocketPort;
    var bindCount = 0;
    final network = DartIoEchoLinkNetwork(
      bindDatagram: (address, port) async {
        bindCount++;
        if (bindCount == 1) {
          firstSocket = await RawDatagramSocket.bind(
            InternetAddress.loopbackIPv4,
            0,
          );
          firstSocketPort = firstSocket!.port;
          return firstSocket!;
        }
        throw const SocketException('simulated control port conflict');
      },
    );

    await expectLater(network.open(), throwsA(isA<SocketException>()));
    final releasedPort = firstSocketPort!;
    firstSocket = null;

    final replacement = await RawDatagramSocket.bind(
      InternetAddress.loopbackIPv4,
      releasedPort,
    );
    replacement.close();
  });

  test(
    'directory TCP rejects responses over the requested byte limit',
    () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final sent = Completer<void>();
      final subscription = server.listen((socket) {
        socket.listen((_) async {
          if (sent.isCompleted) return;
          sent.complete();
          socket.add(Uint8List(128));
          await socket.flush();
          await socket.close();
        });
      });
      final network = DartIoEchoLinkNetwork(directoryPort: server.port);

      try {
        await expectLater(
          network.directoryExchange(
            ['127.0.0.1'],
            Uint8List(1),
            maxBytes: 16,
          ),
          throwsA(isA<StateError>()),
        );
      } finally {
        await subscription.cancel();
        await server.close();
      }
    },
  );

  test('directory TCP accepts a response exactly at the byte limit', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final subscription = server.listen((socket) {
      socket.listen((_) async {
        socket.add(Uint8List(16));
        await socket.flush();
        await socket.close();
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
  });
}
