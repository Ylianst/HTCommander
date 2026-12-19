part of 'bluetooth_service.dart';

/// Probes the FlutterBluePlus adapter (Android / iOS).
///
/// The adapter starts out `unknown` and only settles once the OS reports its
/// real state. On iOS that does not happen until the user has answered the
/// first-run Bluetooth permission prompt, so wait up to [settleTimeout] for a
/// settled state instead of reading the cached (possibly still `unknown`) one.
Future<BluetoothAvailability> _checkBluetoothBleAdapter({
  required Duration settleTimeout,
}) async {
  BluetoothAvailability fromState(BluetoothAdapterState state) {
    switch (state) {
      case BluetoothAdapterState.on:
        return BluetoothAvailability.available;
      case BluetoothAdapterState.unauthorized:
        return BluetoothAvailability.unauthorized;
      case BluetoothAdapterState.unavailable:
        return BluetoothAvailability.unsupported;
      default:
        return BluetoothAvailability.off;
    }
  }

  bool isSettled(BluetoothAdapterState state) =>
      state == BluetoothAdapterState.on ||
      state == BluetoothAdapterState.off ||
      state == BluetoothAdapterState.unauthorized ||
      state == BluetoothAdapterState.unavailable;

  try {
    if (!await FlutterBluePlus.isSupported) {
      return BluetoothAvailability.unsupported;
    }
    final state = await FlutterBluePlus.adapterState
        .firstWhere(isSettled)
        .timeout(settleTimeout);
    return fromState(state);
  } on TimeoutException {
    return fromState(FlutterBluePlus.adapterStateNow);
  } catch (_) {
    return BluetoothAvailability.off;
  }
}

Future<bool> _isBluetoothOnBleAdapter() async {
  try {
    final state = await FlutterBluePlus.adapterState.first.timeout(
      const Duration(milliseconds: 500),
    );
    return state == BluetoothAdapterState.on;
  } catch (_) {
    return false;
  }
}

Future<List<DiscoveredDevice>> _findCompatibleDevicesClassic(
  BluetoothService service, {
  void Function(DiscoveredDevice device)? onDeviceFound,
}) async {
  final devices = <DiscoveredDevice>[];
  final seen = <String>{};

  void addDevice(BluetoothClassicDevice device) {
    if (!seen.add(device.address.toUpperCase().replaceAll('-', ':'))) return;
    final discovered = DiscoveredDevice(
      id: device.address,
      name: device.name,
      type: BluetoothType.classic,
      rssi: 0,
      serviceUuids: device.serviceUuids,
    );
    devices.add(discovered);
    onDeviceFound?.call(discovered);
  }

  // Platforms that support it report each radio as soon as it is identified,
  // ahead of the complete list.
  final StreamSubscription<BluetoothClassicDevice>? foundSub =
      onDeviceFound == null
      ? null
      : BluetoothClassicMacOS.instance.discoveredDevices.listen(addDevice);

  try {
    final classicDevices = await BluetoothClassicMacOS.instance
        .findCompatibleDevices();
    service._broker.logInfo(
      '[BT-Classic] ${classicDevices.length} compatible radio(s) identified',
    );
    classicDevices.forEach(addDevice);
  } catch (e) {
    service._broker.logError(
      '[BT-Classic] Error finding compatible devices: $e',
    );
  } finally {
    await foundSub?.cancel();
  }

  // Enumerate every paired device for diagnostics. This makes field reports of
  // "no compatible radios found" (see GitHub issue #35) actionable: the Debug
  // log then shows exactly what the OS Bluetooth stack reports for each paired
  // device, including the SDP service UUIDs used for matching. It repeats the
  // per-device SDP lookups, so it runs in the background rather than delaying
  // the scan result.
  unawaited(_logPairedClassicDevices(service));

  return devices;
}

Future<void> _logPairedClassicDevices(BluetoothService service) async {
  try {
    final paired = await BluetoothClassicMacOS.instance.getPairedDevices();
    service._broker.logInfo(
      '[BT-Classic] ${paired.length} paired device(s) reported by OS',
    );
    for (final d in paired) {
      service._broker.logInfo(
        '[BT-Classic]   paired: "${d.name}" (${d.address}) '
        'connected=${d.isConnected} uuids=${d.serviceUuids}',
      );
    }
  } catch (e) {
    service._broker.logError(
      '[BT-Classic] Failed to enumerate paired devices: $e',
    );
  }
}

