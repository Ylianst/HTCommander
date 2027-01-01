// Copyright 2026 Ylian Saint-Hilaire
// Copyright 2024 Jacobo Tarrio Barreiro. All rights reserved.
// Copyright 2013 Google Inc. All rights reserved.
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.
//
// Dart port of src/rtlsdr/rtl2832u.ts from https://github.com/jtarrio/webrtlsdr.
// Direct sampling and the bias tee are not ported.
import 'r82xx.dart';
import 'rtl_com.dart';

class RtlUnsupportedTunerException implements Exception {
  const RtlUnsupportedTunerException();

  @override
  String toString() =>
      'Unsupported RTL-SDR tuner. Only R820T/R820T2 and R828D tuners '
      '(RTL-SDR Blog V3 and V4) are supported.';
}

/// RTL2832U demodulator with an R820T or R828D tuner.
class Rtl2832u {
  Rtl2832u._(this.com, this.tuner);

  static const xtalFrequency = 28800000;

  final RtlCom com;
  final R82xx tuner;
  int _centerFrequency = 0;
  int _ppm = 0;
  int _sampleRate = 0;

  /// Initializes the demodulator and tuner of a claimed device.
  static Rtl2832u open(RtlCom com) {
    _init(com);
    final tuner = R82xx.detect(com);
    if (tuner == null) throw const RtlUnsupportedTunerException();
    return Rtl2832u._(com, tuner)
      ..setGain(null)
      ..setFrequencyCorrection(0);
  }

  static void _init(RtlCom com) {
    com
      ..setUsbReg(0x2000, 0x09, 1)
      ..setUsbReg(0x2158, 0x0200, 2)
      ..setUsbReg(0x2148, 0x0210, 2)
      ..setSysReg(0x300b, 0x22)
      ..setSysReg(0x3000, 0xe8)
      ..setDemodReg(1, 0x01, 0x14, 1)
      ..setDemodReg(1, 0x01, 0x10, 1)
      ..setDemodReg(1, 0x15, 0x00, 1);
    for (final reg in [0x16, 0x17, 0x18, 0x19, 0x1a, 0x1b]) {
      com.setDemodReg(1, reg, 0x00, 1);
    }
    // Decimation FIR coefficients.
    const fir = [
      0xca, 0xdc, 0xd7, 0xd8, 0xe0, 0xf2, 0x0e, 0x35, 0x06, 0x50, //
      0x9c, 0x0d, 0x71, 0x11, 0x14, 0x71, 0x74, 0x19, 0x41, 0xa5,
    ];
    for (var i = 0; i < fir.length; i++) {
      com.setDemodReg(1, 0x1c + i, fir[i], 1);
    }
    com
      ..setDemodReg(0, 0x19, 0x05, 1)
      ..setDemodReg(1, 0x93, 0xf0, 1)
      ..setDemodReg(1, 0x94, 0x0f, 1)
      ..setDemodReg(1, 0x11, 0x00, 1)
      ..setDemodReg(1, 0x04, 0x00, 1)
      ..setDemodReg(0, 0x61, 0x60, 1)
      ..setDemodReg(0, 0x06, 0x80, 1)
      ..setDemodReg(1, 0xb1, 0x1b, 1)
      ..setDemodReg(0, 0x0d, 0x83, 1);
  }

  int get _xtal => (xtalFrequency * (1 + _ppm / 1000000)).floor();

  /// Sets the sample rate and returns the rate actually used.
  int setSampleRate(int rate) {
    _sampleRate = rate;
    final ratio = ((_xtal * (1 << 22)) ~/ rate) & 0x0ffffffc;
    com
      ..setDemodReg(1, 0x9f, (ratio >> 16) & 0xffff, 2)
      ..setDemodReg(1, 0xa1, ratio & 0xffff, 2);
    _resetDemodulator();
    return (_xtal * (1 << 22)) ~/ ratio;
  }

  void setFrequencyCorrection(int ppm) {
    _ppm = ppm;
    final offset = -((ppm * (1 << 24)) / 1000000).floor();
    com
      ..setDemodReg(1, 0x3e, (offset >> 8) & 0x3f, 1)
      ..setDemodReg(1, 0x3f, offset & 0xff, 1);
    tuner.xtal = _xtal;
    _setIfFrequency(R82xx.ifFrequency);
    if (_centerFrequency != 0) setCenterFrequency(_centerFrequency);
    if (_sampleRate != 0) setSampleRate(_sampleRate);
  }

  void _setIfFrequency(int frequency) {
    final multiplier = -((frequency * (1 << 22)) / _xtal).floor();
    com
      ..setDemodReg(1, 0x19, (multiplier >> 16) & 0x3f, 1)
      ..setDemodReg(1, 0x1a, (multiplier >> 8) & 0xff, 1)
      ..setDemodReg(1, 0x1b, multiplier & 0xff, 1);
  }

  /// Sets the tuner gain in tenths of a dB (rtl_tcp units), or automatic gain
  /// when [tenthsDb] is null.
  void setGain(int? tenthsDb) {
    com.openI2c();
    if (tenthsDb == null) {
      tuner.setAutoGain();
    } else {
      tuner.setManualGain(tenthsDb / 10);
    }
    com.closeI2c();
  }

  void setDigitalAgc(bool enabled) =>
      com.setDemodReg(0, 0x19, enabled ? 0x25 : 0x05, 1);

  /// Tunes to [frequency] Hz and returns the actual frequency.
  int setCenterFrequency(int frequency) {
    com.openI2c();
    try {
      return tuner.setFrequency(frequency);
    } finally {
      com.closeI2c();
      _centerFrequency = frequency;
    }
  }

  void _resetDemodulator() => com
    ..setDemodReg(1, 0x01, 0x14, 1)
    ..setDemodReg(1, 0x01, 0x10, 1);

  /// Flushes the sample FIFO; call before streaming.
  void resetBuffer() => com
    ..setUsbReg(0x2148, 0x0210, 2)
    ..setUsbReg(0x2148, 0x0000, 2);

  void close() => tuner.close();
}
