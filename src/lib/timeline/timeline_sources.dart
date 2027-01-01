/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:convert';
import 'dart:typed_data';

import '../aprs/aprs_conversation.dart';
import '../aprs/aprs_packet.dart';
import '../aprs/message_data.dart';
import '../aprs/packet_data_type.dart';
import '../aprsis/tnc2_codec.dart';
import '../radio/ax25_packet.dart';
import '../radio/tnc_data_fragment.dart';
import 'timeline_event.dart';

/// Runs a read-only SQL query against the archive database.
typedef TimelineQuery =
    Future<List<Map<String, Object?>>> Function(
      String sql, [
      List<Object?>? arguments,
    ]);

/// Rows read from one archive table since the last load.
class TimelineBatch {
  final List<TimelineEvent> events;
  final List<TimelineRow> rows;

  /// Archive rows read (including rows that produced no event).
  final int rowCount;
  final int maxId;

  const TimelineBatch(this.events, this.rows, this.rowCount, this.maxId);
}

/// Reads one archive table into timeline events.
abstract class TimelineSource {
  TimelineSource(this.name);

  final String name;

  String get table;

  /// SQL condition selecting the rows this source turns into events.
  String get filter;

  /// Rows decoded between yields to keep the UI responsive.
  static const int chunkSize = 500;

  /// Returns `(count, maxId)` of the matching rows.
  Future<(int, int)> stats(TimelineQuery query) async {
    final rows = await query(
      'SELECT COUNT(*) AS n, MAX(id) AS m FROM $table WHERE $filter',
    );
    final row = rows.first;
    return ((row['n'] as int?) ?? 0, (row['m'] as int?) ?? 0);
  }

  /// Loads every matching row with an id greater than [afterId].
  Future<TimelineBatch> load(TimelineQuery query, {int afterId = 0}) async {
    final events = <TimelineEvent>[];
    var count = 0;
    var maxId = afterId;
    var cursor = afterId;
    while (true) {
      final rows = await query(
        'SELECT * FROM $table WHERE ($filter) AND id > ? '
        'ORDER BY id LIMIT $chunkSize',
        [cursor],
      );
      for (final row in rows) {
        final id = row['id'] as int;
        if (id > maxId) maxId = id;
        try {
          final event = decode(row);
          if (event != null) events.add(event);
        } catch (_) {
          // A malformed archive row must not hide the rest of the history.
        }
      }
      count += rows.length;
      if (rows.length < chunkSize) break;
      cursor = rows.last['id'] as int;
      await Future<void>.delayed(Duration.zero);
    }
    return TimelineBatch(events, await loadRows(query), count, maxId);
  }

  TimelineEvent? decode(Map<String, Object?> row);

  /// Row labels that come from outside the event table.
  Future<List<TimelineRow>> loadRows(TimelineQuery query) async => const [];
}

/// Comms history: voice, text modes, recordings, SSTV pictures, ...
class CommsTimelineSource extends TimelineSource {
  CommsTimelineSource() : super('comms');

  @override
  String get table => 'comms_events';

  // Same filter as the Comms tab: APRS traffic belongs to the APRS track.
  @override
  String get filter =>
      "(encoding != 'APRS' OR channel IS NULL OR channel NOT IN ('APRS', 'APRS-IS'))";

  static String rowKey(String? channel) {
    final name = channel?.trim() ?? '';
    return 'comms/$name';
  }

  @override
  Future<List<TimelineRow>> loadRows(TimelineQuery query) async {
    final rows = await query(
      'SELECT DISTINCT channel FROM $table WHERE $filter',
    );
    final seen = <String>{};
    return [
      for (final row in rows)
        if (seen.add((row['channel'] as String?)?.trim() ?? ''))
          _row((row['channel'] as String?)?.trim() ?? ''),
    ];
  }

  static TimelineRow _row(String channel) => channel.isEmpty
      ? TimelineRow(
          key: rowKey(channel),
          track: TimelineTrack.comms,
          label: TimelineRowLabel.unknownChannel,
          localized: true,
          order: 1,
        )
      : TimelineRow(
          key: rowKey(channel),
          track: TimelineTrack.comms,
          label: channel,
        );

  static final RegExp _sstvName = RegExp(
    r'^SSTV_(\d{4})-(\d{2})-(\d{2})_(\d{2})-(\d{2})-(\d{2})_(.+)\.png$',
    caseSensitive: false,
  );

  /// Row for events whose channel is not known.
  static TimelineRow get unknownChannelRow => _row('');

