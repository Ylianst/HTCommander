import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'tab_visibility.dart';
import 'package:flutter/services.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:path_provider/path_provider.dart';
import 'chat_widget.dart';
import 'sarsat_marker.dart';
import 'radiosonde_marker.dart';
import '../dialogs/aprs_location_dialog.dart';
import '../dialogs/callsign_lookup_dialog.dart';
import '../dialogs/edit_ident_settings_dialog.dart';
import '../dialogs/image_view_dialog.dart';
import '../dialogs/message_details_dialog.dart';
import '../dialogs/morse_beacon_dialog.dart';
import '../dialogs/morse_key_settings_dialog.dart';
import '../dialogs/morse_speed_dialog.dart';
import '../dialogs/radio_channel_dialog.dart';
import '../dialogs/recording_playback_dialog.dart';
import '../dialogs/sstv_send_dialog.dart';
import '../dialogs/file_transfer_dialog.dart';
import '../file_transfer/file_transfer_engine.dart';
import 'file_transfer_card.dart';
import '../l10n/app_localizations.dart';
import '../sstv/encoder.dart';
import '../sstv/signal_report.dart';
import '../radio/dtmf_engine.dart';
import '../radio/morse_keyer.dart';
import '../radiosonde/radiosonde_fix.dart';
import '../sarsat/sarsat_1g_decoder.dart';
import '../services/window_service.dart';
import '../services/data_broker.dart';
import '../services/data_broker_client.dart';
import '../services/microphone_capture.dart';
import '../services/recording_storage.dart';
import '../services/shared_microphone.dart';
import '../services/sherpa_model_manager.dart';
import '../handlers/android_speech_to_text_engine.dart';
import '../handlers/morse_beacon_handler.dart';
import '../handlers/speech_to_text_engine.dart';
import '../models/radio_models.dart';
import '../radio/radio_models.dart' as radio;
import '../utils/channel_share.dart';
import '../utils/comms_export.dart';
import '../dialogs/comms_history_search_dialog.dart';
import '../utils/format_utils.dart';
import '../echolink/echolink_client.dart' show echoLinkDeviceId;
import '../allstar/allstar_client.dart' show allStarDeviceId;
import '../allstar/allstar_node.dart'
    show allStarNodeDeviceId, allStarNodeNumberKey, allStarNodePasswordKey;

/// Voice transmit mode
enum VoiceTransmitMode { chat, speak, morse, dtmf, ptt, morseKey, none }

/// Voice tab - audio communication controls
class CommsTab extends StatefulWidget {
  const CommsTab({super.key});

  @override
  State<CommsTab> createState() => _CommsTabState();
}

