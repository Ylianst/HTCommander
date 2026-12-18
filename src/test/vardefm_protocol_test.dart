// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/hamlib/vardefm/vardefm_protocol.dart';

void main() {
  group('VardeFM link protocol', () {
    test('header packing matches the upstream wire fixture', () {
      const header = VardeFmHeader(
        kind: 2,
        session: 0xa7,
        level: 5,
        codewords: 17,
        requestedLevel: 3,
        burstId: 6,
        ackBurst: 1,
        ackOffset: 0xabcdef,
        bitmap: 0x123456,
        flags: vardefmFlagPoll,
      );
      final packed = header.pack();
      expect(packed, [
        0x54,
        0xf6,
        0x2f,
        0x1a,
        0xbc,
        0xde,
        0xf1,
        0x23,
        0x45,
        0x61,
        0x32,
        0x2a,
      ]);
      expect(VardeFmHeader.unpack(packed)?.kind, VardeFmKind.data.index);
      expect(VardeFmHeader.unpack(packed)?.ackOffset, 0xabcdef);
      packed[4] ^= 0x10;
      expect(VardeFmHeader.unpack(packed), isNull);
      expect(VardeFmHeader.unpack(Uint8List(11)), isNull);
    });

    test(
      'unknown kinds survive parsing, while reserved fields are rejected',
      () {
        final header = const VardeFmHeader(
          kind: 2,
          session: 0x5c,
          level: 3,
          codewords: 7,
          burstId: 2,
          flags: vardefmFlagPoll,
        ).copyWith(kind: 5);
        final decoded = VardeFmHeader.unpack(header.pack());
        expect(decoded?.kind, 5);
        expect(decoded?.knownKind, isNull);
        expect(decoded?.level, 3);
        expect(VardeFmHeader.unpack(header.copyWith(level: 7).pack()), isNull);
        expect(
          VardeFmHeader.unpack(header.copyWith(requestedLevel: 7).pack()),
          isNull,
        );
        expect(
          VardeFmHeader.unpack(header.copyWith(codewords: 25).pack()),
          isNull,
        );
      },
    );

    test('route hop field preserves direct and routed flags', () {
      const direct = VardeFmHeader(flags: vardefmFlagPoll);
      expect(direct.routed, isFalse);
      expect(direct.hop, 0);
      expect(direct.withHop(0).flags, 5);
      for (var hop = 0; hop <= vardefmMaxDigipeaters; hop++) {
        final routed = VardeFmHeader(
          flags: vardefmFlagPoll | vardefmFlagUp,
        ).withHop(hop);
        final decoded = VardeFmHeader.unpack(routed.pack())!;
        expect(decoded.routed, isTrue);
        expect(decoded.hop, hop);
        expect(decoded.up, isTrue);
        expect(decoded.flags & vardefmFlagPoll, vardefmFlagPoll);
      }
    });

    test('connect-call payload supports direct and routed forms', () {
      final direct = VardeFmCalls(source: ' la1aaa ', destination: 'la2bbb-1');
      final packedDirect = packVardeFmCalls(direct);
      expect(packedDirect.length, vardeFmPayloadBytes(0));
      expect(packedDirect.sublist(0, 4), 'VFM1'.codeUnits);
      final decodedDirect = unpackVardeFmCalls(packedDirect)!;
      expect(decodedDirect.source, 'LA1AAA');
      expect(decodedDirect.destination, 'LA2BBB-1');
      expect(decodedDirect.digipeaters, isEmpty);

      const routed = VardeFmCalls(
        source: 'LA1AAA',
        destination: 'LA2BBB-1',
        digipeaters: ['LA3DDD', 'LA4EEE-2'],
      );
      final packedRouted = packVardeFmCalls(routed);
      expect(packedRouted.sublist(0, 4), 'VFM2'.codeUnits);
      expect(unpackVardeFmCalls(packedRouted)?.digipeaters, [
        'LA3DDD',
        'LA4EEE-2',
      ]);
      expect(
        () => packVardeFmCalls(
          const VardeFmCalls(
            source: 'LA1AAA',
            destination: 'LA2BBB',
            digipeaters: ['LA3DDD', 'LA4EEE', 'LA5FFF'],
          ),
        ),
        throwsArgumentError,
      );
      expect(unpackVardeFmCalls(Uint8List(146)), isNull);
    });

    test('segment, void word, and wrapped offsets match link layout', () {
      final data = Uint8List.fromList(List.generate(142, (i) => i));
      final segment = packVardeFmSegment(3, 0xabcdef, data);
      expect(segment.length, 146);
      expect(segment.sublist(0, 4), [0xab, 0xcd, 0xef, 142]);
      final decoded = unpackVardeFmSegment(3, segment)!;
      expect(decoded.offset, 0xabcdef);
      expect(decoded.data, data);
      expect(unpackVardeFmSegment(3, Uint8List(146)..[3] = 0xff), isNull);
      expect(isVardeFmVoidCodeword(vardeFmVoidCodeword(0)), isTrue);
      expect(expandVardeFmOffset(3, (1 << 24) - 2), (1 << 24) + 3);
      expect(expandVardeFmOffset(0xfffffe, (1 << 24) + 1), 0xfffffe);
    });

    test('VARA command lines normalize calls and reject malformed input', () {
      expect(parseVardeFmCommand('mycall la1abc LA2XYZ-7')?.calls, [
        'LA1ABC',
        'LA2XYZ-7',
      ]);
      expect(
        parseVardeFmCommand('CONNECT LA1ABC LA2XYZ-7 via LA3DDD')?.digipeaters,
        ['LA3DDD'],
      );
      expect(parseVardeFmCommand('LISTEN off')?.listen, isFalse);
      for (final command in [
        'CONNECT LA1ABC',
        'CONNECT LA1ABC LA2XYZ VIA',
        'CONNECT LA1ABC LA2XYZ LA3DDD',
        'MYCALL LA1ABC-0',
        'LISTEN MAYBE',
        'UNKNOWN',
      ]) {
        expect(parseVardeFmCommand(command), isNull, reason: command);
      }
      expect(validVardeFmCall('ßßA'), isFalse);
    });
  });
}
