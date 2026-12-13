/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;

import '../services/firmware_service.dart';
import 'firmware_vm_protocol.dart';
import 'gaia_protocol.dart';
import 'radio.dart';

/// Thrown on any firmware-update protocol error or timeout.
class FirmwareUpdateException implements Exception {
  final String message;
  const FirmwareUpdateException(this.message);
  @override
  String toString() => '固件更新异常：$message';
}

/// A pending image is preserved until the user explicitly authorises an abort.
class FirmwarePendingUpdateException extends FirmwareUpdateException {
  const FirmwarePendingUpdateException()
    : super('电台中仍有另一固件映像等待处理。');
}

class _FirmwareRetryableException extends FirmwareUpdateException {
  const _FirmwareRetryableException(super.message);
}

/// The slice of [Radio] behaviour the firmware updater relies on.
///
/// Declaring it as an interface lets the update state machine be driven against
/// a simulated radio in tests, exactly the way it drives a real [Radio].
abstract class FirmwareRadio {
  /// Stream of GAIA VM firmware-update events (VMU packets and VM command
  /// replies).
  Stream<RadioVmEvent> get vmEvents;

  /// Sends a GAIA extended (VM) command to the radio.
  void sendVmCommand(RadioExtendedCommand cmd, [Uint8List? body]);
}

/// GAIA VM firmware-delivery state machine (Layer 3).
///
/// Dart port of the `benlink` reference `firmware_updater.py`. The update is
/// split into two phases separated by a radio reboot:
///
/// **Phase 1 — [transfer]:** `VM_CONNECT → REGISTER_BT_NOTIFICATION →
/// UPDATE_SYNC_REQ → UPDATE_START_REQ →
/// UPDATE_DATA_START_REQ → [device-driven chunk loop] →
/// UPDATE_IS_VALIDATION_DONE_REQ → UPDATE_TRANSFER_COMPLETE_RES`. The radio then
/// reboots and the Bluetooth connection drops.
///
/// **Phase 2 — [confirm]** (after reconnect): `VM_CONNECT →
/// REGISTER_BT_NOTIFICATION → UPDATE_SYNC_REQ →
/// UPDATE_START_REQ (GOTO_NEXT_STATE) → UPDATE_IN_PROGRESS_RES →
/// UPDATE_COMPLETE_IND → CANCEL_BT_NOTIFICATION → VM_DISCONNECT`.
/// Radios that disconnect while committing are reconnected by
/// [confirmAfterReboot], which verifies the image and completed sync state.
class FirmwareUpdater {
  final FirmwareRadio radio;
  final FirmwareBundle bundle;
  final FirmwareProgress? progress;
  final void Function(String) log;
  bool _notificationsRegistered = false;

  FirmwareUpdater(
    this.radio,
    this.bundle, {
    this.progress,
    void Function(String)? log,
  }) : log = log ?? debugPrint;

  // Timeouts (mirroring the reference implementation).
  static const Duration _vmReplyTimeout = Duration(seconds: 15);
  static const Duration _vmuTimeout = Duration(seconds: 30);
  static const Duration _chunkTimeout = Duration(seconds: 60);
  static const Duration _validationTimeout = Duration(seconds: 120);
  static const Duration _completeTimeout = Duration(seconds: 120);

  /// `update_state` reported in UPDATE_SYNC_CFM once the radio has booted the
  /// staged trial image and is waiting to be confirmed (Phase 2).
  static const int _updateStateInProgress = 3;

