/*
Copyright 2026 Ylian Saint-Hilaire

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

   http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
*/

import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../meshcore/meshcore_message.dart';
import '../../meshcore/meshcore_block_list.dart';

/// Persists MeshCore direct and group message history (`meshcore_messages`).
/// The companion radio deletes messages once they are synced, so this is the
/// only copy after they reach HTCommander.
class MeshCoreDao {
  MeshCoreDao(this._db);

  final Database _db;

  static const String _table = 'meshcore_messages';

  static Future<void> createSchema(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_table (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        time_ms INTEGER NOT NULL,
        sender_time INTEGER NOT NULL DEFAULT 0,
        kind TEXT NOT NULL,
        peer TEXT NOT NULL,
        outgoing INTEGER NOT NULL,
        sender TEXT,
        text TEXT NOT NULL,
        path_len INTEGER,
        snr REAL,
        state TEXT NOT NULL,
        ack_tag INTEGER,
        radio_key TEXT NOT NULL DEFAULT '',
        retry_count INTEGER NOT NULL DEFAULT 0,
        round_trip_ms INTEGER,
        error TEXT,
        path_bytes TEXT,
        path_hash_width INTEGER,
        region_scoped INTEGER,
        region_scope_code TEXT,
        repeat_count INTEGER NOT NULL DEFAULT 0,
        reactions_json TEXT NOT NULL DEFAULT '[]'
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_meshcore_time ON $_table(time_ms)',
    );
    await _createRadioIndex(db);
    await createClientSchema(db);
  }

