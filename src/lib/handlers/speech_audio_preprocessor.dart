import 'dart:math' as math;
import 'dart:typed_data';

/// Converts radio PCM to 16 kHz and applies a light voice-band front end.
class SpeechAudioPreprocessor {
  final StreamingPcm16Resampler _resampler = StreamingPcm16Resampler(16000);
  final RadioSpeechFrontEnd _frontEnd = RadioSpeechFrontEnd(16000);
  int? _sourceRate;

  void reset() {
    _sourceRate = null;
    _resampler.reset();
    _frontEnd.reset();
  }

  Float32List process(Uint8List data, int offset, int length, int sourceRate) {
    if (sourceRate <= 0) {
      throw ArgumentError.value(sourceRate, 'sourceRate', 'Must be positive');
    }
    if (_sourceRate != null && _sourceRate != sourceRate) reset();
    _sourceRate = sourceRate;
    return _frontEnd.process(
      _resampler.process(data, offset, length, sourceRate),
    );
  }
}

/// Stateful windowed-sinc resampler with anti-alias filtering for downsampling.
class StreamingPcm16Resampler {
  StreamingPcm16Resampler(this.targetRate) : assert(targetRate > 0);

  static const int _taps = 32;
  static const int _phaseCount = 256;
  static const double _halfTaps = _taps / 2;
  final int targetRate;
  Float64List _history = Float64List(_taps);
  List<Float64List>? _coefficients;
  int _write = 0;
  int _received = 0;
  int? _sourceRate;
  double _nextPosition = 0;

  void reset() {
    _history.fillRange(0, _history.length, 0);
    _write = 0;
    _received = 0;
    _sourceRate = null;
    _coefficients = null;
    _nextPosition = 0;
  }

  Float32List process(Uint8List data, int offset, int length, int sourceRate) {
    if (sourceRate <= 0) {
      throw ArgumentError.value(sourceRate, 'sourceRate', 'Must be positive');
    }
    if (offset < 0 || length < 0 || offset + length > data.length) {
      throw RangeError.range(
        offset + length,
        0,
        data.length,
        'offset + length',
      );
    }
    if (_sourceRate != null && _sourceRate != sourceRate) reset();
    _sourceRate = sourceRate;

    final count = length ~/ 2;
    if (count == 0) return Float32List(0);
    final requiredHistory = _taps + (sourceRate / targetRate).ceil();
    if (_history.length < requiredHistory) {
      _history = Float64List(requiredHistory);
    }
    _coefficients ??= _buildCoefficients(sourceRate);
    final view = ByteData.sublistView(data, offset, offset + count * 2);
    final output = <double>[];
    final ratio = sourceRate / targetRate;

    for (var i = 0; i < count; i++) {
      final sample = view.getInt16(i * 2, Endian.little) / 32768.0;
      _history[_write] = sample;
      _write = (_write + 1) % _history.length;
      _received++;
      final current = _received - 1;

      while (_nextPosition <= current) {
        final basePosition = _nextPosition.floor();
        final phase = ((_nextPosition - basePosition) * _phaseCount)
            .floor()
            .clamp(0, _phaseCount - 1);
        final weights = _coefficients![phase];
        final age = current - basePosition;
        var value = 0.0;
        for (var tap = 0; tap < _taps; tap++) {
          final sampleAge = age + tap;
          if (sampleAge < _received) {
            final historyIndex =
                (_write - 1 - sampleAge + _history.length) % _history.length;
            value += _history[historyIndex] * weights[tap];
          }
        }
        output.add(value);
        _nextPosition += ratio;
      }
    }
    return Float32List.fromList(output);
  }