  /// Phase 1: transfer the firmware image to the radio.
  ///
  /// Returns once the radio has acknowledged the complete transfer
  /// (`UPDATE_TRANSFER_COMPLETE_RES` sent). Shortly afterwards the radio reboots
  /// and the Bluetooth connection drops. The caller should then disconnect,
  /// wait for the radio to reboot, reconnect, and call [confirm].
  /// If the same image is already staged, skips retransmission so the caller
  /// can resume confirmation safely.
  Future<void> transfer() async {
    final fw = bundle.data;
    final total = fw.length;
    final inbox = _VmEventInbox(radio.vmEvents);
    var transferring = false;
    var rebooting = false;

    try {
      // Phase 1a: handshake.
      await _vmConnect(inbox);
      final syncCfm = await _sync(inbox);
      if (syncCfm.syncUpdateState == 2 ||
          syncCfm.syncUpdateState == _updateStateInProgress ||
          syncCfm.syncUpdateState == 5) {
        log(
          '匹配的固件映像已暂存（状态 ${syncCfm.syncUpdateState}），继续确认。',
        );
        return;
      }

      final cfmCode = await _start(inbox);
      if (cfmCode == UpdateStartCfmCode.gotoNextState) {
        throw const FirmwareUpdateException(
          '传输前 UPDATE_START_CFM 返回 GOTO_NEXT_STATE。电台可能已处于固件更新中间状态；'
          '请重启电台后重试。如果上次传输已完成，请调用 confirm()。',
        );
      }
      if (cfmCode != UpdateStartCfmCode.ok) {
        throw FirmwareUpdateException(
          'UPDATE_START_CFM 返回了预期之外的状态：${cfmCode.name}',
        );
      }

      // Phase 1b: data transfer (device-driven chunking).
      transferring = true;
      radio.sendVmCommand(
        RadioExtendedCommand.vmControl,
        VmControl.dataStartReq(),
      );

      int offset = 0;
      while (offset < total) {
        final req = await _waitVmu(
          inbox,
          VmuPacketType.updateDataBytesReq,
          _chunkTimeout,
        );
        final n = req.bytesRequested;
        offset += req.bytesSkip; // non-zero only on resume

        final end = (offset + n) > total ? total : (offset + n);
        if (offset >= total || end <= offset) {
          throw FirmwareUpdateException(
            '电台请求从偏移 $offset 读取 $n 字节，但固件总大小只有 $total 字节。',
          );
        }
        final chunk = Uint8List.sublistView(fw, offset, end);
        final isLast = end >= total;

        radio.sendVmCommand(
          RadioExtendedCommand.vmControl,
          VmControl.data(chunk, isFinalFragment: isLast),
        );
        offset = end;
        progress?.call('flash', offset, total);
      }

      // Phase 1c: validation & transfer-complete.
      await _validate(inbox);

      // Tell the radio the transfer is complete and to commit into the trial
      // image — it will now reboot. The action byte MUST be 0x00 (commit);
      // 0x01 is abort. See VmControl.transferCompleteRes.
      radio.sendVmCommand(
        RadioExtendedCommand.vmControl,
        VmControl.transferCompleteRes(commit: true),
      );
      rebooting = true;
    } catch (_) {
      if (transferring) {
        try {
          await _abort(inbox);
        } catch (cleanupError) {
          log('中止失败的固件传输时出错：$cleanupError');
        }
      }
      rethrow;
    } finally {
      if (!rebooting) await _closeSession(inbox);
      inbox.dispose();
    }
  }

  /// Phase 2: confirm the completed update after the radio reboots.
  ///
  /// Call on a radio that has been reconnected post-reboot. Accepts OK or
  /// GOTO_NEXT_STATE after sync state 3, or an image-matched completed state 5.
  /// Use [confirmAfterReboot] for readiness retries and disconnect recovery.
  static Future<void> confirm(
    FirmwareRadio radio,
    FirmwareBundle bundle, {
    DateTime? deadline,
    void Function(String)? log,
  }) async {
    final updater = FirmwareUpdater(radio, bundle, log: log);
    final inbox = _VmEventInbox(radio.vmEvents, deadline: deadline);

    try {
      await updater._vmConnect(inbox);
      final syncCfm = await updater._sync(inbox);

      // Some VR-N76 firmware commits by dropping the link instead of emitting
      // COMPLETE_IND. Only a fresh, image-matched sync in state 5 proves success.
      if (syncCfm.syncUpdateState == 5) return;
      if (syncCfm.syncUpdateState == 2) {
        throw const _FirmwareRetryableException(
          '电台仍在应用试运行固件映像（update_state 2）。',
        );
      }
      // On a unit that applied the Phase 1 trial, the post-reboot UPDATE_SYNC_CFM
      // reports update_state = 3 (IN_PROGRESS) — the resume point that only
      // appears once the Phase 1 commit byte (0x00) actually took effect.
      if (syncCfm.syncUpdateState != _updateStateInProgress) {
        throw FirmwareUpdateException(
          '重启后的 UPDATE_SYNC_CFM 报告 update_state '
          '${syncCfm.syncUpdateState}，预期为 $_updateStateInProgress (IN_PROGRESS)。'
          '电台可能尚未提交试运行映像，或仍在重启。',
        );
      }

      // The reboot itself is proven by update_state == IN_PROGRESS above. The
      // post-reboot UPDATE_START_CFM code is only a sanity check: a real UV-Pro
      // (firmware 9.0.x) answers OK here, while the benlink reference documents
      // GOTO_NEXT_STATE. Accept either; reject only unexpected/error codes.
      final cfmCode = await updater._start(inbox);
      if (cfmCode != UpdateStartCfmCode.ok &&
          cfmCode != UpdateStartCfmCode.gotoNextState) {
        throw FirmwareUpdateException(
          '重启后的 UPDATE_START_CFM 返回 ${cfmCode.name}；预期为 OK 或 GOTO_NEXT_STATE。'
          '电台可能尚未完成重启。',
        );
      }

      // Signal that the update is in progress (finalising).
      radio.sendVmCommand(
        RadioExtendedCommand.vmControl,
        VmControl.inProgressRes(),
      );

      // Wait for the radio to confirm the update is fully applied.
      await updater._waitVmu(
        inbox,
        VmuPacketType.updateCompleteInd,
        _completeTimeout,
      );
    } finally {
      await updater._closeSession(inbox);
      inbox.dispose();
    }
  }

