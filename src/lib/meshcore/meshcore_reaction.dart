import 'dart:convert';
import 'dart:typed_data';

import 'package:characters/characters.dart';
import 'package:crypto/crypto.dart';

import 'meshcore_message.dart';

enum MeshCoreReactionFormat { meshCoreOne, meshCoreOpen }

class ParsedMeshCoreReaction {
  const ParsedMeshCoreReaction({
    required this.emoji,
    required this.hash,
    required this.format,
    this.targetSender,
  });

  final String emoji;
  final String hash;
  final MeshCoreReactionFormat format;
  final String? targetSender;
}

abstract final class MeshCoreReactionCodec {
  static const _crockford = '0123456789abcdefghjkmnpqrstvwxyz';
  static const _meshCoreOpenEmojis = [
    '👍', '❤️', '😂', '🎉', '👏', '🔥',
    '😀', '😃', '😄', '😁', '😅', '😆', '🤣', '😊',
    '😇', '🙂', '🙃', '😉', '😌', '😍', '🥰', '😘',
    '😗', '😙', '😚', '😋', '😛', '😝', '😜', '🤪',
    '🤨', '🧐', '🤓', '😎', '🥸', '🤩', '🥳', '😏',
    '😒', '😞', '😔', '😟', '😕', '🙁', '😣', '😖',
    '😫', '😩', '🥺', '😢', '😭', '😤', '😠', '😡',
    '🤬', '🤯', '😳', '🥵', '🥶', '😱', '😨', '😰',
    '😥', '😓', '🤗', '🤔', '🤭', '🤫', '🤥', '😶',
    '👍', '👎', '👊', '✊', '🤛', '🤜', '🤞', '✌️',
    '🤟', '🤘', '👌', '🤌', '🤏', '👈', '👉', '👆',
    '👇', '☝️', '👋', '🤚', '🖐️', '✋', '🖖', '👏',
    '🙌', '👐', '🤲', '🤝', '🙏', '✍️', '💅', '🤳',
    '💪',
    '❤️', '🧡', '💛', '💚', '💙', '💜', '🖤', '🤍',
    '🤎', '💔', '❤️‍🔥', '❤️‍🩹', '💕', '💞', '💓', '💗',
    '💖', '💘', '💝', '💟', '💌', '💢', '💥', '💫',
    '💦', '💨', '🕳️', '💬', '👁️‍🗨️', '🗨️', '🗯️', '💭',
    '🎉', '🎊', '🎈', '🎁', '🎀', '🪅', '🪆', '🏆',
    '🥇', '🥈', '🥉', '⚽', '⚾', '🥎', '🏀', '🏐',
    '🏈', '🏉', '🎾', '🥏', '🎳', '🏏', '🏑', '🏒',
    '🥍', '🏓', '🏸', '🥊', '🥋', '🥅', '⛳', '🔥',
    '⭐', '🌟', '✨', '⚡', '💡', '🔦', '🏮', '🪔',
    '📱', '💻', '⌚', '📷', '📺', '📻', '🎵', '🎶',
    '🚀',
  ];

  static String build(MeshCoreMessage target, String emoji) {
    if (!_isEmoji(emoji)) throw ArgumentError.value(emoji, 'emoji');
    final hash = meshCoreOneHash(target.text, target.senderTime);
    if (target.kind == MeshCoreKind.group) {
      if (target.sender.isEmpty ||
          target.sender.contains(']') ||
          target.sender.contains('\n') ||
          target.sender.contains('\r') ||
          target.sender.contains('@[')) {
        throw ArgumentError.value(target.sender, 'target.sender');
      }
      return '@[${target.sender}]$emoji\n$hash';
    }
    return '$emoji\n$hash';
  }

  static ParsedMeshCoreReaction? parse(String text) =>
      _parseMeshCoreOne(text) ?? _parseMeshCoreOpen(text);

  static String meshCoreOneHash(String text, int senderTimestamp) {
    final bytes = BytesBuilder(copy: false)
      ..add(utf8.encode(text))
      ..add([
        senderTimestamp & 0xff,
        (senderTimestamp >> 8) & 0xff,
        (senderTimestamp >> 16) & 0xff,
        (senderTimestamp >> 24) & 0xff,
      ]);
    return _encodeCrockford(sha256.convert(bytes.takeBytes()).bytes);
  }

  static String meshCoreOpenHash(
    String text,
    int senderTimestamp, {
    String? sender,
  }) {
    final firstFive = text.substring(0, text.length < 5 ? text.length : 5);
    final input = '$senderTimestamp${sender ?? ''}$firstFive';
    final hash = _stableStringHash(input) & 0xffff;
    return hash.toRadixString(16).padLeft(4, '0');
  }