Future<List<DiscoveredDevice>> _findCompatibleDevicesBle(
  BluetoothService service, {
  required Duration timeout,
  required bool useServiceScanFilter,
  required bool matchByName,
  required bool returnEarlyOnFirstMatch,
  void Function(DiscoveredDevice device)? onDeviceFound,
}) async {
  final devices = <DiscoveredDevice>[];
  final seen = <String>{};

  try {
    await FlutterBluePlus.startScan(
      timeout: timeout,
      androidUsesFineLocation: true,
      withServices: useServiceScanFilter ? kRadioBleControlServices : const [],
      webOptionalServices: kRadioBleOptionalServices,
    );

    await for (final results in FlutterBluePlus.scanResults.timeout(
      timeout,
      onTimeout: (sink) => sink.close(),
    )) {
      for (final result in results) {
        final deviceId = result.device.remoteId.str;
        if (seen.contains(deviceId)) continue;

        final advertisedName = result.device.platformName.isNotEmpty
            ? result.device.platformName
            : result.advertisementData.advName;

        // When scanning with the vendor service-UUID filter, the OS has already
        // guaranteed every result advertises the radio control service, so a
        // match can arrive with no advertised name; fall back to a placeholder
        // rather than dropping it. Without the filter (unfiltered scan, e.g.
        // iOS) we require a name so we can identify radios by product name.
        final name = advertisedName.isNotEmpty
            ? advertisedName
            : (useServiceScanFilter ? 'Radio' : '');
        if (name.isEmpty) continue;

        final device = DiscoveredDevice(
          id: deviceId,
          name: name,
          type: BluetoothType.ble,
          rssi: result.rssi,
          serviceUuids: result.advertisementData.serviceUuids
              .map((g) => g.str)
              .toList(),
        );

        // Trust the OS-level service filter when it is active; otherwise
        // identify the radio by its advertised service UUIDs, and - where the
        // control service is not advertised at all (iOS) - by its product name.
        final isMatch =
            useServiceScanFilter ||
            device.isCompatibleRadio ||
            (matchByName && device.hasRadioName);

        if (isMatch) {
          seen.add(deviceId);
          devices.add(device);
          onDeviceFound?.call(device);
          if (returnEarlyOnFirstMatch) {
            return devices;
          }
        }
      }
    }
  } catch (e) {
    service._broker.logError('[BLE] Scan error: $e');
  } finally {
    await FlutterBluePlus.stopScan();
  }

  try {
    final bonded = await FlutterBluePlus.bondedDevices;
    for (final device in bonded) {
      final deviceId = device.remoteId.str;
      if (seen.contains(deviceId)) continue;

      final name = device.platformName;
      if (name.isEmpty) continue;

      final discovered = DiscoveredDevice(
        id: deviceId,
        name: name,
        type: BluetoothType.ble,
        rssi: 0,
      );

      if (discovered.isCompatibleRadio) {
        seen.add(deviceId);
        devices.add(discovered);
        onDeviceFound?.call(discovered);
      }
    }
  } catch (_) {
    // Ignore errors getting bonded devices.
  }

  return devices;
}

Future<int?> _connectToRadioClassicImpl(
  BluetoothService service,
  String macAddress,
  String friendlyName,
) async {
  final macUpper = macAddress.toUpperCase();

  for (final entry in service._classicConnections.entries) {
    if (entry.value.toUpperCase() == macUpper) {
      return entry.key;
    }
  }

  try {
    final deviceId = service._getNextDeviceId();

    service._broker.dispatch(
      deviceId: deviceId,
      name: 'State',
      data: 'Connecting',
      store: true,
    );

    service._broker.dispatch(
      deviceId: deviceId,
      name: 'FriendlyName',
      data: friendlyName,
      store: true,
    );

    service._classicConnections[deviceId] = macAddress;
    service._publishConnectedRadios();

    final transport = BluetoothClassicTransport();
    final device = DiscoveredDevice(
      id: macAddress,
      name: friendlyName.isNotEmpty ? friendlyName : macAddress,
      type: BluetoothType.classic,
    );

    final success = await transport.connect(device);

    if (!success) {
      service._classicConnections.remove(deviceId);
      await transport.dispose();
      service._broker.dispatch(
        deviceId: deviceId,
        name: 'State',
        data: 'UnableToConnect',
        store: true,
      );
      service._publishConnectedRadios();
      return null;
    }

    service._connectedRadios[deviceId] = transport;

    final radio = Radio(deviceId: deviceId, macAddress: macAddress);
    radio.updateFriendlyName(friendlyName);
    service._radioInstances[deviceId] = radio;
    await radio.connect(transport);

    // Clean up if the radio disconnects on its own (e.g. powered off).
    service._watchTransportDisconnect(deviceId, transport);

    final radioAudio = RadioAudio(
      radio: radio,
      deviceId: deviceId,
      macAddress: macAddress,
    );
    service._radioAudioInstances[deviceId] = radioAudio;

    final audioEnabledPref =
        service._broker.getValue<bool>(0, 'AudioEnabled', false) ?? false;
    if (audioEnabledPref) {
      service._broker.dispatch(
        deviceId: deviceId,
        name: 'SetAudio',
        data: true,
        store: false,
      );
    }

    // Restore the user's GPS-enabled preference (device 0). Radios without
    // GPS support silently ignore the enable command.
    final gpsEnabledPref =
        service._broker.getValue<bool>(0, 'GpsEnabled', false) ?? false;
    if (gpsEnabledPref) {
      service._broker.dispatch(
        deviceId: deviceId,
        name: 'SetGPS',
        data: true,
        store: false,
      );
    }

    service._broker.dispatch(
      deviceId: deviceId,
      name: 'MacAddress',
      data: macAddress,
      store: true,
    );
    service._broker.dispatch(
      deviceId: deviceId,
      name: 'FriendlyName',
      data: friendlyName,
      store: true,
    );
    service._broker.dispatch(
      deviceId: deviceId,
      name: 'State',
      data: 'Connected',
      store: true,
    );
    service._publishConnectedRadios();
    return deviceId;
  } catch (e) {
    service._broker.logError(
      '[BT-Classic] Classic connect flow threw for $macAddress: $e',
    );
    return null;
  }
}