  /// Disconnect immediately after transfer, then allow slow radios to finish
  /// applying the image before retrying the complete reconnect/confirm sequence.
  /// A link loss alone never counts as success.
  static Future<void> confirmAfterReboot(
    FirmwareBundle bundle, {
    required Future<FirmwareRadio?> Function(Duration remaining) reconnect,
    required Future<void> Function() disconnect,
    void Function(String)? log,
    Duration rebootDelay = const Duration(seconds: 60),
    Duration timeout = const Duration(minutes: 4),
    Duration retryDelay = const Duration(seconds: 8),
  }) async {
    final writeLog = log ?? debugPrint;
    final deadline = DateTime.now().add(timeout);
    Duration remaining() => deadline.difference(DateTime.now());
    Future<void> pause(Duration delay) async {
      final budget = remaining();
      if (budget > Duration.zero) {
        await Future<void>.delayed(delay < budget ? delay : budget);
      }
    }

    await disconnect();
    await pause(rebootDelay);
    String lastError = '无法重新连接电台';
    while (remaining() > Duration.zero) {
      try {
        final radio = await reconnect(remaining());
        if (radio != null) {
          await confirm(radio, bundle, deadline: deadline, log: writeLog);
          return;
        }
        lastError = '无法重新连接电台';
      } on FirmwareUpdateException catch (error) {
        if (error is! _FirmwareRetryableException) {
          await disconnect();
          rethrow;
        }
        lastError = error.message;
      }
      writeLog('固件确认尚未就绪，稍后重试：$lastError');
      await disconnect();
      await pause(retryDelay);
    }
    throw FirmwareUpdateException(
      '在 ${timeout.inSeconds} 秒内无法确认固件更新结果。$lastError。'
      '请保持电台开机，关闭手机蓝牙后重新连接，以恢复待处理的更新。',
    );
  }

  /// Only call after explicit user consent, then reconnect before transferring.
  static Future<void> abortPending(
    FirmwareRadio radio,
    FirmwareBundle bundle, {
    void Function(String)? log,
  }) async {
    final updater = FirmwareUpdater(radio, bundle, log: log);
    final inbox = _VmEventInbox(radio.vmEvents);
    try {
      await updater._vmConnect(inbox);
      await updater._abort(inbox);
    } finally {
      await updater._closeSession(inbox);
      inbox.dispose();
    }
  }

  // ── Protocol steps ────────────────────────────────────────────────────────

  Future<void> _vmConnect(_VmEventInbox inbox) async {
    final future = inbox.take(
      (e) => e.reply == RadioExtendedCommand.vmConnect,
      _vmReplyTimeout,
      'VM_CONNECT reply',
    );
    radio.sendVmCommand(RadioExtendedCommand.vmConnect);
    final event = await future;
    if (event.replyStatus != 0) {
      if (event.replyStatus == 6) {
        throw const _FirmwareRetryableException(
          'VM_CONNECT 被拒绝（状态 6）',
        );
      }
      throw FirmwareUpdateException(
        'VM_CONNECT 被拒绝（状态 ${event.replyStatus}）',
      );
    }
    await _setVmuNotifications(inbox, enabled: true);
  }

