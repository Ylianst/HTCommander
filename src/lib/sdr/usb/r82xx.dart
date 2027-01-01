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
// Dart port of src/rtlsdr/{r8xx,r820t,r828d}.ts from
// https://github.com/jtarrio/webrtlsdr.
import 'dart:math' as math;
import 'dart:typed_data';

import 'rtl_com.dart';

/// (lower bound MHz, open drain 0x17, tracking/RF filter 0x1a, LPNF/LPF 0x1b)
typedef _MuxConfig = (double, int, int, int);

const List<_MuxConfig> _stdMuxConfigs = [
  (0, 0x08, 0x02, 0xdf),
  (50, 0x08, 0x02, 0xbe),
  (55, 0x08, 0x02, 0x8b),
  (60, 0x08, 0x02, 0x7b),
  (65, 0x08, 0x02, 0x69),
  (70, 0x08, 0x02, 0x58),
  (75, 0x00, 0x02, 0x44),
  (90, 0x00, 0x02, 0x34),
  (110, 0x00, 0x02, 0x24),
  (140, 0x00, 0x02, 0x14),
  (180, 0x00, 0x02, 0x13),
  (250, 0x00, 0x02, 0x11),
  (280, 0x00, 0x02, 0x00),
  (310, 0x00, 0x41, 0x00),
  (588, 0x00, 0x40, 0x00),
];

const List<_MuxConfig> _blogV4MuxConfigs = [
  (0, 0x00, 0x02, 0xdf),
  (2.2, 0x08, 0x02, 0xdf),
  (50, 0x08, 0x02, 0xbe),
  (55, 0x08, 0x02, 0x8b),
  (60, 0x08, 0x02, 0x7b),
  (65, 0x08, 0x02, 0x69),
  (70, 0x08, 0x02, 0x58),
  (75, 0x08, 0x02, 0x44),
  (85, 0x00, 0x02, 0x44),
  (90, 0x00, 0x02, 0x34),
  (110, 0x00, 0x02, 0x24),
  (112, 0x08, 0x02, 0x24),
  (140, 0x08, 0x02, 0x14),
  (172, 0x00, 0x02, 0x14),
  (180, 0x00, 0x02, 0x13),
  (242, 0x08, 0x02, 0x13),
  (250, 0x08, 0x02, 0x11),
  (280, 0x08, 0x02, 0x00),
  (310, 0x08, 0x41, 0x00),
  (588, 0x08, 0x40, 0x00),
];

/// Initial values for registers 0x05-0x1f.
const _initialRegisters = [
  0x83, 0x32, 0x75, 0xc0, 0x40, 0xd6, 0x6c, 0xf5, 0x63, 0x75, 0x68, //
  0x64, 0x83, 0x80, 0x00, 0x0f, 0x00, 0xc0, 0x30, 0x48, 0xcc, 0x60, //
  0x00, 0x54, 0xae, 0x4a, 0xc0,
];

const _bitReverse = [
  0x0, 0x8, 0x4, 0xc, 0x2, 0xa, 0x6, 0xe, 0x1, 0x9, 0x5, 0xd, 0x3, 0xb, 0x7, //
  0xf,
];

/// Errors raised by the tuner (for example a PLL that never locks).
class R82xxException implements Exception {
  const R82xxException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Rafael Micro R820T/R828D family tuner.
class R82xx {
  R82xx._(this.com, this.i2c, this._muxConfigs, this._vcoPowerRef);

  static const xtalFrequency = 28800000;
  static const ifFrequency = 3570000;

  final RtlCom com;
  final int i2c;
  final List<_MuxConfig> _muxConfigs;
  final int _vcoPowerRef;
  int _xtal = xtalFrequency;
  bool _pllLocked = false;
  Uint8List _shadow = Uint8List.fromList(_initialRegisters);

  /// rtl_tcp tuner type numbering.
  int get type => 5;

  String get name => 'R820T/R820T2';

  int get minimumFrequency => xtalFrequency;

  set xtal(int frequency) => _xtal = frequency;

