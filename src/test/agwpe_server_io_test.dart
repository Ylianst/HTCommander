import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/services/agwpe/agwpe_server.dart';
import 'package:htcommander/services/agwpe/agwpe_frame.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('binds the unauthenticated AGWPE server to loopback only', () async {
    final server = AgwpeServer(0);
    try {
      expect(await server.start(), isTrue);
      expect(server.boundAddress, '127.0.0.1');
      expect(server.boundPort, greaterThan(0));
    } finally {
      server.dispose();
    }
  });

  test('rejects oversized AGWPE payload declarations', () {
    final header = Uint8List(AgwpeFrame.headerLength);
    ByteData.sublistView(
      header,
    ).setUint32(28, AgwpeFrame.maxPayloadLength + 1, Endian.little);
    expect(() => AgwpeFrame.tryParse(header), throwsFormatException);
  });

  test('closes an AGWPE client that declares an oversized payload', () async {
    final server = AgwpeServer(0);
    final connected = Completer<void>();
    final disconnected = Completer<void>();
    server.onClientConnected = (_) => connected.complete();
    server.onClientDisconnected = (_) => disconnected.complete();
    Socket? client;
    try {
      expect(await server.start(), isTrue);
      client = await Socket.connect('127.0.0.1', server.boundPort!);
      await connected.future.timeout(const Duration(seconds: 2));
      final header = Uint8List(AgwpeFrame.headerLength);
      ByteData.sublistView(
        header,
      ).setUint32(28, AgwpeFrame.maxPayloadLength + 1, Endian.little);
      client.add(header);
      await client.flush();
      await disconnected.future.timeout(const Duration(seconds: 2));
    } finally {
      client?.destroy();
      server.dispose();
    }
  });
}