Future<int?> _connectToRadioBleImpl(
  BluetoothService service,
  String macAddress,
  String friendlyName, {
  required bool webFastMode,
  bool propagateFailure = false,
}) async {
  for (final entry in service._connectedRadios.entries) {
    if (entry.value.connectedDevice?.id.toUpperCase() ==
        macAddress.toUpperCase()) {
      return entry.key;
    }
  }

  final deviceId = service._getNextDeviceId();
  final transport = BleRadioTransport(webFastMode: webFastMode);
  service._connectedRadios[deviceId] = transport;
  var connected = false;

  try {
    final discovered = DiscoveredDevice(
      id: macAddress,
      name: friendlyName.isNotEmpty ? friendlyName : macAddress,
      type: BluetoothType.ble,
    );

    service._broker.dispatch(
      deviceId: deviceId,
      name: 'FriendlyName',
      data: friendlyName,
      store: true,
    );

    service._publishConnectedRadios();

    service._broker.dispatch(
      deviceId: deviceId,
      name: 'State',
      data: 'Connecting',
      store: true,
    );

    final success = await transport._connect(
      discovered,
      propagateFailure: propagateFailure,
    );

    if (!success) return null;

    final radio = Radio(deviceId: deviceId, macAddress: macAddress);
    radio.updateFriendlyName(friendlyName);
    service._radioInstances[deviceId] = radio;
    await radio.connect(transport);

    // Clean up if the radio disconnects on its own (e.g. powered off).
    service._watchTransportDisconnect(deviceId, transport);

    // Restore the user's GPS-enabled preference (device 0). Radios without
    // GPS support silently ignore the enable command.
    final gpsEnabledPref =
        service._broker.getValue<bool>(0, 'GpsEnabled', false) ?? false;
    if (gpsEnabledPref) {
      service._broker.dispatch(
        deviceId: deviceId,
        name: 'SetGPS',
        data: true,
        store: false,
      );
    }

    service._broker.dispatch(
      deviceId: deviceId,
      name: 'MacAddress',
      data: macAddress,
      store: true,
    );
    service._broker.dispatch(
      deviceId: deviceId,
      name: 'FriendlyName',
      data: friendlyName,
      store: true,
    );
    service._broker.dispatch(
      deviceId: deviceId,
      name: 'State',
      data: 'Connected',
      store: true,
    );
    service._publishConnectedRadios();
    connected = true;
    return deviceId;
  } catch (error) {
    if (propagateFailure) rethrow;
    service._broker.logError(
      '[BLE] Could not connect to "$friendlyName": $error',
    );
    return null;
  } finally {
    if (!connected && identical(service._connectedRadios[deviceId], transport)) {
      service._connectedRadios.remove(deviceId);
      await service._transportSubs.remove(deviceId)?.cancel();
      service._radioInstances.remove(deviceId)?.dispose();
      service._broker.dispatch(
        deviceId: deviceId,
        name: 'State',
        data: 'UnableToConnect',
        store: true,
      );
      service._publishConnectedRadios();
      await transport.dispose();
    }
  }
}
