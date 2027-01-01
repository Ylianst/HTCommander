import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/handlers/radio_speech.dart';
import 'package:htcommander/handlers/sherpa_speech_to_text_engine.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/sherpa_model_manager.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final model = Platform.environment['STT_MODEL_FIXTURE'];
  final parakeet = Platform.environment['STT_PARAKEET_FIXTURE'];
  final moonshine = Platform.environment['STT_MOONSHINE_FIXTURES'];
  final vad = Platform.environment['STT_VAD_FIXTURE'];
  final nativeDirectory = Platform.environment['STT_NATIVE_LIBRARY_DIRECTORY'];

  test('Parakeet is not ready without its external encoder weights', () async {
    final root = await Directory.systemTemp.createTemp('ht-parakeet-check-');
    addTearDown(() => root.delete(recursive: true));
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => root.path);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    const id = 'parakeet-tdt-0.6b-v3';
    final dir = await SherpaModelManager.modelDirectory(
      SherpaModelManager.modelById(id),
    );
    await dir.create(recursive: true);
    final encoder = await File(
      '${dir.path}/encoder.int8.onnx',
    ).open(mode: FileMode.write);
    await encoder.truncate(2 * 1024 * 1024);
    await encoder.close();
    for (final name in [
      'decoder.int8.onnx',
      'joiner.int8.onnx',
      'tokens.txt',
    ]) {
      await File('${dir.path}/$name').writeAsBytes([1]);
    }
    final vadFile = await File(
      '${dir.parent.path}/silero_vad.onnx',
    ).open(mode: FileMode.write);
    await vadFile.truncate(1024 * 1024);
    await vadFile.close();

    expect(await SherpaModelManager.isInstalled(id), isFalse);
    final weights = await File('${dir.path}/encoder.int8.weights').create();
    expect(await SherpaModelManager.isInstalled(id), isFalse);
    await weights.writeAsBytes([1]);
    expect(await SherpaModelManager.isInstalled(id), isTrue);
  });

  test('startup cleanup deletes only retired Whisper cache files', () async {
    final root = await Directory.systemTemp.createTemp('ht-stt-cleanup-');
    addTearDown(() => root.delete(recursive: true));
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => root.path);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    Future<File> fixture(String path) async {
      final file = File('${root.path}/$path');
      await file.create(recursive: true);
      return file;
    }

    final retired = [
      await fixture('models/whisper-tiny.en/encoder.int8.onnx'),
      await fixture('models/whisper-base.en/decoder.int8.onnx'),
      await fixture('models/whisper-base.en/tokens.txt'),
      await fixture('models/whisper-tiny.en/whisper-tiny.en.tar.bz2.part'),
    ];
    final keep = [
      await fixture('models/whisper-base.en/notes.txt'),
      await fixture('models/moonshine-tiny-en-int8/tokens.txt'),
      await fixture('models/silero_vad.onnx'),
      await fixture('recordings/radio.wav'),
    ];

    await SherpaModelManager.cleanRetiredModels();
    await SherpaModelManager.cleanRetiredModels();
    for (final file in retired) {
      expect(await file.exists(), isFalse, reason: file.path);
    }
    for (final file in keep) {
      expect(await file.exists(), isTrue, reason: file.path);
    }
    expect(await retired.first.parent.exists(), isFalse);
  });

  test(
    'native VAD suppresses silence and Zipformer emits segment-tagged speech',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'htcommander-stt-test-',
      );
      final target = Directory(
        '${root.path}/models/streaming-zipformer-en-20M',
      );
      await target.create(recursive: true);
      final files = {
        'encoder.int8.onnx': 'encoder-epoch-99-avg-1.int8.onnx',
        'decoder.onnx': 'decoder-epoch-99-avg-1.onnx',
        'joiner.int8.onnx': 'joiner-epoch-99-avg-1.int8.onnx',
        'tokens.txt': 'tokens.txt',
      };
      for (final entry in files.entries) {
        await File('$model/${entry.value}').copy('${target.path}/${entry.key}');
      }
      await File(vad!).copy('${root.path}/models/silero_vad.onnx');
      const channel = MethodChannel('plugins.flutter.io/path_provider');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (_) async => root.path);
      DataBroker.reset();
      DataBroker.dispatch(
        deviceId: 0,
        name: 'VoiceModel',
        data: 'streaming-zipformer-en',
      );
      final engine = SherpaSpeechToTextEngine(
        idleTimeout: const Duration(milliseconds: 100),
      );
      final errors = <String>[];
      final subscription = engine.diagnostics.listen((d) {
        if (d.error != null) errors.add(d.error!);
      });
      try {
        if (Platform.isWindows) {
          // Windows searches System32 before PATH. Preload the matching runtime
          // without modifying Flutter's installation or any shared DLLs.
          DynamicLibrary.open('$nativeDirectory\\onnxruntime.dll');
        }
        expect(
          await engine.initialize(localeId: 'en'),
          isTrue,
          reason: errors.join('\n'),
        );
        await engine.startSegment(
          segmentId: 100,
          hotwords: RadioSpeechVocabulary.hotwords('K6ABC'),
        );
        final silence = engine.results.firstWhere(
          (r) => r.isFinal && r.segmentId == 100,
        );
        await engine.processPcm16(
          Uint8List(32000 * 2 * 2),
          0,
          32000 * 2 * 2,
          32000,
        );
        await engine.completeSegment();
        expect(
          (await silence.timeout(const Duration(seconds: 30))).text,
          isEmpty,
        );
        final idleWait = Stopwatch()..start();
        while (engine.isModelLoaded &&
            idleWait.elapsed < const Duration(seconds: 5)) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        expect(engine.isModelLoaded, isFalse);
        expect(engine.isReady, isTrue);

        sherpa.initBindings();
        final wave = sherpa.readWave('$model/test_wavs/0.wav');
        expect(wave.sampleRate, 16000);
        final sampleCount = wave.samples.length ~/ 512 * 512;
        final pcm = ByteData(sampleCount * 4);
        for (var i = 0; i < sampleCount; i++) {
          final sample = (wave.samples[i] * 32768).round().clamp(-32768, 32767);
          pcm.setInt16(i * 4, sample, Endian.little);
          pcm.setInt16(i * 4 + 2, sample, Endian.little);
        }
        await engine.startSegment(
          segmentId: 101,
          hotwords: RadioSpeechVocabulary.hotwords('K6ABC'),
        );
        final speech = engine.results.firstWhere(
          (r) => r.isFinal && r.segmentId == 101,
        );
        await engine.processPcm16(
          pcm.buffer.asUint8List(),
          0,
          pcm.lengthInBytes,
          32000,
        );
        await engine.completeSegment();
        final recognized = (await speech.timeout(
          const Duration(seconds: 30),
        )).text.trim();
        expect(recognized, isNotEmpty);
        await engine.startSegment(
          segmentId: 102,
          hotwords: RadioSpeechVocabulary.hotwords('K6ABC'),
        );
        final longSpeech = engine.results.firstWhere(
          (r) => r.isFinal && r.segmentId == 102,
        );
        for (var i = 0; i < 6; i++) {
          final drained = engine.diagnostics.firstWhere(
            (d) => d.queuedAudioMs == 0,
          );
          await engine.processPcm16(
            pcm.buffer.asUint8List(),
            0,
            pcm.lengthInBytes,
            32000,
          );
          await drained.timeout(const Duration(seconds: 30));
        }
        await engine.completeSegment();
        final longResult = await longSpeech.timeout(
          const Duration(seconds: 30),
        );
        expect(longResult.text.length, greaterThan(recognized.length * 3));
        await engine.startSegment(
          segmentId: 103,
          hotwords: RadioSpeechVocabulary.hotwords('K6ABC'),
        );
        final splitSpeech = engine.results.firstWhere(
          (r) => r.isFinal && r.segmentId == 103,
        );
        final drained = engine.diagnostics.firstWhere(
          (d) => d.queuedAudioMs == 0,
        );
        await engine.processPcm16(
          pcm.buffer.asUint8List(),
          0,
          pcm.lengthInBytes,
          32000,
        );
        await drained.timeout(const Duration(seconds: 30));
        await engine.splitSegment();
        await engine.completeSegment();
        expect(
          (await splitSpeech.timeout(const Duration(seconds: 30))).text.trim(),
          recognized,
        );
        expect(errors, isEmpty);
      } finally {
        await engine.dispose();
        await subscription.cancel();
        messenger.setMockMethodCallHandler(channel, null);
        DataBroker.reset();
        await root.delete(recursive: true);
      }
    },
    skip:
        model == null ||
            vad == null ||
            (Platform.isWindows && nativeDirectory == null)
        ? 'Set STT_MODEL_FIXTURE and STT_VAD_FIXTURE to local public model fixtures.'
        : false,
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'Parakeet transcribes French and Spanish with the same recognizer',
    () async {
      final errors = <String>[];
      final engine = await _startOfflineFixture(
        modelId: 'parakeet-tdt-0.6b-v3',
        fixture: parakeet!,
        vad: vad!,
        nativeDirectory: nativeDirectory,
        errors: errors,
      );

      final samples = {
        'fr': 'ce que votre pays peut faire',
        'es': 'puede hacer tu pa\u00eds',
      };
      var id = 0;
      for (final entry in samples.entries) {
        final text = await _transcribeFixture(
          engine,
          '$parakeet/test_wavs/${entry.key}.wav',
          segmentId: ++id,
        );
        expect(text.toLowerCase(), contains(entry.value), reason: entry.key);
      }
      expect(errors, isEmpty);
    },
    skip:
        parakeet == null ||
            vad == null ||
            (Platform.isWindows && nativeDirectory == null)
        ? 'Set STT_PARAKEET_FIXTURE and STT_VAD_FIXTURE to local model fixtures.'
        : false,
    timeout: const Timeout(Duration(minutes: 2)),
  );

  for (final size in ['tiny', 'base']) {
    test(
      'Moonshine $size transcribes with the saved Whisper $size selection',
      () async {
        final fixture = '$moonshine/sherpa-onnx-moonshine-$size-en-int8';
        final errors = <String>[];
        final engine = await _startOfflineFixture(
          modelId: 'moonshine-$size-en',
          selectedId: 'whisper-$size.en',
          fixture: fixture,
          vad: vad!,
          nativeDirectory: nativeDirectory,
          errors: errors,
        );
        final text = await _transcribeFixture(
          engine,
          '$fixture/test_wavs/0.wav',
          segmentId: 1,
        );
        expect(text.toLowerCase(), contains('yellow lamps'));
        expect(errors, isEmpty);
      },
      skip:
          moonshine == null ||
              vad == null ||
              (Platform.isWindows && nativeDirectory == null)
          ? 'Set STT_MOONSHINE_FIXTURES and STT_VAD_FIXTURE to local model fixtures.'
          : false,
      timeout: const Timeout(Duration(minutes: 2)),
    );
  }
}

