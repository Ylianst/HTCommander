import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/dialogs/meshcore_dialogs.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/meshcore/meshcore_client.dart';
import 'package:htcommander/meshcore/meshcore_manager.dart';
import 'package:htcommander/meshcore/meshcore_message.dart';
import 'package:htcommander/meshcore/meshcore_protocol.dart';
import 'package:htcommander/meshcore/meshcore_reaction.dart';
import 'package:htcommander/meshcore/meshcore_tools.dart';
import 'package:htcommander/models/station_info.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/services/db/app_database_io.dart';
import 'package:shared_preferences/shared_preferences.dart';

Uint8List _key(int seed) =>
    Uint8List.fromList(List.generate(32, (i) => seed + i));
List<int> _u32(int value) =>
    (Uint8List(4)..buffer.asByteData().setUint32(0, value, Endian.little));
List<int> _fixed(String value, int size) {
  final bytes = utf8.encode(value);
  return [...bytes, ...List.filled(size - bytes.length, 0)];
}

List<int> _groupRx(
  List<int> payload, {
  List<int> path = const [0x42],
  int width = 1,
  int route = 1,
  int type = 5,
}) => [
  MeshCorePush.logRxData,
  40,
  0xb0,
  (type << 2) | route,
  if (route == 0 || route == 3) ...[1, 2, 3, 4],
  ((width - 1) << 6) | (path.length ~/ width),
  ...path,
  ...payload,
];

List<int> _directRx(int seed, int timestamp, String text) => [
  MeshCoreResp.contactMsgRecv,
  ..._key(seed).take(6),
  0x42,
  MeshCoreTxtType.plain,
  ..._u32(timestamp),
  ...utf8.encode(text),
];

List<int> _channelTextRx(int timestamp, String text) => [
  MeshCoreResp.channelMsgRecv,
  0,
  1,
  MeshCoreTxtType.plain,
  ..._u32(timestamp),
  ...utf8.encode(text),
];

class _Radio implements MeshCoreTransport {
  _Radio(this.seed) {
    for (var i = 1; i <= 6; i++) {
      final contact = MeshCoreContact(
        publicKey: _key(i),
        type: MeshCoreAdvType.chat,
        name: 'Peer $i',
        outPathLen: 0x42,
        outPath: Uint8List.fromList([
          0xaa,
          0xbb,
          0xcc,
          0xdd,
          ...List.filled(60, 0),
        ]),
      );
      contacts[contact.publicKeyHex] = contact;
    }
  }

  final int seed;
  final _frames = StreamController<Uint8List>.broadcast(sync: true);
  final _disconnected = StreamController<void>.broadcast(sync: true);
  final List<Uint8List> sent = [];
  final List<int> ackTags = [];
  final List<List<int>?> pathsUsed = [];
  final List<Uint8List> groupPayloads = [];
  final contacts = <String, MeshCoreContact>{};
  final channelNames = {0: 'Public', 1: ''};
  final channelSecrets = {0: publicChannelSecret(), 1: Uint8List(16)};
  int firmware = 12;
  String name = 'Test radio';
  int frequency = 910525;
  int bandwidth = 125000;
  int sf = 7;
  int cr = 5;
  int txPower = 22;
  int lat = 0;
  int lon = 0;
  int telemetry = 0;
  int locationPolicy = 0;
  int manualAdd = 0;
  bool clientRepeat = false;
  int hashMode = 0;
  int autoAdd = 30;
  bool gps = false;
  int? failSetting;
  bool earlyAck = false;
  bool holdDirect = false;
  bool holdGroup = false;
  bool earlyGroupEcho = false;
  bool failGroup = false;
  bool ignoreChannelRemoval = false;
  bool holdChannels = false;
  bool failContacts = false;
  bool closed = false;
  String? defaultFloodScope;

  String get radioKey => bytesToHex(_key(seed));
  String peer(int seed) => meshCorePeerForKey(bytesToHex(_key(seed)));
  List<Uint8List> get directFrames =>
      sent.where((f) => f[0] == MeshCoreCmd.sendTxtMsg).toList();

  @override
  Stream<Uint8List> get frames => _frames.stream;
  @override
  Stream<void> get disconnected => _disconnected.stream;

  void receive(List<int> frame) => _frames.add(Uint8List.fromList(frame));
  void ack(int tag, {int rtt = 123}) =>
      receive([MeshCorePush.sendConfirmed, ..._u32(tag), ..._u32(rtt)]);
  void replyDirect(int tag) =>
      receive([MeshCoreResp.sent, 0, ..._u32(tag), ..._u32(1000)]);

  @override
  Future<void> sendFrame(Uint8List frame) async {
    if (closed) throw StateError('Transmit on a closed radio');
    sent.add(Uint8List.fromList(frame));
    scheduleMicrotask(() {
      switch (frame[0]) {
        case MeshCoreCmd.deviceQuery:
          receive([
            MeshCoreResp.deviceInfo,
            firmware,
            50,
            2,
            ..._u32(0),
            ..._fixed('2026', 12),
            ..._fixed('Fake companion', 40),
            ..._fixed('1.0', 20),
            clientRepeat ? 1 : 0,
            hashMode,
          ]);
        case MeshCoreCmd.appStart:
          receive([
            MeshCoreResp.selfInfo,
            1,
            txPower,
            22,
            ..._key(seed),
            ..._u32(lat),
            ..._u32(lon),
            0,
            locationPolicy,
            telemetry,
            manualAdd,
            ..._u32(frequency),
            ..._u32(bandwidth),
            sf,
            cr,
            ...utf8.encode(name),
          ]);
        case MeshCoreCmd.getDeviceTime:
          receive([MeshCoreResp.currTime, ..._u32(0)]);
        case MeshCoreCmd.getContacts:
          if (failContacts) {
            receive([MeshCoreResp.err, MeshCoreErr.tableFull]);
            return;
          }
          receive([MeshCoreResp.contactsStart, ..._u32(contacts.length)]);
          for (final c in contacts.values) {
            receive([
              MeshCoreResp.contact,
              ...c.publicKey,
              c.type,
              c.flags,
              c.outPathLen,
              ...c.outPath,
              ..._fixed(c.name, 32),
              ...List.filled(16, 0),
            ]);
          }
          receive([MeshCoreResp.endOfContacts, ..._u32(0)]);
        case MeshCoreCmd.getChannel:
          if (!holdChannels) {
            receive([
              MeshCoreResp.channelInfo,
              frame[1],
              ..._fixed(channelNames[frame[1]]!, 32),
              ...channelSecrets[frame[1]]!,
            ]);
          }
        case MeshCoreCmd.getBattAndStorage:
          receive([
            MeshCoreResp.battAndStorage,
            0xa0,
            0x0f,
            ..._u32(10),
            ..._u32(100),
          ]);
        case MeshCoreCmd.getCustomVars:
          receive([
            MeshCoreResp.customVars,
            ...utf8.encode('gps:${gps ? 1 : 0}'),
            0,
          ]);
        case MeshCoreCmd.getDefaultFloodScope:
          final scope = defaultFloodScope;
          receive(
            scope == null
                ? [MeshCoreResp.defaultFloodScope]
                : [
                    MeshCoreResp.defaultFloodScope,
                    ..._fixed(scope, 31),
                    ...meshCoreRegionKey(scope),
                  ],
          );
        case MeshCoreCmd.setDefaultFloodScope:
          if (frame.length == 1) {
            defaultFloodScope = null;
          } else {
            final name = frame.sublist(1, 32);
            final end = name.indexOf(0);
            defaultFloodScope = utf8.decode(
              name.sublist(0, end < 0 ? name.length : end),
            );
          }
          receive([MeshCoreResp.ok]);
        case MeshCoreCmd.setFloodScopeKey:
          receive([MeshCoreResp.ok]);
        case MeshCoreCmd.setCustomVar:
          gps = utf8.decode(frame.sublist(1, frame.length - 1)) == 'gps=1';
          receive([MeshCoreResp.ok]);
        case MeshCoreCmd.getAutoAddConfig:
          receive([MeshCoreResp.autoAddConfig, autoAdd, 64]);
        case MeshCoreCmd.getStats:
          receive(
            frame[1] == 2
                ? [
                    MeshCoreResp.stats,
                    2,
                    for (var i = 1; i <= 7; i++) ..._u32(i),
                  ]
                : frame[1] == 0
                ? [MeshCoreResp.stats, 0, 0xa0, 0x0f, ..._u32(123)]
                : [
                    MeshCoreResp.stats,
                    1,
                    0x88,
                    0xff,
                    0xb4,
                    0xf8,
                    ..._u32(12),
                    ..._u32(34),
                  ],
          );
        case MeshCoreCmd.sendTelemetryReq:
          receive([
            MeshCorePush.telemetryResponse,
            0,
            ..._key(70).take(6),
            1,
            116,
            1,
            144,
          ]);
          receive([
            MeshCorePush.telemetryResponse,
            0,
            ..._key(seed).take(6),
            1,
            116,
            1,
            144,
          ]);
        case MeshCoreCmd.setAdvertName:
        case MeshCoreCmd.setRadioParams:
        case MeshCoreCmd.setRadioTxPower:
        case MeshCoreCmd.setAdvertLatLon:
        case MeshCoreCmd.setOtherParams:
        case MeshCoreCmd.setAutoAddConfig:
        case MeshCoreCmd.setPathHashMode:
          if (failSetting == frame[0]) {
            receive([MeshCoreResp.err, MeshCoreErr.illegalArg]);
            return;
          }
          final data = ByteData.sublistView(frame);
          switch (frame[0]) {
            case MeshCoreCmd.setAdvertName:
              name = utf8.decode(frame.sublist(1));
            case MeshCoreCmd.setRadioParams:
              frequency = data.getUint32(1, Endian.little);
              bandwidth = data.getUint32(5, Endian.little);
              sf = frame[9];
              cr = frame[10];
            case MeshCoreCmd.setRadioTxPower:
              txPower = frame[1];
            case MeshCoreCmd.setAdvertLatLon:
              lat = data.getInt32(1, Endian.little);
              lon = data.getInt32(5, Endian.little);
            case MeshCoreCmd.setOtherParams:
              manualAdd = frame[1];
              telemetry = frame[2];
              locationPolicy = frame[3];
            case MeshCoreCmd.setAutoAddConfig:
              autoAdd = frame[1];
            case MeshCoreCmd.setPathHashMode:
              hashMode = frame[2];
          }
          receive([MeshCoreResp.ok]);
        case MeshCoreCmd.reboot:
          _disconnected.add(null);
        case MeshCoreCmd.syncNextMessage:
          receive([MeshCoreResp.noMoreMessages]);
        case MeshCoreCmd.sendTxtMsg:
          final prefix = bytesToHex(frame.sublist(7, 13));
          pathsUsed.add(
            contacts.values
                .where((c) => c.prefixHex == prefix)
                .firstOrNull
                ?.pathBytes,
          );
          final tag = ackTags.length + 1;
          ackTags.add(tag);
          if (earlyAck) ack(tag);
          if (!holdDirect) replyDirect(tag);
        case MeshCoreCmd.sendChannelTxtMsg:
          final payload = meshCoreGroupPayload(
            channelSecrets[frame[2]]!,
            name,
            utf8.decode(frame.sublist(7)),
            ByteData.sublistView(frame).getUint32(3, Endian.little),
          );
          groupPayloads.add(payload);
          if (earlyGroupEcho) receive(_groupRx(payload));
          if (failGroup) {
            receive([MeshCoreResp.err, MeshCoreErr.badState]);
          } else if (!holdGroup) {
            receive([MeshCoreResp.ok]);
          }
        case MeshCoreCmd.setDeviceTime:
        case MeshCoreCmd.resetPath:
        case MeshCoreCmd.sendControlData:
        case MeshCoreCmd.shareContact:
        case MeshCoreCmd.importContact:
          receive([MeshCoreResp.ok]);
        case MeshCoreCmd.addUpdateContact:
          final contact = MeshCoreContact.parse(
            Uint8List.fromList([
              MeshCoreResp.contact,
              ...frame.skip(1),
              ..._u32(0),
            ]),
          );
          if (contact == null) throw StateError('Invalid contact command');
          contacts[contact.publicKeyHex] = contact;
          receive([MeshCoreResp.ok]);
        case MeshCoreCmd.removeContact:
          contacts.remove(bytesToHex(frame.sublist(1)));
          receive([MeshCoreResp.ok]);
        case MeshCoreCmd.getContactByKey:
          final c = contacts[bytesToHex(frame.sublist(1))];
          receive(
            c == null
                ? [MeshCoreResp.err, MeshCoreErr.notFound]
                : [
                    MeshCoreResp.contact,
                    ...MeshCoreCommands.addUpdateContact(c).skip(1),
                    ..._u32(0),
                  ],
          );
        case MeshCoreCmd.setChannel:
          if (!ignoreChannelRemoval || frame[2] != 0) {
            final nameBytes = frame.sublist(2, 34);
            final end = nameBytes.indexOf(0);
            channelNames[frame[1]] = utf8.decode(
              nameBytes.sublist(0, end < 0 ? nameBytes.length : end),
            );
            channelSecrets[frame[1]] = Uint8List.fromList(frame.sublist(34));
          }
          receive([MeshCoreResp.ok]);
        default:
          throw StateError('Unexpected companion command ${frame[0]}');
      }
    });
  }

