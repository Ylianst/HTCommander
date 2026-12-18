// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'native_receiver_types.dart';

const _asset = 'package:htcommander/vardefm_dsp';
const _payloadCapacity = 24 * 246;
const _wordCapacity = 24;
const _chunkSamples = 4096;
const _pointCapacity = 512;

bool get supported =>
    Platform.isWindows ||
    Platform.isLinux ||
    Platform.isMacOS ||
    Platform.isAndroid;

final _simd =
    const bool.fromEnvironment('HT_VARDEFM_SCALAR') ||
        Platform.environment['HT_VARDEFM_SCALAR'] == 'true'
    ? 0
    : 1;

final class _Rx extends Opaque {}

final class _Burst extends Struct {
  @Uint64()
  external int endSample;

  @Int32()
  external int payloadLength;

  @Float()
  external double snrDb;

  @Array(12)
  external Array<Uint8> header;

  @Array(_payloadCapacity)
  external Array<Uint8> payload;

  @Array(_wordCapacity)
  external Array<Uint8> ok;

  @Int32()
  external int pointCount;

  @Array(2 * _pointCapacity)
  external Array<Float> iq;
}

@Native<Pointer<_Rx> Function(Int32, Int32)>(
  assetId: _asset,
  symbol: 'ht_vfm_rx_create',
)
external Pointer<_Rx> _create(int mode, int simd);

@Native<Void Function(Pointer<_Rx>)>(
  assetId: _asset,
  symbol: 'ht_vfm_rx_destroy',
)
external void _destroy(Pointer<_Rx> receiver);

@Native<Void Function(Pointer<_Rx>)>(
  assetId: _asset,
  symbol: 'ht_vfm_rx_reset',
)
external void _reset(Pointer<_Rx> receiver);

@Native<Int32 Function(Pointer<_Rx>)>(
  assetId: _asset,
  symbol: 'ht_vfm_rx_busy',
  isLeaf: true,
)
external int _busy(Pointer<_Rx> receiver);

@Native<Int32 Function(Pointer<_Rx>, Pointer<Float>, Int32, Int32, Pointer<_Burst>)>(
  assetId: _asset,
  symbol: 'ht_vfm_rx_push',
)
external int _push(
  Pointer<_Rx> receiver,
  Pointer<Float> samples,
  int count,
  int captureConstellation,
  Pointer<_Burst> result,
);

@Native<
  Int32 Function(
    Int32,
    Pointer<Float>,
    Int32,
    Int32,
    Int32,
    Pointer<Uint8>,
    Pointer<Uint8>,
    Int32,
    Pointer<Int32>,
    Pointer<Uint8>,
    Int32,
    Pointer<Float>,
  )
>(assetId: _asset, symbol: 'ht_vfm_rx_decode_at')
external int _decodeAt(
  int mode,
  Pointer<Float> samples,
  int sampleCount,
  int bStart,
  int simd,
  Pointer<Uint8> headerOut,
  Pointer<Uint8> payloadOut,
  int payloadCapacity,
  Pointer<Int32> payloadLen,
  Pointer<Uint8> okOut,
  int okCapacity,
  Pointer<Float> snrDb,
);

VardeFmReceiver createReceiver(int mode) {
  if (!supported) {
    throw UnsupportedError('VardeFM native receive is unavailable');
  }
  final state = _create(mode, _simd);
  if (state == nullptr) {
    throw StateError('VardeFM native receiver creation failed');
  }
  return _StreamingReceiver(state);
}

final class _StreamingReceiver implements VardeFmReceiver, Finalizable {
  static final _finalizer = NativeFinalizer(
    Native.addressOf<NativeFunction<Void Function(Pointer<_Rx>)>>(_destroy).cast(),
  );

  _StreamingReceiver(this._state) {
    _finalizer.attach(this, _state.cast(), detach: this);
  }

  final Pointer<_Rx> _state;
  bool _disposed = false;

  void _checkOpen() {
    if (_disposed) {
      throw StateError('VardeFM native receiver is disposed');
    }
  }

