// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'data2g_types.dart';

const _asset = 'package:htcommander/data2g_fm';

bool get supported =>
    Platform.isWindows ||
    Platform.isLinux ||
    Platform.isMacOS ||
    Platform.isAndroid;

final class _Handle extends Opaque {}

final class _Burst extends Struct {
  @Double()
  external double snrDb;
  @Int32()
  external int nCw;
  @Int32()
  external int decoded;
  @Int32()
  external int failed;
  @Int32()
  external int lost;
  @Int32()
  external int nIq;
  @Int32()
  external int nPoints;
  @Array(48)
  external Array<Char> submode;
  @Array(32)
  external Array<Char> constellation;
}

@Native<Int32 Function()>(symbol: 'ht_d2g_sample_rate', assetId: _asset)
external int _sampleRate();

@Native<Int32 Function()>(symbol: 'ht_d2g_protocol_version', assetId: _asset)
external int _protocolVersion();

@Native<Pointer<Utf8> Function()>(symbol: 'ht_d2g_version', assetId: _asset)
external Pointer<Utf8> _version();

@Native<Pointer<_Handle> Function(Pointer<Utf8>, Int64, Double, Double, Double)>(
  symbol: 'ht_d2g_create',
  assetId: _asset,
)
external Pointer<_Handle> _create(
  Pointer<Utf8> mycall,
  int seed,
  double pttDelay,
  double txLatency,
  double turn,
);

@Native<Void Function(Pointer<_Handle>)>(
  symbol: 'ht_d2g_destroy',
  assetId: _asset,
)
external void _destroy(Pointer<_Handle> h);

@Native<Pointer<Utf8> Function()>(
  symbol: 'ht_d2g_last_global_error',
  assetId: _asset,
)
external Pointer<Utf8> _lastGlobalError();

@Native<Pointer<Utf8> Function(Pointer<_Handle>)>(
  symbol: 'ht_d2g_last_error',
  assetId: _asset,
)
external Pointer<Utf8> _lastError(Pointer<_Handle> h);

@Native<Int32 Function(Pointer<Utf8>)>(
  symbol: 'ht_d2g_set_tx_path',
  assetId: _asset,
)
external int _setTxPath(Pointer<Utf8> path);

@Native<Int32 Function(Pointer<_Handle>, Double, Double, Double)>(
  symbol: 'ht_d2g_set_timing',
  assetId: _asset,
)
external int _setTiming(
  Pointer<_Handle> h,
  double pttDelay,
  double txLatency,
  double turn,
);

@Native<Int32 Function(Pointer<_Handle>, Pointer<Float>, Int32, Pointer<Float>)>(
  symbol: 'ht_d2g_step',
  assetId: _asset,
)
external int _step(
  Pointer<_Handle> h,
  Pointer<Float> input,
  int n,
  Pointer<Float> output,
);

@Native<Int32 Function(Pointer<_Handle>, Pointer<Utf8>)>(
  symbol: 'ht_d2g_command',
  assetId: _asset,
)
external int _command(Pointer<_Handle> h, Pointer<Utf8> line);

@Native<Int32 Function(Pointer<_Handle>, Pointer<Uint8>, Int32)>(
  symbol: 'ht_d2g_data_in',
  assetId: _asset,
)
external int _dataIn(Pointer<_Handle> h, Pointer<Uint8> data, int n);

@Native<Int32 Function(Pointer<_Handle>, Pointer<Utf8>, Int32)>(
  symbol: 'ht_d2g_poll_line',
  assetId: _asset,
)
external int _pollLine(Pointer<_Handle> h, Pointer<Utf8> buf, int cap);

@Native<Int32 Function(Pointer<_Handle>, Pointer<Uint8>, Int32)>(
  symbol: 'ht_d2g_poll_data',
  assetId: _asset,
)
external int _pollData(Pointer<_Handle> h, Pointer<Uint8> buf, int cap);

@Native<Int32 Function(Pointer<_Handle>)>(
  symbol: 'ht_d2g_tx_pending',
  assetId: _asset,
)
external int _txPending(Pointer<_Handle> h);

@Native<Int32 Function(Pointer<_Handle>, Pointer<Float>, Int32)>(
  symbol: 'ht_d2g_take_tx',
  assetId: _asset,
)
external int _takeTx(Pointer<_Handle> h, Pointer<Float> buf, int cap);

@Native<Void Function(Pointer<_Handle>, Int32)>(
  symbol: 'ht_d2g_set_analysis',
  assetId: _asset,
)
external void _setAnalysis(Pointer<_Handle> h, int on);

@Native<Int32 Function(Pointer<_Handle>, Pointer<_Burst>)>(
  symbol: 'ht_d2g_take_burst',
  assetId: _asset,
)
external int _takeBurst(Pointer<_Handle> h, Pointer<_Burst> out);

@Native<Int32 Function(Pointer<_Handle>, Pointer<Float>, Int32)>(
  symbol: 'ht_d2g_burst_iq',
  assetId: _asset,
)
external int _burstIq(Pointer<_Handle> h, Pointer<Float> buf, int cap);

@Native<Int32 Function(Pointer<_Handle>, Pointer<Float>, Int32)>(
  symbol: 'ht_d2g_burst_points',
  assetId: _asset,
)
external int _burstPoints(Pointer<_Handle> h, Pointer<Float> buf, int cap);

int get sampleRate => _sampleRate();
int get protocolVersion => _protocolVersion();
String get version => _version().toDartString();

/// Process-wide in the native core: every Data2G station's TX audio path,
/// `mic` (a radio's voice input) or `flat` (a 9600 data port).
void setTxPath(String path) {
  final native = path.toNativeUtf8();
  try {
    if (_setTxPath(native) != 0) {
      throw ArgumentError.value(path, 'path', _lastGlobalError().toDartString());
    }
  } finally {
    calloc.free(native);
  }
}

