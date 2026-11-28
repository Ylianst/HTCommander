/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0

End-to-end simulation of a Benshi UV-Pro firmware update.

`SimulatedUvProRadio` re-implements the radio's side of the GAIA VM firmware
protocol so that the real [FirmwareUpdater] state machine can be driven exactly
as it would drive a physical radio. The response sequence mirrors the captured
btsnoop log in `src/tools/btsnoop_decoder/btsnoop_hci_firmware_upgrade.log`
(the firmware update from 9.0.0 to 9.0.3 on a real UV-Pro):

  Phase 1 (transfer):
    VM_CONNECT              -> reply(success)
    REGISTER_BT_NOTIFICATION(0x12) -> reply(success)
    UPDATE_SYNC_REQ         -> reply(success), UPDATE_SYNC_CFM(update_state=0)
    UPDATE_START_REQ        -> reply(success), UPDATE_START_CFM(code=OK)
    UPDATE_START_DATA_REQ   -> reply(success), UPDATE_DATA_BYTES_REQ(n)
    UPDATE_DATA (xN)        -> reply(success), UPDATE_DATA_BYTES_REQ(n) ...
    UPDATE_IS_VALIDATION..  -> reply(success), UPDATE_TRANSFER_COMPLETE_IND
    UPDATE_TRANSFER_COMP..  -> reply(success)  [radio reboots]

  Phase 2 (confirm, on the post-reboot connection):
    VM_CONNECT              -> reply(success)
    REGISTER_BT_NOTIFICATION(0x12) -> reply(success)
    UPDATE_SYNC_REQ         -> reply(success), UPDATE_SYNC_CFM(update_state=3)
    UPDATE_START_REQ        -> reply(success), UPDATE_START_CFM(code=OK)
    UPDATE_IN_PROGRESS_RES  -> reply(success), UPDATE_COMPLETE_IND
    CANCEL_BT_NOTIFICATION(0x12) -> reply(success)
    VM_DISCONNECT           -> reply(success)
*/

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/radio/firmware_updater.dart';
import 'package:htcommander/radio/firmware_vm_protocol.dart';
import 'package:htcommander/radio/gaia_protocol.dart';
import 'package:htcommander/radio/radio.dart';
import 'package:htcommander/radio/radio_transport.dart';
import 'package:htcommander/radio/utils.dart';
import 'package:htcommander/services/firmware_service.dart';

/// A software model of a real UV-Pro radio's firmware-update endpoint.
///
/// It consumes the `VM_CONNECT` / `VM_CONTROL` / `VM_DISCONNECT` commands the
/// [FirmwareUpdater] sends and answers with the same VMU packets the physical
/// radio produced in the captured session, so a full update can be exercised
/// with no hardware.
class SimulatedUvProRadio implements FirmwareRadio {
  SimulatedUvProRadio({
    required this.firmwareSize,
    this.chunkSize = 4096,
    this.phase2StartCfmCode = UpdateStartCfmCode.ok,
    this.injectErrorAfterBytes,
    this.rebooted = false,
    this.requiresNotificationRegistration = false,
    this.notificationReplyStatus = 0,
    this.validationCfmBodies = const [],
    this.validationError = false,
    this.validationSilent = false,
  });

  /// Total size of the firmware image the radio expects to receive.
  final int firmwareSize;

  /// Number of bytes the radio asks for in each `UPDATE_DATA_BYTES_REQ`.
  final int chunkSize;

  /// `cfm_code` the radio returns in the Phase 2 (post-reboot)
  /// `UPDATE_START_CFM`. The real UV-Pro returns [UpdateStartCfmCode.ok].
  final UpdateStartCfmCode phase2StartCfmCode;

  /// When set, the radio answers with `UPDATE_ERROR` once it has received at
  /// least this many firmware bytes (used to exercise the abort path).
  final int? injectErrorAfterBytes;

  final bool requiresNotificationRegistration;
  final int notificationReplyStatus;
  final List<List<int>> validationCfmBodies;
  final bool validationError;
  final bool validationSilent;
  bool notificationsRegistered = false;
  int validationRequests = 0;

  final StreamController<RadioVmEvent> _controller =
      StreamController<RadioVmEvent>.broadcast();

  /// Every firmware byte the radio received, in order.
  final List<int> receivedFirmware = [];

