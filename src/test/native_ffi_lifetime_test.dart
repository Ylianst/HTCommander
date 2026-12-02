// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:collection';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/hamlib/xara/native_dsp.dart';
import 'package:htcommander/radiosonde/native_telemetry.dart';
import 'package:htcommander/sstv/native_scanline.dart';
import 'package:htcommander/widgets/spectrogram/native_spectrogram.dart';
import 'package:htcommander/widgets/spectrogram/spectrogram_colormap.dart';

class _CallbackList<T> extends ListBase<T> {
  final List<T> values;
  final void Function() onRead;
  _CallbackList(this.values, this.onRead);
  @override
  int get length => values.length;
  @override
  set length(int value) => throw UnsupportedError('Fixed length');
  @override
  T operator [](int index) {
    onRead();
    return values[index];
  }

  @override
  void operator []=(int index, T value) => values[index] = value;
}

class _DisposingColormap implements SpectrogramColormap {
  final void Function() onRead;
  _DisposingColormap(this.onRead);
  @override
  String get name => 'Disposing';
  @override
  Uint8List get r {
    onRead();
    return Uint8List(256);
  }

  @override
  Uint8List get g => Uint8List(256);
  @override
  Uint8List get b => Uint8List(256);
}

void main() {
  test(
    'colormap getters cannot invalidate native render storage',
    () {
      final spectrogram = createNativeSpectrogram(
        4,
        1,
        0,
        2,
        Float64List(4)..fillRange(0, 4, 1),
      )!;
      try {
        spectrogram.setFixedWidth(1);
        expect(
          () => spectrogram.render(
            Uint8List(8),
            _DisposingColormap(spectrogram.dispose),
            1,
            1,
            false,
            false,
            1,
          ),
          throwsStateError,
        );
      } finally {
        spectrogram.dispose();
      }
    },
    skip:
        !nativeDspEnabled || const bool.fromEnvironment('HT_SPECTROGRAM_DART'),
  );

  test('scanline config getters cannot access disposed native storage', () {
    final scanline = createNativeSstvScanLine()!;
    final input = Float64List(1);
    final scratch = Float64List(1);
    final pixels = Int32List(1);
    final config = [5, 1, 1, 0, 0, 0, 0, 1, 0, 0, 0];
    try {
      scanline.process(input, 0, scratch, 0, pixels, config, 1, 0);
      expect(
        () => scanline.process(
          input,
          0,
          scratch,
          0,
          pixels,
          _CallbackList(config, scanline.dispose),
          1,
          0,
        ),
        throwsStateError,
      );
    } finally {
      scanline.dispose();
    }
  }, skip: !nativeSstvScanLineSupported);

  test('telemetry header getters cannot write disposed chip storage', () {
    final recording = createNativeTelemetryRecording()!;
    try {
      recording.upload(Int16List(128), 8000);
      expect(
        () => recording.sonde(
          NativeSondeMode.nrzBits,
          1200,
          8,
          _CallbackList<double>([1, -1], recording.dispose),
        ),
        throwsStateError,
      );
    } finally {
      recording.dispose();
    }
  }, skip: !nativeTelemetrySupported);
}
