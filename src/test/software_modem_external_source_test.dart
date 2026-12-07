/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

//
// Verifies the SoftwareModem external-source API: a frame encoded to AFSK 1200
// PCM and fed through feedExternalSamples is decoded and dispatched as a
// DataFrame attributed to the given device id and channel name.
//

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/file_transfer/pacsat.dart';
import 'package:htcommander/echolink/pcm_resampler.dart';
import 'package:htcommander/hamlib/audio_buffer.dart';
import 'package:htcommander/hamlib/audio_config.dart';
import 'package:htcommander/hamlib/dart_modem.dart';
import 'package:htcommander/hamlib/gen_tone.dart';
import 'package:htcommander/hamlib/hdlc_send.dart';
import 'package:htcommander/radio/radio_models.dart';
import 'package:htcommander/radio/ax25_address.dart';
import 'package:htcommander/radio/ax25_packet.dart';
import 'package:htcommander/radio/software_modem.dart';
import 'package:htcommander/radio/tnc_data_fragment.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';

/// Encode a raw frame to mono AFSK 1200 PCM the way the software modem's
/// transmit chain does, at [sampleRate], returned as little-endian 16-bit bytes.
Uint8List _encodeAfsk1200(Uint8List frame, {int sampleRate = 32000}) {
  final AudioConfig cfg = AudioConfig();
  cfg.devices[0].defined = true;
  cfg.devices[0].samplesPerSec = sampleRate;
  cfg.devices[0].bitsPerSample = 16;
  cfg.devices[0].numChannels = 1;
  cfg.channelMedium[0] = Medium.radio;
  cfg.channels[0].numSubchan = 1;
  cfg.channels[0].modemType = ModemType.afsk;
  cfg.channels[0].markFreq = 1200;
  cfg.channels[0].spaceFreq = 2200;
  cfg.channels[0].baud = 1200;
  cfg.channels[0].txdelay = 30;
  cfg.channels[0].txtail = 10;

  final AudioBuffer audioBuffer = AudioBuffer(AudioConfig.maxAudioDevices);
  final GenTone genTone = GenTone(audioBuffer);
  genTone.init(cfg, 50);
  final HdlcSend hdlcSend = HdlcSend(genTone, cfg);

  audioBuffer.clearAll();
  hdlcSend.sendFlags(0, cfg.channels[0].txdelay, false, null);
  hdlcSend.sendFrame(0, frame, frame.length, false);
  hdlcSend.sendFlags(0, cfg.channels[0].txtail, true, (int device) {});
  final Int16List pcm = audioBuffer.getAndClear(0);

  return _pcmToBytes(pcm);
}

/// Encode a raw frame to mono PSK 2400 PCM at [sampleRate].
Uint8List _encodePsk2400(Uint8List frame, {int sampleRate = 32000}) {
  final AudioConfig cfg = AudioConfig();
  cfg.devices[0].defined = true;
  cfg.devices[0].samplesPerSec = sampleRate;
  cfg.devices[0].bitsPerSample = 16;
  cfg.devices[0].numChannels = 1;
  cfg.channelMedium[0] = Medium.radio;
  cfg.channels[0].numSubchan = 1;
  cfg.channels[0].modemType = ModemType.qpsk;
  cfg.channels[0].baud = 2400;
  cfg.channels[0].v26Alt = V26Alternative.b;
  cfg.channels[0].txdelay = 30;
  cfg.channels[0].txtail = 10;

  final AudioBuffer audioBuffer = AudioBuffer(AudioConfig.maxAudioDevices);
  final GenTone genTone = GenTone(audioBuffer);
  genTone.init(cfg, 50);
  final HdlcSend hdlcSend = HdlcSend(genTone, cfg);

  audioBuffer.clearAll();
  hdlcSend.sendFlags(0, cfg.channels[0].txdelay, false, null);
  hdlcSend.sendFrame(0, frame, frame.length, false);
  hdlcSend.sendFlags(0, cfg.channels[0].txtail, true, (int device) {});
  final Int16List pcm = audioBuffer.getAndClear(0);

  return _pcmToBytes(pcm);
}

/// Pack 16-bit samples into little-endian bytes.
Uint8List _pcmToBytes(Int16List pcm) {
  final Uint8List bytes = Uint8List(pcm.length * 2);
  final ByteData bd = ByteData.sublistView(bytes);
  for (int i = 0; i < pcm.length; i++) {
    bd.setInt16(i * 2, pcm[i], Endian.little);
  }
  return bytes;
}

