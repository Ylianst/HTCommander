/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:math' as math;

import 'timeline_event.dart';

class _RowData {
  _RowData(this.row);

  TimelineRow row;
  final List<TimelineEvent> events = [];

  /// Longest span in the row, used to find spans starting before a range.
  int maxSpan = 0;

  /// Latest instant covered by any event in the row.
  int lastEnd = 0;
}

/// In-memory index of archived events, grouped into rows sorted by time.
///
/// Sources (Comms, RF APRS, APRS-IS, MeshCore) replace or append their events;
/// the row view is rebuilt lazily on the next query. Queries answer one
/// viewport at a time: per-bucket counts for the heat cells, covered time for
/// recordings, and the individual marks when few enough fall in range.
class TimelineIndex {
  final Map<String, List<TimelineEvent>> _sources = {};
  final Map<String, TimelineRow> _rowDefinitions = {};
  Map<String, _RowData>? _rows;
  Map<String, TimelineEvent>? _byId;
  int _revision = 0;

  /// Rows shown for the APRS track even before anything was heard.
  static const List<TimelineRow> fixedRows = [
    TimelineRow(
      key: 'aprs/conversations',
      track: TimelineTrack.aprs,
      label: TimelineRowLabel.conversations,
      localized: true,
      order: 0,
    ),
    TimelineRow(
      key: 'aprs/bulletins',
      track: TimelineTrack.aprs,
      label: TimelineRowLabel.bulletins,
      localized: true,
      order: 1,
    ),
    TimelineRow(
      key: 'aprs/telemetry',
      track: TimelineTrack.aprs,
      label: TimelineRowLabel.telemetry,
      localized: true,
      order: 2,
    ),
  ];

  static final Set<String> _fixedKeys = {for (final r in fixedRows) r.key};

  /// Increments whenever the indexed events change.
  int get revision => _revision;

  /// Number of indexed events after de-duplication.
  int get length {
    _build();
    return _byId!.length;
  }

  /// Declares (or relabels) a row that events may reference.
  void defineRow(TimelineRow row) {
    final existing = _rowDefinitions[row.key];
    if (existing != null &&
        existing.label == row.label &&
        existing.detail == row.detail &&
        existing.order == row.order &&
        existing.localized == row.localized) {
      return;
    }
    _rowDefinitions[row.key] = row;
    _invalidate();
  }

  /// Replaces every event from [source].
  void replaceSource(String source, List<TimelineEvent> events) {
    final previous = _sources[source];
    if ((previous == null || previous.isEmpty) && events.isEmpty) {
      _sources[source] = [];
      return;
    }
    _sources[source] = List.of(events);
    _invalidate();
  }

  /// Adds newly archived events from [source].
  void appendSource(String source, List<TimelineEvent> events) {
    if (events.isEmpty) return;
    (_sources[source] ??= []).addAll(events);
    _invalidate();
  }

  /// Returns the full event with [id], or null if it is no longer indexed.
  TimelineEvent? event(String id) {
    _build();
    return _byId![id];
  }

  /// Finds the first recording on the same known channel starting less than
  /// 30 seconds after the playback end, including clips outside the viewport.
  TimelineEvent? nextRecording(String id, int playbackEnd) {
    final current = event(id);
    if (current == null ||
        current.kind != 'Recording' ||
        current.channel == null ||
        playbackEnd <= current.start) {
      return null;
    }
    final events = _rows![current.row]!.events;
    for (var i = _lowerBound(events, playbackEnd); i < events.length; i++) {
      final next = events[i];
      if (next.start - playbackEnd >= 30000) break;
      if (next.kind == 'Recording' && next.file != null) return next;
    }
    return null;
  }

  void _invalidate() {
    _rows = null;
    _byId = null;
    _revision++;
  }

  void _build() {
    if (_rows != null) return;
    final rows = <String, _RowData>{
      for (final row in fixedRows) row.key: _RowData(row),
    };
    final byId = <String, TimelineEvent>{};
    // Keep one copy of an APRS message heard both on RF and APRS-IS (or
    // retransmitted), preferring the local RF copy like the APRS tab does.
    final kept = <String, TimelineEvent>{};
    for (final events in _sources.values) {
      for (final event in events) {
        final key = event.dedupeKey;
        if (key == null) {
          byId[event.id] = event;
          continue;
        }
        final previous = kept[key];
        if (previous == null) {
          kept[key] = event;
          byId[event.id] = event;
        } else if (previous.internet && !event.internet) {
          byId.remove(previous.id);
          kept[key] = event;
          byId[event.id] = event;
        }
      }
    }
    for (final event in byId.values) {
      final data = rows[event.row] ??= _RowData(
        _rowDefinitions[event.row] ??
            TimelineRow(key: event.row, track: event.track, label: event.row),
      );
      data.events.add(event);
      if (event.isSpan) {
        data.maxSpan = math.max(data.maxSpan, event.end! - event.start);
      }
      data.lastEnd = math.max(data.lastEnd, event.last);
    }
    for (final data in rows.values) {
      data.row = _rowDefinitions[data.row.key] ?? data.row;
      data.events.sort((a, b) {
        final byStart = a.start.compareTo(b.start);
        return byStart != 0 ? byStart : a.id.compareTo(b.id);
      });
    }
    _rows = rows;
    _byId = byId;
  }

