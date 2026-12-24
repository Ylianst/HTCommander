import '../services/data_broker.dart';
import '../services/locale_controller.dart';
import '../services/recording_storage.dart';
import '../services/theme_controller.dart';
import '../services/window_service.dart';
import '../utils/map_tile_source.dart';
import '../winlink/winlink_proposal.dart';

/// Settings data model
class AppSettings {
  // License tab
  String callSign;
  int stationId;
  bool allowTransmit;

  /// Name of a chosen built-in avatar logo (see `contact_avatar.dart`), or null
  /// to fall back to the callsign initials for the operator's own avatar.
  String? avatarIcon;

  /// Base64-encoded 64x64 PNG of a custom operator avatar image, or null when
  /// none. When set it takes precedence over [avatarIcon] and the initials.
  String? avatarImage;

  // Application language tag: 'system' (follow the OS), 'en', 'fr'.
  String language;

  // Application theme mode: 'system' (follow the OS), 'light', 'dark'.
  String themeMode;

  // APRS tab
  List<AprsRoute> aprsRoutes;

  // APRS-IS (internet gateway) - APRS tab
  bool aprsIsEnabled;
  String aprsIsServer;
  int aprsIsPort;
  int aprsIsRangeKm;
  bool aprsIsBulletins;
  bool aprsIsGateToRf;
  String aprsIsPasscode;

  // APRS cloud notifications (HTCloudServer push) - APRS tab. When enabled the
  // app registers with aprs.meshcentral.com and receives pushed APRS messages
  // addressed to its station. Requires APRS-IS to be configured (valid
  // passcode). Android-only at runtime.
  bool aprsCloudNotifications;

  // APRS.fi API key used to backfill missed APRS messages - APRS tab
  String aprsFiApiKey;

  // RepeaterBook per-user API token (Comms tab). Each user generates their own
  // token for the approved HTCommander app; used by the RepeaterBook search.
  String repeaterBookToken;

  // Voice tab
  String voiceLanguage;
  String voiceModel;
  bool speechFuzzyCallsigns;
  String speechReplacements;
  bool speechAlertsEnabled;
  String speechAlertTerms;
  String voice;
  double voiceSpeechRate;
  double voicePitch;

  // Winlink tab
  String winlinkPassword;
  bool winlinkUseStationId;
  bool winlinkGzipCompression;

  // EchoLink tab
  String echoLinkPassword;
  String echoLinkLocation;
  // EchoLink proxy (Network Connection): tunnels EchoLink traffic through a
  // proxy so it works from networks that block inbound UDP (e.g. mobile CGNAT).
  bool echoLinkProxyEnabled;
  // When true (and the proxy is enabled), a public proxy is chosen and
  // connected automatically instead of using the manual host/port/password.
  bool echoLinkProxyAuto;
  String echoLinkProxyHost;
  int echoLinkProxyPort;
  String echoLinkProxyPassword;

  // Web Server tab
  bool webServerEnabled;
  int webServerPort;
  bool webServerLocalOnly;
  bool webServerAuthEnabled;
  String webServerPassword;

  /// Opt-in automation channel for test agents over the web server WebSocket.
  bool agentApiEnabled;

  /// Secret agents must present to use the automation channel.
  String agentApiToken;
  bool agwpeServerEnabled;
  int agwpeServerPort;
  bool smtpServerEnabled;
  int smtpServerPort;
  bool pop3ServerEnabled;
  int pop3ServerPort;
  String mailServerPassword;

  /// Public, unauthenticated web terminal for the BBS (see WebBbsHandler).
  bool bbsWebServerEnabled;
  int bbsWebServerPort;

  /// Whether BBS users may upload files (YAPP over the radio, or the web BBS).
  bool bbsFileUploadsEnabled;

  // Home Assistant (Servers tab)
  bool homeAssistantEnabled;
  String homeAssistantMqttUrl;
  String homeAssistantUsername;
  String homeAssistantPassword;
  bool homeAssistantPublishPackets;
  bool homeAssistantPublishTrackers;

  // Map/GPS tab
  String gpsSerialPort;
  int gpsBaudRate;
  bool shareSerialGpsLocation;
  String airplaneServerUrl;
  bool customMapSourceEnabled;
  String customMapSourceUrl;
  String customMapSourceAttribution;

  // Location source (License tab). When [manualLocationEnabled] is true the
  // current location comes from [manualLatitude]/[manualLongitude] instead of
  // the radio or serial GPS. Used for the radio position beacon, APRS-IS and
  // satellite tracking.
  bool manualLocationEnabled;
  double manualLatitude;
  double manualLongitude;
  // Opt-in: use the phone's own GPS (Android/iOS only).
  bool phoneLocationEnabled;

  // Application tab
  bool satelliteSupport;
  bool meshCoreSupport;
  bool sdrSupport;
  bool messageNotifications;

  // Limits tab (0 = unlimited)
  int maxAprsMessages;
  int maxPackets;
  int maxSstvImages;
  int maxCommEvents;
  int maxRecordingMiB;

