// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:ffi';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/hamlib/vardefm/native_modulator.dart';
import 'package:htcommander/hamlib/vardefm/native_receiver.dart';

const _asset = 'package:htcommander/vardefm_dsp';

@Native<Int32 Function()>(assetId: _asset, symbol: 'ht_vfm_simd_width')
external int _simdWidth();

@Native<Int32 Function(Int32, Pointer<Uint64>)>(
  assetId: _asset,
  symbol: 'ht_vfm_code_hash',
)
external int _hash(int k, Pointer<Uint64> out);

@Native<Int32 Function(Int32, Pointer<Uint8>, Int32, Pointer<Uint8>, Int32)>(
  assetId: _asset,
  symbol: 'ht_vfm_ldpc_encode',
)
external int _encode(
  int k,
  Pointer<Uint8> info,
  int infoLength,
  Pointer<Uint8> out,
  int outLength,
);

@Native<
  Int32 Function(
    Int32,
    Pointer<Float>,
    Int32,
    Int32,
    Int32,
    Int32,
    Pointer<Uint8>,
    Int32,
    Pointer<Uint8>,
    Int32,
  )
>(assetId: _asset, symbol: 'ht_vfm_ldpc_decode')
external int _decode(
  int k,
  Pointer<Float> llrs,
  int llrLength,
  int words,
  int maxIterations,
  int simd,
  Pointer<Uint8> out,
  int outLength,
  Pointer<Uint8> iterations,
  int iterationsLength,
);

@Native<
  Int32 Function(Int32, Pointer<Uint8>, Int32, Int32, Pointer<Uint8>, Int32)
>(assetId: _asset, symbol: 'ht_vfm_encode_slots')
external int _encodeSlots(
  int k,
  Pointer<Uint8> data,
  int dataLength,
  int words,
  Pointer<Uint8> slots,
  int slotsLength,
);

@Native<
  Int32 Function(
    Int32,
    Pointer<Float>,
    Int32,
    Int32,
    Int32,
    Pointer<Uint8>,
    Int32,
    Pointer<Uint8>,
    Int32,
  )
>(assetId: _asset, symbol: 'ht_vfm_decode_slots')
external int _decodeSlots(
  int k,
  Pointer<Float> slots,
  int slotsLength,
  int words,
  int simd,
  Pointer<Uint8> data,
  int dataLength,
  Pointer<Uint8> ok,
  int okLength,
);

@Native<
  Int32 Function(
    Int32,
    Float,
    Pointer<Uint8>,
    Pointer<Uint8>,
    Int32,
    Pointer<Float>,
    Int32,
  )
>(assetId: _asset, symbol: 'ht_vfm_modulate')
external int _modulate(
  int mode,
  double txDelay,
  Pointer<Uint8> header,
  Pointer<Uint8> payload,
  int payloadLength,
  Pointer<Float> out,
  int outLength,
);

@Native<
  Int32 Function(
    Int32,
    Pointer<Float>,
    Int32,
    Int32,
    Int32,
    Pointer<Uint8>,
    Pointer<Uint8>,
    Int32,
    Pointer<Int32>,
    Pointer<Uint8>,
    Int32,
    Pointer<Float>,
  )
>(assetId: _asset, symbol: 'ht_vfm_rx_decode_at')
external int _rxDecodeAt(
  int mode,
  Pointer<Float> samples,
  int sampleCount,
  int bStart,
  int simd,
  Pointer<Uint8> headerOut,
  Pointer<Uint8> payloadOut,
  int payloadCapacity,
  Pointer<Int32> payloadLength,
  Pointer<Uint8> okOut,
  int okCapacity,
  Pointer<Float> snrDb,
);

// Upstream construction_is_stable, vardeFM 747c319.
const _graphs = {
  96: 0xe396c10e22fe3079,
  1200: 0x6a2bd917f6074504,
  1600: 0x5b2b815ca332d0a6,
  1800: 0x949f456cabe38f31,
  2000: 0xcfb5fd93569416b2,
};

int _sign(int bit) => bit == 0 ? 1 : -1;

int _slotHash(Iterable<int> slots) => slots.fold(
  0x811c9dc5,
  (hash, bit) => ((hash ^ bit) * 0x01000193) & 0xffffffff,
);