  /// Sorted rows for the given [tracks]. Empty Comms and MeshCore rows are
  /// left out; the APRS categories always appear.
  List<TimelineRow> rows(Set<TimelineTrack> tracks) {
    _build();
    final list = [
      for (final data in _rows!.values)
        if (tracks.contains(data.row.track) &&
            (data.events.isNotEmpty || _fixedKeys.contains(data.row.key)))
          data.row,
    ];
    list.sort((a, b) {
      final byTrack = a.track.index.compareTo(b.track.index);
      if (byTrack != 0) return byTrack;
      final byOrder = a.order.compareTo(b.order);
      if (byOrder != 0) return byOrder;
      final byLabel = a.label.toLowerCase().compareTo(b.label.toLowerCase());
      return byLabel != 0 ? byLabel : a.key.compareTo(b.key);
    });
    return list;
  }

  /// Answers one viewport.
  ///
  /// [edges] are ascending bucket boundaries (UTC ms); an event belongs to the
  /// bucket containing its start. Recordings also report how much of each
  /// bucket they cover. Rows with at most [maxMarks] events in range include
  /// those marks. [overviewBuckets] uniform buckets spanning the whole history
  /// (through [now]) give per-track counts for the overview strip.
  Map<String, Object?> view({
    required List<int> edges,
    required int maxMarks,
    required Set<TimelineTrack> tracks,
    int overviewBuckets = 0,
    int? now,
  }) {
    _build();
    final rows = this.rows(tracks);
    int? first;
    int? last;
    final trackExtents = <String, (int, int)>{};
    final totals = <String, int>{};
    final rowJson = <Map<String, Object?>>[];
    for (final row in rows) {
      final data = _rows![row.key]!;
      final events = data.events;
      final track = row.track.name;
      totals[track] = (totals[track] ?? 0) + events.length;
      if (events.isNotEmpty) {
        first = first == null
            ? events.first.start
            : math.min(first, events.first.start);
        last = last == null ? data.lastEnd : math.max(last, data.lastEnd);
        final known = trackExtents[track];
        trackExtents[track] = known == null
            ? (events.first.start, data.lastEnd)
            : (
                math.min(known.$1, events.first.start),
                math.max(known.$2, data.lastEnd),
              );
      }
      rowJson.add({
        ...row.toJson(),
        'n': events.length,
        if (edges.length >= 2) ..._bucketRow(data, edges, maxMarks),
      });
    }
    Map<String, Object?>? overview;
    if (first != null && overviewBuckets > 0) {
      final to = math.max(last!, now ?? last) + 1;
      final step = math.max(1, ((to - first) / overviewBuckets).ceil());
      final overviewEdges = [
        for (var i = 0; i <= overviewBuckets; i++) first + i * step,
      ];
      overview = {
        'from': first,
        'step': step,
        'counts': {
          for (final track in tracks)
            track.name: _overview(track, overviewEdges),
        },
      };
    }
    return {
      'revision': _revision,
      'extent': first == null ? null : [first, last],
      'trackExtents': {
        for (final e in trackExtents.entries) e.key: [e.value.$1, e.value.$2],
      },
      'totals': totals,
      'rows': rowJson,
      'overview': ?overview,
    };
  }

  Map<String, Object?> _bucketRow(
    _RowData data,
    List<int> edges,
    int maxMarks,
  ) {
    final events = data.events;
    final lo = edges.first;
    final hi = edges.last;
    final buckets = edges.length - 1;
    final counts = List<int>.filled(buckets, 0);
    List<int>? cover;
    final marks = <Map<String, Object?>>[];
    var inRange = 0;
    var bucket = 0;
    for (
      var i = _lowerBound(events, lo - data.maxSpan);
      i < events.length;
      i++
    ) {
      final e = events[i];
      if (e.start >= hi) break;
      if (e.last < lo) continue;
      inRange++;
      if (inRange <= maxMarks) marks.add(e.toMarkJson());
      if (e.start >= lo) {
        while (bucket < buckets - 1 && edges[bucket + 1] <= e.start) {
          bucket++;
        }
        counts[bucket]++;
      }
      if (e.isSpan) {
        cover ??= List<int>.filled(buckets, 0);
        final from = math.max(e.start, lo);
        final to = math.min(e.end!, hi);
        for (var b = _bucketOf(edges, from); b < buckets; b++) {
          if (edges[b] >= to) break;
          final int overlap =
              math.min(to, edges[b + 1]) - math.max(from, edges[b]);
          if (overlap > 0) cover[b] += overlap;
        }
      }
    }
    return {
      'c': counts,
      'v': ?cover,
      'in': inRange,
      if (inRange <= maxMarks) 'm': marks,
    };
  }

  List<int> _overview(TimelineTrack track, List<int> edges) {
    final buckets = edges.length - 1;
    final counts = List<int>.filled(buckets, 0);
    for (final data in _rows!.values) {
      if (data.row.track != track) continue;
      final events = data.events;
      var bucket = 0;
      for (var i = _lowerBound(events, edges.first); i < events.length; i++) {
        final start = events[i].start;
        if (start >= edges.last) break;
        while (bucket < buckets - 1 && edges[bucket + 1] <= start) {
          bucket++;
        }
        counts[bucket]++;
      }
    }
    return counts;
  }

  /// First index whose start is at or after [time].
  static int _lowerBound(List<TimelineEvent> events, int time) {
    var low = 0;
    var high = events.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      if (events[mid].start < time) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  /// Bucket containing [time], clamped to the valid range.
  static int _bucketOf(List<int> edges, int time) {
    var low = 0;
    var high = edges.length - 1;
    while (low < high) {
      final mid = (low + high) >> 1;
      if (edges[mid + 1] <= time) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return math.min(low, edges.length - 2);
  }
}
