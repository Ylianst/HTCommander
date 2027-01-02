/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0

Dart port of the C# VoiceHandler. This Data Broker handler listens to audio
data from radios and maintains a history of decoded/transmitted voice text.

Scope of this port (core handler + broker contract):
  - Enable / Disable lifecycle, target-radio tracking and state dispatch.
  - Decoded text history (in-memory + JSON persistence on disk).
  - Recording-enabled flag and RecordingState dispatch.
  - Clear-history command and the related broadcast events.
  - Auto-disable when the target radio disconnects or its audio is turned off.

Speech-to-text uses offline desktop models or Android's on-device recognizer.
Web and iOS do not support radio audio streams. Text-to-speech synthesis uses
the platform TTS service.

Morse-code transmit is implemented: the Morse command generates tone PCM via
MorseCodeEngine and transmits it through the radio audio path.

SSTV image reception is implemented: while the handler is enabled, incoming
audio is fed to an SstvMonitor that auto-detects and decodes SSTV images. The
decoded picture is saved as a PNG under the application-support "SSTV" folder
and added to the decoded-text history as a Picture entry.

Received data-packet decoding (UniqueDataFrame) is implemented: AX.25 / BSS /
APRS / Ident packets that arrive on a non-APRS channel are decoded and added to
the decoded-text history.

WAV file recording of audio runs is fully implemented: when recording is
enabled, each audio run is captured to a 32 kHz 16-bit mono WAV file under the
application-support "recordings" folder and added to the decoded-text history.
*/

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' show DatabaseException;

import '../aprs/aprs_conversation.dart';
import '../aprs/aprs_events.dart';
import '../aprs/aprs_packet.dart';
import '../echolink/echolink_client.dart' show echoLinkDeviceId;
import '../allstar/allstar_client.dart' show allStarDeviceId;
import '../sdr/sdr_radio_controller.dart' show sdrRadioDeviceId;
import '../models/station_info.dart';
import '../radio/ax25_packet.dart';
import '../radio/bss_packet.dart';
import '../radio/cw_monitor.dart';
import '../radio/morse_code_engine.dart';
import '../radio/radio.dart';
import '../radio/radio_models.dart'
    show kAprsSatLockUsage, kSatelliteLockUsages;
import '../radio/tnc_data_fragment.dart';
import '../radiosonde/radiosonde_fix.dart';
import '../radiosonde/radiosonde_worker.dart';
import '../sarsat/sarsat_1g_decoder.dart';
import '../sarsat/sarsat_country_codes.dart';
import '../sarsat/sarsat_monitor.dart';
import '../satellite/satellite_models.dart' show SatelliteTrackParams;
import '../services/data_broker.dart';
import '../services/data_broker_client.dart';
import '../services/db/app_database.dart';
import '../services/notification_service.dart';
import '../services/recording_storage.dart';
import '../services/sherpa_model_manager.dart';
import '../services/tts_service.dart';
import '../services/wav_recording_writer.dart';
import '../sstv/sstv_monitor.dart';
import '../sstv/signal_report.dart';
import '../sstv/sstv_worker.dart';
import '../utils/num_parsing.dart';
import 'bbs_handler.dart' show MergedStationStats;
import 'speech_to_text_engine.dart';
import 'radio_speech.dart';

/// Encoding type for voice text entries. Mirrors the C# `VoiceTextEncodingType`.
enum VoiceTextEncodingType {
  voice,
  morse,
  voiceClip,
  ax25,
  bss,
  recording,
  picture,
  aprs,
  ident,
  echolink,
  allStarLink,
  sarsat,
  radiosonde,
}

/// Serializes a [VoiceTextEncodingType] to its C#-compatible name (PascalCase).
String _encodingToString(VoiceTextEncodingType e) {
  switch (e) {
    case VoiceTextEncodingType.voice:
      return 'Voice';
    case VoiceTextEncodingType.morse:
      return 'Morse';
    case VoiceTextEncodingType.voiceClip:
      return 'VoiceClip';
    case VoiceTextEncodingType.ax25:
      return 'AX25';
    case VoiceTextEncodingType.bss:
      return 'BSS';
    case VoiceTextEncodingType.recording:
      return 'Recording';
    case VoiceTextEncodingType.picture:
      return 'Picture';
    case VoiceTextEncodingType.aprs:
      return 'APRS';
    case VoiceTextEncodingType.ident:
      return 'Ident';
    case VoiceTextEncodingType.echolink:
      return 'EchoLink';
    case VoiceTextEncodingType.allStarLink:
      return 'AllStarLink';
    case VoiceTextEncodingType.sarsat:
      return 'Sarsat';
    case VoiceTextEncodingType.radiosonde:
      return 'Radiosonde';
  }
}

/// Parses a [VoiceTextEncodingType] from its string name (case-insensitive).
VoiceTextEncodingType _encodingFromString(Object? value) {
  final s = (value is String ? value : 'Voice').toLowerCase();
  switch (s) {
    case 'morse':
      return VoiceTextEncodingType.morse;
    case 'voiceclip':
      return VoiceTextEncodingType.voiceClip;
    case 'ax25':
      return VoiceTextEncodingType.ax25;
    case 'bss':
      return VoiceTextEncodingType.bss;
    case 'recording':
      return VoiceTextEncodingType.recording;
    case 'picture':
      return VoiceTextEncodingType.picture;
    case 'aprs':
      return VoiceTextEncodingType.aprs;
    case 'ident':
      return VoiceTextEncodingType.ident;
    case 'echolink':
      return VoiceTextEncodingType.echolink;
    case 'allstarlink':
      return VoiceTextEncodingType.allStarLink;
    case 'sarsat':
      return VoiceTextEncodingType.sarsat;
    case 'radiosonde':
      return VoiceTextEncodingType.radiosonde;
    case 'voice':
    default:
      return VoiceTextEncodingType.voice;
  }
}

/// Represents a voice text entry (received or transmitted).
class DecodedTextEntry {
  String? text;
  String? originalText;
  String? updateKey;
  bool speechPending = false;
  String? channel;
  DateTime time;

  /// True if received (decoded), false if sent (transmitted).
  bool isReceived;
  VoiceTextEncodingType encoding;

  /// Source callsign (for BSS packets).
  String? source;

  /// Destination callsign (for BSS packets, may be null for broadcast).
  String? destination;
  double latitude;
  double longitude;

  /// Filename for picture (SSTV) and recording entries.
  String? filename;

  /// Duration in seconds (for recording entries).
  int duration;

  /// Transmit speed in words-per-minute for Morse entries (null otherwise).
  int? wpm;

  /// Morse key type ('straight' / 'paddle') for Morse Key entries (null
  /// otherwise).
  String? keyType;

  /// Structured decoded fields for SARSAT beacon entries (null otherwise).
  Sarsat1gDetails? sarsat;

  /// Structured decoded fields for DFM radiosonde entries (null otherwise).
  RadiosondeDetails? radiosonde;
  SstvSignalReport? sstvSignalReport;

  /// True once this entry has been written to the database. Transient (not
  /// serialized); used to persist only newly added entries.
  bool persisted = false;

  DecodedTextEntry({
    this.text,
    this.originalText,
    this.updateKey,
    this.channel,
    DateTime? time,
    this.isReceived = true,
    this.encoding = VoiceTextEncodingType.voice,
    this.source,
    this.destination,
    this.latitude = 0,
    this.longitude = 0,
    this.filename,
    this.duration = 0,
    this.wpm,
    this.keyType,
    this.sarsat,
    this.radiosonde,
    this.sstvSignalReport,
  }) : time = time ?? DateTime.now();

  Map<String, Object?> toJson() => <String, Object?>{
    'text': text,
    if (originalText != null) 'originalText': originalText,
    if (updateKey != null) 'updateKey': updateKey,
    'channel': channel,
    'time': time.millisecondsSinceEpoch,
    'isReceived': isReceived,
    'encoding': _encodingToString(encoding),
    'source': source,
    'destination': destination,
    'latitude': latitude,
    'longitude': longitude,
    'filename': filename,
    'duration': duration,
    'wpm': wpm,
    'keyType': keyType,
    'sarsat': sarsat?.toJson(),
    'radiosonde': radiosonde?.toJson(),
    'sstvSignalReport': sstvSignalReport?.toJson(),
  };

  factory DecodedTextEntry.fromJson(Map<String, dynamic> json) {
    final rawTime = json['time'];
    DateTime time;
    if (rawTime is int) {
      time = DateTime.fromMillisecondsSinceEpoch(rawTime);
    } else if (rawTime is String) {
      time = DateTime.tryParse(rawTime) ?? DateTime.now();
    } else {
      time = DateTime.now();
    }
    return DecodedTextEntry(
      text: json['text'] as String?,
      originalText: json['originalText'] as String?,
      updateKey: json['updateKey'] as String?,
      channel: json['channel'] as String?,
      time: time,
      isReceived: json['isReceived'] as bool? ?? true,
      encoding: _encodingFromString(json['encoding']),
      source: json['source'] as String?,
      destination: json['destination'] as String?,
      latitude: asDouble(json['latitude']),
      longitude: asDouble(json['longitude']),
      filename: json['filename'] as String?,
      duration: json['duration'] as int? ?? 0,
      wpm: json['wpm'] as int?,
      keyType: json['keyType'] as String?,
      sarsat: json['sarsat'] is Map
          ? Sarsat1gDetails.fromJson(json['sarsat'] as Map)
          : null,
      radiosonde: json['radiosonde'] is Map
          ? RadiosondeDetails.fromJson(json['radiosonde'] as Map)
          : null,
      sstvSignalReport: json['sstvSignalReport'] is Map
          ? SstvSignalReport.fromJson(json['sstvSignalReport'] as Map)
          : null,
    );
  }
}

class _SpeechSegment {
  final int id;
  final int deviceId;
  final String channel;
  final DateTime started = DateTime.now();
  final Completer<void> done = Completer<void>();
  DecodedTextEntry? entry;
  bool committed = false;
  bool ended = false;

  _SpeechSegment(this.id, this.deviceId, this.channel);
}

/// Comms Handler - listens to audio data from radios and maintains a history of
/// decoded/transmitted voice text. Registered as a Data Broker handler.
class CommsHandler {
  CommsHandler({SpeechToTextEngine Function()? speechEngineFactory})
    : _speechEngineFactory = speechEngineFactory ?? createSpeechToTextEngine;

  final SpeechToTextEngine Function() _speechEngineFactory;
  static const int _maxHistorySize = 1000;

  // Persisting on every added entry is coalesced into at most one database
  // write per this window so a busy channel does not fsync per packet.
  static const Duration _saveHistoryDebounce = Duration(seconds: 3);
  Timer? _saveHistoryTimer;
  bool _historyDirty = false;

  final DataBrokerClient _broker = DataBrokerClient();
  bool _disposed = false;
  bool _initialized = false;

  // Handler state.
  bool _enabled = false;
  int _targetDeviceId = -1; // -1 means disabled.
  String _voiceLanguage = 'auto';
  String? _voiceModel;

  // Recording state.
  bool _recordingEnabled = false;
  static const int _recordingSampleRate = 32000;
  Directory? _recordingsDir;
  int _recordingSequence = 0;
  Future<void> _recordingMaintenance = Future.value();

  // Active recording context (set while an audio run is being captured).
  final WavRecordingWriter _recordingWriter = WavRecordingWriter(
    onError: (message) => DataBroker.dispatch(
      deviceId: 1,
      name: 'LogError',
      data: message,
      store: false,
    ),
  );
  final Set<Future<void>> _pendingRecordings = {};
  WavClipRecorder? _recorder;
  int _recordingDeviceId = -1;
  DateTime _recordingStartTime = DateTime.now();
  String _recordingChannel = '';
  int _recordingFrequencyHz = 0;
  String _recordingFilename = '';
  bool _recordingIsTransmit = false;

  // Outgoing (transmit) audio recording. Outgoing voice is captured directly
  // from the TransmitVoicePCM stream (PTT / spoken text / Morse / DTMF) so it
  // works uniformly for radios and EchoLink, independent of any radio transmit
  // "echo". A one-shot blob (spoken text / Morse / DTMF) has no explicit end, so
  // the run is finalized after a short period of silence.
  Timer? _txRecordTimer;
  static const int _txRecordEndMs = 800;

  // Current audio-run context (updated from AudioDataStart events).
  String _currentChannelName = '';
  // ignore: unused_field
  bool _currentAudioIsTransmit = false;

  // Tracked satellite name per radio; labels traffic received in satellite mode.
  final Map<int, String> _satelliteNames = {};

  // Speech-to-text state. STT is always-on (gated by the persisted
  // `SpeechToTextEnabled` setting), independent of the voice-handler enable
  // state, mirroring the recording and SSTV features. It tracks whichever radio
  // device is currently streaming received audio.
  static const int _sttSampleRate = 32000;
  SpeechToTextEngine? _sttEngine;
  StreamSubscription<SpeechResult>? _sttResultSub;
  StreamSubscription<bool>? _sttProcessingSub;
  StreamSubscription<SpeechDiagnostics>? _sttDiagnosticSub;
  bool _speechToTextEnabled = true;
  bool _sttReady = false;
  int _sttDeviceId = -1;
  bool _sttSegmentActive = false;
  int _sttNextSegmentId = 0;
  int? _sttSegmentId;
  final Map<int, _SpeechSegment> _sttSegments = {};
  final _recentAprsSpeechCallsigns = <String, DateTime>{};
  SpeechReplacements _speechReplacements = SpeechReplacements.parse('');
  SpeechAlertMatcher _speechAlertMatcher = SpeechAlertMatcher.parse('');
  int _sttQueuedAudioMs = 0;
  int _sttDecodeMs = 0;
  bool _sttOverloaded = false;
  String? _sttError;

  // SSTV auto-decode state.
  static const String _sstvFolderName = 'SSTV';
  static const int _sstvSampleRate = 32000;
  SstvWorker? _sstvMonitor;
  StreamSubscription<SstvDecodingStarted>? _sstvStartedSub;
  StreamSubscription<SstvDecodingProgress>? _sstvProgressSub;
  StreamSubscription<SstvDecodingComplete>? _sstvCompleteSub;
  bool _sstvDecodingActive = false;

  // CW (Morse) receive-decode state. The monitor only exists while the Comms
  // tab is in Morse or Morse Key mode, so nothing is decoded otherwise.
  static const int _cwSampleRate = 32000;
  CwMonitor? _cwMonitor;
  StreamSubscription<CwDecoded>? _cwDecodedSub;
  int _cwDeviceId = -1; // radio locked for the current receive burst
  int _cwEmitDeviceId = -1; // radio a decoded transmission is attributed to

  // SARSAT 406 v1g beacon receive-decode state. Opt-in via the Comms tab
  // "Decode SARSAT 406" setting; the monitor only exists while enabled.
  static const int _sarsatSampleRate = 32000;
  SarsatMonitor? _sarsatMonitor;
  StreamSubscription<Sarsat1gFrame>? _sarsatDecodedSub;
  int _sarsatDeviceId = -1; // radio locked for the current receive burst
  int _sarsatEmitDeviceId = -1; // radio a decoded beacon is attributed to

  // DFM radiosonde receive-decode state. Like SARSAT it has no manual switch:
  // the monitor is always allocated but only fed audio from a channel named
  // "radiosonde" (case-insensitive). The radio audio pipeline is 32 kHz.
  static const int _radiosondeSampleRate = 32000;
  RadiosondeWorker? _radiosondeMonitor;
  StreamSubscription<RadiosondeReception>? _radiosondeDecodedSub;
  int _radiosondeDeviceId = -1; // radio locked for the current receive run

  /// Whether an SSTV image is currently being received/decoded. Setting this
  /// publishes an `SstvReceiving` flag on the SSTV device so the software modem
  /// can ignore the audio (the SSTV tones are not packet data).
  bool get _sstvDecoding => _sstvDecodingActive;
  set _sstvDecoding(bool value) {
    if (_sstvDecodingActive == value) return;
    _sstvDecodingActive = value;
    _broker.dispatch(
      deviceId: _sstvDeviceId,
      name: 'SstvReceiving',
      data: value,
      store: true,
    );
  }

  bool _sstvAutoMuted = false;
  // Whether the channel currently feeding the SSTV monitor is flagged as muted
  // (per-channel mute). While muted the radio audio is already silenced, so the
  // SSTV auto-mute must not engage.
  bool _sstvChannelMuted = false;
  DateTime _sstvStartTime = DateTime.now();
  DecodedTextEntry? _currentSstvEntry;
  Directory? _sstvImagesDir;
  // The radio device whose received audio is currently being scanned/decoded.
  int _sstvDeviceId = -1;

