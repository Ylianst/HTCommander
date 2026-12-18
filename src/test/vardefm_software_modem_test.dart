// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/hamlib/vardefm/native_modulator.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/radio/radio_models.dart';
import 'package:htcommander/radio/software_modem.dart';
import 'package:htcommander/radio/vardefm_modem.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/widgets/audio_tab.dart';
import 'package:htcommander/widgets/dart_analysis_view.dart';

const int _radioId = 106;

Future<bool> _waitFor(bool Function() done, Duration limit) async {
  final DateTime end = DateTime.now().add(limit);
  while (!done()) {
    if (DateTime.now().isAfter(end)) return false;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  return true;
}

void main() {
  testWidgets('Audio tab offers Signal Analysis for VardeFM', (tester) async {
    final client = DataBrokerClient();
    addTearDown(client.dispose);
    client.dispatch(deviceId: 0, name: 'SoftwareModemMode', data: 'vardefm');
    client.dispatch(deviceId: 0, name: 'DartAnalysisEnabled', data: false);
    final toggles = <Object?>[];
    client.subscribe(
      deviceId: 0,
      name: 'SetDartAnalysisEnabled',
      callback: (_, _, data) => toggles.add(data),
    );
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: AudioTab()),
      ),
    );
    expect(find.byType(DartAnalysisSection), findsNothing);
    final menu = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName ==
              'assets/images/MenuIcon.png',
    );
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('VardeFM Signal Analysis'));
    await tester.pumpAndSettle();
    expect(toggles, [true]);
    expect(
      find.textContaining('Waiting for a received VardeFM'),
      findsOneWidget,
    );
  }, skip: !nativeVardeFmSupported);

  for (final bool lockOverride in [false, true]) {
    test(
      'VardeFM ${lockOverride ? "lock override" : "global mode"} connects and exchanges stream bytes',
      () async {
        final DataBrokerClient client = DataBrokerClient();
        client.dispatch(deviceId: 0, name: 'CallSign', data: 'LA1AAA');
        client.dispatch(
          deviceId: _radioId,
          name: 'Channels',
          data: <Map<String, dynamic>>[
            RadioChannelInfo(channelId: 14, name: 'Data').toJson(),
          ],
        );
        client.dispatch(
          deviceId: _radioId,
          name: 'AudioState',
          data: true,
          store: true,
        );

        final SoftwareModem modem = SoftwareModem()..init();
        final reports = <DartReceptionAnalysis>[];
        client.subscribe(
          deviceId: 1,
          name: 'DartAnalysis',
          callback: (_, _, data) =>
              reports.add(DartReceptionAnalysis.tryParse(data)!),
        );
        client.dispatch(
          deviceId: 0,
          name: 'SetDartAnalysisEnabled',
          data: false,
          store: false,
        );
        client.dispatch(
          deviceId: 0,
          name: 'SetSoftwareModemMode',
          data: lockOverride ? 'None' : 'VardeFM',
          store: false,
        );
        if (lockOverride) {
          client.dispatch(
            deviceId: _radioId,
            name: 'LockState',
            data: <String, Object?>{
              'isLocked': true,
              'usage': 'Terminal',
              'modem': 'VardeFM',
            },
            store: true,
          );
        }

        final List<Map<String, Object?>> peerEvents = [];
        final List<int> peerData = [];
        final List<int> radioData = [];
        final List<Map<String, Object?>> radioEvents = [];
        final VardeFmModem peer = VardeFmModem(
          config: const VardeFmModemConfig(callsign: 'LA2BBB'),
          onTransmit: (Uint8List pcm) {
            client.dispatch(
              deviceId: _radioId,
              name: 'AudioDataAvailable',
              data: <String, Object?>{
                'data': pcm,
                'offset': 0,
                'length': pcm.length,
                'channelName': 'Data',
                'transmit': false,
              },
              store: false,
            );
          },
          onEvent: (Map<String, Object?> event) {
            peerEvents.add(event);
            if (event['evt'] == 'data') {
              peerData.addAll(event['data']! as Uint8List);
            }
          },
        );
        peer.setListen(true);
        client.subscribe(
          deviceId: _radioId,
          name: 'TransmitVoicePCM',
          callback: (_, _, data) {
            final pcm = (data! as Map)['Data'] as Uint8List;
            peer.pushRx(pcm, 0, pcm.length);
          },
        );
        client.subscribe(
          deviceId: _radioId,
          name: 'VardeFmDataReceived',
          callback: (_, _, data) => radioData.addAll(data! as Uint8List),
        );
        client.subscribe(
          deviceId: _radioId,
          name: 'VardeFmEvent',
          callback: (_, _, data) =>
              radioEvents.add((data! as Map).cast<String, Object?>()),
        );

        try {
          client.dispatch(
            deviceId: _radioId,
            name: 'VardeFmConnect',
            data: <String, Object?>{'Remote': 'LA2BBB'},
            store: false,
          );
          expect(
            await _waitFor(
              () =>
                  radioEvents.any((event) => event['evt'] == 'connected') &&
                  peerEvents.any((event) => event['evt'] == 'connected'),
              const Duration(seconds: 60),
            ),
            isTrue,
            reason: 'radio events: $radioEvents\npeer events: $peerEvents',
          );

          expect(reports, isEmpty);
          client.dispatch(
            deviceId: 0,
            name: 'SetDartAnalysisEnabled',
            data: true,
            store: false,
          );
          final Uint8List uplink = Uint8List.fromList(
            List<int>.generate(128, (i) => (i * 13 + 7) & 0xFF),
          );
          final Uint8List downlink = Uint8List.fromList(
            'VardeFM stream\r'.codeUnits,
          );
          client.dispatch(
            deviceId: _radioId,
            name: 'VardeFmSend',
            data: uplink,
            store: false,
          );
          peer.send(downlink);
          expect(
            await _waitFor(
              () =>
                  peerData.length >= uplink.length &&
                  radioData.length >= downlink.length,
              const Duration(seconds: 60),
            ),
            isTrue,
            reason:
                'peer got ${peerData.length}; radio got ${radioData.length}',
          );
          expect(peerData, uplink);
          expect(radioData, downlink);
          final report = reports.firstWhere((r) => (r.codewords ?? 0) > 0);
          expect(report.protocol, 'VardeFM');
          expect(report.snrDb.isFinite, isTrue);
          expect(report.crcOk, isTrue);
          expect(report.codewordsOk, report.codewords);
          expect(report.received.length, inInclusiveRange(1, 512));
          expect(report.reference, isNotEmpty);
        } finally {
          peer.dispose();
          modem.dispose();
          client.dispose();
        }
      },
      skip: !nativeVardeFmSupported,
    );
  }
}
