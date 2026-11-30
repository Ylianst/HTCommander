// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:math' as math;

/// Audio-domain measurements, not calibrated RF strength or an RST estimate.
class SstvSignalReport {
  const SstvSignalReport({
    required this.sampleRate,
    required this.sampleCount,
    required this.rms,
    required this.peak,
    required this.clippedSamples,
    required this.syncCount,
    required this.frequencyOffsetHz,
    required this.syncTimingErrorMs,
    required this.decodedLines,
    required this.totalLines,
  });

  final int sampleRate;
  final int sampleCount;
  final double rms;
  final double peak;
  final int clippedSamples;
  final int syncCount;
  final double? frequencyOffsetHz;
  final double? syncTimingErrorMs;
  final int decodedLines;
  final int totalLines;

  double get durationSeconds => sampleCount / sampleRate;
  double? get rmsDbfs => rms > 0 ? 20 * math.log(rms) / math.ln10 : null;
  double? get peakDbfs => peak > 0 ? 20 * math.log(peak) / math.ln10 : null;
  double get clippedPercent =>
      sampleCount > 0 ? 100 * clippedSamples / sampleCount : 0;
  bool get complete => decodedLines >= totalLines && totalLines > 0;

  Map<String, Object?> toJson() => {
    'sampleRate': sampleRate,
    'sampleCount': sampleCount,
    'rms': rms,
    'peak': peak,
    'clippedSamples': clippedSamples,
    'syncCount': syncCount,
    'frequencyOffsetHz': frequencyOffsetHz,
    'syncTimingErrorMs': syncTimingErrorMs,
    'decodedLines': decodedLines,
    'totalLines': totalLines,
  };

  factory SstvSignalReport.fromJson(Map json) => SstvSignalReport(
    sampleRate: json['sampleRate'] as int,
    sampleCount: json['sampleCount'] as int,
    rms: (json['rms'] as num).toDouble(),
    peak: (json['peak'] as num).toDouble(),
    clippedSamples: json['clippedSamples'] as int,
    syncCount: json['syncCount'] as int,
    frequencyOffsetHz: (json['frequencyOffsetHz'] as num?)?.toDouble(),
    syncTimingErrorMs: (json['syncTimingErrorMs'] as num?)?.toDouble(),
    decodedLines: json['decodedLines'] as int,
    totalLines: json['totalLines'] as int,
  );
}

class SstvSignalMeasurements {
  SstvSignalMeasurements(this.sampleRate);

  final int sampleRate;
  int _samples = 0;
  double _squares = 0;
  double _peak = 0;
  int _clipped = 0;
  int _syncCount = 0;
  double _offsetSum = 0;
  double _timingSquares = 0;

  void addSample(double sample) {
    _samples++;
    _squares += sample * sample;
    _peak = math.max(_peak, sample.abs());
    // PCM16 has asymmetric positive/negative full-scale endpoints.
    if (sample <= -1 || sample >= 32767 / 32768) _clipped++;
  }

  void addSync(double offsetHz, int timingErrorSamples) {
    _syncCount++;
    _offsetSum += offsetHz;
    final errorMs = timingErrorSamples * 1000 / sampleRate;
    _timingSquares += errorMs * errorMs;
  }

  SstvSignalReport snapshot(int decodedLines, int totalLines) =>
      SstvSignalReport(
        sampleRate: sampleRate,
        sampleCount: _samples,
        rms: _samples > 0 ? math.sqrt(_squares / _samples) : 0,
        peak: _peak,
        clippedSamples: _clipped,
        syncCount: _syncCount,
        frequencyOffsetHz: _syncCount > 0 ? _offsetSum / _syncCount : null,
        syncTimingErrorMs: _syncCount > 0
            ? math.sqrt(_timingSquares / _syncCount)
            : null,
        decodedLines: decodedLines,
        totalLines: totalLines,
      );
}
