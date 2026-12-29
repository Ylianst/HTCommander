// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../dialogs/dialog_utils.dart';
import '../l10n/app_localizations.dart';
import '../radio/radio_models.dart';
import '../sdr/sdr_receiver.dart';
import '../sdr/sdr_connection_preferences.dart';
import '../sdr/sdr_handoff.dart';
import '../sdr/sdr_viewport.dart';
import '../sdr/usb/sdr_usb_device.dart';
import '../services/data_broker.dart';
import '../services/data_broker_client.dart';
import '../services/window_service.dart';
import 'radio_panel.dart' show vfoLabelTextStyle;
import 'spectrogram/spectrogram_colormap.dart';
import 'sdr_spectrum.dart';
import 'tab_menu_icon.dart';
import 'tab_visibility.dart';

typedef SdrUsbDeviceLister = Future<List<SdrUsbDeviceInfo>> Function();

Future<List<SdrUsbDeviceInfo>> _listUsbDevices() =>
    Isolate.run(listSdrUsbDevices);

const sdrZadigUrl = 'https://www.rtl-sdr.com/tag/zadig/';

/// Whether a libusb error means Windows has no WinUSB driver bound (Zadig).
bool sdrUsbNeedsZadig(int code) =>
    defaultTargetPlatform == TargetPlatform.windows &&
    (code == sdrUsbErrorNotSupported || code == sdrUsbErrorNotFoundLibusb);

/// Platform specific advice for a libusb error, or null when there is none.
String? sdrUsbErrorHint(AppLocalizations l10n, int code) {
  final windows = defaultTargetPlatform == TargetPlatform.windows;
  return switch (code) {
    sdrUsbErrorNotFound => l10n.sdrUsbNoDevices,
    _ when sdrUsbNeedsZadig(code) => l10n.sdrUsbNeedsDriverWindows,
    // WinUSB reports a device opened by another process as access denied.
    sdrUsbErrorAccess when windows => l10n.sdrUsbBusy,
    sdrUsbErrorAccess => l10n.sdrUsbNeedsPermission,
    sdrUsbErrorBusy => l10n.sdrUsbBusy,
    sdrUsbErrorNoDevice => l10n.sdrUsbDisconnected,
    _ => null,
  };
}

class _ZadigLink extends StatelessWidget {
  const _ZadigLink();

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () =>
        launchUrl(Uri.parse(sdrZadigUrl), mode: LaunchMode.externalApplication),
    child: Text(
      AppLocalizations.of(context).sdrUsbDownloadZadig,
      style: DialogStyles.linkStyle,
    ),
  );
}

class SdrTab extends StatefulWidget {
  const SdrTab({
    super.key,
    required this.receiver,
    this.adjacentRadioDeviceId,
    @visibleForTesting this.usbDevices,
  });

  final SdrReceiver receiver;
  final int? adjacentRadioDeviceId;

  /// Lists local USB dongles; null uses libusb when this build supports it.
  final SdrUsbDeviceLister? usbDevices;

  @override
  SdrTabState createState() => SdrTabState();
}

/// The SDR tab in a detached window. It owns the SDR session while the
/// window is open and hands it back to the main window when it closes.
class DetachedSdrTab extends StatefulWidget {
  const DetachedSdrTab({super.key});

  @override
  State<DetachedSdrTab> createState() => _DetachedSdrTabState();
}

class _DetachedSdrTabState extends State<DetachedSdrTab> {
  final _receiver = SdrReceiver();
  final _tabKey = GlobalKey<SdrTabState>();
  final _broker = DataBrokerClient();
  late final DetachedSdrSession _session;

  @override
  void initState() {
    super.initState();
    _session = DetachedSdrSession(
      _receiver,
      allowConnect: DataBroker.getValue<int>(0, 'SdrSupport', 0) == 1,
    );
    _broker.subscribe(
      deviceId: 1,
      name: sdrShowFrequencyName,
      callback: (_, _, data) {
        if (data is int) _tabKey.currentState?.showFrequency(data);
      },
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'SdrSupport',
      callback: (_, _, data) {
        if (data != 1) _receiver.disconnect();
      },
    );
    windowService.closeHandlers.add(_release);
  }

  Future<void> _release() async => _session.release();

  @override
  void dispose() {
    windowService.closeHandlers.remove(_release);
    _session.dispose();
    _broker.dispose();
    _receiver.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      SdrTab(key: _tabKey, receiver: _receiver);
}

/// Shown in the main window while a detached window owns the SDR.
class SdrDetachedPlaceholder extends StatelessWidget {
  const SdrDetachedPlaceholder({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        AppLocalizations.of(context).sdrOpenInSeparateWindow,
        textAlign: TextAlign.center,
      ),
    ),
  );
}

typedef _VfoTarget = ({int deviceId, int slot});

