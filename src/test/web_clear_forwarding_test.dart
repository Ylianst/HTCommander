import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/aprs/aprs_conversation.dart';
import 'package:htcommander/aprs/aprs_events.dart';
import 'package:htcommander/aprs/aprs_outbox.dart';
import 'package:htcommander/aprs/aprs_link_policy.dart';
import 'package:htcommander/aprsis/tnc2_codec.dart';
import 'package:htcommander/handlers/aprs_observation_handler.dart';
import 'package:htcommander/meshcore/meshcore_manager.dart'
    show meshCoreDeviceId;
import 'package:htcommander/radio/tnc_data_fragment.dart';
import 'package:htcommander/satellite/satellite_models.dart';
import 'package:htcommander/services/aprs_observation_store.dart';
import 'package:htcommander/handlers/aprs_handler.dart';
import 'package:htcommander/radio/radio.dart';
import 'package:htcommander/handlers/web_server_handler.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/services/host_bridge.dart';
import 'package:htcommander/handlers/comms_handler.dart';
import 'package:htcommander/services/db/app_database_io.dart';
import 'package:htcommander/services/stored_chat_history.dart';
import 'helpers/web_server_test_client.dart';

const String _testWebPassword = 'test-web-access-password';

/// Picks a free local TCP port.
Future<int> _freePort() async {
  final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final port = socket.port;
  await socket.close();
  return port;
}

