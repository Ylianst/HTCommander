/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:convert';

import 'package:characters/characters.dart';

import 'aprs_link_policy.dart';

enum AprsDelivery { queued, sent, digipeated, delivered, rejected, failed, paused, stopped }

enum AprsComposeError { empty, control, reserved, tooLong, address, radio }

class AprsComposeException implements Exception {
  final AprsComposeError reason;
  const AprsComposeException(this.reason);
  @override
  String toString() => 'Invalid APRS message: ${reason.name}';
}

/// UTF-8 wire size of APRS message text.
int aprsTextBytes(String text) => utf8.encode(text).length;

bool _isUnsupportedRune(int rune) =>
    rune < 0x20 ||
    (rune >= 0x7F && rune <= 0x9F) ||
    (rune >= 0xD800 && rune <= 0xDFFF); // Lone surrogates cannot be UTF-8.

/// The 67-byte text field excludes the addressee and wire ID, but includes
/// gateway prefixes, multipart numbering and our seven-byte auth suffix.
/// Text is UTF-8 encoded (APRS 1.2); limits count bytes, not characters.
List<String> splitAprsMessage(String text, String destination, {bool authenticated = false}) {
  if (text.trim().isEmpty) throw const AprsComposeException(AprsComposeError.empty);
  if (text.runes.any(_isUnsupportedRune)) {
    throw const AprsComposeException(AprsComposeError.control);
  }
  if (RegExp(r'[{}|~]').hasMatch(text)) {
    throw const AprsComposeException(AprsComposeError.reserved);
  }
  final budget = 67 - (authenticated ? 7 : 0);
  if (aprsTextBytes(text) <= budget) return [text];
  var prefix = '';
  var body = text;
  if (destination == 'SMS' || destination == 'SMSGTE') {
    final match = RegExp(r'^@\S+ ').firstMatch(text);
    if (match != null) {
      prefix = match.group(0)!;
      body = text.substring(prefix.length);
    }
  }
  final prefixBytes = aprsTextBytes(prefix);
  for (var count = 2; count <= 20; count++) {
    final capacity = budget - prefixBytes - '($count/$count) '.length;
    if (capacity < 4) continue; // Must fit any single UTF-8 code point.
    final chunks = _chunkUtf8(body, capacity);
    // A wider counter can reduce capacity; use the actual count consistently.
    if (chunks.length != count) continue;
    return [
      for (var i = 0; i < count; i++) '$prefix(${i + 1}/$count) ${chunks[i]}',
    ];
  }
  throw const AprsComposeException(AprsComposeError.tooLong);
}

/// Bulletin lines are one unacknowledged 67-byte packet: no splitting, no auth
/// suffix and no message ID. Empty text is allowed and clears the line.
void validateAprsBulletinText(String text) {
  if (text.runes.any(_isUnsupportedRune)) {
    throw const AprsComposeException(AprsComposeError.control);
  }
  if (RegExp(r'[{}|~]').hasMatch(text)) {
    throw const AprsComposeException(AprsComposeError.reserved);
  }
  if (aprsTextBytes(text) > 67) {
    throw const AprsComposeException(AprsComposeError.tooLong);
  }
}

/// Packs [text] into chunks of at most [capacity] UTF-8 bytes, never splitting
/// a user-perceived character (e.g. an emoji ZWJ sequence) unless that
/// character alone exceeds [capacity], in which case it is split by code point.
List<String> _chunkUtf8(String text, int capacity) {
  final chunks = <String>[];
  final current = StringBuffer();
  var used = 0;
  void add(String unit, int bytes) {
    if (used + bytes > capacity) {
      chunks.add(current.toString());
      current.clear();
      used = 0;
    }
    current.write(unit);
    used += bytes;
  }

  for (final grapheme in text.characters) {
    final bytes = aprsTextBytes(grapheme);
    if (bytes <= capacity) {
      add(grapheme, bytes);
    } else {
      for (final rune in grapheme.runes) {
        final unit = String.fromCharCode(rune);
        add(unit, aprsTextBytes(unit));
      }
    }
  }
  if (used > 0) chunks.add(current.toString());
  return chunks;
}

class AprsOutboxPart {
  final int wireId;
  final String text;
  final AprsDelivery state;
  final int attempts;
  final DateTime? nextAttempt;
  final String? error;

  const AprsOutboxPart({
    required this.wireId,
    required this.text,
    this.state = AprsDelivery.queued,
    this.attempts = 0,
    this.nextAttempt,
    this.error,
  });

  bool get pending => state == AprsDelivery.queued || state == AprsDelivery.sent || state == AprsDelivery.digipeated;
  bool get answered => state == AprsDelivery.delivered || state == AprsDelivery.rejected;

