// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/allstar/allstar_audio.dart';
import 'package:htcommander/allstar/iax2_constants.dart';
import 'package:htcommander/echolink/echolink_audio.dart';
import 'package:htcommander/gsm/gsm_resampler.dart';

Int16List _tone(double hz, int rate, int n, {double amp = 16000}) =>
    Int16List.fromList(
      List.generate(n, (i) => (sin(2 * pi * hz * i / rate) * amp).round()),
    );

double _rms(Int16List x, int from) {
  var sum = 0.0;
  for (var i = from; i < x.length; i++) {
    sum += x[i] * x[i];
  }
  return sqrt(sum / (x.length - from));
}

void main() {
  test('decimator passes voice band and rejects aliases', () {
    double gain(double hz) {
      final input = _tone(hz, 32000, 3200);
      final out = Int16List(800);
      GsmDecimator4().process(input, 0, input.length, out, 0);
      return _rms(out, 100) / _rms(input, 0);
    }

    expect(gain(1000), closeTo(1.0, 0.02));
    expect(gain(3000), closeTo(1.0, 0.05));
    expect(gain(6000), lessThan(0.001)); // would alias to 2 kHz
    expect(gain(9000), lessThan(0.001)); // would alias to 1 kHz
  });

  test('interpolator preserves voice band and suppresses images', () {
    final input = _tone(1000, 8000, 800);
    final out = GsmInterpolator4().process(input);
    expect(out.length, 3200);
    expect(_rms(out, 400) / _rms(input, 100), closeTo(1.0, 0.02));
    // Residual after removing the ideal (delay-aligned) 1 kHz tone is the
    // image energy at 7/9/15/17 kHz.
    var best = double.infinity;
    for (var d2 = 0; d2 <= 120; d2++) {
      var sum = 0.0;
      for (var i = 400; i < 3200; i++) {
        final ideal = sin(2 * pi * 1000 * (i - d2 / 2) / 32000) * 16000;
        final e = out[i] - ideal;
        sum += e * e;
      }
      best = min(best, sqrt(sum / 2800));
    }
    expect(best / 16000, lessThan(0.01));
  });

  test('FIR state carries across arbitrary chunking', () {
    final random = Random(4);
    final pcm32 = Int16List.fromList(
      List.generate(2560, (_) => random.nextInt(65536) - 32768),
    );
    final whole = Int16List(640);
    GsmDecimator4().process(pcm32, 0, 2560, whole, 0);
    final pieces = Int16List(640);
    final dec = GsmDecimator4();
    for (
      var off = 0, size = 4;
      off < 2560;
      off += size, size = size * 2 % 900
    ) {
      final n = min(size, 2560 - off) ~/ 4 * 4;
      dec.process(pcm32, off, n, pieces, off ~/ 4);
    }
    expect(pieces, whole);
    expect(() => dec.process(pcm32, 0, 6, pieces, 0), throwsArgumentError);

    final pcm8 = Int16List.sublistView(whole, 0, 640);
    final upWhole = GsmInterpolator4().process(pcm8);
    final interp = GsmInterpolator4();
    final upPieces = [
      ...interp.process(Int16List.sublistView(pcm8, 0, 1)),
      ...interp.process(Int16List.sublistView(pcm8, 1, 161)),
      ...interp.process(Int16List.sublistView(pcm8, 161)),
    ];
    expect(upPieces, upWhole);
  });

  test(
    'streaming decimator preserves phase across uneven chunks and reset',
    () {
      final random = Random(9);
      final pcm32 = Int16List.fromList(
        List.generate(2560, (_) => random.nextInt(65536) - 32768),
      );
      final expected = Int16List(640);
      GsmDecimator4().process(pcm32, 0, pcm32.length, expected, 0);

      final decimator = GsmStreamingDecimator4();
      final actual = <int>[];
      var offset = 0;
      var size = 1;
      while (offset < pcm32.length) {
        final int count = min(size, pcm32.length - offset);
        actual.addAll(
          decimator.process(
            Int16List.sublistView(pcm32, offset, offset + count),
          ),
        );
        offset += count;
        size = size * 7 % 103 + 1;
      }
      expect(actual, expected);

      decimator.process(Int16List.fromList([123]));
      decimator.reset();
      expect(decimator.process(pcm32), expected);
    },
  );

  test('EchoLink 32 kHz codec round-trips a voice-band tone', () {
    final encoder = EchoLinkAudioEncoder(sampleRate: 32000);
    final decoder = EchoLinkAudioDecoder(sampleRate: 32000);
    expect(encoder.packetSamples, 2560);
    expect(() => EchoLinkAudioEncoder(sampleRate: 16000), throwsArgumentError);
    expect(() => encoder.encodePacket(Int16List(640)), throwsArgumentError);
    final tone = _tone(800, 32000, 2560 * 6, amp: 8000);
    final out = <int>[];
    for (final packet in encoder.encode(tone)) {
      expect(packet.length, 144);
      out.addAll(decoder.decodePacket(packet)!);
    }
    expect(out.length, tone.length);
    final ratio = _rms(Int16List.fromList(out), 2560) / _rms(tone, 2560);
    expect(ratio, inInclusiveRange(0.5, 1.5));
    encoder.dispose();
    decoder.dispose();
  });

  test('AllStar 32 kHz codec frames 640 samples per 20 ms', () {
    for (final format in [Iax2Format.gsm, Iax2Format.ulaw]) {
      final encoder = AllStarAudioEncoder(format: format, sampleRate: 32000);
      final decoder = AllStarAudioDecoder(format: format, sampleRate: 32000);
      expect(encoder.frameSamples, 640);
      final tone = _tone(800, 32000, 640 * 10, amp: 8000);
      final out = <int>[];
      for (var f = 0; f < 10; f++) {
        final payload = encoder.encodeFrame(tone, pcmOff: f * 640);
        expect(payload.length, format == Iax2Format.gsm ? 33 : 160);
        out.addAll(decoder.decode(payload)!);
      }
      expect(out.length, tone.length);
      final ratio = _rms(Int16List.fromList(out), 640) / _rms(tone, 640);
      expect(ratio, inInclusiveRange(0.5, 1.5), reason: 'format $format');
      encoder.dispose();
      decoder.dispose();
    }
  });
}
