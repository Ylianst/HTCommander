/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:convert';

const meshCoreRecentMessageLimit = 2000;

class MeshCoreReaction {
  const MeshCoreReaction({required this.emoji, required this.sender});

  final String emoji;
  final String sender;

  Map<String, String> toJson() => {'emoji': emoji, 'sender': sender};

  static MeshCoreReaction fromJson(Map<dynamic, dynamic> json) =>
      MeshCoreReaction(
        emoji: json['emoji']?.toString() ?? '',
        sender: json['sender']?.toString() ?? '',
      );

  @override
  bool operator ==(Object other) =>
      other is MeshCoreReaction &&
      other.emoji == emoji &&
      other.sender == sender;

  @override
  int get hashCode => Object.hash(emoji, sender);
}

/// Conversation kinds for MeshCore messages.
abstract final class MeshCoreKind {
  /// Direct message; the peer is the 12-hex-digit public-key prefix.
  static const String user = 'user';

  /// Group channel; the peer is the channel key derived from its secret.
  static const String group = 'group';
}

/// Delivery states for MeshCore messages.
abstract final class MeshCoreDelivery {
  static const String received = 'received';
  static const String pending = 'pending';
  static const String sent = 'sent';
  static const String delivered = 'delivered';
  static const String failed = 'failed';
}

/// Whether [msg] should raise a notification: an incoming direct message,
/// i.e. one addressed to this companion. Group/channel messages and our own
/// outgoing messages never notify.
bool isDirectMessageToUs(MeshCoreMessage msg) =>
    !msg.outgoing && msg.kind == MeshCoreKind.user;

/// One MeshCore message as stored and passed over the Data Broker.
class MeshCoreMessage {
  int id;
  final DateTime time;
  final String radioKey;

  /// Sender clock (seconds since the epoch), used for de-duplication. A manual
  /// resend gives an outgoing message a fresh value.
  int senderTime;
  final String kind;
  final String peer;
  final bool outgoing;

  /// Display name of the sender. For group messages this comes from the
  /// message text and is not verified.
  final String sender;
  final String text;

  /// Received path length byte (0xFF = direct), when known.
  final int? pathLen;
  final double? snr;
  String state;
  int? ackTag;
  int retryCount;
  int repeatCount;
  int? roundTripMs;
  String? error;
  List<int>? pathBytes;
  int? pathHashWidth;
  bool? regionScoped;
  String? regionScopeCode;
  List<MeshCoreReaction> reactions;

  /// Transient outgoing reaction packet; it is sent but not saved as chat text.
  bool isReaction;
  String? reactionRequestId;

  MeshCoreMessage({
    this.id = 0,
    this.radioKey = '',
    required this.time,
    required this.senderTime,
    required this.kind,
    required this.peer,
    required this.outgoing,
    required this.sender,
    required this.text,
    this.pathLen,
    this.snr,
    required this.state,
    this.ackTag,
    this.retryCount = 0,
    this.repeatCount = 0,
    this.roundTripMs,
    this.error,
    this.pathBytes,
    this.pathHashWidth,
    this.regionScoped,
    this.regionScopeCode,
    List<MeshCoreReaction>? reactions,
    this.isReaction = false,
    this.reactionRequestId,
  }) : reactions = reactions ?? [];

  String get conversationKey => '$kind:$peer';

  Map<String, dynamic> toJson() => {
    'id': id,
    'radioKey': radioKey,
    'time': time.millisecondsSinceEpoch,
    'senderTime': senderTime,
    'kind': kind,
    'peer': peer,
    'out': outgoing,
    'sender': sender,
    'text': text,
    'pathLen': pathLen,
    'snr': snr,
    'state': state,
    'ack': ackTag,
    'retryCount': retryCount,
    'repeatCount': repeatCount,
    'roundTripMs': roundTripMs,
    'error': error,
    'pathBytes': pathBytes,
    'pathHashWidth': pathHashWidth,
    'regionScoped': regionScoped,
    'regionScopeCode': regionScopeCode,
    'reactions': [for (final reaction in reactions) reaction.toJson()],
  };

