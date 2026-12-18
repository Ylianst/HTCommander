// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:typed_data';

import 'native_modulator_stub.dart'
    if (dart.library.ffi) 'native_modulator_ffi.dart'
    as backend;

enum VardeFmBandwidth { narrow, wide }

bool get nativeVardeFmSupported => backend.supported;

Float32List modulateVardeFmBurst({
  required VardeFmBandwidth bandwidth,
  required double txDelaySeconds,
  required Uint8List header,
  required Uint8List payload,
}) {
  if (header.length != 12) {
    throw ArgumentError.value(header.length, 'header.length', 'must be 12');
  }
  if (!txDelaySeconds.isFinite || txDelaySeconds < 0 || txDelaySeconds > 2) {
    throw ArgumentError.value(txDelaySeconds, 'txDelaySeconds');
  }
  return backend.modulate(bandwidth.index, txDelaySeconds, header, payload);
}
