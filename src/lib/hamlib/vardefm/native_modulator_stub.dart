// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:typed_data';

bool get supported => false;

Float32List modulate(
  int mode,
  double txDelaySeconds,
  Uint8List header,
  Uint8List payload,
) => throw UnsupportedError('VardeFM native modulation is unavailable');
