import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'dialog_utils.dart';
import 'sstv_text_editor.dart';

/// Result returned by [SstvSendDialog] when the user confirms a transmission.
class SstvSendResult {
  /// Selected SSTV mode name (e.g. "Robot 36 Color").
  final String modeName;

  /// Width of the prepared image in pixels.
  final int width;

  /// Height of the prepared image in pixels.
  final int height;

  /// Composited image pixels packed as ARGB (0xAARRGGBB), row-major.
  final Int32List pixels;

  /// PNG-encoded bytes of the composited image, ready to be saved to disk.
  final Uint8List pngBytes;

  const SstvSendResult({
    required this.modeName,
    required this.width,
    required this.height,
    required this.pixels,
    required this.pngBytes,
  });
}

/// SSTV mode definition with name, native resolution and approximate
/// transmit time.
class _SstvModeInfo {
  final String name;
  final int width;
  final int height;
  final int transmitSeconds;

  const _SstvModeInfo(this.name, this.width, this.height, this.transmitSeconds);

  Size get size => Size(width.toDouble(), height.toDouble());

  String get transmitTimeString {
    if (transmitSeconds < 60) return '${transmitSeconds}s';
    final min = transmitSeconds ~/ 60;
    final sec = transmitSeconds % 60;
    return sec > 0 ? '${min}m ${sec}s' : '${min}m';
  }

  @override
  String toString() => '$name  ($width x $height)';
}

/// All supported SSTV modes with their native resolutions and approximate
/// transmit times (computed from the encoder timing constants).
const List<_SstvModeInfo> _sstvModes = <_SstvModeInfo>[
  _SstvModeInfo('Robot 36 Color', 320, 240, 36),
  _SstvModeInfo('Robot 72 Color', 320, 240, 73),
  _SstvModeInfo('Martin 1', 320, 256, 115),
  _SstvModeInfo('Martin 2', 320, 256, 59),
  _SstvModeInfo('Scottie 1', 320, 256, 110),
  _SstvModeInfo('Scottie 2', 320, 256, 72),
  _SstvModeInfo('Scottie DX', 320, 256, 270),
  _SstvModeInfo('Wraase SC2\u2013180', 320, 256, 183),
  _SstvModeInfo('PD 50', 320, 256, 51),
  _SstvModeInfo('PD 90', 320, 256, 91),
  _SstvModeInfo('PD 120', 640, 496, 127),
  _SstvModeInfo('PD 160', 512, 400, 162),
  _SstvModeInfo('PD 180', 640, 496, 188),
  _SstvModeInfo('PD 240', 640, 496, 249),
  _SstvModeInfo('PD 290', 800, 616, 290),
];

/// A dialog that previews how an image will be transmitted over SSTV.
///
/// Drag the image to frame the crop and add movable text layers. Confirming
/// renders the composition at the selected mode's native resolution.
class SstvSendDialog extends StatefulWidget {
  /// Source image to be transmitted. The dialog does not dispose it.
  final ui.Image sourceImage;

  /// Optional source file name shown in the dialog header.
  final String? sourceName;

  const SstvSendDialog({super.key, required this.sourceImage, this.sourceName});

  @override
  State<SstvSendDialog> createState() => _SstvSendDialogState();
}

class _SstvSendDialogState extends State<SstvSendDialog> {
  late ui.Image _source;
  int _modeIndex = 0;
  bool _busy = false;
  bool _renderFailed = false;
  Offset _crop = const Offset(0.5, 0.5);
  final _overlays = <_SstvOverlay>[];
  int? _selected;
  int? _draggedOverlay;

  @override
  void initState() {
    super.initState();
    // The caller can dispose its handle when the route pops, before it animates out.
    _source = widget.sourceImage.clone();
  }

