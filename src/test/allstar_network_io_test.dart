import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/allstar/iax2_network_io.dart';

void main() {
  test('falls back to a resolved IPv4 address when IPv6 binding is unavailable',
      () async {
    final RawDatagramSocket server = await RawDatagramSocket.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    final Completer<Datagram> received = Completer<Datagram>();
    final StreamSubscription<RawSocketEvent> serverSub = server.listen((event) {
      if (event == RawSocketEvent.read && !received.isCompleted) {
        final Datagram? datagram = server.receive();
        if (datagram != null) received.complete(datagram);
      }
    });
    final List<String> diagnostics = <String>[];
    final DartIoIax2Network network = DartIoIax2Network(
      bindSocket: (InternetAddress address, int port) {
        if (address.type == InternetAddressType.IPv6) {
          throw const SocketException('IPv6 disabled for fallback test');
        }
        return RawDatagramSocket.bind(address, port);
      },
      resolveHost: (_) async => <InternetAddress>[
        InternetAddress.loopbackIPv6,
        InternetAddress.loopbackIPv4,
      ],
    )..onDiagnostic = diagnostics.add;

    try {
      await network.open();
      network.send('node.test', server.port, Uint8List.fromList(<int>[1, 2, 3]));

      final Datagram datagram = await received.future.timeout(
        const Duration(seconds: 2),
      );
      expect(datagram.data, <int>[1, 2, 3]);
      expect(diagnostics, contains(contains('正在通过 IPv4')));
    } finally {
      await network.close();
      await serverSub.cancel();
      server.close();
    }
  });

  test('operates over IPv6 when IPv4 binding is unavailable', () async {
    RawDatagramSocket server;
    try {
      server = await RawDatagramSocket.bind(InternetAddress.loopbackIPv6, 0);
    } on SocketException catch (error) {
      markTestSkipped('IPv6 loopback is unavailable on this runner: $error');
      return;
    }
    final Completer<Datagram> received = Completer<Datagram>();
    final StreamSubscription<RawSocketEvent> serverSub = server.listen((event) {
      if (event == RawSocketEvent.read && !received.isCompleted) {
        final Datagram? datagram = server.receive();
        if (datagram != null) received.complete(datagram);
      }
    });
    final List<String> diagnostics = <String>[];
    final DartIoIax2Network network = DartIoIax2Network(
      bindSocket: (InternetAddress address, int port) {
        if (address.type == InternetAddressType.IPv4) {
          throw const SocketException('IPv4 disabled for fallback test');
        }
        return RawDatagramSocket.bind(address, port);
      },
      resolveHost: (_) async => <InternetAddress>[
        InternetAddress.loopbackIPv6,
      ],
    )..onDiagnostic = diagnostics.add;

    try {
      await network.open();
      network.send('node-v6.test', server.port, Uint8List.fromList(<int>[4, 5, 6]));

      final Datagram datagram = await received.future.timeout(
        const Duration(seconds: 2),
      );
      expect(datagram.data, <int>[4, 5, 6]);
      expect(diagnostics, contains(contains('正在通过 IPv6')));
    } finally {
      await network.close();
      await serverSub.cancel();
      server.close();
    }
  });
}