  static Future<void> createClientSchema(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS meshcore_radios (
        radio_key TEXT PRIMARY KEY, snapshot TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS meshcore_read_state (
        radio_key TEXT NOT NULL, kind TEXT NOT NULL, peer TEXT NOT NULL,
        last_read_id INTEGER NOT NULL,
        PRIMARY KEY (radio_key, kind, peer)
      )
    ''');
  }

  static Future<void> addClientState(DatabaseExecutor db) async {
    await createClientSchema(db);
    await db.execute('''
      INSERT OR IGNORE INTO meshcore_read_state
      SELECT radio_key, kind, peer, MAX(id) FROM $_table
      GROUP BY radio_key, kind, peer
    ''');
  }

  static Future<void> addRadioIdentity(DatabaseExecutor db) async {
    await _addColumnIfMissing(db, 'radio_key', "TEXT NOT NULL DEFAULT ''");
    await _addColumnIfMissing(db, 'retry_count', 'INTEGER NOT NULL DEFAULT 0');
    await _addColumnIfMissing(db, 'round_trip_ms', 'INTEGER');
    await _addColumnIfMissing(db, 'error', 'TEXT');
    await _addColumnIfMissing(db, 'path_bytes', 'TEXT');
    await _addColumnIfMissing(db, 'path_hash_width', 'INTEGER');
    await _createRadioIndex(db);
  }

  static Future<void> addRepeatCount(DatabaseExecutor db) =>
      _addColumnIfMissing(db, 'repeat_count', 'INTEGER NOT NULL DEFAULT 0');

  static Future<void> addReactions(DatabaseExecutor db) =>
      _addColumnIfMissing(db, 'reactions_json', "TEXT NOT NULL DEFAULT '[]'");

  static Future<void> addRegionScope(DatabaseExecutor db) async {
    await _addColumnIfMissing(db, 'region_scoped', 'INTEGER');
    await _addColumnIfMissing(db, 'region_scope_code', 'TEXT');
  }

  static Future<void> _addColumnIfMissing(
    DatabaseExecutor db,
    String name,
    String declaration,
  ) async {
    final columns = await db.rawQuery('PRAGMA table_info($_table)');
    if (columns.any((column) => column['name'] == name)) return;
    await db.execute('ALTER TABLE $_table ADD COLUMN $name $declaration');
  }

  static Future<void> _createRadioIndex(DatabaseExecutor db) => db.execute(
    'CREATE INDEX IF NOT EXISTS idx_meshcore_radio_time '
    'ON $_table(radio_key, time_ms, id)',
  );

  /// Legacy rows are claimed once, by the first radio connected after upgrade.
  Future<int> claimLegacyHistory(String radioKey) {
    if (radioKey.isEmpty) throw ArgumentError.value(radioKey, 'radioKey');
    return _db.transaction((txn) async {
      final claimed = await txn.update(_table, {
        'radio_key': radioKey,
      }, where: "radio_key = ''");
      await txn.rawInsert(
        '''
        INSERT INTO meshcore_read_state (radio_key, kind, peer, last_read_id)
        SELECT ?, kind, peer, last_read_id FROM meshcore_read_state WHERE radio_key = ''
        ON CONFLICT (radio_key, kind, peer) DO UPDATE SET
          last_read_id = MAX(last_read_id, excluded.last_read_id)
      ''',
        [radioKey],
      );
      await txn.delete('meshcore_read_state', where: "radio_key = ''");
      return claimed;
    });
  }

  Future<void> saveSnapshot(
    String radioKey,
    Map<String, dynamic> snapshot,
  ) async {
    await _db.insert('meshcore_radios', {
      'radio_key': radioKey,
      'snapshot': jsonEncode(snapshot),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>?> snapshot(String radioKey) async {
    final rows = await _db.query(
      'meshcore_radios',
      where: 'radio_key = ?',
      whereArgs: [radioKey],
    );
    return rows.isEmpty
        ? null
        : jsonDecode(rows.single['snapshot'] as String) as Map<String, dynamic>;
  }

  Future<List<MeshCoreMessage>> query({
    required String radioKey,
    int limit = 101,
    String? kind,
    String? peer,
    String text = '',
    int? beforeTime,
    int? beforeId,
    MeshCoreBlockList blocks = const MeshCoreBlockList(),
  }) async {
    final where = ['radio_key = ?'];
    final args = <Object?>[radioKey];
    final filter = _blockFilter(blocks);
    where.add(filter.sql);
    args.addAll(filter.args);
    if (kind != null && peer != null) {
      where.add('kind = ? AND peer = ?');
      args.addAll([kind, peer]);
    }
    if (text.isNotEmpty) {
      final escaped = text
          .replaceAll(r'\', r'\\')
          .replaceAll('%', r'\%')
          .replaceAll('_', r'\_');
      where.add(r"(text LIKE ? ESCAPE '\' OR sender LIKE ? ESCAPE '\')");
      args.addAll(['%$escaped%', '%$escaped%']);
    }
    if (beforeTime != null && beforeId != null) {
      where.add('(time_ms < ? OR (time_ms = ? AND id < ?))');
      args.addAll([beforeTime, beforeTime, beforeId]);
    }
    final rows = await _db.query(
      _table,
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'time_ms DESC, id DESC',
      limit: limit,
    );
    return rows.reversed.map(MeshCoreMessage.fromRow).toList();
  }

  Future<bool> markRead(
    String radioKey,
    String kind,
    String peer,
    int throughId,
  ) async {
    await _db.rawInsert(
      '''
      INSERT INTO meshcore_read_state (radio_key, kind, peer, last_read_id)
      SELECT radio_key, kind, peer, id FROM $_table
      WHERE id = ? AND radio_key = ? AND kind = ? AND peer = ?
      ON CONFLICT (radio_key, kind, peer) DO UPDATE SET
        last_read_id = MAX(last_read_id, excluded.last_read_id)
    ''',
      [throughId, radioKey, kind, peer],
    );
    final rows = await _db.query(
      _table,
      columns: ['id'],
      where: 'id = ? AND radio_key = ? AND kind = ? AND peer = ?',
      whereArgs: [throughId, radioKey, kind, peer],
    );
    return rows.isNotEmpty;
  }

  static ({String sql, List<String> args}) _blockFilter(
    MeshCoreBlockList blocks, {
    String prefix = '',
  }) {
    final conditions = <String>[];
    final args = <String>[];
    for (final kind in [MeshCoreKind.group, MeshCoreKind.user]) {
      final ids = blocks.entries
          .where((entry) => entry.kind == kind)
          .map((entry) => entry.id)
          .toList();
      if (ids.isEmpty) continue;
      final column = kind == MeshCoreKind.group
          ? "COALESCE(${prefix}sender, '')"
          : 'lower(${prefix}peer)';
      conditions.add(
        "(${prefix}kind = '$kind' AND $column IN (${List.filled(ids.length, '?').join(',')}))",
      );
      args.addAll(ids);
    }
    return (
      sql: conditions.isEmpty
          ? '1'
          : '(${prefix}outgoing != 0 OR NOT (${conditions.join(' OR ')}))',
      args: args,
    );
  }

  Future<Map<String, int>> unread(
    String radioKey, {
    MeshCoreBlockList blocks = const MeshCoreBlockList(),
  }) async {
    final filter = _blockFilter(blocks, prefix: 'm.');
    final rows = await _db.rawQuery(
      '''
      SELECT m.kind, m.peer, COUNT(*) AS unread FROM $_table AS m
      LEFT JOIN meshcore_read_state AS r ON r.radio_key = m.radio_key AND r.kind = m.kind AND r.peer = m.peer
      WHERE m.radio_key = ? AND m.outgoing = 0 AND m.id > COALESCE(r.last_read_id, 0)
        AND ${filter.sql}
      GROUP BY m.kind, m.peer
    ''',
      [radioKey, ...filter.args],
    );
    return {
      for (final row in rows)
        '${row['kind']}:${row['peer']}': row['unread'] as int,
    };
  }

  /// Inserts [message] and returns its row id.
  Future<int> insert(MeshCoreMessage message) =>
      _db.insert(_table, message.toRow());

  Future<void> updateMessage(MeshCoreMessage message) async {
    await _db.update(
      _table,
      message.toRow(),
      where: 'id = ? AND radio_key = ?',
      whereArgs: [message.id, message.radioKey],
    );
  }

  /// Returns the most recent [limit] messages, oldest first.
  Future<List<MeshCoreMessage>> recent(
    int limit, {
    required String radioKey,
  }) async {
    final rows = await _db.query(
      _table,
      where: 'radio_key = ?',
      whereArgs: [radioKey],
      orderBy: 'time_ms DESC, id DESC',
      limit: limit,
    );
    return rows.reversed.map(MeshCoreMessage.fromRow).toList();
  }

  /// Deletes one conversation, or everything when [kind] is null.
  Future<void> clear({
    required String radioKey,
    String? kind,
    String? peer,
  }) async {
    if (kind == null || peer == null) {
      await _db.delete(_table, where: 'radio_key = ?', whereArgs: [radioKey]);
    } else {
      await _db.delete(
        _table,
        where: 'radio_key = ? AND kind = ? AND peer = ?',
        whereArgs: [radioKey, kind, peer],
      );
    }
  }

  /// Keeps only the newest [maxEntries] messages. A value <= 0 means unlimited.
  Future<void> enforceLimit(int maxEntries) async {
    if (maxEntries <= 0) return;
    await _db.rawDelete(
      'DELETE FROM $_table WHERE id NOT IN '
      '(SELECT id FROM $_table AS newest WHERE newest.radio_key = $_table.radio_key '
      'ORDER BY time_ms DESC, id DESC LIMIT ?)',
      [maxEntries],
    );
  }
}
