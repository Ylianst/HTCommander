// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/hamlib/vardefm/native_receiver_types.dart';
import 'package:htcommander/hamlib/vardefm/vardefm_link.dart';
import 'package:htcommander/hamlib/vardefm/vardefm_protocol.dart';

VardeFmRxResult _receive(VardeFmTxBurst burst, {int? session}) {
  final payload = Uint8List.fromList(
    burst.payload.expand((word) => word).toList(),
  );
  final codewordOk = Uint8List(burst.header.codewords)
    ..fillRange(0, burst.header.codewords, 1);
  return VardeFmRxResult(
    header: burst.header.copyWith(session: session).pack(),
    payload: payload,
    codewordOk: codewordOk,
    snrDb: 20,
  );
}

void main() {
  group('VardeFM direct link', () {
    test('connects, transfers data, and cumulatively acknowledges it', () {
      final caller = VardeFmLink(wide: true, seed: 1);
      final listener = VardeFmLink(wide: true, seed: 2)
        ..setMyCalls(['LA2BBB'])
        ..setListen(true);

      expect(caller.connect(0, 'LA1AAA', 'LA2BBB'), isTrue);
      final request = caller.poll(0, busy: false)!;
      caller.txDone(0.1);
      listener.onBurst(0.2, _receive(request));
      expect(listener.state, VardeFmLinkState.connected);

      final ack = listener.poll(0.5, busy: false)!;
      expect(ack.header.kind, VardeFmKind.connectAck.index);
      expect(ack.header.codewords, 1);
      expect(unpackVardeFmCalls(ack.payload.single)?.source, 'LA2BBB');
      listener.txDone(0.6);
      caller.onBurst(0.7, _receive(ack));
      expect(caller.state, VardeFmLinkState.connected);

      final message = Uint8List.fromList(List.generate(120, (i) => i));
      caller.sendData(message);
      expect(caller.poll(1, busy: false), isNull);
      expect(caller.poll(2, busy: false), isNull);
      final dataBurst = caller.poll(3, busy: false)!;
      expect(dataBurst.header.kind, VardeFmKind.data.index);
      caller.txDone(3.1);

      listener.onBurst(
        3.2,
        _receive(dataBurst, session: (dataBurst.header.session + 1) & 0xff),
      );
      expect(
        listener.takeEvents().where(
          (event) => event.kind == VardeFmLinkEventKind.data,
        ),
        isEmpty,
      );
      listener.onBurst(3.3, _receive(dataBurst));
      final received = listener
          .takeEvents()
          .where((event) => event.kind == VardeFmLinkEventKind.data)
          .single;
      expect(received.data, message);

      final dataAck = listener.poll(3.6, busy: false)!;
      expect(dataAck.header.kind, VardeFmKind.data.index);
      expect(dataAck.header.codewords, 0);
      listener.txDone(3.7);
      caller.onBurst(3.8, _receive(dataAck));
      expect(caller.queuedBytes, 0);

      caller.disconnect(4);
      final disconnect = caller.poll(4.4, busy: false)!;
      expect(disconnect.header.kind, VardeFmKind.disconnect.index);
      caller.txDone(4.5);
      listener.onBurst(4.6, _receive(disconnect));
      final disconnectAck = listener.poll(4.9, busy: false)!;
      expect(disconnectAck.header.kind, VardeFmKind.disconnectAck.index);
      listener.txDone(5);
      caller.onBurst(5.1, _receive(disconnectAck));
      expect(caller.state, VardeFmLinkState.idle);
      expect(listener.state, VardeFmLinkState.listening);
      listener.onBurst(5.2, _receive(disconnect));
      final repeatedAck = listener.poll(5.5, busy: false)!;
      expect(repeatedAck.header.kind, VardeFmKind.disconnectAck.index);
      listener.txDone(5.6);
    });

    test('retries unacknowledged data after its response timeout', () {
      final caller = VardeFmLink(wide: true, seed: 3);
      final listener = VardeFmLink(wide: true, seed: 4)
        ..setMyCalls(['LA2BBB'])
        ..setListen(true);
      expect(caller.connect(0, 'LA1AAA', 'LA2BBB'), isTrue);
      final request = caller.poll(0, busy: false)!;
      caller.txDone(0.1);
      listener.onBurst(0.2, _receive(request));
      final ack = listener.poll(0.5, busy: false)!;
      listener.txDone(0.6);
      caller.onBurst(0.7, _receive(ack));

      caller.sendData(Uint8List.fromList([0x41, 0x42]));
      expect(caller.poll(1, busy: false), isNull);
      expect(caller.poll(2, busy: false), isNull);
      final first = caller.poll(3, busy: false)!;
      caller.txDone(3.1);
      expect(caller.poll(4.4, busy: false), isNull);
      final retry = caller.poll(5, busy: false)!;
      expect(retry.retry, 1);
      expect(
        unpackVardeFmSegment(retry.header.level, retry.payload.single)?.data,
        unpackVardeFmSegment(first.header.level, first.payload.single)?.data,
      );
    });
  });
}
