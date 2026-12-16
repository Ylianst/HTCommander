import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/models/torrent_file.dart';
import 'package:htcommander/radio/ax25_address.dart';
import 'package:htcommander/radio/ax25_packet.dart';
import 'package:htcommander/torrent/torrent_handler.dart';
import 'package:htcommander/utils/compression.dart';

void main() {
  group('bounded Torrent decompression', () {
    test('rejects deflate output over the configured limit while decoding', () {
      final raw = Uint8List(2 * 1024 * 1024);
      final compressed = Compression.tagAndPack(
        TorrentCompression.deflate,
        Compression.compressDeflate(raw),
      );

      expect(
        () => Compression.decompressTagged(compressed, maxOutputBytes: 1024),
        throwsFormatException,
      );
    });

    test('keeps valid deflate payloads within the configured limit', () {
      final raw = Uint8List.fromList([1, 2, 3, 4]);
      final compressed = Compression.tagAndPack(
        TorrentCompression.deflate,
        Compression.compressDeflate(raw),
      );

      expect(
        Compression.decompressTagged(compressed, maxOutputBytes: raw.length),
        raw,
      );
    });

    test('rejects Brotli output over the configured limit while decoding', () {
      final compressed = Compression.tagAndPack(
        TorrentCompression.brotli,
        Compression.compressBrotli(Uint8List(2 * 1024 * 1024)),
      );

      expect(
        () => Compression.decompressTagged(compressed, maxOutputBytes: 1024),
        throwsFormatException,
      );
    });

    test('getFileData rejects oversized compressed file payloads', () {
      final expanded = Uint8List(12 * 1024 * 1024);
      expanded[0] = 0;
      final tagged = Compression.tagAndPack(
        TorrentCompression.deflate,
        Compression.compressDeflate(expanded),
      );
      final file = TorrentFile()
        ..blocks = [tagged]
        ..completed = true;

      expect(file.getFileData(), isNull);
    });
  });

  group('untrusted AX.25 Torrent frames', () {
    late TorrentHandler handler;
    final source = AX25Address.parse('N1ABC')!;

    AX25Packet frame(int pid, List<int> data) =>
        AX25Packet(addresses: [source], data: Uint8List.fromList(data))
          ..pid = pid;

    setUp(() {
      handler = TorrentHandler();
    });

    test('drops a station advertisement with an excessive block count', () {
      handler.processFrame(
        frame(162, [1, 1, 4, ...List<int>.filled(12, 0), 0xFF, 0xFF]),
      );

      expect(handler.stations, isEmpty);
    });

    test('caps the number of remote station advertisements tracked', () {
      final fileId = List<int>.filled(12, 0);
      for (var i = 0; i < 257; i++) {
        final callsign = utf8.encode('S${i.toString().padLeft(3, '0')}');
        handler.processFrame(
          frame(162, [2, 0, callsign.length, ...callsign, 4, ...fileId, 1, 0]),
        );
      }

      expect(handler.stations, hasLength(256));
    });

    test('caps remote files accumulated across station manifests', () {
      void receiveStationManifest(int stationNumber) {
        final callsign = 'S${stationNumber.toString().padLeft(4, '0')}';
        final callsignBytes = utf8.encode(callsign);
        final manifest = <int>[
          1, 1, // Version
          2, callsignBytes.length, ...callsignBytes, // Callsign
          3, 0, // Station id
        ];
        for (var i = 0; i < 256; i++) {
          final name = utf8.encode('F${i.toString().padLeft(3, '0')}');
          manifest.addAll([
            4, name.length, ...name, // Filename
            6, ...List<int>.generate(12, (j) => (stationNumber + i + j) & 0xFF),
            1, 0, // ID + one block
          ]);
        }
        final advertised = TorrentFile.fromTaggedPayload(
          tagged: Uint8List.fromList([0, ...manifest]),
          callsign: callsign,
          stationId: 0,
          rawSize: manifest.length,
          compression: TorrentCompression.none,
          stationFile: true,
        );
        final station = TorrentFile()
          ..id = advertised.id
          ..callsign = callsign
          ..stationId = 0
          ..stationFile = true
          ..mode = TorrentMode.request
          ..blocks = List<Uint8List?>.filled(advertised.blocks!.length, null);
        handler.stations.add(station);

        for (var i = 0; i < advertised.blocks!.length; i++) {
          final payload = Uint8List.fromList([
            ...station.shortId,
            i >> 8,
            i & 0xFF,
            ...advertised.blocks![i]!,
          ]);
          payload[5] |= 0x02;
          if (i == advertised.blocks!.length - 1) payload[5] |= 0x01;
          handler.processFrame(
            AX25Packet(addresses: [AX25Address.parse(callsign)!], data: payload)
              ..pid = 163,
          );
        }
      }

      for (var i = 0; i < 5; i++) {
        receiveStationManifest(i);
      }

      expect(handler.files, hasLength(1024));
    });

    test('ignores truncated control records without throwing', () {
      expect(
        () => handler.processFrame(frame(162, [2, 0, 8, 65])),
        returnsNormally,
      );
      expect(handler.stations, isEmpty);
    });

    test('does not grow a download from a peer supplied block number', () {
      final download = TorrentFile()
        ..id = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12])
        ..callsign = 'N1ABC'
        ..blocks = null
        ..completed = false;
      handler.files.add(download);

      handler.processFrame(frame(163, [1, 2, 3, 4, 5, 6, 0xFF, 0xFF, 0]));

      expect(download.blocks, isNull);
    });

    test('drops data blocks larger than the protocol block size', () {
      final download = TorrentFile()
        ..id = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12])
        ..callsign = 'N1ABC'
        ..blocks = null
        ..completed = false;
      handler.files.add(download);

      handler.processFrame(
        frame(163, [1, 2, 3, 4, 5, 6, 0, 0, ...List<int>.filled(171, 0)]),
      );

      expect(download.blocks, isNull);
    });
  });
}
