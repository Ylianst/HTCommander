// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';

import 'native_receiver.dart';
import 'vardefm_protocol.dart';

const _turnaroundSeconds = 0.2;
const _responseTimeoutSeconds = 1.2;
const _connectAttempts = 5;
const _maxRetries = 8;
const _disconnectGraceSeconds = 0.3;
const _retryBackoffSeconds = 0.4;
const _segmentHeaderLength = 4;

enum VardeFmLinkState { idle, listening, connecting, connected, disconnecting }

enum VardeFmLinkEventKind {
  pending,
  cancelPending,
  connected,
  disconnected,
  buffer,
  data,
}

class VardeFmLinkEvent {
  const VardeFmLinkEvent({
    required this.kind,
    this.source,
    this.destination,
    this.bytes,
    this.data,
  });

  final VardeFmLinkEventKind kind;
  final String? source;
  final String? destination;
  final int? bytes;
  final Uint8List? data;
}

class VardeFmTxBurst {
  const VardeFmTxBurst({
    required this.header,
    required this.payload,
    required this.retry,
  });

  final VardeFmHeader header;
  final List<Uint8List> payload;
  final int retry;
}

class _Range {
  const _Range(this.start, this.end);

  final int start;
  final int end;
}

class _Session {
  _Session({
    required this.id,
    required this.local,
    required this.remote,
    required this.caller,
    required this.peerLevel,
  });

  final int id;
  final String local, remote;
  final bool caller;
  int peerLevel;
  int burstId = 0;
  int txBase = 0, rxNext = 0, requestedLevel = 1;
  final ListQueue<int> txBytes = ListQueue<int>();
  final List<_Range> delivered = [];
  final List<_Range> inFlight = [];
  final SplayTreeMap<int, Uint8List> outOfOrder =
      SplayTreeMap<int, Uint8List>();
  int ackBurst = 0, ackBitmap = 0;
  int retries = 0;
  double lastHeard = 0;
  double? callerWaitUntil;
  double? closingAt;
  bool waiting = false, sending = false;
  int? sendingKind;
  double deadline = double.infinity;
  double? scheduledAt;
  int scheduledKind = VardeFmKind.data.index;
  int lastSentBurstId = 0;
}

/// Deterministic link-state slice for direct VardeFM sessions.
///
/// The caller owns the sample clock: call [poll] while idle, [txDone] only
/// after a returned burst has played, and [onBurst] for each decoded PHY burst.
/// Routed sessions and the upstream collision/retry-slot policy are not yet
/// implemented.
class VardeFmLink {
  VardeFmLink({required this.wide, int seed = 1, this.maxLevel = 6})
    : _random = Random(seed) {
    if (maxLevel < 0 || maxLevel >= 7) {
      throw RangeError.range(maxLevel, 0, 6, 'maxLevel');
    }
  }

  final bool wide;
  final int maxLevel;
  final Random _random;
  final List<VardeFmLinkEvent> _events = [];
  List<String> _myCalls = const [];
  bool _listen = false;
  int _lastBuffer = 0;
  bool _forceBuffer = false;
  int _connectTries = 0;
  int _connectId = 0;
  String? _connectLocal, _connectRemote;
  double _connectNextTx = double.infinity;
  bool _connectSending = false;
  int? _closedSessionId;
  double _closedUntil = 0;
  double? _closedAckAt;
  bool _closedAckSending = false;
  _Session? _session;

  VardeFmLinkState get state {
    if (_session != null) {
      return _session!.closingAt == null
          ? VardeFmLinkState.connected
          : VardeFmLinkState.disconnecting;
    }
    if (_connectLocal != null) return VardeFmLinkState.connecting;
    return _listen ? VardeFmLinkState.listening : VardeFmLinkState.idle;
  }

  String? get peer => _session?.remote ?? _connectRemote;
  int get queuedBytes => _session?.txBytes.length ?? 0;

  void setMyCalls(List<String> calls) {
    if (calls.length > 5 || !calls.every(validVardeFmCall)) {
      throw ArgumentError.value(calls, 'calls');
    }
    _myCalls = List.unmodifiable(calls.map(normalizeVardeFmCall));
  }

  void setListen(bool listen) {
    _listen = listen;
  }

  bool connect(double now, String source, String destination) {
    if (_session != null ||
        _connectLocal != null ||
        !validVardeFmCall(source) ||
        !validVardeFmCall(destination)) {
      return false;
    }
    _connectLocal = normalizeVardeFmCall(source);
    _connectRemote = normalizeVardeFmCall(destination);
    for (var attempt = 0; attempt < 255; attempt++) {
      final candidate = _random.nextInt(255) + 1;
      if (candidate != _closedSessionId || now > _closedUntil) {
        _connectId = candidate;
        break;
      }
    }
    _connectTries = 0;
    _connectNextTx = now;
    return true;
  }

