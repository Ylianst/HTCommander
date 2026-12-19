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
  // Subscribe before opening the chooser: the plugin can emit its error before
  // startScan returns, and scanResults only replays data, not errors.
  final results = StreamIterator(FlutterBluePlus.scanResults);
  try {
    await results.moveNext(); // Discard the cached snapshot from the last scan.
    await FlutterBluePlus.startScan(
      withServices: kRadioBleControlServices,
      webOptionalServices: kRadioBleOptionalServices,
    );

    while (await results.moveNext().timeout(timeout)) {
      if (results.current.isEmpty) continue;
      final selected = results.current.first;
      final name = selected.device.platformName;
      final device = DiscoveredDevice(
        id: selected.device.remoteId.str,
        name: name.isEmpty ? 'Radio' : name,
        type: BluetoothType.ble,
        rssi: selected.rssi,
      );
      onDeviceFound?.call(device);
      return [device];
    }
    throw StateError('Bluetooth picker closed without a scan result');
  } finally {
    await results.cancel();
    await FlutterBluePlus.stopScan();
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
