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

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:sqflite/sqflite.dart';

import '../../handlers/comms_handler.dart' show DecodedTextEntry;
import '../comms_history_search.dart';
import 'history_page.dart';

/// Persists Comms tab decoded-text / APRS message history (`comms_events`).
class CommsDao {
  CommsDao(this._db);

  final Database _db;

  static const String _table = 'comms_events';

  static Future<void> addSstvSignalReportColumn(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info($_table)');
    if (columns.any((column) => column['name'] == 'sstv_signal_report_json')) {
      return;
    }
    await db.execute(
      'ALTER TABLE $_table ADD COLUMN sstv_signal_report_json TEXT',
    );
  }

  /// Adds `original_text` if missing; older schema labels can already have it.
  static Future<void> addOriginalTextColumn(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info($_table)');
    if (columns.any((column) => column['name'] == 'original_text')) return;
    await db.execute('ALTER TABLE $_table ADD COLUMN original_text TEXT');
  }

  static const String _commsFilter =
      "(encoding != 'APRS' OR channel IS NULL OR channel NOT IN ('APRS', 'APRS-IS'))";

  /// Returns one archive page, optionally narrowed by [search]. The first page
  /// of an SQL-only search also reports the total number of matches.
  Future<Map<String, Object?>> page({
    List<int>? before,
    CommsHistorySearch? search,
  }) async {
    final (filter, args) = searchFilter(search);
    final page = await readHistoryPage(
      _db,
      table: _table,
      timeColumn: 'time_ms',
      before: before,
      filter: filter,
      filterArgs: args,
      matches: search != null && search.textNeedsUnicodeMatch
          ? search.matchesText
          : null,
      decode: (row) => _fromRow(row).toJson(),
    );
    if (search == null ||
        search.isEmpty ||
        search.textNeedsUnicodeMatch ||
        before != null) {
      return page;
    }
    final rows = await _db.rawQuery(
      'SELECT COUNT(*) AS n FROM $_table WHERE $filter',
      args,
    );
    return {...page, 'total': (rows.first['n'] as int?) ?? 0};
  }