  @override
  Future<void> close() async {
    closed = true;
    await _frames.close();
    await _disconnected.close();
  }
}

class _Rig {
  _Rig(this.radios) {
    DataBroker.dispatch(deviceId: 0, name: 'MeshCoreSupport', data: 1);
    DataBroker.dispatch(deviceId: 0, name: 'MeshCoreAutoConnect', data: 0);
    manager = MeshCoreManager(
      transportFactory: (_, id, _) async => radios[id]!,
    );
    broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreResult',
      callback: (_, _, data) => results.add(data! as Map),
    );
    broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreMessage',
      callback: (_, _, data) {
        final message = MeshCoreMessage.fromJson(data! as Map);
        messages[message.id] = message;
      },
    );
    broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreMessageList',
      callback: (_, _, data) {
        messages.clear();
        for (final row in (data! as Map)['messages'] as List) {
          final message = MeshCoreMessage.fromJson(row as Map);
          messages[message.id] = message;
        }
      },
    );
    manager.init();
  }

  final Map<String, _Radio> radios;
  late final MeshCoreManager manager;
  final broker = DataBrokerClient();
  final results = <Map>[];
  final messages = <int, MeshCoreMessage>{};
  int _requestSerial = 0;

  Future<Map> invoke(String name, Map<String, dynamic> data) async {
    final requestId = 'test-${++_requestSerial}';
    final listener = DataBrokerClient();
    final done = Completer<Map>();
    listener.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreReply:$requestId',
      callback: (_, _, data) {
        if (!done.isCompleted) done.complete(data as Map);
      },
    );
    request(name, {...data, 'requestId': requestId});
    try {
      return await done.future.timeout(const Duration(seconds: 5));
    } finally {
      listener.dispose();
    }
  }

  Future<void> connectReal(String id) async {
    final listener = DataBrokerClient();
    final done = Completer<void>();
    listener.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreState',
      callback: (_, _, data) {
        if (data is Map && data['state'] == 'connected' && !done.isCompleted) {
          done.complete();
        }
      },
    );
    connect(id);
    try {
      await done.future.timeout(const Duration(seconds: 5));
    } finally {
      listener.dispose();
    }
  }

  void request(String name, [Map<String, dynamic>? data]) => broker.dispatch(
    deviceId: meshCoreDeviceId,
    name: name,
    data: data,
    store: false,
  );

  void connect(String id) =>
      request('MeshCoreConnect', {'transport': 'tcp', 'id': id});

  void send(_Radio radio, int peer, String text) =>
      request('MeshCoreSendDirect', {
        'radioKey': radio.radioKey,
        'peer': radio.peer(peer),
        'text': text,
        'requestId': text,
      });

  Future<void> dispose() async {
    await manager.dispose();
    broker.dispose();
  }
}

