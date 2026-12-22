// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:typed_data';

import 'native_gsm_stub.dart'
    if (dart.library.ffi) 'native_gsm_ffi.dart'
    as backend;

/// Keep the pure-Dart EchoLink/AllStarLink GSM codec with --dart-define=HT_GSM_DART=true.
bool get nativeGsmEnabled =>
    !const bool.fromEnvironment('HT_GSM_DART') && backend.supported;

int get nativeGsmSimdWidth =>
    nativeGsmEnabled && !const bool.fromEnvironment('HT_GSM_SCALAR')
    ? backend.simdWidth
    : 1;

/// One continuous TX stream of four 160-sample frames per call.
abstract class NativeGsmEncoder {
  void encode(Int16List pcm, int pcmOff, Uint8List out, int outOff);

  /// Encodes [frames] (1..4) consecutive 160-sample frames.
  void encodeFrames(
    Int16List pcm,
    int pcmOff,
    int frames,
    Uint8List out,
    int outOff,
  );

  /// Decimates [frames] (1..4) x 640 samples of 32 kHz PCM to 8 kHz in native
  /// code and encodes them. Do not mix with 8 kHz calls on one stream.
  void encodeFrames32k(
    Int16List pcm32,
    int pcmOff,
    int frames,
    Uint8List out,
    int outOff,
  );
  void reset();
  void dispose();
}

/// One continuous RX stream of four 33-byte toast frames per call.
abstract class NativeGsmDecoder {
  Int16List decode(Uint8List frames);

  /// Decodes any whole number of 33-byte frames, like the Dart GsmDecoder.
  Int16List decodeFrames(Uint8List data);

  /// Like [decodeFrames], interpolated in native code to 32 kHz (640 samples
  /// per frame). Do not mix with 8 kHz calls on one stream.
  Int16List decodeFrames32k(Uint8List data);
  void reset();
  void dispose();
}

NativeGsmEncoder? createNativeGsmEncoder({bool simd = true}) =>
    nativeGsmEnabled ? backend.createEncoder(simd) : null;

NativeGsmDecoder? createNativeGsmDecoder({bool simd = true}) =>
    nativeGsmEnabled ? backend.createDecoder(simd) : null;
