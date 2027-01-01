/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../aprs/aprs_conversation.dart';
import '../meshcore/meshcore_manager.dart' show meshCoreDeviceId;
import '../services/data_broker.dart';
import '../services/data_broker_client.dart';
import '../services/db/app_database.dart';
import 'timeline_event.dart';
import 'timeline_index.dart';
import 'timeline_sources.dart';

/// Broker event (device 1) the Timeline tab sends to query the archive.
const String timelineRequestEvent = 'RequestTimeline';

/// Reply to [timelineRequestEvent], matched by `requestId`.
const String timelineResponseEvent = 'TimelineResponse';

/// Broadcast (device 1) when newly archived events change the timeline.
const String timelineChangedEvent = 'TimelineChanged';

/// Serves the Timeline tab from the main window, including detached windows,
/// which have no database of their own.
///
/// The archive is indexed in memory the first time the timeline is opened and
/// then kept current by reading only rows added since the previous check.
class TimelineService {
  TimelineService({
    TimelineQuery? Function()? database,
    Future<List<String>> Function()? sstvImages,
  }) : _database = database ?? _appDatabase,
       _sstvImages = sstvImages ?? _sstvImageFiles;

  final TimelineQuery? Function() _database;
  final Future<List<String>> Function() _sstvImages;
  final DataBrokerClient _broker = DataBrokerClient();
  final TimelineIndex index = TimelineIndex();
  final _commsSource = CommsTimelineSource();
  late final List<TimelineSource> _sources = [
    _commsSource,
    AprsRfTimelineSource(_localStation),
    AprsIsTimelineSource(_localStation),
    MeshCoreTimelineSource(),
  ];
  final Map<String, (int, int)> _state = {};
  Future<void> _work = Future<void>.value();
  Timer? _changeTimer;
  bool _loaded = false;
  DateTime? _lastCheck;
  int _publishedRevision = 0;

  /// Delay used to coalesce bursts of new traffic into one refresh.
  static const Duration changeDelay = Duration(milliseconds: 1500);

  /// Views older than this re-check the archive for deletions.
  static const Duration staleAfter = Duration(seconds: 20);

  static const int _maxEdges = 6000;

  static TimelineQuery? _appDatabase() {
    final db = AppDatabase.instance?.db;
    if (db == null) return null;
    return (String sql, [List<Object?>? arguments]) async =>
        List<Map<String, Object?>>.from(await db.rawQuery(sql, arguments));
  }

  /// Names of the saved SSTV pictures.
  static Future<List<String>> _sstvImageFiles() async {
    if (kIsWeb) return const [];
    final base = (await getApplicationSupportDirectory()).path;
    final dir = Directory('$base${Platform.pathSeparator}SSTV');
    if (!await dir.exists()) return const [];
    return [
      await for (final entity in dir.list())
        if (entity is File) entity.uri.pathSegments.last,
    ];
  }

  AprsLocalStation _localStation() => AprsLocalStation.fromSettings(
    _broker.getValue<String>(0, 'CallSign', '') ?? '',
    _broker.getValue<int>(0, 'StationId', 0) ?? 0,
  );

  void init() {
    _broker.subscribe(
      deviceId: 1,
      name: timelineRequestEvent,
      callback: (_, _, data) => unawaited(_reply(data)),
    );
    _broker.subscribeMultiple(
      deviceId: 1,
      names: const ['DecodedTextHistory', 'AprsFrame'],
      callback: (_, _, _) => _scheduleRefresh(),
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'UniqueDataFrame',
      callback: (_, _, _) => _scheduleRefresh(),
    );
    _broker.subscribeMultiple(
      deviceId: meshCoreDeviceId,
      names: const ['MeshCoreMessage', 'MeshCoreMessagesCleared'],
      callback: (_, _, _) => _scheduleRefresh(),
    );
  }

  void _scheduleRefresh() {
    // Nothing to keep current until someone opens the timeline.
    if (!_loaded) return;
    _changeTimer?.cancel();
    _changeTimer = Timer(changeDelay, () => unawaited(refresh()));
  }