Future<void> _flush(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  setUp(() async {
    DataBroker.reset();
    await (await SharedPreferences.getInstance()).clear();
  });
  tearDown(() async {
    await AppDatabase.close();
    DataBroker.reset();
  });

  List<String> hiddenChats() => List<String>.from(
    (DataBroker.getValueDynamic(204, 'MeshCoreHiddenConversations')
            as Map)['conversations']
        as List,
  );

  for (final legacy in [false, true]) {
    testWidgets(
      legacy
          ? 'MeshCore preserves an existing Wi-Fi endpoint when switching to Bluetooth'
          : 'MeshCore remembers a successful Wi-Fi endpoint after using Bluetooth',
      (tester) async {
        const host = '2001:db8::1';
        const port = 5432;
        const tcpId = '[$host]:$port';
        const bleId = 'bluetooth-companion';
        await DataBroker.initialize();
        final rig = _Rig({tcpId: _Radio(100), bleId: _Radio(101)});
        addTearDown(rig.dispose);

        if (legacy) {
          DataBroker.dispatch(
            deviceId: 0,
            name: 'MeshCoreLastDevice',
            data: {'transport': MeshCoreTransportKind.tcp, 'id': tcpId},
          );
        } else {
          rig.connect(tcpId);
          await _flush(tester);
          rig.request('MeshCoreDisconnect');
          await _flush(tester);
        }
        rig.request('MeshCoreConnect', {
          'transport': MeshCoreTransportKind.ble,
          'id': bleId,
        });
        await _flush(tester);
        final state = DataBroker.getValueDynamic(
          meshCoreDeviceId,
          'MeshCoreState',
        );
        expect(state, containsPair('state', MeshCoreState.connected));
        expect(state, containsPair('deviceName', bleId));
        await tester.runAsync(rig.dispose);
        DataBroker.reset();

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showMeshCoreConnectionDialog(context),
                  child: const Text('Connection settings'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Connection settings'));
        await tester.pumpAndSettle();
        final picker = find.byType(SegmentedButton<String>);
        expect(tester.widget<SegmentedButton<String>>(picker).selected, {
          MeshCoreTransportKind.ble,
        });
        await tester.tap(find.byIcon(Icons.wifi));
        await tester.pumpAndSettle();
        expect(
          tester
              .widgetList<TextField>(find.byType(TextField))
              .map((field) => field.controller!.text),
          [host, '$port'],
        );
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
      },
    );
  }

  for (final retryAlreadyScheduled in [true, false]) {
    testWidgets(
      retryAlreadyScheduled
          ? 'MeshCore connection dialog pauses a queued reconnect until dismissal'
          : 'MeshCore connection dialog blocks retries after a drop but allows manual connect',
      (tester) async {
        const id = 'localhost:5000';
        final radio = _Radio(100);
        final replacement = _Radio(100);
        final rig = _Rig({id: radio});
        addTearDown(rig.dispose);
        rig.connect(id);
        await _flush(tester);

        Object? state() =>
            (DataBroker.getValueDynamic(meshCoreDeviceId, 'MeshCoreState')
                as Map)['state'];
        expect(state(), MeshCoreState.connected);
        rig.radios[id] = replacement;
        if (retryAlreadyScheduled) {
          radio._disconnected.add(null);
          await _flush(tester);
          expect(state(), MeshCoreState.disconnected);
        }

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showMeshCoreConnectionDialog(context),
                  child: const Text('Connection settings'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Connection settings'));
        await tester.pumpAndSettle();
        if (!retryAlreadyScheduled) {
          expect(state(), MeshCoreState.connected);
          radio._disconnected.add(null);
          await _flush(tester);
        }
        await tester.pump(const Duration(seconds: 30));
        expect(state(), MeshCoreState.disconnected);
        expect(replacement.sent, isEmpty);

        if (retryAlreadyScheduled) {
          await tester.tap(find.text('Close'));
          await tester.pumpAndSettle();
          await tester.pump(const Duration(seconds: 5));
        } else {
          await tester.tap(find.widgetWithText(FilledButton, 'Connect'));
        }
        await _flush(tester);
        expect(state(), MeshCoreState.connected);
        expect(replacement.sent, isNotEmpty);
        if (!retryAlreadyScheduled) {
          await tester.tap(find.text('Close'));
          await tester.pumpAndSettle();
          await tester.pump(const Duration(seconds: 30));
          expect(state(), MeshCoreState.connected);
        }
        await tester.runAsync(rig.dispose);
      },
    );
  }

  test(
    'blocking persists globally, suppresses incoming events and unread, and restores retained history',
    () async {
      await DataBroker.initialize();
      final db = await AppDatabase.openInMemory();
      final a = _Radio(100);
      final b = _Radio(101);
      final rig = _Rig({'a': a, 'b': b});
      addTearDown(rig.dispose);
      await rig.connectReal('a');
      Future<void> receive(_Radio radio, int time, List<int> frame) async {
        final listener = DataBrokerClient();
        final done = Completer<void>();
        listener.subscribe(
          deviceId: 204,
          name: 'MeshCoreUnread',
          callback: (_, _, _) async {
            final rows = await db.meshcore.query(radioKey: radio.radioKey);
            if (!done.isCompleted && rows.any((m) => m.senderTime == time)) {
              done.complete();
            }
          },
        );
        radio.receive(frame);
        try {
          await done.future.timeout(const Duration(seconds: 5));
        } finally {
          listener.dispose();
        }
      }

      Future<void> channel(
        _Radio radio,
        int time,
        String sender, {
        String? text,
      }) => receive(radio, time, [
        MeshCoreResp.channelMsgRecvV3,
        0,
        0,
        0,
        0,
        0xff,
        0,
        ..._u32(time),
        ...utf8.encode('$sender: ${text ?? 'Channel $time'}'),
      ]);
      Future<void> direct(_Radio radio, int time) => receive(radio, time, [
        MeshCoreResp.contactMsgRecvV3,
        0,
        0,
        0,
        ..._key(1).take(6),
        0xff,
        0,
        ..._u32(time),
        ...utf8.encode('Direct $time'),
      ]);
      Future<Map> action(_Rig target, Map<String, dynamic> data) =>
          target.invoke('MeshCoreSetStationBlocked', data);
      Map counts() =>
          (DataBroker.getValueDynamic(204, 'MeshCoreUnread') as Map)['counts']
              as Map;
      await channel(a, 1, 'Alice');
      await direct(a, 2);
      expect(rig.messages, hasLength(2));
      expect(
        (await action(rig, {
          'radioKey': a.radioKey,
          'kind': 'group',
          'id': 'Alice',
          'name': 'Alice',
          'blocked': true,
        }))['ok'],
        isTrue,
      );
      expect(
        (await action(rig, {
          'radioKey': a.radioKey,
          'kind': 'user',
          'id': a.peer(1),
          'name': 'Old display name',
          'blocked': true,
        }))['ok'],
        isTrue,
      );
      expect(rig.messages, isEmpty);
      expect(counts(), isEmpty);
      final group =
          (DataBroker.getValueDynamic(204, 'MeshCoreChannels') as List)
              .first['key'];
      final hiding = await rig.invoke('MeshCoreSetConversationHidden', {
        'radioKey': a.radioKey,
        'kind': 'group',
        'peer': group,
        'hidden': true,
      });
      expect(hiding['ok'], isTrue);
      await channel(a, 3, 'Alice', text: 'Shared text');
      expect(hiddenChats(), contains('group:$group'));
      expect(rig.messages, isEmpty);
      expect(counts(), isEmpty);
      await channel(a, 3, 'Bob', text: 'Shared text');
      expect(rig.messages.values.single.sender, 'Bob');
      expect(hiddenChats(), isEmpty);
      expect(await db.meshcore.query(radioKey: a.radioKey), hasLength(4));

      await rig.connectReal('b');
      await channel(b, 5, 'Alice');
      await direct(b, 6);
      expect(rig.messages, isEmpty);
      expect(counts(), isEmpty);
      expect(
        (await action(rig, {
          'radioKey': a.radioKey,
          'kind': 'group',
          'id': 'Carol',
          'blocked': true,
        }))['ok'],
        isFalse,
      );
      final query = await rig.invoke('MeshCoreQueryMessages', {
        'radioKey': b.radioKey,
        'limit': 1,
      });
      expect(query['data']['messages'], isEmpty);
      expect(query['data']['hasMore'], isFalse);
      await rig.dispose();
      DataBroker.reset();
      await (await SharedPreferences.getInstance()).reload();
      final again = _Rig({'b': _Radio(101)});
      addTearDown(again.dispose);
      await again.connectReal('b');
      expect(rig.messages, isEmpty);
      expect(again.messages, isEmpty);
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreBlockedStations')
            as Map)['entries'],
        hasLength(2),
      );
      expect(
        (await action(again, {
          'kind': 'user',
          'id': b.peer(1),
          'blocked': false,
        }))['ok'],
        isTrue,
      );
      expect(again.messages.values.single.text, 'Direct 6');
      expect(
        (await action(again, {
          'kind': 'group',
          'id': 'Alice',
          'blocked': false,
        }))['ok'],
        isTrue,
      );
      expect(again.messages, hasLength(2));
      expect(counts(), {'user:${b.peer(1)}': 1, 'group:$group': 1});
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('databroker_MeshCoreBlockedStations'), '[]');
      await again.dispose();
    },
  );

  testWidgets(
    'failed or concurrent blocking requests cannot corrupt the saved list',
    (tester) async {
      await tester.runAsync(DataBroker.initialize);
      final rig = _Rig({});
      addTearDown(rig.dispose);
      DataBroker.setDevice0RemoteMode(true);
      final failed = rig.invoke('MeshCoreSetStationBlocked', {
        'kind': 'group',
        'id': 'Alice',
        'blocked': true,
      });
      await _flush(tester);
      expect((await failed)['ok'], isFalse);
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreBlockedStations')
            as Map)['entries'],
        isEmpty,
      );
      DataBroker.setDevice0RemoteMode(false);
      final first = rig.invoke('MeshCoreSetStationBlocked', {
        'kind': 'group',
        'id': 'Alice',
        'blocked': true,
      });
      final second = rig.invoke('MeshCoreSetStationBlocked', {
        'kind': 'group',
        'id': 'Bob',
        'blocked': true,
      });
      await _flush(tester);
      expect((await first)['ok'], isTrue);
      expect((await second)['ok'], isTrue);
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreBlockedStations')
            as Map)['entries'],
        hasLength(2),
      );
      final invalid = rig.invoke('MeshCoreSetStationBlocked', {
        'kind': 'user',
        'id': 'not-a-key',
        'blocked': true,
      });
      await _flush(tester);
      expect((await invalid)['ok'], isFalse);
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreBlockedStations')
            as Map)['entries'],
        hasLength(2),
      );
      await tester.runAsync(rig.dispose);
    },
  );

  test(
    'hidden chats survive restart and offline changes preserve snapshots',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'mesh_chat_visibility_',
      );
      final path = '${dir.path}${Platform.pathSeparator}history.db';
      addTearDown(() async {
        await AppDatabase.close();
        await dir.delete(recursive: true);
      });
      final db = await AppDatabase.openFileForTesting(path);
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      await rig.connectReal('a');
      await db.meshcore.insert(
        MeshCoreMessage(
          radioKey: radio.radioKey,
          time: DateTime.now(),
          senderTime: 1,
          kind: 'user',
          peer: radio.peer(1),
          outgoing: false,
          sender: 'Peer 1',
          text: 'Kept history',
          state: MeshCoreDelivery.received,
        ),
      );
      final hidden = await rig.invoke('MeshCoreSetConversationHidden', {
        'radioKey': radio.radioKey,
        'kind': 'user',
        'peer': radio.peer(1),
        'hidden': true,
      });
      expect(hidden['ok'], isTrue);
      expect(radio.contacts, contains(bytesToHex(_key(1))));
      expect(
        (await db.meshcore.snapshot(radio.radioKey))!['hiddenConversations'],
        ['user:${radio.peer(1)}'],
      );
      await rig.dispose();
      await AppDatabase.close();
      final reopened = await AppDatabase.openFileForTesting(path);
      final restarted = _Rig({});
      addTearDown(restarted.dispose);
      final history = await restarted.invoke('MeshCoreQueryMessages', {
        'radioKey': radio.radioKey,
        'kind': 'user',
        'peer': radio.peer(1),
      });
      expect(history['data']['messages'].single['text'], 'Kept history');
      expect(hiddenChats(), ['user:${radio.peer(1)}']);
      final restored = await restarted.invoke('MeshCoreSetConversationHidden', {
        'radioKey': radio.radioKey,
        'kind': 'user',
        'peer': radio.peer(1),
        'hidden': false,
      });
      expect(restored['ok'], isTrue);
      expect(hiddenChats(), isEmpty);
      final snapshot = (await reopened.meshcore.snapshot(radio.radioKey))!;
      expect(snapshot['channels'].single['name'], 'Public');
      expect(snapshot['contacts'], hasLength(6));
      expect(snapshot['hiddenConversations'], isEmpty);
    },
  );

  test(
    'visibility rejects invalid requests and failed native persistence',
    () async {
      final db = await AppDatabase.openInMemory();
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      await rig.connectReal('a');
      final invalid = await rig.invoke('MeshCoreSetConversationHidden', {
        'radioKey': radio.radioKey,
        'kind': 'invalid',
        'peer': 'x',
        'hidden': true,
      });
      expect(invalid['ok'], isFalse);
      await db.db.execute('DROP TABLE meshcore_radios');
      final failed = await rig.invoke('MeshCoreSetConversationHidden', {
        'radioKey': radio.radioKey,
        'kind': 'user',
        'peer': radio.peer(1),
        'hidden': true,
      });
      expect(failed['ok'], isFalse);
      expect(failed['error'], contains('Unable to save chat visibility'));
      expect(hiddenChats(), isEmpty);
      expect(radio.contacts, hasLength(6));
    },
  );

  test(
    'channel removal verifies readback, keeps history, and re-addition restores the chat',
    () async {
      final db = await AppDatabase.openInMemory();
      final radio = _Radio(100)..ignoreChannelRemoval = true;
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      await rig.connectReal('a');
      final peer = channelKeyForSecret(publicChannelSecret());
      await db.meshcore.insert(
        MeshCoreMessage(
          radioKey: radio.radioKey,
          time: DateTime.now(),
          senderTime: 1,
          kind: 'group',
          peer: peer,
          outgoing: false,
          sender: 'Alice',
          text: 'Kept channel history',
          state: MeshCoreDelivery.received,
        ),
      );
      Future<Map> remove() => rig.invoke('MeshCoreRemoveChannel', {
        'radioKey': radio.radioKey,
        'peer': peer,
      });
      final refused = await remove();
      expect(refused['ok'], isFalse);
      expect(refused['error'], contains('The radio did not remove the group'));
      expect(hiddenChats(), isEmpty);
      radio.ignoreChannelRemoval = false;
      expect((await remove())['ok'], isTrue);
      expect(radio.channelNames[0], isEmpty);
      expect(hiddenChats(), ['group:$peer']);
      expect(
        (await db.meshcore.recent(10, radioKey: radio.radioKey)).single.text,
        'Kept channel history',
      );
      final restored = await rig.invoke('MeshCoreAddChannel', {
        'radioKey': radio.radioKey,
        'name': 'Public',
        'secret': MeshCoreConst.publicChannelSecretHex,
      });
      expect(restored['ok'], isTrue);
      expect(hiddenChats(), isEmpty);
      expect(radio.channelNames[0], 'Public');
    },
  );

  testWidgets(
    'hidden chats are radio-scoped and only new incoming messages restore them',
    (tester) async {
      final a = _Radio(100);
      final b = _Radio(150);
      final again = _Radio(100);
      final rig = _Rig({'a': a, 'b': b, 'again': again});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      final group = channelKeyForSecret(publicChannelSecret());
      Future<Map> hide(String kind, String peer) => rig.invoke(
        'MeshCoreSetConversationHidden',
        {'radioKey': a.radioKey, 'kind': kind, 'peer': peer, 'hidden': true},
      );
      for (final entry in [('user', a.peer(1)), ('group', group)]) {
        final pending = hide(entry.$1, entry.$2);
        await _flush(tester);
        expect((await pending)['ok'], isTrue);
      }
      rig.connect('b');
      await _flush(tester);
      expect(hiddenChats(), isEmpty);
      final stale = rig.invoke('MeshCoreSetConversationHidden', {
        'radioKey': a.radioKey,
        'kind': 'group',
        'peer': group,
        'hidden': true,
      });
      await _flush(tester);
      expect((await stale)['ok'], isFalse);
      rig.connect('again');
      await _flush(tester);
      expect(hiddenChats(), containsAll(['user:${a.peer(1)}', 'group:$group']));
      rig.request('MeshCoreSendGroup', {
        'radioKey': a.radioKey,
        'peer': group,
        'text': 'Outgoing update',
      });
      await _flush(tester);
      again.receive(_groupRx(again.groupPayloads.single));
      await _flush(tester);
      expect(hiddenChats(), contains('group:$group'));
      final incoming = [
        MeshCoreResp.channelMsgRecvV3,
        0,
        0,
        0,
        0,
        0xff,
        0,
        ..._u32(1),
        ...utf8.encode('Alice: New incoming'),
      ];
      again.receive(incoming);
      await _flush(tester);
      expect(hiddenChats(), ['user:${a.peer(1)}']);
      final hideAgain = hide('group', group);
      await _flush(tester);
      expect((await hideAgain)['ok'], isTrue);
      again.receive(incoming);
      await _flush(tester);
      expect(hiddenChats(), contains('group:$group'));
      again.receive([
        MeshCoreResp.contactMsgRecvV3,
        0,
        0,
        0,
        ..._key(1).take(6),
        0xff,
        0,
        ..._u32(2),
        ...utf8.encode('New direct message'),
      ]);
      await _flush(tester);
      expect(hiddenChats(), ['group:$group']);
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'sent direct reactions are not saved as chat messages and update the target on acknowledgment',
    (tester) async {
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);

      radio.receive(_directRx(1, 1, 'Hello'));
      await _flush(tester);
      final target = rig.messages.values.single;
      final text =
          '👍\n${MeshCoreReactionCodec.meshCoreOneHash('Hello', target.senderTime)}';
      rig.request('MeshCoreSendDirect', {
        'radioKey': radio.radioKey,
        'peer': radio.peer(1),
        'text': text,
        'isReaction': true,
        'requestId': 'direct-reaction',
      });
      await _flush(tester);
      expect(radio.directFrames, hasLength(1));
      expect(utf8.decode(radio.directFrames.single.sublist(13)), text);
      expect(rig.messages.values, hasLength(1));

      radio.ack(radio.ackTags.single);
      await _flush(tester);
      expect(rig.messages.values, hasLength(1));
      expect(
        rig.messages.values.single.reactions,
        contains(
          MeshCoreReaction(
            emoji: '👍',
            sender: radio.radioKey.substring(0, 12),
          ),
        ),
      );
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'received direct reactions are hidden, deduplicated and can arrive before their target',
    (tester) async {
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);

      radio.receive(_directRx(1, 2, '👍\nh9wdtr79'));
      await _flush(tester);
      expect(rig.messages, isEmpty);
      radio.receive(_directRx(1, 1, 'Hello'));
      await _flush(tester);
      expect(rig.messages.values, hasLength(1));
      var target = rig.messages.values.single;
      expect(target.reactions, [
        MeshCoreReaction(emoji: '👍', sender: radio.peer(1)),
      ]);

      radio.receive(_directRx(1, 3, '👍\nh9wdtr79'));
      radio.receive(_directRx(1, 4, 'r:771f:00'));
      await _flush(tester);
      target = rig.messages.values.single;
      expect(target.reactions, [
        MeshCoreReaction(emoji: '👍', sender: radio.peer(1)),
      ]);
      expect(rig.messages.values.map((message) => message.text), ['Hello']);
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'channel reactions use the target sender and MeshCore One wire format',
    (tester) async {
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);

      radio.receive(_channelTextRx(50, 'Alice: hello'));
      await _flush(tester);
      final target = rig.messages.values.single;
      final mc1Hash = MeshCoreReactionCodec.meshCoreOneHash(
        'hello',
        target.senderTime,
      );
      radio.receive(_channelTextRx(51, 'Bob: @[Alice]❤️\n$mc1Hash'));
      final openHash = MeshCoreReactionCodec.meshCoreOpenHash(
        'hello',
        target.senderTime,
        sender: 'Alice',
      );
      radio.receive(_channelTextRx(52, 'Bob: r:$openHash:01'));
      await _flush(tester);
      expect(rig.messages.values, hasLength(1));
      expect(
        rig.messages.values.single.reactions,
        containsAll([const MeshCoreReaction(emoji: '❤️', sender: 'Bob')]),
      );

      final expected = '@[Alice]👍\n$mc1Hash';
      rig.request('MeshCoreSendGroup', {
        'radioKey': radio.radioKey,
        'peer': channelKeyForSecret(publicChannelSecret()),
        'text': expected,
        'isReaction': true,
        'requestId': 'reaction',
      });
      await _flush(tester);
      expect(
        utf8.decode(
          radio.sent
              .lastWhere((frame) => frame[0] == MeshCoreCmd.sendChannelTxtMsg)
              .sublist(7),
        ),
        expected,
      );
      expect(rig.messages.values, hasLength(1));
      expect(
        rig.messages.values.single.reactions,
        contains(const MeshCoreReaction(emoji: '👍', sender: 'Test radio')),
      );

      radio.failGroup = true;
      rig.request('MeshCoreSendGroup', {
        'radioKey': radio.radioKey,
        'peer': channelKeyForSecret(publicChannelSecret()),
        'text': '@[Alice]🔥\n$mc1Hash',
        'isReaction': true,
        'requestId': 'failed-reaction',
      });
      await _flush(tester);
      expect(
        rig.messages.values.single.reactions,
        isNot(
          contains(const MeshCoreReaction(emoji: '🔥', sender: 'Test radio')),
        ),
      );
      expect(
        rig.results.any(
          (result) =>
              result['op'] == 'sendReaction' &&
              result['requestId'] == 'failed-reaction' &&
              result['ok'] == false,
        ),
        isTrue,
      );
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'channel repeats update the sent bubble without enabling capture',
    (tester) async {
      final radio = _Radio(100)..earlyGroupEcho = true;
      radio.channelNames[1] = 'Private';
      radio.channelSecrets[1] = Uint8List.fromList(
        List.generate(16, (i) => i + 1),
      );
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      rig.request('MeshCoreSendGroup', {
        'radioKey': radio.radioKey,
        'peer': channelKeyForSecret(publicChannelSecret()),
        'text': 'echo',
      });
      await _flush(tester);
      expect(rig.messages.values.single.repeatCount, 1);
      final payload = radio.groupPayloads.single;
      radio.receive(_groupRx(payload));
      radio.receive(
        _groupRx(payload, path: [0xaa, 0xbb, 0xcc, 0xdd], width: 2, route: 0),
      );
      radio.receive(_groupRx(payload, path: []));
      radio.receive(_groupRx(payload, route: 2));
      radio.receive(_groupRx(payload, type: 6));
      final corrupt = Uint8List.fromList(payload)..[1] ^= 1;
      radio.receive(_groupRx(corrupt));
      radio.receive([MeshCorePush.logRxData, 0, 0, 0x15, 0xff]);
      final timestamp = ByteData.sublistView(
        radio.sent.firstWhere((f) => f[0] == MeshCoreCmd.sendChannelTxtMsg),
      ).getUint32(3, Endian.little);
      for (final foreign in [
        meshCoreGroupPayload(
          publicChannelSecret(),
          radio.name,
          'different',
          timestamp,
        ),
        meshCoreGroupPayload(
          publicChannelSecret(),
          'Someone else',
          'echo',
          timestamp,
        ),
        meshCoreGroupPayload(Uint8List(16), radio.name, 'echo', timestamp),
      ]) {
        radio.receive(_groupRx(foreign));
      }
      await _flush(tester);
      final message = rig.messages.values.single;
      expect(message.repeatCount, 3);
      expect(message.state, MeshCoreDelivery.sent);
      expect(message.retryCount, 0);
      expect(message.ackTag, isNull);
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCorePackets')
            as Map)['capturing'],
        isFalse,
      );
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCorePackets') as Map)['packets'],
        isEmpty,
      );
      final privateKey = channelKeyForSecret(radio.channelSecrets[1]!);
      rig.request('MeshCoreSendGroup', {
        'radioKey': radio.radioKey,
        'peer': privateKey,
        'text': 'echo',
      });
      await _flush(tester);
      expect(
        rig.messages.values
            .singleWhere((m) => m.peer == privateKey)
            .repeatCount,
        1,
      );
      expect(rig.messages[message.id]!.repeatCount, 3);
      rig.request('MeshCoreClearMessages', {'radioKey': radio.radioKey});
      await _flush(tester);
      rig.messages.clear();
      radio.receive(_groupRx(payload));
      await _flush(tester);
      expect(rig.messages, isEmpty);
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'received channel details correlate scoped and unscoped packet tags',
    (tester) async {
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);

      final scoped = meshCoreGroupPayload(
        publicChannelSecret(),
        'Alice',
        'scoped',
        501,
      );
      radio.receive(_groupRx(scoped, route: 0));
      radio.receive(_channelTextRx(501, 'Alice: scoped'));

      final unscoped = meshCoreGroupPayload(
        publicChannelSecret(),
        'Bob',
        'unscoped',
        502,
      );
      radio.receive(_groupRx(unscoped));
      radio.receive(_channelTextRx(502, 'Bob: unscoped'));
      radio.receive(_channelTextRx(503, 'Carol: no raw packet'));
      final corrupt = Uint8List.fromList(
        meshCoreGroupPayload(publicChannelSecret(), 'Dave', 'corrupt tag', 504),
      )..[1] ^= 1;
      radio.receive(_groupRx(corrupt, route: 0));
      radio.receive(_channelTextRx(504, 'Dave: corrupt tag'));
      await _flush(tester);

      final messages = rig.messages.values.toList()
        ..sort((a, b) => a.senderTime.compareTo(b.senderTime));
      expect(messages[0].regionScoped, isTrue);
      expect(messages[0].regionScopeCode, '0201');
      expect(messages[1].regionScoped, isFalse);
      expect(messages[1].regionScopeCode, isNull);
      expect(messages[2].regionScoped, isNull);
      expect(messages[2].regionScopeCode, isNull);
      expect(messages[3].regionScoped, isNull);
      expect(messages[3].regionScopeCode, isNull);
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'identical timestamps match exact text and ambiguous sends are not attributed',
    (tester) async {
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      for (final text in ['first', 'second', 'same', 'same']) {
        rig.request('MeshCoreSendGroup', {
          'radioKey': radio.radioKey,
          'peer': channelKeyForSecret(publicChannelSecret()),
          'text': text,
        });
      }
      await _flush(tester);
      radio.receive(_groupRx(radio.groupPayloads[0]));
      radio.receive(_groupRx(radio.groupPayloads[2]));
      await _flush(tester);
      expect(
        rig.messages.values.singleWhere((m) => m.text == 'first').repeatCount,
        1,
      );
      expect(
        rig.messages.values
            .where((m) => m.text != 'first')
            .map((m) => m.repeatCount),
        everyElement(0),
      );
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'manual channel resends retain echo totals without treating echoes as ACKs',
    (tester) async {
      final radio = _Radio(100)
        ..failGroup = true
        ..earlyGroupEcho = true;
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      rig.request('MeshCoreSendGroup', {
        'radioKey': radio.radioKey,
        'peer': channelKeyForSecret(publicChannelSecret()),
        'text': 'retry group',
      });
      await _flush(tester);
      final message = rig.messages.values.single;
      expect(message.state, MeshCoreDelivery.failed);
      expect(message.repeatCount, 1);
      radio.failGroup = false;
      rig.request('MeshCoreResend', {
        'radioKey': radio.radioKey,
        'id': message.id,
      });
      await _flush(tester);
      radio.receive(_groupRx(radio.groupPayloads.first));
      await _flush(tester);
      final retried = rig.messages[message.id]!;
      expect(retried.retryCount, 1);
      expect(retried.repeatCount, 3);
      expect(retried.state, MeshCoreDelivery.sent);
      expect(retried.ackTag, isNull);
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'radio switching clears echo attribution even for matching channels',
    (tester) async {
      final a = _Radio(100);
      final b = _Radio(150);
      final rig = _Rig({'a': a, 'b': b});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      rig.request('MeshCoreSendGroup', {
        'radioKey': a.radioKey,
        'peer': channelKeyForSecret(publicChannelSecret()),
        'text': 'old radio',
      });
      await _flush(tester);
      final oldPayload = a.groupPayloads.single;
      rig.connect('b');
      await _flush(tester);
      b.receive(_groupRx(oldPayload));
      await _flush(tester);
      expect(rig.messages, isEmpty);
      rig.request('MeshCoreSendGroup', {
        'radioKey': b.radioKey,
        'peer': channelKeyForSecret(publicChannelSecret()),
        'text': 'new radio',
      });
      await _flush(tester);
      b.receive(_groupRx(oldPayload));
      b.receive(_groupRx(b.groupPayloads.single));
      await _flush(tester);
      expect(rig.messages.values.single.repeatCount, 1);
      expect(rig.messages.values.single.radioKey, b.radioKey);
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'radio settings validate before writing, verify readback and expose partial failures',
    (tester) async {
      final radio = _Radio(100);
      radio.clientRepeat = true;
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      final settings = <String, dynamic>{
        'radioKey': radio.radioKey,
        'name': 'Renamed companion',
        'freqMhz': 915.25,
        'bwKhz': 62.5,
        'sf': 8,
        'cr': 6,
        'txPower': 17,
        'lat': 0.0,
        'lon': 12.5,
        'telemetryFlags': 21,
        'advertLocationPolicy': 1,
        'pathHashMode': 1,
        'autoAddFlags': 6,
        'gps': false,
      };
      final invalid = rig.invoke('MeshCoreUpdateRadio', {...settings, 'sf': 4});
      await _flush(tester);
      expect((await invalid)['ok'], isFalse);
      expect(
        radio.sent.where((f) => f[0] == MeshCoreCmd.setAdvertName),
        isEmpty,
      );
      final saved = rig.invoke('MeshCoreUpdateRadio', settings);
      await _flush(tester);
      expect((await saved)['ok'], isTrue);
      final info = DataBroker.getValueDynamic(204, 'MeshCoreInfo') as Map;
      expect(info['freqMhz'], 915.25);
      expect(info['lat'], 0);
      expect(info['lon'], 12.5);
      expect(info['pathHashMode'], 1);
      expect(
        radio.sent.firstWhere((f) => f[0] == MeshCoreCmd.setRadioParams)[11],
        1,
      );
      radio.failSetting = MeshCoreCmd.setRadioTxPower;
      final partial = rig.invoke('MeshCoreUpdateRadio', {
        ...settings,
        'name': 'Partially applied',
        'freqMhz': 916.0,
      });
      await _flush(tester);
      expect((await partial)['ok'], isFalse);
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreInfo') as Map)['name'],
        'Partially applied',
      );
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreInfo') as Map)['freqMhz'],
        916.0,
      );
      final stats = rig.invoke('MeshCoreRadioTools', {
        'radioKey': radio.radioKey,
      });
      await _flush(tester);
      final data = (await stats)['data'];
      expect(data['radio']['noiseDbm'], -120);
      expect(data['radio']['snrDb'], -2);
      expect(data['core']['uptimeSeconds'], 123);
      expect(data['storageTotalKb'], 100);
      expect(data['packets']['packetsRx'], 1);
      expect(data['packets']['rxErrors'], 7);
      final telemetry = rig.invoke('MeshCoreTelemetry', {
        'radioKey': radio.radioKey,
      });
      await _flush(tester);
      expect(
        ((await telemetry)['data']['readings'] as List).single['value'],
        4.0,
      );
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'reboot completes on the firmware disconnect rather than waiting for an ACK it never sends',
    (tester) async {
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      Map? result;
      final pending = rig
          .invoke('MeshCoreReboot', {'radioKey': radio.radioKey})
          .then((value) => result = value);
      await _flush(tester);
      expect(result, isNotNull);
      expect(result!['ok'], isTrue);
      await pending;
      expect(
        radio.sent.singleWhere((f) => f[0] == MeshCoreCmd.reboot).skip(1),
        'reboot'.codeUnits,
      );
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'manual overrides survive every retry and radio switches; Auto restores the learned route',
    (tester) async {
      final radio = _Radio(100);
      final b = _Radio(150);
      final again = _Radio(100);
      final rig = _Rig({'a': radio, 'b': b, 'again': again});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      final manual = rig.invoke('MeshCoreRouting', {
        'radioKey': radio.radioKey,
        'key': bytesToHex(_key(1)),
        'mode': 'manual',
        'width': 2,
        'path': '10203040',
      });
      await _flush(tester);
      expect((await manual)['ok'], isTrue);
      rig.send(radio, 1, 'manual route');
      await _flush(tester);
      final key = bytesToHex(_key(1));
      radio.contacts[key] = MeshCoreContact.fromJson({
        ...radio.contacts[key]!.toJson(),
        'pathLen': 0x42,
        'pathBytes': [0xaa, 0xbb, 0xcc, 0xdd],
      });
      radio.receive([MeshCorePush.pathUpdated, ..._key(1)]);
      await _flush(tester);
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 8));
        await _flush(tester);
      }
      expect(radio.directFrames, hasLength(3));
      expect(radio.sent.where((f) => f[0] == MeshCoreCmd.resetPath), isEmpty);
      expect(rig.messages.values.single.pathBytes, [16, 32, 48, 64]);
      expect(radio.pathsUsed, [
        [16, 32, 48, 64],
        [16, 32, 48, 64],
        [16, 32, 48, 64],
      ]);
      rig.connect('b');
      await _flush(tester);
      rig.connect('again');
      await _flush(tester);
      final restored = rig.invoke('MeshCoreRouting', {
        'radioKey': again.radioKey,
        'key': bytesToHex(_key(1)),
      });
      await _flush(tester);
      final data = (await restored)['data'];
      expect(data['route']['mode'], 'manual');
      expect(
        (data['history'] as List).where((p) => p['source'] == 'attempt'),
        hasLength(3),
      );
      final automatic = rig.invoke('MeshCoreRouting', {
        'radioKey': again.radioKey,
        'key': bytesToHex(_key(1)),
        'mode': 'auto',
      });
      await _flush(tester);
      expect((await automatic)['ok'], isTrue);
      expect(again.contacts[bytesToHex(_key(1))]!.pathBytes, [
        0xaa,
        0xbb,
        0xcc,
        0xdd,
      ]);
      await tester.runAsync(rig.dispose);
    },
  );

  for (final mode in ['direct', 'flood']) {
    testWidgets('$mode routing remains explicit on every retry', (
      tester,
    ) async {
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      final selected = rig.invoke('MeshCoreRouting', {
        'radioKey': radio.radioKey,
        'key': bytesToHex(_key(1)),
        'mode': mode,
        'width': 2,
      });
      await _flush(tester);
      expect((await selected)['ok'], isTrue);
      rig.send(radio, 1, mode);
      await _flush(tester);
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 8));
        await _flush(tester);
      }
      expect(radio.directFrames, hasLength(3));
      expect(
        radio.sent.where((f) => f[0] == MeshCoreCmd.resetPath),
        hasLength(mode == 'flood' ? 3 : 0),
      );
      if (mode == 'direct') {
        expect(radio.pathsUsed, [<int>[], <int>[], <int>[]]);
      }
      await tester.runAsync(rig.dispose);
    });
  }

  testWidgets(
    'packet capture is bounded, opt-in and cleared on radio switches',
    (tester) async {
      final radio = _Radio(100);
      final old = _Radio(150)..firmware = 7;
      final rig = _Rig({'a': radio, 'old': old});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      radio.receive([MeshCorePush.logRxData, 0xf8, 0xb4, 0x15, 0, 1]);
      await _flush(tester);
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCorePackets') as Map)['packets'],
        isEmpty,
      );
      for (var i = 0; i < 25; i++) {
        final contact = MeshCoreContact.fromJson({
          ...radio.contacts[bytesToHex(_key(1))]!.toJson(),
          'pathLen': 1,
          'pathBytes': [i],
        });
        radio.receive([
          MeshCorePush.newAdvert,
          ...MeshCoreCommands.addUpdateContact(contact).skip(1),
          ..._u32(0),
        ]);
      }
      await _flush(tester);
      final history = rig.invoke('MeshCoreRouting', {
        'radioKey': radio.radioKey,
        'key': bytesToHex(_key(1)),
      });
      await _flush(tester);
      final paths = (await history)['data']['history'] as List;
      expect(paths, hasLength(20));
      expect(paths.first['path'], '05');
      expect(paths.last['path'], '18');
      final capture = rig.invoke('MeshCorePacketCapture', {
        'radioKey': radio.radioKey,
        'enabled': true,
      });
      await _flush(tester);
      expect((await capture)['ok'], isTrue);
      for (var i = 0; i < 101; i++) {
        radio.receive([
          MeshCorePush.logRxData,
          0xf8,
          0xb4,
          0x15,
          0x42,
          0xaa,
          0xbb,
          0xcc,
          0xdd,
          i,
        ]);
      }
      await _flush(tester);
      final packets =
          (DataBroker.getValueDynamic(204, 'MeshCorePackets') as Map)['packets']
              as List;
      expect(packets, hasLength(100));
      expect(packets.last['path'], 'aabbccdd');
      expect(packets.last['width'], 2);
      final stop = rig.invoke('MeshCorePacketCapture', {
        'radioKey': radio.radioKey,
        'enabled': false,
      });
      await _flush(tester);
      expect((await stop)['ok'], isTrue);
      radio.receive([MeshCorePush.logRxData, 0, 0, 0x15, 0, 5]);
      await _flush(tester);
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCorePackets') as Map)['packets'],
        hasLength(100),
      );
      rig.connect('old');
      await _flush(tester);
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCorePackets') as Map)['packets'],
        isEmpty,
      );
      final stats = rig.invoke('MeshCoreRadioTools', {
        'radioKey': old.radioKey,
      });
      await _flush(tester);
      expect((await stats)['data']['radio'], isNull);
      expect(old.sent.where((f) => f[0] == MeshCoreCmd.getStats), isEmpty);
      final unsupported = rig.invoke('MeshCoreRouting', {
        'radioKey': old.radioKey,
        'key': bytesToHex(_key(1)),
        'mode': 'manual',
        'width': 2,
        'path': 'aabb',
      });
      await _flush(tester);
      final unsupportedResult = await unsupported;
      expect(unsupportedResult['ok'], isFalse);
      expect(
        unsupportedResult['error'],
        'Multi-byte paths require firmware code 10+',
      );
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets('nearby discovery is tagged, bounded and gated by firmware', (
    tester,
  ) async {
    final radio = _Radio(100);
    final old = _Radio(150)..firmware = 7;
    final rig = _Rig({'a': radio, 'old': old});
    addTearDown(rig.dispose);
    rig.connect('a');
    await _flush(tester);
    final started = rig.invoke('MeshCoreDiscover', {
      'radioKey': radio.radioKey,
    });
    await _flush(tester);
    expect((await started)['ok'], isTrue);
    final command = radio.sent.singleWhere(
      (f) => f[0] == MeshCoreCmd.sendControlData,
    );
    final tag = ByteData.sublistView(command).getUint32(3, Endian.little);
    List<int> response(int tag, Uint8List key) => [
      MeshCorePush.controlData,
      0xf8,
      0xa6,
      0,
      0x92,
      0xfc,
      ..._u32(tag),
      ...key,
    ];
    radio.receive(response(tag + 1, _key(60)));
    radio.receive(response(tag, Uint8List(8)));
    radio.receive(response(tag, _key(100)));
    radio.receive(response(tag, _key(61)));
    radio.receive(response(tag, _key(61)));
    await _flush(tester);
    final scan = DataBroker.getValueDynamic(204, 'MeshCoreDiscovery') as Map;
    expect(scan['scanning'], isTrue);
    expect(scan['nodes'] as List, hasLength(1));
    expect((scan['nodes'] as List).single['rssi'], -90);
    final contacts =
        DataBroker.getValueDynamic(204, 'MeshCoreContacts') as List;
    expect(
      contacts
          .where((c) => c['key'] == bytesToHex(_key(61)))
          .single['onDevice'],
      isFalse,
    );
    expect(contacts.where((c) => c['key'] == bytesToHex(_key(60))), isEmpty);
    await tester.pump(const Duration(seconds: 12));
    await _flush(tester);
    expect(
      (DataBroker.getValueDynamic(204, 'MeshCoreDiscovery') as Map)['scanning'],
      isFalse,
    );
    final restartedScan = rig.invoke('MeshCoreDiscover', {
      'radioKey': radio.radioKey,
    });
    await _flush(tester);
    expect((await restartedScan)['ok'], isTrue);
    rig.connect('old');
    await _flush(tester);
    final unsupported = rig.invoke('MeshCoreDiscover', {
      'radioKey': old.radioKey,
    });
    await _flush(tester);
    expect((await unsupported)['ok'], isFalse);
    expect(old.sent.where((f) => f[0] == MeshCoreCmd.sendControlData), isEmpty);
    await tester.pump(const Duration(seconds: 12));
    await _flush(tester);
    expect(
      (DataBroker.getValueDynamic(204, 'MeshCoreDiscovery') as Map)['radioKey'],
      old.radioKey,
    );
    await tester.runAsync(rig.dispose);
  });

  testWidgets(
    'removed radio contacts retain their address-book entry and are not auto-restored',
    (tester) async {
      final a = _Radio(100);
      final b = _Radio(150);
      final again = _Radio(100)..contacts.remove(bytesToHex(_key(1)));
      final rig = _Rig({'a': a, 'b': b, 'again': again});
      addTearDown(rig.dispose);
      final stations = [
        StationInfo(
          callsign: bytesToHex(_key(1)),
          name: 'Book friend',
          stationType: StationType.meshCore,
        ).toJson(),
      ];
      DataBroker.dispatch(deviceId: 0, name: 'Stations', data: stations);
      rig.connect('a');
      await _flush(tester);
      final removed = rig.invoke('MeshCoreRemoveContact', {
        'radioKey': a.radioKey,
        'key': bytesToHex(_key(1)),
      });
      await _flush(tester);
      expect((await removed)['ok'], isTrue);
      expect(DataBroker.getValueDynamic(0, 'Stations'), stations);
      DataBroker.dispatch(deviceId: 0, name: 'Stations', data: stations);
      await _flush(tester);
      expect(
        a.sent.where((f) => f[0] == MeshCoreCmd.addUpdateContact),
        isEmpty,
      );
      rig.connect('b');
      await _flush(tester);
      rig.connect('again');
      await _flush(tester);
      expect(
        again.sent.where((f) => f[0] == MeshCoreCmd.addUpdateContact),
        isEmpty,
      );
      rig.send(again, 1, 'removed');
      await _flush(tester);
      expect(again.directFrames, isEmpty);
      final saved = rig.invoke('MeshCoreSaveContact', {
        'radioKey': again.radioKey,
        'key': bytesToHex(_key(1)),
        'name': 'Restored',
      });
      await _flush(tester);
      expect((await saved)['ok'], isTrue);
      rig.send(again, 1, 'restored');
      await _flush(tester);
      expect(again.directFrames, hasLength(1));
      expect(again.contacts[bytesToHex(_key(1))]!.name, 'Restored');
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'channel edits read back settings and only targeted replies carry the secret',
    (tester) async {
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      final secret = bytesToHex(Uint8List.fromList(List.filled(16, 7)));
      for (final index in [null, -1, 1.5, '1', 256]) {
        for (final operation in [
          'MeshCoreUpdateChannel',
          'MeshCoreChannelDetails',
        ]) {
          final invalid = rig.invoke(operation, {
            'radioKey': radio.radioKey,
            'index': index,
            'name': 'Invalid',
            'secret': secret,
          });
          await _flush(tester);
          expect((await invalid)['ok'], isFalse);
        }
      }
      expect(radio.sent.where((f) => f[0] == MeshCoreCmd.setChannel), isEmpty);
      final added = rig.invoke('MeshCoreAddChannel', {
        'radioKey': radio.radioKey,
        'name': 'Private',
        'secret': secret,
      });
      await _flush(tester);
      expect((await added)['ok'], isTrue);
      final edited = rig.invoke('MeshCoreUpdateChannel', {
        'radioKey': radio.radioKey,
        'index': 1,
        'name': 'Renamed',
        'secret': secret,
      });
      await _flush(tester);
      expect((await edited)['ok'], isTrue);
      expect(radio.channelNames[1], 'Renamed');
      final details = rig.invoke('MeshCoreChannelDetails', {
        'radioKey': radio.radioKey,
        'index': 1,
      });
      await _flush(tester);
      expect((await details)['data']['secret'], secret);
      expect(rig.results.any((r) => r.containsKey('data')), isFalse);
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreChannels') as List)
            .toString()
            .contains(secret),
        isFalse,
      );
      final duplicate = rig.invoke('MeshCoreUpdateChannel', {
        'radioKey': radio.radioKey,
        'index': 1,
        'name': 'Duplicate',
        'secret': MeshCoreConst.publicChannelSecretHex,
      });
      await _flush(tester);
      expect((await duplicate)['ok'], isFalse);
      expect(radio.channelNames[1], 'Renamed');
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'contact-card import stores and explicitly restores contacts without changing the shared address book',
    (tester) async {
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      final contact = MeshCoreContact(
        publicKey: _key(70),
        type: MeshCoreAdvType.chat,
        name: 'Imported friend',
      );
      Future<Map> importContact() => rig.invoke('MeshCoreImportContact', {
        'radioKey': radio.radioKey,
        'link': contact.link,
      });
      final imported = importContact();
      await _flush(tester);
      expect((await imported)['ok'], isTrue);
      expect(radio.contacts[contact.publicKeyHex]!.name, contact.name);
      expect(DataBroker.getValueDynamic(0, 'Stations', null), isNull);
      final shared = rig.invoke('MeshCoreShareContact', {
        'radioKey': radio.radioKey,
        'key': contact.publicKeyHex,
      });
      await _flush(tester);
      expect((await shared)['ok'], isTrue);
      expect(
        radio.sent
            .singleWhere((f) => f[0] == MeshCoreCmd.shareContact)
            .sublist(1),
        contact.publicKey,
      );
      final removed = rig.invoke('MeshCoreRemoveContact', {
        'radioKey': radio.radioKey,
        'key': contact.publicKeyHex,
      });
      await _flush(tester);
      expect((await removed)['ok'], isTrue);
      rig.send(radio, 70, 'removed');
      await _flush(tester);
      expect(radio.directFrames, isEmpty);
      final restored = importContact();
      await _flush(tester);
      expect((await restored)['ok'], isTrue);
      rig.send(radio, 70, 'restored');
      await _flush(tester);
      expect(radio.directFrames, hasLength(1));
      await tester.runAsync(rig.dispose);
    },
  );

  test(
    'offline queries search beyond the live cache and radio snapshots survive restart',
    () async {
      final db = await AppDatabase.openInMemory();
      final radio = _Radio(100);
      final batch = db.db.batch();
      for (var i = 0; i < 2201; i++) {
        batch.insert(
          'meshcore_messages',
          MeshCoreMessage(
            radioKey: radio.radioKey,
            time: DateTime.fromMillisecondsSinceEpoch(1000 + i),
            senderTime: i,
            kind: 'user',
            peer: radio.peer(1),
            outgoing: false,
            sender: 'Peer',
            text: i == 0 ? 'oldest needle' : 'recent $i',
            state: 'received',
          ).toRow(),
        );
      }
      await batch.commit(noResult: true);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      await rig.connectReal('a');
      expect(
        rig.messages.values.where((m) => m.text == 'oldest needle'),
        isEmpty,
      );
      final found = await rig.invoke('MeshCoreQueryMessages', {
        'radioKey': radio.radioKey,
        'query': 'oldest needle',
      });
      expect(
        (found['data']['messages'] as List).single['text'],
        'oldest needle',
      );
      final page = await rig.invoke('MeshCoreQueryMessages', {
        'radioKey': radio.radioKey,
        'limit': 2,
      });
      expect(page['data']['hasMore'], isTrue);
      final older = await rig.invoke('MeshCoreQueryMessages', {
        'radioKey': radio.radioKey,
        'limit': 2,
        'before': page['data']['before'],
      });
      expect(
        (older['data']['messages'] as List).last['id'],
        lessThan((page['data']['messages'] as List).first['id']),
      );
      final stale = await rig.invoke('MeshCoreQueryMessages', {
        'radioKey': 'wrong-radio',
      });
      expect(stale['ok'], isFalse);
      final routed = await rig.invoke('MeshCoreRouting', {
        'radioKey': radio.radioKey,
        'key': bytesToHex(_key(2)),
        'mode': 'manual',
        'width': 2,
        'path': '10203040',
      });
      expect(routed['ok'], isTrue);
      final secret = bytesToHex(Uint8List.fromList(List.filled(16, 7)));
      final added = await rig.invoke('MeshCoreAddChannel', {
        'radioKey': radio.radioKey,
        'name': 'Private snapshot',
        'secret': secret,
      });
      expect(added['ok'], isTrue);
      final removed = await rig.invoke('MeshCoreRemoveContact', {
        'radioKey': radio.radioKey,
        'key': bytesToHex(_key(1)),
      });
      expect(removed['ok'], isTrue);
      final snapshot = (await db.meshcore.snapshot(radio.radioKey))!;
      expect(snapshot['blockedBookKeys'], contains(bytesToHex(_key(1))));
      expect(snapshot['channels'].toString().contains(secret), isFalse);
      expect(
        snapshot['channels'].toString().contains(
          MeshCoreConst.publicChannelSecretHex,
        ),
        isFalse,
      );
      await rig.dispose();
      final restarted = _Rig({});
      addTearDown(restarted.dispose);
      final offline = await restarted.invoke('MeshCoreQueryMessages', {
        'radioKey': radio.radioKey,
        'query': 'oldest needle',
      });
      expect(offline['ok'], isTrue);
      final offlineRoute = await restarted.invoke('MeshCoreRouting', {
        'radioKey': radio.radioKey,
        'key': bytesToHex(_key(2)),
      });
      expect(offlineRoute['data']['route']['mode'], 'manual');
      expect(offlineRoute['data']['route']['path'], '10203040');
      expect(
        (offlineRoute['data']['history'] as List).last['source'],
        'manual',
      );
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreState') as Map)['state'],
        'disconnected',
      );
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreInfo') as Map)['publicKey'],
        radio.radioKey,
      );
      final contacts =
          DataBroker.getValueDynamic(204, 'MeshCoreContacts') as List;
      expect(
        contacts.singleWhere(
          (c) => c['key'] == bytesToHex(_key(1)),
        )['onDevice'],
        isFalse,
      );
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreChannels') as List)
            .first['name'],
        'Public',
      );
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreChannels') as List)
            .last['name'],
        'Private snapshot',
      );
    },
  );

  testWidgets(
    'incoming unread counts are radio-scoped and query requests do not mark messages read',
    (tester) async {
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      radio.receive([
        MeshCoreResp.channelMsgRecvV3,
        0,
        0,
        0,
        0,
        0xff,
        0,
        ..._u32(1),
        ...utf8.encode('Alice: incoming'),
      ]);
      await _flush(tester);
      final key = rig.messages.values.single.conversationKey;
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreUnread') as Map)['counts'],
        {key: 1},
      );
      final query = rig.invoke('MeshCoreQueryMessages', {
        'radioKey': radio.radioKey,
      });
      await _flush(tester);
      expect((await query)['ok'], isTrue);
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreUnread') as Map)['counts'],
        {key: 1},
      );
      final read = rig.invoke('MeshCoreMarkRead', {
        'radioKey': radio.radioKey,
        'kind': 'group',
        'peer': rig.messages.values.single.peer,
        'throughId': rig.messages.values.single.id,
      });
      await _flush(tester);
      expect((await read)['ok'], isTrue);
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreUnread') as Map)['counts'],
        isEmpty,
      );
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'one outstanding send per peer and four globally, advancing on ACK',
    (tester) async {
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreState') as Map)['state'],
        'connected',
      );
      rig.send(radio, 1, 'first');
      rig.send(radio, 1, 'second');
      for (var i = 2; i <= 5; i++) {
        rig.send(radio, i, 'peer $i');
      }
      await _flush(tester);
      expect(rig.results.where((r) => r['ok'] == true), hasLength(6));
      expect(radio.directFrames, hasLength(4));
      expect(radio.directFrames.map((f) => utf8.decode(f.sublist(13))), [
        'first',
        'peer 2',
        'peer 3',
        'peer 4',
      ]);
      radio.ack(1);
      await _flush(tester);
      expect(utf8.decode(radio.directFrames.last.sublist(13)), 'second');
      final delivered = rig.messages.values.singleWhere(
        (m) => m.text == 'first',
      );
      expect(delivered.state, MeshCoreDelivery.delivered);
      expect(delivered.roundTripMs, 123);
      expect(delivered.pathBytes, [0xaa, 0xbb, 0xcc, 0xdd]);
      expect(delivered.pathHashWidth, 2);
      radio.ack(2);
      await _flush(tester);
      expect(utf8.decode(radio.directFrames.last.sublist(13)), 'peer 5');
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'ACK before SEND reply is retained, without retrying delivered messages',
    (tester) async {
      final radio = _Radio(100)..earlyAck = true;
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      rig.send(radio, 1, 'early');
      rig.send(radio, 1, 'next');
      await _flush(tester);
      expect(radio.directFrames, hasLength(2));
      expect(
        rig.messages.values.map((m) => m.state),
        everyElement(MeshCoreDelivery.delivered),
      );
      await tester.pump(const Duration(seconds: 60));
      await _flush(tester);
      expect(radio.directFrames, hasLength(2));
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'three attempts end in flood and allow a late ACK after releasing the queue',
    (tester) async {
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      rig.send(radio, 1, 'first');
      rig.send(radio, 1, 'second');
      await _flush(tester);
      radio.holdDirect = true;
      await tester.pump(const Duration(seconds: 8));
      await _flush(tester);
      expect(
        rig.messages.values.singleWhere((m) => m.text == 'first').retryCount,
        1,
      );
      radio.replyDirect(2);
      await _flush(tester);
      radio.holdDirect = false;
      for (var i = 0; i < 2; i++) {
        await tester.pump(const Duration(seconds: 8));
        await _flush(tester);
      }
      expect(radio.directFrames.map((f) => f[2]), [0, 1, 2, 0]);
      expect(
        radio.sent.where((f) => f[0] == MeshCoreCmd.resetPath),
        hasLength(1),
      );
      final failed = rig.messages.values.singleWhere((m) => m.text == 'first');
      expect(failed.state, MeshCoreDelivery.failed);
      expect(failed.retryCount, 2);
      expect(failed.error, contains('No acknowledgment'));
      expect(failed.pathBytes, isNull);
      radio.ack(1, rtt: 20000);
      await _flush(tester);
      final delivered = rig.messages[failed.id]!;
      expect(delivered.state, MeshCoreDelivery.delivered);
      expect(delivered.roundTripMs, 20000);
      expect(delivered.error, isNull);
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'clearing cancels queued sends and late replies cannot resurrect messages',
    (tester) async {
      final radio = _Radio(100)..holdDirect = true;
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      rig.send(radio, 1, 'first');
      rig.send(radio, 1, 'second');
      await _flush(tester);
      rig.request('MeshCoreClearMessages', {
        'radioKey': radio.radioKey,
        'kind': 'user',
        'peer': radio.peer(1),
      });
      await _flush(tester);
      rig.messages.clear();
      radio.replyDirect(1);
      radio.ack(1);
      await _flush(tester);
      await tester.pump(const Duration(seconds: 60));
      await _flush(tester);
      rig.request('RequestMeshCoreMessages');
      expect(rig.messages, isEmpty);
      expect(radio.directFrames, hasLength(1));

      radio.holdGroup = true;
      rig.request('MeshCoreSendGroup', {
        'radioKey': radio.radioKey,
        'peer': channelKeyForSecret(publicChannelSecret()),
        'text': 'group pending',
      });
      await _flush(tester);
      rig.request('MeshCoreClearMessages', {'radioKey': radio.radioKey});
      await _flush(tester);
      rig.messages.clear();
      radio.receive([MeshCoreResp.ok]);
      await _flush(tester);
      expect(rig.messages, isEmpty);
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'switching radios cancels queued work and rejects stale and oversized requests',
    (tester) async {
      final a = _Radio(100)..holdDirect = true;
      final b = _Radio(150);
      final rig = _Rig({'a': a, 'b': b});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      rig.send(a, 1, 'active A');
      rig.send(a, 1, 'queued A');
      await _flush(tester);
      rig.connect('b');
      await _flush(tester);
      expect(
        a.closed,
        isTrue,
        reason: '${DataBroker.getValueDynamic(204, 'MeshCoreState')}',
      );
      expect(rig.messages, isEmpty);
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreState') as Map)['radioKey'],
        b.radioKey,
      );
      rig.send(a, 1, 'stale');
      rig.send(b, 1, 'é' * 79);
      rig.send(b, 6, 'allowed');
      await _flush(tester);
      expect(
        rig.results.where((r) => r['requestId'] == 'stale').single['ok'],
        isFalse,
      );
      expect(
        rig.results.where((r) => r['requestId'] == 'é' * 79).single['ok'],
        isFalse,
      );
      expect(b.directFrames, hasLength(1));
      expect(utf8.decode(b.directFrames.single.sublist(13)), 'allowed');
      b.ack(1);
      await tester.pump(const Duration(seconds: 60));
      await _flush(tester);
      expect(b.directFrames, hasLength(1));
      await tester.runAsync(rig.dispose);
    },
  );

  test(
    'legacy history is assigned once and scoped history survives switching and restart',
    () async {
      final db = await AppDatabase.openInMemory();
      await db.meshcore.insert(
        MeshCoreMessage(
          time: DateTime.now(),
          senderTime: 1,
          kind: 'user',
          peer: 'legacy-peer',
          outgoing: false,
          sender: 'Legacy',
          text: 'legacy',
          state: 'received',
        ),
      );
      final a = _Radio(100);
      final b = _Radio(150);
      final aAgain = _Radio(100);
      final failed = _Radio(80)..failContacts = true;
      final rig = _Rig({'a': a, 'b': b, 'a-again': aAgain, 'failed': failed});
      addTearDown(rig.dispose);
      Future<void> connect(String id, {String state = 'connected'}) async {
        final done = Completer<void>();
        final listener = DataBrokerClient();
        listener.subscribe(
          deviceId: 204,
          name: 'MeshCoreState',
          callback: (_, _, data) {
            if (data is Map && data['state'] == state && !done.isCompleted) {
              done.complete();
            }
          },
        );
        rig.connect(id);
        await done.future.timeout(const Duration(seconds: 5));
        listener.dispose();
      }

      await connect('failed', state: 'error');
      expect(await db.meshcore.recent(10, radioKey: ''), hasLength(1));
      await connect('a');
      expect(rig.messages.values.single.text, 'legacy');
      expect(
        (await db.meshcore.recent(10, radioKey: a.radioKey)).single.text,
        'legacy',
      );
      await connect('b');
      expect(rig.messages, isEmpty);
      expect(await db.meshcore.recent(10, radioKey: b.radioKey), isEmpty);
      await connect('a-again');
      expect(rig.messages.values.single.text, 'legacy');
      await rig.dispose();
      final restarted = _Rig({});
      addTearDown(restarted.dispose);
      final done = Completer<void>();
      final listener = DataBrokerClient();
      listener.subscribe(
        deviceId: 204,
        name: 'MeshCoreMessageList',
        callback: (_, _, data) {
          if (data is Map &&
              (data['messages'] as List).isNotEmpty &&
              !done.isCompleted) {
            done.complete();
          }
        },
      );
      await done.future.timeout(const Duration(seconds: 5));
      expect(restarted.messages.values.single.radioKey, a.radioKey);
      listener.dispose();
    },
  );

  testWidgets('expired ACKs do not deliver a fresh manual retry', (
    tester,
  ) async {
    final radio = _Radio(100);
    final rig = _Rig({'a': radio});
    addTearDown(rig.dispose);
    rig.connect('a');
    await _flush(tester);
    rig.send(radio, 1, 'retry');
    await _flush(tester);
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(seconds: 8));
      await _flush(tester);
    }
    final failed = rig.messages.values.single;
    expect(failed.state, 'failed');
    await tester.pump(const Duration(seconds: 31));
    radio.ack(1);
    await _flush(tester);
    expect(rig.messages.values.single.state, 'failed');
    rig.request('MeshCoreResend', {
      'id': failed.id,
      'radioKey': radio.radioKey,
    });
    await _flush(tester);
    final retried = rig.messages.values.single;
    expect(retried.retryCount, 0);
    expect(retried.senderTime, greaterThan(failed.senderTime));
    expect(retried.error, isNull);
    expect(retried.roundTripMs, isNull);
    radio.ack(1);
    await _flush(tester);
    expect(rig.messages.values.single.state, 'sent');
    radio.ack(4);
    await _flush(tester);
    expect(rig.messages.values.single.state, 'delivered');
    await tester.runAsync(rig.dispose);
  });

  testWidgets(
    'group text reserves sender bytes and unknown peers are explicitly rejected',
    (tester) async {
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      final groupKey = channelKeyForSecret(publicChannelSecret());
      for (final text in ['é' * 74, '${'é' * 74}x']) {
        rig.request('MeshCoreSendGroup', {
          'peer': groupKey,
          'text': text,
          'radioKey': radio.radioKey,
          'requestId': text,
        });
      }
      rig.request('MeshCoreSendDirect', {
        'peer': 'ffffffffffff',
        'text': 'unknown',
        'radioKey': radio.radioKey,
        'requestId': 'unknown',
      });
      await _flush(tester);
      expect(
        radio.sent.where((f) => f[0] == MeshCoreCmd.sendChannelTxtMsg),
        hasLength(1),
      );
      expect(
        rig.results.where((r) => r['requestId'] == '${'é' * 74}x').single['ok'],
        isFalse,
      );
      expect(
        rig.results.where((r) => r['requestId'] == 'unknown').single['error'],
        contains('Unknown or ambiguous contact'),
      );
      expect(radio.directFrames, isEmpty);
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'default and per-channel flood scopes are applied to outgoing groups',
    (tester) async {
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);

      final defaultScope = rig.invoke('MeshCoreSetDefaultFloodScope', {
        'radioKey': radio.radioKey,
        'name': 'pt',
      });
      await _flush(tester);
      expect((await defaultScope)['ok'], isTrue);
      expect(radio.defaultFloodScope, '#pt');

      final channelScope = rig.invoke('MeshCoreSetChannelFloodScope', {
        'radioKey': radio.radioKey,
        'index': 0,
        'mode': 'region',
        'name': 'pt-lisboa',
      });
      await _flush(tester);
      expect((await channelScope)['ok'], isTrue);
      final channels =
          rig.broker.getValueDynamic(204, 'MeshCoreChannels') as List;
      expect(channels.single['floodScopeName'], '#pt-lisboa');

      rig.request('MeshCoreSendGroup', {
        'radioKey': radio.radioKey,
        'peer': channelKeyForSecret(publicChannelSecret()),
        'text': 'scoped message',
      });
      await _flush(tester);
      final scopeKey = meshCoreRegionKey('#pt-lisboa');
      final scopedFrames = radio.sent
          .where((frame) => frame[0] == MeshCoreCmd.setFloodScopeKey)
          .toList();
      expect(scopedFrames, hasLength(2));
      expect(scopedFrames.first, [54, 0, ...scopeKey]);
      expect(scopedFrames.last, [54, 0]);
      await tester.runAsync(rig.dispose);
    },
  );

  test(
    'storage failure rejects sends rather than accepting memory-only success',
    () async {
      final db = await AppDatabase.openInMemory();
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      final connected = Completer<void>();
      rig.broker.subscribe(
        deviceId: 204,
        name: 'MeshCoreState',
        callback: (_, _, data) {
          if (data is Map &&
              data['state'] == 'connected' &&
              !connected.isCompleted) {
            connected.complete();
          }
        },
      );
      rig.connect('a');
      await connected.future.timeout(const Duration(seconds: 5));
      await db.db.execute('DROP TABLE meshcore_messages');
      final rejected = Completer<void>();
      rig.broker.subscribe(
        deviceId: 204,
        name: 'MeshCoreResult',
        callback: (_, _, data) {
          if (data is Map &&
              data['requestId'] == 'cannot persist' &&
              !rejected.isCompleted) {
            rejected.complete();
          }
        },
      );
      rig.send(radio, 1, 'cannot persist');
      await rejected.future.timeout(const Duration(seconds: 5));
      final result = rig.results.singleWhere(
        (r) => r['requestId'] == 'cannot persist',
      );
      expect(result['ok'], isFalse);
      expect(result['error'], contains('Unable to store message'));
      expect(radio.directFrames, isEmpty);
      expect(rig.messages, isEmpty);
    },
  );

  testWidgets(
    'switching during handshake cannot publish stale companion data',
    (tester) async {
      final a = _Radio(100)..holdChannels = true;
      final b = _Radio(150);
      final rig = _Rig({'a': a, 'b': b});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreState') as Map)['state'],
        'syncing',
      );
      rig.connect('b');
      await _flush(tester);
      expect(a.closed, isTrue);
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreState') as Map)['state'],
        'connected',
      );
      expect(
        (DataBroker.getValueDynamic(204, 'MeshCoreInfo') as Map)['publicKey'],
        b.radioKey,
      );
      await tester.runAsync(rig.dispose);
    },
  );

  testWidgets(
    'an address-book entry cannot override an ambiguous on-air key prefix',
    (tester) async {
      final radio = _Radio(100);
      final rig = _Rig({'a': radio});
      addTearDown(rig.dispose);
      rig.connect('a');
      await _flush(tester);
      DataBroker.dispatch(
        deviceId: 0,
        name: 'Stations',
        data: [
          StationInfo(
            callsign: bytesToHex(_key(1)),
            name: 'Primary',
            stationType: StationType.meshCore,
          ).toJson(),
        ],
      );
      final collision = _key(1)..[31] = 200;
      radio.receive([
        MeshCorePush.newAdvert,
        ...collision,
        MeshCoreAdvType.chat,
        0,
        0xff,
        ...List.filled(64, 0),
        ..._fixed('Collision', 32),
        ...List.filled(16, 0),
      ]);
      await _flush(tester);
      rig.send(radio, 1, 'ambiguous');
      await _flush(tester);
      expect(
        rig.results.singleWhere((r) => r['requestId'] == 'ambiguous')['ok'],
        isFalse,
      );
      expect(radio.directFrames, isEmpty);
      await tester.runAsync(rig.dispose);
    },
  );
}
