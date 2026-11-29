import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/aprs/aprs_bulletin.dart';
import 'package:htcommander/aprs/aprs_conversation.dart';
import 'package:htcommander/aprs/aprs_packet.dart';
import 'package:htcommander/aprs/message_data.dart';
import 'package:htcommander/aprs/packet_data_type.dart';
import 'package:htcommander/aprsis/aprsis_client.dart';
import 'package:htcommander/aprsis/tnc2_codec.dart';

AprsPacket bulletin(
  String address,
  String text,
  int seconds, {
  String source = 'W1AW',
  bool internet = true,
}) {
  final ax25 = Tnc2Codec.decode('$source>APRS::${address.padRight(9)}:$text')!
    ..time = DateTime(2026).add(Duration(seconds: seconds));
  return AprsPacket.parse(ax25)!..fromAprsIs = internet;
}

void main() {
  test('equal-time restored updates retain capture order', () {
    final history = [
      for (var i = 0; i < 100; i++) bulletin('BLN1', i.isEven ? 'A' : 'B', 1),
    ];
    expect(aprsBulletinUpdates(history), history);
  });

  test(
    'classifies addresses, not text, and retains literal bulletin content',
    () {
      for (final text in [
        'Weather warning',
        'ack123',
        'rej123',
        'Literal {text',
        '',
      ]) {
        final packet = bulletin('BLN1', text, 1);
        expect(packet.messageData.msgType, MessageType.mtBulletin);
        expect(packet.messageData.msgText, text);
        expect(packet.messageData.seqId, isEmpty);
      }
      final announcement = bulletin('BLNQ', 'Event this weekend', 1);
      expect(announcement.messageData.msgType, MessageType.mtAnnouncement);
      expect(announcement.messageData.bulletin!.line, 'Q');
      final grouped = bulletin('BLN4WX', 'Snow warning', 1);
      expect(grouped.messageData.bulletin!.group, 'WX');
      expect(grouped.messageData.bulletin!.line, '4');
      expect(
        bulletin('N0CALL', 'BLN1 ordinary text', 1).messageData.bulletin,
        isNull,
      );
      for (final invalid in ['BLN', 'BLNQWX', 'BLN1ABCDEF', 'BLN1W X']) {
        expect(AprsBulletinAddress.parse(invalid), isNull, reason: invalid);
      }
      expect(
        AprsPacket.parse(
          Tnc2Codec.decode('W1AW>APRS::BLN1     XInvalid')!,
        )!.dataType,
        PacketDataType.invalidOrTestData,
      );
    },
  );

  test('threads by publisher and group, never by line or local identity', () {
    const local = AprsLocalStation('', '');
    String? peer(AprsPacket p) =>
        aprsPacketConversationPeer(p, outgoing: false, local: local);
    expect(peer(bulletin('BLN1', 'one', 1)), 'BULLETIN:W1AW:');
    expect(peer(bulletin('BLNQ', 'announcement', 2)), 'BULLETIN:W1AW:');
    expect(peer(bulletin('BLN1WX', 'one', 1)), 'BULLETIN:W1AW:WX');
    expect(peer(bulletin('BLN2WX', 'two', 2)), 'BULLETIN:W1AW:WX');
    expect(
      peer(bulletin('BLN1WX', 'one', 1, source: 'N0CALL')),
      'BULLETIN:N0CALL:WX',
    );
    expect(
      aprsConversationMatches(
        'BULLETIN:W1AW:WX',
        AprsBulletinAddress.allThreadKey,
      ),
      isTrue,
    );
    expect(
      aprsConversationMatches('W1AW', AprsBulletinAddress.allThreadKey),
      isFalse,
    );
  });

  test(
    'collapses repeats but preserves A to B to A, independent slots and clearing',
    () {
      final a = bulletin('BLN1', 'A', 1);
      final repeat = bulletin('BLN1', 'A', 2);
      final b = bulletin('BLN1', 'B', 3);
      final restoredA = bulletin('BLN1', 'A', 4);
      final other = bulletin('BLN2', 'A', 5);
      final clear = bulletin('BLN1', '', 6);
      final history = [a, repeat, b, restoredA, other, clear];
      expect(aprsBulletinUpdates(history.reversed), [
        a,
        b,
        restoredA,
        other,
        clear,
      ]);
      expect(isAprsBulletinRepeat(repeat, [a]), isTrue);
      expect(isAprsBulletinRepeat(restoredA, [a, b]), isFalse);
      expect(isAprsBulletinRepeat(other, [a]), isFalse);
      expect(isAprsBulletinRepeat(clear, [a, b]), isFalse);
      expect(isAprsBulletinRepeat(bulletin('BLN1', '', 7), history), isTrue);
    },
  );

  test(
    'RF echoes replace the internet copy without dropping other updates',
    () {
      final internet = bulletin('BLN1', 'A', 1);
      final rf = bulletin('BLN1', 'A', 2, internet: false);
      final repeat = bulletin('BLN1', 'A', 3);
      final update = bulletin('BLN1', 'B', 4);
      expect(aprsBulletinUpdates([update, repeat, internet, rf]), [rf, update]);
      expect(AprsIsClient.shouldGateToRf(internet, {'BLN1'}), isFalse);
    },
  );
}
