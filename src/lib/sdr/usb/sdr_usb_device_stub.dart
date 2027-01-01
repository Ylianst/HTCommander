// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'sdr_usb_device.dart';

bool get supported => false;

String list() => '';

SdrUsbDevice open(String path, String serial) =>
    throw const SdrUsbException(sdrUsbErrorNotSupported, 'open');
