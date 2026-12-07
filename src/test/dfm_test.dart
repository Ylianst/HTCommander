/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/radiosonde/dfm_decoder.dart';
import 'package:htcommander/radiosonde/dfm_demodulator.dart';
import 'package:htcommander/radiosonde/radiosonde_fix.dart';
import 'package:htcommander/radiosonde/radiosonde_monitor.dart';
import 'package:htcommander/radiosonde/native_telemetry.dart';
import 'package:htcommander/radiosonde/rs41_demodulator.dart';
import 'package:htcommander/radiosonde/m10_demodulator.dart';
import 'package:htcommander/radiosonde/imet_demodulator.dart';
import 'package:htcommander/radiosonde/lms6_demodulator.dart';

/// Reads a mono 16-bit PCM WAV, returning its samples and sample rate.
(Int16List, int) _readWav(String path) {
  final bytes = File(path).readAsBytesSync();
  final bd = ByteData.sublistView(bytes);
  int sampleRate = 48000;
  int pos = 12; // skip "RIFF"<size>"WAVE"
  int dataOffset = -1, dataLen = 0;
  while (pos + 8 <= bytes.length) {
    final id = String.fromCharCodes(bytes.sublist(pos, pos + 4));
    final size = bd.getUint32(pos + 4, Endian.little);
    if (id == 'fmt ') {
      sampleRate = bd.getUint32(pos + 12, Endian.little);
    } else if (id == 'data') {
      dataOffset = pos + 8;
      dataLen = size;
      break;
    }
    pos += 8 + size + (size & 1);
  }
  final count = dataLen ~/ 2;
  final out = Int16List(count);
  for (int i = 0; i < count; i++) {
    out[i] = bd.getInt16(dataOffset + i * 2, Endian.little);
  }
  return (out, sampleRate);
}

const String _fixture = 'test/radiosonde_samples/DFM09.wav';
const String _fixture32k = 'test/radiosonde_samples/DFM09_32k.wav';

List<int> _dfmData(int id, int value, {int tail = 0}) {
  final payload = ((value & 0xFFFFFFFF) << 20) | (tail << 4) | id;
  return List<int>.generate(52, (i) => (payload >> (51 - i)) & 1);
}

List<int> _dfmFrame(List<int> first, List<int> second) {
  List<int> encodeBlock(List<int> data) {
    final count = data.length ~/ 4;
    final encoded = List<int>.filled(count * 8, 0);
    for (int i = 0; i < count; i++) {
      final a = data[4 * i];
      final b = data[4 * i + 1];
      final c = data[4 * i + 2];
      final d = data[4 * i + 3];
      final codeword = [a, b, c, d, b ^ c ^ d, a ^ c ^ d, a ^ b ^ d, a ^ b ^ c];
      for (int j = 0; j < 8; j++) {
        encoded[count * j + i] = codeword[j];
      }
    }
    return encoded;
  }

  return [
    ...List<int>.generate(16, (i) => (DfmDecoder.header >> (15 - i)) & 1),
    ...encodeBlock(List<int>.filled(28, 0)),
    ...encodeBlock(first),
    ...encodeBlock(second),
  ];
}