  void sendData(Uint8List bytes) {
    final session = _session;
    if (session == null || session.closingAt != null) return;
    session.txBytes.addAll(bytes);
    _forceBuffer = true;
  }

  void disconnect(double now) {
    if (_connectLocal != null) {
      _clearConnect();
      _events.add(
        const VardeFmLinkEvent(kind: VardeFmLinkEventKind.disconnected),
      );
      return;
    }
    _session?.closingAt ??= now;
  }

  /// Aborts local state immediately. Protocol Disc exchange is a later slice.
  void abort() {
    if (_session != null || _connectLocal != null) {
      _session = null;
      _clearConnect();
      _events.add(
        const VardeFmLinkEvent(kind: VardeFmLinkEventKind.disconnected),
      );
    }
  }

  VardeFmTxBurst? poll(double now, {required bool busy}) {
    if (_closedAckAt case final due?) {
      if (now >= due && !_closedAckSending) {
        _closedAckAt = null;
        _closedAckSending = true;
        return VardeFmTxBurst(
          header: VardeFmHeader(
            kind: VardeFmKind.disconnectAck.index,
            session: _closedSessionId!,
          ),
          payload: const [],
          retry: 0,
        );
      }
    }
    if (_connectLocal != null) {
      if (_connectSending || busy || now < _connectNextTx) return null;
      if (_connectTries >= _connectAttempts) {
        _clearConnect();
        _events.add(
          const VardeFmLinkEvent(kind: VardeFmLinkEventKind.disconnected),
        );
        return null;
      }
      _connectSending = true;
      _connectTries++;
      return VardeFmTxBurst(
        header: VardeFmHeader(
          kind: VardeFmKind.connectRequest.index,
          session: _connectId,
          level: 0,
          codewords: 1,
          requestedLevel: min(maxLevel, 1),
        ),
        payload: [
          packVardeFmCalls(
            VardeFmCalls(source: _connectLocal!, destination: _connectRemote!),
          ),
        ],
        retry: _connectTries - 1,
      );
    }

    final session = _session;
    if (session == null || session.sending || busy) return null;
    if (session.waiting) {
      if (now < session.deadline) return null;
      if (++session.retries > _maxRetries) {
        _session = null;
        _events.add(
          const VardeFmLinkEvent(kind: VardeFmLinkEventKind.disconnected),
        );
        return null;
      }
      session.peerLevel = max(0, session.peerLevel - 1);
      session.waiting = false;
      session.scheduledKind = session.closingAt == null
          ? VardeFmKind.data.index
          : VardeFmKind.disconnect.index;
      session.scheduledAt = now + _random.nextDouble() * _retryBackoffSeconds;
    }
    if (session.callerWaitUntil case final deadline?) {
      if (now < deadline) return null;
      session.callerWaitUntil = null;
    }

    if (session.scheduledAt == null) {
      final closeReady =
          session.closingAt != null &&
          now >= session.closingAt! + _disconnectGraceSeconds &&
          session.txBytes.isEmpty;
      if (closeReady) {
        session.scheduledKind = VardeFmKind.disconnect.index;
        session.scheduledAt = now;
      } else if (_hasPending(session) || _keepaliveDue(session, now)) {
        session.scheduledKind = VardeFmKind.data.index;
        session.scheduledAt = now + 0.05 + _random.nextDouble() * 0.2;
      }
    }
    if (session.scheduledAt == null || now < session.scheduledAt!) return null;
    final kind = session.scheduledKind;
    _segmentsInBurst = [];
    var payload = <Uint8List>[];
    if (kind == VardeFmKind.data.index) {
      payload = _buildData(session);
    } else if (kind == VardeFmKind.connectAck.index) {
      payload = [
        packVardeFmCalls(
          VardeFmCalls(source: session.local, destination: session.remote),
        ),
      ];
    }
    final header = _buildHeader(session, kind, payload, now);
    session.lastSentBurstId = header.burstId;
    session.sending = true;
    session.sendingKind = kind;
    session.scheduledAt = null;
    session.inFlight
      ..clear()
      ..addAll(_segmentsInBurst);
    return VardeFmTxBurst(
      header: header,
      payload: payload,
      retry: session.retries,
    );
  }

  List<_Range> _segmentsInBurst = [];

