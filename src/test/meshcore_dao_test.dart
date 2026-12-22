import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/meshcore/meshcore_message.dart';
import 'package:htcommander/meshcore/meshcore_block_list.dart';
import 'package:htcommander/services/db/app_database_io.dart';
import 'package:htcommander/services/db/meshcore_dao.dart';

MeshCoreMessage _msg(
  int t,
  String peer, {
  bool out = false,
  String text = 'x',
  String radioKey = 'radio-a',
}) => MeshCoreMessage(
  radioKey: radioKey,
  time: DateTime.fromMillisecondsSinceEpoch(t),
  senderTime: t ~/ 1000,
  kind: MeshCoreKind.user,
  peer: peer,
  outgoing: out,
  sender: 'Alice',
  text: text,
  pathLen: 2,
  snr: -3.25,
  state: out ? MeshCoreDelivery.pending : MeshCoreDelivery.received,
);

void main() {
  late AppDatabase db;

  setUp(() async {
    db = await AppDatabase.openInMemory();
  });

  tearDown(() async {
    await AppDatabase.close();
  });

  test('round-trips messages oldest first', () async {
    final a = _msg(2000, 'aa', text: 'second');
    final b = _msg(1000, 'aa', text: 'first');
    a.id = await db.meshcore.insert(a);
    b.id = await db.meshcore.insert(b);
    final rows = await db.meshcore.recent(10, radioKey: 'radio-a');
    expect(rows.map((m) => m.text), ['first', 'second']);
    expect(rows.first.snr, -3.25);
    expect(rows.first.pathLen, 2);
    expect(rows.first.id, b.id);
  });

  test('persists message reactions in history', () async {
    final message = _msg(1000, 'aa', text: 'hello')
      ..reactions = [
        const MeshCoreReaction(emoji: '👍', sender: '010203040506'),
        const MeshCoreReaction(emoji: '❤️', sender: 'Bob'),
      ];
    message.id = await db.meshcore.insert(message);

    final restored = (await db.meshcore.recent(10, radioKey: 'radio-a')).single;
    expect(restored.reactions, message.reactions);
  });

  test('persists received region scope metadata', () async {
    final message = _msg(1000, 'channel')
      ..regionScoped = true
      ..regionScopeCode = '1a2b';
    message.id = await db.meshcore.insert(message);

    final restored = (await db.meshcore.recent(10, radioKey: 'radio-a')).single;
    expect(restored.regionScoped, isTrue);
    expect(restored.regionScopeCode, '1a2b');
    expect(MeshCoreMessage.fromJson(restored.toJson()).regionScoped, isTrue);
    expect(MeshCoreMessage.fromJson(restored.toJson()).regionScopeCode, '1a2b');
  });

  test(
    'blocking filters before pagination and unread counting, without deleting history',
    () async {
      const directPeer = '010203040506';
      const otherPeer = '020304050607';
      const blocks = MeshCoreBlockList([
        MeshCoreBlockedStation(
          kind: 'group',
          id: "B\u00f6b's",
          name: "B\u00f6b's",
        ),
        MeshCoreBlockedStation(kind: 'user', id: directPeer, name: 'Old name'),
      ]);
      final messages = [
        MeshCoreMessage.fromJson({
          ..._msg(1000, 'public').toJson(),
          'kind': 'group',
          'sender': "B\u00f6b's",
        }),
        _msg(2000, otherPeer),
        _msg(3000, directPeer),
        MeshCoreMessage.fromJson({
          ..._msg(4000, 'public', out: true).toJson(),
          'kind': 'group',
          'sender': "B\u00f6b's",
        }),
        MeshCoreMessage.fromJson({
          ..._msg(5000, 'public').toJson(),
          'kind': 'group',
          'sender': '',
        }),
        MeshCoreMessage.fromJson({
          ..._msg(6000, 'public', radioKey: 'radio-b').toJson(),
          'kind': 'group',
          'sender': "B\u00f6b's",
        }),
      ];
      for (final message in messages) {
        message.id = await db.meshcore.insert(message);
      }
      final page = await db.meshcore.query(
        radioKey: 'radio-a',
        limit: 2,
        blocks: blocks,
      );
      expect(page.map((m) => m.id), [messages[3].id, messages[4].id]);
      final older = await db.meshcore.query(
        radioKey: 'radio-a',
        beforeTime: page.first.time.millisecondsSinceEpoch,
        beforeId: page.first.id,
        blocks: blocks,
      );
      expect(older.map((m) => m.id), [messages[1].id]);
      expect(await db.meshcore.unread('radio-a', blocks: blocks), {
        'user:$otherPeer': 1,
        'group:public': 1,
      });
      expect(
        await db.meshcore.query(radioKey: 'radio-b', blocks: blocks),
        isEmpty,
      );
      expect(await db.meshcore.query(radioKey: 'radio-a'), hasLength(5));
      expect(await db.meshcore.query(radioKey: 'radio-b'), hasLength(1));
    },
  );

  test('updates delivery state and ack tag', () async {
    final m = _msg(1000, 'aa', out: true);
    m.id = await db.meshcore.insert(m);
    m.state = MeshCoreDelivery.delivered;
    m.ackTag = 0xFFFFFFFF;
    m.senderTime = 9;
    m.retryCount = 2;
    m.repeatCount = 4;
    m.roundTripMs = 1250;
    m.pathBytes = [0xaa, 0xbb];
    m.pathHashWidth = 2;
    await db.meshcore.updateMessage(m);
    final row = (await db.meshcore.recent(1, radioKey: 'radio-a')).single;
    expect(row.state, MeshCoreDelivery.delivered);
    expect(row.ackTag, 0xFFFFFFFF);
    expect(row.outgoing, isTrue);
    expect(row.senderTime, 9);
    expect(row.retryCount, 2);
    expect(row.repeatCount, 4);
    expect(MeshCoreMessage.fromJson(row.toJson()).repeatCount, 4);
    expect(row.roundTripMs, 1250);
    expect(row.pathBytes, [0xaa, 0xbb]);
    expect(row.pathHashWidth, 2);
  });

  test('clears one conversation or everything, and enforces a limit', () async {
    for (var i = 0; i < 5; i++) {
      await db.meshcore.insert(_msg(1000 + i, i.isEven ? 'aa' : 'bb'));
    }
    await db.meshcore.clear(
      radioKey: 'radio-a',
      kind: MeshCoreKind.user,
      peer: 'bb',
    );
    expect(
      (await db.meshcore.recent(
        10,
        radioKey: 'radio-a',
      )).map((m) => m.peer).toSet(),
      {'aa'},
    );
    await db.meshcore.enforceLimit(2);
    expect((await db.meshcore.recent(10, radioKey: 'radio-a')).length, 2);
    await db.meshcore.clear(radioKey: 'radio-a');
    expect(await db.meshcore.recent(10, radioKey: 'radio-a'), isEmpty);
  });

  test('schema creation is idempotent for upgrades', () async {
    await MeshCoreDao.createSchema(db.db);
    expect(await db.meshcore.recent(1, radioKey: 'radio-a'), isEmpty);
  });

  for (final oldVersion in [1, 11]) {
    test(
      'v$oldVersion upgrade adds repeat counts without losing history',
      () async {
        final directory = await Directory.systemTemp.createTemp(
          'htcommander_meshcore_repeats_',
        );
        addTearDown(() async {
          await AppDatabase.close();
          await directory.delete(recursive: true);
        });
        final path = '${directory.path}\\history.sqlite';
        db = await AppDatabase.openFileForTesting(path);
        if (oldVersion == 1) {
          await db.db.execute('DROP TABLE meshcore_messages');
          await db.db.execute('DROP TABLE aprs_outbox');
          await db.db.execute('DROP TABLE aprs_observations');
          await db.db.execute(
            'ALTER TABLE comms_events DROP COLUMN sstv_signal_report_json',
          );
        } else {
          final message = _msg(1000, 'aa', out: true);
          await db.meshcore.insert(message);
          await db.db.execute(
            'ALTER TABLE meshcore_messages DROP COLUMN repeat_count',
          );
        }
        await db.db.execute('PRAGMA user_version = $oldVersion');
        await AppDatabase.close();
        db = await AppDatabase.openFileForTesting(path);
        if (oldVersion == 1) {
          await db.meshcore.insert(_msg(1000, 'aa', out: true));
        }
        final message = (await db.meshcore.recent(
          1,
          radioKey: 'radio-a',
        )).single;
        expect(message.text, 'x');
        expect(message.repeatCount, 0);
        message.repeatCount = 3;
        await db.meshcore.updateMessage(message);
        await AppDatabase.close();
        db = await AppDatabase.openFileForTesting(path);
        expect(
          (await db.meshcore.recent(1, radioKey: 'radio-a')).single.repeatCount,
          3,
        );
      },
    );
  }

  test(
    'v14 upgrade adds region scope metadata without losing history',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'htcommander_meshcore_scope_',
      );
      addTearDown(() async {
        await AppDatabase.close();
        await directory.delete(recursive: true);
      });
      final path = '${directory.path}\\history.sqlite';
      db = await AppDatabase.openFileForTesting(path);
      await db.meshcore.insert(_msg(1000, 'aa'));
      await db.db.execute(
        'ALTER TABLE meshcore_messages DROP COLUMN region_scoped',
      );
      await db.db.execute(
        'ALTER TABLE meshcore_messages DROP COLUMN region_scope_code',
      );
      await db.db.execute('PRAGMA user_version = 14');
      await AppDatabase.close();

      db = await AppDatabase.openFileForTesting(path);
      var message = (await db.meshcore.recent(1, radioKey: 'radio-a')).single;
      expect(message.text, 'x');
      expect(message.regionScoped, isNull);
      message
        ..regionScoped = true
        ..regionScopeCode = '1a2b';
      await db.meshcore.updateMessage(message);
      await AppDatabase.close();

      db = await AppDatabase.openFileForTesting(path);
      message = (await db.meshcore.recent(1, radioKey: 'radio-a')).single;
      expect(message.regionScoped, isTrue);
      expect(message.regionScopeCode, '1a2b');
    },
  );

  test(
    'history, updates, clearing and retention are isolated by radio',
    () async {
      final first = _msg(1000, 'same-peer');
      first.id = await db.meshcore.insert(first);
      for (var i = 0; i < 3; i++) {
        await db.meshcore.insert(
          _msg(2000 + i, 'same-peer', radioKey: 'radio-b'),
        );
      }
      final forged = _msg(9000, 'same-peer', radioKey: 'radio-b')
        ..id = first.id
        ..state = MeshCoreDelivery.failed;
      await db.meshcore.updateMessage(forged);
      expect(
        (await db.meshcore.recent(10, radioKey: 'radio-a')).single.state,
        MeshCoreDelivery.received,
      );
      await db.meshcore.enforceLimit(2);
      expect(await db.meshcore.recent(10, radioKey: 'radio-a'), hasLength(1));
      expect(await db.meshcore.recent(10, radioKey: 'radio-b'), hasLength(2));
      await db.meshcore.clear(
        radioKey: 'radio-b',
        kind: MeshCoreKind.user,
        peer: 'same-peer',
      );
      expect(await db.meshcore.recent(10, radioKey: 'radio-a'), hasLength(1));
      expect(await db.meshcore.recent(10, radioKey: 'radio-b'), isEmpty);
    },
  );

  test('v9 history migrates once to the first connected radio', () async {
    final directory = await Directory.systemTemp.createTemp(
      'htcommander_meshcore_migration_',
    );
    addTearDown(() async {
      await AppDatabase.close();
      await directory.delete(recursive: true);
    });
    final path = '${directory.path}\\history.sqlite';
    db = await AppDatabase.openFileForTesting(path);
    await db.db.execute('DROP TABLE meshcore_messages');
    await db.db.execute('''
      CREATE TABLE meshcore_messages (
        id INTEGER PRIMARY KEY AUTOINCREMENT, time_ms INTEGER NOT NULL,
        sender_time INTEGER NOT NULL DEFAULT 0, kind TEXT NOT NULL,
        peer TEXT NOT NULL, outgoing INTEGER NOT NULL, sender TEXT,
        text TEXT NOT NULL, path_len INTEGER, snr REAL, state TEXT NOT NULL,
        ack_tag INTEGER
      )
    ''');
    await db.db.insert('meshcore_messages', {
      'time_ms': 1,
      'kind': 'user',
      'peer': 'aa',
      'outgoing': 0,
      'text': 'legacy',
      'state': 'received',
    });
    await db.db.execute('PRAGMA user_version = 9');
    await AppDatabase.close();
    db = await AppDatabase.openFileForTesting(path);
    expect(await db.meshcore.claimLegacyHistory('radio-a'), 1);
    expect(await db.meshcore.claimLegacyHistory('radio-b'), 0);
    expect(
      (await db.meshcore.recent(10, radioKey: 'radio-a')).single.text,
      'legacy',
    );
    expect(await db.meshcore.recent(10, radioKey: 'radio-b'), isEmpty);
    expect(await db.meshcore.unread('radio-a'), isEmpty);
  });

  test(
    'cursor paging searches literal text and does not mix radios or conversations',
    () async {
      final ids = <int>[];
      for (var i = 0; i < 5; i++) {
        ids.add(
          await db.meshcore.insert(_msg(1000, 'aa', text: '100%_done $i')),
        );
      }
      await db.meshcore.insert(_msg(999, 'aa', text: '100 percent done'));
      await db.meshcore.insert(_msg(1000, 'other', text: '100%_done'));
      await db.meshcore.insert(
        _msg(1000, 'aa', radioKey: 'radio-b', text: '100%_done'),
      );
      final first = await db.meshcore.query(
        radioKey: 'radio-a',
        kind: 'user',
        peer: 'aa',
        text: '%_',
        limit: 2,
      );
      expect(first.map((m) => m.id), ids.sublist(3));
      final older = await db.meshcore.query(
        radioKey: 'radio-a',
        kind: 'user',
        peer: 'aa',
        text: '%_',
        limit: 2,
        beforeTime: first.first.time.millisecondsSinceEpoch,
        beforeId: first.first.id,
      );
      expect(older.map((m) => m.id), ids.sublist(1, 3));
      final last = await db.meshcore.query(
        radioKey: 'radio-a',
        kind: 'user',
        peer: 'aa',
        text: '%_',
        limit: 2,
        beforeTime: older.first.time.millisecondsSinceEpoch,
        beforeId: older.first.id,
      );
      expect(last.single.id, ids.first);
    },
  );

  test(
    'read markers are monotonic, durable and confined to their conversation',
    () async {
      final a = await db.meshcore.insert(_msg(1, 'aa'));
      final b = await db.meshcore.insert(_msg(2, 'aa'));
      await db.meshcore.insert(_msg(3, 'aa', out: true));
      final c = await db.meshcore.insert(_msg(4, 'bb', radioKey: 'radio-b'));
      expect(await db.meshcore.unread('radio-a'), {'user:aa': 2});
      expect(await db.meshcore.markRead('radio-a', 'user', 'aa', b), isTrue);
      expect(await db.meshcore.markRead('radio-a', 'user', 'aa', a), isTrue);
      expect(await db.meshcore.markRead('radio-a', 'user', 'aa', c), isFalse);
      expect(await db.meshcore.unread('radio-a'), isEmpty);
      expect(await db.meshcore.unread('radio-b'), {'user:bb': 1});
      await db.meshcore.insert(_msg(5, 'aa'));
      expect(await db.meshcore.unread('radio-a'), {'user:aa': 1});
      await db.meshcore.clear(radioKey: 'radio-a');
      expect(await db.meshcore.unread('radio-a'), isEmpty);
      expect(await db.meshcore.unread('radio-b'), {'user:bb': 1});
    },
  );

  test(
    'v10 client-state upgrade starts previous history read and snapshots are scoped',
    () async {
      await db.meshcore.insert(_msg(1, 'aa'));
      await db.db.execute('DROP TABLE meshcore_read_state');
      await db.db.execute('DROP TABLE meshcore_radios');
      await MeshCoreDao.addClientState(db.db);
      expect(await db.meshcore.unread('radio-a'), isEmpty);
      await db.meshcore.insert(_msg(2, 'aa'));
      expect(await db.meshcore.unread('radio-a'), {'user:aa': 1});
      await db.meshcore.saveSnapshot('radio-a', {
        'name': 'A',
        'blockedBookKeys': ['key-a'],
      });
      await db.meshcore.saveSnapshot('radio-b', {
        'name': 'B',
        'blockedBookKeys': [],
      });
      expect(await db.meshcore.snapshot('radio-a'), {
        'name': 'A',
        'blockedBookKeys': ['key-a'],
      });
      expect((await db.meshcore.snapshot('radio-b'))!['name'], 'B');
      expect(await db.meshcore.snapshot('unknown'), isNull);
    },
  );

  test('JSON form used across windows round-trips', () {
    final m = _msg(1234, 'cc', out: true)..ackTag = 42;
    final back = MeshCoreMessage.fromJson(m.toJson());
    expect(back.toJson(), m.toJson());
  });

  test('only incoming direct messages notify', () {
    expect(isDirectMessageToUs(_msg(1, 'aa')), isTrue);
    expect(isDirectMessageToUs(_msg(1, 'aa', out: true)), isFalse);
    final group = MeshCoreMessage(
      time: DateTime.now(),
      senderTime: 1,
      kind: MeshCoreKind.group,
      peer: 'chan',
      outgoing: false,
      sender: 'Bob',
      text: 'hi all',
      state: MeshCoreDelivery.received,
    );
    expect(isDirectMessageToUs(group), isFalse);
  });
}
