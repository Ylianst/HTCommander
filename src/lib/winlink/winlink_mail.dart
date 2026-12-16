/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart' show GZipDecoder, GZipEncoder;

import 'winlink_proposal.dart';
import 'winlink_utils.dart';

/// A file attached to a [WinLinkMail].
class WinLinkMailAttachement {
  WinLinkMailAttachement({this.name = '', Uint8List? data})
    : data = data ?? Uint8List(0);

  String name;
  Uint8List data;

  /// Serializes to a JSON-compatible map matching the C# backup format, where
  /// the attachment bytes are encoded as a Base64 string.
  Map<String, dynamic> toJson() => {'Name': name, 'Data': base64.encode(data)};

  /// Recreates an attachment from a map produced by [toJson] (or by the C#
  /// application's JSON backup).
  static WinLinkMailAttachement fromJson(Map<String, dynamic> json) {
    final rawData = json['Data'];
    Uint8List bytes;
    if (rawData is String) {
      bytes = base64.decode(rawData);
    } else if (rawData is List) {
      bytes = Uint8List.fromList(rawData.cast<int>());
    } else {
      bytes = Uint8List(0);
    }
    return WinLinkMailAttachement(
      name: (json['Name'] as String?) ?? '',
      data: bytes,
    );
  }
}

/// Bit flags applied to a [WinLinkMail].
enum MailFlags {
  unread(1),
  private(2),
  p2p(4);

  const MailFlags(this.value);
  final int value;
}

/// Result of [WinLinkMail.decodeBlocksToEmail].
class WinLinkMailDecodeResult {
  WinLinkMailDecodeResult(this.mail, this.fail, this.dataConsumed);

  final WinLinkMail? mail;
  final bool fail;
  final int dataConsumed;
}

/// Result of [WinLinkMail.encodeMailToBlocks].
class WinLinkMailEncodeResult {
  WinLinkMailEncodeResult(
    this.blocks,
    this.uncompressedSize,
    this.compressedSize,
  );

  final List<Uint8List>? blocks;
  final int uncompressedSize;

  /// Size of the compressed payload, excluding the B2F block framing. This is
  /// the value carried by the proposal line.
  final int compressedSize;
}

/// A Winlink email message.
class WinLinkMail {
  WinLinkMail();

  String? mid;
  DateTime dateTime = DateTime.now();
  String? from;
  String? to;
  String? cc;
  String? subject;
  String? mbo;
  String? body;
  String? tag;
  String? location;
  List<WinLinkMailAttachement>? attachments;
  int flags = 0; // 1 = Unread
  // Mailbox name (Inbox, Outbox, Draft, Sent, Archive, Trash, or custom)
  String mailbox = 'Inbox';

