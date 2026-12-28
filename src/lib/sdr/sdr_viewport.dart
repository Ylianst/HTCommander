// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'rtl_tcp_receiver.dart';

/// Visible frequency range, which can extend beyond the FFT during a preview.
class SdrViewport {
  const SdrViewport({required this.zoom, required this.offsetHz});

  final int zoom;
  final double offsetHz;

  double get binCount => sdrFftSize / zoom;

  static double panLimit(int sampleRate, int zoom) =>
      (sampleRate - sampleRate / zoom) / 2;

  double firstBin(int sampleRate) =>
      (sdrFftSize - binCount) / 2 + offsetHz * sdrFftSize / sampleRate;
}
