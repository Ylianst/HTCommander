// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../dialogs/dialog_utils.dart';
import '../l10n/app_localizations.dart';
import '../sdr/rtl_tcp_receiver.dart';
import 'spectrogram/spectrogram_colormap.dart';
import 'tab_menu_icon.dart';
import 'tab_visibility.dart';

class SdrTab extends StatefulWidget {
  const SdrTab({super.key, required this.receiver});

  final RtlTcpReceiver receiver;

  @override
  State<SdrTab> createState() => _SdrTabState();
}

class _SdrTabState extends State<SdrTab>
    with AutomaticKeepAliveClientMixin<SdrTab> {
  final _form = GlobalKey<FormState>();
  bool _connectionDialogOpen = false;
  late final _frequency = TextEditingController(
    text: '${widget.receiver.settings.frequency / 1000000}',
  );
  late final _gain = TextEditingController(
    text: '${(widget.receiver.settings.gain ?? 200) / 10}',
  );
  late final _ppm = TextEditingController(
    text: '${widget.receiver.settings.ppm}',
  );
  late int _sampleRate = widget.receiver.settings.sampleRate;
  late bool _manualGain = widget.receiver.settings.gain != null;
  late bool _digitalAgc = widget.receiver.settings.digitalAgc;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    for (final controller in [_frequency, _gain, _ppm]) {
      controller.dispose();
    }
    super.dispose();
  }

  int? _scaled(String? text, int scale, int min, int max) {
    final value = double.tryParse(text?.trim().replaceAll(',', '.') ?? '');
    if (value == null || !value.isFinite) return null;
    final scaled = value * scale;
    if (!scaled.isFinite || scaled < min || scaled > max) return null;
    return scaled.round();
  }

  int? _integer(String? text, int min, int max) {
    final value = int.tryParse(text?.trim() ?? '', radix: 10);
    return value != null && value >= min && value <= max ? value : null;
  }

  SdrSettings? _readSettings() {
    if (!_form.currentState!.validate()) return null;
    return (
      frequency: _scaled(_frequency.text, 1000000, 1, 0xffffffff)!,
      sampleRate: _sampleRate,
      gain: _manualGain ? _scaled(_gain.text, 10, -100, 600)! : null,
      ppm: _integer(_ppm.text, -1000, 1000)!,
      digitalAgc: _digitalAgc,
    );
  }

  void _apply() {
    final settings = _readSettings();
    if (settings != null) widget.receiver.configure(settings);
  }

  Future<void> _connect() async {
    if (_connectionDialogOpen) return;
    _connectionDialogOpen = true;
    try {
      final target = await showDialog<({String host, int port})>(
        context: context,
        builder: (_) => _SdrConnectionDialog(receiver: widget.receiver),
      );
      if (!mounted || target == null) return;
      final settings = _readSettings();
      if (settings != null) {
        await widget.receiver.connect(target.host, target.port, settings);
      }
    } finally {
      _connectionDialogOpen = false;
    }
  }

  Widget _buildHeader(AppLocalizations l10n) {
    final receiver = widget.receiver;
    final disconnected = receiver.status == SdrStatus.disconnected;
    final label = disconnected ? l10n.commonConnect : l10n.commonDisconnect;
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
          const Expanded(
            child: Text(
              'SDR',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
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
                value: 'apply',
                enabled: receiver.status == SdrStatus.connected,
                child: Text(l10n.sdrApply),
              ),
            ],
            onSelected: (value) {
              switch (value) {
                case 'connection':
                  connectionAction();
                case 'apply':
                  _apply();
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    String? Function(String?) validator, {
    required double width,
    bool enabled = true,
    TextInputType? keyboardType,
  }) => SizedBox(
    width: width,
    child: TextFormField(
      controller: controller,
      validator: validator,
      enabled: enabled,
      keyboardType: keyboardType,
      decoration: InputDecoration(labelText: label, isDense: true),
    ),
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final receiver = widget.receiver;
    return ListenableBuilder(
      listenable: receiver,
      builder: (context, _) {
        final connecting = receiver.status == SdrStatus.connecting;
        final connected = receiver.status == SdrStatus.connected;
        final status = switch (receiver.status) {
          SdrStatus.connecting => l10n.stateConnecting,
          SdrStatus.connected => l10n.stateConnected,
          SdrStatus.disconnected => l10n.stateDisconnected,
        };
        final invalid = l10n.sdrInvalidValue;
        final tuner = switch (receiver.tunerType) {
          1 => 'E4000',
          2 => 'FC0012',
          3 => 'FC0013',
          4 => 'FC2580',
          5 => 'R820T/R820T2',
          6 => 'R828D',
          _ => null,
        };
        final settings = receiver.settings;
        final format = NumberFormat(
          '0.000',
          Localizations.localeOf(context).toString(),
        );
        String mhz(num hz) => '${format.format(hz / 1000000)} MHz';
        return Column(
          children: [
            _buildHeader(l10n),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Form(
                        key: _form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tuner == null ? status : '$status · $tuner'),
                            if (receiver.error case final error?)
                              SelectableText(
                                l10n.sdrConnectionError(error),
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 12,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                _field(
                                  l10n.sdrCenterFrequency,
                                  _frequency,
                                  (value) =>
                                      _scaled(value, 1000000, 1, 0xffffffff) ==
                                          null
                                      ? invalid
                                      : null,
                                  width: 160,
                                  enabled: !connecting,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                ),
                                SizedBox(
                                  width: 145,
                                  child: DropdownButtonFormField<int>(
                                    isExpanded: true,
                                    initialValue: _sampleRate,
                                    decoration: InputDecoration(
                                      labelText: l10n.sstvReportSampleRate,
                                      isDense: true,
                                    ),
                                    items: [
                                      for (final rate in sdrSampleRates)
                                        DropdownMenuItem(
                                          value: rate,
                                          child: Text(
                                            '${format.format(rate / 1000000)} MS/s',
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                    ],
                                    onChanged: connecting
                                        ? null
                                        : (value) {
                                            if (value != null) {
                                              setState(
                                                () => _sampleRate = value,
                                              );
                                            }
                                          },
                                  ),
                                ),
                                _field(
                                  l10n.sdrFrequencyCorrection,
                                  _ppm,
                                  (value) =>
                                      _integer(value, -1000, 1000) == null
                                      ? invalid
                                      : null,
                                  width: 140,
                                  enabled: !connecting,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        signed: true,
                                      ),
                                ),
                                FilterChip(
                                  selected: _manualGain,
                                  label: Text(l10n.sdrManualGain),
                                  onSelected: connecting
                                      ? null
                                      : (value) =>
                                            setState(() => _manualGain = value),
                                ),
                                if (_manualGain)
                                  _field(
                                    l10n.sdrGain,
                                    _gain,
                                    (value) =>
                                        _scaled(value, 10, -100, 600) == null
                                        ? invalid
                                        : null,
                                    width: 100,
                                    enabled: !connecting,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          signed: true,
                                          decimal: true,
                                        ),
                                  ),
                                FilterChip(
                                  selected: _digitalAgc,
                                  label: Text(l10n.sdrDigitalAgc),
                                  onSelected: connecting
                                      ? null
                                      : (value) =>
                                            setState(() => _digitalAgc = value),
                                ),
                                OutlinedButton(
                                  onPressed: connected ? _apply : null,
                                  child: Text(l10n.sdrApply),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    sliver: SliverFillRemaining(
                      hasScrollBody: false,
                      child: Column(
                        children: [
                          if (connected)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                for (final (hz, alignment) in [
                                  (
                                    settings.frequency -
                                        settings.sampleRate / 2,
                                    Alignment.centerLeft,
                                  ),
                                  (settings.frequency, Alignment.center),
                                  (
                                    settings.frequency +
                                        settings.sampleRate / 2,
                                    Alignment.centerRight,
                                  ),
                                ])
                                  Expanded(
                                    child: FittedBox(
                                      alignment: alignment,
                                      fit: BoxFit.scaleDown,
                                      child: Text(mhz(hz)),
                                    ),
                                  ),
                              ],
                            ),
                          Expanded(
                            child: _Waterfall(
                              receiver: receiver,
                              emptyLabel: connected
                                  ? l10n.sdrWaitingForIq
                                  : l10n.sdrWaterfallHint,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SdrConnectionDialog extends StatefulWidget {
  const _SdrConnectionDialog({required this.receiver});

  final RtlTcpReceiver receiver;

  @override
  State<_SdrConnectionDialog> createState() => _SdrConnectionDialogState();
}

class _SdrConnectionDialogState extends State<_SdrConnectionDialog> {
  final _form = GlobalKey<FormState>();
  late final _host = TextEditingController(text: widget.receiver.host);
  late final _port = TextEditingController(text: '${widget.receiver.port}');

  void _connect() {
    if (!_form.currentState!.validate()) return;
    Navigator.of(
      context,
    ).pop((host: _host.text.trim(), port: int.parse(_port.text.trim())));
  }

  @override
  void dispose() {
    _host.dispose();
    _port.dispose();
    super.dispose();
  }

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
                TextFormField(
                  controller: _host,
                  autofocus: true,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.next,
                  decoration: DialogStyles.inputDecoration(
                    context,
                    labelText: l10n.sdrHost,
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? l10n.sdrInvalidValue
                      : null,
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
                const SizedBox(height: 12),
                Text(l10n.sdrTrustedNetwork),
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
        FilledButton(onPressed: _connect, child: Text(l10n.commonConnect)),
      ],
    );
  }
}

class _Waterfall extends StatefulWidget {
  const _Waterfall({required this.receiver, required this.emptyLabel});

  final RtlTcpReceiver receiver;
  final String emptyLabel;

  @override
  State<_Waterfall> createState() => _WaterfallState();
}

class _WaterfallState extends State<_Waterfall> {
  static const _height = 256;
  static final _palette = SpectrogramColormap.inferno;
  final _pixels = Uint8List(sdrFftSize * _height * 4);
  late final StreamSubscription<Uint8List> _rows;
  ui.Image? _image;
  int _head = 0;
  int _imageHead = 0;
  late int _revision;
  bool _visible = false;
  bool _rendering = false;

  @override
  void initState() {
    super.initState();
    _revision = widget.receiver.revision;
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
    if (_revision != widget.receiver.revision) {
      _revision = widget.receiver.revision;
      _head = 0;
      _pixels.fillRange(0, _pixels.length, 0);
      setState(() {
        _image?.dispose();
        _image = null;
      });
    }
    _request();
  }

  void _request() {
    if (_visible && !_rendering) widget.receiver.requestRow();
  }

  void _onRow(Uint8List levels) {
    if (!_visible) return;
    _head = (_head + _height - 1) % _height;
    var index = _head * sdrFftSize * 4;
    for (final level in levels) {
      _pixels[index++] = _palette.r[level];
      _pixels[index++] = _palette.g[level];
      _pixels[index++] = _palette.b[level];
      _pixels[index++] = 255;
    }

    final revision = _revision;
    final head = _head;
    _rendering = true;
    // Keep the rolling pixels in place; the painter draws the ring in two slices.
    ui.decodeImageFromPixels(
      _pixels,
      sdrFftSize,
      _height,
      ui.PixelFormat.rgba8888,
      (image) {
        if (!mounted) {
          image.dispose();
          return;
        }
        _rendering = false;
        if (revision == _revision) {
          setState(() {
            _image?.dispose();
            _image = image;
            _imageHead = head;
          });
        } else {
          image.dispose();
        }
        _request();
      },
    );
  }

  @override
  void dispose() {
    widget.receiver.removeListener(_receiverChanged);
    unawaited(_rows.cancel());
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    return RepaintBoundary(
      child: ColoredBox(
        color: Colors.black,
        child: SizedBox(
          width: double.infinity,
          height: 180,
          child: image == null
              ? Center(
                  child: Text(
                    widget.emptyLabel,
                    style: const TextStyle(color: Colors.white),
                  ),
                )
              : CustomPaint(painter: _WaterfallPainter(image, _imageHead)),
        ),
      ),
    );
  }
}

class _WaterfallPainter extends CustomPainter {
  const _WaterfallPainter(this.image, this.head);

  final ui.Image image;
  final int head;

  @override
  void paint(Canvas canvas, Size size) {
    final width = image.width.toDouble();
    final height = image.height.toDouble();
    final split = size.height * (height - head) / height;
    final paint = Paint()..filterQuality = FilterQuality.none;
    canvas.drawImageRect(
      image,
      Rect.fromLTRB(0, head.toDouble(), width, height),
      Rect.fromLTRB(0, 0, size.width, split),
      paint,
    );
    if (head != 0) {
      canvas.drawImageRect(
        image,
        Rect.fromLTRB(0, 0, width, head.toDouble()),
        Rect.fromLTRB(0, split, size.width, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WaterfallPainter oldDelegate) =>
      oldDelegate.image != image;
}