  /// Decodes a sequence of B2F blocks into a [WinLinkMail].
  ///
  /// [compression] must match the proposal the blocks were accepted for. For
  /// GZIP, [expectedSize] (the proposal's uncompressed size) is required: it
  /// bounds the decompression and must match the decoded length exactly.
  static WinLinkMailDecodeResult decodeBlocksToEmail(
    Uint8List? block, {
    WinlinkCompressionType compression = WinlinkCompressionType.lzhuf,
    int? expectedSize,
  }) {
    if (block == null || block.isEmpty) {
      return WinLinkMailDecodeResult(null, false, 0);
    }
    if (block.length > maxWinlinkCompressedMailBytes ||
        (compression == WinlinkCompressionType.gzip &&
            (expectedSize == null ||
                expectedSize <= 0 ||
                expectedSize > maxWinlinkUncompressedMailBytes))) {
      return WinLinkMailDecodeResult(null, true, 0);
    }

    // Figure out if we have a full mail and the size of the mail
    int cmdlen;
    int payloadLen = 0;
    int ptr = 0;
    bool completeMail = false;
    while (!completeMail && ((ptr + 1) < block.length)) {
      final cmd = block[ptr];
      switch (cmd) {
        case 1:
          cmdlen = block[ptr + 1];
          ptr += (2 + cmdlen);
          break;
        case 2:
          cmdlen = block[ptr + 1];
          payloadLen += cmdlen;
          ptr += (2 + cmdlen);
          break;
        case 4:
          ptr += 2;
          completeMail = true;
          break;
        default:
          return WinLinkMailDecodeResult(null, false, 0);
      }
    }
    if (!completeMail) return WinLinkMailDecodeResult(null, false, 0);

    ptr = 0;
    final payload = Uint8List(payloadLen);
    int payloadPtr = 0;
    completeMail = false;
    while (!completeMail && ((ptr + 1) < block.length)) {
      final cmd = block[ptr];
      switch (cmd) {
        case 1:
          cmdlen = block[ptr + 1];
          ptr += (2 + cmdlen);
          break;
        case 2:
          cmdlen = block[ptr + 1];
          payload.setRange(payloadPtr, payloadPtr + cmdlen, block, ptr + 2);
          payloadPtr += cmdlen;
          ptr += (2 + cmdlen);
          break;
        case 4:
          cmdlen = block[ptr + 1];
          if (WinLinkChecksum.computeChecksum(payload) != cmdlen) {
            return WinLinkMailDecodeResult(null, true, 0);
          }
          ptr += 2;
          completeMail = true;
          break;
      }
    }

    // Decompress the mail
    final Uint8List? decoded = compression == WinlinkCompressionType.gzip
        ? _gzipDecode(payload, expectedSize)
        : _lzhufDecode(payload);
    if (decoded == null) return WinLinkMailDecodeResult(null, true, 0);

    // Decode the mail
    final mail = deserializeMail(decoded);
    if (mail == null) return WinLinkMailDecodeResult(null, true, 0);
    return WinLinkMailDecodeResult(mail, false, ptr);
  }

  static Uint8List? _lzhufDecode(Uint8List payload) {
    if (payload.length < 6) return null;
    final expectedLength =
        payload[2] +
        (payload[3] << 8) +
        (payload[4] << 16) +
        (payload[5] << 24);
    if (expectedLength <= 0 ||
        expectedLength > maxWinlinkUncompressedMailBytes) {
      return null;
    }
    WinlinkDecodeResult? decoded;
    try {
      decoded = WinlinkCompression.decode(
        payload,
        checkCRC: true,
        expectedSize: expectedLength,
      );
    } catch (_) {
      decoded = null;
    }
    if (decoded == null || decoded.count != expectedLength) return null;
    return decoded.data;
  }

  static Uint8List? _gzipDecode(Uint8List payload, int? expectedSize) {
    if (expectedSize == null ||
        expectedSize <= 0 ||
        expectedSize > maxWinlinkUncompressedMailBytes) {
      return null;
    }
    try {
      final data = const GZipDecoder().decodeBytes(
        payload,
        verify: true,
        throwOnError: true,
        maxOutputSize: expectedSize,
      );
      return data.length == expectedSize ? data : null;
    } catch (_) {
      return null;
    }
  }

  /// Encodes [mail] into a list of 128-byte B2F blocks, compressing the
  /// payload with [compression].
  static WinLinkMailEncodeResult encodeMailToBlocks(
    WinLinkMail mail, {
    WinlinkCompressionType compression = WinlinkCompressionType.lzhuf,
  }) {
    final uncompressedMail = serializeMail(mail);
    final uncompressedSize = uncompressedMail.length;
    final payloadBuf = compression == WinlinkCompressionType.gzip
        ? const GZipEncoder().encodeBytes(uncompressedMail, level: 9)
        : WinlinkCompression.encode(uncompressedMail, prependCRC: true);
    final subjectBuf = utf8.encode(mail.subject ?? '');
    final blocks = <Uint8List>[];

    // Encode the binary header
    final memoryStream = BytesBuilder();
    memoryStream.addByte(0x01);
    memoryStream.addByte((subjectBuf.length + 3) & 0xFF);
    memoryStream.add(subjectBuf);
    memoryStream.addByte(0x00);
    memoryStream.addByte(0x30); // ASCII '0' in HEX.
    memoryStream.addByte(0x00);

    int payloadPtr = 0;
    while (payloadPtr < payloadBuf.length) {
      final blockSize = min(250, payloadBuf.length - payloadPtr);
      memoryStream.addByte(0x02);
      memoryStream.addByte(blockSize & 0xFF);
      memoryStream.add(payloadBuf.sublist(payloadPtr, payloadPtr + blockSize));
      payloadPtr += blockSize;
    }

    memoryStream.addByte(0x04);
    memoryStream.addByte(WinLinkChecksum.computeChecksum(payloadBuf));

    final output = memoryStream.toBytes();

    // Break the output into 128 byte blocks
    int outputPtr = 0;
    while (outputPtr < output.length) {
      final blockSize = min(128, output.length - outputPtr);
      blocks.add(
        Uint8List.sublistView(output, outputPtr, outputPtr + blockSize),
      );
      outputPtr += blockSize;
    }

    return WinLinkMailEncodeResult(blocks, uncompressedSize, payloadBuf.length);
  }

