/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:collection';
import 'dart:typed_data';

import '../aprs/callsign.dart';

/// Releases pre-roll when the neural detector opens, and ends on its
/// hysteretic silence decision. Input frames are 512 samples at 16 kHz.
class SpeechAudioGate {
  final Queue<Float32List> _preRoll = Queue();
  bool _active = false;

  ({List<Float32List> audio, bool ended}) process(
    Float32List frame,
    bool detected,
  ) {
    if (detected) {
      final audio = <Float32List>[if (!_active) ..._preRoll, frame];
      _preRoll.clear();
      _active = true;
      return (audio: audio, ended: false);
    }
    final ended = _active;
    _active = false;
    _preRoll.add(frame);
    while (_preRoll.length > 10) {
      _preRoll.removeFirst();
    }
    return (audio: const [], ended: ended);
  }

  void reset() {
    _preRoll.clear();
    _active = false;
  }
}

/// Tracks acknowledged audio, not elapsed wall time or model-buffer size.
class SpeechAudioBacklog {
  static const int limitSamples = 16000 * 10;
  int samples = 0;
  bool overloaded = false;

  bool enqueue(int count) {
    if (overloaded) return false;
    if (samples + count > limitSamples) {
      overloaded = true;
      return false;
    }
    samples += count;
    return true;
  }

  void acknowledge(int count) {
    samples = (samples - count).clamp(0, limitSamples);
    if (samples <= limitSamples ~/ 2) overloaded = false;
  }

  int get milliseconds => samples * 1000 ~/ 16000;
}

/// Only remove repeated words when audio overlap was deliberately retained.
String appendSpeechText(String previous, String next, {bool overlap = false}) {
  previous = previous.trim();
  next = next.trim();
  if (previous.isEmpty) return next;
  if (next.isEmpty) return previous;
  if (overlap) {
    final before = previous.split(RegExp(r'\s+'));
    final after = next.split(RegExp(r'\s+'));
    String key(String word) => word.toLowerCase().replaceAll(
      RegExp(r'[^\p{L}\p{N}]', unicode: true),
      '',
    );
    for (var n = after.length.clamp(0, before.length); n > 0; n--) {
      var matches = true;
      for (var i = 0; i < n; i++) {
        final a = key(after[i]);
        if (a.isEmpty || a != key(before[before.length - n + i])) {
          matches = false;
          break;
        }
      }
      if (matches) {
        next = after.skip(n).join(' ');
        break;
      }
    }
  }
  return next.isEmpty ? previous : '$previous $next';
}

class RadioSpeechVocabulary {
  static const phonetics = <String, String>{
    'alpha': 'A',
    'alfa': 'A',
    'bravo': 'B',
    'charlie': 'C',
    'delta': 'D',
    'echo': 'E',
    'foxtrot': 'F',
    'golf': 'G',
    'hotel': 'H',
    'india': 'I',
    'juliet': 'J',
    'juliett': 'J',
    'kilo': 'K',
    'lima': 'L',
    'mike': 'M',
    'november': 'N',
    'oscar': 'O',
    'papa': 'P',
    'quebec': 'Q',
    'romeo': 'R',
    'sierra': 'S',
    'tango': 'T',
    'uniform': 'U',
    'victor': 'V',
    'whiskey': 'W',
    'whisky': 'W',
    'xray': 'X',
    'yankee': 'Y',
    'zulu': 'Z',
  };
  static const _digits = <String, String>{
    'zero': '0',
    'one': '1',
    'two': '2',
    'three': '3',
    'four': '4',
    'five': '5',
    'six': '6',
    'seven': '7',
    'eight': '8',
    'nine': '9',
    'niner': '9',
  };
  static final _call = RegExp(
    r'^(?:[A-Z]{1,2}|[0-9][A-Z]|[A-Z][0-9])[0-9][A-Z]{1,4}$',
  );
  static const _prefix = r'(?:[A-Z]{1,2}|[0-9][A-Z]|[A-Z][0-9])[0-9]';
  static final _malformedCall = RegExp('^($_prefix)([A-Z0-9]{1,4})\$');
  static final _writtenCall = RegExp(
    r'(?<![\p{L}\p{M}\p{N}_@/.-])'
    '($_prefix)'
    r'[ \t]*([A-Z0-9]{1,4})(?![\p{L}\p{M}\p{N}_@/-]|\.[\p{L}\p{N}])',
    unicode: true,
  );
  static final _words = RegExp(
    r'x[\s-]?ray(?![\p{L}\p{M}])|[\p{L}\p{M}]+|[0-9]+',
    caseSensitive: false,
    unicode: true,
  );
  static final _phoneticSeparator = RegExp(r'^[\s,-]*$');
  static final _singleDigit = RegExp(r'^[0-9]$');
  static final _ssid = RegExp(r'^[0-9]{1,2}$');
  static final _digit = RegExp('[0-9]');
  static final _shortPrefix = RegExp(r'^[A-Z]{1,2}$');
  static final _phoneticSpellingSeparator = RegExp(r'[\s-]');
  static const _digitHomophones = {
    'won': '1',
    'to': '2',
    'too': '2',
    'for': '4',
    'ate': '8',
  };

