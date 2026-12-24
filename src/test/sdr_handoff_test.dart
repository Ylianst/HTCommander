// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/sdr/rtl_tcp_receiver.dart';
import 'package:htcommander/sdr/sdr_handoff.dart';
import 'package:htcommander/services/data_broker.dart';

const _timeout = Duration(seconds: 5);

const SdrSettings _tuned = (
  frequency: 146520000,
  sampleRate: 1024000,
  gain: 200,
  ppm: 3,
  digitalAgc: true,
);

void main() {
  late ServerSocket server;
  late StreamIterator<Socket> peers;

  setUp(() async {
    DataBroker.reset();
    server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    peers = StreamIterator(server);
  });

  tearDown(() async {
    await peers.cancel();
    await server.close();
    DataBroker.reset();
  });

  Future<Socket> nextPeer() async {
    expect(await peers.moveNext().timeout(_timeout), isTrue);
    final peer = peers.current;
    addTearDown(peer.destroy);
    return peer;
  }

  test('the SDR session moves to a detached window and back', () async {
    final main = RtlTcpReceiver();
    final detached = RtlTcpReceiver();
    addTearDown(() {
      main.dispose();
      detached.dispose();
    });

    // The main window hands its session over and disconnects.
    unawaited(main.connect('127.0.0.1', server.port, _tuned));
    final mainPeer = await nextPeer();
    publishSdrSession(sdrSessionOf(main));
    main.disconnect();
    await mainPeer.drain<void>().timeout(_timeout);

    final session = DetachedSdrSession(detached, allowConnect: true);
    addTearDown(session.dispose);
    final detachedPeer = await nextPeer();
    expect(detached.port, server.port);
    expect(detached.settings, _tuned);

    // Closing the window releases the server and records the live session.
    session.release();
    expect(detached.status, SdrStatus.disconnected);
    await detachedPeer.drain<void>().timeout(_timeout);
    final returned = readSdrSession();
    expect(returned?.connected, isTrue);
    expect(returned?.settings, _tuned);

    await resumeSdrSession(main, returned, allowConnect: true);
    await nextPeer();
    expect(main.status, isNot(SdrStatus.disconnected));
  });

  test('a session disconnected in the detached window stays closed', () async {
    publishSdrSession((
      connected: true,
      host: '127.0.0.1',
      port: server.port,
      settings: _tuned,
    ));
    final detached = RtlTcpReceiver();
    addTearDown(detached.dispose);
    final session = DetachedSdrSession(detached, allowConnect: true);
    addTearDown(session.dispose);
    await nextPeer();

    detached.disconnect();
    session.release();

    final main = RtlTcpReceiver();
    addTearDown(main.dispose);
    await resumeSdrSession(main, readSdrSession(), allowConnect: true);
    expect(main.status, SdrStatus.disconnected);
    expect(main.settings, _tuned);
  });
}
