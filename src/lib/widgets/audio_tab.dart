/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:record/record.dart' show InputDevice;

import '../l10n/app_localizations.dart';
import '../audio_rx/audio_rx_device.dart';
import '../echolink/echolink_client.dart' show echoLinkDeviceId;
import '../echolink/pcm_resampler.dart';
import '../allstar/allstar_client.dart' show allStarDeviceId;
import '../sdr/sdr_fm_channel.dart' show sdrFmAudioDeviceIdStart;
import '../sdr/sdr_radio_controller.dart';
import '../radio/pcm_player.dart';
import '../services/audio_output_devices.dart';
import '../services/data_broker.dart';
import '../services/data_broker_client.dart';
import '../services/host_bridge.dart';
import '../services/microphone_capture.dart';
import '../services/shared_microphone.dart';
import '../services/system_audio.dart';
import '../services/window_service.dart';
import 'signal_analysis_view.dart';
import 'spectrogram/amplitude_view.dart';
import 'spectrogram/spectrogram_view.dart';
import 'tab_visibility.dart';

/// Which audio source the spectrograph visualizes (or none to hide it).
enum SpectrogramSource { none, radio, microphone, audioDevice }

/// Which style of graph the audio visualizer draws.
enum GraphType { spectrogram, amplitude }

/// Audio tab - radio + application + computer audio controls.
///
/// This is the Flutter port of the C# RadioAudioForm. It exposes:
///   * Hardware radio volume (0-15) and squelch (0-9), or per-channel squelch
///     for SDR.
///   * The application's audio output volume (software gain on received radio
///     audio) and mute.
///   * The computer's master output volume and mute (macOS only).
///   * An optional spectrograph of either the received radio audio or the
///     microphone, selected from the tab's sub-menu. The selection persists
///     across app restarts (stored on DataBroker device 0).
///
/// Device selection (audio input/output endpoints) from the C# form is not
/// included in this version.
class AudioTab extends StatefulWidget {
  const AudioTab({super.key});

  @override
  State<AudioTab> createState() => _AudioTabState();
}

