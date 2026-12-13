import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/winlink/imap_server.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('binds unauthenticated IMAP service to loopback only', () async {
    final server = ImapServer(0);
    try {
      expect(await server.start(), isTrue);
      expect(server.boundAddress, '127.0.0.1');
      expect(server.boundPort, greaterThan(0));
    } finally {
      server.dispose();
    }
  });

  test('closes IMAP clients that send an oversized command line', () async {
    final server = ImapServer(0);
    Socket? client;
    final closed = Completer<void>();
    try {
      expect(await server.start(), isTrue);
      client = await Socket.connect('127.0.0.1', server.boundPort!);
      client.listen((_) {}, onDone: closed.complete);
      client.add(Uint8List(64 * 1024 + 1));
      await client.flush();
      await closed.future.timeout(const Duration(seconds: 2));
    } finally {
      client?.destroy();
      server.dispose();
    }
  });

  test('accepts many short IMAP commands in one large socket event', () async {
    final server = ImapServer(0);
    Socket? client;
    final finalResponseReceived = Completer<void>();
    try {
      expect(await server.start(), isTrue);
      client = await Socket.connect('127.0.0.1', server.boundPort!);
      client.listen(
        (data) {
          if (String.fromCharCodes(data).contains('Z OK NOOP completed') &&
              !finalResponseReceived.isCompleted) {
            finalResponseReceived.complete();
          }
        },
      );
      final commands = StringBuffer()
        ..writeAll(List<String>.filled(9000, 'A NOOP\r\n'))
        ..write('Z NOOP\r\n');
      client.add(Uint8List.fromList(commands.toString().codeUnits));
      await client.flush();
      await finalResponseReceived.future.timeout(const Duration(seconds: 5));
    } finally {
      client?.destroy();
      server.dispose();
    }
  });
}