Future<SherpaSpeechToTextEngine> _startOfflineFixture({
  required String modelId,
  String? selectedId,
  required String fixture,
  required String vad,
  required String? nativeDirectory,
  required List<String> errors,
}) async {
  final root = await Directory.systemTemp.createTemp('ht-stt-offline-test-');
  addTearDown(() => root.delete(recursive: true));
  final model = SherpaModelManager.modelById(modelId);
  final target = await Directory(
    '${root.path}/models/${model.dirName}',
  ).create(recursive: true);
  for (final entry in model.files.entries) {
    await File('$fixture/${entry.value}').copy('${target.path}/${entry.key}');
  }
  await File(vad).copy('${root.path}/models/silero_vad.onnx');
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (_) async => root.path);
  DataBroker.reset();
  addTearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    DataBroker.reset();
  });
  DataBroker.dispatch(
    deviceId: 0,
    name: 'VoiceModel',
    data: selectedId ?? modelId,
  );
  expect(SherpaModelManager.selectedModelId(), modelId);
  final engine = SherpaSpeechToTextEngine();
  addTearDown(engine.dispose);
  final subscription = engine.diagnostics.listen((d) {
    if (d.error != null) errors.add(d.error!);
  });
  addTearDown(subscription.cancel);
  if (Platform.isWindows) {
    DynamicLibrary.open('$nativeDirectory\\onnxruntime.dll');
  }
  expect(
    await engine.initialize(localeId: 'auto'),
    isTrue,
    reason: errors.join('\n'),
  );
  sherpa.initBindings();
  return engine;
}

Future<String> _transcribeFixture(
  SherpaSpeechToTextEngine engine,
  String wavePath, {
  required int segmentId,
}) async {
  final wave = sherpa.readWave(wavePath);
  expect(wave.samples, isNotEmpty);
  final pcm = ByteData(wave.samples.length * 2);
  for (var i = 0; i < wave.samples.length; i++) {
    final sample = (wave.samples[i] * 32768).round().clamp(-32768, 32767);
    pcm.setInt16(i * 2, sample, Endian.little);
  }
  await engine.startSegment(segmentId: segmentId);
  final result = engine.results.firstWhere(
    (r) => r.isFinal && r.segmentId == segmentId,
  );
  await engine.processPcm16(
    pcm.buffer.asUint8List(),
    0,
    pcm.lengthInBytes,
    wave.sampleRate,
  );
  await engine.completeSegment();
  return (await result.timeout(const Duration(seconds: 30))).text;
}
