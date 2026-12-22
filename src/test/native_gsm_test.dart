// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/gsm/gsm_codec.dart';
import 'package:htcommander/gsm/gsm_resampler.dart';
import 'package:htcommander/gsm/native_gsm.dart';

Int16List _samples(int packet, Random random) => Int16List.fromList(
  List.generate(
    640,
    (i) => switch (packet % 8) {
      0 => 0,
      1 => 32767,
      2 => -32768,
      3 => i.isEven ? 32767 : -32768,
      4 => i == 0 ? 32767 : 0,
      5 => random.nextInt(7) - 3,
      6 => (sin((packet * 640 + i) * 0.17) * 24000).round(),
      _ => random.nextInt(65536) - 32768,
    },
  ),
);

void main() {
  for (final simd in [false, true]) {
    test(
      'native GSM simd=$simd preserves sparse frame boundaries and tails',
      () {
        final native = createNativeGsmEncoder(simd: simd)!;
        final reference = GsmEncoder();
        final silence = Int16List(640);
        final out = Uint8List(132);
        try {
          for (final index in [
            0,
            1,
            7,
            8,
            15,
            16,
            151,
            152,
            158,
            159,
            160,
            319,
            320,
            479,
            480,
            639,
          ]) {
            for (final amplitude in [-32768, -8, -1, 1, 7, 8, 32767]) {
              native.reset();
              reference.reset();
              final pcm = Int16List(640)..[index] = amplitude;
              native.encode(pcm, 0, out, 0);
              expect(
                out,
                reference.encode(pcm),
                reason: 'index $index, amplitude $amplitude',
              );
              for (var tail = 0; tail < 4; tail++) {
                native.encode(silence, 0, out, 0);
                expect(
                  out,
                  reference.encode(silence),
                  reason: 'tail $tail after $index/$amplitude',
                );
              }
              final next = Int16List(640)
                ..[639 - index] = amplitude == -32768 ? 32767 : -amplitude;
              native.encode(next, 0, out, 0);
              expect(
                out,
                reference.encode(next),
                reason: 'resuming after $index/$amplitude',
              );
            }
          }
        } finally {
          native.dispose();
        }
      },
      skip: !nativeGsmEnabled,
    );

    test('native GSM simd=$simd preserves silence and filter tails', () {
      final native = createNativeGsmEncoder(simd: simd)!;
      final reference = GsmEncoder();
      final random = Random(60610);
      final out = Uint8List(132);
      try {
        for (var p = 0; p < 80; p++) {
          final pcm = switch (p) {
            12 => _samples(4, random),
            >= 32 && < 36 => _samples(7, random),
            >= 56 && < 60 => _samples(5, random),
            _ => Int16List(640),
          };
          native.encode(pcm, 0, out, 0);
          expect(out, reference.encode(pcm), reason: 'packet $p');
        }
      } finally {
        native.dispose();
      }
    }, skip: !nativeGsmEnabled);

    test('native GSM simd=$simd matches Dart across streams and resets', () {
      final native = createNativeGsmEncoder(simd: simd)!;
      final receiver = createNativeGsmDecoder()!;
      final reference = GsmEncoder();
      final referenceReceiver = GsmDecoder();
      final random = Random(60610);
      try {
        for (var p = 0; p < 160; p++) {
          if (p % 31 == 0) {
            native.reset();
            receiver.reset();
            reference.reset();
            referenceReceiver.reset();
          }
          final pcm = _samples(p, random);
          final expected = reference.encode(pcm);
          final paddedPcm = Int16List(649)..setAll(5, pcm);
          final out = Uint8List(145)..fillRange(0, 145, 0xA5);
          native.encode(Int16List.sublistView(paddedPcm, 2), 3, out, 7);
          final frames = Uint8List.sublistView(out, 7, 139);
          expect(frames, expected, reason: 'encoded packet $p');
          expect(out.sublist(0, 7), everyElement(0xA5));
          expect(out.sublist(139), everyElement(0xA5));
          expect(paddedPcm.sublist(5, 645), pcm, reason: 'input is immutable');
          expect(
            receiver.decode(frames),
            referenceReceiver.decode(expected),
            reason: 'decoded packet $p',
          );
        }
      } finally {
        native.dispose();
        receiver.dispose();
      }
    }, skip: !nativeGsmEnabled);
  }

  test('native GSM encoder instances keep independent filter/SIMD state', () {
    final scalar = createNativeGsmEncoder(simd: false)!;
    final simd = createNativeGsmEncoder()!;
    final a = GsmEncoder();
    final b = GsmEncoder();
    final out = Uint8List(132);
    final random = Random(42);
    try {
      for (var p = 0; p < 20; p++) {
        final first = _samples(p, random), second = _samples(p + 3, random);
        scalar.encode(first, 0, out, 0);
        expect(out, a.encode(first));
        simd.encode(second, 0, out, 0);
        expect(out, b.encode(second));
      }
    } finally {
      scalar.dispose();
      simd.dispose();
    }
  }, skip: !nativeGsmEnabled);

  test('native GSM decoder preserves partial progress on malformed frames', () {
    final native = createNativeGsmDecoder()!;
    final reference = GsmDecoder();
    final random = Random(918);
    try {
      for (var invalid = 0; invalid < 4; invalid++) {
        native.reset();
        reference.reset();
        final frames = GsmEncoder().encode(_samples(7, random));
        frames[33 * invalid] = 0;
        final error = isA<FormatException>().having(
          (e) => e.message,
          'message',
          'Invalid GSM frame magic at frame $invalid',
        );
        expect(() => native.decode(frames), throwsA(error));
        expect(() => reference.decode(frames), throwsA(error));
        for (var p = 0; p < 12; p++) {
          // Arbitrary frame parameters also exercise invalid pitch-lag fallback.
          final next = Uint8List.fromList(
            List.generate(132, (_) => random.nextInt(256)),
          );
          for (var f = 0; f < 4; f++) {
            next[f * 33] = (next[f * 33] & 15) | 0xD0;
          }
          expect(native.decode(next), reference.decode(next));
        }
      }
    } finally {
      native.dispose();
    }
  }, skip: !nativeGsmEnabled);

  test('native GSM frame-count API matches Dart for IAX2-sized payloads', () {
    final encoder = createNativeGsmEncoder()!;
    final decoder = createNativeGsmDecoder()!;
    final reference = GsmEncoder();
    final referenceDecoder = GsmDecoder();
    final random = Random(2026);
    try {
      for (var p = 0; p < 40; p++) {
        final frames = 1 + p % 4;
        final pcm = Int16List.sublistView(_samples(p, random), 0, frames * 160);
        final out = Uint8List(frames * 33);
        encoder.encodeFrames(pcm, 0, frames, out, 0);
        expect(out, reference.encode(pcm), reason: 'packet $p');
      }
      for (final frames in [1, 3, 5, 9]) {
        final data = reference.encode(
          Int16List.sublistView(_samples(6, random), 0, 160),
        );
        final payload = Uint8List(frames * 33);
        for (var f = 0; f < frames; f++) {
          payload.setAll(f * 33, data);
        }
        expect(
          decoder.decodeFrames(payload),
          referenceDecoder.decode(payload),
          reason: '$frames frames',
        );
      }
      final bad = Uint8List(9 * 33);
      for (var f = 0; f < 9; f++) {
        bad[f * 33] = 0xD0;
      }
      bad[6 * 33] = 0;
      expect(
        () => decoder.decodeFrames(bad),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'Invalid GSM frame magic at frame 6',
          ),
        ),
      );
      expect(decoder.decodeFrames(Uint8List(0)), isEmpty);
      expect(() => decoder.decodeFrames(Uint8List(34)), throwsArgumentError);
      expect(
        () => encoder.encodeFrames(Int16List(800), 0, 5, Uint8List(165), 0),
        throwsRangeError,
      );
      expect(
        () => encoder.encodeFrames(Int16List(160), 0, 2, Uint8List(66), 0),
        throwsRangeError,
      );
    } finally {
      encoder.dispose();
      decoder.dispose();
    }
  }, skip: !nativeGsmEnabled);

  test(
    'native GSM validates buffers before consuming state and owns results',
    () {
      final encoder = createNativeGsmEncoder()!;
      final decoder = createNativeGsmDecoder()!;
      final pcm = _samples(7, Random(5));
      final frames = Uint8List(132);
      try {
        expect(() => encoder.encode(pcm, -1, frames, 0), throwsRangeError);
        expect(() => encoder.encode(pcm, 1, frames, 0), throwsRangeError);
        expect(() => encoder.encode(pcm, 0, frames, -1), throwsRangeError);
        expect(() => encoder.encode(pcm, 0, frames, 1), throwsRangeError);
        expect(() => decoder.decode(Uint8List(131)), throwsArgumentError);
        expect(() => decoder.decode(Uint8List(133)), throwsArgumentError);
        encoder.encode(pcm, 0, frames, 0);
        expect(frames, GsmEncoder().encode(pcm));
        final result = decoder.decode(frames);
        final saved = Int16List.fromList(result);
        expect(result, GsmDecoder().decode(frames));
        decoder.decode(frames);
        decoder.reset();
        decoder.dispose();
        expect(result, saved, reason: 'PCM must not alias native storage');
      } finally {
        encoder.dispose();
        decoder.dispose();
      }
      encoder.dispose();
      decoder.dispose();
      expect(() => encoder.encode(pcm, 0, frames, 0), throwsStateError);
      expect(encoder.reset, throwsStateError);
      expect(() => decoder.decode(frames), throwsStateError);
      expect(decoder.reset, throwsStateError);
    },
    skip: !nativeGsmEnabled,
  );

  for (final simd in [false, true]) {
    test('native fused 32 kHz GSM simd=$simd matches Dart FIR + codec', () {
      final encoder = createNativeGsmEncoder(simd: simd)!;
      final decoder = createNativeGsmDecoder(simd: simd)!;
      final random = Random(32);
      final decimator = GsmDecimator4();
      final interpolator = GsmInterpolator4();
      final dartEncoder = GsmEncoder();
      final dartDecoder = GsmDecoder();
      try {
        for (var packet = 0; packet < 24; packet++) {
          if (packet == 13) {
            encoder.reset();
            decoder.reset();
            decimator.reset();
            interpolator.reset();
            dartEncoder.reset();
            dartDecoder.reset();
          }
          final frames = packet % 4 + 1;
          final pcm32 = Int16List(frames * 640 + 3);
          for (var i = 0; i < frames * 640; i++) {
            pcm32[i + 3] = _samples(packet, random)[i % 640];
          }
          final encoded = Uint8List(frames * 33 + 1);
          encoder.encodeFrames32k(pcm32, 3, frames, encoded, 1);

          final pcm8 = Int16List(frames * 160);
          decimator.process(pcm32, 3, frames * 640, pcm8, 0);
          final expected = Uint8List(frames * 33);
          for (var f = 0; f < frames; f++) {
            dartEncoder.encodeFrame(
              pcm8,
              pcmOff: f * 160,
              out: expected,
              outOff: f * 33,
            );
          }
          final gsm = Uint8List.sublistView(encoded, 1);
          expect(gsm, expected, reason: 'encode packet $packet');

          // Exercise >4-frame chunking on the decode side.
          final payload = Uint8List.fromList([...gsm, ...gsm]);
          expect(
            decoder.decodeFrames32k(payload),
            interpolator.process(dartDecoder.decode(payload)),
            reason: 'decode packet $packet',
          );
        }
      } finally {
        encoder.dispose();
        decoder.dispose();
      }
    }, skip: !nativeGsmEnabled);
  }

  test('native fused 32 kHz GSM validates arguments', () {
    final encoder = createNativeGsmEncoder()!;
    final decoder = createNativeGsmDecoder()!;
    try {
      final out = Uint8List(132);
      expect(
        () => encoder.encodeFrames32k(Int16List(2559), 0, 4, out, 0),
        throwsRangeError,
      );
      expect(
        () => encoder.encodeFrames32k(Int16List(2560), 0, 5, out, 0),
        throwsRangeError,
      );
      expect(() => decoder.decodeFrames32k(Uint8List(34)), throwsArgumentError);
      final bad = Uint8List(66)..[0] = 0xD0;
      expect(
        () => decoder.decodeFrames32k(bad),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('frame 1'),
          ),
        ),
      );
    } finally {
      encoder.dispose();
      decoder.dispose();
    }
  }, skip: !nativeGsmEnabled);
}