  @override
  void didUpdateWidget(SstvSendDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sourceImage != widget.sourceImage) {
      _source.dispose();
      _source = widget.sourceImage.clone();
    }
  }

  @override
  void dispose() {
    _source.dispose();
    super.dispose();
  }

  _SstvModeInfo get _mode => _sstvModes[_modeIndex];

  _SstvComposition _composition() => _SstvComposition(
    source: _source,
    size: _mode.size,
    crop: _crop,
    overlays: List.of(_overlays),
    textDirection: Directionality.of(context),
    locale: Localizations.localeOf(context),
  );

  Future<void> _editText({int? index}) async {
    final style = await showSstvTextEditor(
      context,
      initial: index == null ? null : _overlays[index].style,
    );
    if (!mounted || style == null) return;
    setState(() {
      if (index == null) {
        _overlays.add(_SstvOverlay(style, const Offset(0.5, 0.8)));
        _selected = _overlays.length - 1;
      } else {
        _overlays[index] = _SstvOverlay(style, _overlays[index].position);
      }
    });
  }

  void _selectAt(Offset local, Size previewSize, {bool dragging = false}) {
    final composition = _composition();
    final point = local * (composition.size.width / previewSize.width);
    int? selected;
    for (var i = _overlays.length - 1; i >= 0; i--) {
      if (composition.boundsOf(_overlays[i]).contains(point)) {
        selected = i;
        break;
      }
    }
    if (dragging) _draggedOverlay = selected;
    setState(() => _selected = selected);
  }

  void _move(Offset delta, Size previewSize) {
    final composition = _composition();
    final index = _draggedOverlay;
    if (index != null) {
      final overlay = _overlays[index];
      final bounds = composition.boundsOf(overlay);
      final scaled = delta * (composition.size.width / previewSize.width);
      setState(() {
        _overlays[index] = _SstvOverlay(
          overlay.style,
          Offset(
            _shift(
              overlay.position.dx,
              scaled.dx,
              composition.size.width - bounds.width,
            ),
            _shift(
              overlay.position.dy,
              scaled.dy,
              composition.size.height - bounds.height,
            ),
          ),
        );
      });
    } else if (composition.canCrop) {
      final cropSize = composition.cropSize;
      setState(() {
        _crop = Offset(
          _shift(
            _crop.dx,
            -delta.dx * cropSize.width / previewSize.width,
            composition.sourceSize.width - cropSize.width,
          ),
          _shift(
            _crop.dy,
            -delta.dy * cropSize.height / previewSize.height,
            composition.sourceSize.height - cropSize.height,
          ),
        );
      });
    }
  }

  double _shift(double value, double delta, double range) =>
      range > 0.01 ? (value + delta / range).clamp(0.0, 1.0) : value;

  Future<void> _onSend() async {
    if (_busy) return;
    final mode = _mode;
    final composition = _composition();
    setState(() {
      _busy = true;
      _renderFailed = false;
    });
    try {
      final recorder = ui.PictureRecorder();
      composition.paint(Canvas(recorder));
      final picture = recorder.endRecording();
      final ui.Image image;
      try {
        image = await picture.toImage(mode.width, mode.height);
      } finally {
        picture.dispose();
      }
      try {
        final pixels = await _imageToArgb(image);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        if (png == null) {
          throw const FormatException('SSTV PNG encoding failed');
        }
        if (!mounted) return;
        Navigator.of(context).pop(
          SstvSendResult(
            modeName: mode.name,
            width: mode.width,
            height: mode.height,
            pixels: pixels,
            pngBytes: png.buffer.asUint8List(
              png.offsetInBytes,
              png.lengthInBytes,
            ),
          ),
        );
      } finally {
        image.dispose();
      }
    } on Exception catch (error, stack) {
      debugPrint('Failed to prepare SSTV image: $error\n$stack');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _renderFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final composition = _composition();
    final header = [
      Text(
        widget.sourceName == null
            ? l10n.sstvSendTitle
            : l10n.sstvSendTitleNamed(widget.sourceName!),
        style: DialogStyles.titleStyle,
        overflow: TextOverflow.ellipsis,
      ),
      Row(
        children: [
          Text(l10n.sstvMode),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButton<int>(
              isExpanded: true,
              value: _modeIndex,
              onChanged: _busy
                  ? null
                  : (value) {
                      if (value != null) setState(() => _modeIndex = value);
                    },
              items: [
                for (int i = 0; i < _sstvModes.length; i++)
                  DropdownMenuItem<int>(
                    value: i,
                    child: Text(
                      _sstvModes[i].toString(),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      Text(
        l10n.sstvTransmitTime(_mode.transmitTimeString),
        style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
      ),
      const SizedBox(height: 8),
    ];
    final footer = [
      if (composition.canCrop || _overlays.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            _overlays.isNotEmpty ? l10n.sstvDragText : l10n.sstvDragCrop,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ),
      if (_renderFailed)
        Text(l10n.sstvRenderFailed, style: TextStyle(color: scheme.error)),
      _buildActions(context),
    ];

    return PopScope(
      canPop: !_busy,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        constraints: const BoxConstraints(maxWidth: 960),
        child: Padding(
          padding: DialogStyles.padding,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final height = constraints.maxHeight;
              final width = constraints.constrainWidth(
                math.max(
                  math.min(464.0, constraints.maxWidth),
                  (height - 160) * composition.size.aspectRatio,
                ),
              );
              final compact =
                  height < MediaQuery.textScalerOf(context).scale(280);
              final preview = LayoutBuilder(
                builder: (context, area) => _buildPreview(
                  composition,
                  applyBoxFit(
                    BoxFit.contain,
                    composition.size,
                    Size(area.maxWidth, area.maxHeight),
                  ).destination,
                  scheme.primary,
                ),
              );
              return SizedBox(
                width: width,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  // On short screens, scroll the controls, not the canvas.
                  children: compact
                      ? [
                          SizedBox(height: height * 0.42, child: preview),
                          Flexible(
                            child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [...header, ...footer],
                              ),
                            ),
                          ),
                        ]
                      : [...header, Flexible(child: preview), ...footer],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPreview(_SstvComposition composition, Size size, Color outline) {
    final canDrag = !_busy && (composition.canCrop || _overlays.isNotEmpty);
    return Center(
      heightFactor: 1,
      child: MouseRegion(
        cursor: canDrag ? SystemMouseCursors.move : MouseCursor.defer,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onTapUp: _busy || _overlays.isEmpty
              ? null
              : (details) => _selectAt(details.localPosition, size),
          onPanStart: canDrag
              ? (details) =>
                    _selectAt(details.localPosition, size, dragging: true)
              : null,
          onPanUpdate: canDrag ? (details) => _move(details.delta, size) : null,
          child: CustomPaint(
            key: const ValueKey('sstv-preview'),
            size: size,
            painter: _SstvPreviewPainter(composition, _selected, outline),
          ),
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selected = _selected;
    return OverflowBar(
      alignment: MainAxisAlignment.spaceBetween,
      overflowAlignment: OverflowBarAlignment.end,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
              onPressed: _busy ? null : () => _editText(),
              icon: const Icon(Icons.text_fields),
              label: Text(l10n.sstvAddText),
            ),
            IconButton(
              tooltip: l10n.commonEdit,
              onPressed: _busy || selected == null
                  ? null
                  : () => _editText(index: selected),
              icon: const Icon(Icons.edit),
            ),
            IconButton(
              tooltip: l10n.commonDelete,
              onPressed: _busy || selected == null
                  ? null
                  : () => setState(() {
                      _overlays.removeAt(selected);
                      _selected = null;
                    }),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            TextButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
              style: DialogStyles.secondaryButtonStyle(context),
              child: Text(l10n.commonCancel),
            ),
            ElevatedButton(
              onPressed: _busy ? null : _onSend,
              style: DialogStyles.primaryButtonStyle(context),
              child: _busy
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.commonSend),
            ),
          ],
        ),
      ],
    );
  }
}

class _SstvOverlay {
  const _SstvOverlay(this.style, this.position);

  final SstvTextStyle style;
  final Offset position;
}

class _SstvComposition {
  _SstvComposition({
    required this.source,
    required this.size,
    required this.crop,
    required this.overlays,
    required this.textDirection,
    required this.locale,
  });

  final ui.Image source;
  final Size size;
  final Offset crop;
  final List<_SstvOverlay> overlays;
  final TextDirection textDirection;
  final Locale locale;
  EdgeInsets get _textPadding =>
      const EdgeInsets.symmetric(horizontal: 4, vertical: 2) *
      (size.width / 320);

  Size get sourceSize =>
      Size(source.width.toDouble(), source.height.toDouble());
  Size get cropSize => applyBoxFit(BoxFit.cover, sourceSize, size).source;
  bool get canCrop =>
      sourceSize.width - cropSize.width > 0.01 ||
      sourceSize.height - cropSize.height > 0.01;

  TextPainter _layout(_SstvOverlay overlay) {
    final style = overlay.style.styleForWidth(size.width);
    return TextPainter(
      text: TextSpan(text: overlay.style.text, style: style),
      textDirection: textDirection,
      locale: locale,
      maxLines: math.max(
        1,
        ((size.height - _textPadding.vertical) / (style.fontSize! * 1.3))
            .floor(),
      ),
      ellipsis: '\u2026',
    )..layout(maxWidth: size.width - _textPadding.horizontal);
  }

  Rect _bounds(_SstvOverlay overlay, TextPainter text) {
    final width = text.width + _textPadding.horizontal;
    final height = text.height + _textPadding.vertical;
    return Rect.fromLTWH(
      (size.width - width) * overlay.position.dx,
      math.max(0, size.height - height) * overlay.position.dy,
      width,
      height,
    );
  }

  Rect boundsOf(_SstvOverlay overlay) {
    final text = _layout(overlay);
    try {
      return _bounds(overlay, text);
    } finally {
      text.dispose();
    }
  }

  void paint(Canvas canvas) {
    final cropRect = Alignment(
      crop.dx * 2 - 1,
      crop.dy * 2 - 1,
    ).inscribe(cropSize, Offset.zero & sourceSize);
    final frame = Offset.zero & size;
    canvas.save();
    canvas.clipRect(frame);
    // SSTV has no alpha channel; flatten the preview and output identically.
    canvas.drawRect(frame, Paint()..color = Colors.black);
    canvas.drawImageRect(
      source,
      cropRect,
      frame,
      Paint()..filterQuality = FilterQuality.high,
    );
    for (final overlay in overlays) {
      final text = _layout(overlay);
      try {
        final bounds = _bounds(overlay, text);
        canvas.drawRect(bounds, Paint()..color = overlay.style.background);
        text.paint(
          canvas,
          bounds.topLeft + Offset(_textPadding.left, _textPadding.top),
        );
      } finally {
        text.dispose();
      }
    }
    canvas.restore();
  }
}

class _SstvPreviewPainter extends CustomPainter {
  const _SstvPreviewPainter(this.composition, this.selected, this.outline);

  final _SstvComposition composition;
  final int? selected;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / composition.size.width;
    canvas.save();
    canvas.scale(scale);
    composition.paint(canvas);
    final index = selected;
    if (index != null) {
      canvas.clipRect(Offset.zero & composition.size);
      final bounds = composition.boundsOf(composition.overlays[index]);
      canvas.drawRect(
        bounds.deflate(1 / scale),
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 / scale,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SstvPreviewPainter oldDelegate) => true;
}

/// Extracts the pixels of [image] as packed ARGB (0xAARRGGBB) integers.
Future<Int32List> _imageToArgb(ui.Image image) async {
  final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (byteData == null) {
    throw const FormatException('SSTV pixel extraction failed');
  }
  final rgba = byteData.buffer.asUint8List(
    byteData.offsetInBytes,
    byteData.lengthInBytes,
  );
  final count = image.width * image.height;
  final argb = Int32List(count);
  for (int i = 0; i < count; i++) {
    final o = i * 4;
    final r = rgba[o];
    final g = rgba[o + 1];
    final b = rgba[o + 2];
    final a = rgba[o + 3];
    argb[i] = (a << 24) | (r << 16) | (g << 8) | b;
  }
  return argb;
}