class _CommsTabState extends State<CommsTab>
    with AutomaticKeepAliveClientMixin, TabVisibilityStateMixin {
  final List<ChatMessage> _messages = [];
  List<FileTransfer> _fileTransfers = [];
  static const int _maxMessages = 1000;
  int _nextMessageId = 0;
  final String _historyClientId =
      'comms-${DateTime.now().microsecondsSinceEpoch}';
  int _historySerial = 0;
  String? _historyRequestId;
  List<int>? _historyBefore;
  Map<String, int> _historyOverlap = {};
  bool _historyStarted = false;
  bool _historyHasMore = true;
  bool _historyLoading = false;
  String? _historyError;
  Timer? _historyTimeout;
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _messageFocusNode = FocusNode();
  final FocusNode _rootFocusNode = FocusNode();
  final DataBrokerClient _broker = DataBrokerClient();

  /// Sentinel id used for the single in-progress (partial) decoded entry so it
  /// can be replaced as more text arrives and finalized when completed.
  static const String _partialMessageId = '__voice_partial__';

  int _currentRadioDeviceId = -1;

  /// True while the EchoLink radio (device 200) is in a QSO. EchoLink has no
  /// radio `AudioState`; being in a QSO is what enables voice transmit.
  bool _echoLinkInQso = false;

  /// Latest channel/station info text published by the EchoLink client for the
  /// connected node (roster of a conference, or a link/repeater status). Empty
  /// when there is nothing to show. Surfaced via an info icon in the header.
  String _echoLinkStationInfo = '';

  /// Whether the currently displayed radio is the internet-only EchoLink radio.
  bool get _isEchoLink => _currentRadioDeviceId == echoLinkDeviceId;

  /// True while the AllStarLink radio (device 202) is in a call, which enables
  /// voice transmit (it has no radio AudioState of its own).
  bool _allStarInCall = false;

  /// Whether the currently displayed radio is the internet-only AllStarLink
  /// radio.
  bool get _isAllStar => _currentRadioDeviceId == allStarDeviceId;

  /// Whether the header should show the EchoLink channel-information icon: the
  /// EchoLink radio is displayed, a QSO is up, and the node published info text.
  bool get _hasEchoLinkChannelInfo =>
      _isEchoLink && _echoLinkInQso && _echoLinkStationInfo.trim().isNotEmpty;

  /// Latest lock state reported for each radio device id. When the radio shown
  /// in the Radio Panel is locked to another usage (BBS, Terminal, Winlink,
  /// Torrent, ...) the Comms tab must not transmit.
  final Map<int, RadioLockState> _lockStates = {};

  // AllStarLink node hosting (device 203) state, reflected in the header.
  String _allStarNodeState = 'Stopped';
  int _allStarNodePeerCount = 0;
  bool _allStarNodeConfigured = false;

  VoiceTransmitMode _currentMode = VoiceTransmitMode.chat;
  bool _audioEnabled = false;
  bool _isListening = false;
  bool _isProcessing = false;
  int _speechQueuedMs = 0;
  int _speechDecodeMs = 0;
  bool _speechOverloaded = false;
  String? _speechError;
  bool _isTransmitting = false;
  bool _speechToTextEnabled = true;
  bool _sttModelReady = false;
  bool _recordAudio = false;
  bool _decodeMorse = false;
  bool _allowTransmit = true;
  Map? _morseBeaconState;

  /// Morse Key mode sub-state (Off/Test/Live), the configured USB key settings,
  /// and live feedback published by the MorseKeyHandler.
  MorseKeyMode _morseKeyMode = MorseKeyMode.off;
  MorseKeySettings _morseKeySettings = const MorseKeySettings();
  bool _morseKeyTransmitting = false;
  bool _morseKeyDown = false;

  /// Whether VFO A of the current radio is the channel named "APRS". While it
  /// is, the Comms tab must not transmit anything (chat, image or audio),
  /// because software-modem audio is always sent on VFO A and would go out on
  /// the APRS channel. Driven by the radio's 'Settings' (channelA) + 'Channels'.
  bool _isVfoAAprs = false;

  /// The VFO A channel id of the current radio, or -1 when unknown. Used to
  /// open the channel editor from the de-emphasis warning banner.
  int _vfoAChannelId = -1;

  /// Whether VFO A of the current radio has FM de-emphasis enabled. De-emphasis
  /// attenuates the high-frequency audio the software modems (AFSK/PSK/XARA/VardeFM)
  /// depend on, degrading data transfers, so a warning banner is shown while a
  /// software modem is active in Chat mode.
  bool _vfoADeemphasis = false;

  /// Whether the current radio reports its Audio Relay setting on, from
  /// 'Settings'. Drives the menu checkmark and the warning banner, so relay can
  /// be turned off even when it was enabled while another usage held the lock.
  bool _audioRelayEnabled = false;

  /// Current software modem mode from device 0 'SoftwareModemMode'
  /// ('none'/'afsk1200'/'psk2400'/'xara'/'vardefm'/'data2gfm').
  String _softwareModemMode = 'none';

  /// Whether the radio shown in the Radio Panel is muted. While an SSTV image
  /// is being received the audio is auto-muted; a banner with an Un-mute button
  /// is shown so the user can restore audio.
  bool _isMuted = false;

  /// Whether the current mute was caused by the SSTV auto-mute (as opposed to
  /// the user muting the channel themselves). The mute banner is only shown in
  /// the auto-mute case; a channel the user already muted needs no banner.
  bool _sstvAutoMuted = false;

  /// Live microphone capture used by the push-to-talk (PTT) mode. Shared with
  /// the Audio tab's spectrograph so only one recorder ever opens the mic.
  MicrophoneHandle? _micHandle;

  /// Linear microphone gain applied to transmitted PTT audio. Shared with the
  /// Audio tab via DataBroker device 0 ('MicrophoneGain').
  double _micGain = 1.0;

  /// Selected input (microphone) device id, or empty for the OS default device.
  /// Shared with the Audio tab via DataBroker device 0 ('InputAudioDevice').
  String _inputDeviceId = '';

  /// True while the PTT button is held down and the microphone is streaming.
  bool _pttActive = false;

  /// True while captured microphone audio should still be forwarded to the
  /// radio: for the whole duration a PTT press is held and for a short drain
  /// window afterwards so audio already captured but still buffered in the
  /// input pipeline isn't cut off before the transmission is finalized. See
  /// [_onPttPcm] and [_stopPtt].
  bool _pttForwarding = false;

  /// Pending finalization of a transmission after the post-release drain window.
  Timer? _pttDrainTimer;

  /// How long to keep forwarding buffered microphone audio after the PTT button
  /// is released. The input pipeline (OS + `record` plugin) delivers captured
  /// PCM with some latency, so at release the last fraction of a second of
  /// speech is still in flight; draining for this long lets it be sent instead
  /// of being dropped.
  static const int _pttDrainMs = 500;

  /// True while microphone capture is being started, to avoid double-starts.
  bool _pttStarting = false;

  /// Absolute path to the application-support directory, resolved on init. Used
  /// to locate decoded SSTV pictures saved by the voice handler.
  String? _appSupportPath;

  /// True while a file is being dragged over the chat area.
  bool _dragOver = false;

  /// Whether the Comms tab is the currently selected tab.
  bool _isTabVisible = false;

  @override
  bool get wantKeepAlive => true;

  /// Whether the radio's audio channel is available on this platform. Web and
  /// iOS talk to physical radios over the BLE control channel only (no audio
  /// channel), so radio audio features are hidden there.
  bool get _audioChannelSupported =>
      !kIsWeb && defaultTargetPlatform != TargetPlatform.iOS;

  /// Internet links accept synthesized PCM without a radio audio channel.
  bool get _speechModeSupported =>
      _audioChannelSupported || (!kIsWeb && (_isEchoLink || _isAllStar));

  /// PTT can use the normal radio audio channel or an internet-link connection.
  /// EchoLink and AllStarLink accept microphone PCM directly, including on iOS.
  bool get _pttModeSupported =>
      MicrophoneCapture.isSupported &&
      (_audioChannelSupported || _isEchoLink || _isAllStar);

  @override
  void initState() {
    super.initState();
    _broker.subscribe(
      deviceId: 1,
      name: 'FileTransfers',
      callback: _onFileTransfers,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'FileTransferError',
      callback: (_, _, data) {
        if (mounted && data is String) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context).fileTransferError(data),
              ),
            ),
          );
        }
      },
    );
    _readFileTransfers(DataBroker.getValueDynamic(1, 'FileTransfers'));
    _broker.subscribe(
      deviceId: 1,
      name: 'StoredChatHistoryAvailable',
      callback: (_, _, _) {
        if (mounted) setState(() {});
      },
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'StoredChatHistoryPage',
      callback: _onStoredHistoryPage,
    );
    _broker.subscribe(
      deviceId: 1,
      name: RecordingStorage.prunedEvent,
      callback: _onRecordingsPruned,
    );

    // Decoded/transmitted text, processing and transmit state (all devices).
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'ProcessingVoice',
      callback: _onProcessingVoice,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'TextReady',
      callback: _onTextReady,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'VoiceTransmitStateChanged',
      callback: _onVoiceTransmitStateChanged,
    );
    _broker.subscribe(
      deviceId: 1,
      name: MorseBeaconHandler.stateKey,
      callback: (_, _, data) =>
          setState(() => _morseBeaconState = data is Map ? data : null),
    );
    _morseBeaconState = _broker.getValue<Map>(1, MorseBeaconHandler.stateKey);
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'AudioState',
      callback: _onAudioStateChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'LockState',
      callback: _onLockStateChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Mute',
      callback: _onMuteChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'SstvAutoMute',
      callback: _onSstvAutoMuteChanged,
    );
    // VFO A channel tracking (transmit is blocked while VFO A is 'APRS').
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Settings',
      callback: _onVfoAInfoChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Channels',
      callback: _onVfoAInfoChanged,
    );
    // Software modem mode (device 0). The de-emphasis warning banner is only
    // shown while a software modem (AFSK/PSK/XARA/VardeFM) is active.
    _broker.subscribe(
      deviceId: 0,
      name: 'SoftwareModemMode',
      callback: _onSoftwareModemModeChanged,
    );
    // Global voice handler state and history events (device 1).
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
    // EchoLink QSO state (device 200) gates voice transmit when EchoLink is the
    // displayed radio (it has no radio AudioState of its own).
    _broker.subscribe(
      deviceId: echoLinkDeviceId,
      name: 'State',
      callback: _onEchoLinkStateChanged,
    );
    _broker.subscribe(
      deviceId: echoLinkDeviceId,
      name: 'StationInfo',
      callback: _onEchoLinkStationInfoChanged,
    );
    // AllStarLink call state (device 202) gates voice transmit when AllStarLink
    // is the displayed radio.
    _broker.subscribe(
      deviceId: allStarDeviceId,
      name: 'State',
      callback: _onAllStarStateChanged,
    );
    // AllStarLink node hosting state (device 203) for the header control.
    _broker.subscribe(
      deviceId: allStarNodeDeviceId,
      name: 'State',
      callback: _onAllStarNodeStateChanged,
    );
    _broker.subscribe(
      deviceId: allStarNodeDeviceId,
      name: 'PeerCount',
      callback: _onAllStarNodePeerCountChanged,
    );
    // Node-hosting configuration (device 0); the header control is only shown
    // once a node number and password are set.
    _broker.subscribe(
      deviceId: 0,
      name: allStarNodeNumberKey,
      callback: _onAllStarNodeConfigChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: allStarNodePasswordKey,
      callback: _onAllStarNodeConfigChanged,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'VoiceTextCleared',
      callback: _onVoiceTextCleared,
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'VoiceTextHistoryLoaded',
      callback: _onVoiceTextHistoryLoaded,
    );

    // Persisted settings (device 0).
    _broker.subscribe(
      deviceId: 0,
      name: 'AllowTransmit',
      callback: _onAllowTransmitChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'SpeechToTextEnabled',
      callback: _onSpeechToTextEnabledChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'VoiceModel',
      callback: _onVoiceModelChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'RecordingState',
      callback: _onRecordingStateChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'MorseDecodeEnabled',
      callback: _onMorseDecodeEnabledChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'MicrophoneGain',
      callback: _onMicGainChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'InputAudioDevice',
      callback: _onInputDeviceChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'SelectedTabName',
      callback: _onSelectedTabChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'MorseKeySettings',
      callback: _onMorseKeySettingsChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'MorseKeyState',
      callback: _onMorseKeyStateChanged,
    );

    // Initialize from current broker values.
    _currentRadioDeviceId = _resolveCurrentRadioId();
    _echoLinkInQso =
        _broker.getValue<String>(echoLinkDeviceId, 'State') == 'Connected';
    _echoLinkStationInfo =
        _broker.getValue<String>(echoLinkDeviceId, 'StationInfo', '') ?? '';
    _allStarInCall =
        _broker.getValue<String>(allStarDeviceId, 'State') == 'Connected';
    _allStarNodeConfigured = _readAllStarNodeConfigured();
    _softwareModemMode =
        (_broker.getValue<String>(0, 'SoftwareModemMode', 'none') ?? 'none')
            .toLowerCase();
    _updateVfoAInfo();
    _seedLockStates();
    _currentMode = _modeFromName(
      _broker.getValue<String>(0, 'VoiceTransmitMode', null),
    );
    // On iOS, internet links can transmit microphone or synthesized PCM
    // without a physical-radio audio channel.
    if (!_audioChannelSupported &&
        !(switch (_currentMode) {
          VoiceTransmitMode.ptt => _pttModeSupported,
          VoiceTransmitMode.speak => _speechModeSupported,
          _ => false,
        })) {
      _currentMode = VoiceTransmitMode.chat;
    }
    final storedMorse = _broker.getValue<Map<dynamic, dynamic>>(
      0,
      'MorseKeySettings',
    );
    if (storedMorse != null) {
      _morseKeySettings = MorseKeySettings.fromJson(storedMorse);
    }
    _allowTransmit = (_broker.getValue<int>(0, 'AllowTransmit', 1) ?? 1) != 0;
    _speechToTextEnabled =
        _broker.getValue<bool>(0, 'SpeechToTextEnabled', true) ?? true;
    _initSttModelStatus();
    _recordAudio = _broker.getValue<bool>(0, 'RecordingState', false) ?? false;
    _decodeMorse =
        _broker.getValue<bool>(0, 'MorseDecodeEnabled', false) ?? false;
    _micGain = (_broker.getValue<double>(0, 'MicrophoneGain', 1.0) ?? 1.0)
        .clamp(1.0, 8.0);
    _inputDeviceId = _broker.getValue<String>(0, 'InputAudioDevice', '') ?? '';
    _audioEnabled = _readAudioState();
    _isMuted = _readMuteState();
    _sstvAutoMuted = _readSstvAutoMuteState();
    _isTabVisible =
        (_broker.getValue<String>(0, 'SelectedTabName', '') ?? '') == 'Comms';
    if (!_historyStarted) _loadDecodedTextHistory();

    // Resolve the application-support path so decoded SSTV pictures can be
    // shown inline; reload history once it is known to attach image paths.
    _resolveAppSupportPath();

    // If the restored mode is PTT and a radio is ready, warm up the microphone.
    _updatePttMic();
  }

  /// Resolves the application-support directory path and re-attaches SSTV image
  /// paths to any already-loaded history entries.
  Future<void> _resolveAppSupportPath() async {
    if (kIsWeb) return;
    try {
      final base = await getApplicationSupportDirectory();
      if (!mounted) return;
      _appSupportPath = base.path;
      _loadDecodedTextHistory();
    } catch (_) {
      // Image previews simply won't be shown if the path can't be resolved.
    }
  }

  /// Builds the absolute path of a decoded SSTV picture, or null when the
  /// entry is not a picture or the support path is not yet known.
  String? _sstvImagePath(String encoding, String? filename) {
    if (encoding != 'Picture' || filename == null || filename.isEmpty) {
      return null;
    }
    final base = _appSupportPath;
    if (base == null) return null;
    return '$base${Platform.pathSeparator}SSTV${Platform.pathSeparator}$filename';
  }

  // ---------------------------------------------------------------------------
  // SSTV image transmission
  // ---------------------------------------------------------------------------

  /// Supported image file extensions for SSTV transmission (lowercase, no dot).
  static const Set<String> _imageExtensions = {
    'png',
    'jpg',
    'jpeg',
    'bmp',
    'gif',
    'tif',
    'tiff',
    'ico',
    'webp',
  };

  /// Whether image/audio media may be sent right now (audio active, not
  /// already transmitting, and the radio is not locked to another usage).
  bool get _canSendMedia =>
      _audioEnabled && !_isTransmitting && !_isRadioLocked && !_isVfoAAprs;

  bool _isImageFile(String path) {
    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) return false;
    return _imageExtensions.contains(path.substring(dot + 1).toLowerCase());
  }

  /// Handles files dropped onto the chat area. A single image file is sent via
  /// SSTV; a single WAV file is converted and transmitted as audio. Everything
  /// else is ignored.
  void _onFilesDropped(DropDoneDetails details) {
    if (_dragOver) setState(() => _dragOver = false);
    if (!_isTabVisible || !_canSendMedia) return;
    final files = details.files;
    if (files.length != 1) return;
    final path = files.first.path;
    if (_isImageFile(path)) {
      _loadAndSendImage(path);
    } else if (_isWavFile(path)) {
      _loadAndSendWav(path);
    }
  }

  /// Opens a file picker to choose an image, then shows the SSTV send dialog.
  Future<void> _pickAndSendImage() async {
    if (!_canSendMedia) return;
    final result = await FilePicker.pickFiles(
      dialogTitle: AppLocalizations.of(context).commsSelectImageTitle,
      type: FileType.custom,
      allowedExtensions: _imageExtensions.toList(),
    );
    if (result == null || result.files.isEmpty) return;
    final path = result.files.single.path;
    if (path == null || !_isImageFile(path)) return;
    await _loadAndSendImage(path);
  }

  /// Decodes the image at [path] and presents the SSTV send dialog.
  Future<void> _loadAndSendImage(String path) async {
    final messenger = mounted ? ScaffoldMessenger.of(context) : null;
    final l10n = mounted ? AppLocalizations.of(context) : null;
    ui.Image image;
    try {
      final bytes = await File(path).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      image = frame.image;
    } catch (e) {
      messenger?.showSnackBar(
        SnackBar(content: Text(l10n?.commsFailedLoadImage(e.toString()) ?? '')),
      );
      return;
    }
    if (!mounted) {
      image.dispose();
      return;
    }

    final result = await showDialog<SstvSendResult>(
      context: context,
      builder: (context) => SstvSendDialog(
        sourceImage: image,
        sourceName: path.split(Platform.pathSeparator).last,
      ),
    );
    image.dispose();
    if (result == null || !mounted) return;
    await _transmitSstv(result);
  }

  /// Saves the scaled image, records the transmission in history and sends the
  /// encoded SSTV audio to the radio.
  Future<void> _transmitSstv(SstvSendResult result) async {
    final messenger = mounted ? ScaffoldMessenger.of(context) : null;
    final l10n = mounted ? AppLocalizations.of(context) : null;
    if (_isVfoAAprs) {
      messenger?.showSnackBar(
        SnackBar(content: Text(l10n?.commsTransmitDisabledAprs ?? '')),
      );
      return;
    }
    final deviceId = _currentRadioDeviceId;
    if (deviceId <= 0 || !_isCurrentRadioConnected) {
      messenger?.showSnackBar(
        SnackBar(content: Text(l10n?.commsNoRadioVoice ?? '')),
      );
      return;
    }

    // Save the scaled image to the SSTV application folder.
    String? filename;
    try {
      if (kIsWeb) {
        messenger?.showSnackBar(
          SnackBar(content: Text(l10n?.commsSstvWebUnavailable ?? '')),
        );
        return;
      }
      final base =
          _appSupportPath ?? (await getApplicationSupportDirectory()).path;
      _appSupportPath = base;
      final dir = Directory('$base${Platform.pathSeparator}SSTV');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final now = DateTime.now();
      final safeMode = result.modeName
          .replaceAll(' ', '_')
          .replaceAll('\u2013', '-');
      filename = 'SSTV_${_formatDate(now)}_${_formatTime(now)}_$safeMode.png';
      final file = File('${dir.path}${Platform.pathSeparator}$filename');
      await file.writeAsBytes(result.pngBytes);
    } catch (e) {
      messenger?.showSnackBar(
        SnackBar(content: Text(l10n?.commsFailedSaveImage(e.toString()) ?? '')),
      );
      return;
    }

    // Notify the voice handler to record the picture transmission in history.
    _broker.dispatch(
      deviceId: deviceId,
      name: 'PictureTransmitted',
      data: <String, Object?>{
        'modeName': result.modeName,
        'filename': filename,
      },
      store: false,
    );

    // Encode to PCM on a background isolate to keep the UI responsive.
    Uint8List pcm;
    try {
      pcm = await compute(_encodeSstvPcm, <String, Object?>{
        'pixels': result.pixels,
        'width': result.width,
        'height': result.height,
        'modeName': result.modeName,
        'sampleRate': 32000,
      });
    } catch (e) {
      messenger?.showSnackBar(
        SnackBar(
          content: Text(l10n?.commsFailedEncodeSstv(e.toString()) ?? ''),
        ),
      );
      return;
    }

    // Send the PCM data to the radio for transmission. SSTV is a long,
    // corruption-sensitive signal, so it requests the deep bulk-data pacing
    // lead (a short Bluetooth stall would otherwise tear the image).
    _broker.dispatch(
      deviceId: deviceId,
      name: 'TransmitVoicePCM',
      data: <String, Object?>{
        'data': pcm,
        'playLocally': false,
        'isBulkData': true,
      },
      store: false,
    );
  }

  bool _isWavFile(String path) {
    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) return false;
    return path.substring(dot + 1).toLowerCase() == 'wav';
  }

  /// Opens a file picker to choose a WAV file, then converts and sends it.
  Future<void> _pickAndSendAudio() async {
    if (!_canSendMedia) return;
    final result = await FilePicker.pickFiles(
      dialogTitle: AppLocalizations.of(context).commsSelectWavTitle,
      type: FileType.custom,
      allowedExtensions: const ['wav'],
    );
    if (result == null || result.files.isEmpty) return;
    final path = result.files.single.path;
    if (path == null || !_isWavFile(path)) return;
    await _loadAndSendWav(path);
  }

  /// Reads the WAV file at [path], converts it to 32000 Hz mono 16-bit PCM and
  /// sends it to the radio for transmission.
  Future<void> _loadAndSendWav(String path) async {
    final messenger = mounted ? ScaffoldMessenger.of(context) : null;
    final l10n = mounted ? AppLocalizations.of(context) : null;
    if (_isVfoAAprs) {
      messenger?.showSnackBar(
        SnackBar(content: Text(l10n?.commsTransmitDisabledAprs ?? '')),
      );
      return;
    }
    final deviceId = _currentRadioDeviceId;
    if (deviceId <= 0 || !_isCurrentRadioConnected) {
      messenger?.showSnackBar(
        SnackBar(content: Text(l10n?.commsNoRadioVoice ?? '')),
      );
      return;
    }

    Uint8List pcm;
    try {
      final bytes = await File(path).readAsBytes();
      // Decode + resample on a background isolate to keep the UI responsive.
      pcm = await compute(_decodeWavToPcm32k, bytes);
    } catch (e) {
      messenger?.showSnackBar(
        SnackBar(content: Text(l10n?.commsFailedLoadAudio(e.toString()) ?? '')),
      );
      return;
    }
    if (pcm.isEmpty) {
      messenger?.showSnackBar(
        SnackBar(content: Text(l10n?.commsUnsupportedWav ?? '')),
      );
      return;
    }
    if (!mounted) return;

    // Send the PCM data to the radio for transmission.
    _broker.dispatch(
      deviceId: deviceId,
      name: 'TransmitVoicePCM',
      data: <String, Object?>{'data': pcm, 'playLocally': false},
      store: false,
    );
  }

  static String _formatDate(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year.toString().padLeft(4, '0')}-${two(t.month)}-${two(t.day)}';
  }

  static String _formatTime(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.hour)}-${two(t.minute)}-${two(t.second)}';
  }

  @override
  void dispose() {
    _historyTimeout?.cancel();
    _sttStatusNotifier?.removeListener(_onSttModelStatusChanged);
    _pttDrainTimer?.cancel();
    _pttDrainTimer = null;
    _micHandle?.cancel();
    _micHandle = null;
    if (_morseKeyMode != MorseKeyMode.off) {
      _broker.dispatch(
        deviceId: 0,
        name: 'MorseKeyMode',
        data: <String, Object?>{'mode': 'off', 'radioDeviceId': -1},
        store: false,
      );
    }
    _broker.dispose();
    _messageController.dispose();
    _messageFocusNode.dispose();
    _rootFocusNode.dispose();
    super.dispose();
  }

  /// Resolve the device ID of the radio shown in the Radio Panel.
  /// Prefers the explicitly selected radio, falling back to the first connected one.
  int _resolveCurrentRadioId() {
    final connected = DataBroker.getValueDynamic(1, 'ConnectedRadios');
    final connectedIds = _radioIds(connected);
    final selected =
        DataBroker.getValue<int>(1, 'SelectedRadioDeviceId', -1) ?? -1;
    // EchoLink is selectable even though it is not part of ConnectedRadios.
    if (selected == echoLinkDeviceId &&
        (_broker.getValue<bool>(1, 'EchoLinkAvailable', false) ?? false)) {
      return echoLinkDeviceId;
    }
    // AllStarLink is likewise selectable while available.
    if (selected == allStarDeviceId &&
        (_broker.getValue<bool>(1, 'AllStarAvailable', false) ?? false)) {
      return allStarDeviceId;
    }
    if (selected > 0 && connectedIds.contains(selected)) return selected;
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

  /// Whether the radio currently shown in the Radio Panel is connected.
  bool get _isCurrentRadioConnected {
    // EchoLink is "connected" for transmit purposes while a QSO is active.
    if (_isEchoLink) return _echoLinkInQso;
    if (_isAllStar) return _allStarInCall;
    if (_currentRadioDeviceId <= 0) return false;
    final connected = _radioIds(
      DataBroker.getValueDynamic(1, 'ConnectedRadios'),
    );
    return connected.contains(_currentRadioDeviceId);
  }

  /// Handles EchoLink (device 200) state changes so voice transmit is enabled
  /// while a QSO is up.
  void _onEchoLinkStateChanged(int deviceId, String name, Object? data) {
    final inQso = data == 'Connected';
    if (inQso == _echoLinkInQso) return;
    _echoLinkInQso = inQso;
    if (!_isEchoLink || !mounted) return;
    setState(() => _audioEnabled = _readAudioState());
    _updatePttMic();
  }

  /// Handles AllStarLink (device 202) call-state changes so voice transmit is
  /// enabled while a call is up.
  void _onAllStarStateChanged(int deviceId, String name, Object? data) {
    final inCall = data == 'Connected';
    if (inCall == _allStarInCall) return;
    _allStarInCall = inCall;
    if (!_isAllStar || !mounted) return;
    setState(() => _audioEnabled = _readAudioState());
    _updatePttMic();
  }

  /// Handles EchoLink (device 200) channel-info updates so the header info icon
  /// appears/updates while a QSO is up.
  void _onEchoLinkStationInfoChanged(int deviceId, String name, Object? data) {
    final info = data is String ? data : '';
    if (info == _echoLinkStationInfo) return;
    if (!mounted) {
      _echoLinkStationInfo = info;
      return;
    }
    setState(() => _echoLinkStationInfo = info);
  }

  void _onConnectedRadiosChanged(int deviceId, String name, Object? data) {
    setState(() {
      _currentRadioDeviceId = _resolveCurrentRadioId();
      _audioEnabled = _readAudioState();
      _isMuted = _readMuteState();
      _sstvAutoMuted = _readSstvAutoMuteState();
      _updateVfoAInfo();
    });
    _updateTransmitModeForRadio();
  }

  void _onSelectedRadioChanged(int deviceId, String name, Object? data) {
    if (data is! int) return;
    setState(() {
      _currentRadioDeviceId = data;
      _audioEnabled = _readAudioState();
      _isMuted = _readMuteState();
      _sstvAutoMuted = _readSstvAutoMuteState();
      _updateVfoAInfo();
    });
    _updateTransmitModeForRadio();
  }

  void _updateTransmitModeForRadio() {
    if ((_currentMode == VoiceTransmitMode.ptt && !_pttModeSupported) ||
        (_currentMode == VoiceTransmitMode.speak && !_speechModeSupported)) {
      _setMode(VoiceTransmitMode.chat);
    } else {
      _updatePttMic();
    }
  }

  void _onLockStateChanged(int deviceId, String name, Object? data) {
    if (data is! Map) return;
    setState(() {
      _lockStates[deviceId] = RadioLockState.fromJson(
        Map<String, dynamic>.from(data),
      );
    });
  }

  void _onAllStarNodeStateChanged(int deviceId, String name, Object? data) {
    if (data is! String || !mounted) return;
    setState(() => _allStarNodeState = data);
  }

  void _onAllStarNodePeerCountChanged(int deviceId, String name, Object? data) {
    if (data is! int || !mounted) return;
    setState(() => _allStarNodePeerCount = data);
  }

  /// Whether an AllStarLink node number and password are configured.
  bool _readAllStarNodeConfigured() {
    final String node =
        (_broker.getValue<String>(0, allStarNodeNumberKey, '') ?? '').trim();
    final String pass =
        _broker.getValue<String>(0, allStarNodePasswordKey, '') ?? '';
    return node.isNotEmpty && pass.isNotEmpty;
  }

  void _onAllStarNodeConfigChanged(int deviceId, String name, Object? data) {
    final configured = _readAllStarNodeConfigured();
    if (configured == _allStarNodeConfigured || !mounted) return;
    setState(() => _allStarNodeConfigured = configured);
  }

  /// Whether HTCommander is currently hosting an AllStarLink node.
  bool get _allStarNodeHosting => _allStarNodeState == 'Hosting';

  /// Whether the current radio is a physical, connected radio that can host a
  /// node (excludes EchoLink / AllStar / APRS-IS internet pseudo-radios) and
  /// node hosting has been configured in settings.
  bool get _canHostAllStarNode {
    if (!_allStarNodeConfigured) return false;
    if (_currentRadioDeviceId <= 0) return false;
    return _radioIds(
      DataBroker.getValueDynamic(1, 'ConnectedRadios'),
    ).contains(_currentRadioDeviceId);
  }

  Future<void> _toggleAllStarNode() async {
    final l10n = AppLocalizations.of(context);
    if (_allStarNodeHosting) {
      _broker.dispatch(
        deviceId: allStarNodeDeviceId,
        name: 'AllStarNodeStop',
        data: null,
        store: false,
      );
      return;
    }
    final String node =
        (_broker.getValue<String>(0, allStarNodeNumberKey, '') ?? '').trim();
    final String pass =
        _broker.getValue<String>(0, allStarNodePasswordKey, '') ?? '';
    if (node.isEmpty || pass.isEmpty) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.commsAllStarNodeTitle),
          content: Text(l10n.commsAllStarNodeNotConfigured),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.commonOk),
            ),
          ],
        ),
      );
      return;
    }
    final bool? go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.commsAllStarNodeTitle),
        content: Text(l10n.commsAllStarNodeControlOpNotice(node)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.commsAllStarNodeStart),
          ),
        ],
      ),
    );
    if (go != true) return;
    _broker.dispatch(
      deviceId: allStarNodeDeviceId,
      name: 'AllStarNodeStart',
      data: <String, Object?>{'radioDeviceId': _currentRadioDeviceId},
      store: false,
    );
  }

  /// Seeds the current lock state for every connected radio from the broker, so
  /// a radio that is already locked when the tab is built disables transmit
  /// without waiting for the next LockState broadcast.
  void _seedLockStates() {
    final connected = DataBroker.getValueDynamic(1, 'ConnectedRadios');
    for (final id in _radioIds(connected)) {
      final data = _broker.getValueDynamic(id, 'LockState', null);
      if (data is Map) {
        _lockStates[id] = RadioLockState.fromJson(
          Map<String, dynamic>.from(data),
        );
      }
    }
  }

  /// Whether the radio shown in the Radio Panel is locked to a usage (BBS,
  /// Terminal, Winlink, Torrent, ...). While locked the Comms tab cannot
  /// transmit chat, images or audio on that radio.
  ///
  /// Satellite mode is the exception: the radio is tuning VFO A to track a
  /// bird, so the operator is still allowed to work it with voice / PTT / morse
  /// / SSTV. (APRSSat, where all traffic is APRS, keeps Comms locked.)
  bool get _isRadioLocked {
    if (_currentRadioDeviceId <= 0) return false;
    final ls = _lockStates[_currentRadioDeviceId];
    return ls != null && ls.isLocked && ls.usage != 'Satellite';
  }

  /// Whether the current radio is tracking an APRS satellite usage, in which
  /// case all transmit goes through the APRS tab.
  bool get _isAprsSatellite {
    if (_currentRadioDeviceId <= 0) return false;
    final ls = _lockStates[_currentRadioDeviceId];
    return ls != null && ls.isLocked && ls.usage == radio.kAprsSatLockUsage;
  }

  /// Whether the current radio is a physical radio (not the EchoLink or
  /// AllStarLink pseudo-radios).
  bool get _isPhysicalRadioSelected =>
      _currentRadioDeviceId > 0 && !_isEchoLink && !_isAllStar;

  /// Audio Relay can be turned off at any time once settings are known, but
  /// can only be turned on while no other usage holds the radio.
  bool get _canToggleAudioRelay {
    if (!_isPhysicalRadioSelected) return false;
    if (DataBroker.getValueDynamic(_currentRadioDeviceId, 'Settings') is! Map) {
      return false;
    }
    if (_audioRelayEnabled) return true;
    final ls = _lockStates[_currentRadioDeviceId];
    return ls == null || !ls.isLocked;
  }

  /// Turns the radio's Audio Relay off immediately, or on after the user
  /// confirms the manufacturer's warning.
  Future<void> _toggleAudioRelay() async {
    final int deviceId = _currentRadioDeviceId;
    if (deviceId <= 0) return;
    if (_audioRelayEnabled) {
      _setAudioRelay(deviceId, false);
      return;
    }
    final l10n = AppLocalizations.of(context);
    final bool? enable = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.commsAudioRelay),
        content: Text(l10n.commsAudioRelayWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.commsAudioRelayEnable),
          ),
        ],
      ),
    );
    if (enable != true || !mounted) return;
    _setAudioRelay(deviceId, true);
  }

  void _setAudioRelay(int deviceId, bool enabled) {
    _broker.dispatch(
      deviceId: deviceId,
      name: 'SetAudioRelay',
      data: enabled,
      store: false,
    );
  }

  /// Whether to show the de-emphasis warning banner: a software modem
  /// (AFSK/PSK/XARA/VardeFM) is enabled, the tab is in data "Chat" mode, and VFO A of
  /// the current radio has FM de-emphasis turned on (which degrades data).
  bool get _showDeemphasisWarning =>
      _softwareModemMode != 'none' &&
      _currentMode == VoiceTransmitMode.chat &&
      _vfoADeemphasis &&
      _vfoAChannelId >= 0;

  /// Recomputes the VFO A derived state ([_isVfoAAprs], [_vfoADeemphasis] and
  /// [_vfoAChannelId]) from the current radio's 'Settings' (channelA = VFO A
  /// channel id) and 'Channels' list.
  void _updateVfoAInfo() {
    final deviceId = _currentRadioDeviceId;
    _vfoAChannelId = -1;
    bool isAprs = false;
    bool deemphasis = false;
    bool audioRelay = false;
    if (deviceId > 0) {
      final settings = DataBroker.getValueDynamic(deviceId, 'Settings');
      if (settings is Map) audioRelay = settings['autoRelayEn'] == true;
      if (settings is Map && settings['channelA'] is int) {
        final int channelA = settings['channelA'] as int;
        _vfoAChannelId = channelA;
        final channels = DataBroker.getValueDynamic(deviceId, 'Channels');
        if (channels is List) {
          for (final channel in channels) {
            if (channel is Map && channel['channelId'] == channelA) {
              isAprs = channel['name'] == 'APRS';
              // De-emphasis is on unless the channel bypasses it.
              deemphasis = channel['preDeEmphBypass'] != true;
              break;
            }
          }
        }
      }
    }
    _isVfoAAprs = isAprs;
    _vfoADeemphasis = deemphasis;
    _audioRelayEnabled = audioRelay;
  }

  /// Recompute the VFO A derived state when the current radio's Settings or
  /// Channels change (e.g. the user switches VFO A to/from the APRS channel or
  /// toggles de-emphasis on the channel).
  void _onVfoAInfoChanged(int deviceId, String name, Object? data) {
    if (deviceId != _currentRadioDeviceId) return;
    final bool prevAprs = _isVfoAAprs;
    final bool prevDeemphasis = _vfoADeemphasis;
    final int prevChannelId = _vfoAChannelId;
    final bool prevAudioRelay = _audioRelayEnabled;
    _updateVfoAInfo();
    if (mounted &&
        (prevAprs != _isVfoAAprs ||
            prevDeemphasis != _vfoADeemphasis ||
            prevChannelId != _vfoAChannelId ||
            prevAudioRelay != _audioRelayEnabled)) {
      setState(() {});
    }
  }

  /// Tracks the active software modem mode so the de-emphasis warning banner
  /// appears/disappears as the user enables/disables a software modem.
  void _onSoftwareModemModeChanged(int deviceId, String name, Object? data) {
    if (data is! String) return;
    final mode = data.toLowerCase();
    if (mode != _softwareModemMode && mounted) {
      setState(() => _softwareModemMode = mode);
    }
  }

  /// Reads the current AudioState of the radio shown in the Radio Panel.
  bool _readAudioState() {
    // EchoLink has no radio audio channel: voice transmit is enabled whenever a
    // QSO is up.
    if (_isEchoLink) return _echoLinkInQso;
    if (_isAllStar) return _allStarInCall;
    if (_currentRadioDeviceId <= 0) return false;
    return _broker.getValue<bool>(_currentRadioDeviceId, 'AudioState', false) ??
        false;
  }

  /// Reads the current Mute state of the radio shown in the Radio Panel.
  bool _readMuteState() {
    if (_currentRadioDeviceId <= 0) return false;
    return _broker.getValue<bool>(_currentRadioDeviceId, 'Mute', false) ??
        false;
  }

  /// Reads whether the current mute is an SSTV auto-mute for the radio shown in
  /// the Radio Panel.
  bool _readSstvAutoMuteState() {
    if (_currentRadioDeviceId <= 0) return false;
    return _broker.getValue<bool>(
          _currentRadioDeviceId,
          'SstvAutoMute',
          false,
        ) ??
        false;
  }

  /// Handles Mute changes for the radio shown in the Radio Panel.
  void _onMuteChanged(int deviceId, String name, Object? data) {
    if (!mounted || deviceId != _currentRadioDeviceId) return;
    if (data is bool) setState(() => _isMuted = data);
  }

  /// Handles SSTV auto-mute changes for the radio shown in the Radio Panel.
  void _onSstvAutoMuteChanged(int deviceId, String name, Object? data) {
    if (!mounted || deviceId != _currentRadioDeviceId) return;
    if (data is bool) setState(() => _sstvAutoMuted = data);
  }

  /// Un-mutes the radio shown in the Radio Panel.
  void _onUnMutePressed() {
    if (_currentRadioDeviceId <= 0) return;
    _broker.dispatch(
      deviceId: _currentRadioDeviceId,
      name: 'SetMute',
      data: false,
      store: false,
    );
  }

  // ---------------------------------------------------------------------------
  // Audio channel / processing / transmit
  // ---------------------------------------------------------------------------

  void _onAudioStateChanged(int deviceId, String name, Object? data) {
    if (deviceId != _currentRadioDeviceId) return;
    if (data is bool) {
      setState(() => _audioEnabled = data);
      _updatePttMic();
    }
  }

  void _onProcessingVoice(int deviceId, String name, Object? data) {
    if (data is! Map || !isRadioSpeechSupported) return;
    setState(() {
      _isListening = data['listening'] as bool? ?? false;
      _isProcessing = data['processing'] as bool? ?? false;
      _speechQueuedMs = data['queuedAudioMs'] as int? ?? 0;
      _speechDecodeMs = data['decodeMs'] as int? ?? 0;
      _speechOverloaded = data['overloaded'] == true;
      _speechError = data['error'] as String?;
    });
  }

  void _onVoiceTransmitStateChanged(int deviceId, String name, Object? data) {
    bool transmitting;
    bool isDataFrame = false;
    if (data is bool) {
      transmitting = data;
    } else if (data is Map) {
      transmitting =
          (data['transmitting'] ?? data['Transmitting']) as bool? ?? false;
      isDataFrame =
          (data['isDataFrame'] ?? data['IsDataFrame']) as bool? ?? false;
    } else {
      return;
    }
    // Data-frame (soft-modem packet) transmissions are not cancellable audio
    // playback like SSTV or an audio file, so they must not trigger the
    // transmitting UI / red Cancel button.
    if (isDataFrame) return;
    setState(() => _isTransmitting = transmitting);
  }

  void _onAllowTransmitChanged(int deviceId, String name, Object? data) {
    final int v = data is int ? data : int.tryParse('$data') ?? 1;
    setState(() => _allowTransmit = v != 0);
    _updatePttMic();
  }

  void _onSpeechToTextEnabledChanged(int deviceId, String name, Object? data) {
    if (data is bool) setState(() => _speechToTextEnabled = data);
  }

  void _onVoiceModelChanged(int deviceId, String name, Object? data) {
    _initSttModelStatus();
  }

  /// Binds (or re-binds) the STT model status listener for the currently
  /// selected model and updates [_sttModelReady].
  void _initSttModelStatus() {
    // Speech-to-text is not available on the web build (no on-device recognizer
    // and no bundled model), and probing platform/model state there hits
    // dart:io, so report it as not ready and skip the platform checks.
    if (!isRadioSpeechSupported) {
      _sttStatusNotifier?.removeListener(_onSttModelStatusChanged);
      _sttStatusNotifier = null;
      _sttModelReady = false;
      return;
    }
    // Android feeds PCM into the OS on-device recognizer, which downloads no
    // model into the app; readiness is a stable device capability (Android 13+
    // with an on-device recognizer), independent of whether speech-to-text is
    // currently enabled, so the toggle can always be re-enabled.
    if (Platform.isAndroid) {
      _sttStatusNotifier?.removeListener(_onSttModelStatusChanged);
      _sttStatusNotifier = null;
      AndroidSpeechToTextEngine.isDeviceSupported().then((supported) {
        if (!mounted) return;
        if (supported != _sttModelReady) {
          setState(() => _sttModelReady = supported);
        }
      });
      return;
    }
    // Remove previous listener if any.
    _sttStatusNotifier?.removeListener(_onSttModelStatusChanged);
    final modelId = SherpaModelManager.selectedModelId();
    _sttStatusNotifier =
        SherpaModelManager.statusOf(modelId) as ValueNotifier<SttModelStatus>;
    _sttModelReady = _sttStatusNotifier!.value.state == SttModelState.ready;
    _sttStatusNotifier!.addListener(_onSttModelStatusChanged);
    // Ensure the status is computed (it may still be notInstalled on first run).
    SherpaModelManager.refreshStatus(modelId);
  }

  void _onSttModelStatusChanged() {
    final ready = _sttStatusNotifier?.value.state == SttModelState.ready;
    if (ready != _sttModelReady) setState(() => _sttModelReady = ready);
  }

  ValueNotifier<SttModelStatus>? _sttStatusNotifier;

  void _onRecordingStateChanged(int deviceId, String name, Object? data) {
    if (data is bool) setState(() => _recordAudio = data);
  }

  void _onMorseDecodeEnabledChanged(int deviceId, String name, Object? data) {
    if (data is bool) setState(() => _decodeMorse = data);
  }

  void _onMicGainChanged(int deviceId, String name, Object? data) {
    final double? gain = data is double
        ? data
        : (data is int ? data.toDouble() : null);
    if (gain == null) return;
    _micGain = gain.clamp(1.0, 8.0);
    // Apply live so an in-progress PTT transmission picks up the new gain.
    SharedMicrophone.instance.gain = _micGain;
  }

  void _onInputDeviceChanged(int deviceId, String name, Object? data) {
    if (data is! String || data == _inputDeviceId) return;
    _inputDeviceId = data;
    // Re-point the shared microphone; it restarts if currently capturing.
    if (_micHandle != null) {
      unawaited(
        SharedMicrophone.instance.setDeviceId(data.isEmpty ? null : data),
      );
    }
  }

  void _onSelectedTabChanged(int deviceId, String name, Object? data) {
    final visible = data is String && data == 'Comms';
    if (visible != _isTabVisible) {
      setState(() {
        _isTabVisible = visible;
        if (!_isTabVisible) _dragOver = false;
      });
    }
  }

  // ---------------------------------------------------------------------------
  // Decoded text history
  // ---------------------------------------------------------------------------

  void _readFileTransfers(Object? data) {
    if (data is! List) return;
    _fileTransfers = [
      for (final row in data)
        if (row is Map)
          FileTransfer.restore(
            Map<String, dynamic>.from(row),
            recovering: false,
          ),
    ];
  }

  void _onFileTransfers(int deviceId, String name, Object? data) {
    if (!mounted) return;
    setState(() {
      _readFileTransfers(data);
      _mergeTransferMessages();
    });
  }

  void _mergeTransferMessages() {
    final ids = _fileTransfers.map((t) => 'file_transfer_${t.id}').toSet();
    _messages.removeWhere(
      (m) => m.id.startsWith('file_transfer_') && !ids.contains(m.id),
    );
    for (final t in _fileTransfers) {
      final id = 'file_transfer_${t.id}';
      final message = ChatMessage(
        id: id,
        route: '[${t.link.channel}] FILE ${t.source} -> ${t.file.destination}',
        senderCallsign: t.source,
        message: '',
        time: t.created,
        isSender: t.outgoing,
        icon: Icons.attach_file,
        tag: t,
        bubbleContent: FileTransferCard(
          transfer: t,
          enabled: !kIsWeb,
          onAction: (action) => _broker.dispatch(
            deviceId: 1,
            name: 'FileTransferAction',
            data: {'id': t.id, 'action': action},
            store: false,
          ),
          onSave: kIsWeb || t.savedPath == null ? null : () => _saveTransfer(t),
        ),
      );
      final index = _messages.indexWhere((m) => m.id == id);
      if (index >= 0) {
        _messages[index] = message;
      } else {
        final at = _messages.indexWhere((m) => m.time.isAfter(t.created));
        if (at < 0) {
          _messages.add(message);
        } else {
          _messages.insert(at, message);
        }
      }
    }
  }

  Future<void> _saveTransfer(FileTransfer transfer) async {
    try {
      final bytes = await File(transfer.savedPath!).readAsBytes();
      if (!mounted) return;
      final output = await FilePicker.saveFile(
        dialogTitle: AppLocalizations.of(context).fileTransferSave,
        fileName: transfer.file.name.replaceAll(
          RegExp(r'[<>:"/\\|?*\x00-\x1f]'),
          '_',
        ),
        bytes: bytes,
      );
      if (output != null && !Platform.isAndroid && !Platform.isIOS) {
        await File(output).writeAsBytes(bytes, flush: true);
      }
    } on FileSystemException catch (e) {
      _showFileTransferError(e.message);
    } on PlatformException catch (e) {
      _showFileTransferError(e.message ?? e.code);
    }
  }

  void _showFileTransferError(String detail) {
    _broker.logError('[File transfer] $detail');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).fileTransferError(detail)),
        ),
      );
    }
  }

  bool get _canTransferFile =>
      !kIsWeb &&
      _isPhysicalRadioSelected &&
      _currentRadioDeviceId >= 100 &&
      _allowTransmit &&
      !_isVfoAAprs &&
      !_isTransmitting &&
      !(_lockStates[_currentRadioDeviceId]?.isLocked ?? false);

  void _onVoiceTextCleared(int deviceId, String name, Object? data) {
    _historyTimeout?.cancel();
    setState(() {
      _messages.clear();
      _mergeTransferMessages();
      _historyRequestId = null;
      _historyBefore = null;
      _historyOverlap = {};
      _historyStarted = false;
      _historyHasMore = true;
      _historyLoading = false;
      _historyError = null;
    });
  }

  void _onVoiceTextHistoryLoaded(int deviceId, String name, Object? data) {
    // Only (re)load if we have nothing yet, to avoid duplicating entries.
    if (_messages.isEmpty) _loadDecodedTextHistory();
  }

  void _onRecordingsPruned(int deviceId, String name, Object? data) {
    if (!mounted || data is! List) return;
    final filenames = data.whereType<String>().toSet();
    setState(() {
      _messages.removeWhere(
        (message) =>
            message.icon == Icons.play_circle &&
            filenames.contains(message.filename),
      );
    });
  }

  /// True for APRS traffic on the "APRS" or "APRS-IS" channel, which belongs in
  /// the APRS tab rather than here.
  bool _isAprsChannelEntry(String encoding, String? channel) =>
      encoding == 'APRS' && (channel == 'APRS' || channel == 'APRS-IS');

  /// Handles a TextReady event by appending (or updating) a history entry.
  void _onTextReady(int deviceId, String name, Object? data) {
    if (data is! Map) return;
    final text = data['text'] as String?;
    final encoding = data['encoding'] as String? ?? 'Voice';
    // APRS-channel messages belong in the APRS tab; they are only kept in the
    // decoded-text history so Android Auto can surface them.
    if (_isAprsChannelEntry(encoding, data['channel'] as String?)) return;
    final allowEmpty =
        encoding == 'Recording' || encoding == 'Picture' || encoding == 'Ident';
    if ((text == null || text.isEmpty) && !allowEmpty) return;

    _appendVoiceHistory(
      text: text ?? '',
      originalText: data['originalText'] as String?,
      channel: data['channel'] as String? ?? '',
      time: _parseTime(data['time']),
      completed: data['completed'] as bool? ?? false,
      isReceived: data['isReceived'] as bool? ?? true,
      encoding: encoding,
      latitude: (data['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 0,
      source: data['source'] as String?,
      destination: data['destination'] as String?,
      duration: data['duration'] as int? ?? 0,
      filename: data['filename'] as String?,
      wpm: data['wpm'] as int?,
      keyType: data['keyType'] as String?,
      sarsat: data['sarsat'] is Map
          ? Sarsat1gDetails.fromJson(data['sarsat'] as Map)
          : null,
      radiosonde: data['radiosonde'] is Map
          ? RadiosondeDetails.fromJson(data['radiosonde'] as Map)
          : null,
      sstvSignalReport: data['sstvSignalReport'] is Map
          ? SstvSignalReport.fromJson(data['sstvSignalReport'] as Map)
          : null,
      updateKey: data['updateKey'] as String?,
    );
  }

  /// Appends a completed entry, or updates the single in-progress entry.
  void _appendVoiceHistory({
    required String text,
    String? originalText,
    required String channel,
    required DateTime time,
    required bool completed,
    required bool isReceived,
    required String encoding,
    double latitude = 0,
    double longitude = 0,
    String? source,
    String? destination,
    int duration = 0,
    String? filename,
    int? wpm,
    String? keyType,
    Sarsat1gDetails? sarsat,
    RadiosondeDetails? radiosonde,
    SstvSignalReport? sstvSignalReport,
    String? updateKey,
  }) {
    final hasLocation = latitude != 0 || longitude != 0;
    final imagePath = _sstvImagePath(encoding, filename);
    // SSTV pictures show the mode/progress label in the header above the
    // bubble; the bubble itself contains only the image.
    final isPicture = encoding == 'Picture' && imagePath != null;
    final id =
        updateKey ??
        (completed
            ? 'live_${time.millisecondsSinceEpoch}_${_nextMessageId++}'
            : _partialMessageId);
    final message = ChatMessage(
      id: id,
      route: _formatRoute(
        channel,
        encoding,
        source: source,
        destination: destination,
        duration: duration,
        pictureLabel: isPicture ? text : null,
        sarsatCount: sarsat?.count ?? 1,
        radiosondeCount: radiosonde?.count ?? 1,
      ),
      senderCallsign: source ?? '',
      message: isPicture ? '' : text,
      time: time,
      isSender: !isReceived,
      latitude: hasLocation ? latitude : null,
      longitude: hasLocation ? longitude : null,
      icon: _iconForEncoding(encoding),
      iconColor: _iconColorForEncoding(encoding),
      filename: filename,
      imagePath: imagePath,
      tag: CommsMessageDetails(
        encoding: encoding,
        time: time,
        channel: channel,
        isReceived: isReceived,
        source: source,
        destination: destination,
        duration: duration,
        latitude: hasLocation ? latitude : null,
        longitude: hasLocation ? longitude : null,
        text: text,
        originalText: originalText,
        filename: filename,
        imagePath: imagePath,
        wpm: wpm,
        keyType: keyType,
        sarsat: sarsat,
        radiosonde: radiosonde,
        sstvSignalReport: sstvSignalReport,
      ),
    );
    setState(() {
      _messages.removeWhere((m) => m.id == _partialMessageId);
      final idx = _messages.indexWhere((m) => m.id == id);
      if (idx >= 0) {
        _messages[idx] = message;
      } else if (updateKey?.startsWith('stt_') ?? false) {
        final position = _messages.indexWhere((m) => m.time.isAfter(time));
        if (position < 0) {
          _messages.add(message);
        } else {
          _messages.insert(position, message);
        }
      } else {
        _messages.add(message);
      }
      if (!_historyStarted && _messages.length > _maxMessages) {
        _messages.removeRange(0, _messages.length - _maxMessages);
      }
    });
  }

  /// Loads the persisted decoded text history (and any in-progress entry) from
  /// the Data Broker into the message list.
  void _loadDecodedTextHistory() {
    final loaded = <ChatMessage>[];

    final history = DataBroker.getValueDynamic(1, 'DecodedTextHistory');
    if (history is List) {
      for (final raw in history) {
        if (raw is! Map) continue;
        final entry = _entryToMessage(
          raw,
          completed: true,
          index: loaded.length,
        );
        if (entry != null) loaded.add(entry);
      }
    }

    final current = DataBroker.getValueDynamic(1, 'CurrentDecodedTextEntry');
    if (current is Map) {
      final entry = _entryToMessage(
        current,
        completed: false,
        index: loaded.length,
      );
      if (entry != null) loaded.add(entry);
    }

    setState(() {
      _messages
        ..clear()
        ..addAll(loaded);
      _mergeTransferMessages();
    });
  }

  /// Converts a stored history entry map into a [ChatMessage], or null if it
  /// should be skipped (empty text for a textual encoding).
  ChatMessage? _entryToMessage(
    Map raw, {
    required bool completed,
    required int index,
    int? storedId,
  }) {
    final text = (raw['text'] as String?)?.trim() ?? '';
    final encoding = raw['encoding'] as String? ?? 'Voice';
    if (text.isEmpty && encoding != 'Recording' && encoding != 'Ident') {
      return null;
    }
    final channel = raw['channel'] as String? ?? '';
    // APRS-channel messages are shown only in the APRS tab (kept in history for
    // Android Auto).
    if (_isAprsChannelEntry(encoding, channel)) return null;
    final isReceived = raw['isReceived'] as bool? ?? true;
    final source = raw['source'] as String?;
    final destination = raw['destination'] as String?;
    final duration = raw['duration'] as int? ?? 0;
    final latitude = (raw['latitude'] as num?)?.toDouble() ?? 0;
    final longitude = (raw['longitude'] as num?)?.toDouble() ?? 0;
    final time = _parseTime(raw['time']);
    final hasLocation = latitude != 0 || longitude != 0;
    final filename = raw['filename'] as String?;
    final wpm = raw['wpm'] as int?;
    final keyType = raw['keyType'] as String?;
    final sarsat = raw['sarsat'] is Map
        ? Sarsat1gDetails.fromJson(raw['sarsat'] as Map)
        : null;
    final radiosonde = raw['radiosonde'] is Map
        ? RadiosondeDetails.fromJson(raw['radiosonde'] as Map)
        : null;
    final imagePath = _sstvImagePath(encoding, filename);
    // SSTV pictures show the mode label in the header; the bubble is image-only.
    final sstvSignalReport = raw['sstvSignalReport'] is Map
        ? SstvSignalReport.fromJson(raw['sstvSignalReport'] as Map)
        : null;
    final isPicture = encoding == 'Picture' && imagePath != null;

    final id = storedId != null
        ? 'stored_comms_$storedId'
        : raw['updateKey'] is String
        ? raw['updateKey'] as String
        : sarsat != null
        ? 'sarsat_${sarsat.hexId}_${time.millisecondsSinceEpoch}'
        : radiosonde != null
        ? 'radiosonde_${radiosonde.sondeId}_${time.millisecondsSinceEpoch}'
        : (completed
              ? '${time.millisecondsSinceEpoch}_$index'
              : _partialMessageId);
    return ChatMessage(
      id: id,
      route: _formatRoute(
        channel,
        encoding,
        source: source,
        destination: destination,
        duration: duration,
        pictureLabel: isPicture ? text : null,
        sarsatCount: sarsat?.count ?? 1,
        radiosondeCount: radiosonde?.count ?? 1,
      ),
      senderCallsign: source ?? '',
      message: isPicture ? '' : text,
      time: time,
      isSender: !isReceived,
      latitude: hasLocation ? latitude : null,
      longitude: hasLocation ? longitude : null,
      icon: _iconForEncoding(encoding),
      iconColor: _iconColorForEncoding(encoding),
      filename: filename,
      imagePath: imagePath,
      tag: CommsMessageDetails(
        encoding: encoding,
        time: time,
        channel: channel,
        isReceived: isReceived,
        source: source,
        destination: destination,
        duration: duration,
        latitude: hasLocation ? latitude : null,
        longitude: hasLocation ? longitude : null,
        text: text,
        originalText: raw['originalText'] as String?,
        filename: filename,
        imagePath: imagePath,
        wpm: wpm,
        keyType: keyType,
        sarsat: sarsat,
        radiosonde: radiosonde,
        sstvSignalReport: sstvSignalReport,
      ),
    );
  }

  DateTime _parseTime(Object? value) {
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  /// Builds the route/header string for a history entry (mirrors the C# FormatRoute).
  String _formatRoute(
    String channel,
    String encoding, {
    String? source,
    String? destination,
    int duration = 0,
    String? pictureLabel,
    int sarsatCount = 1,
    int radiosondeCount = 1,
  }) {
    var encodingStr = _encodingDisplayName(encoding);
    if (encoding == 'Sarsat' && sarsatCount >= 2) {
      encodingStr = 'SARSAT x$sarsatCount';
    }
    if (encoding == 'Radiosonde' && radiosondeCount >= 2) {
      encodingStr = 'Radiosonde x$radiosondeCount';
    }
    if (encoding == 'Recording') {
      encodingStr = duration > 0
          ? 'Recording ${formatDurationCompact(Duration(seconds: duration))}'
          : 'Recording';
      // Recordings show the channel name before the encoding, e.g.
      // "[MyHomeChannel] Recording 10s".
      return channel.isNotEmpty ? '[$channel] $encodingStr' : encodingStr;
    }
    // SSTV pictures show their mode/progress label (e.g. "Robot 36 Color")
    // in the header instead of the generic "SSTV" tag.
    if (encoding == 'Picture' &&
        pictureLabel != null &&
        pictureLabel.isNotEmpty) {
      encodingStr = pictureLabel;
    }
    var callsignPart = '';
    if (source != null && source.isNotEmpty) {
      callsignPart = (destination != null && destination.isNotEmpty)
          ? ' $source > $destination'
          : ' $source';
    }
    if (channel.isEmpty) return '$encodingStr$callsignPart';
    if (encoding == 'Ident') callsignPart = '$callsignPart ⚑';
    return '[$channel] $encodingStr$callsignPart';
  }

  String _encodingDisplayName(String encoding) {
    switch (encoding) {
      case 'VoiceClip':
        return 'Clip';
      case 'AX25':
        return 'AX.25';
      case 'BSS':
        return 'Chat';
      case 'Picture':
        return 'SSTV';
      case 'Sarsat':
        return 'SARSAT';
      default:
        return encoding;
    }
  }

  IconData? _iconForEncoding(String encoding) {
    switch (encoding) {
      case 'Recording':
        return Icons.play_circle;
      case 'Picture':
        return Icons.image;
      case 'Sarsat':
        return Icons.sos;
      case 'Radiosonde':
        return Icons.close; // treasure-map style "X"
      default:
        return null;
    }
  }

  /// Distress colour for SARSAT beacon icons; null uses the default theme tint.
  Color? _iconColorForEncoding(String encoding) => encoding == 'Sarsat'
      ? Colors.red
      : encoding == 'Radiosonde'
      ? Colors.lightBlue
      : null;

  /// Semi-transparent overlay shown over the chat area while a radio channel is
  /// being dragged onto the tab, hinting that dropping will share the channel.
  Widget _buildChannelDropOverlay() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.amber.shade700, width: 2),
        color: Colors.amber.withValues(alpha: 0.12),
      ),
      alignment: Alignment.center,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.amber.shade700,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          AppLocalizations.of(context).aprsDropShare,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  /// Called when a radio channel is dropped onto the tab. Encodes it as a
  /// channel-share token and inserts it into the message box so the operator
  /// can add a note and send it (chat mode carries it to another HTCommander).
  void _onChannelDropped(radio.RadioChannelInfo channel) {
    if (_currentMode != VoiceTransmitMode.chat) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).commsSwitchChatShare),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }
    _insertIntoMessage(ChannelShare.encode(channel));
  }

  /// Inserts [snippet] into the message box at the caret, adding surrounding
  /// spaces so it stays a self-contained token, then refocuses the input.
  void _insertIntoMessage(String snippet) {
    final text = _messageController.text;
    final sel = _messageController.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    final before = text.substring(0, start);
    final after = text.substring(end);
    final spaceBefore = before.isNotEmpty && !before.endsWith(' ') ? ' ' : '';
    final spaceAfter = after.isNotEmpty && !after.startsWith(' ') ? ' ' : '';
    final insert = '$spaceBefore$snippet$spaceAfter';
    final caret = before.length + insert.length;
    _messageController.value = TextEditingValue(
      text: before + insert + after,
      selection: TextSelection.collapsed(offset: caret),
    );
    _messageFocusNode.requestFocus();
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    if (!_canSend) {
      _showSendDisabledHint();
      return;
    }

    switch (_currentMode) {
      case VoiceTransmitMode.chat:
        // Chat uses the radio's internal modem, so send directly to the
        // connected radio device (works even when audio is not enabled).
        _broker.dispatch(
          deviceId: _currentRadioDeviceId,
          name: 'Chat',
          data: text,
          store: false,
        );
        break;
      case VoiceTransmitMode.speak:
        // The voice handler synthesizes the speech PCM and transmits it.
        // Dispatch to the connected radio device (100+) directly, because the
        // voice handler is never "enabled" in this build so it has no target
        // radio of its own (same as Morse).
        _broker.dispatch(
          deviceId: _currentRadioDeviceId,
          name: 'Speak',
          data: text,
          store: false,
        );
        break;
      case VoiceTransmitMode.morse:
        // The voice handler generates the Morse tone PCM and transmits it.
        // Dispatch to the connected radio device (100+) directly, because the
        // voice handler is never "enabled" in this build so it has no target
        // radio of its own.
        _broker.dispatch(
          deviceId: _currentRadioDeviceId,
          name: 'Morse',
          data: text,
          store: false,
        );
        break;
      case VoiceTransmitMode.dtmf:
        _sendDtmf(text);
        break;
      case VoiceTransmitMode.ptt:
        // PTT has no text input; transmission is handled by the hold button.
        break;
      case VoiceTransmitMode.morseKey:
        // Morse Key has no text input; keying is handled by key events.
        break;
      case VoiceTransmitMode.none:
        // Listen-only mode; nothing to send.
        break;
    }

    _messageController.clear();
    // Return focus to the input so the user can keep typing.
    _messageFocusNode.requestFocus();
  }

  /// Shows a brief hint explaining why a message can't be sent in the current
  /// mode, so pressing Send is never silently ignored.
  void _showSendDisabledHint() {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final String message;
    if (_isAprsSatellite) {
      message = l10n.commsAprsSatelliteUseAprsTab;
    } else if (_isVfoAAprs) {
      message = l10n.commsTransmitDisabledAprs;
    } else if (_isTransmitting) {
      message = l10n.commsWaitTransmission;
    } else if (_currentMode == VoiceTransmitMode.chat) {
      message = l10n.commsConnectRadioChat;
    } else if (_currentMode == VoiceTransmitMode.speak &&
        (_isEchoLink || _isAllStar) &&
        !_isCurrentRadioConnected) {
      message = l10n.commsNoRadioVoice;
    } else {
      message = l10n.commsEnableAudioMode;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }

  /// Generates DTMF dual-tone PCM for [digits] locally and transmits it to the
  /// connected radio. Mirrors the C# DMTF case in `VoiceTabUserControl`.
  void _sendDtmf(String digits) {
    final deviceId = _currentRadioDeviceId;
    if (deviceId <= 0) return;

    // Generate 8-bit unsigned PCM, then convert to little-endian 16-bit signed.
    final pcm8 = DtmfEngine.generateDtmfPcm(digits);
    if (pcm8.isEmpty) return;
    final pcm16 = Uint8List(pcm8.length * 2);
    for (int i = 0; i < pcm8.length; i++) {
      final int s = (pcm8[i] - 128) << 8;
      pcm16[i * 2] = s & 0xFF;
      pcm16[i * 2 + 1] = (s >> 8) & 0xFF;
    }

    _broker.dispatch(
      deviceId: deviceId,
      name: 'TransmitVoicePCM',
      data: <String, Object?>{'data': pcm16, 'playLocally': true},
      store: false,
    );
  }

  // ---------------------------------------------------------------------------
  // Morse Key mode
  // ---------------------------------------------------------------------------

  void _onMorseKeySettingsChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    if (data is Map) {
      setState(() => _morseKeySettings = MorseKeySettings.fromJson(data));
    }
  }

  void _onMorseKeyStateChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    if (data is! Map) return;
    final transmitting = data['transmitting'] == true;
    final keyDown = data['keyDown'] == true;
    if (transmitting == _morseKeyTransmitting && keyDown == _morseKeyDown) {
      return;
    }
    setState(() {
      _morseKeyTransmitting = transmitting;
      _morseKeyDown = keyDown;
    });
  }

  /// Whether Live morse can be used right now (needs the audio channel, a
  /// connected radio, and a channel that is free to transmit on).
  bool get _canMorseLive =>
      _audioEnabled &&
      _isCurrentRadioConnected &&
      !_isRadioLocked &&
      !_isVfoAAprs;

  /// Switches the Morse Key sub-mode (Off/Test/Live) and notifies the handler.
  void _setMorseKeyMode(MorseKeyMode mode) {
    if (mode == MorseKeyMode.live && !_canMorseLive) {
      _showSendDisabledHint();
      return;
    }
    setState(() {
      _morseKeyMode = mode;
      if (mode == MorseKeyMode.off) {
        _morseKeyTransmitting = false;
        _morseKeyDown = false;
      }
    });
    _broker.dispatch(
      deviceId: 0,
      name: 'MorseKeyMode',
      data: <String, Object?>{
        'mode': morseKeyModeToString(mode),
        'radioDeviceId': _currentRadioDeviceId,
      },
      store: false,
    );
    // Reclaim keyboard focus so key events reach the morse handler.
    _rootFocusNode.requestFocus();
  }

  /// Forwards a morse key up/down to the MorseKeyHandler.
  void _dispatchMorseInput(String input, bool down) {
    _broker.dispatch(
      deviceId: 0,
      name: 'MorseKeyInput',
      data: <String, Object?>{'input': input, 'down': down},
      store: false,
    );
  }

  /// Handles keyboard events while in Morse Key mode, translating the configured
  /// keys into morse key up/down events.
  KeyEventResult _handleMorseKey(KeyEvent event) {
    if (_morseKeyMode == MorseKeyMode.off) return KeyEventResult.ignored;
    final key = event.logicalKey;
    String? input;
    if (key == morseBindingLogicalKey(_morseKeySettings.primaryBinding)) {
      input = 'primary';
    } else if (_morseKeySettings.keyType == MorseKeyType.paddle &&
        key == morseBindingLogicalKey(_morseKeySettings.secondaryBinding)) {
      input = 'secondary';
    }
    if (input == null) return KeyEventResult.ignored;
    if (event is KeyDownEvent) {
      _dispatchMorseInput(input, true);
      return KeyEventResult.handled;
    }
    if (event is KeyUpEvent) {
      _dispatchMorseInput(input, false);
      return KeyEventResult.handled;
    }
    // Swallow auto-repeat while a key is held.
    if (event is KeyRepeatEvent) return KeyEventResult.handled;
    return KeyEventResult.ignored;
  }

  /// Whether the input field and Send button should be enabled. In Chat mode
  /// the radio's internal modem is used, so a connected radio is sufficient;
  /// voice modes require audio to be enabled or an active internet call.
  bool get _canSend {
    if (_isTransmitting) return false;
    if (_isRadioLocked) return false;
    if (_isVfoAAprs) return false;
    if (_currentMode == VoiceTransmitMode.chat) {
      return _isCurrentRadioConnected;
    }
    if (_currentMode == VoiceTransmitMode.speak) {
      return _allowTransmit && _speechModeSupported && _audioEnabled;
    }
    return _audioEnabled;
  }

  // ---------------------------------------------------------------------------
  // PTT (push-to-talk) live microphone transmission
  // ---------------------------------------------------------------------------

  /// Whether push-to-talk can be used right now (audio channel enabled, a radio
  /// connected, the platform supports microphone capture, and no other
  /// transmission is in progress).
  bool get _canPtt =>
      _audioEnabled &&
      _isCurrentRadioConnected &&
      MicrophoneCapture.isSupported &&
      !_isRadioLocked &&
      !_isVfoAAprs &&
      (!_isTransmitting || _pttActive);

  /// Whether the microphone should be kept warm: while PTT mode is selected and
  /// usable. Keeping it running avoids the audio-input warm-up latency on the
  /// first press, which would otherwise truncate (and discard) the first
  /// recording.
  bool get _shouldWarmPttMic =>
      _currentMode == VoiceTransmitMode.ptt &&
      _allowTransmit &&
      _audioEnabled &&
      _isCurrentRadioConnected &&
      MicrophoneCapture.isSupported;

  /// Starts or stops the warm microphone to match the current PTT state.
  void _updatePttMic() {
    if (_shouldWarmPttMic) {
      _startPttMic();
    } else {
      _stopPttMic();
    }
  }

  /// Starts (warms up) microphone capture so the first press transmits without
  /// the audio-input start-up delay. Audio is only forwarded to the radio while
  /// the PTT button is held (see [_onPttPcm]).
  Future<void> _startPttMic() async {
    if (!SharedMicrophone.isSupported) return;
    if (_micHandle != null || _pttStarting) return;
    _pttStarting = true;
    SharedMicrophone.instance.gain = _micGain;
    await SharedMicrophone.instance.setDeviceId(
      _inputDeviceId.isEmpty ? null : _inputDeviceId,
    );
    final handle = await SharedMicrophone.instance.acquire(_onPttPcm);
    _micHandle = handle;
    _pttStarting = false;
    if (!mounted) {
      await handle?.cancel();
      _micHandle = null;
      return;
    }
    if (handle == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(SharedMicrophone.instance.failureMessage),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  /// Stops the warm microphone (e.g. when leaving PTT mode or disconnecting).
  Future<void> _stopPttMic() async {
    // The hardware is going away, so no drain is possible: finalize any
    // in-progress (or still-draining) transmission immediately.
    _pttDrainTimer?.cancel();
    _pttDrainTimer = null;
    if (_pttActive || _pttForwarding) {
      _pttActive = false;
      _pttForwarding = false;
      _releasePttHold();
    }
    await _micHandle?.cancel();
    _micHandle = null;
  }

  /// Begins transmitting captured microphone audio. Called when the PTT button
  /// is pressed and held. The microphone is already warm in PTT mode, so the
  /// first chunk is sent without start-up latency.
  Future<void> _startPtt() async {
    if (_pttActive) return;
    if (!_canPtt) {
      _showPttDisabledHint();
      return;
    }
    // A new press cancels any pending post-release drain from the previous one
    // so the two transmissions merge into a single continuous run.
    _pttDrainTimer?.cancel();
    _pttDrainTimer = null;
    // Ensure the microphone is running (normally already warm in PTT mode).
    await _startPttMic();
    if (!mounted || _micHandle == null) return;
    _pttForwarding = true;
    setState(() => _pttActive = true);
  }

  /// Stops transmitting (the button was released) while keeping the microphone
  /// warm for the next press. Audio already captured but still buffered in the
  /// input pipeline keeps being forwarded for a short drain window so the last
  /// fraction of a second isn't cut off before the transmission is finalized.
  Future<void> _stopPtt() async {
    if (!_pttActive) return;
    if (mounted) {
      setState(() => _pttActive = false);
    } else {
      _pttActive = false;
    }
    // Keep forwarding buffered audio, then finalize the run after the drain.
    _pttDrainTimer?.cancel();
    _pttDrainTimer = Timer(const Duration(milliseconds: _pttDrainMs), () {
      _pttDrainTimer = null;
      if (!_pttForwarding) return;
      _pttForwarding = false;
      _releasePttHold();
    });
  }

  /// Releases the radio transmission hold so the radio finalizes the single
  /// audio run once any remaining queued PCM has been sent.
  void _releasePttHold() {
    final deviceId = _currentRadioDeviceId;
    if (deviceId <= 0) return;
    _broker.dispatch(
      deviceId: deviceId,
      name: 'TransmitVoicePCM',
      data: <String, Object?>{'hold': false},
      store: false,
    );
  }

  /// Streams a chunk of captured 32 kHz / 16-bit / mono microphone PCM to the
  /// radio. The microphone runs continuously while in PTT mode, but audio is
  /// only forwarded to the radio while the PTT button is held.
  void _onPttPcm(Uint8List pcm16) {
    if (!_pttForwarding) return;
    final deviceId = _currentRadioDeviceId;
    if (deviceId <= 0) return;
    _broker.dispatch(
      deviceId: deviceId,
      name: 'TransmitVoicePCM',
      data: <String, Object?>{
        'data': pcm16,
        'playLocally': false,
        'hold': true,
      },
      store: false,
    );
  }

  /// Shows a brief hint explaining why PTT can't be used right now.
  void _showPttDisabledHint() {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final String message;
    if (_isAprsSatellite) {
      message = l10n.commsAprsSatelliteUseAprsTab;
    } else if (_isVfoAAprs) {
      message = l10n.commsTransmitDisabledAprs;
    } else if (!MicrophoneCapture.isSupported) {
      message = l10n.commsMicNotSupported;
    } else if (!_isCurrentRadioConnected) {
      message = l10n.commsConnectRadioPtt;
    } else if (!_audioEnabled) {
      message = l10n.commsEnableAudioPtt;
    } else {
      message = l10n.commsWaitTransmission;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }

  /// The label shown on the Send button, reflecting the current transmit mode
  /// so the user can tell at a glance what pressing it will do.
  String get _sendButtonLabel {
    switch (_currentMode) {
      case VoiceTransmitMode.speak:
        return AppLocalizations.of(context).commsModeSpeak;
      case VoiceTransmitMode.morse:
        return AppLocalizations.of(context).commsModeMorse;
      case VoiceTransmitMode.dtmf:
        return AppLocalizations.of(context).commsModeDtmf;
      case VoiceTransmitMode.chat:
        return AppLocalizations.of(context).commsModeChat;
      case VoiceTransmitMode.ptt:
        return AppLocalizations.of(context).commonSend;
      case VoiceTransmitMode.morseKey:
        return AppLocalizations.of(context).commonSend;
      case VoiceTransmitMode.none:
        return AppLocalizations.of(context).commonSend;
    }
  }

  /// Serializes a [VoiceTransmitMode] to its stored string name.
  static String _modeToName(VoiceTransmitMode mode) {
    switch (mode) {
      case VoiceTransmitMode.chat:
        return 'chat';
      case VoiceTransmitMode.speak:
        return 'speak';
      case VoiceTransmitMode.morse:
        return 'morse';
      case VoiceTransmitMode.dtmf:
        return 'dtmf';
      case VoiceTransmitMode.ptt:
        return 'ptt';
      case VoiceTransmitMode.morseKey:
        return 'morsekey';
      case VoiceTransmitMode.none:
        return 'none';
    }
  }

  /// Parses a [VoiceTransmitMode] from its stored string name, defaulting to
  /// chat when unknown or absent.
  static VoiceTransmitMode _modeFromName(String? name) {
    switch (name) {
      case 'speak':
        return VoiceTransmitMode.speak;
      case 'morse':
        return VoiceTransmitMode.morse;
      case 'dtmf':
        return VoiceTransmitMode.dtmf;
      case 'ptt':
        return VoiceTransmitMode.ptt;
      case 'morsekey':
        return VoiceTransmitMode.morseKey;
      case 'none':
        return VoiceTransmitMode.none;
      case 'chat':
      default:
        return VoiceTransmitMode.chat;
    }
  }

  /// Updates the current transmit mode and persists it (device 0) so it is
  /// restored the next time the application loads.
  void _setMode(VoiceTransmitMode mode) {
    // Leaving Morse Key mode turns the key off so the transmitter can't stay
    // keyed from a stale sub-mode.
    if (mode != VoiceTransmitMode.morseKey &&
        _morseKeyMode != MorseKeyMode.off) {
      _setMorseKeyMode(MorseKeyMode.off);
    }
    if (_currentMode != mode) setState(() => _currentMode = mode);
    _broker.dispatch(
      deviceId: 0,
      name: 'VoiceTransmitMode',
      data: _modeToName(mode),
      store: true,
    );
    // Start/stop the warm microphone to match the new mode.
    _updatePttMic();
  }

  void _onEnable() {
    // Toggle the audio channel of the radio shown in the Radio Panel. The UI
    // updates when the 'AudioState' broker value changes in response.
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

  void _cancelTransmit() {
    final target = _currentRadioDeviceId;
    if (target <= 0) return;
    _broker.dispatch(
      deviceId: target,
      name: 'CancelVoiceTransmit',
      data: null,
      store: false,
    );
  }

  Future<void> _exportConversation(CommsExportFormat format) =>
      saveMessagesToFile(context, List.of(_messages), format, 'comms');

  void _showHistorySearch() {
    showDialog<void>(
      context: context,
      builder: (_) => CommsHistorySearchDialog(
        messageBuilder: (data, id) =>
            _entryToMessage(data, completed: true, index: id, storedId: id),
        onMessageDoubleTap: _onMessageDoubleTap,
        onMessageContextMenu: _onMessageContextMenu,
      ),
    );
  }

  String _historyMessageKey(ChatMessage message) {
    final details = message.tag as CommsMessageDetails;
    return jsonEncode([
      details.time.millisecondsSinceEpoch,
      details.encoding,
      details.channel,
      details.isReceived,
      details.text.trim(),
      details.source,
      details.destination,
      details.duration,
      details.latitude,
      details.longitude,
      details.filename,
      details.wpm,
      details.keyType,
      details.sarsat?.toJson(),
      details.radiosonde?.toJson(),
    ]);
  }

  void _loadOlderHistory() {
    if (_historyLoading || !_historyHasMore) return;
    if (!_historyStarted) {
      final completed = _messages.where(
        (message) => message.id != _partialMessageId,
      );
      if (completed.isNotEmpty) {
        final oldest = completed
            .map((message) => message.time.millisecondsSinceEpoch)
            .reduce((a, b) => a < b ? a : b);
        // Include the boundary millisecond, then subtract its live entries.
        // A timestamp alone cannot distinguish multiple rows at the boundary.
        _historyBefore = [oldest + 1, 0];
        for (final message in completed) {
          if (message.time.millisecondsSinceEpoch != oldest) continue;
          final key = _historyMessageKey(message);
          _historyOverlap.update(key, (count) => count + 1, ifAbsent: () => 1);
        }
      }
      _historyStarted = true;
    }
    setState(() {
      _historyLoading = true;
      _historyError = null;
      _historyRequestId = '$_historyClientId-${_historySerial++}';
    });
    _historyTimeout?.cancel();
    _historyTimeout = Timer(const Duration(seconds: 15), () {
      _failHistory(TimeoutException('Stored history request timed out'));
    });
    _broker.dispatch(
      deviceId: 1,
      name: 'RequestStoredChatHistory',
      store: false,
      data: {
        'requestId': _historyRequestId,
        'source': 'comms',
        'before': _historyBefore,
      },
    );
  }

  void _onStoredHistoryPage(int deviceId, String name, Object? data) {
    if (!mounted ||
        _historyRequestId == null ||
        data is! Map ||
        data['requestId'] != _historyRequestId) {
      return;
    }
    _historyTimeout?.cancel();
    if (data['error'] != null) {
      _failHistory(StateError(data['error'].toString()));
      return;
    }
    try {
      final entries = data['entries'] as List;
      final older = <ChatMessage>[];
      final overlap = Map.of(_historyOverlap);
      for (final entry in entries.reversed) {
        final row = entry as Map;
        final message = _entryToMessage(
          row['data'] as Map,
          completed: true,
          index: row['id'] as int,
          storedId: row['id'] as int,
        );
        if (message == null) continue;
        final key = _historyMessageKey(message);
        final count = overlap[key] ?? 0;
        if (count > 0) {
          overlap[key] = count - 1;
        } else {
          older.add(message);
        }
      }
      final before = (data['before'] as List?)?.cast<int>();
      final hasMore = data['hasMore'] == true;
      if (hasMore &&
          (before == null ||
              before.length != 2 ||
              (_historyBefore != null &&
                  (before[0] > _historyBefore![0] ||
                      (before[0] == _historyBefore![0] &&
                          before[1] >= _historyBefore![1]))))) {
        throw StateError('Stored history cursor did not advance');
      }
      setState(() {
        _messages.insertAll(0, older.reversed);
        _historyOverlap = overlap;
        _historyBefore = before;
        _historyHasMore = hasMore;
        _historyLoading = false;
        _historyRequestId = null;
      });
      if (older.isEmpty && hasMore) _loadOlderHistory();
    } catch (error) {
      _failHistory(error);
    }
  }

  void _failHistory(Object error) {
    _broker.logError('Comms stored history: $error');
    if (!mounted) return;
    setState(() {
      _historyLoading = false;
      _historyRequestId = null;
      _historyError = '$error';
    });
  }

  Widget? _buildHistoryHeader() {
    if (!_historyHasMore ||
        _broker.getValue<bool>(1, 'StoredChatHistoryAvailable', false) !=
            true) {
      return null;
    }
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        if (_historyError != null)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text('${l10n.commonError}: $_historyError'),
          ),
        if (_historyLoading)
          const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        else
          TextButton(
            onPressed: _loadOlderHistory,
            child: Text(
              _historyError == null ? l10n.chatShowMore : l10n.settingsRetry,
            ),
          ),
      ],
    );
  }

  Future<void> _confirmClearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context).commsClearHistory),
        content: Text(AppLocalizations.of(context).commsClearHistoryPrompt),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context).commonNo),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppLocalizations.of(context).commonYes),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      _broker.dispatch(
        deviceId: 1,
        name: 'ClearVoiceText',
        data: null,
        store: false,
      );
    }
  }

  void _onMessageTap(ChatMessage message) {
    // A recording header was tapped: open the playback dialog.
    if (message.icon == Icons.play_circle && message.filename != null) {
      _openRecordingPlayback(message.filename!);
      return;
    }
    // An SSTV picture was tapped: open it larger in a dialog.
    if (message.imagePath != null) {
      _showImage(message);
      return;
    }
    // Any other message does nothing on a single click.
  }

  void _onMessageDoubleTap(ChatMessage message) {
    // Double-clicking any message shows its details.
    _showMessageDetails(message);
  }

  /// Opens an SSTV picture larger in a dialog.
  void _showImage(ChatMessage message) {
    final imagePath = message.imagePath;
    if (imagePath == null) return;
    showDialog<void>(
      context: context,
      builder: (context) => ImageViewDialog(
        filePath: imagePath,
        title: message.message.isNotEmpty ? message.message : null,
      ),
    );
  }

  /// Resolves the full path of a recording (in the application-support
  /// "recordings" folder) and shows the playback dialog.
  Future<void> _openRecordingPlayback(
    String filename, {
    bool autoPlay = false,
  }) async {
    if (kIsWeb) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).commsRecordingWebUnavailable,
          ),
        ),
      );
      return;
    }
    final dir = await RecordingStorage.directory();
    final fullPath = '${dir.path}${Platform.pathSeparator}$filename';
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (context) =>
          RecordingPlaybackDialog(filePath: fullPath, autoPlay: autoPlay),
    );
  }

  void _onMessageContextMenu(ChatMessage message, Offset globalPosition) async {
    if (message.tag is FileTransfer) return;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final hasLocation =
        message.latitude != null &&
        message.longitude != null &&
        (message.latitude != 0 || message.longitude != 0);
    final isImage = message.imagePath != null;
    final isRecording =
        message.icon == Icons.play_circle && message.filename != null;
    final hasChannel = ChannelShare.findAll(message.message).isNotEmpty;

    final selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        globalPosition & const Size(1, 1),
        Offset.zero & overlay.size,
      ),
      items: [
        if (isImage)
          PopupMenuItem<String>(
            value: 'showImage',
            child: Text(AppLocalizations.of(context).commsShowImage),
          ),
        if (isRecording)
          PopupMenuItem<String>(
            value: 'playRecording',
            child: Text(AppLocalizations.of(context).commsPlayRecording),
          ),
        if ((isImage || isRecording) && !kIsWeb)
          PopupMenuItem<String>(
            value: 'saveAs',
            child: Text(AppLocalizations.of(context).commsSaveAsMenu),
          ),
        PopupMenuItem<String>(
          value: 'details',
          child: Text(AppLocalizations.of(context).aprsDetails),
        ),
        if (hasLocation)
          PopupMenuItem<String>(
            value: 'location',
            child: Text(AppLocalizations.of(context).commsShowLocation),
          ),
        PopupMenuItem<String>(
          value: 'copyMessage',
          child: Text(AppLocalizations.of(context).aprsCopyMessage),
        ),
        if (hasChannel)
          PopupMenuItem<String>(
            value: 'copyChannel',
            child: Text(AppLocalizations.of(context).aprsCopyChannel),
          ),
        PopupMenuItem<String>(
          value: 'copyCallsign',
          child: Text(AppLocalizations.of(context).aprsCopyCallsign),
        ),
        PopupMenuItem<String>(
          value: 'lookup',
          child: Text(AppLocalizations.of(context).callsignLookup),
        ),
      ],
    );

    if (selected == null || !mounted) return;
    switch (selected) {
      case 'showImage':
        _showImage(message);
        break;
      case 'playRecording':
        if (message.filename != null) {
          _openRecordingPlayback(message.filename!);
        }
        break;
      case 'saveAs':
        _saveAs(message);
        break;
      case 'details':
        _showMessageDetails(message);
        break;
      case 'location':
        _showMessageLocation(message);
        break;
      case 'copyMessage':
        _copyMessage(message);
        break;
      case 'copyChannel':
        _copyChannel(message);
        break;
      case 'copyCallsign':
        Clipboard.setData(ClipboardData(text: message.senderCallsign));
        break;
      case 'lookup':
        CallsignLookupDialog.show(
          context,
          initialCallsign: message.senderCallsign,
        );
        break;
    }
  }

  /// Copies the first shared-channel token found in [message] to the clipboard
  /// so it can be pasted onto a radio channel slot.
  void _copyChannel(ChatMessage message) {
    final matches = ChannelShare.findAll(message.message);
    if (matches.isEmpty) return;
    final token = message.message.substring(
      matches.first.start,
      matches.first.end,
    );
    Clipboard.setData(ClipboardData(text: token));
  }

  /// Shows the message details dialog for a Comms message.
  void _showMessageDetails(ChatMessage message) {
    final details = message.tag;
    if (details is! CommsMessageDetails) return;
    final hasLocation =
        message.latitude != null &&
        message.longitude != null &&
        (message.latitude != 0 || message.longitude != 0);
    MessageDetailsDialog.show(
      context,
      details: details,
      onShowLocation: hasLocation ? () => _showMessageLocation(message) : null,
    );
  }

  /// Opens the location map dialog for a message, dropping a SARSAT marker for
  /// beacon messages. Shared by the message context menu and details dialog.
  void _showMessageLocation(ChatMessage message) {
    final tag = message.tag;
    final sarsat = tag is CommsMessageDetails ? tag.sarsat : null;
    final radiosonde = tag is CommsMessageDetails ? tag.radiosonde : null;
    final title = sarsat != null
        ? 'SARSAT ${sarsat.hexId}'
        : radiosonde != null
        ? (radiosonde.sondeId.isNotEmpty ? radiosonde.sondeId : 'Radiosonde')
        : (message.senderCallsign.isNotEmpty ? message.senderCallsign : null);
    final sarsatMarker = sarsat != null
        ? SarsatMarker(isTest: sarsat.isTest)
        : null;
    final Widget? centerMarker =
        sarsatMarker ?? (radiosonde != null ? const RadiosondeMarker() : null);
    final double markerWidth =
        sarsatMarker?.size ??
        (radiosonde != null ? const RadiosondeMarker().size : 30);
    final double markerHeight =
        sarsatMarker?.totalHeight ??
        (radiosonde != null ? const RadiosondeMarker().totalHeight : 30);
    showAprsLocationDialog(
      context,
      latitude: message.latitude!,
      longitude: message.longitude!,
      title: title,
      centerMarker: centerMarker,
      centerMarkerWidth: markerWidth,
      centerMarkerHeight: markerHeight,
    );
  }

  /// Prompts the user for a destination and saves the message's image or
  /// recording file to disk.
  Future<void> _saveAs(ChatMessage message) async {
    if (kIsWeb) return;
    final l10n = AppLocalizations.of(context);

    // Resolve the source file: an inline image or a stored recording.
    String? sourcePath;
    if (message.imagePath != null) {
      sourcePath = message.imagePath;
    } else if (message.icon == Icons.play_circle && message.filename != null) {
      final base = await getApplicationSupportDirectory();
      sourcePath =
          '${base.path}${Platform.pathSeparator}recordings'
          '${Platform.pathSeparator}${message.filename}';
    }
    if (sourcePath == null) return;

    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.commsFileNoLongerExists)));
      }
      return;
    }

    // Derive a default file name and extension from the source path.
    final baseName = sourcePath.split(Platform.pathSeparator).last;
    final dotIndex = baseName.lastIndexOf('.');
    final extension = dotIndex > 0 ? baseName.substring(dotIndex + 1) : '';

    // Web and mobile require the file bytes up front; the picker writes the
    // file itself. Desktop returns a path that we copy the source to.
    final needsBytes = kIsWeb || Platform.isAndroid || Platform.isIOS;
    Uint8List? sourceBytes;
    if (needsBytes) {
      try {
        sourceBytes = await sourceFile.readAsBytes();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.errorSavingFile(e.toString()))),
          );
        }
        return;
      }
    }

    String? outputPath;
    try {
      outputPath = await FilePicker.saveFile(
        dialogTitle: l10n.commsSaveAsTitle,
        fileName: baseName,
        type: extension.isNotEmpty ? FileType.custom : FileType.any,
        allowedExtensions: extension.isNotEmpty ? [extension] : null,
        bytes: sourceBytes,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.errorOpeningFileDialog(e.toString()))),
        );
      }
      return;
    }

    if (outputPath == null) return;

    // On web/mobile the picker already wrote the bytes to the chosen location.
    if (needsBytes) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.commonSavedTo(outputPath))));
      }
      return;
    }

    // Ensure the chosen path keeps the original extension.
    if (extension.isNotEmpty &&
        !outputPath.toLowerCase().endsWith('.${extension.toLowerCase()}')) {
      outputPath = '$outputPath.$extension';
    }

    try {
      await sourceFile.copy(outputPath);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.commonSavedTo(outputPath))));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.errorSavingFile(e.toString()))),
        );
      }
    }
  }

  /// Copies the message body to the clipboard. When the message carries an
  /// inline image, the image bytes are placed on the clipboard instead.
  Future<void> _copyMessage(ChatMessage message) async {
    final imagePath = message.imagePath;
    if (imagePath != null) {
      final file = File(imagePath);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        await Pasteboard.writeImage(bytes);
        return;
      }
    }
    await Clipboard.setData(ClipboardData(text: message.message));
  }

  /// Shows a small context menu (anchored at [globalPosition]) that lets the
  /// user switch the transmit mode directly from the Send / PTT button.
  void _showModeMenu(BuildContext context, Offset globalPosition) {
    const menuItemPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 4);
    const menuItemHeight = 32.0;

    PopupMenuItem<VoiceTransmitMode> modeItem(
      VoiceTransmitMode mode,
      String label,
    ) {
      return PopupMenuItem<VoiceTransmitMode>(
        value: mode,
        height: menuItemHeight,
        padding: menuItemPadding,
        child: Row(
          children: [
            SizedBox(
              width: 20,
              child: _currentMode == mode
                  ? const Text('✓', style: TextStyle(fontSize: 14))
                  : null,
            ),
            Text(label),
          ],
        ),
      );
    }

    showMenu<VoiceTransmitMode>(
      context: context,
      position: RelativeRect.fromLTRB(
        globalPosition.dx,
        globalPosition.dy,
        globalPosition.dx,
        globalPosition.dy,
      ),
      items: [
        modeItem(VoiceTransmitMode.none, 'None'),
        if (_pttModeSupported)
          modeItem(
            VoiceTransmitMode.ptt,
            AppLocalizations.of(context).commsModePtt,
          ),
        modeItem(
          VoiceTransmitMode.chat,
          AppLocalizations.of(context).commsModeChat,
        ),
        if (_speechModeSupported && _allowTransmit)
          modeItem(
            VoiceTransmitMode.speak,
            AppLocalizations.of(context).commsModeSpeak,
          ),
        if (!kIsWeb)
          modeItem(
            VoiceTransmitMode.morse,
            AppLocalizations.of(context).commsModeMorse,
          ),
        if (!kIsWeb) modeItem(VoiceTransmitMode.morseKey, 'Morse Key'),
        if (!kIsWeb)
          modeItem(
            VoiceTransmitMode.dtmf,
            AppLocalizations.of(context).commsModeDtmf,
          ),
      ],
    ).then((mode) {
      if (mode == null || !mounted) return;
      _setMode(mode);
    });
  }

  void _showMenu(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final RenderBox button = context.findRenderObject() as RenderBox;
    final Offset offset = button.localToGlobal(Offset.zero);

    const menuItemPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 4);
    const menuItemHeight = 32.0;

    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        offset.dx,
        offset.dy + button.size.height,
        offset.dx + button.size.width,
        offset.dy,
      ),
      items: [
        // Listen-only mode: no transmit panel at the bottom of the tab. Handy
        // for people who just want to listen and decode.
        PopupMenuItem<String>(
          value: 'modeNone',
          height: menuItemHeight,
          padding: menuItemPadding,
          child: Row(
            children: [
              SizedBox(
                width: 20,
                child: _currentMode == VoiceTransmitMode.none
                    ? const Text('✓', style: TextStyle(fontSize: 14))
                    : null,
              ),
              const Text('None'),
            ],
          ),
        ),
        // On iOS, internet links support PTT and Speech without radio audio.
        if (_pttModeSupported && _allowTransmit)
          PopupMenuItem<String>(
            value: 'modePtt',
            height: menuItemHeight,
            padding: menuItemPadding,
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  child: _currentMode == VoiceTransmitMode.ptt
                      ? const Text('✓', style: TextStyle(fontSize: 14))
                      : null,
                ),
                Text(l10n.commsModePtt),
              ],
            ),
          ),
        if (_allowTransmit)
          PopupMenuItem<String>(
            value: 'modeChat',
            height: menuItemHeight,
            padding: menuItemPadding,
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  child: _currentMode == VoiceTransmitMode.chat
                      ? const Text('✓', style: TextStyle(fontSize: 14))
                      : null,
                ),
                Text(l10n.commsModeChat),
              ],
            ),
          ),
        if (_speechModeSupported && _allowTransmit)
          PopupMenuItem<String>(
            value: 'modeSpeak',
            height: menuItemHeight,
            padding: menuItemPadding,
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  child: _currentMode == VoiceTransmitMode.speak
                      ? const Text('✓', style: TextStyle(fontSize: 14))
                      : null,
                ),
                Text(l10n.commsModeSpeak),
              ],
            ),
          ),
        if (_audioChannelSupported && _allowTransmit)
          PopupMenuItem<String>(
            value: 'modeMorse',
            height: menuItemHeight,
            padding: menuItemPadding,
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  child: _currentMode == VoiceTransmitMode.morse
                      ? const Text('✓', style: TextStyle(fontSize: 14))
                      : null,
                ),
                Text(l10n.commsModeMorse),
              ],
            ),
          ),
        if (_audioChannelSupported && _allowTransmit)
          PopupMenuItem<String>(
            value: 'modeMorseKey',
            height: menuItemHeight,
            padding: menuItemPadding,
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  child: _currentMode == VoiceTransmitMode.morseKey
                      ? const Text('\u2713', style: TextStyle(fontSize: 14))
                      : null,
                ),
                const Text('Morse Key'),
              ],
            ),
          ),
        if (_audioChannelSupported && _allowTransmit)
          PopupMenuItem<String>(
            value: 'modeDtmf',
            height: menuItemHeight,
            padding: menuItemPadding,
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  child: _currentMode == VoiceTransmitMode.dtmf
                      ? const Text('✓', style: TextStyle(fontSize: 14))
                      : null,
                ),
                Text(l10n.commsModeDtmf),
              ],
            ),
          ),
        // Speech-to-text, recording and SSTV/audio send all require the audio
        // channel, which does not exist on web or iOS.
        if (_audioChannelSupported) ...[
          // Only draw the separating divider when mode items precede it.
          if (_allowTransmit) const PopupMenuDivider(height: 8),
          if (_allowTransmit && !_isEchoLink && !_isAllStar)
            PopupMenuItem<String>(
              value: 'morseBeacon',
              enabled:
                  _isCurrentRadioConnected &&
                  _audioEnabled &&
                  !_morseBeaconActive,
              height: menuItemHeight,
              padding: menuItemPadding,
              child: Row(
                children: [
                  const SizedBox(width: 20),
                  Text(l10n.morseBeaconMenu),
                ],
              ),
            ),
          PopupMenuItem<String>(
            value: 'speechToText',
            enabled: _sttModelReady,
            height: menuItemHeight,
            padding: menuItemPadding,
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  child: _speechToTextEnabled && _sttModelReady
                      ? const Text('✓', style: TextStyle(fontSize: 14))
                      : null,
                ),
                Text(
                  AppLocalizations.of(context).settingsSpeechToText,
                  style: _sttModelReady
                      ? null
                      : TextStyle(color: Theme.of(context).disabledColor),
                ),
              ],
            ),
          ),
          PopupMenuItem<String>(
            value: 'recordAudio',
            height: menuItemHeight,
            padding: menuItemPadding,
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  child: _recordAudio
                      ? const Text('✓', style: TextStyle(fontSize: 14))
                      : null,
                ),
                Text(AppLocalizations.of(context).commsRecordAudio),
              ],
            ),
          ),
          PopupMenuItem<String>(
            value: 'decodeMorse',
            height: menuItemHeight,
            padding: menuItemPadding,
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  child: _decodeMorse
                      ? const Text('✓', style: TextStyle(fontSize: 14))
                      : null,
                ),
                const Text('Decode Morse'),
              ],
            ),
          ),
          const PopupMenuDivider(height: 8),
          PopupMenuItem<String>(
            value: 'sendImage',
            height: menuItemHeight,
            padding: menuItemPadding,
            enabled: _canSendMedia,
            child: Row(
              children: [
                const SizedBox(width: 20),
                Text(AppLocalizations.of(context).commsSendImage),
              ],
            ),
          ),
          PopupMenuItem<String>(
            value: 'sendAudio',
            height: menuItemHeight,
            padding: menuItemPadding,
            enabled: _canSendMedia,
            child: Row(
              children: [
                const SizedBox(width: 20),
                Text(AppLocalizations.of(context).commsSendAudio),
              ],
            ),
          ),
        ],
        if (!_audioChannelSupported) const PopupMenuDivider(height: 8),
        PopupMenuItem<String>(
          value: 'transferFile',
          height: menuItemHeight,
          padding: menuItemPadding,
          enabled: _canTransferFile,
          child: Row(
            children: [
              const SizedBox(width: 20),
              Text(AppLocalizations.of(context).commsTransferFile),
            ],
          ),
        ),
        const PopupMenuDivider(height: 8),
        if (_isPhysicalRadioSelected)
          PopupMenuItem<String>(
            value: 'audioRelay',
            height: menuItemHeight,
            padding: menuItemPadding,
            enabled: _canToggleAudioRelay,
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  child: _audioRelayEnabled
                      ? const Text('✓', style: TextStyle(fontSize: 14))
                      : null,
                ),
                Text(l10n.commsAudioRelay),
              ],
            ),
          ),
        PopupMenuItem<String>(
          value: 'pttReleaseSettings',
          height: menuItemHeight,
          padding: menuItemPadding,
          enabled: _isPhysicalRadioSelected,
          child: const Row(
            children: [SizedBox(width: 20), Text('PTT Release Settings...')],
          ),
        ),
        PopupMenuItem<String>(
          value: 'searchHistory',
          height: menuItemHeight,
          padding: menuItemPadding,
          enabled:
              _broker.getValue<bool>(1, 'StoredChatHistoryAvailable', false) ==
              true,
          child: Row(
            children: [
              const SizedBox(width: 20),
              Text(AppLocalizations.of(context).commsSearchHistory),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'exportCsv',
          height: menuItemHeight,
          padding: menuItemPadding,
          enabled: _messages.isNotEmpty,
          child: Row(
            children: [
              const SizedBox(width: 20),
              Text(AppLocalizations.of(context).commsExportCsv),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'exportTxt',
          height: menuItemHeight,
          padding: menuItemPadding,
          enabled: _messages.isNotEmpty,
          child: Row(
            children: [
              const SizedBox(width: 20),
              Text(AppLocalizations.of(context).commsExportTxt),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'clear',
          height: menuItemHeight,
          padding: menuItemPadding,
          child: Row(
            children: [
              const SizedBox(width: 20),
              Text(AppLocalizations.of(context).commsClearHistory),
            ],
          ),
        ),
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
      if (value == null || !mounted) return;
      switch (value) {
        case 'modeChat':
          _setMode(VoiceTransmitMode.chat);
          break;
        case 'modeSpeak':
          _setMode(VoiceTransmitMode.speak);
          break;
        case 'modeMorse':
          _setMode(VoiceTransmitMode.morse);
          break;
        case 'morseBeacon':
          _showMorseBeaconDialog();
          break;
        case 'modeDtmf':
          _setMode(VoiceTransmitMode.dtmf);
          break;
        case 'modePtt':
          _setMode(VoiceTransmitMode.ptt);
          break;
        case 'modeMorseKey':
          _setMode(VoiceTransmitMode.morseKey);
          break;
        case 'modeNone':
          _setMode(VoiceTransmitMode.none);
          break;
        case 'speechToText':
          _broker.dispatch(
            deviceId: 0,
            name: 'SpeechToTextEnabled',
            data: !_speechToTextEnabled,
            store: true,
          );
          break;
        case 'recordAudio':
          _broker.dispatch(
            deviceId: 1,
            name: _recordAudio ? 'RecordingDisable' : 'RecordingEnable',
            data: null,
            store: false,
          );
          break;
        case 'decodeMorse':
          _broker.dispatch(
            deviceId: 0,
            name: 'MorseDecodeEnabled',
            data: !_decodeMorse,
            store: true,
          );
          break;
        case 'sendImage':
          _pickAndSendImage();
          break;
        case 'sendAudio':
          _pickAndSendAudio();
          break;
        case 'transferFile':
          if (context.mounted && _canTransferFile) {
            showDialog<void>(
              context: context,
              builder: (_) =>
                  FileTransferDialog(deviceId: _currentRadioDeviceId),
            );
          }
          break;
        case 'audioRelay':
          _toggleAudioRelay();
          break;
        case 'pttReleaseSettings':
          if (context.mounted) {
            showEditIdentSettingsDialog(
              context,
              initialDeviceId: _currentRadioDeviceId,
            );
          }
          break;
        case 'searchHistory':
          _showHistorySearch();
          break;
        case 'exportCsv':
          _exportConversation(CommsExportFormat.csv);
          break;
        case 'exportTxt':
          _exportConversation(CommsExportFormat.txt);
          break;
        case 'clear':
          _confirmClearHistory();
          break;
        case 'detach':
          windowService.createWindow('comms');
          break;
      }
    });
  }

  /// Maps the space bar to push-to-talk while the PTT mode is selected, so the
  /// space bar behaves the same as holding the on-screen PTT button.
  KeyEventResult _handlePttKey(FocusNode node, KeyEvent event) {
    if (_currentMode == VoiceTransmitMode.morseKey) {
      return _handleMorseKey(event);
    }
    if (_currentMode != VoiceTransmitMode.ptt) return KeyEventResult.ignored;
    if (event.logicalKey != LogicalKeyboardKey.space) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) {
      if (!_pttActive) _startPtt();
      return KeyEventResult.handled;
    }
    if (event is KeyUpEvent) {
      if (_pttActive) _stopPtt();
      return KeyEventResult.handled;
    }
    // Swallow auto-repeat events while the key is held down.
    if (event is KeyRepeatEvent) return KeyEventResult.handled;
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final showComposer =
        _allowTransmit &&
        _currentMode != VoiceTransmitMode.ptt &&
        _currentMode != VoiceTransmitMode.morseKey &&
        _currentMode != VoiceTransmitMode.none &&
        !_isTransmitting;
    return Focus(
      focusNode: _rootFocusNode,
      autofocus: true,
      onKeyEvent: _handlePttKey,
      child: Column(
        children: [
          _buildHeader(),
          if (_morseBeaconState != null) _buildMorseBeaconBanner(),
          if (_showAudioRelayBanner) _buildAudioRelayBanner(),
          if (_isMuted && _sstvAutoMuted) _buildMuteBanner(),
          if (_isAprsSatellite) _buildAprsSatelliteBanner(),
          if (_showDeemphasisWarning &&
              !_isAprsSatellite &&
              !_showAudioRelayBanner)
            _buildDeemphasisBanner(),
          Expanded(
            child: DragTarget<radio.RadioChannelInfo>(
              onWillAcceptWithDetails: (_) => true,
              onAcceptWithDetails: (details) => _onChannelDropped(details.data),
              builder: (context, candidate, rejected) {
                final channelHover = candidate.isNotEmpty;
                return Stack(
                  children: [
                    Positioned.fill(
                      child: DropTarget(
                        onDragEntered: (_) {
                          if (_isTabVisible && _canSendMedia) {
                            setState(() => _dragOver = true);
                          }
                        },
                        onDragExited: (_) {
                          if (_dragOver) setState(() => _dragOver = false);
                        },
                        onDragDone: _onFilesDropped,
                        child: Container(
                          // Always supply a foreground decoration (transparent
                          // when not dragging) so toggling the drag highlight
                          // doesn't add/remove a DecoratedBox wrapper. A
                          // structural change here would rebuild the ChatWidget
                          // element, resetting its ScrollController to the top.
                          foregroundDecoration: BoxDecoration(
                            border: Border.all(
                              color: _dragOver
                                  ? Colors.blue
                                  : Colors.transparent,
                              width: 2,
                            ),
                            color: _dragOver
                                ? Colors.blue.withValues(alpha: 0.08)
                                : Colors.transparent,
                          ),
                          child: ChatWidget(
                            messages: _messages,
                            composer:
                                showComposer && _canSend && !_isAprsSatellite
                                ? (
                                    focusNode: _messageFocusNode,
                                    controller: _messageController,
                                  )
                                : null,
                            composerAutofocusTarget: 'Comms',
                            historyHeader: _buildHistoryHeader(),
                            onMessageTap: _onMessageTap,
                            onMessageDoubleTap: _onMessageDoubleTap,
                            onMessageContextMenu: _onMessageContextMenu,
                          ),
                        ),
                      ),
                    ),
                    if (channelHover)
                      Positioned.fill(
                        child: IgnorePointer(child: _buildChannelDropOverlay()),
                      ),
                  ],
                );
              },
            ),
          ),
          _grayOutForAprsSatellite(
            _allowTransmit && _currentMode == VoiceTransmitMode.ptt
                ? _buildPttPanel()
                : _allowTransmit && _currentMode == VoiceTransmitMode.morseKey
                ? _buildMorseKeyPanel()
                : showComposer
                ? _buildInputPanel()
                : null,
          ),
          if (_isTransmitting &&
              _currentMode != VoiceTransmitMode.ptt &&
              _currentMode != VoiceTransmitMode.morseKey &&
              _currentMode != VoiceTransmitMode.none)
            _buildCancelPanel(),
        ],
      ),
    );
  }

  bool get _showAudioRelayBanner =>
      _audioRelayEnabled && _isPhysicalRadioSelected;

  /// Banner shown above the chat while the radio's Audio Relay is on, with a
  /// Disable button that turns it off without confirmation.
  bool get _morseBeaconActive => switch (_morseBeaconState?['phase']) {
    'countdown' || 'waiting' || 'sending' => true,
    _ => false,
  };

  Future<void> _showMorseBeaconDialog() async {
    final deviceId = _currentRadioDeviceId;
    final stored = DataBroker.getValueDynamic(
      0,
      MorseBeaconHandler.settingsKey,
    );
    final settings = await showDialog<MorseBeaconSettings>(
      context: context,
      builder: (_) => MorseBeaconDialog(
        settings:
            MorseBeaconSettings.fromMap(stored) ??
            MorseBeaconSettings(
              callsign: _broker.getValue<String>(0, 'CallSign', '') ?? '',
            ),
      ),
    );
    if (!mounted || settings == null) return;
    _broker.dispatch(
      deviceId: 1,
      name: MorseBeaconHandler.startCommand,
      data: {...settings.toMap(), 'deviceId': deviceId},
      store: false,
    );
  }

  Widget _buildMorseBeaconBanner() {
    final state = _morseBeaconState!;
    final l10n = AppLocalizations.of(context);
    final seconds = state['seconds'] is int ? state['seconds'] as int : 0;
    final phase = state['phase'];
    final time =
        '${(seconds ~/ 60).toString().padLeft(2, '0')}:'
        '${(seconds % 60).toString().padLeft(2, '0')}';
    final status = switch (phase) {
      'countdown' => l10n.morseBeaconNext(time),
      'waiting' => l10n.morseBeaconWaiting,
      'sending' => l10n.morseBeaconSending,
      'failed' => l10n.morseBeaconFailed,
      _ => l10n.morseBeaconUnavailable,
    };
    final label = state['label'];
    return Material(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                '${l10n.morseBeaconTitle}${label is String && label.isNotEmpty ? ' ($label)' : ''}: $status',
              ),
              if (_morseBeaconActive)
                TextButton(
                  onPressed: phase == 'countdown'
                      ? () =>
                            _morseBeaconCommand(MorseBeaconHandler.sendCommand)
                      : null,
                  child: Text(l10n.morseBeaconSendNow),
                ),
              TextButton(
                onPressed: () =>
                    _morseBeaconCommand(MorseBeaconHandler.cancelCommand),
                child: Text(
                  _morseBeaconActive ? l10n.commonCancel : l10n.commonClose,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _morseBeaconCommand(String command) {
    _broker.dispatch(deviceId: 1, name: command, data: true, store: false);
  }

  Widget _buildAudioRelayBanner() {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    return Container(
      color: scheme.errorContainer,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          Icon(Icons.repeat, size: 18, color: scheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.commsAudioRelayEnabledBanner,
              style: TextStyle(fontSize: 14, color: scheme.onErrorContainer),
            ),
          ),
          SizedBox(
            height: 28,
            child: ElevatedButton(
              onPressed: () => _setAudioRelay(_currentRadioDeviceId, false),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle: const TextStyle(fontSize: 12),
              ),
              child: Text(l10n.commsAudioRelayDisable),
            ),
          ),
        ],
      ),
    );
  }

  /// Banner shown above the chat when the radio is muted (e.g. auto-muted while
  /// receiving an SSTV image). Mirrors the C# mutePanel: a misty-rose strip
  /// with an "Audio is muted." message and an Un-mute button.
  Widget _buildMuteBanner() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.errorContainer,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          Icon(Icons.volume_off, size: 18, color: scheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              AppLocalizations.of(context).commsAudioMuted,
              style: TextStyle(fontSize: 14, color: scheme.onErrorContainer),
            ),
          ),
          SizedBox(
            height: 28,
            child: ElevatedButton(
              onPressed: _onUnMutePressed,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle: const TextStyle(fontSize: 12),
              ),
              child: Text(AppLocalizations.of(context).commsUnmute),
            ),
          ),
        ],
      ),
    );
  }

  /// Grays out and disables the bottom transmit [panel] while tracking an APRS
  /// satellite (transmit happens from the APRS tab).
  Widget _grayOutForAprsSatellite(Widget? panel) {
    if (panel == null) return const SizedBox.shrink();
    if (!_isAprsSatellite) return panel;
    return IgnorePointer(child: Opacity(opacity: 0.4, child: panel));
  }

  /// Banner shown above the chat while tracking an APRS satellite, pointing the
  /// user to the APRS tab for transmitting.
  Widget _buildAprsSatelliteBanner() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.secondaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          Icon(
            Icons.satellite_alt,
            size: 18,
            color: scheme.onSecondaryContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              AppLocalizations.of(context).commsAprsSatelliteUseAprsTab,
              style: TextStyle(
                fontSize: 14,
                color: scheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Banner shown above the chat when a software modem (AFSK/PSK/XARA/VardeFM) is active
  /// in Chat mode but VFO A has FM de-emphasis turned on, which attenuates the
  /// high-frequency audio the data modems rely on. Offers an "Edit..." button
  /// that opens the VFO A channel editor so de-emphasis can be turned off.
  Widget _buildDeemphasisBanner() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.errorContainer,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          Icon(Icons.warning_amber, size: 18, color: scheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              AppLocalizations.of(context).commsDeemphasisWarning,
              style: TextStyle(fontSize: 14, color: scheme.onErrorContainer),
            ),
          ),
          SizedBox(
            height: 28,
            child: ElevatedButton(
              onPressed: _onEditVfoAChannelPressed,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle: const TextStyle(fontSize: 12),
              ),
              child: Text(AppLocalizations.of(context).commonEditEllipsis),
            ),
          ),
        ],
      ),
    );
  }

  /// Opens the channel editor for the current radio's VFO A channel so the user
  /// can turn de-emphasis off (or otherwise adjust it) directly from the banner.
  void _onEditVfoAChannelPressed() {
    if (_currentRadioDeviceId <= 0 || _vfoAChannelId < 0) return;
    showRadioChannelDialog(
      context,
      deviceId: _currentRadioDeviceId,
      channelId: _vfoAChannelId,
    );
  }

  Widget _buildHeader() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 40,
      decoration: BoxDecoration(color: scheme.surfaceContainerHigh),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      clipBehavior: Clip.hardEdge,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showButton = constraints.maxWidth > 180;
          return Row(
            children: [
              Text(
                AppLocalizations.of(context).tabComms,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              // Processing indicator
              if (isRadioSpeechSupported &&
                  (_isListening || _isProcessing || _speechError != null))
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Tooltip(
                    message: [
                      AppLocalizations.of(context).commsSpeechDiagnostics(
                        _speechQueuedMs,
                        _speechDecodeMs,
                      ),
                      ?_speechError,
                    ].join('\n'),
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _speechOverloaded || _speechError != null
                            ? Colors.orange
                            : _isProcessing
                            ? Colors.red
                            : Colors.green,
                      ),
                    ),
                  ),
                ),
              const Spacer(),
              if (_canHostAllStarNode || _allStarNodeHosting) ...[
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  tooltip: _allStarNodeHosting
                      ? AppLocalizations.of(
                          context,
                        ).commsAllStarNodeHosting(_allStarNodePeerCount)
                      : AppLocalizations.of(context).commsAllStarNodeTitle,
                  icon: Icon(
                    Icons.cell_tower,
                    size: 24,
                    color: _allStarNodeHosting
                        ? Colors.red.shade400
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  onPressed: _toggleAllStarNode,
                ),
                const SizedBox(width: 8),
              ],
              if (_hasEchoLinkChannelInfo)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  tooltip: AppLocalizations.of(context).commsChannelInfo,
                  icon: Icon(
                    Icons.info_outline,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  onPressed: _showEchoLinkChannelInfo,
                ),
              if (_hasEchoLinkChannelInfo) const SizedBox(width: 4),
              if (showButton && _audioChannelSupported)
                SizedBox(
                  height: 28,
                  child: ElevatedButton(
                    onPressed: (_audioEnabled || _isCurrentRadioConnected)
                        ? _onEnable
                        : null,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      textStyle: const TextStyle(fontSize: 12),
                      backgroundColor: _audioEnabled
                          ? Theme.of(context).colorScheme.errorContainer
                          : null,
                      foregroundColor: _audioEnabled
                          ? Theme.of(context).colorScheme.onErrorContainer
                          : null,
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

  /// Shows the EchoLink channel information published by the connected node
  /// (conference roster / who is talking, or a link/repeater status) in a
  /// dialog. Only reachable via the header info icon, which is shown only while
  /// connected to an EchoLink channel that has published info text.
  void _showEchoLinkChannelInfo() {
    final l10n = AppLocalizations.of(context);
    final text = _echoLinkStationInfo.trim();
    if (text.isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.commsChannelInfo),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: SelectableText(
              text,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonClose),
          ),
        ],
      ),
    );
  }

  /// Full-width "hold to transmit" button shown at the bottom of the tab when
  /// the PTT transmit mode is selected. Sized to match the Send button.
  Widget _buildPttPanel() {
    final scheme = Theme.of(context).colorScheme;
    final bool enabled = _canPtt || _pttActive;
    // Idle-but-ready reuses the softer "error container" red used by the header
    // Disable button; a real transmission keeps the hard red.
    final Color background = _pttActive
        ? Colors.red
        : (enabled ? scheme.errorContainer : Colors.grey.shade400);
    final Color foreground = (enabled && !_pttActive)
        ? scheme.onErrorContainer
        : Colors.white;
    return Container(
      height: 50,
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: GestureDetector(
        // Only a real secondary (right) click opens the mode menu. We do NOT
        // use onLongPressStart here because holding the PTT button to transmit
        // would otherwise pop the menu and cancel the hold.
        onSecondaryTapDown: (details) =>
            _showModeMenu(context, details.globalPosition),
        child: Listener(
          onPointerDown: (event) {
            // Only the primary (left) button starts transmitting; the
            // secondary (right) button opens the mode menu instead.
            if (event.buttons == kPrimaryButton) _startPtt();
          },
          onPointerUp: (_) => _stopPtt(),
          onPointerCancel: (_) => _stopPtt(),
          child: SizedBox(
            height: 34,
            width: double.infinity,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 100),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _pttActive ? Icons.mic : Icons.mic_none,
                      color: foreground,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _pttActive
                          ? AppLocalizations.of(context).commsPttTransmitting
                          : AppLocalizations.of(context).commsPttHold,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputPanel() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 50),
      color: scheme.surfaceContainerHigh,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          // Morse mode gets a settings gear to configure the transmit speed.
          if (_currentMode == VoiceTransmitMode.morse) ...[
            IconButton(
              tooltip: 'Morse settings',
              icon: const Icon(Icons.settings, size: 20),
              visualDensity: VisualDensity.compact,
              onPressed: () async {
                await showMorseSpeedDialog(context);
                if (mounted) _messageFocusNode.requestFocus();
              },
            ),
            const SizedBox(width: 4),
          ],
          // Text input
          Expanded(
            // While sending is disabled the field ignores taps, so catch
            // them here and explain why (e.g. VFO A is on the APRS channel),
            // matching what the PTT button does.
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _canSend ? null : _showSendDisabledHint,
              child: Container(
                constraints: const BoxConstraints(minHeight: 34),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  border: Border.all(color: scheme.onSurfaceVariant),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: TextField(
                  controller: _messageController,
                  focusNode: _messageFocusNode,
                  selectAllOnFocus: false,
                  enabled: _canSend,
                  style: const TextStyle(fontSize: 14),
                  textAlignVertical: TextAlignVertical.center,
                  decoration: InputDecoration(
                    hintText: _currentMode == VoiceTransmitMode.dtmf
                        ? AppLocalizations.of(context).commsDtmfHint
                        : AppLocalizations.of(context).aprsTypeMessage,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                  keyboardType: _currentMode == VoiceTransmitMode.dtmf
                      ? TextInputType.phone
                      : TextInputType.text,
                  onSubmitted: (_) => _sendMessage(),
                  onChanged: (value) {
                    // Filter DTMF input
                    if (_currentMode == VoiceTransmitMode.dtmf) {
                      final filtered = value.replaceAll(
                        RegExp(r'[^0-9*#]'),
                        '',
                      );
                      if (filtered != value) {
                        _messageController.text = filtered;
                        _messageController.selection =
                            TextSelection.fromPosition(
                              TextPosition(offset: filtered.length),
                            );
                      }
                    } else if (_currentMode == VoiceTransmitMode.morse) {
                      // Only letters, digits and spaces can be sent as Morse.
                      final filtered = value.replaceAll(
                        RegExp(r'[^A-Za-z0-9 ]'),
                        '',
                      );
                      if (filtered != value) {
                        _messageController.text = filtered;
                        _messageController.selection =
                            TextSelection.fromPosition(
                              TextPosition(offset: filtered.length),
                            );
                      }
                    }
                  },
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Send button
          SizedBox(
            height: 34,
            child: GestureDetector(
              // A disabled button ignores taps; explain why instead.
              onTap: _canSend ? null : _showSendDisabledHint,
              onSecondaryTapDown: (details) =>
                  _showModeMenu(context, details.globalPosition),
              onLongPressStart: (details) =>
                  _showModeMenu(context, details.globalPosition),
              child: ElevatedButton(
                onPressed: _canSend ? _sendMessage : null,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: Text(_sendButtonLabel),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Full-width Cancel bar shown at the bottom of the tab while audio is being
  /// transmitted (e.g. a WAV file, SSTV image or generated tones), so playback
  /// can be stopped at any time regardless of the current transmit mode.
  Widget _buildCancelPanel() {
    return Container(
      height: 50,
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: SizedBox(
        height: 34,
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _cancelTransmit,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
          ),
          icon: const Icon(Icons.stop, size: 18),
          label: Text(AppLocalizations.of(context).commonCancel),
        ),
      ),
    );
  }

  /// Bottom panel for the Morse Key mode: a settings gear, the Off/Test/Live
  /// selector, and a live activity indicator driven by the MorseKeyHandler.
  Widget _buildMorseKeyPanel() {
    final scheme = Theme.of(context).colorScheme;
    final bool active = _morseKeyMode != MorseKeyMode.off;
    final Color indicatorColor = _morseKeyDown
        ? Colors.green
        : (_morseKeyTransmitting ? Colors.orange : scheme.onSurfaceVariant);
    // While in Test/Live but not yet transmitting, tell the operator how to
    // start the transmission; once transmitting, show the active state.
    final String statusText;
    if (!active) {
      statusText = 'Off';
    } else if (_morseKeyTransmitting) {
      statusText = _morseKeyMode == MorseKeyMode.live
          ? 'Transmitting'
          : 'Testing';
    } else {
      statusText = _morseKeySettings.keyType == MorseKeyType.paddle
          ? 'Release both paddles at the same time to start'
          : 'Two quick taps to start';
    }
    // While a transmission is active (test or live), tint the whole panel light
    // red so it is obvious PCM is being generated.
    final Color panelColor = _morseKeyTransmitting
        ? Colors.red.withValues(alpha: 0.18)
        : scheme.surfaceContainerHigh;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      height: 50,
      color: panelColor,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Morse key settings',
            icon: const Icon(Icons.settings, size: 20),
            visualDensity: VisualDensity.compact,
            onPressed: () async {
              await showMorseKeySettingsDialog(context);
              if (mounted) _rootFocusNode.requestFocus();
            },
          ),
          const SizedBox(width: 4),
          _morseModeButton('Off', MorseKeyMode.off),
          const SizedBox(width: 4),
          _morseModeButton('Test', MorseKeyMode.test),
          const SizedBox(width: 4),
          _morseModeButton('Live', MorseKeyMode.live, enabled: _canMorseLive),
          const SizedBox(width: 8),
          Icon(
            _morseKeyDown ? Icons.graphic_eq : Icons.circle,
            size: _morseKeyDown ? 22 : 14,
            color: indicatorColor,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              statusText,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _morseModeButton(
    String label,
    MorseKeyMode mode, {
    bool enabled = true,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final bool selected = _morseKeyMode == mode;
    // The selected "Live" button reuses the softer "error container" red used by
    // the header Disable button, with matching on-color text.
    final bool liveSelected = selected && mode == MorseKeyMode.live;
    final Color bg = selected
        ? (liveSelected ? scheme.errorContainer : scheme.primary)
        : scheme.surfaceContainerLow;
    final Color fg = liveSelected
        ? scheme.onErrorContainer
        : (selected ? Colors.white : scheme.onSurface);
    return SizedBox(
      height: 34,
      child: ElevatedButton(
        onPressed: enabled ? () => _setMorseKeyMode(mode) : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          minimumSize: const Size(0, 34),
        ),
        child: Text(label),
      ),
    );
  }
}

/// Encodes scaled ARGB image pixels into 16-bit little-endian PCM bytes using
/// the SSTV [Encoder]. Runs on a background isolate via `compute`.
Uint8List _encodeSstvPcm(Map<String, Object?> args) {
  final pixels = args['pixels'] as Int32List;
  final width = args['width'] as int;
  final height = args['height'] as int;
  final modeName = args['modeName'] as String;
  final sampleRate = args['sampleRate'] as int;

  final encoder = Encoder(sampleRate);
  // Keep the two-second PTT key-up lead before the SSTV leader tone.
  return encoder.encodePcm16(
    pixels,
    width,
    height,
    modeName,
    silenceSamples: sampleRate * 2,
  );
}

/// Decodes WAV file [bytes] and converts the audio to 32000 Hz mono signed
/// 16-bit little-endian PCM (the format the radio expects). Runs on a
/// background isolate via `compute`. Returns an empty list if the data is not
/// a valid PCM/float WAV file.
Uint8List _decodeWavToPcm32k(Uint8List bytes) {
  const int targetSampleRate = 32000;
  if (bytes.length < 12) return Uint8List(0);
  // 'RIFF' .... 'WAVE'
  if (!(bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x41 &&
      bytes[10] == 0x56 &&
      bytes[11] == 0x45)) {
    return Uint8List(0);
  }
  final bd = ByteData.sublistView(bytes);
  int pos = 12;
  int format = 1;
  int channels = 1;
  int sampleRate = 22050;
  int bits = 16;
  int dataOffset = -1;
  int dataLen = 0;
  while (pos + 8 <= bytes.length) {
    final id = String.fromCharCodes(bytes.sublist(pos, pos + 4));
    final size = bd.getUint32(pos + 4, Endian.little);
    final body = pos + 8;
    if (id == 'fmt ' && body + 16 <= bytes.length) {
      format = bd.getUint16(body, Endian.little);
      channels = bd.getUint16(body + 2, Endian.little);
      sampleRate = bd.getUint32(body + 4, Endian.little);
      bits = bd.getUint16(body + 14, Endian.little);
      // WAVE_FORMAT_EXTENSIBLE: the real format tag is in the sub-format GUID.
      if (format == 0xFFFE && size >= 40 && body + 26 <= bytes.length) {
        format = bd.getUint16(body + 24, Endian.little);
      }
    } else if (id == 'data') {
      dataOffset = body;
      dataLen = size;
      break;
    }
    // Chunks are word-aligned.
    pos = body + size + (size & 1);
  }
  if (dataOffset < 0) return Uint8List(0);
  if (dataOffset + dataLen > bytes.length) dataLen = bytes.length - dataOffset;

  // Decode interleaved PCM into mono float samples in the range [-1, 1].
  final int bytesPerSample = bits ~/ 8;
  if (bytesPerSample == 0 || channels <= 0) return Uint8List(0);
  final int frameSize = bytesPerSample * channels;
  final int frames = dataLen ~/ frameSize;
  final mono = Float32List(frames);
  for (int f = 0; f < frames; f++) {
    double sum = 0;
    for (int c = 0; c < channels; c++) {
      final int p = dataOffset + f * frameSize + c * bytesPerSample;
      double v = 0;
      if (format == 3) {
        v = bits == 64
            ? bd.getFloat64(p, Endian.little)
            : bd.getFloat32(p, Endian.little);
      } else {
        switch (bits) {
          case 8:
            v = (bd.getUint8(p) - 128) / 128.0;
            break;
          case 16:
            v = bd.getInt16(p, Endian.little) / 32768.0;
            break;
          case 24:
            final b0 = bd.getUint8(p);
            final b1 = bd.getUint8(p + 1);
            final b2 = bd.getUint8(p + 2);
            int val = b0 | (b1 << 8) | (b2 << 16);
            if ((val & 0x800000) != 0) val -= 0x1000000;
            v = val / 8388608.0;
            break;
          case 32:
            v = bd.getInt32(p, Endian.little) / 2147483648.0;
            break;
        }
      }
      sum += v;
    }
    mono[f] = sum / channels;
  }

  // Resample to the target rate and pack into signed 16-bit little-endian PCM.
  Float32List resampled;
  if (sampleRate == targetSampleRate) {
    resampled = mono;
  } else if (sampleRate <= 0) {
    return Uint8List(0);
  } else {
    final int outLen = (mono.length * targetSampleRate / sampleRate).floor();
    resampled = Float32List(outLen);
    final double ratio = sampleRate / targetSampleRate;
    for (int i = 0; i < outLen; i++) {
      final double srcPos = i * ratio;
      final int i0 = srcPos.floor();
      final int i1 = (i0 + 1 < mono.length) ? i0 + 1 : i0;
      final double frac = srcPos - i0;
      resampled[i] = mono[i0] * (1 - frac) + mono[i1] * frac;
    }
  }
  final out = Uint8List(resampled.length * 2);
  final outView = ByteData.sublistView(out);
  for (int i = 0; i < resampled.length; i++) {
    double s = resampled[i];
    if (s > 1) s = 1;
    if (s < -1) s = -1;
    outView.setInt16(i * 2, (s * 32767).round(), Endian.little);
  }
  return out;
}
