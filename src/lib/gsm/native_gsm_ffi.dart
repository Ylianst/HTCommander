// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'native_gsm.dart';

const _asset = 'package:htcommander/echolink_gsm';
const _scalar = bool.fromEnvironment('HT_GSM_SCALAR');

bool get supported =>
    Platform.isWindows ||
    Platform.isLinux ||
    Platform.isMacOS ||
    Platform.isAndroid;
int get simdWidth => _simdWidth();

final class _Codec extends Opaque {}

@Native<Int32 Function()>(
  symbol: 'ht_gsm_simd_width',
  assetId: _asset,
  isLeaf: true,
)
external int _simdWidth();

@Native<Int32 Function()>(
  symbol: 'ht_gsm_storage_bytes',
  assetId: _asset,
  isLeaf: true,
)
external int _storageBytes();

@Native<Pointer<_Codec> Function(Int32, Int32)>(
  symbol: 'ht_gsm_create',
  assetId: _asset,
)
external Pointer<_Codec> _create(int encoder, int simd);

@Native<Void Function(Pointer<_Codec>)>(
  symbol: 'ht_gsm_destroy',
  assetId: _asset,
)
external void _destroy(Pointer<_Codec> codec);

@Native<Void Function(Pointer<_Codec>)>(
  symbol: 'ht_gsm_reset',
  assetId: _asset,
  isLeaf: true,
)
external void _reset(Pointer<_Codec> codec);

@Native<Pointer<Int16> Function(Pointer<_Codec>)>(
  symbol: 'ht_gsm_pcm',
  assetId: _asset,
  isLeaf: true,
)
external Pointer<Int16> _pcm(Pointer<_Codec> codec);

@Native<Pointer<Uint8> Function(Pointer<_Codec>)>(
  symbol: 'ht_gsm_frames',
  assetId: _asset,
  isLeaf: true,
)
external Pointer<Uint8> _frames(Pointer<_Codec> codec);

@Native<Int32 Function(Pointer<_Codec>, Int32)>(
  symbol: 'ht_gsm_encode_frames',
  assetId: _asset,
)
external int _encode(Pointer<_Codec> codec, int frames);

@Native<Int32 Function(Pointer<_Codec>, Int32)>(
  symbol: 'ht_gsm_decode_frames',
  assetId: _asset,
)
external int _decode(Pointer<_Codec> codec, int frames);

@Native<Pointer<Int16> Function(Pointer<_Codec>)>(
  symbol: 'ht_gsm_pcm32',
  assetId: _asset,
  isLeaf: true,
)
external Pointer<Int16> _pcm32(Pointer<_Codec> codec);

@Native<Int32 Function(Pointer<_Codec>, Int32)>(
  symbol: 'ht_gsm_encode_frames_32k',
  assetId: _asset,
)
external int _encode32k(Pointer<_Codec> codec, int frames);

@Native<Int32 Function(Pointer<_Codec>, Int32)>(
  symbol: 'ht_gsm_decode_frames_32k',
  assetId: _asset,
)
external int _decode32k(Pointer<_Codec> codec, int frames);

abstract class _Storage implements Finalizable {
  static final _finalizer = NativeFinalizer(
    Native.addressOf<NativeFunction<Void Function(Pointer<_Codec>)>>(
      _destroy,
    ).cast(),
  );
  final Pointer<_Codec> _handle;
  late final Int16List _pcmView;
  late final Int16List _pcm32View;
  late final Uint8List _framesView;
  bool _disposed = false;

  _Storage(bool encoder, bool simd)
    : _handle = _create(encoder ? 1 : 0, simd && !_scalar ? 1 : 0) {
    if (_handle == nullptr) {
      throw StateError('Native GSM allocation failed');
    }
    _finalizer.attach(
      this,
      _handle.cast(),
      detach: this,
      externalSize: _storageBytes(),
    );
    _pcmView = _pcm(_handle).asTypedList(640);
    _pcm32View = _pcm32(_handle).asTypedList(2560);
    _framesView = _frames(_handle).asTypedList(132);
  }

  void _checkAlive() {
    if (_disposed) throw StateError('Native GSM codec is disposed');
  }

  void reset() {
    _checkAlive();
    _reset(_handle);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _finalizer.detach(this);
    _destroy(_handle);
  }
}

NativeGsmEncoder createEncoder(bool simd) => _Encoder(simd);
NativeGsmDecoder createDecoder(bool simd) => _Decoder(simd);

final class _Encoder extends _Storage implements NativeGsmEncoder {
  _Encoder(bool simd) : super(true, simd);

  @override
  void encode(Int16List pcm, int pcmOff, Uint8List out, int outOff) =>
      encodeFrames(pcm, pcmOff, 4, out, outOff);

  @override
  void encodeFrames(
    Int16List pcm,
    int pcmOff,
    int frames,
    Uint8List out,
    int outOff,
  ) => _encodeWith(pcm, pcmOff, frames, out, outOff, 160, _pcmView, false);

  @override
  void encodeFrames32k(
    Int16List pcm32,
    int pcmOff,
    int frames,
    Uint8List out,
    int outOff,
  ) => _encodeWith(pcm32, pcmOff, frames, out, outOff, 640, _pcm32View, true);

  void _encodeWith(
    Int16List pcm,
    int pcmOff,
    int frames,
    Uint8List out,
    int outOff,
    int frameSamples,
    Int16List input,
    bool wide,
  ) {
    _checkAlive();
    RangeError.checkValueInInterval(frames, 1, 4, 'frames');
    final samples = frames * frameSamples, bytes = frames * 33;
    RangeError.checkValidRange(pcmOff, pcmOff + samples, pcm.length, 'pcmOff');
    RangeError.checkValidRange(outOff, outOff + bytes, out.length, 'outOff');
    input.setRange(0, samples, pcm, pcmOff);
    final status = wide
        ? _encode32k(_handle, frames)
        : _encode(_handle, frames);
    if (status != 0) throw StateError('Native GSM encode failed ($status)');
    out.setRange(outOff, outOff + bytes, _framesView);
  }
}

final class _Decoder extends _Storage implements NativeGsmDecoder {
  _Decoder(bool simd) : super(false, simd);

  @override
  Int16List decode(Uint8List frames) {
    if (frames.length != 132) {
      _checkAlive();
      throw ArgumentError.value(frames.length, 'frames.length', 'Expected 132');
    }
    return decodeFrames(frames);
  }

  @override
  Int16List decodeFrames(Uint8List data) =>
      _decodeWith(data, 160, _pcmView, false);

  @override
  Int16List decodeFrames32k(Uint8List data) =>
      _decodeWith(data, 640, _pcm32View, true);

  Int16List _decodeWith(
    Uint8List data,
    int frameSamples,
    Int16List output,
    bool wide,
  ) {
    _checkAlive();
    if (data.length % 33 != 0) {
      throw ArgumentError('data length must be a multiple of 33');
    }
    final total = data.length ~/ 33;
    final out = Int16List(total * frameSamples);
    for (var first = 0; first < total; first += 4) {
      final frames = total - first < 4 ? total - first : 4;
      _framesView.setRange(0, frames * 33, data, first * 33);
      final status = wide
          ? _decode32k(_handle, frames)
          : _decode(_handle, frames);
      if (status > 0 && status <= frames) {
        throw FormatException(
          'Invalid GSM frame magic at frame ${first + status - 1}',
        );
      }
      if (status != 0) throw StateError('Native GSM decode failed ($status)');
      out.setRange(
        first * frameSamples,
        (first + frames) * frameSamples,
        output,
      );
    }
    return out;
  }
}