  /// APRS routes that always exist and cannot be edited or removed, but may be
  /// reordered by the user. New installs receive them in definition order.
  static const Map<String, String> protectedRoutes = {
    'Standard': 'APN000,WIDE1-1,WIDE2-2',
    'None': 'APN000',
  };

  /// Optional built-in route seeded once at first startup. Unlike the protected
  /// routes it can be edited or deleted, and it is not re-added once removed.
  static const String _issRouteName = 'ISS';
  static const String _issRoutePath = 'ARISS,WIDE2-1';

  /// Whether a route with the given name is a built-in protected route.
  static bool isProtectedRouteName(String name) =>
      protectedRoutes.containsKey(name);

  /// Returns a list containing every protected route exactly once (forced to
  /// its canonical path since built-ins can't be edited) while preserving the
  /// order of [routes]. Any protected routes missing from [routes] are appended
  /// in definition order so the built-ins always exist.
  static List<AprsRoute> _withProtectedRoutes(List<AprsRoute> routes) {
    final result = <AprsRoute>[];
    final seen = <String>{};
    for (final r in routes) {
      final protectedPath = protectedRoutes[r.name];
      if (protectedPath != null) {
        if (seen.add(r.name)) {
          result.add(AprsRoute(name: r.name, path: protectedPath));
        }
      } else {
        result.add(r);
      }
    }
    protectedRoutes.forEach((name, path) {
      if (seen.add(name)) result.add(AprsRoute(name: name, path: path));
    });
    return result;
  }

  /// Ensure the protected APRS routes exist in the DataBroker at application
  /// startup, persisting them if they are missing or have changed. The optional
  /// "ISS" route is seeded only once so users can delete it permanently.
  static void ensureDefaultRoutes() {
    final routesStr = DataBroker.getValue<String>(0, 'AprsRoutes', '') ?? '';
    final routes = _withProtectedRoutes(parseAprsRoutes(routesStr));

    final issSeeded =
        (DataBroker.getValue<int>(0, 'AprsIssSeeded', 0) ?? 0) == 1;
    if (!issSeeded) {
      if (!routes.any((r) => r.name == _issRouteName)) {
        final route = AprsRoute(name: _issRouteName, path: _issRoutePath);
        final afterStandard = routes.indexWhere((r) => r.name == 'Standard');
        if (afterStandard >= 0) {
          routes.insert(afterStandard + 1, route);
        } else {
          routes.add(route);
        }
      }
      DataBroker.dispatch(deviceId: 0, name: 'AprsIssSeeded', data: 1);
    }

    final serialized = routes.map((r) => '${r.name}|${r.path}').join('|');
    if (serialized != routesStr) {
      DataBroker.dispatch(deviceId: 0, name: 'AprsRoutes', data: serialized);
    }
  }

  AppSettings({
    this.callSign = '',
    this.stationId = 0,
    this.allowTransmit = false,
    this.avatarIcon,
    this.avatarImage,
    this.language = LocaleController.systemTag,
    this.themeMode = ThemeController.systemTag,
    List<AprsRoute>? aprsRoutes,
    this.aprsIsEnabled = false,
    this.aprsIsServer = 'rotate.aprs2.net',
    this.aprsIsPort = 14580,
    this.aprsIsRangeKm = 0,
    this.aprsIsBulletins = false,
    this.aprsIsGateToRf = false,
    this.aprsIsPasscode = '',
    this.aprsCloudNotifications = false,
    this.aprsFiApiKey = '',
    this.repeaterBookToken = '',
    this.voiceLanguage = 'auto',
    this.voiceModel = 'sense-voice',
    this.speechFuzzyCallsigns = false,
    this.speechReplacements = '',
    this.speechAlertsEnabled = false,
    this.speechAlertTerms = '',
    this.voice = '',
    this.voiceSpeechRate = 0.5,
    this.voicePitch = 1.0,
    this.winlinkPassword = '',
    this.winlinkUseStationId = false,
    this.winlinkGzipCompression = true,
    this.echoLinkPassword = '',
    this.echoLinkLocation = '',
    this.echoLinkProxyEnabled = true,
    this.echoLinkProxyAuto = true,
    this.echoLinkProxyHost = '',
    this.echoLinkProxyPort = 8100,
    this.echoLinkProxyPassword = 'PUBLIC',
    this.webServerEnabled = false,
    this.webServerPort = 8080,
    this.webServerLocalOnly = false,
    this.webServerAuthEnabled = false,
    this.webServerPassword = '',
    this.agentApiEnabled = false,
    this.agentApiToken = '',
    this.agwpeServerEnabled = false,
    this.agwpeServerPort = 8000,
    this.smtpServerEnabled = false,
    this.smtpServerPort = 8025,
    this.pop3ServerEnabled = false,
    this.pop3ServerPort = 8110,
    this.mailServerPassword = '',
    this.bbsWebServerEnabled = false,
    this.bbsWebServerPort = 8023,
    this.bbsFileUploadsEnabled = true,
    this.homeAssistantEnabled = false,
    this.homeAssistantMqttUrl = '',
    this.homeAssistantUsername = '',
    this.homeAssistantPassword = '',
    this.homeAssistantPublishPackets = false,
    this.homeAssistantPublishTrackers = false,
    this.gpsSerialPort = 'None',
    this.gpsBaudRate = 4800,
    this.shareSerialGpsLocation = false,
    this.airplaneServerUrl = '',
    this.customMapSourceEnabled = false,
    this.customMapSourceUrl = '',
    this.customMapSourceAttribution = '',
    this.manualLocationEnabled = false,
    this.manualLatitude = 0.0,
    this.manualLongitude = 0.0,
    this.phoneLocationEnabled = false,
    this.satelliteSupport = false,
    this.meshCoreSupport = false,
    this.sdrSupport = false,
    this.messageNotifications = true,
    this.maxAprsMessages = 0,
    this.maxPackets = 0,
    this.maxSstvImages = 0,
    this.maxCommEvents = 0,
    this.maxRecordingMiB = 0,
  }) : aprsRoutes = _withProtectedRoutes(aprsRoutes ?? const []);

