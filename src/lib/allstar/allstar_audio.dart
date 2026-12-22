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
// allstar_audio.dart - IAX2 media payload codec for AllStarLink.
//
// Wraps the GSM 06.10 and G.711 mu-law codecs to encode/decode the raw payload
// carried in IAX2 voice frames (no RTP header, unlike EchoLink). The negotiated
// media format selects the codec. Both operate at 8 kHz, 16-bit, mono. GSM uses
// the native (SIMD) libgsm codec where available, else the bit-exact Dart one.
// With sampleRate 32000, app-rate PCM is FIR-resampled 4:1 inside the native
// GSM call (or by the matching Dart FIR for mu-law and the Dart fallback).
//

import 'dart:typed_data';

import '../gsm/gsm_codec.dart';
import '../gsm/gsm_resampler.dart';
import '../gsm/native_gsm.dart';
import 'iax2_constants.dart';
import 'ulaw_codec.dart';

/// Samples in one GSM frame / one 20 ms voice packet at 8 kHz.
const int allStarGsmFrameSamples = 160;

/// Bytes in one encoded GSM 06.10 frame.
const int allStarGsmFrameBytes = 33;

int _checkRate(int sampleRate) {
  if (sampleRate != 8000 && sampleRate != 32000) {
    throw ArgumentError.value(sampleRate, 'sampleRate', 'Must be 8000 or 32000');
  }
  return sampleRate;
}

/// Encodes mono PCM at [sampleRate] into IAX2 voice payloads for a single call.
/// One instance holds continuous codec state; create a new one per call.
class AllStarAudioEncoder {
  NativeGsmEncoder? _native;
  GsmEncoder? _gsm;
  GsmDecimator4? _decimator;
  final UlawCodec _ulaw = UlawCodec();

  /// Negotiated media format ([Iax2Format]). Defaults to GSM.
  int format;

  /// PCM sample rate accepted by [encodeFrame]: 8000 or 32000.
  final int sampleRate;

  AllStarAudioEncoder({this.format = Iax2Format.gsm, int sampleRate = 8000})
      : sampleRate = _checkRate(sampleRate);

  void reset() {
    _native?.reset();
    _gsm?.reset();
    _decimator?.reset();
  }

  /// Releases native codec storage. A later frame starts a fresh GSM stream.
  void dispose() {
    _native?.dispose();
    _native = null;
    _gsm = null;
    _decimator = null;
  }

  /// Number of PCM samples consumed per 20 ms encoded frame (160 or 640).
  int get frameSamples => allStarGsmFrameSamples * sampleRate ~/ 8000;

  /// Encodes exactly [frameSamples] samples into a voice-frame payload.
  Uint8List encodeFrame(Int16List pcm, {int pcmOff = 0}) {
    final int samples = frameSamples;
    final Int16List frame = (pcmOff == 0 && pcm.length == samples)
        ? pcm
        : Int16List.sublistView(pcm, pcmOff, pcmOff + samples);
    final bool wide = sampleRate != 8000;
    if (format != Iax2Format.ulaw) {
      if (_native == null && _gsm == null) {
        _native = createNativeGsmEncoder();
        if (_native == null) _gsm = GsmEncoder();
      }
      if (_native case final native?) {
        final Uint8List out = Uint8List(allStarGsmFrameBytes);
        if (wide) {
          native.encodeFrames32k(frame, 0, 1, out, 0);
        } else {
          native.encodeFrames(frame, 0, 1, out, 0);
        }
        return out;
      }
    }
    final Int16List pcm8k = wide ? _decimate(frame) : frame;
    return format == Iax2Format.ulaw
        ? _ulaw.encode(pcm8k)
        : _gsm!.encodeFrame(pcm8k);
  }

  Int16List _decimate(Int16List frame) {
    final Int16List out = Int16List(allStarGsmFrameSamples);
    (_decimator ??= GsmDecimator4()).process(frame, 0, frame.length, out, 0);
    return out;
  }
}

/// Decodes IAX2 voice payloads back into mono PCM at [sampleRate] for a single
/// call.
class AllStarAudioDecoder {
  NativeGsmDecoder? _native;
  GsmDecoder? _gsm;
  GsmInterpolator4? _interpolator;
  final UlawCodec _ulaw = UlawCodec();

  /// Negotiated media format ([Iax2Format]). Defaults to GSM.
  int format;

  /// PCM sample rate produced by [decode]: 8000 or 32000.
  final int sampleRate;

  AllStarAudioDecoder({this.format = Iax2Format.gsm, int sampleRate = 8000})
      : sampleRate = _checkRate(sampleRate);

  void reset() {
    _native?.reset();
    _gsm?.reset();
    _interpolator?.reset();
  }

  /// Releases native codec storage. A later payload starts a fresh GSM stream.
  void dispose() {
    _native?.dispose();
    _native = null;
    _gsm = null;
    _interpolator = null;
  }

  /// Decodes a voice-frame [payload]. For GSM the payload must be a whole number
  /// of 33-byte frames; for mu-law one byte per sample. Returns null if the
  /// payload is malformed for the current format.
  Int16List? decode(Uint8List payload) {
    final bool wide = sampleRate != 8000;
    final Int16List pcm8k;
    switch (format) {
      case Iax2Format.ulaw:
        if (payload.isEmpty) return null;
        pcm8k = _ulaw.decode(payload);
      case Iax2Format.gsm:
      default:
        if (payload.isEmpty || payload.length % allStarGsmFrameBytes != 0) {
          return null;
        }
        if (_native == null && _gsm == null) {
          _native = createNativeGsmDecoder();
          if (_native == null) _gsm = GsmDecoder();
        }
        try {
          if (_native case final native?) {
            return wide
                ? native.decodeFrames32k(payload)
                : native.decodeFrames(payload);
          }
          pcm8k = _gsm!.decode(payload);
        } on FormatException {
          return null;
        }
    }
    return wide ? (_interpolator ??= GsmInterpolator4()).process(pcm8k) : pcm8k;
  }
}