  Future<void> _setVmuNotifications(
    _VmEventInbox inbox, {
    required bool enabled,
  }) async {
    final cmd = enabled
        ? RadioExtendedCommand.registerBtNotification
        : RadioExtendedCommand.cancelBtNotification;
    final future = inbox.take(
      (e) => e.reply == cmd,
      _vmReplyTimeout,
      '${cmd.name} reply',
    );
    radio.sendVmCommand(cmd, Uint8List.fromList([BtEventType.vmuPacket]));
    final event = await future;
    if (event.replyStatus != 0) {
      throw FirmwareUpdateException(
        '${cmd.name} 被拒绝（状态 ${event.replyStatus}）',
      );
    }
    _notificationsRegistered = enabled;
  }

  Future<void> _closeSession(_VmEventInbox inbox) async {
    if (inbox.closed) return;
    try {
      if (_notificationsRegistered) {
        await _setVmuNotifications(inbox, enabled: false);
      }
    } catch (error) {
      log('取消固件通知失败：$error');
    }
    if (inbox.closed) return;
    try {
      final reply = inbox.take(
        (event) => event.reply == RadioExtendedCommand.vmDisconnect,
        const Duration(seconds: 3),
        'VM_DISCONNECT reply',
      );
      radio.sendVmCommand(RadioExtendedCommand.vmDisconnect);
      final event = await reply;
      if (event.replyStatus != 0) {
        throw FirmwareUpdateException(
          'VM_DISCONNECT 被拒绝（${event.replyStatus}）',
        );
      }
    } catch (error) {
      log('关闭固件 VM 会话失败：$error');
    }
  }

  Future<void> _validate(_VmEventInbox inbox) async {
    final elapsed = Stopwatch()..start();
    const description = 'VMU updateTransferCompleteInd';
    while (true) {
      final remaining = _validationTimeout - elapsed.elapsed;
      if (remaining <= Duration.zero) {
        throw const FirmwareUpdateException(
          '等待 $description 超时（120 秒）',
        );
      }
      final future = _waitVmuFuture(
        inbox,
        VmuPacketType.updateTransferCompleteInd,
        remaining,
        alternativeType: VmuPacketType.updateIsValidationDoneCfm,
      );
      radio.sendVmCommand(
        RadioExtendedCommand.vmControl,
        VmControl.isValidationDoneReq(),
      );
      final vmu = await future;
      if (vmu.type == VmuPacketType.updateTransferCompleteInd) return;

      if (vmu.body.length == 1) {
        throw const FirmwareUpdateException(
          'UPDATE_IS_VALIDATION_DONE_CFM 的延迟字段不完整。',
        );
      }
      // Empty confirmations request an immediate retry; otherwise the delay
      // is an unsigned big-endian 16-bit millisecond count.
      final delay = vmu.body.isEmpty
          ? Duration.zero
          : Duration(milliseconds: (vmu.body[0] << 8) | vmu.body[1]);
      final budget = _validationTimeout - elapsed.elapsed;
      if (budget <= Duration.zero) {
        throw const FirmwareUpdateException(
          '等待 $description 超时（120 秒）',
        );
      }
      await Future<void>.delayed(delay < budget ? delay : budget);
    }
  }

  Future<VmuPacket> _sync(_VmEventInbox inbox) async {
    final future = _waitVmuFuture(
      inbox,
      VmuPacketType.updateSyncCfm,
      _vmuTimeout,
    );
    radio.sendVmCommand(
      RadioExtendedCommand.vmControl,
      VmControl.syncReq(bundle.md5Tail),
    );
    final packet = await future;
    final tail = bundle.md5Tail;
    if (packet.body.length < 6) {
      throw const FirmwareUpdateException('UPDATE_SYNC_CFM 数据不完整。');
    }
    for (var i = 0; i < tail.length; i++) {
      if (packet.body[i + 1] != tail[i]) {
        throw const FirmwareUpdateException(
          'UPDATE_SYNC_CFM 表示电台上的固件映像与当前文件不同。',
        );
      }
    }
    return packet;
  }

  Future<UpdateStartCfmCode> _start(_VmEventInbox inbox) async {
    final future = _waitVmuFuture(
      inbox,
      VmuPacketType.updateStartCfm,
      _vmuTimeout,
    );
    radio.sendVmCommand(RadioExtendedCommand.vmControl, VmControl.startReq());
    final vmu = await future;
    return vmu.startCfmCode;
  }

