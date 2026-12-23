import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/radio/bss_packet.dart';
import 'package:htcommander/radio/packet_decoder.dart';
import 'package:htcommander/radio/tnc_data_fragment.dart';

void main() {
  group('BSSLocation', () {
    test('decodes the sample location with signed coordinates', () {
      final location = BSSLocation.decode(
        Uint8List.fromList([
          0x14,
          0x4c,
          0xad,
          0xcf,
          0x09,
          0x88,
          0x09,
          0x17,
          0x00,
          0x03,
          0x00,
          0x2f,
        ]),
      );

      expect(location, isNotNull);
      expect(location!.latitude, closeTo(44.3449666667, 0.0000001));
      expect(location.longitude, closeTo(-106.9608, 0.0000001));
      expect(location.altitude, 2327);
      expect(location.speed, 3);
      expect(location.heading, 47);
    });

    test('rejects location fields with an unexpected size', () {
      expect(BSSLocation.decode(Uint8List(11)), isNull);
      expect(BSSLocation.decode(Uint8List(13)), isNull);
      expect(BSSLocation.decode(null), isNull);
    });
  });

  test('packet details include decoded BSS coordinates', () {
    final packet = BSSPacket.create(callsign: 'callsign1')
      ..location = Uint8List.fromList([
        0x14,
        0x4c,
        0xad,
        0xcf,
        0x09,
        0x88,
        0x09,
        0x17,
        0x00,
        0x03,
        0x00,
        0x2f,
      ]);
    final fragment = TncDataFragment(
      finalFragment: true,
      fragmentId: 0,
      data: packet.encode(),
      channelId: 0,
      regionId: 0,
      incoming: true,
    );

    final bss = PacketDecoder.decode(
      fragment,
    ).singleWhere((section) => section.title == 'BSS');
    final decodedLines = bss.lines.map((line) => '${line.key}: ${line.value}');
    expect(decodedLines, contains('Latitude: 44.344967'));
    expect(decodedLines, contains('Longitude: -106.960800'));
  });
}
