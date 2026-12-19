import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/meshcore/meshcore_manager.dart'
    show meshCoreDeviceId;
import 'package:htcommander/meshcore/meshcore_web_mirror.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';

void main() {
  test('retains the snapshot, updates and clears before the tab opens', () {
    final mirror = MeshCoreWebMirror(DataBrokerClient());
    addTearDown(DataBroker.reset);

    void receive(String name, Object? data) =>
        mirror.receive(jsonEncode({'name': name, 'data': data}));
    Map<String, Object> message(int id, String peer, String text) => {
      'radioKey': 'radio-a',
      'id': id,
      'kind': 'user',
      'peer': peer,
      'text': text,
    };

    final saved = message(1, 'peer-1', 'Saved');
    final live = message(2, 'peer-2', 'Live');
    final delivered = {...live, 'state': 'delivered'};
    receive('MeshCoreState', {'radioKey': 'radio-a', 'state': 'connected'});
    receive('MeshCoreMessageList', {
      'radioKey': 'radio-a',
      'messages': [saved],
    });
    receive('MeshCoreMessage', live);
    receive('MeshCoreMessage', delivered);
    receive('MeshCoreMessagesCleared', {
      'radioKey': 'radio-a',
      'kind': 'user',
      'peer': 'peer-1',
    });

    final snapshots = <Object?>[];
    final tab = DataBrokerClient()
      ..subscribe(
        deviceId: meshCoreDeviceId,
        name: 'MeshCoreMessageList',
        callback: (_, _, data) => snapshots.add(data),
      );
    addTearDown(tab.dispose);
    void request() => tab.dispatch(
      deviceId: meshCoreDeviceId,
      name: 'RequestMeshCoreMessages',
      data: null,
      store: false,
    );
    request();
    expect(snapshots.single, {
      'radioKey': 'radio-a',
      'messages': [delivered],
    });

    receive('MeshCoreState', {'radioKey': 'radio-b', 'state': 'connected'});
    receive('MeshCoreMessage', saved);
    request();
    expect(snapshots.last, {'radioKey': 'radio-b', 'messages': []});

    final results = <Object?>[];
    tab.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreResult',
      callback: (_, _, data) => results.add(data),
    );
    const result = {'requestId': 'r1', 'ok': true, 'radioKey': 'radio-b'};
    receive('MeshCoreResult', result);
    expect(results.single, result);
  });
}
