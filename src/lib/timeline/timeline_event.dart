/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

/// Top-level event families shown as tracks in the Timeline tab.
enum TimelineTrack { comms, aprs, meshcore }

/// Well-known row label keys the Timeline tab localizes. Rows named after a
/// saved channel or MeshCore channel carry their own label instead.
abstract final class TimelineRowLabel {
  static const unknownChannel = 'unknownChannel';
  static const conversations = 'conversations';
  static const bulletins = 'bulletins';
  static const telemetry = 'telemetry';
  static const directMessages = 'directMessages';
}

/// One sub-timeline (a Comms channel, an APRS category or a MeshCore channel).
class TimelineRow {
  final String key;
  final TimelineTrack track;

  /// Display label, or a [TimelineRowLabel] key when [localized] is true.
  final String label;
  final bool localized;

  /// Secondary label, e.g. the MeshCore companion when several are archived.
  final String? detail;

  /// Sort position inside the track; ties sort by label.
  final int order;

  const TimelineRow({
    required this.key,
    required this.track,
    required this.label,
    this.localized = false,
    this.detail,
    this.order = 0,
  });

  Map<String, Object?> toJson() => {
    'k': key,
    't': track.name,
    'l': label,
    if (localized) 'z': true,
    'd': ?detail,
  };

  static TimelineRow fromJson(Map json) => TimelineRow(
    key: json['k'] as String,
    track: TimelineTrack.values.byName(json['t'] as String),
    label: json['l'] as String,
    localized: json['z'] == true,
    detail: json['d'] as String?,
  );
}

/// A single archived event. Point events have no [end]; recordings span
/// [start]..[end]. Times are UTC milliseconds since the epoch.
class TimelineEvent {
  /// Stable identifier: source prefix and archive row id, e.g. `c:42`.
  final String id;
  final TimelineTrack track;
  final String row;
  final int start;
  final int? end;

  /// Event type, e.g. `voice`, `recording`, `picture`, `message`, `bulletin`.
  final String kind;
  final String title;
  final String? body;
  final bool outgoing;
  final String? from;
  final String? to;
  final String? channel;

  /// Recording or SSTV picture filename, relative to its storage folder.
  final String? file;

  /// Identifies copies of the same APRS message heard on RF and APRS-IS.
  final String? dedupeKey;

  /// True when the event came from APRS-IS rather than a local radio.
  final bool internet;

  const TimelineEvent({
    required this.id,
    required this.track,
    required this.row,
    required this.start,
    this.end,
    required this.kind,
    required this.title,
    this.body,
    this.outgoing = false,
    this.from,
    this.to,
    this.channel,
    this.file,
    this.dedupeKey,
    this.internet = false,
  });

  bool get isSpan => end != null && end! > start;

  /// Last instant covered by the event.
  int get last => end ?? start;

  /// Lightweight form sent for each visible mark.
  Map<String, Object?> toMarkJson() => {
    'i': id,
    's': start,
    'e': ?end,
    'k': kind,
    't': title,
    if (outgoing) 'o': true,
  };

  Map<String, Object?> toJson() => {
    ...toMarkJson(),
    'tr': track.name,
    'r': row,
    'b': ?body,
    'f': ?from,
    'to': ?to,
    'c': ?channel,
    'fl': ?file,
    if (internet) 'n': true,
  };

  static TimelineEvent fromJson(Map json) => TimelineEvent(
    id: json['i'] as String,
    track: TimelineTrack.values.byName(json['tr'] as String? ?? 'comms'),
    row: json['r'] as String? ?? '',
    start: json['s'] as int,
    end: json['e'] as int?,
    kind: json['k'] as String,
    title: json['t'] as String? ?? '',
    body: json['b'] as String?,
    outgoing: json['o'] == true,
    from: json['f'] as String?,
    to: json['to'] as String?,
    channel: json['c'] as String?,
    file: json['fl'] as String?,
    internet: json['n'] == true,
  );
}

/// A visible mark as received by the Timeline tab.
class TimelineMark {
  final String id;
  final int start;
  final int? end;
  final String kind;
  final String title;
  final bool outgoing;

  const TimelineMark({
    required this.id,
    required this.start,
    this.end,
    required this.kind,
    required this.title,
    this.outgoing = false,
  });

  bool get isSpan => end != null && end! > start;

  static TimelineMark fromJson(Map json) => TimelineMark(
    id: json['i'] as String,
    start: json['s'] as int,
    end: json['e'] as int?,
    kind: json['k'] as String,
    title: json['t'] as String? ?? '',
    outgoing: json['o'] == true,
  );
}

/// Trims [text] to one line of at most [max] characters.
String timelineSnippet(String? text, [int max = 90]) {
  if (text == null) return '';
  final line = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (line.length <= max) return line;
  return '${line.substring(0, max - 1)}…';
}
