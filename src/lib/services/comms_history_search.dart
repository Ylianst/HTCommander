// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0

/// Record categories offered by the Comms history search.
enum CommsHistoryType {
  all(<String>[]),
  speech(<String>['Voice']),
  messages(<String>['BSS', 'AX25', 'EchoLink', 'AllStarLink']),
  morse(<String>['Morse']),
  recordings(<String>['Recording', 'VoiceClip']),
  pictures(<String>['Picture']),
  other(<String>['Ident', 'Sarsat', 'Radiosonde']);

  const CommsHistoryType(this.encodings);

  /// Stored `encoding` values in this category; empty means every category.
  final List<String> encodings;
}

enum CommsHistoryDirection { all, received, sent }

/// Filters for searching the stored Comms archive. Serialized as a plain map so
/// it can travel over the Data Broker and the hosted-web WebSocket unchanged.
class CommsHistorySearch {
  CommsHistorySearch({
    String text = '',
    this.type = CommsHistoryType.all,
    this.direction = CommsHistoryDirection.all,
    this.from,
    this.to,
  }) : text = text.trim() {
    if (this.text.length > maxTextLength) {
      throw ArgumentError('Search text is too long');
    }
    if (from != null && to != null && !from!.isBefore(to!)) {
      throw ArgumentError('Invalid search date range');
    }
  }

  static const int maxTextLength = 200;

  /// Case-insensitive literal text matched against displayed text, the raw
  /// recognizer text, callsigns and channel names.
  final String text;
  final CommsHistoryType type;
  final CommsHistoryDirection direction;

  /// Inclusive lower bound.
  final DateTime? from;

  /// Exclusive upper bound.
  final DateTime? to;

  bool get isEmpty =>
      text.isEmpty &&
      type == CommsHistoryType.all &&
      direction == CommsHistoryDirection.all &&
      from == null &&
      to == null;

  Map<String, Object?> toJson() => <String, Object?>{
    if (text.isNotEmpty) 'text': text,
    if (type != CommsHistoryType.all) 'type': type.name,
    if (direction != CommsHistoryDirection.all) 'direction': direction.name,
    if (from != null) 'from': from!.millisecondsSinceEpoch,
    if (to != null) 'to': to!.millisecondsSinceEpoch,
  };

  /// Parses a request map, throwing [ArgumentError] for anything malformed so
  /// a bad request is reported instead of silently returning everything.
  factory CommsHistorySearch.fromJson(Object? json) {
    if (json is! Map) throw ArgumentError('Invalid history search');
    T pick<T extends Enum>(List<T> values, Object? raw, T fallback) {
      if (raw == null) return fallback;
      for (final value in values) {
        if (value.name == raw) return value;
      }
      throw ArgumentError('Invalid history search');
    }

    DateTime? time(Object? raw) {
      if (raw == null) return null;
      if (raw is! int) throw ArgumentError('Invalid history search');
      return DateTime.fromMillisecondsSinceEpoch(raw);
    }

    final text = json['text'];
    if (text != null && text is! String) {
      throw ArgumentError('Invalid history search');
    }
    return CommsHistorySearch(
      text: text as String? ?? '',
      type: pick(CommsHistoryType.values, json['type'], CommsHistoryType.all),
      direction: pick(
        CommsHistoryDirection.values,
        json['direction'],
        CommsHistoryDirection.all,
      ),
      from: time(json['from']),
      to: time(json['to']),
    );
  }

  /// SQLite LIKE folds case only for ASCII, so other text is matched in Dart.
  bool get textNeedsUnicodeMatch => text.codeUnits.any((unit) => unit > 0x7F);

  /// Unicode-aware literal match used when [textNeedsUnicodeMatch] is true.
  bool matchesText(Map<String, Object?> entry) {
    if (text.isEmpty) return true;
    final needle = text.toLowerCase();
    for (final key in const [
      'text',
      'originalText',
      'source',
      'destination',
      'channel',
    ]) {
      final value = entry[key];
      if (value is String && value.toLowerCase().contains(needle)) {
        return true;
      }
    }
    return false;
  }
}
