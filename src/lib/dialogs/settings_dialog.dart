import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dialog_utils.dart';
import '../l10n/app_localizations.dart';
import '../l10n/repeaterbook_messages.dart';
import '../aprs/aprs_util.dart';
import '../aprs/weather_data.dart';
import '../allstar/allstar_node.dart';
import '../allstar/allstar_portal_service.dart';
import '../allstar/iax2_constants.dart' show iax2DefaultPort;
import '../aprsis/aprsfi_client.dart';
import '../echolink/echolink_credential_test.dart';
import '../handlers/agent_api.dart';
import '../handlers/location_handler.dart';
import '../handlers/radio_speech.dart';
import '../handlers/speech_to_text_engine.dart';
import '../radio/repeaterbook_client.dart';
import '../services/serial/serial_port.dart';
import '../services/data_broker_client.dart';
import '../services/bounded_http.dart';
import '../services/history_limiter.dart';
import '../services/locale_controller.dart';
import '../services/mqtt/mqtt_client_facade.dart';
import '../services/recording_storage.dart';
import '../services/theme_controller.dart';
import '../services/tts_service.dart';
import '../services/winlink_gateway_service.dart';
import '../services/window_service.dart';
import '../services/sherpa_model_manager.dart';
import '../widgets/contact_avatar.dart';
import '../utils/callsign_input_formatter.dart';
import '../utils/map_tile_source.dart';
import 'app_settings.dart';
import 'aprs_route_dialog.dart';
import 'contact_logo_picker_dialog.dart';
import 'echolink_create_account_dialog.dart';
import 'image_crop_dialog.dart';
import 'location_picker_dialog.dart';

enum _LocationSource { gps, manual, phone }

/// Settings dialog with tabbed interface
class SettingsDialog extends StatefulWidget {
  final int initialTab;
  final String? initialTabName;

  const SettingsDialog({super.key, this.initialTab = 0, this.initialTabName});

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog>
    with SingleTickerProviderStateMixin {
  static bool get _serialGpsSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux);

  late TabController _tabController;
  late AppSettings _settings;
  bool _phoneLocationDenied = false;
  bool _showLocationSettingsButton = false;

  // Operator's own avatar for the License tab. Mirrors [_settings] and is
  // written back on save. A custom [_avatarImage] takes precedence over a
  // chosen [_avatarIcon], which in turn takes precedence over the callsign
  // initials.
  String? _avatarIcon;
  String? _avatarImage;

  // Data Broker client for reading/writing the AllStarLink account credentials.
  final DataBrokerClient _broker = DataBrokerClient();

  // Winlink offline gateway directory download state.
  bool _winlinkDbBusy = false;
  double? _winlinkDbProgress;
  String? _winlinkDbStatusMessage;
  bool _winlinkDbStatusIsError = false;

  // Controllers
  late TextEditingController _callSignController;
  late TextEditingController _speechReplacementsController;
  bool _speechReplacementsInvalid = false;
  late TextEditingController _speechAlertTermsController;
  bool _speechAlertTermsInvalid = false;
  late TextEditingController _winlinkPasswordController;
  late TextEditingController _echoLinkPasswordController;
  late TextEditingController _echoLinkLocationController;
  late TextEditingController _echoLinkProxyHostController;
  late TextEditingController _echoLinkProxyPortController;
  late TextEditingController _echoLinkProxyPasswordController;
  late TextEditingController _allStarPasswordController;
  late TextEditingController _allStarNodeNumberController;
  late TextEditingController _allStarNodePasswordController;
  late TextEditingController _allStarBindPortController;
  AllStarRegMethod _allStarRegMethod = AllStarRegMethod.iax;
  bool _allStarAllowWt = false;
  late TextEditingController _aprsIsServerController;
  late TextEditingController _aprsIsPortController;
  late TextEditingController _aprsIsPasscodeController;
  late TextEditingController _aprsFiApiKeyController;
  late TextEditingController _repeaterBookTokenController;
  late TextEditingController _webPortController;
  late TextEditingController _webServerPasswordController;
  bool _webServerPasswordInvalid = false;
  late TextEditingController _agwpePortController;
  late TextEditingController _smtpPortController;
  late TextEditingController _pop3PortController;
  late TextEditingController _mailServerPasswordController;
  bool _mailServerSettingsInvalid = false;
  late TextEditingController _bbsWebPortController;
  late TextEditingController _airplaneUrlController;
  late TextEditingController _customMapUrlController;
  late TextEditingController _customMapAttributionController;
  bool _customMapUrlInvalid = false;
  late TextEditingController _homeAssistantUrlController;
  late TextEditingController _homeAssistantUsernameController;
  late TextEditingController _homeAssistantPasswordController;

  // True when the user picked "Custom" in the APRS-IS server-region dropdown,
  // revealing the raw server/port fields. Otherwise a well-known region is
  // selected and the server/port are managed automatically.
  bool _aprsIsCustomServer = false;

  // Dump1090 "Test Connection" state.
  bool _airplaneTesting = false;
  String _airplaneTestResult = '';
  // Whether the last completed test succeeded (drives the result text color).
  bool _airplaneTestOk = false;

  // Home Assistant MQTT "Test" state.
  bool _homeAssistantTesting = false;
  String _homeAssistantTestResult = '';
  bool _homeAssistantTestOk = false;

  // APRS.fi API key "Test" state.
  bool _aprsFiTesting = false;
  String _aprsFiTestResult = '';
  bool _aprsFiTestOk = false;
  // Messages returned by the most recent successful aprs.fi test, shown on tap.
  List<AprsFiMessage> _aprsFiTestMessages = const [];

  // RepeaterBook token "Test" state.
  bool _repeaterBookTesting = false;
  String _repeaterBookTestResult = '';
  bool _repeaterBookTestOk = false;

  // EchoLink credential "Test" state.
  bool _echoLinkTesting = false;
  String _echoLinkTestResult = '';
  bool _echoLinkTestOk = false;

  // AllStarLink account "Test" state.
  bool _allStarTesting = false;
  String _allStarTestResult = '';
  bool _allStarTestOk = false;

  // Serial ports available for the GPS receiver (desktop only).
  List<String> _availablePorts = const [];

  // Available text-to-speech voices, loaded asynchronously.
  List<Map<String, String>> _voices = const [];
  bool _voicesLoaded = false;

  // Whether text-to-speech synthesis is usable on this machine, and, when it is
  // not, the platform-specific instructions telling the user how to enable it.
  bool _ttsAvailable = true;
  String _ttsInstructions = '';

  // Current history item counts (loaded asynchronously for the Limits tab).
  HistoryCounts? _historyCounts;
  int? _recordingUsageBytes;
  bool _checkingRecordingUsage = false;

  // GPS baud rates
  static const List<int> _baudRates = [4800, 9600, 19200, 38400, 57600, 115200];

  /// Settings tabs in display order. On the web the radio is used over the BLE
  /// control channel only, so the audio-centric "Comms" tab and the
  /// internet-service "Servers" tab is hidden; "Map" shows only custom tiles.
  /// On Android/iOS the
  /// "Servers" tab is hidden. All tabs remain visible on desktop platforms.
  List<String> get _visibleTabs {
    const all = [
      'License',
      'APRS',
      'Comms',
      'Winlink',
      'EchoLink',
      'AllStar',
      'Servers',
      'Map',
      'Limits',
      'Application',
    ];
    if (kIsWeb) {
      return all
          .where(
            (t) =>
                t != 'Comms' &&
                t != 'Servers' &&
                t != 'EchoLink' &&
                t != 'AllStar',
          )
          .toList();
    }
    if (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) {
      return all.where((t) => t != 'Servers').toList();
    }
    return all;
  }

  /// Localized display title for a given tab identifier (see [_visibleTabs]).
  String _tabTitle(String title) {
    final l10n = AppLocalizations.of(context);
    switch (title) {
      case 'License':
        return l10n.settingsTabLicense;
      case 'APRS':
        return l10n.settingsTabAprs;
      case 'Comms':
        return l10n.settingsTabComms;
      case 'Winlink':
        return l10n.settingsTabWinlink;
      case 'EchoLink':
        return l10n.settingsTabEchoLink;
      case 'AllStar':
        return l10n.settingsTabAllStar;
      case 'Servers':
        return l10n.settingsTabServers;
      case 'Map':
        return l10n.settingsTabMap;
      case 'Limits':
        return l10n.settingsTabLimits;
      case 'Application':
        return l10n.settingsTabApplication;
    }
    return title;
  }

  /// Builds the content widget for a given tab title (see [_visibleTabs]).
  Widget _buildTabContentFor(String title) {
    // Build each tab lazily inside its own subtree (rather than eagerly in the
    // dialog's build) so an exception while constructing one tab is isolated to
    // that tab instead of graying out the entire settings dialog (issue #59).
    return Builder(builder: (_) => _buildTabBody(title));
  }

  Widget _buildTabBody(String title) {
    switch (title) {
      case 'License':
        return _buildLicenseTab();
      case 'APRS':
        return _buildAprsTab();
      case 'Comms':
        return _buildCommsTab();
      case 'Winlink':
        return _buildWinlinkTab();
      case 'EchoLink':
        return _buildEchoLinkTab();
      case 'AllStar':
        return _buildAllStarTab();
      case 'Servers':
        return _buildServersTab();
      case 'Map':
        return _buildMapTab();
      case 'Limits':
        return _buildLimitsTab();
      case 'Application':
        return _buildApplicationTab();
    }
    return const SizedBox.shrink();
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: _visibleTabs.length,
      vsync: this,
      initialIndex: widget.initialTabName != null
          ? _visibleTabs
                .indexOf(widget.initialTabName!)
                .clamp(0, _visibleTabs.length - 1)
          : widget.initialTab.clamp(0, _visibleTabs.length - 1),
    );

    // Load settings from DataBroker
    _settings = AppSettings.loadFromDataBroker();
    _avatarIcon = _settings.avatarIcon;
    _avatarImage = _settings.avatarImage;

    // Enumerate serial ports for the GPS receiver dropdown (desktop only).
    _availablePorts = _listSerialPorts();

    _callSignController = TextEditingController(text: _settings.callSign);
    _speechReplacementsController = TextEditingController(
      text: _settings.speechReplacements,
    );
    _speechAlertTermsController = TextEditingController(
      text: _settings.speechAlertTerms,
    );
    _winlinkPasswordController = TextEditingController(
      text: _settings.winlinkPassword,
    );
    // Start blank so the stored EchoLink password is never shown; an empty
    // field on save keeps the existing password (see _onSave).
    _echoLinkPasswordController = TextEditingController();
    _echoLinkLocationController = TextEditingController(
      text: _settings.echoLinkLocation,
    );
    _echoLinkProxyHostController = TextEditingController(
      text: _settings.echoLinkProxyHost,
    );
    _echoLinkProxyPortController = TextEditingController(
      text: _settings.echoLinkProxyPort.toString(),
    );
    _echoLinkProxyPasswordController = TextEditingController(
      text: _settings.echoLinkProxyPassword,
    );
    _allStarPasswordController = TextEditingController(
      text: _broker.getValue<String>(0, allStarPasswordKey, '') ?? '',
    );
    _allStarNodeNumberController = TextEditingController(
      text: _broker.getValue<String>(0, allStarNodeNumberKey, '') ?? '',
    );
    _allStarNodePasswordController = TextEditingController(
      text: _broker.getValue<String>(0, allStarNodePasswordKey, '') ?? '',
    );
    _allStarBindPortController = TextEditingController(
      text:
          (_broker.getValue<int>(0, allStarBindPortKey, iax2DefaultPort) ??
                  iax2DefaultPort)
              .toString(),
    );
    _allStarRegMethod = allStarRegMethodFromString(
      _broker.getValue<String>(0, allStarRegMethodKey, 'iax'),
    );
    _allStarAllowWt =
        _broker.getValue<bool>(0, allStarAllowWtKey, false) ?? false;
    _aprsIsServerController = TextEditingController(
      text: _settings.aprsIsServer,
    );
    _aprsIsPortController = TextEditingController(
      text: _settings.aprsIsPort.toString(),
    );
    // A stored server/port that doesn't match a well-known region (on the
    // default port) starts the section in "Custom" mode so the user's manual
    // configuration stays visible and editable.
    _aprsIsCustomServer =
        !(_settings.aprsIsPort == _aprsIsDefaultPort &&
            _aprsIsRegionHosts.contains(_settings.aprsIsServer));
    _aprsIsPasscodeController = TextEditingController(
      text: _settings.aprsIsPasscode,
    );
    _aprsFiApiKeyController = TextEditingController(
      text: _settings.aprsFiApiKey,
    );
    _repeaterBookTokenController = TextEditingController(
      text: _settings.repeaterBookToken,
    );
    _webPortController = TextEditingController(
      text: _settings.webServerPort.toString(),
    );
    // Keep the stored access password hidden; an empty field means unchanged.
    _webServerPasswordController = TextEditingController();
    _agwpePortController = TextEditingController(
      text: _settings.agwpeServerPort.toString(),
    );
    _smtpPortController = TextEditingController(
      text: _settings.smtpServerPort.toString(),
    );
    _pop3PortController = TextEditingController(
      text: _settings.pop3ServerPort.toString(),
    );
    _mailServerPasswordController = TextEditingController(
      text: _settings.mailServerPassword,
    );
    _bbsWebPortController = TextEditingController(
      text: _settings.bbsWebServerPort.toString(),
    );
    _airplaneUrlController = TextEditingController(
      text: _settings.airplaneServerUrl,
    );
    _customMapUrlController = TextEditingController(
      text: _settings.customMapSourceUrl,
    );
    _customMapAttributionController = TextEditingController(
      text: _settings.customMapSourceAttribution,
    );
    _homeAssistantUrlController = TextEditingController(
      text: _settings.homeAssistantMqttUrl,
    );
    _homeAssistantUsernameController = TextEditingController(
      text: _settings.homeAssistantUsername,
    );
    _homeAssistantPasswordController = TextEditingController(
      text: _settings.homeAssistantPassword,
    );

    _callSignController.addListener(_onCallSignChanged);
    _echoLinkPasswordController.addListener(_onEchoLinkPasswordChanged);
    _allStarPasswordController.addListener(_onAllStarPasswordChanged);
    _aprsIsPasscodeController.addListener(_onAprsIsPasscodeChanged);

    // Load the available TTS voices for the Voice tab.
    _loadVoices();

    // Load current history counts for the Limits tab.
    _loadHistoryCounts();
    if (!kIsWeb) unawaited(_loadRecordingUsage());

