/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'package:intl/intl.dart';

enum TimelineUnit { second, minute, hour, day, week, month, year }

/// A calendar step such as "15 minutes" or "1 day", aligned in local time so
/// ticks fall on round wall-clock values even across daylight-saving changes.
class TimelineStep {
  final TimelineUnit unit;
  final int count;

  const TimelineStep(this.unit, this.count);

  static const _unitMs = {
    TimelineUnit.second: 1000,
    TimelineUnit.minute: 60000,
    TimelineUnit.hour: 3600000,
    TimelineUnit.day: 86400000,
    TimelineUnit.week: 604800000,
    TimelineUnit.month: 2629746000,
    TimelineUnit.year: 31556952000,
  };

  /// Nominal length in milliseconds (months and years are averages).
  int get approxMs => _unitMs[unit]! * count;

  /// Start of the step containing [ms], in local calendar time.
  int floor(int ms) {
    final t = DateTime.fromMillisecondsSinceEpoch(ms);
    final DateTime f;
    switch (unit) {
      case TimelineUnit.second:
        f = DateTime(
          t.year,
          t.month,
          t.day,
          t.hour,
          t.minute,
          t.second - t.second % count,
        );
      case TimelineUnit.minute:
        f = DateTime(
          t.year,
          t.month,
          t.day,
          t.hour,
          t.minute - t.minute % count,
        );
      case TimelineUnit.hour:
        f = DateTime(t.year, t.month, t.day, t.hour - t.hour % count);
      case TimelineUnit.day:
        f = DateTime(t.year, t.month, t.day - (t.day - 1) % count);
      case TimelineUnit.week:
        f = DateTime(t.year, t.month, t.day - (t.weekday - DateTime.monday));
      case TimelineUnit.month:
        f = DateTime(t.year, t.month - (t.month - 1) % count);
      case TimelineUnit.year:
        f = DateTime(t.year - t.year % count);
    }
    final result = f.millisecondsSinceEpoch;
    // A wall-clock time skipped by a DST jump may resolve after [ms].
    return result <= ms ? result : ms - approxMs ~/ 2;
  }

  /// The step boundary after the aligned time [ms].
  int next(int ms) {
    final t = DateTime.fromMillisecondsSinceEpoch(ms);
    final DateTime n;
    switch (unit) {
      case TimelineUnit.second:
        n = DateTime(
          t.year,
          t.month,
          t.day,
          t.hour,
          t.minute,
          t.second + count,
        );
      case TimelineUnit.minute:
        n = DateTime(t.year, t.month, t.day, t.hour, t.minute + count);
      case TimelineUnit.hour:
        n = DateTime(t.year, t.month, t.day, t.hour + count);
      case TimelineUnit.day:
        // Day steps restart at the 1st of each month so labels stay tidy.
        final day = t.day + count;
        final month = DateTime(t.year, t.month + 1);
        final candidate = DateTime(t.year, t.month, day);
        n = count > 1 && !candidate.isBefore(month) ? month : candidate;
      case TimelineUnit.week:
        n = DateTime(t.year, t.month, t.day + 7 * count);
      case TimelineUnit.month:
        n = DateTime(t.year, t.month + count);
      case TimelineUnit.year:
        n = DateTime(t.year + count);
    }
    final result = n.millisecondsSinceEpoch;
    if (result > ms) return result;
    // Wall-clock arithmetic can stall around a DST change; fall back to
    // absolute time so the sequence always moves forward.
    return ms + approxMs;
  }

  /// Boundaries covering [from]..[to], capped at [maxCount] + 1 values.
  List<int> edges(int from, int to, {int maxCount = 4000}) {
    final result = <int>[floor(from)];
    while (result.last < to && result.length <= maxCount) {
      result.add(next(result.last));
    }
    if (result.length < 2) result.add(next(result.last));
    return result;
  }

  @override
  bool operator ==(Object other) =>
      other is TimelineStep && other.unit == unit && other.count == count;

  @override
  int get hashCode => Object.hash(unit, count);

