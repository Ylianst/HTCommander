/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../radio/data2g_fm_modem.dart' show Data2gFmModemConfig;
import '../radio/xara_modem.dart' show XaraModemConfig;
import '../services/data_broker_client.dart';
import '../services/host_bridge.dart';
import 'dialog_utils.dart';

/// The software modems whose transmit timing this dialog edits. Each keeps
/// its own `<prefix>TxKeyUpMs` / `<prefix>TxLatencyMs` settings.
enum TimingModem {
  xara(
    'Xara',
    XaraModemConfig.defaultTxKeyUpMs,
    XaraModemConfig.defaultTxLatencyMs,
  ),
  data2gFm(
    'Data2gFm',
    Data2gFmModemConfig.defaultTxKeyUpMs,
    Data2gFmModemConfig.defaultTxLatencyMs,
  );

  const TimingModem(this.prefix, this.defaultKeyUpMs, this.defaultLatencyMs);
  final String prefix;
  final int defaultKeyUpMs;
  final int defaultLatencyMs;
}

Future<void> showXaraSettingsDialog(BuildContext context) =>
    showTimingSettingsDialog(context, TimingModem.xara);

Future<void> showTimingSettingsDialog(
  BuildContext context,
  TimingModem modem,
) {
  return showDialog<void>(
    context: context,
    builder: (context) => XaraSettingsDialog(modem: modem),
  );
}

class XaraSettingsDialog extends StatefulWidget {
  const XaraSettingsDialog({super.key, this.modem = TimingModem.xara});

  final TimingModem modem;

  @override
  State<XaraSettingsDialog> createState() => _XaraSettingsDialogState();
}

class _XaraSettingsDialogState extends State<XaraSettingsDialog> {
  final _broker = DataBrokerClient();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _keyUp;
  late final TextEditingController _latency;

  TimingModem get _modem => widget.modem;
  String get _keyUpSetting => '${_modem.prefix}TxKeyUpMs';
  String get _latencySetting => '${_modem.prefix}TxLatencyMs';

  @override
  void initState() {
    super.initState();
    _keyUp = TextEditingController(
      text: _read(_keyUpSetting, _modem.defaultKeyUpMs).toString(),
    );
    _latency = TextEditingController(
      text: _read(_latencySetting, _modem.defaultLatencyMs).toString(),
    );
  }

  int _read(String setting, int defaultValue) =>
      _broker.getValue<int>(0, setting, defaultValue) ?? defaultValue;

  @override
  void dispose() {
    _keyUp.dispose();
    _latency.dispose();
    _broker.dispose();
    super.dispose();
  }

  void _restoreDefaults() {
    _formKey.currentState!.reset();
    _keyUp.text = _modem.defaultKeyUpMs.toString();
    _latency.text = _modem.defaultLatencyMs.toString();
  }

  void _apply(String setting, int value, int defaultValue) {
    if (_read(setting, defaultValue) == value) return;
    if (HostBridge.isHosted) {
      _broker.dispatch(deviceId: 0, name: setting, data: value, store: true);
    } else {
      _broker.dispatch(
        deviceId: 0,
        name: 'Set$setting',
        data: value,
        store: false,
      );
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    _apply(
      _keyUpSetting,
      int.parse(_keyUp.text.trim()),
      _modem.defaultKeyUpMs,
    );
    _apply(
      _latencySetting,
      int.parse(_latency.text.trim()),
      _modem.defaultLatencyMs,
    );
    Navigator.of(context).pop();
  }

  Widget _timingField(
    TextEditingController controller,
    String label,
    int defaultValue,
  ) {
    final l10n = AppLocalizations.of(context);
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: DialogStyles.inputDecoration(
        context,
        labelText: label,
        helperText: l10n.xaraSettingsDefaultMs(defaultValue),
      ),
      validator: (text) {
        final value = int.tryParse(text?.trim() ?? '');
        if (value == null || value < 0 || value > 5000) {
          return l10n.xaraSettingsTimingInvalid;
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final xara = _modem == TimingModem.xara;
    return AlertDialog(
      title: Text(xara ? l10n.xaraSettingsTitle : l10n.data2gSettingsTitle),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _timingField(
                  _keyUp,
                  l10n.xaraSettingsKeyUp,
                  _modem.defaultKeyUpMs,
                ),
                const SizedBox(height: 8),
                Text(l10n.xaraSettingsKeyUpHelp),
                const SizedBox(height: 20),
                _timingField(
                  _latency,
                  l10n.xaraSettingsLatency,
                  _modem.defaultLatencyMs,
                ),
                const SizedBox(height: 8),
                Text(
                  xara
                      ? l10n.xaraSettingsLatencyHelp
                      : l10n.data2gSettingsLatencyHelp,
                ),
                const SizedBox(height: 20),
                Text(
                  xara
                      ? l10n.xaraSettingsLinkWarning
                      : l10n.data2gSettingsApplyNote,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _restoreDefaults,
          style: DialogStyles.secondaryButtonStyle(context),
          child: Text(l10n.xaraSettingsRestoreDefaults),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: DialogStyles.secondaryButtonStyle(context),
          child: Text(l10n.commonCancel),
        ),
        ElevatedButton(
          onPressed: _save,
          style: DialogStyles.primaryButtonStyle(context),
          child: Text(l10n.xaraSettingsSave),
        ),
      ],
    );
  }
}
