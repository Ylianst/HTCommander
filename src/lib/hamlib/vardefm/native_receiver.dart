// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:typed_data';

import 'native_modulator.dart' show VardeFmBandwidth;
import 'native_receiver_types.dart';
import 'native_receiver_stub.dart'
    if (dart.library.ffi) 'native_receiver_ffi.dart'
    as backend;

export 'native_receiver_types.dart';

bool get nativeVardeFmReceiverSupported => backend.supported;

VardeFmReceiver createVardeFmReceiver({
  required VardeFmBandwidth bandwidth,
}) => backend.createReceiver(bandwidth.index);

VardeFmRxResult decodeVardeFmBurst({
  required VardeFmBandwidth bandwidth,
  required Float32List samples,
  required int preambleBBodyStart,
}) {
  if (samples.isEmpty) {
    throw ArgumentError.value(samples.length, 'samples.length');
  }
  if (preambleBBodyStart < 0 || preambleBBodyStart >= samples.length) {
    throw RangeError.range(
      preambleBBodyStart,
      0,
      samples.length - 1,
      'preambleBBodyStart',
    );
  }
  return backend.decode(bandwidth.index, samples, preambleBBodyStart);
}
