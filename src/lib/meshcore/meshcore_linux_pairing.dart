/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

//
// meshcore_linux_pairing.dart - PIN pairing with a MeshCore companion on
// Linux through BlueZ. flutter_blue_plus cannot supply a passkey there, so
// HTCommander briefly registers its own BlueZ agent that answers with the PIN
// the user typed. Without a PIN, the desktop's own Bluetooth agent (if any)
// prompts instead.
//

import 'dart:async';

import 'package:bluez/bluez.dart';

import 'meshcore_client.dart';

const _bluezConnectTimeout = Duration(seconds: 10);
const _bluezAgentTimeout = Duration(seconds: 10);
const _bluezPairTimeout = Duration(seconds: 60);
const _bluezCleanupTimeout = Duration(seconds: 3);

/// Answers BlueZ pairing requests with a fixed PIN.
class _PinAgent extends BlueZAgent {
  _PinAgent(this.pin);

  final String pin;

  @override
  Future<BlueZAgentPasskeyResponse> requestPasskey(BlueZDevice device) async {
    final passkey = int.tryParse(pin);
    return passkey == null
        ? BlueZAgentPasskeyResponse.rejected()
        : BlueZAgentPasskeyResponse.success(passkey);
  }

  @override
  Future<BlueZAgentPinCodeResponse> requestPinCode(BlueZDevice device) async =>
      BlueZAgentPinCodeResponse.success(pin);

  @override
  Future<BlueZAgentResponse> requestConfirmation(
    BlueZDevice device,
    int passkey,
  ) async => BlueZAgentResponse.success();

  @override
  Future<BlueZAgentResponse> requestAuthorization(BlueZDevice device) async =>
      BlueZAgentResponse.success();
}

BlueZDevice? _find(BlueZClient client, String address) {
  final target = address.toUpperCase();
  for (final d in client.devices) {
    if (d.address.toUpperCase() == target) return d;
  }
  return null;
}

/// Pairs with [address] unless already paired. Throws
/// [MeshCorePairingException] when the PIN is rejected.
Future<void> meshCoreLinuxPair(String address, String pin) async {
  final client = BlueZClient();
  var agentRegistered = false;
  try {
    await client.connect().timeout(
      _bluezConnectTimeout,
      onTimeout: () => throw const TimeoutException('连接 BlueZ 超时。'),
    );
    final device = _find(client, address);
    // Unknown to BlueZ (not scanned yet) or already bonded: let the GATT
    // connection proceed; BlueZ pairs on demand if needed.
    if (device == null || device.paired) return;
    if (pin.isNotEmpty) {
      // registerAgent exports a local D-Bus object before its BlueZ call
      // completes, so cleanup must run even if that call times out.
      agentRegistered = true;
      await client
          .registerAgent(
            _PinAgent(pin),
            capability: BlueZAgentCapability.keyboardOnly,
          )
          .timeout(
            _bluezAgentTimeout,
            onTimeout: () => throw const TimeoutException('注册蓝牙配对代理超时。'),
          );
      try {
        await client
            .requestDefaultAgent()
            .timeout(
              _bluezAgentTimeout,
              onTimeout: () => throw const TimeoutException('设置蓝牙配对代理超时。'),
            );
      } catch (_) {
        // Another default agent is fine; BlueZ still asks the registering one.
      }
    }
    await device.pair().timeout(_bluezPairTimeout);
  } on BlueZAuthenticationFailedException {
    throw const MeshCorePairingException(
      'MeshCore 配对失败，请检查设备屏幕上显示的 PIN。',
    );
  } on BlueZAuthenticationRejectedException {
    throw const MeshCorePairingException(
      'MeshCore 配对失败，请检查设备屏幕上显示的 PIN。',
    );
  } on BlueZAuthenticationCanceledException {
    throw const MeshCorePairingException('已取消 MeshCore 配对。');
  } on TimeoutException catch (error) {
    // BlueZ may still be pairing after the local deadline. Ask it to cancel
    // before closing this D-Bus client so a late reply cannot leave stale work.
    final device = _find(client, address);
    if (device != null) {
      try {
        await device.cancelPairing().timeout(_bluezCleanupTimeout);
      } catch (_) {}
    }
    throw MeshCoreException(error.message ?? 'MeshCore 蓝牙配对超时。');
  } on BlueZAlreadyExistsException {
    // Already paired.
  } finally {
    if (agentRegistered) {
      try {
        await client.unregisterAgent().timeout(_bluezCleanupTimeout);
      } catch (_) {}
    }
    try {
      await client.close().timeout(_bluezCleanupTimeout);
    } catch (_) {}
  }
}

/// Removes the bond with [address] so the next connection pairs again.
Future<bool> meshCoreLinuxForget(String address) async {
  final client = BlueZClient();
  try {
    await client.connect().timeout(_bluezConnectTimeout);
    final device = _find(client, address);
    if (device == null) return false;
    await device.adapter.removeDevice(device).timeout(_bluezAgentTimeout);
    return true;
  } catch (_) {
    return false;
  } finally {
    try {
      await client.close().timeout(_bluezCleanupTimeout);
    } catch (_) {}
  }
}
