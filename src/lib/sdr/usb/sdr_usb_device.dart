// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:typed_data';

import 'sdr_usb_device_stub.dart'
    if (dart.library.ffi) 'sdr_usb_device_ffi.dart'
    as backend;

/// No supported RTL2832U dongle is attached. Other codes are libusb errors.
const sdrUsbErrorNotFound = -1000;
const sdrUsbErrorAccess = -3;
const sdrUsbErrorNoDevice = -4;
const sdrUsbErrorNotFoundLibusb = -5;
const sdrUsbErrorBusy = -6;
const sdrUsbErrorPipe = -9;
const sdrUsbErrorNotSupported = -12;

class SdrUsbException implements Exception {
  const SdrUsbException(this.code, this.operation);

  final int code;
  final String operation;

  @override
  String toString() => 'RTL-SDR USB $operation failed ($code).';
}

/// A supported dongle as seen during enumeration. [status] is 0 when it can be
/// opened, otherwise the libusb error (e.g. no WinUSB driver, no permission).
class SdrUsbDeviceInfo {
  const SdrUsbDeviceInfo({
    required this.path,
    required this.vendorId,
    required this.productId,
    required this.status,
    this.manufacturer = '',
    this.product = '',
    this.serial = '',
  });

  final String path;
  final int vendorId;
  final int productId;
  final int status;
  final String manufacturer;
  final String product;
  final String serial;

  bool get accessible => status == 0;

  String get displayName {
    final name = [
      manufacturer,
      product,
    ].where((part) => part.isNotEmpty).join(' ');
    final base = name.isEmpty
        ? 'RTL2832U (${vendorId.toRadixString(16).padLeft(4, '0')}:'
              '${productId.toRadixString(16).padLeft(4, '0')})'
        : name;
    return serial.isEmpty ? base : '$base · SN $serial';
  }
}

List<SdrUsbDeviceInfo> parseSdrUsbDeviceList(String text) => [
  for (final line in text.split('\n'))
    if (line.split('\t') case [
      final path,
      final vid,
      final pid,
      final status,
      final manufacturer,
      final product,
      final serial,
    ])
      SdrUsbDeviceInfo(
        path: path,
        vendorId: int.tryParse(vid, radix: 16) ?? 0,
        productId: int.tryParse(pid, radix: 16) ?? 0,
        status: int.tryParse(status) ?? -99,
        manufacturer: manufacturer,
        product: product,
        serial: serial,
      ),
];

/// Vendor control transfers to an RTL2832U; implemented by real devices and
/// by test fakes.
abstract interface class SdrUsbControl {
  String get manufacturer;
  String get product;

  /// Reads [length] bytes; throws [SdrUsbException] on failure.
  Uint8List controlIn(int value, int index, int length);

  /// Writes [data]; throws [SdrUsbException] on failure.
  void controlOut(int value, int index, Uint8List data);
}

/// An opened and claimed dongle. Must be used from a single isolate.
abstract class SdrUsbDevice implements SdrUsbControl {
  String get serial;
  String get path;

  /// Starts bulk streaming into a native ring buffer.
  void start({
    int transferBytes = 64 * 1024,
    int transfers = 16,
    int ringBytes = 8 * 1024 * 1024,
  });

  /// Waits up to [timeoutMs] for samples and returns a view that stays valid
  /// until the next call (empty on timeout). Throws once streaming failed.
  Uint8List read(int timeoutMs);

  /// Bytes dropped because the reader fell behind.
  int get dropped;

  void stop();
  void close();
}

/// Whether this build can talk to USB dongles directly (desktop only).
bool get sdrUsbSupported => backend.supported;

/// Lists attached RTL2832U dongles. Blocks briefly; prefer `Isolate.run`.
List<SdrUsbDeviceInfo> listSdrUsbDevices() =>
    parseSdrUsbDeviceList(backend.list());

/// Opens a dongle, preferring [path] + [serial], then [serial], then any.
SdrUsbDevice openSdrUsbDevice(String path, String serial) =>
    backend.open(path, serial);