  List<Float64List> _buildCoefficients(int sourceRate) {
    final cutoff = 0.94 * math.min(1.0, targetRate / sourceRate);
    return List<Float64List>.generate(_phaseCount, (phaseIndex) {
      final phase = phaseIndex / _phaseCount;
      final centerOffset = phase - (_halfTaps - 0.5);
      final weights = Float64List(_taps);
      var weightSum = 0.0;
      for (var tap = 0; tap < _taps; tap++) {
        final distance = centerOffset + tap;
        if (distance.abs() >= _halfTaps) continue;
        final windowPosition = distance / _halfTaps;
        final window =
            0.42 +
            0.5 * math.cos(math.pi * windowPosition) +
            0.08 * math.cos(2 * math.pi * windowPosition);
        final weight = cutoff * _sinc(cutoff * distance) * window;
        weights[tap] = weight;
        weightSum += weight;
      }
      if (weightSum != 0) {
        for (var tap = 0; tap < _taps; tap++) {
          weights[tap] /= weightSum;
        }
      }
      return weights;
    });
  }

  static double _sinc(double value) {
    if (value == 0) return 1;
    final x = math.pi * value;
    return math.sin(x) / x;
  }
}

/// Removes out-of-band audio and gently levels varying radio audio.
class RadioSpeechFrontEnd {
  RadioSpeechFrontEnd(int sampleRate)
    : _highPass = _Biquad.highPass(sampleRate, 250),
      _lowPass = _Biquad.lowPass(sampleRate, 3400),
      _envelopeAttack = math.exp(-1 / (0.05 * sampleRate)),
      _envelopeRelease = math.exp(-1 / (0.5 * sampleRate)),
      _gainAttack = math.exp(-1 / (0.05 * sampleRate)),
      _gainRelease = math.exp(-1 / (0.25 * sampleRate));

  final _Biquad _highPass;
  final _Biquad _lowPass;
  final double _envelopeAttack;
  final double _envelopeRelease;
  final double _gainAttack;
  final double _gainRelease;
  double _envelope = 0;
  double _gain = 1;

  void reset() {
    _highPass.reset();
    _lowPass.reset();
    _envelope = 0;
    _gain = 1;
  }

  Float32List process(Float32List samples) {
    final output = Float32List(samples.length);
    for (var i = 0; i < samples.length; i++) {
      final filtered = _lowPass.process(_highPass.process(samples[i]));
      final power = filtered * filtered;
      final envelopeCoefficient = power > _envelope
          ? _envelopeAttack
          : _envelopeRelease;
      _envelope =
          envelopeCoefficient * _envelope + (1 - envelopeCoefficient) * power;

      final desiredGain = (0.12 / math.sqrt(_envelope + 1e-8)).clamp(0.5, 4.0);
      final gainCoefficient = desiredGain < _gain ? _gainAttack : _gainRelease;
      _gain = gainCoefficient * _gain + (1 - gainCoefficient) * desiredGain;
      output[i] = (filtered * _gain).clamp(-1.0, 1.0);
    }
    return output;
  }
}

class _Biquad {
  _Biquad(this._b0, this._b1, this._b2, this._a1, this._a2);

  final double _b0;
  final double _b1;
  final double _b2;
  final double _a1;
  final double _a2;
  double _z1 = 0;
  double _z2 = 0;

  factory _Biquad.highPass(int sampleRate, double cutoff) =>
      _create(sampleRate, cutoff, highPass: true);

  factory _Biquad.lowPass(int sampleRate, double cutoff) =>
      _create(sampleRate, cutoff, highPass: false);

  static _Biquad _create(
    int sampleRate,
    double cutoff, {
    required bool highPass,
  }) {
    final omega = 2 * math.pi * cutoff / sampleRate;
    final cosine = math.cos(omega);
    final alpha = math.sin(omega) / (2 * math.sqrt(0.5));
    final a0 = 1 + alpha;
    final b0 = highPass ? (1 + cosine) / 2 : (1 - cosine) / 2;
    final b1 = highPass ? -(1 + cosine) : 1 - cosine;
    final b2 = b0;
    return _Biquad(
      b0 / a0,
      b1 / a0,
      b2 / a0,
      -2 * cosine / a0,
      (1 - alpha) / a0,
    );
  }

  double process(double sample) {
    final output = _b0 * sample + _z1;
    _z1 = _b1 * sample - _a1 * output + _z2;
    _z2 = _b2 * sample - _a2 * output;
    return output;
  }

  void reset() {
    _z1 = 0;
    _z2 = 0;
  }
}
