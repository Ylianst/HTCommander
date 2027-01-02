// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart'
    show
        computeHitSlop,
        GestureBinding,
        kDoubleTapSlop,
        kDoubleTapTimeout,
        kLongPressTimeout,
        kPrimaryButton,
        kSecondaryButton,
        kTouchSlop;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:intl/intl.dart';

import '../dialogs/radio_channel_dialog.dart';
import '../l10n/app_localizations.dart';
import '../radio/radio_models.dart';
import '../sdr/sdr_fm_channel.dart';
import '../sdr/sdr_receiver.dart';
import '../sdr/sdr_viewport.dart';
import '../services/data_broker.dart';
import '../services/data_broker_client.dart';
import 'sdr_fm_channels_dialog.dart';

typedef _Band = ({String name, int low, int high, Color color});

const _airband = (
  name: 'Airband',
  low: 108000000,
  high: 137000000,
  color: Color(0xFF7A5A1E),
);
const _twoMeters = (
  name: '2m Ham Band',
  low: 144000000,
  high: 148000000,
  color: Color(0xFF8B1E1E),
);
const _weather = (
  name: 'NOAA Weather',
  low: 162400000,
  high: 162550000,
  color: Color(0xFF4E1E8B),
);
const _frsGmrs462 = (
  name: 'FRS/GMRS',
  low: 462550000,
  high: 462725000,
  color: Color(0xFF2E6B1E),
);
const _frsGmrs467 = (
  name: 'FRS/GMRS',
  low: 467550000,
  high: 467725000,
  color: Color(0xFF2E6B1E),
);
const _frsChannel4Hz = 462637500;
const _weatherHalfSlotHz = 12500;
const _frsGmrsHalfSlotHz = 6250;
final _weatherLabels = {
  for (final entry in noaaWeatherChannels.entries)
    entry.key: 'WX${entry.value}',
};
// Shared FRS/GMRS channel numbers (47 CFR 95.563) and their GMRS repeater inputs.
final _frsGmrs462Labels = {
  for (var i = 0; i < 7; i++) 462562500 + 25000 * i: '${i + 1}',
  for (var i = 0; i < 8; i++) _frsGmrs462.low + 25000 * i: '${i + 15}',
};
final _frsGmrs467Labels = {
  for (var i = 0; i < 7; i++) 467562500 + 25000 * i: '${i + 8}',
  for (var i = 0; i < 8; i++) _frsGmrs467.low + 25000 * i: '${i + 15}R',
};

const _marineShip = (
  name: 'Marine',
  low: 156025000,
  high: 157425000,
  color: Color(0xFF1E6B6B),
);
const _marineCoast = (
  name: 'Marine',
  low: 160625000,
  high: 162025000,
  color: Color(0xFF1E6B6B),
);
const _marineChannel16Hz = 156800000;
const _marineHalfSlotHz = 12500;
const _marineDuplexOffsetHz = 4600000;
// ITU RR Appendix 18: ship stations transmit on the base frequency and coast
// stations on duplex channels transmit 4.6 MHz higher.
const _marineDuplexChannels = {
  1, 2, 3, 4, 5, 7, //
  18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28,
  60, 61, 62, 63, 64, 65, 66,
  78, 79, 80, 81, 82, 83, 84, 85, 86,
};
int _marineShipHz(int channel) => channel < 60
    ? 156000000 + 50000 * channel
    : _marineShip.low + 50000 * (channel - 60);
final _marineShipLabels = {
  for (var channel = 1; channel <= 28; channel++)
    _marineShipHz(channel): '$channel',
  for (var channel = 60; channel <= 88; channel++)
    _marineShipHz(channel): '$channel',
};
final _marineCoastLabels = {
  for (final channel in _marineDuplexChannels)
    _marineShipHz(channel) + _marineDuplexOffsetHz: '$channel',
  _marineShipHz(87) + _marineDuplexOffsetHz: 'AIS1',
  _marineShipHz(88) + _marineDuplexOffsetHz: 'AIS2',
};

int _bandChannelHalfSlot(_Band band) => switch (band) {
  _weather => _weatherHalfSlotHz,
  _frsGmrs462 || _frsGmrs467 => _frsGmrsHalfSlotHz,
  _marineShip || _marineCoast => _marineHalfSlotHz,
  _ => 0,
};

Map<int, String> _bandLabels(_Band band) => switch (band) {
  _weather => _weatherLabels,
  _frsGmrs462 => _frsGmrs462Labels,
  _frsGmrs467 => _frsGmrs467Labels,
  _marineShip => _marineShipLabels,
  _marineCoast => _marineCoastLabels,
  _ => const {},
};

const _seventyCentimeters = (
  name: '70cm Ham Band',
  low: 420000000,
  high: 450000000,
  color: Color(0xFF8B1E1E),
);

const _bands = <_Band>[
  (name: '2200m Ham Band', low: 135700, high: 137800, color: Color(0xFF8B1E1E)),
  (name: '630m Ham Band', low: 472000, high: 479000, color: Color(0xFF8B1E1E)),
  (
    name: '160m Ham Band',
    low: 1800000,
    high: 2000000,
    color: Color(0xFF8B1E1E),
  ),
  (name: '80m Ham Band', low: 3500000, high: 4000000, color: Color(0xFF8B1E1E)),
  (name: '60m Ham Band', low: 5330500, high: 5406500, color: Color(0xFF8B1E1E)),
  (name: '40m Ham Band', low: 7000000, high: 7300000, color: Color(0xFF8B1E1E)),
  (
    name: '30m Ham Band',
    low: 10100000,
    high: 10150000,
    color: Color(0xFF8B1E1E),
  ),
  (
    name: '20m Ham Band',
    low: 14000000,
    high: 14350000,
    color: Color(0xFF8B1E1E),
  ),
  (
    name: '17m Ham Band',
    low: 18068000,
    high: 18168000,
    color: Color(0xFF8B1E1E),
  ),
  (
    name: '15m Ham Band',
    low: 21000000,
    high: 21450000,
    color: Color(0xFF8B1E1E),
  ),
  (
    name: '12m Ham Band',
    low: 24890000,
    high: 24990000,
    color: Color(0xFF8B1E1E),
  ),
  (
    name: '10m Ham Band',
    low: 28000000,
    high: 29700000,
    color: Color(0xFF8B1E1E),
  ),
  (
    name: '6m Ham Band',
    low: 50000000,
    high: 54000000,
    color: Color(0xFF8B1E1E),
  ),
  (
    name: 'FM Broadcast',
    low: 87500000,
    high: 108000000,
    color: Color(0xFF1E4D8B),
  ),
  _airband,
  _twoMeters,
  _marineShip,
  _marineCoast,
  _weather,
  (
    name: '1.25m Ham Band',
    low: 222000000,
    high: 225000000,
    color: Color(0xFF8B1E1E),
  ),
  _seventyCentimeters,
  _frsGmrs462,
  _frsGmrs467,
  (
    name: '33cm Ham Band',
    low: 902000000,
    high: 928000000,
    color: Color(0xFF8B1E1E),
  ),
  (
    name: '23cm Ham Band',
    low: 1240000000,
    high: 1300000000,
    color: Color(0xFF8B1E1E),
  ),
];