    // Sync the speech-to-text model status shown in the Voice tab.
    if (isRadioSpeechSupported &&
        defaultTargetPlatform != TargetPlatform.android) {
      SherpaModelManager.refreshStatus(
        SherpaModelManager.modelById(_settings.voiceModel).id,
      );
    }
  }

  /// Loads the available text-to-speech voices for the Voice settings tab.
  Future<void> _loadVoices() async {
    final available = await TtsService.instance.isAvailable();
    final instructions = available ? '' : TtsService.instance.setupInstructions;
    final voices = List<Map<String, String>>.from(
      await TtsService.instance.getVoices(),
    );
    voices.sort((a, b) {
      final byLocale = (a['locale'] ?? '').compareTo(b['locale'] ?? '');
      if (byLocale != 0) return byLocale;
      return (a['name'] ?? '').compareTo(b['name'] ?? '');
    });
    if (!mounted) return;
    setState(() {
      _voices = voices;
      _voicesLoaded = true;
      _ttsAvailable = available;
      _ttsInstructions = instructions;
    });
  }

  /// Loads current history item counts for display in the Limits tab.
  Future<void> _loadHistoryCounts() async {
    final counts = await HistoryLimiter.getCounts();
    if (!mounted) return;
    setState(() => _historyCounts = counts);
  }

  Future<void> _loadRecordingUsage() async {
    final bytes = await RecordingStorage.usageBytes();
    if (mounted) setState(() => _recordingUsageBytes = bytes);
  }

  @override
  void dispose() {
    TtsService.instance.stopPreview();
    _tabController.dispose();
    _callSignController.dispose();
    _speechReplacementsController.dispose();
    _speechAlertTermsController.dispose();
    _winlinkPasswordController.dispose();
    _echoLinkPasswordController.dispose();
    _echoLinkLocationController.dispose();
    _echoLinkProxyHostController.dispose();
    _echoLinkProxyPortController.dispose();
    _echoLinkProxyPasswordController.dispose();
    _allStarPasswordController.dispose();
    _allStarNodeNumberController.dispose();
    _allStarNodePasswordController.dispose();
    _allStarBindPortController.dispose();
    _aprsIsServerController.dispose();
    _aprsIsPortController.dispose();
    _aprsIsPasscodeController.dispose();
    _aprsFiApiKeyController.dispose();
    _repeaterBookTokenController.dispose();
    _webPortController.dispose();
    _webServerPasswordController.dispose();
    _agwpePortController.dispose();
    _smtpPortController.dispose();
    _pop3PortController.dispose();
    _mailServerPasswordController.dispose();
    _bbsWebPortController.dispose();
    _airplaneUrlController.dispose();
    _customMapUrlController.dispose();
    _customMapAttributionController.dispose();
    _homeAssistantUrlController.dispose();
    _homeAssistantUsernameController.dispose();
    _homeAssistantPasswordController.dispose();
    super.dispose();
  }

  void _onCallSignChanged() {
    setState(() {
      final parts = _callSignController.text.toUpperCase().split('-');
      _settings.callSign = parts.first;
      if (parts.length == 2) {
        final ssid = int.tryParse(parts.last);
        if (ssid != null && ssid >= 0 && ssid <= 15) {
          _settings.stationId = ssid;
        }
      }
      if (_settings.callSign.length < 3) {
        _settings.allowTransmit = false;
      }
      // The passcode is tied to the call sign; a changed call sign can
      // invalidate a previously correct passcode, which must disable APRS-IS.
      if (!_aprsIsPasscodeValid) _settings.aprsIsEnabled = false;
    });
  }

  /// Rebuilds so the EchoLink "Test" button enables once a password is entered.
  void _onEchoLinkPasswordChanged() {
    if (mounted) setState(() {});
  }

  /// Rebuilds so the AllStarLink "Test" button enables once a password is
  /// entered.
  void _onAllStarPasswordChanged() {
    if (mounted) setState(() {});
  }

  /// The APRS-IS passcode derived from the current call sign. Empty when no
  /// call sign is set.
  String get _expectedAprsIsPasscode => _settings.callSign.isEmpty
      ? ''
      : AprsUtil.aprsValidationCode(_settings.callSign);

  /// True when the passcode the user typed matches the one expected for their
  /// call sign. APRS-IS can only be enabled while this is true.
  bool get _aprsIsPasscodeValid =>
      _settings.callSign.isNotEmpty &&
      _aprsIsPasscodeController.text.trim() == _expectedAprsIsPasscode;

  /// Keeps the stored passcode in sync with the field and disables APRS-IS if
  /// the passcode is no longer correct.
  void _onAprsIsPasscodeChanged() {
    if (!mounted) return;
    setState(() {
      _settings.aprsIsPasscode = _aprsIsPasscodeController.text.trim();
      if (!_aprsIsPasscodeValid) _settings.aprsIsEnabled = false;
    });
  }

  /// Validates the EchoLink call sign + password against the directory server.
  Future<void> _testEchoLinkConnection() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _echoLinkTesting = true;
      _echoLinkTestResult = l10n.settingsTestTesting;
    });

    final EchoLinkCredentialResult result = await testEchoLinkCredentials(
      callsign: _settings.callSign,
      password: _echoLinkPasswordController.text,
      location: _echoLinkLocationController.text,
    );

    if (!mounted) return;
    setState(() {
      _echoLinkTesting = false;
      _echoLinkTestOk = result.ok;
      switch (result.status) {
        case EchoLinkCredentialStatus.valid:
          _echoLinkTestResult = l10n.settingsEchoLinkTestSuccess;
          break;
        case EchoLinkCredentialStatus.incorrectPassword:
          _echoLinkTestResult = l10n.settingsEchoLinkTestBadPassword;
          break;
        case EchoLinkCredentialStatus.validationPending:
          _echoLinkTestResult = l10n.settingsEchoLinkTestValidation;
          break;
        case EchoLinkCredentialStatus.unreachable:
          _echoLinkTestResult = l10n.settingsEchoLinkTestUnreachable;
          break;
        case EchoLinkCredentialStatus.unknown:
          _echoLinkTestResult = l10n.settingsEchoLinkTestInconclusive;
          break;
      }
    });
  }

  /// Authenticates the AllStarLink portal account (call sign + password) and, on
  /// success, stores the account password and the Web Transceiver token so the
  /// AllStarLink radio can go online.
  Future<void> _testAllStarConnection() async {
    final l10n = AppLocalizations.of(context);
    final String callSign = _settings.callSign.trim();
    if (callSign.isEmpty) {
      setState(() {
        _allStarTestOk = false;
        _allStarTestResult = l10n.settingsAllStarNoCallsign;
      });
      return;
    }
    setState(() {
      _allStarTesting = true;
      _allStarTestResult = l10n.settingsTestTesting;
    });

    final AllStarPortalService service = AllStarPortalService();
    AllStarWtAuthResult result;
    try {
      result = await service.fetchToken(
        username: callSign,
        password: _allStarPasswordController.text,
      );
    } finally {
      service.dispose();
    }
    if (!mounted) return;

    if (result.success) {
      _broker.dispatch(
        deviceId: 0,
        name: allStarPasswordKey,
        data: _allStarPasswordController.text,
        store: true,
      );
      _broker.dispatch(
        deviceId: 0,
        name: allStarWtTokenKey,
        data: result.token,
        store: true,
      );
    }
    setState(() {
      _allStarTesting = false;
      _allStarTestOk = result.success;
      _allStarTestResult = result.success
          ? l10n.settingsAllStarAuthSuccess
          : l10n.settingsAllStarAuthFailed(result.message);
    });
  }

  /// Registers a new EchoLink account for the call sign entered on the License
  /// tab. Prompts for an email address and a new password, performs the
  /// directory-server login that creates the (pending) account, saves the
  /// password, and offers to open the EchoLink validation page so the user can
  /// provide proof of license (required before the call sign can connect).
  Future<void> _createEchoLinkAccount() async {
    final l10n = AppLocalizations.of(context);
    final EchoLinkAccountResult? result =
        await showDialog<EchoLinkAccountResult>(
          context: context,
          builder: (_) => EchoLinkCreateAccountDialog(
            callsign: _settings.callSign,
            location: _echoLinkLocationController.text,
          ),
        );
    if (result == null || !mounted) return;

    // Persist the chosen password: the Save handler reads this controller, and
    // updating it also re-enables the Test button.
    setState(() {
      _echoLinkPasswordController.text = result.password;
      _echoLinkTestOk = true;
      _echoLinkTestResult = result.alreadyValidated
          ? l10n.settingsEchoLinkAccountAlreadyValid
          : l10n.settingsEchoLinkAccountCreated;
    });

    // A newly created call sign still needs to be validated on the web before
    // it can be used. Offer to open the validation page with the call sign and
    // email pre-filled.
    if (!result.alreadyValidated) {
      final bool open = await DialogHelper.showConfirmDialog(
        context,
        title: l10n.settingsEchoLinkCreateAccountTitle,
        message: l10n.settingsEchoLinkValidatePrompt,
        okText: l10n.settingsEchoLinkValidateNow,
        cancelText: l10n.commonClose,
      );
      if (open) {
        _launchUrl(
          'https://www.echolink.org/validation/'
          '?callsign=${Uri.encodeComponent(_settings.callSign)}'
          '&email=${Uri.encodeComponent(result.email)}',
        );
      }
    }
  }

  /// Resolves a user-entered dump1090 server value into a full aircraft.json
  /// URL, mirroring the C# `AirplaneHandler.ResolveUrl`. Bare host[:port]
  /// values are expanded to `http://<server>/data/aircraft.json`.
  String? _resolveDump1090Url(String server) {
    final trimmed = server.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return trimmed;
    }
    return 'http://$trimmed/data/aircraft.json';
  }

  /// Fetches the dump1090 aircraft.json endpoint and validates the response,
  /// mirroring the C# `OnTestAirplaneServer` test. Reports the aircraft count
  /// on success or a failure message otherwise.
  Future<void> _testAirplaneConnection() async {
    final l10n = AppLocalizations.of(context);
    final url = _resolveDump1090Url(_airplaneUrlController.text);
    if (url == null) {
      setState(() {
        _airplaneTestOk = false;
        _airplaneTestResult = l10n.settingsTestEmptyAddress;
      });
      return;
    }

    setState(() {
      _airplaneTesting = true;
      _airplaneTestResult = l10n.settingsTestTesting;
    });

    String result;
    bool ok = false;
    // Holds the full exception text when the test fails so it can be shown in
    // a pop-up dialog instead of overflowing the settings dialog.
    String? errorDetail;
    final client = http.Client();
    final abort = Completer<void>();
    try {
      final request = http.AbortableRequest(
        'GET',
        Uri.parse(url),
        abortTrigger: abort.future,
      );
      final response = await sendBoundedRequest(
        client: client,
        request: request,
        abort: abort,
        timeout: const Duration(seconds: 10),
        maxResponseBytes: 2 * 1024 * 1024,
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        result = l10n.settingsTestFailedHttp(response.statusCode);
      } else {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          final aircraft = decoded['aircraft'];
          final count = aircraft is List ? aircraft.length : 0;
          result = l10n.settingsTestSuccess(count);
          ok = true;
        } else {
          result = l10n.settingsTestUnexpectedJson;
        }
      }
    } on TimeoutException {
      result = l10n.settingsTestTimedOut;
    } on FormatException {
      result = l10n.settingsTestInvalidJson;
    } catch (e) {
      // Keep the inline status short and surface the (potentially long)
      // exception text in a pop-up dialog instead.
      result = l10n.settingsTestFailed;
      errorDetail = e.toString();
    } finally {
      client.close();
    }

    if (!mounted) return;
    setState(() {
      _airplaneTesting = false;
      _airplaneTestResult = result;
      _airplaneTestOk = ok;
    });

    if (errorDetail != null) {
      _showTestErrorDialog(errorDetail);
    }
  }

  /// Shows the full exception text from a failed connection test in a scrollable
  /// pop-up dialog so long messages do not overflow the settings dialog.
  void _showTestErrorDialog(String error) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          AppLocalizations.of(context).settingsTestConnectionFailedTitle,
        ),
        content: SingleChildScrollView(child: SelectableText(error)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppLocalizations.of(context).commonOk),
          ),
        ],
      ),
    );
  }

  /// Tests the Home Assistant MQTT broker connection using the URL, username,
  /// and password currently entered, updating the inline result text.
  Future<void> _testHomeAssistantConnection() async {
    final l10n = AppLocalizations.of(context);
    final url = _homeAssistantUrlController.text.trim();
    if (url.isEmpty) {
      setState(() {
        _homeAssistantTestOk = false;
        _homeAssistantTestResult = l10n.settingsTestEmptyAddress;
      });
      return;
    }

    setState(() {
      _homeAssistantTesting = true;
      _homeAssistantTestResult = l10n.settingsTestTesting;
    });

    final result = await MqttClientFacade.testConnection(
      url: url,
      username: _homeAssistantUsernameController.text,
      password: _homeAssistantPasswordController.text,
      timeout: const Duration(seconds: 10),
    );

    if (!mounted) return;
    setState(() {
      _homeAssistantTesting = false;
      _homeAssistantTestOk = result.ok;
      _homeAssistantTestResult = result.ok
          ? l10n.settingsHomeAssistantTestSuccess
          : l10n.settingsTestFailed;
    });

    if (!result.ok && result.error != null) {
      _showTestErrorDialog(result.error!);
    }
  }

  /// Our own callsign with SSID (e.g. `KK7VZT-7`), used as the aprs.fi `dst`.
  String _selfCallsignWithId() {
    final callsign = _settings.callSign.trim().toUpperCase();
    if (callsign.isEmpty) return '';
    return _settings.stationId > 0
        ? '$callsign-${_settings.stationId}'
        : callsign;
  }

  /// Tests the entered aprs.fi API key by requesting the most recent messages
  /// addressed to our own callsign and reporting how many were found.
  Future<void> _testAprsFiApiKey() async {
    final l10n = AppLocalizations.of(context);
    final apiKey = _aprsFiApiKeyController.text.trim();
    final dst = _selfCallsignWithId();
    if (apiKey.isEmpty) {
      setState(() {
        _aprsFiTestOk = false;
        _aprsFiTestMessages = const [];
        _aprsFiTestResult = l10n.settingsAprsFiTestNoKey;
      });
      return;
    }
    if (dst.isEmpty) {
      setState(() {
        _aprsFiTestOk = false;
        _aprsFiTestMessages = const [];
        _aprsFiTestResult = l10n.settingsAprsFiTestNoCallSign;
      });
      return;
    }

    setState(() {
      _aprsFiTesting = true;
      _aprsFiTestMessages = const [];
      _aprsFiTestResult = l10n.settingsTestTesting;
    });

    final version = _broker.getValue<String>(0, 'AppVersion', '') ?? '';
    final result = await AprsFiClient.fetchMessages(
      apiKey: apiKey,
      dstCallsign: dst,
      userAgent: version.isEmpty ? 'HTCommander' : 'HTCommander/$version',
      timeout: const Duration(seconds: 15),
    );

    if (!mounted) return;
    setState(() {
      _aprsFiTesting = false;
      _aprsFiTestOk = result.ok;
      _aprsFiTestMessages = result.ok ? result.messages : const [];
      _aprsFiTestResult = result.ok
          ? l10n.settingsAprsFiTestSuccess(result.messages.length)
          : l10n.settingsTestFailed;
    });

    if (!result.ok && result.error != null) {
      _showTestErrorDialog(result.error!);
    }
  }

  /// Tests the entered RepeaterBook token with a small live query and reports
  /// whether RepeaterBook accepted it.
  Future<void> _testRepeaterBookToken() async {
    final l10n = AppLocalizations.of(context);
    final token = _repeaterBookTokenController.text.trim();
    if (token.isEmpty) {
      setState(() {
        _repeaterBookTestOk = false;
        _repeaterBookTestResult = l10n.settingsRepeaterBookTokenRequired;
      });
      return;
    }

    setState(() {
      _repeaterBookTesting = true;
      _repeaterBookTestResult = l10n.settingsTestTesting;
    });

    final client = RepeaterBookClient();
    try {
      // A tiny, specific query keeps the response small while still exercising
      // the token and User-Agent that a real search would use.
      final results = await client.search(
        RepeaterBookQuery(
          country: 'United States',
          state: 'Virginia',
          city: 'Arlington',
          mode: 'analog',
        ),
        token,
      );
      if (!mounted) return;
      setState(() {
        _repeaterBookTesting = false;
        _repeaterBookTestOk = true;
        _repeaterBookTestResult = l10n.settingsRepeaterBookTokenSuccess(
          results.length,
        );
      });
    } on RepeaterBookException catch (e) {
      if (!mounted) return;
      setState(() {
        _repeaterBookTesting = false;
        _repeaterBookTestOk = false;
        _repeaterBookTestResult = l10n.settingsRepeaterBookTokenFailure(
          repeaterBookErrorMessage(l10n, e),
        );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _repeaterBookTesting = false;
        _repeaterBookTestOk = false;
        _repeaterBookTestResult = l10n.settingsRepeaterBookTokenFailure(
          e.toString(),
        );
      });
    } finally {
      client.close();
    }
  }

  /// Shows the messages returned by a successful aprs.fi test, each labelled
  /// with the time aprs.fi recorded it, so the user can see what was retrieved.
  void _showAprsFiTestMessagesDialog() {
    final l10n = AppLocalizations.of(context);
    final timeFormat = DateFormat.yMd().add_Hms();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.settingsAprsFiTestMessagesTitle),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final m in _aprsFiTestMessages) ...[
                  Text(
                    '${timeFormat.format(m.time)} \u2014 ${m.srcCall}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  SelectableText(m.message),
                  const Divider(),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonOk),
          ),
        ],
      ),
    );
  }

  void _validateSpeechSettings() {
    _speechReplacementsInvalid = false;
    _speechAlertTermsInvalid = false;
    try {
      SpeechReplacements.parse(_speechReplacementsController.text.trim());
    } on FormatException {
      _speechReplacementsInvalid = true;
    }
    try {
      SpeechAlertMatcher.parse(_speechAlertTermsController.text.trim());
    } on FormatException {
      _speechAlertTermsInvalid = true;
    }
  }

  void _onSave() async {
    if (_checkingRecordingUsage) return;
    final l10n = AppLocalizations.of(context);
    if (isRadioSpeechSupported && _visibleTabs.contains('Comms')) {
      _validateSpeechSettings();
      if (_speechReplacementsInvalid || _speechAlertTermsInvalid) {
        _tabController.animateTo(_visibleTabs.indexOf('Comms'));
        _showAdvancedSpeechSettings();
        return;
      }
      _settings.speechReplacements = _speechReplacementsController.text.trim();
      _settings.speechAlertTerms = _speechAlertTermsController.text.trim();
    }
    final smtpPort = int.tryParse(_smtpPortController.text.trim());
    final pop3Port = int.tryParse(_pop3PortController.text.trim());
    final password = _mailServerPasswordController.text;
    final webAuthOn =
        _settings.webServerEnabled && _settings.webServerAuthEnabled;
    final newWebPassword = webAuthOn ? _webServerPasswordController.text : '';
    final effectiveWebPassword = newWebPassword.isNotEmpty
        ? newWebPassword
        : _settings.webServerPassword;
    if (_visibleTabs.contains('Servers') &&
        webAuthOn &&
        effectiveWebPassword.runes.length < 12) {
      setState(() => _webServerPasswordInvalid = true);
      _tabController.animateTo(_visibleTabs.indexOf('Servers'));
      return;
    }
    if (_visibleTabs.contains('Servers') &&
        (_settings.smtpServerEnabled || _settings.pop3ServerEnabled) &&
        (_settings.callSign.isEmpty ||
            password.length < 12 ||
            !RegExp(r'^[\x20-\x7e]+$').hasMatch(password) ||
            (_settings.smtpServerEnabled &&
                (smtpPort == null || smtpPort < 1 || smtpPort > 65535)) ||
            (_settings.pop3ServerEnabled &&
                (pop3Port == null || pop3Port < 1 || pop3Port > 65535)) ||
            (_settings.smtpServerEnabled &&
                _settings.pop3ServerEnabled &&
                smtpPort == pop3Port))) {
      setState(() => _mailServerSettingsInvalid = true);
      _tabController.animateTo(_visibleTabs.indexOf('Servers'));
      return;
    }
    _settings.smtpServerPort = smtpPort ?? _settings.smtpServerPort;
    _settings.pop3ServerPort = pop3Port ?? _settings.pop3ServerPort;
    _settings.mailServerPassword = password;
    if (_settings.customMapSourceEnabled &&
        !MapTileSource.isValidUrl(
          _customMapUrlController.text,
          requireHttps: kIsWeb && Uri.base.scheme == 'https',
        )) {
      setState(() => _customMapUrlInvalid = true);
      _tabController.animateTo(_visibleTabs.indexOf('Map'));
      return;
    }
    _settings.customMapSourceUrl = _customMapUrlController.text.trim();
    _settings.customMapSourceAttribution = _customMapAttributionController.text
        .trim();
    // Update settings from text controllers
    _settings.winlinkPassword = _winlinkPasswordController.text;
    // Blank means "keep the current password" so the pre-blanked field never
    // erases a stored password when the user saves without retyping it.
    if (_echoLinkPasswordController.text.isNotEmpty) {
      _settings.echoLinkPassword = _echoLinkPasswordController.text;
    }
    _settings.echoLinkLocation = _echoLinkLocationController.text;
    _settings.echoLinkProxyHost = _echoLinkProxyHostController.text.trim();
    _settings.echoLinkProxyPort =
        int.tryParse(_echoLinkProxyPortController.text.trim()) ?? 8100;
    _settings.echoLinkProxyPassword =
        _echoLinkProxyPasswordController.text.trim().isEmpty
        ? 'PUBLIC'
        : _echoLinkProxyPasswordController.text.trim();
    _settings.aprsIsServer = _aprsIsServerController.text.trim();
    _settings.aprsIsPort = int.tryParse(_aprsIsPortController.text) ?? 14580;
    _settings.aprsFiApiKey = _aprsFiApiKeyController.text.trim();
    _settings.repeaterBookToken = _repeaterBookTokenController.text.trim();
    _settings.webServerPort = int.tryParse(_webPortController.text) ?? 8080;
    if (newWebPassword.isNotEmpty) {
      _settings.webServerPassword = newWebPassword;
    }
    _settings.agwpeServerPort = int.tryParse(_agwpePortController.text) ?? 8000;
    final bbsWebPort = int.tryParse(_bbsWebPortController.text.trim());
    _settings.bbsWebServerPort =
        (bbsWebPort != null && bbsWebPort > 0 && bbsWebPort < 65536)
        ? bbsWebPort
        : 8023;
    _settings.airplaneServerUrl = _airplaneUrlController.text;
    _settings.homeAssistantMqttUrl = _homeAssistantUrlController.text.trim();
    _settings.homeAssistantUsername = _homeAssistantUsernameController.text;
    _settings.homeAssistantPassword = _homeAssistantPasswordController.text;

    // Check if any limit would cause items to be deleted.
    final counts = _historyCounts;
    final deletions = <String>[];
    if (counts != null) {
      if (_settings.maxAprsMessages > 0 &&
          counts.aprsMessages > _settings.maxAprsMessages) {
        deletions.add(
          l10n.settingsDeleteAprsMessages(
            counts.aprsMessages - _settings.maxAprsMessages,
          ),
        );
      }
      if (_settings.maxPackets > 0 && counts.packets > _settings.maxPackets) {
        deletions.add(
          l10n.settingsDeletePackets(counts.packets - _settings.maxPackets),
        );
      }
      if (_settings.maxSstvImages > 0 &&
          counts.sstvImages > _settings.maxSstvImages) {
        deletions.add(
          l10n.settingsDeleteSstvImages(
            counts.sstvImages - _settings.maxSstvImages,
          ),
        );
      }
      if (_settings.maxCommEvents > 0 &&
          counts.commEvents > _settings.maxCommEvents) {
        deletions.add(
          l10n.settingsDeleteCommEvents(
            counts.commEvents - _settings.maxCommEvents,
          ),
        );
      }
    }
    if (!kIsWeb &&
        _settings.maxRecordingMiB > 0 &&
        _settings.maxRecordingMiB != RecordingStorage.limitMiB) {
      setState(() => _checkingRecordingUsage = true);
      final int? bytes;
      try {
        bytes = await RecordingStorage.usageBytes();
      } finally {
        if (mounted) setState(() => _checkingRecordingUsage = false);
      }
      if (!mounted) return;
      setState(() => _recordingUsageBytes = bytes);
      if (bytes == null ||
          bytes > _settings.maxRecordingMiB * RecordingStorage.bytesPerMiB) {
        deletions.add(l10n.settingsLimitAudioRecordings);
      }
    }
    if (deletions.isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.settingsDeleteHistoryTitle),
          content: Text(
            l10n.settingsDeleteHistoryBody(
              deletions.map((d) => '\u2022 $d').join('\n'),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.commonCancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.commonOk),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }

    // Save all settings to DataBroker (persisted to SharedPreferences)
    _settings.avatarIcon = _avatarIcon;
    _settings.avatarImage = _avatarImage;
    _settings.saveToDataBroker();

    // Persist AllStarLink node-hosting configuration (device 0).
    _broker.dispatch(
      deviceId: 0,
      name: allStarNodeNumberKey,
      data: _allStarNodeNumberController.text.trim(),
      store: true,
    );
    _broker.dispatch(
      deviceId: 0,
      name: allStarNodePasswordKey,
      data: _allStarNodePasswordController.text,
      store: true,
    );
    _broker.dispatch(
      deviceId: 0,
      name: allStarBindPortKey,
      data: int.tryParse(_allStarBindPortController.text) ?? iax2DefaultPort,
      store: true,
    );
    _broker.dispatch(
      deviceId: 0,
      name: allStarRegMethodKey,
      data: allStarRegMethodToString(_allStarRegMethod),
      store: true,
    );
    _broker.dispatch(
      deviceId: 0,
      name: allStarAllowWtKey,
      data: _allStarAllowWt,
      store: true,
    );

    // Apply the selected application language (persists and rebuilds the app).
    LocaleController.instance.setLanguage(_settings.language);

    // Apply the selected theme mode (persists and rebuilds the app).
    ThemeController.instance.setThemeMode(_settings.themeMode);

    if (!mounted) return;
    Navigator.of(
      context,
    ).pop(true); // Return true to indicate settings were saved
  }

  // Helper for consistent input decoration
  InputDecoration _inputDecoration({String? hintText, String? labelText}) {
    return DialogStyles.inputDecoration(
      context,
      hintText: hintText,
      labelText: labelText,
    );
  }

  // Helper for section card styling
  BoxDecoration _sectionDecoration() {
    final theme = Theme.of(context);
    return BoxDecoration(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: theme.shadowColor.withValues(alpha: 0.05),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }

  // Bold section title style (theme-aware for light/dark).
  TextStyle _sectionTitleStyle() {
    return TextStyle(
      fontWeight: FontWeight.bold,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  // Small italic helper/hint text style (theme-aware for light/dark).
  TextStyle _hintStyle() {
    return TextStyle(
      fontSize: 12,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontStyle: FontStyle.italic,
    );
  }

  // Small non-italic secondary text style (theme-aware for light/dark).
  TextStyle _secondaryStyle() {
    return TextStyle(
      fontSize: 12,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Dialog(
      backgroundColor: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 550, maxHeight: 650),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Tab bar - centered
              TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.center,
                labelColor: scheme.primary,
                unselectedLabelColor: scheme.onSurfaceVariant,
                indicatorColor: scheme.primary,
                indicatorSize: TabBarIndicatorSize.label,
                dividerColor: Colors.transparent,
                tabs: _visibleTabs.map((t) => Tab(text: _tabTitle(t))).toList(),
              ),
              const SizedBox(height: 8),
              // Tab content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: _visibleTabs.map(_buildTabContentFor).toList(),
                ),
              ),
              const SizedBox(height: 16),
              // Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(null),
                    style: DialogStyles.secondaryButtonStyle(context),
                    child: Text(AppLocalizations.of(context).commonCancel),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _checkingRecordingUsage ? null : _onSave,
                    style: DialogStyles.primaryButtonStyle(context),
                    child: Text(AppLocalizations.of(context).commonOk),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildApplicationTab() {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Application language selector
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _sectionDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.settingsLanguage, style: _sectionTitleStyle()),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _settings.language,
                  decoration: _inputDecoration(),
                  items: [
                    DropdownMenuItem(
                      value: LocaleController.systemTag,
                      child: Text(l10n.languageSystem),
                    ),
                    DropdownMenuItem(
                      value: 'en',
                      child: Text(l10n.languageEnglish),
                    ),
                    DropdownMenuItem(
                      value: 'fr',
                      child: Text(l10n.languageFrench),
                    ),
                    DropdownMenuItem(
                      value: 'es',
                      child: Text(l10n.languageSpanish),
                    ),
                    DropdownMenuItem(
                      value: 'zh',
                      child: Text(l10n.languageChinese),
                    ),
                    DropdownMenuItem(
                      value: 'ja',
                      child: Text(l10n.languageJapanese),
                    ),
                    DropdownMenuItem(
                      value: 'hi',
                      child: Text(l10n.languageHindi),
                    ),
                    DropdownMenuItem(
                      value: 'de',
                      child: Text(l10n.languageGerman),
                    ),
                    DropdownMenuItem(
                      value: 'pl',
                      child: Text(l10n.languagePolish),
                    ),
                    DropdownMenuItem(
                      value: 'it',
                      child: Text(l10n.languageItalian),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _settings.language = value);
                  },
                ),
                const SizedBox(height: 8),
                Text(l10n.settingsLanguageHint, style: _hintStyle()),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Application theme mode selector
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _sectionDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.settingsThemeMode, style: _sectionTitleStyle()),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _settings.themeMode,
                  decoration: _inputDecoration(),
                  items: [
                    DropdownMenuItem(
                      value: ThemeController.systemTag,
                      child: Text(l10n.settingsThemeModeSystem),
                    ),
                    DropdownMenuItem(
                      value: ThemeController.lightTag,
                      child: Text(l10n.settingsThemeModeLight),
                    ),
                    DropdownMenuItem(
                      value: ThemeController.darkTag,
                      child: Text(l10n.settingsThemeModeDark),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _settings.themeMode = value);
                    // Apply immediately so the change can be previewed live.
                    ThemeController.instance.setThemeMode(value);
                  },
                ),
                const SizedBox(height: 8),
                Text(l10n.settingsThemeModeHint, style: _hintStyle()),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Optional features
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _sectionDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Features', style: _sectionTitleStyle()),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Checkbox(
                      value: _settings.satelliteSupport,
                      onChanged: (value) {
                        setState(
                          () => _settings.satelliteSupport = value ?? false,
                        );
                      },
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(
                          () => _settings.satelliteSupport =
                              !_settings.satelliteSupport,
                        ),
                        child: const Text('Satellite'),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Checkbox(
                      value: _settings.meshCoreSupport,
                      onChanged: (value) {
                        setState(
                          () => _settings.meshCoreSupport = value ?? false,
                        );
                      },
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(
                          () => _settings.meshCoreSupport =
                              !_settings.meshCoreSupport,
                        ),
                        child: const Text('MeshCore'),
                      ),
                    ),
                  ],
                ),
                if (isDesktop)
                  Row(
                    children: [
                      Checkbox(
                        value: _settings.sdrSupport,
                        onChanged: (value) => setState(
                          () => _settings.sdrSupport = value ?? false,
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(
                            () => _settings.sdrSupport = !_settings.sdrSupport,
                          ),
                          child: Text(l10n.sdrFeature),
                        ),
                      ),
                    ],
                  ),
                Row(
                  children: [
                    Checkbox(
                      value: _settings.messageNotifications,
                      onChanged: (value) {
                        setState(
                          () => _settings.messageNotifications = value ?? false,
                        );
                      },
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(
                          () => _settings.messageNotifications =
                              !_settings.messageNotifications,
                        ),
                        child: const Text('Notifications'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Round operator avatar shown at the License tab's top-right. Tapping it
  /// opens the avatar customization menu.
  Widget _buildAvatarButton() {
    return Tooltip(
      message: AppLocalizations.of(context).contactAvatarCustomize,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTapDown: (details) => _showAvatarMenu(details.globalPosition),
        child: ContactAvatar(
          callsign: _settings.callSign,
          avatarIcon: _avatarIcon,
          avatarImage: _avatarImage,
          radius: 28,
        ),
      ),
    );
  }

  Future<void> _showAvatarMenu(Offset globalPosition) async {
    final l10n = AppLocalizations.of(context);
    // A snapshot of any clipboard image, read up front so a "Paste" item can be
    // offered only when one is available.
    Uint8List? clipboardImage;
    try {
      clipboardImage = await Pasteboard.image;
    } catch (_) {
      clipboardImage = null;
    }
    if (!mounted) return;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final hasCustom = _avatarIcon != null || _avatarImage != null;
    final selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        globalPosition & const Size(1, 1),
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem<String>(
          value: 'logo',
          child: Text(l10n.contactAvatarChooseLogo),
        ),
        PopupMenuItem<String>(
          value: 'image',
          child: Text(l10n.contactAvatarChooseImage),
        ),
        if (clipboardImage != null)
          PopupMenuItem<String>(
            value: 'paste',
            child: Text(l10n.contactAvatarPaste),
          ),
        if (hasCustom)
          PopupMenuItem<String>(
            value: 'reset',
            child: Text(l10n.contactAvatarReset),
          ),
      ],
    );
    if (selected == null || !mounted) return;
    switch (selected) {
      case 'logo':
        await _chooseAvatarLogo();
        break;
      case 'image':
        await _chooseAvatarImage();
        break;
      case 'paste':
        if (clipboardImage != null) await _cropAndSetAvatar(clipboardImage);
        break;
      case 'reset':
        setState(() {
          _avatarIcon = null;
          _avatarImage = null;
        });
        break;
    }
  }

  Future<void> _chooseAvatarLogo() async {
    final name = await showContactLogoPicker(context);
    if (name == null || !mounted) return;
    setState(() {
      _avatarIcon = name;
      _avatarImage = null; // a logo replaces any custom image
    });
  }

  Future<void> _chooseAvatarImage() async {
    FilePickerResult? result;
    try {
      result = await FilePicker.pickFiles(type: FileType.image, withData: true);
    } catch (_) {
      return;
    }
    if (result == null || result.files.isEmpty || !mounted) return;
    final file = result.files.single;
    var bytes = file.bytes;
    if (bytes == null && !kIsWeb && file.path != null) {
      try {
        bytes = await File(file.path!).readAsBytes();
      } catch (_) {
        bytes = null;
      }
    }
    if (bytes == null || !mounted) return;
    await _cropAndSetAvatar(bytes);
  }

  /// Runs [bytes] through the crop dialog and stores the resulting avatar image.
  Future<void> _cropAndSetAvatar(Uint8List bytes) async {
    final b64 = await showImageCropDialog(context, bytes);
    if (b64 == null || !mounted) return;
    setState(() {
      _avatarImage = b64;
      _avatarIcon = null; // a custom image replaces any chosen logo
    });
  }

  Widget _buildLicenseTab() {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Info text with the operator's own avatar on the upper right.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.settingsLicenseInfo,
                      style: DialogStyles.bodyStyle,
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () =>
                          _launchUrl('https://www.arrl.org/getting-licensed'),
                      child: const Text(
                        'www.arrl.org/getting-licensed',
                        style: DialogStyles.linkStyle,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              _buildAvatarButton(),
            ],
          ),
          const SizedBox(height: 24),
          // Call Sign & Station ID group
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _sectionDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.settingsCallSignStationId,
                  style: _sectionTitleStyle(),
                ),
                const SizedBox(height: 16),
                // Call Sign & Station ID on the same line
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Call Sign
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.settingsCallSign,
                            style: DialogStyles.labelStyle,
                          ),
                          const SizedBox(height: 4),
                          TextField(
                            controller: _callSignController,
                            decoration: _inputDecoration(
                              hintText: l10n.settingsCallSignHint,
                            ),
                            textCapitalization: TextCapitalization.characters,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[A-Za-z0-9-]'),
                              ),
                              const CallsignInputFormatter(),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Station ID
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.settingsStationId,
                            style: DialogStyles.labelStyle,
                          ),
                          const SizedBox(height: 4),
                          DropdownButtonFormField<int>(
                            key: ValueKey(_settings.stationId),
                            initialValue: _settings.stationId,
                            decoration: _inputDecoration(),
                            items: List.generate(
                              16,
                              (i) => DropdownMenuItem(
                                value: i,
                                child: Text(
                                  i == 0 ? l10n.settingsNone : i.toString(),
                                ),
                              ),
                            ),
                            onChanged: (value) {
                              setState(() {
                                _settings.stationId = value ?? 0;
                                if (_callSignController.text.contains('-')) {
                                  _callSignController.value = TextEditingValue(
                                    text:
                                        '${_settings.callSign}-${_settings.stationId}',
                                    selection: TextSelection.collapsed(
                                      offset:
                                          _settings.callSign.length +
                                          1 +
                                          _settings.stationId.toString().length,
                                    ),
                                  );
                                }
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Allow Transmit
                Row(
                  children: [
                    Checkbox(
                      value: _settings.allowTransmit,
                      onChanged: _settings.callSign.length >= 3
                          ? (value) {
                              setState(
                                () => _settings.allowTransmit = value ?? false,
                              );
                            }
                          : null,
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: _settings.callSign.length >= 3
                            ? () => setState(
                                () => _settings.allowTransmit =
                                    !_settings.allowTransmit,
                              )
                            : null,
                        child: Text(
                          l10n.settingsAllowTransmit,
                          style: TextStyle(
                            color: _settings.callSign.length >= 3
                                ? null
                                : Theme.of(context).disabledColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_settings.callSign.length < 3)
                  Text(l10n.settingsCallSignHelp, style: _hintStyle()),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildLocationSection(),
        ],
      ),
    );
  }

  /// Location source section on the License tab: choose between the live GPS
  /// (radio or serial GPS) and a manually picked location. The manual location
  /// is sent to the radio and used for APRS-IS and satellite tracking.
  Widget _buildLocationSection() {
    final l10n = AppLocalizations.of(context);
    final manual = _settings.manualLocationEnabled;
    final phoneSupported = LocationHandler.deviceGpsSupported;
    final source = manual
        ? _LocationSource.manual
        : (phoneSupported && _settings.phoneLocationEnabled)
        ? _LocationSource.phone
        : _LocationSource.gps;
    final hasCoords =
        _settings.manualLatitude != 0 || _settings.manualLongitude != 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _sectionDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.settingsLocation, style: _sectionTitleStyle()),
          const SizedBox(height: 8),
          Text(l10n.settingsLocationInfo, style: _secondaryStyle()),
          const SizedBox(height: 8),
          RadioGroup<_LocationSource>(
            groupValue: source,
            onChanged: _onLocationSourceChanged,
            child: Material(
              color: Colors.transparent,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RadioListTile<_LocationSource>(
                    value: _LocationSource.gps,
                    title: Text(l10n.settingsLocationSourceGps),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                  ),
                  if (phoneSupported)
                    RadioListTile<_LocationSource>(
                      value: _LocationSource.phone,
                      title: Text(l10n.settingsLocationSourcePhone),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    ),
                  RadioListTile<_LocationSource>(
                    value: _LocationSource.manual,
                    title: Text(l10n.settingsLocationSourceManual),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                  ),
                ],
              ),
            ),
          ),
          if (_phoneLocationDenied) ...[
            const SizedBox(height: 8),
            Text(
              l10n.settingsLocationPhoneDenied,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            if (_showLocationSettingsButton) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Geolocator.openAppSettings(),
                icon: const Icon(Icons.settings, size: 18),
                label: Text(l10n.settingsLocationPhoneOpenSettings),
              ),
            ],
          ],
          if (manual) ...[
            const SizedBox(height: 8),
            if (hasCoords)
              Row(
                children: [
                  Expanded(
                    child: _coordDisplay(
                      l10n.settingsLocationLatitude,
                      _settings.manualLatitude.toStringAsFixed(5),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _coordDisplay(
                      l10n.settingsLocationLongitude,
                      _settings.manualLongitude.toStringAsFixed(5),
                    ),
                  ),
                ],
              )
            else
              Text(l10n.settingsLocationNotSet, style: _hintStyle()),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _pickManualLocation,
              icon: const Icon(Icons.map, size: 18),
              label: Text(l10n.settingsLocationSelectOnMap),
            ),
          ],
        ],
      ),
    );
  }

  /// Applies a Location source choice. Selecting the phone GPS asks the OS for
  /// location permission first and only takes effect if it is granted.
  Future<void> _onLocationSourceChanged(_LocationSource? value) async {
    if (value == _LocationSource.phone) {
      LocationPermission permission;
      try {
        permission = await Geolocator.requestPermission();
        // No permission model (Linux GeoClue, some browsers): probe for a fix.
        if (permission == LocationPermission.unableToDetermine) {
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              timeLimit: Duration(seconds: 15),
            ),
          );
        }
      } catch (_) {
        permission = LocationPermission.denied;
      }
      if (!mounted) return;
      final granted = LocationHandler.isPermissionUsable(permission);
      setState(() {
        _phoneLocationDenied = !granted;
        _showLocationSettingsButton =
            !granted && LocationHandler.canOpenLocationSettings;
        if (granted) {
          _settings.manualLocationEnabled = false;
          _settings.phoneLocationEnabled = true;
        }
      });
      return;
    }
    setState(() {
      _phoneLocationDenied = false;
      _showLocationSettingsButton = false;
      _settings.manualLocationEnabled = value == _LocationSource.manual;
      _settings.phoneLocationEnabled = false;
    });
  }

  /// Small labelled read-only coordinate display used by the Location section.
  Widget _coordDisplay(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: DialogStyles.labelStyle),
        const SizedBox(height: 4),
        Text(value, style: DialogStyles.bodyStyle),
      ],
    );
  }

  /// Opens the map picker and stores the chosen coordinates in the settings.
  Future<void> _pickManualLocation() async {
    final result = await showLocationPickerDialog(
      context,
      latitude: _settings.manualLatitude,
      longitude: _settings.manualLongitude,
    );
    if (result == null || !mounted) return;
    setState(() {
      _settings.manualLatitude = result.latitude;
      _settings.manualLongitude = result.longitude;
    });
  }

  Widget _buildAprsTab() {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.settingsAprsIntro, style: DialogStyles.bodyStyle),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _sectionDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.settingsAprsRoutes, style: _sectionTitleStyle()),
                const SizedBox(height: 8),
                // Routes list
                Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: ListView.builder(
                      itemCount: _settings.aprsRoutes.length,
                      itemBuilder: (context, index) {
                        final route = _settings.aprsRoutes[index];
                        final isProtected = AppSettings.isProtectedRouteName(
                          route.name,
                        );
                        final canDelete = !isProtected;
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onSecondaryTapDown: (details) =>
                              _showRouteContextMenu(
                                details.globalPosition,
                                index,
                              ),
                          onLongPressStart: (details) => _showRouteContextMenu(
                            details.globalPosition,
                            index,
                          ),
                          child: ListTile(
                            dense: true,
                            title: Text(route.name),
                            subtitle: Text(route.path),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit, size: 20),
                                  tooltip: isProtected
                                      ? l10n.settingsEditRouteProtected
                                      : l10n.settingsEditRoute,
                                  onPressed: isProtected
                                      ? null
                                      : () => _editAprsRoute(index),
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.delete,
                                    size: 20,
                                    color: canDelete
                                        ? Colors.red.shade400
                                        : null,
                                  ),
                                  tooltip: canDelete
                                      ? l10n.settingsDeleteRoute
                                      : l10n.settingsDeleteRouteProtected,
                                  onPressed: canDelete
                                      ? () => _deleteAprsRoute(index)
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ElevatedButton(
                      onPressed: _addAprsRoute,
                      child: Text(l10n.settingsAdd),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildAprsIsSection(),
        ],
      ),
    );
  }

  /// APRS-IS (internet gateway) settings section shown on the APRS tab.
  Widget _buildAprsIsSection() {
    final l10n = AppLocalizations.of(context);
    final hasCallSign = _settings.callSign.isNotEmpty;
    final account = hasCallSign ? _settings.callSign : l10n.settingsNone;
    final passcodeValid = _aprsIsPasscodeValid;
    final passcodeEntered = _aprsIsPasscodeController.text.trim().isNotEmpty;
    // Turning APRS-IS on requires a valid passcode, but it can always be
    // turned off (e.g. a previously enabled station whose passcode is blank).
    final canToggle = hasCallSign && (passcodeValid || _settings.aprsIsEnabled);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _sectionDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.settingsAprsIsTitle, style: _sectionTitleStyle()),
          const SizedBox(height: 8),
          Text(l10n.settingsAprsIsIntro, style: DialogStyles.bodyStyle),
          const SizedBox(height: 4),
          InkWell(
            onTap: () => _launchUrl('https://www.aprs-is.net'),
            child: const Text('www.aprs-is.net', style: DialogStyles.linkStyle),
          ),
          const SizedBox(height: 16),
          if (!hasCallSign) ...[
            Text(l10n.settingsAprsIsNoCallSign, style: _secondaryStyle()),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              Checkbox(
                value: _settings.aprsIsEnabled,
                onChanged: canToggle
                    ? (value) => setState(
                        () => _settings.aprsIsEnabled = value ?? false,
                      )
                    : null,
              ),
              Expanded(
                child: GestureDetector(
                  onTap: canToggle
                      ? () => setState(
                          () => _settings.aprsIsEnabled =
                              !_settings.aprsIsEnabled,
                        )
                      : null,
                  child: Text(l10n.settingsAprsIsEnable),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.settingsAprsIsPasscodeFor(account),
                style: DialogStyles.labelStyle,
              ),
              const SizedBox(height: 4),
              TextField(
                controller: _aprsIsPasscodeController,
                enabled: hasCallSign,
                // Once APRS-IS is enabled with a valid passcode, hide the
                // passcode behind dots and lock the field. The user must
                // un-check APRS-IS to reveal and change it.
                readOnly: _settings.aprsIsEnabled && passcodeValid,
                obscureText: _settings.aprsIsEnabled && passcodeValid,
                keyboardType: TextInputType.number,
                decoration:
                    _inputDecoration(
                      hintText: l10n.settingsAprsIsPasscodeHint,
                    ).copyWith(
                      // Highlight the field in light red when a passcode is
                      // entered but does not match the call sign.
                      fillColor: (passcodeEntered && !passcodeValid)
                          ? const Color(0xFFFFCDD2)
                          : null,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.settingsAprsIsServerRegion,
                style: DialogStyles.labelStyle,
              ),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                initialValue: _aprsIsCustomServer
                    ? ''
                    : _aprsIsServerController.text.trim(),
                decoration: _inputDecoration(),
                items: _aprsIsRegionItems(l10n),
                onChanged: hasCallSign
                    ? (value) => setState(() {
                        if (value == null || value.isEmpty) {
                          _aprsIsCustomServer = true;
                        } else {
                          _aprsIsCustomServer = false;
                          _aprsIsServerController.text = value;
                          _aprsIsPortController.text = _aprsIsDefaultPort
                              .toString();
                        }
                      })
                    : null,
              ),
              if (_aprsIsCustomServer) ...[
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.settingsAprsIsServer,
                            style: DialogStyles.labelStyle,
                          ),
                          const SizedBox(height: 4),
                          TextField(
                            controller: _aprsIsServerController,
                            enabled: hasCallSign,
                            decoration: _inputDecoration().copyWith(
                              suffixIcon: _presetMenu(
                                enabled: hasCallSign,
                                presets: _aprsIsServerPresets,
                                onSelected: (value) => setState(
                                  () => _aprsIsServerController.text = value,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.settingsPort,
                            style: DialogStyles.labelStyle,
                          ),
                          const SizedBox(height: 4),
                          TextField(
                            controller: _aprsIsPortController,
                            enabled: hasCallSign,
                            keyboardType: TextInputType.number,
                            decoration: _inputDecoration().copyWith(
                              suffixIcon: _presetMenu(
                                enabled: hasCallSign,
                                presets: _aprsIsPortPresets,
                                onSelected: (value) => setState(
                                  () => _aprsIsPortController.text = value,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.settingsAprsIsRange, style: DialogStyles.labelStyle),
              const SizedBox(height: 4),
              DropdownButtonFormField<int>(
                initialValue:
                    _aprsIsRangeItems(
                      l10n,
                    ).any((e) => e.value == _settings.aprsIsRangeKm)
                    ? _settings.aprsIsRangeKm
                    : 0,
                decoration: _inputDecoration(),
                items: _aprsIsRangeItems(l10n),
                onChanged: hasCallSign
                    ? (value) =>
                          setState(() => _settings.aprsIsRangeKm = value ?? 0)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(l10n.settingsAprsIsRangeHelp, style: _secondaryStyle()),
          const SizedBox(height: 16),
          Row(
            children: [
              Checkbox(
                value: _settings.aprsIsBulletins,
                onChanged: hasCallSign
                    ? (value) => setState(
                        () => _settings.aprsIsBulletins = value ?? false,
                      )
                    : null,
              ),
              Expanded(
                child: GestureDetector(
                  onTap: hasCallSign
                      ? () => setState(
                          () => _settings.aprsIsBulletins =
                              !_settings.aprsIsBulletins,
                        )
                      : null,
                  child: Text(l10n.settingsAprsIsBulletins),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Checkbox(
                value: _settings.aprsIsGateToRf,
                onChanged: hasCallSign
                    ? (value) => setState(
                        () => _settings.aprsIsGateToRf = value ?? false,
                      )
                    : null,
              ),
              Expanded(
                child: GestureDetector(
                  onTap: hasCallSign
                      ? () => setState(
                          () => _settings.aprsIsGateToRf =
                              !_settings.aprsIsGateToRf,
                        )
                      : null,
                  child: Text(l10n.settingsAprsIsGateToRf),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(l10n.settingsAprsIsGateToRfHelp, style: _secondaryStyle()),
          const SizedBox(height: 16),
          // Cloud push notifications via aprs.meshcentral.com. Available on
          // Android through FCM and iOS through APNs.
          // Available once APRS-IS is enabled with a valid passcode (used to
          // authenticate with the server); otherwise disabled and forced off.
          Builder(
            builder: (context) {
              if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
                return const SizedBox.shrink();
              }
              final cloudAvailable = _settings.aprsIsEnabled && passcodeValid;
              if (!cloudAvailable && _settings.aprsCloudNotifications) {
                // Keep the stored value consistent when the prerequisite is lost.
                _settings.aprsCloudNotifications = false;
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Checkbox(
                        value: _settings.aprsCloudNotifications,
                        onChanged: cloudAvailable
                            ? (value) => setState(
                                () => _settings.aprsCloudNotifications =
                                    value ?? false,
                              )
                            : null,
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: cloudAvailable
                              ? () => setState(
                                  () => _settings.aprsCloudNotifications =
                                      !_settings.aprsCloudNotifications,
                                )
                              : null,
                          child: Text(l10n.settingsAprsCloudNotifications),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.settingsAprsCloudNotificationsHelp,
                    style: _secondaryStyle(),
                  ),
                ],
              );
            },
          ),
          const Divider(height: 32),
          Text(l10n.settingsAprsFiTitle, style: _sectionTitleStyle()),
          const SizedBox(height: 8),
          Text(l10n.settingsAprsFiIntro, style: DialogStyles.bodyStyle),
          const SizedBox(height: 4),
          InkWell(
            onTap: () => _launchUrl('https://aprs.fi/account/'),
            child: const Text(
              'aprs.fi/account/',
              style: DialogStyles.linkStyle,
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.settingsAprsFiApiKey, style: DialogStyles.labelStyle),
          const SizedBox(height: 4),
          TextField(
            controller: _aprsFiApiKeyController,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            decoration: _inputDecoration(
              hintText: l10n.settingsAprsFiApiKeyHint,
            ),
            onChanged: (_) {
              // Rebuild so the Test button's enabled state tracks the field and
              // any prior result is cleared.
              setState(() {
                _aprsFiTestResult = '';
                _aprsFiTestMessages = const [];
              });
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ElevatedButton(
                onPressed:
                    (_aprsFiApiKeyController.text.trim().isNotEmpty &&
                        !_aprsFiTesting)
                    ? _testAprsFiApiKey
                    : null,
                child: Text(l10n.settingsTest),
              ),
              if (_aprsFiTestResult.isNotEmpty) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _aprsFiTestResult,
                    style: TextStyle(
                      color: _aprsFiTesting
                          ? Theme.of(context).colorScheme.onSurfaceVariant
                          : (_aprsFiTestOk
                                ? Colors.green.shade700
                                : Colors.red.shade700),
                    ),
                  ),
                ),
                if (_aprsFiTestOk && _aprsFiTestMessages.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.visibility_outlined),
                    iconSize: 20,
                    visualDensity: VisualDensity.compact,
                    tooltip: l10n.settingsAprsFiTestMessagesTitle,
                    onPressed: _showAprsFiTestMessagesDialog,
                  ),
                ],
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// Default APRS-IS port (filtered feed) used when a well-known server region
  /// is selected from the simplified dropdown.
  static const int _aprsIsDefaultPort = 14580;

  /// Well-known APRS-IS server hostnames offered as friendly regions in the
  /// simplified server dropdown. A stored server matching one of these (on the
  /// default port) shows the region instead of the raw server/port fields.
  static const List<String> _aprsIsRegionHosts = [
    'rotate.aprs2.net',
    'noam.aprs2.net',
    'soam.aprs2.net',
    'euro.aprs2.net',
    'asia.aprs2.net',
    'aunz.aprs2.net',
  ];

  /// Region dropdown items mapping a friendly name to a well-known server
  /// hostname. The final entry (empty value) is "Custom", which reveals the
  /// raw server/port fields.
  List<DropdownMenuItem<String>> _aprsIsRegionItems(AppLocalizations l10n) {
    return [
      DropdownMenuItem(
        value: 'rotate.aprs2.net',
        child: Text(l10n.settingsAprsIsRegionWorldwide),
      ),
      DropdownMenuItem(
        value: 'noam.aprs2.net',
        child: Text(l10n.settingsAprsIsRegionNorthAmerica),
      ),
      DropdownMenuItem(
        value: 'soam.aprs2.net',
        child: Text(l10n.settingsAprsIsRegionSouthAmerica),
      ),
      DropdownMenuItem(
        value: 'euro.aprs2.net',
        child: Text(l10n.settingsAprsIsRegionEurope),
      ),
      DropdownMenuItem(
        value: 'asia.aprs2.net',
        child: Text(l10n.settingsAprsIsRegionAsia),
      ),
      DropdownMenuItem(
        value: 'aunz.aprs2.net',
        child: Text(l10n.settingsAprsIsRegionOceania),
      ),
      DropdownMenuItem(value: '', child: Text(l10n.settingsAprsIsRegionCustom)),
    ];
  }

  /// Common APRS-IS servers offered in the preset dropdown. Users may still
  /// type any server they like.
  static const List<(String, String)> _aprsIsServerPresets = [
    ('rotate.aprs2.net', 'Worldwide (rotate)'),
    ('noam.aprs2.net', 'North America'),
    ('soam.aprs2.net', 'South America'),
    ('euro.aprs2.net', 'Europe'),
    ('asia.aprs2.net', 'Asia'),
    ('aunz.aprs2.net', 'Oceania'),
  ];

  /// Common APRS-IS ports offered in the preset dropdown. Users may still type
  /// any port they like.
  static const List<(String, String)> _aprsIsPortPresets = [
    ('14580', 'Filtered feed'),
    ('10152', 'Full feed'),
    ('23000', 'Full feed (UDP)'),
  ];

  /// A trailing dropdown button that fills a text field with a chosen preset.
  /// Each preset is a (value, description) pair; the value is what gets typed
  /// into the field.
  Widget _presetMenu({
    required bool enabled,
    required List<(String, String)> presets,
    required ValueChanged<String> onSelected,
  }) {
    return PopupMenuButton<String>(
      enabled: enabled,
      icon: const Icon(Icons.arrow_drop_down),
      tooltip: '',
      position: PopupMenuPosition.under,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final (value, label) in presets)
          PopupMenuItem<String>(
            value: value,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(value),
                const SizedBox(width: 8),
                Text(label, style: _secondaryStyle()),
              ],
            ),
          ),
      ],
    );
  }

  /// APRS-IS range dropdown items. Distances are stored in kilometres; the
  /// labels are shown in miles or km depending on the OS regional (metric)
  /// setting, reusing the same detection as the APRS weather feature.
  List<DropdownMenuItem<int>> _aprsIsRangeItems(AppLocalizations l10n) {
    final metric = WeatherData.systemUsesMetric;
    final items = <DropdownMenuItem<int>>[
      DropdownMenuItem<int>(value: 0, child: Text(l10n.settingsAprsIsRangeOff)),
    ];
    for (final n in const [10, 20, 30, 40, 50, 60]) {
      final km = metric ? n : (n * 1.60934).round();
      items.add(
        DropdownMenuItem<int>(
          value: km,
          child: Text(
            metric
                ? l10n.settingsAprsIsRangeKm(n)
                : l10n.settingsAprsIsRangeMiles(n),
          ),
        ),
      );
    }
    return items;
  }

  void _addAprsRoute() async {
    final result = await showDialog<AprsRoute>(
      context: context,
      builder: (context) => AprsRouteDialog(
        existingNames: _settings.aprsRoutes.map((r) => r.name).toList(),
      ),
    );
    if (result != null) {
      setState(() => _settings.aprsRoutes.add(result));
    }
  }

  void _editAprsRoute(int index) async {
    final result = await showDialog<AprsRoute>(
      context: context,
      builder: (context) => AprsRouteDialog(
        route: _settings.aprsRoutes[index],
        existingNames: [
          for (var i = 0; i < _settings.aprsRoutes.length; i++)
            if (i != index) _settings.aprsRoutes[i].name,
        ],
      ),
    );
    if (result != null) {
      setState(() => _settings.aprsRoutes[index] = result);
    }
  }

  void _deleteAprsRoute(int index) {
    setState(() => _settings.aprsRoutes.removeAt(index));
  }

  /// True when the route at [index] can swap with the one above it.
  bool _canMoveRouteUp(int index) => index > 0;

  /// True when the route at [index] can swap with the one below it.
  bool _canMoveRouteDown(int index) => index < _settings.aprsRoutes.length - 1;

  void _moveAprsRoute(int index, int delta) {
    setState(() {
      final routes = _settings.aprsRoutes;
      final route = routes.removeAt(index);
      routes.insert(index + delta, route);
    });
  }

  /// Right-click / long-press menu offering "Move up" and "Move down" for the
  /// route at [index]; entries are disabled when the move is not possible.
  Future<void> _showRouteContextMenu(Offset position, int index) async {
    final l10n = AppLocalizations.of(context);
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final selected = await showMenu<int>(
      context: context,
      position: RelativeRect.fromRect(
        position & const Size(40, 40),
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem<int>(
          value: -1,
          enabled: _canMoveRouteUp(index),
          child: Row(
            children: [
              const Icon(Icons.arrow_upward, size: 18),
              const SizedBox(width: 8),
              Text(l10n.settingsMoveRouteUp),
            ],
          ),
        ),
        PopupMenuItem<int>(
          value: 1,
          enabled: _canMoveRouteDown(index),
          child: Row(
            children: [
              const Icon(Icons.arrow_downward, size: 18),
              const SizedBox(width: 8),
              Text(l10n.settingsMoveRouteDown),
            ],
          ),
        ),
      ],
    );
    if (selected != null) _moveAprsRoute(index, selected);
  }

  /// Human-readable size, e.g. "923 MB" or "1.2 GB".
  static String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 MB';
    final mb = bytes / (1024 * 1024);
    if (mb >= 1024) return '${(mb / 1024).toStringAsFixed(1)} GB';
    return '${mb.toStringAsFixed(0)} MB';
  }

  /// Display name for a recognition language code.
  String _sttLanguageName(String code) {
    final l10n = AppLocalizations.of(context);
    switch (code) {
      case 'auto':
        return l10n.settingsLangAutoDetect;
      case 'en':
        return l10n.languageEnglish;
      case 'zh':
        return l10n.settingsLangChinese;
      case 'ja':
        return l10n.settingsLangJapanese;
      case 'ko':
        return l10n.settingsLangKorean;
      case 'yue':
        return l10n.settingsLangCantonese;
    }
    return code;
  }

  /// Speech-to-text setup: model selection, language and on-device management.
  Widget _buildSpeechRecognitionSection() {
    if (!isRadioSpeechSupported) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final heading = Row(
      children: [
        Expanded(
          child: Text(l10n.settingsSpeechToText, style: _sectionTitleStyle()),
        ),
        TextButton(
          onPressed: _showAdvancedSpeechSettings,
          child: Text(l10n.settingsSpeechAdvanced),
        ),
      ],
    );
    // Android transcribes via the OS on-device recognizer, which downloads no
    // model into the app, so the sherpa model picker/status is not shown.
    if (defaultTargetPlatform == TargetPlatform.android) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: _sectionDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading,
            const SizedBox(height: 8),
            Text(l10n.settingsSpeechToTextInfo, style: DialogStyles.bodyStyle),
          ],
        ),
      );
    }
    final model = SherpaModelManager.modelById(_settings.voiceModel);
    final langCodes = model.languages ?? const <String>[];
    final sttLang = langCodes.contains(_settings.voiceLanguage)
        ? _settings.voiceLanguage
        : (langCodes.isNotEmpty ? langCodes.first : 'auto');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _sectionDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading,
          const SizedBox(height: 8),
          Text(l10n.settingsSpeechToTextInfo, style: DialogStyles.bodyStyle),
          const SizedBox(height: 16),
          Text(l10n.settingsModel, style: DialogStyles.labelStyle),
          const SizedBox(height: 4),
          DropdownButtonFormField<String>(
            initialValue: model.id,
            isExpanded: true,
            decoration: _inputDecoration(),
            items: SherpaModelManager.models.map((m) {
              final size = m.downloadLabel.replaceAll(' download', '');
              // Merge the size into a trailing "(...)" in the name so a
              // model like "Zipformer (real-time)" shows one parenthesis.
              final label = m.name.endsWith(')')
                  ? '${m.name.substring(0, m.name.length - 1)}, $size)'
                  : '${m.name}  ($size)';
              return DropdownMenuItem(value: m.id, child: Text(label));
            }).toList(),
            onChanged: (value) {
              final id = value ?? SherpaModelManager.defaultModelId;
              setState(() => _settings.voiceModel = id);
              SherpaModelManager.refreshStatus(id);
            },
          ),
          const SizedBox(height: 6),
          Text(model.description, style: _secondaryStyle()),
          const SizedBox(height: 16),
          if (model.hasLanguageSelection) ...[
            Text(
              l10n.settingsRecognitionLanguage,
              style: DialogStyles.labelStyle,
            ),
            const SizedBox(height: 4),
            DropdownButtonFormField<String>(
              initialValue: sttLang,
              isExpanded: true,
              decoration: _inputDecoration(),
              items: langCodes
                  .map(
                    (c) => DropdownMenuItem(
                      value: c,
                      child: Text(_sttLanguageName(c)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() => _settings.voiceLanguage = value ?? 'auto');
              },
            ),
            const SizedBox(height: 6),
            Text(
              l10n.settingsRecognitionLanguageHelp,
              style: _secondaryStyle(),
            ),
            const SizedBox(height: 16),
          ],
          const SizedBox(height: 16),
          Text(l10n.settingsStatus, style: DialogStyles.labelStyle),
          const SizedBox(height: 4),
          ValueListenableBuilder<SttModelStatus>(
            valueListenable: SherpaModelManager.statusOf(model.id),
            builder: (context, status, _) =>
                _buildSttModelStatus(model, status),
          ),
        ],
      ),
    );
  }

  /// Status line + actions for the selected recognition [model].
  Widget _buildSttModelStatus(SttModel model, SttModelStatus status) {
    final l10n = AppLocalizations.of(context);
    final busy =
        status.state == SttModelState.downloading ||
        status.state == SttModelState.installing;

    Widget statusLine;
    switch (status.state) {
      case SttModelState.ready:
        statusLine = Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 18),
            const SizedBox(width: 6),
            Expanded(
              child: FutureBuilder<int>(
                future: SherpaModelManager.installedSizeBytes(model.id),
                builder: (context, snap) {
                  final size = snap.data ?? 0;
                  final suffix = size > 0 ? ' (${_formatBytes(size)})' : '';
                  return Text(
                    l10n.settingsModelInstalled(suffix),
                    style: DialogStyles.bodyStyle,
                  );
                },
              ),
            ),
          ],
        );
        break;
      case SttModelState.downloading:
        final pct = status.progress;
        final detail = status.totalBytes > 0
            ? l10n.settingsBytesOf(
                _formatBytes(status.receivedBytes),
                _formatBytes(status.totalBytes),
              )
            : _formatBytes(status.receivedBytes);
        statusLine = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              pct != null
                  ? l10n.settingsDownloadingModelPct(
                      (pct * 100).toStringAsFixed(0),
                    )
                  : l10n.settingsDownloadingModel,
              style: DialogStyles.bodyStyle,
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(value: pct),
            const SizedBox(height: 4),
            Text(detail, style: _secondaryStyle()),
          ],
        );
        break;
      case SttModelState.installing:
        final pct = status.progress;
        statusLine = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              pct != null
                  ? l10n.settingsInstallingModelPct(
                      (pct * 100).toStringAsFixed(0),
                    )
                  : l10n.settingsInstallingModel,
              style: DialogStyles.bodyStyle,
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(value: pct),
          ],
        );
        break;
      case SttModelState.error:
        statusLine = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 18),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                status.message ?? l10n.settingsModelInstallError,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
        break;
      case SttModelState.notInstalled:
        statusLine = Text(
          l10n.settingsModelNotDownloaded(model.downloadLabel),
          style: DialogStyles.bodyStyle,
        );
        break;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        statusLine,
        const SizedBox(height: 8),
        Row(
          children: [
            ElevatedButton.icon(
              onPressed: busy || status.state == SttModelState.ready
                  ? null
                  : () => SherpaModelManager.ensureModel(model.id),
              icon: const Icon(Icons.download, size: 18),
              label: Text(
                status.state == SttModelState.error
                    ? l10n.settingsRetry
                    : l10n.settingsDownload,
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: busy || status.state != SttModelState.ready
                  ? null
                  : () => _confirmRemoveSttModel(model),
              icon: const Icon(Icons.delete_outline, size: 18),
              label: Text(l10n.settingsRemove),
            ),
          ],
        ),
      ],
    );
  }

  void _showAdvancedSpeechSettings() {
    showDialog<void>(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(l10n.settingsSpeechToText),
            scrollable: true,
            content: SizedBox(
              width: 440,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: _speechCorrectionFields(setDialogState),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  setDialogState(_validateSpeechSettings);
                  if (!_speechReplacementsInvalid && !_speechAlertTermsInvalid) {
                    Navigator.of(context).pop();
                  }
                },
                child: Text(l10n.commonClose),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _speechCorrectionFields(StateSetter setDialogState) {
    final l10n = AppLocalizations.of(context);
    return [
      Material(
        type: MaterialType.transparency,
        child: SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.settingsSpeechFuzzyCallsigns),
          subtitle: Text(l10n.settingsSpeechFuzzyCallsignsHelp),
          value: _settings.speechFuzzyCallsigns,
          onChanged: (value) =>
              setDialogState(() => _settings.speechFuzzyCallsigns = value),
        ),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _speechReplacementsController,
        minLines: 2,
        maxLines: 5,
        decoration: _inputDecoration(labelText: l10n.settingsSpeechReplacements)
            .copyWith(
              errorText: _speechReplacementsInvalid
                  ? l10n.settingsSpeechReplacementsInvalid
                  : null,
              errorMaxLines: 3,
            ),
        onChanged: (_) {
          if (_speechReplacementsInvalid) {
            setDialogState(() => _speechReplacementsInvalid = false);
          }
        },
      ),
      const SizedBox(height: 6),
      Text(l10n.settingsSpeechReplacementsHelp, style: _secondaryStyle()),
      const SizedBox(height: 8),
      Material(
        type: MaterialType.transparency,
        child: SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.settingsSpeechAlerts),
          subtitle: Text(l10n.settingsSpeechAlertsHelp),
          value: _settings.speechAlertsEnabled,
          onChanged: (value) =>
              setDialogState(() => _settings.speechAlertsEnabled = value),
        ),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _speechAlertTermsController,
        minLines: 2,
        maxLines: 5,
        decoration: _inputDecoration(labelText: l10n.settingsSpeechAlertTerms)
            .copyWith(
              errorText: _speechAlertTermsInvalid
                  ? l10n.settingsSpeechAlertTermsInvalid
                  : null,
              errorMaxLines: 2,
            ),
        onChanged: (_) {
          if (_speechAlertTermsInvalid) {
            setDialogState(() => _speechAlertTermsInvalid = false);
          }
        },
      ),
      const SizedBox(height: 6),
      Text(l10n.settingsSpeechAlertTermsHelp, style: _secondaryStyle()),
    ];
  }

  /// Confirms then deletes the cached files for [model] from disk.
  Future<void> _confirmRemoveSttModel(SttModel model) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.settingsRemoveSttModelTitle),
        content: Text(l10n.settingsRemoveSttModelBody(model.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.settingsRemove),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await SherpaModelManager.deleteModel(model.id);
    }
  }

  Widget _buildCommsTab() {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.settingsCommsIntro, style: DialogStyles.bodyStyle),
          const SizedBox(height: 16),
          // Speech Recognition. Desktop uses sherpa-onnx (model download);
          // Android uses the OS on-device recognizer (no model). The section
          // renders a platform-appropriate body for each.
          _buildSpeechRecognitionSection(),
          const SizedBox(height: 16),
          // Text-to-Speech
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _sectionDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.settingsTextToSpeech, style: _sectionTitleStyle()),
                const SizedBox(height: 8),
                Text(
                  l10n.settingsTextToSpeechInfo,
                  style: DialogStyles.bodyStyle,
                ),
                const SizedBox(height: 16),
                if (_voicesLoaded && !_ttsAvailable) ...[
                  _buildTtsUnavailableNotice(),
                  const SizedBox(height: 16),
                ],
                Text(l10n.settingsVoice, style: DialogStyles.labelStyle),
                const SizedBox(height: 4),
                _buildVoiceDropdown(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      l10n.settingsSpeechRate,
                      style: DialogStyles.labelStyle,
                    ),
                    const Spacer(),
                    Text(
                      _settings.voiceSpeechRate.toStringAsFixed(2),
                      style: DialogStyles.bodyStyle,
                    ),
                  ],
                ),
                Slider(
                  value: _settings.voiceSpeechRate.clamp(0.0, 1.0),
                  min: 0.0,
                  max: 1.0,
                  divisions: 20,
                  label: _settings.voiceSpeechRate.toStringAsFixed(2),
                  onChanged: (value) {
                    setState(() => _settings.voiceSpeechRate = value);
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(l10n.settingsPitch, style: DialogStyles.labelStyle),
                    const Spacer(),
                    Text(
                      _settings.voicePitch.toStringAsFixed(2),
                      style: DialogStyles.bodyStyle,
                    ),
                  ],
                ),
                Slider(
                  value: _settings.voicePitch.clamp(0.5, 2.0),
                  min: 0.5,
                  max: 2.0,
                  divisions: 30,
                  label: _settings.voicePitch.toStringAsFixed(2),
                  onChanged: (value) {
                    setState(() => _settings.voicePitch = value);
                  },
                ),
                if (TtsService.instance.isPreviewSupported) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ElevatedButton.icon(
                      onPressed: _previewVoice,
                      icon: const Icon(Icons.volume_up, size: 18),
                      label: Text(l10n.settingsPreview),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildRepeaterBookSection(),
        ],
      ),
    );
  }

  /// RepeaterBook API token entry (Comms tab). RepeaterBook is a distributed
  /// app: each user generates their own per-user token for the approved
  /// HTCommander app and pastes it here. Stored blanked, like a password.
  Widget _buildRepeaterBookSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _sectionDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('RepeaterBook', style: _sectionTitleStyle()),
          const SizedBox(height: 8),
          const Text(
            'Search the RepeaterBook directory for nearby repeaters and add '
            'them to your radio. RepeaterBook requires each user to use their '
            'own API token.',
            style: DialogStyles.bodyStyle,
          ),
          const SizedBox(height: 8),
          const Text(
            'To get a token: sign in to your free RepeaterBook account, open '
            'the API Apps page, generate a token for HTCommander, then paste it '
            'below. The token is shown only once.',
            style: DialogStyles.bodyStyle,
          ),
          const SizedBox(height: 4),
          InkWell(
            onTap: () =>
                _launchUrl('https://www.repeaterbook.com/user/api_apps.php'),
            child: const Text(
              'repeaterbook.com/user/api_apps.php',
              style: DialogStyles.linkStyle,
            ),
          ),
          const SizedBox(height: 16),
          const Text('RepeaterBook API token', style: DialogStyles.labelStyle),
          const SizedBox(height: 4),
          TextField(
            controller: _repeaterBookTokenController,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            decoration: _inputDecoration(
              hintText: 'Paste your RepeaterBook API token',
            ),
            onChanged: (_) {
              // Rebuild so the Test button's enabled state tracks the field and
              // any prior result is cleared.
              setState(() => _repeaterBookTestResult = '');
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ElevatedButton(
                onPressed:
                    (_repeaterBookTokenController.text.trim().isNotEmpty &&
                        !_repeaterBookTesting)
                    ? _testRepeaterBookToken
                    : null,
                child: const Text('Test'),
              ),
              if (_repeaterBookTestResult.isNotEmpty) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _repeaterBookTestResult,
                    style: TextStyle(
                      color: _repeaterBookTesting
                          ? Theme.of(context).colorScheme.onSurfaceVariant
                          : (_repeaterBookTestOk
                                ? Colors.green.shade700
                                : Colors.red.shade700),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text('Data courtesy of RepeaterBook.com', style: _secondaryStyle()),
        ],
      ),
    );
  }

  /// A highlighted notice shown in the Text-to-Speech section when synthesis is
  /// unavailable on this machine, including platform-specific setup steps.
  Widget _buildTtsUnavailableNotice() {
    final l10n = AppLocalizations.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        border: Border.all(color: Colors.amber.shade300),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.amber.shade800),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.settingsTtsUnavailableTitle,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.amber.shade900,
                  ),
                ),
                const SizedBox(height: 6),
                SelectableText(
                  _ttsInstructions,
                  style: DialogStyles.bodyStyle.copyWith(color: Colors.black),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Speaks a short sample using the currently selected voice, rate and pitch
  /// so the user can audition the Text-to-Speech settings before saving.
  void _previewVoice() {
    TtsService.instance.preview(
      'This is a Handi-Talky Commander voice preview.',
      voiceJson: _settings.voice.isEmpty ? null : _settings.voice,
      rate: _settings.voiceSpeechRate,
      pitch: _settings.voicePitch,
    );
  }

  /// Builds the voice selection dropdown for the Text-to-Speech section,
  /// populated from the platform's available voices.
  Widget _buildVoiceDropdown() {
    final l10n = AppLocalizations.of(context);
    if (!_voicesLoaded) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Text(l10n.settingsLoadingVoices, style: DialogStyles.bodyStyle),
          ],
        ),
      );
    }

    final items = <DropdownMenuItem<String>>[
      DropdownMenuItem(value: '', child: Text(l10n.settingsSystemDefault)),
      for (final voice in _voices)
        DropdownMenuItem(
          value: TtsService.encodeVoice(voice),
          child: Text(TtsService.voiceLabel(voice)),
        ),
    ];

    // Ensure the persisted value is selectable even if the voice list changed.
    final values = items.map((i) => i.value).toSet();
    final current = values.contains(_settings.voice) ? _settings.voice : '';

    return DropdownButtonFormField<String>(
      initialValue: current,
      isExpanded: true,
      decoration: _inputDecoration(),
      items: items,
      onChanged: (value) {
        setState(() => _settings.voice = value ?? '');
      },
    );
  }

  Future<void> _downloadWinlinkGatewayDb() async {
    final l10n = AppLocalizations.of(context);
    final service = WinlinkGatewayService.instance;
    setState(() {
      _winlinkDbBusy = true;
      _winlinkDbProgress = 0;
      _winlinkDbStatusMessage = null;
      _winlinkDbStatusIsError = false;
    });
    try {
      final result = await service.checkForUpdate(
        progress: (received, total) {
          if (!mounted) return;
          setState(
            () => _winlinkDbProgress = total > 0 ? received / total : null,
          );
        },
      );
      if (!mounted) return;
      setState(() {
        _winlinkDbBusy = false;
        _winlinkDbProgress = null;
        _winlinkDbStatusMessage = result == WinlinkUpdateResult.updated
            ? l10n.settingsWinlinkGatewayDbUpdated
            : l10n.settingsWinlinkGatewayDbUpToDate;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _winlinkDbBusy = false;
        _winlinkDbProgress = null;
        _winlinkDbStatusMessage = l10n.settingsWinlinkGatewayDbFailed(
          e.toString(),
        );
        _winlinkDbStatusIsError = true;
      });
    }
  }

  Widget _buildWinlinkTab() {
    final l10n = AppLocalizations.of(context);
    final winlinkLogin =
        _settings.winlinkUseStationId && _settings.stationId > 0
        ? '${_settings.callSign}-${_settings.stationId}'
        : _settings.callSign;
    final winlinkAccount = _settings.callSign.isNotEmpty
        ? '$winlinkLogin@winlink.org'
        : l10n.settingsNone;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.settingsWinlinkIntro, style: DialogStyles.bodyStyle),
          const SizedBox(height: 8),
          InkWell(
            onTap: () => _launchUrl('https://www.winlink.org'),
            child: const Text('www.winlink.org', style: DialogStyles.linkStyle),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _sectionDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.settingsWinlinkAccount, style: _sectionTitleStyle()),
                const SizedBox(height: 16),
                Text(
                  l10n.settingsPasswordFor(winlinkAccount),
                  style: DialogStyles.labelStyle,
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: _winlinkPasswordController,
                  enabled: _settings.callSign.isNotEmpty,
                  obscureText: true,
                  decoration: _inputDecoration(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Checkbox(
                      value: _settings.winlinkUseStationId,
                      onChanged: (value) {
                        setState(
                          () => _settings.winlinkUseStationId = value ?? false,
                        );
                      },
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(
                          () => _settings.winlinkUseStationId =
                              !_settings.winlinkUseStationId,
                        ),
                        child: Text(l10n.settingsUseStationIdWinlink),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Checkbox(
                      value: _settings.winlinkGzipCompression,
                      onChanged: (value) {
                        setState(
                          () =>
                              _settings.winlinkGzipCompression = value ?? true,
                        );
                      },
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(
                          () => _settings.winlinkGzipCompression =
                              !_settings.winlinkGzipCompression,
                        ),
                        child: Text(l10n.settingsWinlinkGzipCompression),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 48),
                  child: Text(
                    l10n.settingsWinlinkGzipCompressionHelp,
                    style: _secondaryStyle(),
                  ),
                ),
              ],
            ),
          ),
          if (WinlinkGatewayService.instance.isSupported) ...[
            const SizedBox(height: 16),
            _buildWinlinkGatewayDbSection(l10n),
          ],
        ],
      ),
    );
  }

  Widget _buildWinlinkGatewayDbSection(AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    final service = WinlinkGatewayService.instance;
    final installed = service.isAvailable;
    final statusText = installed
        ? l10n.settingsWinlinkGatewayDbInstalled(
            service.installedVersion,
            service.gatewayCount,
          )
        : l10n.settingsWinlinkGatewayDbNotInstalled;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _sectionDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.settingsWinlinkGatewayDbTitle, style: _sectionTitleStyle()),
          const SizedBox(height: 8),
          Text(
            l10n.settingsWinlinkGatewayDbInfo,
            style: DialogStyles.bodyStyle,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text(statusText, style: _secondaryStyle())),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: _winlinkDbBusy ? null : _downloadWinlinkGatewayDb,
                icon: const Icon(Icons.download, size: 18),
                label: Text(l10n.settingsWinlinkGatewayDbDownload),
              ),
            ],
          ),
          if (_winlinkDbBusy) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(value: _winlinkDbProgress),
          ] else if (_winlinkDbStatusMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _winlinkDbStatusMessage!,
              style: TextStyle(
                fontSize: 12,
                color: _winlinkDbStatusIsError
                    ? scheme.error
                    : scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: service.autoDownload,
              onChanged: (value) =>
                  setState(() => service.autoDownload = value),
              title: Text(
                l10n.settingsWinlinkGatewayDbAuto,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              subtitle: Text(
                l10n.settingsWinlinkGatewayDbAutoSubtitle,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEchoLinkTab() {
    final l10n = AppLocalizations.of(context);
    final hasCallSign = _settings.callSign.isNotEmpty;
    final echoLinkAccount = hasCallSign
        ? _settings.callSign
        : l10n.settingsNone;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.settingsEchoLinkIntro, style: DialogStyles.bodyStyle),
          const SizedBox(height: 8),
          InkWell(
            onTap: () => _launchUrl('https://www.echolink.org'),
            child: const Text(
              'www.echolink.org',
              style: DialogStyles.linkStyle,
            ),
          ),
          const SizedBox(height: 16),
          if (!hasCallSign) ...[
            Text(l10n.settingsEchoLinkNoCallSign, style: _secondaryStyle()),
            const SizedBox(height: 16),
          ],
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _sectionDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.settingsEchoLinkAccount, style: _sectionTitleStyle()),
                const SizedBox(height: 16),
                Text(
                  l10n.settingsPasswordFor(echoLinkAccount),
                  style: DialogStyles.labelStyle,
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _echoLinkPasswordController,
                        enabled: hasCallSign,
                        obscureText: true,
                        decoration: _inputDecoration(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed:
                          (hasCallSign &&
                              _echoLinkPasswordController.text.isNotEmpty &&
                              !_echoLinkTesting)
                          ? _testEchoLinkConnection
                          : null,
                      child: Text(l10n.settingsTest),
                    ),
                  ],
                ),
                if (_echoLinkTestResult.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    _echoLinkTestResult,
                    style: TextStyle(
                      color: _echoLinkTesting
                          ? Theme.of(context).colorScheme.onSurfaceVariant
                          : (_echoLinkTestOk
                                ? Colors.green.shade700
                                : Colors.red.shade700),
                    ),
                  ),
                ],
                if (hasCallSign && _settings.echoLinkPassword.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    l10n.settingsEchoLinkPasswordKeepBlank,
                    style: _secondaryStyle(),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  l10n.settingsEchoLinkLocation,
                  style: DialogStyles.labelStyle,
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: _echoLinkLocationController,
                  enabled: hasCallSign,
                  decoration: _inputDecoration(),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.settingsEchoLinkLocationHelp,
                  style: _secondaryStyle(),
                ),
              ],
            ),
          ),
          if (hasCallSign) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _sectionDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.settingsEchoLinkProxyTitle,
                    style: _sectionTitleStyle(),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.settingsEchoLinkProxyHelp,
                    style: _secondaryStyle(),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Checkbox(
                        value: _settings.echoLinkProxyEnabled,
                        onChanged: (value) {
                          setState(
                            () =>
                                _settings.echoLinkProxyEnabled = value ?? false,
                          );
                        },
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(
                            () => _settings.echoLinkProxyEnabled =
                                !_settings.echoLinkProxyEnabled,
                          ),
                          child: Text(l10n.settingsEchoLinkProxyEnable),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Checkbox(
                        value: _settings.echoLinkProxyAuto,
                        onChanged: _settings.echoLinkProxyEnabled
                            ? (value) {
                                setState(
                                  () => _settings.echoLinkProxyAuto =
                                      value ?? true,
                                );
                              }
                            : null,
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: _settings.echoLinkProxyEnabled
                              ? () => setState(
                                  () => _settings.echoLinkProxyAuto =
                                      !_settings.echoLinkProxyAuto,
                                )
                              : null,
                          child: Text(l10n.settingsEchoLinkProxyAuto),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 48, bottom: 8),
                    child: Text(
                      l10n.settingsEchoLinkProxyAutoHelp,
                      style: _secondaryStyle(),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.settingsEchoLinkProxyHost,
                              style: DialogStyles.labelStyle,
                            ),
                            const SizedBox(height: 4),
                            TextField(
                              controller: _echoLinkProxyHostController,
                              enabled:
                                  _settings.echoLinkProxyEnabled &&
                                  !_settings.echoLinkProxyAuto,
                              decoration: _inputDecoration(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 1,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.settingsEchoLinkProxyPort,
                              style: DialogStyles.labelStyle,
                            ),
                            const SizedBox(height: 4),
                            TextField(
                              controller: _echoLinkProxyPortController,
                              enabled:
                                  _settings.echoLinkProxyEnabled &&
                                  !_settings.echoLinkProxyAuto,
                              keyboardType: TextInputType.number,
                              decoration: _inputDecoration(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.settingsEchoLinkProxyPassword,
                    style: DialogStyles.labelStyle,
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    controller: _echoLinkProxyPasswordController,
                    enabled:
                        _settings.echoLinkProxyEnabled &&
                        !_settings.echoLinkProxyAuto,
                    decoration: _inputDecoration(),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.settingsEchoLinkProxyPasswordHelp,
                    style: _secondaryStyle(),
                  ),
                ],
              ),
            ),
          ],
          if (hasCallSign) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _sectionDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.settingsEchoLinkCreateAccount,
                    style: _sectionTitleStyle(),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.settingsEchoLinkCreateAccountHelp,
                    style: _secondaryStyle(),
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ElevatedButton(
                      onPressed: _createEchoLinkAccount,
                      child: Text(l10n.settingsEchoLinkCreateAccountButton),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAllStarTab() {
    final l10n = AppLocalizations.of(context);
    final hasCallSign = _settings.callSign.isNotEmpty;
    final allStarAccount = hasCallSign ? _settings.callSign : l10n.settingsNone;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.settingsAllStarIntro, style: DialogStyles.bodyStyle),
          const SizedBox(height: 8),
          InkWell(
            onTap: () => _launchUrl('https://www.allstarlink.org'),
            child: const Text(
              'www.allstarlink.org',
              style: DialogStyles.linkStyle,
            ),
          ),
          const SizedBox(height: 16),
          if (!hasCallSign) ...[
            Text(l10n.settingsAllStarNoCallsign, style: _secondaryStyle()),
            const SizedBox(height: 16),
          ],
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _sectionDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.settingsAllStarAccount, style: _sectionTitleStyle()),
                const SizedBox(height: 16),
                Text(
                  l10n.settingsPasswordFor(allStarAccount),
                  style: DialogStyles.labelStyle,
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _allStarPasswordController,
                        enabled: hasCallSign,
                        obscureText: true,
                        decoration: _inputDecoration(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed:
                          (hasCallSign &&
                              _allStarPasswordController.text.isNotEmpty &&
                              !_allStarTesting)
                          ? _testAllStarConnection
                          : null,
                      child: Text(l10n.settingsTest),
                    ),
                  ],
                ),
                if (_allStarTestResult.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    _allStarTestResult,
                    style: TextStyle(
                      color: _allStarTesting
                          ? Theme.of(context).colorScheme.onSurfaceVariant
                          : (_allStarTestOk
                                ? Colors.green.shade700
                                : Colors.red.shade700),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildAllStarHostCard(l10n),
        ],
      ),
    );
  }

  Widget _buildAllStarHostCard(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _sectionDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.settingsAllStarHostTitle, style: _sectionTitleStyle()),
          const SizedBox(height: 8),
          Text(l10n.settingsAllStarHostIntro, style: _secondaryStyle()),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.settingsAllStarNodeNumber,
                      style: DialogStyles.labelStyle,
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _allStarNodeNumberController,
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 96,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.settingsAllStarHostPort,
                      style: DialogStyles.labelStyle,
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _allStarBindPortController,
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l10n.settingsAllStarHostPassword,
            style: DialogStyles.labelStyle,
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _allStarNodePasswordController,
            obscureText: true,
            decoration: _inputDecoration(),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.settingsAllStarHostRegistration,
            style: DialogStyles.labelStyle,
          ),
          const SizedBox(height: 4),
          DropdownButtonFormField<AllStarRegMethod>(
            initialValue: _allStarRegMethod,
            decoration: _inputDecoration(),
            items: [
              DropdownMenuItem(
                value: AllStarRegMethod.iax,
                child: Text(l10n.settingsAllStarHostRegIax),
              ),
              DropdownMenuItem(
                value: AllStarRegMethod.http,
                child: Text(l10n.settingsAllStarHostRegHttp),
              ),
              DropdownMenuItem(
                value: AllStarRegMethod.none,
                child: Text(l10n.settingsAllStarHostRegNone),
              ),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _allStarRegMethod = v);
            },
          ),
          const SizedBox(height: 4),
          // Transparent Material so the SwitchListTile can paint its ink
          // splashes without being hidden by the card's decorated background.
          Material(
            color: Colors.transparent,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                l10n.settingsAllStarHostAllowWt,
                style: DialogStyles.labelStyle,
              ),
              subtitle: Text(
                l10n.settingsAllStarHostAllowWtHint,
                style: _secondaryStyle(),
              ),
              value: _allStarAllowWt,
              onChanged: (v) => setState(() => _allStarAllowWt = v),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.settingsAllStarHostNote(
              int.tryParse(_allStarBindPortController.text) ?? iax2DefaultPort,
            ),
            style: _secondaryStyle(),
          ),
        ],
      ),
    );
  }

  /// Agent API (automation) controls, shown under the web server: an enable
  /// checkbox, the access token with copy / regenerate, and a warning.
  Widget _buildAgentApiSettings(AppLocalizations l10n) {
    final bool webOn = _settings.webServerEnabled;
    void setEnabled(bool on) => setState(() {
      _settings.agentApiEnabled = on;
      if (on && _settings.agentApiToken.isEmpty) {
        _settings.agentApiToken = AgentApi.generateToken();
      }
    });
    return Padding(
      padding: const EdgeInsets.only(left: 36, top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Checkbox(
                value: _settings.agentApiEnabled,
                onChanged: webOn ? (v) => setEnabled(v ?? false) : null,
              ),
              Expanded(
                child: GestureDetector(
                  onTap: webOn
                      ? () => setEnabled(!_settings.agentApiEnabled)
                      : null,
                  child: Text(l10n.settingsEnableAgentApi),
                ),
              ),
            ],
          ),
          if (_settings.agentApiEnabled) ...[
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Row(
                children: [
                  Text(
                    l10n.settingsAgentApiToken,
                    style: DialogStyles.labelStyle,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SelectableText(
                      _settings.agentApiToken,
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.settingsAgentApiCopyToken,
                    icon: const Icon(Icons.copy, size: 18),
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(text: _settings.agentApiToken),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(l10n.settingsAgentApiTokenCopied),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    tooltip: l10n.settingsAgentApiNewToken,
                    icon: const Icon(Icons.refresh, size: 18),
                    onPressed: () => setState(
                      () => _settings.agentApiToken = AgentApi.generateToken(),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 12, top: 4),
              child: Text(
                l10n.settingsAgentApiWarning,
                style: DialogStyles.bodyStyle.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _generateMailServerPassword() {
    final random = Random.secure();
    _mailServerPasswordController.text = base64Url.encode(
      List<int>.generate(24, (_) => random.nextInt(256)),
    );
  }

  Widget _buildMailServerSettings(AppLocalizations l10n) {
    void toggle(bool smtp, bool value) {
      setState(() {
        if (value && _mailServerPasswordController.text.isEmpty) {
          _generateMailServerPassword();
        }
        if (smtp) {
          _settings.smtpServerEnabled = value;
        } else {
          _settings.pop3ServerEnabled = value;
        }
        _mailServerSettingsInvalid = false;
      });
    }

    Widget control(
      String title,
      bool enabled,
      TextEditingController controller,
      bool smtp,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Checkbox(
              value: enabled,
              onChanged: (value) => toggle(smtp, value ?? false),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => toggle(smtp, !enabled),
                child: Text(title),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 48),
          child: Row(
            children: [
              Text(l10n.settingsPort, style: DialogStyles.labelStyle),
              const SizedBox(width: 8),
              SizedBox(
                width: 100,
                child: TextField(
                  controller: controller,
                  enabled: enabled,
                  keyboardType: TextInputType.number,
                  decoration: _inputDecoration(),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    var account = _settings.callSign;
    if (_settings.winlinkUseStationId && _settings.stationId > 0) {
      account += '-${_settings.stationId}';
    }
    final enabled = _settings.smtpServerEnabled || _settings.pop3ServerEnabled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        control(
          l10n.settingsEnableSmtpServer,
          _settings.smtpServerEnabled,
          _smtpPortController,
          true,
        ),
        control(
          l10n.settingsEnablePop3Server,
          _settings.pop3ServerEnabled,
          _pop3PortController,
          false,
        ),
        Padding(
          padding: const EdgeInsets.only(left: 48, top: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _mailServerPasswordController,
                enabled: enabled,
                obscureText: true,
                decoration:
                    _inputDecoration(
                      labelText: l10n.settingsMailServerPassword,
                    ).copyWith(
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: l10n.settingsMailServerCopyPassword,
                            icon: const Icon(Icons.copy),
                            onPressed: enabled
                                ? () async {
                                    await Clipboard.setData(
                                      ClipboardData(
                                        text:
                                            _mailServerPasswordController.text,
                                      ),
                                    );
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          l10n.settingsMailServerPasswordCopied,
                                        ),
                                      ),
                                    );
                                  }
                                : null,
                          ),
                          IconButton(
                            tooltip: l10n.settingsMailServerNewPassword,
                            icon: const Icon(Icons.refresh),
                            onPressed: enabled
                                ? () => setState(_generateMailServerPassword)
                                : null,
                          ),
                        ],
                      ),
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.settingsMailServerNote(
                  account.isEmpty ? 'CALLSIGN' : account,
                ),
                style: _secondaryStyle(),
              ),
              if (_mailServerSettingsInvalid)
                Text(
                  l10n.settingsMailServerInvalidSettings,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildServersTab() {
    final l10n = AppLocalizations.of(context);
    final webOn = _settings.webServerEnabled;
    final webAuthOn = _settings.webServerAuthEnabled;

    void setWebAuthentication(bool enabled) {
      setState(() {
        _settings.webServerAuthEnabled = enabled;
        _webServerPasswordInvalid = false;
      });
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.settingsServersIntro, style: DialogStyles.bodyStyle),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _sectionDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.settingsLocalServers, style: _sectionTitleStyle()),
                const SizedBox(height: 16),
                // Web Server
                Row(
                  children: [
                    Checkbox(
                      value: _settings.webServerEnabled,
                      onChanged: (value) {
                        setState(
                          () => _settings.webServerEnabled = value ?? false,
                        );
                      },
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(
                          () => _settings.webServerEnabled =
                              !_settings.webServerEnabled,
                        ),
                        child: Text(l10n.settingsEnableWebServer),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 48),
                  child: Row(
                    children: [
                      Text(l10n.settingsPort, style: DialogStyles.labelStyle),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 100,
                        child: TextField(
                          controller: _webPortController,
                          enabled: _settings.webServerEnabled,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration(),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 48, top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            value: _settings.webServerLocalOnly,
                            onChanged: _settings.webServerEnabled
                                ? (value) => setState(
                                    () => _settings.webServerLocalOnly =
                                        value ?? false,
                                  )
                                : null,
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: _settings.webServerEnabled
                                  ? () => setState(
                                      () => _settings.webServerLocalOnly =
                                          !_settings.webServerLocalOnly,
                                    )
                                  : null,
                              child: Text(l10n.settingsWebServerLocalOnly),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        l10n.settingsWebServerLocalOnlyHelp,
                        style: DialogStyles.bodyStyle,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 48, top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            value: webAuthOn,
                            onChanged: webOn
                                ? (value) =>
                                      setWebAuthentication(value ?? false)
                                : null,
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: webOn
                                  ? () => setWebAuthentication(!webAuthOn)
                                  : null,
                              child: Text(l10n.settingsWebServerRequireAuth),
                            ),
                          ),
                        ],
                      ),
                      if (webOn && webAuthOn) ...[
                        TextField(
                          controller: _webServerPasswordController,
                          obscureText: true,
                          autofillHints: const [AutofillHints.newPassword],
                          decoration:
                              _inputDecoration(
                                labelText: l10n.settingsWebServerPassword,
                                hintText: _settings.webServerPassword.isNotEmpty
                                    ? l10n.settingsWebServerPasswordHint
                                    : null,
                              ).copyWith(
                                errorText: _webServerPasswordInvalid
                                    ? l10n.settingsWebServerPasswordRequired
                                    : null,
                              ),
                          onChanged: (_) => setState(() {
                            _webServerPasswordInvalid = false;
                          }),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.settingsWebServerPasswordHelp,
                          style: DialogStyles.bodyStyle,
                        ),
                      ] else if (webOn)
                        Text(
                          l10n.settingsWebServerNoAuthWarning,
                          style: DialogStyles.bodyStyle,
                        ),
                    ],
                  ),
                ),
                _buildAgentApiSettings(l10n),
                const SizedBox(height: 16),
                const Divider(),
                _buildMailServerSettings(l10n),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),
                // AGWPE Server
                Row(
                  children: [
                    Checkbox(
                      value: _settings.agwpeServerEnabled,
                      onChanged: (value) {
                        setState(
                          () => _settings.agwpeServerEnabled = value ?? false,
                        );
                      },
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(
                          () => _settings.agwpeServerEnabled =
                              !_settings.agwpeServerEnabled,
                        ),
                        child: Text(l10n.settingsEnableAgwpeServer),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 48),
                  child: Row(
                    children: [
                      Text(l10n.settingsPort, style: DialogStyles.labelStyle),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 100,
                        child: TextField(
                          controller: _agwpePortController,
                          enabled: _settings.agwpeServerEnabled,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),
                // HTTP BBS Server
                Row(
                  children: [
                    Checkbox(
                      value: _settings.bbsWebServerEnabled,
                      onChanged: (value) {
                        setState(
                          () => _settings.bbsWebServerEnabled = value ?? false,
                        );
                      },
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(
                          () => _settings.bbsWebServerEnabled =
                              !_settings.bbsWebServerEnabled,
                        ),
                        child: Text(l10n.settingsEnableBbsWebServer),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 48),
                  child: Row(
                    children: [
                      Text(l10n.settingsPort, style: DialogStyles.labelStyle),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 100,
                        child: TextField(
                          controller: _bbsWebPortController,
                          enabled: _settings.bbsWebServerEnabled,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration(),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 48, top: 8),
                  child: Text(
                    l10n.settingsBbsWebServerNote,
                    style: _secondaryStyle(),
                  ),
                ),
                const SizedBox(height: 8),
                // BBS file uploads (radio YAPP and the HTTP BBS)
                Row(
                  children: [
                    Checkbox(
                      value: _settings.bbsFileUploadsEnabled,
                      onChanged: (value) {
                        setState(
                          () =>
                              _settings.bbsFileUploadsEnabled = value ?? false,
                        );
                      },
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(
                          () => _settings.bbsFileUploadsEnabled =
                              !_settings.bbsFileUploadsEnabled,
                        ),
                        child: Text(l10n.bbsFilesAllowUploads),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _sectionDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.settingsHomeAssistant, style: _sectionTitleStyle()),
                const SizedBox(height: 8),
                Text(
                  l10n.settingsHomeAssistantDescription,
                  style: DialogStyles.bodyStyle,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Checkbox(
                      value: _settings.homeAssistantEnabled,
                      onChanged: (value) {
                        setState(
                          () => _settings.homeAssistantEnabled = value ?? false,
                        );
                      },
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(
                          () => _settings.homeAssistantEnabled =
                              !_settings.homeAssistantEnabled,
                        ),
                        child: Text(l10n.settingsEnableHomeAssistant),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.settingsHomeAssistantMqttUrl,
                  style: DialogStyles.labelStyle,
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: _homeAssistantUrlController,
                  decoration: _inputDecoration().copyWith(
                    hintText: 'mqtt://homeassistant.local:1883',
                  ),
                  onChanged: (_) {
                    setState(() => _homeAssistantTestResult = '');
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.settingsHomeAssistantUsername,
                            style: DialogStyles.labelStyle,
                          ),
                          const SizedBox(height: 4),
                          TextField(
                            controller: _homeAssistantUsernameController,
                            decoration: _inputDecoration(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.settingsHomeAssistantPassword,
                            style: DialogStyles.labelStyle,
                          ),
                          const SizedBox(height: 4),
                          TextField(
                            controller: _homeAssistantPasswordController,
                            obscureText: true,
                            decoration: _inputDecoration(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _homeAssistantOption(
                  value: _settings.homeAssistantPublishPackets,
                  label: l10n.settingsHomeAssistantPublishPackets,
                  onChanged: (value) =>
                      _settings.homeAssistantPublishPackets = value,
                ),
                _homeAssistantOption(
                  value: _settings.homeAssistantPublishTrackers,
                  label: l10n.settingsHomeAssistantPublishTrackers,
                  onChanged: (value) =>
                      _settings.homeAssistantPublishTrackers = value,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    ElevatedButton(
                      onPressed:
                          (_homeAssistantUrlController.text.trim().isNotEmpty &&
                              !_homeAssistantTesting)
                          ? _testHomeAssistantConnection
                          : null,
                      child: Text(l10n.settingsTest),
                    ),
                    if (_homeAssistantTestResult.isNotEmpty) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _homeAssistantTestResult,
                          style: TextStyle(
                            color: _homeAssistantTesting
                                ? Theme.of(context).colorScheme.onSurfaceVariant
                                : (_homeAssistantTestOk
                                      ? Colors.green.shade700
                                      : Colors.red.shade700),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _homeAssistantOption({
    required bool value,
    required String label,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: [
        Checkbox(
          value: value,
          onChanged: (checked) {
            setState(() => onChanged(checked ?? false));
          },
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => onChanged(!value)),
            child: Text(label),
          ),
        ),
      ],
    );
  }

  /// Returns the serial ports available on the system, or an empty list on
  /// platforms that do not support serial access (web/mobile). Wrapped in a
  /// try/catch because port enumeration can throw on unsupported platforms.
  static List<String> _listSerialPorts() {
    if (!_serialGpsSupported) return const [];
    try {
      return SerialPort.availablePorts;
    } catch (_) {
      return const [];
    }
  }

  /// Builds the dropdown items for the GPS serial port: always "None" plus any
  /// available ports, and the currently-configured value even if it is no
  /// longer present (so the saved selection stays visible).
  List<DropdownMenuItem<String>> _gpsPortItems() {
    // Use a set: libserialport can enumerate the same port twice on Windows,
    // which would otherwise create duplicate dropdown items and trip
    // DropdownButton's "exactly one matching value" assertion.
    final values = <String>{'None', ..._availablePorts};
    if (_settings.gpsSerialPort.isNotEmpty) {
      values.add(_settings.gpsSerialPort);
    }
    return values
        .map(
          (p) => DropdownMenuItem(
            value: p,
            child: Text(p, overflow: TextOverflow.ellipsis),
          ),
        )
        .toList();
  }

  Widget _buildMapTab() {
    final l10n = AppLocalizations.of(context);
    final mapIntro = _serialGpsSupported
        ? l10n.settingsMapIntroGps
        : l10n.settingsMapIntroNoGps;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!kIsWeb) ...[
            Text(mapIntro, style: DialogStyles.bodyStyle),
            const SizedBox(height: 16),
            if (_serialGpsSupported) ...[
              // GPS Settings
              Container(
                padding: const EdgeInsets.all(16),
                decoration: _sectionDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.settingsGpsSerialPort,
                      style: _sectionTitleStyle(),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 13,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.settingsSerialPort,
                                style: DialogStyles.labelStyle,
                              ),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                initialValue: _settings.gpsSerialPort,
                                isExpanded: true,
                                decoration: _inputDecoration(),
                                items: _gpsPortItems(),
                                onChanged: (value) {
                                  setState(
                                    () => _settings.gpsSerialPort =
                                        value ?? 'None',
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 7,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.settingsBaudRate,
                                style: DialogStyles.labelStyle,
                              ),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<int>(
                                initialValue: _settings.gpsBaudRate,
                                decoration: _inputDecoration(),
                                items: _baudRates
                                    .map(
                                      (b) => DropdownMenuItem(
                                        value: b,
                                        child: Text(b.toString()),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  setState(
                                    () => _settings.gpsBaudRate = value ?? 4800,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: _settings.shareSerialGpsLocation,
                          onChanged: (value) {
                            setState(
                              () => _settings.shareSerialGpsLocation =
                                  value ?? false,
                            );
                          },
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(
                              () => _settings.shareSerialGpsLocation =
                                  !_settings.shareSerialGpsLocation,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 12),
                                Text(l10n.settingsShareGpsLocation),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.settingsShareGpsLocationHelp,
                                  style: _secondaryStyle(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ],
          if (!kIsWeb)
            // Airplane Tracking
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _sectionDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.settingsAirplaneTracking,
                    style: _sectionTitleStyle(),
                  ),
                  const SizedBox(height: 16),
                  Text(l10n.settingsServerUrl, style: DialogStyles.labelStyle),
                  const SizedBox(height: 4),
                  TextField(
                    controller: _airplaneUrlController,
                    onChanged: (_) {
                      // Clear the previous result when the URL changes, matching
                      // the C# dump1090urlTextBox_TextChanged behavior.
                      setState(() => _airplaneTestResult = '');
                    },
                    decoration: _inputDecoration(
                      hintText: 'http://localhost:8080/data/aircraft.json',
                    ),
                  ),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final narrow = constraints.maxWidth < 360;
                      return Row(
                        children: [
                          ElevatedButton(
                            onPressed:
                                (_airplaneUrlController.text
                                        .trim()
                                        .isNotEmpty &&
                                    !_airplaneTesting)
                                ? _testAirplaneConnection
                                : null,
                            child: Text(
                              narrow
                                  ? l10n.settingsTest
                                  : l10n.settingsTestConnection,
                            ),
                          ),
                          if (_airplaneTestResult.isNotEmpty) ...[
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _airplaneTestResult,
                                style: TextStyle(
                                  color: _airplaneTesting
                                      ? Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant
                                      : (_airplaneTestOk
                                            ? Colors.green.shade700
                                            : Colors.red.shade700),
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          if (!kIsWeb) const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _sectionDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Material(
                  color: Colors.transparent,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.settingsCustomMapEnabled),
                    value: _settings.customMapSourceEnabled,
                    onChanged: (value) => setState(() {
                      _settings.customMapSourceEnabled = value;
                      _customMapUrlInvalid = false;
                    }),
                  ),
                ),
                if (_settings.customMapSourceEnabled) ...[
                  const SizedBox(height: 8),
                  Text(
                    l10n.settingsCustomMapUrl,
                    style: DialogStyles.labelStyle,
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    key: const ValueKey('customMapUrl'),
                    controller: _customMapUrlController,
                    autocorrect: false,
                    enableSuggestions: false,
                    onChanged: (_) =>
                        setState(() => _customMapUrlInvalid = false),
                    decoration:
                        _inputDecoration(
                          hintText: 'https://example.com/{z}/{x}/{y}.png',
                        ).copyWith(
                          errorText: _customMapUrlInvalid
                              ? l10n.settingsCustomMapInvalid
                              : null,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.settingsCustomMapHelp, style: _secondaryStyle()),
                  const SizedBox(height: 16),
                  Text(
                    l10n.settingsCustomMapAttribution,
                    style: DialogStyles.labelStyle,
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    key: const ValueKey('customMapAttribution'),
                    controller: _customMapAttributionController,
                    decoration: _inputDecoration(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Builds a single limit slider row.
  Widget _buildLimitSlider({
    required String label,
    required int value,
    required ValueChanged<int> onChanged,
    int? currentCount,
    List<int> steps = const [0, 50, 100, 200, 500, 1000, 2000, 5000, 10000],
    String Function(int)? formatValue,
    String? currentUsage,
    String? deletionWarning,
  }) {
    final l10n = AppLocalizations.of(context);
    String limitLabel(int value) => value == 0
        ? l10n.settingsUnlimited
        : (formatValue?.call(value) ?? value.toString());
    final int idx = steps.indexOf(value);
    final int sliderIndex = idx >= 0 ? idx : 0;
    final usage = currentUsage ??
        (currentCount == null ? null : l10n.settingsLimitCurrent(currentCount));
    final warning = deletionWarning ??
        (currentCount != null && value > 0 && currentCount > value
            ? l10n.settingsLimitItemsDeleted(currentCount - value)
            : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(child: Text(label, style: DialogStyles.labelStyle)),
            const SizedBox(width: 8),
            Text(
              limitLabel(value),
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: warning != null ? Colors.red.shade700 : null,
              ),
            ),
          ],
        ),
        if (usage != null) Text(usage, style: _secondaryStyle()),
        Slider(
          padding: const EdgeInsets.symmetric(vertical: 8),
          value: sliderIndex.toDouble(),
          min: 0,
          max: (steps.length - 1).toDouble(),
          divisions: steps.length - 1,
          label: limitLabel(steps[sliderIndex]),
          onChanged: (v) {
            onChanged(steps[v.round().clamp(0, steps.length - 1)]);
          },
        ),
        if (warning != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 4),
            child: Text(
              warning,
              style: TextStyle(
                fontSize: 12,
                color: Colors.red.shade700,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRecordingLimit(AppLocalizations l10n) {
    final usage = _recordingUsageBytes;
    final limit = _settings.maxRecordingMiB;
    final usageFormat = NumberFormat.decimalPatternDigits(
      locale: l10n.localeName,
      decimalDigits: 1,
    );
    return _buildLimitSlider(
      label: l10n.settingsLimitAudioRecordings,
      value: limit,
      steps: const [0, 50, 100, 250, 500, 1000, 2000, 5000, 10000],
      formatValue: (mib) => '$mib MiB',
      currentUsage: usage == null
          ? null
          : l10n.settingsRecordingStorageUsed(
              '${usageFormat.format(usage / RecordingStorage.bytesPerMiB)} MiB',
            ),
      deletionWarning: usage != null &&
              limit > 0 &&
              usage > limit * RecordingStorage.bytesPerMiB
          ? l10n.settingsRecordingLimitWarning
          : null,
      onChanged: (value) => setState(() => _settings.maxRecordingMiB = value),
    );
  }

  Widget _buildLimitsTab() {
    final l10n = AppLocalizations.of(context);
    final counts = _historyCounts;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.settingsLimitsIntro, style: DialogStyles.bodyStyle),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _sectionDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.settingsHistoryLimits, style: _sectionTitleStyle()),
                const SizedBox(height: 16),
                _buildLimitSlider(
                  label: l10n.settingsLimitAprsMessages,
                  value: _settings.maxAprsMessages,
                  currentCount: counts?.aprsMessages,
                  onChanged: (v) =>
                      setState(() => _settings.maxAprsMessages = v),
                ),
                const SizedBox(height: 8),
                _buildLimitSlider(
                  label: l10n.settingsLimitPackets,
                  value: _settings.maxPackets,
                  currentCount: counts?.packets,
                  onChanged: (v) => setState(() => _settings.maxPackets = v),
                ),
                const SizedBox(height: 8),
                _buildLimitSlider(
                  label: l10n.settingsLimitSstvImages,
                  value: _settings.maxSstvImages,
                  currentCount: counts?.sstvImages,
                  onChanged: (v) => setState(() => _settings.maxSstvImages = v),
                ),
                const SizedBox(height: 8),
                _buildLimitSlider(
                  label: l10n.settingsLimitCommEvents,
                  value: _settings.maxCommEvents,
                  currentCount: counts?.commEvents,
                  onChanged: (v) => setState(() => _settings.maxCommEvents = v),
                ),
                if (!kIsWeb) ...[
                  const SizedBox(height: 8),
                  _buildRecordingLimit(l10n),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _launchUrl(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
