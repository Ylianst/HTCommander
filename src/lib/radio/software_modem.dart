/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0

Dart port of the C# SoftwareModem. This Data Broker handler processes PCM audio
from radios and decodes/encodes TNC frames using AFSK 1200 and PSK 2400
modulation via the hamlib software modem library.
*/

// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;

import '../hamlib/audio_config.dart';
import '../hamlib/vardefm/native_modulator.dart';
import '../models/radio_models.dart';
import '../services/data_broker.dart';
import '../services/data_broker_client.dart';
import '../utils/modem_setting.dart';
import '../utils/num_parsing.dart';
import 'modem_rx_worker.dart';
import 'modem_tx_encoder.dart';
import 'radio_models.dart' as radio;
import 'tnc_data_fragment.dart';
import 'data2g_fm_modem.dart';
import 'vardefm_modem.dart';
import 'xara_capture.dart';
import 'xara_modem.dart';

/// Software modem mode types.
enum SoftwareModemMode { none, afsk1200, psk2400, xara, vardefm, data2gfm }

/// Holds a frame waiting to be transmitted once the channel is clear. The
/// audio is generated at flush time so multiple queued frames can be bundled
/// into a single transmission (one preamble/postamble for all of them).
class _PendingTransmission {
  final Uint8List frameData;
  final FragmentFrameType frameType;
  final DateTime deadline;
  final String? tag;

  /// Which modem instance (general or APRS) should modulate this frame. Frames
  /// are only bundled together when they share the same target instance.
  final _ModemInstance target;
  _PendingTransmission(
    this.frameData,
    this.frameType,
    this.deadline,
    this.target,
    this.tag,
  );
}

/// Per-radio modem state. Holds up to two full modem pipelines: a general one
/// (the user-selected mode) and a dedicated APRS one (AFSK 1200), plus the
/// radio-global clear-channel transmit queue.
class _RadioModemState {
  int deviceId;
  String macAddress;
  String currentChannelName = '';
  int currentChannelId = 0;
  int currentRegionId = 0;
  bool passiveMonitor = false;

  /// When true, this is a paired Audio Receive Device source: before each frame
  /// is dispatched, the channel id / region / name are refreshed from the live
  /// [deviceId] radio so the frame is attributed to whatever channel the radio
  /// is tuned to when the audio is submitted for decoding.
  bool followRadioChannel = false;

  /// Cached id of the channel named "APRS" on this radio (-1 if none). Used to
  /// route received audio and transmits to the APRS modem instance.
  int aprsChannelId = -1;

  /// Current channel-lock state for this radio, mirrored from `LockState`
  /// broker events. Used to tag decoded frames with a `usage` so that
  /// usage-filtered handlers (Torrent / BBS / Terminal) receive locked-mode
  /// traffic that arrives via the software modem, matching the hardware
  /// modem's [Radio._accumulateFragment] behaviour.
  bool lockIsLocked = false;
  String? lockUsage;
  int lockChannelId = -1;

  /// Modem override carried by the current lock, or `null` when the lock does
  /// not override the modem. [SoftwareModemMode.none] means the lock forces the
  /// radio's hardware TNC (software modem off for this radio); any other value
  /// forces that software mode regardless of the global setting.
  SoftwareModemMode? lockModemOverride;
  bool? lockXaraWide;

  /// The user's general software modem (null when the general modem is off).
  _ModemInstance? generalModem;

  /// The dedicated APRS modem, always AFSK 1200 (null when the APRS modem is
  /// off). Used only for audio on / transmits to the APRS channel.
  _ModemInstance? aprsModem;

  // Clear-channel transmit queue (radio-global; one transmission at a time).
  final List<_PendingTransmission> transmitQueue = [];
  bool waitingForChannel = false;
  bool channelIsClear = false;

  /// An already-modulated bundle held back because the radio started receiving
  /// while it was being encoded; sent as soon as the channel is clear again.
  Uint8List? heldPcm;
  DateTime? heldPcmDeadline;

  bool get hasPendingTx => transmitQueue.isNotEmpty || heldPcm != null;

  /// True while a bundled transmission is being modulated off-isolate. Prevents
  /// a concurrent channel-access slot from starting a second overlapping keyup
  /// during the (now asynchronous) encode.
  bool encoding = false;
  Timer? channelWaitTimer;

  _RadioModemState({required this.deviceId, required this.macAddress});

  void dispose() {
    channelWaitTimer?.cancel();
    channelWaitTimer = null;
    transmitQueue.clear();
    heldPcm = null;
    heldPcmDeadline = null;
    waitingForChannel = false;
    generalModem?.dispose();
    generalModem = null;
    aprsModem?.dispose();
    aprsModem = null;
  }
}

/// One complete software-modem pipeline (receive + transmit) for a single
/// modulation mode. A radio holds up to two of these: one for the user's
/// general mode and one dedicated to the APRS channel (AFSK 1200). Each has its
/// own FX.25 FEC setting.
class _ModemInstance {
  final SoftwareModemMode mode;
  final FragmentEncodingType encoding;

  /// When true, transmitted frames meeting the AX.25 minimum length are wrapped
  /// in FX.25 forward error correction. Independent per instance.
  bool fecEnabled;

  final AudioConfig audioConfig;

  /// PCM sample rate this pipeline is fed at. 32k for the radio/SBC path, 48k
  /// for audio-device sources.
  final int sampleRate;

  ModemRxWorker? receiver;
  TncDataFragment Function()? receiveContext;

  /// Non-null only for [SoftwareModemMode.xara]: the VARA FM compatible modem,
  /// running in its own isolate.
  XaraModem? xara;

  /// Non-null only for [SoftwareModemMode.vardefm], running in its own isolate.
  VardeFmModem? vardefm;

  /// Non-null only for [SoftwareModemMode.data2gfm], running in its own isolate.
  Data2gFmModem? data2gfm;

  _ModemInstance({
    required this.mode,
    required this.encoding,
    required this.fecEnabled,
    required this.audioConfig,
    this.sampleRate = 32000,
  });

  /// Feed a block of little-endian 16-bit mono PCM to this pipeline's
  /// demodulator.
  void processSamples(Uint8List data, int offset, int length) {
    if (data2gfm != null) {
      data2gfm!.pushRx(data, offset, length);
      return;
    }
    if (vardefm != null) {
      vardefm!.pushRx(data, offset, length);
      return;
    }
    if (xara != null) {
      xara!.pushRx(data, offset, length);
      return;
    }
    receiver?.process(data, offset, length, context: receiveContext?.call());
  }

  void dispose() {
    receiver?.dispose();
    receiver = null;
    receiveContext = null;
    vardefm?.dispose();
    vardefm = null;
    data2gfm?.dispose();
    data2gfm = null;
    xara?.dispose();
    xara = null;
  }
}

/// Software modem Data Broker handler that processes radio PCM for TNC frames
/// and connected-mode streams using the selected modulation.
class SoftwareModem {
  final DataBrokerClient _broker = DataBrokerClient();
  final Map<int, _RadioModemState> _radioModems = {};

  /// Radios currently streaming received audio frames over Bluetooth (between
  /// a receive AudioDataStart and its AudioDataEnd). This reflects the radio's
  /// squelch, unlike RSSI, and no software modem transmits while it is set.
  final Set<int> _radioReceiving = <int>{};

  /// Receive-only external audio sources (Audio Receive Devices) keyed by their
  /// own source id. Each holds one decode pipeline fed from a sound-card input
  /// instead of a radio's Bluetooth audio. Kept separate from [_radioModems] so
  /// external sources never collide with a radio's own decode state.
  final Map<int, _ModemInstance> _externalInstances = {};

  /// Off-isolate transmit-audio encoder. AFSK/PSK tone and FX.25
  /// generation run here instead of on the UI isolate, so a channel-access slot
  /// that fires during window/tab interaction can't stall the real-time audio.
  final ModemTxEncoder _txEncoder = ModemTxEncoder();
  SoftwareModemMode _currentMode = SoftwareModemMode.none;
  // When true, transmitted packets that meet the AX.25 minimum length are wrapped
  // in FX.25 forward error correction. When false, all packets are sent as plain
  // AX.25 (no FEC). Lets the user test with and without FX.25.
  bool _fecEnabled = true;
  // The APRS modem is an independent pipeline used only for the APRS channel. It
  // is either off or AFSK 1200 and has its own FX.25 FEC setting, separate from
  // the general modem above.
  SoftwareModemMode _aprsMode = SoftwareModemMode.none;
  bool _aprsFecEnabled = true;
  bool _disposed = false;
  bool _initialized = false;
  static final math.Random _rng = math.Random();

  /// When true, received XARA and VardeFM bursts are analysed for reception
  /// quality: the decoder captures the equalized constellation and each result
  /// is published on device 1 as 'SignalAnalysis' for the Audio tab's analysis
  /// panel. Off by default so nothing extra is computed unless enabled.
  bool _signalAnalysisEnabled = false;

  /// Gets the current modem mode.
  SoftwareModemMode get currentMode => _currentMode;

  /// Checks if software modem is enabled.
  bool get isEnabled => _currentMode != SoftwareModemMode.none;

  /// Initialize the software modem handler.
  void init() {
    if (_initialized || _disposed) return;
    _initialized = true;

    // Load saved mode from device 0 (settings)
    final String savedMode =
        _broker.getValue<String>(0, 'SoftwareModemMode', 'None') ?? 'None';
    _currentMode = _parseMode(savedMode);
    if (normalizeModemSetting(savedMode) != savedMode) {
      // Persist the replacement for a retired modem (e.g. DART -> none).
      _broker.dispatch(
        deviceId: 0,
        name: 'SoftwareModemMode',
        data: _currentMode.name,
        store: true,
      );
    }

    // Load saved FX.25 FEC preference (defaults to enabled).
    _fecEnabled = _broker.getValue<bool>(0, 'SoftwareModemFec', true) ?? true;

    // Load the independent APRS modem settings (off or AFSK 1200, own FEC).
    _aprsMode = _parseAprsMode(
      _broker.getValue<String>(0, 'AprsSoftwareModemMode', 'None') ?? 'None',
    );
    _aprsFecEnabled =
        _broker.getValue<bool>(0, 'AprsSoftwareModemFec', true) ?? true;

    // Load the reception-analysis toggle (defaults to off).
    _signalAnalysisEnabled =
        _broker.getValue<bool>(0, 'SignalAnalysisEnabled', false) ?? false;

    // Subscribe to mode changes on device 0
    _broker.subscribe(
      deviceId: 0,
      name: 'SetSoftwareModemMode',
      callback: _onSetModeRequested,
    );

    // Subscribe to FX.25 FEC on/off changes on device 0
    _broker.subscribe(
      deviceId: 0,
      name: 'SetSoftwareModemFec',
      callback: _onSetFecRequested,
    );

    // Subscribe to reception-analysis on/off changes on device 0
    _broker.subscribe(
      deviceId: 0,
      name: 'SetSignalAnalysisEnabled',
      callback: _onSetSignalAnalysisEnabledRequested,
    );

    // Subscribe to the independent APRS modem mode / FEC changes on device 0.
    _broker.subscribe(
      deviceId: 0,
      name: 'SetAprsSoftwareModemMode',
      callback: _onSetAprsModeRequested,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'SetAprsSoftwareModemFec',
      callback: _onSetAprsFecRequested,
    );

    // Subscribe to audio data from all radios
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'AudioDataAvailable',
      callback: _onAudioDataAvailable,
    );

