/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0

Desktop offline/streaming recognition and neural VAD share a worker isolate.
Audio stays in memory. Internal utterances belong to one radio transmission.
*/

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import '../services/sherpa_model_manager.dart';
import 'radio_speech.dart';
import 'speech_audio_preprocessor.dart';
import 'speech_to_text_engine.dart';

class SherpaSpeechToTextEngine implements SpeechToTextEngine {
  SherpaSpeechToTextEngine({
    @visibleForTesting this.idleTimeout = const Duration(minutes: 5),
  });

  final Duration idleTimeout;
  final _results = StreamController<SpeechResult>.broadcast();
  final _processing = StreamController<bool>.broadcast();
  final _diagnostics = StreamController<SpeechDiagnostics>.broadcast();
  final _backlog = SpeechAudioBacklog();
  Isolate? _isolate;
  SendPort? _workerSend;
  ReceivePort? _receivePort;
  Completer<bool>? _readyCompleter;
  Map<String, Object?>? _pendingInit;
  bool _ready = false;
  bool _modelLoaded = false;
  bool _disposed = false;
  int _segmentId = 0;
  int _lastDiagnosticMs = 0;
  int _lastDecodeMs = 0;
  Completer<void>? _exited;

  @override
  bool get isSupported => !Platform.isIOS && !Platform.isAndroid;
  @override
  bool get isReady => _ready;
  @visibleForTesting
  bool get isModelLoaded => _modelLoaded;
  @override
  Stream<SpeechResult> get results => _results.stream;
  @override
  Stream<bool> get processing => _processing.stream;
  @override
  Stream<SpeechDiagnostics> get diagnostics => _diagnostics.stream;

  @override
  Future<bool> initialize({String localeId = ''}) async {
    if (_disposed || !isSupported) return false;
    if (_ready) return true;
    final modelId = SherpaModelManager.selectedModelId();
    if (!await SherpaModelManager.isInstalled(modelId)) {
      await SherpaModelManager.refreshStatus(modelId);
      _emitDiagnostics(
        error:
            'Speech model or VAD is not installed. Download it in Settings > Voice.',
      );
      return false;
    }
    final model = SherpaModelManager.modelById(modelId);
    final dir = await SherpaModelManager.modelDirectory(model);
    final paths = SherpaModelManager.resolveInstalledModelPaths(model, dir);
    if (_disposed) return false;
    try {
      await SherpaModelManager.installBundledVocabulary(model, dir);
      _receivePort = ReceivePort();
      _readyCompleter = Completer<bool>();
      _pendingInit = {
        'cmd': 'init',
        'family': paths.family.name,
        'files': paths.files,
        'language': _languageFromLocale(localeId),
        'threads': SherpaModelManager.threadCount(),
        'idleTimeout': idleTimeout,
      };
      _receivePort!.listen(_onWorkerMessage);
      _isolate = await Isolate.spawn(
        _sherpaWorkerEntry,
        _receivePort!.sendPort,
        debugName: 'sherpa-stt-worker',
        onError: _receivePort!.sendPort,
        onExit: _receivePort!.sendPort,
      );
      _ready = await _readyCompleter!.future.timeout(
        const Duration(seconds: 30),
      );
      return _ready;
    } catch (e) {
      _emitDiagnostics(error: 'Speech initialization failed: $e');
      _isolate?.kill(priority: Isolate.immediate);
      _ready = false;
      return false;
    }
  }

  void _emitDiagnostics({String? error, bool force = false}) {
    if (_disposed) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (error == null &&
        !force &&
        _backlog.samples != 0 &&
        now - _lastDiagnosticMs < 250) {
      return;
    }
    _lastDiagnosticMs = now;
    _diagnostics.add(
      SpeechDiagnostics(
        segmentId: _segmentId,
        queuedAudioMs: _backlog.milliseconds,
        decodeMs: _lastDecodeMs,
        overloaded: _backlog.overloaded,
        error: error,
      ),
    );
  }

