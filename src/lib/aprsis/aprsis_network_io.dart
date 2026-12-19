/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

//
// aprsis_network_io.dart - dart:io TCP transport for the APRS-IS client.
//
// Opens a plain TCP connection to an APRS-IS server with Nagle's algorithm
// disabled (TCP_NODELAY), as recommended for bidirectional APRS-IS clients so
// small message packets are not delayed. Not exercised by unit tests (real
// sockets); the client's logic is tested against a fake network.
//

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'aprsis_client.dart';

/// Decodes one APRS-IS line. Message, status and comment text is UTF-8 (APRS
/// 1.2), but other packets may carry arbitrary bytes; those lines keep the
/// historical byte-per-character decoding so they never tear down the stream.
String decodeAprsIsLine(List<int> bytes) {
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return latin1.decode(bytes);
  }
}

class DartIoAprsIsNetwork implements AprsIsNetwork {
  DartIoAprsIsNetwork({this.connectTimeout = const Duration(seconds: 15)});

  static const int _maxPendingBytes = 16384;

  final Duration connectTimeout;
  void Function(Object error)? onDisconnectError;

  Socket? _socket;
  StreamSubscription<List<int>>? _sub;
  final List<int> _pending = [];
  final StreamController<String> _incoming = StreamController<String>();
  final Completer<void> _done = Completer<void>();
  bool _closing = false;

  @override
  Stream<String> get incoming => _incoming.stream;

  @override
  Future<void> get done => _done.future;

  @override
  Future<void> connect(String host, int port) async {
    _closing = false;
    _pending.clear();
    final socket = await Socket.connect(host, port, timeout: connectTimeout);
    socket.setOption(SocketOption.tcpNoDelay, true);
    _socket = socket;
    _sub = socket.listen(
      _onData,
      onError: _onDone,
      onDone: () => _onDone(null),
      cancelOnError: true,
    );
    // Write failures (e.g. ECONNABORTED when Android drops the connection) are
    // reported on the sink's done future; observe it so they are not uncaught.
    unawaited(
      socket.done.then<void>(
        (_) => _onDone(null),
        onError: (Object e) => _onDone(e),
      ),
    );
  }

  void _onData(List<int> data) {
    if (_incoming.isClosed) return;
    _pending.addAll(data);
    final lastNewline = _pending.lastIndexOf(0x0A);
    if (lastNewline < 0) {
      // Let the client discard runaway lines instead of buffering them here.
      if (_pending.length > _maxPendingBytes) {
        _incoming.add(latin1.decode(_pending));
        _pending.clear();
      }
      return;
    }
    final text = StringBuffer();
    var start = 0;
    while (start <= lastNewline) {
      final end = _pending.indexOf(0x0A, start) + 1;
      text.write(decodeAprsIsLine(_pending.sublist(start, end)));
      start = end;
    }
    _pending.removeRange(0, start);
    _incoming.add(text.toString());
  }

  void _onDone(Object? error) {
    if (_done.isCompleted) return;
    if (!_closing && error != null) onDisconnectError?.call(error);
    _done.complete();
  }

  @override
  void sendLine(String line) {
    final socket = _socket;
    if (socket == null) return;
    try {
      socket.write('$line\r\n');
    } catch (e) {
      // The socket is already closed or failed; the session will reconnect.
      _onDone(e);
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    await _sub?.cancel();
    _sub = null;
    try {
      await _socket?.close();
    } catch (_) {
      // Ignore errors while closing.
    }
    _socket?.destroy();
    _socket = null;
    if (!_incoming.isClosed) await _incoming.close();
    if (!_done.isCompleted) _done.complete();
  }
}
