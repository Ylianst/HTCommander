// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/handlers/bbs_handler.dart';
import 'package:htcommander/radio/data2g_fm_modem.dart';
import 'package:htcommander/radio/radio_models.dart';
import 'package:htcommander/radio/software_modem.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/widgets/signal_analysis_view.dart';
import 'package:htcommander/winlink/winlink_gateway_relay.dart';

const int _radioId = 107;
const int _bbsRadioId = 108;

Future<bool> _waitFor(bool Function() done, Duration limit) async {
  final DateTime end = DateTime.now().add(limit);
  while (!done()) {
    if (DateTime.now().isAfter(end)) return false;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  return true;
}

void main() {
  test('maps Data2G host lines to modem events', () {
    expect(data2gFmEventForLine('CONNECTED N0AAA N0BBB NARROW'), {
      'evt': 'connected',
      'source': 'N0AAA',
      'destination': 'N0BBB',
      'bandwidth': 'NARROW',
    });
    expect(data2gFmEventForLine('DISCONNECTED PEER'), {
      'evt': 'disconnected',
      'reason': 'PEER',
    });
    expect(data2gFmEventForLine('BUFFER 120'), {'evt': 'buffer', 'bytes': 120});
    expect(data2gFmEventForLine('PINGVERDICT N0BBB ok')?['evt'], 'ping');
    expect(data2gFmEventForLine('REF 1 1.60 0.0 24.4'), isNull);
    expect(data2gFmEventForLine('PTT ON'), isNull);
  });

  test(
    'Data2G FM connects through the software modem and exchanges bytes',
    () async {
      final DataBrokerClient client = DataBrokerClient();
      client.dispatch(deviceId: 0, name: 'CallSign', data: 'N0AAA');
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
      final reports = <SignalAnalysis>[];
      client.subscribe(
        deviceId: 1,
        name: 'SignalAnalysis',
        callback: (_, _, data) => reports.add(SignalAnalysis.tryParse(data)!),
      );
      client.dispatch(
        deviceId: 0,
        name: 'SetSignalAnalysisEnabled',
        data: true,
        store: false,
      );
      client.dispatch(
        deviceId: 0,
        name: 'SetSoftwareModemMode',
        data: 'Data2GFM',
        store: false,
      );

      final List<Map<String, Object?>> peerEvents = [];
      final List<int> peerData = [];
      final List<int> radioData = [];
      final List<Map<String, Object?>> radioEvents = [];
      final Data2gFmModem peer = Data2gFmModem(
        config: const Data2gFmModemConfig(callsign: 'N0BBB'),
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
        name: 'Data2gFmDataReceived',
        callback: (_, _, data) => radioData.addAll(data! as Uint8List),
      );
      client.subscribe(
        deviceId: _radioId,
        name: 'Data2gFmEvent',
        callback: (_, _, data) =>
            radioEvents.add((data! as Map).cast<String, Object?>()),
      );

      try {
        client.dispatch(
          deviceId: _radioId,
          name: 'Data2gFmConnect',
          data: <String, Object?>{'Remote': 'N0BBB'},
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
        final connected = radioEvents.firstWhere(
          (e) => e['evt'] == 'connected',
        );
        expect(connected['source'], 'N0AAA');
        expect(connected['destination'], 'N0BBB');
        expect(connected['bandwidth'], 'NARROW');
        expect(connected['incoming'], isFalse);
        expect(
          client.getValue<Map>(_radioId, 'Data2gFmLinkState')?['status'],
          'connected',
        );

        final Uint8List uplink = Uint8List.fromList(
          List<int>.generate(600, (i) => (i * 13 + 7) & 0xFF),
        );
        final Uint8List downlink = Uint8List.fromList(
          'Data2G FM stream\r'.codeUnits,
        );
        client.dispatch(
          deviceId: _radioId,
          name: 'Data2gFmSend',
          data: uplink,
          store: false,
        );
        peer.send(downlink);
        expect(
          await _waitFor(
            () =>
                peerData.length >= uplink.length &&
                radioData.length >= downlink.length,
            const Duration(seconds: 90),
          ),
          isTrue,
          reason: 'peer got ${peerData.length}; radio got ${radioData.length}',
        );
        expect(peerData, uplink);
        expect(radioData, downlink);

        client.dispatch(
          deviceId: _radioId,
          name: 'Data2gFmDisconnect',
          data: null,
          store: false,
        );
        expect(
          await _waitFor(
            () => radioEvents.any((e) => e['evt'] == 'disconnected'),
            const Duration(seconds: 60),
          ),
          isTrue,
          reason: 'radio events: $radioEvents',
        );

        final report = reports.firstWhere((r) => r.received.isNotEmpty);
        expect(report.protocol, 'Data2G');
        expect(report.modeDescription, isNotEmpty);
        expect(report.snrDb.isFinite, isTrue);
        expect(report.reference, isNotEmpty);
        expect(report.received.length, inInclusiveRange(1, 2048));
      } finally {
        peer.dispose();
        modem.dispose();
        client.dispose();
      }
    },
    skip: !nativeData2gFmSupported,
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test(
    'an incoming Data2G FM connect is answered by the BBS',
    () async {
      final DataBrokerClient client = DataBrokerClient();
      client.dispatch(deviceId: 0, name: 'CallSign', data: 'N0AAA');
      client.dispatch(deviceId: 0, name: 'WinlinkPassword', data: '');
      // Keep the Winlink CMS relay off the network: it fails fast to local mode.
      Bbs.relayFactory = (id, broker) => WinlinkGatewayRelay(
        id,
        broker,
        server: '127.0.0.1',
        port: 1,
        useTls: false,
      );
      client.dispatch(
        deviceId: _bbsRadioId,
        name: 'Channels',
        data: <Map<String, dynamic>>[
          RadioChannelInfo(channelId: 14, name: 'Data').toJson(),
        ],
      );
      client.dispatch(
        deviceId: _bbsRadioId,
        name: 'AudioState',
        data: true,
        store: true,
      );

      final SoftwareModem modem = SoftwareModem()..init();
      client.dispatch(
        deviceId: 0,
        name: 'SetSoftwareModemMode',
        data: 'Data2GFM',
        store: false,
      );
      final Bbs bbs = Bbs(_bbsRadioId)..enabled = true;

      final List<Map<String, Object?>> peerEvents = [];
      final List<int> peerData = [];
      final List<Map<String, Object?>> radioEvents = [];
      final Data2gFmModem peer = Data2gFmModem(
        config: const Data2gFmModemConfig(callsign: 'N0BBB'),
        onTransmit: (Uint8List pcm) {
          client.dispatch(
            deviceId: _bbsRadioId,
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
      client.subscribe(
        deviceId: _bbsRadioId,
        name: 'TransmitVoicePCM',
        callback: (_, _, data) {
          final pcm = (data! as Map)['Data'] as Uint8List;
          peer.pushRx(pcm, 0, pcm.length);
        },
      );
      client.subscribe(
        deviceId: _bbsRadioId,
        name: 'Data2gFmEvent',
        callback: (_, _, data) =>
            radioEvents.add((data! as Map).cast<String, Object?>()),
      );
      String peerText() => utf8.decode(peerData, allowMalformed: true);

      try {
        peer.connect('N0AAA');
        expect(
          await _waitFor(
            () => peerText().contains('[M] for menu'),
            const Duration(seconds: 90),
          ),
          isTrue,
          reason: 'radio events: $radioEvents\npeer events: $peerEvents',
        );
        final connected = radioEvents.firstWhere(
          (e) => e['evt'] == 'connected',
        );
        expect(connected['incoming'], isTrue);
        expect(connected['caller'], 'N0BBB');
        expect(
          peerEvents.firstWhere((e) => e['evt'] == 'connected')['incoming'],
          isFalse,
        );
        expect(bbs.links.firstOrNull?.remoteCallsign, 'N0BBB');
        expect(bbs.links.firstOrNull?.protocol, 'Data2G FM');

        peer.send(Uint8List.fromList(utf8.encode('D\r')));
        expect(
          await _waitFor(
            () => peerEvents.any((e) => e['evt'] == 'disconnected'),
            const Duration(seconds: 90),
          ),
          isTrue,
          reason: 'peer events: $peerEvents',
        );
        expect(
          await _waitFor(() => bbs.links.isEmpty, const Duration(seconds: 30)),
          isTrue,
        );
      } finally {
        bbs.dispose();
        peer.dispose();
        modem.dispose();
        client.dispose();
      }
    },
    skip: !nativeData2gFmSupported,
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
