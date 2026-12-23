// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:async';
import 'dart:collection';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import '../hamlib/data2g/data2g_native.dart' as d2g;
import '../hamlib/xara/resample.dart';

export '../hamlib/data2g/data2g_native.dart' show Data2gBurst;

/// Whether this platform has the native Data2G FM core.
bool get nativeData2gFmSupported => d2g.supported;

class Data2gFmModemConfig {
  const Data2gFmModemConfig({
    required this.callsign,
    this.aliases = const [],
    this.wide = false,
    this.flatTxPath = false,
    this.sampleRate = 32000,
    this.txKeyUpMs = defaultTxKeyUpMs,
    this.txLatencyMs = defaultTxLatencyMs,
    this.turnMs = defaultTurnMs,
  });

  static const int defaultTxKeyUpMs = 250;
  static const int defaultTxLatencyMs = 300;
  static const int defaultTurnMs = 1500;

  final String callsign;
  final List<String> aliases;

  /// Bandwidth cap: `WIDE` (f108, up to 5.6 kHz, needs a flat 9600 port at
  /// both ends) instead of `NARROW` (f55, inside a voice path).
  final bool wide;

  /// TX shaping for a flat 9600 port instead of a radio's mic input.
  final bool flatTxPath;
  final int sampleRate;

  /// Silence keyed ahead of each burst (PTT and the far squelch).
  final int txKeyUpMs;

  /// Our audio clock to RF: resampling, SBC and Bluetooth buffering.
  final int txLatencyMs;

  /// The turnaround we ask the peer for.
  final int turnMs;

  Map<String, Object?> toMap() => {
    'callsign': callsign,
    'aliases': aliases,
    'wide': wide,
    'flatTxPath': flatTxPath,
    'sampleRate': sampleRate,
    'txKeyUpMs': txKeyUpMs,
    'txLatencyMs': txLatencyMs,
    'turnMs': turnMs,
  };

  static Data2gFmModemConfig fromMap(Map<Object?, Object?> map) =>
      Data2gFmModemConfig(
        callsign: map['callsign'] as String,
        aliases: (map['aliases'] as List).cast<String>(),
        wide: map['wide'] as bool,
        flatTxPath: map['flatTxPath'] as bool,
        sampleRate: map['sampleRate'] as int,
        txKeyUpMs: map['txKeyUpMs'] as int,
        txLatencyMs: map['txLatencyMs'] as int,
        turnMs: map['turnMs'] as int,
      );
}

/// Isolate-backed Data2G FM connected modem (the native core in
/// native/third_party/data2g behind native/data2g_fm_ffi.cpp). Audio is
/// little-endian mono PCM16 at [Data2gFmModemConfig.sampleRate].
///
/// Events mirror VardeFM's: `pending`, `cancelPending`, `connected`
/// (`source`, `destination`, `bandwidth`), `disconnected` (`reason`),
/// `buffer` (`bytes`), `data`, `unableToConnect`, `error`, `analysis`, plus
/// `ping` (`line`: Data2G's PING / PINGACK / PINGVERDICT report).
class Data2gFmModem {
  Data2gFmModem({
    required this.config,
    required this.onTransmit,
    required this.onEvent,
  }) {
    unawaited(_start());
  }

  final Data2gFmModemConfig config;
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
        _data2gFmIsolateEntry,
        [receive.sendPort, config.toMap()],
        debugName: 'data2g-fm-modem',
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

  /// Sounds the path to [remote]: both ends report level, band and SINAD.
  void ping(String remote) => _send({'cmd': 'ping', 'remote': remote});

  void setListen(bool listen) => _send({'cmd': 'listen', 'on': listen});

  void setAnalysis(bool enabled) => _send({'cmd': 'analysis', 'on': enabled});

  /// Changes the key-up pre-roll and transmit latency without dropping a link.
  void setTiming({required int txKeyUpMs, required int txLatencyMs}) => _send({
    'cmd': 'timing',
    'txKeyUpMs': txKeyUpMs,
    'txLatencyMs': txLatencyMs,
  });