  /// Human-readable log of the app->radio commands, for assertions.
  final List<String> commandLog = [];

  bool rebooted;

  bool updateCompleted = false;
  bool sawFinalChunk = false;
  bool abortRequested = false;
  Uint8List? lastMd5Tail;

  int get received => receivedFirmware.length;

  @override
  Stream<RadioVmEvent> get vmEvents => _controller.stream;

  @override
  void sendVmCommand(RadioExtendedCommand cmd, [Uint8List? body]) {
    switch (cmd) {
      case RadioExtendedCommand.vmConnect:
        commandLog.add('VM_CONNECT');
        _emitReply(cmd);
        break;
      case RadioExtendedCommand.vmDisconnect:
        commandLog.add('VM_DISCONNECT');
        _emitReply(cmd);
        break;
      case RadioExtendedCommand.registerBtNotification:
      case RadioExtendedCommand.cancelBtNotification:
        if (body == null ||
            body.length != 1 ||
            body[0] != BtEventType.vmuPacket) {
          throw StateError('Expected notification type 0x12');
        }
        commandLog.add(
          cmd == RadioExtendedCommand.registerBtNotification
              ? 'REGISTER_BT_NOTIFICATION'
              : 'CANCEL_BT_NOTIFICATION',
        );
        if (notificationReplyStatus == 0) {
          notificationsRegistered =
              cmd == RadioExtendedCommand.registerBtNotification;
        }
        _controller.add(RadioVmEvent.replyTo(cmd, notificationReplyStatus));
        break;
      case RadioExtendedCommand.vmControl:
        _handleVmControl(body ?? Uint8List(0));
        break;
      default:
        break;
    }
  }

  void _handleVmControl(Uint8List payload) {
    // VM_CONTROL payload: [type(1), n_bytes(2 BE), inner...].
    final type = VmControlType.values.firstWhere(
      (t) => t.value == (payload.isNotEmpty ? payload[0] : -1),
      orElse: () => VmControlType.updateAbortReq,
    );
    final n = RadioUtils.getShort(payload, 1);
    final inner = Uint8List.fromList(payload.sublist(3, 3 + n));

    // Every VM_CONTROL is acknowledged with a status byte before the VMU reply.
    _emitReply(RadioExtendedCommand.vmControl);

    switch (type) {
      case VmControlType.updateSyncReq:
        commandLog.add('UPDATE_SYNC_REQ');
        lastMd5Tail = inner;
        _emitVmu(VmuPacketType.updateSyncCfm, [
          rebooted ? 3 : 0, // update_state
          ...inner, // md5 tail echoed back
          0x03, // trailing byte seen in the capture
        ]);
        break;
      case VmControlType.updateStartReq:
        commandLog.add('UPDATE_START_REQ');
        final code = rebooted ? phase2StartCfmCode : UpdateStartCfmCode.ok;
        _emitVmu(VmuPacketType.updateStartCfm, [code.value, 0x06, 0x66]);
        break;
      case VmControlType.updateStartDataReq:
        commandLog.add('UPDATE_START_DATA_REQ');
        _requestNextChunk();
        break;
      case VmControlType.updateData:
        final isFinal = inner.isNotEmpty && inner[0] == 1;
        receivedFirmware.addAll(inner.sublist(1));
        if (isFinal) sawFinalChunk = true;
        if (injectErrorAfterBytes != null &&
            received >= injectErrorAfterBytes!) {
          _emitVmu(VmuPacketType.updateError, [
            0x00,
            UpdateError.batteryLow.value,
          ]);
          break;
        }
        if (received < firmwareSize) _requestNextChunk();
        break;
      case VmControlType.updateIsValidationDoneReq:
        commandLog.add('UPDATE_IS_VALIDATION_DONE_REQ');
        validationRequests++;
        if (validationSilent) break;
        if (validationError) {
          _emitVmu(VmuPacketType.updateError, [
            0,
            UpdateError.batteryLow.value,
          ]);
        } else if (validationRequests <= validationCfmBodies.length) {
          _emitVmu(
            VmuPacketType.updateIsValidationDoneCfm,
            validationCfmBodies[validationRequests - 1],
          );
        } else {
          _emitVmu(VmuPacketType.updateTransferCompleteInd, const []);
        }
        break;
      case VmControlType.updateTransferCompleteRes:
        commandLog.add('UPDATE_TRANSFER_COMPLETE_RES');
        rebooted = true; // the radio reboots into the trial image
        notificationsRegistered = false;
        break;
      case VmControlType.updateInProgressRes:
        commandLog.add('UPDATE_IN_PROGRESS_RES');
        updateCompleted = true;
        _emitVmu(VmuPacketType.updateCompleteInd, const []);
        break;
      case VmControlType.updateAbortReq:
        commandLog.add('UPDATE_ABORT_REQ');
        abortRequested = true;
        _emitVmu(VmuPacketType.updateAbortCfm, const []);
        break;
      default:
        break;
    }
  }