  AppSettings copyWith({
    String? callSign,
    int? stationId,
    bool? allowTransmit,
    String? language,
    String? themeMode,
    List<AprsRoute>? aprsRoutes,
    bool? aprsIsEnabled,
    String? aprsIsServer,
    int? aprsIsPort,
    int? aprsIsRangeKm,
    bool? aprsIsBulletins,
    bool? aprsIsGateToRf,
    String? aprsIsPasscode,
    bool? aprsCloudNotifications,
    String? aprsFiApiKey,
    String? repeaterBookToken,
    String? voiceLanguage,
    String? voiceModel,
    bool? speechFuzzyCallsigns,
    String? speechReplacements,
    bool? speechAlertsEnabled,
    String? speechAlertTerms,
    String? voice,
    double? voiceSpeechRate,
    double? voicePitch,
    String? winlinkPassword,
    bool? winlinkUseStationId,
    bool? winlinkGzipCompression,
    String? echoLinkPassword,
    String? echoLinkLocation,
    bool? echoLinkProxyEnabled,
    bool? echoLinkProxyAuto,
    String? echoLinkProxyHost,
    int? echoLinkProxyPort,
    String? echoLinkProxyPassword,
    bool? webServerEnabled,
    int? webServerPort,
    bool? webServerLocalOnly,
    bool? webServerAuthEnabled,
    String? webServerPassword,
    bool? agentApiEnabled,
    String? agentApiToken,
    bool? agwpeServerEnabled,
    int? agwpeServerPort,
    bool? smtpServerEnabled,
    int? smtpServerPort,
    bool? pop3ServerEnabled,
    int? pop3ServerPort,
    String? mailServerPassword,
    bool? bbsWebServerEnabled,
    int? bbsWebServerPort,
    bool? bbsFileUploadsEnabled,
    bool? homeAssistantEnabled,
    String? homeAssistantMqttUrl,
    String? homeAssistantUsername,
    String? homeAssistantPassword,
    bool? homeAssistantPublishPackets,
    bool? homeAssistantPublishTrackers,
    String? gpsSerialPort,
    int? gpsBaudRate,
    bool? shareSerialGpsLocation,
    String? airplaneServerUrl,
    bool? customMapSourceEnabled,
    String? customMapSourceUrl,
    String? customMapSourceAttribution,
    bool? manualLocationEnabled,
    double? manualLatitude,
    double? manualLongitude,
    bool? phoneLocationEnabled,
    bool? satelliteSupport,
    bool? meshCoreSupport,
    bool? sdrSupport,
    bool? messageNotifications,
    int? maxAprsMessages,
    int? maxPackets,
    int? maxSstvImages,
    int? maxCommEvents,
    int? maxRecordingMiB,
  }) {
    return AppSettings(
      callSign: callSign ?? this.callSign,
      stationId: stationId ?? this.stationId,
      allowTransmit: allowTransmit ?? this.allowTransmit,
      language: language ?? this.language,
      themeMode: themeMode ?? this.themeMode,
      aprsRoutes: aprsRoutes ?? List.from(this.aprsRoutes),
      aprsIsEnabled: aprsIsEnabled ?? this.aprsIsEnabled,
      aprsIsServer: aprsIsServer ?? this.aprsIsServer,
      aprsIsPort: aprsIsPort ?? this.aprsIsPort,
      aprsIsRangeKm: aprsIsRangeKm ?? this.aprsIsRangeKm,
      aprsIsBulletins: aprsIsBulletins ?? this.aprsIsBulletins,
      aprsIsGateToRf: aprsIsGateToRf ?? this.aprsIsGateToRf,
      aprsIsPasscode: aprsIsPasscode ?? this.aprsIsPasscode,
      aprsCloudNotifications:
          aprsCloudNotifications ?? this.aprsCloudNotifications,
      aprsFiApiKey: aprsFiApiKey ?? this.aprsFiApiKey,
      repeaterBookToken: repeaterBookToken ?? this.repeaterBookToken,
      voiceLanguage: voiceLanguage ?? this.voiceLanguage,
      voiceModel: voiceModel ?? this.voiceModel,
      speechFuzzyCallsigns: speechFuzzyCallsigns ?? this.speechFuzzyCallsigns,
      speechReplacements: speechReplacements ?? this.speechReplacements,
      speechAlertsEnabled: speechAlertsEnabled ?? this.speechAlertsEnabled,
      speechAlertTerms: speechAlertTerms ?? this.speechAlertTerms,
      voice: voice ?? this.voice,
      voiceSpeechRate: voiceSpeechRate ?? this.voiceSpeechRate,
      voicePitch: voicePitch ?? this.voicePitch,
      winlinkPassword: winlinkPassword ?? this.winlinkPassword,
      winlinkUseStationId: winlinkUseStationId ?? this.winlinkUseStationId,
      winlinkGzipCompression:
          winlinkGzipCompression ?? this.winlinkGzipCompression,
      echoLinkPassword: echoLinkPassword ?? this.echoLinkPassword,
      echoLinkLocation: echoLinkLocation ?? this.echoLinkLocation,
      echoLinkProxyEnabled: echoLinkProxyEnabled ?? this.echoLinkProxyEnabled,
      echoLinkProxyAuto: echoLinkProxyAuto ?? this.echoLinkProxyAuto,
      echoLinkProxyHost: echoLinkProxyHost ?? this.echoLinkProxyHost,
      echoLinkProxyPort: echoLinkProxyPort ?? this.echoLinkProxyPort,
      echoLinkProxyPassword:
          echoLinkProxyPassword ?? this.echoLinkProxyPassword,
      webServerEnabled: webServerEnabled ?? this.webServerEnabled,
      webServerPort: webServerPort ?? this.webServerPort,
      webServerLocalOnly: webServerLocalOnly ?? this.webServerLocalOnly,
      webServerAuthEnabled: webServerAuthEnabled ?? this.webServerAuthEnabled,
      webServerPassword: webServerPassword ?? this.webServerPassword,
      agentApiEnabled: agentApiEnabled ?? this.agentApiEnabled,
      agentApiToken: agentApiToken ?? this.agentApiToken,
      agwpeServerEnabled: agwpeServerEnabled ?? this.agwpeServerEnabled,
      agwpeServerPort: agwpeServerPort ?? this.agwpeServerPort,
      smtpServerEnabled: smtpServerEnabled ?? this.smtpServerEnabled,
      smtpServerPort: smtpServerPort ?? this.smtpServerPort,
      pop3ServerEnabled: pop3ServerEnabled ?? this.pop3ServerEnabled,
      pop3ServerPort: pop3ServerPort ?? this.pop3ServerPort,
      mailServerPassword: mailServerPassword ?? this.mailServerPassword,
      bbsWebServerEnabled: bbsWebServerEnabled ?? this.bbsWebServerEnabled,
      bbsWebServerPort: bbsWebServerPort ?? this.bbsWebServerPort,
      bbsFileUploadsEnabled:
          bbsFileUploadsEnabled ?? this.bbsFileUploadsEnabled,
      homeAssistantEnabled: homeAssistantEnabled ?? this.homeAssistantEnabled,
      homeAssistantMqttUrl: homeAssistantMqttUrl ?? this.homeAssistantMqttUrl,
      homeAssistantUsername:
          homeAssistantUsername ?? this.homeAssistantUsername,
      homeAssistantPassword:
          homeAssistantPassword ?? this.homeAssistantPassword,
      homeAssistantPublishPackets:
          homeAssistantPublishPackets ?? this.homeAssistantPublishPackets,
      homeAssistantPublishTrackers:
          homeAssistantPublishTrackers ?? this.homeAssistantPublishTrackers,
      gpsSerialPort: gpsSerialPort ?? this.gpsSerialPort,
      gpsBaudRate: gpsBaudRate ?? this.gpsBaudRate,
      shareSerialGpsLocation:
          shareSerialGpsLocation ?? this.shareSerialGpsLocation,
      airplaneServerUrl: airplaneServerUrl ?? this.airplaneServerUrl,
      customMapSourceEnabled:
          customMapSourceEnabled ?? this.customMapSourceEnabled,
      customMapSourceUrl: customMapSourceUrl ?? this.customMapSourceUrl,
      customMapSourceAttribution:
          customMapSourceAttribution ?? this.customMapSourceAttribution,
      manualLocationEnabled:
          manualLocationEnabled ?? this.manualLocationEnabled,
      manualLatitude: manualLatitude ?? this.manualLatitude,
      manualLongitude: manualLongitude ?? this.manualLongitude,
      phoneLocationEnabled: phoneLocationEnabled ?? this.phoneLocationEnabled,
      satelliteSupport: satelliteSupport ?? this.satelliteSupport,
      meshCoreSupport: meshCoreSupport ?? this.meshCoreSupport,
      sdrSupport: sdrSupport ?? this.sdrSupport,
      messageNotifications: messageNotifications ?? this.messageNotifications,
      maxAprsMessages: maxAprsMessages ?? this.maxAprsMessages,
      maxPackets: maxPackets ?? this.maxPackets,
      maxSstvImages: maxSstvImages ?? this.maxSstvImages,
      maxCommEvents: maxCommEvents ?? this.maxCommEvents,
      maxRecordingMiB: maxRecordingMiB ?? this.maxRecordingMiB,
    );
  }