    // Subscribe to HtStatus changes from all radios to update channel info
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'HtStatus',
      callback: _onHtStatusChanged,
    );

    // Subscribe to LockState changes from all radios so decoded frames can be
    // tagged with the locked usage (Torrent / BBS / Terminal), matching the
    // hardware modem receive path.
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'LockState',
      callback: _onLockStateChanged,
    );

    // Subscribe to transmit packet requests from all radios
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'SoftModemTransmitPacket',
      callback: _onTransmitPacketRequested,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'CancelAprsTransmit',
      callback: (deviceId, _, data) {
        if (data is String && data.startsWith('aprs-outbox:')) {
          _radioModems[deviceId]?.transmitQueue.removeWhere(
            (p) => p.tag == data || p.tag?.startsWith('$data:') == true,
          );
        }
      },
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'CancelDataTransmit',
      callback: _onCancelDataTransmit,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'CancelFileTransmit',
      callback: (deviceId, _, data) {
        if (data is String && data.startsWith('file-transfer:')) {
          _radioModems[deviceId]?.transmitQueue.removeWhere(
            (p) => p.tag == data,
          );
        }
      },
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'BbsEnabled',
      callback: _onBbsEnabled,
    );

    // Subscribe to channel-clear notifications from all radios
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'ChannelClear',
      callback: _onChannelClear,
    );

    // Received audio runs mark the radio as receiving (squelch open), which
    // blocks every software modem transmission until the run ends.
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'AudioDataStart',
      callback: _onRadioAudioStart,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'AudioDataEnd',
      callback: _onRadioAudioEnd,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'AudioState',
      callback: _onRadioAudioState,
    );

    // XARA (VARA FM compatible) connected-mode link control, per radio.
    for (final String command in const <String>[
      'XaraConnect',
      'XaraSend',
      'XaraDisconnect',
      'XaraAbort',
    ]) {
      _broker.subscribe(
        deviceId: DataBroker.allDevices,
        name: command,
        callback: _onXaraCommand,
      );
    }
    _broker.subscribe(
      deviceId: 0,
      name: 'SetXaraWide',
      callback: _onSetXaraWideRequested,
    );
    _broker.subscribeMultiple(
      deviceId: 0,
      names: const <String>['SetXaraTxLatencyMs', 'SetXaraTxKeyUpMs'],
      callback: _onSetXaraTimingRequested,
    );
    for (final String command in const <String>[
      'VardeFmConnect',
      'VardeFmSend',
      'VardeFmDisconnect',
      'VardeFmAbort',
    ]) {
      _broker.subscribe(
        deviceId: DataBroker.allDevices,
        name: command,
        callback: _onVardeFmCommand,
      );
    }
    _broker.subscribe(
      deviceId: 0,
      name: 'SetVardeFmWide',
      callback: _onSetVardeFmWideRequested,
    );
    for (final String command in const <String>[
      'Data2gFmConnect',
      'Data2gFmSend',
      'Data2gFmDisconnect',
      'Data2gFmAbort',
      'Data2gFmPing',
    ]) {
      _broker.subscribe(
        deviceId: DataBroker.allDevices,
        name: command,
        callback: _onData2gFmCommand,
      );
    }
    _broker.subscribe(
      deviceId: 0,
      name: 'SetData2gFmWide',
      callback: _onSetData2gFmWideRequested,
    );
    _broker.subscribeMultiple(
      deviceId: 0,
      names: const <String>['SetData2gFmTxLatencyMs', 'SetData2gFmTxKeyUpMs'],
      callback: _onSetData2gFmTimingRequested,
    );

    // Publish initial mode
    _broker.dispatch(
      deviceId: 0,
      name: 'SoftwareModemMode',
      data: _currentMode.name,
      store: true,
    );

    // Publish initial FX.25 FEC state
    _broker.dispatch(
      deviceId: 0,
      name: 'SoftwareModemFec',
      data: _fecEnabled,
      store: true,
    );

    // Publish initial APRS modem mode and FEC state.
    _broker.dispatch(
      deviceId: 0,
      name: 'AprsSoftwareModemMode',
      data: _aprsMode.name,
      store: true,
    );
    _broker.dispatch(
      deviceId: 0,
      name: 'AprsSoftwareModemFec',
      data: _aprsFecEnabled,
      store: true,
    );

    _debug('SoftwareModem initialized with mode: ${_currentMode.name}');
  }

  /// Dispose the software modem handler.
  void dispose() {
    if (_disposed) return;
    _disposed = true;

    _txEncoder.dispose();
    for (final state in _radioModems.values) {
      state.dispose();
    }
    _radioModems.clear();
    for (final instance in _externalInstances.values) {
      instance.dispose();
    }
    _externalInstances.clear();
    _broker.dispose();
  }

  // ---------------------------------------------------------------------------
  // Mode management
  // ---------------------------------------------------------------------------

  static SoftwareModemMode _parseMode(String mode) {
    switch (normalizeModemSetting(mode).toUpperCase()) {
      case 'AFSK1200':
        return SoftwareModemMode.afsk1200;
      case 'PSK2400':
        return SoftwareModemMode.psk2400;
      case 'XARA':
        return SoftwareModemMode.xara;
      case 'VARDEFM':
        return nativeVardeFmSupported
            ? SoftwareModemMode.vardefm
            : SoftwareModemMode.none;
      case 'DATA2GFM':
        return nativeData2gFmSupported
            ? SoftwareModemMode.data2gfm
            : SoftwareModemMode.none;
      default:
        return SoftwareModemMode.none;
    }
  }

  /// Parses an APRS modem setting. The APRS modem supports only AFSK 1200
  /// (or off), so any other value maps to [SoftwareModemMode.none].
  static SoftwareModemMode _parseAprsMode(String mode) {
    final parsed = _parseMode(mode);
    return parsed == SoftwareModemMode.afsk1200
        ? parsed
        : SoftwareModemMode.none;
  }

  static FragmentEncodingType _getEncodingType(SoftwareModemMode mode) {
    switch (mode) {
      case SoftwareModemMode.afsk1200:
        return FragmentEncodingType.softwareAfsk1200;
      case SoftwareModemMode.psk2400:
        return FragmentEncodingType.softwarePsk2400;
      case SoftwareModemMode.xara:
        return FragmentEncodingType.softwareXara;
      case SoftwareModemMode.vardefm:
      case SoftwareModemMode.data2gfm:
      default:
        return FragmentEncodingType.unknown;
    }
  }

  /// Parses a lock's modem override string into a mode, or `null` when the lock
  /// carries no override. 'Hardware' maps to [SoftwareModemMode.none] (force the
  /// hardware TNC). Software modes are unavailable on web / iOS, where they fall
  /// back to the hardware TNC.
  static SoftwareModemMode? _parseLockModem(String? modem) {
    if (modem == null) return null;
    final String m = modem.trim();
    if (m.isEmpty || m.toLowerCase() == 'hardware') {
      return SoftwareModemMode.none;
    }
    final bool audioSupported = !kIsWeb && !Platform.isIOS;
    return audioSupported ? _parseMode(m) : SoftwareModemMode.none;
  }

  /// The general modem mode in effect for [state]: the lock's modem override
  /// when present, otherwise the global user setting.
  SoftwareModemMode _effectiveGeneralMode(_RadioModemState state) =>
      state.lockModemOverride ?? _currentMode;

  /// Rebuilds [state]'s general modem instance so it matches the effective
  /// general mode (lock override or global). No-op when already correct.
  void _rebuildGeneralModem(_RadioModemState state) {
    final SoftwareModemMode mode = _effectiveGeneralMode(state);
    final SoftwareModemMode current =
        state.generalModem?.mode ?? SoftwareModemMode.none;
    if (current == mode &&
        (mode != SoftwareModemMode.xara ||
            state.generalModem?.xara?.config.wide ==
                _effectiveXaraWide(state)) &&
        (mode != SoftwareModemMode.vardefm ||
            state.generalModem?.vardefm?.config.wide ==
                _effectiveVardeFmWide) &&
        (mode != SoftwareModemMode.data2gfm ||
            state.generalModem?.data2gfm?.config.wide ==
                _effectiveData2gFmWide)) {
      return;
    }
    state.generalModem?.dispose();
    state.generalModem = mode == SoftwareModemMode.none
        ? null
        : _buildInstance(state, mode, _fecEnabled);
  }

  bool _effectiveXaraWide(_RadioModemState state) =>
      state.lockXaraWide ??
      _broker.getValue<bool>(0, 'XaraWide', false) ??
      false;

  bool get _effectiveVardeFmWide =>
      _broker.getValue<bool>(0, 'VardeFmWide', false) ?? false;

  bool get _effectiveData2gFmWide =>
      _broker.getValue<bool>(0, 'Data2gFmWide', false) ?? false;

  int get _data2gFmKeyUpMs =>
      _broker.getValue<int>(
        0,
        'Data2gFmTxKeyUpMs',
        Data2gFmModemConfig.defaultTxKeyUpMs,
      ) ??
      Data2gFmModemConfig.defaultTxKeyUpMs;

  int get _data2gFmLatencyMs =>
      _broker.getValue<int>(
        0,
        'Data2gFmTxLatencyMs',
        Data2gFmModemConfig.defaultTxLatencyMs,
      ) ??
      Data2gFmModemConfig.defaultTxLatencyMs;

  /// Sets the software modem mode. When [persist] is false the change is
  /// applied live but the stored user preference (device 0 'SoftwareModemMode')
  /// is left untouched - used for temporary per-session overrides.
  void setMode(SoftwareModemMode mode, {bool persist = true}) {
    if (mode == SoftwareModemMode.vardefm && !nativeVardeFmSupported) {
      _broker.logError('[SoftwareModem] VardeFM is unavailable on this platform');
      mode = SoftwareModemMode.none;
    }
    if (mode == SoftwareModemMode.data2gfm && !nativeData2gFmSupported) {
      _broker.logError(
        '[SoftwareModem] Data2G FM is unavailable on this platform',
      );
      mode = SoftwareModemMode.none;
    }
    if (_currentMode == mode) return;

    _debug(
      'Changing software modem mode from ${_currentMode.name} to ${mode.name}',
    );

    // Cleanup all existing per-radio modem states
    for (final state in _radioModems.values) {
      state.dispose();
    }
    _radioModems.clear();

    _currentMode = mode;

    // Save to device 0 (settings). During a session override we do not persist
    // so the user's regular setting is preserved.
    _broker.dispatch(
      deviceId: 0,
      name: 'SoftwareModemMode',
      data: mode.name,
      store: persist,
    );

    _debug('Software modem mode changed to ${mode.name}');
  }

  /// Sets the independent APRS modem mode (off or AFSK 1200). Rebuilds all
  /// per-radio pipelines so the APRS instance is (re)created or removed.
  void setAprsMode(SoftwareModemMode mode, {bool persist = true}) {
    // The APRS modem is only ever off or AFSK 1200.
    final SoftwareModemMode target = _parseAprsMode(mode.name);
    if (_aprsMode == target) return;

    _debug('Changing APRS modem from ${_aprsMode.name} to ${target.name}');

    for (final state in _radioModems.values) {
      state.dispose();
    }
    _radioModems.clear();

    _aprsMode = target;
    _broker.dispatch(
      deviceId: 0,
      name: 'AprsSoftwareModemMode',
      data: _aprsMode.name,
      store: persist,
    );
  }

  void _onSetModeRequested(int deviceId, String name, Object? data) {
    if (_disposed) return;

    final String modeStr = (data is String) ? data : (data?.toString() ?? '');
    final SoftwareModemMode newMode = _parseMode(modeStr);
    setMode(newMode);
  }

  /// Enable/disable FX.25 forward error correction on transmit. When disabled,
  /// all packets are sent as plain AX.25 (no FEC).
  void _onSetFecRequested(int deviceId, String name, Object? data) {
    if (_disposed) return;
    if (data is! bool) return;
    _fecEnabled = data;
    // Apply to any live general instances immediately.
    for (final state in _radioModems.values) {
      state.generalModem?.fecEnabled = _fecEnabled;
    }
    _broker.dispatch(
      deviceId: 0,
      name: 'SoftwareModemFec',
      data: _fecEnabled,
      store: true,
    );
    _debug('Software modem FX.25 FEC ${_fecEnabled ? "enabled" : "disabled"}');
  }

  /// Enable/disable reception-quality analysis. When on, live XARA and VardeFM
  /// decodes capture the equalized constellation and publish per-burst
  /// diagnostics; when off, the decode path does no extra work.
  void _onSetSignalAnalysisEnabledRequested(
    int deviceId,
    String name,
    Object? data,
  ) {
    if (_disposed) return;
    if (data is! bool) return;
    _signalAnalysisEnabled = data;
    // Apply to any live instances immediately.
    for (final state in _radioModems.values) {
      state.generalModem?.xara?.setAnalysis(_signalAnalysisEnabled);
      state.generalModem?.vardefm?.setAnalysis(_signalAnalysisEnabled);
      state.generalModem?.data2gfm?.setAnalysis(_signalAnalysisEnabled);
    }
    _broker.dispatch(
      deviceId: 0,
      name: 'SignalAnalysisEnabled',
      data: _signalAnalysisEnabled,
      store: true,
    );
    _debug(
      'Reception analysis ${_signalAnalysisEnabled ? "enabled" : "disabled"}',
    );
  }

  /// Handle a request to change the independent APRS modem mode (off/AFSK1200).
  void _onSetAprsModeRequested(int deviceId, String name, Object? data) {
    if (_disposed) return;
    final String modeStr = (data is String) ? data : (data?.toString() ?? '');
    setAprsMode(_parseAprsMode(modeStr));
  }

  /// Enable/disable FX.25 FEC for the APRS modem (independent of the general
  /// modem's FEC setting).
  void _onSetAprsFecRequested(int deviceId, String name, Object? data) {
    if (_disposed) return;
    if (data is! bool) return;
    _aprsFecEnabled = data;
    // Apply to any live APRS instances immediately.
    for (final state in _radioModems.values) {
      state.aprsModem?.fecEnabled = _aprsFecEnabled;
    }
    _broker.dispatch(
      deviceId: 0,
      name: 'AprsSoftwareModemFec',
      data: _aprsFecEnabled,
      store: true,
    );
    _debug('APRS modem FX.25 FEC ${_aprsFecEnabled ? "enabled" : "disabled"}');
  }

  // ---------------------------------------------------------------------------
  // Audio data processing
  // ---------------------------------------------------------------------------

  /// Whether any software-modem processing applies to [deviceId]: the global
  /// general or APRS modem is on, or the radio's lock forces a software mode.
  bool _softwareActiveForDevice(int deviceId) {
    if (_currentMode != SoftwareModemMode.none ||
        _aprsMode != SoftwareModemMode.none) {
      return true;
    }
    final state = _radioModems[deviceId];
    if (state != null) {
      final override = state.lockModemOverride;
      return override != null && override != SoftwareModemMode.none;
    }
    // No pipeline yet (e.g. cleared by a global mode change): consult the
    // broker's stored lock state so a lock-forced software modem is honoured.
    final lock = _broker.getValue<Object>(deviceId, 'LockState', null);
    if (lock is Map) {
      final bool isLocked =
          (lock['isLocked'] ?? lock['IsLocked']) as bool? ?? false;
      if (isLocked) {
        final override = _parseLockModem(
          (lock['modem'] ?? lock['Modem']) as String?,
        );
        return override != null && override != SoftwareModemMode.none;
      }
    }
    return false;
  }

  void _onAudioDataAvailable(int deviceId, String name, Object? data) {
    if (_disposed || deviceId <= 0) return;
    if (!_softwareActiveForDevice(deviceId)) return;
    if (data is! Map) return;

    // Don't process transmitted audio
    final transmit = (data['transmit'] ?? data['Transmit']) as bool? ?? false;
    if (transmit) return;

    // Skip processing while an SSTV image is being received on this device. The
    // SSTV tones are not packet data; feeding them to the modem wastes CPU and
    // can cause spurious decodes. The voice/comms handler publishes this flag.
    if (_broker.getValue<bool>(deviceId, 'SstvReceiving', false) ?? false) {
      return;
    }

    final bytes = data['data'] ?? data['Data'];
    if (bytes is! Uint8List || bytes.isEmpty) return;

    final int offset = _readInt(data['offset'] ?? data['Offset']) ?? 0;
    final int length =
        _readInt(data['length'] ?? data['Length']) ?? (bytes.length - offset);
    final String channelName =
        (data['channelName'] ?? data['ChannelName']) as String? ?? '';

    _processPcmData(deviceId, bytes, offset, length, channelName);
  }

  void _processPcmData(
    int deviceId,
    Uint8List data,
    int offset,
    int length,
    String channelName,
  ) {
    if (!_softwareActiveForDevice(deviceId)) return;

    // Get or create modem state for this radio
    _RadioModemState? state = _radioModems[deviceId];
    if (state == null) {
      state = _createRadioModemState(deviceId);
      if (state == null) return;
      _radioModems[deviceId] = state;
    }

    // Update channel name if provided
    if (channelName.isNotEmpty) {
      state.currentChannelName = channelName;
    }

    // The stream tag is authoritative; late APRS status can otherwise divert
    // data-channel audio to the APRS modem during a half-duplex turn-around.
    // In APRSSat mode the stale channel tag is ignored and all audio is APRS;
    // fall back to the general modem if no APRS modem is enabled.
    final _ModemInstance? rx = _isAprsSat(state)
        ? (state.aprsModem ?? state.generalModem)
        : _isAprsChannel(state, channelName)
        ? state.aprsModem
        : state.generalModem;
    rx?.processSamples(data, offset, length);
  }

  /// Whether the radio is locked tracking an APRS satellite via VFO A.
  bool _isAprsSat(_RadioModemState state) =>
      state.lockIsLocked && state.lockUsage == radio.kAprsSatLockUsage;

  /// Prefer this packet's channel tag, falling back to status only if unnamed.
  bool _isAprsChannel(_RadioModemState state, String channelName) {
    if (channelName.isNotEmpty) return channelName == 'APRS';
    return state.aprsChannelId >= 0 &&
        state.currentChannelId == state.aprsChannelId;
  }

  // ---------------------------------------------------------------------------
  // Radio modem state creation and initialization
  // ---------------------------------------------------------------------------

  _RadioModemState? _createRadioModemState(int deviceId) {
    // Get radio MAC address from connected radios if possible
    String macAddress = '';
    final Object? connectedRadios = _broker.getValue<Object>(
      1,
      'ConnectedRadios',
      null,
    );
    if (connectedRadios is List) {
      for (final radio in connectedRadios) {
        if (radio is Map) {
          final devId = radio['DeviceId'] ?? radio['deviceId'];
          if (devId == deviceId) {
            macAddress =
                (radio['MacAddress'] ?? radio['macAddress'] ?? '') as String;
            break;
          }
        }
      }
    }

    final state = _RadioModemState(deviceId: deviceId, macAddress: macAddress);

    // Get current HtStatus for channel info
    final Object? htStatus = _broker.getValue<Object>(
      deviceId,
      'HtStatus',
      null,
    );
    if (htStatus is Map) {
      state.currentChannelId =
          _readInt(
            htStatus['currChId'] ??
                htStatus['curr_ch_id'] ??
                htStatus['CurrChId'],
          ) ??
          0;
      state.currentRegionId =
          _readInt(
            htStatus['currRegion'] ??
                htStatus['curr_region'] ??
                htStatus['CurrRegion'],
          ) ??
          0;
    }

    // Seed the current lock state (stored on the broker) so frames decoded
    // before the first LockState event still get tagged with their usage.
    final Object? lockState = _broker.getValue<Object>(
      deviceId,
      'LockState',
      null,
    );
    if (lockState is Map) {
      final bool isLocked =
          (lockState['isLocked'] ?? lockState['IsLocked']) as bool? ?? false;
      final String? usage =
          (lockState['usage'] ?? lockState['Usage']) as String?;
      if (isLocked && usage != null && usage.isNotEmpty) {
        state.lockIsLocked = true;
        state.lockUsage = usage;
        state.lockChannelId =
            _readInt(lockState['channelId'] ?? lockState['ChannelId']) ?? -1;
        state.lockModemOverride = _parseLockModem(
          (lockState['modem'] ?? lockState['Modem']) as String?,
        );
        state.lockXaraWide =
            (lockState['xaraWide'] ?? lockState['XaraWide']) as bool?;
      }
    }

    // Resolve the id of this radio's APRS channel for routing.
    state.aprsChannelId = _getAprsChannelId(deviceId);

    // Build the two modem pipelines that are enabled.
    final SoftwareModemMode generalMode = _effectiveGeneralMode(state);
    if (generalMode != SoftwareModemMode.none) {
      state.generalModem = _buildInstance(state, generalMode, _fecEnabled);
    }
    if (_aprsMode != SoftwareModemMode.none) {
      state.aprsModem = _buildInstance(state, _aprsMode, _aprsFecEnabled);
    }

    return state;
  }

  /// Returns the channel id of the "APRS" channel for [deviceId], or -1.
  int _getAprsChannelId(int deviceId) {
    final channels = _broker.getJsonListValue<RadioChannelInfo>(
      deviceId,
      'Channels',
      (json) => RadioChannelInfo.fromJson(json),
    );
    if (channels == null) return -1;
    for (final channel in channels) {
      if (channel.name == 'APRS') return channel.channelId;
    }
    return -1;
  }

  /// For a paired Audio Receive Device source ([state.followRadioChannel]),
  /// refresh its channel id / region / name from the live radio's `HtStatus`
  /// and `Channels` before submitting PCM to the receive worker.
  void _refreshFollowedChannel(_RadioModemState state) {
    if (!state.followRadioChannel) return;
    final int devId = state.deviceId;

    final Object? htStatus = _broker.getValue<Object>(devId, 'HtStatus', null);
    if (htStatus is Map) {
      final int? chId = _readInt(
        htStatus['currChId'] ?? htStatus['curr_ch_id'] ?? htStatus['CurrChId'],
      );
      if (chId != null) state.currentChannelId = chId;
      final int? region = _readInt(
        htStatus['currRegion'] ??
            htStatus['curr_region'] ??
            htStatus['CurrRegion'],
      );
      if (region != null) state.currentRegionId = region;
    }

    final channels = _broker.getJsonListValue<RadioChannelInfo>(
      devId,
      'Channels',
      (json) => RadioChannelInfo.fromJson(json),
    );
    if (channels != null) {
      for (final channel in channels) {
        if (channel.channelId == state.currentChannelId) {
          state.currentChannelName = channel.name;
          break;
        }
      }
    }
  }

  /// Builds one complete modem pipeline (receive + transmit) for [mode] with the
  /// given FX.25 [fecEnabled] flag. Frames it decodes are attributed to this
  /// exact instance (correct encoding / FEC) via per-instance callbacks.
  _ModemInstance _buildInstance(
    _RadioModemState state,
    SoftwareModemMode mode,
    bool fecEnabled, {
    int sampleRate = 32000,
  }) {
    // Audio configuration for 16-bit, mono at the pipeline's sample rate.
    final audioConfig = AudioConfig();
    audioConfig.devices[0].defined = true;
    audioConfig.devices[0].samplesPerSec = sampleRate;
    audioConfig.devices[0].bitsPerSample = 16;
    audioConfig.devices[0].numChannels = 1;
    audioConfig.channelMedium[0] = Medium.radio;
    audioConfig.channels[0].numSubchan = 1;

    switch (mode) {
      case SoftwareModemMode.afsk1200:
        audioConfig.channels[0].modemType = ModemType.afsk;
        audioConfig.channels[0].markFreq = 1200;
        audioConfig.channels[0].spaceFreq = 2200;
        audioConfig.channels[0].baud = 1200;
        break;
      case SoftwareModemMode.psk2400:
        audioConfig.channels[0].modemType = ModemType.qpsk;
        // Direwolf treats achan.baud as bits-per-second for PSK; GenTone derives
        // the 1200 symbol/s rate internally (baud * 0.5). Must match the 2400
        // bps passed to the demodulator below.
        audioConfig.channels[0].baud = 2400;
        audioConfig.channels[0].v26Alt = V26Alternative.b;
        break;
      case SoftwareModemMode.vardefm:
      case SoftwareModemMode.data2gfm:
      case SoftwareModemMode.xara:
      case SoftwareModemMode.none:
        break;
    }
    audioConfig.channels[0].txdelay = 30;
    audioConfig.channels[0].txtail = 10;

    final instance = _ModemInstance(
      mode: mode,
      encoding: _getEncodingType(mode),
      fecEnabled: fecEnabled,
      audioConfig: audioConfig,
      sampleRate: sampleRate,
    );

    if (mode == SoftwareModemMode.xara) {
      final String myCall = (_broker.getValue<String>(0, 'CallSign', '') ?? '')
          .trim()
          .toUpperCase();
      final int stationId = _broker.getValue<int>(0, 'StationId', 0) ?? 0;
      instance.xara = XaraModem(
        config: XaraModemConfig(
          callsign: myCall,
          // Also answer connects addressed to our station SSID (e.g. a BBS
          // contact saved as CALL-SSID), not just the bare callsign.
          aliases: [
            if (stationId > 0 && myCall.isNotEmpty) '$myCall-$stationId',
          ],
          wide: _effectiveXaraWide(state),
          registered:
              _broker.getValue<bool>(0, 'XaraRegistered', false) ?? false,
          txLatencyMs:
              _broker.getValue<int>(
                0,
                'XaraTxLatencyMs',
                XaraModemConfig.defaultTxLatencyMs,
              ) ??
              XaraModemConfig.defaultTxLatencyMs,
          txKeyUpMs:
              _broker.getValue<int>(
                0,
                'XaraTxKeyUpMs',
                XaraModemConfig.defaultTxKeyUpMs,
              ) ??
              XaraModemConfig.defaultTxKeyUpMs,
          sampleRate: sampleRate,
          analysis: _signalAnalysisEnabled,
        ),
        onTransmit: (Uint8List pcm) {
          // External audio sources are receive-only.
          if (_disposed || !identical(_radioModems[state.deviceId], state)) {
            return;
          }
          _broker.dispatch(
            deviceId: state.deviceId,
            name: 'TransmitVoicePCM',
            data: {'Data': pcm, 'PlayLocally': false, 'IsDataFrame': true},
            store: false,
          );
        },
        onEvent: (Map<String, Object?> e) => _onXaraEvent(state, instance, e),
      );
      instance.xara!.setListen(
        _broker.getValue<bool>(state.deviceId, 'BbsEnabled', true) ?? true,
      );
      if (_radioReceiving.contains(state.deviceId)) {
        instance.xara!.setRadioReceiving(true);
      }
      _debug('Built XARA modem instance for device ${state.deviceId}');
      return instance;
    }

    if (mode == SoftwareModemMode.vardefm) {
      final String myCall = (_broker.getValue<String>(0, 'CallSign', '') ?? '')
          .trim()
          .toUpperCase();
      final int stationId = _broker.getValue<int>(0, 'StationId', 0) ?? 0;
      instance.vardefm = VardeFmModem(
        config: VardeFmModemConfig(
          callsign: myCall,
          aliases: [
            if (stationId > 0 && myCall.isNotEmpty) '$myCall-$stationId',
          ],
          wide: _effectiveVardeFmWide,
          txLatencyMs:
              _broker.getValue<int>(0, 'VardeFmTxLatencyMs', 200) ?? 200,
          txKeyUpMs: _broker.getValue<int>(0, 'VardeFmTxKeyUpMs', 100) ?? 100,
          sampleRate: sampleRate,
        ),
        onTransmit: (Uint8List pcm) {
          if (_disposed ||
              !identical(_radioModems[state.deviceId], state) ||
              !identical(state.generalModem, instance)) {
            return;
          }
          _broker.dispatch(
            deviceId: state.deviceId,
            name: 'TransmitVoicePCM',
            data: {'Data': pcm, 'PlayLocally': false, 'IsDataFrame': true},
            store: false,
          );
        },
        onEvent: (Map<String, Object?> event) =>
            _onVardeFmEvent(state, instance, event),
      );
      if (_radioReceiving.contains(state.deviceId)) {
        instance.vardefm!.setRadioReceiving(true);
      }
      if (_signalAnalysisEnabled) instance.vardefm!.setAnalysis(true);
      _broker.dispatch(
        deviceId: state.deviceId,
        name: 'VardeFmLinkState',
        data: <String, Object?>{'status': 'idle'},
        store: true,
      );
      _debug('Built VardeFM modem instance for device ${state.deviceId}');
      return instance;
    }

    if (mode == SoftwareModemMode.data2gfm) {
      final String myCall = (_broker.getValue<String>(0, 'CallSign', '') ?? '')
          .trim()
          .toUpperCase();
      final int stationId = _broker.getValue<int>(0, 'StationId', 0) ?? 0;
      instance.data2gfm = Data2gFmModem(
        config: Data2gFmModemConfig(
          callsign: myCall,
          aliases: [
            if (stationId > 0 && myCall.isNotEmpty) '$myCall-$stationId',
          ],
          wide: _effectiveData2gFmWide,
          txLatencyMs: _data2gFmLatencyMs,
          txKeyUpMs: _data2gFmKeyUpMs,
          sampleRate: sampleRate,
        ),
        onTransmit: (Uint8List pcm) {
          if (_disposed ||
              !identical(_radioModems[state.deviceId], state) ||
              !identical(state.generalModem, instance)) {
            return;
          }
          _broker.dispatch(
            deviceId: state.deviceId,
            name: 'TransmitVoicePCM',
            data: {'Data': pcm, 'PlayLocally': false, 'IsDataFrame': true},
            store: false,
          );
        },
        onEvent: (Map<String, Object?> event) =>
            _onData2gFmEvent(state, instance, event),
      );
      // Answer incoming connects only while a BBS serves this radio. Unlike
      // XARA, the default is off, so the station stays silent when nothing
      // would serve the caller (Data2G starts LISTEN OFF).
      if (_broker.getValue<bool>(state.deviceId, 'BbsEnabled', false) ??
          false) {
        instance.data2gfm!.setListen(true);
      }
      if (_radioReceiving.contains(state.deviceId)) {
        instance.data2gfm!.setRadioReceiving(true);
      }
      if (_signalAnalysisEnabled) instance.data2gfm!.setAnalysis(true);
      _broker.dispatch(
        deviceId: state.deviceId,
        name: 'Data2gFmLinkState',
        data: <String, Object?>{'status': 'idle'},
        store: true,
      );
      _debug('Built Data2G FM modem instance for device ${state.deviceId}');
      return instance;
    }

    if (mode == SoftwareModemMode.none) return instance;
    instance.receiveContext = () {
      _refreshFollowedChannel(state);
      final fragment = TncDataFragment(
        finalFragment: true,
        fragmentId: 0,
        data: Uint8List(0),
        channelId: state.currentChannelId,
        regionId: state.currentRegionId,
        channelName: state.currentChannelName,
        incoming: true,
        encoding: instance.encoding,
        time: DateTime.now(),
        radioMac: state.macAddress,
        radioDeviceId: state.deviceId,
        passiveMonitor: state.passiveMonitor,
      );
      if (state.lockIsLocked &&
          (fragment.channelId == state.lockChannelId ||
              state.lockUsage == radio.kAprsSatLockUsage)) {
        fragment.usage = state.lockUsage;
        if (state.lockUsage == radio.kAprsSatLockUsage) {
          fragment.channelName = 'APRS';
        }
      }
      return fragment;
    };
    instance.receiver = ModemRxWorker(
      mode: mode == SoftwareModemMode.psk2400
          ? ModemRxMode.psk2400
          : ModemRxMode.afsk1200,
      sampleRate: sampleRate,
      onEvent: _onModemRxEvent,
      onError: (error, stack) => _broker.logError(
        '[SoftwareModem] Device ${state.deviceId} receive error: $error\n$stack',
      ),
    );

    _debug('Built ${mode.name} modem instance for device ${state.deviceId}');
    return instance;
  }

  // ---------------------------------------------------------------------------
  // Frame reception
  // ---------------------------------------------------------------------------

  void _onModemRxEvent(ModemRxEvent event) {
    if (_disposed) return;
    final frame = event.frame;
    if (frame == null || frame.isEmpty) return;
    final fragment = event.context as TncDataFragment;
    fragment.data = frame;
    fragment.frameType = event.fx25
        ? FragmentFrameType.fx25
        : FragmentFrameType.ax25;
    fragment.corrections = event.corrections;
    _debug(
      'RX ${event.fx25 ? "FX.25" : "AX.25"}: '
      '${frame.length}-byte frame, ${event.corrections} corrections: ${_hex(frame)}',
    );
    _dispatchDecodedFrame(
      fragment.radioDeviceId!,
      fragment,
      applyCurrentLock: false,
    );
  }

  // ---------------------------------------------------------------------------
  // XARA (VARA FM compatible) modem
  // ---------------------------------------------------------------------------

  /// Routes an event from a XARA modem isolate. Unconnected KISS frames join
  /// the normal AX.25 receive path; link events are published per radio as
  /// 'XaraLinkState' (stored), 'XaraDataReceived' and 'XaraEvent'.
  void _onXaraEvent(
    _RadioModemState state,
    _ModemInstance instance,
    Map<String, Object?> e,
  ) {
    if (_disposed) return;
    final int dev = state.deviceId;
    switch (e['evt']) {
      case 'kiss':
        final Object? data = e['data'];
        if (data is! Uint8List || data.isEmpty) return;
        _debug('RX XARA: ${data.length}-byte frame: ${_hex(data)}');
        _refreshFollowedChannel(state);
        final fragment = TncDataFragment(
          finalFragment: true,
          fragmentId: 0,
          data: Uint8List.fromList(data),
          channelId: state.currentChannelId,
          regionId: state.currentRegionId,
          channelName: state.currentChannelName,
          incoming: true,
          encoding: instance.encoding,
          frameType: FragmentFrameType.ax25,
          time: DateTime.now(),
          radioMac: state.macAddress,
          radioDeviceId: dev,
        );
        fragment.corrections = 0;
        _dispatchDecodedFrame(dev, fragment);
      case 'data':
        _broker.dispatch(
          deviceId: dev,
          name: 'XaraDataReceived',
          data: e['data'],
          store: false,
        );
      case 'frame':
        // XARA session traffic goes to the packet capture only; it is not AX.25
        // so it must not reach UniqueDataFrame consumers.
        final Object? raw = e['data'];
        final bool tx = e['tx'] == true;
        final bool ok = e['ok'] != false;
        final int record = (e['record'] as int?) ?? -1;
        _refreshFollowedChannel(state);
        final capture = TncDataFragment(
          finalFragment: true,
          fragmentId: 0,
          data: XaraCapture.encode(
            record: record,
            code: (e['code'] as int?) ?? -1,
            ok: ok,
            data: raw is Uint8List ? raw : Uint8List(0),
            meta: e['meta'] is Map
                ? (e['meta']! as Map).cast<String, Object?>()
                : const <String, Object?>{},
          ),
          channelId: state.currentChannelId,
          regionId: state.currentRegionId,
          channelName: state.currentChannelName,
          incoming: !tx,
          encoding: instance.encoding,
          frameType: FragmentFrameType.xara,
          time: DateTime.now(),
          radioMac: state.macAddress,
          radioDeviceId: dev,
        );
        if (!tx && !ok) _debug('RX XARA: record $record failed CRC');
        _broker.dispatch(
          deviceId: dev,
          name: 'CaptureFrame',
          data: capture,
          store: false,
        );
      case 'log':
        _debug('XARA: ${e['text']}');
      case 'state':
        _broker.dispatch(
          deviceId: dev,
          name: 'XaraLinkState',
          data: e,
          store: true,
        );
      case 'analysis':
        _publishStreamAnalysis(e);
      default:
        _broker.dispatch(
          deviceId: dev,
          name: 'XaraEvent',
          data: e,
          store: false,
        );
    }
  }

  void _publishStreamAnalysis(Map<String, Object?> event) {
    if (!_signalAnalysisEnabled) return;
    _broker.dispatch(
      deviceId: 1,
      name: 'SignalAnalysis',
      data: <String, Object?>{
        ...event,
        'time': DateTime.now().toIso8601String(),
      }..remove('evt'),
      store: true,
    );
  }

  /// The XARA modem serving [deviceId]'s general pipeline, created on demand,
  /// or null when XARA is not the effective software modem for that radio.
  XaraModem? _xaraFor(int deviceId) {
    if (!_softwareActiveForDevice(deviceId)) return null;
    _RadioModemState? state = _radioModems[deviceId];
    if (state == null) {
      state = _createRadioModemState(deviceId);
      if (state == null) return null;
      _radioModems[deviceId] = state;
    }
    return state.generalModem?.xara;
  }

  /// Switches XARA between narrow and wide FM. Live XARA modems are rebuilt, which
  /// drops any link in progress.
  void _onSetXaraWideRequested(int deviceId, String name, Object? data) {
    if (_disposed || data is! bool) return;
    _broker.dispatch(deviceId: 0, name: 'XaraWide', data: data, store: true);
    for (final _RadioModemState state in _radioModems.values) {
      if (state.generalModem?.xara == null) continue;
      _rebuildGeneralModem(state);
    }
    _debug('XARA bandwidth set to ${data ? "wide" : "narrow"}');
  }

  /// Changes XARA's transmit latency or key-up pre-roll (`SetXaraTxLatencyMs` /
  /// `SetXaraTxKeyUpMs`, in ms). Both are read when a modem is built, so live
  /// XARA modems are rebuilt, which drops any link in progress.
  void _onSetXaraTimingRequested(int deviceId, String name, Object? data) {
    if (_disposed || data is! num) return;
    final int ms = data.toInt().clamp(0, 5000);
    final String setting = name.substring('Set'.length);
    _broker.dispatch(deviceId: 0, name: setting, data: ms, store: true);
    for (final _RadioModemState state in _radioModems.values) {
      if (state.generalModem?.xara == null) continue;
      state.generalModem!.dispose();
      state.generalModem = _buildInstance(
        state,
        SoftwareModemMode.xara,
        _fecEnabled,
      );
    }
    _debug('$setting set to $ms ms');
  }

  /// Handles 'XaraConnect' (`{'Remote': String, 'Vias': List<String>}`),
  /// 'XaraSend' (Uint8List or String), 'XaraDisconnect' and 'XaraAbort'.
  void _onXaraCommand(int deviceId, String name, Object? data) {
    if (_disposed || deviceId <= 0) return;
    final XaraModem? x = _xaraFor(deviceId);
    if (x == null) {
      _debug(
        '$name ignored: XARA is not the software modem on device $deviceId',
      );
      return;
    }
    switch (name) {
      case 'XaraConnect':
        final Object? remote = data is Map
            ? (data['Remote'] ?? data['remote'])
            : data;
        if (remote is! String || remote.trim().isEmpty) return;
        final Object? vias = data is Map
            ? (data['Vias'] ?? data['vias'])
            : null;
        x.connect(
          remote.trim().toUpperCase(),
          vias is List
              ? vias.map((v) => v.toString().trim().toUpperCase()).toList()
              : const <String>[],
        );
      case 'XaraSend':
        if (data is Uint8List) {
          x.send(data);
        } else if (data is String) {
          x.send(Uint8List.fromList(data.codeUnits));
        }
      case 'XaraDisconnect':
        x.disconnect();
      case 'XaraAbort':
        x.abort();
    }
  }

  void _onVardeFmEvent(
    _RadioModemState state,
    _ModemInstance instance,
    Map<String, Object?> event,
  ) {
    if (_disposed ||
        !identical(_radioModems[state.deviceId], state) ||
        !identical(state.generalModem, instance)) {
      return;
    }

    final int deviceId = state.deviceId;
    if (event['evt'] == 'analysis') {
      _publishStreamAnalysis(event);
      return;
    }
    final String? status = switch (event['evt']) {
      'pending' => 'connecting',
      'connected' => 'connected',
      'disconnected' || 'cancelPending' => 'idle',
      'error' => 'error',
      _ => null,
    };
    if (status != null) {
      _broker.dispatch(
        deviceId: deviceId,
        name: 'VardeFmLinkState',
        data: <String, Object?>{...event, 'status': status},
        store: true,
      );
    }
    if (event['evt'] == 'data' && event['data'] is Uint8List) {
      _broker.dispatch(
        deviceId: deviceId,
        name: 'VardeFmDataReceived',
        data: event['data'],
        store: false,
      );
    } else if (event['evt'] == 'buffer') {
      _broker.dispatch(
        deviceId: deviceId,
        name: 'VardeFmBuffer',
        data: event,
        store: false,
      );
    } else if (event['evt'] == 'error') {
      _broker.logError(
        '[VardeFM $deviceId] ${event['error'] ?? 'Unknown modem error'}',
      );
    }
    _broker.dispatch(
      deviceId: deviceId,
      name: 'VardeFmEvent',
      data: event,
      store: false,
    );
  }

  VardeFmModem? _vardeFmFor(int deviceId) {
    if (!_softwareActiveForDevice(deviceId)) return null;
    _RadioModemState? state = _radioModems[deviceId];
    if (state == null) {
      state = _createRadioModemState(deviceId);
      if (state == null) return null;
      _radioModems[deviceId] = state;
    }
    return state.generalModem?.vardefm;
  }

  void _onSetVardeFmWideRequested(int deviceId, String name, Object? data) {
    if (_disposed || data is! bool) return;
    _broker.dispatch(deviceId: 0, name: 'VardeFmWide', data: data, store: true);
    for (final _RadioModemState state in _radioModems.values) {
      if (state.generalModem?.vardefm == null) continue;
      _rebuildGeneralModem(state);
    }
    _debug('VardeFM bandwidth set to ${data ? "wide" : "narrow"}');
  }

  void _onVardeFmCommand(int deviceId, String name, Object? data) {
    if (_disposed || deviceId <= 0) return;
    final VardeFmModem? modem = _vardeFmFor(deviceId);
    if (modem == null) {
      _debug(
        '$name ignored: VardeFM is not the software modem on device $deviceId',
      );
      return;
    }

    switch (name) {
      case 'VardeFmConnect':
        if (_broker.getValue<bool>(deviceId, 'AudioState', false) != true) {
          final Map<String, Object?> error = <String, Object?>{
            'evt': 'error',
            'error': 'Radio audio is disabled',
          };
          _broker.logError('[VardeFM $deviceId] Cannot connect: radio audio is disabled');
          _broker.dispatch(
            deviceId: deviceId,
            name: 'VardeFmEvent',
            data: error,
            store: false,
          );
          return;
        }
        final Object? remote = data is Map
            ? (data['Remote'] ?? data['remote'])
            : data;
        if (remote is! String || remote.trim().isEmpty) {
          _debug('VardeFmConnect ignored: missing remote callsign');
          return;
        }
        modem.connect(remote.trim().toUpperCase());
      case 'VardeFmSend':
        if (data is Uint8List) {
          modem.send(data);
        } else if (data is List<int>) {
          modem.send(Uint8List.fromList(data));
        } else if (data is String) {
          modem.send(Uint8List.fromList(utf8.encode(data)));
        } else {
          _debug('VardeFmSend ignored: expected bytes or text');
        }
      case 'VardeFmDisconnect':
        modem.disconnect();
      case 'VardeFmAbort':
        modem.abort();
    }
  }

  void _onData2gFmEvent(
    _RadioModemState state,
    _ModemInstance instance,
    Map<String, Object?> event,
  ) {
    if (_disposed ||
        !identical(_radioModems[state.deviceId], state) ||
        !identical(state.generalModem, instance)) {
      return;
    }

    final int deviceId = state.deviceId;
    if (event['evt'] == 'analysis') {
      _publishStreamAnalysis(event);
      return;
    }
    final String? status = switch (event['evt']) {
      'pending' => 'connecting',
      'connected' => 'connected',
      'disconnected' || 'cancelPending' || 'unableToConnect' => 'idle',
      'error' => 'error',
      _ => null,
    };
    if (status != null) {
      _broker.dispatch(
        deviceId: deviceId,
        name: 'Data2gFmLinkState',
        data: <String, Object?>{...event, 'status': status},
        store: true,
      );
    }
    if (event['evt'] == 'data' && event['data'] is Uint8List) {
      _broker.dispatch(
        deviceId: deviceId,
        name: 'Data2gFmDataReceived',
        data: event['data'],
        store: false,
      );
    } else if (event['evt'] == 'buffer') {
      _broker.dispatch(
        deviceId: deviceId,
        name: 'Data2gFmBuffer',
        data: event,
        store: false,
      );
    } else if (event['evt'] == 'error') {
      _broker.logError(
        '[Data2G FM $deviceId] ${event['error'] ?? 'Unknown modem error'}',
      );
    }
    _broker.dispatch(
      deviceId: deviceId,
      name: 'Data2gFmEvent',
      data: event,
      store: false,
    );
  }

  Data2gFmModem? _data2gFmFor(int deviceId) {
    if (!_softwareActiveForDevice(deviceId)) return null;
    _RadioModemState? state = _radioModems[deviceId];
    if (state == null) {
      state = _createRadioModemState(deviceId);
      if (state == null) return null;
      _radioModems[deviceId] = state;
    }
    return state.generalModem?.data2gfm;
  }

  /// Switches Data2G FM between its NARROW (f55) and WIDE (f108) bandwidth
  /// caps. Live modems are rebuilt, which drops any link in progress.
  void _onSetData2gFmWideRequested(int deviceId, String name, Object? data) {
    if (_disposed || data is! bool) return;
    _broker.dispatch(deviceId: 0, name: 'Data2gFmWide', data: data, store: true);
    for (final _RadioModemState state in _radioModems.values) {
      if (state.generalModem?.data2gfm == null) continue;
      _rebuildGeneralModem(state);
    }
    _debug('Data2G FM bandwidth set to ${data ? "wide" : "narrow"}');
  }

  /// Changes Data2G FM's key-up pre-roll or transmit latency
  /// (`SetData2gFmTxKeyUpMs` / `SetData2gFmTxLatencyMs`, in ms). Unlike XARA,
  /// live modems take the new timing without dropping a link.
  void _onSetData2gFmTimingRequested(int deviceId, String name, Object? data) {
    if (_disposed || data is! num) return;
    final int ms = data.toInt().clamp(0, 5000);
    final String setting = name.substring('Set'.length);
    _broker.dispatch(deviceId: 0, name: setting, data: ms, store: true);
    for (final _RadioModemState state in _radioModems.values) {
      state.generalModem?.data2gfm?.setTiming(
        txKeyUpMs: _data2gFmKeyUpMs,
        txLatencyMs: _data2gFmLatencyMs,
      );
    }
    _debug('$setting set to $ms ms');
  }

  void _onData2gFmCommand(int deviceId, String name, Object? data) {
    if (_disposed || deviceId <= 0) return;
    final Data2gFmModem? modem = _data2gFmFor(deviceId);
    if (modem == null) {
      _debug(
        '$name ignored: Data2G FM is not the software modem on device $deviceId',
      );
      return;
    }

    switch (name) {
      case 'Data2gFmConnect' || 'Data2gFmPing':
        if (_broker.getValue<bool>(deviceId, 'AudioState', false) != true) {
          final Map<String, Object?> error = <String, Object?>{
            'evt': 'error',
            'error': 'Radio audio is disabled',
          };
          _broker.logError(
            '[Data2G FM $deviceId] Cannot transmit: radio audio is disabled',
          );
          _broker.dispatch(
            deviceId: deviceId,
            name: 'Data2gFmEvent',
            data: error,
            store: false,
          );
          return;
        }
        final Object? remote = data is Map
            ? (data['Remote'] ?? data['remote'])
            : data;
        if (remote is! String || remote.trim().isEmpty) {
          _debug('$name ignored: missing remote callsign');
          return;
        }
        if (name == 'Data2gFmPing') {
          modem.ping(remote.trim().toUpperCase());
        } else {
          modem.connect(remote.trim().toUpperCase());
        }
      case 'Data2gFmSend':
        if (data is Uint8List) {
          modem.send(data);
        } else if (data is List<int>) {
          modem.send(Uint8List.fromList(data));
        } else if (data is String) {
          modem.send(Uint8List.fromList(utf8.encode(data)));
        } else {
          _debug('Data2gFmSend ignored: expected bytes or text');
        }
      case 'Data2gFmDisconnect':
        modem.disconnect();
      case 'Data2gFmAbort':
        modem.abort();
    }
  }

  // ---------------------------------------------------------------------------
  // HtStatus tracking
  // ---------------------------------------------------------------------------

  void _onHtStatusChanged(int deviceId, String name, Object? data) {
    if (_disposed || deviceId <= 0) return;

    final state = _radioModems[deviceId];
    if (state == null) return;

    if (data is Map) {
      state.currentChannelId =
          _readInt(
            data['currChId'] ?? data['curr_ch_id'] ?? data['CurrChId'],
          ) ??
          state.currentChannelId;
      state.currentRegionId =
          _readInt(
            data['currRegion'] ?? data['curr_region'] ?? data['CurrRegion'],
          ) ??
          state.currentRegionId;

      // Track whether the channel is currently clear. RSSI is ignored: it does
      // not honour the radio's squelch. Receive activity comes from Bluetooth
      // audio runs instead (see _onRadioAudioStart / _onRadioAudioEnd).
      final bool isInTx =
          (data['isInTx'] ?? data['is_in_tx'] ?? data['IsInTx']) as bool? ??
          false;
      final bool isClear = _channelClearFor(state, isInTx);
      final bool wasClear = state.channelIsClear;
      state.channelIsClear = isClear;

      // If the channel just became clear while we're waiting, resume the
      // p-persistent channel-access state machine.
      if (isClear &&
          !wasClear &&
          state.waitingForChannel &&
          state.hasPendingTx) {
        _beginChannelAccess(state);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Receive-activity tracking (Bluetooth audio runs)
  // ---------------------------------------------------------------------------

  /// True when [state]'s radio is neither receiving audio nor transmitting.
  bool _channelClearFor(_RadioModemState state, bool isInTx) =>
      !_radioReceiving.contains(state.deviceId) && !isInTx;

  void _onRadioAudioStart(int deviceId, String name, Object? data) {
    if (_disposed || deviceId <= 0 || data is! Map) return;
    if ((data['transmit'] ?? data['Transmit']) as bool? ?? false) return;
    _setRadioReceiving(deviceId, true);
  }

  void _onRadioAudioEnd(int deviceId, String name, Object? data) {
    if (_disposed || deviceId <= 0 || data is! Map) return;
    if ((data['transmit'] ?? data['Transmit']) as bool? ?? false) return;
    _setRadioReceiving(deviceId, false);
  }

  /// Audio turned off (or the radio disconnected) ends any receive run.
  void _onRadioAudioState(int deviceId, String name, Object? data) {
    if (_disposed || deviceId <= 0 || data == true) return;
    _setRadioReceiving(deviceId, false);
  }

  void _setRadioReceiving(int deviceId, bool on) {
    final bool changed = on
        ? _radioReceiving.add(deviceId)
        : _radioReceiving.remove(deviceId);
    if (!changed) return;
    final _RadioModemState? state = _radioModems[deviceId];
    if (state == null) return;
    for (final _ModemInstance? m in <_ModemInstance?>[
      state.generalModem,
      state.aprsModem,
    ]) {
      m?.xara?.setRadioReceiving(on);
      m?.vardefm?.setRadioReceiving(on);
      m?.data2gfm?.setRadioReceiving(on);
    }
    if (on) {
      state.channelIsClear = false;
      return;
    }
    _refreshChannelClear(state);
    if (state.channelIsClear && state.hasPendingTx) _beginChannelAccess(state);
  }

  // ---------------------------------------------------------------------------
  // Lock-state tracking
  // ---------------------------------------------------------------------------

  /// Mirrors a radio's channel-lock state so decoded frames can be tagged with
  /// the locked `usage`. This is what lets usage-filtered handlers (Torrent /
  /// BBS / Terminal) receive locked-mode traffic that is decoded by the
  /// software modem, matching the hardware modem's [Radio._accumulateFragment].
  void _onLockStateChanged(int deviceId, String name, Object? data) {
    if (_disposed || deviceId <= 0) return;

    // Parse the new lock state (including any modem override).
    bool isLocked = false;
    String? usage;
    int channelId = -1;
    SoftwareModemMode? modemOverride;
    bool? xaraWide;
    if (data is Map) {
      isLocked = (data['isLocked'] ?? data['IsLocked']) as bool? ?? false;
      usage = (data['usage'] ?? data['Usage']) as String?;
      channelId = _readInt(data['channelId'] ?? data['ChannelId']) ?? -1;
      if (isLocked && usage != null && usage.isNotEmpty) {
        modemOverride = _parseLockModem(
          (data['modem'] ?? data['Modem']) as String?,
        );
        xaraWide = (data['xaraWide'] ?? data['XaraWide']) as bool?;
      } else {
        isLocked = false;
        usage = null;
        channelId = -1;
      }
    }

    _RadioModemState? state = _radioModems[deviceId];
    if (state == null) {
      // No pipeline exists yet. Only create one when the lock forces a software
      // modem that the global setting would otherwise leave off; otherwise
      // there is nothing to track until audio/transmit lazily creates it.
      final bool needsSoftware =
          modemOverride != null && modemOverride != SoftwareModemMode.none;
      if (!needsSoftware) return;
      state = _createRadioModemState(deviceId);
      if (state == null) return;
      _radioModems[deviceId] = state;
    }

    state.lockIsLocked = isLocked;
    state.lockUsage = usage;
    state.lockChannelId = channelId;
    state.lockModemOverride = modemOverride;
    state.lockXaraWide = xaraWide;

    // The override may switch this radio's general modem on, off, or to a
    // different mode independent of the global setting.
    _rebuildGeneralModem(state);
  }

  // ---------------------------------------------------------------------------
  // Packet transmission
  // ---------------------------------------------------------------------------

  void _onCancelDataTransmit(int deviceId, String name, Object? data) {
    if (_disposed) return;
    _radioModems.remove(deviceId)?.dispose();
  }

  void _onBbsEnabled(int deviceId, String name, Object? data) {
    if (_disposed || data is! bool) return;
    final _ModemInstance? modem = _radioModems[deviceId]?.generalModem;
    modem?.xara?.setListen(data);
    modem?.data2gfm?.setListen(data);
  }

  void _onTransmitPacketRequested(int deviceId, String name, Object? data) {
    if (_disposed || deviceId <= 0) return;
    if (!_softwareActiveForDevice(deviceId)) return;
    if (data is! TncDataFragment) return;

    data.transmitAccepted = transmitPacket(deviceId, data);
  }

  /// Transmits a TNC packet through the software modem.
  bool transmitPacket(int deviceId, TncDataFragment fragment) {
    if (fragment.data.isEmpty) {
      _debug('TransmitPacket: Invalid fragment');
      return false;
    }

    if (!_softwareActiveForDevice(deviceId)) return false;

    // Get or create modem state for this radio
    _RadioModemState? state = _radioModems[deviceId];
    if (state == null) {
      state = _createRadioModemState(deviceId);
      if (state == null) {
        _debug(
          'TransmitPacket: Could not create modem state for device $deviceId',
        );
        return false;
      }
      _radioModems[deviceId] = state;
    }

    // Route to the APRS instance for APRS-channel frames, else the general one.
    final bool isAprs =
        fragment.channelName == 'APRS' ||
        (state.aprsChannelId >= 0 && fragment.channelId == state.aprsChannelId);
    _ModemInstance? target = isAprs ? state.aprsModem : state.generalModem;
    if (fragment.encoding != FragmentEncodingType.unknown &&
        target?.encoding != fragment.encoding) {
      target = state.generalModem?.encoding == fragment.encoding
          ? state.generalModem
          : state.aprsModem?.encoding == fragment.encoding
          ? state.aprsModem
          : null;
    }
    if (target == null) {
      _debug(
        'TransmitPacket: no ${isAprs ? "APRS" : "general"} modem instance for '
        'device $deviceId matching ${fragment.encoding.name} - dropping frame',
      );
      return false;
    }

    if (target.xara != null) {
      // XARA schedules its own unconnected (record 16) transmissions, waits for
      // a clear channel itself and holds every burst while the radio receives.
      target.xara!.kiss(Uint8List.fromList(fragment.data));
      return true;
    }

    if (target.mode != SoftwareModemMode.afsk1200 &&
        target.mode != SoftwareModemMode.psk2400) {
      _debug('TransmitPacket: Transmitter not initialized');
      return false;
    }

    // Queue the frame. The audio is generated at flush time so several queued
    // frames can be bundled into a single transmission (one preamble).
    state.transmitQueue.add(
      _PendingTransmission(
        Uint8List.fromList(fragment.data),
        fragment.frameType,
        fragment.transmitDeadline ??
            DateTime.now().add(const Duration(seconds: 30)),
        target,
        fragment.transmitTag,
      ),
    );
    _debug(
      'Queued ${fragment.frameType == FragmentFrameType.fx25 ? "FX.25" : "AX.25"} '
      'packet (${fragment.data.length} bytes) on device $deviceId '
      '(queue: ${state.transmitQueue.length})',
    );

    _beginChannelAccess(state);
    return true;
  }

  void _onChannelClear(int deviceId, String name, Object? data) {
    if (_disposed || deviceId <= 0) return;

    final state = _radioModems[deviceId];
    if (state == null) return;
    if (!state.waitingForChannel || !state.hasPendingTx) return;
    if (_radioReceiving.contains(deviceId)) return;

    state.channelIsClear = true;
    _beginChannelAccess(state);
  }

  // ---------------------------------------------------------------------------
  // Channel access - p-persistent CSMA (matches Direwolf's wait_for_clear_channel)
  //
  // After the channel is sensed clear (the radio is not streaming received
  // audio, i.e. its squelch is closed, and we are not transmitting),
  // wait one "slot time" then transmit with probability persist/256; otherwise
  // wait another slot and try again. Re-checking the channel on every slot and
  // only transmitting probabilistically spreads out stations that were all
  // waiting for a busy channel to clear, which greatly reduces collisions.
  // ---------------------------------------------------------------------------

  static const int _csmaSlotTimeMs =
      100; // Direwolf slottime default (10 * 10ms)
  static const int _csmaPersist = 63; // Direwolf persist default (~25%/slot)
  static const int _maxBundleFrames = 8; // frames bundled into a single keyup

  /// Kick off (or resume) the channel-access state machine for [state].
  void _beginChannelAccess(_RadioModemState state) {
    if (_disposed) return;

    _dropExpired(state);
    if (!state.hasPendingTx) {
      state.waitingForChannel = false;
      return;
    }

    // Sense the actual current channel state. HtStatus is only dispatched on
    // change, so the cached flag can be stale (e.g. still false) when the
    // channel has been steadily free - which previously left the packet queued
    // until the next busy->clear transition. Reading the latest status lets us
    // proceed right away when the channel is already free.
    _refreshChannelClear(state);

    state.waitingForChannel = true;
    if (state.channelWaitTimer != null) return; // persistence already running
    if (!state.channelIsClear) return; // busy: resume on ChannelClear/HtStatus
    _schedulePersistenceSlot(state);
  }

  void _schedulePersistenceSlot(_RadioModemState state) {
    state.channelWaitTimer?.cancel();
    state.channelWaitTimer = Timer(
      const Duration(milliseconds: _csmaSlotTimeMs),
      () => _onPersistenceSlot(state),
    );
  }

  void _onPersistenceSlot(_RadioModemState state) {
    state.channelWaitTimer = null;
    if (_disposed) return;

    _dropExpired(state);
    if (!state.hasPendingTx) {
      state.waitingForChannel = false;
      return;
    }

    // Re-sense the channel each slot (Direwolf checks the channel on every
    // slot). Someone else may have started transmitting during the slot - if
    // so, go back to waiting for the channel to clear.
    _refreshChannelClear(state);
    if (!state.channelIsClear) {
      state.waitingForChannel = true;
      return;
    }

    // Transmit now with probability persist/256, otherwise try the next slot.
    if (_rng.nextInt(256) <= _csmaPersist) {
      // Fire-and-forget: the encode now runs off-isolate, so we don't block the
      // slot callback on it. The `encoding` guard prevents overlapping keyups.
      unawaited(_flushTransmitQueue(state));
    } else {
      _schedulePersistenceSlot(state);
    }
  }

  /// Sense the current channel state and update [state.channelIsClear]: busy
  /// while the radio streams received audio or reports it is transmitting.
  /// HtStatus is only dispatched on change, so the latest stored value is read.
  void _refreshChannelClear(_RadioModemState state) {
    final Object? ht = _broker.getValue<Object>(
      state.deviceId,
      'HtStatus',
      null,
    );
    final bool isInTx =
        ht is Map &&
        ((ht['isInTx'] ?? ht['is_in_tx'] ?? ht['IsInTx']) as bool? ?? false);
    state.channelIsClear = _channelClearFor(state, isInTx);
  }

  void _dropExpired(_RadioModemState state) {
    final now = DateTime.now();
    final DateTime? heldDeadline = state.heldPcmDeadline;
    if (state.heldPcm != null &&
        heldDeadline != null &&
        now.isAfter(heldDeadline)) {
      state.heldPcm = null;
      state.heldPcmDeadline = null;
      _debug('Dropped expired held transmission on device ${state.deviceId}');
    }
    while (state.transmitQueue.isNotEmpty &&
        now.isAfter(state.transmitQueue.first.deadline)) {
      state.transmitQueue.removeAt(0);
      _debug('Dropped expired packet on device ${state.deviceId}');
    }
  }

  Future<void> _flushTransmitQueue(_RadioModemState state) async {
    if (_disposed) return;

    state.channelWaitTimer?.cancel();
    state.channelWaitTimer = null;

    _dropExpired(state);
    if (!state.hasPendingTx) {
      state.waitingForChannel = false;
      return;
    }

    // If the channel went busy again, wait for it to clear.
    if (!state.channelIsClear || _radioReceiving.contains(state.deviceId)) {
      state.channelIsClear = false;
      state.waitingForChannel = true;
      return;
    }

    // A previous bundle is still being modulated off-isolate; don't start a
    // second overlapping transmission. That in-flight encode resumes any
    // remaining frames (via waitingForChannel + the next ChannelClear) once it
    // finishes and keys up.
    if (state.encoding) {
      state.waitingForChannel = true;
      return;
    }

    // A bundle that was held back because reception started during its encode
    // goes out first, unchanged.
    final Uint8List? held = state.heldPcm;
    if (held != null) {
      final deadline = state.heldPcmDeadline;
      state.heldPcm = null;
      state.heldPcmDeadline = null;
      state.channelIsClear = false;
      state.waitingForChannel = state.transmitQueue.isNotEmpty;
      _dispatchDataPcm(state, held, deadline: deadline);
      _debug(
        'Transmitted held bundle, ${held.length ~/ 2} samples on device '
        '${state.deviceId}',
      );
      return;
    }

    // Bundle up to _maxBundleFrames queued frames into a single transmission so
    // the TXDELAY preamble cost is paid only once for several packets. Only
    // frames destined for the same modem instance (same modulation) are bundled
    // together; any queued frames for the other instance stay queued and are
    // sent in a following keyup.
    final _ModemInstance target = state.transmitQueue.first.target;
    final List<_PendingTransmission> bundle = [];
    while (state.transmitQueue.isNotEmpty &&
        bundle.length < _maxBundleFrames &&
        identical(state.transmitQueue.first.target, target)) {
      bundle.add(state.transmitQueue.removeAt(0));
    }

    // Assume the channel is now busy with our own transmission; the next
    // HtStatus / ChannelClear will resume any remaining frames. Mark the encode
    // in-flight so concurrent slot timers don't start an overlapping keyup while
    // the PCM is being built off-isolate.
    state.channelIsClear = false;
    state.encoding = true;

    Uint8List? pcmData;
    try {
      pcmData = await _buildBundledPcm(target, bundle);
    } finally {
      state.encoding = false;
    }

    if (_disposed || !identical(_radioModems[state.deviceId], state)) return;

    final bool moreQueued = state.transmitQueue.isNotEmpty;
    state.waitingForChannel = moreQueued;

    if (pcmData == null || pcmData.isEmpty) {
      if (moreQueued) _beginChannelAccess(state);
      return;
    }

    // Reception may have started while the bundle was being modulated: never
    // key up over it. Hold the encoded audio and send it once the radio stops
    // receiving.
    if (_radioReceiving.contains(state.deviceId)) {
      state.heldPcm = pcmData;
      state.heldPcmDeadline = bundle
          .map((p) => p.deadline)
          .reduce((a, b) => a.isBefore(b) ? a : b);
      state.channelIsClear = false;
      state.waitingForChannel = true;
      _debug(
        'Radio started receiving during encode; holding ${bundle.length} '
        'packet(s) on device ${state.deviceId}',
      );
      return;
    }

    _dispatchDataPcm(
      state,
      pcmData,
      deadline: bundle
          .map((p) => p.deadline)
          .reduce((a, b) => a.isBefore(b) ? a : b),
    );
    _debug(
      'Transmitted ${bundle.length} bundled packet(s), '
      '${pcmData.length ~/ 2} samples on device ${state.deviceId}'
      '${moreQueued ? " (${state.transmitQueue.length} still queued)" : ""}',
    );
  }

  void _dispatchDataPcm(
    _RadioModemState state,
    Uint8List pcm, {
    DateTime? deadline,
  }) {
    _broker.dispatch(
      deviceId: state.deviceId,
      name: 'TransmitVoicePCM',
      data: {
        'Data': pcm,
        'PlayLocally': false,
        'IsDataFrame': true,
        'deadlineMs': deadline?.millisecondsSinceEpoch,
      },
      store: false,
    );
  }

  /// Builds a single PCM transmission containing all [frames] bundled together:
  /// one TXDELAY preamble, each frame back-to-back (HDLC flags delimit them),
  /// then one TXTAIL postamble, modulated by [instance] using its own FX.25 FEC
  /// setting. Returns little-endian 16-bit mono PCM bytes.
  ///
  /// The actual modulation runs on the [_txEncoder] background isolate so the UI
  /// isolate stays responsive and the real-time transmit stream is not stalled.
  Future<Uint8List?> _buildBundledPcm(
    _ModemInstance instance,
    List<_PendingTransmission> frames,
  ) async {
    if (frames.isEmpty) return null;

    // AFSK / PSK packet path: FX.25 (when the frame is eligible) or plain AX.25,
    // reconstructed and modulated in the encoder isolate from the instance's
    // configuration.
    final PacketModulation? modulation = _packetModulationFor(instance.mode);
    if (modulation == null) return null;

    final ModemTxResult result = await _txEncoder.encodePacket(
      modulation: modulation,
      fecEnabled: instance.fecEnabled,
      txdelay: instance.audioConfig.channels[0].txdelay,
      txtail: instance.audioConfig.channels[0].txtail,
      sampleRate: instance.audioConfig.devices[0].samplesPerSec,
      frames: frames.map((tx) => tx.frameData).toList(growable: false),
    );
    for (final String line in result.logs) {
      _debug(line);
    }
    return result.pcm;
  }

  /// Maps a packet software-modem mode to the encoder isolate's modulation kind.
  /// Returns null for non-packet modes (XARA, VardeFM, Data2G FM, and none).
  PacketModulation? _packetModulationFor(SoftwareModemMode mode) {
    switch (mode) {
      case SoftwareModemMode.afsk1200:
        return PacketModulation.afsk1200;
      case SoftwareModemMode.psk2400:
        return PacketModulation.psk2400;
      case SoftwareModemMode.xara:
      case SoftwareModemMode.vardefm:
      case SoftwareModemMode.data2gfm:
      case SoftwareModemMode.none:
        return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Utilities
  // ---------------------------------------------------------------------------

  void _dispatchDecodedFrame(
    int deviceId,
    TncDataFragment fragment, {
    bool applyCurrentLock = true,
  }) {
    // Tag the frame with the radio's locked usage when it was received on the
    // locked channel, so usage-filtered handlers (Torrent / BBS / Terminal)
    // process it. Mirrors the hardware modem path in Radio._accumulateFragment.
    // APRSSat is VFO-driven (lock.channelId is -1 and never matches), so while
    // it holds the lock every received frame is tagged as APRS traffic.
    final state = _radioModems[deviceId];
    if (applyCurrentLock &&
        state != null &&
        state.lockIsLocked &&
        state.lockUsage != null &&
        (fragment.channelId == state.lockChannelId ||
            state.lockUsage == radio.kAprsSatLockUsage)) {
      fragment.usage = state.lockUsage;
      if (state.lockUsage == radio.kAprsSatLockUsage) {
        fragment.channelName = 'APRS';
      }
    }
    // Record which radio this frame arrived on so the packet capture can show
    // it. Mirrors Radio._emitDataFrame for the hardware modem path.
    fragment.radioDeviceId = deviceId;
    if (state != null && state.macAddress.isNotEmpty) {
      fragment.radioMac = state.macAddress;
    }
    _broker.dispatch(
      deviceId: deviceId,
      name: 'DataFrame',
      data: fragment,
      store: false,
    );
  }

  // ---------------------------------------------------------------------------
  // External audio sources (Audio Receive Devices)
  // ---------------------------------------------------------------------------

  /// Register (or rebuild) a receive-only decode pipeline for an external audio
  /// source such as an Audio Receive Device capturing a sound-card input.
  ///
  /// Frames it decodes are dispatched as if they arrived on [attributeDeviceId]
  /// (a paired radio's live device id, or the source's own pseudo device id when
  /// unpaired) and tagged with [channelName] and [radioMac]. Feeds must be
  /// 32 kHz, 16-bit, mono, little-endian PCM. A [mode] of
  /// [SoftwareModemMode.none] simply removes any existing source.
  ///
  /// When [followRadioChannel] is true the [channelName] is ignored and each
  /// submitted audio block instead inherits the channel id / region / name the
  /// [attributeDeviceId] radio is currently tuned to (a paired device follows
  /// its radio across channel changes without relabeling queued audio).
  void registerExternalSource({
    required int sourceId,
    required SoftwareModemMode mode,
    required bool fecEnabled,
    required int attributeDeviceId,
    String channelName = '',
    String radioMac = '',
    bool followRadioChannel = false,
    bool passiveMonitor = false,
    int sampleRate = 32000,
  }) {
    if (_disposed) return;
    // Rebuild from scratch so a changed mode/pairing/channel takes effect.
    unregisterExternalSource(sourceId);
    if (mode == SoftwareModemMode.none) return;

    // Synthetic state carries the attribution the frame callbacks stamp onto
    // each decoded fragment. It is not stored in [_radioModems]; it stays alive
    // through the closures wired into the built instance.
    final synthetic = _RadioModemState(
      deviceId: attributeDeviceId,
      macAddress: radioMac,
    );
    synthetic.currentChannelId = -1;
    synthetic.currentRegionId = -1;
    synthetic.currentChannelName = channelName;
    synthetic.followRadioChannel = followRadioChannel;
    synthetic.passiveMonitor = passiveMonitor;

    final instance = _buildInstance(
      synthetic,
      mode,
      fecEnabled,
      sampleRate: sampleRate,
    );
    _externalInstances[sourceId] = instance;
    _debug(
      'Registered external source $sourceId (${mode.name}) -> device '
      '$attributeDeviceId channel "$channelName"',
    );
  }

  /// Feed 16-bit, mono, little-endian PCM to a registered external source at
  /// the source's configured sample rate. Does nothing if [sourceId] is not
  /// registered.
  void feedExternalSamples(
    int sourceId,
    Uint8List data, [
    int offset = 0,
    int? length,
  ]) {
    if (_disposed) return;
    final instance = _externalInstances[sourceId];
    if (instance == null) return;
    instance.processSamples(data, offset, length ?? (data.length - offset));
  }

  /// Waits for PCM already submitted to the receive workers to be processed.
  Future<void> get receiveIdle => Future.wait<void>([
    for (final state in _radioModems.values) ...[
      if (state.generalModem?.receiver case final receiver?) receiver.idle,
      if (state.aprsModem?.receiver case final receiver?) receiver.idle,
    ],
    for (final instance in _externalInstances.values)
      if (instance.receiver case final receiver?) receiver.idle,
  ]);

  /// Remove a previously registered external source and free its pipeline.
  void unregisterExternalSource(int sourceId) {
    final instance = _externalInstances.remove(sourceId);
    if (instance == null) return;
    instance.dispose();
    _debug('Unregistered external source $sourceId');
  }

  void _debug(String msg) {
    _broker.dispatch(
      deviceId: 1,
      name: 'LogInfo',
      data: '[SoftwareModem]: $msg',
      store: false,
    );
  }

  /// Compact single-line uppercase hex string for logging raw frame bytes.
  static String _hex(Uint8List b) {
    final StringBuffer sb = StringBuffer();
    for (final int v in b) {
      sb.write(v.toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString().toUpperCase();
  }

  static int? _readInt(Object? v) => asIntOrNull(v);
}