  static Uint8List serializeMail(WinLinkMail mail) {
    final memoryStream = BytesBuilder();
    final bodyData = utf8.encode(mail.body ?? '');
    final between = Uint8List.fromList(const [0x0D, 0x0A]);
    final end = Uint8List.fromList(const [0x00]);

    final sb = StringBuffer();
    sb.write('MID: ${mail.mid}\r\n');
    sb.write('Date: ${_formatDate(mail.dateTime)}\r\n');
    if ((mail.flags & MailFlags.private.value) != 0) {
      sb.write('Type: Private\r\n');
    }
    if (_notEmpty(mail.from)) sb.write('From: ${mail.from}\r\n');
    if (_notEmpty(mail.to)) sb.write('To: ${mail.to}\r\n');
    if (_notEmpty(mail.cc)) sb.write('Cc: ${mail.cc}\r\n');
    if (_notEmpty(mail.subject)) sb.write('Subject: ${mail.subject}\r\n');
    if (_notEmpty(mail.mbo)) sb.write('Mbo: ${mail.mbo}\r\n');
    if ((mail.flags & MailFlags.p2p.value) != 0) sb.write('X-P2P: True\r\n');
    if (_notEmpty(mail.location)) sb.write('X-Location: ${mail.location}\r\n');
    if (_notEmpty(mail.body)) sb.write('Body: ${bodyData.length}\r\n');
    if (mail.attachments != null) {
      for (final attachement in mail.attachments!) {
        sb.write('File: ${attachement.data.length} ${attachement.name}\r\n');
      }
    }
    sb.write('\r\n');

    // Assemble the binary email
    memoryStream.add(utf8.encode(sb.toString()));
    memoryStream.add(bodyData);
    memoryStream.add(between);
    if (mail.attachments != null) {
      for (final attachement in mail.attachments!) {
        memoryStream.add(attachement.data);
        memoryStream.add(between);
      }
    }
    memoryStream.add(end);
    return memoryStream.toBytes();
  }

  static int findFirstDoubleNewline(Uint8List? data) {
    // Not enough data to contain \r\n\r\n
    if (data == null || data.length < 4) return -1;
    for (int i = 0; i <= data.length - 4; i++) {
      // Found \r\n\r\n at index i
      if (data[i] == 0x0D &&
          data[i + 1] == 0x0A &&
          data[i + 2] == 0x0D &&
          data[i + 3] == 0x0A) {
        return i;
      }
    }
    return -1; // \r\n\r\n not found
  }