  void _requestNextChunk() {
    final remaining = firmwareSize - received;
    if (remaining <= 0) return;
    final n = remaining < chunkSize ? remaining : chunkSize;
    final body = Uint8List(8);
    RadioUtils.setInt(body, 0, n); // n_bytes_requested
    RadioUtils.setInt(body, 4, 0); // n_bytes_skip
    _emitVmu(VmuPacketType.updateDataBytesReq, body);
  }

  void _emitReply(RadioExtendedCommand cmd) {
    _controller.add(RadioVmEvent.replyTo(cmd, 0));
  }

  /// Builds a full `BT_EVENT_NOTIFICATION` VMU payload and pushes it through the
  /// same parser the radio uses, so the event surfaced to the updater is
  /// byte-for-byte what a physical radio would produce.
  void _emitVmu(VmuPacketType type, List<int> body) {
    if (requiresNotificationRegistration && !notificationsRegistered) return;
    final payload = Uint8List(4 + body.length);
    payload[0] = BtEventType.vmuPacket;
    payload[1] = type.value & 0xFF;
    RadioUtils.setShort(payload, 2, body.length);
    payload.setRange(4, 4 + body.length, body);
    final vmu = VmuPacket.fromBtEventPayload(payload)!;
    _controller.add(RadioVmEvent.vmuPacket(vmu));
  }

  void dispose() => _controller.close();
}

/// A deterministic firmware image of [size] bytes.
Uint8List _fakeFirmware(int size) {
  final data = Uint8List(size);
  for (var i = 0; i < size; i++) {
    data[i] = (i * 31 + 7) & 0xFF;
  }
  return data;
}

class _FirmwareParserTransport extends MockRadioTransport {
  @override
  Future<void> disconnect() async {}
}