  /// Load settings from DataBroker (device 0).
  static AppSettings loadFromDataBroker() {
    final aprsRoutesStr = DataBroker.getValue<String>(0, 'AprsRoutes', '');
    final aprsRoutes = parseAprsRoutes(aprsRoutesStr ?? '');
    final webServerPassword =
        DataBroker.getValue<String>(0, 'webServerPassword', '') ?? '';

    return AppSettings(
      callSign: DataBroker.getValue<String>(0, 'CallSign', '') ?? '',
      stationId: DataBroker.getValue<int>(0, 'StationId', 0) ?? 0,
      allowTransmit:
          (DataBroker.getValue<int>(0, 'AllowTransmit', 0) ?? 0) == 1,
      avatarIcon: _nonEmptyOrNull(
        DataBroker.getValue<String>(0, 'AvatarIcon', '') ?? '',
      ),
      avatarImage: _nonEmptyOrNull(
        DataBroker.getValue<String>(0, 'AvatarImage', '') ?? '',
      ),
      language:
          DataBroker.getValue<String>(
            0,
            LocaleController.storageKey,
            LocaleController.systemTag,
          ) ??
          LocaleController.systemTag,
      themeMode:
          DataBroker.getValue<String>(
            0,
            ThemeController.storageKey,
            ThemeController.systemTag,
          ) ??
          ThemeController.systemTag,
      aprsRoutes: aprsRoutes,
      aprsIsEnabled:
          (DataBroker.getValue<int>(0, 'AprsIsEnabled', 0) ?? 0) == 1,
      aprsIsServer:
          DataBroker.getValue<String>(0, 'AprsIsServer', 'rotate.aprs2.net') ??
          'rotate.aprs2.net',
      aprsIsPort: DataBroker.getValue<int>(0, 'AprsIsPort', 14580) ?? 14580,
      aprsIsRangeKm: DataBroker.getValue<int>(0, 'AprsIsRangeKm', 0) ?? 0,
      aprsIsBulletins:
          (DataBroker.getValue<int>(0, 'AprsIsBulletins', 0) ?? 0) != 0,
      aprsIsGateToRf:
          (DataBroker.getValue<int>(0, 'AprsIsGateToRf', 0) ?? 0) == 1,
      aprsIsPasscode:
          DataBroker.getValue<String>(0, 'AprsIsPasscode', '') ?? '',
      aprsCloudNotifications:
          (DataBroker.getValue<int>(0, 'AprsCloudNotifications', 0) ?? 0) == 1,
      aprsFiApiKey: DataBroker.getValue<String>(0, 'AprsFiApiKey', '') ?? '',
      repeaterBookToken:
          DataBroker.getValue<String>(0, 'RepeaterBookToken', '') ?? '',
      voiceLanguage:
          DataBroker.getValue<String>(0, 'VoiceLanguage', 'auto') ?? 'auto',
      voiceModel:
          DataBroker.getValue<String>(0, 'VoiceModel', 'sense-voice') ??
          'sense-voice',
      speechFuzzyCallsigns:
          DataBroker.getValue<bool>(0, 'SpeechFuzzyCallsigns', false) ?? false,
      speechReplacements:
          DataBroker.getValue<String>(0, 'SpeechReplacements', '') ?? '',
      speechAlertsEnabled:
          DataBroker.getValue<bool>(0, 'SpeechAlertsEnabled', false) ?? false,
      speechAlertTerms:
          DataBroker.getValue<String>(0, 'SpeechAlertTerms', '') ?? '',
      voice: DataBroker.getValue<String>(0, 'Voice', '') ?? '',
      voiceSpeechRate:
          DataBroker.getValue<double>(0, 'VoiceSpeechRate', 0.5) ?? 0.5,
      voicePitch: DataBroker.getValue<double>(0, 'VoicePitch', 1.0) ?? 1.0,
      winlinkPassword:
          DataBroker.getValue<String>(0, 'WinlinkPassword', '') ?? '',
      winlinkUseStationId:
          (DataBroker.getValue<int>(0, 'WinlinkUseStationId', 0) ?? 0) == 1,
      winlinkGzipCompression:
          (DataBroker.getValue<int>(0, WinlinkGzip.settingName, 1) ?? 1) == 1,
      echoLinkPassword:
          DataBroker.getValue<String>(0, 'EchoLinkPassword', '') ?? '',
      echoLinkLocation:
          DataBroker.getValue<String>(0, 'EchoLinkLocation', '') ?? '',
      echoLinkProxyEnabled:
          (DataBroker.getValue<int>(0, 'EchoLinkProxyEnabled', 1) ?? 1) == 1,
      echoLinkProxyAuto:
          (DataBroker.getValue<int>(0, 'EchoLinkProxyAuto', 1) ?? 1) == 1,
      echoLinkProxyHost:
          DataBroker.getValue<String>(0, 'EchoLinkProxyHost', '') ?? '',
      echoLinkProxyPort:
          DataBroker.getValue<int>(0, 'EchoLinkProxyPort', 8100) ?? 8100,
      echoLinkProxyPassword:
          DataBroker.getValue<String>(0, 'EchoLinkProxyPassword', 'PUBLIC') ??
          'PUBLIC',
      webServerEnabled:
          (DataBroker.getValue<int>(0, 'webServerEnabled', 0) ?? 0) == 1,
      webServerPort: DataBroker.getValue<int>(0, 'webServerPort', 8080) ?? 8080,
      webServerLocalOnly:
          (DataBroker.getValue<int>(0, 'webServerLocalOnly', 0) ?? 0) == 1,
      // Older settings require authentication if a password was configured.
      webServerAuthEnabled:
          (DataBroker.getValue<int>(0, 'webServerAuthEnabled') ??
              (webServerPassword.isNotEmpty ? 1 : 0)) ==
          1,
      webServerPassword: webServerPassword,
      agentApiEnabled:
          (DataBroker.getValue<int>(0, 'AgentApiEnabled', 0) ?? 0) == 1,
      agentApiToken: DataBroker.getValue<String>(0, 'AgentApiToken', '') ?? '',
      agwpeServerEnabled:
          (DataBroker.getValue<int>(0, 'agwpeServerEnabled', 0) ?? 0) == 1,
      agwpeServerPort:
          DataBroker.getValue<int>(0, 'agwpeServerPort', 8000) ?? 8000,
      smtpServerEnabled:
          (DataBroker.getValue<int>(0, 'smtpServerEnabled', 0) ?? 0) == 1,
      smtpServerPort:
          DataBroker.getValue<int>(0, 'smtpServerPort', 8025) ?? 8025,
      pop3ServerEnabled:
          (DataBroker.getValue<int>(0, 'pop3ServerEnabled', 0) ?? 0) == 1,
      pop3ServerPort:
          DataBroker.getValue<int>(0, 'pop3ServerPort', 8110) ?? 8110,
      mailServerPassword:
          DataBroker.getValue<String>(0, 'MailServerPassword', '') ?? '',
      bbsWebServerEnabled:
          (DataBroker.getValue<int>(0, 'bbsWebServerEnabled', 0) ?? 0) == 1,
      bbsWebServerPort:
          DataBroker.getValue<int>(0, 'bbsWebServerPort', 8023) ?? 8023,
      bbsFileUploadsEnabled:
          (DataBroker.getValue<int>(0, 'BbsFileUploads', 1) ?? 1) == 1,
      homeAssistantEnabled:
          (DataBroker.getValue<int>(0, 'homeAssistantEnabled', 0) ?? 0) == 1,
      homeAssistantMqttUrl:
          DataBroker.getValue<String>(0, 'homeAssistantMqttUrl', '') ?? '',
      homeAssistantUsername:
          DataBroker.getValue<String>(0, 'homeAssistantUsername', '') ?? '',
      homeAssistantPassword:
          DataBroker.getValue<String>(0, 'homeAssistantPassword', '') ?? '',
      homeAssistantPublishPackets:
          (DataBroker.getValue<int>(0, 'homeAssistantPublishPackets', 0) ??
              0) ==
          1,
      homeAssistantPublishTrackers:
          (DataBroker.getValue<int>(0, 'homeAssistantPublishTrackers', 0) ??
              0) ==
          1,
      gpsSerialPort:
          DataBroker.getValue<String>(0, 'GpsSerialPort', 'None') ?? 'None',
      gpsBaudRate: DataBroker.getValue<int>(0, 'GpsBaudRate', 4800) ?? 4800,
      shareSerialGpsLocation:
          (DataBroker.getValue<int>(0, 'ShareSerialGpsLocation', 0) ?? 0) == 1,
      airplaneServerUrl:
          DataBroker.getValue<String>(0, 'AirplaneServer', '') ?? '',
      customMapSourceEnabled:
          (DataBroker.getValue<int>(0, customMapEnabledKey, 0) ?? 0) == 1,
      customMapSourceUrl:
          DataBroker.getValue<String>(0, customMapUrlKey, '') ?? '',
      customMapSourceAttribution:
          DataBroker.getValue<String>(0, customMapAttributionKey, '') ?? '',
      manualLocationEnabled:
          (DataBroker.getValue<int>(0, 'ManualLocationEnabled', 0) ?? 0) == 1,
      manualLatitude:
          DataBroker.getValue<double>(0, 'ManualLatitude', 0.0) ?? 0.0,
      manualLongitude:
          DataBroker.getValue<double>(0, 'ManualLongitude', 0.0) ?? 0.0,
      phoneLocationEnabled:
          (DataBroker.getValue<int>(0, 'PhoneLocationEnabled', 0) ?? 0) == 1,
      satelliteSupport:
          (DataBroker.getValue<int>(0, 'SatelliteSupport', 0) ?? 0) == 1,
      meshCoreSupport:
          (DataBroker.getValue<int>(0, 'MeshCoreSupport', 0) ?? 0) == 1,
      sdrSupport: DataBroker.getValue<int>(0, 'SdrSupport', 0) == 1,
      messageNotifications:
          (DataBroker.getValue<int>(0, 'MessageNotifications', 1) ?? 1) == 1,
      maxAprsMessages: DataBroker.getValue<int>(0, 'MaxAprsMessages', 0) ?? 0,
      maxPackets: DataBroker.getValue<int>(0, 'MaxPackets', 0) ?? 0,
      maxSstvImages: DataBroker.getValue<int>(0, 'MaxSstvImages', 0) ?? 0,
      maxCommEvents: DataBroker.getValue<int>(0, 'MaxCommEvents', 0) ?? 0,
      maxRecordingMiB: RecordingStorage.limitMiB,
    );
  }

