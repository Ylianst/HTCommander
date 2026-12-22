/*
Copyright 2026 Ylian Saint-Hilaire

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

   http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
*/

//
// pcm_resampler.dart - Streaming linear PCM sample-rate converter.
//
// Bridges 8 kHz audio (e.g. the AllStar node handler) and other rates to/from
// the app's 32 kHz audio engine.
// Uses linear interpolation with cross-chunk continuity (the last input sample
// and fractional phase are carried between calls), so splitting a stream into
// arbitrary chunks yields the same result as processing it whole.
//
// Note: linear interpolation is a mild low-pass filter. EchoLink and AllStar
// voice no longer use it: their GSM codecs resample 8 <-> 32 kHz with a
// polyphase FIR fused into the (native) codec call (see gsm_resampler.dart).
//

import 'dart:typed_data';

class LinearResampler {
  /// Input samples advanced per output sample (inputRate / outputRate).
  final double ratio;

  double _pos = 0.0; // next output position, in input-sample units
  int? _prev; // last input sample of the previous chunk (index -1)

  LinearResampler({required int inputRate, required int outputRate})
    : assert(inputRate > 0 && outputRate > 0),
      ratio = inputRate / outputRate;

  /// Resampler for EchoLink -> app audio (8 kHz to 32 kHz).
  factory LinearResampler.up8kTo32k() =>
      LinearResampler(inputRate: 8000, outputRate: 32000);

  /// Resampler for app -> EchoLink audio (32 kHz to 8 kHz).
  factory LinearResampler.down32kTo8k() =>
      LinearResampler(inputRate: 32000, outputRate: 8000);

  /// Clears carried state to start a new stream.
  void reset() {
    _pos = 0.0;
    _prev = null;
  }

  /// Resamples [input], returning the output samples produced from it. State is
  /// carried so consecutive calls form one continuous stream.
  Int16List process(Int16List input) {
    final int n = input.length;
    if (n == 0) return Int16List(0);

    final int prev = _prev ?? input[0];
    final double step = ratio;
    double pos = _pos; // always >= -1 (see rebase below)

    // Outputs are produced while both interpolation neighbours are in this
    // chunk (pos < n-1); FP drift can make the estimate off by one, which the
    // grow/trim below absorbs.
    final int capacity = pos >= n - 1 ? 0 : ((n - 1 - pos) / step).ceil();
    Int16List out = Int16List(capacity);
    int count = 0;

    while (true) {
      final int i0 = pos < 0 ? -1 : pos.toInt();
      if (i0 + 1 >= n) break;
      final double frac = pos - i0;
      final int a = i0 < 0 ? prev : input[i0];
      final int b = input[i0 + 1];
      if (count == out.length) {
        out = Int16List(count + 8)..setRange(0, count, out);
      }
      // a, b are int16 and 0 <= frac < 1, so the result is always in range.
      out[count++] = (a + (b - a) * frac).round();
      pos += step;
    }

    _prev = input[n - 1];
    _pos = pos - n; // rebase onto the next chunk (index -1 == new _prev)
    return count == out.length ? out : out.sublist(0, count);
  }
}
