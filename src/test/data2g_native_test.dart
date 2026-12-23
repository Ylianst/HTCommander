// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/hamlib/data2g/data2g_native.dart' as d2g;

/// Two Data2G FM stations back to back through a noisy channel, through our C
/// ABI (native/data2g_fm_ffi.cpp), as Data2G's own test_engine.cpp runs two
/// engines: connect, move bytes, disconnect.
void main() {
  test('reports the FM profile', () {
    expect(d2g.sampleRate, 16000);
    expect(d2g.protocolVersion, greaterThan(0));
    expect(d2g.version, startsWith('Data2G '));
  }, skip: !d2g.supported);

  test('two stations connect, exchange data and disconnect', () {
    d2g.setTxPath('mic');
    final a = d2g.NativeData2gFm(
      callsign: 'N0AAA',
      timing: const d2g.Data2gTiming(
        pttDelaySeconds: 0.1,
        txLatencySeconds: 0,
        turnSeconds: 1.0,
      ),
      seed: 1,
    );
    final b = d2g.NativeData2gFm(
      callsign: 'N0BBB',
      timing: const d2g.Data2gTiming(
        pttDelaySeconds: 0.1,
        txLatencySeconds: 0,
        turnSeconds: 1.0,
      ),
      seed: 2,
    );
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    b.setAnalysis(true);

    const block = 1600; // 0.1 s, upstream's block
    final rng = math.Random(7);
    double noise() {
      // ~ -40 dBFS Gaussian noise
      final u1 = rng.nextDouble() + 1e-12, u2 = rng.nextDouble();
      return 0.01 * math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
    }

    var bo = Float32List(block);
    final x = Float32List(block);
    final aLines = <String>[], bLines = <String>[];
    final received = BytesBuilder();
    final bursts = <d2g.Data2gBurst>[];

    void run(double seconds, bool Function() done) {
      for (var i = 0; i < seconds * 10 && !done(); i++) {
        for (var j = 0; j < block; j++) {
          x[j] = 0.5 * bo[j] + noise();
        }
        final na = Float32List(block);
        a.step(x, na);
        for (var j = 0; j < block; j++) {
          x[j] = 0.5 * na[j] + noise();
        }
        final nb = Float32List(block);
        b.step(x, nb);
        bo = nb;
        aLines.addAll(a.takeLines());
        bLines.addAll(b.takeLines());
        received.add(b.takeData());
        a.takeTx();
        b.takeTx();
        final burst = b.takeBurst();
        if (burst != null) bursts.add(burst);
      }
    }

    b.command('LISTEN ON');
    a.command('CONNECT N0AAA N0BBB');
    bool connected(List<String> l) => l.any((s) => s.startsWith('CONNECTED'));
    run(60, () => connected(aLines) && connected(bLines));
    expect(aLines.where((l) => l.startsWith('CONNECTED')), isNotEmpty);
    expect(bLines.where((l) => l.startsWith('CONNECTED')), isNotEmpty);

    final payload = Uint8List.fromList(
      List.generate(3000, (i) => (i * 31 + 7) & 0xff),
    );
    a.dataIn(payload);
    run(120, () => received.length >= payload.length);
    expect(received.toBytes(), payload);

    a.command('DISCONNECT');
    run(60, () => aLines.any((l) => l.startsWith('DISCONNECTED')));
    expect(aLines.where((l) => l.startsWith('DISCONNECTED')), isNotEmpty);

    final heard = bursts.where((b) => !b.lost && b.decoded > 0).toList();
    expect(heard, isNotEmpty);
    expect(heard.first.submode, isNotEmpty);
    expect(heard.first.snrDb, isNotNull);
    expect(heard.any((b) => b.iq.isNotEmpty && b.points.isNotEmpty), isTrue);
  }, skip: !d2g.supported, timeout: const Timeout(Duration(minutes: 5)));
}
