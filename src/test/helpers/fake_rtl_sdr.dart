// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:htcommander/sdr/usb/rtl_com.dart';
import 'package:htcommander/sdr/usb/sdr_usb_device.dart';

typedef RtlControlWrite = ({int value, int index, List<int> data});

/// Register-level stand-in for an RTL2832U with an R820T (0x34) or R828D
/// (0x74) tuner. Writes are recorded; system registers read back what was
/// written and tuner reads report a locked PLL.
class FakeRtlControl implements SdrUsbControl {
  FakeRtlControl({
    this.tunerAddress = 0x34,
    this.manufacturer = 'Realtek',
    this.product = 'RTL2838UHIDIR',
  });

  final int? tunerAddress;
  @override
  final String manufacturer;
  @override
  final String product;
  final writes = <RtlControlWrite>[];
  final _sysRegs = <int, int>{};

  /// Last value written to system register [address].
  int? sysReg(int address) => _sysRegs[address];

  /// Values written to I2C register [reg] of the tuner, in order.
  List<int> tunerWrites(int reg) => [
    for (final write in writes)
      if (write.index == (RtlCom.blockI2c | 0x10) &&
          write.value == tunerAddress &&
          write.data.length > 1)
        for (var i = 1; i < write.data.length; i++)
          if (write.data[0] + i - 1 == reg) write.data[i],
  ];

  @override
  Uint8List controlIn(int value, int index, int length) {
    final data = Uint8List(length);
    if (index == RtlCom.blockI2c) {
      if (value == tunerAddress) {
        data.fillRange(0, length, 0xff);
        data[0] = 0x69;
      } else {
        throw const SdrUsbException(sdrUsbErrorPipe, 'I2C read');
      }
    } else if (index == RtlCom.blockSys) {
      data[0] = _sysRegs[value] ?? 0;
    }
    return data;
  }

  @override
  void controlOut(int value, int index, Uint8List data) {
    writes.add((value: value, index: index, data: List.of(data)));
    if (index == (RtlCom.blockSys | 0x10)) _sysRegs[value] = data[0];
  }
}

/// IQ bytes for a tone in FFT bin [bin] of a [fftSize]-point transform.
Uint8List rtlTone(int bin, int fftSize, {int blocks = 16}) {
  final block = Uint8List(fftSize * 2 * blocks);
  for (var i = 0; i < block.length ~/ 2; i++) {
    final angle = 2 * math.pi * bin * (i % fftSize) / fftSize;
    block[2 * i] = (127.5 + 110 * math.cos(angle)).round();
    block[2 * i + 1] = (127.5 + 110 * math.sin(angle)).round();
  }
  return block;
}

/// A claimed dongle that streams a fixed tone once started.
class FakeRtlDongle extends FakeRtlControl implements SdrUsbDevice {
  FakeRtlDongle(this.samples, {super.tunerAddress});

  final Uint8List samples;
  bool _streaming = false;

  @override
  String get path => '1-1';

  @override
  String get serial => '00000001';

  @override
  int get dropped => 0;

  @override
  void start({
    int transferBytes = 64 * 1024,
    int transfers = 16,
    int ringBytes = 8 * 1024 * 1024,
  }) => _streaming = true;

  @override
  Uint8List read(int timeoutMs) {
    sleep(const Duration(milliseconds: 2));
    return _streaming ? samples : Uint8List(0);
  }

  @override
  void stop() => _streaming = false;

  @override
  void close() {}
}