const _bandOverviewColors = [
  Color(0xFFFFB74D),
  Color(0xFF81C784),
  Color(0xFFF06292),
  Color(0xFFFFD54F),
  Color(0xFF4DB6AC),
  Color(0xFFBA68C8),
  Color(0xFFE57373),
];

_Band _bandService(_Band band) => switch (band) {
  _marineCoast => _marineShip,
  _frsGmrs467 => _frsGmrs462,
  _ => band,
};

Color _bandOverviewColor(int index) {
  final band = _bands[index];
  final service = _bandService(band);
  final colorIndex = service == band ? index : _bands.indexOf(service);
  return _bandOverviewColors[colorIndex % _bandOverviewColors.length];
}

int? sdrActiveBluetoothRadio() {
  final connected = DataBroker.getValueDynamic(1, 'ConnectedRadios');
  final ids = <int>[
    if (connected is List)
      for (final radio in connected)
        if (radio is Map &&
            radio['DeviceId'] is int &&
            (radio['State'] == null || radio['State'] == 'connected'))
          radio['DeviceId'] as int,
  ];
  final selected = DataBroker.getValue<int>(1, 'SelectedRadioDeviceId', -1);
  return ids.contains(selected) ? selected : ids.firstOrNull;
}

List<RadioFreqBand>? sdrRadioFrequencyBands() {
  final id = sdrActiveBluetoothRadio();
  if (id == null) return null;
  return parseFreqBands(DataBroker.getValueDynamic(id, 'FreqRanges'))
      .where(
        (band) =>
            band.lowHz > 0 &&
            band.highHz > band.lowHz &&
            band.highHz <= 0xffffffff,
      )
      .toList();
}

RadioChannelInfo? sdrCurrentVfoChannel(int id) {
  final settings = DataBroker.getValueDynamic(id, 'Settings');
  final slots = DataBroker.getValueDynamic(id, 'VfoChannels');
  if (settings is! Map || slots is! List) return null;
  for (final entry in slots.whereType<Map>()) {
    if (entry['channelId'] != settings['channelA']) continue;
    final channel = RadioChannelInfo.fromJson(entry.cast<String, dynamic>());
    if (channel.isConfigured) return channel;
  }
  return null;
}

typedef _OverviewRange = ({int low, int high});
typedef _LegendShortcut = ({
  int frequency,
  int? minSpanHz,
  _OverviewRange? channelRange,
  List<_OverviewRange> covered,
});

enum _OverviewMode {
  amRx(Color(0xFF183B66)),
  fmRx(Color(0xFF245A93)),
  fmRxTx(Color(0xFF397FC5));

  const _OverviewMode(this.color);

  final Color color;

  bool get canTransmit => this == fmRxTx;
}

int _compareRanges(_OverviewRange a, _OverviewRange b) =>
    a.low == b.low ? a.high.compareTo(b.high) : a.low.compareTo(b.low);

_OverviewRange? _overlap(_OverviewRange a, _OverviewRange b) {
  final low = math.max(a.low, b.low);
  final high = math.min(a.high, b.high);
  return low < high ? (low: low, high: high) : null;
}

/// Splits overlapping radio ranges into adjacent segments. Where ranges
/// overlap, a transmit-capable range wins over receive-only ones; otherwise
/// the narrower range wins.
List<({_OverviewRange range, int source})> _flattenBands(
  List<({_OverviewRange range, _OverviewMode mode})> bands,
) {
  final edges = {
    for (final band in bands) ...[band.range.low, band.range.high],
  }.toList()..sort();
  final out = <({_OverviewRange range, int source})>[];
  for (var i = 0; i + 1 < edges.length; i++) {
    final low = edges[i];
    final high = edges[i + 1];
    int? winner;
    for (final (index, band) in bands.indexed) {
      if (band.range.low > low || band.range.high < high) continue;
      final best = winner == null ? null : bands[winner];
      if (best == null ||
          (band.mode.canTransmit && !best.mode.canTransmit) ||
          (band.mode.canTransmit == best.mode.canTransmit &&
              band.range.high - band.range.low <
                  best.range.high - best.range.low)) {
        winner = index;
      }
    }
    if (winner == null) continue;
    final last = out.lastOrNull;
    if (last != null && last.source == winner && last.range.high == low) {
      out[out.length - 1] = (
        range: (low: last.range.low, high: high),
        source: winner,
      );
    } else {
      out.add((range: (low: low, high: high), source: winner));
    }
  }
  return out;
}

class SdrBandOverview extends StatefulWidget {
  const SdrBandOverview({
    super.key,
    required this.settings,
    required this.viewport,
    required this.onTune,
  });

  final SdrSettings settings;
  final SdrViewport viewport;
  final void Function(int frequency, {int? minSpanHz})? onTune;

  @override
  State<SdrBandOverview> createState() => _SdrBandOverviewState();
}

class _SdrBandOverviewState extends State<SdrBandOverview> {
  static const _minBandWidth = 20.0;
  static const _defaultBands = [
    _airband,
    _twoMeters,
    _marineShip,
    _marineCoast,
    _weather,
    _seventyCentimeters,
    _frsGmrs462,
    _frsGmrs467,
  ];
  final _broker = DataBrokerClient();
  int? _dragFrequency;

  List<double> _bandWidths(List<int> spans, double width) {
    final order = List.generate(spans.length, (index) => index)
      ..sort((a, b) => spans[a].compareTo(spans[b]));
    final widths = List<double>.filled(spans.length, 0);
    var remainingWidth = width;
    var remainingSpan = spans.reduce((a, b) => a + b);
    for (final index in order) {
      final span = spans[index];
      final proportionalWidth = remainingWidth * span / remainingSpan;
      final blockWidth = math.max(_minBandWidth, proportionalWidth);
      widths[index] = blockWidth;
      // Remove only the blocks that hit the minimum from the shared scale.
      if (proportionalWidth < _minBandWidth) {
        remainingWidth -= blockWidth;
        remainingSpan -= span;
      }
    }
    return widths;
  }