void main() {
  for (final mode in [2, 3, 4]) {
    for (final (latitude, longitude) in [
      (40.6437208, -111.8797070),
      (-40.6437208, 111.8797070),
      (-40.6437208, -111.8797070),
    ]) {
      test('DFM mode $mode decodes coordinates $latitude, $longitude', () {
        final decoder = DfmDecoder();
        final lat = (latitude * 1e7).round();
        final lon = (longitude * 1e7).round();
        final packets = [
          _dfmData(0, (mode << 8) | 1),
          _dfmData(1, mode == 2 ? 0 : lat),
          _dfmData(2, mode == 2 ? lat : lon),
          _dfmData(3, mode == 2 ? lon : 1567000),
          _dfmData(4, mode == 2 ? 1567000 : 0),
          _dfmData(8, (2026 << 20) | (12 << 16) | (2 << 11), tail: 8 << 8),
        ];
        expect(decoder.decodeFrame(_dfmFrame(packets[0], packets[1])), isNull);
        expect(decoder.decodeFrame(_dfmFrame(packets[2], packets[3])), isNull);
        final fix = decoder.decodeFrame(_dfmFrame(packets[4], packets[5]));
        expect(fix, isNotNull);
        expect(fix!.latitude, closeTo(latitude, 1e-7));
        expect(fix.longitude, closeTo(longitude, 1e-7));
        expect(fix.altitude, 15670);
      });
    }
  }

  test('shared upload matches all formats across recording reuse', () {
    final recording = createNativeTelemetryRecording();
    if (recording == null) return;
    final (pcm, rate) = _readWav(_fixture32k);
    try {
      expect(() => recording.sarsat(1400), throwsStateError);
      for (final count in [rate * 2, rate * 4 + 1, rate * 2, rate * 2]) {
        final input = Int16List.fromList(pcm.sublist(123, 123 + count));
        final dfm = DfmDemodulator(rate);
        final expected = dfm.demodulate(input);
        expect(expected, isNotEmpty);
        recording.upload(input, rate);
        expect(dfm.demodulate(input, recording: recording), expected);
        expect(
          Rs41Demodulator(rate).demodulate(input, recording: recording),
          Rs41Demodulator(rate).demodulate(input),
        );
        for (final demod in [
          M10Demodulator(rate),
          M10Demodulator(
            rate,
            chipRate: 9600,
            frameBytes: 70,
            sync0: 0x45,
            sync1: 0x20,
          ),
        ]) {
          expect(
            demod.demodulate(input, recording: recording),
            demod.demodulate(input),
          );
        }
        expect(
          ImetDemodulator(rate).demodulate(input, recording: recording),
          ImetDemodulator(rate).demodulate(input),
        );
        expect(
          Lms6Demodulator(rate).demodulate(input, recording: recording),
          Lms6Demodulator(rate).demodulate(input),
        );
        input.fillRange(0, input.length, 0);
        expect(
          dfm.demodulate(input, recording: recording),
          expected,
          reason: 'uploaded recording owns its input',
        );
        recording.upload(input, rate);
        expect(
          dfm.demodulate(input, recording: recording),
          isEmpty,
          reason: 'same-size upload invalidates cached prefix sums',
        );
        expect(
          expected,
          isNotEmpty,
          reason: 'results survive subsequent calls',
        );
      }
      recording.upload(Int16List(0), rate);
      expect(recording.sarsat(1400), isEmpty);
      expect(() => recording.upload(Int16List(1), 0), throwsRangeError);
    } finally {
      recording.dispose();
      recording.dispose();
    }
    expect(() => recording.upload(pcm, rate), throwsStateError);
    expect(() => recording.sarsat(1400), throwsStateError);
  });

  test('native DFM matches every Dart frame in both real recordings', () {
    for (final fixture in [_fixture, _fixture32k]) {
      final (pcm, rate) = _readWav(fixture);
      final reference = DfmDemodulator(rate, useNative: false).demodulate(pcm);
      expect(reference, isNotEmpty);
      expect(DfmDemodulator(rate).demodulate(pcm), reference);
    }
  });

  test(
    'vectorized peak search matches Dart at cropped edges and all tails',
    () {
      final (pcm, rate) = _readWav(_fixture32k);
      for (final start in [0, 123, rate + 37]) {
        for (int tail = 0; tail < 4; tail++) {
          final window = Int16List.sublistView(
            pcm,
            start,
            start + rate * 2 + tail,
          );
          final reference = DfmDemodulator(
            rate,
            useNative: false,
          ).demodulate(window);
          expect(reference, isNotEmpty);
          expect(
            DfmDemodulator(rate).demodulate(window),
            reference,
            reason: 'start $start, tail $tail',
          );
        }
      }
    },
  );

  test('decodes the Graw DFM-09 recording (demod + frame parse)', () {
    final (pcm, fs) = _readWav(_fixture);
    expect(fs, 48000);

    final frames = DfmDemodulator(fs).demodulate(pcm);
    expect(
      frames.length,
      greaterThan(50),
      reason: 'expected many header-valid frames',
    );

    final decoder = DfmDecoder();
    final fixes = <DfmFrame>[];
    for (final bits in frames) {
      final r = decoder.decodeFrame(bits);
      if (r != null) fixes.add(r);
    }
    expect(fixes, isNotEmpty, reason: 'expected at least one GPS fix');

    // The recording is a DFM-09 launched near Vienna, Austria.
    final f = fixes.last;
    expect(f.latitude, closeTo(48.213, 0.05));
    expect(f.longitude, closeTo(16.264, 0.05));
    expect(f.altitude, greaterThan(100));
    expect(f.satellites, greaterThan(0));
    expect(f.dateTimeUtc.year, 2017);

    // The sonde serial and type resolve from the config packets.
    final identified = fixes.where(
      (x) => x.dfmType == 'DFM09' && x.sondeId.contains('523135'),
    );
    expect(
      identified,
      isNotEmpty,
      reason: 'expected the DFM-09 serial 523135 to resolve',
    );
  });

  test('streaming monitor decodes chunked PCM and emits a fix', () async {
    final (pcm, fs) = _readWav(_fixture);
    final monitor = RadiosondeMonitor(sampleRate: fs);
    final got = <RadiosondeFix>[];
    final sub = monitor.onDecoded.listen(got.add);

    // Feed the recording in small byte chunks like the live audio pipeline.
    final bytes = pcm.buffer.asUint8List(pcm.offsetInBytes, pcm.lengthInBytes);
    const chunk = 4096;
    for (int off = 0; off < bytes.length; off += chunk) {
      final len = (off + chunk <= bytes.length) ? chunk : bytes.length - off;
      monitor.processPcm16(bytes, off, len);
    }
    monitor.flush();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(got, isNotEmpty, reason: 'monitor should emit at least one fix');
    expect(
      got.any((x) => x.latitude.abs() > 1 && x.longitude.abs() > 1),
      isTrue,
    );

    await sub.cancel();
    monitor.dispose();
  });

  test('decodes at the live 32 kHz radio pipeline rate', () {
    final (pcm32, fs) = _readWav(_fixture32k);
    expect(fs, 32000);
    final frames = DfmDemodulator(fs).demodulate(pcm32);
    final decoder = DfmDecoder();
    final fixes = <DfmFrame>[];
    for (final bits in frames) {
      final r = decoder.decodeFrame(bits);
      if (r != null) fixes.add(r);
    }
    expect(
      fixes,
      isNotEmpty,
      reason: 'must decode at the 32 kHz live pipeline rate',
    );
    expect(
      fixes.any((x) => x.dfmType == 'DFM09' && x.sondeId.contains('523135')),
      isTrue,
    );
  });

  test('rejects noise (no false fixes)', () {
    final rnd = List<int>.generate(
      48000 * 3,
      (i) => ((i * 1103515245 + 12345) % 65536) - 32768,
    );
    final noise = Int16List.fromList(rnd);
    final frames = DfmDemodulator(48000).demodulate(noise);
    final decoder = DfmDecoder();
    for (final bits in frames) {
      final r = decoder.decodeFrame(bits);
      expect(r, isNull, reason: 'noise must not produce a GPS fix');
    }
  });
}