void main() {
  test(
    'radio parser forwards notification replies and captured VMU packets',
    () async {
      final transport = _FirmwareParserTransport();
      final radio = Radio(deviceId: 9700, macAddress: 'test');
      await radio.connect(transport);
      final events = <RadioVmEvent>[];
      final subscription = radio.vmEvents.listen(events.add);
      addTearDown(() async {
        await subscription.cancel();
        radio.dispose();
        await transport.dispose();
      });

      for (final frame in [
        'FF010002000AC0010012',
        'FF010002000AC0010112',
        'FF010002000AC0020012',
        'FF010001000A400112', // Not a reply.
        'FF01000A000A40031214000600B244834A03',
      ]) {
        transport.simulateReceive(RadioUtils.hexStringToByteArray(frame)!);
        await Future<void>.delayed(Duration.zero);
      }

      expect(events, hasLength(4));
      expect(events[0].reply, RadioExtendedCommand.registerBtNotification);
      expect(events[0].replyStatus, 0);
      expect(events[1].reply, RadioExtendedCommand.registerBtNotification);
      expect(events[1].replyStatus, 1);
      expect(events[2].reply, RadioExtendedCommand.cancelBtNotification);
      expect(events[2].replyStatus, 0);
      expect(events[3].vmu!.type, VmuPacketType.updateSyncCfm);
      expect(events[3].vmu!.body, [0, 0xB2, 0x44, 0x83, 0x4A, 3]);
    },
  );

  group('Firmware update simulation (UV-Pro)', () {
    testWidgets(
      'registers VMU notifications in both phases and cancels at end',
      (tester) async {
        final bundle = FirmwareBundle(_fakeFirmware(2048));
        final radio = SimulatedUvProRadio(
          firmwareSize: bundle.size,
          requiresNotificationRegistration: true,
        );
        addTearDown(radio.dispose);

        final transfer = expectLater(
          FirmwareUpdater(radio, bundle).transfer(),
          completes,
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 30));
        await transfer;
        expect(radio.notificationsRegistered, isFalse);

        final confirm = expectLater(
          FirmwareUpdater.confirm(radio, bundle),
          completes,
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 30));
        await confirm;
        expect(radio.receivedFirmware, equals(bundle.data));
        expect(radio.updateCompleted, isTrue);
        expect(radio.notificationsRegistered, isFalse);
        expect(radio.commandLog, [
          'VM_CONNECT',
          'REGISTER_BT_NOTIFICATION',
          'UPDATE_SYNC_REQ',
          'UPDATE_START_REQ',
          'UPDATE_START_DATA_REQ',
          'UPDATE_IS_VALIDATION_DONE_REQ',
          'UPDATE_TRANSFER_COMPLETE_RES',
          'VM_CONNECT',
          'REGISTER_BT_NOTIFICATION',
          'UPDATE_SYNC_REQ',
          'UPDATE_START_REQ',
          'UPDATE_IN_PROGRESS_RES',
          'CANCEL_BT_NOTIFICATION',
          'VM_DISCONNECT',
        ]);
      },
    );

    testWidgets(
      'repeats validation requests after the big-endian millisecond delay',
      (tester) async {
        final bundle = FirmwareBundle(_fakeFirmware(1024));
        final radio = SimulatedUvProRadio(
          firmwareSize: bundle.size,
          validationCfmBodies: const [
            [0x01, 0x2C],
            [],
            [0, 0],
          ],
        );
        addTearDown(radio.dispose);
        final transfer = expectLater(
          FirmwareUpdater(radio, bundle).transfer(),
          completes,
        );

        await tester.pump();
        expect(radio.rebooted, isFalse);
        expect(radio.validationRequests, 1);
        await tester.pump(const Duration(milliseconds: 299));
        expect(radio.validationRequests, 1);
        await tester.pump(const Duration(milliseconds: 1));
        await tester.pump();
        await transfer;
        expect(radio.validationRequests, 4);
        expect(radio.receivedFirmware, equals(bundle.data));
        expect(radio.rebooted, isTrue);
      },
    );

    test('rejected notification registration fails before sync', () async {
      final bundle = FirmwareBundle(_fakeFirmware(1024));
      final radio = SimulatedUvProRadio(
        firmwareSize: bundle.size,
        notificationReplyStatus: 1,
      );
      addTearDown(radio.dispose);
      await expectLater(
        FirmwareUpdater(radio, bundle).transfer(),
        throwsA(
          isA<FirmwareUpdateException>().having(
            (e) => e.message,
            'message',
            contains('registerBtNotification rejected'),
          ),
        ),
      );
      expect(radio.commandLog, isNot(contains('UPDATE_SYNC_REQ')));
      expect(radio.abortRequested, isTrue);
    });

    test(
      'validation errors and truncated delays abort without committing',
      () async {
        final bundle = FirmwareBundle(_fakeFirmware(1024));
        for (final radio in [
          SimulatedUvProRadio(firmwareSize: bundle.size, validationError: true),
          SimulatedUvProRadio(
            firmwareSize: bundle.size,
            validationCfmBodies: const [
              [1],
            ],
          ),
        ]) {
          addTearDown(radio.dispose);
          await expectLater(
            FirmwareUpdater(radio, bundle).transfer(),
            throwsA(isA<FirmwareUpdateException>()),
          );
          expect(radio.abortRequested, isTrue);
          expect(radio.rebooted, isFalse);
        }
      },
    );

    testWidgets('silent validation times out and aborts without committing', (
      tester,
    ) async {
      final bundle = FirmwareBundle(_fakeFirmware(1024));
      final radio = SimulatedUvProRadio(
        firmwareSize: bundle.size,
        validationSilent: true,
      );
      addTearDown(radio.dispose);
      final transfer = expectLater(
        FirmwareUpdater(radio, bundle).transfer(),
        throwsA(
          isA<FirmwareUpdateException>().having(
            (e) => e.message,
            'message',
            contains('Timed out'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 120));
      await transfer;
      expect(radio.abortRequested, isTrue);
      expect(radio.rebooted, isFalse);
    });

    test('Phase 1 transfers the whole image and reboots the radio', () async {
      final bundle = FirmwareBundle(_fakeFirmware(9000));
      final radio = SimulatedUvProRadio(
        firmwareSize: bundle.size,
        chunkSize: 512,
      );
      addTearDown(radio.dispose);

      final updater = FirmwareUpdater(radio, bundle);
      await updater.transfer();

      // The radio received exactly the firmware image, in order.
      expect(
        Uint8List.fromList(radio.receivedFirmware),
        equals(bundle.data),
        reason: 'the radio must receive the full image byte-for-byte',
      );
      expect(
        radio.sawFinalChunk,
        isTrue,
        reason: 'the last chunk must carry the is_final flag',
      );
      expect(
        radio.rebooted,
        isTrue,
        reason: 'transfer must end with UPDATE_TRANSFER_COMPLETE_RES',
      );
      // The sync must carry the last 4 bytes of the image MD5.
      expect(radio.lastMd5Tail, equals(bundle.md5Tail));
    });

    test('Phase 2 confirm finalises the update after reboot', () async {
      final bundle = FirmwareBundle(_fakeFirmware(2048));
      final radio = SimulatedUvProRadio(
        firmwareSize: bundle.size,
        rebooted: true, // simulate a radio that already applied the trial image
      );
      addTearDown(radio.dispose);

      await FirmwareUpdater.confirm(radio, bundle);

      expect(radio.updateCompleted, isTrue);
      expect(radio.commandLog, contains('UPDATE_IN_PROGRESS_RES'));
      expect(radio.commandLog, contains('VM_DISCONNECT'));
    });

    test('full update: transfer then confirm on the same radio', () async {
      final bundle = FirmwareBundle(_fakeFirmware(20000));
      final radio = SimulatedUvProRadio(
        firmwareSize: bundle.size,
        chunkSize: 1024,
      );
      addTearDown(radio.dispose);

      final flashProgress = <int>[];
      final updater = FirmwareUpdater(
        radio,
        bundle,
        progress: (stage, done, total) {
          if (stage == 'flash') flashProgress.add(done);
        },
      );

      await updater.transfer();
      await FirmwareUpdater.confirm(radio, bundle);

      expect(Uint8List.fromList(radio.receivedFirmware), equals(bundle.data));
      expect(radio.updateCompleted, isTrue);
      // Progress must be monotonic and reach the full image size.
      expect(flashProgress, isNotEmpty);
      expect(flashProgress.last, equals(bundle.size));
      for (var i = 1; i < flashProgress.length; i++) {
        expect(flashProgress[i], greaterThan(flashProgress[i - 1]));
      }
    });

    test('device-driven chunking works for odd/small request sizes', () async {
      final bundle = FirmwareBundle(_fakeFirmware(1234));
      final radio = SimulatedUvProRadio(
        firmwareSize: bundle.size,
        chunkSize: 7, // deliberately awkward chunk size
      );
      addTearDown(radio.dispose);

      await FirmwareUpdater(radio, bundle).transfer();

      expect(Uint8List.fromList(radio.receivedFirmware), equals(bundle.data));
      expect(radio.sawFinalChunk, isTrue);
    });

    test('an UPDATE_ERROR mid-transfer aborts the update', () async {
      final bundle = FirmwareBundle(_fakeFirmware(8000));
      final radio = SimulatedUvProRadio(
        firmwareSize: bundle.size,
        chunkSize: 512,
        injectErrorAfterBytes: 1000,
      );
      addTearDown(radio.dispose);

      await expectLater(
        FirmwareUpdater(radio, bundle).transfer(),
        throwsA(isA<FirmwareUpdateException>()),
      );
      expect(
        radio.abortRequested,
        isTrue,
        reason: 'the updater must send UPDATE_ABORT_REQ on error',
      );
      expect(radio.rebooted, isFalse);
    });

    test('confirm accepts the GOTO_NEXT_STATE start code too', () async {
      final bundle = FirmwareBundle(_fakeFirmware(1024));
      final radio = SimulatedUvProRadio(
        firmwareSize: bundle.size,
        rebooted: true,
        phase2StartCfmCode: UpdateStartCfmCode.gotoNextState,
      );
      addTearDown(radio.dispose);

      await FirmwareUpdater.confirm(radio, bundle);
      expect(radio.updateCompleted, isTrue);
    });
  });
}