  Future<void> _abort(_VmEventInbox inbox) async {
    final reply = _waitVmu(inbox, VmuPacketType.updateAbortCfm, _vmuTimeout);
    radio.sendVmCommand(RadioExtendedCommand.vmControl, VmControl.abortReq());
    await reply;
  }

  /// Wait for a VMU packet of [type], sending nothing. Fails if an
  /// `UPDATE_ERROR` arrives first.
  Future<VmuPacket> _waitVmu(
    _VmEventInbox inbox,
    VmuPacketType type,
    Duration timeout,
  ) {
    return _waitVmuFuture(inbox, type, timeout);
  }

  Future<VmuPacket> _waitVmuFuture(
    _VmEventInbox inbox,
    VmuPacketType type,
    Duration timeout, {
    VmuPacketType? alternativeType,
  }) async {
    final event = await inbox.take(
      (e) =>
          e.vmu != null &&
          (e.vmu!.type == type ||
              e.vmu!.type == alternativeType ||
              e.vmu!.type == VmuPacketType.updateError),
      timeout,
      'VMU ${type.name}',
    );
    final vmu = event.vmu!;
    if (vmu.type == VmuPacketType.updateError &&
        type != VmuPacketType.updateError) {
      if (vmu.error == UpdateError.syncIsDifferent) {
        throw const FirmwarePendingUpdateException();
      }
      throw FirmwareUpdateException(
        '电台报告 UPDATE_ERROR：${vmu.error.name}',
      );
    }
    return vmu;
  }
}

/// Buffers [RadioVmEvent]s from the radio so that none are lost between the
/// discrete request/response steps of the update state machine.
class _VmEventInbox {
  final List<RadioVmEvent> _buffer = [];
  final List<_Waiter> _waiters = [];
  late final StreamSubscription<RadioVmEvent> _sub;
  final DateTime? deadline;
  bool closed = false;

  _VmEventInbox(Stream<RadioVmEvent> stream, {this.deadline}) {
    _sub = stream.listen(
      _onEvent,
      onDone: () =>
          _fail(const _FirmwareRetryableException('电台连接已断开')),
      onError: (Object error, StackTrace stack) =>
          _fail(_FirmwareRetryableException('电台连接出错：$error')),
    );
  }

  void _fail(FirmwareUpdateException error) {
    closed = true;
    for (final waiter in _waiters) {
      waiter.completer.completeError(error);
    }
    _waiters.clear();
    _buffer.clear();
  }

  void _onEvent(RadioVmEvent event) {
    for (var i = 0; i < _waiters.length; i++) {
      if (_waiters[i].matches(event)) {
        final waiter = _waiters.removeAt(i);
        waiter.completer.complete(event);
        return;
      }
    }
    _buffer.add(event);
  }

  /// Returns the next event satisfying [match], either from the buffer or by
  /// waiting up to [timeout].
  Future<RadioVmEvent> take(
    bool Function(RadioVmEvent) match,
    Duration timeout,
    String description,
  ) {
    if (closed) {
      return Future.error(
        const _FirmwareRetryableException('电台连接已断开'),
      );
    }
    final budget = deadline?.difference(DateTime.now());
    if (budget != null && budget < timeout) {
      timeout = budget > Duration.zero ? budget : Duration.zero;
    }
    for (var i = 0; i < _buffer.length; i++) {
      if (match(_buffer[i])) {
        return Future.value(_buffer.removeAt(i));
      }
    }
    final completer = Completer<RadioVmEvent>();
    final waiter = _Waiter(match, completer);
    _waiters.add(waiter);
    return completer.future.timeout(
      timeout,
      onTimeout: () {
        _waiters.remove(waiter);
        throw _FirmwareRetryableException(
          '等待 $description 超时（${timeout.inSeconds} 秒）',
        );
      },
    );
  }

  void dispose() {
    _sub.cancel();
    for (final waiter in _waiters) {
      if (!waiter.completer.isCompleted) {
        waiter.completer.completeError(
          const FirmwareUpdateException('固件更新已取消'),
        );
      }
    }
    _waiters.clear();
    _buffer.clear();
  }
}

class _Waiter {
  final bool Function(RadioVmEvent) matches;
  final Completer<RadioVmEvent> completer;
  _Waiter(this.matches, this.completer);
}
