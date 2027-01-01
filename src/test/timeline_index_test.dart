import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/timeline/timeline_event.dart';
import 'package:htcommander/timeline/timeline_index.dart';
import 'package:htcommander/timeline/timeline_scale.dart';

TimelineEvent _event(
  String id,
  int start, {
  int? end,
  String row = 'comms/Ch1',
  TimelineTrack track = TimelineTrack.comms,
  String? dedupe,
  bool internet = false,
}) => TimelineEvent(
  id: id,
  track: track,
  row: row,
  start: start,
  end: end,
  kind: 'Voice',
  title: id,
  dedupeKey: dedupe,
  internet: internet,
);

Map<String, Object?> _row(Map<String, Object?> view, String key) =>
    (view['rows'] as List).cast<Map<String, Object?>>().firstWhere(
      (r) => r['k'] == key,
    );

void main() {
  group('TimelineIndex', () {
    test('buckets events and lists marks only under the limit', () {
      final index = TimelineIndex()
        ..replaceSource('comms', [
          _event('a', 100),
          _event('b', 150),
          _event('c', 250),
          _event('d', 5000),
        ]);
      final all = TimelineTrack.values.toSet();
      final view = index.view(edges: [0, 200, 400], maxMarks: 10, tracks: all);
      final row = _row(view, 'comms/Ch1');
      expect(row['c'], [2, 1]);
      expect(row['in'], 3);
      expect((row['m'] as List).map((m) => (m as Map)['i']), ['a', 'b', 'c']);
      expect(view['extent'], [100, 5000]);

      final dense = _row(
        index.view(edges: [0, 200, 400], maxMarks: 2, tracks: all),
        'comms/Ch1',
      );
      expect(dense['in'], 3);
      expect(dense.containsKey('m'), isFalse);
    });

    test('recordings cover every bucket they overlap', () {
      final index = TimelineIndex()
        ..replaceSource('comms', [_event('rec', 50, end: 350)]);
      final row = _row(
        index.view(
          edges: [100, 200, 300, 400],
          maxMarks: 10,
          tracks: {TimelineTrack.comms},
        ),
        'comms/Ch1',
      );
      // It started before the range, so it is listed but not counted.
      expect(row['c'], [0, 0, 0]);
      expect(row['v'], [100, 100, 50]);
      expect(row['in'], 1);
    });

    test('prefers the RF copy of an APRS message heard on APRS-IS', () {
      final index = TimelineIndex()
        ..replaceSource('is', [
          _event(
            'i:1',
            1000,
            row: 'aprs/conversations',
            track: TimelineTrack.aprs,
            dedupe: 'k',
            internet: true,
          ),
        ])
        ..replaceSource('rf', [
          _event(
            'p:1',
            1200,
            row: 'aprs/conversations',
            track: TimelineTrack.aprs,
            dedupe: 'k',
          ),
        ]);
      expect(index.length, 1);
      expect(index.event('p:1'), isNotNull);
      expect(index.event('i:1'), isNull);
    });

    test('hides empty rows except the fixed APRS categories', () {
      final index = TimelineIndex()
        ..defineRow(
          const TimelineRow(
            key: 'comms/Empty',
            track: TimelineTrack.comms,
            label: 'Empty',
          ),
        );
      expect(index.rows(TimelineTrack.values.toSet()).map((r) => r.key), [
        'aprs/conversations',
        'aprs/bulletins',
        'aprs/telemetry',
      ]);
    });

    test('overview spans the history through now', () {
      final index = TimelineIndex()
        ..replaceSource('comms', [_event('a', 0), _event('b', 99)]);
      final view = index.view(
        edges: const [],
        maxMarks: 0,
        tracks: {TimelineTrack.comms},
        overviewBuckets: 4,
        now: 399,
      );
      final overview = view['overview'] as Map;
      expect(overview['step'], 100);
      expect((overview['counts'] as Map)['comms'], [2, 0, 0, 0]);
    });
  });

  group('TimelineStep', () {
    test('edges ascend from an aligned start', () {
      final from = DateTime(2026, 3, 7, 13, 47, 12).millisecondsSinceEpoch;
      final to = DateTime(2026, 3, 9, 2).millisecondsSinceEpoch;
      // Steps from one minute to one day (finer steps hit the edge cap).
      for (final step in timelineSteps.where(
        (s) => s.approxMs >= 60000 && s.approxMs <= 86400000,
      )) {
        final edges = step.edges(from, to);
        expect(edges.first, lessThanOrEqualTo(from), reason: '$step');
        expect(edges.last, greaterThanOrEqualTo(to), reason: '$step');
        for (var i = 1; i < edges.length; i++) {
          expect(edges[i], greaterThan(edges[i - 1]), reason: '$step');
        }
      }
    });

    test('aligns to wall-clock units', () {
      final t = DateTime(2026, 5, 17, 13, 47, 12).millisecondsSinceEpoch;
      int floor(TimelineUnit unit, int count) =>
          TimelineStep(unit, count).floor(t);
      expect(
        floor(TimelineUnit.minute, 15),
        DateTime(2026, 5, 17, 13, 45).millisecondsSinceEpoch,
      );
      expect(
        floor(TimelineUnit.hour, 6),
        DateTime(2026, 5, 17, 12).millisecondsSinceEpoch,
      );
      expect(
        floor(TimelineUnit.day, 1),
        DateTime(2026, 5, 17).millisecondsSinceEpoch,
      );
      expect(
        floor(TimelineUnit.month, 3),
        DateTime(2026, 4).millisecondsSinceEpoch,
      );
      final month = const TimelineStep(TimelineUnit.month, 1);
      expect(
        month.next(DateTime(2026, 1).millisecondsSinceEpoch),
        DateTime(2026, 2).millisecondsSinceEpoch,
      );
    });

    test('picks the smallest step at least as long as requested', () {
      expect(
        timelineStepAtLeast(40 * 60000),
        const TimelineStep(TimelineUnit.hour, 1),
      );
      expect(
        timelineStepAtLeast(1),
        const TimelineStep(TimelineUnit.second, 1),
      );
    });
  });
}