  // https://winlink.org/sites/default/files/downloads/winlink_data_flow_and_data_packaging.pdf
  static WinLinkMail? deserializeMail(Uint8List databuf) {
    final currentMail = WinLinkMail();

    // Pull the header out of the data
    final headerLimit = findFirstDoubleNewline(databuf);
    if (headerLimit < 0) return null;
    final header = utf8.decode(
      databuf.sublist(0, headerLimit),
      allowMalformed: true,
    );

    // Decode the header
    bool done = false;
    int bodyLength = -1;
    int ptr = headerLimit + 4;
    final lines = header.replaceAll('\r\n', '\n').split(RegExp(r'[\n\r]'));
    for (final line in lines) {
      if (done) continue;
      final i = line.indexOf(':');
      if (i > 0) {
        final key = line.substring(0, i).toLowerCase().trim();
        final value = line.substring(i + 1).trim();

        switch (key) {
          case '':
            done = true;
            break;
          case 'mid':
            currentMail.mid = value;
            break;
          case 'date':
            currentMail.dateTime = _parseDate(value);
            break;
          case 'type':
            if (value.toLowerCase() == 'private') {
              currentMail.flags |= MailFlags.private.value;
            }
            break;
          case 'to':
            currentMail.to = _appendRecipient(currentMail.to, value);
            break;
          case 'cc':
            currentMail.cc = _appendRecipient(currentMail.cc, value);
            break;
          case 'from':
            currentMail.from = value;
            break;
          case 'subject':
            currentMail.subject = value;
            break;
          case 'mbo':
            currentMail.mbo = value;
            break;
          case 'body':
            bodyLength = int.parse(value);
            break;
          case 'file':
            final j = value.indexOf(' ');
            if (j > 0) {
              final attachement = WinLinkMailAttachement(
                name: value.substring(j + 1).trim(),
                data: Uint8List(
                  int.parse(value.substring(0, j).toLowerCase().trim()),
                ),
              );
              currentMail.attachments ??= <WinLinkMailAttachement>[];
              currentMail.attachments!.add(attachement);
            }
            break;
          case 'x-location':
            currentMail.location = value;
            break;
          case 'x-p2p':
            if (value.toLowerCase() == 'true') {
              currentMail.flags |= MailFlags.p2p.value;
            }
            break;
        }
      }
    }

    // Pull the body out of the data
    if (bodyLength > 0) {
      currentMail.body = utf8.decode(
        databuf.sublist(ptr, ptr + bodyLength),
        allowMalformed: true,
      );
      ptr += (bodyLength + 2);
    }

    // Pull the attachments out of the data
    if (currentMail.attachments != null) {
      for (final attachment in currentMail.attachments!) {
        attachment.data.setRange(0, attachment.data.length, databuf, ptr);
        ptr += (attachment.data.length + 2);
      }
    }

    return currentMail;
  }

  /// Serializes to a JSON-compatible map matching the C# backup format, used by
  /// the mail backup / restore feature.
  Map<String, dynamic> toJson({bool includeAttachments = true}) => {
    'MID': mid,
    'DateTime': dateTime.toIso8601String(),
    'From': from,
    'To': to,
    'Cc': cc,
    'Subject': subject,
    'Mbo': mbo,
    'Body': body,
    'Tag': tag,
    'Location': location,
    if (includeAttachments)
      'Attachments': attachments?.map((a) => a.toJson()).toList(),
    'Flags': flags,
    'Mailbox': mailbox,
  };

  /// Recreates a mail from a map produced by [toJson] (or by the C#
  /// application's JSON backup). Tolerant of missing keys.
  static WinLinkMail fromJson(Map<String, dynamic> json) {
    final mail = WinLinkMail();
    mail.mid = json['MID'] as String?;
    final dt = json['DateTime'];
    if (dt is String && dt.isNotEmpty) {
      mail.dateTime = DateTime.tryParse(dt) ?? DateTime.now();
    }
    mail.from = json['From'] as String?;
    mail.to = json['To'] as String?;
    mail.cc = json['Cc'] as String?;
    mail.subject = json['Subject'] as String?;
    mail.mbo = json['Mbo'] as String?;
    mail.body = json['Body'] as String?;
    mail.tag = json['Tag'] as String?;
    mail.location = json['Location'] as String?;
    final atts = json['Attachments'];
    if (atts is List) {
      mail.attachments = atts
          .whereType<Map>()
          .map(
            (a) => WinLinkMailAttachement.fromJson(a.cast<String, dynamic>()),
          )
          .toList();
    }
    mail.flags = (json['Flags'] as num?)?.toInt() ?? 0;
    final mailbox = json['Mailbox'] as String?;
    if (mailbox != null && mailbox.isNotEmpty) mail.mailbox = mailbox;
    return mail;
  }

