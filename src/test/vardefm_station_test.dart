// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/hamlib/vardefm/native_modulator.dart';
import 'package:htcommander/hamlib/vardefm/vardefm_link.dart';
import 'package:htcommander/hamlib/vardefm/vardefm_protocol.dart';
import 'package:htcommander/hamlib/vardefm/vardefm_station.dart';

void main() {
  test(
    'native stations exchange a decodable direct connect request and ack',
    () {
      final caller = VardeFmStation(
        bandwidth: VardeFmBandwidth.narrow,
        callsign: 'LA1AAA',
        seed: 1,
      );
      final listener = VardeFmStation(
        bandwidth: VardeFmBandwidth.narrow,
        callsign: 'LA2BBB',
        seed: 2,
      )..setListen(true);
      addTearDown(caller.dispose);
      addTearDown(listener.dispose);

      expect(caller.connect(0, 'LA1AAA', 'LA2BBB'), isTrue);
      final request = caller.poll(0, busy: false)!;
      final requestHeardAt = request.duration + 0.3;
      listener.pushRx(request.samples, now: requestHeardAt);
      expect(
        listener.takeEvents().any(
          (event) => event.kind == VardeFmLinkEventKind.connected,
        ),
        isTrue,
      );

      VardeFmStationTx? ack;
      var now = requestHeardAt + 0.25;
      var ackStart = now;
      for (var attempt = 0; attempt < 10 && ack == null; attempt++) {
        ack = listener.poll(now, busy: false);
        if (ack != null) ackStart = now;
        now += 0.2;
      }
      final ackBurst = ack!;
      expect(ackBurst.header.kind, VardeFmKind.connectAck.index);

      final ackHeardAt = ackStart + ackBurst.duration + 0.3;
      caller.pushRx(ackBurst.samples, now: ackHeardAt);
      caller.poll(ackHeardAt, busy: false);
      expect(caller.link.state, VardeFmLinkState.connected);
      expect(
        caller.takeEvents().any(
          (event) => event.kind == VardeFmLinkEventKind.connected,
        ),
        isTrue,
      );
    },
    skip: !nativeVardeFmSupported,
  );
}