  // Filename used for the in-progress SSTV picture; partial frames and the
  // final image are written to the same path so the bubble updates in place.
  String? _sstvFilename;
  bool _sstvImageSaved = false;
  bool _sstvPartialSaveInFlight = false;
  Future<void>? _sstvPartialSaveTask;
  DateTime _lastSstvPartialSave = DateTime.fromMillisecondsSinceEpoch(0);

  // Decoded text history.
  final List<DecodedTextEntry> _decodedTextHistory = <DecodedTextEntry>[];
  DecodedTextEntry? _currentEntry;
  bool _voiceTextHistoryLoaded = false;

  /// Initializes the handler: subscribes to broker events, loads persisted
  /// state and dispatches the initial handler state. Safe to call once.
  void init() {
    if (_initialized || _disposed) return;
    _initialized = true;

    // Commands directed at the handler (device 1 / global).
    _broker.subscribe(
      deviceId: 1,
      name: 'CommsHandlerEnable',
      callback: _onCommsHandlerEnable,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'CommsHandlerDisable',
      callback: _onCommsHandlerDisable,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'RecordingEnable',
      callback: _onRecordingEnable,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'RecordingDisable',
      callback: _onRecordingDisable,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'ClearVoiceText',
      callback: _onClearVoiceText,
    );

    // Clearing APRS messages (all, or one conversation) also drops their copy
    // in this history (kept for Android Auto) so they do not resurface.
    _broker.subscribe(
      deviceId: 1,
      name: 'ClearAprsPackets',
      callback: _onClearAprsMessages,
    );
    _broker.subscribe(
      deviceId: 1,
      name: clearAprsConversationEvent,
      callback: _onClearAprsMessages,
    );

    // One-shot history snapshot from the desktop host (web build served by the
    // desktop app). Seeds past comms events so the Comms tab isn't empty.
    _broker.subscribe(
      deviceId: 1,
      name: 'WebHistorySnapshot',
      callback: _onWebHistorySnapshot,
    );

    // Radio / audio state across all devices.
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'State',
      callback: _onRadioStateChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'AudioState',
      callback: _onAudioStateChanged,
    );

