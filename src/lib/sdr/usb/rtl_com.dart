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
// Dart port of src/rtlsdr/rtlcom.ts from https://github.com/jtarrio/webrtlsdr.
import 'dart:io' show sleep;
import 'dart:typed_data';

import 'sdr_usb_device.dart';

/// Low-level register access to an RTL2832U over vendor control transfers.
class RtlCom {
  RtlCom(this.usb, {void Function(Duration)? delay}) : delay = delay ?? sleep;

  final SdrUsbControl usb;

  /// Blocking delay; tests replace it with a no-op.
  final void Function(Duration) delay;

  static const _writeFlag = 0x10;
  static const blockUsb = 0x100;
  static const blockSys = 0x200;
  static const blockI2c = 0x600;

  String get manufacturer => usb.manufacturer;
  String get product => usb.product;

  void setUsbReg(int address, int value, int length) =>
      _write(address, blockUsb | _writeFlag, _encode(value, length, false));

  void setSysReg(int address, int value) =>
      _write(address, blockSys | _writeFlag, _encode(value, 1, false));

  int getSysReg(int address) => _read(address, blockSys, 1)[0];

  /// Writes a demodulator register and returns the read-back status byte.
  int setDemodReg(int page, int address, int value, int length) {
    _write(
      (address << 8) | 0x20,
      page | _writeFlag,
      _encode(value, length, true),
    );
    return _read(0x0120, 0x0a, 1)[0];
  }

  int getI2cReg(int address, int reg) {
    _write(address, blockI2c | _writeFlag, Uint8List.fromList([reg]));
    return _read(address, blockI2c, 1)[0];
  }

  void setI2cReg(int address, int reg, int value) =>
      _write(address, blockI2c | _writeFlag, Uint8List.fromList([reg, value]));

  Uint8List getI2cRegBuffer(int address, int reg, int length) {
    _write(address, blockI2c | _writeFlag, Uint8List.fromList([reg]));
    return _read(address, blockI2c, length);
  }

  void setI2cRegBuffer(int address, int reg, Uint8List values) {
    for (var i = 0; i < values.length; i += 7) {
      final end = i + 7 < values.length ? i + 7 : values.length;
      final payload = Uint8List(end - i + 1)
        ..[0] = reg + i
        ..setRange(1, end - i + 1, values, i);
      _write(address, blockI2c | _writeFlag, payload);
    }
  }

  void setGpioOutput(int gpio) {
    final bit = 1 << gpio;
    // SYS_GPIO_DIR: clear to make the pin an output; SYS_GPIO_OUT_EN: enable.
    setSysReg(0x3004, getSysReg(0x3004) & ~bit & 0xff);
    setSysReg(0x3003, getSysReg(0x3003) | bit);
  }

  void setGpioBit(int gpio, bool high) {
    final bit = 1 << gpio;
    final value = getSysReg(0x3001);
    setSysReg(0x3001, high ? value | bit : value & ~bit & 0xff);
  }

  /// Opens the I2C repeater so the tuner sees I2C traffic.
  void openI2c() => setDemodReg(1, 1, 0x18, 1);

  void closeI2c() => setDemodReg(1, 1, 0x10, 1);

  Uint8List _encode(int value, int length, bool bigEndian) {
    final data = ByteData(length);
    final endian = bigEndian ? Endian.big : Endian.little;
    switch (length) {
      case 1:
        data.setUint8(0, value & 0xff);
      case 2:
        data.setUint16(0, value & 0xffff, endian);
      default:
        throw ArgumentError.value(length, 'length');
    }
    return data.buffer.asUint8List();
  }

  // Control transfers may stall while the chip is busy; retry like upstream.
  Uint8List _read(int value, int index, int length) {
    for (var attempt = 0; ; attempt++) {
      try {
        final data = usb.controlIn(value, index, length < 8 ? 8 : length);
        if (data.length < length) {
          throw const SdrUsbException(sdrUsbErrorPipe, 'short read');
        }
        return Uint8List.sublistView(data, 0, length);
      } on SdrUsbException catch (error) {
        if (error.code != sdrUsbErrorPipe || attempt >= 5) rethrow;
        delay(Duration(milliseconds: (attempt + 1) * 5));
      }
    }
  }

  void _write(int value, int index, Uint8List data) {
    for (var attempt = 0; ; attempt++) {
      try {
        usb.controlOut(value, index, data);
        return;
      } on SdrUsbException catch (error) {
        if (error.code != sdrUsbErrorPipe || attempt >= 5) rethrow;
        delay(Duration(milliseconds: (attempt + 1) * 5));
      }
    }
  }
}