  void txDone(double now) {
    if (_closedAckSending) {
      _closedAckSending = false;
      return;
    }
    if (_connectSending) {
      _connectSending = false;
      _connectNextTx =
          now + _responseTimeoutSeconds + _random.nextDouble() * 0.5;
      return;
    }
    final session = _session;
    if (session == null || !session.sending) return;
    session.sending = false;
    session.lastHeard = now;
    final kind = session.sendingKind;
    session.sendingKind = null;
    if (kind == null) return;
    if (kind == VardeFmKind.disconnectAck.index) {
      _rememberClosed(session, now);
      _session = null;
      _events.add(
        const VardeFmLinkEvent(kind: VardeFmLinkEventKind.disconnected),
      );
      return;
    }
    if (kind == VardeFmKind.connectAck.index) {
      return;
    }
    session.waiting = true;
    session.deadline = now + _responseTimeoutSeconds;
  }

  /// Applies a PHY-decoded burst. Invalid headers and unrelated sessions are ignored.
  void onBurst(double now, VardeFmRxResult received) {
    final header = VardeFmHeader.unpack(received.header);
    if (header == null || header.routed || header.up) return;
    final session = _session;
    if (session == null) {
      if (header.kind == VardeFmKind.disconnect.index &&
          header.session == _closedSessionId &&
          now <= _closedUntil) {
        _closedUntil = now + 30.0;
        _closedAckAt = now + _turnaroundSeconds;
      } else if (_connectLocal != null) {
        _onConnectAck(now, header, received);
      } else if (_listen && header.kind == VardeFmKind.connectRequest.index) {
        _onConnectRequest(now, header, received);
      }
      return;
    }
    if (header.session != session.id) return;
    if (header.kind == VardeFmKind.connectRequest.index && !session.caller) {
      final calls = _unpackPayload(received, header);
      if (calls?.source == session.remote &&
          calls?.destination == session.local &&
          calls!.digipeaters.isEmpty) {
        session.scheduledKind = VardeFmKind.connectAck.index;
        session.scheduledAt = now + _turnaroundSeconds;
      }
      return;
    }
    if (header.kind == VardeFmKind.connectAck.index ||
        header.kind == VardeFmKind.connectRequest.index) {
      return;
    }
    session.lastHeard = now;
    session.callerWaitUntil = null;
    session.retries = 0;
    session.waiting = false;
    session.peerLevel = min(header.requestedLevel, maxLevel);
    session.requestedLevel = _levelFor(
      received.snrDb,
      header.level,
      received.codewordOk.take(header.codewords).any((ok) => ok == 0),
    );
    _applyAcknowledgements(session, header);
    final payload = _splitPayload(received, header);
    final data = header.kind == VardeFmKind.data.index
        ? _receiveData(session, header, payload, received.codewordOk)
        : Uint8List(0);
    if (data.isNotEmpty) {
      _events.add(
        VardeFmLinkEvent(kind: VardeFmLinkEventKind.data, data: data),
      );
    }
    if (header.kind == VardeFmKind.disconnect.index) {
      session.scheduledKind = VardeFmKind.disconnectAck.index;
      session.scheduledAt = now + _turnaroundSeconds;
    } else if (header.kind == VardeFmKind.disconnectAck.index &&
        session.closingAt != null) {
      _rememberClosed(session, now);
      _session = null;
      _events.add(
        const VardeFmLinkEvent(kind: VardeFmLinkEventKind.disconnected),
      );
    } else if (header.codewords > 0 ||
        (header.flags & vardefmFlagPoll) != 0 ||
        _hasPending(session)) {
      session.scheduledKind = VardeFmKind.data.index;
      session.scheduledAt = now + _turnaroundSeconds;
    }
  }

  List<VardeFmLinkEvent> takeEvents() {
    final session = _session;
    final bytes = session?.txBytes.length ?? 0;
    if (bytes != _lastBuffer || _forceBuffer) {
      _lastBuffer = bytes;
      _events.add(
        VardeFmLinkEvent(kind: VardeFmLinkEventKind.buffer, bytes: bytes),
      );
    }
    _forceBuffer = false;
    final events = List<VardeFmLinkEvent>.unmodifiable(_events);
    _events.clear();
    return events;
  }

