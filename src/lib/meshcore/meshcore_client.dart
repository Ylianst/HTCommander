/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

//
// meshcore_client.dart - Transport-independent MeshCore companion client.
//
// The companion answers one command at a time, so commands are queued and only
// one is in flight. Push frames (codes >= 0x80) can arrive at any moment,
// including while a command is waiting, and are surfaced as [events].
//

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'meshcore_protocol.dart';
import 'meshcore_tools.dart';

/// A frame-oriented link to a companion radio (BLE, serial or TCP).
abstract class MeshCoreTransport {
  /// Complete protocol frames received from the radio.
  Stream<Uint8List> get frames;

  /// Emits once when the link drops.
  Stream<void> get disconnected;

  Future<void> sendFrame(Uint8List frame);

  Future<void> close();
}

/// Preserves binary channel data and observed RX packets for broker consumers.
class MeshCoreFrameEvent extends MeshCoreEvent {
  final Uint8List frame;
  MeshCoreFrameEvent(Uint8List frame) : frame = Uint8List.fromList(frame);
}

class MeshCoreErrorEvent extends MeshCoreEvent {
  final String error;
  const MeshCoreErrorEvent(this.error);
}

class MeshCoreException implements Exception {
  final String message;

  /// Firmware error code (see [MeshCoreErr]) when the radio rejected a command.
  final int? errorCode;

  const MeshCoreException(this.message, {this.errorCode});

  @override
  String toString() => message;
}

/// Bluetooth pairing was rejected (wrong or missing PIN). Retrying without
/// user action cannot succeed.
class MeshCorePairingException extends MeshCoreException {
  const MeshCorePairingException(super.message);
}

sealed class MeshCoreEvent {
  const MeshCoreEvent();
}

class MeshCoreMessageEvent extends MeshCoreEvent {
  final MeshCoreIncomingMessage message;
  const MeshCoreMessageEvent(this.message);
}

/// A contact was advertised or refreshed. [isNew] is true when the companion
/// reported it as newly discovered.
class MeshCoreContactEvent extends MeshCoreEvent {
  final MeshCoreContact contact;
  final bool isNew;
  const MeshCoreContactEvent(this.contact, this.isNew);
}

class MeshCoreContactDeletedEvent extends MeshCoreEvent {
  final Uint8List publicKey;
  const MeshCoreContactDeletedEvent(this.publicKey);
}

class MeshCoreContactsFullEvent extends MeshCoreEvent {
  const MeshCoreContactsFullEvent();
}

class MeshCoreSendConfirmedEvent extends MeshCoreEvent {
  final MeshCoreSendConfirmed confirmation;
  const MeshCoreSendConfirmedEvent(this.confirmation);
}

class MeshCoreDiscoveryEvent extends MeshCoreEvent {
  final MeshCoreDiscovery response;
  const MeshCoreDiscoveryEvent(this.response);
}

class MeshCoreDisconnectedEvent extends MeshCoreEvent {
  const MeshCoreDisconnectedEvent();
}

class _PendingCommand {
  final List<Uint8List> sequence;
  final List<Set<int>> sequenceDoneCodes;
  final Set<int> partialCodes;
  final Duration timeout;

  /// On failure before this step, skip to it so the temporary state is cleared.
  final int? cleanupIndex;
  final List<Uint8List> frames = [];
  final Completer<List<Uint8List>> completer = Completer<List<Uint8List>>();
  Timer? timer;
  int sequenceIndex = 0;
  Object? deferredError;

  _PendingCommand(
    Uint8List frame,
    Set<int> doneCodes,
    this.partialCodes,
    this.timeout,
  ) : sequence = [frame],
      sequenceDoneCodes = [doneCodes],
      cleanupIndex = null;

  _PendingCommand.sequence(
    this.sequence,
    this.sequenceDoneCodes,
    this.timeout, {
    this.cleanupIndex,
  }) : partialCodes = const {};

  Uint8List get frame => sequence[sequenceIndex];
  Set<int> get doneCodes => sequenceDoneCodes[sequenceIndex];
}

