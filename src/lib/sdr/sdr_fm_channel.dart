// Copyright 2027 Ylian Saint-Hilaire - Apache 2.0
import 'dart:convert';

enum SdrFmUsage { aprs, voice, afsk1200, psk2400 }

enum SdrFmState {
  disabled,
  disconnected,
  outOfRange,
  capacity,
  squelched,
  listening,
}

const sdrFmChannelLimit = 4;
const sdrFmAudioDeviceIdStart = 0x100000;
const sdrFmChannelsKey = 'SdrFmChannels';
const sdrFmSelectedChannelKey = 'SdrFmSelectedChannel';
const sdrFmSaveChannels = 'SdrFmSaveChannels';
const sdrFmSaveSelectedChannel = 'SdrFmSaveSelectedChannel';
const sdrFmAudio = 'SdrFmAudio';
const sdrFmReset = 'SdrFmReset';
const sdrFmGap = 'SdrFmGap';
const sdrFmMonitor = 'SdrFmMonitor';

class SdrFmChannel {
  const SdrFmChannel({
    required this.id,
    required this.frequency,
    required this.name,
    required this.wide,
    required this.usage,
    required this.squelch,
    required this.enabled,
  });

  final int id;
  final int frequency;
  final String name;
  final bool wide;
  final SdrFmUsage usage;
  final int squelch;
  final bool enabled;

  SdrFmChannel copyWith({bool? enabled, int? squelch}) => SdrFmChannel(
    id: id,
    frequency: frequency,
    name: name,
    wide: wide,
    usage: usage,
    squelch: squelch ?? this.squelch,
    enabled: enabled ?? this.enabled,
  );

  Map<String, Object> toJson() => {
    'id': id,
    'frequency': frequency,
    'name': name,
    'wide': wide,
    'usage': usage.name,
    'squelch': squelch,
    'enabled': enabled,
  };

  static SdrFmChannel? fromJson(Object? json) {
    if (json
        case {
          'id': final int id,
          'frequency': final int frequency,
          'name': final String name,
          'wide': final bool wide,
          'usage': final String mode,
          'squelch': final int squelch,
          'enabled': final bool enabled,
        }
        when id > 0 &&
            frequency > 0 &&
            frequency <= 0xffffffff &&
            name.trim().isNotEmpty &&
            squelch >= 0 &&
            squelch <= 9) {
      final usage = SdrFmUsage.values
          .where((value) => value.name == mode)
          .firstOrNull;
      if (usage != null &&
          (usage == SdrFmUsage.aprs || name.trim().toUpperCase() != 'APRS')) {
        return SdrFmChannel(
          id: id,
          frequency: frequency,
          name: name.trim(),
          wide: wide,
          usage: usage,
          squelch: squelch,
          enabled: enabled,
        );
      }
    }
    return null;
  }

  static List<SdrFmChannel>? decode(Object? value) {
    if (value is! List) return null;
    final channels = <SdrFmChannel>[];
    final ids = <int>{};
    for (final entry in value) {
      final channel = fromJson(entry);
      if (channel == null || !ids.add(channel.id)) return null;
      channels.add(channel);
    }
    return List.unmodifiable(channels);
  }
}

bool sdrFmInRange(SdrFmChannel channel, int center, int rate) {
  final halfWidth = channel.wide ? 17000 : 11000;
  return 2 * ((channel.frequency - center).abs() + halfWidth) <=
      rate - rate ~/ 10;
}

Iterable<SdrFmChannel> sdrFmEligible(
  List<SdrFmChannel> channels,
  int center,
  int rate, {
  int? selectedId,
}) {
  final eligible = channels
      .where(
        (channel) =>
            (channel.enabled || channel.id == selectedId) &&
            sdrFmInRange(channel, center, rate),
      )
      .toList();
  return [
    ...eligible.where((channel) => channel.id == selectedId),
    ...eligible.where((channel) => channel.id != selectedId),
  ].take(sdrFmChannelLimit);
}

List<SdrFmChannel>? decodeSdrFmSettings(Object? value) {
  if (value is! String) return null;
  try {
    return SdrFmChannel.decode(jsonDecode(value));
  } on FormatException {
    return null;
  }
}