    // Audio-run lifecycle and frames across all devices.
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'AudioDataStart',
      callback: _onAudioDataStart,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'AudioDataEnd',
      callback: _onAudioDataEnd,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'AudioDataAvailable',
      callback: _onAudioDataAvailable,
    );

    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'SatelliteTrackUpdate',
      callback: _onSatelliteTrackUpdate,
    );

    // Outgoing voice PCM (PTT / spoken text / Morse / DTMF) so the recorder can
    // capture transmitted audio for radios and EchoLink alike.
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'TransmitVoicePCM',
      callback: _onTransmitVoicePcmRecord,
    );

    // Received data packets (AX.25 / BSS / APRS / Ident) across all devices.
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'UniqueDataFrame',
      callback: _onUniqueDataFrame,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'AprsMessageReceived',
      callback: _onAprsMessageReceived,
    );

    // Outgoing chat (BSS) messages from the voice panel across all devices.
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Chat',
      callback: _onChat,
    );

    // EchoLink text chat (sent + received), surfaced by the EchoLink manager.
    // Recorded in history so it persists across restarts like other messages.
    _broker.subscribe(
      deviceId: echoLinkDeviceId,
      name: 'EchoLinkChat',
      callback: _onEchoLinkChat,
    );

    // AllStarLink text messages (received), surfaced by the AllStar manager.
    // Recorded in history so it persists across restarts like other messages.
    _broker.subscribe(
      deviceId: allStarDeviceId,
      name: 'AllStarChat',
      callback: _onAllStarChat,
    );

    // Outgoing Morse-code transmissions from the voice panel across all
    // devices.
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Morse',
      callback: _onMorse,
    );

    // Decoded text from a Morse key transmission (the MorseKeyHandler decodes
    // what was keyed and, at the end of a live transmission, asks us to record
    // it as a sent message so it appears as a send-side chat bubble).
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'MorseKeyDecoded',
      callback: _onMorseKeyDecoded,
    );

    // Outgoing text-to-speech transmissions from the voice panel across all
    // devices.
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Speak',
      callback: _onSpeak,
    );

    // SSTV picture transmissions recorded in history across all devices.
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'PictureTransmitted',
      callback: _onPictureTransmitted,
    );

    // Speech-to-text on/off setting (device 0 = global settings).
    _broker.subscribe(
      deviceId: 0,
      name: 'SpeechToTextEnabled',
      callback: _onSpeechToTextEnabledChanged,
    );
    _speechToTextEnabled =
        isRadioSpeechSupported &&
        (_broker.getValue<bool>(0, 'SpeechToTextEnabled', true) ?? true);
    for (final name in ['VoiceModel', 'VoiceLanguage', 'SpeechModelReady']) {
      _broker.subscribe(
        deviceId: 0,
        name: name,
        callback: _onSpeechConfigurationChanged,
      );
    }
    if (isRadioSpeechSupported) {
      _loadSpeechReplacements(
        _broker.getValue<String>(0, 'SpeechReplacements', ''),
      );
      _broker.subscribe(
        deviceId: 0,
        name: 'SpeechReplacements',
        callback: (_, _, data) => _loadSpeechReplacements(data),
      );
      _loadSpeechAlertTerms(
        _broker.getValue<String>(0, 'SpeechAlertTerms', ''),
      );
      _broker.subscribe(
        deviceId: 0,
        name: 'SpeechAlertTerms',
        callback: (_, _, data) => _loadSpeechAlertTerms(data),
      );
      _broker.subscribe(
        deviceId: 1,
        name: 'AprsFrame',
        callback: _onSpeechAprsFrame,
      );
      _broker.subscribe(
        deviceId: 1,
        name: 'AprsPacketsCleared',
        callback: (_, _, _) => _recentAprsSpeechCallsigns.clear(),
      );
    }

    // Restore persisted recording flag (device 0 = settings).
    _recordingEnabled =
        _broker.getValue<bool>(0, 'RecordingState', false) ?? false;
    _dispatchRecordingState();

    // Pre-resolve the recordings folder so clip capture can start synchronously.
    unawaited(_ensureRecordingsDir());

    // Pre-resolve the SSTV images folder so decoded pictures can be saved.
    unawaited(_ensureSstvImagesDir());

    // Start the always-on SSTV monitor that auto-detects incoming images.
    _initializeSstvMonitor();

    // CW (Morse) receive-decode is opt-in via the Comms tab "Decode Morse"
    // setting; start its monitor only while that setting is enabled.
    _broker.subscribe(
      deviceId: 0,
      name: 'MorseDecodeEnabled',
      callback: _onMorseDecodeEnabledChanged,
    );
    if (_broker.getValue<bool>(0, 'MorseDecodeEnabled', false) ?? false) {
      _initializeCwMonitor();
    }

    // SARSAT 406 beacon receive-decode has no manual switch: the monitor is
    // always allocated but only fed audio from a channel named "sarsat"
    // (case-insensitive), so it self-activates on that channel.
    _initializeSarsatMonitor();

    // DFM radiosonde receive-decode likewise self-activates on a channel named
    // "radiosonde" (case-insensitive); the monitor is always allocated.
    _initializeRadiosondeMonitor();

    // Initialize the speech-to-text engine if speech-to-text is enabled.
    // Web has no PCM-buffer recognizer; every other platform is supported
    // (Android feeds PCM into the OS on-device recognizer, no model download).
    if (_speechToTextEnabled && isRadioSpeechSupported) {
      unawaited(_initializeSpeechEngine());
    }

    // Dispatch initial handler state.
    _dispatchCommsHandlerState();

    // Load history before the first prune so deleted clips cannot reappear.
    _recordingMaintenance = _loadVoiceTextHistory();
    if (!kIsWeb) {
      _broker.subscribe(
        deviceId: 0,
        name: RecordingStorage.limitSetting,
        callback: (_, _, _) => _requestRecordingPrune(),
      );
      _requestRecordingPrune();
    }

    _broker.logInfo('[CommsHandler] Initialized');
  }

  // ---------------------------------------------------------------------------
  // Enable / Disable
  // ---------------------------------------------------------------------------

  /// Handles the CommsHandlerEnable command.
  /// Expected data: { deviceId/DeviceId, language/Language, model/Model }.
  void _onCommsHandlerEnable(int deviceId, String name, Object? data) {
    if (data is! Map) {
      _broker.logError('[CommsHandler] Invalid CommsHandlerEnable data format');
      return;
    }
    final map = data;
    final targetDevice = _readInt(map['deviceId'] ?? map['DeviceId']);
    final language = (map['language'] ?? map['Language']) as String? ?? 'auto';
    final model = (map['model'] ?? map['Model']) as String?;
    if (targetDevice == null) {
      _broker.logError('[CommsHandler] CommsHandlerEnable missing deviceId');
      return;
    }
    enable(targetDevice, language, model);
  }

  /// Handles the CommsHandlerDisable command.
  void _onCommsHandlerDisable(int deviceId, String name, Object? data) {
    disable();
  }

  /// Enables the voice handler to listen to a specific radio device.
  void enable(int deviceId, String language, String? model) {
    if (deviceId == sdrRadioDeviceId) {
      _broker.logError('[CommsHandler] The SDR radio is receive-only');
      return;
    }
    if (_enabled &&
        _targetDeviceId == deviceId &&
        _voiceLanguage == language &&
        _voiceModel == model) {
      return; // Already enabled with the same settings.
    }

    // Validate that the radio is connected before enabling.
    final radioState = _broker.getValue<String>(deviceId, 'State');
    if (radioState != 'Connected') {
      _broker.logError(
        '[CommsHandler] Cannot enable for device $deviceId: radio not connected (state: ${radioState ?? 'unknown'})',
      );
      return;
    }

    // Voice processing requires audio streaming; turn it on if necessary.
    final audioEnabled =
        _broker.getValue<bool>(deviceId, 'AudioState', false) ?? false;
    if (!audioEnabled) {
      _broker.logInfo(
        '[CommsHandler] Audio not enabled for device $deviceId, enabling audio streaming',
      );
      _broker.dispatch(
        deviceId: deviceId,
        name: 'SetAudio',
        data: true,
        store: false,
      );
    }

    if (_enabled) disable();

    _targetDeviceId = deviceId;
    _voiceLanguage = language;
    _voiceModel = model;
    _enabled = true;

    _broker.logInfo(
      '[CommsHandler] Enabled for device $deviceId, language: $language',
    );

    _dispatchCommsHandlerState();
  }

  /// Disables the voice handler.
  void disable() {
    if (!_enabled) return;

    final previousDeviceId = _targetDeviceId;
    _enabled = false;
    _targetDeviceId = -1;

    // Indicate we are no longer listening/processing.
    if (previousDeviceId > 0) {
      _broker.dispatch(
        deviceId: previousDeviceId,
        name: 'ProcessingVoice',
        data: <String, Object?>{'listening': false, 'processing': false},
        store: false,
      );
    }

    _dispatchCommsHandlerState();
    _broker.logInfo('[CommsHandler] Disabled');
  }

  // ---------------------------------------------------------------------------
  // Speech-to-text (always-on, gated by the SpeechToTextEnabled setting)
  // ---------------------------------------------------------------------------

  /// Handles changes to the persisted `SpeechToTextEnabled` setting (device 0).
  void _onSpeechToTextEnabledChanged(int deviceId, String name, Object? data) {
    final enabled = isRadioSpeechSupported && (data is bool ? data : true);
    if (_speechToTextEnabled == enabled) return;
    _speechToTextEnabled = enabled;
    _broker.logInfo('[CommsHandler] SpeechToTextEnabled changed to: $enabled');
    // Web has no PCM-buffer recognizer; speech-to-text is disabled there.
    if (!isRadioSpeechSupported) return;
    if (enabled) {
      unawaited(_initializeSpeechEngine());
    } else {
      unawaited(_cleanupSpeechEngine());
    }
    _dispatchCommsHandlerState();
  }

  Future<void>? _sttReconfiguration;
  int _sttConfigurationVersion = 0;
  String? _sttConfiguredModel;
  String? _sttConfiguredLanguage;
  void _onSpeechConfigurationChanged(int deviceId, String name, Object? data) {
    if (!_speechToTextEnabled || !isRadioSpeechSupported) return;
    final model = SherpaModelManager.selectedModelId();
    final language = _broker.getValue<String>(0, 'VoiceLanguage', 'auto');
    if (name == 'SpeechModelReady' && data != model) return;
    if (_sttReady &&
        model == _sttConfiguredModel &&
        language == _sttConfiguredLanguage) {
      return;
    }
    _sttConfigurationVersion++;
    _sttReconfiguration ??= _restartSpeechEngine().whenComplete(() {
      _sttReconfiguration = null;
    });
  }

  Future<void> _restartSpeechEngine() async {
    int version;
    do {
      version = _sttConfigurationVersion;
      await _cleanupSpeechEngine();
      if (_disposed || !_speechToTextEnabled) return;
      await _initializeSpeechEngine();
    } while (version != _sttConfigurationVersion);
  }

  /// Creates and initializes the platform speech-to-text engine. Safe to call
  /// repeatedly; only the first successful initialization takes effect.
  Future<void> _initializeSpeechEngine() async {
    if (_disposed || !isRadioSpeechSupported || _sttEngine != null) return;
    final engine = _speechEngineFactory();
    _sttEngine = engine;
    if (!engine.isSupported) {
      _broker.logInfo(
        '[CommsHandler] Speech-to-text is not supported on this platform',
      );
      return;
    }
    _sttResultSub = engine.results.listen(_onSpeechResult);
    _sttProcessingSub = engine.processing.listen(_onSpeechProcessing);
    _sttDiagnosticSub = engine.diagnostics.listen(_onSpeechDiagnostics);
    try {
      final localeId =
          _broker.getValue<String>(0, 'VoiceLanguage', 'auto') ?? 'auto';
      _sttConfiguredLanguage = localeId;
      _sttConfiguredModel = SherpaModelManager.selectedModelId();
      final ready = await engine.initialize(localeId: localeId);
      // The engine may have been disposed while we awaited initialization.
      if (_disposed || _sttEngine != engine) return;
      _sttReady = ready;
      if (ready) {
        _broker.logInfo('[CommsHandler] Speech-to-text engine ready');
      } else {
        _broker.logError(
          '[CommsHandler] Speech-to-text unavailable (not authorized or '
          'no recognizer)',
        );
      }
      _dispatchCommsHandlerState();
    } catch (e) {
      _broker.logError('[CommsHandler] Failed to initialize speech engine: $e');
      _sttReady = false;
    }
  }

  /// Tears down the speech-to-text engine and any in-progress segment.
  Future<void> _cleanupSpeechEngine() async {
    await _drainSpeechSegments();
    final engine = _sttEngine;
    _sttEngine = null;
    _sttReady = false;
    _sttSegmentActive = false;
    _sttError = null;
    _sttQueuedAudioMs = 0;
    _sttDecodeMs = 0;
    _sttOverloaded = false;
    _dispatchSttProcessing(listening: false, processing: false);
    _sttDeviceId = -1;
    _sttSegmentId = null;
    await _sttResultSub?.cancel();
    _sttResultSub = null;
    await _sttProcessingSub?.cancel();
    _sttProcessingSub = null;
    await _sttDiagnosticSub?.cancel();
    _sttDiagnosticSub = null;
    if (engine != null) {
      try {
        await engine.dispose();
      } catch (e) {
        _broker.logError('[CommsHandler] Error disposing speech engine: $e');
      }
    }
    _sttOverloaded = false;
  }

  void _commitCurrentSttEntry() {
    final segment = _sttSegments[_sttSegmentId];
    if (segment == null) return;
    segment.ended = true;
    _publishSpeechEntry(segment);
    if (identical(_currentEntry, segment.entry)) {
      _currentEntry = null;
      _dispatchCurrentEntry();
    }
  }

  void _publishSpeechEntry(_SpeechSegment segment) {
    final entry = segment.entry;
    if (entry == null) return;
    if (segment.ended) {
      if (!segment.committed) {
        final index = _decodedTextHistory.indexWhere(
          (e) => e.time.isAfter(entry.time),
        );
        if (index < 0) {
          _decodedTextHistory.add(entry);
        } else {
          _decodedTextHistory.insert(index, entry);
        }
        segment.committed = true;
        _trimHistory();
      }
      unawaited(_saveVoiceTextHistory());
      _dispatchDecodedTextHistory();
    } else if (segment.id == _sttSegmentId) {
      _currentEntry = entry;
      _dispatchCurrentEntry();
    }
    _dispatchSttTextReady(segment, entry, segment.ended);
  }

  void _onSpeechResult(SpeechResult result) {
    final segment = _sttSegments[result.segmentId];
    if (segment == null) return;
    final recognized = result.text.trim();
    final text = _sttHasContent(recognized)
        ? recognized
        : (result.isFinal ? segment.entry?.originalText : null);
    if (text != null) {
      final entry = segment.entry ??= DecodedTextEntry(
        channel: segment.channel,
        time: segment.started,
        updateKey:
            'stt_${segment.started.microsecondsSinceEpoch}_${segment.id}',
      );
      entry.originalText = text;
      final knownCallsigns =
          result.isFinal &&
              _broker.getValue<bool>(0, 'SpeechFuzzyCallsigns', false) == true
          ? _speechCallsigns()
          : const <String>[];
      entry.text = _speechReplacements.apply(
        text,
        normalize: (phrase) => RadioSpeechNumbers.normalize(
          RadioSpeechVocabulary.normalizeCallsigns(
            phrase,
            knownCallsigns: knownCallsigns,
          ),
        ),
      );
      entry.speechPending = !result.isFinal;
    }
    if (result.isFinal) segment.ended = true;
    _publishSpeechEntry(segment);
    if (result.isFinal) {
      _notifySpeechAlert(segment);
      _finishSpeechSegment(segment);
    }
  }

  void _loadSpeechReplacements(Object? data) {
    if (data is! String) {
      _broker.logError('[CommsHandler] Speech replacements must be text.');
      return;
    }
    try {
      _speechReplacements = SpeechReplacements.parse(data);
    } on FormatException catch (e) {
      _broker.logError('[CommsHandler] ${e.message}');
    }
  }

  void _loadSpeechAlertTerms(Object? data) {
    if (data is! String) {
      _broker.logError('[CommsHandler] Speech alert terms must be text.');
      return;
    }
    try {
      _speechAlertMatcher = SpeechAlertMatcher.parse(data);
    } on FormatException catch (e) {
      _broker.logError('[CommsHandler] ${e.message}');
    }
  }

  void _notifySpeechAlert(_SpeechSegment segment) {
    if (_broker.getValue<bool>(0, 'SpeechAlertsEnabled', false) != true) {
      return;
    }
    final text = segment.entry?.text;
    if (text == null || text.isEmpty) return;
    final matches = _speechAlertMatcher.matchingTerms(
      text,
      ownCallsign: _broker.getValue<String>(0, 'CallSign'),
    );
    if (matches.isEmpty) return;
    final term = matches.first;
    final title = segment.channel.isEmpty
        ? 'Heard $term'
        : 'Heard $term on ${segment.channel}';
    final body = text.length <= 240 ? text : '${text.substring(0, 237)}...';
    unawaited(
      NotificationService.instance.showMessage(
        title: title,
        body: body,
        payload: 'speech',
      ),
    );
  }

  void _onSpeechAprsFrame(int deviceId, String name, Object? data) {
    if (data is! AprsFrameEventArgs || data.historical) return;
    final fragment = data.fragment;
    final packet = data.aprsPacket;
    if (fragment == null ||
        !fragment.incoming ||
        fragment.historical ||
        packet.fromAprsIs ||
        packet.hasInternetPath ||
        packet.thirdPartyHeader != null) {
      return;
    }
    final call = RadioSpeechVocabulary.baseCallsign(
      packet.sourceCallsignWithId,
    );
    if (call == null) return;
    _recentAprsSpeechCallsigns.remove(call);
    _recentAprsSpeechCallsigns[call] = fragment.time;
    if (_recentAprsSpeechCallsigns.length > 128) {
      _recentAprsSpeechCallsigns.remove(_recentAprsSpeechCallsigns.keys.first);
    }
  }

  List<String> _speechCallsigns() {
    final contacts = _broker.getValueDynamic(0, 'Stations');
    final bbsStations = _broker.getValueDynamic(1, 'BbsMergedStats');
    final cutoff = DateTime.now().subtract(const Duration(days: 1));
    _recentAprsSpeechCallsigns.removeWhere((_, time) => time.isBefore(cutoff));
    return [
      ?_broker.getValue<String>(0, 'CallSign'),
      if (contacts is List)
        for (final contact in contacts)
          if (contact is Map<String, dynamic>)
            StationInfo.fromJson(contact).callsign,
      if (bbsStations is List)
        for (final station in bbsStations.whereType<MergedStationStats>())
          station.callsign,
      ..._recentAprsSpeechCallsigns.keys,
    ];
  }

  void _finishSpeechSegment(_SpeechSegment segment) {
    segment.entry?.speechPending = false;
    if (identical(_currentEntry, segment.entry)) {
      _currentEntry = null;
      _dispatchCurrentEntry();
    }
    if (segment.id == _sttSegmentId) {
      _sttSegmentActive = false;
      _dispatchSttProcessing(
        listening: false,
        processing: _sttQueuedAudioMs > 0,
      );
    }
    _sttSegments.remove(segment.id);
    if (!segment.done.isCompleted) segment.done.complete();
    unawaited(_saveVoiceTextHistory());
  }

  Future<void> _drainSpeechSegments() async {
    if (_sttSegmentActive) _handleSttEnd();
    final segments = _sttSegments.values.toList();
    try {
      await Future.wait(
        segments.map((s) => s.done.future),
      ).timeout(const Duration(seconds: 10));
    } on TimeoutException {
      _broker.logError(
        '[CommsHandler] Speech finalization timed out; preserving available partials',
      );
      for (final segment in segments) {
        if (!_sttSegments.containsKey(segment.id)) continue;
        segment.ended = true;
        _publishSpeechEntry(segment);
        _finishSpeechSegment(segment);
      }
    }
  }

  bool _sttHasContent(String text) =>
      RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(text);

  void _onSpeechDiagnostics(SpeechDiagnostics diagnostics) {
    _sttQueuedAudioMs = diagnostics.queuedAudioMs;
    _sttDecodeMs = diagnostics.decodeMs;
    _sttOverloaded = diagnostics.overloaded;
    if (diagnostics.error != null) {
      _sttError = diagnostics.error;
      _broker.logError('[CommsHandler] ${diagnostics.error}');
      final segment = _sttSegments[diagnostics.segmentId];
      if (segment != null) {
        segment.ended = true;
        _publishSpeechEntry(segment);
        _finishSpeechSegment(segment);
        if (segment.id == _sttSegmentId) unawaited(_sttEngine?.resetSegment());
      }
      _sttReady = _sttEngine?.isReady ?? false;
    }
    _dispatchSttProcessing(
      listening: _sttSegmentActive,
      processing: _sttQueuedAudioMs > 0,
    );
  }

  /// Handles the engine's processing (listening/recognizing) indicator.
  void _onSpeechProcessing(bool active) {
    if (_disposed) return;
    // When the model is actively decoding, show red (processing=true).
    // When decoding finishes and no segment is active, hide the indicator.
    // When decoding finishes but a segment is still active (split), show green.
    if (active) {
      _dispatchSttProcessing(listening: false, processing: true);
    } else if (_sttSegmentActive) {
      _dispatchSttProcessing(listening: true, processing: false);
    } else {
      _dispatchSttProcessing(listening: false, processing: false);
    }
  }

  /// Dispatches a TextReady event directly to the radio device whose audio is
  /// being transcribed. Mirrors [_dispatchSstvTextReady] / the recording path:
  /// the voice tab subscribes to TextReady on all devices, but the gated
  /// [_dispatchTextReady] only fires for an enabled target radio (never set in
  /// this build).
  void _dispatchSttTextReady(
    _SpeechSegment segment,
    DecodedTextEntry entry,
    bool completed,
  ) {
    _broker.dispatch(
      deviceId: segment.deviceId,
      name: 'TextReady',
      data: <String, Object?>{...entry.toJson(), 'completed': completed},
      store: false,
    );
  }

  void _dispatchSttProcessing({
    required bool listening,
    required bool processing,
  }) {
    if (_sttDeviceId <= 0) return;
    _broker.dispatch(
      deviceId: _sttDeviceId,
      name: 'ProcessingVoice',
      data: <String, Object?>{
        'listening': listening,
        'processing': processing,
        'queuedAudioMs': _sttQueuedAudioMs,
        'decodeMs': _sttDecodeMs,
        'overloaded': _sttOverloaded,
        'error': _sttError,
      },
      store: false,
    );
  }

  // ---------------------------------------------------------------------------
  // Recording (flag-only; WAV capture is stubbed)
  // ---------------------------------------------------------------------------

  void _onRecordingEnable(int deviceId, String name, Object? data) {
    if (_recordingEnabled) return;
    _recordingEnabled = true;
    _dispatchRecordingState();
    _broker.logInfo('[CommsHandler] Recording enabled');
  }

  void _onRecordingDisable(int deviceId, String name, Object? data) {
    if (!_recordingEnabled) return;
    // Finalize any in-progress recording before turning recording off.
    if (_recorder != null) _finalizeRecording();
    _recordingEnabled = false;
    _dispatchRecordingState();
    _broker.logInfo('[CommsHandler] Recording disabled');
  }

  void _dispatchRecordingState() {
    _broker.dispatch(
      deviceId: 0,
      name: 'RecordingState',
      data: _recordingEnabled,
      store: true,
    );
  }

  // ---------------------------------------------------------------------------
  // Radio / audio state monitoring (auto-disable)
  // ---------------------------------------------------------------------------

  void _onRadioStateChanged(int deviceId, String name, Object? data) {
    if (deviceId != _targetDeviceId || !_enabled) return;
    final state = data is String ? data : null;
    if (state == null) return;
    if (state == 'Disconnected' ||
        state == 'UnableToConnect' ||
        state == 'BluetoothNotAvailable' ||
        state == 'AccessDenied') {
      _broker.logInfo(
        '[CommsHandler] Target radio $deviceId disconnected (state: $state), disabling voice handler',
      );
      disable();
    }
  }

  void _onAudioStateChanged(int deviceId, String name, Object? data) {
    if (deviceId != _targetDeviceId || !_enabled) return;
    final audioEnabled = data is bool ? data : false;
    if (!audioEnabled) {
      _broker.logInfo(
        '[CommsHandler] Audio disabled on target radio $deviceId, disabling voice handler',
      );
      disable();
    }
  }

  // ---------------------------------------------------------------------------
  // Audio-run lifecycle and frames
  // ---------------------------------------------------------------------------

  void _onSatelliteTrackUpdate(int deviceId, String name, Object? data) {
    if (data is SatelliteTrackParams) _satelliteNames[deviceId] = data.name;
  }

  static bool _isSatelliteUsage(Object? usage) =>
      kSatelliteLockUsages.contains(usage);

  /// Received traffic belongs in Comms when the radio is unlocked or tracking a
  /// satellite.
  static bool _isCommsUsage(Object? usage) =>
      usage == null || _isSatelliteUsage(usage);

  /// Lock usage of [deviceId] when it is in a satellite mode, else null.
  String? _satelliteLockUsage(int deviceId) {
    final ls = DataBroker.getValueDynamic(deviceId, 'LockState');
    if (ls is! Map || ls['isLocked'] != true) return null;
    final usage = ls['usage'];
    return _isSatelliteUsage(usage) ? usage as String : null;
  }

  /// Channel label for received traffic. In satellite mode the radio is steered
  /// via the VFO, so the stored channel name is stale; use the satellite name.
  String _rxChannelName(int deviceId, Object? usage, String channelName) {
    if (!_isSatelliteUsage(usage)) return channelName;
    final sat = _satelliteNames[deviceId];
    return (sat != null && sat.isNotEmpty) ? sat : 'Satellite';
  }

  /// Channel mute flag, ignored in satellite mode (it belongs to the stale
  /// stored channel).
  static bool _rxMuted(Map data) =>
      !_isSatelliteUsage(data['usage'] ?? data['Usage']) &&
      ((data['muted'] ?? data['Muted']) as bool? ?? false);

  void _onAudioDataStart(int deviceId, String name, Object? data) {
    // Recording is independent of the voice-handler enable state: it captures
    // whichever radio is streaming audio while recording is turned on.
    if (_recordingEnabled) {
      _handleRecordingStart(deviceId, data);
    }

    // Speech-to-text segment start (deferred) for the enabled target radio.
    if (deviceId == _targetDeviceId && _enabled) {
      if (data is Map) {
        final cn = _rxChannelName(
          deviceId,
          data['usage'] ?? data['Usage'],
          (data['channelName'] ?? data['ChannelName']) as String? ?? '',
        );
        if (cn.isNotEmpty) _currentChannelName = cn;
        _currentAudioIsTransmit =
            (data['transmit'] ?? data['Transmit']) as bool? ?? false;
      }
      // TODO(stt): begin a new speech segment.
    }

    // Speech-to-text: begin a new recognition segment for received audio.
    _handleSttStart(deviceId, data);
  }

  /// Starts a new speech-to-text segment for received (non-transmit) audio on
  /// [deviceId]. Locks onto a single device for the duration of the segment.
  void _handleSttStart(int deviceId, Object? data) {
    if (!_speechToTextEnabled ||
        !_sttReady ||
        _sttOverloaded ||
        deviceId <= 0) {
      return;
    }
    // Don't run speech-to-text while an SSTV image is being received: the SSTV
    // tones aren't speech and the recognizer would compete for CPU with the
    // image decoder, stalling reception.
    if (_sstvDecoding) return;
    final engine = _sttEngine;
    if (engine == null) return;

    String channel = _currentChannelName;
    bool transmit = false;
    Object? usage;
    if (data is Map) {
      usage = data['usage'] ?? data['Usage'];
      final cn = _rxChannelName(
        deviceId,
        usage,
        (data['channelName'] ?? data['ChannelName']) as String? ?? '',
      );
      if (cn.isNotEmpty) channel = cn;
      transmit = (data['transmit'] ?? data['Transmit']) as bool? ?? false;
    }

    // Only transcribe received audio on a normal channel (not APRS, not when
    // the radio is locked to a non-satellite usage).
    if (transmit || !_isCommsUsage(usage) || channel == 'APRS') return;

    // If a segment is already active on another device, leave it alone.
    if (_sttSegmentActive && deviceId != _sttDeviceId) return;

    _beginSttSegment(deviceId, channel);
  }

  /// Opens a fresh recognition segment locked to [deviceId]. Shared by the
  /// AudioDataStart path and the lazy start in [_handleSttFrame].
  void _beginSttSegment(int deviceId, String channel) {
    final engine = _sttEngine;
    if (engine == null) return;
    _sttDeviceId = deviceId;
    if (_sttSegmentActive) _handleSttEnd();
    final segment = _SpeechSegment(++_sttNextSegmentId, deviceId, channel);
    _sttSegments[segment.id] = segment;
    _sttSegmentId = segment.id;
    _sttSegmentActive = true;
    _sttError = null;
    if (channel.isNotEmpty) _currentChannelName = channel;
    unawaited(
      engine.startSegment(
        segmentId: segment.id,
        hotwords: RadioSpeechVocabulary.hotwords(
          _broker.getValue<String>(0, 'CallSign', '') ?? '',
        ),
      ),
    );
    _dispatchSttProcessing(listening: true, processing: false);
  }

  void _onAudioDataEnd(int deviceId, String name, Object? data) {
    // Finalize the active received recording when its audio run ends. A
    // transmit recording is driven by the TransmitVoicePCM stream and finalized
    // separately, so don't let a received audio-run end cut it short.
    if (_recorder != null &&
        deviceId == _recordingDeviceId &&
        !_recordingIsTransmit) {
      _finalizeRecording();
    }

    // Finalize any in-progress SSTV decoding when the audio stream ends.
    _sstvMonitor?.end(deviceId);

    // Flush CW decoding at the end of a receive burst so the last characters
    // are emitted, then release the burst lock so another radio can be picked.
    if (_cwMonitor != null && deviceId == _cwDeviceId) {
      _cwEmitDeviceId = deviceId;
      _cwMonitor!.flush();
      _cwDeviceId = -1;
    }

    // Decode the buffered SARSAT 406 burst at the end of the receive run, then
    // release the burst lock so another radio can be picked.
    if (_sarsatMonitor != null && deviceId == _sarsatDeviceId) {
      _sarsatEmitDeviceId = deviceId;
      _sarsatMonitor!.flush();
      _sarsatDeviceId = -1;
    }

    // Decode the buffered DFM radiosonde run at the end of the receive run,
    // then release the run lock so another radio can be picked.
    if (_radiosondeMonitor != null && deviceId == _radiosondeDeviceId) {
      _radiosondeMonitor!.flush(deviceId);
      _radiosondeDeviceId = -1;
    }

    // Speech-to-text: complete the active segment to force a final result.
    if (_sttSegmentActive && deviceId == _sttDeviceId) {
      _handleSttEnd();
    }
  }

  /// Completes the active speech-to-text segment, forcing a final result. The
  /// device lock is kept so the trailing final result still dispatches to the
  /// correct radio.
  void _handleSttEnd() {
    final engine = _sttEngine;
    _commitCurrentSttEntry();
    _sttSegmentActive = false;
    if (engine != null) unawaited(engine.completeSegment());
    // Don't dispatch here — the worker will emit processing events around
    // the actual decode, which _onSpeechProcessing handles.
  }

  /// Discards any in-progress speech-to-text segment without emitting a final
  /// result. Called when SSTV reception starts so the recognizer stops trying
  /// to transcribe the SSTV tones and frees CPU for the image decoder.
  void _abortSttForSstv() {
    if (!_sttSegmentActive) return;
    final engine = _sttEngine;
    _sttSegmentActive = false;
    final segment = _sttSegments[_sttSegmentId];
    if (segment != null) {
      _sttSegments.remove(segment.id);
      if (!segment.done.isCompleted) segment.done.complete();
    }
    _currentEntry = null;
    if (engine != null) unawaited(engine.resetSegment());
    _dispatchSttProcessing(listening: false, processing: false);
  }

  /// Feeds received PCM into the transmission; the backend owns utterance
  /// endpointing and bounded internal recognition chunks.
  void _handleSttFrame(int deviceId, Map data) {
    if (!_speechToTextEnabled ||
        !_sttReady ||
        _sttOverloaded ||
        deviceId <= 0) {
      return;
    }
    // Suspend speech-to-text while an SSTV image is being received so the
    // recognizer doesn't process the SSTV tones or starve the image decoder.
    if (_sstvDecoding) return;
    final engine = _sttEngine;
    if (engine == null) return;

    final usage = data['usage'] ?? data['Usage'];
    final transmit = (data['transmit'] ?? data['Transmit']) as bool? ?? false;
    final muted = _rxMuted(data);
    final channelName = _rxChannelName(
      deviceId,
      usage,
      (data['channelName'] ?? data['ChannelName']) as String? ?? '',
    );
    if (!_isCommsUsage(usage) || transmit || muted || channelName == 'APRS') {
      return;
    }

    // If a segment is active on a different device, leave it alone.
    if (_sttSegmentActive && deviceId != _sttDeviceId) return;

    final bytes = data['data'] ?? data['Data'];
    if (bytes is! Uint8List) return;
    final offset = _readInt(data['offset'] ?? data['Offset']) ?? 0;
    final length =
        _readInt(data['length'] ?? data['Length']) ?? (bytes.length - offset);
    if (length <= 0) return;

    // Lazily begin a segment if none is active. Continuous broadcasts (e.g.
    // NOAA weather) fire AudioDataStart only once — possibly before the engine
    // became ready or before the user enabled STT — so the start event can be
    // missed. Starting here from the audio frames (like the SSTV monitor) keeps
    // recognition working mid-stream.
    if (!_sttSegmentActive) {
      final channel = channelName.isNotEmpty
          ? channelName
          : _currentChannelName;
      _beginSttSegment(deviceId, channel);
    }

    unawaited(engine.processPcm16(bytes, offset, length, _sttSampleRate));
  }

  void _onAudioDataAvailable(int deviceId, String name, Object? data) {
    if (data is! Map) return;

    // Recording: append PCM frames to the active recording.
    final recorder = _recorder;
    if (recorder != null &&
        deviceId == _recordingDeviceId &&
        !_recordingIsTransmit) {
      final usage = data['usage'] ?? data['Usage'];
      final muted = _rxMuted(data);
      final transmit = (data['transmit'] ?? data['Transmit']) as bool? ?? false;
      // Received-audio recording only. Transmitted audio is captured from the
      // TransmitVoicePCM stream (see _onTransmitVoicePcmRecord), so a radio's
      // transmit "echo" frames are ignored here to avoid double-recording.
      if (_isCommsUsage(usage) && !muted && !transmit) {
        // Capture the channel name from the audio frames; this resolves the
        // recording's channel even when it wasn't known at the audio-run start.
        final frameChannel = _rxChannelName(
          deviceId,
          usage,
          (data['channelName'] ?? data['ChannelName']) as String? ?? '',
        );
        if (frameChannel.isNotEmpty && frameChannel != 'APRS') {
          _currentChannelName = frameChannel;
          if (_recordingChannel.isEmpty) _recordingChannel = frameChannel;
        }
        if (_recordingFrequencyHz <= 0) {
          _recordingFrequencyHz = _readInt(data['frequencyHz']) ?? 0;
        }
        final bytes = data['data'] ?? data['Data'];
        if (bytes is Uint8List) {
          final offset = _readInt(data['offset'] ?? data['Offset']) ?? 0;
          final length =
              _readInt(data['length'] ?? data['Length']) ??
              (bytes.length - offset);
          recorder.write(bytes, offset, length);
        }
      }
    }

    // Speech-to-text: feed received PCM frames into the active segment.
    _handleSttFrame(deviceId, data);

    // SSTV auto-detection: feed received (non-transmit) PCM to the monitor.
    // This runs independently of the voice-handler enable state, tracking the
    // radio device that is currently streaming received audio.
    final monitor = _sstvMonitor;
    if (monitor != null && deviceId > 0) {
      final usage = data['usage'] ?? data['Usage'];
      final transmit = (data['transmit'] ?? data['Transmit']) as bool? ?? false;
      final muted = _rxMuted(data);
      final channelName = _rxChannelName(
        deviceId,
        usage,
        (data['channelName'] ?? data['ChannelName']) as String? ?? '',
      );
      // Decode SSTV even on muted channels: muting silences playback but we
      // still want to detect and decode incoming SSTV images.
      if (_isCommsUsage(usage) && !transmit && channelName != 'APRS') {
        // The worker owns source locking, including detection still in flight.
        final bytes = data['data'] ?? data['Data'];
        if (bytes is Uint8List) {
          final offset = _readInt(data['offset'] ?? data['Offset']) ?? 0;
          final length =
              _readInt(data['length'] ?? data['Length']) ??
              (bytes.length - offset);
          monitor.processPcm16(
            bytes,
            offset,
            length,
            context: SstvReceiveContext(deviceId, channelName, muted),
          );
        }
      }
    }

    // CW (Morse) auto-decode: only active while the Comms tab is in Morse or
    // Morse Key mode (the monitor is null otherwise). Feed received (non-
    // transmit) audio, locking onto one radio for the burst.
    final cw = _cwMonitor;
    if (cw != null && deviceId > 0) {
      final usage = data['usage'] ?? data['Usage'];
      final transmit = (data['transmit'] ?? data['Transmit']) as bool? ?? false;
      final channelName = _rxChannelName(
        deviceId,
        usage,
        (data['channelName'] ?? data['ChannelName']) as String? ?? '',
      );
      if (_isCommsUsage(usage) && !transmit && channelName != 'APRS') {
        if (_cwDeviceId <= 0) _cwDeviceId = deviceId;
        if (deviceId == _cwDeviceId) {
          _cwEmitDeviceId = deviceId;
          if (channelName.isNotEmpty) _currentChannelName = channelName;
          final bytes = data['data'] ?? data['Data'];
          if (bytes is Uint8List) {
            final offset = _readInt(data['offset'] ?? data['Offset']) ?? 0;
            final length =
                _readInt(data['length'] ?? data['Length']) ??
                (bytes.length - offset);
            cw.processPcm16(bytes, offset, length);
          }
        }
      }
    }

    // SARSAT 406 auto-decode: activates on any channel named "sarsat"
    // (case-insensitive), so a training beacon on any frequency can be used.
    // Buffers received (non-transmit) audio for the burst, locking onto one
    // radio; the monitor decodes on flush (burst end).
    final sarsat = _sarsatMonitor;
    if (sarsat != null && deviceId > 0) {
      final usage = data['usage'] ?? data['Usage'];
      final transmit = (data['transmit'] ?? data['Transmit']) as bool? ?? false;
      final channelName =
          (data['channelName'] ?? data['ChannelName']) as String? ?? '';
      if (usage == null && !transmit && channelName.toLowerCase() == 'sarsat') {
        if (_sarsatDeviceId <= 0) _sarsatDeviceId = deviceId;
        if (deviceId == _sarsatDeviceId) {
          _sarsatEmitDeviceId = deviceId;
          if (channelName.isNotEmpty) _currentChannelName = channelName;
          final bytes = data['data'] ?? data['Data'];
          if (bytes is Uint8List) {
            final offset = _readInt(data['offset'] ?? data['Offset']) ?? 0;
            final length =
                _readInt(data['length'] ?? data['Length']) ??
                (bytes.length - offset);
            sarsat.processPcm16(bytes, offset, length);
          }
        }
      }
    }

    // DFM radiosonde auto-decode: activates on any channel named "radiosonde"
    // (case-insensitive). Buffers received (non-transmit) audio for the run,
    // locking onto one radio; the monitor decodes on flush (run end).
    final radiosonde = _radiosondeMonitor;
    if (radiosonde != null && deviceId > 0) {
      final usage = data['usage'] ?? data['Usage'];
      final transmit = (data['transmit'] ?? data['Transmit']) as bool? ?? false;
      final channelName =
          (data['channelName'] ?? data['ChannelName']) as String? ?? '';
      if (usage == null &&
          !transmit &&
          channelName.toLowerCase() == 'radiosonde') {
        if (_radiosondeDeviceId <= 0) _radiosondeDeviceId = deviceId;
        if (deviceId == _radiosondeDeviceId) {
          if (channelName.isNotEmpty) _currentChannelName = channelName;
          final bytes = data['data'] ?? data['Data'];
          if (bytes is Uint8List) {
            final offset = _readInt(data['offset'] ?? data['Offset']) ?? 0;
            final length =
                _readInt(data['length'] ?? data['Length']) ??
                (bytes.length - offset);
            radiosonde.processPcm16(
              bytes,
              offset,
              length,
              deviceId: deviceId,
              channelName: channelName,
            );
          }
        }
      }
    }
  }

  // ---------------------------------------------------------------------------
  // WAV recording
  // ---------------------------------------------------------------------------

  Future<Directory?> _ensureRecordingsDir() async {
    if (_recordingsDir != null) return _recordingsDir;
    // The web build has no audio channel and no file-system access through
    // path_provider, so audio recordings are not supported there.
    if (kIsWeb) return null;
    try {
      final dir = await RecordingStorage.directory();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      _recordingsDir = dir;
      return dir;
    } catch (e) {
      _broker.logError('[CommsHandler] Failed to resolve recordings dir: $e');
      return null;
    }
  }

  void _handleRecordingStart(int deviceId, Object? data) {
    if (data is! Map) return;
    // Skip if the radio is locked to a non-satellite usage.
    final usage = data['usage'] ?? data['Usage'];
    if (!_isCommsUsage(usage)) return;
    // Transmitted audio is captured from the TransmitVoicePCM stream instead of
    // the radio's transmit "echo", so ignore transmit audio runs here.
    if ((data['transmit'] ?? data['Transmit']) as bool? ?? false) return;
    // Don't record audio coming in on a muted channel.
    if (_rxMuted(data)) return;
    final channel = _rxChannelName(
      deviceId,
      usage,
      (data['channelName'] ?? data['ChannelName']) as String? ?? '',
    );
    if (channel.isNotEmpty) _currentChannelName = channel;
    // Don't record the APRS channel.
    if (channel == 'APRS') return;
    final transmit = (data['transmit'] ?? data['Transmit']) as bool? ?? false;
    final startMs = _readInt(data['startTime'] ?? data['StartTime']);
    final startTime = startMs != null
        ? DateTime.fromMillisecondsSinceEpoch(startMs)
        : DateTime.now();
    _startNewRecording(
      deviceId,
      startTime,
      channel,
      transmit,
      frequencyHz: _readInt(data['frequencyHz']) ?? 0,
    );
  }

  /// Captures outgoing voice (PTT / spoken text / Morse / DTMF) into a
  /// recording so transmitted audio is recorded alongside received audio. Both
  /// radios and EchoLink transmit via the TransmitVoicePCM stream, so this works
  /// uniformly for either.
  void _onTransmitVoicePcmRecord(int deviceId, String name, Object? data) {
    if (!_recordingEnabled || data is! Map) return;

    final bytes = data['data'] ?? data['Data'];
    final bool hold = (data['hold'] ?? data['Hold']) as bool? ?? true;

    if (bytes is! Uint8List) {
      // End-of-transmission marker (e.g. PTT released): finalize the run.
      if (!hold) _finalizeTransmitRecording();
      return;
    }

    // Start a fresh transmit recording if none is active, or the active one is
    // a received recording / for a different device (half-duplex, so it has
    // effectively ended).
    if (_recorder == null ||
        !_recordingIsTransmit ||
        _recordingDeviceId != deviceId) {
      var channel = _getSelectedVfoChannelName(deviceId);
      if (channel.isEmpty) channel = _currentChannelName;
      _startNewRecording(deviceId, DateTime.now(), channel, true);
    }

    final recorder = _recorder;
    if (recorder == null || !_recordingIsTransmit) return;

    final offset = _readInt(data['offset'] ?? data['Offset']) ?? 0;
    final length =
        _readInt(data['length'] ?? data['Length']) ?? (bytes.length - offset);
    if (length > 0) recorder.write(bytes, offset, length);

    // A one-shot blob (spoken text / Morse / DTMF) has no explicit end, so
    // finalize after a short silence. A held PTT keeps streaming and sends
    // hold:false on release, which finalizes immediately.
    _txRecordTimer?.cancel();
    if (!hold) {
      _finalizeTransmitRecording();
    } else {
      _txRecordTimer = Timer(
        const Duration(milliseconds: _txRecordEndMs),
        _finalizeTransmitRecording,
      );
    }
  }

  /// Finalizes the active transmit recording (if any).
  void _finalizeTransmitRecording() {
    _txRecordTimer?.cancel();
    _txRecordTimer = null;
    if (_recorder != null && _recordingIsTransmit) {
      _finalizeRecording();
    }
  }

  void _startNewRecording(
    int deviceId,
    DateTime startTime,
    String channel,
    bool transmit, {
    int frequencyHz = 0,
  }) {
    // Finalize any previous recording first.
    if (_recorder != null) _finalizeRecording();

    final dir = _recordingsDir;
    if (dir == null) {
      // Folder not resolved yet; trigger resolution and skip this clip.
      unawaited(_ensureRecordingsDir());
      return;
    }

    final filename = _recordingName(startTime, channel, frequencyHz);
    final fullPath = '${dir.path}${Platform.pathSeparator}$filename';
    final recorder = _recordingWriter.open(
      '$fullPath.${_recordingSequence++}.part',
      _recordingSampleRate,
    );

    _recorder = recorder;
    _recordingDeviceId = deviceId;
    _recordingStartTime = startTime;
    _recordingChannel = channel;
    _recordingFrequencyHz = frequencyHz;
    _recordingFilename = filename;
    _recordingIsTransmit = transmit;
  }

  void _finalizeRecording() {
    final recorder = _recorder;
    if (recorder == null) return;
    _txRecordTimer?.cancel();
    _txRecordTimer = null;
    _recorder = null;
    final filename = _recordingFilename;
    final channel = _recordingChannel;
    final frequencyHz = _recordingFrequencyHz;
    final startTime = _recordingStartTime;
    final isReceived = !_recordingIsTransmit;
    final deviceId = _recordingDeviceId;

    _recordingDeviceId = -1;
    _recordingFilename = '';
    _recordingChannel = '';
    _recordingFrequencyHz = 0;

    late final Future<void> completion;
    completion = _completeRecording(
      recorder,
      filename,
      channel,
      frequencyHz,
      startTime,
      isReceived,
      deviceId,
    ).whenComplete(() => _pendingRecordings.remove(completion));
    _pendingRecordings.add(completion);
    unawaited(completion);
  }

  Future<void> _completeRecording(
    WavClipRecorder recorder,
    String filename,
    String channel,
    int frequencyHz,
    DateTime startTime,
    bool isReceived,
    int deviceId,
  ) async {
    // 32000 Hz * 2 bytes/sample (16-bit mono) = 64000 bytes per second.
    final durationSeconds = recorder.dataBytes / 64000.0;
    final stagedPath = await recorder.close(discard: durationSeconds < 0.5);
    if (durationSeconds < 0.5) {
      _broker.logInfo('[CommsHandler] Discarded short recording: $filename');
      return;
    }
    if (stagedPath == null) return; // Failed clips must not enter history.

    final desired = _recordingName(startTime, channel, frequencyHz);
    await _queueRecordingMaintenance(() async {
      final staged = File(stagedPath);
      final savedName = await _publishRecording(staged, desired, filename);
      if (savedName == null) return;
      final durationInt = durationSeconds.round();
      final entry = DecodedTextEntry(
        text: null,
        channel: channel,
        time: startTime,
        isReceived: isReceived,
        encoding: VoiceTextEncodingType.recording,
        filename: savedName,
        duration: durationInt,
      );
      _decodedTextHistory.add(entry);
      _trimHistory();
      unawaited(_saveVoiceTextHistory());
      _dispatchDecodedTextHistory();
      _dispatchRecordingTextReady(
        deviceId,
        channel,
        startTime,
        isReceived,
        savedName,
        durationInt,
      );
      _broker.logInfo(
        '[CommsHandler] Completed recording: $savedName (${durationSeconds.toStringAsFixed(1)} sec)',
      );
      await _pruneRecordings();
    });
  }

  Future<String?> _publishRecording(
    File staged,
    String desired,
    String original,
  ) async {
    for (final name in [desired, if (original != desired) original]) {
      try {
        await staged.rename(
          '${staged.parent.path}${Platform.pathSeparator}$name',
        );
        return name;
      } on FileSystemException catch (error) {
        _broker.logError('[Recording] Failed to save $name: $error');
      }
    }
    await staged.delete();
    return null;
  }

  // Publishing a file and pruning its history use the same queue, so no
  // retention pass can see a WAV before its history entry has been added.
  Future<void> _queueRecordingMaintenance(Future<void> Function() work) {
    return _recordingMaintenance = _recordingMaintenance
        .then((_) => work())
        .onError<FileSystemException>((error, _) {
          _broker.logError('[Recording] Storage maintenance failed: $error');
        });
  }

  void _requestRecordingPrune() {
    if (RecordingStorage.limitMiB > 0) {
      unawaited(_queueRecordingMaintenance(_pruneRecordings));
    }
  }

  Future<void> _pruneRecordings() async {
    if (RecordingStorage.limitMiB <= 0) return;
    final dir = await _ensureRecordingsDir();
    if (dir == null) return;
    final removed = await RecordingStorage.prune(dir);
    if (removed.isEmpty) return;

    _decodedTextHistory.removeWhere(
      (entry) =>
          entry.encoding == VoiceTextEncodingType.recording &&
          removed.contains(entry.filename),
    );
    try {
      await AppDatabase.instance?.comms.deleteRecordings(removed);
    } on DatabaseException catch (error) {
      _broker.logError('[Recording] Failed to remove pruned history: $error');
    } finally {
      _dispatchDecodedTextHistory();
      _broker.dispatch(
        deviceId: 1,
        name: RecordingStorage.prunedEvent,
        data: removed.toList(growable: false),
        store: false,
      );
    }
  }

  void _dispatchRecordingTextReady(
    int deviceId,
    String channel,
    DateTime time,
    bool isReceived,
    String filename,
    int duration,
  ) {
    if (deviceId <= 0) return;
    _broker.dispatch(
      deviceId: deviceId,
      name: 'TextReady',
      data: <String, Object?>{
        'text': null,
        'channel': channel,
        'time': time.millisecondsSinceEpoch,
        'completed': true,
        'isReceived': isReceived,
        'encoding': _encodingToString(VoiceTextEncodingType.recording),
        'latitude': 0,
        'longitude': 0,
        'source': null,
        'destination': null,
        'filename': filename,
        'duration': duration,
      },
      store: false,
    );
  }

  String _recordingName(DateTime time, String channel, int frequencyHz) {
    final frequency = frequencyHz > 0
        ? '${(frequencyHz / 1000000).toStringAsFixed(6)}MHz'
        : '';
    final label = [
      if (channel.isNotEmpty || frequency.isEmpty) _sanitizeChannel(channel),
      if (frequency.isNotEmpty) frequency,
    ].join('_');
    return 'Recording_${_formatTimestamp(time)}_$label.wav';
  }

  String _sanitizeChannel(String channel) {
    if (channel.isEmpty) return 'Unknown';
    final sanitized = channel.replaceAll(RegExp(r'[^A-Za-z0-9_\-]'), '_');
    return sanitized.isEmpty ? 'Unknown' : sanitized;
  }

  String _formatTimestamp(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    final date =
        '${t.year.toString().padLeft(4, '0')}-${two(t.month)}-${two(t.day)}';
    final clock = '${two(t.hour)}-${two(t.minute)}-${two(t.second)}';
    return '${date}_$clock';
  }

  // ---------------------------------------------------------------------------
  // SSTV image reception
  // ---------------------------------------------------------------------------

  Future<Directory?> _ensureSstvImagesDir() async {
    if (_sstvImagesDir != null) return _sstvImagesDir;
    // The web build has no audio channel and no file-system access through
    // path_provider, so SSTV image reception is not supported there.
    if (kIsWeb) return null;
    try {
      final base = await getApplicationSupportDirectory();
      final dir = Directory(
        '${base.path}${Platform.pathSeparator}$_sstvFolderName',
      );
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      _sstvImagesDir = dir;
      return dir;
    } catch (e) {
      _broker.logError('[CommsHandler] Failed to resolve SSTV dir: $e');
      return null;
    }
  }

  /// Creates a fresh SSTV monitor and subscribes to its decoding events.
  void _initializeSstvMonitor() {
    _cleanupSstvMonitor();
    final monitor = SstvWorker(
      sampleRate: _sstvSampleRate,
      onError: (error, stack) {
        _broker.logError('[CommsHandler] SSTV receive error: $error\n$stack');
        if (_sstvDecoding) {
          _onSstvDecodingComplete(
            SstvDecodingComplete(
              modeName: 'SSTV (receive error)',
              width: 0,
              height: 0,
              image: null,
            ),
          );
        }
      },
    );
    void setContext() {
      final context = monitor.context!;
      _sstvDeviceId = context.deviceId;
      _sstvChannelMuted = context.muted;
      _currentChannelName = context.channelName;
    }

    _sstvStartedSub = monitor.onDecodingStarted.listen((event) {
      setContext();
      _onSstvDecodingStarted(event);
    });
    _sstvProgressSub = monitor.onDecodingProgress.listen((event) {
      setContext();
      _onSstvDecodingProgress(event);
    });
    _sstvCompleteSub = monitor.onDecodingComplete.listen((event) {
      setContext();
      _onSstvDecodingComplete(event);
    });
    _sstvMonitor = monitor;
    _broker.logInfo('[CommsHandler] SSTV monitor initialized');
  }

  /// Starts or stops the CW monitor as the "Decode Morse" setting changes.
  void _onMorseDecodeEnabledChanged(int deviceId, String name, Object? data) {
    if (_disposed) return;
    final enable = data is bool ? data : false;
    if (enable == (_cwMonitor != null)) return;
    if (enable) {
      _initializeCwMonitor();
    } else {
      _cleanupCwMonitor();
    }
  }

  void _initializeCwMonitor() {
    _cleanupCwMonitor();
    final monitor = CwMonitor(sampleRate: _cwSampleRate);
    _cwDecodedSub = monitor.onDecoded.listen(_onCwDecoded);
    _cwMonitor = monitor;
    _cwDeviceId = -1;
    _cwEmitDeviceId = -1;
    _broker.logInfo('[CommsHandler] CW (Morse) monitor initialized');
  }

  void _cleanupCwMonitor() {
    _cwDecodedSub?.cancel();
    _cwDecodedSub = null;
    _cwMonitor?.dispose();
    _cwMonitor = null;
    _cwDeviceId = -1;
    _cwEmitDeviceId = -1;
  }

  /// Records a decoded received CW transmission as an incoming Morse message.
  void _onCwDecoded(CwDecoded e) {
    if (_disposed) return;
    final text = e.text.trim();
    if (text.isEmpty) return;
    final deviceId = _cwEmitDeviceId > 0 ? _cwEmitDeviceId : _targetDeviceId;
    if (deviceId <= 0) return;
    _addDataPacketEntry(
      deviceId: deviceId,
      text: text,
      channel: _getVfoAChannelName(deviceId),
      time: DateTime.now(),
      encoding: VoiceTextEncodingType.morse,
      isReceived: true,
      wpm: e.wpm,
    );
  }

  void _initializeSarsatMonitor() {
    _cleanupSarsatMonitor();
    final monitor = SarsatMonitor(sampleRate: _sarsatSampleRate);
    _sarsatDecodedSub = monitor.onDecoded.listen(_onSarsatDecoded);
    _sarsatMonitor = monitor;
    _sarsatDeviceId = -1;
    _sarsatEmitDeviceId = -1;
    _broker.logInfo('[CommsHandler] SARSAT 406 monitor initialized');
  }

  void _cleanupSarsatMonitor() {
    _sarsatDecodedSub?.cancel();
    _sarsatDecodedSub = null;
    _sarsatMonitor?.dispose();
    _sarsatMonitor = null;
    _sarsatDeviceId = -1;
    _sarsatEmitDeviceId = -1;
  }

  void _initializeRadiosondeMonitor() {
    _cleanupRadiosondeMonitor();
    final monitor = RadiosondeWorker(
      sampleRate: _radiosondeSampleRate,
      onError: (error, stack) => _broker.logError(
        '[CommsHandler] Radiosonde receive error: $error\n$stack',
      ),
    );
    _radiosondeDecodedSub = monitor.onDecoded.listen((event) {
      _onRadiosondeDecoded(event.fix, event.deviceId, event.channelName);
    });
    _radiosondeMonitor = monitor;
    _radiosondeDeviceId = -1;
    _broker.logInfo('[CommsHandler] DFM radiosonde monitor initialized');
  }

  void _cleanupRadiosondeMonitor() {
    _radiosondeDecodedSub?.cancel();
    _radiosondeDecodedSub = null;
    _radiosondeMonitor?.dispose();
    _radiosondeMonitor = null;
    _radiosondeDeviceId = -1;
  }

  /// Coalescing window: repeated fixes for the same sonde within this window of
  /// the bubble's first fix are merged into that bubble.
  static const Duration _radiosondeCoalesceWindow = Duration(minutes: 2);

  /// Records a decoded DFM radiosonde fix in the received history, coalescing
  /// repeats for the same sonde within [_radiosondeCoalesceWindow] into a
  /// single bubble (bumping its count and refreshing its data/location but
  /// never its original time).
  void _onRadiosondeDecoded(RadiosondeFix f, int deviceId, String channel) {
    if (_disposed) return;
    if (deviceId <= 0) return;
    final now = DateTime.now();
    final sondeKey = f.id.isNotEmpty ? f.id : f.sondeType;

    // Find a recent bubble for the same sonde (entries are chronological).
    DecodedTextEntry? bubble;
    for (int i = _decodedTextHistory.length - 1; i >= 0; i--) {
      final e = _decodedTextHistory[i];
      if (now.difference(e.time) >= _radiosondeCoalesceWindow) break;
      if (e.encoding == VoiceTextEncodingType.radiosonde &&
          (e.radiosonde?.sondeId ?? '') == sondeKey) {
        bubble = e;
        break;
      }
    }

    final count = (bubble?.radiosonde?.count ?? 0) + 1;
    final details = RadiosondeDetails.fromFix(
      f,
      count: count,
      lastReceivedTime: now,
    );

    final label = f.sondeType.isNotEmpty ? f.sondeType : 'DFM';
    final idPart = f.id.isNotEmpty ? f.id : label;
    final parts = <String>[
      idPart,
      'lat: ${f.latitude.toStringAsFixed(5)}',
      'lon: ${f.longitude.toStringAsFixed(5)}',
      'alt: ${f.altitude.toStringAsFixed(0)} m',
    ];
    if (f.temperatureC != null) {
      parts.add('T: ${f.temperatureC!.toStringAsFixed(1)}\u00B0C');
    }
    final text = parts.join(', ');

    final DateTime bubbleTime;
    if (bubble != null) {
      bubbleTime = bubble.time;
      bubble.text = text;
      bubble.radiosonde = details;
      bubble.latitude = f.latitude;
      bubble.longitude = f.longitude;
      _broker.logInfo('[CommsHandler] DFM radiosonde x$count: $sondeKey');
    } else {
      bubbleTime = now;
      final entry = DecodedTextEntry(
        text: text,
        channel: channel,
        time: now,
        isReceived: true,
        encoding: VoiceTextEncodingType.radiosonde,
        latitude: f.latitude,
        longitude: f.longitude,
        radiosonde: details,
      );
      _decodedTextHistory.add(entry);
      _trimHistory();
      _broker.logInfo('[CommsHandler] DFM radiosonde decode: $text');
    }
    unawaited(_saveVoiceTextHistory());
    _dispatchDecodedTextHistory();

    _broker.dispatch(
      deviceId: deviceId,
      name: 'TextReady',
      data: <String, Object?>{
        'text': text,
        'channel': channel,
        'time': bubbleTime.millisecondsSinceEpoch,
        'completed': true,
        'isReceived': true,
        'encoding': _encodingToString(VoiceTextEncodingType.radiosonde),
        'latitude': f.latitude,
        'longitude': f.longitude,
        'source': null,
        'destination': null,
        'filename': null,
        'duration': 0,
        'wpm': null,
        'keyType': null,
        'radiosonde': details.toJson(),
        'updateKey':
            'radiosonde_${sondeKey}_${bubbleTime.millisecondsSinceEpoch}',
      },
      store: false,
    );
  }

  /// Coalescing window: repeated beacons with the same ID within this window of
  /// the bubble's first beacon are merged into that bubble.
  static const Duration _sarsatCoalesceWindow = Duration(minutes: 1);

  /// Records a decoded 406 MHz distress beacon in the received history,
  /// coalescing repeats of the same beacon ID within [_sarsatCoalesceWindow]
  /// into a single bubble (bumping its count and refreshing its data/location
  /// but never its original time).
  void _onSarsatDecoded(Sarsat1gFrame f) {
    if (_disposed) return;
    final deviceId = _sarsatEmitDeviceId > 0
        ? _sarsatEmitDeviceId
        : _targetDeviceId;
    if (deviceId <= 0) return;
    final now = DateTime.now();
    final countryName = sarsatCountryName(f.countryCode);
    final channel = _getVfoAChannelName(deviceId);

    // Find a recent bubble for the same beacon ID (entries are chronological,
    // so stop once we pass the window).
    DecodedTextEntry? bubble;
    for (int i = _decodedTextHistory.length - 1; i >= 0; i--) {
      final e = _decodedTextHistory[i];
      if (now.difference(e.time) >= _sarsatCoalesceWindow) break;
      if (e.encoding == VoiceTextEncodingType.sarsat &&
          e.sarsat?.hexId == f.hexId) {
        bubble = e;
        break;
      }
    }

    final count = (bubble?.sarsat?.count ?? 0) + 1;

    // Effective location: prefer this beacon's fix, else retain the bubble's.
    double? lat = f.latitude;
    double? lon = f.longitude;
    if (lat == null &&
        bubble != null &&
        (bubble.latitude != 0 || bubble.longitude != 0)) {
      lat = bubble.latitude;
      lon = bubble.longitude;
    }

    final details = Sarsat1gDetails.fromFrame(
      f,
      countryName: countryName,
      count: count,
      lastReceivedTime: now,
      latitude: lat,
      longitude: lon,
    );
    final parts = <String>[
      'ID: ${f.hexId}',
      countryName != null
          ? '$countryName (${f.countryCode})'
          : '${f.countryCode}',
      f.protocolName,
    ];
    if (f.isTest) parts.add('Self-test');
    final text = parts.join(', ');

    final DateTime bubbleTime;
    if (bubble != null) {
      // Update in place; keep the original (first-beacon) time.
      bubbleTime = bubble.time;
      bubble.text = text;
      bubble.sarsat = details;
      bubble.latitude = lat ?? 0;
      bubble.longitude = lon ?? 0;
      _broker.logInfo('[CommsHandler] SARSAT 406 x$count: ${f.hexId}');
    } else {
      bubbleTime = now;
      final entry = DecodedTextEntry(
        text: text,
        channel: channel,
        time: now,
        isReceived: true,
        encoding: VoiceTextEncodingType.sarsat,
        latitude: lat ?? 0,
        longitude: lon ?? 0,
        sarsat: details,
      );
      _decodedTextHistory.add(entry);
      _trimHistory();
      _broker.logInfo('[CommsHandler] SARSAT 406 decode: $text');
    }
    unawaited(_saveVoiceTextHistory());
    _dispatchDecodedTextHistory();

    // TextReady with a stable updateKey so the Comms tab appends-or-replaces
    // the bubble rather than adding a new one on each repeat.
    _broker.dispatch(
      deviceId: deviceId,
      name: 'TextReady',
      data: <String, Object?>{
        'text': text,
        'channel': channel,
        'time': bubbleTime.millisecondsSinceEpoch,
        'completed': true,
        'isReceived': true,
        'encoding': _encodingToString(VoiceTextEncodingType.sarsat),
        'latitude': lat ?? 0,
        'longitude': lon ?? 0,
        'source': null,
        'destination': null,
        'filename': null,
        'duration': 0,
        'wpm': null,
        'keyType': null,
        'sarsat': details.toJson(),
        'updateKey': 'sarsat_${f.hexId}_${bubbleTime.millisecondsSinceEpoch}',
      },
      store: false,
    );
  }

  /// Cancels the SSTV monitor subscriptions and disposes the monitor.
  void _cleanupSstvMonitor() {
    _sstvStartedSub?.cancel();
    _sstvProgressSub?.cancel();
    _sstvCompleteSub?.cancel();
    _sstvStartedSub = null;
    _sstvProgressSub = null;
    _sstvCompleteSub = null;
    _sstvMonitor?.dispose();
    _sstvMonitor = null;
    _sstvDecoding = false;
    _sstvAutoMuted = false;
    _sstvChannelMuted = false;
    _currentSstvEntry = null;
    _sstvFilename = null;
    _sstvImageSaved = false;
    _sstvPartialSaveInFlight = false;
    _lastSstvPartialSave = DateTime.fromMillisecondsSinceEpoch(0);
  }

  /// Called when the monitor detects the start of an SSTV image.
  void _onSstvDecodingStarted(SstvDecodingStarted e) {
    _broker.logInfo(
      '[CommsHandler] SSTV decoding started: ${e.modeName} (${e.width}x${e.height})',
    );
    _sstvDecoding = true;
    _sstvStartTime = DateTime.now();
    _sstvFilename =
        'SSTV_${_formatTimestamp(_sstvStartTime)}_${_sanitizeChannel(e.modeName)}.png';
    _sstvImageSaved = false;
    _lastSstvPartialSave = DateTime.fromMillisecondsSinceEpoch(0);

    // Stop any in-progress speech-to-text so it doesn't transcribe the SSTV
    // tones and compete for CPU with the image decoder during reception.
    _abortSttForSstv();

    // Auto-mute the radio so the user doesn't hear the raw SSTV tones. If the
    // channel is already muted — either by the user (device Mute) or because the
    // channel itself is flagged as muted — the audio is already silenced, so the
    // auto-mute is unnecessary. Leave the mute state untouched and don't flag an
    // auto-mute (so the UI won't show a redundant "Audio is muted." banner).
    if (_sstvDeviceId > 0) {
      final alreadyMuted =
          (_broker.getValue<bool>(_sstvDeviceId, 'Mute', false) ?? false) ||
          _sstvChannelMuted;
      if (!alreadyMuted) {
        _sstvAutoMuted = true;
        _broker.dispatch(
          deviceId: _sstvDeviceId,
          name: 'SetMute',
          data: true,
          store: false,
        );
      } else {
        _sstvAutoMuted = false;
      }
      _broker.dispatch(
        deviceId: _sstvDeviceId,
        name: 'SstvAutoMute',
        data: _sstvAutoMuted,
        store: true,
      );
    }

    final channelName = _currentChannelName;
    _currentSstvEntry = DecodedTextEntry(
      text: 'Receiving ${e.modeName}...',
      channel: channelName,
      time: _sstvStartTime,
      isReceived: true,
      encoding: VoiceTextEncodingType.picture,
    );

    // Dispatch a partial TextReady so the UI shows the in-progress entry.
    _dispatchSstvTextReady(
      'Receiving ${e.modeName}...',
      channelName,
      _sstvStartTime,
      false,
    );
  }

  /// Called when the monitor has decoded more scan lines (progress update).
  void _onSstvDecodingProgress(SstvDecodingProgress e) {
    final progressText =
        'Receiving ${e.modeName}... ${e.percentComplete.toStringAsFixed(0)}%';
    _currentSstvEntry?.text = progressText;

    // Periodically save the partial image so it can be shown in the bubble as
    // it is received. Saving on every scan line would be too costly, so the
    // saves are throttled; text-only updates are dispatched in between.
    final now = DateTime.now();
    final due = now.difference(_lastSstvPartialSave).inMilliseconds >= 600;
    if (due && !_sstvPartialSaveInFlight) {
      _lastSstvPartialSave = now;
      _sstvPartialSaveTask = _saveSstvPartialImage(progressText);
      unawaited(_sstvPartialSaveTask);
    } else {
      _dispatchSstvTextReady(
        progressText,
        _currentChannelName,
        _sstvStartTime,
        false,
        filename: _sstvImageSaved ? _sstvFilename : null,
      );
    }
  }

  /// Encodes and saves the partial SSTV image decoded so far, then notifies the
  /// UI so the in-progress picture updates in its chat bubble.
  Future<void> _saveSstvPartialImage(String progressText) async {
    _sstvPartialSaveInFlight = true;
    try {
      final monitor = _sstvMonitor;
      final filename = _sstvFilename;
      final entry = _currentSstvEntry;
      final deviceId = _sstvDeviceId;
      final channel = _currentChannelName;
      final time = _sstvStartTime;
      if (monitor == null || filename == null) return;
      final partial = monitor.getPartialImage();
      if (partial == null) return;
      final dir = await _ensureSstvImagesDir();
      if (dir == null) return;
      final pngBytes = await _encodeSstvPng(partial);
      if (pngBytes == null) return;
      if (_disposed || !_sstvDecoding || !identical(entry, _currentSstvEntry)) {
        return;
      }
      final fullPath = '${dir.path}${Platform.pathSeparator}$filename';
      await File(fullPath).writeAsBytes(pngBytes, flush: true);
      if (_disposed || !_sstvDecoding || !identical(entry, _currentSstvEntry)) {
        return;
      }
      _sstvImageSaved = true;
      _dispatchSstvTextReady(
        progressText,
        channel,
        time,
        false,
        filename: filename,
        imageUpdated: true,
        deviceId: deviceId,
      );
    } catch (e) {
      _broker.logError('[CommsHandler] Error saving partial SSTV image: $e');
    } finally {
      _sstvPartialSaveInFlight = false;
    }
  }

  /// Called when the monitor has completed decoding an image.
  void _onSstvDecodingComplete(SstvDecodingComplete e) {
    unawaited(_handleSstvComplete(e.modeName, e.image, e.signalReport));
  }

  /// Saves a decoded SSTV image to disk and records it in the text history.
  Future<void> _handleSstvComplete(
    String modeName,
    SstvImage? image,
    SstvSignalReport? signalReport,
  ) async {
    final deviceId = _sstvDeviceId;
    final entry = _currentSstvEntry;
    _currentSstvEntry = null;
    final partialSave = _sstvPartialSaveTask;
    _broker.logInfo(
      '[CommsHandler] SSTV image decoded: $modeName (${image?.width ?? 0}x${image?.height ?? 0})',
    );
    _sstvDecoding = false;

    // Restore the mute state if we auto-muted for SSTV reception.
    if (_sstvAutoMuted && _sstvDeviceId > 0) {
      _broker.dispatch(
        deviceId: _sstvDeviceId,
        name: 'SetMute',
        data: false,
        store: false,
      );
    }
    if (_sstvDeviceId > 0) {
      _broker.dispatch(
        deviceId: _sstvDeviceId,
        name: 'SstvAutoMute',
        data: false,
        store: true,
      );
    }
    _sstvAutoMuted = false;

    if (image == null) {
      _dispatchSstvTextReady(
        '$modeName - Reception failed',
        _currentChannelName,
        _sstvStartTime,
        true,
      );
      return;
    }

    final now = _sstvStartTime;
    final channelName = _currentChannelName;
    final safeMode = _sanitizeChannel(modeName);
    final filename =
        _sstvFilename ?? 'SSTV_${_formatTimestamp(now)}_$safeMode.png';

    try {
      await partialSave;
      if (_disposed) return;
      final dir = await _ensureSstvImagesDir();
      if (dir == null) {
        return;
      }
      final pngBytes = await _encodeSstvPng(image);
      if (pngBytes == null) {
        _broker.logError('[CommsHandler] Failed to encode SSTV image');
        return;
      }
      final fullPath = '${dir.path}${Platform.pathSeparator}$filename';
      await File(fullPath).writeAsBytes(pngBytes, flush: true);
      _broker.logInfo('[CommsHandler] SSTV image saved: $filename');

      // Finalize the partial entry (or create one) in the text history.
      if (entry != null) {
        entry.text = modeName;
        entry.filename = filename;
        entry.sstvSignalReport = signalReport;
        _decodedTextHistory.add(entry);
      } else {
        _decodedTextHistory.add(
          DecodedTextEntry(
            text: modeName,
            channel: channelName,
            time: now,
            isReceived: true,
            encoding: VoiceTextEncodingType.picture,
            filename: filename,
            sstvSignalReport: signalReport,
          ),
        );
      }
      _trimHistory();
      unawaited(_saveVoiceTextHistory());
      _dispatchDecodedTextHistory();

      _dispatchSstvTextReady(
        modeName,
        channelName,
        now,
        true,
        filename: filename,
        imageUpdated: true,
        deviceId: deviceId,
        signalReport: signalReport,
      );
    } catch (e) {
      _broker.logError('[CommsHandler] Error saving SSTV image: $e');
    }
  }

  /// Dispatches a TextReady event for an SSTV picture to the radio device that
  /// is currently being decoded. Mirrors [_dispatchRecordingTextReady] so the
  /// voice tab shows the entry regardless of the voice-handler enable state.
  void _dispatchSstvTextReady(
    String? text,
    String? channel,
    DateTime time,
    bool completed, {
    String? filename,
    bool imageUpdated = false,
    int? deviceId,
    SstvSignalReport? signalReport,
  }) {
    final targetDeviceId = deviceId ?? _sstvDeviceId;
    if (_disposed || targetDeviceId <= 0) return;
    _broker.dispatch(
      deviceId: targetDeviceId,
      name: 'TextReady',
      data: <String, Object?>{
        'text': text,
        'channel': channel,
        'time': time.millisecondsSinceEpoch,
        'completed': completed,
        'isReceived': true,
        'encoding': _encodingToString(VoiceTextEncodingType.picture),
        'latitude': 0,
        'longitude': 0,
        'source': null,
        'destination': null,
        'filename': filename,
        'duration': 0,
        'imageUpdated': imageUpdated,
        'sstvSignalReport': signalReport?.toJson(),
      },
      store: false,
    );
  }

  /// Handles the `PictureTransmitted` command to record an SSTV picture
  /// transmission in history. Expected data: `{ modeName, filename }`.
  ///
  /// Dispatches a TextReady event directly to the transmitting device so the
  /// voice tab shows the sent picture regardless of the enable state, mirroring
  /// [_dispatchSstvTextReady] on the receive side.
  void _onPictureTransmitted(int deviceId, String name, Object? data) {
    if (data is! Map) return;
    try {
      final modeName =
          (data['modeName'] ?? data['ModeName']) as String? ?? 'SSTV';
      final filename = (data['filename'] ?? data['Filename']) as String? ?? '';
      if (filename.isEmpty) {
        _broker.logError(
          '[CommsHandler] PictureTransmitted: Filename is empty',
        );
        return;
      }

      final now = DateTime.now();
      final channel = _currentChannelName;

      _broker.logInfo(
        '[CommsHandler] SSTV picture transmitted on device $deviceId: '
        '$modeName, file: $filename',
      );

      final entry = DecodedTextEntry(
        text: modeName,
        channel: channel,
        time: now,
        isReceived: false,
        encoding: VoiceTextEncodingType.picture,
        filename: filename,
      );
      _decodedTextHistory.add(entry);
      _trimHistory();
      unawaited(_saveVoiceTextHistory());
      _dispatchDecodedTextHistory();

      if (deviceId > 0) {
        _broker.dispatch(
          deviceId: deviceId,
          name: 'TextReady',
          data: <String, Object?>{
            'text': modeName,
            'channel': channel,
            'time': now.millisecondsSinceEpoch,
            'completed': true,
            'isReceived': false,
            'encoding': _encodingToString(VoiceTextEncodingType.picture),
            'latitude': 0,
            'longitude': 0,
            'source': null,
            'destination': null,
            'filename': filename,
            'duration': 0,
          },
          store: false,
        );
      }
    } catch (e) {
      _broker.logError('[CommsHandler] Error in _onPictureTransmitted: $e');
    }
  }

  Future<Uint8List?> _encodeSstvPng(SstvImage image) async {
    final w = image.width;
    final h = image.height;
    if (w <= 0 || h <= 0) return null;
    final px = image.pixels;
    final count = w * h;
    final rgba = Uint8List(count * 4);
    for (int i = 0; i < count; i++) {
      final p = i < px.length ? px[i] : 0xFF000000;
      final o = i * 4;
      rgba[o] = (p >> 16) & 0xff; // R
      rgba[o + 1] = (p >> 8) & 0xff; // G
      rgba[o + 2] = p & 0xff; // B
      rgba[o + 3] = (p >> 24) & 0xff; // A
    }
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      rgba,
      w,
      h,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    final uiImage = await completer.future;
    final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
    uiImage.dispose();
    return byteData?.buffer.asUint8List();
  }

  // ---------------------------------------------------------------------------
  // Decoded text history
  // ---------------------------------------------------------------------------

  /// Adds a transmitted entry to history and dispatches a TextReady event.
  void addTransmittedTextToHistory(
    String? text,
    String? channel,
    VoiceTextEncodingType encoding, {
    String? source,
    String? destination,
    String? filename,
    double latitude = 0,
    double longitude = 0,
  }) {
    final entry = DecodedTextEntry(
      text: text,
      channel: channel,
      time: DateTime.now(),
      isReceived: false,
      encoding: encoding,
      source: source,
      destination: destination,
      filename: filename,
      latitude: latitude,
      longitude: longitude,
    );
    _decodedTextHistory.add(entry);
    _trimHistory();
    unawaited(_saveVoiceTextHistory());
    _dispatchTextReady(
      text,
      channel,
      entry.time,
      true,
      isReceived: false,
      encoding: encoding,
      latitude: latitude,
      longitude: longitude,
      source: source,
      destination: destination,
      filename: filename,
    );
  }

  /// Updates the decoded text history with new (possibly in-progress) text.
  void updateDecodedTextHistory(
    String? text,
    String? channel,
    DateTime time,
    bool completed,
    bool isReceived,
    VoiceTextEncodingType encoding,
  ) {
    if (!completed) {
      // In-progress text: update or create the current entry.
      final entry = _currentEntry ?? DecodedTextEntry();
      entry.text = text;
      entry.channel = channel;
      entry.time = time;
      entry.isReceived = isReceived;
      entry.encoding = encoding;
      _currentEntry = entry;
      _dispatchCurrentEntry();
    } else {
      // Completed text: finalize the entry.
      final entry = _currentEntry ?? DecodedTextEntry();
      entry.text = text;
      entry.channel = channel;
      entry.time = time;
      entry.isReceived = isReceived;
      entry.encoding = encoding;
      _decodedTextHistory.add(entry);
      _currentEntry = null;
      _trimHistory();
      unawaited(_saveVoiceTextHistory());
      _dispatchCurrentEntry();
    }

    _dispatchTextReady(
      text,
      channel,
      time,
      completed,
      isReceived: isReceived,
      encoding: encoding,
    );
  }

  void _trimHistory() {
    while (_decodedTextHistory.length > _maxHistorySize) {
      _decodedTextHistory.removeAt(0);
    }
  }

  void _onClearVoiceText(int deviceId, String name, Object? data) {
    unawaited(_sttEngine?.resetSegment());
    for (final segment in _sttSegments.values) {
      if (!segment.done.isCompleted) segment.done.complete();
    }
    _sttSegments.clear();
    _sttSegmentActive = false;
    _decodedTextHistory.clear();
    _currentEntry = null;
    _historyDirty = false;
    _saveHistoryTimer?.cancel();
    _saveHistoryTimer = null;
    final dao = AppDatabase.instance?.comms;
    if (dao != null) unawaited(dao.clear());
    _dispatchDecodedTextHistory();
    _dispatchCurrentEntry();
    _broker.dispatch(
      deviceId: 1,
      name: 'VoiceTextCleared',
      data: null,
      store: false,
    );
    _broker.logInfo('[CommsHandler] Decoded text history cleared');
  }

  /// Removes APRS-channel messages from the history, in memory and in the
  /// database: every one for `ClearAprsPackets`, or only those of the
  /// conversation `data['peer']` for [clearAprsConversationEvent].
  void _onClearAprsMessages(int deviceId, String name, Object? data) {
    if (_disposed) return;
    bool Function(DecodedTextEntry entry)? inConversation;
    if (name == clearAprsConversationEvent) {
      final peer = data is Map ? data['peer']?.toString() : null;
      if (peer == null || peer.isEmpty) return;
      final local = AprsLocalStation.fromSettings(
        _broker.getValue<String>(0, 'CallSign', '') ?? '',
        _broker.getValue<int>(0, 'StationId', 0) ?? 0,
      );
      inConversation = (e) =>
          aprsConversationPeer(
            sender: e.source ?? '',
            addressee: e.destination ?? '',
            text: e.text ?? '',
            outgoing: !e.isReceived,
            local: local,
          ) ==
          peer;
    }
    final before = _decodedTextHistory.length;
    _decodedTextHistory.removeWhere(
      (e) =>
          e.encoding == VoiceTextEncodingType.aprs &&
          (e.channel == 'APRS' || e.channel == 'APRS-IS') &&
          (inConversation == null || inConversation(e)),
    );
    final dao = AppDatabase.instance?.comms;
    if (dao != null) {
      unawaited(
        dao.deleteAprsMessages(where: inConversation).catchError((Object e) {
          _broker.logError('[CommsHandler] Failed to delete APRS history: $e');
          return 0;
        }),
      );
    }
    if (_decodedTextHistory.length != before) _dispatchDecodedTextHistory();
  }

  // ---------------------------------------------------------------------------
  // Received data-packet decoding (UniqueDataFrame)
  // ---------------------------------------------------------------------------

  void _onAprsMessageReceived(int deviceId, String name, Object? data) {
    if (_disposed || data is! Map) return;
    // APRSSat frames are already added (with the satellite label) by
    // _onUniqueDataFrame.
    if (_satelliteLockUsage(deviceId) == kAprsSatLockUsage) return;
    final text = data['text'] as String? ?? '';
    if (text.isEmpty) return;
    final rawTime = data['time'];
    _addDataPacketEntry(
      deviceId: deviceId,
      text: text,
      channel: data['channel'] as String? ?? 'APRS',
      time: rawTime is int
          ? DateTime.fromMillisecondsSinceEpoch(rawTime)
          : DateTime.now(),
      encoding: VoiceTextEncodingType.aprs,
      source: data['source'] as String?,
      destination: data['destination'] as String?,
      latitude: asDouble(data['latitude']),
      longitude: asDouble(data['longitude']),
      notify: (data['suppressNotification'] as bool?) != true,
    );
  }

  /// Handles incoming UniqueDataFrame events and processes unassigned data
  /// packets that did NOT arrive on the APRS channel. Mirrors the C#
  /// `OnUniqueDataFrame`: decodes BSS / Ident / APRS / AX.25 packets and adds
  /// them to the decoded-text history.
  void _onUniqueDataFrame(int deviceId, String name, Object? data) {
    if (_disposed) return;
    if (data is! TncDataFragment) return;
    final frame = data;

    // Only process unassigned frames, or any frame while tracking a satellite.
    // 'Satellite' mode does not tag frames, so also consult the lock state.
    final usage = (frame.usage != null && frame.usage!.isNotEmpty)
        ? frame.usage
        : _satelliteLockUsage(deviceId);
    final satellite = _isSatelliteUsage(usage);
    if (usage != null && !satellite) return;

    // Skip frames from the APRS channel (handled by the APRS handler).
    if (!satellite && frame.channelName == 'APRS') return;
    final channel = _rxChannelName(deviceId, usage, frame.channelName);

    // Try to decode the frame as a BSS packet first.
    final bssPacket = BSSPacket.decode(frame.data);
    if (bssPacket != null) {
      // Only add to history if this is an incoming BSS packet. Outgoing BSS
      // packets are already recorded by the send path.
      if (!frame.incoming) return;

      var encoding = VoiceTextEncodingType.bss;
      var message = bssPacket.message ?? '';
      final callsign = bssPacket.callsign ?? '';
      final locationRequest = bssPacket.locationRequest ?? '';
      final callRequest = bssPacket.callRequest ?? '';
      final location = BSSLocation.decode(bssPacket.location);

      // Don't create an entry if there is no message and no callsign.
      if (message.isEmpty && callsign.isEmpty) return;

      if (message.isEmpty && locationRequest.isNotEmpty) {
        message = 'Location request: $locationRequest';
      } else if (message.isEmpty && callRequest.isNotEmpty) {
        message = 'Call request: $callRequest';
      } else if (message.isEmpty && callsign.isNotEmpty) {
        encoding = VoiceTextEncodingType.ident;
        message = '';
      }

      if (message.isNotEmpty || encoding == VoiceTextEncodingType.ident) {
        _addDataPacketEntry(
          deviceId: deviceId,
          text: message,
          channel: channel,
          time: frame.time,
          encoding: encoding,
          source: bssPacket.callsign,
          destination: bssPacket.destination,
          latitude: location?.latitude ?? 0,
          longitude: location?.longitude ?? 0,
        );
      }
      return;
    }

    // Decode the frame as AX.25.
    final ax25Packet = AX25Packet.decode(frame);
    if (ax25Packet == null) return;
    // PACSAT pieces belong to the transfer card, not one binary chat per piece.
    if (ax25Packet.pid == 0xbb || ax25Packet.pid == 0xbd) return;

    // Only process U_FRAME_UI or U_FRAME (unnumbered information frames).
    if (ax25Packet.type != FrameType.uFrameUi &&
        ax25Packet.type != FrameType.uFrame) {
      return;
    }

    // Extract source and destination from the AX.25 packet.
    if (ax25Packet.addresses.length < 2) return;
    final destination = ax25Packet.addresses[0].callSignWithId;
    final source = ax25Packet.addresses[1].callSignWithId;

    // Try to interpret the AX.25 packet as an APRS packet.
    final aprsPacket = AprsPacket.parse(ax25Packet);
    if (aprsPacket != null) {
      final latitude = aprsPacket.position.coordinateSet.latitude.value;
      final longitude = aprsPacket.position.coordinateSet.longitude.value;

      if (aprsPacket.comment.isNotEmpty) {
        _addDataPacketEntry(
          deviceId: deviceId,
          text: aprsPacket.comment,
          channel: channel,
          time: frame.time,
          encoding: VoiceTextEncodingType.aprs,
          source: source,
          destination: null,
          latitude: latitude,
          longitude: longitude,
        );
        return;
      }

      if (aprsPacket.messageData.msgText.isNotEmpty) {
        _addDataPacketEntry(
          deviceId: deviceId,
          text: aprsPacket.messageData.msgText,
          channel: channel,
          time: frame.time,
          encoding: VoiceTextEncodingType.aprs,
          source: source,
          destination: aprsPacket.messageData.addressee,
          latitude: latitude,
          longitude: longitude,
        );
        return;
      }
    }

    // Fall back to a raw AX.25 entry.
    var messageText = ax25Packet.dataStr ?? '';
    final rawData = ax25Packet.data;
    if (messageText.isEmpty && rawData != null && rawData.isNotEmpty) {
      try {
        messageText = ascii.decode(rawData, allowInvalid: false);
      } catch (_) {
        messageText = '[Binary data]';
      }
    }

    _addDataPacketEntry(
      deviceId: deviceId,
      text: messageText,
      channel: channel,
      time: frame.time,
      encoding: VoiceTextEncodingType.ax25,
      source: source,
      destination: destination,
    );
  }

  /// Adds a data-packet entry (received or transmitted) to history, persists
  /// it and dispatches both the updated history and a TextReady event to the
  /// given radio [deviceId].
  void _addDataPacketEntry({
    required int deviceId,
    required String? text,
    required String channel,
    required DateTime time,
    required VoiceTextEncodingType encoding,
    bool isReceived = true,
    String? source,
    String? destination,
    double latitude = 0,
    double longitude = 0,
    int? wpm,
    String? keyType,
    Sarsat1gDetails? sarsat,
    bool notify = true,
  }) {
    final entry = DecodedTextEntry(
      text: text,
      channel: channel,
      time: time,
      isReceived: isReceived,
      encoding: encoding,
      source: source,
      destination: destination,
      latitude: latitude,
      longitude: longitude,
      wpm: wpm,
      keyType: keyType,
      sarsat: sarsat,
    );
    _decodedTextHistory.add(entry);
    _trimHistory();
    unawaited(_saveVoiceTextHistory());
    _dispatchDecodedTextHistory();

    if (notify) {
      _notifyIncomingChatMessage(
        isReceived: isReceived,
        text: text,
        source: source,
        destination: destination,
      );
    }

    // Dispatch a TextReady event for the radio device. Unlike
    // _dispatchTextReady (which targets the enabled voice device), data
    // packets are surfaced regardless of whether the voice handler is enabled,
    // mirroring how recordings dispatch to their own device.
    if (deviceId <= 0) return;
    _broker.dispatch(
      deviceId: deviceId,
      name: 'TextReady',
      data: <String, Object?>{
        'text': text,
        'channel': channel,
        'time': time.millisecondsSinceEpoch,
        'completed': true,
        'isReceived': isReceived,
        'encoding': _encodingToString(encoding),
        'latitude': latitude,
        'longitude': longitude,
        'source': source,
        'destination': destination,
        'filename': null,
        'duration': 0,
        'wpm': wpm,
        'keyType': keyType,
        'sarsat': sarsat?.toJson(),
      },
      store: false,
    );
  }

  /// Raises a system notification for a received data-packet (chat) message
  /// that is directed to our station. [NotificationService] suppresses the
  /// pop-up while the app is in the foreground. Broadcast messages (no
  /// destination) are ignored so only messages addressed to us notify.
  void _notifyIncomingChatMessage({
    required bool isReceived,
    required String? text,
    required String? source,
    required String? destination,
  }) {
    if (!isReceived) return;
    final body = text?.trim() ?? '';
    if (body.isEmpty) return;
    final dest = destination?.trim() ?? '';
    if (dest.isEmpty) return;

    final callsign = _broker.getValue<String>(0, 'CallSign', '') ?? '';
    if (callsign.isEmpty) return;
    final stationId = _broker.getValue<int>(0, 'StationId', 0) ?? 0;
    final fullCallsign = stationId == 0 ? callsign : '$callsign-$stationId';

    final destLower = dest.toLowerCase();
    final destBase = destLower.split('-').first;
    final callBase = callsign.toLowerCase().split('-').first;
    final isForUs =
        destLower == fullCallsign.toLowerCase() ||
        destLower == callsign.toLowerCase() ||
        destBase == callBase;
    if (!isForUs) return;

    final from = source?.trim() ?? '';
    NotificationService.instance.showMessage(
      title: from.isNotEmpty ? 'Message from $from' : 'New message',
      body: body,
      payload: 'comms',
    );
  }

  // ---------------------------------------------------------------------------
  // EchoLink text chat
  // ---------------------------------------------------------------------------

  /// Records an EchoLink text-chat message (sent or received) in the decoded
  /// text history so it persists across restarts, and surfaces it to the Comms
  /// tab. The actual send is performed by the EchoLink manager; this only owns
  /// the history entry.
  void _onEchoLinkChat(int deviceId, String name, Object? data) {
    if (_disposed) return;
    if (data is! Map) return;
    final text = (data['text'] as String?)?.trim() ?? '';
    if (text.isEmpty) return;
    _addDataPacketEntry(
      deviceId: echoLinkDeviceId,
      text: text,
      channel: '',
      time: DateTime.now(),
      encoding: VoiceTextEncodingType.echolink,
      isReceived: data['isReceived'] as bool? ?? true,
      source: data['source'] as String?,
    );
  }

  // ---------------------------------------------------------------------------
  // AllStarLink text messages
  // ---------------------------------------------------------------------------

  /// Records an AllStarLink text message (received) in the decoded text history
  /// so it persists across restarts, and surfaces it to the Comms tab. The
  /// message is delivered by the AllStar manager from IAX2 text frames; this
  /// only owns the history entry.
  void _onAllStarChat(int deviceId, String name, Object? data) {
    if (_disposed) return;
    if (data is! Map) return;
    final text = (data['text'] as String?)?.trim() ?? '';
    if (text.isEmpty) return;
    _addDataPacketEntry(
      deviceId: allStarDeviceId,
      text: text,
      channel: '',
      time: DateTime.now(),
      encoding: VoiceTextEncodingType.allStarLink,
      isReceived: data['isReceived'] as bool? ?? true,
      source: data['source'] as String?,
    );
  }

  // ---------------------------------------------------------------------------
  // Chat (BSS) transmit
  // ---------------------------------------------------------------------------

  /// Handles the Chat command to transmit a BSS chat message on VFO A. Mirrors
  /// the C# `OnChat`. Dispatched on device 1 (uses the voice-enabled radio) or
  /// directly on a radio device (100+) which is used as-is.
  void _onChat(int deviceId, String name, Object? data) {
    if (_disposed) return;
    if (data is! String) return;
    // EchoLink (device 200) has its own text-chat path handled by the EchoLink
    // manager; do not also send it as a radio BSS packet.
    if (deviceId == echoLinkDeviceId) return;
    // AllStarLink (device 202) is an internet pseudo-radio with no BSS path.
    if (deviceId == allStarDeviceId) return;
    // The SDR radio is receive-only and has no BSS transmit path.
    if (deviceId == sdrRadioDeviceId) {
      _broker.logError('[CommsHandler] The SDR radio is receive-only');
      return;
    }
    final message = data;
    // Validate message length (must be between 1 and 254 characters).
    if (message.isEmpty || message.length >= 255) {
      _broker.logError(
        '[CommsHandler] Cannot send chat: message length must be between 1 '
        'and 254 characters (got ${message.length})',
      );
      return;
    }

    // Determine the target radio device for transmission.
    int transmitDeviceId;
    if (deviceId == 1) {
      transmitDeviceId = _targetDeviceId;
      if (transmitDeviceId <= 0) {
        _broker.logError('[CommsHandler] Cannot send chat: no radio selected');
        return;
      }
    } else if (deviceId >= 100) {
      transmitDeviceId = deviceId;
    } else {
      return;
    }
    if (transmitDeviceId == sdrRadioDeviceId) {
      _broker.logError('[CommsHandler] The SDR radio is receive-only');
      return;
    }

    // Resolve our callsign from settings (device 0).
    final callsign = _broker.getValue<String>(0, 'CallSign', '') ?? '';
    if (callsign.isEmpty) {
      _broker.logError(
        '[CommsHandler] Cannot send chat: callsign not configured',
      );
      return;
    }

    // Resolve the selected VFO's channel name for the history entry so the
    // sent bubble shows the VFO the data is actually transmitted on.
    final channelName = _getSelectedVfoChannelName(transmitDeviceId);

    _broker.logInfo(
      '[CommsHandler] Sending chat on device $transmitDeviceId: '
      '$callsign: $message',
    );

    // Build the BSS packet (location is not currently encoded).
    final bssPacket = BSSPacket.create(callsign: callsign, message: message);

    // Add to history as a transmitted BSS entry and echo it to the radio's
    // device so the voice panel shows it immediately.
    _addDataPacketEntry(
      deviceId: transmitDeviceId,
      text: message,
      channel: channelName,
      time: DateTime.now(),
      encoding: VoiceTextEncodingType.bss,
      isReceived: false,
      source: callsign,
    );

    // Dispatch the packet to the radio for transmission. channelId -1 makes the
    // radio transmit on the current VFO A channel using its internal modem.
    _broker.dispatch(
      deviceId: transmitDeviceId,
      name: 'TransmitDataFrame',
      data: TransmitDataFrameData(
        bssPacket: bssPacket,
        channelId: -1,
        regionId: -1,
      ),
      store: false,
    );
  }

  // ---------------------------------------------------------------------------
  // Morse transmit
  // ---------------------------------------------------------------------------

  /// Records a decoded Morse-key transmission as a sent message so it shows up
  /// as a send-side chat bubble on the Comms tab. Dispatched by the
  /// MorseKeyHandler on the transmitting radio device (100+) at the end of a
  /// live transmission. Unlike [_onMorse] this does NOT transmit anything — the
  /// audio was already sent live as it was keyed.
  void _onMorseKeyDecoded(int deviceId, String name, Object? data) {
    if (_disposed) return;
    String text;
    String? keyType;
    int? wpm;
    if (data is String) {
      text = data.trim();
    } else if (data is Map) {
      text = (data['text'] as String?)?.trim() ?? '';
      keyType = data['keyType'] as String?;
      wpm = data['wpm'] as int?;
    } else {
      return;
    }
    if (text.isEmpty) return;
    // Only radio devices (100+) carry a Morse-key transmission.
    if (deviceId < 100) return;
    _addDataPacketEntry(
      deviceId: deviceId,
      text: text,
      channel: _getSelectedVfoChannelName(deviceId),
      time: DateTime.now(),
      encoding: VoiceTextEncodingType.morse,
      isReceived: false,
      wpm: wpm,
      keyType: keyType,
    );
  }

  /// Handles the Morse command to generate and transmit Morse code. Mirrors the
  /// C# `OnMorse`. Dispatched on device 1 (uses the voice-enabled radio) or
  /// directly on a radio device (100+) which is used as-is.
  void _onMorse(int deviceId, String name, Object? data) {
    if (_disposed) return;
    if (data is! String) return;
    final textToMorse = data;
    if (textToMorse.isEmpty) return;

    // Determine the target radio device for transmission.
    int transmitDeviceId;
    if (deviceId == 1) {
      transmitDeviceId = _targetDeviceId;
      if (transmitDeviceId <= 0) {
        _broker.logError(
          '[CommsHandler] Cannot transmit morse: no radio is voice-enabled',
        );
        return;
      }
    } else if (deviceId >= 100) {
      transmitDeviceId = deviceId;
    } else {
      return;
    }
    if (transmitDeviceId == sdrRadioDeviceId) {
      _broker.logError('[CommsHandler] The SDR radio is receive-only');
      return;
    }

    try {
      final channelName = _getSelectedVfoChannelName(transmitDeviceId);

      _broker.logInfo(
        '[CommsHandler] Generating morse code on device $transmitDeviceId: '
        '$textToMorse',
      );

      // Generate morse code PCM (8-bit unsigned, 32 kHz).
      final int wpm = (_broker.getValue<int>(0, 'MorseSpeedWpm', 15) ?? 15)
          .clamp(5, 40);
      final morsePcm8bit = MorseCodeEngine.generateMorsePcm(
        textToMorse,
        wpm: wpm,
      );
      if (morsePcm8bit.isEmpty) {
        _broker.logError('[CommsHandler] Failed to generate morse code PCM');
        return;
      }

      // Add to history as a transmitted morse entry and echo it to the radio's
      // device so the voice panel shows it immediately.
      _addDataPacketEntry(
        deviceId: transmitDeviceId,
        text: textToMorse,
        channel: channelName,
        time: DateTime.now(),
        encoding: VoiceTextEncodingType.morse,
        isReceived: false,
        wpm: wpm,
      );

      // Convert 8-bit unsigned PCM (center 128) to 16-bit signed PCM (center 0).
      final pcm16 = _pcm8ToPcm16(morsePcm8bit);

      // Send PCM to the radio for transmission. PlayLocally=true lets the user
      // hear the morse output locally. hold:false marks the end of this one-shot
      // burst so the transmit pipeline flushes its trailing partial frame.
      _broker.dispatch(
        deviceId: transmitDeviceId,
        name: 'TransmitVoicePCM',
        data: <String, Object?>{
          'data': pcm16,
          'playLocally': true,
          'hold': false,
        },
        store: false,
      );
      _broker.logInfo(
        '[CommsHandler] Transmitted ${pcm16.length} bytes of morse PCM to '
        'device $transmitDeviceId',
      );
    } catch (e) {
      _broker.logError('[CommsHandler] Error generating morse code: $e');
    }
  }

  /// Converts 8-bit unsigned PCM (0-255, center 128) to little-endian 16-bit
  /// signed PCM (center 0).
  static Uint8List _pcm8ToPcm16(Uint8List pcm8) {
    final pcm16 = Uint8List(pcm8.length * 2);
    for (int i = 0; i < pcm8.length; i++) {
      final int s = (pcm8[i] - 128) * 256;
      pcm16[i * 2] = s & 0xFF;
      pcm16[i * 2 + 1] = (s >> 8) & 0xFF;
    }
    return pcm16;
  }

  // ---------------------------------------------------------------------------
  // Text-to-speech transmit
  // ---------------------------------------------------------------------------

  /// Handles the Speak command: synthesizes [data] to speech, converts it to
  /// 32 kHz / mono / 16-bit PCM and transmits it through the radio audio path.
  /// Mirrors the target-resolution logic of [_onMorse]: dispatched on device 1
  /// (uses the voice-enabled radio) or directly on a radio device (100+).
  Future<void> _onSpeak(int deviceId, String name, Object? data) async {
    if (_disposed) return;
    if (data is! String) return;
    final textToSpeak = data.trim();
    if (textToSpeak.isEmpty) return;

    // Determine the target radio device for transmission.
    int transmitDeviceId;
    if (deviceId == 1) {
      transmitDeviceId = _targetDeviceId;
      if (transmitDeviceId <= 0) {
        _broker.logError(
          '[CommsHandler] Cannot speak: no radio is voice-enabled',
        );
        return;
      }
    } else if (deviceId >= 100) {
      transmitDeviceId = deviceId;
    } else {
      return;
    }
    if (transmitDeviceId == sdrRadioDeviceId) {
      _broker.logError('[CommsHandler] The SDR radio is receive-only');
      return;
    }

    try {
      final channelName = _getSelectedVfoChannelName(transmitDeviceId);

      _broker.logInfo(
        '[CommsHandler] Synthesizing speech on device $transmitDeviceId: '
        '$textToSpeak',
      );

      // Read text-to-speech settings (device 0 = settings).
      final voiceJson = _broker.getValue<String>(0, 'Voice', '') ?? '';
      final rate = _broker.getValue<double>(0, 'VoiceSpeechRate', 0.5) ?? 0.5;
      final pitch = _broker.getValue<double>(0, 'VoicePitch', 1.0) ?? 1.0;

      final pcm16 = await TtsService.instance.synthesizeToPcm(
        textToSpeak,
        voiceJson: voiceJson.isEmpty ? null : voiceJson,
        rate: rate,
        pitch: pitch,
      );

      if (_disposed) return;
      if (pcm16 == null || pcm16.isEmpty) {
        _broker.logError(
          '[CommsHandler] Failed to synthesize speech (no audio produced)',
        );
        return;
      }

      // Add to history as a transmitted voice entry and echo it to the radio's
      // device so the voice panel shows it immediately.
      _addDataPacketEntry(
        deviceId: transmitDeviceId,
        text: textToSpeak,
        channel: channelName,
        time: DateTime.now(),
        encoding: VoiceTextEncodingType.voice,
        isReceived: false,
      );

      // Send PCM to the radio for transmission. PlayLocally=true lets the user
      // hear the spoken output locally.
      _broker.dispatch(
        deviceId: transmitDeviceId,
        name: 'TransmitVoicePCM',
        data: <String, Object?>{'data': pcm16, 'playLocally': true},
        store: false,
      );
      _broker.logInfo(
        '[CommsHandler] Transmitted ${pcm16.length} bytes of speech PCM to '
        'device $transmitDeviceId',
      );
    } catch (e) {
      _broker.logError('[CommsHandler] Error synthesizing speech: $e');
    }
  }

  /// Resolves the VFO A channel name for a radio device from the broker
  /// `Settings` (channelA id) and `Channels` (list of channel maps). Returns an
  /// empty string when the channel information is not yet available.
  String _getVfoAChannelName(int deviceId) {
    final settings = _broker.getValueDynamic(deviceId, 'Settings');
    if (settings is! Map) return '';
    final channelA = settings['channelA'];
    if (channelA is! int) return '';
    return _channelNameForId(deviceId, channelA);
  }

  /// Resolves the channel name for the currently selected VFO on [deviceId].
  /// In dual-channel mode the settings `doubleChannel` field encodes the
  /// selected VFO (2 = VFO B, otherwise VFO A), which is the VFO the radio
  /// transmits on. Used for outgoing messages so a sent bubble shows the VFO
  /// the data was actually transmitted on. Falls back to an empty string when
  /// the channel information is not yet available.
  String _getSelectedVfoChannelName(int deviceId) {
    final settings = _broker.getValueDynamic(deviceId, 'Settings');
    if (settings is! Map) return '';
    final doubleChannel = settings['doubleChannel'];
    final channelId = (doubleChannel is int && doubleChannel == 2)
        ? settings['channelB']
        : settings['channelA'];
    if (channelId is! int) return '';
    return _channelNameForId(deviceId, channelId);
  }

  /// Looks up a channel's display name by its [channelId] from the broker's
  /// `Channels` list for [deviceId]. Returns an empty string when not found.
  String _channelNameForId(int deviceId, int channelId) {
    final channels = _broker.getValueDynamic(deviceId, 'Channels');
    if (channels is! List) return '';
    for (final channel in channels) {
      if (channel is Map && channel['channelId'] == channelId) {
        final channelName = channel['name'];
        if (channelName is String && channelName.isNotEmpty) {
          return channelName;
        }
      }
    }
    return '';
  }

  // ---------------------------------------------------------------------------
  // Persistence
  // ---------------------------------------------------------------------------

  Future<void> _loadVoiceTextHistory() async {
    try {
      final dao = AppDatabase.instance?.comms;
      if (dao != null) {
        final entries = await dao.recent(_maxHistorySize);
        for (final e in entries) {
          e.persisted = true;
        }
        _decodedTextHistory
          ..clear()
          ..addAll(entries);
        _trimHistory();
      }
    } catch (e) {
      // Ignore load errors - start with empty history.
      _broker.logError('[CommsHandler] Failed to load history: $e');
    }

    _voiceTextHistoryLoaded = true;
    _dispatchDecodedTextHistory();
    _dispatchVoiceTextHistoryLoaded();
  }

  /// Requests a persist of the decoded-text history. Writes are coalesced: a
  /// burst of additions triggers at most one database write per
  /// [_saveHistoryDebounce] window. Only newly added entries are inserted (no
  /// whole-history rewrite). Uses a fixed (non-resetting) window so continuous
  /// traffic still flushes regularly. Returns a completed future so existing
  /// `unawaited(...)` call sites keep working.
  Future<void> _saveVoiceTextHistory() async {
    _historyDirty = true;
    if (_disposed) return;
    _saveHistoryTimer ??= Timer(_saveHistoryDebounce, () {
      _saveHistoryTimer = null;
      if (_historyDirty) unawaited(_writeVoiceTextHistory());
    });
  }

  Future<void> _writeVoiceTextHistory() async {
    final dao = AppDatabase.instance?.comms;
    if (dao == null) return; // web / no database: history stays in memory only
    _historyDirty = false;
    // Newly added entries are always at the tail; persist those not yet stored.
    final pending = <DecodedTextEntry>[];
    for (var i = _decodedTextHistory.length - 1; i >= 0; i--) {
      final entry = _decodedTextHistory[i];
      if (!entry.persisted && !entry.speechPending) pending.add(entry);
    }
    if (pending.isEmpty) return;
    final ordered = pending.reversed.toList(growable: false);
    try {
      await dao.importAll(ordered);
      for (final entry in ordered) {
        entry.persisted = true;
      }
    } catch (e) {
      _historyDirty = true;
      _broker.logError('[CommsHandler] Failed to save history: $e');
    }
  }

  /// Drains/finalizes recordings, then writes pending history to the database.
  /// Called on app shutdown so the most recently received entries —
  /// e.g. a just-decoded SSTV image — are durably stored before the window is
  /// torn down, rather than being lost while the debounce timer is still
  /// pending.
  Future<void> flush() async {
    await _drainSpeechSegments();
    _finalizeRecording();
    while (_pendingRecordings.isNotEmpty) {
      await Future.wait(_pendingRecordings.toList());
    }
    await _recordingMaintenance;
    _saveHistoryTimer?.cancel();
    _saveHistoryTimer = null;
    if (_historyDirty) await _writeVoiceTextHistory();
  }

  // ---------------------------------------------------------------------------
  // Broker event dispatch
  // ---------------------------------------------------------------------------

  void _dispatchDecodedTextHistory() {
    final historyCopy = _decodedTextHistory
        .map((e) => e.toJson())
        .toList(growable: false);
    _broker.dispatch(
      deviceId: 1,
      name: 'DecodedTextHistory',
      data: historyCopy,
      store: true,
    );
  }

  /// Seeds the decoded-text history from the desktop host's snapshot (web build
  /// only). Only applied once, while the local history is still empty, so it
  /// never clobbers messages decoded live after connecting.
  void _onWebHistorySnapshot(int deviceId, String name, Object? data) {
    if (_disposed) return;
    if (_decodedTextHistory.isNotEmpty) return;
    if (data is! Map) return;
    final decoded = data['decodedText'];
    if (decoded is! List) return;

    for (final raw in decoded) {
      if (raw is! Map) continue;
      try {
        _decodedTextHistory.add(
          DecodedTextEntry.fromJson(raw.cast<String, dynamic>()),
        );
      } catch (_) {
        // Skip malformed entries.
      }
    }
    while (_decodedTextHistory.length > _maxHistorySize) {
      _decodedTextHistory.removeAt(0);
    }
    if (_decodedTextHistory.isEmpty) return;

    _dispatchDecodedTextHistory();
    _voiceTextHistoryLoaded = true;
    _dispatchVoiceTextHistoryLoaded();
  }

  void _dispatchCurrentEntry() {
    final entry = _currentEntry;
    _broker.dispatch(
      deviceId: 1,
      name: 'CurrentDecodedTextEntry',
      data: entry?.toJson(),
      store: true,
    );
  }

  void _dispatchVoiceTextHistoryLoaded() {
    _broker.dispatch(
      deviceId: 1,
      name: 'VoiceTextHistoryLoaded',
      data: _voiceTextHistoryLoaded,
      store: true,
    );
  }

  void _dispatchTextReady(
    String? text,
    String? channel,
    DateTime time,
    bool completed, {
    bool isReceived = true,
    VoiceTextEncodingType encoding = VoiceTextEncodingType.voice,
    double latitude = 0,
    double longitude = 0,
    String? source,
    String? destination,
    String? filename,
    int duration = 0,
  }) {
    if (_targetDeviceId <= 0) return;
    _broker.dispatch(
      deviceId: _targetDeviceId,
      name: 'TextReady',
      data: <String, Object?>{
        'text': text,
        'channel': channel,
        'time': time.millisecondsSinceEpoch,
        'completed': completed,
        'isReceived': isReceived,
        'encoding': _encodingToString(encoding),
        'latitude': latitude,
        'longitude': longitude,
        'source': source,
        'destination': destination,
        'filename': filename,
        'duration': duration,
      },
      store: false,
    );
  }

  // ignore: unused_element
  void _dispatchProcessingVoice(bool listening, bool processing) {
    if (_targetDeviceId <= 0) return;
    _broker.dispatch(
      deviceId: _targetDeviceId,
      name: 'ProcessingVoice',
      data: <String, Object?>{'listening': listening, 'processing': processing},
      store: false,
    );
  }

  void _dispatchCommsHandlerState() {
    _broker.dispatch(
      deviceId: 1,
      name: 'CommsHandlerState',
      data: <String, Object?>{
        'enabled': _enabled,
        'targetDeviceId': _targetDeviceId,
        'language': _voiceLanguage,
        'model': _voiceModel,
        'engineReady': _sttReady,
      },
      store: true,
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  int? _readInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  /// Disposes the handler and releases broker subscriptions.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _txRecordTimer?.cancel();
    unawaited(flush());
    _cleanupSstvMonitor();
    _cleanupCwMonitor();
    _cleanupSarsatMonitor();
    _cleanupRadiosondeMonitor();
    unawaited(_cleanupSpeechEngine());
    if (_enabled) disable();
    _broker.logInfo('[CommsHandler] Voice Handler disposing');
    _broker.dispose();
  }
}
