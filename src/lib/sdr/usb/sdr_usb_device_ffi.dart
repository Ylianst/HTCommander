// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'sdr_usb_device.dart';

const _asset = 'package:htcommander/sdr_usb';

bool get supported =>
    Platform.isWindows || Platform.isLinux || Platform.isMacOS;

final class _Device extends Opaque {}

// Calls that can block (enumeration, transfers, waits) are not leaf calls so
// they do not hold up garbage collection for the whole isolate group.
@Native<Int32 Function(Pointer<Uint8>, Int32)>(
  symbol: 'ht_sdr_usb_list',
  assetId: _asset,
)
external int _list(Pointer<Uint8> out, int capacity);

@Native<
  Int32 Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Pointer<_Device>>)
>(symbol: 'ht_sdr_usb_open', assetId: _asset)
external int _open(
  Pointer<Utf8> path,
  Pointer<Utf8> serial,
  Pointer<Pointer<_Device>> out,
);

@Native<Int32 Function(Pointer<_Device>, Pointer<Uint8>, Int32)>(
  symbol: 'ht_sdr_usb_info',
  assetId: _asset,
  isLeaf: true,
)
external int _info(Pointer<_Device> device, Pointer<Uint8> out, int capacity);

@Native<
  Int32 Function(
    Pointer<_Device>,
    Int32,
    Int32,
    Int32,
    Pointer<Uint8>,
    Int32,
    Int32,
  )
>(symbol: 'ht_sdr_usb_control', assetId: _asset)
external int _control(
  Pointer<_Device> device,
  int requestType,
  int value,
  int index,
  Pointer<Uint8> data,
  int length,
  int timeoutMs,
);

@Native<Int32 Function(Pointer<_Device>, Int32, Int32, Int32)>(
  symbol: 'ht_sdr_usb_start',
  assetId: _asset,
)
external int _start(
  Pointer<_Device> device,
  int transferBytes,
  int transfers,
  int ringBytes,
);

@Native<Int32 Function(Pointer<_Device>, Pointer<Uint8>, Int32, Int32)>(
  symbol: 'ht_sdr_usb_read',
  assetId: _asset,
)
external int _read(
  Pointer<_Device> device,
  Pointer<Uint8> out,
  int capacity,
  int timeoutMs,
);

@Native<Int64 Function(Pointer<_Device>)>(
  symbol: 'ht_sdr_usb_dropped',
  assetId: _asset,
  isLeaf: true,
)
external int _dropped(Pointer<_Device> device);

@Native<Void Function(Pointer<_Device>)>(
  symbol: 'ht_sdr_usb_stop',
  assetId: _asset,
)
external void _stop(Pointer<_Device> device);

@Native<Void Function(Pointer<_Device>)>(
  symbol: 'ht_sdr_usb_close',
  assetId: _asset,
)
external void _close(Pointer<_Device> device);

String _text(int Function(Pointer<Uint8>, int) call, String operation) {
  var capacity = 4096;
  while (true) {
    final buffer = malloc<Uint8>(capacity);
    try {
      final length = call(buffer, capacity);
      if (length < 0) throw SdrUsbException(length, operation);
      if (length < capacity) {
        return utf8.decode(buffer.asTypedList(length), allowMalformed: true);
      }
      capacity = length + 1;
    } finally {
      malloc.free(buffer);
    }
  }
}

String list() => _text(_list, 'enumeration');

SdrUsbDevice open(String path, String serial) {
  final nativePath = path.toNativeUtf8();
  final nativeSerial = serial.toNativeUtf8();
  final out = malloc<Pointer<_Device>>();
  try {
    final result = _open(nativePath, nativeSerial, out);
    if (result < 0) throw SdrUsbException(result, 'open');
    return _FfiDevice(out.value);
  } finally {
    malloc
      ..free(nativePath)
      ..free(nativeSerial)
      ..free(out);
  }
}

class _FfiDevice extends SdrUsbDevice {
  _FfiDevice(this._device) {
    final info = _text(
      (buffer, capacity) => _info(_device, buffer, capacity),
      'info',
    ).split('\t');
    manufacturer = info.elementAtOrNull(0) ?? '';
    product = info.elementAtOrNull(1) ?? '';
    serial = info.elementAtOrNull(2) ?? '';
    path = info.elementAtOrNull(3) ?? '';
  }

  Pointer<_Device> _device;
  final Pointer<Uint8> _buffer = malloc<Uint8>(256);
  Pointer<Uint8> _samples = nullptr;
  int _sampleCapacity = 0;

  @override
  late final String manufacturer;
  @override
  late final String product;
  @override
  late final String serial;
  @override
  late final String path;

  static const _timeoutMs = 1000;

  @override
  Uint8List controlIn(int value, int index, int length) {
    _checkOpen();
    final result = _control(
      _device,
      0xc0,
      value,
      index,
      _buffer,
      length,
      _timeoutMs,
    );
    if (result < 0) throw SdrUsbException(result, 'control read');
    return Uint8List.fromList(_buffer.asTypedList(result));
  }

  @override
  void controlOut(int value, int index, Uint8List data) {
    _checkOpen();
    _buffer.asTypedList(data.length).setAll(0, data);
    final result = _control(
      _device,
      0x40,
      value,
      index,
      _buffer,
      data.length,
      _timeoutMs,
    );
    if (result < 0) throw SdrUsbException(result, 'control write');
  }

  @override
  void start({
    int transferBytes = 64 * 1024,
    int transfers = 16,
    int ringBytes = 8 * 1024 * 1024,
  }) {
    _checkOpen();
    if (_samples == nullptr) {
      _sampleCapacity = transferBytes * 4;
      _samples = malloc<Uint8>(_sampleCapacity);
    }
    final result = _start(_device, transferBytes, transfers, ringBytes);
    if (result < 0) throw SdrUsbException(result, 'stream start');
  }

  @override
  Uint8List read(int timeoutMs) {
    _checkOpen();
    final result = _read(_device, _samples, _sampleCapacity, timeoutMs);
    if (result < 0) throw SdrUsbException(result, 'stream');
    return _samples.asTypedList(result);
  }

  @override
  int get dropped => _device == nullptr ? 0 : _dropped(_device);

  @override
  void stop() {
    if (_device != nullptr) _stop(_device);
  }

  @override
  void close() {
    if (_device == nullptr) return;
    _close(_device);
    _device = nullptr;
    malloc.free(_buffer);
    if (_samples != nullptr) malloc.free(_samples);
    _samples = nullptr;
  }

  void _checkOpen() {
    if (_device == nullptr) {
      throw const SdrUsbException(sdrUsbErrorNoDevice, 'closed device');
    }
  }
}
