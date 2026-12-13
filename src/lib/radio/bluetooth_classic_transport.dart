/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:async';
import 'dart:typed_data';

import '../services/bluetooth_classic_macos.dart';
import '../services/data_broker_client.dart';
import 'radio_transport.dart';

/// RadioTransport implementation using Bluetooth Classic (RFCOMM)
/// Uses BluetoothClassicMacOS for native macOS Bluetooth connections
class BluetoothClassicTransport implements RadioTransport {
  static const Duration _connectTimeout = Duration(seconds: 35);
  static const Duration _ioTimeout = Duration(seconds: 7);

  final _stateController = StreamController<TransportState>.broadcast();
  final _dataController = StreamController<Uint8List>.broadcast();
  final _scanController = StreamController<DiscoveredDevice>.broadcast();
  final DataBrokerClient _broker = DataBrokerClient();

  TransportState _state = TransportState.disconnected;
  DiscoveredDevice? _connectedDevice;
  String? _connectingAddress;
  StreamSubscription<Uint8List>? _dataSubscription;
  StreamSubscription<BluetoothClassicEvent>? _connectionSubscription;

  @override
  TransportState get state => _state;

  @override
  Stream<TransportState> get stateStream => _stateController.stream;

  @override
  Stream<Uint8List> get dataStream => _dataController.stream;

  @override
  Stream<DiscoveredDevice> get scanStream => _scanController.stream;

  @override
  DiscoveredDevice? get connectedDevice => _connectedDevice;

  void _logInfo(String msg) {
    _broker.logInfo('[BT-Classic] $msg');
  }

  void _logError(String msg) {
    _broker.logError('[BT-Classic] $msg');
  }

  BluetoothClassicTransport() {
    // Listen for connection events from native layer
    _connectionSubscription = BluetoothClassicMacOS.instance.connectionEvents
        .listen((event) {
          final eventAddress = event.address.toUpperCase().replaceAll('-', ':');
          final connectedAddress = _connectedDevice?.id
              .toUpperCase()
              .replaceAll('-', ':');

          if (connectedAddress == eventAddress) {
            if (event.type == BluetoothClassicEventType.disconnected) {
              _logInfo(
                '原生断开事件与当前传输设备匹配：$eventAddress',
              );
              _updateState(TransportState.disconnected);
              _connectedDevice = null;
              _dataSubscription?.cancel();
              _dataSubscription = null;
            }
          }
        });
  }

  @override
  Future<void> startScan({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    // For Bluetooth Classic, we return paired/bonded devices
    // No actual scanning is needed
    try {
      final devices = await BluetoothClassicMacOS.instance
          .findCompatibleDevices()
          .timeout(timeout);
      for (final device in devices) {
        _scanController.add(
          DiscoveredDevice(
            id: device.address,
            name: device.name,
            type: BluetoothType.classic,
            rssi: 0,
          ),
        );
      }
    } catch (e) {
      _logError('枚举已配对的蓝牙经典设备失败：$e');
    }
  }

  @override
  Future<void> stopScan() async {
    // No-op for Bluetooth Classic - we don't do active scanning
  }

  @override
  Future<bool> connect(DiscoveredDevice device) async {
    if (_state == TransportState.connected ||
        _state == TransportState.connecting) {
      _logInfo('忽略设备 ${device.id} 的连接请求；当前状态=${_state.name}');
      return false;
    }

    _updateState(TransportState.connecting);
    _connectingAddress = device.id;

    try {
      final success = await BluetoothClassicMacOS.instance
          .connect(device.id)
          .timeout(_connectTimeout);
      if (_connectingAddress != device.id ||
          _state != TransportState.connecting) {
        if (success) {
          unawaited(BluetoothClassicMacOS.instance.disconnect(device.id));
        }
        return false;
      }

      if (success) {
        _connectedDevice = device;
        _updateState(TransportState.connected);

        // Start listening for data
        _dataSubscription = BluetoothClassicMacOS.instance
            .getDataStream(device.id)
            .listen(
              (data) {
                _dataController.add(data);
              },
              onError: (error) {
                _logError('蓝牙经典连接 ${device.id} 接收流错误：$error');
              },
            );

        return true;
      } else {
        _logError('蓝牙经典连接 ${device.id} 连接失败');
        _updateState(TransportState.disconnected);
        return false;
      }
    } catch (e) {
      _logError('蓝牙经典连接 ${device.id} 时发生异常：$e');
      _updateState(TransportState.disconnected);
      return false;
    } finally {
      if (_connectingAddress == device.id) _connectingAddress = null;
    }
  }

  @override
  Future<void> disconnect() async {
    final deviceId = _connectedDevice?.id ?? _connectingAddress;
    if (deviceId == null) return;

    _logInfo('正在断开设备 $deviceId');

    _updateState(TransportState.disconnecting);

    try {
      await BluetoothClassicMacOS.instance.disconnect(deviceId).timeout(
        _ioTimeout,
      );
    } catch (e) {
      _logError('断开设备 $deviceId 时出错：$e');
    }

    _dataSubscription?.cancel();
    _dataSubscription = null;
    _connectedDevice = null;
    _connectingAddress = null;
    _updateState(TransportState.disconnected);
  }

  @override
  Future<bool> send(Uint8List data) async {
    if (_state != TransportState.connected || _connectedDevice == null) {
      _logError(
        '蓝牙发送被拒绝：状态=${_state.name}，设备=${_connectedDevice?.id ?? '无'}，'
        'len=${data.length}',
      );
      return false;
    }

    try {
      final result = await BluetoothClassicMacOS.instance.send(
        _connectedDevice!.id,
        data,
      ).timeout(_ioTimeout);
      if (!result) _logError('蓝牙经典写入失败或远端未确认本帧。');
      return result;
    } catch (e) {
      _logError('向设备 ${_connectedDevice!.id} 发送数据时发生异常：$e');
      return false;
    }
  }

  @override
  Future<int> requestMtu(int mtu) async {
    // Bluetooth Classic RFCOMM doesn't have MTU negotiation like BLE
    // Return a reasonable default for serial communication
    return 512;
  }

  void _updateState(TransportState newState) {
    if (_state != newState) {
      _state = newState;
      _stateController.add(newState);
    }
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    _connectionSubscription?.cancel();
    _broker.dispose();
    await _stateController.close();
    await _dataController.close();
    await _scanController.close();
  }
}