String _chars(Array<Char> a, int length) {
  final bytes = <int>[];
  for (var i = 0; i < length; i++) {
    final c = a[i];
    if (c == 0) break;
    bytes.add(c & 0xff);
  }
  return String.fromCharCodes(bytes);
}

class NativeData2gFm {
  NativeData2gFm({
    required String callsign,
    required Data2gTiming timing,
    int seed = -1,
  }) {
    final call = callsign.toNativeUtf8();
    try {
      _h = _create(
        call,
        seed,
        timing.pttDelaySeconds,
        timing.txLatencySeconds,
        timing.turnSeconds,
      );
    } finally {
      calloc.free(call);
    }
    if (_h == nullptr) {
      throw StateError('Data2G FM: ${_lastGlobalError().toDartString()}');
    }
  }

  late Pointer<_Handle> _h;
  Pointer<Float> _in = nullptr;
  Pointer<Float> _out = nullptr;
  int _cap = 0;
  final Pointer<Utf8> _line = calloc<Uint8>(1024).cast<Utf8>();
  final Pointer<Uint8> _data = calloc<Uint8>(65536);

  void _check() {
    if (_h == nullptr) throw StateError('Data2G FM station disposed');
  }

  Never _fail(String what) =>
      throw StateError('Data2G FM $what: ${_lastError(_h).toDartString()}');

  void setTiming(Data2gTiming timing) {
    _check();
    _setTiming(
      _h,
      timing.pttDelaySeconds,
      timing.txLatencySeconds,
      timing.turnSeconds,
    );
  }

  /// Runs the station for `input.length` samples; returns PTT.
  bool step(Float32List input, Float32List output) {
    _check();
    final n = input.length;
    if (output.length < n) throw ArgumentError('output shorter than input');
    if (n > _cap) {
      if (_in != nullptr) calloc.free(_in);
      if (_out != nullptr) calloc.free(_out);
      _cap = n;
      _in = calloc<Float>(n);
      _out = calloc<Float>(n);
    }
    _in.asTypedList(n).setAll(0, input);
    final ptt = _step(_h, _in, n, _out);
    if (ptt < 0) _fail('step');
    output.setRange(0, n, _out.asTypedList(n));
    return ptt == 1;
  }

  void command(String line) {
    _check();
    final native = line.toNativeUtf8();
    try {
      if (_command(_h, native) != 0) _fail('command');
    } finally {
      calloc.free(native);
    }
  }

  void dataIn(Uint8List data) {
    _check();
    if (data.isEmpty) return;
    final native = calloc<Uint8>(data.length);
    try {
      native.asTypedList(data.length).setAll(0, data);
      if (_dataIn(_h, native, data.length) != 0) _fail('data');
    } finally {
      calloc.free(native);
    }
  }

  /// Command-port lines (replies and notifications) since the last call.
  List<String> takeLines() {
    _check();
    final lines = <String>[];
    while (true) {
      final n = _pollLine(_h, _line, 1024);
      if (n == 0) break;
      if (n < 0) {
        final big = calloc<Uint8>(-n).cast<Utf8>();
        try {
          _pollLine(_h, big, -n);
          lines.add(big.toDartString());
        } finally {
          calloc.free(big);
        }
      } else {
        lines.add(_line.toDartString(length: n));
      }
    }
    return lines;
  }

  /// Session bytes received since the last call.
  Uint8List takeData() {
    _check();
    final out = BytesBuilder(copy: false);
    while (true) {
      final n = _pollData(_h, _data, 65536);
      if (n <= 0) break;
      out.add(Uint8List.fromList(_data.asTypedList(n)));
    }
    return out.takeBytes();
  }

  /// Transmissions keyed since the last call, each whole (16 kHz float).
  List<Float32List> takeTx() {
    _check();
    final bursts = <Float32List>[];
    while (true) {
      final n = _txPending(_h);
      if (n <= 0) break;
      final buf = calloc<Float>(n);
      try {
        if (_takeTx(_h, buf, n) != n) break;
        bursts.add(Float32List.fromList(buf.asTypedList(n)));
      } finally {
        calloc.free(buf);
      }
    }
    return bursts;
  }

  void setAnalysis(bool enabled) {
    _check();
    _setAnalysis(_h, enabled ? 1 : 0);
  }

  Data2gBurst? takeBurst() {
    _check();
    final info = calloc<_Burst>();
    try {
      if (_takeBurst(_h, info) != 1) return null;
      final b = info.ref;
      Float32List read(
        int count,
        int Function(Pointer<_Handle>, Pointer<Float>, int) fn,
      ) {
        if (count <= 0) return Float32List(0);
        final buf = calloc<Float>(count * 2);
        try {
          final got = fn(_h, buf, count * 2);
          return Float32List.fromList(buf.asTypedList(got * 2));
        } finally {
          calloc.free(buf);
        }
      }

      return Data2gBurst(
        submode: _chars(b.submode, 48),
        constellation: _chars(b.constellation, 32),
        snrDb: b.snrDb.isNaN ? null : b.snrDb,
        codewords: b.nCw,
        decoded: b.decoded,
        failed: b.failed,
        lost: b.lost != 0,
        iq: read(b.nIq, _burstIq),
        points: read(b.nPoints, _burstPoints),
      );
    } finally {
      calloc.free(info);
    }
  }

  void dispose() {
    if (_h == nullptr) return;
    _destroy(_h);
    _h = nullptr;
    if (_in != nullptr) calloc.free(_in);
    if (_out != nullptr) calloc.free(_out);
    _in = nullptr;
    _out = nullptr;
    _cap = 0;
    calloc.free(_line);
    calloc.free(_data);
  }
}
