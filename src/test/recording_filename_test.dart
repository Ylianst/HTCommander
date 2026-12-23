// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/handlers/comms_handler.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/services/db/app_database_io.dart';
import 'package:htcommander/services/recording_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory directory;
  late Directory recordingsDir;
  late CommsHandler handler;
  late DataBrokerClient client;
  final recordings = <Map>[];

  void dispatch(int device, String name, Object? data) => DataBroker.dispatch(
    deviceId: device,
    name: name,
    data: data,
    store: false,
  );

  void start(int device, String channel, int frequencyHz, int second) =>
      dispatch(device, 'AudioDataStart', {
        'channelName': channel,
        'frequencyHz': frequencyHz,
        'startTime': DateTime(
          2026,
          12,
          7,
          12,
          0,
          second,
        ).millisecondsSinceEpoch,
      });

  void pcm(int device, {String channel = '', int frequencyHz = 0}) =>
      dispatch(device, 'AudioDataAvailable', {
        'data': Uint8List(32000),
        'channelName': channel,
        'frequencyHz': frequencyHz,
      });

  Future<void> end(int device) async {
    dispatch(device, 'AudioDataEnd', null);
    await handler.flush();
  }

  Future<void> expectSaved(Map recording, String suffix) async {
    final filename = recording['filename'] as String;
    expect(filename, endsWith(suffix));
    final file = File(
      '${recordingsDir.path}${Platform.pathSeparator}$filename',
    );
    final bytes = await file.readAsBytes();
    expect(bytes.length, 32044);
    expect(String.fromCharCodes(bytes.take(4)), 'RIFF');
  }

  Future<File> fixture(String filename, int bytes) async {
    final file = File(
      '${recordingsDir.path}${Platform.pathSeparator}$filename',
    );
    final handle = await file.open(mode: FileMode.write);
    try {
      await handle.truncate(bytes);
    } finally {
      await handle.close();
    }
    return file;
  }

  void setRecordingLimit(int mib) => DataBroker.dispatch(
    deviceId: 0,
    name: RecordingStorage.limitSetting,
    data: mib,
  );

  setUp(() async {
    DataBroker.reset();
    recordings.clear();
    directory = await Directory.current.createTemp('recording_filename_test_');
    recordingsDir = await Directory(
      '${directory.path}${Platform.pathSeparator}recordings',
    ).create();
    messenger.setMockMethodCallHandler(pathChannel, (call) async {
      if (call.method == 'getApplicationSupportDirectory') {
        return directory.path;
      }
      throw MissingPluginException();
    });
    client = DataBrokerClient();
    client.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'TextReady',
      callback: (_, _, data) {
        if (data is Map && data['encoding'] == 'Recording') {
          recordings.add(data);
        }
      },
    );
    handler = CommsHandler()..init();
    await pumpEventQueue();
    dispatch(1, 'RecordingEnable', null);
  });

  tearDown(() async {
    await handler.flush();
    handler.dispose();
    await pumpEventQueue();
    client.dispose();
    messenger.setMockMethodCallHandler(pathChannel, null);
    await directory.delete(recursive: true);
    DataBroker.reset();
  });

  test(
    'scanned clips keep their own safe channel name and exact frequency',
    () async {
      start(2, 'Local / Repeater', 145512500, 0);
      pcm(2, channel: 'Local / Repeater', frequencyHz: 145512500);
      // The scanner can move on before asynchronous file finalization finishes.
      dispatch(2, 'AudioDataEnd', null);
      start(2, 'Simplex', 433500000, 1);
      pcm(2, channel: 'Simplex', frequencyHz: 433500000);
      await end(2);

      expect(recordings, hasLength(2));
      await expectSaved(recordings[0], '_Local___Repeater_145.512500MHz.wav');
      await expectSaved(recordings[1], '_Simplex_433.500000MHz.wav');
      expect(recordings.map((entry) => entry['channel']), [
        'Local / Repeater',
        'Simplex',
      ]);
    },
  );

  test('unnamed channels do not inherit the previous radio channel', () async {
    start(2, 'Previous', 145000000, 0);
    pcm(2);
    await end(2);
    start(3, '', 446006250, 1);
    pcm(3, frequencyHz: 446006250);
    await end(3);

    await expectSaved(recordings.last, '_446.006250MHz.wav');
    expect(recordings.last['channel'], '');
    expect(recordings.last['filename'], isNot(contains('Previous')));
  });

  test('late audio metadata renames the clip and updates history', () async {
    start(2, '', 0, 0);
    pcm(2, channel: 'Late Channel', frequencyHz: 146520000);
    await end(2);

    await expectSaved(recordings.single, '_Late_Channel_146.520000MHz.wav');
    final history = DataBroker.getValueDynamic(1, 'DecodedTextHistory') as List;
    expect((history.single as Map)['filename'], recordings.single['filename']);
    expect(
      await Directory(
        '${directory.path}${Platform.pathSeparator}recordings',
      ).list().length,
      1,
    );
  });

  test('missing metadata uses Unknown rather than a stale channel', () async {
    start(2, 'Previous', 0, 0);
    pcm(2);
    await end(2);
    start(2, '', 0, 1);
    pcm(2);
    await end(2);

    await expectSaved(recordings.first, '_Previous.wav');
    await expectSaved(recordings.last, '_Unknown.wav');
  });

  test(
    'saving a disk cap prunes oldest WAVs and keeps active clips safe',
    () async {
      const cap = RecordingStorage.bytesPerMiB;
      final newer = await fixture(
        'Recording_2026-12-07_11-00-01_Newer.wav',
        cap - 32044,
      );
      final oldest = await fixture(
        'Recording_2026-12-07_11-00-00_Oldest.wav',
        64000,
      );
      final otherWav = await fixture('export.wav', cap);
      final partial = await fixture(
        'Recording_2026-12-07_10-00-00_Active.wav.0.part',
        cap,
      );
      expect(await RecordingStorage.usageBytes(), cap - 32044 + 64000);

      start(2, 'First', 0, 0);
      pcm(2);
      final pruned = Completer<void>();
      client.subscribe(
        deviceId: 1,
        name: RecordingStorage.prunedEvent,
        callback: (_, _, _) {
          if (!pruned.isCompleted) pruned.complete();
        },
      );
      setRecordingLimit(1);
      await pruned.future.timeout(const Duration(seconds: 5));
      expect(await oldest.exists(), isFalse);
      expect(await newer.exists(), isTrue);
      expect(await otherWav.exists(), isTrue);
      expect(await partial.exists(), isTrue);

      await end(2);
      await expectSaved(recordings.single, '_First.wav');
      expect(await RecordingStorage.usageBytes(), cap);

      start(2, 'Second', 0, 1);
      pcm(2);
      await end(2);
      expect(await newer.exists(), isFalse);
      expect(await RecordingStorage.usageBytes(), 2 * 32044);
    },
  );

  test(
    'startup applies the saved cap and removes only pruned recording history',
    () async {
      const cap = RecordingStorage.bytesPerMiB;
      const oldName = 'Recording_2026-12-07_11-00-00_Oldest.wav';
      const newName = 'Recording_2026-12-07_11-00-01_Newer.wav';
      final oldest = await fixture(oldName, cap);
      final newer = await fixture(newName, cap);
      await handler.flush();
      expect(
        await RecordingStorage.usageBytes(),
        2 * cap,
      ); // Unlimited by default.
      handler.dispose();
      await pumpEventQueue();
      final db = await AppDatabase.openInMemory();
      addTearDown(AppDatabase.close);
      await db.comms.importAll([
        DecodedTextEntry(
          encoding: VoiceTextEncodingType.recording,
          filename: oldName,
        ),
        DecodedTextEntry(
          encoding: VoiceTextEncodingType.recording,
          filename: newName,
        ),
        DecodedTextEntry(text: 'Keep this transcription'),
      ]);

      setRecordingLimit(1);
      handler = CommsHandler()..init();
      await handler.flush();

      expect(await oldest.exists(), isFalse);
      expect(await newer.exists(), isTrue);
      final stored = await db.comms.recent(10);
      expect(stored.map((entry) => entry.filename).whereType<String>(), [
        newName,
      ]);
      expect(
        stored.map((entry) => entry.text),
        contains('Keep this transcription'),
      );
      final history =
          DataBroker.getValueDynamic(1, 'DecodedTextHistory') as List;
      expect(
        history.whereType<Map>().map((entry) => entry['filename']),
        isNot(contains(oldName)),
      );
    },
  );
}