  /// Serializes archive work so loads never interleave.
  Future<T> _serialized<T>(Future<T> Function() action) {
    final result = _work.then((_) => action());
    _work = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// Brings the index up to date and announces changes.
  Future<void> refresh({bool force = false}) => _serialized(() async {
    await _update(force: force);
    _publishChange();
  });

  void _publishChange() {
    if (index.revision == _publishedRevision) return;
    _publishedRevision = index.revision;
    _broker.dispatch(
      deviceId: 1,
      name: timelineChangedEvent,
      data: {'revision': index.revision},
      store: false,
    );
  }

  Future<void> _update({bool force = false}) async {
    final query = _database();
    if (query == null) return;
    _lastCheck = DateTime.now();
    for (final source in _sources) {
      try {
        await _updateSource(query, source, force: force);
      } catch (error) {
        _broker.logError('Timeline: unable to read ${source.name}: $error');
      }
    }
    try {
      await _updateSstvImages(query);
    } catch (error) {
      _broker.logError('Timeline: unable to read SSTV pictures: $error');
    }
    _loaded = true;
  }

  static const String _sstvSource = 'comms-sstv';
  List<String>? _sstvOrphans;

  /// Adds saved SSTV pictures whose Comms history entry was trimmed, so every
  /// picture still on disk stays on the timeline.
  Future<void> _updateSstvImages(TimelineQuery query) async {
    final files = await _sstvImages();
    final rows = await query(
      "SELECT filename FROM comms_events WHERE encoding = 'Picture' "
      'AND filename IS NOT NULL',
    );
    final known = {for (final row in rows) (row['filename'] as String).trim()};
    final orphans = files.where((f) => !known.contains(f)).toList()..sort();
    if (listEquals(orphans, _sstvOrphans)) return;
    _sstvOrphans = orphans;
    final events = orphans
        .map(CommsTimelineSource.sstvImage)
        .nonNulls
        .toList(growable: false);
    if (events.isNotEmpty) {
      index.defineRow(CommsTimelineSource.unknownChannelRow);
    }
    index.replaceSource(_sstvSource, events);
  }

  Future<void> _updateSource(
    TimelineQuery query,
    TimelineSource source, {
    required bool force,
  }) async {
    final (count, maxId) = await source.stats(query);
    final previous = _state[source.name];
    if (!force && previous != null) {
      final (oldCount, oldMax) = previous;
      if (count == oldCount && maxId == oldMax) return;
      if (maxId > oldMax && count > oldCount) {
        final batch = await source.load(query, afterId: oldMax);
        if (oldCount + batch.rowCount == count) {
          for (final row in batch.rows) {
            index.defineRow(row);
          }
          index.appendSource(source.name, batch.events);
          _state[source.name] = (count, batch.maxId);
          return;
        }
      }
    }
    // Rows were deleted (history trimmed or cleared): rebuild this source.
    final batch = await source.load(query);
    for (final row in batch.rows) {
      index.defineRow(row);
    }
    index.replaceSource(source.name, batch.events);
    _state[source.name] = (batch.rowCount, batch.maxId);
  }

  Future<void> _reply(Object? data) async {
    final response = await handle(data);
    _broker.dispatch(
      deviceId: 1,
      name: timelineResponseEvent,
      data: response,
      store: false,
    );
  }

  /// Answers one request. Public for tests.
  Future<Map<String, Object?>> handle(Object? data) async {
    if (data is! Map || data['requestId'] is! String) {
      return {'error': 'Invalid timeline request'};
    }
    final requestId = data['requestId'] as String;
    final query = _database();
    if (query == null) {
      return {'requestId': requestId, 'available': false};
    }
    try {
      return await _serialized(() async {
        final type = data['type'];
        if (type == 'refresh' || !_loaded) {
          await _update(force: type == 'refresh');
        } else if (_lastCheck == null ||
            DateTime.now().difference(_lastCheck!) > staleAfter) {
          await _update();
        } else if (type == 'nextRecording') {
          // A just-saved reply may not have reached the debounced refresh yet.
          await _updateSource(query, _commsSource, force: false);
        }
        _publishChange();
        if (type == 'detail' || type == 'nextRecording') {
          final id = data['id'];
          if (id is! String) throw ArgumentError('Invalid timeline event ID');
          final TimelineEvent? event;
          if (type == 'nextRecording') {
            final end = data['end'];
            if (end is! int) throw ArgumentError('Invalid playback end time');
            event = index.nextRecording(id, end);
          } else {
            event = index.event(id);
          }
          return {
            'requestId': requestId,
            'available': true,
            'event': event?.toJson(),
          };
        }
        final edges = _intList(data['edges']);
        final overview = ((data['overviewBuckets'] as num?)?.toInt() ?? 0)
            .clamp(0, _maxEdges);
        final tracks = <TimelineTrack>{
          for (final name in data['tracks'] as List? ?? const [])
            ?TimelineTrack.values.asNameMap()[name],
        };
        if (edges.length > _maxEdges) {
          throw ArgumentError('Too many timeline buckets');
        }
        return {
          'requestId': requestId,
          'available': true,
          ...index.view(
            edges: edges,
            maxMarks: ((data['maxMarks'] as num?)?.toInt() ?? 200).clamp(
              0,
              2000,
            ),
            tracks: tracks,
            overviewBuckets: overview,
            now: DateTime.now().millisecondsSinceEpoch,
          ),
        };
      });
    } catch (error) {
      _broker.logError('Timeline: $error');
      return {'requestId': requestId, 'error': '$error'};
    }
  }

  static List<int> _intList(Object? raw) {
    if (raw is! List) return const [];
    final list = <int>[];
    for (final value in raw) {
      if (value is! num) throw ArgumentError('Invalid timeline bucket');
      final v = value.toInt();
      if (list.isNotEmpty && v <= list.last) {
        throw ArgumentError('Timeline buckets must ascend');
      }
      list.add(v);
    }
    return list;
  }

  void dispose() {
    _changeTimer?.cancel();
    _broker.dispose();
  }
}
