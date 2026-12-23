import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/handlers/speech_audio_preprocessor.dart';

void main() {
  test('polyphase resampling suppresses frequencies above target Nyquist', () {
    final resampler = StreamingPcm16Resampler(16000);
    final passBand = resampler.process(
      _tone(48000, 1000, 4800),
      0,
      9600,
      48000,
    );
    resampler.reset();
    final stopBand = resampler.process(
      _tone(48000, 12000, 4800),
      0,
      9600,
      48000,
    );

    expect(passBand, hasLength(1600));
    expect(_rms(passBand.skip(100).toList()), greaterThan(0.2));
    expect(
      _rms(stopBand.skip(100).toList()),
      lessThan(_rms(passBand.skip(100).toList()) * 0.1),
    );
  });

  test('preprocessing is invariant to PCM chunk boundaries', () {
    final input = _tone(44100, 1000, 8820);
    final whole = SpeechAudioPreprocessor().process(
      input,
      0,
      input.length,
      44100,
    );
    final splitProcessor = SpeechAudioPreprocessor();
    final split = <double>[];
    for (var offset = 0; offset < input.length; offset += 6144) {
      final length = math.min(6144, input.length - offset);
      split.addAll(splitProcessor.process(input, offset, length, 44100));
    }

    expect(whole, hasLength(3200));
    expect(split, orderedEquals(whole));
    expect(whole.any((sample) => sample != 0), isTrue);
    expect(whole.every((sample) => sample.abs() <= 1), isTrue);
  });
}

Uint8List _tone(int rate, int frequency, int count) {
  final pcm = ByteData(count * 2);
  for (var i = 0; i < count; i++) {
    final sample = (math.sin(2 * math.pi * frequency * i / rate) * 12000)
        .round();
    pcm.setInt16(i * 2, sample, Endian.little);
  }
  return pcm.buffer.asUint8List();
}

double _rms(List<double> samples) {
  final meanSquare =
      samples.fold<double>(0, (sum, sample) => sum + sample * sample) /
      samples.length;
  return math.sqrt(meanSquare);
}