  void _onConnectRequest(
    double now,
    VardeFmHeader header,
    VardeFmRxResult received,
  ) {
    if (header.codewords != 1) return;
    final calls = _unpackPayload(received, header);
    if (calls == null || calls.digipeaters.isNotEmpty) return;
    final local = _myCalls
        .where((call) => call == calls.destination)
        .firstOrNull;
    if (local == null) return;
    final session =
        _Session(
            id: header.session,
            local: local,
            remote: calls.source,
            caller: false,
            peerLevel: min(
              _levelFor(
                received.snrDb,
                header.level,
                received.codewordOk.take(header.codewords).any((ok) => ok == 0),
              ),
              maxLevel,
            ),
          )
          ..lastHeard = now
          ..requestedLevel = _levelFor(
            received.snrDb,
            header.level,
            received.codewordOk.take(header.codewords).any((ok) => ok == 0),
          );
    session.scheduledKind = VardeFmKind.connectAck.index;
    session.scheduledAt = now + _turnaroundSeconds;
    _session = session;
    _events
      ..add(const VardeFmLinkEvent(kind: VardeFmLinkEventKind.pending))
      ..add(
        VardeFmLinkEvent(
          kind: VardeFmLinkEventKind.connected,
          source: calls.source,
          destination: local,
        ),
      );
  }

  void _onConnectAck(
    double now,
    VardeFmHeader header,
    VardeFmRxResult received,
  ) {
    if (_connectLocal == null ||
        header.kind != VardeFmKind.connectAck.index ||
        header.session != _connectId ||
        header.codewords != 1) {
      return;
    }
    final calls = _unpackPayload(received, header);
    if (calls == null ||
        calls.source != _connectRemote ||
        calls.destination != _connectLocal ||
        calls.digipeaters.isNotEmpty) {
      return;
    }
    final session =
        _Session(
            id: _connectId,
            local: _connectLocal!,
            remote: _connectRemote!,
            caller: true,
            peerLevel: min(header.requestedLevel, maxLevel),
          )
          ..lastHeard = now
          ..callerWaitUntil = now + _responseTimeoutSeconds
          ..requestedLevel = _levelFor(
            received.snrDb,
            header.level,
            received.codewordOk.take(header.codewords).any((ok) => ok == 0),
          );
    _session = session;
    _clearConnect();
    _events.add(
      VardeFmLinkEvent(
        kind: VardeFmLinkEventKind.connected,
        source: session.local,
        destination: session.remote,
      ),
    );
  }

  void _clearConnect() {
    _connectLocal = _connectRemote = null;
    _connectNextTx = double.infinity;
    _connectTries = 0;
    _connectSending = false;
  }

  void _rememberClosed(_Session session, double now) {
    _closedSessionId = session.id;
    _closedUntil = now + 30.0;
    _closedAckAt = null;
  }

  VardeFmCalls? _unpackPayload(VardeFmRxResult rx, VardeFmHeader header) {
    final wordBytes = vardeFmPayloadBytes(header.level);
    if (header.codewords < 1 ||
        rx.codewordOk.isEmpty ||
        rx.codewordOk.first == 0 ||
        rx.payload.length < wordBytes) {
      return null;
    }
    return unpackVardeFmCalls(Uint8List.sublistView(rx.payload, 0, wordBytes));
  }

  List<Uint8List> _splitPayload(VardeFmRxResult rx, VardeFmHeader header) {
    final wordBytes = vardeFmPayloadBytes(header.level);
    if (header.codewords == 0 ||
        rx.payload.length != header.codewords * wordBytes ||
        rx.codewordOk.length < header.codewords) {
      return const [];
    }
    return List<Uint8List>.generate(
      header.codewords,
      (i) =>
          Uint8List.sublistView(rx.payload, i * wordBytes, (i + 1) * wordBytes),
      growable: false,
    );
  }

  Uint8List _receiveData(
    _Session session,
    VardeFmHeader header,
    List<Uint8List> words,
    Uint8List wordOk,
  ) {
    var bitmap = 0;
    for (var i = 0; i < words.length; i++) {
      if (wordOk[i] == 0 || isVardeFmVoidCodeword(words[i])) continue;
      final segment = unpackVardeFmSegment(header.level, words[i]);
      if (segment == null) continue;
      bitmap |= 1 << i;
      final start = expandVardeFmOffset(segment.offset, session.rxNext);
      final data = segment.data;
      if (start + data.length > session.rxNext && data.isNotEmpty) {
        final old = session.outOfOrder[start];
        if (old == null || old.length < data.length) {
          session.outOfOrder[start] = data;
        }
      }
    }
    session.ackBurst = header.burstId;
    session.ackBitmap = bitmap;
    final delivered = <int>[];
    while (session.outOfOrder.isNotEmpty) {
      final start = session.outOfOrder.keys.first;
      if (start > session.rxNext) break;
      final data = session.outOfOrder.remove(start)!;
      final skip = session.rxNext - start;
      if (skip < data.length) {
        delivered.addAll(data.skip(skip));
        session.rxNext += data.length - skip;
      }
    }
    return Uint8List.fromList(delivered);
  }