  @override
  String toString() => '$count ${unit.name}';
}

/// Steps from one second to ten years, in increasing order.
const List<TimelineStep> timelineSteps = [
  TimelineStep(TimelineUnit.second, 1),
  TimelineStep(TimelineUnit.second, 2),
  TimelineStep(TimelineUnit.second, 5),
  TimelineStep(TimelineUnit.second, 10),
  TimelineStep(TimelineUnit.second, 15),
  TimelineStep(TimelineUnit.second, 30),
  TimelineStep(TimelineUnit.minute, 1),
  TimelineStep(TimelineUnit.minute, 2),
  TimelineStep(TimelineUnit.minute, 5),
  TimelineStep(TimelineUnit.minute, 10),
  TimelineStep(TimelineUnit.minute, 15),
  TimelineStep(TimelineUnit.minute, 30),
  TimelineStep(TimelineUnit.hour, 1),
  TimelineStep(TimelineUnit.hour, 2),
  TimelineStep(TimelineUnit.hour, 3),
  TimelineStep(TimelineUnit.hour, 6),
  TimelineStep(TimelineUnit.hour, 12),
  TimelineStep(TimelineUnit.day, 1),
  TimelineStep(TimelineUnit.day, 2),
  TimelineStep(TimelineUnit.week, 1),
  TimelineStep(TimelineUnit.month, 1),
  TimelineStep(TimelineUnit.month, 3),
  TimelineStep(TimelineUnit.month, 6),
  TimelineStep(TimelineUnit.year, 1),
  TimelineStep(TimelineUnit.year, 2),
  TimelineStep(TimelineUnit.year, 5),
  TimelineStep(TimelineUnit.year, 10),
];

/// Smallest step at least [minMs] long.
TimelineStep timelineStepAtLeast(double minMs) {
  for (final step in timelineSteps) {
    if (step.approxMs >= minMs) return step;
  }
  return timelineSteps.last;
}

/// Ruler formatting for a given label step.
class TimelineRulerFormat {
  final TimelineStep step;
  final String? locale;

  TimelineRulerFormat(this.step, [this.locale]);

  /// Label drawn at each tick.
  String label(int ms) {
    final t = DateTime.fromMillisecondsSinceEpoch(ms);
    switch (step.unit) {
      case TimelineUnit.second:
        return DateFormat.Hms(locale).format(t);
      case TimelineUnit.minute:
      case TimelineUnit.hour:
        return DateFormat.Hm(locale).format(t);
      case TimelineUnit.day:
      case TimelineUnit.week:
        return DateFormat.MMMd(locale).format(t);
      case TimelineUnit.month:
        return DateFormat.MMM(locale).format(t);
      case TimelineUnit.year:
        return DateFormat.y(locale).format(t);
    }
  }

  /// The larger unit shown on the upper ruler line, or null for years.
  TimelineStep? get contextStep => switch (step.unit) {
    TimelineUnit.second ||
    TimelineUnit.minute ||
    TimelineUnit.hour => const TimelineStep(TimelineUnit.day, 1),
    TimelineUnit.day ||
    TimelineUnit.week => const TimelineStep(TimelineUnit.month, 1),
    TimelineUnit.month => const TimelineStep(TimelineUnit.year, 1),
    TimelineUnit.year => null,
  };

  /// Upper-line label for the context period starting at [ms].
  String contextLabel(int ms) {
    final t = DateTime.fromMillisecondsSinceEpoch(ms);
    return switch (contextStep?.unit) {
      TimelineUnit.day => DateFormat.yMMMEd(locale).format(t),
      TimelineUnit.month => DateFormat.yMMMM(locale).format(t),
      _ => DateFormat.y(locale).format(t),
    };
  }
}

/// Full timestamp shown in details and tooltips.
String timelineTimestamp(int ms, [String? locale]) {
  final t = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${DateFormat.yMMMEd(locale).format(t)} '
      '${DateFormat.Hms(locale).format(t)}';
}