  AprsOutboxPart update({
    AprsDelivery? state,
    int? attempts,
    DateTime? nextAttempt,
    String? error,
  }) => AprsOutboxPart(
    wireId: wireId,
    text: text,
    state: state ?? this.state,
    attempts: attempts ?? this.attempts,
    nextAttempt: nextAttempt,
    error: error,
  );

  Map<String, Object?> toJson() => {
    'wireId': wireId, 'text': text, 'state': state.name, 'attempts': attempts,
    'nextAttempt': nextAttempt?.millisecondsSinceEpoch, 'error': error,
  };

  factory AprsOutboxPart.fromJson(Map<String, dynamic> json) => AprsOutboxPart(
    wireId: json['wireId'] as int,
    text: json['text'] as String,
    state: AprsDelivery.values.byName(json['state'] as String),
    attempts: json['attempts'] as int,
    nextAttempt: json['nextAttempt'] == null ? null : DateTime.fromMillisecondsSinceEpoch(json['nextAttempt'] as int),
    error: json['error'] as String?,
  );
}

class AprsOutgoingMessage {
  final String id;
  final String source;
  final String destination;
  final String text;
  final DateTime created;
  final int radioDeviceId;
  final String? radioMac;
  final AprsLinkPolicy linkPolicy;
  bool get internet => linkPolicy.permitsInternet;
  final bool authenticated;
  final List<String>? route;
  final int maxAttempts;
  final int retrySeconds;
  final List<AprsOutboxPart> parts;

  const AprsOutgoingMessage({
    required this.id, required this.source, required this.destination,
    required this.text, required this.created, required this.radioDeviceId,
    required this.linkPolicy, required this.authenticated, required this.parts,
    this.radioMac, this.route, this.maxAttempts = 6, this.retrySeconds = 30,
  });

  bool get active => parts.any((p) => p.pending || p.state == AprsDelivery.paused);
  AprsDelivery get state {
    for (final state in const [
      AprsDelivery.rejected, AprsDelivery.failed, AprsDelivery.stopped,
      AprsDelivery.paused, AprsDelivery.queued, AprsDelivery.sent, AprsDelivery.digipeated,
    ]) {
      if (parts.any((p) => p.state == state)) return state;
    }
    return AprsDelivery.delivered;
  }

  AprsOutgoingMessage withParts(List<AprsOutboxPart> parts) => AprsOutgoingMessage(
    id: id, source: source, destination: destination, text: text, created: created,
    radioDeviceId: radioDeviceId,     radioMac: radioMac, linkPolicy: linkPolicy,
    authenticated: authenticated, route: route, maxAttempts: maxAttempts,
    retrySeconds: retrySeconds, parts: parts,
  );

  Map<String, Object?> toJson() => {
    'id': id, 'source': source, 'destination': destination, 'text': text,
    'created': created.millisecondsSinceEpoch, 'radioDeviceId': radioDeviceId,
    'radioMac': radioMac, 'internet': internet, 'authenticated': authenticated,
    'linkPolicy': linkPolicy.name,
    'route': route, 'maxAttempts': maxAttempts, 'retrySeconds': retrySeconds,
    'parts': parts.map((p) => p.toJson()).toList(),
  };

  factory AprsOutgoingMessage.fromJson(Map<String, dynamic> json) {
    if (json['linkPolicy'] == null && (json['radioDeviceId'] as int) < 0 &&
        json['internet'] == false) {
      throw const FormatException('Legacy APRS message has no permitted link');
    }
    final policy = json['linkPolicy'] == null
        ? AprsLinkPolicy.automatic.resolve(radioDeviceId: json['radioDeviceId'] as int,
            internetEnabled: json['internet'] as bool)
        : AprsLinkPolicy.values.byName(json['linkPolicy'] as String);
    if (policy == AprsLinkPolicy.automatic) {
      throw const FormatException('Stored APRS link policy must be resolved');
    }
    return AprsOutgoingMessage(
    id: json['id'] as String, source: json['source'] as String,
    destination: json['destination'] as String, text: json['text'] as String,
    created: DateTime.fromMillisecondsSinceEpoch(json['created'] as int),
    radioDeviceId: json['radioDeviceId'] as int, radioMac: json['radioMac'] as String?,
    linkPolicy: policy, authenticated: json['authenticated'] as bool,
    route: (json['route'] as List?)?.cast<String>(),
    maxAttempts: json['maxAttempts'] as int, retrySeconds: json['retrySeconds'] as int,
    parts: (json['parts'] as List).map((p) => AprsOutboxPart.fromJson(Map<String, dynamic>.from(p as Map))).toList(),
  );
  }
}