  @override
  void initState() {
    super.initState();
    for (final name in ['ConnectedRadios', 'SelectedRadioDeviceId']) {
      _broker.subscribe(deviceId: 1, name: name, callback: _radioChanged);
    }
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'FreqRanges',
      callback: _radioChanged,
    );
  }

  void _radioChanged(int deviceId, String name, Object? data) {
    if (mounted && (deviceId == 1 || deviceId == sdrActiveBluetoothRadio())) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _broker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final freqBands = sdrRadioFrequencyBands();
    final radioBands = <({_OverviewRange range, _OverviewMode mode})>{
      if (freqBands == null)
        for (final band in _defaultBands)
          (
            range: (low: band.low, high: band.high),
            mode: band == _airband ? _OverviewMode.amRx : _OverviewMode.fmRx,
          )
      else
        for (final band in freqBands)
          (
            range: (low: band.lowHz, high: band.highHz),
            mode: switch (band.mod) {
              1 => _OverviewMode.amRx,
              2 => _OverviewMode.fmRxTx,
              _ => _OverviewMode.fmRx,
            },
          ),
    }.toList()..sort((a, b) => _compareRanges(a.range, b.range));
    if (radioBands.isEmpty) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final mhzFormat = NumberFormat('0.###', l10n.localeName);
    final bands = _flattenBands(radioBands);
    final useful = [
      for (final (index, band) in _bands.indexed)
        if (freqBands != null || _defaultBands.contains(band))
          (
            band: band,
            range: (low: band.low, high: band.high),
            label: switch (band) {
              _twoMeters => '2 m',
              _seventyCentimeters => '70 cm',
              _weather => l10n.riWeather,
              _ => band.name,
            },
            color: _bandOverviewColor(index),
          ),
    ];
    final legend =
        <
          _Band,
          ({String label, Color color, List<_LegendShortcut> shortcuts})
        >{};
    for (final band in useful) {
      _OverviewRange? widest;
      final covered = <_OverviewRange>[];
      for (final segment in bands) {
        final clipped = _overlap(segment.range, band.range);
        if (clipped == null) continue;
        covered.add(clipped);
        if (widest == null ||
            clipped.high - clipped.low > widest.high - widest.low) {
          widest = clipped;
        }
      }
      if (widest != null) {
        final service = _bandService(band.band);
        final midpoint = (widest.low + widest.high) ~/ 2;
        var frequency = midpoint;
        int? minSpanHz;
        final halfSlot = _bandChannelHalfSlot(band.band);
        final splitService = halfSlot > 0 && band.band != _weather;
        if (band.band == _weather) {
          minSpanHz = widest.high - widest.low + 2 * halfSlot;
        } else if (splitService) {
          var fit = widest;
          final preferred = switch (band.band) {
            _frsGmrs462 => _frsChannel4Hz,
            _marineShip => _marineChannel16Hz,
            _ => null,
          };
          if (preferred != null &&
              covered.any(
                (range) => preferred >= range.low && preferred <= range.high,
              )) {
            frequency = preferred;
            fit = band.range;
          } else if (band.band == service) {
            int? channel;
            for (final hz in _bandLabels(band.band).keys) {
              if (hz >= fit.low &&
                  hz <= fit.high &&
                  (channel == null ||
                      (hz - midpoint).abs() < (channel - midpoint).abs())) {
                channel = hz;
              }
            }
            frequency = channel ?? midpoint;
          }
          minSpanHz =
              2 *
              (math.max(frequency - fit.low, fit.high - frequency) + halfSlot);
        }
        final entry = legend[service] ??= (
          label: band.label,
          color: band.color,
          shortcuts: <_LegendShortcut>[],
        );
        entry.shortcuts.add((
          frequency: frequency,
          minSpanHz: minSpanHz,
          channelRange: splitService ? band.range : null,
          covered: covered,
        ));
      }
    }
    final tune = widget.onTune;
    if (tune == null) _dragFrequency = null;
    final viewportCenter = widget.settings.frequency + widget.viewport.offsetHz;
    final center = _dragFrequency?.toDouble() ?? viewportCenter;
    final halfSpan = widget.settings.sampleRate / widget.viewport.zoom / 2;
    return Column(
      children: [
        SizedBox(
          height: 20,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = math.max(
                constraints.maxWidth,
                bands.length * _minBandWidth,
              );
              final widths = _bandWidths([
                for (final band in bands) band.range.high - band.range.low,
              ], width);
              int frequencyAt(double dx) {
                var left = 0.0;
                for (final (index, band) in bands.indexed) {
                  final blockWidth = widths[index];
                  if (dx < left + blockWidth || index == bands.length - 1) {
                    final fraction = ((dx - left) / blockWidth).clamp(0.0, 1.0);
                    final range = band.range;
                    return range.low +
                        (fraction * (range.high - range.low)).round();
                  }
                  left += blockWidth;
                }
                return bands.first.range.low;
              }

              void preview(DragUpdateDetails details) => setState(
                () => _dragFrequency = frequencyAt(details.localPosition.dx),
              );

              final row = Row(
                children: [
                  for (final (index, band) in bands.indexed)
                    _bandBlock(
                      range: band.range,
                      color: radioBands[band.source].mode.color,
                      overlays: [
                        for (final overlay in useful)
                          if (_overlap(band.range, overlay.range)
                              case final clipped?)
                            (range: clipped, color: overlay.color),
                      ],
                      width: widths[index],
                      center: center,
                      halfSpan: halfSpan,
                      tune: tune,
                      showLeadingDivider:
                          freqBands == null &&
                          (band.range.low == _marineCoast.low ||
                              band.range.low == _frsGmrs467.low),
                    ),
                ],
              );
              // Dragging previews the new position; tuning waits for release.
              final bar = GestureDetector(
                key: const ValueKey('sdr-band-overview-bar'),
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onHorizontalDragUpdate: tune == null ? null : preview,
                onHorizontalDragEnd: tune == null
                    ? null
                    : (_) {
                        final frequency = _dragFrequency;
                        setState(() => _dragFrequency = null);
                        if (frequency != null) tune(frequency);
                      },
                onHorizontalDragCancel: tune == null
                    ? null
                    : () => setState(() => _dragFrequency = null),
                child: row,
              );
              return width > constraints.maxWidth
                  ? SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: bar,
                    )
                  : bar;
            },
          ),
        ),
        Wrap(
          spacing: 8,
          children: legend.values.map((band) {
            final first = band.shortcuts.first;
            final shortcut =
                band.shortcuts.length > 1 && viewportCenter == first.frequency
                ? band.shortcuts[1]
                : first;
            final button = TextButton.icon(
              onPressed: tune == null
                  ? null
                  : () {
                      if (shortcut.minSpanHz case final span?) {
                        tune(shortcut.frequency, minSpanHz: span);
                        return;
                      }
                      final inBand = shortcut.covered.any(
                        (range) => center >= range.low && center <= range.high,
                      );
                      if (!inBand) tune(shortcut.frequency);
                    },
              icon: Icon(Icons.square, color: band.color, size: 12),
              label: Text(band.label),
            );
            if (first.channelRange == null) return button;
            final tooltip = band.shortcuts
                .map((shortcut) => shortcut.channelRange)
                .nonNulls
                .map(
                  (range) =>
                      '${mhzFormat.format(range.low / 1000000)}–'
                      '${mhzFormat.format(range.high / 1000000)} MHz',
                )
                .join('\n');
            return Tooltip(message: tooltip, child: button);
          }).toList(),
        ),
      ],
    );
  }

  Widget _bandBlock({
    required _OverviewRange range,
    required Color color,
    required List<({_OverviewRange range, Color color})> overlays,
    required double width,
    required double center,
    required double halfSpan,
    required ValueChanged<int>? tune,
    required bool showLeadingDivider,
  }) {
    final span = range.high - range.low;
    double x(num frequency) =>
        ((frequency - range.low) / span).clamp(0.0, 1.0) * width;
    final start = x(center - halfSpan);
    final end = x(center + halfSpan);
    return SizedBox(
      width: width,
      child: MouseRegion(
        cursor: tune == null ? MouseCursor.defer : SystemMouseCursors.click,
        child: GestureDetector(
          key: ValueKey(range),
          excludeFromSemantics: true,
          onTapUp: tune == null
              ? null
              : (details) {
                  final fraction = (details.localPosition.dx / width).clamp(
                    0.0,
                    1.0,
                  );
                  tune(range.low + (fraction * span).round());
                },
          child: ColoredBox(
            color: color,
            child: Stack(
              fit: StackFit.expand,
              children: [
                for (final overlay in overlays)
                  _bandOverlay(overlay.range, overlay.color, x, width),
                if (tune != null && end > start)
                  Positioned(
                    key: const ValueKey('sdr-band-window'),
                    left: start,
                    width: end - start,
                    bottom: 0,
                    height: 5,
                    child: const ColoredBox(color: Colors.white),
                  ),
                if (tune != null && center >= range.low && center <= range.high)
                  Positioned(
                    left: x(center) - 1,
                    width: 2,
                    top: 3,
                    bottom: 0,
                    child: const ColoredBox(color: Colors.white),
                  ),
                if (showLeadingDivider)
                  const Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: 1,
                    child: ColoredBox(color: Colors.black54),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bandOverlay(
    _OverviewRange range,
    Color color,
    double Function(num) x,
    double blockWidth,
  ) {
    final start = x(range.low);
    final end = x(range.high);
    // Keep very narrow bands visible without giving them a separate block.
    final width = math.max(3.0, end - start);
    return Positioned(
      key: ValueKey(('sdr-band-overlay', range)),
      left: ((start + end - width) / 2).clamp(0.0, blockWidth - width),
      width: width,
      top: 0,
      height: 10,
      child: ColoredBox(color: color),
    );
  }
}

class _FrequencyScale {
  _FrequencyScale(SdrSettings settings, this.width, SdrViewport viewport)
    : span = settings.sampleRate / viewport.zoom,
      // The first FFT bin is centered half a column inside the visible edge.
      low =
          settings.frequency -
          settings.sampleRate / 2 +
          (viewport.firstBin(settings.sampleRate) - 0.5) *
              settings.sampleRate /
              sdrFftSize;

  final double low;
  final double span;
  final double width;

  double get high => low + span;

  double x(num hz) => (hz - low) / span * width;
}

class SdrSpectrum extends StatefulWidget {
  const SdrSpectrum({
    super.key,
    required this.receiver,
    required this.viewport,
  });

  final SdrReceiver receiver;
  final SdrViewport viewport;

  @override
  State<SdrSpectrum> createState() => _SdrSpectrumState();
}

class _SdrSpectrumState extends State<SdrSpectrum> {
  final _broker = DataBrokerClient();
  final _levels = Float32List(sdrFftSize);
  late final StreamSubscription<Uint8List> _rows;
  late int _revision;
  int _levelsRevision = 0;
  bool _hasLevels = false;
  List<RadioChannelInfo> _channels = const [];
  RadioChannelInfo? _vfoChannel;
  Set<int> _selectedChannels = const {};
  bool _hoverChannel = false;
  ({int pointer, int buttons, Offset start})? _press;
  Timer? _holdTimer;
  ({_ChannelTarget target, Offset position})? _lastClick;
  Timer? _lastClickTimer;

  @override
  void initState() {
    super.initState();
    _revision = widget.receiver.revision;
    _rows = widget.receiver.rows.listen(_onRow);
    widget.receiver.addListener(_receiverChanged);
    for (final name in ['Channels', 'Settings', 'VfoChannels']) {
      _broker.subscribe(
        deviceId: DataBroker.allDevices,
        name: name,
        callback: _radioChanged,
      );
    }
    _broker.subscribe(
      deviceId: 1,
      name: 'ConnectedRadios',
      callback: _radioChanged,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'SelectedRadioDeviceId',
      callback: _radioChanged,
    );
    final id = sdrActiveBluetoothRadio();
    _channels = _readChannels(id);
    _vfoChannel = id == null ? null : sdrCurrentVfoChannel(id);
    _selectedChannels = _readSelectedChannels(id);
  }

  void _radioChanged(int deviceId, String name, Object? data) {
    final id = sdrActiveBluetoothRadio();
    if (!mounted || (deviceId != 1 && deviceId != id)) return;
    setState(() {
      if (name != 'Settings' && name != 'VfoChannels') {
        _channels = _readChannels(id);
      }
      if (name != 'Channels') {
        _vfoChannel = id == null ? null : sdrCurrentVfoChannel(id);
        if (name != 'VfoChannels') {
          _selectedChannels = _readSelectedChannels(id);
        }
      }
    });
  }

  List<RadioChannelInfo> _readChannels(int? id) {
    if (id == null) return const [];

    final raw = DataBroker.getValueDynamic(id, 'Channels');
    if (raw is! List) return const [];
    return [
      for (final value in raw.whereType<Map>())
        RadioChannelInfo.fromJson(value.cast<String, dynamic>()),
    ].where((channel) => channel.isConfigured).toList();
  }

  Set<int> _readSelectedChannels(int? id) {
    if (id == null) return const {};
    final settings = DataBroker.getValueDynamic(id, 'Settings');
    if (settings is! Map) return const {};
    return {
      if (settings['channelA'] case final int channel) channel,
      if (settings['channelB'] case final int channel) channel,
    };
  }

  void _receiverChanged() {
    if (_revision != widget.receiver.revision) {
      _revision = widget.receiver.revision;
      _hasLevels = false;
    }
    setState(() {});
  }

  void _onRow(Uint8List row) {
    for (var i = 0; i < sdrFftSize; i++) {
      _levels[i] = _hasLevels
          ? _levels[i] * 0.5 + row[i] * 0.5
          : row[i].toDouble();
    }
    _hasLevels = true;
    _levelsRevision++;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.receiver.removeListener(_receiverChanged);
    _holdTimer?.cancel();
    _lastClickTimer?.cancel();
    unawaited(_rows.cancel());
    _broker.dispose();
    super.dispose();
  }

  /// Context gestures also hit the frequency column above a channel block.
  _ChannelTarget? _channelAt(
    Offset position,
    Size size, {
    bool includeAbove = false,
  }) {
    final axisTop = size.height - _SpectrumPainter._axisHeight;
    final channelTop = axisTop - _SpectrumPainter._laneHeight;
    final inLane = position.dy >= channelTop;
    if (position.dy < 0 ||
        position.dy > axisTop ||
        (!inLane && !includeAbove)) {
      return null;
    }
    final markers = _visibleSpectrumMarkers(
      settings: widget.receiver.settings,
      viewport: widget.viewport,
      channels: _channels,
      fmChannels: widget.receiver.fmChannels,
      selectedChannels: _selectedChannels,
      width: size.width,
      vfoChannel: _vfoChannel,
      vfoLabel: _vfoLabel,
    );
    _ChannelTarget? target(_ChannelMarker marker) {
      if (marker.channelId case final int id) return (id: id, fm: false);
      if (marker.fmChannelId case final int id) return (id: id, fm: true);
      return null;
    }

    final x = position.dx;
    // Keep very narrow (zoomed-out) blocks clickable.
    const minHalfWidth = 3.0;
    for (final marker in markers) {
      final hit = target(marker);
      if (hit == null) continue;
      final center = (marker.left + marker.right) / 2;
      final half = math.max(minHalfWidth, (marker.right - marker.left) / 2);
      if (x >= center - half && x <= center + half) return hit;
    }
    if (!inLane) return null;
    for (final label in _SpectrumPainter._layoutChannelLabels(
      markers,
      size.width,
    )) {
      final drawn = label.drawn;
      if (drawn != null && x >= drawn.left && x <= drawn.right) {
        return target(label.marker);
      }
    }
    return null;
  }

  void _selectChannel(int channelId, {bool vfoB = false}) {
    final id = sdrActiveBluetoothRadio();
    if (id == null) return;
    _broker.dispatch(
      deviceId: id,
      name: vfoB ? 'ChannelChangeVfoB' : 'ChannelChangeVfoA',
      data: channelId,
      store: false,
    );
  }

  Future<void> _editChannel(_ChannelTarget target) async {
    if (target.fm) {
      final receiver = widget.receiver;
      for (final channel in receiver.fmChannels) {
        if (channel.id == target.id) {
          return showSdrFmChannelEditor(
            context,
            receiver: receiver,
            channel: channel,
          );
        }
      }
      return;
    }
    final id = sdrActiveBluetoothRadio();
    if (id == null) return;
    return showRadioChannelDialog(context, deviceId: id, channelId: target.id);
  }

  Future<void> _showChannelMenu(
    _ChannelTarget target,
    Offset globalPosition,
  ) async {
    _lastClickTimer?.cancel();
    _lastClick = null;
    final l10n = AppLocalizations.of(context);
    final receiver = widget.receiver;
    SdrFmChannel? fmChannel() => receiver.fmChannels
        .where((channel) => channel.id == target.id)
        .firstOrNull;
    final channel = target.fm ? fmChannel() : null;
    if (target.fm && channel == null) return;
    final monitoring = receiver.fmMonitorId == target.id;
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final action = await showMenu<_ChannelMenuAction>(
      context: context,
      position: RelativeRect.fromRect(
        globalPosition & Size.zero,
        Offset.zero & overlay.size,
      ),
      items: [
        if (!target.fm) ...[
          PopupMenuItem(
            value: _ChannelMenuAction.vfoA,
            child: Text(l10n.sdrSetVfoA),
          ),
          PopupMenuItem(
            value: _ChannelMenuAction.vfoB,
            child: Text(l10n.sdrSetVfoB),
          ),
          const PopupMenuDivider(),
        ],
        if (channel != null) ...[
          CheckedPopupMenuItem(
            value: _ChannelMenuAction.toggleEnabled,
            checked: channel.enabled,
            child: Text(l10n.sdrFmEnabled),
          ),
          if (channel.usage == SdrFmUsage.voice)
            PopupMenuItem(
              value: _ChannelMenuAction.toggleMonitor,
              enabled: channel.enabled,
              child: Text(
                monitoring ? l10n.sdrFmStopMonitor : l10n.sdrFmMonitor,
              ),
            ),
          const PopupMenuDivider(),
        ],
        PopupMenuItem(
          value: _ChannelMenuAction.edit,
          child: Text(l10n.commonEditEllipsis),
        ),
      ],
    );
    if (action == null || !mounted || widget.receiver != receiver) return;
    switch (action) {
      case _ChannelMenuAction.vfoA:
        _selectChannel(target.id);
      case _ChannelMenuAction.vfoB:
        _selectChannel(target.id, vfoB: true);
      case _ChannelMenuAction.toggleEnabled:
        if (channel == null) return;
        try {
          await receiver.setFmChannelEnabled(target.id, !channel.enabled);
        } on Exception {
          if (!mounted) return;
          ScaffoldMessenger.maybeOf(
            context,
          )?.showSnackBar(SnackBar(content: Text(l10n.sdrFmSaveError)));
        }
      case _ChannelMenuAction.toggleMonitor:
        final current = fmChannel();
        if (current == null ||
            !current.enabled ||
            current.usage != SdrFmUsage.voice) {
          return;
        }
        if (!monitoring || receiver.fmMonitorId == target.id) {
          receiver.monitorFm(monitoring ? null : target.id);
        }
      case _ChannelMenuAction.edit:
        await _editChannel(target);
    }
  }

  void _primaryClick(_ChannelTarget target, PointerUpEvent event) {
    final last = _lastClick;
    _lastClickTimer?.cancel();
    if (last != null &&
        last.target == target &&
        (event.localPosition - last.position).distance <= kDoubleTapSlop) {
      _lastClick = null;
      unawaited(_editChannel(target));
      return;
    }
    _lastClick = (target: target, position: event.localPosition);
    _lastClickTimer = Timer(kDoubleTapTimeout, () => _lastClick = null);
    if (!target.fm) _selectChannel(target.id);
  }

  void _clearPress() {
    _press = null;
    _holdTimer?.cancel();
    _holdTimer = null;
  }

  void _startPress(PointerDownEvent event, Size size) {
    if (_press != null) {
      _clearPress();
      return;
    }
    if (event.buttons != kPrimaryButton && event.buttons != kSecondaryButton) {
      return;
    }
    _press = (
      pointer: event.pointer,
      buttons: event.buttons,
      start: event.localPosition,
    );
    if (event.buttons != kPrimaryButton ||
        event.kind != ui.PointerDeviceKind.touch) {
      return;
    }
    final target = _channelAt(event.localPosition, size, includeAbove: true);
    if (target == null) return;
    _holdTimer = Timer(kLongPressTimeout, () {
      if (_channelAt(event.localPosition, size, includeAbove: true) != target) {
        return;
      }
      _clearPress();
      // The held pointer must not pan the plot after the menu opens.
      GestureBinding.instance.cancelPointer(event.pointer);
      unawaited(_showChannelMenu(target, event.position));
    });
  }

  void _movePress(PointerMoveEvent event) {
    final press = _press;
    if (press == null || press.pointer != event.pointer) return;
    final slop = event.kind == ui.PointerDeviceKind.touch
        ? math.min(
            kTouchSlop,
            computeHitSlop(event.kind, MediaQuery.gestureSettingsOf(context)),
          )
        : kTouchSlop;
    if (event.buttons != press.buttons ||
        (event.localPosition - press.start).distance > slop) {
      _clearPress();
    }
  }

  void _endPress(PointerUpEvent event, Size size) {
    final press = _press;
    if (press == null || press.pointer != event.pointer) return;
    _clearPress();
    if ((event.localPosition - press.start).distance > kTouchSlop) return;

    final secondary = press.buttons == kSecondaryButton;
    final target = _channelAt(press.start, size, includeAbove: secondary);
    if (target == null ||
        target !=
            _channelAt(event.localPosition, size, includeAbove: secondary)) {
      return;
    }
    if (secondary) {
      unawaited(_showChannelMenu(target, event.position));
    } else {
      _primaryClick(target, event);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return MouseRegion(
          cursor: _hoverChannel ? SystemMouseCursors.click : MouseCursor.defer,
          onHover: (event) {
            final hover = _channelAt(event.localPosition, size) != null;
            if (hover != _hoverChannel) setState(() => _hoverChannel = hover);
          },
          onExit: (_) {
            if (_hoverChannel) setState(() => _hoverChannel = false);
          },
          child: Listener(
            // A Listener stays out of the gesture arena so the parent's
            // horizontal pan drag keeps winning immediately.
            onPointerDown: (event) => _startPress(event, size),
            onPointerMove: _movePress,
            onPointerCancel: (event) {
              if (_press?.pointer == event.pointer) _clearPress();
            },
            onPointerUp: (event) => _endPress(event, size),
            child: _buildPlot(context),
          ),
        );
      },
    );
  }

  String get _vfoLabel =>
      _vfoChannel == null ? '' : AppLocalizations.of(context).riVfo;

  Widget _buildPlot(BuildContext context) {
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: _SpectrumPainter(
                settings: widget.receiver.settings,
                viewport: widget.viewport,
                channels: _channels,
                fmChannels: widget.receiver.fmChannels,
                vfoChannel: _vfoChannel,
                vfoLabel: _vfoLabel,
                selectedChannels: _selectedChannels,
                locale: Localizations.localeOf(context).toString(),
                onChannelTap: _selectChannel,
              ),
            ),
          ),
          RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: _SpectrumTracePainter(
                settings: widget.receiver.settings,
                viewport: widget.viewport,
                levels:
                    _hasLevels && widget.receiver.status == SdrStatus.connected
                    ? _levels
                    : null,
                revision: _levelsRevision,
              ),
            ),
          ),
          RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: _SpectrumOverlayPainter(
                settings: widget.receiver.settings,
                viewport: widget.viewport,
                channels: _channels,
                fmChannels: widget.receiver.fmChannels,
                vfoChannel: _vfoChannel,
                selectedChannels: _selectedChannels,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A Bluetooth radio channel slot or a saved SDR FM channel id.
typedef _ChannelTarget = ({int id, bool fm});

enum _ChannelMenuAction { vfoA, vfoB, toggleEnabled, toggleMonitor, edit }

typedef _ChannelMarker = ({
  int? channelId,
  int? fmChannelId,
  double left,
  double right,
  String label,
  Color? selectionColor,
  bool transmit,
});
typedef _ChannelLabel = ({
  _ChannelMarker marker,
  ({double left, double right, bool onLeft})? drawn,
});

List<_ChannelMarker> _visibleSpectrumMarkers({
  required SdrSettings settings,
  required SdrViewport viewport,
  required List<RadioChannelInfo> channels,
  required List<SdrFmChannel> fmChannels,
  required Set<int> selectedChannels,
  required double width,
  RadioChannelInfo? vfoChannel,
  String vfoLabel = '',
}) {
  final scale = _FrequencyScale(settings, width, viewport);
  final markers = <_ChannelMarker>[];
  void addMarker(
    int frequency,
    int halfWidth,
    String label, {
    int? channelId,
    int? fmChannelId,
    Color? selectionColor,
    bool transmit = false,
  }) {
    final left = math.max(0.0, scale.x(frequency - halfWidth));
    final right = math.min(width, scale.x(frequency + halfWidth));
    if (right <= left) return;
    markers.add((
      channelId: channelId,
      fmChannelId: fmChannelId,
      left: left,
      right: right,
      label: label,
      selectionColor: selectionColor,
      transmit: transmit,
    ));
  }

  for (final channel
      in vfoChannel == null ? channels : [...channels, vfoChannel]) {
    final isVfo = identical(channel, vfoChannel);
    final name = isVfo ? vfoLabel : channel.name.trim();
    final halfWidth = channel.bandwidth == RadioBandwidthType.wide
        ? 12500
        : 6250;
    final split =
        !channel.txDisable &&
        channel.txFreq > 0 &&
        channel.txFreq != channel.rxFreq;
    final selected = selectedChannels.contains(channel.channelId);
    final channelId = isVfo ? null : channel.channelId;
    addMarker(
      channel.rxFreq,
      halfWidth,
      split && name.isNotEmpty ? '$name RX' : name,
      channelId: channelId,
      selectionColor: selected ? Colors.white : null,
    );
    if (split) {
      addMarker(
        channel.txFreq,
        halfWidth,
        name.isEmpty ? '' : '$name TX',
        channelId: channelId,
        selectionColor: selected ? const Color(0xFFD3D3D3) : null,
        transmit: true,
      );
    }
  }
  for (final channel in fmChannels) {
    addMarker(
      channel.frequency,
      channel.wide ? 12500 : 6250,
      channel.name,
      fmChannelId: channel.id,
      selectionColor: channel.enabled ? Colors.cyanAccent : null,
    );
  }
  return markers..sort((a, b) => a.left.compareTo(b.left));
}

class _SpectrumTracePainter extends CustomPainter {
  const _SpectrumTracePainter({
    required this.settings,
    required this.viewport,
    required this.levels,
    required this.revision,
  });

  final SdrSettings settings;
  final SdrViewport viewport;
  final Float32List? levels;
  final int revision;

  @override
  void paint(Canvas canvas, Size size) {
    final values = levels;
    if (values == null) return;
    final plotBottom =
        size.height -
        _SpectrumPainter._axisHeight -
        _SpectrumPainter._laneHeight * 2;
    final plot = Rect.fromLTRB(0, 0, size.width, plotBottom);
    final trace = Path();
    final visibleBins = viewport.binCount;
    final leftBin = viewport.firstBin(settings.sampleRate);
    final start = math.max(0, leftBin.floor() - 1);
    final end = math.min(values.length, (leftBin + visibleBins).ceil() + 1);
    if (start >= end) return;
    for (var i = start; i < end; i++) {
      final x = (i - leftBin + 0.5) * size.width / visibleBins;
      final y = plot.bottom - plot.height * values[i] / 255;
      if (i == start) {
        trace.moveTo(x, y);
      } else {
        trace.lineTo(x, y);
      }
    }
    final fill = Path.from(trace)
      ..lineTo((end - leftBin - 0.5) * size.width / visibleBins, plot.bottom)
      ..lineTo((start - leftBin + 0.5) * size.width / visibleBins, plot.bottom)
      ..close();
    canvas.save();
    canvas.clipRect(plot);
    canvas.drawPath(fill, Paint()..color = const Color(0x2600E5FF));
    canvas.drawPath(
      trace,
      Paint()
        ..color = const Color(0xFF4DD0E1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SpectrumTracePainter oldDelegate) =>
      oldDelegate.settings != settings ||
      oldDelegate.viewport.zoom != viewport.zoom ||
      oldDelegate.viewport.offsetHz != viewport.offsetHz ||
      oldDelegate.revision != revision ||
      oldDelegate.levels != levels;
}

class _SpectrumOverlayPainter extends CustomPainter {
  const _SpectrumOverlayPainter({
    required this.settings,
    required this.viewport,
    required this.channels,
    required this.fmChannels,
    required this.vfoChannel,
    required this.selectedChannels,
  });

  final SdrSettings settings;
  final SdrViewport viewport;
  final List<RadioChannelInfo> channels;
  final List<SdrFmChannel> fmChannels;
  final RadioChannelInfo? vfoChannel;
  final Set<int> selectedChannels;

  @override
  void paint(Canvas canvas, Size size) {
    const axisHeight = _SpectrumPainter._axisHeight;
    const laneHeight = _SpectrumPainter._laneHeight;
    final plot = Rect.fromLTRB(
      0,
      0,
      size.width,
      size.height - axisHeight - laneHeight * 2,
    );
    final scale = _FrequencyScale(settings, size.width, viewport);
    final center = scale.x(settings.frequency + viewport.offsetHz);
    canvas.drawLine(
      Offset(center, plot.top),
      Offset(center, plot.bottom),
      Paint()
        ..color = const Color(0xFFE53935)
        ..strokeWidth = 1,
    );

    final markers = _visibleSpectrumMarkers(
      settings: settings,
      viewport: viewport,
      channels: channels,
      fmChannels: fmChannels,
      vfoChannel: vfoChannel,
      selectedChannels: selectedChannels,
      width: size.width,
    );
    canvas.save();
    canvas.clipRect(plot);
    final selectionPaint = Paint();
    for (final marker in markers) {
      final color = marker.selectionColor;
      if (color == null) continue;
      final x = (marker.left + marker.right) / 2;
      final baseY = marker.transmit ? plot.top + 8 : plot.top;
      final tipY = marker.transmit ? plot.top : plot.top + 8;
      final triangle = Path()
        ..moveTo(marker.left, baseY)
        ..lineTo(marker.right, baseY)
        ..lineTo(x, tipY)
        ..close();
      canvas.drawPath(triangle, selectionPaint..color = color);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SpectrumOverlayPainter oldDelegate) =>
      oldDelegate.settings != settings ||
      oldDelegate.viewport.zoom != viewport.zoom ||
      oldDelegate.viewport.offsetHz != viewport.offsetHz ||
      oldDelegate.channels != channels ||
      oldDelegate.fmChannels != fmChannels ||
      oldDelegate.vfoChannel != vfoChannel ||
      oldDelegate.selectedChannels != selectedChannels;
}

class _SpectrumPainter extends CustomPainter {
  _SpectrumPainter({
    required this.settings,
    required this.viewport,
    required this.channels,
    required this.fmChannels,
    required this.vfoChannel,
    required this.vfoLabel,
    required this.selectedChannels,
    required this.locale,
    this.onChannelTap,
  });

  final SdrSettings settings;
  final SdrViewport viewport;
  final List<RadioChannelInfo> channels;
  final List<SdrFmChannel> fmChannels;
  final RadioChannelInfo? vfoChannel;
  final String vfoLabel;
  final Set<int> selectedChannels;
  final String locale;
  final void Function(int channelId)? onChannelTap;

  static const _axisHeight = 22.0;
  static const _laneHeight = 18.0;
  static const _channelColor = Color(0xFFFFB300);

  @override
  SemanticsBuilderCallback get semanticsBuilder => (size) {
    final bottom = size.height - _axisHeight;
    final top = bottom - _laneHeight;
    final markers = _visibleSpectrumMarkers(
      settings: settings,
      viewport: viewport,
      channels: channels,
      fmChannels: fmChannels,
      vfoChannel: vfoChannel,
      vfoLabel: vfoLabel,
      selectedChannels: selectedChannels,
      width: size.width,
    );
    final labels = _layoutChannelLabels(markers, size.width);
    final scale = _FrequencyScale(settings, size.width, viewport);
    return [
      for (final band in [
        _marineShip,
        _marineCoast,
        _weather,
        _frsGmrs462,
        _frsGmrs467,
      ])
        for (final (label, rect) in _bandChannelLabels(
          band,
          scale,
          top - _laneHeight,
          top,
        ))
          CustomPainterSemantics(
            rect: rect,
            properties: SemanticsProperties(
              label: label,
              textDirection: ui.TextDirection.ltr,
            ),
          ),
      for (final label in labels)
        CustomPainterSemantics(
          // Drawn labels report their text + triangle; hidden ones the marker.
          rect: Rect.fromLTRB(
            label.drawn?.left ?? label.marker.left,
            top,
            label.drawn?.right ?? label.marker.right,
            bottom,
          ),
          properties: SemanticsProperties(
            label: label.marker.label,
            textDirection: ui.TextDirection.ltr,
            button: onChannelTap != null && label.marker.channelId != null,
            onTap: switch ((onChannelTap, label.marker.channelId)) {
              (final onTap?, final id?) => () => onTap(id),
              _ => null,
            },
          ),
        ),
    ];
  };

  @override
  bool shouldRebuildSemantics(_SpectrumPainter oldDelegate) =>
      oldDelegate.settings != settings ||
      oldDelegate.viewport.zoom != viewport.zoom ||
      oldDelegate.viewport.offsetHz != viewport.offsetHz ||
      oldDelegate.channels != channels ||
      oldDelegate.fmChannels != fmChannels ||
      oldDelegate.vfoChannel != vfoChannel ||
      oldDelegate.vfoLabel != vfoLabel;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = _FrequencyScale(settings, size.width, viewport);
    final markers = _visibleSpectrumMarkers(
      settings: settings,
      viewport: viewport,
      channels: channels,
      fmChannels: fmChannels,
      vfoChannel: vfoChannel,
      vfoLabel: vfoLabel,
      selectedChannels: selectedChannels,
      width: size.width,
    );
    final axisTop = size.height - _axisHeight;
    final channelTop = axisTop - _laneHeight;
    final bandTop = channelTop - _laneHeight;
    final plot = Rect.fromLTRB(0, 0, size.width, bandTop);
    final gridPaint = Paint()
      ..color = const Color(0x33FFFFFF)
      ..strokeWidth = 1;

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF000000),
    );
    canvas.drawRect(
      Rect.fromLTRB(0, bandTop, size.width, channelTop),
      Paint()..color = const Color(0xFF1C2B2E),
    );
    canvas.drawRect(
      Rect.fromLTRB(0, channelTop, size.width, axisTop),
      Paint()..color = const Color(0xFF171D1E),
    );

    for (final (index, band) in _bands.indexed) {
      final halfSlot = _bandChannelHalfSlot(band);
      final low = band.low - halfSlot;
      final high = band.high + halfSlot;
      if (high <= scale.low || low >= scale.high) continue;
      final left = math.max(0.0, scale.x(low));
      final right = math.min(size.width, scale.x(high));
      canvas.drawRect(
        Rect.fromLTRB(left, plot.top, right, plot.bottom),
        Paint()..color = band.color.withValues(alpha: 0.12),
      );
      final rect = Rect.fromLTRB(left, bandTop, right, channelTop);
      canvas.drawRect(
        rect,
        Paint()
          ..color = Color.lerp(Colors.black, _bandOverviewColor(index), 0.5)!,
      );
      for (final edge in [low, high]) {
        if (edge > scale.low && edge < scale.high) {
          canvas.drawLine(
            Offset(scale.x(edge), bandTop),
            Offset(scale.x(edge), channelTop),
            Paint()
              ..color = const Color(0xFFE53935)
              ..strokeWidth = 1.5,
          );
        }
      }
      final channels = _bandChannelLabels(band, scale, bandTop, channelTop);
      if (channels.isEmpty) {
        _drawLabel(canvas, band.name, rect);
      } else {
        final divider = Paint()..color = const Color(0x66FFFFFF);
        final edges = {
          for (final frequency in _bandLabels(band).keys) ...[
            frequency - halfSlot,
            frequency + halfSlot,
          ],
        };
        for (final edge in edges) {
          if (edge <= math.max(low, scale.low) ||
              edge >= math.min(high, scale.high)) {
            continue;
          }
          final x = scale.x(edge);
          canvas.drawLine(Offset(x, bandTop), Offset(x, channelTop), divider);
        }
        for (final (label, channelRect) in channels) {
          _drawLabel(canvas, label, channelRect);
        }
      }
    }

    final tickStep = _tickStep(scale.span, size.width);
    final digits = tickStep >= 1000000
        ? 0
        : tickStep >= 100000
        ? 1
        : tickStep >= 10000
        ? 2
        : 3;
    final format = NumberFormat(
      digits == 0 ? '0' : '0.${'0' * digits}',
      locale,
    );
    for (
      var hz = (scale.low / tickStep).ceil() * tickStep;
      hz <= scale.high;
      hz += tickStep
    ) {
      final x = scale.x(hz);
      canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), gridPaint);
      canvas.drawLine(
        Offset(x, axisTop),
        Offset(x, axisTop + 4),
        Paint()..color = const Color(0x8AFFFFFF),
      );
      _drawText(
        canvas,
        '${format.format(hz / 1000000)}M',
        Offset(x, axisTop + 5),
        11,
        const Color(0xFFFFFFFF),
        centered: true,
      );
    }

    for (var db = 0; db <= 80; db += 10) {
      final y = plot.top + plot.height * db / 80;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      if (db > 0 && db < 80) {
        _drawText(
          canvas,
          '-$db dB',
          Offset(4, y + 1),
          10,
          const Color(0x99FFFFFF),
        );
      }
    }

    for (final marker in markers) {
      canvas.drawRect(
        Rect.fromLTRB(marker.left, plot.top, marker.right, plot.bottom),
        Paint()..color = const Color(0x22FFFFFF),
      );
      final rect = Rect.fromLTRB(
        marker.left,
        channelTop + 1,
        marker.right,
        axisTop - 1,
      );
      if (rect.width < 1) {
        canvas.drawLine(
          rect.topCenter,
          rect.bottomCenter,
          Paint()..color = _channelColor,
        );
      } else {
        canvas.drawRect(
          rect,
          Paint()..color = _channelColor.withValues(alpha: 0.8),
        );
      }
    }
    _drawChannelLabels(
      canvas,
      markers,
      size.width,
      channelTop + _laneHeight / 2,
    );
  }

  static const _labelGap = 2.0;
  static const _triangleWidth = 5.0;
  static const _labelStyle = TextStyle(fontSize: 11, color: _channelColor);

  static TextPainter _labelPainter(String label) => TextPainter(
    text: TextSpan(text: label, style: _labelStyle),
    textDirection: ui.TextDirection.ltr,
    maxLines: 1,
  )..layout();

  /// Places each named marker's label on its left (preferred) or right without
  /// covering any marker or earlier label; [drawn] is null when neither fits.
  static List<_ChannelLabel> _layoutChannelLabels(
    List<_ChannelMarker> markers,
    double width,
  ) {
    const gap = _labelGap;
    final occupied = [
      for (final marker in markers) (left: marker.left, right: marker.right),
    ];
    bool fits(double left, double right) =>
        left >= gap &&
        right <= width - gap &&
        !occupied.any((span) => left < span.right && right > span.left);

    final labels = <_ChannelLabel>[];
    for (final marker in markers) {
      if (marker.label.isEmpty) continue;
      final text = _labelPainter(marker.label);
      final textWidth = text.width;
      text.dispose();
      final leftTip = marker.left - gap;
      final leftStart = leftTip - _triangleWidth - gap - textWidth;
      final rightTip = marker.right + gap;
      final rightEnd = rightTip + _triangleWidth + gap + textWidth;
      ({double left, double right, bool onLeft})? drawn;
      if (fits(leftStart - gap, leftTip)) {
        drawn = (left: leftStart, right: leftTip, onLeft: true);
      } else if (fits(rightTip, rightEnd + gap)) {
        drawn = (left: rightTip, right: rightEnd, onLeft: false);
      }
      if (drawn != null) {
        occupied.add((left: drawn.left - gap, right: drawn.right + gap));
      }
      labels.add((marker: marker, drawn: drawn));
    }
    return labels;
  }

  static void _drawChannelLabels(
    Canvas canvas,
    List<_ChannelMarker> markers,
    double width,
    double centerY,
  ) {
    final arrowPaint = Paint()..color = _channelColor;
    for (final label in _layoutChannelLabels(markers, width)) {
      final drawn = label.drawn;
      if (drawn == null) continue;
      final text = _labelPainter(label.marker.label);
      // Left: "Name ▶|block". Right: "block|◀ Name".
      final tip = drawn.onLeft ? drawn.right : drawn.left;
      final base = drawn.onLeft ? tip - _triangleWidth : tip + _triangleWidth;
      final textLeft = drawn.onLeft ? drawn.left : base + _labelGap;
      text.paint(canvas, Offset(textLeft, centerY - text.height / 2));
      text.dispose();
      canvas.drawPath(
        Path()
          ..moveTo(tip, centerY)
          ..lineTo(base, centerY - 3)
          ..lineTo(base, centerY + 3)
          ..close(),
        arrowPaint,
      );
    }
  }

  static List<(String, Rect)> _bandChannelLabels(
    _Band band,
    _FrequencyScale scale,
    double top,
    double bottom,
  ) {
    final minLabelWidth = band == _weather ? 40.0 : 16.0;
    final halfWidth = _bandChannelHalfSlot(band) * scale.width / scale.span;
    if (halfWidth * 2 < minLabelWidth) return const [];
    final visible = <(String, Rect)>[];
    for (final entry in _bandLabels(band).entries) {
      final x = scale.x(entry.key);
      final inset = math.min(halfWidth, math.min(x, scale.width - x));
      if (inset * 2 >= minLabelWidth) {
        var label = entry.value;
        if (band != _weather) {
          if (label.endsWith('R') && !_bandLabelFits(label, inset * 2)) {
            label = label.substring(0, label.length - 1);
          }
          if (!_bandLabelFits(label, inset * 2)) continue;
        }
        visible.add((label, Rect.fromLTRB(x - inset, top, x + inset, bottom)));
      }
    }
    return visible;
  }

  static int _tickStep(double span, double width) {
    final maxTicks = math.max(2, width ~/ 90);
    for (var base = 1000; ; base *= 10) {
      for (final multiplier in const [1, 2, 5]) {
        final step = base * multiplier;
        if (span / step <= maxTicks) return step;
      }
    }
  }

  static void _drawText(
    Canvas canvas,
    String text,
    Offset position,
    double fontSize,
    Color color, {
    bool centered = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: fontSize, color: color),
      ),
      textDirection: ui.TextDirection.ltr,
      maxLines: 1,
    )..layout();
    painter.paint(
      canvas,
      centered ? position - Offset(painter.width / 2, 0) : position,
    );
    painter.dispose();
  }

  static void _drawLabel(
    Canvas canvas,
    String text,
    Rect rect, {
    Color color = const Color(0xFFFFFFFF),
  }) {
    if (text.isEmpty) return;
    final painter = _bandLabelPainter(text, color);
    if (painter.width + 4 <= rect.width) {
      painter.paint(
        canvas,
        rect.center - Offset(painter.width / 2, painter.height / 2),
      );
    }
    painter.dispose();
  }

  static bool _bandLabelFits(String text, double width) {
    final painter = _bandLabelPainter(text, Colors.white);
    final fits = painter.width + 4 <= width;
    painter.dispose();
    return fits;
  }

  static TextPainter _bandLabelPainter(String text, Color color) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500),
    ),
    textDirection: ui.TextDirection.ltr,
    maxLines: 1,
  )..layout();

  @override
  bool shouldRepaint(_SpectrumPainter oldDelegate) =>
      oldDelegate.settings != settings ||
      oldDelegate.viewport.zoom != viewport.zoom ||
      oldDelegate.viewport.offsetHz != viewport.offsetHz ||
      oldDelegate.channels != channels ||
      oldDelegate.fmChannels != fmChannels ||
      oldDelegate.vfoChannel != vfoChannel ||
      oldDelegate.vfoLabel != vfoLabel ||
      oldDelegate.selectedChannels != selectedChannels ||
      oldDelegate.locale != locale;
}
