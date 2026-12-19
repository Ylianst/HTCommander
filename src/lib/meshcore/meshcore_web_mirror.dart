import 'dart:convert';

import '../services/data_broker_client.dart';
import '../services/host_bridge.dart';
import 'meshcore_manager.dart' show meshCoreDeviceId;
import 'meshcore_message.dart';

/// Retains the hosted browser's recent messages even when the tab isn't open.
class MeshCoreWebMirror {
  MeshCoreWebMirror(this._broker) {
    _broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'RequestMeshCoreMessages',
      callback: (_, _, _) => _publishMessages(),
    );
  }

  final DataBrokerClient _broker;
  final _messages = <int, Map<String, dynamic>>{};
  String _radioKey = '';

  void _publishMessages() {
    _broker.dispatch(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreMessageList',
      data: {'radioKey': _radioKey, 'messages': _messages.values.toList()},
      store: false,
    );
  }

  void receive(String json) {
    try {
      final frame = jsonDecode(json);
      if (frame is! Map<String, dynamic> || frame['name'] is! String) {
        throw const FormatException('Invalid MeshCore frame');
      }
      final name = frame['name'] as String;
      final data = frame['data'];
      if (HostBridge.meshCoreStateValues.contains(name)) {
        if (name == 'MeshCoreState') {
          final key = data is Map ? data['radioKey'] : '';
          if (key is! String) {
            throw const FormatException('Invalid MeshCore radio identity');
          }
          if (key != _radioKey) {
            _radioKey = key;
            _messages.clear();
          }
        }
        _broker.dispatch(deviceId: meshCoreDeviceId, name: name, data: data);
        return;
      }
      if (name == 'MeshCoreResult') {
        if (data is! Map<String, dynamic>) {
          throw const FormatException('Invalid MeshCore result');
        }
        _broker.dispatch(
          deviceId: meshCoreDeviceId,
          name: name,
          data: data,
          store: false,
        );
        return;
      }
      if (!HostBridge.meshCoreMessageEvents.contains(name) ||
          data is! Map<String, dynamic>) {
        throw const FormatException('Invalid MeshCore event');
      }
      if (data['radioKey'] != _radioKey) return;
      switch (name) {
        case 'MeshCoreMessageList':
          final messages = data['messages'];
          if (messages is! List) {
            throw const FormatException('Invalid MeshCore message list');
          }
          _messages
            ..clear()
            ..addEntries(
              messages
                  .whereType<Map<String, dynamic>>()
                  .where((m) => m['radioKey'] == _radioKey && m['id'] is int)
                  .map((m) => MapEntry(m['id'] as int, m)),
            );
          _publishMessages();
          return;
        case 'MeshCoreMessage':
          final id = data['id'];
          if (id is! int) {
            throw const FormatException('Invalid MeshCore message ID');
          }
          _messages[id] = data;
          if (_messages.length > meshCoreRecentMessageLimit) {
            _messages.remove(_messages.keys.first);
          }
        case 'MeshCoreMessagesCleared':
          final kind = data['kind'];
          final peer = data['peer'];
          _messages.removeWhere(
            (_, m) =>
                kind == null ||
                peer == null ||
                (m['kind'] == kind && m['peer'] == peer),
          );
      }
      _broker.dispatch(
        deviceId: meshCoreDeviceId,
        name: name,
        data: data,
        store: false,
      );
    } on FormatException catch (error) {
      _broker.logError(
        '[Hosted Web] Could not sync MeshCore: ${error.message}',
      );
    }
  }
}
