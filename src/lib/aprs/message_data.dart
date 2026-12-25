/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

/// APRS message subtype. Mirrors the C# `MessageType` enum.
enum MessageType {
  mtUnknown,
  mtGeneral,
  mtBulletin,
  mtAnnouncement,
  mtNWS,
  mtAck,
  mtRej,
  mtAutoAnswer,
}

/// Parsed APRS message fields. Mirrors the C# `MessageData` class.
class MessageData {
  String addressee = '';
  String seqId = '';
  String msgText = '';
  MessageType msgType = MessageType.mtUnknown;
  int msgIndex = 0;

  AprsBulletinAddress? get bulletin => AprsBulletinAddress.parse(addressee);
}

enum AprsBulletinKind { bulletin, announcement }

/// A bulletin line address, independent of the publisher's callsign.
class AprsBulletinAddress {
  final AprsBulletinKind kind;
  final String line;
  final String group;

  const AprsBulletinAddress(this.kind, this.line, this.group);

  static const allThreadKey = 'BULLETIN:*';
  static final _postablePattern = RegExp(r'^BLN(?:[0-9][A-Z0-9]{0,5}|[A-Z])$');

  /// Addresses HTCommander will originate: general (BLN0-9), group
  /// (BLN0WX, alphanumeric groups only) and announcement (BLNA-Z) lines.
  static bool isPostable(String address) => _postablePattern.hasMatch(address);

  /// The wire addressee, e.g. `BLN1`, `BLN4WX` or `BLNQ`.
  String get address => 'BLN$line$group';
  static final _bulletinPattern = RegExp(r'^BLN([0-9])([!-9;-~]{0,5})$');
  static final _announcementPattern = RegExp(r'^BLN([A-Z])$');

  static AprsBulletinAddress? parse(String address) {
    final normalized = address.trim().toUpperCase();
    final match = _bulletinPattern.firstMatch(normalized);
    if (match != null) {
      return AprsBulletinAddress(
        AprsBulletinKind.bulletin,
        match[1]!,
        match[2]!,
      );
    }
    final announcement = _announcementPattern.firstMatch(normalized);
    return announcement == null
        ? null
        : AprsBulletinAddress(
            AprsBulletinKind.announcement,
            announcement[1]!,
            '',
          );
  }

  String threadKey(String publisher) =>
      'BULLETIN:${publisher.trim().toUpperCase()}:$group';

  String slotKey(String publisher) =>
      '${threadKey(publisher)}:${kind.name}:$line';
}