  static String? baseCallsign(String text) {
    final call = Callsign.parseCallsign(text);
    final base = call.baseCallsign;
    if (call.stationCallsign != base &&
        (!_ssid.hasMatch(call.stationCallsign.substring(base.length + 1)) ||
            call.ssid > 15)) {
      return null;
    }
    return _call.hasMatch(base) ? base : null;
  }

  static List<String> hotwords(String callSign) {
    final result = <String>[
      'CQ',
      'QSO',
      'QSY',
      'QTH',
      'QRM',
      'QRN',
      'QRP',
      'QRZ',
      'RST',
      'VHF',
      'UHF',
      'simplex',
      'repeater',
      'squelch',
      'kilohertz',
      'megahertz',
    ];
    final call = callSign.toUpperCase();
    if (_call.hasMatch(call)) {
      final spoken = <String>[];
      for (final letter in call.split('')) {
        spoken.add(
          phonetics.entries
                  .where((e) => e.value == letter)
                  .map((e) => e.key)
                  .firstOrNull ??
              _digits.entries.firstWhere((e) => e.value == letter).key,
        );
      }
      result.add(spoken.join(' '));
    }
    return result;
  }

  /// Complete phonetic callsigns normalize without a station list. A known
  /// station can also resolve a split callsign or one malformed symbol, but
  /// must not override a different, valid callsign.
  static String normalizeCallsigns(
    String text, {
    Iterable<String> knownCallsigns = const [],
  }) {
    if (text.isEmpty) return text;
    final known = <String>{
      for (final call in knownCallsigns) ?baseCallsign(call),
    };
    final words = _words.allMatches(text).toList();
    final output = StringBuffer();
    var copied = 0;
    var i = 0;
    while (i < words.length) {
      final start = i;
      final symbols = StringBuffer();
      var phoneticCount = 0;
      int? homophoneIndex;
      while (i < words.length) {
        if (i > start) {
          final separator = text.substring(words[i - 1].end, words[i].start);
          if (!_phoneticSeparator.hasMatch(separator)) break;
          if (known.isNotEmpty &&
              separator.contains('-') &&
              _ssid.hasMatch(words[i][0]!) &&
              _call.hasMatch(symbols.toString())) {
            break;
          }
        }
        final word = words[i]
            .group(0)!
            .toLowerCase()
            .replaceAll(_phoneticSpellingSeparator, '');
        final letter = phonetics[word];
        var symbol =
            letter ??
            _digits[word] ??
            (_singleDigit.hasMatch(word) ? word : null);
        if (symbol == null &&
            known.isNotEmpty &&
            phoneticCount > 0 &&
            _shortPrefix.hasMatch(symbols.toString())) {
          symbol = _digitHomophones[word];
          if (symbol != null) homophoneIndex = i;
        }
        if (symbol == null) break;
        if (letter != null) phoneticCount++;
        symbols.write(symbol);
        i++;
      }
      final candidate = symbols.toString();
      final replacement = homophoneIndex != null
          ? (phoneticCount >= 2 && known.contains(candidate) ? candidate : null)
          : phoneticCount > 0 && _call.hasMatch(candidate)
          ? candidate
          : phoneticCount >= 2
          ? _repairMalformedCall(candidate, known)
          : null;
      if (replacement != null) {
        output.write(text.substring(copied, words[start].start));
        output.write(replacement);
        copied = words[i - 1].end;
      } else if (homophoneIndex != null) {
        i = homophoneIndex;
      }
      if (i == start) i++;
    }
    output.write(text.substring(copied));
    final normalized = output.toString();
    if (known.isEmpty) return normalized;
    return normalized.replaceAllMapped(_writtenCall, (match) {
      final candidate = '${match[1]}${match[2]}';
      if (known.contains(candidate)) return candidate;
      return _repairMalformedCall(candidate, known) ?? match[0]!;
    });
  }

  static String? _repairMalformedCall(String candidate, Set<String> known) {
    if (known.isEmpty || _call.hasMatch(candidate)) return null;
    final match = _malformedCall.firstMatch(candidate);
    if (match == null) return null;
    final prefix = match[1]!;
    final suffix = match[2]!;
    // Only repair a single digit in the letter suffix; never guess the prefix
    // or call district. A second possible station makes the result ambiguous.
    final position = suffix.indexOf(_digit);
    if (suffix.length < 2 ||
        position < 0 ||
        suffix.indexOf(_digit, position + 1) >= 0) {
      return null;
    }
    String? found;
    for (var code = 65; code <= 90; code++) {
      final call =
          '$prefix${suffix.replaceRange(position, position + 1, String.fromCharCode(code))}';
      if (!known.contains(call)) continue;
      if (found != null) return null;
      found = call;
    }
    return found;
  }
}