void main() {
  test('AFSK implementation choices persist and route general and APRS audio',
      () async {
    const deviceId = 111;
    final client = DataBrokerClient();
    addTearDown(client.dispose);
    client.dispatch(
      deviceId: deviceId,
      name: 'Channels',
      data: [
        RadioChannelInfo(channelId: 14, name: 'Data').toJson(),
        RadioChannelInfo(channelId: 29, name: 'APRS').toJson(),
      ],
    );
    client.dispatch(
      deviceId: deviceId,
      name: 'HtStatus',
      data: {'currChId': 14, 'currRegion': 0},
    );
    final frames = <TncDataFragment>[];
    client.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'DataFrame',
      callback: (_, _, data) {
        if (data is TncDataFragment && data.radioDeviceId == deviceId) {
          frames.add(data);
        }
      },
    );
    final frame = Uint8List.fromList(List.generate(20, (i) => i * 7 & 255));
    final pcm = _encodeAfsk1200(frame);
    for (final (setting, expected) in [
      ('AFSK1200', SoftwareModemMode.afsk1200),
      ('AFSK1200Dart', SoftwareModemMode.afsk1200Dart),
    ]) {
      var modem = SoftwareModem()..init();
      try {
        for (final command in [
          'SetSoftwareModemMode',
          'SetAprsSoftwareModemMode',
        ]) {
          client.dispatch(
            deviceId: 0,
            name: command,
            data: setting,
            store: false,
          );
        }
        expect(modem.currentMode, expected);
        expect(
          client.getValue<String>(0, 'AprsSoftwareModemMode'),
          expected.name,
        );
        modem.dispose();
        modem = SoftwareModem()..init();
        expect(modem.currentMode, expected);
        frames.clear();
        for (final channel in ['Data', 'APRS']) {
          client.dispatch(
            deviceId: deviceId,
            name: 'AudioDataAvailable',
            data: {'data': pcm, 'channelName': channel, 'transmit': false},
            store: false,
          );
          await modem.receiveIdle;
        }
        expect(frames, hasLength(2));
        expect(frames.map((f) => f.channelName), ['Data', 'APRS']);
        for (final received in frames) {
          expect(received.data, frame);
          expect(received.encoding, FragmentEncodingType.softwareAfsk1200);
        }
      } finally {
        modem.dispose();
      }
    }
  });

  for (final scenario
      in <({String name, String channel, int statusId, bool aprs})>[
        (
          name: 'named data audio overrides cached APRS status',
          channel: 'House',
          statusId: 29,
          aprs: false,
        ),
        (
          name: 'named APRS audio overrides cached data status',
          channel: 'APRS',
          statusId: 14,
          aprs: true,
        ),
        (
          name: 'unnamed APRS audio falls back to channel id',
          channel: '',
          statusId: 29,
          aprs: true,
        ),
        (
          name: 'unnamed data audio falls back to channel id',
          channel: '',
          statusId: 14,
          aprs: false,
        ),
      ]) {
    test(scenario.name, () async {
      const deviceId = 110;
      final client = DataBrokerClient();
      client.dispatch(
        deviceId: deviceId,
        name: 'Channels',
        data: <Map<String, dynamic>>[
          RadioChannelInfo(channelId: 14, name: 'House').toJson(),
          RadioChannelInfo(channelId: 29, name: 'APRS').toJson(),
        ],
      );
      client.dispatch(
        deviceId: deviceId,
        name: 'HtStatus',
        data: <String, Object?>{'currChId': scenario.statusId, 'currRegion': 0},
      );
      final modem = SoftwareModem();
      modem.init();
      modem.setMode(SoftwareModemMode.psk2400, persist: false);
      modem.setAprsMode(SoftwareModemMode.afsk1200, persist: false);
      final frames = <TncDataFragment>[];
      client.subscribe(
        deviceId: DataBroker.allDevices,
        name: 'DataFrame',
        callback: (d, n, data) {
          if (data is TncDataFragment && data.radioDeviceId == deviceId) {
            frames.add(data);
          }
        },
      );
      final frame = Uint8List.fromList(
        List<int>.generate(20, (i) => (i * 7 + 3) & 0xff),
      );
      final pcm = scenario.aprs
          ? _encodeAfsk1200(frame)
          : _encodePsk2400(frame);
      try {
        if (scenario.channel.isEmpty) {
          client.dispatch(
            deviceId: deviceId,
            name: 'AudioDataAvailable',
            data: <String, Object?>{
              'data': Uint8List(640),
              'offset': 0,
              'length': 640,
              'channelName': scenario.aprs ? 'House' : 'APRS',
              'transmit': false,
            },
            store: false,
          );
        }
        client.dispatch(
          deviceId: deviceId,
          name: 'AudioDataAvailable',
          data: <String, Object?>{
            'data': pcm,
            'offset': 0,
            'length': pcm.length,
            'channelName': scenario.channel,
            'transmit': false,
          },
          store: false,
        );
        await modem.receiveIdle;
        expect(frames, isNotEmpty);
        expect(frames.first.data, frame);
        expect(
          frames.first.encoding,
          scenario.aprs
              ? FragmentEncodingType.softwareAfsk1200
              : FragmentEncodingType.softwarePsk2400,
        );
      } finally {
        modem.dispose();
        client.dispose();
      }
    });
  }

  test(
    'external AFSK source decodes and dispatches an attributed DataFrame',
    () async {
      final SoftwareModem modem = SoftwareModem();
      modem.init();

      final DataBrokerClient client = DataBrokerClient();
      final List<TncDataFragment> frames = <TncDataFragment>[];
      client.subscribe(
        deviceId: DataBroker.allDevices,
        name: 'DataFrame',
        callback: (int deviceId, String name, Object? data) {
          if (data is TncDataFragment) frames.add(data);
        },
      );

      // Arbitrary well-formed HDLC payload (the receiver validates the FCS only).
      final Uint8List frame = Uint8List.fromList(
        List<int>.generate(20, (int i) => (i * 7 + 3) & 0xff),
      );

      modem.registerExternalSource(
        sourceId: 300,
        mode: SoftwareModemMode.afsk1200,
        fecEnabled: false,
        attributeDeviceId: 300,
        channelName: 'TestRX',
      );

      modem.feedExternalSamples(300, _encodeAfsk1200(frame));
      await modem.receiveIdle;

      expect(frames, isNotEmpty);
      final TncDataFragment f = frames.first;
      expect(f.data, equals(frame));
      expect(f.radioDeviceId, 300);
      expect(f.channelName, 'TestRX');
      expect(f.incoming, isTrue);

      // After unregistering, feeding more audio produces nothing.
      modem.unregisterExternalSource(300);
      frames.clear();
      modem.feedExternalSamples(300, _encodeAfsk1200(frame));
      expect(frames, isEmpty);

      client.dispose();
      modem.dispose();
    },
  );

  test('a paired source attributes frames to the radio device id', () async {
    final SoftwareModem modem = SoftwareModem();
    modem.init();

    final DataBrokerClient client = DataBrokerClient();
    final List<TncDataFragment> frames = <TncDataFragment>[];
    client.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'DataFrame',
      callback: (int deviceId, String name, Object? data) {
        if (data is TncDataFragment) frames.add(data);
      },
    );

    final Uint8List frame = Uint8List.fromList(
      List<int>.generate(18, (int i) => (i * 5 + 1) & 0xff),
    );

    // Paired: attributed to the radio's live device id, channel 'APRS'.
    modem.registerExternalSource(
      sourceId: 301,
      mode: SoftwareModemMode.afsk1200,
      fecEnabled: false,
      attributeDeviceId: 102,
      channelName: 'APRS',
      radioMac: 'AA:BB:CC:DD:EE:FF',
    );

    modem.feedExternalSamples(301, _encodeAfsk1200(frame));
    await modem.receiveIdle;

    expect(frames, isNotEmpty);
    final TncDataFragment f = frames.first;
    expect(f.data, equals(frame));
    expect(f.radioDeviceId, 102);
    expect(f.channelName, 'APRS');
    expect(f.radioMac, 'AA:BB:CC:DD:EE:FF');
    client.dispose();
    modem.dispose();
  });

  test(
    'a followRadioChannel source stamps the paired radio\'s live channel',
    () async {
      final SoftwareModem modem = SoftwareModem();
      modem.init();

      final DataBrokerClient client = DataBrokerClient();

      // Seed the paired radio (device 105): its channel list and the channel it
      // is currently tuned to via HtStatus.
      client.dispatch(
        deviceId: 105,
        name: 'Channels',
        data: <Map<String, dynamic>>[
          RadioChannelInfo(channelId: 0, name: 'Channel 0').toJson(),
          RadioChannelInfo(channelId: 15, name: 'Repeater 15').toJson(),
        ],
        store: true,
      );
      client.dispatch(
        deviceId: 105,
        name: 'HtStatus',
        data: <String, dynamic>{'currChId': 15, 'currRegion': 2},
        store: true,
      );

      final List<TncDataFragment> frames = <TncDataFragment>[];
      client.subscribe(
        deviceId: DataBroker.allDevices,
        name: 'DataFrame',
        callback: (int deviceId, String name, Object? data) {
          if (data is TncDataFragment) frames.add(data);
        },
      );

      final Uint8List frame = Uint8List.fromList(
        List<int>.generate(18, (int i) => (i * 5 + 1) & 0xff),
      );

      modem.registerExternalSource(
        sourceId: 305,
        mode: SoftwareModemMode.afsk1200,
        fecEnabled: false,
        attributeDeviceId: 105,
        channelName: '',
        radioMac: '11:22:33:44:55:66',
        followRadioChannel: true,
      );

      modem.feedExternalSamples(305, _encodeAfsk1200(frame));
      // Retune while decoding is still queued. Earlier audio must keep the old
      // attribution, while later frames follow the newly selected channel.
      client.dispatch(
        deviceId: 105,
        name: 'HtStatus',
        data: <String, dynamic>{'currChId': 0, 'currRegion': 2},
        store: true,
      );
      modem.feedExternalSamples(305, _encodeAfsk1200(frame));
      await modem.receiveIdle;
      expect(frames, isNotEmpty);
      final TncDataFragment f = frames.first;
      expect(f.data, equals(frame));
      expect(f.radioDeviceId, 105);
      expect(f.channelId, 15);
      expect(f.regionId, 2);
      expect(f.channelName, 'Repeater 15');
      expect(f.radioMac, '11:22:33:44:55:66');
      expect(frames.last.channelId, 0);
      expect(frames.last.channelName, 'Channel 0');

      client.dispose();
      modem.dispose();
    },
  );

  test('external AFSK source decodes at 48 kHz', () async {
    final SoftwareModem modem = SoftwareModem();
    modem.init();

    final DataBrokerClient client = DataBrokerClient();
    final List<TncDataFragment> frames = <TncDataFragment>[];
    client.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'DataFrame',
      callback: (int deviceId, String name, Object? data) {
        if (data is TncDataFragment) frames.add(data);
      },
    );

    final Uint8List frame = Uint8List.fromList(
      List<int>.generate(20, (int i) => (i * 7 + 3) & 0xff),
    );

    modem.registerExternalSource(
      sourceId: 300,
      mode: SoftwareModemMode.afsk1200,
      fecEnabled: false,
      attributeDeviceId: 300,
      channelName: 'TestRX',
      sampleRate: 48000,
    );

    modem.feedExternalSamples(300, _encodeAfsk1200(frame, sampleRate: 48000));
    await modem.receiveIdle;

    expect(frames, isNotEmpty);
    expect(frames.first.data, equals(frame));

    client.dispose();
    modem.dispose();
  });

  test('external PSK source decodes at 48 kHz', () async {
    final SoftwareModem modem = SoftwareModem();
    modem.init();

    final DataBrokerClient client = DataBrokerClient();
    final List<TncDataFragment> frames = <TncDataFragment>[];
    client.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'DataFrame',
      callback: (int deviceId, String name, Object? data) {
        if (data is TncDataFragment) frames.add(data);
      },
    );

    final Uint8List frame = Uint8List.fromList(
      List<int>.generate(20, (int i) => (i * 7 + 3) & 0xff),
    );

    modem.registerExternalSource(
      sourceId: 302,
      mode: SoftwareModemMode.psk2400,
      fecEnabled: false,
      attributeDeviceId: 302,
      channelName: 'TestPSK',
      sampleRate: 48000,
    );

    modem.feedExternalSamples(302, _encodePsk2400(frame, sampleRate: 48000));
    await modem.receiveIdle;

    expect(frames, isNotEmpty);
    expect(frames.first.data, equals(frame));

    client.dispose();
    modem.dispose();
  });

  test(
    'external DART source at 48 kHz decodes a binary PACSAT request',
    () async {
      final SoftwareModem modem = SoftwareModem();
      modem.init();

      final DataBrokerClient client = DataBrokerClient();
      final List<TncDataFragment> frames = <TncDataFragment>[];
      client.subscribe(
        deviceId: DataBroker.allDevices,
        name: 'DataFrame',
        callback: (int deviceId, String name, Object? data) {
          if (data is TncDataFragment) frames.add(data);
        },
      );

      final packet = AX25Packet.uiBytes([
        AX25Address.parse('N0CALL-9')!,
        AX25Address.parse('K1ABC-7')!,
      ], PacsatRequest(2, 52).encode())..pid = 0xbb;
      final payload = packet.toByteArray();

      // DART's waveform is defined at 32k; upsample it to 48k to mimic a
      // sound-card capture, which the 48k instance downsamples back before decode.
      final Int16List pcm32 = DartModem().encode(
        payload: payload,
        mode: DartMode.mode0,
      );
      final Int16List pcm48 = LinearResampler(
        inputRate: 32000,
        outputRate: 48000,
      ).process(pcm32);

      modem.registerExternalSource(
        sourceId: 303,
        mode: SoftwareModemMode.dart,
        fecEnabled: false,
        attributeDeviceId: 303,
        channelName: 'TestDART',
        sampleRate: 48000,
      );

      modem.feedExternalSamples(303, _pcmToBytes(pcm48));
      await modem.receiveIdle;

      expect(frames, isNotEmpty);
      expect(frames.first.data, equals(payload));
      expect(frames.first.encoding, FragmentEncodingType.softwareDart);
      expect(AX25Packet.decode(frames.first)!.pid, 0xbb);

      client.dispose();
      modem.dispose();
    },
  );
}