  /// Builds the SQL predicate and arguments for [search]. Text containing
  /// non-ASCII characters is left to [CommsHistorySearch.matchesText].
  @visibleForTesting
  static (String, List<Object?>) searchFilter(CommsHistorySearch? search) {
    final predicates = <String>[_commsFilter];
    final args = <Object?>[];
    if (search != null) {
      final encodings = search.type.encodings;
      if (encodings.isNotEmpty) {
        predicates.add(
          'encoding IN (${List.filled(encodings.length, '?').join(',')})',
        );
        args.addAll(encodings);
      }
      switch (search.direction) {
        case CommsHistoryDirection.received:
          predicates.add('is_received = 1');
        case CommsHistoryDirection.sent:
          predicates.add('is_received = 0');
        case CommsHistoryDirection.all:
          break;
      }
      if (search.from != null) {
        predicates.add('time_ms >= ?');
        args.add(search.from!.millisecondsSinceEpoch);
      }
      if (search.to != null) {
        predicates.add('time_ms < ?');
        args.add(search.to!.millisecondsSinceEpoch);
      }
      if (search.text.isNotEmpty && !search.textNeedsUnicodeMatch) {
        final pattern =
            '%${search.text.replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m[0]}')}%';
        const columns = [
          'text',
          'original_text',
          'source',
          'destination',
          'channel',
        ];
        predicates.add(
          '(${columns.map((c) => "$c LIKE ? ESCAPE '\\'").join(' OR ')})',
        );
        args.addAll(List.filled(columns.length, pattern));
      }
    }
    return (predicates.map((p) => '($p)').join(' AND '), args);
  }

  /// Appends one history entry.
  Future<void> insert(DecodedTextEntry entry) async {
    await _db.insert(_table, _toRow(entry));
  }

  /// Batch-inserts entries in a single transaction (used by legacy import).
  Future<void> importAll(List<DecodedTextEntry> entries) async {
    if (entries.isEmpty) return;
    final batch = _db.batch();
    for (final entry in entries) {
      batch.insert(_table, _toRow(entry));
    }
    await batch.commit(noResult: true);
  }

  /// Returns the most recent [limit] entries in chronological order (oldest
  /// first), matching the order the flat-file store returned.
  Future<List<DecodedTextEntry>> recent(int limit) async {
    final rows = await _db.query(
      _table,
      orderBy: 'time_ms DESC, id DESC',
      limit: limit,
    );
    return rows.reversed.map(_fromRow).toList(growable: false);
  }

  /// Deletes all history.
  Future<void> clear() async {
    await _db.delete(_table);
  }

  Future<void> deleteRecordings(Set<String> filenames) async {
    final batch = _db.batch();
    const chunkSize = 500;
    final names = filenames.toList(growable: false);
    for (var i = 0; i < names.length; i += chunkSize) {
      final chunk = names.sublist(i, (i + chunkSize).clamp(0, names.length));
      batch.delete(
        _table,
        where:
            "encoding = 'Recording' AND filename IN "
            '(${List.filled(chunk.length, '?').join(',')})',
        whereArgs: chunk,
      );
    }
    await batch.commit(noResult: true);
  }

  /// SQL filter for APRS messages heard on the APRS channel or APRS-IS (the
  /// ones mirrored from the APRS tab).
  static const String _aprsMessageFilter =
      "encoding = 'APRS' AND channel IN ('APRS', 'APRS-IS')";

  /// Deletes the APRS messages for which [where] returns true, or all of them
  /// when [where] is null. Returns how many rows were deleted.
  Future<int> deleteAprsMessages({
    bool Function(DecodedTextEntry entry)? where,
  }) async {
    if (where == null) return _db.delete(_table, where: _aprsMessageFilter);
    const pageSize = 500;
    final ids = <int>[];
    var lastId = 0;
    while (true) {
      final rows = await _db.query(
        _table,
        where: '$_aprsMessageFilter AND id > ?',
        whereArgs: [lastId],
        orderBy: 'id',
        limit: pageSize,
      );
      if (rows.isEmpty) break;
      for (final row in rows) {
        final id = row['id'] as int;
        lastId = id;
        if (where(_fromRow(row))) ids.add(id);
      }
      if (rows.length < pageSize) break;
    }
    if (ids.isEmpty) return 0;
    final batch = _db.batch();
    for (var i = 0; i < ids.length; i += pageSize) {
      final chunk = ids.sublist(i, (i + pageSize).clamp(0, ids.length));
      batch.delete(
        _table,
        where: 'id IN (${List.filled(chunk.length, '?').join(',')})',
        whereArgs: chunk,
      );
    }
    await batch.commit(noResult: true);
    return ids.length;
  }

  /// Everything except [_aprsMessageFilter]: the events the Comms tab shows.
  static const String _commsEventFilter =
      "(encoding != 'APRS' OR channel IS NULL "
      "OR channel NOT IN ('APRS', 'APRS-IS'))";

  /// Returns the number of stored entries. With [includeAprsMessages] false,
  /// the APRS messages mirrored from the APRS tab are not counted.
  Future<int> count({bool includeAprsMessages = true}) async {
    final where = includeAprsMessages ? '' : ' WHERE $_commsEventFilter';
    final rows = await _db.rawQuery('SELECT COUNT(*) AS n FROM $_table$where');
    return (rows.first['n'] as int?) ?? 0;
  }

  /// Enforces retention caps. A value <= 0 means unlimited for that category.
  /// [maxAprs] limits entries with encoding `APRS`; [maxTotal] limits the
  /// Comms events, excluding the APRS messages mirrored from the APRS tab so
  /// busy APRS-IS traffic cannot push voice, SSTV or recordings out;
  /// [maxAprsMessages] limits those mirrored APRS messages. Runs as indexed
  /// DELETEs instead of rewriting a whole file.
  Future<void> enforceLimits({
    required int maxTotal,
    required int maxAprs,
    int maxAprsMessages = 0,
  }) async {
    if (maxAprs > 0) {
      await _trim("encoding = 'APRS'", maxAprs);
    }
    if (maxAprsMessages > 0) {
      await _trim(_aprsMessageFilter, maxAprsMessages);
    }
    if (maxTotal > 0) {
      await _trim(_commsEventFilter, maxTotal);
    }
  }

  /// Deletes all but the newest [keep] rows matching [filter].
  Future<void> _trim(String filter, int keep) async {
    await _db.rawDelete(
      'DELETE FROM $_table WHERE $filter AND id NOT IN '
      '(SELECT id FROM $_table WHERE $filter '
      'ORDER BY time_ms DESC, id DESC LIMIT ?)',
      [keep],
    );
  }

  static Map<String, Object?> _toRow(DecodedTextEntry entry) {
    final j = entry.toJson();
    final sarsat = j['sarsat'];
    final radiosonde = j['radiosonde'];
    final sstvSignalReport = j['sstvSignalReport'];
    return <String, Object?>{
      'time_ms': j['time'],
      'encoding': j['encoding'],
      'channel': j['channel'],
      'is_received': (j['isReceived'] as bool? ?? true) ? 1 : 0,
      'text': j['text'],
      'original_text': j['originalText'],
      'source': j['source'],
      'destination': j['destination'],
      'lat': j['latitude'],
      'lon': j['longitude'],
      'filename': j['filename'],
      'duration': j['duration'],
      'wpm': j['wpm'],
      'key_type': j['keyType'],
      'sarsat_json': sarsat == null ? null : jsonEncode(sarsat),
      'radiosonde_json': radiosonde == null ? null : jsonEncode(radiosonde),
      'sstv_signal_report_json': sstvSignalReport == null
          ? null
          : jsonEncode(sstvSignalReport),
    };
  }

  static DecodedTextEntry _fromRow(Map<String, Object?> row) {
    final sarsat = row['sarsat_json'] as String?;
    final radiosonde = row['radiosonde_json'] as String?;
    final sstvSignalReport = row['sstv_signal_report_json'] as String?;
    return DecodedTextEntry.fromJson(<String, dynamic>{
      'text': row['text'],
      'originalText': row['original_text'],
      'channel': row['channel'],
      'time': row['time_ms'],
      'isReceived': (row['is_received'] as int? ?? 1) != 0,
      'encoding': row['encoding'],
      'source': row['source'],
      'destination': row['destination'],
      'latitude': row['lat'],
      'longitude': row['lon'],
      'filename': row['filename'],
      'duration': row['duration'],
      'wpm': row['wpm'],
      'keyType': row['key_type'],
      'sarsat': sarsat == null ? null : jsonDecode(sarsat),
      'radiosonde': radiosonde == null ? null : jsonDecode(radiosonde),
      'sstvSignalReport': sstvSignalReport == null
          ? null
          : jsonDecode(sstvSignalReport),
    });
  }
}
