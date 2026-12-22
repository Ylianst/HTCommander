// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
//
// Streaming 4:1 FIR resamplers between the app's 32 kHz audio and GSM's 8 kHz.
// Integer arithmetic bit-exact with native/echolink_gsm.c, used as the Dart
// fallback where the native fused resample+codec path is unavailable.
//

import 'dart:typed_data';

import 'gsm_resample_taps.dart';

const int _downTaps = 96;
const int _upTaps = 24;

int _round(int acc) {
  final int v = (acc + 16384) >> 15;
  return v > 32767 ? 32767 : (v < -32768 ? -32768 : v);
}

/// Anti-aliased 32 kHz -> 8 kHz decimator. Input lengths must be multiples
/// of 4; filter history carries across calls.
class GsmDecimator4 {
  Int16List _work = Int16List(_downTaps - 1 + 2560);

  void reset() => _work.fillRange(0, _downTaps - 1, 0);

  /// Decimates `pcm[off, off + length)` into `out[outOff, outOff + length/4)`.
  void process(Int16List pcm, int off, int length, Int16List out, int outOff) {
    if (length % 4 != 0) {
      throw ArgumentError.value(length, 'length', 'Must be a multiple of 4');
    }
    const int hist = _downTaps - 1;
    if (_work.length < hist + length) {
      _work = Int16List(hist + length)..setRange(0, hist, _work);
    }
    final Int16List w = _work;
    final Int16List h = gsmResampleDownTaps;
    w.setRange(hist, hist + length, pcm, off);
    for (int m = 0, base = 3; m < length ~/ 4; m++, base += 4) {
      int acc = 0;
      for (int t = 0; t < _downTaps; t++) {
        acc += w[base + t] * h[t];
      }
      out[outOff + m] = _round(acc);
    }
    w.setRange(0, hist, w, length);
  }
}

/// Streaming 32 kHz -> 8 kHz decimator that accepts chunks of any length.
/// Keeps an incomplete group of up to three input samples until the next call.
class GsmStreamingDecimator4 {
  final GsmDecimator4 _decimator = GsmDecimator4();
  final Int16List _remainder = Int16List(3);
  int _remainderLength = 0;

  void reset() {
    _decimator.reset();
    _remainderLength = 0;
  }

  /// Decimates [pcm], returning all complete 4-sample groups.
  Int16List process(Int16List pcm) {
    final int pending = _remainderLength;
    final int total = pending + pcm.length;
    final int processLength = total & ~3;
    if (processLength == 0) {
      _remainder.setRange(pending, total, pcm);
      _remainderLength = total;
      return Int16List(0);
    }

    final Int16List input;
    if (pending == 0) {
      input = pcm;
    } else {
      input = Int16List(total)
        ..setRange(0, pending, _remainder)
        ..setRange(pending, total, pcm);
    }
    final Int16List output = Int16List(processLength ~/ 4);
    _decimator.process(input, 0, processLength, output, 0);
    _remainderLength = total - processLength;
    if (_remainderLength != 0) {
      _remainder.setRange(0, _remainderLength, input, processLength);
    }
    return output;
  }
}

/// 8 kHz -> 32 kHz polyphase interpolator; filter history carries across calls.
class GsmInterpolator4 {
  Int16List _work = Int16List(_upTaps - 1 + 640);

  void reset() => _work.fillRange(0, _upTaps - 1, 0);

  /// Returns `pcm.length * 4` interpolated samples.
  Int16List process(Int16List pcm) {
    const int hist = _upTaps - 1;
    final int n = pcm.length;
    if (_work.length < hist + n) {
      _work = Int16List(hist + n)..setRange(0, hist, _work);
    }
    final Int16List v = _work;
    final Int16List g = gsmResampleUpTaps;
    v.setRange(hist, hist + n, pcm);
    final Int16List out = Int16List(n * 4);
    for (int i = 0, o = 0; i < n; i++) {
      for (int p = 0; p < 4; p++, o++) {
        final int phase = p * _upTaps;
        int acc = 0;
        for (int t = 0; t < _upTaps; t++) {
          acc += v[i + t] * g[phase + t];
        }
        out[o] = _round(acc);
      }
    }
    v.setRange(0, hist, v, n);
    return out;
  }
}
