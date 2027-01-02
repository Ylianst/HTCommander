// Copyright 2027 Ylian Saint-Hilaire - Apache 2.0
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../dialogs/dialog_utils.dart';
import '../l10n/app_localizations.dart';
import '../sdr/sdr_fm_channel.dart';
import '../sdr/sdr_receiver.dart';

enum _ChannelAction { edit, delete }

Future<SdrFmChannel?> showSdrFmChannelEditorDialog(
  BuildContext context, {
  required int seedFrequency,
  SdrFmChannel? channel,
}) => showDialog<SdrFmChannel>(
  context: context,
  builder: (_) =>
      _ChannelEditor(channel: channel, seedFrequency: seedFrequency),
);

/// Opens the editor for one saved FM [channel] and saves the result.
Future<void> showSdrFmChannelEditor(
  BuildContext context, {
  required SdrReceiver receiver,
  required SdrFmChannel channel,
}) async {
  final edited = await showSdrFmChannelEditorDialog(
    context,
    channel: channel,
    seedFrequency: channel.frequency,
  );
  final channels = receiver.fmChannels;
  if (edited == null || !channels.any((c) => c.id == channel.id)) return;
  try {
    await receiver.saveFmChannels([
      for (final existing in channels)
        existing.id == channel.id ? edited : existing,
    ]);
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).sdrFmSaveError)),
    );
  }
}

class SdrFmChannelsDialog extends StatefulWidget {
  const SdrFmChannelsDialog({
    super.key,
    required this.receiver,
    required this.seedFrequency,
  });

  final SdrReceiver receiver;
  final int seedFrequency;

  @override
  State<SdrFmChannelsDialog> createState() => _SdrFmChannelsDialogState();
}

class _SdrFmChannelsDialogState extends State<SdrFmChannelsDialog> {
  bool _saving = false;
  bool _saveFailed = false;
  int _lastId = DateTime.now().millisecondsSinceEpoch;

