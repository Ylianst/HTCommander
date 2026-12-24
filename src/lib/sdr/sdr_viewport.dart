// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'rtl_tcp_receiver.dart';

/// Visible slice of the shared spectrum and waterfall FFT.
class SdrViewport {
  const SdrViewport({required this.zoom, required this.offsetHz});

  final int zoom;
  final double offsetHz;

  double get binCount => sdrFftSize / zoom;

  static double panLimit(int sampleRate, int zoom) =>
      (sampleRate - sampleRate / zoom) / 2;

  double firstBin(int sampleRate) {
    final lastStart = sdrFftSize - binCount;
    return (lastStart / 2 + offsetHz * sdrFftSize / sampleRate).clamp(
      0.0,
      lastStart,
    );
  }
}