/// Normalizes spoken digit sequences without rewriting isolated number words.
class RadioSpeechNumbers {
  static const _digitWords = <String, String>{
    'zero': '0',
    'oh': '0',
    'one': '1',
    'two': '2',
    'three': '3',
    'four': '4',
    'five': '5',
    'six': '6',
    'seven': '7',
    'eight': '8',
    'nine': '9',
    'niner': '9',
  };
  static const _wordBoundary = r'[\p{L}\p{M}\p{N}_]';
  static final _digitPattern = '(?:${_digitWords.keys.join('|')}|[0-9])';
  static final _number = RegExp(
    '(?<!$_wordBoundary)'
    '$_digitPattern(?:[\\s-]+$_digitPattern)*'
    '(?:\\s+(?:point|decimal|dot)\\s+'
    '$_digitPattern(?:[\\s-]+$_digitPattern)*)?'
    '(?!$_wordBoundary)',
    caseSensitive: false,
    unicode: true,
  );
  static final _time = RegExp(
    '(?<prefix>(?<!$_wordBoundary)(?:time(?:\\s+is)?|at)\\s+)'
    '(?<h1>$_digitPattern)(?:\\s+|-)'
    '(?<h2>$_digitPattern)(?:\\s+|-)'
    '(?<m1>$_digitPattern)(?:\\s+|-)'
    '(?<m2>$_digitPattern)(?!$_wordBoundary)',
    caseSensitive: false,
    unicode: true,
  );
  static final _gridSquare = RegExp(
    '(?<prefix>(?<!$_wordBoundary)'
    '(?:grid\\s+square|maidenhead(?:\\s+locator)?|locator)'
    '\\s+(?:is\\s+)?)'
    '(?<a>[\\p{L}]+)\\s+(?<b>[\\p{L}]+)\\s+'
    '(?<c>$_digitPattern)\\s+(?<d>$_digitPattern)'
    '(?:\\s+(?<e>[\\p{L}]+)\\s+(?<f>[\\p{L}]+))?'
    '(?!$_wordBoundary)',
    caseSensitive: false,
    unicode: true,
  );

  static String normalize(String text) {
    final gridNormalized = text.replaceAllMapped(_gridSquare, (match) {
      final a =
          RadioSpeechVocabulary.phonetics[_group(match, 'a')!.toLowerCase()];
      final b =
          RadioSpeechVocabulary.phonetics[_group(match, 'b')!.toLowerCase()];
      final c = _digit(_group(match, 'c')!);
      final d = _digit(_group(match, 'd')!);
      final eWord = _group(match, 'e');
      final fWord = _group(match, 'f');
      final e = eWord == null
          ? ''
          : RadioSpeechVocabulary.phonetics[eWord.toLowerCase()];
      final f = fWord == null
          ? ''
          : RadioSpeechVocabulary.phonetics[fWord.toLowerCase()];
      final square = '$a$b';
      final subsquare = '$e$f';
      if (a == null ||
          b == null ||
          c == null ||
          d == null ||
          !RegExp(r'^[A-R]{2}$').hasMatch(square) ||
          (eWord != null &&
              (e == null ||
                  f == null ||
                  !RegExp(r'^[A-X]{2}$').hasMatch(subsquare)))) {
        return match[0]!;
      }
      return '${_group(match, 'prefix')}$a$b$c$d$e$f';
    });

    final timeNormalized = gridNormalized.replaceAllMapped(_time, (match) {
      final hour = int.parse(
        '${_digit(_group(match, 'h1')!)}${_digit(_group(match, 'h2')!)}',
      );
      final minute = int.parse(
        '${_digit(_group(match, 'm1')!)}${_digit(_group(match, 'm2')!)}',
      );
      if (hour > 23 || minute > 59) return match[0]!;
      return '${_group(match, 'prefix')}${hour.toString().padLeft(2, '0')}:'
          '${minute.toString().padLeft(2, '0')}';
    });

    return timeNormalized.replaceAllMapped(_number, (match) {
      final tokens = match[0]!.split(RegExp(r'[\s-]+'));
      final decimalIndex = tokens.indexWhere(
        (token) => const {'point', 'decimal', 'dot'}.contains(token),
      );
      final digits = tokens
          .where((token) => !const {'point', 'decimal', 'dot'}.contains(token))
          .map(_digit)
          .whereType<String>()
          .toList();
      if (digits.length < 2) return match[0]!;
      if (decimalIndex < 0) return digits.join();
      final before = tokens.take(decimalIndex).map(_digit).join();
      var after = tokens.skip(decimalIndex + 1).map(_digit).join();
      if (before.isEmpty || after.isEmpty) return match[0]!;
      final frequencyCue =
          RegExp(
            r'\bfrequency\s*$',
            caseSensitive: false,
          ).hasMatch(text.substring(0, match.start)) ||
          RegExp(
            r'^\s*(?:mhz|megahertz|khz|kilohertz)\b',
            caseSensitive: false,
          ).hasMatch(text.substring(match.end));
      if (frequencyCue && after.length < 3) after = after.padRight(3, '0');
      return '$before.$after';
    });
  }