  /// Whether a R82xx answers at [address] (chip ID register 0 == 0x69).
  static bool check(RtlCom com, int address) {
    com.openI2c();
    var found = false;
    try {
      found = com.getI2cReg(address, 0) == 0x69;
    } on Exception {
      found = false;
    }
    com.closeI2c();
    return found;
  }

  /// Detects and initializes the tuner, or returns null if none is found.
  static R82xx? detect(RtlCom com) {
    if (check(com, 0x34)) {
      return R82xx._(com, 0x34, _stdMuxConfigs, 2)..open();
    }
    if (check(com, 0x74)) {
      final blogV4 =
          com.manufacturer == 'RTLSDRBlog' && com.product == 'Blog V4';
      return R828d._(com, blogV4)..open();
    }
    return null;
  }

  /// Tunes to [frequency] Hz and returns the actual frequency.
  int setFrequency(int frequency) {
    _setMux(frequency + ifFrequency);
    return _setPll(frequency + ifFrequency) - ifFrequency;
  }

  void open() {
    com
      ..setDemodReg(1, 0xb1, 0x1a, 1)
      ..setDemodReg(0, 0x08, 0x4d, 1)
      ..setDemodReg(1, 0x15, 0x01, 1)
      ..openI2c();
    _shadow = Uint8List.fromList(_initialRegisters);
    com.setI2cRegBuffer(i2c, 5, _shadow);
    com.delay(const Duration(milliseconds: 5));
    _initElectronics();
    com.closeI2c();
  }

  void close() {
    com.openI2c();
    _writeRegMask(0x06, 0xb1, 0xff);
    _writeRegMask(0x05, 0xb3, 0xff);
    _writeRegMask(0x07, 0x3a, 0xff);
    _writeRegMask(0x08, 0x40, 0xff);
    _writeRegMask(0x09, 0xc0, 0xff);
    _writeRegMask(0x0a, 0x3a, 0xff);
    _writeRegMask(0x0c, 0x35, 0xff);
    _writeRegMask(0x0f, 0x68, 0xff);
    _writeRegMask(0x11, 0x03, 0xff);
    _writeRegMask(0x17, 0xf4, 0xff);
    _writeRegMask(0x19, 0x0c, 0xff);
    com.closeI2c();
  }

  void setAutoGain() {
    _writeRegMask(0x05, 0x00, 0x10);
    _writeRegMask(0x07, 0x10, 0x10);
    _writeRegMask(0x0c, 0x0b, 0x9f);
  }

  /// Sets a manual gain in dB.
  void setManualGain(double gain) {
    // Experimentally, LNA goes in 2.3 dB steps and the mixer in 1.2 dB steps.
    var fullSteps = (gain / 3.5).floor();
    var halfSteps = gain - 3.5 * fullSteps >= 2.3 ? 1 : 0;
    fullSteps = fullSteps.clamp(0, 15);
    if (fullSteps == 15) halfSteps = 0;
    _writeRegMask(0x05, 0x10, 0x10);
    _writeRegMask(0x07, 0x00, 0x10);
    _writeRegMask(0x0c, 0x08, 0x9f);
    _writeRegMask(0x05, fullSteps + halfSteps, 0x0f);
    _writeRegMask(0x07, fullSteps, 0x0f);
  }

  int _calibrateFilter() {
    var firstTry = true;
    while (true) {
      _writeRegMask(0x0b, 0x60, 0x60);
      _writeRegMask(0x0f, 0x04, 0x04);
      _writeRegMask(0x10, 0x00, 0x03);
      _setPll(56000000);
      if (!_pllLocked) {
        throw const R82xxException(
          'The tuner PLL did not lock during filter calibration.',
        );
      }
      _writeRegMask(0x0b, 0x10, 0x10);
      _writeRegMask(0x0b, 0x00, 0x10);
      _writeRegMask(0x0f, 0x00, 0x04);
      var filterCap = _readRegs(0x00, 5)[4] & 0x0f;
      if (filterCap == 0x0f) filterCap = 0;
      if (filterCap == 0 || !firstTry) return filterCap;
      firstTry = false;
    }
  }