  /// A received SSTV picture found only as an image file, for pictures whose
  /// history entry was trimmed. The time comes from the file name.
  static TimelineEvent? sstvImage(String filename) {
    final match = _sstvName.firstMatch(filename);
    if (match == null) return null;
    int part(int i) => int.parse(match.group(i)!);
    final time = DateTime(part(1), part(2), part(3), part(4), part(5), part(6));
    final mode = match.group(7)!.replaceAll('_', ' ').trim();
    return TimelineEvent(
      id: 'c:sstv:$filename',
      track: TimelineTrack.comms,
      row: rowKey(null),
      start: time.millisecondsSinceEpoch,
      kind: 'Picture',
      title: timelineSnippet(mode),
      body: mode.isEmpty ? null : timelineSnippet(mode, 600),
      file: filename,
    );
  }

  @override
  TimelineEvent? decode(Map<String, Object?> row) {
    final encoding = row['encoding'] as String? ?? '';
    final start = row['time_ms'] as int? ?? 0;
    final channel = (row['channel'] as String?)?.trim() ?? '';
    final text = (row['text'] as String?)?.trim() ?? '';
    final source = (row['source'] as String?)?.trim() ?? '';
    final destination = (row['destination'] as String?)?.trim() ?? '';
    final duration = row['duration'] as int? ?? 0;
    final filename = (row['filename'] as String?)?.trim();
    final isRecording = encoding == 'Recording' && duration > 0;
    final String title;
    if (encoding == 'Recording' || encoding == 'Picture') {
      title = [source, text].where((s) => s.isNotEmpty).join(' · ');
    } else if (source.isNotEmpty && text.isNotEmpty) {
      title = '$source: $text';
    } else {
      title = text.isNotEmpty ? text : source;
    }
    return TimelineEvent(
      id: 'c:${row['id']}',
      track: TimelineTrack.comms,
      row: rowKey(channel),
      start: start,
      end: isRecording ? start + duration * 1000 : null,
      kind: encoding,
      title: timelineSnippet(title),
      body: text.isEmpty ? null : timelineSnippet(text, 600),
      outgoing: (row['is_received'] as int? ?? 1) == 0,
      from: source.isEmpty ? null : source,
      to: destination.isEmpty ? null : destination,
      channel: channel.isEmpty ? null : channel,
      file: filename == null || filename.isEmpty ? null : filename,
    );
  }
}

/// Shared APRS classification for RF packets and APRS-IS history.
abstract class AprsTimelineSource extends TimelineSource {
  AprsTimelineSource(super.name, this.localStation);

  /// Our station identity, read when each batch is decoded.
  final AprsLocalStation Function() localStation;

  static const conversationsRow = 'aprs/conversations';
  static const bulletinsRow = 'aprs/bulletins';
  static const telemetryRow = 'aprs/telemetry';

  /// Dedupe window for packets without a message sequence number.
  static const int _dedupeWindowMs = 5 * 60 * 1000;

  static const _telemetryMeta = ['PARM.', 'UNIT.', 'EQNS.', 'BITS.'];

  TimelineEvent? classify({
    required String id,
    required AX25Packet packet,
    required int timeMs,
    required bool internet,
  }) {
    final aprs = AprsPacket.parse(packet);
    if (aprs == null) return null;
    aprs.fromAprsIs = internet;
    final local = localStation();
    final sender = aprs.sourceCallsignWithId;
    final outgoing =
        (!internet && !packet.incoming) ||
        (local.callsign.isNotEmpty &&
            aprsPeerKey(sender) == aprsPeerKey(local.callsignWithId));
    final window = timeMs ~/ _dedupeWindowMs;

    if (aprs.dataType == PacketDataType.message) {
      final message = aprs.messageData;
      final type = message.msgType;
      if (type == MessageType.mtAck || type == MessageType.mtRej) return null;
      final text = message.msgText.trim();
      final addressee = message.addressee.trim();
      final upperText = text.toUpperCase();
      final bulletin = message.bulletin;
      final String row;
      final String kind;
      if (bulletin != null) {
        row = bulletinsRow;
        kind = bulletin.kind == AprsBulletinKind.announcement
            ? 'announcement'
            : 'bulletin';
      } else if (_telemetryMeta.any(upperText.startsWith)) {
        row = telemetryRow;
        kind = 'telemetry';
      } else {
        row = conversationsRow;
        kind = 'message';
      }
      if (text.isEmpty && row != bulletinsRow) return null;
      final seq = message.seqId.trim();
      // Bulletins repeat for hours; keep one per slot per hour.
      final dedupe = bulletin != null
          ? 'b|${bulletin.slotKey(aprsPeerKey(sender))}|$text|${timeMs ~/ 3600000}'
          : 'm|${sender.toUpperCase()}|$addressee|$text|'
                '${seq.isEmpty ? 'w$window' : seq}';
      final title = bulletin == null
          ? '$sender → $addressee: $text'
          : '$sender ${bulletin.address}: $text';
      return TimelineEvent(
        id: id,
        track: TimelineTrack.aprs,
        row: row,
        start: timeMs,
        kind: kind,
        title: timelineSnippet(title),
        body: text.isEmpty ? null : timelineSnippet(text, 600),
        outgoing: outgoing,
        from: sender,
        to: addressee,
        channel: internet ? 'APRS-IS' : 'APRS',
        dedupeKey: dedupe,
        internet: internet,
      );
    }

    final telemetry = aprs.telemetry;
    if (aprs.dataType == PacketDataType.telemetry || telemetry != null) {
      final readable = telemetry?.toReadableString().trim() ?? '';
      final text = readable.isNotEmpty
          ? readable
          : aprs.informationField.trim();
      return TimelineEvent(
        id: id,
        track: TimelineTrack.aprs,
        row: telemetryRow,
        start: timeMs,
        kind: 'telemetry',
        title: timelineSnippet('$sender: $text'),
        body: text.isEmpty ? null : timelineSnippet(text, 600),
        outgoing: outgoing,
        from: sender,
        channel: internet ? 'APRS-IS' : 'APRS',
        dedupeKey: 't|${sender.toUpperCase()}|${aprs.informationField}|$window',
        internet: internet,
      );
    }
    return null;
  }
}