  static String? _digit(String word) =>
      _digitWords[word.toLowerCase()] ??
      (RegExp(r'^[0-9]$').hasMatch(word) ? word : null);

  static String? _group(Match match, String name) =>
      (match as RegExpMatch).namedGroup(name);
}

/// User-entered, literal phrase replacements. Applies each rule at most once
/// per matching span, without feeding replacement text back into the rules.
class SpeechReplacements {
  const SpeechReplacements._(this._pattern, this._replacements);

  factory SpeechReplacements.parse(String text) {
    final rules = <String, String>{};
    var lineNumber = 0;
    for (final line in text.split('\n')) {
      lineNumber++;
      if (line.trim().isEmpty) continue;
      final parts = line.split('=>');
      final phrase = parts.first.trim().replaceAll(_spaces, ' ');
      if (parts.length != 2 || phrase.isEmpty || parts.last.trim().isEmpty) {
        throw FormatException('Invalid speech replacement on line $lineNumber');
      }
      if (rules.containsKey(phrase.toLowerCase())) {
        throw FormatException(
          'Duplicate speech replacement on line $lineNumber',
        );
      }
      rules[phrase.toLowerCase()] = parts.last.trim();
    }
    if (rules.isEmpty) return const SpeechReplacements._(null, []);

    final phrases = rules.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    final alternatives = phrases
        .map((phrase) {
          final words = phrase.split(' ').map(RegExp.escape).join(r'\s+');
          return '($words)';
        })
        .join('|');
    final pattern = RegExp(
      '(?<!$_wordChar)(?:$alternatives)(?!$_wordChar)',
      caseSensitive: false,
      unicode: true,
    );
    return SpeechReplacements._(
      pattern,
      phrases.map((phrase) => rules[phrase]!).toList(),
    );
  }

  static final _spaces = RegExp(r'\s+');
  static const _wordChar = r'[\p{L}\p{M}\p{N}_]';
  final RegExp? _pattern;
  final List<String> _replacements;

  String apply(String text, {required String Function(String) normalize}) {
    final pattern = _pattern;
    if (pattern == null) return normalize(text);
    final output = StringBuffer();
    var copied = 0;
    for (final match in pattern.allMatches(text)) {
      output.write(normalize(text.substring(copied, match.start)));
      for (var i = 1; i <= match.groupCount; i++) {
        if (match[i] == null) continue;
        output.write(_replacements[i - 1]);
        break;
      }
      copied = match.end;
    }
    output.write(normalize(text.substring(copied)));
    return output.toString();
  }
}

/// Literal callsigns/keywords that should trigger a background speech alert.
class SpeechAlertMatcher {
  SpeechAlertMatcher._(this._terms);

  static const maxTerms = 64;
  static const maxTermLength = 80;

  factory SpeechAlertMatcher.parse(String text) {
    final terms = <String>[];
    final seen = <String>{};
    for (final line in text.split('\n')) {
      final term = line.trim();
      if (term.isEmpty) continue;
      if (term.length > maxTermLength) {
        throw const FormatException('Speech alert terms are too long');
      }
      if (seen.add(term.toLowerCase())) terms.add(term);
    }
    if (terms.length > maxTerms) {
      throw const FormatException('Too many speech alert terms');
    }
    return SpeechAlertMatcher._(terms);
  }

  final List<String> _terms;

  List<String> matchingTerms(String text, {String? ownCallsign}) {
    final own = ownCallsign?.trim();
    final baseCall = own == null
        ? null
        : RadioSpeechVocabulary.baseCallsign(own);
    final terms = <String>[
      ?baseCall,
      if (own != null && own.isNotEmpty) own,
      ..._terms,
    ];
    final matches = <String>[];
    final seen = <String>{};
    for (final term in terms) {
      if (!seen.add(term.toLowerCase())) continue;
      final pattern = RegExp(
        '(?<!${RadioSpeechNumbers._wordBoundary})'
        '${RegExp.escape(term)}'
        '(?!${RadioSpeechNumbers._wordBoundary})',
        caseSensitive: false,
        unicode: true,
      );
      if (pattern.hasMatch(text)) matches.add(term);
    }
    return matches;
  }
}
