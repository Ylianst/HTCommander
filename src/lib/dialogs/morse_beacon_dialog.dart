/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../handlers/morse_beacon_handler.dart';
import '../l10n/app_localizations.dart';
import '../radio/morse_code_engine.dart';
import '../services/data_broker_client.dart';
import '../services/wav_recording_writer.dart';

class MorseBeaconDialog extends StatefulWidget {
  const MorseBeaconDialog({super.key, required this.settings});

  final MorseBeaconSettings settings;

  @override
  State<MorseBeaconDialog> createState() => _MorseBeaconDialogState();
}

class _MorseBeaconDialogState extends State<MorseBeaconDialog> {
  final _form = GlobalKey<FormState>();
  final _player = AudioPlayer();
  final _broker = DataBrokerClient();
  late final _call = TextEditingController(text: widget.settings.callsign);
  late final _interval = TextEditingController(
    text: '${widget.settings.intervalMinutes}',
  );
  late final _clear = TextEditingController(
    text: '${widget.settings.clearSeconds}',
  );
  late int _wpm = widget.settings.wpm;
  bool _openingPreview = false;
  bool _previewFailed = false;

  String get _callsign => _call.text.trim().toUpperCase();

  Future<void> _listen() async {
    setState(() {
      _openingPreview = true;
      _previewFailed = false;
    });
    try {
      final pcm = MorseCodeEngine.generateMorsePcm16(_callsign, wpm: _wpm);
      final header = pcm16MonoWavHeader(pcm.length, MorseCodeEngine.sampleRate);
      final wav =
          (BytesBuilder(copy: false)
                ..add(header)
                ..add(pcm))
              .takeBytes();
      await _player.stop();
      if (mounted) await _player.play(BytesSource(wav, mimeType: 'audio/wav'));
    } on Exception catch (error) {
      if (mounted) {
        _broker.logError('[MorseBeacon] Preview failed: $error');
        setState(() => _previewFailed = true);
      }
    } finally {
      if (mounted) setState(() => _openingPreview = false);
    }
  }

  @override
  void dispose() {
    unawaited(_player.dispose());
    _broker.dispose();
    _call.dispose();
    _interval.dispose();
    _clear.dispose();
    super.dispose();
  }

  Widget _number(
    TextEditingController controller,
    String label,
    int min,
    int max,
  ) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      validator: (text) {
        final value = int.tryParse(text ?? '');
        return value != null && value >= min && value <= max
            ? null
            : '$min-$max';
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.morseBeaconTitle),
      scrollable: true,
      content: SizedBox(
        width: 360,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _call,
                decoration: InputDecoration(labelText: l10n.cslFieldCallsign),
                textCapitalization: TextCapitalization.characters,
                onChanged: (_) => setState(() {}),
                validator: (_) => MorseBeaconSettings.validCallsign(_callsign)
                    ? null
                    : l10n.terminalInvalidCallsign,
              ),
              _number(_interval, l10n.morseBeaconInterval, 1, 1440),
              _number(_clear, l10n.morseBeaconClear, 1, 300),
              const SizedBox(height: 12),
              Text(l10n.morseBeaconSpeed(_wpm)),
              Slider(
                min: 5,
                max: 40,
                divisions: 35,
                label: '$_wpm',
                value: _wpm.toDouble(),
                onChanged: (value) => setState(() => _wpm = value.round()),
              ),
              OutlinedButton.icon(
                onPressed:
                    !_openingPreview &&
                        MorseBeaconSettings.validCallsign(_callsign)
                    ? _listen
                    : null,
                icon: const Icon(Icons.play_arrow),
                label: Text(l10n.morseBeaconListen),
              ),
              if (_previewFailed) Text(l10n.morseBeaconPreviewFailed),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () {
            if (!_form.currentState!.validate()) return;
            Navigator.pop(
              context,
              MorseBeaconSettings(
                callsign: _callsign,
                intervalMinutes: int.parse(_interval.text),
                wpm: _wpm,
                clearSeconds: int.parse(_clear.text),
              ),
            );
          },
          child: Text(l10n.morseBeaconStart),
        ),
      ],
    );
  }
}