/// APRS packets heard or sent on RF.
class AprsRfTimelineSource extends AprsTimelineSource {
  AprsRfTimelineSource(AprsLocalStation Function() local) : super('rf', local);

  @override
  String get table => 'packets';

  @override
  String get filter => "channel_name = 'APRS' AND aprs_hidden = 0";

  @override
  TimelineEvent? decode(Map<String, Object?> row) {
    final data = row['data'];
    final bytes = data is Uint8List
        ? data
        : Uint8List.fromList((data as List).cast<int>());
    final timeUs = row['time_us'] as int? ?? 0;
    final fragment = TncDataFragment(
      finalFragment: true,
      fragmentId: 0,
      data: bytes,
      channelId: row['channel_id'] as int? ?? -1,
      regionId: row['region_id'] as int? ?? -1,
      channelName: row['channel_name'] as String? ?? '',
      incoming: (row['incoming'] as int? ?? 0) != 0,
      time: DateTime.fromMicrosecondsSinceEpoch(timeUs),
    );
    final packet = AX25Packet.decode(fragment);
    if (packet == null) return null;
    return classify(
      id: 'p:${row['id']}',
      packet: packet,
      timeMs: timeUs ~/ 1000,
      internet: false,
    );
  }
}

/// APRS messages received from or sent to APRS-IS.
class AprsIsTimelineSource extends AprsTimelineSource {
  AprsIsTimelineSource(AprsLocalStation Function() local) : super('is', local);

  @override
  String get table => 'aprsis_history';

  @override
  String get filter => '1 = 1';

  @override
  TimelineEvent? decode(Map<String, Object?> row) {
    final packet = Tnc2Codec.decode(row['tnc2'] as String? ?? '');
    if (packet == null) return null;
    return classify(
      id: 'i:${row['id']}',
      packet: packet,
      timeMs: (row['time_us'] as int? ?? 0) ~/ 1000,
      internet: true,
    );
  }
}

/// MeshCore channel and direct messages, one row per channel per companion.
class MeshCoreTimelineSource extends TimelineSource {
  MeshCoreTimelineSource() : super('mesh');

  @override
  String get table => 'meshcore_messages';

  @override
  String get filter => '1 = 1';

  static String groupRow(String radio, String peer) =>
      'mesh/$radio/group/$peer';

  static String directRow(String radio) => 'mesh/$radio/user';

  /// Contact names by radio and public-key prefix, filled by [loadRows].
  final Map<String, Map<String, String>> _contacts = {};

  @override
  Future<TimelineBatch> load(TimelineQuery query, {int afterId = 0}) async {
    await _loadContacts(query);
    return super.load(query, afterId: afterId);
  }