  void _setMux(int frequency) {
    final mhz = frequency / 1000000;
    var i = 0;
    while (i < _muxConfigs.length - 1 && mhz >= _muxConfigs[i + 1].$1) {
      i++;
    }
    final (_, openDrain, rfFilter, lowPass) = _muxConfigs[i];
    _writeRegMask(0x17, openDrain, 0x08);
    _writeRegMask(0x1a, rfFilter, 0xc3);
    _writeRegMask(0x1b, lowPass, 0xff);
    _writeRegMask(0x10, 0x00, 0x0b);
    _writeRegMask(0x08, 0x00, 0x3f);
    _writeRegMask(0x09, 0x00, 0x3f);
  }

  /// Programs the PLL and returns the frequency set, or 0 if out of range.
  int _setPll(int frequency) {
    final pllRef = _xtal;
    _writeRegMask(0x10, 0x00, 0x10);
    _writeRegMask(0x1a, 0x00, 0x0c);
    _writeRegMask(0x12, 0x80, 0xe0);
    var divNum = math.max(
      0,
      math.min(6, (math.log(1770000000 / frequency) / math.ln2).floor()),
    );
    // Upstream (and librtlsdr) pick the mixer divider before adjusting divNum.
    final mixDiv = 1 << (divNum + 1);
    final vcoFineTune = (_readRegs(0x00, 5)[4] & 0x30) >> 4;
    if (vcoFineTune > _vcoPowerRef) {
      divNum = math.max(0, divNum - 1);
    } else if (vcoFineTune < _vcoPowerRef) {
      divNum = math.min(6, divNum + 1);
    }
    final vcoFrequency = frequency * mixDiv;
    final nint = vcoFrequency ~/ (2 * pllRef);
    final vcoFraction = vcoFrequency % (2 * pllRef);
    if (nint > 63) {
      _pllLocked = false;
      return 0;
    }
    final ni = (nint - 13) ~/ 4;
    final si = (nint - 13) % 4;
    final sdm = math.min(65535, (32768 * vcoFraction) ~/ pllRef);
    _setRegMask(0x10, divNum << 5, 0xe0);
    _setRegMask(0x12, vcoFraction == 0 ? 0x08 : 0x00, 0x08);
    _setRegMask(0x14, ni + (si << 6), 0xff);
    _setRegMask(0x15, sdm & 0xff, 0xff);
    _setRegMask(0x16, sdm >> 8, 0xff);
    _writeRegs(0x10, 7);
    _checkPllLock();
    _writeRegMask(0x1a, 0x08, 0x08);
    return (2 * pllRef * (nint + sdm / 65536) / mixDiv).round();
  }

  void _checkPllLock() {
    var firstTry = true;
    while (true) {
      for (var i = 1; i <= 4; i++) {
        if (_readRegs(0x00, 3)[2] & 0x40 != 0) {
          _pllLocked = true;
          return;
        }
        com.delay(Duration(milliseconds: i * 5));
      }
      if (!firstTry) {
        _pllLocked = false;
        return;
      }
      // Boost the VCO core current and try once more.
      _writeRegMask(0x12, 0x60, 0xe0);
      firstTry = false;
    }
  }

