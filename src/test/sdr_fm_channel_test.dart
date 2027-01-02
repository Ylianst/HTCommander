// Copyright 2027 Ylian Saint-Hilaire - Apache 2.0
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/sdr/sdr_fm_channel.dart';

SdrFmChannel _channel(
  int id, {
  bool enabled = true,
  int frequency = 145000000,
}) => SdrFmChannel(
  id: id,
  frequency: frequency,
  name: 'Channel $id',
  wide: true,
  usage: SdrFmUsage.voice,
  squelch: 2,
  enabled: enabled,
);

void main() {
  test('selected channel takes a slot ahead of background channels', () {
    final channels = List.generate(5, (index) => _channel(index + 1));

    final eligible = sdrFmEligible(channels, 145000000, 2048000, selectedId: 5);

    expect(eligible.map((channel) => channel.id), [5, 1, 2, 3]);
  });

  test(
    'selected disabled channel is decoded without enabling other channels',
    () {
      final channels = [
        _channel(1, enabled: false),
        _channel(2, enabled: false),
      ];

      final eligible = sdrFmEligible(
        channels,
        145000000,
        2048000,
        selectedId: 2,
      );

      expect(eligible.map((channel) => channel.id), [2]);
    },
  );
}