  @override
  bool get isBusy {
    _checkOpen();
    final status = _busy(_state);
    if (status < 0) {
      throw StateError('VardeFM native carrier sense failed ($status)');
    }
    return status == 1;
  }

  @override
  List<VardeFmRxResult> push(
    Float32List samples, {
    bool captureConstellation = false,
  }) {
    _checkOpen();
    if (samples.isEmpty) return const [];
    return using((arena) {
      final capacity = samples.length < _chunkSamples
          ? samples.length
          : _chunkSamples;
      final input = arena<Float>(capacity);
      final scratch = input.asTypedList(capacity);
      final output = arena<_Burst>();
      final bursts = <VardeFmRxResult>[];
      for (int start = 0; start < samples.length;) {
        final remaining = samples.length - start;
        final count = remaining < capacity ? remaining : capacity;
        scratch.setRange(0, count, samples, start);
        final capture = captureConstellation ? 1 : 0;
        var status = _push(_state, input, count, capture, output);
        while (status == 1) {
          final burst = output.ref;
          final points = burst.pointCount;
          if (points < 0 || points > _pointCapacity) {
            throw StateError('VardeFM native receiver returned an invalid point count');
          }
          final iq = captureConstellation ? Float32List(2 * points) : null;
          if (iq != null) {
            for (var i = 0; i < iq.length; i++) {
              iq[i] = burst.iq[i];
            }
          }
          final words = _checkResult(
            burst.header[1],
            burst.header[2],
            burst.payloadLength,
            burst.snrDb,
          );
          bursts.add(
            VardeFmRxResult(
              header: _copyBytes(burst.header, 12),
              payload: _copyBytes(burst.payload, burst.payloadLength),
              codewordOk: _copyBytes(burst.ok, words),
              snrDb: burst.snrDb,
              endSample: burst.endSample,
              constellation: iq,
            ),
          );
          status = _push(_state, nullptr, 0, capture, output);
        }
        if (status != 0) {
          throw StateError('VardeFM native streaming receive failed ($status)');
        }
        start += count;
      }
      return bursts;
    });
  }

  @override
  void reset() {
    _checkOpen();
    _reset(_state);
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _finalizer.detach(this);
    _destroy(_state);
  }
}

Uint8List _copyBytes(Array<Uint8> source, int length) {
  final bytes = Uint8List(length);
  for (int i = 0; i < length; i++) {
    bytes[i] = source[i];
  }
  return bytes;
}

int _checkResult(int header1, int header2, int payloadLength, double snrDb) {
  final words = ((header1 & 3) << 3) | (header2 >> 5);
  if (words > _wordCapacity ||
      payloadLength < 0 ||
      payloadLength > _payloadCapacity ||
      !snrDb.isFinite) {
    throw StateError('VardeFM native receiver returned invalid metadata');
  }
  return words;
}

VardeFmRxResult decode(int mode, Float32List samples, int bStart) {
  if (!supported) {
    throw UnsupportedError('VardeFM native receive is unavailable');
  }
  return using((arena) {
    final nativeSamples = arena<Float>(samples.length);
    final header = arena<Uint8>(12);
    final payload = arena<Uint8>(_payloadCapacity);
    final payloadLen = arena<Int32>();
    final ok = arena<Uint8>(_wordCapacity);
    final snrDb = arena<Float>();
    nativeSamples.asTypedList(samples.length).setAll(0, samples);
    final status = _decodeAt(
      mode,
      nativeSamples,
      samples.length,
      bStart,
      _simd,
      header,
      payload,
      _payloadCapacity,
      payloadLen,
      ok,
      _wordCapacity,
      snrDb,
    );
    if (status == -3) {
      throw FormatException('Incomplete VardeFM burst or invalid header');
    }
    if (status != 0) {
      throw StateError('VardeFM native receiver failed with status $status');
    }
    final words = _checkResult(header[1], header[2], payloadLen.value, snrDb.value);
    return VardeFmRxResult(
      header: Uint8List.fromList(header.asTypedList(12)),
      payload: Uint8List.fromList(payload.asTypedList(payloadLen.value)),
      codewordOk: Uint8List.fromList(ok.asTypedList(words)),
      snrDb: snrDb.value,
    );
  });
}
