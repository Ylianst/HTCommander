part of 'bluetooth_service.dart';

Future<bool> _checkBluetoothWeb() async {
  return true;
}

Future<bool> _isBluetoothOnWeb() async {
  return true;
}

Future<List<DiscoveredDevice>> _findCompatibleDevicesWeb({
  required Duration timeout,
  void Function(DiscoveredDevice device)? onDeviceFound,
}) async {
  final selected = await _pickWebBluetoothDevice(timeout);
  await _verifyWebRadio(selected.device);
  final device = _webDiscoveredDevice(selected);
  onDeviceFound?.call(device);
  return [device];
}

DiscoveredDevice _webDiscoveredDevice(ScanResult selected) {
  final name = selected.device.platformName;
  return DiscoveredDevice(
    id: selected.device.remoteId.str,
    name: name.isEmpty ? 'Radio' : name,
    type: BluetoothType.ble,
    rssi: selected.rssi,
  );
}

Future<ScanResult> _pickWebBluetoothDevice(Duration timeout) async {
  // Subscribe before opening the chooser: the plugin can emit its error before
  // startScan returns, and scanResults only replays data, not errors.
  final results = StreamIterator(FlutterBluePlus.scanResults);
  try {
    // Discard the cached snapshot without delaying the chooser request.
    await Future.wait([
      results.moveNext(),
      FlutterBluePlus.startScan(webOptionalServices: kRadioBleOptionalServices),
    ]);

    while (await results.moveNext().timeout(timeout)) {
      if (results.current.isEmpty) continue;
      return results.current.first;
    }
    throw StateError('Bluetooth picker closed without a scan result');
  } finally {
    await results.cancel();
    await FlutterBluePlus.stopScan();
  }
}

bool _isWebGattDiscoveryDisconnect(FlutterBluePlusException error) =>
    error.function == 'discoverServices' &&
    ((error.platform == ErrorPlatform.fbp &&
            error.code == FbpErrorCode.deviceIsDisconnected.index) ||
        (error.platform == ErrorPlatform.web &&
            error.description?.startsWith(
                  'NetworkError: GATT Server is disconnected.',
                ) ==
                true));

bool _isWebGattServiceNotFound(FlutterBluePlusException error) =>
    error.platform == ErrorPlatform.web &&
    error.description?.startsWith('NotFoundError:') == true;

Future<void> _verifyWebRadio(BluetoothDevice device) async {
  final needsConnection = !device.isConnected;
  if (needsConnection) {
    await device.connect(
      license: License.nonprofit,
      timeout: BleRadioTransport._gattConnectionTimeout,
    );
  }
  try {
    final services = await device.discoverServices();
    if (!services.any((s) => kRadioBleControlServices.contains(s.uuid))) {
      throw const UnsupportedBluetoothRadioException();
    }
  } on FlutterBluePlusException catch (error) {
    // Chromium can report an empty service discovery as a DOM NotFoundError.
    if (_isWebGattServiceNotFound(error)) {
      throw const UnsupportedBluetoothRadioException();
    }
    rethrow;
  } finally {
    if (needsConnection) await device.disconnect();
  }
}

Future<int?> _connectToRadioWeb(
  BluetoothService service,
  String macAddress,
  String friendlyName,
) async {
  return _connectToRadioBleImpl(
    service,
    macAddress,
    friendlyName,
    webFastMode: true,
  );
}
