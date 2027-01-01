import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'dialog_utils.dart';

enum _SstvFont {
  sans(['sans-serif', 'Arial', 'Helvetica', 'DejaVu Sans']),
  serif(['serif', 'Times New Roman', 'Times', 'DejaVu Serif']),
  mono(['monospace', 'Courier New', 'Menlo', 'DejaVu Sans Mono']);

  const _SstvFont(this.families);
  final List<String> families;
}

/// Text styling relative to a 320-pixel-wide frame, so it scales with the mode.
class SstvTextStyle {
  const SstvTextStyle._(
    this.text,
    this._font,
    this._size,
    this._color,
    this._background,
    this._opacity,
  );

  final String text;
  final _SstvFont _font;
  final double _size;
  final Color _color;
  final Color _background;
  final double _opacity;

  Color get background => _background.withValues(alpha: _opacity);

  TextStyle styleForWidth(double width) => TextStyle(
    color: _color,
    fontFamily: _font.families.first,
    fontFamilyFallback: _font.families.skip(1).toList(),
    fontWeight: FontWeight.bold,
    fontSize: _size * width / 320,
    height: 1.2,
  );
}

Future<SstvTextStyle?> showSstvTextEditor(
  BuildContext context, {
  SstvTextStyle? initial,
}) => showDialog<SstvTextStyle>(
  context: context,
  builder: (context) => _SstvTextEditor(initial: initial),
);

class _SstvTextEditor extends StatefulWidget {
  const _SstvTextEditor({this.initial});

  final SstvTextStyle? initial;

  @override
  State<_SstvTextEditor> createState() => _SstvTextEditorState();
}

class _SstvTextEditorState extends State<_SstvTextEditor> {
  static const _colors = [
    Color(0xffffffff),
    Color(0xff000000),
    Color(0xff808080),
    Color(0xffff4444),
    Color(0xffff9900),
    Color(0xffffff00),
    Color(0xff55dd55),
    Color(0xff00dddd),
    Color(0xff4488ff),
    Color(0xffcc66ff),
    Color(0xffff77aa),
  ];

  late final _controller = TextEditingController(text: widget.initial?.text);
  late var _font = widget.initial?._font ?? _SstvFont.sans;
  late var _size = widget.initial?._size ?? 24.0;
  late var _color = widget.initial?._color ?? Colors.white;
  late var _background = widget.initial?._background ?? Colors.black;
  late var _opacity = widget.initial?._opacity ?? 0.65;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = SstvTextStyle._(
      _controller.text.trim(),
      _font,
      _size,
      _color,
      _background,
      _opacity,
    );
    return AlertDialog(
      title: Text(widget.initial == null ? l10n.sstvAddText : l10n.commonEdit),
      scrollable: true,
      content: SizedBox(
        width: 340,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              minLines: 1,
              maxLines: 3,
              maxLength: 120,
              onChanged: (_) => setState(() {}),
              decoration: DialogStyles.inputDecoration(
                context,
                labelText: l10n.sstvOverlayText,
              ),
            ),
            DropdownButtonFormField<_SstvFont>(
              initialValue: _font,
              isExpanded: true,
              decoration: DialogStyles.inputDecoration(
                context,
                labelText: l10n.sstvFont,
              ),
              items: [
                for (final font in _SstvFont.values)
                  DropdownMenuItem(
                    value: font,
                    child: Text(
                      switch (font) {
                        _SstvFont.sans => l10n.sstvFontSans,
                        _SstvFont.serif => l10n.sstvFontSerif,
                        _SstvFont.mono => l10n.sstvFontMono,
                      },
                      style: TextStyle(
                        fontFamily: font.families.first,
                        fontFamilyFallback: font.families.skip(1).toList(),
                      ),
                    ),
                  ),
              ],
              onChanged: (font) => setState(() => _font = font!),
            ),
            const SizedBox(height: 12),
            _slider(
              l10n.sstvFontSize,
              _size,
              10,
              60,
              50,
              '${_size.round()}',
              (value) => _size = value,
            ),
            _colorField(
              context,
              l10n.sstvTextColor,
              _color,
              (value) => _color = value,
            ),
            const SizedBox(height: 8),
            _colorField(
              context,
              l10n.sstvBackgroundColor,
              _background,
              (value) => _background = value,
            ),
            const SizedBox(height: 12),
            _slider(
              l10n.sstvBackgroundOpacity,
              _opacity,
              0,
              1,
              20,
              '${(_opacity * 100).round()}%',
              (value) => _opacity = value,
            ),
            Center(
              child: ColoredBox(
                color: style.background,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Text(
                    style.text.isEmpty ? l10n.sstvOverlayText : style.text,
                    style: style.styleForWidth(320),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        ElevatedButton(
          onPressed: style.text.isEmpty
              ? null
              : () => Navigator.pop(context, style),
          style: DialogStyles.primaryButtonStyle(context),
          child: Text(widget.initial == null ? l10n.commonAdd : l10n.commonOk),
        ),
      ],
    );
  }

  Widget _slider(
    String name,
    double value,
    double min,
    double max,
    int divisions,
    String label,
    ValueChanged<double> update,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$name: $label'),
      Slider(
        value: value,
        min: min,
        max: max,
        divisions: divisions,
        label: label,
        semanticFormatterCallback: (value) => '$name: $label',
        onChanged: (value) => setState(() => update(value)),
      ),
    ],
  );

  Widget _colorField(
    BuildContext context,
    String label,
    Color value,
    ValueChanged<Color> update,
  ) => DropdownButtonFormField<Color>(
    initialValue: value,
    isExpanded: true,
    decoration: DialogStyles.inputDecoration(context, labelText: label),
    items: [
      for (final color in _colors)
        DropdownMenuItem(
          value: color,
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: color,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '#${(color.toARGB32() & 0xffffff).toRadixString(16).padLeft(6, '0').toUpperCase()}',
              ),
            ],
          ),
        ),
    ],
    onChanged: (color) => setState(() => update(color!)),
  );
}