class SdrTabState extends State<SdrTab>
    with AutomaticKeepAliveClientMixin<SdrTab> {
  final _broker = DataBrokerClient();
  bool _connectionDialogOpen = false;
  static const _maxZoom = 16;
  int _zoom = 1;
  double _panHz = 0;
  double? _panBeforeDrag;
  _VfoTarget? _trackedVfo;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _broker.subscribeMultiple(
      deviceId: 1,
      names: ['ConnectedRadios', 'SelectedRadioDeviceId'],
      callback: _radioChanged,
    );
    _broker.subscribeMultiple(
      deviceId: DataBroker.allDevices,
      names: [
        'Settings',
        'Info',
        'Channels',
        'VfoChannels',
        'FreqRanges',
        'LockState',
      ],
      callback: _radioChanged,
    );
  }

  @override
  void dispose() {
    _broker.dispose();
    super.dispose();
  }

  bool _isRadioLocked(int id) {
    final lock = _broker.getValueDynamic(id, 'LockState');
    return lock is Map && lock['isLocked'] == true;
  }

  void _radioChanged(int deviceId, String name, Object? data) {
    final activeId = sdrActiveBluetoothRadio();
    if (!mounted || (deviceId != 1 && deviceId != activeId)) return;
    setState(() {
      if (_trackedVfo case final target?) {
        final settings = _broker.getValueDynamic(target.deviceId, 'Settings');
        if (target.deviceId != activeId ||
            settings is! Map ||
            settings['channelA'] != target.slot ||
            _isRadioLocked(target.deviceId)) {
          _trackedVfo = null;
        }
      }
    });
  }

  Future<void> _openSettings() async {
    final receiver = widget.receiver;
    final settings = await showDialog<SdrSettings>(
      context: context,
      builder: (_) => _SdrSettingsDialog(settings: receiver.settings),
    );
    if (!mounted ||
        settings == null ||
        receiver.status == SdrStatus.connecting) {
      return;
    }
    final previous = receiver.settings;
    final updated = (
      frequency: previous.frequency,
      sampleRate: settings.sampleRate,
      gain: settings.gain,
      ppm: settings.ppm,
      digitalAgc: settings.digitalAgc,
    );
    if (updated.sampleRate != previous.sampleRate) {
      _resetPan();
    }
    receiver.configure(updated);
  }

  void _resetPan() {
    setState(() {
      _panHz = 0;
      _panBeforeDrag = null;
    });
  }

  double get _panLimit =>
      SdrViewport.panLimit(widget.receiver.settings.sampleRate, _zoom);

  void _zoomBy(bool zoomIn, {double anchor = 0.5}) {
    final next = zoomIn ? _zoom * 2 : _zoom ~/ 2;
    if (next < 1 || next > _maxZoom) return;
    final sampleRate = widget.receiver.settings.sampleRate;
    final offset = _panHz.clamp(-_panLimit, _panLimit);
    final spanChange = sampleRate / _zoom - sampleRate / next;
    final zoomAnchor = _trackedVfo == null ? anchor : 0.5;
    setState(() {
      _zoom = next;
      _panHz = (offset + (zoomAnchor - 0.5) * spanChange).clamp(
        -_panLimit,
        _panLimit,
      );
      _panBeforeDrag = null;
    });
  }

  List<RadioFreqBand> get _trackedBands {
    final bands = sdrRadioFrequencyBands();
    return bands == null || bands.isEmpty ? kDefaultFreqBands : bands;
  }

  void _dragPan(double dx, double width) {
    if (_panBeforeDrag == null || width <= 0 || dx == 0) return;
    final settings = widget.receiver.settings;
    final span = settings.sampleRate / _zoom;
    final center = _panFrequency(
      settings.frequency + _panHz - dx * span / width,
      _trackedVfo == null ? sdrRadioFrequencyBands() : _trackedBands,
      increasing: dx < 0,
    );
    setState(() => _panHz = center - settings.frequency);
  }

  double _panFrequency(
    double frequency,
    List<RadioFreqBand>? bands, {
    required bool increasing,
  }) {
    if (bands == null) return frequency;
    int? below;
    int? above;
    for (final band in bands) {
      if (frequency < band.lowHz) {
        above = math.min(above ?? band.lowHz, band.lowHz);
      } else if (frequency > band.highHz) {
        below = math.max(below ?? band.highHz, band.highHz);
      } else {
        return frequency;
      }
    }
    return (increasing ? above ?? below : below ?? above)?.toDouble() ??
        frequency;
  }

  double _pendingPanCenter(double before, List<RadioFreqBand>? bands) =>
      _panFrequency(
        widget.receiver.settings.frequency + _panHz,
        bands,
        increasing: _panHz >= before,
      );

  int? get _waterfallVfoFrequency {
    final tracked = _trackedVfo;
    if (tracked == null) return null;
    if (_panBeforeDrag case final before?) {
      return _pendingPanCenter(before, _trackedBands).round();
    }
    if (tracked.deviceId == widget.adjacentRadioDeviceId) return null;
    return sdrCurrentVfoChannel(tracked.deviceId)?.rxFreq;
  }

  void _finishPan({bool cancel = false}) {
    final before = _panBeforeDrag;
    if (before == null) return;
    if (cancel) {
      setState(() {
        _panBeforeDrag = null;
        _panHz = before;
      });
      return;
    }
    final settings = widget.receiver.settings;
    final limit = _panLimit;
    final tracked = _trackedVfo;
    final bands = tracked == null ? sdrRadioFrequencyBands() : _trackedBands;
    final center = _pendingPanCenter(before, bands);
    if (tracked != null) {
      _followSdrCenter(tracked, center.round(), zoom: _zoom);
      return;
    }
    final desired = center - settings.frequency;
    final inside = desired.clamp(-limit, limit);
    final excess = desired - inside;
    final shift = excess.round();
    final target = (settings.frequency + shift).clamp(1, 0xffffffff);
    // At higher zoom, the minimum retune can land in a gap behind the view.
    final tuned = _panFrequency(
      target.toDouble(),
      bands,
      increasing: target <= center,
    ).round();
    setState(() {
      _panBeforeDrag = null;
      _panHz = (desired - (tuned - settings.frequency)).clamp(-limit, limit);
    });
    _retune(tuned);
  }

  void showFrequency(int frequency, {int? minSpanHz}) {
    if (widget.receiver.status == SdrStatus.connecting) return;
    final settings = widget.receiver.settings;
    var zoom = _zoom;
    if (minSpanHz != null) {
      // Allow for the half-bin offset of the plotted frequency scale.
      final span = minSpanHz + settings.sampleRate / sdrFftSize;
      zoom = 1;
      while (zoom < _maxZoom && settings.sampleRate / (zoom * 2) >= span) {
        zoom *= 2;
      }
    }
    if (_trackedVfo case final tracked?) {
      _followSdrCenter(tracked, frequency, zoom: zoom);
      return;
    }
    final offset = (frequency - settings.frequency).toDouble();
    final limit = SdrViewport.panLimit(settings.sampleRate, zoom);
    final withinCapture = offset.abs() <= limit;
    setState(() {
      _zoom = zoom;
      _panBeforeDrag = null;
      _panHz = withinCapture ? offset : 0;
    });
    if (!withinCapture) _retune(frequency);
  }

  void _centerSdr(int frequency, {required int zoom}) {
    setState(() {
      _zoom = zoom;
      _panBeforeDrag = null;
      _panHz = 0;
    });
    _retune(frequency);
  }

  void _followSdrCenter(_VfoTarget target, int frequency, {required int zoom}) {
    final channel = sdrCurrentVfoChannel(target.deviceId);
    final bands = _trackedBands;
    final preferred = channel?.rxMod == RadioModulationType.am
        ? RadioModulationType.am
        : RadioModulationType.fm;
    final alternate = preferred == RadioModulationType.am
        ? RadioModulationType.fm
        : RadioModulationType.am;
    final modulation = isFreqAllowed(bands, frequency, preferred)
        ? preferred
        : isFreqAllowed(bands, frequency, alternate)
        ? alternate
        : null;
    if (channel == null || modulation == null) {
      _broker.logError('[SDR] Cannot track VFO to $frequency Hz.');
      _finishPan(cancel: true);
      return;
    }
    _centerSdr(frequency, zoom: zoom);
    if (channel.rxFreq != frequency || channel.rxMod != modulation) {
      _sendVfoTune(
        target.deviceId,
        channel,
        frequency,
        modulation,
        activeSlot: target.slot,
      );
    }
  }

  void _sendVfoTune(
    int deviceId,
    RadioChannelInfo channel,
    int frequency,
    RadioModulationType modulation, {
    int? activeSlot,
  }) {
    _broker.dispatch(
      deviceId: deviceId,
      name: 'VfoTune',
      data: {
        'freqHz': frequency,
        'am': modulation == RadioModulationType.am,
        'wide': channel.bandwidth == RadioBandwidthType.wide,
        'activeSlot': ?activeSlot,
      },
      store: false,
    );
  }

  void _retune(int frequency) {
    final receiver = widget.receiver;
    final settings = receiver.settings;
    if (frequency == settings.frequency) return;
    receiver.configure((
      frequency: frequency,
      sampleRate: settings.sampleRate,
      gain: settings.gain,
      ppm: settings.ppm,
      digitalAgc: settings.digitalAgc,
    ));
  }

  Widget _zoomOnScroll(
    Widget child, {
    bool finishPan = false,
    double Function(double x)? anchorAt,
  }) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerSignal: (event) {
      if (event is PointerScrollEvent && event.scrollDelta.dy != 0) {
        GestureBinding.instance.pointerSignalResolver.register(event, (_) {
          _zoomBy(
            event.scrollDelta.dy < 0,
            anchor: anchorAt?.call(event.localPosition.dx) ?? 0.5,
          );
        });
      }
    },
    onPointerUp: finishPan ? (_) => _finishPan() : null,
    onPointerCancel: finishPan ? (_) => _finishPan(cancel: true) : null,
    child: child,
  );

  List<Widget> _vfoControls(AppLocalizations l10n) {
    final id = sdrActiveBluetoothRadio();
    _VfoTarget? active;
    RadioChannelInfo? vfoChannel;
    var locked = false;
    VoidCallback? toggle;
    if (id != null) {
      final settings = _broker.getValueDynamic(id, 'Settings');
      final info = _broker.getValueDynamic(id, 'Info');
      final channels = _broker.getValueDynamic(id, 'Channels');
      locked = _isRadioLocked(id);
      if (settings is Map && settings['channelA'] is int) {
        final channelA = settings['channelA'] as int;
        final count = info is Map && info['channelCount'] is int
            ? info['channelCount'] as int
            : channels is List
            ? channels.length
            : 0;
        if (isVfoChannelId(channelA, count)) {
          active = (deviceId: id, slot: channelA);
          vfoChannel = sdrCurrentVfoChannel(id);
          if (!locked) {
            toggle = () => _broker.dispatch(
              deviceId: id,
              name: 'VfoExit',
              data: null,
              store: false,
            );
          }
        } else if (!locked &&
            isVfoChannelId(kKeypadVfoChannelId, count) &&
            channels is List) {
          final entry = channels
              .whereType<Map>()
              .where((channel) => channel['channelId'] == channelA)
              .firstOrNull;
          if (entry != null) {
            final channel = RadioChannelInfo.fromJson(
              entry.cast<String, dynamic>(),
            );
            final bands = parseFreqBands(
              _broker.getValueDynamic(id, 'FreqRanges'),
            );
            if (isFreqAllowed(bands, channel.rxFreq, channel.rxMod)) {
              toggle = () =>
                  _sendVfoTune(id, channel, channel.rxFreq, channel.rxMod);
            }
          }
        }
      }
    }
    final target = active;
    final channel = vfoChannel;
    final tracking = target != null && target == _trackedVfo;
    return [
      IconButton.filledTonal(
        tooltip: target != null ? l10n.vfoDialogExit : l10n.vfoDialogTitle,
        isSelected: target != null,
        onPressed: toggle,
        icon: const Icon(Icons.tune),
      ),
      if (target != null) ...[
        const SizedBox(width: 4),
        IconButton.filledTonal(
          tooltip: l10n.sdrVfoTracking,
          isSelected: tracking,
          onPressed: tracking
              ? () => setState(() => _trackedVfo = null)
              : locked ||
                    channel == null ||
                    widget.receiver.status == SdrStatus.connecting
              ? null
              : () {
                  setState(() => _trackedVfo = target);
                  _centerSdr(channel.rxFreq, zoom: _zoom);
                },
          icon: const Icon(Icons.link),
        ),
      ],
    ];
  }

  Widget _withPlotControls(AppLocalizations l10n, Widget child) => Stack(
    fit: StackFit.expand,
    children: [
      child,
      Positioned(
        left: 18,
        bottom: 18,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.filledTonal(
              tooltip: l10n.sdrSettings,
              onPressed: widget.receiver.status == SdrStatus.connecting
                  ? null
                  : _openSettings,
              icon: const Icon(Icons.settings),
            ),
            const SizedBox(width: 4),
            ..._vfoControls(l10n),
          ],
        ),
      ),
      Positioned(
        right: 18,
        bottom: 18,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.filledTonal(
              tooltip: l10n.sdrZoomOut,
              onPressed: _zoom > 1 ? () => _zoomBy(false) : null,
              icon: const Icon(Icons.zoom_out),
            ),
            const SizedBox(width: 4),
            IconButton.filledTonal(
              tooltip: l10n.sdrZoomIn,
              onPressed: _zoom < _maxZoom ? () => _zoomBy(true) : null,
              icon: const Icon(Icons.zoom_in),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _withWaterfallReadout(Widget waterfall) => Stack(
    fit: StackFit.expand,
    children: [
      waterfall,
      if (_waterfallVfoFrequency case final frequency?)
        Positioned(
          top: 8,
          right: 8,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  '${(frequency / 1000000).toStringAsFixed(3)} MHz',
                  style: vfoLabelTextStyle.copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
    ],
  );

  Future<void> _connect() async {
    if (_connectionDialogOpen) return;
    _connectionDialogOpen = true;
    try {
      final saved = await SdrConnectionPreferences.load();
      if (!mounted) return;
      final usbDevices =
          widget.usbDevices ?? (sdrUsbSupported ? _listUsbDevices : null);
      final source = widget.receiver.source;
      final initialTarget =
          saved ??
          switch (source) {
            SdrTcpSource(:final host, :final port) => (
              host: host,
              port: port,
              autoConnect: false,
              usb: usbDevices == null ? null : const SdrUsbSource(),
            ),
            final SdrUsbSource usb => (
              host: '127.0.0.1',
              port: 1234,
              autoConnect: false,
              usb: usb,
            ),
          };
      final target = await showDialog<SdrConnectionTarget>(
        context: context,
        builder: (_) =>
            _SdrConnectionDialog(target: initialTarget, usbDevices: usbDevices),
      );
      if (!mounted || target == null) return;
      await SdrConnectionPreferences.save(target);
      if (!mounted) return;
      final receiver = widget.receiver;
      if (receiver.status != SdrStatus.disconnected) return;
      _finishPan(cancel: true);
      await receiver.connect(target.source, receiver.settings);
    } finally {
      _connectionDialogOpen = false;
    }
  }

  Widget _buildHeader(AppLocalizations l10n) {
    final receiver = widget.receiver;
    final disconnected = receiver.status == SdrStatus.disconnected;
    final label = disconnected ? l10n.commonConnect : l10n.commonDisconnect;
    final status = switch (receiver.status) {
      SdrStatus.connecting => l10n.stateConnecting,
      SdrStatus.connected => l10n.stateConnected,
      SdrStatus.disconnected => l10n.commonDisconnect,
    };
    final tuner =
        receiver.tunerName ??
        switch (receiver.tunerType) {
          1 => 'E4000',
          2 => 'FC0012',
          3 => 'FC0013',
          4 => 'FC2580',
          5 => 'R820T/R820T2',
          6 => 'R828D',
          _ => null,
        };
    void connectionAction() {
      if (disconnected) {
        unawaited(_connect());
      } else {
        receiver.disconnect();
      }
    }

    return Container(
      height: 40,
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              tuner == null ? 'SDR - $status' : 'SDR - $status · $tuner',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ),
          SizedBox(
            height: 28,
            child: ElevatedButton(
              onPressed: connectionAction,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle: const TextStyle(fontSize: 12),
              ),
              child: Text(label),
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            child: const TabMenuIcon(),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'connection', child: Text(label)),
              PopupMenuItem(
                value: 'settings',
                enabled: receiver.status != SdrStatus.connecting,
                child: Text(l10n.sdrSettings),
              ),
            ],
            onSelected: (value) {
              switch (value) {
                case 'connection':
                  connectionAction();
                case 'settings':
                  unawaited(_openSettings());
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final receiver = widget.receiver;
    return ListenableBuilder(
      listenable: receiver,
      builder: (context, _) {
        final disconnected = receiver.status == SdrStatus.disconnected;
        final canNavigate = receiver.status != SdrStatus.connecting;
        final viewport = SdrViewport(
          zoom: _zoom,
          offsetHz: _panHz.clamp(-_panLimit, _panLimit),
        );
        final tab = Column(
          children: [
            _buildHeader(l10n),
            Expanded(
              child: _withPlotControls(
                l10n,
                CustomScrollView(
                  scrollBehavior: ScrollConfiguration.of(
                    context,
                  ).copyWith(scrollbars: false),
                  slivers: [
                    if (receiver.error case final error?)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SelectableText(
                                [
                                  l10n.sdrConnectionError(error),
                                  if (receiver.usbErrorCode case final code?)
                                    ?sdrUsbErrorHint(l10n, code),
                                ].join('\n'),
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                              if (receiver.usbErrorCode case final code?
                                  when sdrUsbNeedsZadig(code)) ...[
                                const SizedBox(height: 4),
                                const _ZadigLink(),
                              ],
                            ],
                          ),
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: SdrBandOverview(
                          settings: receiver.settings,
                          viewport: viewport,
                          onTune: canNavigate ? showFrequency : null,
                        ),
                      ),
                    ),
                    SliverLayoutBuilder(
                      builder: (context, constraints) {
                        final height = math.max(
                          0.0,
                          constraints.viewportMainAxisExtent -
                              constraints.precedingScrollExtent,
                        );
                        final bottomPadding = math.min(12.0, height);
                        final padding = EdgeInsets.fromLTRB(
                          12,
                          0,
                          12,
                          bottomPadding,
                        );
                        final plotWidth =
                            constraints.crossAxisExtent - padding.horizontal;
                        final spectrumHeight = math.min(
                          220.0,
                          (height - bottomPadding) / 2,
                        );
                        return SliverToBoxAdapter(
                          child: SizedBox(
                            height: height,
                            child: _zoomOnScroll(
                              Padding(
                                padding: padding,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onHorizontalDragStart: canNavigate
                                      ? (_) => setState(
                                          () => _panBeforeDrag = _panHz,
                                        )
                                      : null,
                                  onHorizontalDragUpdate: canNavigate
                                      ? (details) => _dragPan(
                                          details.delta.dx,
                                          plotWidth,
                                        )
                                      : null,
                                  child: Column(
                                    children: [
                                      if (spectrumHeight >= 72)
                                        SizedBox(
                                          height: spectrumHeight,
                                          child: SdrSpectrum(
                                            receiver: receiver,
                                            viewport: SdrViewport(
                                              zoom: _zoom,
                                              offsetHz: _panHz,
                                            ),
                                          ),
                                        ),
                                      Expanded(
                                        child: _withWaterfallReadout(
                                          _Waterfall(
                                            receiver: receiver,
                                            viewport: viewport,
                                            emptyLabel:
                                                switch (receiver.status) {
                                                  SdrStatus.connected =>
                                                    l10n.sdrWaitingForIq,
                                                  SdrStatus.connecting =>
                                                    l10n.stateConnecting,
                                                  SdrStatus.disconnected =>
                                                    l10n.sdrWaterfallHint,
                                                },
                                            onConnect: disconnected
                                                ? _connect
                                                : null,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              finishPan: true,
                              anchorAt: (x) => plotWidth > 0
                                  ? ((x - padding.left) / plotWidth).clamp(
                                      0.0,
                                      1.0,
                                    )
                                  : 0.5,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
        return _zoomOnScroll(tab);
      },
    );
  }
}

class _SdrSettingsDialog extends StatefulWidget {
  const _SdrSettingsDialog({required this.settings});

  final SdrSettings settings;

  @override
  State<_SdrSettingsDialog> createState() => _SdrSettingsDialogState();
}

class _SdrSettingsDialogState extends State<_SdrSettingsDialog> {
  final _form = GlobalKey<FormState>();
  late final _gain = TextEditingController(
    text: '${(widget.settings.gain ?? 200) / 10}',
  );
  late final _ppm = TextEditingController(text: '${widget.settings.ppm}');
  late int _sampleRate = widget.settings.sampleRate;
  late bool _manualGain = widget.settings.gain != null;
  late bool _digitalAgc = widget.settings.digitalAgc;

  int? _parseGain(String? text) {
    final gain = double.tryParse(text?.trim().replaceAll(',', '.') ?? '');
    if (gain == null || !gain.isFinite || gain < -10 || gain > 60) {
      return null;
    }
    return (gain * 10).round();
  }

  int? _parsePpm(String? text) {
    final ppm = int.tryParse(text?.trim() ?? '', radix: 10);
    return ppm != null && ppm >= -1000 && ppm <= 1000 ? ppm : null;
  }

  void _apply() {
    if (!_form.currentState!.validate()) return;
    Navigator.of(context).pop((
      frequency: widget.settings.frequency,
      sampleRate: _sampleRate,
      gain: _manualGain ? _parseGain(_gain.text) : null,
      ppm: _parsePpm(_ppm.text)!,
      digitalAgc: _digitalAgc,
    ));
  }

  @override
  void dispose() {
    _gain.dispose();
    _ppm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = NumberFormat(
      '0.000',
      Localizations.localeOf(context).toString(),
    );
    return AlertDialog(
      title: Text(l10n.sdrSettings),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _sampleRate,
                  decoration: DialogStyles.inputDecoration(
                    context,
                    labelText: l10n.sstvReportSampleRate,
                  ),
                  items: [
                    for (final rate in sdrSampleRates)
                      DropdownMenuItem(
                        value: rate,
                        child: Text('${format.format(rate / 1000000)} MS/s'),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _sampleRate = value);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _ppm,
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                  ),
                  decoration: DialogStyles.inputDecoration(
                    context,
                    labelText: l10n.sdrFrequencyCorrection,
                  ),
                  validator: (value) =>
                      _parsePpm(value) == null ? l10n.sdrInvalidValue : null,
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.sdrManualGain),
                  value: _manualGain,
                  onChanged: (value) =>
                      setState(() => _manualGain = value == true),
                ),
                if (_manualGain)
                  TextFormField(
                    controller: _gain,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                      decimal: true,
                    ),
                    decoration: DialogStyles.inputDecoration(
                      context,
                      labelText: l10n.sdrGain,
                    ),
                    validator: (value) =>
                        _parseGain(value) == null ? l10n.sdrInvalidValue : null,
                  ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.sdrDigitalAgc),
                  value: _digitalAgc,
                  onChanged: (value) =>
                      setState(() => _digitalAgc = value == true),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(onPressed: _apply, child: Text(l10n.sdrApply)),
      ],
    );
  }
}

class _SdrConnectionDialog extends StatefulWidget {
  const _SdrConnectionDialog({required this.target, this.usbDevices});

  final SdrConnectionTarget target;

  /// Null when this build cannot open USB dongles (only rtl_tcp is offered).
  final SdrUsbDeviceLister? usbDevices;

  @override
  State<_SdrConnectionDialog> createState() => _SdrConnectionDialogState();
}

class _SdrConnectionDialogState extends State<_SdrConnectionDialog> {
  final _form = GlobalKey<FormState>();
  late final _host = TextEditingController(text: widget.target.host);
  late final _port = TextEditingController(text: '${widget.target.port}');
  late bool _autoConnect = widget.target.autoConnect;
  late bool _usb = widget.usbDevices != null && widget.target.usb != null;
  List<SdrUsbDeviceInfo>? _devices;
  SdrUsbDeviceInfo? _device;
  String? _listError;
  int _listing = 0;

  @override
  void initState() {
    super.initState();
    if (widget.usbDevices != null) unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final lister = widget.usbDevices;
    if (lister == null) return;
    final listing = ++_listing;
    setState(() {
      _devices = null;
      _listError = null;
    });
    List<SdrUsbDeviceInfo> devices;
    String? error;
    try {
      devices = await lister();
    } catch (e) {
      devices = const [];
      error = '$e';
    }
    if (!mounted || listing != _listing) return;
    final previous = _device == null
        ? widget.target.usb
        : SdrUsbSource(path: _device!.path, serial: _device!.serial);
    setState(() {
      _devices = devices;
      _listError = error;
      _device = _match(devices, previous);
    });
  }

  static SdrUsbDeviceInfo? _match(
    List<SdrUsbDeviceInfo> devices,
    SdrUsbSource? wanted,
  ) {
    if (devices.isEmpty) return null;
    if (wanted != null) {
      for (final device in devices) {
        if (device.path == wanted.path && device.serial == wanted.serial) {
          return device;
        }
      }
      if (wanted.serial.isNotEmpty) {
        for (final device in devices) {
          if (device.serial == wanted.serial) return device;
        }
      }
    }
    return devices.firstWhere(
      (device) => device.accessible,
      orElse: () => devices.first,
    );
  }

  void _connect() {
    final device = _device;
    if (_usb && device == null) return;
    if (!_form.currentState!.validate()) return;
    // The rtl_tcp address is kept while USB is selected, even if edited to an
    // invalid value.
    final port = int.tryParse(_port.text.trim());
    final validTcp =
        _host.text.trim().isNotEmpty &&
        port != null &&
        port >= 1 &&
        port <= 65535;
    Navigator.of(context).pop((
      host: validTcp ? _host.text.trim() : widget.target.host,
      port: validTcp ? port : widget.target.port,
      autoConnect: _autoConnect,
      usb: _usb
          ? SdrUsbSource(path: device!.path, serial: device.serial)
          : null,
    ));
  }

  @override
  void dispose() {
    _listing++;
    _host.dispose();
    _port.dispose();
    super.dispose();
  }

  List<Widget> _buildUsb(AppLocalizations l10n) {
    final devices = _devices;
    final device = _device;
    final hint = switch (device) {
      _ when _listError != null => l10n.sdrConnectionError(_listError!),
      _ when devices != null && devices.isEmpty => l10n.sdrUsbNoDevices,
      final SdrUsbDeviceInfo device when !device.accessible =>
        sdrUsbErrorHint(l10n, device.status) ??
            l10n.sdrConnectionError('${device.status}'),
      _ => null,
    };
    return [
      Row(
        children: [
          Expanded(
            child: devices == null
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: LinearProgressIndicator(),
                  )
                : DropdownButtonFormField<SdrUsbDeviceInfo>(
                    key: ValueKey(devices),
                    initialValue: device,
                    isExpanded: true,
                    decoration: DialogStyles.inputDecoration(
                      context,
                      labelText: l10n.sdrUsbDevice,
                    ),
                    items: [
                      for (final device in devices)
                        DropdownMenuItem(
                          value: device,
                          child: Text(
                            device.displayName,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() => _device = value),
                  ),
          ),
          IconButton(
            tooltip: l10n.sdrUsbRefresh,
            onPressed: devices == null ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      if (hint != null) ...[
        const SizedBox(height: 8),
        Text(
          hint,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        if (device != null &&
            !device.accessible &&
            sdrUsbNeedsZadig(device.status)) ...[
          const SizedBox(height: 4),
          const _ZadigLink(),
        ],
      ],
    ];
  }

  List<Widget> _buildTcp(AppLocalizations l10n) => [
    TextFormField(
      controller: _host,
      autofocus: !_usb,
      keyboardType: TextInputType.url,
      textInputAction: TextInputAction.next,
      decoration: DialogStyles.inputDecoration(
        context,
        labelText: l10n.sdrHost,
      ),
      validator: (value) =>
          value == null || value.trim().isEmpty ? l10n.sdrInvalidValue : null,
    ),
    const SizedBox(height: 12),
    TextFormField(
      controller: _port,
      keyboardType: TextInputType.number,
      onFieldSubmitted: (_) => _connect(),
      decoration: DialogStyles.inputDecoration(
        context,
        labelText: l10n.sdrPort,
      ),
      validator: (text) {
        final port = int.tryParse(text?.trim() ?? '');
        return port == null || port < 1 || port > 65535
            ? l10n.sdrInvalidValue
            : null;
      },
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text('SDR - ${l10n.commonConnect}'),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.usbDevices != null) ...[
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(
                        value: true,
                        icon: const Icon(Icons.usb),
                        label: Text(l10n.sdrSourceUsb),
                      ),
                      ButtonSegment(
                        value: false,
                        icon: const Icon(Icons.lan_outlined),
                        label: Text(l10n.sdrSourceNetwork),
                      ),
                    ],
                    selected: {_usb},
                    onSelectionChanged: (value) =>
                        setState(() => _usb = value.first),
                  ),
                  const SizedBox(height: 16),
                ],
                ...(_usb ? _buildUsb(l10n) : _buildTcp(l10n)),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.sdrReconnectOnStartup),
                  value: _autoConnect,
                  onChanged: (value) =>
                      setState(() => _autoConnect = value == true),
                ),
                if (!_usb) Text(l10n.sdrTrustedNetwork),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _usb && _device == null ? null : _connect,
          child: Text(l10n.commonConnect),
        ),
      ],
    );
  }
}

class _Waterfall extends StatefulWidget {
  const _Waterfall({
    required this.receiver,
    required this.emptyLabel,
    required this.viewport,
    this.onConnect,
  });

  final SdrReceiver receiver;
  final String emptyLabel;
  final SdrViewport viewport;
  final VoidCallback? onConnect;

  @override
  State<_Waterfall> createState() => _WaterfallState();
}

class _WaterfallState extends State<_Waterfall> {
  static const _height = 256;
  static const _tileHeight = 32;
  static const _rowBytes = sdrFftSize * 4;
  static const _tileBytes = _rowBytes * _tileHeight;
  static final _palette = SpectrogramColormap.inferno;
  final _pixels = Uint8List(_rowBytes * _height);
  final _tiles = List<ui.Image?>.filled(_height ~/ _tileHeight, null);
  final _dirtyTiles = <int>{};
  late final StreamSubscription<Uint8List> _rows;
  int _head = 0;
  int _rowCount = 0;
  int _imageHead = 0;
  int _imageRowCount = 0;
  late int _revision;
  late SdrSettings _settings;
  int _generation = 0;
  bool _visible = false;
  bool _rendering = false;

  @override
  void initState() {
    super.initState();
    _revision = widget.receiver.revision;
    _settings = widget.receiver.settings;
    _rows = widget.receiver.rows.listen(_onRow);
    widget.receiver.addListener(_receiverChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TabVisibility.of(context);
    _request();
  }

  void _receiverChanged() {
    final receiver = widget.receiver;
    final previous = _settings;
    _settings = receiver.settings;
    if (_revision != receiver.revision) {
      _revision = receiver.revision;
      if (receiver.status != SdrStatus.connected) {
        _generation++;
        _head = 0;
        _rowCount = 0;
        _dirtyTiles.clear();
        setState(() {
          _imageRowCount = 0;
          _disposeTiles();
        });
      } else if (previous.sampleRate == _settings.sampleRate &&
          previous.frequency != _settings.frequency) {
        // Keep history across retunes, moved so old signals stay aligned.
        _shift(
          (_settings.frequency - previous.frequency) *
              sdrFftSize /
              _settings.sampleRate,
        );
      }
    }
    _request();
  }

  void _shift(double bins) {
    final shift = bins.round();
    if (shift == 0 || _rowCount == 0) return;
    final bytes = shift.abs().clamp(0, sdrFftSize) * 4;
    for (var i = 0; i < _rowCount; i++) {
      final row = (_head + i) % _height;
      final start = row * _rowBytes;
      final end = start + _rowBytes;
      if (shift > 0) {
        _pixels.setRange(start, end - bytes, _pixels, start + bytes);
        _pixels.fillRange(end - bytes, end, 0);
      } else {
        _pixels.setRange(start + bytes, end, _pixels, start);
        _pixels.fillRange(start, start + bytes, 0);
      }
      _dirtyTiles.add(row ~/ _tileHeight);
    }
    _generation++;
    _render();
  }

  void _request() {
    if (_visible &&
        !_rendering &&
        widget.receiver.status == SdrStatus.connected) {
      widget.receiver.requestRow();
    }
  }

  void _onRow(Uint8List levels) {
    if (!_visible || widget.receiver.status != SdrStatus.connected) return;
    _head = (_head + _height - 1) % _height;
    _rowCount = math.min(_rowCount + 1, _height);
    var index = _head * _rowBytes;
    for (final level in levels) {
      _pixels[index++] = _palette.r[level];
      _pixels[index++] = _palette.g[level];
      _pixels[index++] = _palette.b[level];
      _pixels[index++] = 255;
    }
    _dirtyTiles.add(_head ~/ _tileHeight);
    _render();
  }

  void _render() {
    if (_rendering || _dirtyTiles.isEmpty) return;
    final generation = _generation;
    final head = _head;
    final rowCount = _rowCount;
    final dirty = _dirtyTiles.toList();
    _dirtyTiles.clear();
    _rendering = true;
    final rendered = <int, ui.Image>{};
    for (final tile in dirty) {
      ui.decodeImageFromPixels(
        Uint8List.sublistView(
          _pixels,
          tile * _tileBytes,
          (tile + 1) * _tileBytes,
        ),
        sdrFftSize,
        _tileHeight,
        ui.PixelFormat.rgba8888,
        (image) {
          rendered[tile] = image;
          if (rendered.length != dirty.length) return;
          _rendering = false;
          // Commit together so retunes never mix old and shifted tiles.
          if (mounted && generation == _generation) {
            setState(() {
              for (final entry in rendered.entries) {
                _tiles[entry.key]?.dispose();
                _tiles[entry.key] = entry.value;
              }
              _imageHead = head;
              _imageRowCount = rowCount;
            });
          } else {
            for (final image in rendered.values) {
              image.dispose();
            }
          }
          if (!mounted) return;
          _render();
          _request();
        },
      );
    }
  }

  void _disposeTiles() {
    for (var i = 0; i < _tiles.length; i++) {
      _tiles[i]?.dispose();
      _tiles[i] = null;
    }
  }

  @override
  void dispose() {
    widget.receiver.removeListener(_receiverChanged);
    unawaited(_rows.cancel());
    _disposeTiles();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ColoredBox(
        color: Colors.black,
        child: SizedBox(
          width: double.infinity,
          child: _imageRowCount == 0
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          widget.emptyLabel,
                          style: const TextStyle(color: Colors.white),
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (widget.onConnect != null) const SizedBox(height: 16),
                      if (widget.onConnect case final connect?)
                        Flexible(
                          child: OutlinedButton(
                            onPressed: connect,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                            ),
                            child: Text(
                              AppLocalizations.of(context).commonConnect,
                            ),
                          ),
                        ),
                    ],
                  ),
                )
              : CustomPaint(
                  key: const ValueKey('sdr-waterfall'),
                  painter: _WaterfallPainter(
                    List.of(_tiles),
                    _imageHead,
                    _imageRowCount,
                    widget.viewport.firstBin(
                      widget.receiver.settings.sampleRate,
                    ),
                    widget.viewport.binCount,
                  ),
                ),
        ),
      ),
    );
  }
}

class _WaterfallPainter extends CustomPainter {
  const _WaterfallPainter(
    this.tiles,
    this.head,
    this.rowCount,
    this.left,
    this.binCount,
  );

  final List<ui.Image?> tiles;
  final int head;
  final int rowCount;
  final double left;
  final double binCount;

  @override
  void paint(Canvas canvas, Size size) {
    final right = left + binCount;
    const height = _WaterfallState._height;
    const tileHeight = _WaterfallState._tileHeight;
    final paint = Paint()..filterQuality = FilterQuality.none;
    for (var drawn = 0; drawn < rowCount;) {
      final row = (head + drawn) % height;
      final top = row % tileHeight;
      final count = math.min(tileHeight - top, rowCount - drawn);
      canvas.drawImageRect(
        tiles[row ~/ tileHeight]!,
        Rect.fromLTRB(left, top.toDouble(), right, (top + count).toDouble()),
        Rect.fromLTRB(
          0,
          size.height * drawn / height,
          size.width,
          size.height * (drawn + count) / height,
        ),
        paint,
      );
      drawn += count;
    }
  }

  @override
  bool shouldRepaint(_WaterfallPainter oldDelegate) =>
      oldDelegate.tiles != tiles ||
      oldDelegate.left != left ||
      oldDelegate.binCount != binCount;
}
