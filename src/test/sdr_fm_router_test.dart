// Copyright 2027 Ylian Saint-Hilaire - Apache 2.0
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/radio/software_modem.dart';
import 'package:htcommander/sdr/sdr_fm_channel.dart';
import 'package:htcommander/sdr/sdr_fm_router.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';

const _pcmChannel = MethodChannel('com.htcommander/pcm_player');
const _feedChannel = MethodChannel('com.htcommander/pcm_player_feed');
const _voice = SdrFmChannel(
  id: 1,
  frequency: 146520000,
  name: 'Simplex',
  wide: false,
  usage: SdrFmUsage.voice,
  squelch: 0,
  enabled: true,
);

void _voiceBlock({bool monitor = true}) {
  DataBroker.dispatch(
    deviceId: 1,
    name: sdrFmAudio,
    data: {
      'channel': _voice.toJson(),
      'open': true,
      'monitor': monitor,
      'detached': false,
      'data': Uint8List(1280),
    },
    store: false,
  );
}

void _signal(String name) =>
    DataBroker.dispatch(deviceId: 1, name: name, data: false, store: false);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<String> calls;
  late bool rejectFeed;
  late bool rejectSetup;

  setUp(() {
    calls = [];
    rejectFeed = false;
    rejectSetup = false;
    messenger.setMockMethodCallHandler(_feedChannel, (_) async => null);
    messenger.setMockMethodCallHandler(_pcmChannel, (call) async {
      calls.add(call.method);
      if ((call.method == 'feed' && rejectFeed) ||
          (call.method == 'setup' && rejectSetup)) {
        throw PlatformException(code: '${call.method}_failed');
      }
      return true;
    });
    final modem = SoftwareModem();
    final router = SdrFmRouter(modem);
    addTearDown(() async {
      router.dispose();
      modem.dispose();
      await pumpEventQueue();
      messenger.setMockMethodCallHandler(_feedChannel, null);
      messenger.setMockMethodCallHandler(_pcmChannel, null);
    });
  });

  test(
    'voice monitor bounds speaker backlog and resumes after drain',
    () async {
      for (var i = 0; i < 50; i++) {
        _voiceBlock();
        await pumpEventQueue();
      }
      expect(calls.where((call) => call == 'feed'), hasLength(30));
      ServicesBinding.instance.channelBuffers.push(
        _feedChannel.name,
        const StandardMethodCodec().encodeSuccessEnvelope(0),
        (_) {},
      );
      await pumpEventQueue();
      _voiceBlock();
      await pumpEventQueue();
      expect(calls.where((call) => call == 'feed'), hasLength(31));
      expect(calls.where((call) => call == 'setup'), hasLength(1));
      expect(calls, isNot(contains('release')));
    },
  );

  test('IQ gaps and rejected feeds do not reopen the speaker', () async {
    final broker = DataBrokerClient();
    addTearDown(broker.dispose);
    final runs = <String>[];
    for (final name in ['AudioDataStart', 'AudioDataEnd']) {
      broker.subscribe(
        deviceId: DataBroker.allDevices,
        name: name,
        callback: (_, event, _) => runs.add(event),
      );
    }

    _voiceBlock(monitor: false);
    await pumpEventQueue();
    expect(calls, isEmpty);

    _voiceBlock();
    await pumpEventQueue();
    for (var i = 0; i < 3; i++) {
      _signal(sdrFmGap);
      rejectFeed = true;
      _voiceBlock();
      await pumpEventQueue();
      rejectFeed = false;
      _voiceBlock();
      await pumpEventQueue();
    }
    expect(calls.where((call) => call == 'setup'), hasLength(1));
    expect(calls.where((call) => call == 'feed'), hasLength(7));
    expect(calls, isNot(contains('release')));
    expect(runs, [
      'AudioDataStart',
      for (var i = 0; i < 3; i++) ...['AudioDataEnd', 'AudioDataStart'],
    ]);

    _signal(sdrFmMonitor);
    await pumpEventQueue();
    expect(calls.last, 'release');
  });

  test('a failed setup is not retried on each incoming block', () async {
    rejectSetup = true;
    for (var i = 0; i < 3; i++) {
      _voiceBlock();
      await pumpEventQueue();
    }
    expect(calls, ['setup']);

    _signal(sdrFmMonitor);
    rejectSetup = false;
    _voiceBlock();
    await pumpEventQueue();
    expect(calls, ['setup', 'setup', 'start', 'feed']);
  });
}
