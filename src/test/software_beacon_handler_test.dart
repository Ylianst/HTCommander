/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

//
// Manual ("Send Beacon Now") software beacon outcomes (issue #96): the beacon
// falls back to the radio's built-in GPS and reports a specific reason when no
// location fix is available.
//

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/aprs/aprs_events.dart';
import 'package:htcommander/gps/gps_data.dart';
import 'package:htcommander/handlers/software_beacon_config.dart';
import 'package:htcommander/handlers/software_beacon_handler.dart';
import 'package:htcommander/radio/ax25_packet.dart';
import 'package:htcommander/radio/packet_decoder.dart';
import 'package:htcommander/radio/radio.dart';
import 'package:htcommander/radio/tnc_data_fragment.dart';
import 'package:htcommander/services/data_broker_client.dart';

const int radioId = 961;

void main() {
  late SoftwareBeaconHandler handler;
  late DataBrokerClient bus;
  final results = <Object?>[];
  final frames = <AprsFrameEventArgs>[];
  final transmissions = <TransmitDataFrameData>[];

  void configure(SoftwareBeaconConfig config) => bus.dispatch(
    deviceId: 0,
    name: 'SoftwareBeaconConfig',
    data: jsonEncode(config.toJson()),
  );

  Object? sendNow() {
    results.clear();
    bus.dispatch(
      deviceId: 0,
      name: 'SendSoftwareBeacon',
      data: true,
      store: false,
    );
    expect(results, hasLength(1));
    return results.single;
  }

  setUp(() {
    results.clear();
    frames.clear();
    transmissions.clear();
    bus = DataBrokerClient();
    bus.dispatch(deviceId: 0, name: 'CallSign', data: 'N0CALL');
    bus.dispatch(deviceId: 0, name: 'StationId', data: 0);
    bus.dispatch(deviceId: 1, name: 'GpsData', data: null);
    bus.dispatch(
      deviceId: 1,
      name: 'ConnectedRadios',
      data: [
        {'DeviceId': radioId},
      ],
    );
    bus.dispatch(deviceId: radioId, name: 'Position', data: null);
    bus.dispatch(
      deviceId: radioId,
      name: 'Channels',
      data: [
        {'channelId': 7, 'name': 'APRS'},
      ],
    );
    bus.subscribe(
      deviceId: radioId,
      name: 'TransmitDataFrame',
      callback: (_, _, data) {
        if (data is TransmitDataFrameData) transmissions.add(data);
      },
    );
    bus.subscribe(
      deviceId: 0,
      name: 'SoftwareBeaconSent',
      callback: (_, _, data) => results.add(data),
    );
    bus.subscribe(
      deviceId: 1,
      name: 'AprsFrame',
      callback: (_, _, data) {
        if (data is AprsFrameEventArgs) frames.add(data);
      },
    );
    configure(const SoftwareBeaconConfig(manual: true));
    handler = SoftwareBeaconHandler()..init();
  });

  tearDown(() {
    handler.dispose();
    bus.dispose();
  });

  test('reports NoLocation when location is on but there is no fix', () {
    expect(sendNow(), SoftwareBeaconHandler.failNoLocation);
    expect(frames, isEmpty);
  });

  test('falls back to the radio GPS position', () {
    bus.dispatch(
      deviceId: radioId,
      name: 'Position',
      data: {'latitude': 45.5, 'longitude': -122.25, 'locked': true},
    );
    expect(sendNow(), isTrue);
    expect(frames, hasLength(1));
    expect(frames.single.ax25Packet.dataStr, startsWith('=4530.00N/12215.00W'));
  });

  test('ignores an unlocked radio GPS position', () {
    bus.dispatch(
      deviceId: radioId,
      name: 'Position',
      data: {'latitude': 45.5, 'longitude': -122.25, 'locked': false},
    );
    expect(sendNow(), SoftwareBeaconHandler.failNoLocation);
  });

  test('prefers the device 1 GPS fix over the radio position', () {
    bus.dispatch(
      deviceId: radioId,
      name: 'Position',
      data: {'latitude': 45.5, 'longitude': -122.25, 'locked': true},
    );
    bus.dispatch(
      deviceId: 1,
      name: 'GpsData',
      data: GpsData(latitude: 10.5, longitude: 20.25, isFixed: true),
    );
    expect(sendNow(), isTrue);
    expect(frames.single.ax25Packet.dataStr, startsWith('=1030.00N/02015.00E'));
  });

  test('accepts a JSON-mirrored device 1 GPS fix', () {
    bus.dispatch(
      deviceId: 1,
      name: 'GpsData',
      data: GpsData(latitude: 10.5, longitude: 20.25, isFixed: true).toJson(),
    );
    expect(sendNow(), isTrue);
    expect(frames.single.ax25Packet.dataStr, startsWith('=1030.00N/02015.00E'));
  });

  test('sends a status report without a fix when a message is set', () {
    configure(const SoftwareBeaconConfig(manual: true, message: 'Hello'));
    expect(sendNow(), isTrue);
    expect(frames.single.ax25Packet.dataStr, '>Hello');
  });

  test('reports NotConfigured without a callsign', () {
    bus.dispatch(deviceId: 0, name: 'CallSign', data: '');
    expect(sendNow(), SoftwareBeaconHandler.failNotConfigured);
  });

  test('RF beacon encodes the persisted destination and digipeaters', () {
    bus.dispatch(
      deviceId: radioId,
      name: 'Position',
      data: {'latitude': 45.5, 'longitude': -122.25, 'locked': true},
    );
    final config = SoftwareBeaconConfig.fromJson(
      const SoftwareBeaconConfig(
        manual: true,
        radioDeviceId: radioId,
        message: 'WINLINK APLINK',
        route: 'APN000,WIDE1-1,WIDE2-1',
      ).copyWith(smartBeacon: true).toJson(),
    );
    configure(config);
    expect(sendNow(), isTrue);
    expect(transmissions, hasLength(1));
    final tx = transmissions.single;
    expect(tx.channelId, 7);
    final fragment = TncDataFragment(
      finalFragment: true,
      fragmentId: 0,
      channelId: tx.channelId,
      regionId: 0,
      channelName: 'APRS',
      data: tx.packet!.toByteArray(),
    );
    expect(AX25Packet.decode(fragment)!.addresses.map((a) => a.toString()), [
      'APN000',
      'N0CALL',
      'WIDE1-1',
      'WIDE2-1',
    ]);
    expect(
      PacketDecoder.fragmentToShortString(fragment),
      'N0CALL>APN000,WIDE1-1,WIDE2-1: =4530.00N/12215.00W-WINLINK APLINK',
    );
    expect(frames.single.ax25Packet.addresses.map((a) => a.toString()), [
      'APN000',
      'N0CALL',
      'WIDE1-1',
      'WIDE2-1',
    ]);
  });

  test('old beacon configurations retain direct RF transmission', () {
    configure(
      SoftwareBeaconConfig.fromJson({
        'manual': true,
        'radioDeviceId': radioId,
        'message': 'Hello',
      }),
    );
    expect(sendNow(), isTrue);
    expect(transmissions.single.packet!.addresses.map((a) => a.toString()), [
      'APRS',
      'N0CALL',
    ]);
  });

  test('Internet-only beacons ignore the saved RF route', () {
    configure(
      const SoftwareBeaconConfig(
        manual: true,
        message: 'Hello',
        route: 'APN000,WIDE1-1,WIDE2-1',
      ),
    );
    expect(sendNow(), isTrue);
    expect(transmissions, isEmpty);
    expect(frames.single.ax25Packet.addresses.map((a) => a.toString()), [
      'APRS',
      'N0CALL',
    ]);
  });

  for (final route in [
    'APN000,,WIDE1-1',
    'APN000,WIDE2-16',
    'APN000,',
    'APN000,${List.filled(9, 'WIDE1-1').join(',')}',
  ]) {
    test('rejects invalid RF route "$route" without sending', () {
      configure(
        SoftwareBeaconConfig(
          manual: true,
          radioDeviceId: radioId,
          message: 'Hello',
          route: route,
        ),
      );
      expect(sendNow(), SoftwareBeaconHandler.failNotConfigured);
      expect(transmissions, isEmpty);
      expect(frames, isEmpty);
    });
  }

  test('supports the AX.25 maximum of eight digipeaters', () {
    configure(
      SoftwareBeaconConfig(
        manual: true,
        radioDeviceId: radioId,
        message: 'Hello',
        route: 'APN000,${List.filled(8, 'WIDE1-1').join(',')}',
      ),
    );
    expect(sendNow(), isTrue);
    expect(transmissions.single.packet!.addresses, hasLength(10));
  });
}