  void _initElectronics() {
    _writeRegMask(0x0c, 0x00, 0x0f);
    _writeRegMask(0x13, 0x31, 0x3f);
    _writeRegMask(0x1d, 0x00, 0x38);
    final filterCap = _calibrateFilter();
    _writeRegMask(0x0a, 0x10 | filterCap, 0x1f);
    _writeRegMask(0x0b, 0x6b, 0xef);
    _writeRegMask(0x07, 0x00, 0x80);
    _writeRegMask(0x06, 0x10, 0x30);
    _writeRegMask(0x1e, 0x40, 0x60);
    _writeRegMask(0x05, 0x00, 0x80);
    _writeRegMask(0x1f, 0x00, 0x80);
    _writeRegMask(0x0f, 0x00, 0x80);
    _writeRegMask(0x19, 0x60, 0x60);
    _writeRegMask(0x1d, 0xe5, 0xc7);
    _writeRegMask(0x1c, 0x24, 0xf8);
    _writeRegMask(0x0d, 0x53, 0xff);
    _writeRegMask(0x0e, 0x75, 0xff);
    _writeRegMask(0x05, 0x00, 0x60);
    _writeRegMask(0x06, 0x00, 0x08);
    _writeRegMask(0x11, 0x38, 0x08);
    _writeRegMask(0x17, 0x30, 0x30);
    _writeRegMask(0x0a, 0x40, 0x60);
    _writeRegMask(0x1d, 0x00, 0x38);
    _writeRegMask(0x1c, 0x00, 0x04);
    _writeRegMask(0x06, 0x00, 0x40);
    _writeRegMask(0x1a, 0x30, 0x30);
    _writeRegMask(0x1d, 0x18, 0x38);
    _writeRegMask(0x1c, 0x24, 0x04);
    _writeRegMask(0x1e, 0x0d, 0x1f);
    _writeRegMask(0x1a, 0x20, 0x30);
  }

  /// R82xx registers read back bit-reversed.
  Uint8List _readRegs(int address, int length) {
    final data = Uint8List.fromList(com.getI2cRegBuffer(i2c, address, length));
    for (var i = 0; i < data.length; i++) {
      final b = data[i];
      data[i] = (_bitReverse[b & 0x0f] << 4) | _bitReverse[b >> 4];
    }
    return data;
  }

  void _writeRegMask(int address, int value, int mask) {
    _setRegMask(address, value, mask);
    com.setI2cReg(i2c, address, _shadow[address - 5]);
  }

  void _setRegMask(int address, int value, int mask) {
    final current = _shadow[address - 5];
    _shadow[address - 5] = (current & ~mask) | (value & mask);
  }

  void _writeRegs(int address, int length) {
    final start = address - 5;
    com.setI2cRegBuffer(
      i2c,
      address,
      Uint8List.sublistView(_shadow, start, start + length),
    );
  }
}

/// R828D, including the RTL-SDR Blog V4 HF upconverter and input switching.
class R828d extends R82xx {
  R828d._(RtlCom com, this.blogV4)
    : super._(com, 0x74, blogV4 ? _blogV4MuxConfigs : _stdMuxConfigs, 1);

  final bool blogV4;

  /// 0 = air (UHF), 1 = cable 1 (VHF), 2 = cable 2 (HF); -1 = unknown.
  int _input = -1;

  static const _upconvertBelow = 28800000;

  @override
  int get type => 6;

  @override
  String get name => blogV4 ? 'R828D (RTL-SDR Blog V4)' : 'R828D';

  @override
  int get minimumFrequency => blogV4 ? 0 : super.minimumFrequency;

  @override
  void open() {
    super.open();
    _input = -1;
  }

  @override
  int setFrequency(int frequency) {
    final upconvert = blogV4 && frequency < _upconvertBelow
        ? _upconvertBelow
        : 0;
    final actual = super.setFrequency(frequency + upconvert);
    if (blogV4) {
      final input = frequency < _upconvertBelow
          ? 2
          : frequency < 250000000
          ? 1
          : 0;
      if (_input != input) {
        _input = input;
        switch (input) {
          case 0:
            _writeRegMask(0x06, 0x00, 0x08);
            _writeRegMask(0x05, 0x00, 0x60);
          case 1:
            _writeRegMask(0x06, 0x00, 0x08);
            _writeRegMask(0x05, 0x60, 0x60);
          default:
            _writeRegMask(0x06, 0x08, 0x08);
            _writeRegMask(0x05, 0x20, 0x60);
        }
        // GPIO 5 drives the HF upconverter, active low.
        com
          ..setGpioOutput(5)
          ..setGpioBit(5, input != 2);
      }
    } else {
      final input = frequency > 345000000 ? 0 : 1;
      if (_input != input) {
        _input = input;
        _writeRegMask(0x05, input == 0 ? 0x00 : 0x60, 0x60);
      }
    }
    return actual - upconvert;
  }
}