  void _applyAcknowledgements(_Session session, VardeFmHeader header) {
    if (header.ackBurst == session.lastSentBurstId) {
      for (var i = 0; i < session.inFlight.length; i++) {
        if ((header.bitmap & (1 << i)) != 0) {
          session.delivered.add(session.inFlight[i]);
        }
      }
      session.inFlight.clear();
      _mergeRanges(session.delivered);
    }
    final cumulative = expandVardeFmOffset(header.ackOffset, session.txBase);
    final end = session.txBase + session.txBytes.length;
    if (cumulative > session.txBase && cumulative <= end) {
      final remove = cumulative - session.txBase;
      for (var i = 0; i < remove; i++) {
        session.txBytes.removeFirst();
      }
      session.txBase = cumulative;
    }
    session.delivered.removeWhere((range) => range.end <= session.txBase);
  }

  List<Uint8List> _buildData(_Session session) {
    _segmentsInBurst = [];
    final level = session.peerLevel.clamp(0, maxLevel).toInt();
    final capacity = vardeFmPayloadBytes(level) - _segmentHeaderLength;
    final ranges = _pendingRanges(session);
    final output = <Uint8List>[];
    final maxWords = (wide
        ? const [6, 13, 13, 24, 24, 24, 24]
        : const [2, 5, 5, 11, 11, 16, 16])[level];
    final txBytes = session.txBytes.toList(growable: false);
    for (final range in ranges) {
      var position = range.start;
      while (position < range.end && output.length < maxWords) {
        final length = min(capacity, range.end - position);
        final offset = position - session.txBase;
        final data = Uint8List(length);
        for (var i = 0; i < length; i++) {
          data[i] = txBytes[offset + i];
        }
        output.add(packVardeFmSegment(level, position % (1 << 24), data));
        _segmentsInBurst.add(_Range(position, position + length));
        position += length;
      }
      if (output.length >= maxWords) break;
    }
    return output;
  }

  VardeFmHeader _buildHeader(
    _Session session,
    int kind,
    List<Uint8List> payload,
    double now,
  ) {
    final hasData = kind == VardeFmKind.data.index && payload.isNotEmpty;
    final poll =
        kind == VardeFmKind.data.index &&
        payload.isEmpty &&
        now - session.lastHeard >= 30.0;
    session.burstId = (session.burstId + 1) % 8;
    return VardeFmHeader(
      kind: kind,
      session: session.id,
      level: hasData ? session.peerLevel : 0,
      codewords: payload.length,
      requestedLevel: session.requestedLevel,
      burstId: session.burstId,
      ackBurst: session.ackBurst,
      ackOffset: session.rxNext % (1 << 24),
      bitmap: session.ackBitmap,
      flags: poll ? vardefmFlagPoll : 0,
    );
  }

  bool _hasPending(_Session session) => _pendingRanges(session).isNotEmpty;

  bool _keepaliveDue(_Session session, double now) =>
      now - session.lastHeard >= 30.0;

  int _levelFor(double snrDb, int receivedLevel, bool failed) {
    const thresholds = [-2.0, 1.5, 4.5, 7.0, 11.0, 15.0, 18.0];
    var level = 0;
    if (snrDb.isFinite) {
      for (var candidate = 1; candidate < thresholds.length; candidate++) {
        if (snrDb >= thresholds[candidate] + 1.0) level = candidate;
      }
    }
    if (failed) level = min(level, max(0, receivedLevel - 1));
    return min(level, maxLevel);
  }

  List<_Range> _pendingRanges(_Session session) {
    final end = session.txBase + session.txBytes.length;
    final delivered = List<_Range>.of(session.delivered)
      ..sort((a, b) => a.start.compareTo(b.start));
    final ranges = <_Range>[];
    var position = session.txBase;
    for (final range in delivered) {
      if (range.start > position) {
        ranges.add(_Range(position, min(range.start, end)));
      }
      position = max(position, range.end);
    }
    if (position < end) ranges.add(_Range(position, end));
    return ranges.where((range) => range.end > range.start).toList();
  }

  void _mergeRanges(List<_Range> ranges) {
    ranges.sort((a, b) => a.start.compareTo(b.start));
    final merged = <_Range>[];
    for (final range in ranges) {
      if (merged.isNotEmpty && range.start <= merged.last.end) {
        final last = merged.removeLast();
        merged.add(_Range(last.start, max(last.end, range.end)));
      } else {
        merged.add(range);
      }
    }
    ranges
      ..clear()
      ..addAll(merged);
  }
}