int _crc16(List<int> bytes) {
  int crc = 0xffff;
  for (final byte in bytes) {
    crc ^= byte << 8;
    for (int bit = 0; bit < 8; bit++) {
      crc = ((crc << 1) ^ ((crc & 0x8000) == 0 ? 0 : 0x1021)) & 0xffff;
    }
  }
  return crc;
}

List<int> _header(int level, int words) {
  final bytes = [
    0x54,
    0xf6,
    0x2f,
    0x1a,
    0xbc,
    0xde,
    0xf1,
    0x23,
    0x45,
    0x61,
    0,
    0,
  ];
  bytes[1] = (bytes[1] & 0xe0) | (level << 2) | (words >> 3);
  bytes[2] = (bytes[2] & 0x1f) | ((words & 7) << 5);
  final crc = _crc16(bytes.sublist(0, 10));
  bytes[10] = crc >> 8;
  bytes[11] = crc & 0xff;
  return bytes;
}

void main() {
  group('VardeFM native FEC', () {
    test('all five PEG graphs match the pinned upstream hashes', () {
      using((arena) {
        final hash = arena<Uint64>();
        for (final entry in _graphs.entries) {
          expect(_hash(entry.key, hash), 0);
          expect(hash.value, entry.value, reason: 'k=${entry.key}');
        }
      });
    });

    test('recovers all code sizes after a deterministic symbol error', () {
      using((arena) {
        final random = Random(197);
        for (final k in _graphs.keys) {
          final n = k == 96 ? 400 : 2400;
          final info = arena<Uint8>(k);
          final code = arena<Uint8>(n);
          final llrs = arena<Float>(n);
          final decoded = arena<Uint8>(k);
          final iterations = arena<Uint8>();
          for (int i = 0; i < k; i++) {
            info[i] = random.nextInt(2);
          }
          expect(_encode(k, info, k, code, n), 0);
          for (int i = 0; i < n; i++) {
            llrs[i] = i == 30
                ? -_sign(code[i]).toDouble()
                : _sign(code[i]) * double.infinity;
          }
          expect(_decode(k, llrs, n, 1, 50, 0, decoded, k, iterations, 1), 0);
          expect(iterations.value, inInclusiveRange(1, 50));
          expect(decoded.asTypedList(k), info.asTypedList(k), reason: 'k=$k');
        }
      });
    });

    test('SIMD matches scalar on mixed good and failed words and a tail', () {
      using((arena) {
        const k = 1600, n = 2400, words = 5;
        if (Abi.current() == Abi.windowsX64 ||
            Abi.current() == Abi.linuxX64 ||
            Abi.current() == Abi.macosX64 ||
            Abi.current() == Abi.macosArm64) {
          expect(_simdWidth(), 4);
        }
        final llrs = arena<Float>(words * n);
        final expected = arena<Uint8>(words * k);
        final code = arena<Uint8>(n);
        final scalar = arena<Uint8>(words * k);
        final vector = arena<Uint8>(words * k);
        final scalarCounts = arena<Uint8>(words);
        final vectorCounts = arena<Uint8>(words);
        final random = Random(424);
        for (int word = 0; word < words; word++) {
          final info = expected + word * k;
          for (int i = 0; i < k; i++) {
            info[i] = random.nextInt(2);
          }
          expect(_encode(k, info, k, code, n), 0);
          for (int i = 0; i < n; i++) {
            llrs[word * n + i] = word == 1
                ? (random.nextDouble() - 0.5) * 0.9
                : word == 2 && i % 11 == 0
                ? -_sign(code[i]) * 2.0
                : _sign(code[i]) * 12.0;
          }
        }
        int run(int simd, Pointer<Uint8> out, Pointer<Uint8> counts) => _decode(
          k,
          llrs,
          words * n,
          words,
          50,
          simd,
          out,
          words * k,
          counts,
          words,
        );
        expect(run(0, scalar, scalarCounts), 0);
        expect(run(1, vector, vectorCounts), 0);
        expect(
          vectorCounts.asTypedList(words),
          scalarCounts.asTypedList(words),
        );
        expect(vector.asTypedList(words * k), scalar.asTypedList(words * k));
        expect(vectorCounts[0], 1);
        expect(vectorCounts[1], 0);
        expect((vector + k).asTypedList(k), everyElement(0));
        expect(vectorCounts[2], greaterThan(1));
        for (final word in [0, 2, 3, 4]) {
          expect(
            (vector + word * k).asTypedList(k),
            (expected + word * k).asTypedList(k),
            reason: 'word $word',
          );
        }
      });
    });

    test('rejects short output and NaN LLRs without modifying output', () {
      using((arena) {
        final llrs = arena<Float>(400);
        final out = arena<Uint8>(96);
        final iterations = arena<Uint8>()..value = 7;
        out[0] = 123;
        expect(_decode(96, llrs, 400, 1, 50, 1, out, 95, iterations, 1), -1);
        llrs[399] = double.nan;
        expect(_decode(96, llrs, 400, 1, 50, 1, out, 96, iterations, 1), -1);
        expect(out[0], 123);
        expect(iterations.value, 7);
      });
    });

    test('header and burst-wide payload slot order match wire fixtures', () {
      // Independent fixtures calculated from the draft v0 bit/CRC/PEG rules.
      final header = [
        0x54,
        0xf6,
        0x2f,
        0x1a,
        0xbc,
        0xde,
        0xf1,
        0x23,
        0x45,
        0x61,
        0x32,
        0x2a,
      ];
      final payload = [
        for (int word = 0; word < 2; word++)
          for (int i = 0; i < 146; i++) (i * 73 + word * 41) & 255,
      ];
      using((arena) {
        for (final (k, words, n, bytes, hash) in [
          (96, 1, 400, header, 0x737270ba),
          (1200, 2, 2400, payload, 0x0c0b1b75),
        ]) {
          final data = arena<Uint8>(bytes.length);
          data.asTypedList(bytes.length).setAll(0, bytes);
          final slots = arena<Uint8>(n * words);
          final llrs = arena<Float>(n * words);
          final got = arena<Uint8>(bytes.length);
          final ok = arena<Uint8>(words);
          expect(
            _encodeSlots(k, data, bytes.length, words, slots, n * words),
            0,
          );
          expect(_slotHash(slots.asTypedList(n * words)), hash);
          for (int i = 0; i < n * words; i++) {
            llrs[i] = _sign(slots[i]) * 12.0;
          }
          expect(
            _decodeSlots(
              k,
              llrs,
              n * words,
              words,
              1,
              got,
              bytes.length,
              ok,
              words,
            ),
            0,
          );
          expect(ok.asTypedList(words), everyElement(1));
          expect(got.asTypedList(bytes.length), bytes);
        }
      });
    });

    test('CRC rejects parity-valid words with no wire framing', () {
      using((arena) {
        // All-zero slots deinterleave to the all-zero LDPC codeword, which
        // passes parity. Descrambling reveals bytes without a valid wire CRC.
        for (final (k, n, length) in [(96, 400, 12), (1200, 2400, 146)]) {
          final llrs = arena<Float>(n);
          llrs.asTypedList(n).fillRange(0, n, 4.0);
          final data = arena<Uint8>(length);
          data.asTypedList(length).fillRange(0, length, 0xff);
          final ok = arena<Uint8>()..value = 1;
          expect(_decodeSlots(k, llrs, n, 1, 0, data, length, ok, 1), 0);
          expect(ok.value, 0);
          expect(data.asTypedList(length), everyElement(0));
        }
      });
    });

    test('preserves unknown header kinds but rejects invalid level fields', () {
      using((arena) {
        final header = arena<Uint8>(12);
        final slots = arena<Uint8>(400);
        final llrs = arena<Float>(400);
        final out = arena<Uint8>(12);
        final ok = arena<Uint8>();
        final unknown = [
          0xf4,
          0xf6,
          0x2f,
          0x1a,
          0xbc,
          0xde,
          0xf1,
          0x23,
          0x45,
          0x61,
          0xef,
          0x13,
        ];
        header.asTypedList(12).setAll(0, unknown);
        expect(_encodeSlots(96, header, 12, 1, slots, 400), 0);
        for (int i = 0; i < 400; i++) {
          llrs[i] = _sign(slots[i]) * 12.0;
        }
        expect(_decodeSlots(96, llrs, 400, 1, 0, out, 12, ok, 1), 0);
        expect(ok.value, 1);
        expect(out.asTypedList(12), unknown);

        header[1] = 0xfe; // Reserved level 7, with the CRC recomputed.
        header[10] = 0xc6;
        header[11] = 0xec;
        expect(_encodeSlots(96, header, 12, 1, slots, 400), -1);
      });
    });

    test('modulates complete narrow and wide bursts at every level', () {
      using((arena) {
        const nfft = [1024, 512], ncp = [128, 64], dataBins = [40, 50];
        const bitsPerSymbol = [1, 2, 2, 4, 4, 6, 6];
        const infoBits = [1200, 1200, 1800, 1200, 1800, 1600, 2000];
        const targetRms = [
          [0.30, 0.30, 0.30, 0.30, 0.30, 0.25, 0.25],
          [0.50, 0.50, 0.50, 0.40, 0.40, 0.30, 0.30],
        ];
        const headerSymbols = [10, 8], leaderSymbols = [5, 9];
        for (int mode = 0; mode < 2; mode++) {
          for (int level = 0; level < 7; level++) {
            const words = 1;
            final payloadBytes = infoBits[level] ~/ 8 - 4;
            final payload = arena<Uint8>(payloadBytes);
            for (int i = 0; i < payloadBytes; i++) {
              payload[i] = (i * 73 + level * 17) & 255;
            }
            final packedHeader = _header(level, words);
            final header = arena<Uint8>(12);
            header.asTypedList(12).setAll(0, packedHeader);
            final dataSymbols = 2400 ~/ (dataBins[mode] * bitsPerSymbol[level]);
            final symbolLength = nfft[mode] + ncp[mode];
            final expectedSamples =
                (leaderSymbols[mode] + 2 + headerSymbols[mode] + dataSymbols) *
                symbolLength;
            final out = arena<Float>(expectedSamples);
            final actual = _modulate(
              mode,
              0.1,
              header,
              payload,
              payloadBytes,
              out,
              expectedSamples,
            );
            expect(actual, expectedSamples, reason: 'mode $mode level $level');
            final samples = out.asTypedList(actual);
            expect(samples.every((sample) => sample.isFinite), isTrue);
            expect(samples.every((sample) => sample.abs() <= 1.0), isTrue);
            final rms = sqrt(
              samples.fold<double>(0, (sum, sample) => sum + sample * sample) /
                  actual,
            );
            expect(rms, greaterThan(targetRms[mode][level] * 0.75));
            expect(rms, lessThanOrEqualTo(targetRms[mode][level] + 1e-5));

            final decodedHeader = arena<Uint8>(12);
            final decodedPayload = arena<Uint8>(payloadBytes);
            final decodedOk = arena<Uint8>(words);
            final decodedLength = arena<Int32>();
            final snr = arena<Float>();
            final bStart =
                leaderSymbols[mode] * symbolLength + symbolLength + ncp[mode];
            expect(
              _rxDecodeAt(
                mode,
                out,
                actual,
                bStart,
                1,
                decodedHeader,
                decodedPayload,
                payloadBytes,
                decodedLength,
                decodedOk,
                words,
                snr,
              ),
              0,
              reason: 'RX mode $mode level $level',
            );
            expect(decodedHeader.asTypedList(12), packedHeader);
            expect(decodedLength.value, payloadBytes);
            expect(decodedOk.asTypedList(words), everyElement(1));
            expect(
              decodedPayload.asTypedList(payloadBytes),
              payload.asTypedList(payloadBytes),
            );
            expect(snr.value.isFinite, isTrue);

            final second = arena<Float>(expectedSamples);
            expect(
              _modulate(
                mode,
                0.1,
                header,
                payload,
                payloadBytes,
                second,
                expectedSamples,
              ),
              expectedSamples,
            );
            expect(second.asTypedList(actual), samples);
          }
        }
      });
    });

    test('modulates header-only bursts and rejects short capacity', () {
      using((arena) {
        for (int mode = 0; mode < 2; mode++) {
          final header = arena<Uint8>(12);
          header.asTypedList(12).setAll(0, _header(0, 0));
          const symbolLength = [1152, 576];
          const headerSymbols = [10, 8];
          const leaderSymbols = [5, 9];
          final samples =
              (leaderSymbols[mode] + 2 + headerSymbols[mode]) *
              symbolLength[mode];
          final out = arena<Float>(samples);
          expect(
            _modulate(
              mode,
              0.1,
              header,
              Pointer<Uint8>.fromAddress(0),
              0,
              out,
              samples,
            ),
            samples,
          );
          expect(
            _modulate(
              mode,
              0.1,
              header,
              Pointer<Uint8>.fromAddress(0),
              0,
              out,
              samples - 1,
            ),
            -1,
          );
        }
      });
    });

    test('Dart native modulator wrapper returns one complete burst', () {
      final header = Uint8List.fromList(_header(0, 1));
      final payload = Uint8List.fromList(
        List.generate(146, (i) => (i * 73) & 255),
      );
      final samples = modulateVardeFmBurst(
        bandwidth: VardeFmBandwidth.narrow,
        txDelaySeconds: 0.1,
        header: header,
        payload: payload,
      );
      expect(samples.length, 88704);
      expect(samples.every((sample) => sample.isFinite), isTrue);
    });

    for (final bandwidth in VardeFmBandwidth.values) {
      test(
        'streaming $bandwidth finds adjacent bursts across chunk boundaries',
        () {
          final narrow = bandwidth == VardeFmBandwidth.narrow;
          final words = narrow ? 11 : 24;
          final prefix = narrow ? 128 : 64;
          final dataHeader = Uint8List.fromList(_header(4, words));
          final ackHeader = Uint8List.fromList(_header(0, 0));
          final payload = Uint8List.fromList(
            List.generate(words * 221, (i) => (i * 43 + i ~/ 221) & 255),
          );
          final data = modulateVardeFmBurst(
            bandwidth: bandwidth,
            txDelaySeconds: 0,
            header: dataHeader,
            payload: payload,
          );
          final ack = modulateVardeFmBurst(
            bandwidth: bandwidth,
            txDelaySeconds: 0,
            header: ackHeader,
            payload: Uint8List(0),
          );
          const lead = 35023;
          final audio = Float32List(lead + data.length + ack.length);
          final noise = Random(774);
          for (var i = 0; i < audio.length; i++) {
            final signal = i < lead
                ? 0
                : i < lead + data.length
                ? data[i - lead]
                : ack[i - lead - data.length];
            audio[i] =
                -0.65 * signal +
                0.06 * sin(2 * pi * 156.7 * i / 48000) +
                (noise.nextDouble() - 0.5) * 0.006;
          }
          audio[17] = double.nan;
          audio[235] = double.infinity;
          audio[lead - 1] = -100;

          final receiver = createVardeFmReceiver(bandwidth: bandwidth);
          addTearDown(receiver.dispose);
          expect(
            receiver.push(Float32List.sublistView(audio, 0, lead)),
            isEmpty,
          );
          final frames = <VardeFmRxResult>[];
          const sizes = [1, 31, 323, 570, 1025, 127, 13];
          for (int start = lead, i = 0; start < audio.length; i++) {
            final end = min(start + sizes[i % sizes.length], audio.length);
            frames.addAll(
              receiver.push(Float32List.sublistView(audio, start, end)),
            );
            start = end;
          }
          expect(frames, hasLength(2));
          expect(frames[0].header, dataHeader);
          expect(frames[0].payload, payload);
          expect(frames[0].codewordOk, hasLength(words));
          expect(frames[0].codewordOk, everyElement(1));
          expect(frames[0].endSample, closeTo(lead + data.length, prefix ~/ 4));
          expect(frames[1].header, ackHeader);
          expect(frames[1].payload, isEmpty);
          expect(frames[1].codewordOk, isEmpty);
          expect(frames[1].endSample, closeTo(audio.length, prefix ~/ 4));
          expect(receiver.push(Float32List(5000)), isEmpty);

          final bulk = createVardeFmReceiver(bandwidth: bandwidth);
          addTearDown(bulk.dispose);
          final contiguous = bulk.push(audio, captureConstellation: true);
          expect(
            contiguous.map((burst) => burst.endSample),
            frames.map((burst) => burst.endSample),
          );
          expect(contiguous.first.payload, payload);
          expect(contiguous.last.header, ackHeader);
          expect(
            frames.map((burst) => burst.constellation),
            everyElement(isNull),
          );
          expect(contiguous.first.constellation, hasLength(2 * 512));
          final headerIq = contiguous.last.constellation!;
          expect(headerIq.length, inInclusiveRange(2, 2 * 512));
          final headerPointsNearBpsk = [
            for (var i = 0; i < headerIq.length; i += 2)
              if ((headerIq[i].abs() - 1).abs() < 0.3 &&
                  headerIq[i + 1].abs() < 0.3)
                i,
          ];
          expect(headerPointsNearBpsk.length, greaterThan(headerIq.length / 4));
        },
      );
    }

    test(
      'streaming RX resets pending data and searches past an invalid header',
      () {
        const bandwidth = VardeFmBandwidth.wide;
        final data = modulateVardeFmBurst(
          bandwidth: bandwidth,
          txDelaySeconds: 0,
          header: Uint8List.fromList(_header(0, 1)),
          payload: Uint8List(146),
        );
        final ackHeader = Uint8List.fromList(_header(2, 0));
        final ack = modulateVardeFmBurst(
          bandwidth: bandwidth,
          txDelaySeconds: 0,
          header: ackHeader,
          payload: Uint8List(0),
        );
        final receiver = createVardeFmReceiver(bandwidth: bandwidth);
        addTearDown(receiver.dispose);
        const split = 9007;
        expect(receiver.push(Float32List.sublistView(data, 0, split)), isEmpty);
        expect(receiver.isBusy, isTrue);
        receiver.reset();
        expect(receiver.isBusy, isFalse);
        expect(receiver.push(Float32List.sublistView(data, split)), isEmpty);

        final invalidHeader = Float32List(ack.length)
          ..setRange(0, 2 * 576, ack); // Only the preambles survive.
        final tail = Float32List(invalidHeader.length + ack.length)
          ..setAll(0, invalidHeader)
          ..setAll(invalidHeader.length, ack);
        final frames = receiver.push(tail);
        expect(frames, hasLength(1));
        expect(frames.single.header, ackHeader);
        expect(frames.single.endSample, closeTo(data.length + tail.length, 16));
        receiver.dispose();
        expect(() => receiver.push(Float32List(0)), throwsStateError);
      },
    );

    test('carrier sense rejects a sub-tone and learns a steady background', () {
      final receiver = createVardeFmReceiver(bandwidth: VardeFmBandwidth.wide);
      addTearDown(receiver.dispose);
      Float32List tone(double hz, double amplitude, int length) =>
          Float32List.fromList(
            List.generate(
              length,
              (i) => amplitude * sin(2 * pi * hz * i / 48000),
            ),
          );
      expect(receiver.push(Float32List(4800)), isEmpty);
      expect(receiver.push(tone(254.1, 0.35, 24000)), isEmpty);
      expect(receiver.isBusy, isFalse);
      expect(receiver.push(tone(1500, 0.08, 4800)), isEmpty);
      expect(receiver.isBusy, isTrue);
      expect(receiver.push(Float32List(4800)), isEmpty);
      expect(receiver.isBusy, isTrue);
      expect(receiver.push(Float32List(4800)), isEmpty);
      expect(receiver.isBusy, isFalse);
      expect(receiver.push(tone(1500, 0.08, 288000)), isEmpty);
      expect(receiver.isBusy, isFalse);
    });

    test('unknown burst kinds hold busy without masking a known burst', () {
      const bandwidth = VardeFmBandwidth.wide;
      final receiver = createVardeFmReceiver(bandwidth: bandwidth);
      addTearDown(receiver.dispose);
      final unknown = _header(1, 5);
      unknown[0] = (5 << 5) | (unknown[0] & 31);
      final crc = _crc16(unknown.sublist(0, 10));
      unknown[10] = crc >> 8;
      unknown[11] = crc & 255;
      final data = modulateVardeFmBurst(
        bandwidth: bandwidth,
        txDelaySeconds: 0,
        header: Uint8List.fromList(unknown),
        payload: Uint8List(5 * 146),
      );
      final ackHeader = Uint8List.fromList(_header(0, 0));
      final ack = modulateVardeFmBurst(
        bandwidth: bandwidth,
        txDelaySeconds: 0,
        header: ackHeader,
        payload: Uint8List(0),
      );
      expect(
        receiver.push(Float32List.sublistView(data, 0, 10 * 576)),
        isEmpty,
      );
      expect(receiver.push(Float32List(24000)), isEmpty);
      expect(receiver.isBusy, isTrue);
      final frames = receiver.push(ack);
      expect(frames.single.header, ackHeader);
      expect(receiver.isBusy, isTrue);
      expect(receiver.push(Float32List(data.length)), isEmpty);
      expect(receiver.isBusy, isFalse);
    });

    test('wide 16QAM receiver decodes a noisy five-codeword SIMD batch', () {
      using((arena) {
        const mode = 1, level = 3, words = 5;
        const payloadBytes = 146, symbolLength = 576;
        const ncp = 64, leaderSymbols = 4;
        final payload = Uint8List.fromList(
          List.generate(words * payloadBytes, (i) => (i * 73 + 19) & 255),
        );
        final headerBytes = Uint8List.fromList(_header(level, words));
        final header = arena<Uint8>(12);
        final payloadInput = arena<Uint8>(payload.length);
        header.asTypedList(12).setAll(0, headerBytes);
        payloadInput.asTypedList(payload.length).setAll(0, payload);
        const payloadSymbols = words * 12;
        const sampleCount =
            (leaderSymbols + 2 + 8 + payloadSymbols) * symbolLength;
        final clean = arena<Float>(sampleCount);
        expect(
          _modulate(
            mode,
            0.04,
            header,
            payloadInput,
            payload.length,
            clean,
            sampleCount,
          ),
          sampleCount,
        );

        final received = arena<Float>(sampleCount);
        final noise = Random(999);
        for (int i = 0; i < sampleCount; i++) {
          received[i] = clean[i] * 0.65 + (noise.nextDouble() - 0.5) * 0.004;
        }
        final bStart = leaderSymbols * symbolLength + symbolLength + ncp;
        final decodedHeader = arena<Uint8>(12);
        final decodedPayload = arena<Uint8>(payload.length);
        final ok = arena<Uint8>(words);
        final decodedLength = arena<Int32>();
        final snr = arena<Float>();
        expect(
          _rxDecodeAt(
            mode,
            received,
            sampleCount,
            bStart,
            1,
            decodedHeader,
            decodedPayload,
            payload.length,
            decodedLength,
            ok,
            words,
            snr,
          ),
          0,
        );
        expect(decodedHeader.asTypedList(12), headerBytes);
        expect(decodedLength.value, payload.length);
        expect(ok.asTypedList(words), everyElement(1));
        expect(decodedPayload.asTypedList(payload.length), payload);
        expect(snr.value, greaterThan(20));

        final wrapperResult = decodeVardeFmBurst(
          bandwidth: VardeFmBandwidth.wide,
          samples: Float32List.fromList(received.asTypedList(sampleCount)),
          preambleBBodyStart: bStart,
        );
        expect(wrapperResult.header, headerBytes);
        expect(wrapperResult.payload, payload);
        expect(wrapperResult.codewordOk, everyElement(1));
        expect(wrapperResult.snrDb, greaterThan(20));

        decodedHeader[0] = 0xa5;
        decodedPayload[0] = 0x5a;
        decodedLength.value = 1234;
        expect(
          _rxDecodeAt(
            mode,
            received,
            sampleCount - ncp ~/ 2 - 1,
            bStart,
            1,
            decodedHeader,
            decodedPayload,
            payload.length,
            decodedLength,
            ok,
            words,
            snr,
          ),
          -3,
        );
        expect(decodedHeader[0], 0xa5);
        expect(decodedPayload[0], 0x5a);
        expect(decodedLength.value, 1234);
      });
    });
  }, skip: !(Platform.isWindows || Platform.isLinux || Platform.isMacOS));
}