  /// Whether the radio is streaming received audio (its squelch is open).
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

/// Maps one Data2G host line (a VARA-style command-port line) to a modem
/// event, or null for lines the app has no use for (OK, PTT, BUSY, REF, ...).
Map<String, Object?>? data2gFmEventForLine(String line) {
  final w = line.trim().split(RegExp(r'\s+'));
  switch (w.first) {
    case 'PENDING':
      return {'evt': 'pending'};
    case 'CANCELPENDING':
      return {'evt': 'cancelPending'};
    case 'CONNECTED' when w.length >= 3:
      return {
        'evt': 'connected',
        'source': w[1],
        'destination': w[2],
        if (w.length > 3) 'bandwidth': w[3],
      };
    case 'DISCONNECTED':
      return {
        'evt': 'disconnected',
        if (w.length > 1) 'reason': w.sublist(1).join(' '),
      };
    case 'BUFFER' when w.length >= 2:
      final bytes = int.tryParse(w[1]);
      return bytes == null ? null : {'evt': 'buffer', 'bytes': bytes};
    case 'PING' || 'PINGACK' || 'PINGVERDICT':
      return {'evt': 'ping', 'line': line.trim()};
  }
  return null;
}

Future<void> _data2gFmIsolateEntry(List<Object?> args) async {
  final host = args[0] as SendPort;
  final config = Data2gFmModemConfig.fromMap(args[1] as Map<Object?, Object?>);
  final commands = ReceivePort();
  final int rate = d2g.sampleRate;
  d2g.NativeData2gFm station;
  d2g.Data2gTiming timing(int keyUpMs, int latencyMs) => d2g.Data2gTiming(
    pttDelaySeconds: math.max(0, keyUpMs) / 1000,
    txLatencySeconds: math.max(0, latencyMs) / 1000,
    turnSeconds: math.max(100, config.turnMs) / 1000,
  );
  try {
    d2g.setTxPath(config.flatTxPath ? 'flat' : 'mic');
    station = d2g.NativeData2gFm(
      callsign: config.callsign,
      timing: timing(config.txKeyUpMs, config.txLatencyMs),
    );
    for (final line in [
      'DATA2G ON',
      'MYCALL ${[config.callsign, ...config.aliases].join(' ')}',
      config.wide ? 'BW2300' : 'BW1200',
    ]) {
      station.command(line);
    }
  } on Object catch (error, stack) {
    host.send({'evt': 'error', 'error': error.toString(), 'stack': '$stack'});
    Isolate.exit();
  }

  final inputResampler = Resampler(config.sampleRate.toDouble(), rate.toDouble());
  final rxQueue = ListQueue<Float32List>();
  var radioReceiving = false;
  var analysisEnabled = false;
  // Whether the current/next CONNECTED answers a CONNECT we sent.
  var dialing = false;

  // Data2G's engine keeps time by the samples it is fed, but the radio only
  // streams audio while its squelch is open. We feed what the radio sends as
  // soon as it arrives and, between receive runs, fill with silence so the
  // engine's clock trails the wall clock by [lagSamples]: enough to absorb
  // Bluetooth jitter without ever padding the middle of a burst.
  final clock = Stopwatch()..start();
  const lagSeconds = 0.2;
  // Silence is padded during a receive run only if the stream stalls this long.
  const stallSeconds = 1.0;
  var fed = 0;
  const block = 1600; // 0.1 s, Data2G's own block
  final silence = Float32List(block);
  final out = Float32List(block);

  void publishAnalysis(d2g.Data2gBurst b) {
    if (b.iq.isEmpty) return;
    host.send({
      'evt': 'analysis',
      'protocol': 'Data2G',
      'mode': 0,
      'modeDesc': b.submode,
      'snr': b.snrDb ?? 0.0,
      'crcOk': !b.lost && b.failed == 0 && b.decoded == b.codewords,
      'codewords': b.codewords,
      'codewordsOk': math.max(0, b.decoded),
      'payloadLen': 0,
      'rxI': [for (var i = 0; i < b.iq.length; i += 2) b.iq[i]],
      'rxQ': [for (var i = 1; i < b.iq.length; i += 2) b.iq[i]],
      'refI': [for (var i = 0; i < b.points.length; i += 2) b.points[i]],
      'refQ': [for (var i = 1; i < b.points.length; i += 2) b.points[i]],
    });
  }

  void transmit(Float32List burst) {
    final resampler = Resampler(rate.toDouble(), config.sampleRate.toDouble());
    final samples = [...resampler.process(burst), ...resampler.flush()];
    final pcm = Int16List(samples.length);
    for (var i = 0; i < samples.length; i++) {
      pcm[i] = (samples[i] * 32767).round().clamp(-32768, 32767).toInt();
    }
    host.send({
      'evt': 'tx',
      'pcm': TransferableTypedData.fromList([Uint8List.view(pcm.buffer)]),
    });
  }

  void publishLines(List<String> lines) {
    for (final line in lines) {
      final event = data2gFmEventForLine(line);
      if (event == null) continue;
      switch (event['evt']) {
        case 'connected':
          // CONNECTED names the caller first. Our callsign alone cannot tell
          // the direction (the peer may be another station of ours), so use
          // whether we dialed.
          final incoming = !dialing;
          dialing = false;
          event['incoming'] = incoming;
          event['caller'] = event['source'];
          event['remote'] = incoming ? event['source'] : event['destination'];
        case 'disconnected':
          dialing = false;
      }
      host.send(event);
    }
  }

  void flush() {
    publishLines(station.takeLines());
    final data = station.takeData();
    if (data.isNotEmpty) host.send({'evt': 'data', 'data': data});
    for (final burst in station.takeTx()) {
      transmit(burst);
    }
    if (analysisEnabled) {
      for (var b = station.takeBurst(); b != null; b = station.takeBurst()) {
        publishAnalysis(b);
      }
    }
  }

  void step(Float32List x) {
    for (var i = 0; i < x.length; i += block) {
      final n = math.min(block, x.length - i);
      station.step(Float32List.sublistView(x, i, i + n), out);
      fed += n;
    }
  }

  void tick() {
    try {
      while (rxQueue.isNotEmpty) {
        step(rxQueue.removeFirst());
      }
      final target =
          ((clock.elapsedMicroseconds / 1e6 - lagSeconds) * rate).floor();
      var deficit = target - fed;
      if (radioReceiving && deficit < stallSeconds * rate) deficit = 0;
      // At most a second per tick, so a long stall catches up gradually.
      deficit = math.min(deficit, rate);
      while (deficit > 0) {
        final n = math.min(block, deficit);
        station.step(Float32List.sublistView(silence, 0, n), out);
        fed += n;
        deficit -= n;
      }
      flush();
    } on Object catch (error, stack) {
      host.send({'evt': 'error', 'error': error.toString(), 'stack': '$stack'});
    }
  }

  final timer = Timer.periodic(const Duration(milliseconds: 20), (_) => tick());
  host.send(commands.sendPort);
  await for (final message in commands) {
    if (message is! Map) continue;
    try {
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
          if (converted.isNotEmpty) {
            rxQueue.add(Float32List.fromList(converted));
          }
        case 'connect':
          final remote = (message['remote'] as String).trim().toUpperCase();
          station.command('CONNECT ${config.callsign} $remote');
          final lines = station.takeLines();
          if (lines.contains('WRONG')) {
            host.send({'evt': 'unableToConnect'});
          } else {
            dialing = true;
          }
          publishLines(lines);
        case 'send':
          station.dataIn(message['data'] as Uint8List);
        case 'disconnect':
          station.command('DISCONNECT');
        case 'abort':
          dialing = false;
          station.command('ABORT');
        case 'ping':
          final remote = (message['remote'] as String).trim().toUpperCase();
          station.command('PING $remote ${config.wide ? 'WIDE' : 'NARROW'}');
          final lines = station.takeLines();
          if (lines.contains('WRONG')) {
            host.send({
              'evt': 'ping',
              'line': 'PING $remote refused (a session is under way)',
            });
          }
          publishLines(lines);
        case 'listen':
          station.command('LISTEN ${message['on'] == true ? 'ON' : 'OFF'}');
        case 'analysis':
          analysisEnabled = message['on'] as bool;
          station.setAnalysis(analysisEnabled);
        case 'timing':
          station.setTiming(
            timing(message['txKeyUpMs'] as int, message['txLatencyMs'] as int),
          );
        case 'carrier':
          radioReceiving = message['on'] as bool;
        case 'shutdown':
          timer.cancel();
          station.dispose();
          commands.close();
          continue;
      }
      flush();
    } on Object catch (error, stack) {
      host.send({'evt': 'error', 'error': error.toString(), 'stack': '$stack'});
    }
  }
  Isolate.exit();
}