  @override
  TimelineEvent? decode(Map<String, Object?> row) {
    final kind = row['kind'] as String? ?? '';
    final radio = row['radio_key'] as String? ?? '';
    final peer = row['peer'] as String? ?? '';
    final text = (row['text'] as String?)?.trim() ?? '';
    final outgoing = (row['outgoing'] as int? ?? 0) != 0;
    final sender = (row['sender'] as String?)?.trim() ?? '';
    final direct = kind == 'user';
    final contact = direct ? _contactName(radio, peer) : null;
    final from = outgoing ? null : (sender.isNotEmpty ? sender : contact);
    final title = direct
        ? (outgoing ? '→ ${contact ?? peer}: $text' : '${from ?? peer}: $text')
        : (from == null ? text : '$from: $text');
    return TimelineEvent(
      id: 'm:${row['id']}',
      track: TimelineTrack.meshcore,
      row: direct ? directRow(radio) : groupRow(radio, peer),
      start: row['time_ms'] as int? ?? 0,
      kind: direct ? 'direct' : 'group',
      title: timelineSnippet(title),
      body: text.isEmpty ? null : timelineSnippet(text, 600),
      outgoing: outgoing,
      from: from,
      to: direct && outgoing ? (contact ?? peer) : null,
    );
  }

  String? _contactName(String radio, String peer) {
    final contacts = _contacts[radio];
    if (contacts == null || peer.isEmpty) return null;
    final lower = peer.toLowerCase();
    for (final entry in contacts.entries) {
      if (entry.key.startsWith(lower) || lower.startsWith(entry.key)) {
        return entry.value;
      }
    }
    return null;
  }

  Future<List<Map<String, Object?>>> _snapshots(TimelineQuery query) async {
    try {
      return await query('SELECT radio_key, snapshot FROM meshcore_radios');
    } catch (_) {
      return const [];
    }
  }

  Future<void> _loadContacts(TimelineQuery query) async {
    _contacts.clear();
    for (final row in await _snapshots(query)) {
      final snapshot = _decodeSnapshot(row['snapshot']);
      if (snapshot == null) continue;
      final contacts = <String, String>{};
      for (final raw in snapshot['contacts'] as List? ?? const []) {
        if (raw is! Map) continue;
        final key = '${raw['key'] ?? raw['prefix'] ?? ''}'.toLowerCase();
        final name = '${raw['name'] ?? ''}'.trim();
        if (key.isNotEmpty && name.isNotEmpty) contacts[key] = name;
      }
      _contacts['${row['radio_key']}'] = contacts;
    }
  }

  @override
  Future<List<TimelineRow>> loadRows(TimelineQuery query) async {
    final snapshots = await _snapshots(query);
    final radios = await query(
      'SELECT DISTINCT radio_key FROM meshcore_messages',
    );
    final radioNames = <String, String>{};
    final channels = <String, Map<String, String>>{};
    for (final row in snapshots) {
      final radio = '${row['radio_key']}';
      final snapshot = _decodeSnapshot(row['snapshot']);
      if (snapshot == null) continue;
      final info = snapshot['info'];
      final name = info is Map ? '${info['name'] ?? ''}'.trim() : '';
      if (name.isNotEmpty) radioNames[radio] = name;
      final names = <String, String>{};
      for (final raw in snapshot['channels'] as List? ?? const []) {
        if (raw is! Map) continue;
        final key = '${raw['key'] ?? ''}';
        final label = '${raw['name'] ?? ''}'.trim();
        if (key.isNotEmpty) names[key] = label.isEmpty ? key : label;
      }
      channels[radio] = names;
    }
    final keys = [for (final r in radios) '${r['radio_key'] ?? ''}']..sort();
    final multiple = keys.length > 1;
    final peers = await query(
      "SELECT DISTINCT radio_key, peer FROM meshcore_messages WHERE kind != 'user'",
    );
    String? detail(String radio) => multiple
        ? (radioNames[radio] ??
              (radio.length > 8 ? radio.substring(0, 8) : radio))
        : null;
    return [
      for (final row in peers)
        TimelineRow(
          key: groupRow('${row['radio_key'] ?? ''}', '${row['peer'] ?? ''}'),
          track: TimelineTrack.meshcore,
          label:
              channels['${row['radio_key'] ?? ''}']?['${row['peer'] ?? ''}'] ??
              '${row['peer'] ?? ''}',
          detail: detail('${row['radio_key'] ?? ''}'),
          order: keys.indexOf('${row['radio_key'] ?? ''}') * 2,
        ),
      for (final radio in keys)
        TimelineRow(
          key: directRow(radio),
          track: TimelineTrack.meshcore,
          label: TimelineRowLabel.directMessages,
          localized: true,
          detail: detail(radio),
          order: keys.indexOf(radio) * 2 + 1,
        ),
    ];
  }

  static Map<String, Object?>? _decodeSnapshot(Object? raw) {
    if (raw is! String || raw.isEmpty) return null;
    try {
      final value = jsonDecode(raw);
      return value is Map ? Map<String, Object?>.from(value) : null;
    } catch (_) {
      return null;
    }
  }
}
