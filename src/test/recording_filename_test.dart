// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/handlers/comms_handler.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory directory;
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
      '${directory.path}${Platform.pathSeparator}recordings'
      '${Platform.pathSeparator}$filename',
    );
    final bytes = await file.readAsBytes();
    expect(bytes.length, 32044);
    expect(String.fromCharCodes(bytes.take(4)), 'RIFF');
  }

  setUp(() async {
    DataBroker.reset();
    recordings.clear();
    directory = await Directory.current.createTemp('recording_filename_test_');
    await Directory(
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
}