  void _onWorkerMessage(dynamic message) {
    if (_disposed) return;
    if (message == null && _exited != null) {
      if (!_exited!.isCompleted) _exited!.complete();
      return;
    }
    if (message is! Map) {
      _ready = false;
      _modelLoaded = false;
      if (!(_readyCompleter?.isCompleted ?? true)) {
        _readyCompleter!.complete(false);
      }
      _emitDiagnostics(error: 'Speech worker exited unexpectedly: $message');
      return;
    }
    switch (message['event']) {
      case 'port':
        _workerSend = message['port'] as SendPort;
        _workerSend!.send(_pendingInit);
        _pendingInit = null;
        break;
      case 'ready':
        if (!(_readyCompleter?.isCompleted ?? true)) {
          _readyCompleter!.complete(message['ok'] == true);
        }
        break;
      case 'model':
        _modelLoaded = message['loaded'] == true;
        break;
      case 'result':
        _results.add(
          SpeechResult(
            message['text'] as String,
            message['isFinal'] as bool,
            segmentId: message['segmentId'] as int,
          ),
        );
        break;
      case 'processing':
        _processing.add(message['active'] as bool);
        break;
      case 'ack':
        final wasOverloaded = _backlog.overloaded;
        _backlog.acknowledge(message['samples'] as int);
        _emitDiagnostics(force: wasOverloaded != _backlog.overloaded);
        break;
      case 'decode':
        _lastDecodeMs = message['decodeMs'] as int;
        _emitDiagnostics();
        break;
      case 'error':
        _diagnostics.add(
          SpeechDiagnostics(
            segmentId: message['segmentId'] as int? ?? _segmentId,
            queuedAudioMs: _backlog.milliseconds,
            overloaded: _backlog.overloaded,
            error: message['message'] as String,
          ),
        );
        if (!(_readyCompleter?.isCompleted ?? true)) {
          _readyCompleter!.complete(false);
        }
        break;
    }
  }

  @override
  Future<void> startSegment({
    required int segmentId,
    List<String> hotwords = const [],
  }) async {
    if (!_ready || _disposed) return;
    _segmentId = segmentId;
    _workerSend!.send({
      'cmd': 'start',
      'segmentId': segmentId,
      'hotwords': hotwords,
    });
  }

  @override
  Future<void> processPcm16(
    Uint8List data,
    int offset,
    int length,
    int sampleRate,
  ) async {
    if (!_ready || _disposed || length <= 0) return;
    if (sampleRate <= 0 || offset < 0 || offset + length > data.length) {
      _emitDiagnostics(error: 'Invalid speech PCM range or sample rate.');
      return;
    }
    final count = length ~/ 2;
    if (count == 0) return;
    final queuedSamples = (count * 16000 + sampleRate - 1) ~/ sampleRate;
    if (!_backlog.enqueue(queuedSamples)) {
      _emitDiagnostics(
        error:
            'Speech recognition fell more than 10 seconds behind; this transmission was interrupted.',
        force: true,
      );
      return;
    }
    _workerSend!.send({
      'cmd': 'audio',
      'segmentId': _segmentId,
      'pcm': TransferableTypedData.fromList([
        Uint8List.sublistView(data, offset, offset + count * 2),
      ]),
      'sampleRate': sampleRate,
      'queuedSamples': queuedSamples,
    });
    _emitDiagnostics();
  }

  @override
  Future<void> completeSegment() async {
    if (_ready && !_disposed) {
      _workerSend!.send({'cmd': 'complete', 'segmentId': _segmentId});
    }
  }

  @override
  Future<void> splitSegment() async {
    if (_ready && !_disposed) {
      _workerSend!.send({'cmd': 'split', 'segmentId': _segmentId});
    }
  }

  @override
  Future<void> resetSegment() async {
    if (_ready && !_disposed) {
      _workerSend!.send({'cmd': 'reset', 'segmentId': _segmentId});
    }
  }