  /// Save settings to DataBroker (device 0).
  void saveToDataBroker() {
    DataBroker.dispatch(deviceId: 0, name: 'CallSign', data: callSign);
    DataBroker.dispatch(deviceId: 0, name: 'StationId', data: stationId);
    DataBroker.dispatch(
      deviceId: 0,
      name: 'AllowTransmit',
      data: allowTransmit ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'AvatarIcon',
      data: avatarIcon ?? '',
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'AvatarImage',
      data: avatarImage ?? '',
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'AprsRoutes',
      data: _serializeAprsRoutes(),
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'AprsIsEnabled',
      data: aprsIsEnabled ? 1 : 0,
    );
    DataBroker.dispatch(deviceId: 0, name: 'AprsIsServer', data: aprsIsServer);
    DataBroker.dispatch(deviceId: 0, name: 'AprsIsPort', data: aprsIsPort);
    DataBroker.dispatch(
      deviceId: 0,
      name: 'AprsIsBulletins',
      data: aprsIsBulletins ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'AprsIsRangeKm',
      data: aprsIsRangeKm,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'AprsIsGateToRf',
      data: aprsIsGateToRf ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'AprsIsPasscode',
      data: aprsIsPasscode,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'AprsCloudNotifications',
      data: aprsCloudNotifications ? 1 : 0,
    );
    DataBroker.dispatch(deviceId: 0, name: 'AprsFiApiKey', data: aprsFiApiKey);
    DataBroker.dispatch(
      deviceId: 0,
      name: 'RepeaterBookToken',
      data: repeaterBookToken,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'VoiceLanguage',
      data: voiceLanguage,
    );
    DataBroker.dispatch(deviceId: 0, name: 'VoiceModel', data: voiceModel);
    DataBroker.dispatch(
      deviceId: 0,
      name: 'SpeechFuzzyCallsigns',
      data: speechFuzzyCallsigns,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'SpeechReplacements',
      data: speechReplacements,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'SpeechAlertsEnabled',
      data: speechAlertsEnabled,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'SpeechAlertTerms',
      data: speechAlertTerms,
    );
    DataBroker.dispatch(deviceId: 0, name: 'Voice', data: voice);
    DataBroker.dispatch(
      deviceId: 0,
      name: 'VoiceSpeechRate',
      data: voiceSpeechRate,
    );
    DataBroker.dispatch(deviceId: 0, name: 'VoicePitch', data: voicePitch);
    DataBroker.dispatch(
      deviceId: 0,
      name: 'WinlinkPassword',
      data: winlinkPassword,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'WinlinkUseStationId',
      data: winlinkUseStationId ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: WinlinkGzip.settingName,
      data: winlinkGzipCompression ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'EchoLinkPassword',
      data: echoLinkPassword,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'EchoLinkLocation',
      data: echoLinkLocation,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'EchoLinkProxyEnabled',
      data: echoLinkProxyEnabled ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'EchoLinkProxyAuto',
      data: echoLinkProxyAuto ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'EchoLinkProxyHost',
      data: echoLinkProxyHost,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'EchoLinkProxyPort',
      data: echoLinkProxyPort,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'EchoLinkProxyPassword',
      data: echoLinkProxyPassword,
    );
    final wasWebServerEnabled =
        (DataBroker.getValue<int>(0, 'webServerEnabled', 0) ?? 0) == 1;
    final previousWebPassword =
        DataBroker.getValue<String>(0, 'webServerPassword', '') ?? '';
    final previousWebAuth =
        DataBroker.getValue<int>(0, 'webServerAuthEnabled') ??
        (previousWebPassword.isNotEmpty ? 1 : 0);
    final webServerConfigurationChanged =
        (DataBroker.getValue<int>(0, 'webServerPort', 8080) ?? 8080) !=
            webServerPort ||
        (DataBroker.getValue<int>(0, 'webServerLocalOnly', 0) ?? 0) !=
            (webServerLocalOnly ? 1 : 0) ||
        previousWebAuth != (webServerAuthEnabled ? 1 : 0) ||
        previousWebPassword != webServerPassword;
    // Stop the listener before changing any of its settings. This prevents a
    // password or bind-mode save from briefly restarting the old listener on
    // all interfaces; the final enable dispatch starts it with the new config.
    if (wasWebServerEnabled &&
        (!webServerEnabled || webServerConfigurationChanged)) {
      DataBroker.dispatch(
        deviceId: 0,
        name: 'webServerEnabled',
        data: 0,
      );
    }
    DataBroker.dispatch(
      deviceId: 0,
      name: 'webServerPassword',
      data: webServerPassword,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'webServerAuthEnabled',
      data: webServerAuthEnabled ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'webServerLocalOnly',
      data: webServerLocalOnly ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'webServerPort',
      data: webServerPort,
    );
    if (webServerEnabled) {
      DataBroker.dispatch(
        deviceId: 0,
        name: 'webServerEnabled',
        data: 1,
      );
    }
    // Write the token before enabling, so an agent never sees the API on
    // without its current secret.
    DataBroker.dispatch(
      deviceId: 0,
      name: 'AgentApiToken',
      data: agentApiToken,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'AgentApiEnabled',
      data: agentApiEnabled ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'agwpeServerEnabled',
      data: agwpeServerEnabled ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'agwpeServerPort',
      data: agwpeServerPort,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'bbsWebServerEnabled',
      data: bbsWebServerEnabled ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'MailServerPassword',
      data: mailServerPassword,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'smtpServerPort',
      data: smtpServerPort,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'pop3ServerPort',
      data: pop3ServerPort,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'smtpServerEnabled',
      data: smtpServerEnabled ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'pop3ServerEnabled',
      data: pop3ServerEnabled ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'bbsWebServerPort',
      data: bbsWebServerPort,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'BbsFileUploads',
      data: bbsFileUploadsEnabled ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'homeAssistantEnabled',
      data: homeAssistantEnabled ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'homeAssistantMqttUrl',
      data: homeAssistantMqttUrl,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'homeAssistantUsername',
      data: homeAssistantUsername,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'homeAssistantPassword',
      data: homeAssistantPassword,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'homeAssistantPublishPackets',
      data: homeAssistantPublishPackets ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'homeAssistantPublishTrackers',
      data: homeAssistantPublishTrackers ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'GpsSerialPort',
      data: gpsSerialPort,
    );
    DataBroker.dispatch(deviceId: 0, name: 'GpsBaudRate', data: gpsBaudRate);
    DataBroker.dispatch(
      deviceId: 0,
      name: 'ShareSerialGpsLocation',
      data: shareSerialGpsLocation ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'AirplaneServer',
      data: airplaneServerUrl,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: customMapUrlKey,
      data: customMapSourceUrl,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: customMapAttributionKey,
      data: customMapSourceAttribution,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: customMapEnabledKey,
      data: customMapSourceEnabled ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'ManualLocationEnabled',
      data: manualLocationEnabled ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'ManualLatitude',
      data: manualLatitude,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'ManualLongitude',
      data: manualLongitude,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'PhoneLocationEnabled',
      data: phoneLocationEnabled ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'SatelliteSupport',
      data: satelliteSupport ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'MeshCoreSupport',
      data: meshCoreSupport ? 1 : 0,
    );
    if (isDesktop) {
      DataBroker.dispatch(
        deviceId: 0,
        name: 'SdrSupport',
        data: sdrSupport ? 1 : 0,
      );
    }
    DataBroker.dispatch(
      deviceId: 0,
      name: 'MessageNotifications',
      data: messageNotifications ? 1 : 0,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'MaxAprsMessages',
      data: maxAprsMessages,
    );
    DataBroker.dispatch(deviceId: 0, name: 'MaxPackets', data: maxPackets);
    DataBroker.dispatch(
      deviceId: 0,
      name: 'MaxSstvImages',
      data: maxSstvImages,
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'MaxCommEvents',
      data: maxCommEvents,
    );
    if (maxRecordingMiB != RecordingStorage.limitMiB) {
      DataBroker.dispatch(
        deviceId: 0,
        name: RecordingStorage.limitSetting,
        data: maxRecordingMiB,
      );
    }
  }

  /// Returns [value] trimmed, or null when it is empty. Used so stored empty
  /// avatar strings load back as a null (meaning "no custom avatar").
  static String? _nonEmptyOrNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Serialize APRS routes to pipe-separated string format: "Name|Path|Name|Path..."
  String _serializeAprsRoutes() {
    return aprsRoutes.map((r) => '${r.name}|${r.path}').join('|');
  }

  /// Parse APRS routes from pipe-separated string format.
  static List<AprsRoute> parseAprsRoutes(String routesStr) {
    if (routesStr.isEmpty) return [];

    final parts = routesStr.split('|');
    final routes = <AprsRoute>[];

    // Routes are stored as "Name|Path|Name|Path..."
    for (var i = 0; i + 1 < parts.length; i += 2) {
      routes.add(AprsRoute(name: parts[i], path: parts[i + 1]));
    }

    return routes;
  }
}

/// APRS Route model
class AprsRoute {
  String name;
  String path;

  AprsRoute({required this.name, required this.path});
}
