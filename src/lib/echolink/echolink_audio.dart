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
// echolink_audio.dart - EchoLink audio path: PCM <-> GSM voice packets.
//
// Combines the native (or fallback Dart) GSM 06.10 codec with the voice-packet
// framing. One packet carries 640 samples (80 ms) of 8 kHz, 16-bit mono audio
// as four GSM frames. With sampleRate 32000 the app-rate PCM is resampled 4:1
// by an FIR filter fused into the same native call as the codec.
//

import 'dart:typed_data';

import '../gsm/gsm_codec.dart';
import '../gsm/gsm_resampler.dart';
import '../gsm/native_gsm.dart';
import 'rtp_voice_packet.dart';

int _checkRate(int sampleRate) {
  if (sampleRate != 8000 && sampleRate != 32000) {
    throw ArgumentError.value(sampleRate, 'sampleRate', 'Must be 8000 or 32000');
  }
  return sampleRate;
}

/// Encodes mono PCM (8 kHz, or 32 kHz resampled in the codec) into EchoLink GSM
/// voice packets. One instance holds a single continuous stream (GSM filter
/// memory, resampler history + RTP sequence number).
class EchoLinkAudioEncoder {
  NativeGsmEncoder? _native;
  GsmEncoder? _gsm;
  GsmDecimator4? _decimator;
  Int16List? _pcm8k;
  bool _disposed = false;
  int _seq;
  int ssrc;

  /// PCM sample rate accepted by [encodePacket]: 8000 or 32000.
  final int sampleRate;

  /// 8 kHz samples per packet (640).
  static const int samplesPerPacket = RtpVoicePacket.gsmSamplesPerPacket;

  EchoLinkAudioEncoder({int initialSeq = 0, this.ssrc = 0, int sampleRate = 8000})
      : _seq = initialSeq & 0xFFFF,
        sampleRate = _checkRate(sampleRate);

  /// Samples consumed per packet at [sampleRate] (640 or 2560).
  int get packetSamples => samplesPerPacket * sampleRate ~/ 8000;

  /// The sequence number that will be used for the next packet.
  int get nextSeq => _seq;

  /// Clears the codec state and resets the sequence counter.
  void reset({int initialSeq = 0}) {
    _checkAlive();
    _native?.reset();
    _gsm?.reset();
    _decimator?.reset();
    _seq = initialSeq & 0xFFFF;
  }

  void _checkAlive() {
    if (_disposed) throw StateError('EchoLink audio encoder is disposed');
  }

  /// Releases native storage. Unreachable instances also have a native finalizer.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _native?.dispose();
  }

  /// Encodes exactly [packetSamples] samples into a ready-to-send datagram
  /// (12-byte header + 132 GSM bytes = 144 bytes).
  Uint8List encodePacket(Int16List pcm, {int pcmOff = 0}) {
    _checkAlive();
    final int samples = packetSamples;
    if (pcm.length - pcmOff < samples) {
      throw ArgumentError('encodePacket needs $samples samples');
    }
    RangeError.checkNotNegative(pcmOff, 'pcmOff');
    if (_native == null && _gsm == null) {
      _native = createNativeGsmEncoder();
      if (_native == null) {
        _gsm = GsmEncoder();
      }
    }
    final out = Uint8List(
      RtpVoicePacket.headerSize + RtpVoicePacket.gsmPayloadBytes,
    );
    final bool wide = sampleRate != 8000;
    if (_native case final native?) {
      if (wide) {
        native.encodeFrames32k(
          pcm,
          pcmOff,
          RtpVoicePacket.gsmFrameCount,
          out,
          RtpVoicePacket.headerSize,
        );
      } else {
        native.encode(pcm, pcmOff, out, RtpVoicePacket.headerSize);
      }
    } else {
      final gsm = _gsm!;
      Int16List src = pcm;
      int srcOff = pcmOff;
      if (wide) {
        src = _pcm8k ??= Int16List(samplesPerPacket);
        (_decimator ??= GsmDecimator4()).process(pcm, pcmOff, samples, src, 0);
        srcOff = 0;
      }
      for (int f = 0; f < RtpVoicePacket.gsmFrameCount; f++) {
        gsm.encodeFrame(
          src,
          pcmOff: srcOff + f * gsm.frameSamples,
          out: out,
          outOff: RtpVoicePacket.headerSize + f * gsm.frameSize,
        );
      }
    }
    RtpVoicePacket.writeHeader(out, seqNum: _seq, ssrc: ssrc);
    _seq = (_seq + 1) & 0xFFFF;
    return out;
  }

  /// Encodes an integer number of packets, returning one datagram per packet.
  /// `pcm.length` must be a multiple of [packetSamples].
  List<Uint8List> encode(Int16List pcm) {
    _checkAlive();
    final int samples = packetSamples;
    if (pcm.length % samples != 0) {
      throw ArgumentError('pcm length must be a multiple of $samples');
    }
    final int packets = pcm.length ~/ samples;
    final List<Uint8List> out = <Uint8List>[];
    for (int p = 0; p < packets; p++) {
      out.add(encodePacket(pcm, pcmOff: p * samples));
    }
    return out;
  }
}

/// Decodes received EchoLink GSM voice packets back into mono PCM at
/// [sampleRate] (8 kHz, or 32 kHz interpolated in the codec).
class EchoLinkAudioDecoder {
  NativeGsmDecoder? _native;
  GsmDecoder? _gsm;
  GsmInterpolator4? _interpolator;
  bool _disposed = false;

  /// PCM sample rate produced by [decodePacket]: 8000 or 32000.
  final int sampleRate;

  /// 8 kHz samples per packet (640).
  static const int samplesPerPacket = RtpVoicePacket.gsmSamplesPerPacket;

  EchoLinkAudioDecoder({int sampleRate = 8000})
      : sampleRate = _checkRate(sampleRate);

  /// Samples produced per packet at [sampleRate] (640 or 2560).
  int get packetSamples => samplesPerPacket * sampleRate ~/ 8000;

  /// Clears the codec state to start a new stream.
  void reset() {
    _checkAlive();
    _native?.reset();
    _gsm?.reset();
    _interpolator?.reset();
  }

  void _checkAlive() {
    if (_disposed) throw StateError('EchoLink audio decoder is disposed');
  }

  /// Releases native storage. Unreachable instances also have a native finalizer.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _native?.dispose();
  }

  /// Decodes a received datagram into [packetSamples] samples. Returns null if
  /// the packet is not a GSM audio packet or is too short for four GSM frames.
  Int16List? decodePacket(Uint8List datagram, [int offset = 0]) {
    _checkAlive();
    final RtpVoicePacket? pkt = RtpVoicePacket.parse(datagram, offset);
    if (pkt == null || !pkt.isAudio || !pkt.isGsm) return null;
    if (pkt.payload.length < RtpVoicePacket.gsmPayloadBytes) return null;

    final Uint8List gsmBytes = pkt.payload.length == RtpVoicePacket.gsmPayloadBytes
        ? pkt.payload
        : Uint8List.sublistView(pkt.payload, 0, RtpVoicePacket.gsmPayloadBytes);
    if (_native == null && _gsm == null) {
      _native = createNativeGsmDecoder();
      if (_native == null) {
        _gsm = GsmDecoder();
      }
    }
    final bool wide = sampleRate != 8000;
    if (_native case final native?) {
      return wide ? native.decodeFrames32k(gsmBytes) : native.decode(gsmBytes);
    }
    final Int16List pcm = _gsm!.decode(gsmBytes);
    return wide ? (_interpolator ??= GsmInterpolator4()).process(pcm) : pcm;
  }
}