  // Serializes a list of mails to a JSON array. Replaces the previous
  // line-oriented text format, which could not round-trip multiline bodies
  // (a body newline was escaped as a backslash followed by a real newline,
  // and reload only kept the first physical line of the body).
  static String serialize(List<WinLinkMail> mails) =>
      jsonEncode(mails.map((m) => m.toJson()).toList());

  // Deserializes a mail list. Reads the current JSON format and transparently
  // falls back to the legacy text format so mail stored by older versions is
  // recovered (including multiline bodies preserved as escaped continuations).
  static List<WinLinkMail> deserialize(String data) {
    final trimmed = data.trimLeft();
    if (trimmed.startsWith('[')) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is List) {
          return decoded
              .whereType<Map>()
              .map((m) => fromJson(m.cast<String, dynamic>()))
              .toList();
        }
      } catch (_) {
        // Not valid JSON after all - fall back to the legacy text parser.
      }
    }
    return _deserializeLegacyText(data);
  }

  // Parses the legacy line-oriented text format. Physical lines belonging to an
  // escaped (backslash-continued) body value are rejoined before parsing so the
  // full body is recovered instead of just its first line.
  static List<WinLinkMail> _deserializeLegacyText(String data) {
    final normalized = data.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final physical = normalized.split('\n');

    // Rejoin physical lines whose value ends with an escaped newline (an odd
    // number of trailing backslashes means the final backslash escapes it).
    final logical = <String>[];
    int idx = 0;
    while (idx < physical.length) {
      var line = physical[idx++];
      while (_endsWithOddBackslashes(line) && idx < physical.length) {
        line = '$line\n${physical[idx++]}';
      }
      logical.add(line);
    }

    final mails = <WinLinkMail>[];
    WinLinkMail? currentMail;
    String? fileName;
    for (final line in logical) {
      if (line.trim() == 'Mail:') {
        if (currentMail != null) {
          if (!_notEmpty(currentMail.mid)) currentMail.mid = generateMID();
          mails.add(currentMail);
        }
        currentMail = WinLinkMail();
        continue;
      }
      if (currentMail == null) continue;
      final i = line.indexOf('=');
      if (i <= 0) continue;
      final key = line.substring(0, i).trim();
      // The body keeps its raw (still-escaped) value so newlines survive; all
      // other fields are single-line and safe to trim.
      final rawValue = line.substring(i + 1);
      final value = rawValue.trim();

      switch (key) {
        case 'MID':
          currentMail.mid = value;
          break;
        case 'Time':
          currentMail.dateTime = DateTime.parse(value);
          break;
        case 'From':
          currentMail.from = value;
          break;
        case 'To':
          currentMail.to = value;
          break;
        case 'Cc':
          currentMail.cc = value;
          break;
        case 'Subject':
          currentMail.subject = value;
          break;
        case 'Mbo':
          currentMail.mbo = value;
          break;
        case 'Body':
          currentMail.body = _unescapeString(rawValue);
          break;
        case 'Tag':
          currentMail.tag = value;
          break;
        case 'Location':
          currentMail.location = value;
          break;
        case 'Flags':
          currentMail.flags = int.parse(value);
          break;
        case 'Mailbox':
          // Support both old integer format and new string format
          final mailboxIndex = int.tryParse(value);
          if (mailboxIndex != null) {
            // Convert old integer to string name
            const defaultMailboxes = [
              'Inbox',
              'Outbox',
              'Draft',
              'Sent',
              'Archive',
              'Trash',
            ];
            currentMail.mailbox =
                (mailboxIndex >= 0 && mailboxIndex < defaultMailboxes.length)
                ? defaultMailboxes[mailboxIndex]
                : 'Inbox';
          } else {
            currentMail.mailbox = value;
          }
          break;
        case 'File':
          fileName = value;
          break;
        case 'FileData':
          if (_notEmpty(fileName)) {
            currentMail.attachments ??= <WinLinkMailAttachement>[];
            final attachement = WinLinkMailAttachement(
              name: fileName!,
              data: base64.decode(value),
            );
            currentMail.attachments!.add(attachement);
            fileName = null;
          }
          break;
      }
    }

    if (currentMail != null) {
      if (!_notEmpty(currentMail.mid)) currentMail.mid = generateMID();
      mails.add(currentMail);
    }

    return mails;
  }

  static const String _escapeCharacter = '\\';

  // True when [s] ends with an odd number of backslashes, i.e. the last one
  // escapes the following newline in the legacy text format.
  static bool _endsWithOddBackslashes(String s) {
    int count = 0;
    for (int i = s.length - 1; i >= 0; i--) {
      if (s[i] == _escapeCharacter) {
        count++;
      } else {
        break;
      }
    }
    return count.isOdd;
  }

  static String? _unescapeString(String? escapedData) {
    if (escapedData == null || escapedData.isEmpty) return escapedData;

    final sb = StringBuffer();
    bool escaping = false;
    for (final c in escapedData.split('')) {
      if (escaping) {
        sb.write(c); // Append the escaped character directly
        escaping = false;
      } else if (c == _escapeCharacter) {
        escaping = true; // Next character is escaped
      } else {
        sb.write(c); // Normal character
      }
    }
    return sb.toString();
  }

  static String generateMID() {
    final rng = Random.secure();
    final result = StringBuffer();
    for (int i = 0; i < 12; i++) {
      // Map byte to alphanumeric characters (0-9, A-Z)
      final value = rng.nextInt(256) % 36; // 36 = 10 digits + 26 letters
      if (value < 10) {
        result.writeCharCode(0x30 + value); // Digits 0-9
      } else {
        result.writeCharCode(0x41 + (value - 10)); // Uppercase letters A-Z
      }
    }
    return result.toString();
  }

  static bool isMailForStation(
    String? callsign,
    String? to,
    String? cc, {
    required void Function(bool others) onOthers,
  }) {
    final r1 = _isMailForStationEx(callsign, to);
    final r2 = _isMailForStationEx(callsign, cc);
    onOthers(r1.others || r2.others);
    return r1.match || r2.match;
  }

  static ({bool match, bool others}) _isMailForStationEx(
    String? callsign,
    String? t,
  ) {
    bool others = false;
    bool response = false;
    if (callsign == null || callsign.isEmpty || t == null || t.isEmpty) {
      return (match: false, others: false);
    }
    final s = t.split(';');
    for (final s2 in s) {
      if (s2.isEmpty) continue;
      bool match = false;
      final i = s2.indexOf('@');
      if (i == -1) {
        // Callsign
        if (callsign.toUpperCase() == s2.toUpperCase()) match = true;
        if (s2.toUpperCase().startsWith('${callsign.toUpperCase()}-')) {
          match = true;
        }
      } else {
        // Email
        final key = s2.substring(0, i).toUpperCase();
        final value = s2.substring(i + 1).toUpperCase();
        if ((value == 'WINLINK.ORG' && callsign.toUpperCase() == key) ||
            (key.toUpperCase().startsWith('$callsign-'))) {
          match = true;
        }
      }
      if (match) {
        response = true;
      } else {
        others = true;
      }
    }
    return (match: response, others: others);
  }

  static bool _notEmpty(String? s) => s != null && s.isNotEmpty;

  // Appends a recipient to a semicolon-separated address list, used to merge
  // the repeated To:/Cc: headers a Winlink message can carry into one field.
  static String _appendRecipient(String? existing, String value) {
    if (value.isEmpty) return existing ?? '';
    if (existing == null || existing.isEmpty) return value;
    return '$existing;$value';
  }

  static String _formatDate(DateTime d) {
    String p2(int v) => v.toString().padLeft(2, '0');
    return '${d.year.toString().padLeft(4, '0')}/${p2(d.month)}/${p2(d.day)} '
        '${p2(d.hour)}:${p2(d.minute)}';
  }

  static DateTime _parseDate(String s) {
    final m = RegExp(
      r'^(\d{4})/(\d{1,2})/(\d{1,2})\s+(\d{1,2}):(\d{1,2})$',
    ).firstMatch(s.trim());
    if (m == null) return DateTime.now();
    return DateTime(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!),
      int.parse(m.group(4)!),
      int.parse(m.group(5)!),
    );
  }
}