class _AudioTabState extends State<AudioTab>
    with AutomaticKeepAliveClientMixin, TabVisibilityStateMixin {
  final DataBrokerClient _broker = DataBrokerClient();

  int _currentRadioDeviceId = -1;

  // Whether the radio's audio channel is enabled. Mirrors the Comms tab's
  // Enable/Disable button and the radio's 'AudioState' broker value.
  bool _audioEnabled = false;

  // Radio controls.
  int _radioVolume = 0; // 0-15
  int _squelchLevel = 0; // 0-9
  ({int id, int level})? _sdrSquelch;
  int? _sdrSquelchDraft;

  bool get _isSdr => _currentRadioDeviceId == sdrRadioDeviceId;

  // Application audio output (software gain on received radio audio).
  double _appVolume = 1.0; // 0.0-1.0
  bool _appMuted = false;

  // Computer master output volume (macOS only).
  double _masterVolume = 0.0; // 0.0-1.0
  bool _masterMuted = false;
  bool _masterAvailable = false;
  bool _draggingMaster = false;
  Timer? _masterPollTimer;

  // Spectrograph. Persisted on DataBroker device 0 ('SpectrogramSource').
  SpectrogramSource _spectrogramSource = SpectrogramSource.none;
  // Own id of the Audio Receive Device being visualized when the source is
  // [SpectrogramSource.audioDevice] (-1 otherwise).
  int _spectrogramAudioDeviceId = -1;
  SpectrogramController? _spectrogram;

  // Graph style (spectrograph vs amplitude). Persisted on device 0
  // ('AudioGraphType') and synced across windows.
  GraphType _graphType = GraphType.spectrogram;
  AmplitudeController? _amplitude;

  // Reception-quality analysis. Enabling this turns on extra decode-side work in
  // the software modem (constellation capture + per-frame diagnostics), so it
  // is off by default and persisted on DataBroker device 0
  // ('SignalAnalysisEnabled'). The last received packet's analysis is published
  // on device 1 as 'SignalAnalysis'.
  bool _signalAnalysisEnabled = false;
  SignalAnalysis? _signalAnalysis;

  // The protocol name when the general software modem supports signal analysis,
  // else null. The Signal Analysis menu item and Reception Quality section are
  // only shown then. Tracks device 0 'SoftwareModemMode'.
  String? _analysisProtocol;

  /// Whether the spectrograph is currently shown (any source other than none).
  bool get _showSpectrogram => _spectrogramSource != SpectrogramSource.none;
  // Live microphone capture (used by the microphone source). Shared with the
  // Comms tab's push-to-talk so only one recorder ever opens the mic.
  MicrophoneHandle? _micHandle;
  bool _micStarting = false;
  String? _micError;
  // Microphone transmit gain (linear multiplier, 1.0 = unchanged). Persisted
  // on DataBroker device 0 ('MicrophoneGain'). Shared with the Comms tab's
  // push-to-talk path so boosting here also boosts transmitted audio.
  double _micGain = 1.0;

  // Audio output (speaker) devices. Selection persisted on DataBroker device 0
  // ('OutputAudioDevice'); empty id means the OS default device.
  List<AudioOutputDevice> _outputDevices = const <AudioOutputDevice>[];
  String _outputDeviceId = '';

  // Audio input (microphone) devices. Selection persisted on DataBroker device
  // 0 ('InputAudioDevice'); empty id means the OS default device.
  List<InputDevice> _inputDevices = const <InputDevice>[];
  String _inputDeviceId = '';

  // Live listening to the selected Audio Receive Device through the app's
  // output. Only the main window owns audio hardware, so the captured 48 kHz
  // PCM is downsampled to the app's 32 kHz output rate before playback.
  bool _listenEnabled = false;
  PcmPlayer? _listenPlayer;
  LinearResampler? _listenResampler;

  @override
  bool get wantKeepAlive => true;

  /// Whether the radio's audio channel is available on this platform. Web and
  /// iOS talk to the radio over the BLE control channel only (no audio
  /// channel), so the Audio tab shows only the Radio controls (Volume and
  /// Squelch) and hides the Enable button, the spectrograph sub-menu and the
  /// application/microphone/computer audio sections.
  bool get _audioChannelSupported => !kIsWeb && !Platform.isIOS;

  @override
  void initState() {
    super.initState();

    // Track which radio is shown / connected.
    _broker.subscribe(
      deviceId: 1,
      name: 'ConnectedRadios',
      callback: _onConnectedRadiosChanged,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'SelectedRadioDeviceId',
      callback: _onSelectedRadioChanged,
    );
    _broker.subscribe(
      deviceId: sdrRadioDeviceId,
      name: sdrRadioInfo,
      callback: _onSdrInfoChanged,
    );

    // Radio + application audio state (all devices, filtered to the current one).
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'State',
      callback: _onRadioStateChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Volume',
      callback: _onVolumeChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Settings',
      callback: _onSettingsChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'OutputVolume',
      callback: _onOutputVolumeChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Mute',
      callback: _onMuteChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'AudioDataAvailable',
      callback: _onAudioDataAvailable,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'AudioState',
      callback: _onAudioStateChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'MicrophoneGain',
      callback: _onMicGainChanged,
    );

    // Keep the audio device selection in sync across all windows so a detached
    // Audio tab drives the main window's devices instead of holding its own.
    _broker.subscribe(
      deviceId: 0,
      name: 'OutputAudioDevice',
      callback: _onOutputAudioDeviceChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'InputAudioDevice',
      callback: _onInputAudioDeviceChanged,
    );

    // Reception analysis: the on/off flag (device 0) and the per-packet
    // analysis payload (device 1).
    _broker.subscribe(
      deviceId: 0,
      name: 'SignalAnalysisEnabled',
      callback: _onSignalAnalysisEnabledChanged,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'SignalAnalysis',
      callback: _onSignalAnalysisChanged,
    );

    // Track the general software modem mode so the analysis controls are only
    // shown when an analysis-capable modem (XARA, VardeFM or Data2G FM) is selected.
    _broker.subscribe(
      deviceId: 0,
      name: 'SoftwareModemMode',
      callback: _onSoftwareModemModeChanged,
    );
    _analysisProtocol = _analysisProtocolFor(
      _broker.getValue<String>(0, 'SoftwareModemMode', 'none'),
    );

    // The spectrograph source is a single global setting (device 0). Keep every
    // Audio tab (main + detached) in sync so changing it in one window updates
    // the others and, crucially, makes the main window start/stop microphone
    // capture when a detached window selects the microphone source.
    _broker.subscribe(
      deviceId: 0,
      name: 'SpectrogramSource',
      callback: _onSpectrogramSourceChanged,
    );

    // The graph style (spectrograph vs amplitude) is a single global setting.
    _broker.subscribe(
      deviceId: 0,
      name: 'AudioGraphType',
      callback: _onGraphTypeChanged,
    );

    // Live microphone PCM is captured only in the main window, then published
    // here so any Audio tab (including detached windows that cannot own the
    // microphone) can render the microphone spectrograph.
    _broker.subscribe(
      deviceId: 0,
      name: 'MicrophoneAudioData',
      callback: _onMicrophoneAudioData,
    );

    // Audio Receive Device PCM is captured in the main window and republished
    // here (only for the selected device) so its spectrograph can be shown.
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'AudioRxAudioData',
      callback: _onAudioRxAudioData,
    );

    _currentRadioDeviceId = _resolveCurrentRadioId();
    _audioEnabled = _readAudioState();
    _loadForCurrentRadio();
    _initMasterVolume();

    // Restore the persisted microphone gain (device 0 = global settings).
    _micGain = (_broker.getValue<double>(0, 'MicrophoneGain', 1.0) ?? 1.0)
        .clamp(1.0, 8.0);

    // Restore the persisted application output volume (device 0 = global
    // settings) so it survives app restarts.
    _appVolume = (_broker.getValue<double>(0, 'OutputVolume', 1.0) ?? 1.0)
        .clamp(0.0, 1.0);

    // Restore the persisted audio device selections (device 0 = global) and
    // enumerate the currently available devices for the dropdowns.
    _outputDeviceId =
        _broker.getValue<String>(0, 'OutputAudioDevice', '') ?? '';
    _inputDeviceId = _broker.getValue<String>(0, 'InputAudioDevice', '') ?? '';
    _loadAudioDevices();

    // Restore the persisted reception-analysis toggle and last packet.
    _signalAnalysisEnabled =
        _broker.getValue<bool>(0, 'SignalAnalysisEnabled', false) ?? false;
    _signalAnalysis = SignalAnalysis.tryParse(
      _broker.getValueDynamic(1, 'SignalAnalysis'),
    );

    // Restore the persisted spectrograph source (device 0 = global settings).
    final savedSource =
        _broker.getValue<String>(0, 'SpectrogramSource', 'none') ?? 'none';
    _spectrogramSource = _sourceFromName(savedSource);
    _spectrogramAudioDeviceId = _audioDeviceIdFromName(savedSource);
    // Restore the persisted graph style.
    _graphType =
        (_broker.getValue<String>(0, 'AudioGraphType', 'spectrogram') ==
            'amplitude')
        ? GraphType.amplitude
        : GraphType.spectrogram;
    if (_spectrogramSource != SpectrogramSource.none) {
      _ensureGraph(_spectrogramSource);
      _updateMicCapture();
    }
  }

  @override
  void dispose() {
    _masterPollTimer?.cancel();
    _micHandle?.cancel();
    _micHandle = null;
    unawaited(_listenPlayer?.release());
    _listenPlayer = null;
    _spectrogram?.dispose();
    _amplitude?.dispose();
    _broker.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Current radio resolution
  // ---------------------------------------------------------------------------

  /// Resolve the device ID of the radio shown in the Radio Panel. Prefers the
  /// explicitly selected radio, falling back to the first connected one.
  int _resolveCurrentRadioId() {
    final connectedIds = _radioIds(
      DataBroker.getValueDynamic(1, 'ConnectedRadios'),
    );
    final selected =
        DataBroker.getValue<int>(1, 'SelectedRadioDeviceId', -1) ?? -1;
    if (selected == sdrRadioDeviceId ||
        (selected > 0 && connectedIds.contains(selected))) {
      return selected;
    }
    return connectedIds.isNotEmpty ? connectedIds.first : -1;
  }

  /// Extract all connected radio device IDs from a ConnectedRadios list.
  List<int> _radioIds(Object? data) {
    final ids = <int>[];
    if (data is List) {
      for (final radio in data) {
        if (radio is Map && radio['DeviceId'] != null) {
          ids.add(radio['DeviceId'] as int);
        }
      }
    }
    return ids;
  }

  /// Whether the radio currently shown is connected.
  bool get _isConnected {
    if (_currentRadioDeviceId <= 0) return false;
    final connected = _radioIds(
      DataBroker.getValueDynamic(1, 'ConnectedRadios'),
    );
    return connected.contains(_currentRadioDeviceId);
  }

  /// Load the current radio's stored audio state into the UI.
  void _loadForCurrentRadio() {
    final sdrSquelch = _isSdr
        ? _readSdrSquelch(
            _broker.getValueDynamic(sdrRadioDeviceId, sdrRadioInfo),
          )
        : null;
    if (sdrSquelch != _sdrSquelch) {
      _sdrSquelch = sdrSquelch;
      _sdrSquelchDraft = null;
    }
    final id = _currentRadioDeviceId;
    if (id <= 0) return;

    _radioVolume = (_broker.getValue<int>(id, 'Volume', 0) ?? 0).clamp(0, 15);

    final settings = _broker.getValueDynamic(id, 'Settings');
    if (settings is Map && settings['squelchLevel'] is int) {
      _squelchLevel = (settings['squelchLevel'] as int).clamp(0, 9);
    }

    _appVolume = (_broker.getValue<double>(0, 'OutputVolume', 1.0) ?? 1.0)
        .clamp(0.0, 1.0);
    _appMuted = _broker.getValue<bool>(id, 'Mute', false) ?? false;

    // Ask the radio for its current volume level.
    if (_isConnected) {
      _broker.dispatch(
        deviceId: id,
        name: 'GetVolume',
        data: null,
        store: false,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Broker event handlers
  // ---------------------------------------------------------------------------

  ({int id, int level})? _readSdrSquelch(Object? info) {
    if (info case {
      'selectedId': final int selectedId,
      'channels': final List channels,
    }) {
      for (final channel in channels) {
        if (channel case {
          'id': final int id,
          'squelch': final int level,
        } when id == selectedId && level >= 0 && level <= 9) {
          return (id: id, level: level);
        }
      }
    }
    return null;
  }

  void _onSdrInfoChanged(int deviceId, String name, Object? data) {
    if (!mounted || !_isSdr) return;
    final squelch = _readSdrSquelch(data);
    if (squelch == _sdrSquelch) return;
    setState(() {
      _sdrSquelch = squelch;
      _sdrSquelchDraft = null;
    });
  }

  void _onConnectedRadiosChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    setState(() {
      _currentRadioDeviceId = _resolveCurrentRadioId();
      _audioEnabled = _readAudioState();
      _loadForCurrentRadio();
    });
  }

  void _onSelectedRadioChanged(int deviceId, String name, Object? data) {
    if (!mounted || data is! int) return;
    setState(() {
      _currentRadioDeviceId = data;
      _audioEnabled = _readAudioState();
      _loadForCurrentRadio();
    });
  }

  /// Reads the current AudioState of the radio shown in the Radio Panel.
  bool _readAudioState() {
    if (_currentRadioDeviceId <= 0) return false;
    return _broker.getValue<bool>(_currentRadioDeviceId, 'AudioState', false) ??
        false;
  }

  void _onAudioStateChanged(int deviceId, String name, Object? data) {
    if (!mounted || deviceId != _currentRadioDeviceId) return;
    if (data is bool) setState(() => _audioEnabled = data);
  }

  /// Toggles the audio channel of the radio shown in the Radio Panel. The UI
  /// updates when the 'AudioState' broker value changes in response.
  void _onEnable() {
    final deviceId = _currentRadioDeviceId;
    if (deviceId <= 0) return;
    final desired = !_audioEnabled;
    // Persist the user's audio-enabled preference (device 0) so the audio
    // channel is automatically enabled when a radio connects.
    _broker.dispatch(
      deviceId: 0,
      name: 'AudioEnabled',
      data: desired,
      store: true,
    );
    _broker.dispatch(
      deviceId: deviceId,
      name: 'SetAudio',
      data: desired,
      store: false,
    );
  }

  void _onRadioStateChanged(int deviceId, String name, Object? data) {
    if (!mounted || _isSdr || deviceId != _currentRadioDeviceId) return;
    setState(() {
      if (data == 'Connected') _loadForCurrentRadio();
    });
  }

  void _onVolumeChanged(int deviceId, String name, Object? data) {
    if (!mounted || deviceId != _currentRadioDeviceId) return;
    int? volume;
    if (data is int) {
      volume = data;
    } else if (data is num) {
      volume = data.toInt();
    }
    if (volume == null) return;
    setState(() => _radioVolume = volume!.clamp(0, 15));
  }

  void _onSettingsChanged(int deviceId, String name, Object? data) {
    if (!mounted || deviceId != _currentRadioDeviceId) return;
    if (data is Map && data['squelchLevel'] is int) {
      setState(() => _squelchLevel = (data['squelchLevel'] as int).clamp(0, 9));
    }
  }

  void _onOutputVolumeChanged(int deviceId, String name, Object? data) {
    if (!mounted || deviceId != _currentRadioDeviceId) return;
    double? vol;
    if (data is double) {
      vol = data;
    } else if (data is num) {
      vol = data.toDouble();
    }
    if (vol == null) return;
    setState(() => _appVolume = vol!.clamp(0.0, 1.0));
  }

  void _onMuteChanged(int deviceId, String name, Object? data) {
    if (!mounted || deviceId != _currentRadioDeviceId) return;
    if (data is bool) setState(() => _appMuted = data);
  }

  void _onMicGainChanged(int deviceId, String name, Object? data) {
    final double? gain = data is double
        ? data
        : (data is int ? data.toDouble() : null);
    if (gain == null) return;
    final clamped = gain.clamp(1.0, 8.0);
    SharedMicrophone.instance.gain = clamped;
    if (!mounted) return;
    setState(() => _micGain = clamped);
  }

  void _onAudioDataAvailable(int deviceId, String name, Object? data) {
    // Only the radio source consumes the received audio stream. The microphone
    // source is fed from live capture instead.
    if (!_hasActiveGraph || _spectrogramSource != SpectrogramSource.radio) {
      return;
    }
    // Skip the (fairly costly) spectrogram FFT while the Audio tab is hidden;
    // TabBarView keeps it alive but nothing it draws is visible.
    if (!isTabVisible) return;
    // Visualize the current radio's received audio, plus EchoLink (device 200)
    // and AllStarLink (device 202) internet audio, which are never part of the
    // connected-radios aggregate.
    if (deviceId != _currentRadioDeviceId &&
        deviceId != echoLinkDeviceId &&
        deviceId != allStarDeviceId &&
        !(_currentRadioDeviceId == sdrRadioDeviceId &&
            deviceId >= sdrFmAudioDeviceIdStart)) {
      return;
    }
    if (data is! Map) return;

    // Visualize the received (non-transmit) radio audio.
    final transmit = data['transmit'] as bool? ?? false;
    if (transmit) return;

    // Don't draw audio received on a muted channel.
    final muted = data['muted'] as bool? ?? false;
    if (muted) return;

    final pcm = data['data'];
    final offset = data['offset'] as int? ?? 0;
    final length = data['length'] as int?;
    if (pcm is Uint8List) {
      _feedActiveGraph(pcm, offset, length);
    } else if (pcm is List<int>) {
      _feedActiveGraph(Uint8List.fromList(pcm), offset, length);
    } else if (pcm is List) {
      // Forwarded from the host to a detached window: JSON decoding yields a
      // List<dynamic> of ints, which fails the typed checks above.
      _feedActiveGraph(Uint8List.fromList(pcm.cast<int>()), offset, length);
    }
  }

  // ---------------------------------------------------------------------------
  // Master (computer) volume
  // ---------------------------------------------------------------------------

  Future<void> _initMasterVolume() async {
    if (!SystemAudio.isSupported) {
      if (mounted) setState(() => _masterAvailable = false);
      return;
    }
    await _refreshMasterVolume();
    // Poll periodically so external changes (e.g. media keys) are reflected,
    // but only while the Audio tab is on-screen (see onTabVisibilityChanged).
    if (isTabVisible) _startMasterPoll();
  }

  void _startMasterPoll() {
    if (!SystemAudio.isSupported || _masterPollTimer != null) return;
    _masterPollTimer = Timer.periodic(
      const Duration(milliseconds: 1500),
      (_) => _refreshMasterVolume(),
    );
  }

  void _stopMasterPoll() {
    _masterPollTimer?.cancel();
    _masterPollTimer = null;
  }

  @override
  void onTabVisibilityChanged(bool visible) {
    if (visible) {
      // Refresh once immediately so the slider is current on show, then resume
      // polling for external changes.
      _refreshMasterVolume();
      _startMasterPoll();
    } else {
      _stopMasterPoll();
    }
  }

  Future<void> _refreshMasterVolume() async {
    if (_draggingMaster) return;
    final vol = await SystemAudio.getMasterVolume();
    final mute = await SystemAudio.getMute();
    if (!mounted) return;
    setState(() {
      _masterAvailable = vol != null;
      if (vol != null) _masterVolume = vol;
      if (mute != null) _masterMuted = mute;
    });
  }

  // ---------------------------------------------------------------------------
  // Control change handlers
  // ---------------------------------------------------------------------------

  void _onRadioVolumeChanged(double value) {
    setState(() => _radioVolume = value.round().clamp(0, 15));
  }

  void _onRadioVolumeCommitted(double value) {
    if (_currentRadioDeviceId <= 0) return;
    final level = value.round().clamp(0, 15);
    _broker.dispatch(
      deviceId: _currentRadioDeviceId,
      name: 'SetVolumeLevel',
      data: level,
      store: false,
    );
    // Optimistically publish the new volume so other windows update instantly
    // instead of waiting for the radio's slow volume poll. The next poll will
    // confirm (or correct) this value. Matches the radio's own 'Volume' event
    // (same device, stored).
    _broker.dispatch(
      deviceId: _currentRadioDeviceId,
      name: 'Volume',
      data: level,
    );
  }

  void _onSquelchChanged(double value) {
    setState(() => _squelchLevel = value.round().clamp(0, 9));
  }

  void _onSquelchCommitted(double value) {
    if (_currentRadioDeviceId <= 0) return;
    _broker.dispatch(
      deviceId: _currentRadioDeviceId,
      name: 'SetSquelchLevel',
      data: value.round().clamp(0, 9),
      store: false,
    );
  }

  Widget _buildSdrSquelch() {
    final channel = _sdrSquelch;
    final level = _sdrSquelchDraft ?? channel?.level ?? 0;
    return KeyedSubtree(
      key: ValueKey(channel?.id),
      child: _buildSliderRow(
        label: AppLocalizations.of(context).audioSquelch,
        value: level.toDouble(),
        min: 0,
        max: 9,
        divisions: 9,
        valueLabel: channel == null ? '' : '$level',
        enabled: channel != null,
        onChanged: (value) {
          setState(() => _sdrSquelchDraft = value.round());
        },
        onChangeEnd: channel == null
            ? null
            : (value) {
                if (!_isSdr || _sdrSquelch?.id != channel.id) return;
                setState(() => _sdrSquelchDraft = null);
                _broker.dispatch(
                  deviceId: 1,
                  name: sdrRadioCommand,
                  data: {
                    'action': 'setSquelch',
                    'id': channel.id,
                    'level': value.round(),
                  },
                  store: false,
                );
              },
      ),
    );
  }

  void _onAppVolumeChanged(double value) {
    final clamped = value.clamp(0.0, 1.0);
    setState(() => _appVolume = clamped);
    // Persist globally (device 0) so the value survives app restarts. Only
    // device 0 values are written to disk by the DataBroker.
    _broker.dispatch(
      deviceId: 0,
      name: 'OutputVolume',
      data: clamped,
      store: true,
    );
    if (_currentRadioDeviceId <= 0) return;
    // SetOutputVolume accepts a 0-100 integer (percent) like the C# form.
    _broker.dispatch(
      deviceId: _currentRadioDeviceId,
      name: 'SetOutputVolume',
      data: (clamped * 100).round().clamp(0, 100),
      store: false,
    );
  }

  void _onAppMuteToggled() {
    final newValue = !_appMuted;
    setState(() => _appMuted = newValue);
    if (_currentRadioDeviceId <= 0) return;
    _broker.dispatch(
      deviceId: _currentRadioDeviceId,
      name: 'SetMute',
      data: newValue,
      store: false,
    );
  }

  void _onMasterVolumeChanged(double value) {
    setState(() => _masterVolume = value.clamp(0.0, 1.0));
    SystemAudio.setMasterVolume(value);
  }

  void _onMasterMuteToggled() {
    final newValue = !_masterMuted;
    setState(() => _masterMuted = newValue);
    SystemAudio.setMute(newValue);
  }

  void _onMicGainSliderChanged(double value) {
    final clamped = value.clamp(1.0, 8.0);
    setState(() => _micGain = clamped);
    SharedMicrophone.instance.gain = clamped;
    // Persist on device 0 so the Comms tab and the next launch pick it up.
    _broker.dispatch(
      deviceId: 0,
      name: 'MicrophoneGain',
      data: clamped,
      store: true,
    );
  }

  // ---------------------------------------------------------------------------
  // Reception analysis
  // ---------------------------------------------------------------------------

  void _onSignalAnalysisEnabledChanged(
    int deviceId,
    String name,
    Object? data,
  ) {
    if (!mounted || data is! bool) return;
    setState(() => _signalAnalysisEnabled = data);
  }

  void _onSignalAnalysisChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final parsed = SignalAnalysis.tryParse(data);
    if (parsed == null) return;
    setState(() => _signalAnalysis = parsed);
  }

  /// Toggle reception analysis. Requests the software modem to start/stop the
  /// extra decode-side work; the actual state is echoed back via
  /// 'SignalAnalysisEnabled' so the UI stays in sync.
  void _setSignalAnalysisEnabled(bool enabled) {
    setState(() => _signalAnalysisEnabled = enabled);
    _broker.dispatch(
      deviceId: 0,
      name: 'SetSignalAnalysisEnabled',
      data: enabled,
      store: false,
    );
  }

  /// The analysis-capable protocol for a 'SoftwareModemMode' value, or null.
  String? _analysisProtocolFor(Object? mode) {
    switch ((mode?.toString() ?? 'none').toLowerCase()) {
      case 'xara':
        return 'XARA';
      case 'vardefm':
        return 'VardeFM';
      case 'data2gfm':
        return 'Data2G';
      default:
        return null;
    }
  }

  void _onSoftwareModemModeChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final protocol = _analysisProtocolFor(data);
    if (protocol == _analysisProtocol) return;
    setState(() => _analysisProtocol = protocol);
  }

  // ---------------------------------------------------------------------------
  // Spectrograph
  // ---------------------------------------------------------------------------

  SpectrogramSource _sourceFromName(String name) {
    if (name.startsWith('audiorx:')) return SpectrogramSource.audioDevice;
    switch (name) {
      case 'radio':
        return SpectrogramSource.radio;
      case 'microphone':
        return SpectrogramSource.microphone;
      default:
        return SpectrogramSource.none;
    }
  }

  /// The audio-receive-device own id encoded in an `audiorx:<id>` source value,
  /// or -1 for any other source.
  int _audioDeviceIdFromName(String name) {
    if (!name.startsWith('audiorx:')) return -1;
    return int.tryParse(name.substring('audiorx:'.length)) ?? -1;
  }

  /// Creates a spectrogram controller configured for the Audio tab band.
  SpectrogramController _createSpectrogramController(int sampleRate) {
    return SpectrogramController(
      sampleRate: sampleRate,
      fftSize: 512,
      // Only the bottom quarter of the band (0-4000 Hz of the 16 kHz Nyquist)
      // is displayed, so the generator computes only those bins.
      maxFrequency: 4000,
      intensity: 5,
      decibel: true,
    );
  }

  /// Audio-device sources capture at 48k; every other source is 32k.
  int _spectrogramSampleRateFor(SpectrogramSource source) =>
      source == SpectrogramSource.audioDevice ? audioRxSampleRate : 32000;

  /// Creates an amplitude controller matching the spectrogram's scroll cadence.
  AmplitudeController _createAmplitudeController(int sampleRate) =>
      AmplitudeController(sampleRate: sampleRate, fftSize: 512);

  /// Ensures the active graph's controller exists and is configured for
  /// [source]'s sample rate.
  void _ensureGraph(SpectrogramSource source) {
    final int rate = _spectrogramSampleRateFor(source);
    if (_graphType == GraphType.amplitude) {
      if (_amplitude == null) {
        _amplitude = _createAmplitudeController(rate);
      } else {
        _amplitude!.reconfigure(sampleRate: rate);
      }
      _amplitude!.clear();
    } else {
      if (_spectrogram == null) {
        _spectrogram = _createSpectrogramController(rate);
      } else if (_spectrogram!.sampleRate != rate) {
        _spectrogram!.reconfigure(sampleRate: rate);
      }
      _spectrogram!.clear();
    }
  }

  /// Whether the currently selected graph has a live controller.
  bool get _hasActiveGraph => _graphType == GraphType.amplitude
      ? _amplitude != null
      : _spectrogram != null;

  /// Feeds PCM to whichever graph is active.
  void _feedActiveGraph(Uint8List bytes, [int offset = 0, int? length]) {
    if (_graphType == GraphType.amplitude) {
      _amplitude?.feedPcm16(bytes, offset, length);
    } else {
      _spectrogram?.feedPcm16(bytes, offset, length);
    }
  }

  /// Reacts to the global spectrograph source changing in another window so all
  /// Audio tabs stay in sync and the main window drives microphone capture.
  void _onSpectrogramSourceChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final String raw = data?.toString() ?? 'none';
    final source = _sourceFromName(raw);
    final int audioDeviceId = _audioDeviceIdFromName(raw);
    if (source == _spectrogramSource &&
        audioDeviceId == _spectrogramAudioDeviceId) {
      return;
    }
    setState(() {
      _spectrogramSource = source;
      _spectrogramAudioDeviceId = audioDeviceId;
      if (source != SpectrogramSource.none) {
        _ensureGraph(source);
      }
    });
    if (source != SpectrogramSource.audioDevice && _listenEnabled) {
      unawaited(_stopListen());
    }
    _updateMicCapture();
  }

  void _setSpectrogramSource(
    SpectrogramSource source, {
    int audioDeviceId = -1,
  }) {
    setState(() {
      _spectrogramSource = source;
      _spectrogramAudioDeviceId = source == SpectrogramSource.audioDevice
          ? audioDeviceId
          : -1;
      if (source != SpectrogramSource.none) {
        _ensureGraph(source);
      }
    });
    if (source != SpectrogramSource.audioDevice && _listenEnabled) {
      unawaited(_stopListen());
    }

    // Persist the selection on device 0 so it is restored on the next launch.
    _broker.dispatch(
      deviceId: 0,
      name: 'SpectrogramSource',
      data: source == SpectrogramSource.audioDevice
          ? 'audiorx:$audioDeviceId'
          : source.name,
      store: true,
    );

    _updateMicCapture();
  }

  /// Reacts to the global graph-type changing in another window so all Audio
  /// tabs stay in sync.
  void _onGraphTypeChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final GraphType type = (data?.toString() == 'amplitude')
        ? GraphType.amplitude
        : GraphType.spectrogram;
    if (type == _graphType) return;
    setState(() {
      _graphType = type;
      if (_spectrogramSource != SpectrogramSource.none) {
        _ensureGraph(_spectrogramSource);
      }
    });
  }

  void _setGraphType(GraphType type) {
    if (type == _graphType) return;
    setState(() {
      _graphType = type;
      if (_spectrogramSource != SpectrogramSource.none) {
        _ensureGraph(_spectrogramSource);
      }
    });
    _broker.dispatch(
      deviceId: 0,
      name: 'AudioGraphType',
      data: type.name,
      store: true,
    );
  }

  // ---------------------------------------------------------------------------
  // Live microphone capture
  // ---------------------------------------------------------------------------

  /// Whether the current spectrograph configuration needs the live microphone.
  bool get _micNeeded => _spectrogramSource == SpectrogramSource.microphone;

  /// Starts or stops microphone capture to match the current spectrogram state.
  Future<void> _updateMicCapture() async {
    if (_micNeeded) {
      await _startMic();
    } else {
      await _stopMic();
    }
  }

  Future<void> _startMic() async {
    // Detached windows are remote controls and never own audio hardware; the
    // microphone is captured by the main window only.
    if (windowService.isChildWindow) return;
    if (!SharedMicrophone.isSupported) {
      if (mounted) {
        setState(
          () => _micError = AppLocalizations.of(context).audioMicNotSupported,
        );
      }
      return;
    }
    if (_micHandle != null || _micStarting) return;
    _micStarting = true;
    SharedMicrophone.instance.gain = _micGain;
    await SharedMicrophone.instance.setDeviceId(
      _inputDeviceId.isEmpty ? null : _inputDeviceId,
    );
    final handle = await SharedMicrophone.instance.acquire(_onMicPcm);
    _micHandle = handle;
    _micStarting = false;
    if (!mounted) {
      // Widget went away while the mic was starting; release it.
      await handle?.cancel();
      _micHandle = null;
      return;
    }
    setState(() {
      _micError = handle != null
          ? null
          : SharedMicrophone.instance.failureMessage;
    });
  }

  Future<void> _stopMic() async {
    await _micHandle?.cancel();
    _micHandle = null;
    if (mounted && _micError != null) setState(() => _micError = null);
  }

  void _onMicPcm(Uint8List pcm16) {
    // The microphone is captured only in the main window. Publish the PCM on
    // the broker (device 0) so every Audio tab - including detached windows
    // that cannot own the microphone - can render the spectrograph. The host's
    // own tab is fed through the same broker path in _onMicrophoneAudioData.
    // store:false because this is a live stream, not persisted state.
    _broker.dispatch(
      deviceId: 0,
      name: 'MicrophoneAudioData',
      data: pcm16,
      store: false,
    );
  }

  void _onMicrophoneAudioData(int deviceId, String name, Object? data) {
    if (!_hasActiveGraph ||
        _spectrogramSource != SpectrogramSource.microphone) {
      return;
    }
    // Skip the graph while the Audio tab is hidden.
    if (!isTabVisible) return;
    if (data is Uint8List) {
      _feedActiveGraph(data);
    } else if (data is List<int>) {
      _feedActiveGraph(Uint8List.fromList(data));
    } else if (data is List) {
      // Forwarded to a detached window: JSON decoding yields a List<dynamic>.
      _feedActiveGraph(Uint8List.fromList(data.cast<int>()));
    }
  }

  void _onAudioRxAudioData(int deviceId, String name, Object? data) {
    if (_spectrogramSource != SpectrogramSource.audioDevice ||
        deviceId != _spectrogramAudioDeviceId) {
      return;
    }
    // Play through the speaker when listening. Done before the visibility gate
    // so audio keeps playing while another tab is shown.
    if (_listenEnabled) _feedListen(data);

    if (!_hasActiveGraph) return;
    // Skip the graph while the Audio tab is hidden.
    if (!isTabVisible) return;
    if (data is Uint8List) {
      _feedActiveGraph(data);
    } else if (data is List<int>) {
      _feedActiveGraph(Uint8List.fromList(data));
    } else if (data is List) {
      _feedActiveGraph(Uint8List.fromList(data.cast<int>()));
    }
  }

  // ---------------------------------------------------------------------------
  // Listen to the selected audio device
  // ---------------------------------------------------------------------------

  /// Whether a listen toggle can be offered for the current source (an audio
  /// receive device, in the main window that owns the output hardware).
  bool get _listenAvailable =>
      _spectrogramSource == SpectrogramSource.audioDevice &&
      _audioChannelSupported &&
      !windowService.isChildWindow;

  Future<void> _toggleListen() async {
    if (_listenEnabled) {
      await _stopListen();
    } else {
      await _startListen();
    }
  }

  Future<void> _startListen() async {
    if (windowService.isChildWindow || _listenPlayer != null) return;
    final PcmPlayer player = PcmPlayer();
    try {
      await player.setLogLevelError();
      await player.setup(
        sampleRate: 32000,
        channelCount: 1,
        deviceId: _outputDeviceId.isEmpty ? null : _outputDeviceId,
      );
      player.start();
    } catch (_) {
      await player.release();
      return;
    }
    if (!mounted) {
      await player.release();
      return;
    }
    setState(() {
      _listenPlayer = player;
      _listenResampler = LinearResampler(
        inputRate: audioRxSampleRate,
        outputRate: 32000,
      );
      _listenEnabled = true;
    });
  }

  Future<void> _stopListen() async {
    final PcmPlayer? player = _listenPlayer;
    _listenPlayer = null;
    _listenResampler = null;
    if (mounted) {
      setState(() => _listenEnabled = false);
    } else {
      _listenEnabled = false;
    }
    if (player != null) {
      try {
        await player.release();
      } catch (_) {}
    }
  }

  /// Downsamples one block of captured 48 kHz PCM to the 32 kHz output rate,
  /// applies the output volume/mute, and queues it for playback.
  void _feedListen(Object? data) {
    final PcmPlayer? player = _listenPlayer;
    final LinearResampler? resampler = _listenResampler;
    if (player == null || resampler == null) return;

    final Uint8List bytes;
    if (data is Uint8List) {
      bytes = data;
    } else if (data is List<int>) {
      bytes = Uint8List.fromList(data);
    } else if (data is List) {
      bytes = Uint8List.fromList(data.cast<int>());
    } else {
      return;
    }

    final int n = bytes.lengthInBytes ~/ 2;
    if (n == 0) return;
    final Int16List in16;
    if (bytes.offsetInBytes.isEven) {
      in16 = bytes.buffer.asInt16List(bytes.offsetInBytes, n);
    } else {
      in16 = Int16List(n);
      final ByteData bd = ByteData.sublistView(bytes);
      for (int i = 0; i < n; i++) {
        in16[i] = bd.getInt16(i * 2, Endian.little);
      }
    }

    final Int16List out = resampler.process(in16);
    if (out.isEmpty) return;
    final double gain = _appMuted ? 0.0 : _appVolume;
    if (gain != 1.0) {
      for (int i = 0; i < out.length; i++) {
        int v = (out[i] * gain).round();
        if (v > 32767) {
          v = 32767;
        } else if (v < -32768) {
          v = -32768;
        }
        out[i] = v;
      }
    }
    unawaited(player.feed(out));
  }

  // ---------------------------------------------------------------------------
  // Audio device selection
  // ---------------------------------------------------------------------------

  /// Whether output-device selection is available on this platform.
  bool get _outputDeviceSelectable => AudioOutputDevices.isSupported;

  /// Whether input-device selection is available on this platform.
  bool get _inputDeviceSelectable => MicrophoneCapture.isSupported;

  /// Enumerates the available output and input devices for the dropdowns.
  Future<void> _loadAudioDevices() async {
    final outputs = _outputDeviceSelectable
        ? await AudioOutputDevices.list()
        : const <AudioOutputDevice>[];
    final inputs = _inputDeviceSelectable
        ? await MicrophoneCapture.listInputDevices()
        : const <InputDevice>[];
    if (!mounted) return;
    setState(() {
      _outputDevices = outputs;
      _inputDevices = inputs;
    });
  }

  void _onOutputDeviceChanged(String? id) {
    final value = id ?? '';
    setState(() => _outputDeviceId = value);
    // Persist globally (device 0) so the selection survives restarts and is
    // shared with the radio audio player.
    _broker.dispatch(
      deviceId: 0,
      name: 'OutputAudioDevice',
      data: value,
      store: true,
    );
    // Tell the connected radio's audio player to switch devices live.
    if (_currentRadioDeviceId > 0) {
      _broker.dispatch(
        deviceId: _currentRadioDeviceId,
        name: 'SetOutputAudioDevice',
        data: value,
        store: false,
      );
    }
  }

  void _onInputDeviceChanged(String? id) {
    final value = id ?? '';
    setState(() => _inputDeviceId = value);
    // Publish on device 0 (persisted, shared). The main window owns the
    // microphone and applies the change via its 'InputAudioDevice'
    // subscription, so changing this from a detached window moves the main
    // window's device rather than opening a second capture here.
    _broker.dispatch(
      deviceId: 0,
      name: 'InputAudioDevice',
      data: value,
      store: true,
    );
  }

  /// Keeps the output-device dropdown in sync when the selection changes in any
  /// window (so a detached tab and the main window always agree).
  void _onOutputAudioDeviceChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final value = data is String ? data : '';
    if (value == _outputDeviceId) return;
    setState(() => _outputDeviceId = value);
    // Move an active listen stream to the newly selected output device.
    if (_listenEnabled &&
        _listenPlayer != null &&
        !windowService.isChildWindow) {
      unawaited(
        _listenPlayer!.setup(
          sampleRate: 32000,
          channelCount: 1,
          deviceId: value.isEmpty ? null : value,
        ),
      );
    }
  }

  /// Applies an input-device change. All windows update the dropdown, but only
  /// the main window (which owns the microphone hardware) restarts capture; a
  /// detached window must never open the mic (a second capture on the same
  /// device fails/crashes).
  void _onInputAudioDeviceChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final value = data is String ? data : '';
    if (value != _inputDeviceId) {
      setState(() => _inputDeviceId = value);
    }
    if (windowService.isChildWindow) return;
    // Only restart the shared capture if we currently hold it for the
    // spectrograph; SharedMicrophone re-opens on the new device.
    if (_micHandle != null) {
      unawaited(
        SharedMicrophone.instance.setDeviceId(value.isEmpty ? null : value),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  /// Builds the "Devices" section (output/input selection) shown at the top of
  /// the tab. Returns an empty list on platforms where neither output nor input
  /// device selection is available (e.g. web/iOS), so nothing is rendered.
  List<Widget> _buildDevicesSection() {
    if (!_outputDeviceSelectable && !_inputDeviceSelectable) {
      return const <Widget>[];
    }
    return [
      Row(
        children: [
          _buildSectionTitle(AppLocalizations.of(context).audioSectionDevices),
          const Spacer(),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            tooltip: AppLocalizations.of(context).audioRefreshDevices,
            icon: const Icon(Icons.refresh, size: 18),
            onPressed: _loadAudioDevices,
          ),
        ],
      ),
      if (_outputDeviceSelectable)
        _buildDeviceDropdown(
          label: AppLocalizations.of(context).audioOutput,
          value: _outputDeviceId,
          items: [
            for (final d in _outputDevices)
              DropdownMenuItem<String>(
                value: d.id,
                child: Text(d.label, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: _onOutputDeviceChanged,
        ),
      if (_inputDeviceSelectable)
        _buildDeviceDropdown(
          label: AppLocalizations.of(context).audioInput,
          value: _inputDeviceId,
          items: [
            for (final d in _inputDevices)
              DropdownMenuItem<String>(
                value: d.id,
                child: Text(d.label, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: _onInputDeviceChanged,
        ),
      const SizedBox(height: 16),
    ];
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ..._buildDevicesSection(),
                  _buildSectionTitle(AppLocalizations.of(context).tabRadio),
                  if (_isSdr)
                    _buildSdrSquelch()
                  else ...[
                    _buildSliderRow(
                      label: AppLocalizations.of(context).audioVolume,
                      value: _radioVolume.toDouble(),
                      min: 0,
                      max: 15,
                      divisions: 15,
                      valueLabel: '$_radioVolume',
                      enabled: _isConnected,
                      onChanged: _onRadioVolumeChanged,
                      onChangeEnd: _onRadioVolumeCommitted,
                    ),
                    _buildSliderRow(
                      label: AppLocalizations.of(context).audioSquelch,
                      value: _squelchLevel.toDouble(),
                      min: 0,
                      max: 9,
                      divisions: 9,
                      valueLabel: '$_squelchLevel',
                      enabled: _isConnected,
                      onChanged: _onSquelchChanged,
                      onChangeEnd: _onSquelchCommitted,
                    ),
                  ],
                  // Web and iOS expose only the Radio controls above: there is no
                  // audio channel for application/microphone/computer audio or
                  // the spectrograph, so those sections are hidden there.
                  if (_audioChannelSupported) ...[
                    const SizedBox(height: 16),
                    _buildSectionTitle(
                      AppLocalizations.of(context).audioSectionComputer,
                    ),
                    _buildSliderRow(
                      label: AppLocalizations.of(context).audioApplication,
                      value: _appVolume,
                      min: 0,
                      max: 1,
                      valueLabel: '${(_appVolume * 100).round()}%',
                      enabled: _currentRadioDeviceId > 0,
                      muted: _appMuted,
                      onMuteToggled: _currentRadioDeviceId > 0
                          ? _onAppMuteToggled
                          : null,
                      onChanged: _onAppVolumeChanged,
                    ),
                    if (SystemAudio.isSupported)
                      _buildSliderRow(
                        label: AppLocalizations.of(context).audioMaster,
                        value: _masterVolume,
                        min: 0,
                        max: 1,
                        valueLabel: _masterAvailable
                            ? '${(_masterVolume * 100).round()}%'
                            : AppLocalizations.of(context).audioNa,
                        enabled: _masterAvailable,
                        muted: _masterMuted,
                        onMuteToggled: _masterAvailable
                            ? _onMasterMuteToggled
                            : null,
                        onChangeStart: (_) => _draggingMaster = true,
                        onChanged: _onMasterVolumeChanged,
                        onChangeEnd: (_) => _draggingMaster = false,
                      ),
                    _buildSliderRow(
                      label: AppLocalizations.of(context).audioMicGain,
                      value: _micGain,
                      min: 1,
                      max: 8,
                      valueLabel: '${(_micGain * 100).round()}%',
                      enabled: MicrophoneCapture.isSupported,
                      onChanged: _onMicGainSliderChanged,
                    ),
                    if (!MicrophoneCapture.isSupported)
                      Padding(
                        padding: const EdgeInsets.only(left: 4, top: 2),
                        child: Text(
                          AppLocalizations.of(context).audioMicNotAvailable,
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    if (_showSpectrogram) ...[
                      const SizedBox(height: 16),
                      _buildSpectrogramHeader(),
                      ClipRect(
                        child: SizedBox(
                          height: 200,
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _setGraphType(
                                _graphType == GraphType.amplitude
                                    ? GraphType.spectrogram
                                    : GraphType.amplitude,
                              ),
                              child: _buildGraph(),
                            ),
                          ),
                        ),
                      ),
                      if (_micNeeded && _micError != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 4, top: 4),
                          child: Text(
                            _micError!,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.redAccent,
                            ),
                          ),
                        ),
                    ],
                    if (_analysisProtocol != null &&
                        _signalAnalysisEnabled) ...[
                      const SizedBox(height: 16),
                      _buildSectionTitle(
                        AppLocalizations.of(
                          context,
                        ).audioSignalQuality(_analysisProtocol!),
                      ),
                      SignalAnalysisSection(
                        analysis: _signalAnalysis?.protocol == _analysisProtocol
                            ? _signalAnalysis
                            : null,
                        protocol: _analysisProtocol!,
                      ),
                    ],
                  ],
                  // Hosted web build: the desktop audio sections don't apply, but
                  // the Application volume controls this browser's playback of the
                  // host's mirrored audio — independent of the host's own volume and
                  // saved locally in the browser.
                  if (HostBridge.isHosted) ...[
                    const SizedBox(height: 16),
                    _buildSectionTitle(
                      AppLocalizations.of(context).audioSectionComputer,
                    ),
                    _buildSliderRow(
                      label: AppLocalizations.of(context).audioApplication,
                      value: _appVolume,
                      min: 0,
                      max: 1,
                      valueLabel: '${(_appVolume * 100).round()}%',
                      enabled: true,
                      onChanged: _onAppVolumeChanged,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _spectrogramTitle() {
    switch (_spectrogramSource) {
      case SpectrogramSource.radio:
        return AppLocalizations.of(context).audioSpectRadio;
      case SpectrogramSource.microphone:
        return AppLocalizations.of(context).audioSpectMic;
      case SpectrogramSource.audioDevice:
        return _audioRxDeviceName(_spectrogramAudioDeviceId);
      case SpectrogramSource.none:
        return AppLocalizations.of(context).audioSpectNone;
    }
  }

  /// The configured Audio Receive Devices (device 0), for the spectrograph menu.
  List<AudioRxDevice> _readAudioRxDevices() {
    final Object? raw = _broker.getValueDynamic(0, audioRxDevicesKey);
    final List<AudioRxDevice> out = <AudioRxDevice>[];
    if (raw is List) {
      for (final Object? e in raw) {
        if (e is Map) out.add(AudioRxDevice.fromMap(e));
      }
    }
    return out;
  }

  /// Display name of an Audio Receive Device by its own id, with a fallback.
  String _audioRxDeviceName(int id) {
    for (final AudioRxDevice d in _readAudioRxDevices()) {
      if (d.deviceId == id) {
        return d.name.isNotEmpty ? d.name : 'Audio device';
      }
    }
    return 'Audio device';
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
      ),
    );
  }

  /// Renders the active graph (spectrograph or amplitude) for the current
  /// source, or a black placeholder before its controller exists.
  Widget _buildGraph() {
    if (_graphType == GraphType.amplitude) {
      return _amplitude == null
          ? const ColoredBox(color: Colors.black)
          : AmplitudeView(controller: _amplitude!);
    }
    return _spectrogram == null
        ? const ColoredBox(color: Colors.black)
        : SpectrogramView(controller: _spectrogram!);
  }

  /// The graph section title, with a graph-type toggle (spectrograph vs
  /// amplitude) and, for an audio receive device, a listen toggle.
  Widget _buildSpectrogramHeader() {
    final bool amplitude = _graphType == GraphType.amplitude;
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _spectrogramTitle(),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
          Tooltip(
            message: amplitude
                ? 'Show frequency spectrograph'
                : 'Show amplitude (level) graph',
            child: InkWell(
              onTap: () => _setGraphType(
                amplitude ? GraphType.spectrogram : GraphType.amplitude,
              ),
              borderRadius: BorderRadius.circular(4),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  amplitude ? Icons.graphic_eq : Icons.show_chart,
                  size: 20,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          if (_listenAvailable)
            Tooltip(
              message: _listenEnabled
                  ? 'Stop listening to this device'
                  : 'Listen to this device',
              child: InkWell(
                onTap: _toggleListen,
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    _listenEnabled ? Icons.volume_up : Icons.volume_off,
                    size: 20,
                    color: _listenEnabled
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// A labelled dropdown for selecting an audio device. A leading "Default"
  /// entry (empty id) always represents the OS default device. If the persisted
  /// [value] is no longer present (device unplugged), it falls back to Default.
  Widget _buildDeviceDropdown({
    required String label,
    required String value,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
  }) {
    final allItems = <DropdownMenuItem<String>>[
      DropdownMenuItem<String>(
        value: '',
        child: Text(AppLocalizations.of(context).audioDefault),
      ),
      ...items,
    ];
    final bool present = allItems.any((item) => item.value == value);
    final String effectiveValue = present ? value : '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: const TextStyle(fontSize: 13)),
          ),
          Expanded(
            child: DropdownButton<String>(
              value: effectiveValue,
              isExpanded: true,
              isDense: true,
              items: allItems,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliderRow({
    required String label,
    required double value,
    required double min,
    required double max,
    int? divisions,
    required String valueLabel,
    required bool enabled,
    bool? muted,
    VoidCallback? onMuteToggled,
    ValueChanged<double>? onChangeStart,
    required ValueChanged<double> onChanged,
    ValueChanged<double>? onChangeEnd,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final theme = Theme.of(context);
          final bool showValue = constraints.maxWidth > 350;
          return Row(
            children: [
              SizedBox(
                width: 90,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: enabled ? null : theme.disabledColor,
                  ),
                ),
              ),
              if (onMuteToggled != null)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  tooltip: (muted ?? false)
                      ? AppLocalizations.of(context).audioUnmute
                      : AppLocalizations.of(context).audioMute,
                  icon: Icon(
                    (muted ?? false) ? Icons.volume_off : Icons.volume_up,
                    size: 18,
                    color: enabled ? null : theme.disabledColor,
                  ),
                  onPressed: enabled ? onMuteToggled : null,
                ),
              Expanded(
                child: Slider(
                  value: value.clamp(min, max),
                  min: min,
                  max: max,
                  divisions: divisions,
                  onChangeStart: enabled ? onChangeStart : null,
                  onChanged: enabled ? onChanged : null,
                  onChangeEnd: enabled ? onChangeEnd : null,
                ),
              ),
              if (showValue)
                SizedBox(
                  width: 44,
                  child: Text(
                    valueLabel,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 12,
                      color: enabled ? null : theme.disabledColor,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      clipBehavior: Clip.hardEdge,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showButton = constraints.maxWidth > 180;
          return Row(
            children: [
              Text(
                AppLocalizations.of(context).tabAudio,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              if (showButton && _audioChannelSupported)
                SizedBox(
                  height: 28,
                  child: ElevatedButton(
                    onPressed: (_audioEnabled || _isConnected)
                        ? _onEnable
                        : null,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      textStyle: const TextStyle(fontSize: 12),
                      backgroundColor: _audioEnabled
                          ? Colors.red.shade300
                          : null,
                      foregroundColor: _audioEnabled ? Colors.black : null,
                    ),
                    child: Text(
                      _audioEnabled
                          ? AppLocalizations.of(context).audioDisable
                          : AppLocalizations.of(context).audioEnable,
                    ),
                  ),
                ),
              if (showButton && _audioChannelSupported)
                const SizedBox(width: 8),
              // The only sub-menu items are spectrograph sources, which are not
              // supported on web/iOS, so the menu button is hidden there.
              if (_audioChannelSupported)
                Builder(
                  builder: (context) => InkWell(
                    onTap: () => _showMenu(context),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Image.asset(
                        'assets/images/MenuIcon.png',
                        width: 24,
                        height: 24,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        colorBlendMode: BlendMode.srcIn,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(Icons.menu, size: 24);
                        },
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _showMenu(BuildContext context) {
    final RenderBox button = context.findRenderObject() as RenderBox;
    final Offset offset = button.localToGlobal(Offset.zero);

    const menuItemPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 4);
    const menuItemHeight = 32.0;
    final List<AudioRxDevice> audioRxDevices = _readAudioRxDevices();

    Widget checkRow(String text, bool checked) => Row(
      children: [
        SizedBox(
          width: 20,
          child: checked
              ? const Text('✓', style: TextStyle(fontSize: 14))
              : null,
        ),
        Flexible(
          child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );

    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        offset.dx,
        offset.dy + button.size.height,
        offset.dx + button.size.width,
        offset.dy,
      ),
      items: [
        PopupMenuItem<String>(
          value: 'sourceNone',
          height: menuItemHeight,
          padding: menuItemPadding,
          child: checkRow(
            AppLocalizations.of(context).audioSpectMenuNone,
            _spectrogramSource == SpectrogramSource.none,
          ),
        ),
        PopupMenuItem<String>(
          value: 'sourceRadio',
          height: menuItemHeight,
          padding: menuItemPadding,
          child: checkRow(
            AppLocalizations.of(context).audioSpectRadio,
            _spectrogramSource == SpectrogramSource.radio,
          ),
        ),
        PopupMenuItem<String>(
          value: 'sourceMicrophone',
          height: menuItemHeight,
          padding: menuItemPadding,
          child: checkRow(
            AppLocalizations.of(context).audioSpectMic,
            _spectrogramSource == SpectrogramSource.microphone,
          ),
        ),
        if (audioRxDevices.isNotEmpty) ...[
          const PopupMenuDivider(height: 8),
          for (final AudioRxDevice d in audioRxDevices)
            PopupMenuItem<String>(
              value: 'audiorx:${d.deviceId}',
              height: menuItemHeight,
              padding: menuItemPadding,
              child: checkRow(
                d.name.isNotEmpty ? d.name : 'Audio device',
                _spectrogramSource == SpectrogramSource.audioDevice &&
                    _spectrogramAudioDeviceId == d.deviceId,
              ),
            ),
        ],
        if (_audioChannelSupported && _analysisProtocol != null) ...[
          const PopupMenuDivider(height: 8),
          PopupMenuItem<String>(
            value: 'signalAnalysis',
            height: menuItemHeight,
            padding: menuItemPadding,
            child: checkRow(
              AppLocalizations.of(
                context,
              ).audioSignalAnalysis(_analysisProtocol!),
              _signalAnalysisEnabled,
            ),
          ),
        ],
        if (windowService.canDetach) ...[
          const PopupMenuDivider(height: 8),
          PopupMenuItem<String>(
            value: 'detach',
            height: menuItemHeight,
            padding: menuItemPadding,
            child: Row(
              children: [
                const SizedBox(width: 20),
                Text(AppLocalizations.of(context).tabDetach),
              ],
            ),
          ),
        ],
      ],
    ).then((value) {
      if (!mounted || value == null) return;
      if (value.startsWith('audiorx:')) {
        final int id = int.tryParse(value.substring('audiorx:'.length)) ?? -1;
        if (id >= 0) {
          _setSpectrogramSource(
            SpectrogramSource.audioDevice,
            audioDeviceId: id,
          );
        }
        return;
      }
      switch (value) {
        case 'sourceNone':
          _setSpectrogramSource(SpectrogramSource.none);
          break;
        case 'sourceRadio':
          _setSpectrogramSource(SpectrogramSource.radio);
          break;
        case 'sourceMicrophone':
          _setSpectrogramSource(SpectrogramSource.microphone);
          break;
        case 'signalAnalysis':
          _setSignalAnalysisEnabled(!_signalAnalysisEnabled);
          break;
        case 'detach':
          windowService.createWindow('audio');
          break;
      }
    });
  }
}
