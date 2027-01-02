// Copyright 2027 Ylian Saint-Hilaire - Apache 2.0
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/sdr/sdr_fm_channel.dart';
import 'package:htcommander/sdr/sdr_radio_controller.dart';
import 'package:htcommander/sdr/sdr_receiver.dart';
import 'package:htcommander/services/data_broker.dart';

void main() {
  setUp(DataBroker.reset);

  test('radio commands select a channel and publish radio state', () async {
    final receiver = SdrReceiver();
    final controller = SdrRadioController(() => receiver, isActive: () => true)
      ..bind(receiver);
    addTearDown(() {
      controller.dispose();
      receiver.dispose();
      DataBroker.reset();
    });
    const channel = SdrFmChannel(
      id: 8,
      frequency: 146520000,
      name: 'Simplex',
      wide: true,
      usage: SdrFmUsage.voice,
      squelch: 2,
      enabled: true,
    );
    await receiver.saveFmChannels([channel]);

    DataBroker.dispatch(
      deviceId: 1,
      name: sdrRadioCommand,
      data: const {'action': 'select', 'id': 8},
      store: false,
    );

    expect(receiver.selectedFmChannelId, channel.id);
    final info = DataBroker.getValueDynamic(sdrRadioDeviceId, sdrRadioInfo);
    expect(info, isA<Map>());
    final state = info as Map;
    expect(state['selectedId'], channel.id);
    expect((state['channels'] as List).single['name'], channel.name);
  });

  test(
    'squelch updates only the selected channel and saves its setting',
    () async {
      final receiver = SdrReceiver();
      final controller = SdrRadioController(
        () => receiver,
        isActive: () => true,
      )..bind(receiver);
      addTearDown(() {
        controller.dispose();
        receiver.dispose();
        DataBroker.reset();
      });
      SdrFmChannel channel(int id, int level) => SdrFmChannel(
        id: id,
        frequency: 146520000,
        name: 'Channel $id',
        wide: true,
        usage: SdrFmUsage.voice,
        squelch: level,
        enabled: true,
      );
      await receiver.saveFmChannels([channel(8, 2), channel(9, 6)]);
      receiver.selectFmChannel(8);

      Future<void> setSquelch(int id, int level) async {
        DataBroker.dispatch(
          deviceId: 1,
          name: sdrRadioCommand,
          data: {'action': 'setSquelch', 'id': id, 'level': level},
          store: false,
        );
        await Future<void>.delayed(Duration.zero);
      }

      await setSquelch(8, 4);
      final saved = decodeSdrFmSettings(
        DataBroker.getValue<String>(0, sdrFmChannelsKey),
      );
      expect(saved!.map((channel) => channel.squelch), [4, 6]);

      receiver.selectFmChannel(9);
      await setSquelch(8, 0);
      expect(receiver.fmChannels.map((channel) => channel.squelch), [4, 6]);
    },
  );
}