  Future<void> _save(Future<void> Function() save) async {
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      await save();
    } catch (_) {
      if (mounted) setState(() => _saveFailed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveChannels(List<SdrFmChannel> channels) =>
      _save(() => widget.receiver.saveFmChannels(channels));

  Future<void> _edit([SdrFmChannel? channel]) async {
    final edited = await showSdrFmChannelEditorDialog(
      context,
      channel: channel,
      seedFrequency: widget.seedFrequency,
    );
    if (!mounted || edited == null) return;
    final channels = widget.receiver.fmChannels;
    if (channel == null) {
      for (final existing in channels) {
        if (existing.id > _lastId) _lastId = existing.id;
      }
      await _saveChannels([
        ...channels,
        SdrFmChannel(
          id: ++_lastId,
          frequency: edited.frequency,
          name: edited.name,
          wide: edited.wide,
          usage: edited.usage,
          squelch: edited.squelch,
          enabled: edited.enabled,
        ),
      ]);
    } else if (channels.any((existing) => existing.id == channel.id)) {
      await _saveChannels([
        for (final existing in channels)
          existing.id == channel.id ? edited : existing,
      ]);
    }
  }

  Future<void> _delete(SdrFmChannel channel) => _saveChannels([
    for (final existing in widget.receiver.fmChannels)
      if (existing.id != channel.id) existing,
  ]);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final receiver = widget.receiver;
    final format = _frequencyFormat(context);
    return AlertDialog(
      title: Text(l10n.sdrFmChannels),
      scrollable: true,
      content: SizedBox(
        width: 480,
        child: ListenableBuilder(
          listenable: receiver,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (receiver.fmChannels.isEmpty) Text(l10n.sdrFmNoChannels),
              for (final channel in receiver.fmChannels) ...[
                ListTile(
                  key: ValueKey(channel.id),
                  contentPadding: EdgeInsets.zero,
                  title: Text(channel.name),
                  subtitle: Text(
                    '${format.format(channel.frequency / 1000000)} MHz'
                    ' · ${_bandwidthLabel(l10n, channel.wide)}'
                    ' · ${_usageLabel(l10n, channel.usage)}'
                    '\n${sdrFmStateLabel(l10n, receiver.fmState(channel))}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (channel.usage == SdrFmUsage.voice)
                        IconButton(
                          isSelected: receiver.fmMonitorId == channel.id,
                          tooltip: receiver.fmMonitorId == channel.id
                              ? l10n.sdrFmStopMonitor
                              : l10n.sdrFmMonitor,
                          onPressed:
                              _saving ||
                                  (!channel.enabled &&
                                      receiver.fmMonitorId != channel.id)
                              ? null
                              : () => receiver.monitorFm(
                                  receiver.fmMonitorId == channel.id
                                      ? null
                                      : channel.id,
                                ),
                          icon: const Icon(Icons.headphones_outlined),
                          selectedIcon: const Icon(Icons.headphones),
                        ),
                      Tooltip(
                        message: l10n.sdrFmEnabled,
                        child: Switch(
                          value: channel.enabled,
                          onChanged: _saving
                              ? null
                              : (enabled) => _save(
                                  () => receiver.setFmChannelEnabled(
                                    channel.id,
                                    enabled,
                                  ),
                                ),
                        ),
                      ),
                      PopupMenuButton<_ChannelAction>(
                        enabled: !_saving,
                        onSelected: (action) {
                          switch (action) {
                            case _ChannelAction.edit:
                              _edit(channel);
                            case _ChannelAction.delete:
                              _delete(channel);
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: _ChannelAction.edit,
                            child: Text(l10n.commonEdit),
                          ),
                          PopupMenuItem(
                            value: _ChannelAction.delete,
                            child: Text(l10n.commonDelete),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(),
              ],
              if (_saveFailed)
                Text(
                  l10n.sdrFmSaveError,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.commonClose),
        ),
        FilledButton.icon(
          onPressed: _saving ? null : _edit,
          icon: const Icon(Icons.add),
          label: Text(l10n.commonAdd),
        ),
      ],
    );
  }
}

class _ChannelEditor extends StatefulWidget {
  const _ChannelEditor({required this.channel, required this.seedFrequency});

  final SdrFmChannel? channel;
  final int seedFrequency;

  @override
  State<_ChannelEditor> createState() => _ChannelEditorState();
}

class _ChannelEditorState extends State<_ChannelEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.channel?.name);
  late final TextEditingController _frequency;
  late var _wide = widget.channel?.wide ?? true;
  late var _usage = widget.channel?.usage ?? SdrFmUsage.voice;
  late var _squelch = widget.channel?.squelch ?? 2;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_frequencyInitialized) return;
    _frequencyInitialized = true;
    final frequency = widget.channel?.frequency ?? widget.seedFrequency;
    _frequency = TextEditingController(
      text: _frequencyFormat(context).format(frequency / 1000000),
    );
  }

  bool _frequencyInitialized = false;

  int? _parseFrequency(String? input) {
    final text = (input ?? '').trim().replaceAll(',', '.');
    if (!RegExp(r'^\d+(?:\.\d{0,6})?$').hasMatch(text)) return null;
    final mhz = double.tryParse(text);
    if (mhz == null || !mhz.isFinite || mhz > 0xffffffff / 1000000) {
      return null;
    }
    final hz = (mhz * 1000000).round();
    return hz > 0 ? hz : null;
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    Navigator.of(context).pop(
      SdrFmChannel(
        id: widget.channel?.id ?? 0,
        frequency: _parseFrequency(_frequency.text)!,
        name: _name.text.trim(),
        wide: _wide,
        usage: _usage,
        squelch: _squelch,
        enabled: widget.channel?.enabled ?? true,
      ),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _frequency.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.channel == null ? l10n.sdrFmAdd : l10n.sdrFmEdit),
      scrollable: true,
      content: SizedBox(
        width: 360,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              TextFormField(
                controller: _name,
                autofocus: true,
                decoration: DialogStyles.inputDecoration(
                  context,
                  labelText: l10n.chChannelNameHint,
                ).copyWith(errorMaxLines: 4),
                validator: (value) {
                  final name = value?.trim() ?? '';
                  if (name.isEmpty) return l10n.sdrFmNameRequired;
                  if ((_usage == SdrFmUsage.afsk1200 ||
                          _usage == SdrFmUsage.psk2400) &&
                      name.toUpperCase() == 'APRS') {
                    return l10n.sdrFmReservedName;
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: _frequency,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: DialogStyles.inputDecoration(
                  context,
                  labelText: l10n.vfoDialogFrequency,
                ),
                validator: (value) => _parseFrequency(value) == null
                    ? l10n.sdrInvalidValue
                    : null,
              ),
              DropdownButtonFormField<SdrFmUsage>(
                isExpanded: true,
                initialValue: _usage,
                decoration: DialogStyles.inputDecoration(
                  context,
                  labelText: l10n.sdrFmUsage,
                ),
                items: [
                  for (final usage in SdrFmUsage.values)
                    DropdownMenuItem(
                      value: usage,
                      child: Text(_usageLabel(l10n, usage)),
                    ),
                ],
                onChanged: (usage) => setState(() => _usage = usage!),
              ),
              DropdownButtonFormField<bool>(
                isExpanded: true,
                initialValue: _wide,
                decoration: DialogStyles.inputDecoration(
                  context,
                  labelText: l10n.vfoDialogBandwidth,
                ),
                items: [
                  for (final wide in [false, true])
                    DropdownMenuItem(
                      value: wide,
                      child: Text(_bandwidthLabel(l10n, wide)),
                    ),
                ],
                onChanged: (wide) => setState(() => _wide = wide!),
              ),
              DropdownButtonFormField<int>(
                isExpanded: true,
                initialValue: _squelch,
                decoration: DialogStyles.inputDecoration(
                  context,
                  labelText: l10n.audioSquelch,
                ),
                items: [
                  for (var level = 0; level <= 9; level++)
                    DropdownMenuItem(
                      value: level,
                      child: Text(level == 0 ? l10n.commonOff : '$level'),
                    ),
                ],
                onChanged: (squelch) => setState(() => _squelch = squelch!),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.sdrFmSave)),
      ],
    );
  }
}

NumberFormat _frequencyFormat(BuildContext context) =>
    NumberFormat('0.000###', Localizations.localeOf(context).toString());

String _bandwidthLabel(AppLocalizations l10n, bool wide) =>
    wide ? l10n.sdrFmWide : l10n.sdrFmNarrow;

String _usageLabel(AppLocalizations l10n, SdrFmUsage usage) => switch (usage) {
  SdrFmUsage.aprs => l10n.tabAprs,
  SdrFmUsage.voice => l10n.settingsVoice,
  SdrFmUsage.afsk1200 => l10n.sdrFmAfsk1200,
  SdrFmUsage.psk2400 => l10n.sdrFmPsk2400,
};

String sdrFmStateLabel(AppLocalizations l10n, SdrFmState state) =>
    switch (state) {
      SdrFmState.disabled => l10n.menuModemDisabled,
      SdrFmState.disconnected => l10n.stateDisconnected,
      SdrFmState.outOfRange => l10n.sdrFmOutOfRange,
      SdrFmState.capacity => l10n.sdrFmCapacity,
      SdrFmState.squelched => l10n.sdrFmSquelched,
      SdrFmState.listening => l10n.sdrFmListening,
    };
