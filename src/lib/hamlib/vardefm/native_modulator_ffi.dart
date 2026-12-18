// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

const _asset = 'package:htcommander/vardefm_dsp';

bool get supported =>
    Platform.isWindows ||
    Platform.isLinux ||
    Platform.isMacOS ||
    Platform.isAndroid;

@Native<Int32 Function(Int32, Float, Pointer<Uint8>)>(
  symbol: 'ht_vfm_burst_samples',
  assetId: _asset,
)
external int _burstSamples(
  int mode,
  double txDelaySeconds,
  Pointer<Uint8> header,
);

@Native<
  Int32 Function(
    Int32,
    Float,
    Pointer<Uint8>,
    Pointer<Uint8>,
    Int32,
    Pointer<Float>,
    Int32,
  )
>(symbol: 'ht_vfm_modulate', assetId: _asset)
external int _modulate(
  int mode,
  double txDelaySeconds,
  Pointer<Uint8> header,
  Pointer<Uint8> payload,
  int payloadLength,
  Pointer<Float> out,
  int outLength,
);

Float32List modulate(
  int mode,
  double txDelaySeconds,
  Uint8List header,
  Uint8List payload,
) {
  final nativeHeader = calloc<Uint8>(header.length);
  try {
    nativeHeader.asTypedList(header.length).setAll(0, header);
    final required = _burstSamples(mode, txDelaySeconds, nativeHeader);
    if (required < 0) {
      throw ArgumentError(
        'Invalid VardeFM burst header or waveform parameters',
      );
    }
    final nativePayload = payload.isEmpty
        ? nullptr
        : calloc<Uint8>(payload.length);
    final nativeOut = calloc<Float>(required);
    try {
      if (payload.isNotEmpty) {
        nativePayload.asTypedList(payload.length).setAll(0, payload);
      }
      final status = _modulate(
        mode,
        txDelaySeconds,
        nativeHeader,
        nativePayload,
        payload.length,
        nativeOut,
        required,
      );
      if (status != required) {
        throw StateError('VardeFM native modulator failed with status $status');
      }
      return Float32List.fromList(nativeOut.asTypedList(required));
    } finally {
      if (payload.isNotEmpty) calloc.free(nativePayload);
      calloc.free(nativeOut);
    }
  } finally {
    calloc.free(nativeHeader);
  }
}
