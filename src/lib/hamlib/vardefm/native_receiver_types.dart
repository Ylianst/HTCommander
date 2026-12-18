// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:typed_data';

class VardeFmRxResult {
  const VardeFmRxResult({
    required this.header,
    required this.payload,
    required this.codewordOk,
    required this.snrDb,
    this.endSample,
    this.constellation,
  });

  final Uint8List header;
  final Uint8List payload;
  final Uint8List codewordOk;
  final double snrDb;

  /// Exclusive 48 kHz sample position since streaming began. Not set by
  /// the exact-position decoder, which has no stream clock.
  final int? endSample;

  /// Interleaved equalized I/Q points, captured only on request.
  final Float32List? constellation;
}

abstract interface class VardeFmReceiver {
  /// True while the receiver hears activity above the background or is
  /// awaiting the rest of a burst. Advances only as audio is pushed.
  bool get isBusy;

  /// Accepts consecutive 48 kHz mono samples and returns completed bursts in
  /// receive order. Invalid headers are ignored, not reported as bursts.
  List<VardeFmRxResult> push(
    Float32List samples, {
    bool captureConstellation = false,
  });

  /// Discards incomplete reception after a gap or local transmission without
  /// rewinding the sample clock.
  void reset();

  void dispose();
}