  static MeshCoreMessage fromJson(Map<dynamic, dynamic> j) => MeshCoreMessage(
    id: (j['id'] as num?)?.toInt() ?? 0,
    radioKey: j['radioKey']?.toString() ?? '',
    time: DateTime.fromMillisecondsSinceEpoch(
      (j['time'] as num?)?.toInt() ?? 0,
    ),
    senderTime: (j['senderTime'] as num?)?.toInt() ?? 0,
    kind: j['kind']?.toString() ?? MeshCoreKind.user,
    peer: j['peer']?.toString() ?? '',
    outgoing: j['out'] == true,
    sender: j['sender']?.toString() ?? '',
    text: j['text']?.toString() ?? '',
    pathLen: (j['pathLen'] as num?)?.toInt(),
    snr: (j['snr'] as num?)?.toDouble(),
    state: j['state']?.toString() ?? MeshCoreDelivery.received,
    ackTag: (j['ack'] as num?)?.toInt(),
    retryCount: (j['retryCount'] as num?)?.toInt() ?? 0,
    repeatCount: (j['repeatCount'] as num?)?.toInt() ?? 0,
    roundTripMs: (j['roundTripMs'] as num?)?.toInt(),
    error: j['error'] as String?,
    pathBytes: j['pathBytes'] is List
        ? List<int>.from(j['pathBytes'] as List)
        : null,
    pathHashWidth: (j['pathHashWidth'] as num?)?.toInt(),
    regionScoped: j['regionScoped'] as bool?,
    regionScopeCode: j['regionScopeCode'] as String?,
    reactions: j['reactions'] is List
        ? (j['reactions'] as List)
              .whereType<Map>()
              .map(MeshCoreReaction.fromJson)
              .toList()
        : null,
  );

  Map<String, Object?> toRow() => {
    'time_ms': time.millisecondsSinceEpoch,
    'radio_key': radioKey,
    'sender_time': senderTime,
    'kind': kind,
    'peer': peer,
    'outgoing': outgoing ? 1 : 0,
    'sender': sender,
    'text': text,
    'path_len': pathLen,
    'snr': snr,
    'state': state,
    'ack_tag': ackTag,
    'retry_count': retryCount,
    'repeat_count': repeatCount,
    'round_trip_ms': roundTripMs,
    'error': error,
    'path_bytes': pathBytes == null ? null : jsonEncode(pathBytes),
    'path_hash_width': pathHashWidth,
    'region_scoped': regionScoped == null ? null : (regionScoped! ? 1 : 0),
    'region_scope_code': regionScopeCode,
    'reactions_json': jsonEncode([
      for (final reaction in reactions) reaction.toJson(),
    ]),
  };

  static MeshCoreMessage fromRow(Map<String, Object?> r) => MeshCoreMessage(
    id: r['id'] as int? ?? 0,
    radioKey: r['radio_key'] as String? ?? '',
    time: DateTime.fromMillisecondsSinceEpoch(r['time_ms'] as int? ?? 0),
    senderTime: r['sender_time'] as int? ?? 0,
    kind: r['kind'] as String? ?? MeshCoreKind.user,
    peer: r['peer'] as String? ?? '',
    outgoing: (r['outgoing'] as int? ?? 0) != 0,
    sender: r['sender'] as String? ?? '',
    text: r['text'] as String? ?? '',
    pathLen: r['path_len'] as int?,
    snr: (r['snr'] as num?)?.toDouble(),
    state: r['state'] as String? ?? MeshCoreDelivery.received,
    ackTag: r['ack_tag'] as int?,
    retryCount: r['retry_count'] as int? ?? 0,
    repeatCount: r['repeat_count'] as int? ?? 0,
    roundTripMs: r['round_trip_ms'] as int?,
    error: r['error'] as String?,
    pathBytes: r['path_bytes'] == null
        ? null
        : List<int>.from(jsonDecode(r['path_bytes'] as String) as List),
    pathHashWidth: r['path_hash_width'] as int?,
    regionScoped: r['region_scoped'] == null
        ? null
        : (r['region_scoped'] as int) != 0,
    regionScopeCode: r['region_scope_code'] as String?,
    reactions: r['reactions_json'] is String
        ? (jsonDecode(r['reactions_json'] as String) as List)
              .whereType<Map>()
              .map(MeshCoreReaction.fromJson)
              .toList()
        : null,
  );

  bool addReaction(String emoji, String sender) {
    if (reactions.any(
      (reaction) => reaction.emoji == emoji && reaction.sender == sender,
    )) {
      return false;
    }
    reactions = [...reactions, MeshCoreReaction(emoji: emoji, sender: sender)];
    return true;
  }
}
