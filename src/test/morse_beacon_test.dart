/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/handlers/morse_beacon_handler.dart';
import 'package:htcommander/radio/morse_code_engine.dart';
import 'package:htcommander/radio/radio_models.dart';
import 'package:htcommander/services/data_broker.dart';

class _Beacon {
  _Beacon(WidgetTester tester) {
    final clock = tester.binding.clock;
    final start = clock.now();
    final handler = MorseBeaconHandler(
      now: () => clock.now().difference(start),
      readTarget: (_) => MorseBeaconTarget(
        tuning: (
          region: 0,
          vfo: 0,
          configuredVfo: 0,
          channel: 2,
          rxHz: 146520000,
          txHz: txHz,
        ),
        label: 'Simplex',
        clear: clear,
        transmit: (id, pcm) {
          sends.add(id);
          lastPcm = pcm;
          return (job = Completer<ExclusiveAudioResult>()).future;
        },
        cancel: cancels.add,
      ),
    )..init();
    addTearDown(() {
      handler.dispose();
      DataBroker.reset();
    });
    _dispatch('AllowTransmit', 1, device: 0);
    _dispatch('SelectedRadioDeviceId', 101);
    _dispatch(MorseBeaconHandler.startCommand, {
      ...const MorseBeaconSettings(
        callsign: 'N0CALL/P',
        intervalMinutes: 1,
        wpm: 23,
        clearSeconds: 3,
      ).toMap(),
      'deviceId': 101,
    });
  }

  bool clear = true;
  int txHz = 146520000;
  final sends = <int>[];
  final cancels = <int>[];
  Uint8List? lastPcm;
  late Completer<ExclusiveAudioResult> job;

  Map? get state => DataBroker.getValue<Map>(1, MorseBeaconHandler.stateKey);
  Object? get phase => state?['phase'];

  void sendNow() => _dispatch(MorseBeaconHandler.sendCommand, true);
  void cancel() => _dispatch(MorseBeaconHandler.cancelCommand, true);
  void radioStatus() => _dispatch('HtStatus', {}, device: 101);

  static void _dispatch(String key, Object data, {int device = 1}) =>
      DataBroker.dispatch(deviceId: device, name: key, data: data);
}

void main() {
  testWidgets(
    'send now requires uninterrupted clear time and restarts the interval after completion',
    (tester) async {
      final beacon = _Beacon(tester);
      expect(beacon.state, {
        'phase': 'countdown',
        'label': 'Simplex',
        'seconds': 60,
      });
      beacon.sendNow();
      expect(beacon.phase, 'waiting');
      await tester.pump(const Duration(seconds: 2));
      beacon.clear = false;
      beacon.radioStatus();
      beacon.clear = true;
      beacon.radioStatus();
      await tester.pump(const Duration(milliseconds: 2999));
      expect(beacon.sends, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      expect(beacon.phase, 'sending');
      expect(beacon.sends, hasLength(1));
      expect(
        beacon.lastPcm,
        MorseCodeEngine.generateMorsePcm16('N0CALL/P', wpm: 23),
      );
      beacon.sendNow();
      await tester.pump(const Duration(seconds: 10));
      expect(beacon.sends, hasLength(1));
      beacon.job.complete(ExclusiveAudioResult.sent);
      await tester.pump();
      expect(beacon.state?['seconds'], 60);
      await tester.pump(const Duration(milliseconds: 59999));
      expect(beacon.sends, hasLength(1));
      await tester.pump(const Duration(milliseconds: 1));
      expect(beacon.sends, hasLength(2));
      beacon.cancel();
    },
  );

  testWidgets('retuning before key-up cancels the waiting beacon', (
    tester,
  ) async {
    final beacon = _Beacon(tester)..sendNow();
    await tester.pump(const Duration(milliseconds: 2999));
    beacon.txHz += 5000;
    beacon.radioStatus();
    await tester.pump(const Duration(seconds: 61));
    expect(beacon.state, isNull);
    expect(beacon.sends, isEmpty);
    expect(beacon.cancels, isEmpty);
  });

  testWidgets(
    'busy audio retries after a new clear period; cancel owns only its current job',
    (tester) async {
      final beacon = _Beacon(tester);
      await tester.pump(const Duration(seconds: 3));
      beacon.sendNow();
      beacon.job.complete(ExclusiveAudioResult.busy);
      await tester.pump();
      expect(beacon.phase, 'waiting');
      await tester.pump(const Duration(milliseconds: 2999));
      expect(beacon.sends, hasLength(1));
      await tester.pump(const Duration(milliseconds: 1));
      expect(beacon.sends, hasLength(2));
      beacon.cancel();
      expect(beacon.cancels, [beacon.sends.last]);
      beacon.job.complete(ExclusiveAudioResult.cancelled);
      await tester.pump(const Duration(minutes: 2));
      expect(beacon.state, isNull);
      expect(beacon.sends, hasLength(2));
    },
  );

  group('transmitChannel', () {
    // Settings: channel A = 3, channel B = 7 (APRS).
    final settings = RadioSettings.fromBytes(Uint8List(16)..[5] = 0x37);
    RadioHtStatus status(RadioChannelType vfo, int currChId) =>
        RadioHtStatus.fromBytes(
          Uint8List(9)
            ..[5] = 0x80 | (vfo.index << 2)
            ..[6] = currChId << 4,
        );

    test('dual watch uses the selected VFO, not the last RX channel', () {
      expect(
        MorseBeaconHandler.transmitChannel(
          status(RadioChannelType.a, 7),
          settings,
        ),
        (3, null),
      );
      expect(
        MorseBeaconHandler.transmitChannel(
          status(RadioChannelType.b, 3),
          settings,
        ),
        (7, null),
      );
      expect(
        MorseBeaconHandler.transmitChannel(
          status(RadioChannelType.c, 3),
          settings,
        ).$1,
        isNull,
      );
    });

    test('single-channel mode requires currChId to confirm channel A', () {
      expect(
        MorseBeaconHandler.transmitChannel(
          status(RadioChannelType.off, 3),
          settings,
        ),
        (3, null),
      );
      final (id, reason) = MorseBeaconHandler.transmitChannel(
        status(RadioChannelType.off, 7),
        settings,
      );
      expect(id, isNull);
      expect(reason, isNotNull);
    });
  });
}