void main() {
  late WebServerHandler handler;
  late DataBrokerClient listener;
  late WebSocket socket;
  final received = <(String, Object?)>[];
  final messages = <String>[];

  setUp(() async {
    received.clear();
    messages.clear();
    final port = await _freePort();
    DataBroker.dispatch(deviceId: 0, name: 'webServerPort', data: port);
    DataBroker.dispatch(deviceId: 0, name: 'AllowTransmit', data: 0);
    DataBroker.dispatch(
      deviceId: 0,
      name: 'webServerPassword',
      data: _testWebPassword,
    );
    DataBroker.dispatch(deviceId: 0, name: 'webServerEnabled', data: 1);
    handler = WebServerHandler()..init();

    listener = DataBrokerClient();
    for (final name in [...HostBridge.forwardedClearEvents, 'ClearPackets']) {
      listener.subscribe(
        deviceId: 1,
        name: name,
        callback: (_, n, data) => received.add((n, data)),
      );
    }

    // The server binds asynchronously; retry until it accepts connections.
    for (var i = 0; ; i++) {
      try {
        final cookie = await loginWebServerForTest(port, _testWebPassword);
        socket = await WebSocket.connect(
          'ws://127.0.0.1:$port/websocket.aspx',
          headers: {'cookie': cookie},
        );
        break;
      } catch (_) {
        if (i > 50) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    }
    // Drain the host's on-connect snapshot messages.
    socket.listen((message) {
      if (message is String) messages.add(message);
    });
  });

  tearDown(() async {
    await socket.close();
    listener.dispose();
    handler.dispose();
    DataBroker.dispatch(deviceId: 0, name: 'webServerEnabled', data: 0);
  });

  Future<void> waitForEvents(int count) async {
    for (var i = 0; i < 100 && received.length < count; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  test('keeps satellite tracking updates out of the settings stream', () async {
    bool hasSetting(String name) => messages.any(
      (m) => m.startsWith('setting:') && m.contains('"name":"$name"'),
    );
    bool hasSnapshot() => messages.any((m) => m.startsWith('settings:'));
    for (var i = 0; i < 100 && !hasSnapshot(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(hasSnapshot(), isTrue);
    final catalog = [
      SatelliteInfo(
        tle: const SatelliteTle(
          name: 'Desktop test satellite',
          noradId: -17,
          line1: '',
          line2: '',
        ),
        isStatic: true,
      ),
    ];
    final utc = DateTime.utc(2026, 12, 19, 7, 3, 42, 170);
    final tick = [
      ('SatelliteCatalog', catalog),
      ('SatelliteUtc', utc),
      ('SatellitePositions', [catalog.single.staticPosition(utc)]),
      ('SatelliteObserverLocation', {'lat': 10.0, 'lon': 20.0, 'altM': 30.0}),
    ];
    for (final (name, data) in tick) {
      listener.dispatch(deviceId: 0, name: name, data: data, store: false);
    }
    // A real setting acts as an ordered marker after the live updates.
    listener.dispatch(deviceId: 0, name: 'SatelliteShowGlobe', data: 1);
    for (var i = 0; i < 100 && !hasSetting('SatelliteShowGlobe'); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(hasSetting('SatelliteShowGlobe'), isTrue);
    final frames = <String, Object?>{};
    for (final message in messages) {
      if (!message.startsWith(HostBridge.satellitePrefix)) continue;
      final frame = jsonDecode(
        message.substring(HostBridge.satellitePrefix.length),
      ) as Map<String, dynamic>;
      frames[frame['name'] as String] = frame['data'];
    }
    expect(frames['SatelliteCatalog'], [catalog.single.toJson()]);
    expect(frames['SatelliteUtc'], utc.millisecondsSinceEpoch);
    expect(frames['SatelliteObserverLocation'], tick.last.$2);
    for (final (name, _) in tick) {
      expect(hasSetting(name), isFalse, reason: '$name is not a setting');
    }
  });

  test(
    'mirrors MeshCore snapshots and live events without a shared HT radio',
    () async {
      Map<String, Object?> decode(String frame) =>
          jsonDecode(frame.substring(HostBridge.meshCorePrefix.length))
              as Map<String, Object?>;
      bool isMeshCore(Object? frame) =>
          frame is String && frame.startsWith(HostBridge.meshCorePrefix);
      Future<void> waitForFrame(String name) async {
        bool seen() => messages
            .where(isMeshCore)
            .map(decode)
            .any((m) => m['name'] == name);
        for (var i = 0; i < 100 && !seen(); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        expect(seen(), isTrue, reason: 'Missing $name frame');
      }

      void publish(String name, Object? data, {bool store = true}) {
        listener.dispatch(
          deviceId: meshCoreDeviceId,
          name: name,
          data: data,
          store: store,
        );
      }

      await waitForFrame('MeshCoreUnread');
      messages.clear();

      const saved = {'radioKey': 'companion', 'id': 42, 'text': 'Earlier'};
      publish('MeshCoreState', {
        'radioKey': 'companion',
        'state': 'connected',
        'deviceId': 'local-device-id',
      });
      publish('MeshCoreChannels', [
        {
          'key': 'channel-hash',
          'name': 'Group',
          'secret': 'private-channel-secret',
        },
      ]);
      listener.subscribe(
        deviceId: meshCoreDeviceId,
        name: 'RequestMeshCoreMessages',
        callback: (_, _, _) => publish('MeshCoreMessageList', {
          'radioKey': 'companion',
          'messages': [saved],
        }, store: false),
      );

      final port = DataBroker.getValue<int>(0, 'webServerPort')!;
      final second = await WebSocket.connect(
        'ws://127.0.0.1:$port/websocket.aspx',
        headers: {
          'cookie': await loginWebServerForTest(port, _testWebPassword),
        },
      );
      addTearDown(second.close);
      final byName = <Object?, Object?>{};
      await second
          .where(isMeshCore)
          .cast<String>()
          .map(decode)
          .firstWhere((entry) {
            byName[entry['name']] = entry['data'];
            return entry['name'] == 'MeshCoreMessageList';
          })
          .timeout(const Duration(seconds: 5));
      expect(byName['MeshCoreState'], {
        'radioKey': 'companion',
        'state': 'connected',
      });
      expect(byName['MeshCoreChannels'], [
        {'key': 'channel-hash', 'name': 'Group'},
      ]);
      expect(byName['MeshCoreMessageList'], {
        'radioKey': 'companion',
        'messages': [saved],
      });

      const live = {'radioKey': 'companion', 'id': 43, 'text': 'Live'};
      publish('MeshCoreSend', {'text': 'not a mirror event'}, store: false);
      publish('MeshCoreMessage', live, store: false);
      publish('MeshCoreMessagesCleared', {
        'radioKey': 'companion',
      }, store: false);
      await waitForFrame('MeshCoreMessagesCleared');
      final updates = {
        for (final entry in messages.where(isMeshCore).map(decode))
          entry['name']: entry['data'],
      };
      expect(updates['MeshCoreMessage'], live);
      expect(updates['MeshCoreMessagesCleared'], {'radioKey': 'companion'});
      expect(updates, isNot(contains('MeshCoreSend')));
      expect(updates, isNot(contains('MeshCoreMessageList')));
    },
  );

  test(
    'relays browser MeshCore text sends and returns only that browser result',
    () async {
      final sends = <(String, Map)>[];
      listener.subscribeMultiple(
        deviceId: meshCoreDeviceId,
        names: const [
          'MeshCoreSendDirect',
          'MeshCoreSendGroup',
          'MeshCoreConnect',
        ],
        callback: (_, name, data) => sends.add((name, data as Map)),
      );
      String request(String op, {String text = 'Hi 👋🏽 73'}) =>
          '${HostBridge.meshCoreSendPrefix}${jsonEncode({'op': op, 'peer': 'abcd', 'text': text, 'radioKey': 'companion', 'requestId': 'browser-1'})}';

      socket.add(request('MeshCoreConnect'));
      socket.add(request('MeshCoreSendGroup'));
      for (var i = 0; i < 100 && sends.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(sends.single.$1, 'MeshCoreSendGroup');
      final forwarded = sends.single.$2;
      expect(forwarded['text'], 'Hi 👋🏽 73');
      expect(forwarded['peer'], 'abcd');
      expect(forwarded['radioKey'], 'companion');
      expect(forwarded['requestId'], isNot('browser-1'));

      messages.clear();
      final port = DataBroker.getValue<int>(0, 'webServerPort')!;
      final other = await WebSocket.connect(
        'ws://127.0.0.1:$port/websocket.aspx',
        headers: {
          'cookie': await loginWebServerForTest(port, _testWebPassword),
        },
      );
      addTearDown(other.close);
      final otherResults = <String>[];
      other.listen((m) {
        if (m is String && m.contains('"MeshCoreResult"')) otherResults.add(m);
      });
      listener.dispatch(
        deviceId: meshCoreDeviceId,
        name: 'MeshCoreResult',
        data: {
          'op': 'sendGroup',
          'ok': true,
          'error': null,
          'requestId': forwarded['requestId'],
          'radioKey': 'companion',
        },
        store: false,
      );
      bool isResult(String m) =>
          m.startsWith(HostBridge.meshCorePrefix) &&
          m.contains('"MeshCoreResult"');
      for (var i = 0; i < 100 && !messages.any(isResult); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      final result =
          jsonDecode(
                messages
                    .firstWhere(isResult)
                    .substring(HostBridge.meshCorePrefix.length),
              )
              as Map;
      expect(result['data'], containsPair('requestId', 'browser-1'));
      expect(result['data'], containsPair('ok', true));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(otherResults, isEmpty);

      messages.clear();
      socket.add(request('MeshCoreSendDirect', text: '   '));
      for (var i = 0; i < 100 && !messages.any(isResult); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(messages.firstWhere(isResult), contains('"ok":false'));
      expect(sends, hasLength(1));
    },
  );

  test('re-dispatches browser clears on the host', () async {
    socket.add('clear:{"event":"ClearVoiceText"}');
    socket.add('clear:{"event":"ClearAprsPackets"}');
    socket.add('clear:{"event":"$clearAprsConversationEvent","peer":"W1AW-9"}');
    await waitForEvents(3);

    expect(received.map((e) => e.$1), [
      'ClearVoiceText',
      'ClearAprsPackets',
      clearAprsConversationEvent,
    ]);
    expect(received[0].$2, isNull);
    expect(received[2].$2, {'peer': 'W1AW-9'});
  });

  test('ignores events that are not forwardable clears', () async {
    socket.add('clear:{"event":"ClearPackets"}');
    socket.add('clear:not json');
    socket.add('clear:{"event":"ClearVoiceText"}');
    await waitForEvents(1);
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(received.map((e) => e.$1), ['ClearVoiceText']);
  });

  test(
    'remote cannot enable host transmit or send RF data while disabled',
    () async {
      messages.clear();
      listener.dispatch(
        deviceId: 1,
        name: 'ConnectedRadios',
        data: [
          {'DeviceId': 42},
        ],
      );
      final rawFrames = <Uint8List>[];
      listener.subscribe(
        deviceId: 42,
        name: 'SendRawCommand',
        callback: (_, _, data) {
          if (data is Uint8List) rawFrames.add(data);
        },
      );

      final frame = Uint8List.fromList([0, 2, 0, 31, 1, 2]);
      socket.add(frame);
      const blockedFrameMessage =
          'log:The host does not allow remote RF transmission; RF data was not sent.';
      for (
        var i = 0;
        i < 100 && !messages.contains(blockedFrameMessage);
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(rawFrames, isEmpty);
      expect(messages, contains(blockedFrameMessage));

      socket.add(
        'setsetting:${jsonEncode({'name': 'AllowTransmit', 'value': 1})}',
      );
      for (
        var i = 0;
        i < 100 &&
            !messages.any(
              (m) =>
                  m.startsWith('setting:') &&
                  m.contains('"name":"AllowTransmit"') &&
                  m.contains('"value":0'),
            );
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(DataBroker.getValue<int>(0, 'AllowTransmit', 0), 0);

      final aprsRequests = <AprsSendMessageData>[];
      listener.subscribe(
        deviceId: 1,
        name: 'SendAprsMessage',
        callback: (_, _, data) {
          if (data is AprsSendMessageData) aprsRequests.add(data);
        },
      );
      socket.add(
        'aprsop:${jsonEncode({
          'op': 'SendAprsMessage',
          'message': AprsSendMessageData(
            destination: 'W1AW',
            message: 'test',
            radioDeviceId: 42,
            policy: AprsLinkPolicy.both,
          ).toJson(),
        })}',
      );
      for (
        var i = 0;
        i < 100 &&
            !messages.any(
              (m) =>
                  m.startsWith('aprserror:') &&
                  m.contains('The host does not allow remote RF transmission'),
            );
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(aprsRequests, isEmpty);
      expect(
        messages.any(
          (m) =>
              m.startsWith('aprserror:') && m.contains('The host does not allow remote RF transmission'),
        ),
        isTrue,
      );

      socket.add(
        'aprsop:${jsonEncode({
          'op': 'SendAprsMessage',
          'message': AprsSendMessageData(
            destination: 'W1AW',
            message: 'internet-only',
            radioDeviceId: 42,
            policy: AprsLinkPolicy.internetOnly,
          ).toJson(),
        })}',
      );
      for (var i = 0; i < 100 && aprsRequests.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(aprsRequests.single.radioDeviceId, -1);
      expect(aprsRequests.single.policy, AprsLinkPolicy.internetOnly);

      DataBroker.dispatch(deviceId: 0, name: 'AllowTransmit', data: 1);
      socket.add(frame);
      for (var i = 0; i < 100 && rawFrames.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(rawFrames, hasLength(1));
      expect(rawFrames.single, frame);
    },
  );

  test(
    'host preserves policies and only requires a shared radio for RF requests',
    () async {
      DataBroker.dispatch(deviceId: 0, name: 'AllowTransmit', data: 1);
      listener.dispatch(deviceId: 1, name: 'ConnectedRadios', data: []);
      addTearDown(() {
        DataBroker.clearDevice(42);
        listener.dispatch(deviceId: 1, name: 'ConnectedRadios', data: []);
      });
      final requests = <AprsSendMessageData>[];
      listener.subscribe(
        deviceId: 1,
        name: 'SendAprsMessage',
        callback: (_, _, data) {
          if (data is AprsSendMessageData) requests.add(data);
        },
      );
      void send(AprsLinkPolicy policy, int radio) => socket.add(
        'aprsop:${jsonEncode({'op': 'SendAprsMessage', 'message': AprsSendMessageData(destination: 'W1AW', message: 'policy', radioDeviceId: radio, policy: policy).toJson()})}',
      );
      send(AprsLinkPolicy.internetOnly, 1);
      for (var i = 0; i < 100 && requests.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(requests.single.radioDeviceId, -1);
      expect(requests.single.policy, AprsLinkPolicy.internetOnly);
      send(AprsLinkPolicy.rfOnly, 1);
      for (
        var i = 0;
        i < 100 && !messages.any((m) => m.startsWith('aprserror:'));
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(
        messages.any((m) => m.contains('No shared radio is available')),
        isTrue,
      );
      expect(requests, hasLength(1));
      listener.dispatch(
        deviceId: 1,
        name: 'ConnectedRadios',
        data: [
          {'DeviceId': 42},
        ],
      );
      send(AprsLinkPolicy.both, 1);
      for (var i = 0; i < 100 && requests.length < 2; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(requests.last.radioDeviceId, 42);
      expect(requests.last.policy, AprsLinkPolicy.both);
    },
  );

  test(
    'host broadcasts its bounded observation journal without another archive owner',
    () async {
      await AppDatabase.openInMemory();
      final observations = AprsObservationHandler()..init();
      addTearDown(() async {
        observations.dispose();
        await observations.ready;
        await AppDatabase.close();
      });
      await observations.ready;
      for (final radio in [42, 43]) {
        listener.dispatch(
          deviceId: radio,
          name: 'DataFrame',
          data: TncDataFragment(
            finalFragment: true,
            fragmentId: 0,
            data: Tnc2Codec.decode('W1AW>APRS:>hello')!.toByteArray(),
            channelId: 7,
            regionId: 0,
            channelName: 'APRS',
            incoming: true,
            radioMac: 'radio-$radio',
            radioDeviceId: radio,
          ),
          store: false,
        );
      }
      await observations.ready;
      socket.add('aprsop:{"op":"RequestAprsObservations"}');
      for (var i = 0; i < 100; i++) {
        if (messages
            .where((m) => m.startsWith('aprsobservations:'))
            .any(
              (m) =>
                  (jsonDecode(m.substring('aprsobservations:'.length)) as List)
                      .length ==
                  2,
            )) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      final saved =
          jsonDecode(
                messages
                    .lastWhere((m) => m.startsWith('aprsobservations:'))
                    .substring('aprsobservations:'.length),
              )
              as List;
      expect(saved, hasLength(2));
      expect(saved.map((o) => o['radioMac']), ['radio-42', 'radio-43']);
      expect(await AprsObservationStore().load(), hasLength(2));
    },
  );

  test(
    'host owns browser APRS submissions, outbox snapshots and stop actions',
    () async {
      await AppDatabase.openInMemory();
      var now = DateTime(2026);
      final aprs = AprsHandler(clock: () => now);
      addTearDown(() async {
        aprs.dispose();
        await aprs.ready;
        await AppDatabase.close();
        DataBroker.clearDevice(42);
        DataBroker.dispatch(deviceId: 1, name: 'ConnectedRadios', data: []);
      });
      listener.dispatch(deviceId: 0, name: 'CallSign', data: 'N0CALL');
      listener.dispatch(deviceId: 0, name: 'StationId', data: 7);
      listener.dispatch(
        deviceId: 1,
        name: 'ConnectedRadios',
        data: [
          {'DeviceId': 42},
        ],
      );
      listener.dispatch(
        deviceId: 42,
        name: 'Channels',
        data: [
          {'channelId': 7, 'name': 'APRS'},
        ],
      );
      final requests = <AprsSendMessageData>[];
      final rf = <TransmitDataFrameData>[];
      listener.subscribe(
        deviceId: 1,
        name: 'SendAprsMessage',
        callback: (_, _, data) {
          if (data is AprsSendMessageData) requests.add(data);
        },
      );
      listener.subscribe(
        deviceId: 42,
        name: 'TransmitDataFrame',
        callback: (_, _, data) {
          if (data is TransmitDataFrameData) rf.add(data);
        },
      );
      aprs.init();
      await aprs.ready;
      // This test explicitly exercises the host-authorized RF route. The fake
      // WebSocket and DataBroker keep it isolated from any physical radio.
      listener.dispatch(deviceId: 0, name: 'AllowTransmit', data: 1);
      socket.add(
        'aprsop:${jsonEncode({
          'op': 'SendAprsMessage',
          'message': {'destination': 'W1AW', 'message': 'Hello', 'radioDeviceId': 1},
        })}',
      );
      for (
        var i = 0;
        i < 100 && !messages.any((m) => m.startsWith('aprsqueued:'));
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      await aprs.ready;
      expect(requests.single.radioDeviceId, 42);
      expect(rf, hasLength(1));
      expect(aprs.outgoingMessages, hasLength(1));
      final snapshot =
          jsonDecode(
                messages
                    .lastWhere((m) => m.startsWith('aprsoutbox:'))
                    .substring('aprsoutbox:'.length),
              )
              as List;
      expect(snapshot.single['id'], aprs.outgoingMessages.single.id);
      socket.add(
        'aprsop:${jsonEncode({'op': 'StopAprsMessage', 'id': aprs.outgoingMessages.single.id})}',
      );
      for (
        var i = 0;
        i < 100 && aprs.outgoingMessages.single.state != AprsDelivery.stopped;
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      await aprs.ready;
      expect(aprs.outgoingMessages.single.state, AprsDelivery.stopped);
      now = now.add(const Duration(hours: 1));
      await aprs.processOutbox();
      expect(rf, hasLength(1));
    },
  );

  test(
    'hosted browsers can page stored history without broadcasting it',
    () async {
      final db = await AppDatabase.openInMemory();
      final history = StoredChatHistory()..init();
      DataBroker.addDataHandler('StoredChatHistory', history);
      var broadcasts = 0;
      listener.subscribe(
        deviceId: 1,
        name: 'StoredChatHistoryPage',
        callback: (_, _, _) => broadcasts++,
      );
      addTearDown(() async {
        DataBroker.removeDataHandler('StoredChatHistory');
        history.dispose();
        await AppDatabase.close();
      });
      await db.comms.insert(
        DecodedTextEntry(
          text: 'archived voice',
          time: DateTime(2026),
          isReceived: true,
          encoding: VoiceTextEncodingType.voice,
        ),
      );
      socket.add('storedhistory:{"requestId":"browser","source":"comms"}');
      for (
        var i = 0;
        i < 100 && !messages.any((m) => m.startsWith('storedhistory:'));
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      final page =
          jsonDecode(
                messages
                    .firstWhere((m) => m.startsWith('storedhistory:'))
                    .substring('storedhistory:'.length),
              )
              as Map;
      expect(page['requestId'], 'browser');
      expect(
        ((page['entries'] as List).single['data'] as Map)['text'],
        'archived voice',
      );
      expect(broadcasts, 0);
    },
  );
}
