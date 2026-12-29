// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/sdr/sdr_connection_preferences.dart';
import 'package:htcommander/sdr/sdr_receiver.dart';
import 'package:htcommander/sdr/usb/rtl2832u.dart';
import 'package:htcommander/sdr/usb/rtl_com.dart';
import 'package:htcommander/sdr/usb/sdr_usb_device.dart';

import 'helpers/fake_rtl_sdr.dart';

void main() {
  Rtl2832u open(FakeRtlControl usb) =>
      Rtl2832u.open(RtlCom(usb, delay: (_) {}));

  List<int> demodWrites(FakeRtlControl usb, int page, int address) => [
    for (final write in usb.writes)
      if (write.index == (page | 0x10) && write.value == (address << 8 | 0x20))
        ...write.data,
  ];

  test('detects an R820T and programs the sample rate', () {
    final usb = FakeRtlControl();
    final rtl = open(usb);
    expect(rtl.tuner.type, 5);
    expect(rtl.tuner.name, 'R820T/R820T2');

    usb.writes.clear();
    expect(rtl.setSampleRate(2048000), 2048000);
    expect(demodWrites(usb, 1, 0x9f), [0x03, 0x84]);
    expect(demodWrites(usb, 1, 0xa1), [0x00, 0x00]);
    expect(rtl.setCenterFrequency(145000000), closeTo(145000000, 1000));
  });

  test('drives the RTL-SDR Blog V4 upconverter and inputs', () {
    final usb = FakeRtlControl(
      tunerAddress: 0x74,
      manufacturer: 'RTLSDRBlog',
      product: 'Blog V4',
    );
    final rtl = open(usb);
    expect(rtl.tuner.type, 6);
    expect(rtl.tuner.name, 'R828D (RTL-SDR Blog V4)');

    expect(rtl.setCenterFrequency(7100000), closeTo(7100000, 1000));
    // HF: cable 2 input and GPIO 5 low to enable the upconverter.
    expect(usb.sysReg(0x3001)! & 0x20, 0);
    expect(usb.sysReg(0x3003)! & 0x20, 0x20);
    expect(usb.tunerWrites(0x06).last & 0x08, 0x08);
    expect(usb.tunerWrites(0x05).last & 0x60, 0x20);

    expect(rtl.setCenterFrequency(145000000), closeTo(145000000, 1000));
    expect(usb.sysReg(0x3001)! & 0x20, 0x20);
    expect(usb.tunerWrites(0x06).last & 0x08, 0);
    expect(usb.tunerWrites(0x05).last & 0x60, 0x60);

    rtl.setCenterFrequency(433920000);
    expect(usb.tunerWrites(0x05).last & 0x60, 0);
  });

  test('a plain R828D has no upconverter', () {
    final usb = FakeRtlControl(tunerAddress: 0x74);
    final rtl = open(usb);
    expect(rtl.tuner.name, 'R828D');
    rtl.setCenterFrequency(145000000);
    expect(usb.sysReg(0x3001), isNull);
  });

  test('rejects dongles without an R820T or R828D tuner', () {
    expect(
      () => open(FakeRtlControl(tunerAddress: null)),
      throwsA(isA<RtlUnsupportedTunerException>()),
    );
  });

  test('parses the native dongle list', () {
    final devices = parseSdrUsbDeviceList(
      '1-4\t0bda\t2838\t0\tRTLSDRBlog\tBlog V4\t00000001\n'
      '2-1.3\t0bda\t2832\t-12\t\t\t\n',
    );
    expect(devices, hasLength(2));
    expect(devices[0].displayName, 'RTLSDRBlog Blog V4 · SN 00000001');
    expect(devices[0].accessible, isTrue);
    expect(devices[1].path, '2-1.3');
    expect(devices[1].status, sdrUsbErrorNotSupported);
    expect(devices[1].displayName, 'RTL2832U (0bda:2832)');
  });

  test('connection targets keep the rtl_tcp address and the USB dongle', () {
    expect(SdrConnectionPreferences.decode(['host', '1234', 'true']), (
      host: 'host',
      port: 1234,
      autoConnect: true,
      usb: null,
    ));
    final usb = SdrConnectionPreferences.decode([
      'host',
      '1234',
      'false',
      'usb',
      '1-4',
      '00000001',
    ]);
    expect(usb?.usb, const SdrUsbSource(path: '1-4', serial: '00000001'));
    expect(usb?.source, const SdrUsbSource(path: '1-4', serial: '00000001'));
    expect(usb?.host, 'host');
  });
}