  static ParsedMeshCoreReaction? _parseMeshCoreOne(String text) {
    final newline = text.lastIndexOf('\n');
    if (newline < 0) return null;
    final rawHash = text.substring(newline + 1);
    if (rawHash.length != 8) return null;
    final hash = _normalizeCrockford(rawHash);
    if (hash == null) return null;

    final body = text.substring(0, newline);
    final mention = body.indexOf('@[');
    if (mention >= 0) {
      final before = body.substring(0, mention);
      final after = body.substring(mention + 2);
      if (before.isEmpty) {
        final close = after.indexOf(']');
        if (close <= 0) return null;
        final sender = after.substring(0, close);
        final emoji = after.substring(close + 1);
        if (!_isEmoji(emoji)) return null;
        return ParsedMeshCoreReaction(
          emoji: emoji,
          hash: hash,
          format: MeshCoreReactionFormat.meshCoreOne,
          targetSender: sender,
        );
      }
      if (!after.endsWith(']') || after.length < 2) return null;
      final emoji = before;
      final sender = after.substring(0, after.length - 1);
      if (sender.isEmpty || !_isEmoji(emoji)) return null;
      return ParsedMeshCoreReaction(
        emoji: emoji,
        hash: hash,
        format: MeshCoreReactionFormat.meshCoreOne,
        targetSender: sender,
      );
    }

    if (!_isEmoji(body)) return null;
    return ParsedMeshCoreReaction(
      emoji: body,
      hash: hash,
      format: MeshCoreReactionFormat.meshCoreOne,
    );
  }

  static ParsedMeshCoreReaction? _parseMeshCoreOpen(String text) {
    final match = RegExp(r'^r:([0-9a-f]{4}):([0-9a-f]{2})$').firstMatch(text);
    if (match == null) return null;
    final index = int.parse(match.group(2)!, radix: 16);
    if (index >= _meshCoreOpenEmojis.length) return null;
    return ParsedMeshCoreReaction(
      emoji: _meshCoreOpenEmojis[index],
      hash: match.group(1)!,
      format: MeshCoreReactionFormat.meshCoreOpen,
    );
  }

  static String? _normalizeCrockford(String input) {
    final result = StringBuffer();
    for (final rune in input.toUpperCase().runes) {
      final char = String.fromCharCode(rune);
      final normalized = switch (char) {
        'O' => '0',
        'I' || 'L' => '1',
        _ => char.toLowerCase(),
      };
      if (!_crockford.contains(normalized)) return null;
      result.write(normalized);
    }
    return result.toString();
  }

  static String _encodeCrockford(List<int> digest) {
    final bytes = digest.take(5).toList();
    final result = StringBuffer();
    for (var group = 0; group < 8; group++) {
      var value = 0;
      for (var bit = 0; bit < 5; bit++) {
        final bitIndex = group * 5 + bit;
        value <<= 1;
        if (bitIndex < 40) {
          value |= (bytes[bitIndex ~/ 8] >> (7 - bitIndex % 8)) & 1;
        }
      }
      result.write(_crockford[value]);
    }
    return result.toString();
  }

  static bool _isEmoji(String value) {
    if (value.isEmpty || value.characters.length != 1) return false;
    return value.runes.any(
      (rune) =>
          (rune >= 0x1f000 && rune <= 0x1faff) ||
          (rune >= 0x2600 && rune <= 0x27bf) ||
          (rune >= 0x2300 && rune <= 0x23ff) ||
          (rune >= 0x2b00 && rune <= 0x2bff) ||
          (rune >= 0x2194 && rune <= 0x21ff) ||
          (rune >= 0x2934 && rune <= 0x2935) ||
          (rune >= 0x3030 && rune <= 0x303d) ||
          rune == 0x00a9 ||
          rune == 0x00ae ||
          rune == 0x203c ||
          rune == 0x2049 ||
          rune == 0x2122 ||
          rune == 0x2139 ||
          rune == 0x24c2 ||
          rune == 0x3297 ||
          rune == 0x3299 ||
          rune == 0xfe0f ||
          rune == 0x20e3,
    );
  }

  static int _stableStringHash(String input) {
    const mask32 = 0xffffffff;
    var hash = 0;
    for (final unit in input.codeUnits) {
      hash = (hash + unit) & mask32;
      hash = (hash + ((hash << 10) & mask32)) & mask32;
      hash ^= hash >> 6;
    }
    hash = (hash + ((hash << 3) & mask32)) & mask32;
    hash ^= hash >> 11;
    hash = (hash + ((hash << 15) & mask32)) & mask32;
    hash &= 0x3fffffff;
    return hash == 0 ? 1 : hash;
  }
}
