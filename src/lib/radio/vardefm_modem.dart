// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import '../hamlib/vardefm/native_modulator.dart';
import '../hamlib/vardefm/native_receiver_types.dart';
import '../hamlib/vardefm/vardefm_link.dart';
import '../hamlib/vardefm/vardefm_protocol.dart';
import '../hamlib/vardefm/vardefm_station.dart';
import '../hamlib/xara/resample.dart';

class VardeFmModemConfig {
  const VardeFmModemConfig({
    required this.callsign,
    this.aliases = const [],
    this.wide = false,
    this.sampleRate = 32000,
    this.maxLevel = 6,
    this.txKeyUpMs = 100,
    this.txLatencyMs = 200,
  });

  final String callsign;
  final List<String> aliases;
  final bool wide;
  final int sampleRate;
  final int maxLevel;
  final int txKeyUpMs;
  final int txLatencyMs;

  Map<String, Object?> toMap() => {
    'callsign': callsign,
    'aliases': aliases,
    'wide': wide,
    'sampleRate': sampleRate,
    'maxLevel': maxLevel,
    'txKeyUpMs': txKeyUpMs,
    'txLatencyMs': txLatencyMs,
  };

  static VardeFmModemConfig fromMap(Map<Object?, Object?> map) =>
      VardeFmModemConfig(
        callsign: map['callsign'] as String,
        aliases: (map['aliases'] as List).cast<String>(),
        wide: map['wide'] as bool,
        sampleRate: map['sampleRate'] as int,
        maxLevel: map['maxLevel'] as int,
        txKeyUpMs: map['txKeyUpMs'] as int,
        txLatencyMs: map['txLatencyMs'] as int,
      );
}

/// Isolate-backed VardeFM connected modem. Audio is little-endian mono PCM16.
class VardeFmModem {
  VardeFmModem({
    required this.config,
    required this.onTransmit,
    required this.onEvent,
  }) {
    unawaited(_start());
  }

  final VardeFmModemConfig config;
  final void Function(Uint8List pcm) onTransmit;
  final void Function(Map<String, Object?> event) onEvent;
  final List<Map<String, Object?>> _backlog = [];
  SendPort? _port;
  ReceivePort? _receive;
  ReceivePort? _errors;
  Isolate? _isolate;
  bool _disposed = false;

  Future<void> _start() async {
    try {
      final receive = ReceivePort();
      final errors = ReceivePort();
      _receive = receive;
      _errors = errors;
      receive.listen(_onMessage);
      errors.listen((Object? message) {
        if (message is List && message.isNotEmpty) {
          onEvent({
            'evt': 'error',
            'error': message.first.toString(),
            if (message.length > 1) 'stack': message[1].toString(),
          });
        }
      });
      final isolate = await Isolate.spawn(
        _vardeFmIsolateEntry,
        [receive.sendPort, config.toMap()],
        debugName: 'vardefm-modem',
        onError: errors.sendPort,
      );
      if (_disposed) {
        isolate.kill(priority: Isolate.immediate);
      } else {
        _isolate = isolate;
      }
    } on Object catch (error, stack) {
      onEvent({'evt': 'error', 'error': error.toString(), 'stack': '$stack'});
    }
  }

  void _onMessage(Object? message) {
    if (_disposed) return;
    if (message is SendPort) {
      _port = message;
      for (final event in _backlog) {
        message.send(event);
      }
      _backlog.clear();
      return;
    }
    if (message is! Map) return;
    if (message['evt'] == 'tx') {
      final pcm = message['pcm'];
      if (pcm is TransferableTypedData) {
        onTransmit(pcm.materialize().asUint8List());
      }
      return;
    }
    onEvent(message.cast<String, Object?>());
  }

  void _send(Map<String, Object?> message) {
    if (_disposed) return;
    final port = _port;
    if (port == null) {
      _backlog.add(message);
    } else {
      port.send(message);
    }
  }

  void pushRx(Uint8List pcm, int offset, int length) {
    RangeError.checkValidRange(offset, offset + length, pcm.length);
    if (length.isOdd) {
      throw ArgumentError.value(length, 'length', 'PCM16 length must be even');
    }
    _send({
      'cmd': 'rx',
      'pcm': TransferableTypedData.fromList([
        Uint8List.sublistView(pcm, offset, offset + length),
      ]),
    });
  }

  void connect(String remote) => _send({'cmd': 'connect', 'remote': remote});

  void send(Uint8List data) => _send({'cmd': 'send', 'data': data});

  void disconnect() => _send({'cmd': 'disconnect'});

  void abort() => _send({'cmd': 'abort'});

  void setListen(bool listen) => _send({'cmd': 'listen', 'on': listen});

  void setAnalysis(bool enabled) => _send({'cmd': 'analysis', 'on': enabled});

  void setRadioReceiving(bool receiving) =>
      _send({'cmd': 'carrier', 'on': receiving});

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _port?.send({'cmd': 'shutdown'});
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _port = null;
    _backlog.clear();
    _receive?.close();
    _receive = null;
    _errors?.close();
    _errors = null;
  }
}

