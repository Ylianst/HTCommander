/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../aprs/aprs_link_policy.dart';
import '../aprs/aprs_outbox.dart';
import '../l10n/app_localizations.dart';
import 'aprs_outbox_dialog.dart';
import 'dialog_utils.dart';

enum AprsBulletinKind { general, group, announcement }

enum AprsBulletinAction { post, clear }

class AprsBulletinResult {
  final String address;
  final String text;
  final AprsLinkPolicy policy;
  const AprsBulletinResult(this.address, this.text, this.policy);
}

/// Composes or clears an APRS bulletin or announcement.
/// Returns `null` when cancelled.
Future<AprsBulletinResult?> showAprsBulletinDialog(
  BuildContext context, {
  required AprsBulletinAction action,
  required bool rfAvailable,
  required bool internetAvailable,
}) {
  return showDialog<AprsBulletinResult>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _AprsBulletinDialog(
      action: action,
      rfAvailable: rfAvailable,
      internetAvailable: internetAvailable,
    ),
  );
}

class _AprsBulletinDialog extends StatefulWidget {
  final AprsBulletinAction action;
  final bool rfAvailable;
  final bool internetAvailable;
  const _AprsBulletinDialog({
    required this.action,
    required this.rfAvailable,
    required this.internetAvailable,
  });

  @override
  State<_AprsBulletinDialog> createState() => _AprsBulletinDialogState();
}

class _AprsBulletinDialogState extends State<_AprsBulletinDialog> {
  static const _digits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  static final _letters = [
    for (var c = 0x41; c <= 0x5A; c++) String.fromCharCode(c),
  ];

  final _groupController = TextEditingController();
  final _textController = TextEditingController();
  AprsBulletinKind _kind = AprsBulletinKind.general;
  String _line = '0';
  late AprsLinkPolicy _policy;

  @override
  void initState() {
    super.initState();
    _policy = widget.rfAvailable && widget.internetAvailable
        ? AprsLinkPolicy.both
        : widget.rfAvailable
        ? AprsLinkPolicy.rfOnly
        : AprsLinkPolicy.internetOnly;
    _groupController.addListener(_onChanged);
    _textController.addListener(_onChanged);
  }

  @override
  void dispose() {
    _groupController.dispose();
    _textController.dispose();
    super.dispose();
  }

  void _onChanged() => setState(() {});

  bool get _clearing => widget.action == AprsBulletinAction.clear;

  List<String> get _lines =>
      _kind == AprsBulletinKind.announcement ? _letters : _digits;

  String get _address => switch (_kind) {
    AprsBulletinKind.general => 'BLN$_line',
    AprsBulletinKind.group => 'BLN$_line${_groupController.text}',
    AprsBulletinKind.announcement => 'BLN$_line',
  };

  AprsComposeError? get _textError {
    try {
      validateAprsBulletinText(_textController.text);
      return null;
    } on AprsComposeException catch (e) {
      return e.reason;
    }
  }

  bool _policyAvailable(AprsLinkPolicy policy) => switch (policy) {
    AprsLinkPolicy.rfOnly => widget.rfAvailable,
    AprsLinkPolicy.internetOnly => widget.internetAvailable,
    AprsLinkPolicy.both => widget.rfAvailable && widget.internetAvailable,
    AprsLinkPolicy.automatic => false,
  };

  bool get _isValid =>
      (_kind != AprsBulletinKind.group || _groupController.text.isNotEmpty) &&
      (_clearing ||
          (_textController.text.trim().isNotEmpty && _textError == null)) &&
      _policyAvailable(_policy);

  void _setKind(AprsBulletinKind kind) {
    setState(() {
      _kind = kind;
      if (!_lines.contains(_line)) _line = _lines.first;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final textError = _textError;
    final errorText = textError == null
        ? null
        : textError == AprsComposeError.tooLong
        ? l10n.aprsBulletinTooLong
        : aprsComposeErrorLabel(l10n, textError);
    return AlertDialog(
      title: Text(
        _clearing ? l10n.aprsClearBulletinTitle : l10n.aprsPostBulletinTitle,
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<AprsBulletinKind>(
                      initialValue: _kind,
                      isExpanded: true,
                      decoration: _decoration(l10n.aprsBulletinType),
                      items: [
                        for (final kind in AprsBulletinKind.values)
                          DropdownMenuItem(
                            value: kind,
                            child: Text(
                              _kindLabel(l10n, kind),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (kind) {
                        if (kind != null) _setKind(kind);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      key: ValueKey(_kind == AprsBulletinKind.announcement),
                      initialValue: _line,
                      isExpanded: true,
                      decoration: _decoration(l10n.aprsBulletinLine),
                      items: [
                        for (final line in _lines)
                          DropdownMenuItem(value: line, child: Text(line)),
                      ],
                      onChanged: (line) {
                        if (line != null) setState(() => _line = line);
                      },
                    ),
                  ),
                ],
              ),
              if (_kind == AprsBulletinKind.group) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _groupController,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    _UpperCaseFormatter(),
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Z0-9]')),
                    LengthLimitingTextInputFormatter(5),
                  ],
                  decoration: _decoration(l10n.aprsBulletinGroup),
                ),
              ],
              if (!_clearing) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _textController,
                  autofocus: true,
                  minLines: 2,
                  maxLines: 4,
                  decoration: _decoration(l10n.aprsBulletinText).copyWith(
                    errorText: errorText,
                    counterText: l10n.aprsBulletinBytes(
                      aprsTextBytes(_textController.text),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<AprsLinkPolicy>(
                initialValue: _policy,
                isExpanded: true,
                decoration: _decoration(l10n.aprsBulletinSendVia),
                items: [
                  for (final policy in const [
                    AprsLinkPolicy.rfOnly,
                    AprsLinkPolicy.internetOnly,
                    AprsLinkPolicy.both,
                  ])
                    DropdownMenuItem(
                      value: policy,
                      enabled: _policyAvailable(policy),
                      child: Text(aprsLinkPolicyLabel(l10n, policy)),
                    ),
                ],
                onChanged: (policy) {
                  if (policy != null) setState(() => _policy = policy);
                },
              ),
              const SizedBox(height: 12),
              Text(
                l10n.aprsBulletinAddress(_address),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Text(
                _clearing ? l10n.aprsClearBulletinHelp : l10n.aprsBulletinHelp,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.hintColor,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: DialogStyles.secondaryButtonStyle(context),
          child: Text(l10n.commonCancel),
        ),
        ElevatedButton(
          onPressed: _isValid
              ? () => Navigator.of(context).pop(
                  AprsBulletinResult(
                    _address,
                    _clearing ? '' : _textController.text,
                    _policy,
                  ),
                )
              : null,
          style: DialogStyles.primaryButtonStyle(context),
          child: Text(_clearing ? l10n.tabClear : l10n.aprsPostBulletin),
        ),
      ],
    );
  }

  String _kindLabel(AppLocalizations l10n, AprsBulletinKind kind) =>
      switch (kind) {
        AprsBulletinKind.general => l10n.aprsBulletinTypeGeneral,
        AprsBulletinKind.group => l10n.aprsBulletinTypeGroup,
        AprsBulletinKind.announcement => l10n.aprsBulletinTypeAnnouncement,
      };

  InputDecoration _decoration(String label) => DialogStyles.inputDecoration(
    context,
    labelText: label,
    focusColor: Colors.blue,
  );
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}
