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
      expect(diagnostics, contains(contains('Connecting via IPv4')));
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
      expect(diagnostics, contains(contains('Connecting via IPv6')));
    } finally {
      await network.close();
      await serverSub.cancel();
      server.close();
    }
  });

  test(
    'keeps sending on the cached IP while an expired DNS entry refreshes',
    () async {
      final RawDatagramSocket server = await RawDatagramSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
      );
      final List<Datagram> received = <Datagram>[];
      final List<Completer<Datagram>> waiters = <Completer<Datagram>>[];
      final StreamSubscription<RawSocketEvent> serverSub = server.listen((event) {
        if (event != RawSocketEvent.read) return;
        final Datagram? datagram = server.receive();
        if (datagram == null) return;
        if (waiters.isNotEmpty) {
          waiters.removeAt(0).complete(datagram);
        } else {
          received.add(datagram);
        }
      });
      Future<Datagram> nextDatagram() {
        if (received.isNotEmpty) {
          return Future<Datagram>.value(received.removeAt(0));
        }
        final Completer<Datagram> waiter = Completer<Datagram>();
        waiters.add(waiter);
        return waiter.future.timeout(const Duration(seconds: 2));
      }

      var now = DateTime.utc(2026, 1, 1);
      var lookups = 0;
      final Completer<List<InternetAddress>> refresh =
          Completer<List<InternetAddress>>();
      final DartIoIax2Network network = DartIoIax2Network(
        clock: () => now,
        resolveHost: (_) {
          lookups++;
          if (lookups == 1) {
            return Future<List<InternetAddress>>.value(
              <InternetAddress>[InternetAddress.loopbackIPv4],
            );
          }
          return refresh.future;
        },
      );

      try {
        await network.open();
        network.send('node.test', server.port, Uint8List.fromList(<int>[1]));
        expect((await nextDatagram()).data, <int>[1]);

        now = now.add(const Duration(minutes: 6));
        network.send('node.test', server.port, Uint8List.fromList(<int>[2]));
        expect((await nextDatagram()).data, <int>[2]);
        expect(lookups, 2, reason: 'expired DNS should refresh in background');

        network.send('node.test', server.port, Uint8List.fromList(<int>[3]));
        expect((await nextDatagram()).data, <int>[3]);
        refresh.completeError(const SocketException('DNS refresh failed'));
        await Future<void>.delayed(Duration.zero);

        network.send('node.test', server.port, Uint8List.fromList(<int>[4]));
        expect((await nextDatagram()).data, <int>[4]);
        expect(lookups, 2, reason: 'failed DNS refresh should be rate limited');

        now = now.add(const Duration(seconds: 31));
        network.send('node.test', server.port, Uint8List.fromList(<int>[5]));
        expect((await nextDatagram()).data, <int>[5]);
        expect(lookups, 3, reason: 'DNS refresh should retry after backoff');
      } finally {
        if (!refresh.isCompleted) {
          refresh.complete(<InternetAddress>[InternetAddress.loopbackIPv4]);
        }
        await network.close();
        await serverSub.cancel();
        server.close();
      }
    },
  );

  test(
    'coalesces IAX2 datagrams while the first DNS lookup is pending',
    () async {
      final RawDatagramSocket server = await RawDatagramSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
      );
      final List<Datagram> received = <Datagram>[];
      final Completer<Datagram> firstDatagram = Completer<Datagram>();
      final StreamSubscription<RawSocketEvent> serverSub = server.listen((event) {
        if (event != RawSocketEvent.read) return;
        final Datagram? datagram = server.receive();
        if (datagram == null) return;
        received.add(datagram);
        if (!firstDatagram.isCompleted) firstDatagram.complete(datagram);
      });
      final Completer<List<InternetAddress>> dns =
          Completer<List<InternetAddress>>();
      var lookups = 0;
      final DartIoIax2Network network = DartIoIax2Network(
        resolveHost: (_) {
          lookups++;
          return dns.future;
        },
      );

      try {
        await network.open();
        network.send('node.test', server.port, Uint8List.fromList(<int>[1]));
        network.send('node.test', server.port, Uint8List.fromList(<int>[2]));
        network.send('node.test', server.port, Uint8List.fromList(<int>[3]));
        expect(
          lookups,
          1,
          reason: 'concurrent sends should share one DNS lookup',
        );

        dns.complete(<InternetAddress>[InternetAddress.loopbackIPv4]);
        final Datagram datagram = await firstDatagram.future.timeout(
          const Duration(seconds: 2),
        );
        expect(datagram.data, <int>[3]);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(
          received,
          hasLength(1),
          reason: 'stale queued frames are coalesced',
        );
      } finally {
        if (!dns.isCompleted) {
          dns.complete(<InternetAddress>[InternetAddress.loopbackIPv4]);
        }
        await network.close();
        await serverSub.cancel();
        server.close();
      }
    },
  );

  test('ignores a DNS result that arrives after the network closes', () async {
    final RawDatagramSocket server = await RawDatagramSocket.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    final List<Datagram> received = <Datagram>[];
    final Completer<Datagram> nextDatagram = Completer<Datagram>();
    final StreamSubscription<RawSocketEvent> serverSub = server.listen((event) {
      if (event != RawSocketEvent.read) return;
      final Datagram? datagram = server.receive();
      if (datagram == null) return;
      received.add(datagram);
      if (!nextDatagram.isCompleted) nextDatagram.complete(datagram);
    });
    final Completer<List<InternetAddress>> oldDns =
        Completer<List<InternetAddress>>();
    final Completer<List<InternetAddress>> newDns =
        Completer<List<InternetAddress>>();
    var lookups = 0;
    final DartIoIax2Network network = DartIoIax2Network(
      resolveHost: (_) {
        lookups++;
        return lookups == 1 ? oldDns.future : newDns.future;
      },
    );

    try {
      await network.open();
      network.send('node.test', server.port, Uint8List.fromList(<int>[1]));
      expect(lookups, 1);
      await network.close();

      await network.open();
      oldDns.complete(<InternetAddress>[InternetAddress.loopbackIPv4]);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(received, isEmpty, reason: 'closed-session DNS must be discarded');

      network.send('node.test', server.port, Uint8List.fromList(<int>[2]));
      expect(lookups, 2, reason: 'the stale result must not populate the cache');
      newDns.complete(<InternetAddress>[InternetAddress.loopbackIPv4]);
      expect((await nextDatagram.future.timeout(const Duration(seconds: 2))).data,
          <int>[2]);
    } finally {
      if (!oldDns.isCompleted) {
        oldDns.complete(<InternetAddress>[InternetAddress.loopbackIPv4]);
      }
      if (!newDns.isCompleted) {
        newDns.complete(<InternetAddress>[InternetAddress.loopbackIPv4]);
      }
      await network.close();
      await serverSub.cancel();
      server.close();
    }
  });

  test('logs a stable UDP route once instead of once per packet', () async {
    final List<String> diagnostics = <String>[];
    final DartIoIax2Network network = DartIoIax2Network()
      ..onDiagnostic = diagnostics.add;

    try {
      await network.open();
      final String host = InternetAddress.loopbackIPv4.address;
      for (var i = 0; i < 50; i++) {
        network.send(host, 9, Uint8List.fromList(<int>[i]));
      }

      expect(
        diagnostics.where((message) => message.contains('Connecting via')),
        hasLength(1),
      );
    } finally {
      await network.close();
    }
  });

  test('suppresses repeated missing-route diagnostics for UDP sends', () async {
    final List<String> diagnostics = <String>[];
    final DartIoIax2Network network = DartIoIax2Network(
      bindSocket: (InternetAddress address, int port) {
        if (address.type == InternetAddressType.IPv6) {
          throw const SocketException('IPv6 disabled for missing-route test');
        }
        return RawDatagramSocket.bind(address, port);
      },
      resolveHost: (_) async => <InternetAddress>[InternetAddress.loopbackIPv6],
    )..onDiagnostic = diagnostics.add;

    try {
      await network.open();
      for (var i = 0; i < 50; i++) {
        network.send('node-v6.test', 4567, Uint8List.fromList(<int>[i]));
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(
        diagnostics.where(
          (message) =>
              message.contains('No socket with a compatible address family'),
        ),
        hasLength(1),
      );
    } finally {
      await network.close();
    }
  });
}