class MeshCoreClient {
  MeshCoreClient(
    this._transport, {
    this.appName = 'HTCommander',
    this.commandTimeout = const Duration(seconds: 6),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _frameSub = _transport.frames.listen(_onFrame);
    _disconnectSub = _transport.disconnected.listen((_) => _onDisconnected());
  }

  final MeshCoreTransport _transport;
  final String appName;
  final Duration commandTimeout;
  final DateTime Function() _clock;

  final _events = StreamController<MeshCoreEvent>.broadcast();
  late final StreamSubscription<Uint8List> _frameSub;
  late final StreamSubscription<void> _disconnectSub;

  final List<_PendingCommand> _queue = [];
  _PendingCommand? _current;
  bool _closed = false;
  bool _draining = false;
  bool _drainAgain = false;

  MeshCoreSelfInfo? selfInfo;
  MeshCoreDeviceInfo? deviceInfo;

  Stream<MeshCoreEvent> get events => _events.stream;

  bool get isClosed => _closed;

  // ---------------------------------------------------------------------------
  // High-level operations
  // ---------------------------------------------------------------------------

  /// Negotiates the protocol version and reads device information. Sent first
  /// so the companion uses the V3 message formats for everything that follows.
  Future<MeshCoreDeviceInfo> queryDevice() async {
    final f = await _single(MeshCoreCommands.deviceQuery(), {
      MeshCoreResp.deviceInfo,
    });
    final info = MeshCoreDeviceInfo.parse(f);
    if (info == null) throw const MeshCoreException('Invalid device info');
    return deviceInfo = info;
  }

  Future<MeshCoreSelfInfo> appStart() async {
    final f = await _single(MeshCoreCommands.appStart(appName), {
      MeshCoreResp.selfInfo,
    });
    final info = MeshCoreSelfInfo.parse(f);
    if (info == null) throw const MeshCoreException('Invalid self info');
    return selfInfo = info;
  }

  /// Advances the companion clock to this computer's time when it is behind.
  /// The firmware rejects moving its clock backwards.
  Future<void> syncTime() async {
    final f = await _single(MeshCoreCommands.getDeviceTime(), {
      MeshCoreResp.currTime,
    });
    final deviceTime = parseCurrentTime(f) ?? 0;
    final now = _clock().millisecondsSinceEpoch ~/ 1000;
    if (deviceTime < now - 2) {
      await _single(MeshCoreCommands.setDeviceTime(now), {MeshCoreResp.ok});
    }
  }

  Future<List<MeshCoreContact>> getContacts() async {
    final frames = await _request(
      MeshCoreCommands.getContacts(),
      {MeshCoreResp.endOfContacts},
      partial: {MeshCoreResp.contactsStart, MeshCoreResp.contact},
      timeout: const Duration(seconds: 10),
    );
    final contacts = <MeshCoreContact>[];
    for (final f in frames) {
      if (f[0] != MeshCoreResp.contact) continue;
      final c = MeshCoreContact.parse(f);
      if (c != null) contacts.add(c);
    }
    return contacts;
  }

  Future<MeshCoreContact?> getContact(List<int> publicKey) async {
    try {
      final f = await _single(MeshCoreCommands.getContactByKey(publicKey), {
        MeshCoreResp.contact,
      });
      return MeshCoreContact.parse(f);
    } on MeshCoreException catch (e) {
      if (e.errorCode == MeshCoreErr.notFound) return null;
      rethrow;
    }
  }

  Future<void> addOrUpdateContact(MeshCoreContact contact) =>
      _single(MeshCoreCommands.addUpdateContact(contact), {MeshCoreResp.ok});

  Future<void> removeContact(List<int> publicKey) =>
      _single(MeshCoreCommands.removeContact(publicKey), {MeshCoreResp.ok});

  Future<void> shareContact(List<int> publicKey) =>
      _single(MeshCoreCommands.shareContact(publicKey), {MeshCoreResp.ok});

  Future<void> importContact(List<int> advert) =>
      _single(MeshCoreCommands.importContact(advert), {MeshCoreResp.ok});

  Future<void> discover(int tag) =>
      _single(MeshCoreCommands.discover(tag), {MeshCoreResp.ok});

  Future<void> setName(String name) =>
      _single(MeshCoreCommands.setName(name), {MeshCoreResp.ok});
  Future<void> setRadioParams(double freq, double bw, int sf, int cr) =>
      _single(
        MeshCoreCommands.radioParams(
          freq,
          bw,
          sf,
          cr,
          clientRepeat: deviceInfo?.clientRepeat,
        ),
        {MeshCoreResp.ok},
      );
  Future<void> setTxPower(int power) {
    if (power < -9 || power > (selfInfo?.maxTxPowerDbm ?? 0)) {
      throw const FormatException('Invalid TX power');
    }
    return _single(Uint8List.fromList([MeshCoreCmd.setRadioTxPower, power]), {
      MeshCoreResp.ok,
    });
  }

  Future<void> setLocation(double lat, double lon) =>
      _single(MeshCoreCommands.setLocation(lat, lon), {MeshCoreResp.ok});
  Future<void> setOtherParams(
    int telemetry,
    int location,
    int multiAcks, {
    bool? manualAddContacts,
  }) => _single(
    MeshCoreCommands.otherParams(
      telemetry,
      location,
      multiAcks,
      manualAddContacts:
          manualAddContacts ?? selfInfo?.manualAddContacts ?? true,
    ),
    {MeshCoreResp.ok},
  );
  Future<void> setPathHashMode(int mode) =>
      _single(MeshCoreCommands.pathHashMode(mode), {MeshCoreResp.ok});
  Future<int> getAutoAdd() async {
    final frame = await _single(
      Uint8List.fromList([MeshCoreCmd.getAutoAddConfig]),
      {MeshCoreResp.autoAddConfig},
    );
    if (frame.length < 2) {
      throw const MeshCoreException('Invalid auto-add response');
    }
    return frame[1];
  }

  Future<void> setAutoAdd(int flags) =>
      _single(MeshCoreCommands.autoAdd(flags), {MeshCoreResp.ok});
  Future<Map<String, num>> getStats(int type) async {
    final frame = await _single(
      Uint8List.fromList([MeshCoreCmd.getStats, type]),
      {MeshCoreResp.stats},
    );
    return parseMeshCoreStats(frame, type);
  }

  Future<List<Map<String, dynamic>>> selfTelemetry() async {
    final frame = await _single(
      Uint8List.fromList([MeshCoreCmd.sendTelemetryReq, 0, 0, 0]),
      {MeshCorePush.telemetryResponse},
    );
    if (frame.length < 8 ||
        selfInfo == null ||
        bytesToHex(frame.sublist(2, 8)) !=
            bytesToHex(selfInfo!.publicKey.sublist(0, 6))) {
      throw const MeshCoreException('Invalid companion telemetry identity');
    }
    return parseMeshCoreTelemetry(Uint8List.sublistView(frame, 8));
  }

  Future<void> reboot() async {
    await _request(
      Uint8List.fromList([MeshCoreCmd.reboot, ...'reboot'.codeUnits]),
      {MeshCoreResp.ok},
    );
  }

  Future<bool?> getGpsEnabled() async {
    Uint8List frame;
    try {
      frame = await _single(Uint8List.fromList([MeshCoreCmd.getCustomVars]), {
        MeshCoreResp.customVars,
      });
    } on MeshCoreException catch (e) {
      if (e.errorCode == MeshCoreErr.unsupportedCmd) return null;
      rethrow;
    }
    final end = frame.indexOf(0, 1);
    final text = utf8.decode(frame.sublist(1, end < 0 ? frame.length : end));
    for (final pair in text.split(',')) {
      final fields = pair.trim().split(':');
      if (fields.first == 'gps') {
        if (fields.length != 2 || !['0', '1'].contains(fields[1])) {
          throw const FormatException('Invalid GPS variable');
        }
        return fields[1] == '1';
      }
    }
    return null;
  }

  Future<void> setGpsEnabled(bool enabled) => _single(
    Uint8List.fromList([
      MeshCoreCmd.setCustomVar,
      ...'gps=${enabled ? 1 : 0}'.codeUnits,
      0,
    ]),
    {MeshCoreResp.ok},
  );

  /// Clears the stored route so the next direct message is flooded.
  Future<void> resetPath(List<int> publicKey) =>
      _single(MeshCoreCommands.resetPath(publicKey), {MeshCoreResp.ok});

  /// Reads every channel slot. Empty slots are included so callers can find a
  /// free one.
  Future<List<MeshCoreChannel>> getChannels() async {
    final max = deviceInfo?.maxChannels ?? 0;
    final channels = <MeshCoreChannel>[];
    for (var i = 0; i < (max > 0 ? max : 255); i++) {
      final channel = await getChannel(i);
      if (channel == null) break;
      channels.add(channel);
    }
    return channels;
  }

  Future<MeshCoreChannel?> getChannel(int index) async {
    try {
      final f = await _single(MeshCoreCommands.getChannel(index), {
        MeshCoreResp.channelInfo,
      });
      return MeshCoreChannel.parse(f);
    } on MeshCoreException catch (e) {
      if (e.errorCode == MeshCoreErr.notFound) return null;
      rethrow;
    }
  }

  Future<void> setChannel(int index, String name, List<int> secret) => _single(
    MeshCoreCommands.setChannel(index, name, secret),
    {MeshCoreResp.ok},
  );

  Future<MeshCoreDefaultFloodScope?> getDefaultFloodScope() async {
    final frame = await _single(MeshCoreCommands.getDefaultFloodScope(), {
      MeshCoreResp.defaultFloodScope,
    });
    final scope = MeshCoreDefaultFloodScope.parse(frame);
    if (frame.length > 1 && scope == null) {
      throw const MeshCoreException('Invalid default flood scope response');
    }
    return scope;
  }

  Future<void> setDefaultFloodScope(String? name) =>
      _single(MeshCoreCommands.setDefaultFloodScope(name), {MeshCoreResp.ok});

  Future<MeshCoreSentInfo> sendText(
    List<int> publicKey,
    String text, {
    required int timestamp,
    int attempt = 0,
  }) async {
    final f = await _single(
      MeshCoreCommands.sendText(
        publicKey,
        text,
        timestamp: timestamp,
        attempt: attempt,
      ),
      {MeshCoreResp.sent},
    );
    final info = MeshCoreSentInfo.parse(f);
    if (info == null) throw const MeshCoreException('Invalid send reply');
    return info;
  }

  /// Sends a channel message with an optional temporary flood scope.
  ///
  /// The set, send, and clear commands run as one queue entry so no other
  /// radio command can inherit the temporary scope.
  Future<void> sendChannelText(
    int channelIndex,
    String text, {
    required int timestamp,
    List<int>? floodScopeKey,
    bool unscoped = false,
  }) {
    final sendFrame = MeshCoreCommands.sendChannelText(
      channelIndex,
      text,
      timestamp: timestamp,
    );
    if (floodScopeKey == null && !unscoped) {
      return _single(sendFrame, {MeshCoreResp.ok, MeshCoreResp.sent});
    }
    final setFrame = MeshCoreCommands.setFloodScopeKey(
      floodScopeKey,
      unscoped: unscoped,
    );
    final clearFrame = MeshCoreCommands.setFloodScopeKey(null);
    return _requestSequence(
      [setFrame, sendFrame, clearFrame],
      [
        {MeshCoreResp.ok},
        {MeshCoreResp.ok, MeshCoreResp.sent},
        {MeshCoreResp.ok},
      ],
      cleanupIndex: 2,
    ).then((_) {});
  }

  Future<MeshCoreBattery?> getBattery() async {
    final f = await _single(MeshCoreCommands.getBattery(), {
      MeshCoreResp.battAndStorage,
    });
    return MeshCoreBattery.parse(f);
  }

  Future<void> sendAdvert({bool flood = true}) =>
      _single(MeshCoreCommands.sendSelfAdvert(flood: flood), {MeshCoreResp.ok});

  /// Pulls every queued message from the companion. Concurrent calls coalesce
  /// into one more pass so a message-waiting push is never missed.
  Future<void> drainMessages() async {
    if (_draining) {
      _drainAgain = true;
      return;
    }
    _draining = true;
    try {
      do {
        _drainAgain = false;
        for (var i = 0; i < 256 && !_closed; i++) {
          final f = await _single(MeshCoreCommands.syncNextMessage(), {
            MeshCoreResp.noMoreMessages,
            MeshCoreResp.contactMsgRecv,
            MeshCoreResp.channelMsgRecv,
            MeshCoreResp.contactMsgRecvV3,
            MeshCoreResp.channelMsgRecvV3,
            MeshCoreResp.channelDataRecv,
          });
          if (f[0] == MeshCoreResp.noMoreMessages) break;
          _emitMessage(f);
        }
      } while (_drainAgain && !_closed);
    } finally {
      _draining = false;
    }
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _failAll(const MeshCoreException('Connection closed'));
    await _frameSub.cancel();
    await _disconnectSub.cancel();
    await _transport.close();
    await _events.close();
  }

  // ---------------------------------------------------------------------------
  // Command queue
  // ---------------------------------------------------------------------------

  Future<Uint8List> _single(Uint8List frame, Set<int> done) async {
    final frames = await _request(frame, done);
    return frames.last;
  }

  Future<List<Uint8List>> _request(
    Uint8List frame,
    Set<int> done, {
    Set<int> partial = const {},
    Duration? timeout,
  }) {
    if (_closed) {
      return Future.error(const MeshCoreException('Not connected'));
    }
    final cmd = _PendingCommand(
      frame,
      done,
      partial,
      timeout ?? commandTimeout,
    );
    _queue.add(cmd);
    _pump();
    return cmd.completer.future;
  }

  Future<List<Uint8List>> _requestSequence(
    List<Uint8List> frames,
    List<Set<int>> doneCodes, {
    required int cleanupIndex,
  }) {
    if (_closed) {
      return Future.error(const MeshCoreException('Not connected'));
    }
    if (frames.length != doneCodes.length ||
        cleanupIndex < 0 ||
        cleanupIndex >= frames.length) {
      throw ArgumentError('Invalid command sequence');
    }
    final cmd = _PendingCommand.sequence(
      frames,
      doneCodes,
      commandTimeout,
      cleanupIndex: cleanupIndex,
    );
    _queue.add(cmd);
    _pump();
    return cmd.completer.future;
  }

  void _pump() {
    if (_current != null || _queue.isEmpty || _closed) return;
    final cmd = _current = _queue.removeAt(0);
    _sendCurrent(cmd);
  }

  void _sendCurrent(_PendingCommand cmd) {
    _armTimer(cmd);
    _transport.sendFrame(cmd.frame).catchError((Object e) {
      _advance(cmd, error: MeshCoreException('Write failed: $e'));
    });
  }

  void _armTimer(_PendingCommand cmd) {
    cmd.timer?.cancel();
    cmd.timer = Timer(cmd.timeout, () {
      _advance(
        cmd,
        error: MeshCoreException(
          'Timed out waiting for reply to command ${cmd.frame[0]}',
        ),
      );
    });
  }

  void _advance(_PendingCommand cmd, {Object? error}) {
    if (!identical(_current, cmd)) return;
    if (error != null) {
      final cleanupIndex = cmd.cleanupIndex;
      if (cleanupIndex != null && cmd.sequenceIndex < cleanupIndex) {
        cmd.deferredError ??= error;
        cmd.sequenceIndex = cleanupIndex;
        _sendCurrent(cmd);
        return;
      }
      _finish(cmd, error: error);
      return;
    }
    if (cmd.sequenceIndex + 1 < cmd.sequence.length) {
      cmd.sequenceIndex++;
      _sendCurrent(cmd);
      return;
    }
    _finish(cmd, error: cmd.deferredError);
  }

  void _finish(_PendingCommand cmd, {Object? error}) {
    if (!identical(_current, cmd)) return;
    cmd.timer?.cancel();
    _current = null;
    if (!cmd.completer.isCompleted) {
      if (error != null) {
        cmd.completer.completeError(error);
      } else {
        cmd.completer.complete(cmd.frames);
      }
    }
    _pump();
  }

  void _failAll(Object error) {
    final pending = [?_current, ..._queue];
    _current = null;
    _queue.clear();
    for (final cmd in pending) {
      cmd.timer?.cancel();
      if (!cmd.completer.isCompleted) cmd.completer.completeError(error);
    }
  }

  // ---------------------------------------------------------------------------
  // Inbound frames
  // ---------------------------------------------------------------------------

  void _onFrame(Uint8List f) {
    if (f.isEmpty || _closed) return;
    final code = f[0];
    final telemetryReply =
        code == MeshCorePush.telemetryResponse &&
        _current?.frame[0] == MeshCoreCmd.sendTelemetryReq &&
        (f.length < 8 ||
            (selfInfo != null &&
                bytesToHex(f.sublist(2, 8)) ==
                    bytesToHex(selfInfo!.publicKey.sublist(0, 6))));
    if (MeshCorePush.isPush(code) && !telemetryReply) {
      _handlePush(f);
      return;
    }

    final cmd = _current;
    if (cmd != null) {
      if (code == MeshCoreResp.err) {
        final err = parseErrorCode(f);
        _advance(
          cmd,
          error: MeshCoreException(
            'Radio rejected command ${cmd.frame[0]}: '
            '${MeshCoreErr.describe(err)}',
            errorCode: err,
          ),
        );
        return;
      }
      if (code == MeshCoreResp.disabled) {
        _advance(cmd, error: const MeshCoreException('Command disabled'));
        return;
      }
      if (cmd.doneCodes.contains(code)) {
        cmd.frames.add(f);
        _advance(cmd);
        return;
      }
      if (cmd.partialCodes.contains(code)) {
        cmd.frames.add(f);
        _armTimer(cmd);
        return;
      }
    }

    // An unsolicited message frame (e.g. from an older firmware pushing
    // directly) is still delivered rather than dropped.
    if (MeshCoreResp.isMessage(code) || code == MeshCoreResp.channelDataRecv) {
      _emitMessage(f);
    }
  }

  void _emitMessage(Uint8List f) {
    if (f.isNotEmpty && f[0] == MeshCoreResp.channelDataRecv) {
      _add(MeshCoreFrameEvent(f));
      return;
    }
    final msg = MeshCoreIncomingMessage.parse(f);
    if (msg != null) _add(MeshCoreMessageEvent(msg));
  }

  void _handlePush(Uint8List f) {
    switch (f[0]) {
      case MeshCorePush.controlData:
        final response = MeshCoreDiscovery.parse(f);
        if (response != null) _add(MeshCoreDiscoveryEvent(response));
      case MeshCorePush.msgWaiting:
        unawaited(
          drainMessages().catchError((Object e) {
            _add(MeshCoreErrorEvent('Unable to sync messages: $e'));
          }),
        );
      case MeshCorePush.logRxData:
        _add(MeshCoreFrameEvent(f));
      case MeshCorePush.newAdvert:
        final c = MeshCoreContact.parse(f);
        if (c != null) _add(MeshCoreContactEvent(c, true));
      case MeshCorePush.advert:
      case MeshCorePush.pathUpdated:
        final key = parsePushPublicKey(f);
        if (key != null) unawaited(_refreshContact(key));
      case MeshCorePush.sendConfirmed:
        final c = MeshCoreSendConfirmed.parse(f);
        if (c != null) _add(MeshCoreSendConfirmedEvent(c));
      case MeshCorePush.contactDeleted:
        final key = parsePushPublicKey(f);
        if (key != null) _add(MeshCoreContactDeletedEvent(key));
      case MeshCorePush.contactsFull:
        _add(const MeshCoreContactsFullEvent());
    }
  }

  Future<void> _refreshContact(Uint8List key) async {
    try {
      final c = await getContact(key);
      if (c != null) _add(MeshCoreContactEvent(c, false));
    } catch (_) {
      // Best effort; the contact list is refreshed again on reconnect.
    }
  }

  void _onDisconnected() {
    if (_closed) return;
    final command = _current;
    if (command != null && command.frame[0] == MeshCoreCmd.reboot) {
      _current = null;
      command.timer?.cancel();
      command.completer.complete([]);
    }
    _failAll(const MeshCoreException('Disconnected'));
    _add(const MeshCoreDisconnectedEvent());
  }

  void _add(MeshCoreEvent e) {
    if (!_events.isClosed) _events.add(e);
  }
}