  @override
  Future<void> dispose() async {
    _ready = false;
    if (!(_readyCompleter?.isCompleted ?? true)) {
      _readyCompleter!.complete(false);
    }
    try {
      if (_workerSend != null) {
        _exited = Completer<void>();
        _workerSend!.send(const {'cmd': 'dispose'});
        await _exited!.future.timeout(const Duration(seconds: 2));
      }
    } finally {
      _disposed = true;
      _receivePort?.close();
      _isolate?.kill(priority: Isolate.beforeNextEvent);
      await _results.close();
      await _processing.close();
      await _diagnostics.close();
    }
  }

  static String _languageFromLocale(String localeId) {
    final lang = localeId.split(RegExp('[-_]')).first.toLowerCase();
    return const {'zh', 'en', 'ja', 'ko', 'yue'}.contains(lang) ? lang : 'auto';
  }
}

void _sherpaWorkerEntry(SendPort main) {
  final commands = ReceivePort();
  main.send({'event': 'port', 'port': commands.sendPort});
  sherpa.OfflineRecognizer? offline;
  sherpa.OnlineRecognizer? online;
  sherpa.OnlineStream? stream;
  sherpa.VoiceActivityDetector? vad;
  final gate = SpeechAudioGate();
  final preprocessor = SpeechAudioPreprocessor();
  late Map<String, String> files;
  late SttModelFamily family;
  late String language;
  late int threads;
  late Duration idleTimeout;
  Timer? idleTimer;
  var wakeFailed = false;
  final audio = <Float32List>[];
  var pending = Float32List(0);
  var audioSamples = 0;
  var hasNewAudio = false;
  var segmentId = 0;
  var committed = '';
  var lastPartial = '';
  var overlap = false;
  var hotwords = '';
  const rate = 16000;
  const window = 512;

  void emitResult(bool isFinal, [String? hypothesis]) {
    final text = hypothesis ?? committed;
    if (!isFinal && text == lastPartial) return;
    lastPartial = text;
    main.send({
      'event': 'result',
      'segmentId': segmentId,
      'text': text,
      'isFinal': isFinal,
    });
  }

  Float32List flattenAudio() {
    final samples = Float32List(audioSamples);
    var offset = 0;
    for (final chunk in audio) {
      samples.setRange(offset, offset + chunk.length, chunk);
      offset += chunk.length;
    }
    return samples;
  }

  String drainStreaming() {
    final timer = Stopwatch()..start();
    var decoded = false;
    while (online!.isReady(stream!)) {
      online!.decode(stream!);
      decoded = true;
    }
    if (decoded) {
      main.send({'event': 'decode', 'decodeMs': timer.elapsedMilliseconds});
    }
    return online!.getResult(stream!).text;
  }

  void finishUtterance({bool keepOverlap = false}) {
    if (audioSamples == 0 || !hasNewAudio) return;
    final timer = Stopwatch()..start();
    main.send({'event': 'processing', 'active': true});
    final samples = flattenAudio();
    String text;
    if (online != null) {
      // Flush encoder look-ahead before asking for the final hypothesis.
      stream!.acceptWaveform(samples: Float32List(rate ~/ 3), sampleRate: rate);
      stream!.inputFinished();
      text = drainStreaming();
      stream!.free();
      stream = null;
    } else {
      final utterance = offline!.createStream();
      try {
        utterance.acceptWaveform(samples: samples, sampleRate: rate);
        offline!.decode(utterance);
        text = offline!.getResult(utterance).text;
      } finally {
        utterance.free();
      }
    }
    committed = appendSpeechText(committed, text, overlap: overlap);
    audio.clear();
    audioSamples = 0;
    hasNewAudio = false;
    overlap = keepOverlap;
    if (keepOverlap) {
      final count = online == null ? rate * 2 : rate ~/ 3;
      final start = (samples.length - count).clamp(0, samples.length);
      audio.add(Float32List.sublistView(samples, start));
      audioSamples = samples.length - start;
      if (online != null) {
        stream = online!.createStream(hotwords: hotwords);
        stream!.acceptWaveform(samples: audio.single, sampleRate: rate);
      }
      // Bound the native VAD's active-segment storage as well as ASR audio.
      vad!.reset();
      gate.reset();
    }
    emitResult(false);
    main.send({'event': 'decode', 'decodeMs': timer.elapsedMilliseconds});
    main.send({'event': 'processing', 'active': false});
  }

  void acceptSpeech(Float32List frame) {
    hasNewAudio = true;
    audio.add(frame);
    audioSamples += frame.length;
    if (online != null) {
      stream ??= online!.createStream(hotwords: hotwords);
      stream!.acceptWaveform(samples: frame, sampleRate: rate);
      emitResult(
        false,
        appendSpeechText(committed, drainStreaming(), overlap: overlap),
      );
    }
    // Includes retained overlap and caps the work per recognition chunk.
    if (audioSamples >= rate * 26) {
      finishUtterance(keepOverlap: true);
    }
  }

  void acceptWindow(Float32List frame) {
    vad!.acceptWaveform(frame);
    final update = gate.process(frame, vad!.isDetected());
    for (final samples in update.audio) {
      acceptSpeech(samples);
    }
    if (update.ended) finishUtterance();
    while (!vad!.isEmpty()) {
      vad!.pop();
    }
  }

  void reset() {
    preprocessor.reset();
    stream?.free();
    stream = null;
    audio.clear();
    audioSamples = 0;
    hasNewAudio = false;
    pending = Float32List(0);
    gate.reset();
    vad?.reset();
    committed = '';
    lastPartial = '';
    overlap = false;
  }

  void releaseModels() {
    reset();
    vad?.free();
    vad = null;
    online?.free();
    online = null;
    offline?.free();
    offline = null;
    main.send({'event': 'model', 'loaded': false});
  }

  void armIdleTimer() {
    idleTimer?.cancel();
    if (vad != null) idleTimer = Timer(idleTimeout, releaseModels);
  }

  void loadModels() {
    try {
      // The settings dialog can remove a model while the worker is idle.
      for (final path in files.values) {
        if (!File(path).existsSync()) {
          throw StateError('Speech model file missing: $path');
        }
      }
      final tokens = files['tokens.txt']!;
      final minSilenceDuration = switch (family) {
        SttModelFamily.moonshine => 0.4,
        SttModelFamily.streamingZipformer => 0.5,
        SttModelFamily.senseVoice => 0.55,
        SttModelFamily.parakeet => 0.7,
      };
      vad = sherpa.VoiceActivityDetector(
        config: sherpa.VadModelConfig(
          sileroVad: sherpa.SileroVadModelConfig(
            model: files['silero_vad.onnx']!,
            threshold: 0.35,
            minSpeechDuration: 0.064,
            minSilenceDuration: minSilenceDuration,
            maxSpeechDuration: 27,
          ),
          debug: false,
        ),
        bufferSizeInSeconds: 30,
      );
      if (family == SttModelFamily.streamingZipformer) {
        online = sherpa.OnlineRecognizer(
          sherpa.OnlineRecognizerConfig(
            model: sherpa.OnlineModelConfig(
              transducer: sherpa.OnlineTransducerModelConfig(
                encoder: files['encoder.int8.onnx']!,
                decoder: files['decoder.onnx']!,
                joiner: files['joiner.int8.onnx']!,
              ),
              tokens: tokens,
              modelingUnit: 'bpe',
              bpeVocab: files['bpe.vocab']!,
              numThreads: threads,
              debug: false,
            ),
            decodingMethod: 'modified_beam_search',
            maxActivePaths: 4,
            hotwordsScore: 0.5,
            enableEndpoint: false,
          ),
        );
      } else {
        final model = switch (family) {
          SttModelFamily.moonshine => sherpa.OfflineModelConfig(
            moonshine: sherpa.OfflineMoonshineModelConfig(
              preprocessor: files['preprocess.onnx']!,
              encoder: files['encode.int8.onnx']!,
              uncachedDecoder: files['uncached_decode.int8.onnx']!,
              cachedDecoder: files['cached_decode.int8.onnx']!,
            ),
            tokens: tokens,
            numThreads: threads,
            debug: false,
          ),
          SttModelFamily.senseVoice => sherpa.OfflineModelConfig(
            senseVoice: sherpa.OfflineSenseVoiceModelConfig(
              model: files['model.int8.onnx']!,
              language: language,
              useInverseTextNormalization: true,
            ),
            tokens: tokens,
            numThreads: threads,
            debug: false,
          ),
          SttModelFamily.parakeet => sherpa.OfflineModelConfig(
            transducer: sherpa.OfflineTransducerModelConfig(
              encoder: files['encoder.int8.onnx']!,
              decoder: files['decoder.int8.onnx']!,
              joiner: files['joiner.int8.onnx']!,
            ),
            tokens: tokens,
            modelType: 'nemo_transducer',
            numThreads: threads,
            debug: false,
          ),
          SttModelFamily.streamingZipformer => throw StateError(
            'Streaming Zipformer requires an online recognizer',
          ),
        };
        offline = sherpa.OfflineRecognizer(
          sherpa.OfflineRecognizerConfig(model: model),
        );
      }
      main.send({'event': 'model', 'loaded': true});
    } catch (_) {
      releaseModels();
      rethrow;
    }
  }

  commands.listen((dynamic message) {
    if (message is! Map) return;
    final cmd = message['cmd'];
    try {
      if (cmd == 'init') {
        sherpa.initBindings();
        files = (message['files'] as Map).cast<String, String>();
        family = SttModelFamily.values.byName(message['family'] as String);
        language = message['language'] as String;
        threads = message['threads'] as int;
        idleTimeout = message['idleTimeout'] as Duration;
        loadModels();
        armIdleTimer();
        main.send({'event': 'ready', 'ok': true});
      } else if (cmd == 'start') {
        reset();
        armIdleTimer();
        wakeFailed = false;
        segmentId = message['segmentId'] as int;
        hotwords = family != SttModelFamily.streamingZipformer
            ? ''
            : (message['hotwords'] as List)
                  .cast<String>()
                  .map((phrase) => phrase.toUpperCase())
                  .join('/');
      } else if (cmd == 'dispose') {
        idleTimer?.cancel();
        releaseModels();
        commands.close();
        Isolate.exit();
      } else if (message['segmentId'] == segmentId) {
        switch (cmd) {
          case 'audio':
            idleTimer?.cancel();
            if (wakeFailed) break;
            if (vad == null) {
              wakeFailed = true;
              loadModels();
              wakeFailed = false;
            }
            final pcm = (message['pcm'] as TransferableTypedData)
                .materialize()
                .asUint8List();
            final samples = preprocessor.process(
              pcm,
              0,
              pcm.length,
              message['sampleRate'] as int,
            );
            final joined = Float32List(pending.length + samples.length)
              ..setAll(0, pending)
              ..setAll(pending.length, samples);
            var offset = 0;
            while (offset + window <= joined.length) {
              acceptWindow(
                Float32List.sublistView(joined, offset, offset + window),
              );
              offset += window;
            }
            pending = Float32List.fromList(joined.sublist(offset));
            break;
          case 'complete':
            if (pending.isNotEmpty) {
              acceptWindow(Float32List(window)..setAll(0, pending));
            }
            vad?.flush();
            finishUtterance();
            emitResult(true);
            reset();
            armIdleTimer();
            break;
          case 'split':
            finishUtterance(keepOverlap: true);
            break;
          case 'reset':
            reset();
            armIdleTimer();
            main.send({'event': 'processing', 'active': false});
            break;
        }
      }
    } catch (e) {
      main.send({
        'event': 'error',
        'segmentId': segmentId,
        'message': 'Speech $cmd failed: $e',
      });
      if (cmd == 'init') main.send({'event': 'ready', 'ok': false});
      main.send({'event': 'processing', 'active': false});
    } finally {
      if (cmd == 'audio') {
        main.send({'event': 'ack', 'samples': message['queuedSamples']});
      }
    }
  });
}