Future<void> _vardeFmIsolateEntry(List<Object?> args) async {
  final host = args[0] as SendPort;
  final config = VardeFmModemConfig.fromMap(args[1] as Map<Object?, Object?>);
  final commands = ReceivePort();
  VardeFmStation station;
  try {
    station = VardeFmStation(
      bandwidth: config.wide ? VardeFmBandwidth.wide : VardeFmBandwidth.narrow,
      callsign: config.callsign,
      aliases: config.aliases,
      maxLevel: config.maxLevel,
      txDelaySeconds: math.max(0, config.txKeyUpMs) / 1000,
      txLatencySeconds: math.max(0, config.txLatencyMs) / 1000,
    );
  } on Object catch (error, stack) {
    host.send({'evt': 'error', 'error': error.toString(), 'stack': '$stack'});
    Isolate.exit();
  }

  final inputResampler = Resampler(config.sampleRate.toDouble(), 48000);
  var radioReceiving = false;
  var analysisEnabled = false;
  final clock = Stopwatch()..start();
  double now() => clock.elapsedMicroseconds / 1000000.0;

  void publishAnalysis(VardeFmRxResult burst) {
    final header = VardeFmHeader.unpack(burst.header);
    final iq = burst.constellation;
    // Analysis is diagnostic only; never let it stop the receive loop.
    if (header == null || iq == null) return;
    final headerOnly = burst.codewordOk.isEmpty;
    final level = headerOnly ? 0 : header.level;
    final axisSize = const [1, 2, 2, 4, 4, 8, 8][level];
    final modulation = switch (axisSize) {
      2 => 'QPSK',
      4 => '16-QAM',
      8 => '64-QAM',
      _ => 'BPSK',
    };
    final axis = axisSize == 1
        ? const [-1.0, 1.0]
        : [
            for (var i = 0; i < axisSize; i++)
              (2 * i - axisSize + 1) /
                  math.sqrt(2 * (axisSize * axisSize - 1) / 3),
          ];
    final qAxis = axisSize == 1 ? const [0.0] : axis;
    final passed = burst.codewordOk.where((ok) => ok != 0).length;
    host.send({
      'evt': 'analysis',
      'protocol': 'VardeFM',
      'mode': header.level,
      'modeDesc': '${config.wide ? 'Wide' : 'Narrow'} $modulation'
          '${headerOnly ? ' header' : ''}',
      'snr': burst.snrDb,
      'crcOk': passed == burst.codewordOk.length,
      'codewords': burst.codewordOk.length,
      'codewordsOk': passed,
      'payloadLen': burst.payload.length,
      'rxI': [for (var i = 0; i < iq.length; i += 2) iq[i]],
      'rxQ': [for (var i = 1; i < iq.length; i += 2) iq[i]],
      'refI': [for (final i in axis) for (final _ in qAxis) i],
      'refQ': [for (final _ in axis) ...qAxis],
    });
  }

  void flushEvents() {
    for (final event in station.takeEvents()) {
      host.send({
        'evt': switch (event.kind) {
          VardeFmLinkEventKind.pending => 'pending',
          VardeFmLinkEventKind.cancelPending => 'cancelPending',
          VardeFmLinkEventKind.connected => 'connected',
          VardeFmLinkEventKind.disconnected => 'disconnected',
          VardeFmLinkEventKind.buffer => 'buffer',
          VardeFmLinkEventKind.data => 'data',
        },
        if (event.source != null) 'source': event.source,
        if (event.destination != null) 'destination': event.destination,
        if (event.bytes != null) 'bytes': event.bytes,
        if (event.data != null) 'data': event.data,
      });
    }
  }

  void tick() {
    final time = now();
    final burst = station.poll(time, busy: radioReceiving);
    if (burst != null) {
      final resampler = Resampler(48000, config.sampleRate.toDouble());
      final samples = [
        ...resampler.process(burst.samples),
        ...resampler.flush(),
      ];
      final pcm = Int16List(samples.length);
      for (var i = 0; i < samples.length; i++) {
        pcm[i] = (samples[i] * 32767).round().clamp(-32768, 32767).toInt();
      }
      final bytes = Uint8List.view(pcm.buffer);
      host.send({
        'evt': 'tx',
        'pcm': TransferableTypedData.fromList([bytes]),
      });
    }
    flushEvents();
  }

  final timer = Timer.periodic(const Duration(milliseconds: 10), (_) => tick());
  host.send(commands.sendPort);
  await for (final message in commands) {
    if (message is! Map) continue;
    switch (message['cmd']) {
      case 'rx':
        final bytes = (message['pcm'] as TransferableTypedData)
            .materialize()
            .asUint8List();
        final input = Int16List.view(
          bytes.buffer,
          bytes.offsetInBytes,
          bytes.lengthInBytes ~/ Int16List.bytesPerElement,
        );
        final converted = inputResampler.process([
          for (final sample in input) sample / 32768.0,
        ]);
        station.pushRx(
          Float32List.fromList(converted),
          now: now(),
          onAnalysis: analysisEnabled ? publishAnalysis : null,
        );
      case 'connect':
        if (!station.connect(
          now(),
          config.callsign,
          message['remote'] as String,
        )) {
          host.send({'evt': 'unableToConnect'});
        }
      case 'send':
        station.sendData(message['data'] as Uint8List);
      case 'disconnect':
        station.disconnect(now());
      case 'abort':
        station.abort();
      case 'listen':
        station.setListen(message['on'] as bool);
      case 'analysis':
        analysisEnabled = message['on'] as bool;
      case 'carrier':
        radioReceiving = message['on'] as bool;
      case 'shutdown':
        timer.cancel();
        station.dispose();
        commands.close();
    }
    flushEvents();
  }
  Isolate.exit();
}
