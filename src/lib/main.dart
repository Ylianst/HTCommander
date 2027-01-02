import 'dart:async';
import 'dart:convert';
import 'dart:io' show File, Platform;

import 'package:desktop_multi_window/desktop_multi_window.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb, listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

import 'dialogs/about_dialog.dart';
import 'dialogs/audio_rx_devices_dialog.dart';
import 'dialogs/callsign_lookup_dialog.dart';
import 'dialogs/customize_tabs_dialog.dart';
import 'dialogs/firmware_update_dialog.dart';
import 'dialogs/fm_radio_dialog.dart';
import 'dialogs/gps_serial_info_dialog.dart';
import 'dialogs/import_channels_dialog.dart';
import 'dialogs/all_regions_transfer_dialog.dart';
import 'dialogs/hardware_radio_settings_dialog.dart';
import 'dialogs/radio_connection_dialog.dart';
import 'dialogs/radio_info_dialog.dart';
import 'dialogs/region_storage_dialog.dart';
import 'dialogs/rename_regions_dialog.dart';
import 'dialogs/repeaterbook_dialog.dart';
import 'dialogs/app_settings.dart';
import 'dialogs/settings_dialog.dart';
import 'dialogs/tips_dialog.dart';
import 'dialogs/xara_settings_dialog.dart';
import 'handlers/frame_deduplicator.dart';
import 'handlers/aprs_observation_handler.dart';
import 'handlers/packet_store.dart';
import 'handlers/aprs_handler.dart';
import 'handlers/digipeater_handler.dart';
import 'handlers/software_beacon_handler.dart';
import 'handlers/airplane_handler.dart';
import 'handlers/satellite_handler.dart';
import 'handlers/comms_handler.dart';
import 'handlers/file_transfer_handler.dart';
import 'handlers/morse_beacon_handler.dart';
import 'handlers/morse_key_handler.dart';
import 'handlers/bbs_files.dart';
import 'handlers/bbs_handler.dart';
import 'handlers/bbs_monitor.dart';
import 'handlers/bbs_store.dart';
import 'handlers/agwpe_handler.dart';
import 'handlers/mail_server_handler_stub.dart'
    if (dart.library.io) 'handlers/mail_server_handler.dart';
import 'handlers/web_server_handler.dart';
import 'handlers/web_bbs_handler.dart';
import 'handlers/home_assistant_handler.dart';
import 'handlers/debug_log_handler.dart';
import 'handlers/terminal_handler.dart';
import 'handlers/location_handler.dart';
import 'gps/gps_serial_handler.dart';
import 'gps/gps_data.dart';
import 'torrent/torrent_handler.dart';
import 'torrent/torrent_store.dart';
// EchoLink relies on dart:io sockets + native audio; use a no-op stub on web so
// the internet-radio glue is never compiled for the browser.
import 'echolink/echolink_manager_stub.dart'
    if (dart.library.io) 'echolink/echolink_manager.dart';
// APRS-IS relies on dart:io TCP sockets; use a no-op stub on web so the IGate
// glue is never compiled for the browser.
import 'aprsis/aprsis_manager_stub.dart'
    if (dart.library.io) 'aprsis/aprsis_manager.dart';
// APRS cloud push (Firebase Cloud Messaging) relies on dart:io + native
// Firebase; use a no-op stub on web so it is never compiled for the browser.
import 'services/aprs_cloud_service_stub.dart'
    if (dart.library.io) 'services/aprs_cloud_service.dart';
// AllStarLink relies on dart:io UDP sockets + native audio; use a no-op stub on
// web so the IAX2 internet-radio glue is never compiled for the browser.
import 'allstar/allstar_manager_stub.dart'
    if (dart.library.io) 'allstar/allstar_manager.dart';
import 'handlers/allstar_node_handler_stub.dart'
    if (dart.library.io) 'handlers/allstar_node_handler.dart';
import 'meshcore/meshcore_manager.dart';
import 'sdr/sdr_receiver.dart';
import 'sdr/sdr_handoff.dart';
import 'sdr/sdr_connection_preferences.dart';
import 'sdr/sdr_fm_channel.dart';
import 'sdr/sdr_radio_controller.dart';
import 'sdr/sdr_fm_router_stub.dart'
    if (dart.library.io) 'sdr/sdr_fm_router.dart';
import 'radio/radio_transport.dart';
// The soft-modem relies on an audio channel, which the web build does not have.
// Use a no-op stub on web so the hamlib DSP code is never compiled for web.
import 'radio/software_modem_stub.dart'
    if (dart.library.io) 'radio/software_modem.dart';
// Audio Receive Devices capture a sound-card input and decode data off it; they
// rely on native audio + the dart:io software modem, so use a no-op stub on web.
import 'audio_rx/audio_rx_manager_stub.dart'
    if (dart.library.io) 'audio_rx/audio_rx_manager.dart';
import 'services/bluetooth_service.dart';
import 'callsign/callsign_country.dart';
import 'services/callsign_lookup_service.dart';
import 'services/winlink_gateway_service.dart';
import 'services/host_bridge.dart';
import 'services/crash_logger.dart';
import 'services/data_broker.dart';
import 'services/stored_chat_history.dart';
import 'services/db/app_database.dart';
import 'services/settings_migration.dart';
import 'services/sherpa_model_manager.dart';
import 'services/data_broker_client.dart';
import 'services/data_broker_serializers.dart';
import 'services/history_limiter.dart';
import 'services/locale_controller.dart';
import 'services/notification_service.dart';
import 'services/notification_router.dart';
import 'services/car_bridge.dart';
import 'services/theme_controller.dart';
import 'services/window_service.dart';
import 'services/windows_key_event_workaround.dart';
import 'l10n/app_localizations.dart';
import 'utils/channel_export.dart';
import 'utils/channel_import.dart';
import 'utils/all_regions_file.dart';
import 'utils/modem_setting.dart';
import 'utils/radio_backup_file.dart';
import 'radio/radio_models.dart' show RadioChannelInfo, RadioBssSettings;
import 'services/update_service.dart';
import 'winlink/mail_store.dart';
import 'winlink/winlink_client.dart';
import 'widgets/radio_panel.dart';
import 'widgets/radio_status_bar.dart';
import 'widgets/agent_control_banner.dart';
import 'echolink/echolink_client.dart' show echoLinkDeviceId;
import 'allstar/allstar_client.dart' show allStarDeviceId;
import 'widgets/comms_tab.dart';
import 'widgets/compact_tab_bar.dart';
import 'widgets/audio_tab.dart';
import 'widgets/aprs_tab.dart';
import 'widgets/meshcore_tab.dart';
import 'widgets/meshcore_tab_icon.dart';
import 'widgets/sdr_tab_icon.dart';
import 'widgets/tab_visibility.dart';
import 'widgets/map_tab.dart';
import 'widgets/satellite_tab.dart';
import 'widgets/sdr_tab.dart';
import 'widgets/timeline_tab.dart';
import 'widgets/timeline_tab_icon.dart';
import 'timeline/timeline_service.dart';
import 'widgets/mail_tab.dart';
import 'widgets/terminal_tab.dart';
import 'widgets/contacts_tab.dart';
import 'widgets/bbs_tab.dart';
import 'widgets/torrent_tab.dart';
import 'widgets/packets_tab.dart';
import 'dialogs/update_dialog.dart';
import 'widgets/debug_tab.dart';

void main(List<String> args) {
  var startupComplete = false;

  // Run the whole app inside a guarded zone so uncaught (including async)
  // errors are captured and written to the cross-platform on-disk crash log,
  // even on platforms or failure paths where the Debug tab is never shown.
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
        installWindowsKeyEventWorkaround();
      }
      runApp(const _StartupApp());
      await _startApp(args);
      startupComplete = true;
    },
    (Object error, StackTrace stack) {
      CrashLogger.instance.logError('Uncaught error', error, stack);
      _forwardErrorToDebugTab('Uncaught error: $error');
      if (!startupComplete) {
        runApp(_StartupFailureApp(message: error.toString()));
      }
    },
  );
}

class _StartupApp extends StatelessWidget {
  const _StartupApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.dark,
      ),
      themeMode: ThemeMode.system,
      home: const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image(
                image: AssetImage('assets/images/AppIcon.png'),
                width: 56,
                height: 56,
              ),
              SizedBox(height: 20),
              Text('Handi-Talky Commander'),
              SizedBox(height: 20),
              CircularProgressIndicator(),
            ],
          ),
        ),
      ),
    );
  }
}

class _StartupFailureApp extends StatelessWidget {
  const _StartupFailureApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.red,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.red,
        brightness: Brightness.dark,
      ),
      themeMode: ThemeMode.system,
      home: Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 56),
                  const SizedBox(height: 20),
                  Text(
                    'Handi-Talky Commander could not start',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Quit and reopen the app. If the problem continues, include the message below in a support request.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  SelectableText(message, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Readable replacement for Flutter's default [ErrorWidget] (an opaque gray box
/// in release builds). Shown in place of any widget subtree that throws during
/// build, so the failure is legible instead of a blank gray screen (issue #59).
///
/// Uses self-contained, theme-independent colors and only primitive widgets so
/// it renders even when the failure occurs above the app's theme/Directionality.
class _ReadableErrorWidget extends StatelessWidget {
  const _ReadableErrorWidget({required this.details});

  final FlutterErrorDetails details;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        color: const Color(0xFF2A1416),
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.error_outline, color: Color(0xFFFF8A80), size: 26),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Something went wrong drawing this screen',
                      style: TextStyle(
                        color: Color(0xFFFFFFFF),
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                details.exceptionAsString(),
                style: const TextStyle(
                  color: Color(0xFFFFD3CF),
                  fontSize: 12.5,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'This error was written to the crash log. Please report it with '
                'the log file attached.',
                style: TextStyle(color: Color(0xFFC7B3B3), fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Application entry point, executed inside the guarded zone set up by [main].
Future<void> _startApp(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  // Recover settings/data orphaned by the Windows CompanyName rename
  // (com.example -> com.meshcentral). Must run before anything reads or writes
  // the (new) application-support folder, i.e. before the crash log and the
  // preferences store are opened below. No-op on non-Windows and after the
  // first successful import.
  await SettingsMigration.run();
  unawaited(SherpaModelManager.cleanRetiredModels());

  // Resolve the on-disk crash log as early as possible so any failure during
  // the initialization below is still recorded. Works on every non-web
  // platform (Windows, macOS, Linux, Android, iOS); a no-op on web.
  await CrashLogger.instance.init();

  // Some widgets (e.g. dropdowns showing long serial port names) can
  // legitimately overflow their available width. In those cases it's acceptable
  // to clip rather than treat it as a fatal error, so suppress RenderFlex
  // overflow errors while forwarding all other errors to the default handler
  // and the crash log.
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    if (details.exception.toString().contains('A RenderFlex overflowed')) {
      return;
    }
    CrashLogger.instance.logError(
      'Flutter framework error',
      details.exception,
      details.stack,
    );
    _forwardErrorToDebugTab('${details.exception}');
    originalOnError?.call(details);
  };

  // Replace Flutter's default build-failure placeholder (an opaque gray box in
  // release builds, see issue #59) with a readable panel that shows the error
  // message and points at the crash log, so a failed widget build is
  // self-diagnosing instead of just graying out the screen.
  ErrorWidget.builder = (FlutterErrorDetails details) =>
      _ReadableErrorWidget(details: details);

  // Initialize the DataBroker for cross-component communication
  await DataBroker.initialize();
  if (!kIsWeb) SherpaModelManager.removeRetiredSettings();

  // Load encrypted secrets (e.g. the RepeaterBook token) into the broker and
  // migrate any legacy plaintext copies. Must run before settings are read.
  await DataBroker.loadSecrets();

  // When this is the web build served by the desktop app, device-0 settings are
  // read from and written to the host over the bridge instead of being saved in
  // the browser. Enable this before handlers read any settings.
  if (HostBridge.isHosted) {
    DataBroker.setDevice0RemoteMode(true);
  }

  // Register cross-window serializers so detached windows can rebuild typed
  // values. Must happen before this window becomes a host or a client.
  registerBrokerSerializers();

  // Check if this is a sub-window on desktop platforms. This must run before any
  // handlers are registered: detached windows are thin clients that mirror the
  // main window's data broker over IPC and must not spin up their own handlers,
  // servers or radio connections.
  if (!kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
    try {
      final controller = await WindowController.fromCurrentEngine();
      if (controller.arguments.isNotEmpty) {
        final argument =
            jsonDecode(controller.arguments) as Map<String, dynamic>;
        // Mark this as a child window so tabs don't show "Detach..." option.
        windowService.isChildWindow = true;
        // Become a data-broker client bound to the host (main) window and pull
        // a full snapshot before building the tab so synchronous getValue()
        // calls in initState see the mirrored data.
        await DataBroker.becomeClient(controller.windowId);
        await DataBroker.requestSnapshot();
        // Apply the persisted application language so detached windows match
        // the main window's locale.
        LocaleController.instance.load();
        // Apply the persisted theme so detached windows match the main window.
        ThemeController.instance.load();
        runApp(SubWindowApp(windowController: controller, argument: argument));
        return;
      }
    } catch (e) {
      // Not a sub-window, continue to main app
    }
  }

  // This is the main window: act as the authoritative data-broker host so that
  // detached windows can be served over IPC.
  await DataBroker.becomeHost();

  // Capture background download errors even before the first frame.
  final debugLogHandler = DebugLogHandler();
  debugLogHandler.init();
  DataBroker.addDataHandler('DebugLogHandler', debugLogHandler);

  // Start watching for detached windows closing so the broker stops forwarding
  // to windows whose engines have been destroyed.
  windowService.initHost();

  // Apply the persisted application language (falls back to the OS locale).
  LocaleController.instance.load();
  // Apply the persisted theme mode (falls back to the OS setting).
  ThemeController.instance.load();

  // Ensure the built-in protected APRS routes ("Standard" and "None") always
  // exist before any component reads the APRS route configuration.
  AppSettings.ensureDefaultRoutes();

  // Open the shared SQLite database (host/main process only) and migrate any
  // legacy flat-file history into it before the stores below load. No-op on web
  // and on detached sub-windows (they returned above as broker clients).
  await AppDatabase.open();

  if (!HostBridge.isHosted) {
    final observations = AprsObservationHandler()..init();
    await observations.ready;
    DataBroker.addDataHandler('AprsObservationHandler', observations);
  }

  // Register the frame deduplicator so that duplicate DataFrame events received
  // by multiple radios are collapsed into single UniqueDataFrame events.
  DataBroker.addDataHandler('FrameDeduplicator', FrameDeduplicator());

  // Register the packet store so that captured packets are persisted to disk
  // and replayed on the next launch. Must be initialized before registration so
  // that PacketStoreReady is announced once loading is complete.
  final packetStore = PacketStore();
  await packetStore.init();
  DataBroker.addDataHandler('PacketStore', packetStore);

  // Register the APRS handler so that packets on the "APRS" channel are
  // decoded, authenticated, stored and made available to the APRS tab.
  final aprsHandler = AprsHandler();
  aprsHandler.init();
  await aprsHandler.ready;
  DataBroker.addDataHandler('AprsHandler', aprsHandler);

  // Register the digipeater handler so that, when enabled, APRS frames on the
  // "APRS" channel are conditionally repeated (WIDEn-N New Paradigm plus custom
  // aliases) and the radio is locked to the APRS channel.
  // Skipped on the hosted web build: the desktop host runs the digipeater, so
  // running it here too would repeat every frame twice over the shared radio.
  if (!HostBridge.isHosted) {
    final digipeaterHandler = DigipeaterHandler();
    digipeaterHandler.init();
    DataBroker.addDataHandler('DigipeaterHandler', digipeaterHandler);
  }

  // Register the software beacon handler so that, when an interval is set, the
  // app periodically transmits its own APRS position/status beacon over the
  // selected radio's "APRS" channel and gates it to the Internet (APRS-IS).
  // Skipped on the hosted web build: the desktop host emits the beacon, so a
  // second timer here would double-beacon over the shared radio.
  if (!HostBridge.isHosted) {
    final softwareBeaconHandler = SoftwareBeaconHandler();
    softwareBeaconHandler.init();
    DataBroker.addDataHandler('SoftwareBeaconHandler', softwareBeaconHandler);
  }

  // Register the airplane handler so that, when a Dump1090 server is configured
  // and airplane display is enabled, aircraft are polled and dispatched on the
  // "Airplanes" event for the map tab.
  // Skipped on the hosted web build: the browser cannot reach the (LAN) Dump1090
  // server, so the desktop host polls it and syncs the aircraft over the bridge.
  if (!HostBridge.isHosted) {
    final airplaneHandler = AirplaneHandler();
    airplaneHandler.init();
    DataBroker.addDataHandler('AirplaneHandler', airplaneHandler);
  }

  // Register the satellite handler so that amateur satellites are tracked from
  // cached/seed TLEs, their live positions and upcoming passes published for
  // the satellite tab, and their FM up/downlink offered for the
  // radio. Refreshes TLEs (CelesTrak) and transponders (SatNOGS) in the
  // background, self-gated to respect upstream rate limits.
  final satelliteHandler = SatelliteHandler(mirrorHost: HostBridge.isHosted);
  await satelliteHandler.init();
  DataBroker.addDataHandler('SatelliteHandler', satelliteHandler);

  // Register the software modem handler so that incoming radio audio is decoded
  // into TNC data frames using AFSK 1200, PSK 2400/4800 or G3RUH 9600
  // modulation via the hamlib library, and outgoing packets are encoded to PCM.
  // Skipped on the hosted web build: raw audio is not bridged to the browser,
  // so the host owns all software-modem encode/decode work.
  if (!HostBridge.isHosted) {
    final softwareModem = SoftwareModem();
    softwareModem.init();
    DataBroker.addDataHandler('SoftwareModem', softwareModem);
    if (isDesktop) {
      DataBroker.addDataHandler('SdrFmRouter', SdrFmRouter(softwareModem));
    }

    // Register the Audio Receive Device manager so that user-configured
    // sound-card inputs are captured and decoded (receive-only) through the
    // software modem, with their frames attributed to the device itself or a
    // paired radio. Depends on the software modem, so it is host-only as well.
    final audioRxManager = AudioRxManager(softwareModem);
    audioRxManager.init();
    DataBroker.addDataHandler('AudioRxManager', audioRxManager);
  }

  // Register the comms handler so that audio from radios can be turned into a
  // decoded text history and the comms tab can drive speech-to-text state.
  final commsHandler = CommsHandler();
  commsHandler.init();
  DataBroker.addDataHandler('CommsHandler', commsHandler);
  if (!kIsWeb && defaultTargetPlatform != TargetPlatform.iOS) {
    final morseBeacon = MorseBeaconHandler()..init();
    DataBroker.addDataHandler('MorseBeaconHandler', morseBeacon);
  }

  final fileTransfers = FileTransferHandler();
  await fileTransfers.init();
  DataBroker.addDataHandler('FileTransfers', fileTransfers);

  // Register the morse-key handler so a USB morse key (straight or paddle) can
  // be keyed in real time, rendered to a 700 Hz tone, and sent locally (test)
  // or over the radio as FM Morse (live) from the Comms tab.
  final morseKeyHandler = MorseKeyHandler();
  morseKeyHandler.init();
  DataBroker.addDataHandler('MorseKeyHandler', morseKeyHandler);

  // Register the EchoLink manager so the internet-only EchoLink radio (device
  // 200) can go online, browse the directory, hold a QSO and route its voice
  // through the shared audio player + CommsHandler (record / speech-to-text).
  // No-op on the web (dart:io sockets + native audio are unavailable there).
  final echoLinkManager = EchoLinkManager();
  echoLinkManager.init();
  DataBroker.addDataHandler('EchoLinkManager', echoLinkManager);

  // Register the AllStarLink manager so the internet-only AllStarLink radio
  // (device 202) can go online, place an IAX2 call to a saved node and route
  // its voice through the shared audio player + CommsHandler. No-op on web.
  final allStarManager = AllStarManager();
  allStarManager.init();
  DataBroker.addDataHandler('AllStarManager', allStarManager);

  // Register the AllStarLink node handler so HTCommander can host a node
  // (device 203): bind an inbound IAX2 server, register with AllStarLink and
  // relay audio between a locked radio and linked network peers. No-op on web.
  final allStarNodeHandler = AllStarNodeHandler();
  allStarNodeHandler.init();
  DataBroker.addDataHandler('AllStarNodeHandler', allStarNodeHandler);

  // Register the APRS-IS manager so the internet-only APRS-IS IGate (device
  // 201) can connect to an APRS-IS server, gate RF packets to the internet and
  // internet messages back to RF, and surface received internet packets to the
  // APRS and Map tabs (flagged so they can be filtered out).
  // No-op on the web (dart:io sockets are unavailable there).
  final aprsIsManager = AprsIsManager();
  aprsIsManager.init();
  DataBroker.addDataHandler('AprsIsManager', aprsIsManager);

  // Register the MeshCore manager so a MeshCore companion radio (device 204)
  // can be connected over Bluetooth LE and its direct and group messages shown
  // in the MeshCore tab. Skipped on the hosted web build: the desktop host
  // owns the companion connection.
  if (!HostBridge.isHosted) {
    final meshCoreManager = MeshCoreManager();
    meshCoreManager.init();
    DataBroker.addDataHandler('MeshCoreManager', meshCoreManager);
  }

  // Register the APRS cloud push service (Android/iOS) so that, when the user
  // enables push notifications in Settings, the app registers with
  // aprs.meshcentral.com and receives APRS messages addressed to its station as
  // push notifications - even when the app is closed. A no-op elsewhere.
  AprsCloudService.instance.init();
  DataBroker.addDataHandler('AprsCloudService', AprsCloudService.instance);

  // Register the GPS serial handler so that an external GPS receiver connected
  // to a serial port is read, its NMEA sentences parsed, and a GpsData object
  // dispatched on device 1 for the radio panel and map tab.
  final gpsSerialHandler = GpsSerialHandler();
  gpsSerialHandler.init();
  DataBroker.addDataHandler('GpsSerialHandler', gpsSerialHandler);

  // Register the location handler so that a manually chosen location (License
  // tab) is published as a GpsData fix on device 1, feeding the radio position
  // beacon, APRS-IS range filter and satellite tracker.
  final locationHandler = LocationHandler();
  locationHandler.init();
  DataBroker.addDataHandler('LocationHandler', locationHandler);

  // Load the BBS message board and visitor log shared by the radio BBS and
  // the HTTP BBS. Memory only when there is no database (web).
  await BbsStore.instance.init();

  // Open the BBS file area (a folder of files BBS users can download and
  // upload). The desktop host owns it on the hosted web build.
  if (!HostBridge.isHosted) await BbsFileStore.instance.init();

  // Track BBS sessions and traffic so the BBS tab (also when detached) can
  // follow every session live, whether radio, local terminal or web.
  if (!HostBridge.isHosted) BbsMonitor.instance.init();

  // Register the BBS handler so that the BBS tab can activate a bulletin-board /
  // Winlink server on a radio. It creates per-radio BBS instances on CreateBbs,
  // locks the radio for "BBS" usage, and aggregates station statistics.
  // Skipped on the hosted web build: the desktop host runs the BBS server, so a
  // second instance here would answer inbound connections over the shared radio.
  if (!HostBridge.isHosted) {
    final bbsHandler = BbsHandler();
    bbsHandler.init();
    DataBroker.addDataHandler('BbsHandler', bbsHandler);
  }

  if (!HostBridge.isHosted) {
    final storedChatHistory = StoredChatHistory()..init();
    DataBroker.addDataHandler('StoredChatHistory', storedChatHistory);
    // Indexes the archived Comms, APRS and MeshCore history for the Timeline
    // tab. It loads lazily on the first timeline request.
    final timelineService = TimelineService()..init();
    DataBroker.addDataHandler('TimelineService', timelineService);
  }

  // Register the terminal engine. The Terminal tab (in this or a detached
  // window) and test agents drive it with Terminal* commands. The hosted web
  // build keeps its own, since it runs its terminal against its own radio view.
  final terminalHandler = TerminalHandler();
  terminalHandler.init();
  DataBroker.addDataHandler('TerminalHandler', terminalHandler);

  // Register the torrent handler so that the Torrent tab can share, request and
  // transfer files over a radio locked to the "Torrent" usage. Its store is
  // initialized first so that previously shared files are restored on launch.
  // Skipped on the hosted web build: the desktop host serves torrent requests,
  // so a second instance here would answer them twice over the shared radio.
  if (!HostBridge.isHosted) {
    final torrentStore = TorrentStore();
    await torrentStore.init();
    final torrentHandler = TorrentHandler(store: torrentStore);
    torrentHandler.init();
    DataBroker.addDataHandler('TorrentHandler', torrentHandler);
  }

  // Register the mail store so that Winlink mail is persisted to disk and made
  // available to the mail tab and the Winlink client. Must be initialized
  // before the Winlink client so that mail can be read/written during a sync.
  final mailStore = MailStore();
  await mailStore.initialize();

  // Start the Winlink client so that it listens for WinlinkSync requests from
  // the mail tab (Connect -> Internet / Radio) and runs the B2F protocol. On the
  // hosted web build the desktop host performs all Winlink operations and syncs
  // the resulting mail over the bridge, so no local client is created there;
  // mail mutations and sync requests are forwarded to the host instead.
  if (!HostBridge.isHosted) {
    final winlinkClient = WinlinkClient();
    DataBroker.addDataHandler('WinlinkClient', winlinkClient);
  }

  // Register the AGWPE server handler (desktop only) so that, when enabled in
  // settings, an AGW Packet Engine (AGWPE) TCP server is exposed for external
  // packet applications. It bridges monitoring, UNPROTO and connected-mode
  // sessions to the radio. Not available on web/iOS/Android.
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    final agwpeHandler = AgwpeHandler();
    agwpeHandler.init();
    DataBroker.addDataHandler('AgwpeHandler', agwpeHandler);
    final mailServerHandler = MailServerHandler(mailStore);
    mailServerHandler.init();
    DataBroker.addDataHandler('MailServerHandler', mailServerHandler);
  }

  // Register the web server handler (desktop only) so that, when enabled in
  // settings, the Flutter web UI is served over HTTP. Not available on
  // web/iOS/Android.
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    final webServerHandler = WebServerHandler();
    webServerHandler.init();
    DataBroker.addDataHandler('WebServerHandler', webServerHandler);
  }

  // Register the HTTP BBS handler (desktop only) so that, when enabled in
  // settings, a public web terminal lets anyone connect to the BBS with a
  // callsign. Not available on web/iOS/Android.
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    final webBbsHandler = WebBbsHandler();
    webBbsHandler.init();
    DataBroker.addDataHandler('WebBbsHandler', webBbsHandler);
  }

  // Register the Home Assistant handler (desktop only) so that, when enabled in
  // settings, each connected radio is exposed to Home Assistant over MQTT using
  // auto-discovery for monitoring and control. Not available on web/iOS/Android.
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    final homeAssistantHandler = HomeAssistantHandler();
    homeAssistantHandler.init();
    DataBroker.addDataHandler('HomeAssistantHandler', homeAssistantHandler);
  }

  // Mirror the preferred radio's channel list and incoming APRS messages to the
  // native in-car UI (Android Auto on Android, CarPlay on iOS). No-op elsewhere.
  final carBridge = CarBridge();
  carBridge.init();

  // Initialize the history limiter so that persisted data is pruned at startup,
  // when limits change, and periodically (every 30 min) if new data arrives.
  HistoryLimiter.instance.init();

  // Initialize the desktop self-update service (desktop only) so that users
  // can check for and install application updates from the Help menu.
  await UpdateService.instance.init();

  // Initialize the offline callsign lookup database (opens it if already
  // downloaded). Safe no-op on the web where there is no persistent storage.
  await CallsignLookupService.instance.init();

  // Start the background auto-update scheduler (no-op unless the user enabled
  // "auto-update on WiFi"). Only refreshes over a non-metered connection.
  CallsignLookupService.instance.startAutoUpdateScheduler();

  // Load the offline Winlink packet-gateway directory (opens the cached copy
  // if present and kicks off a throttled background refresh). No-op on web.
  await WinlinkGatewayService.instance.init();

  // Load the bundled offline callsign -> country table into memory. This is a
  // small built-in asset (not a download) so country lookups always work,
  // offline, on every platform.
  await CallsignCountryLookup.instance.init();

  // Restore the saved main window size before the first frame is rendered so
  // the window opens at (or close to) the correct size. The window is visible
  // at launch on all desktop platforms, so this is a best-effort resize.
  await _restoreMainWindowSize();

  // Initialize cross-platform local notifications (main window only) so that
  // messages addressed to this station pop up when the app is backgrounded or
  // its window is unfocused.
  await NotificationService.instance.init();

  // On mobile there is no window-close hook (the desktop path flushes on
  // onWindowClose), so register a lifecycle observer that flushes debounced
  // Comms history when the app is backgrounded. `paused` is the last callback
  // reliably delivered before Android/iOS may reclaim the process, so without
  // this the most recent decoded-text entries are lost on the next launch.
  if (!kIsWeb && !isDesktop) {
    WidgetsBinding.instance.addObserver(_persistenceLifecycleObserver);
  }

  runApp(const HTCommanderApp());
}

/// Flushes debounced on-disk persistence when the app is backgrounded on
/// mobile, where the process can be killed without a clean shutdown.
final _PersistenceLifecycleObserver _persistenceLifecycleObserver =
    _PersistenceLifecycleObserver();

class _PersistenceLifecycleObserver with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      unawaited(
        _flushPersistentStores().catchError((Object error, StackTrace stack) {
          CrashLogger.instance.logError(
            'Failed to flush persistence',
            error,
            stack,
          );
        }),
      );
    }
  }
}

Future<void> _flushPersistentStores() async {
  await Future.wait([
    if (DataBroker.getDataHandler<CommsHandler>('CommsHandler')
        case final handler?)
      handler.flush(),
    if (DataBroker.getDataHandler<MailStore>('MailStore') case final store?)
      store.flush(),
  ]);
}

/// Best-effort forward of an error string into the Debug tab log. The broker may
/// not be initialized yet during very early startup, so failures are ignored;
/// the crash log file remains the authoritative record.
void _forwardErrorToDebugTab(String message) {
  try {
    DataBrokerClient().logError(message);
  } catch (_) {
    // Broker not ready (or unavailable); the on-disk crash log still captured it.
  }
}

/// Minimum main window size. Shared between the native minimum and the
/// restored-size clamp so a persisted tiny size can never shrink the window
/// below what the UI supports.
const Size _kMinMainWindowSize = Size(550, 600);

/// Restores the persisted main window width/height before the first frame so
/// the window opens at the right size without a visible resize. No-op on the
/// web and on the first run (when no size has been saved yet), leaving the
/// native default size in place.
Future<void> _restoreMainWindowSize() async {
  if (!isDesktop) return;

  // macOS is intentionally excluded: restoring the size after launch caused a
  // visible resize (the window opened at the native size and then jumped), so
  // no startup window-size change is applied on macOS.
  if (Platform.isMacOS) return;

  await windowManager.ensureInitialized();

  final width = DataBroker.getValue<double>(0, 'MainWindowWidth', 0) ?? 0;
  final height = DataBroker.getValue<double>(0, 'MainWindowHeight', 0) ?? 0;
  final hasSaved =
      width >= _kMinMainWindowSize.width &&
      height >= _kMinMainWindowSize.height;

  final windowOptions = WindowOptions(
    size: hasSaved ? Size(width, height) : null,
    minimumSize: _kMinMainWindowSize,
  );
  await windowManager.waitUntilReadyToShow(windowOptions);
}

bool get _serialGpsSupported =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux);

const double _narrowDialogBreakpoint = 700;

EdgeInsets _responsiveDialogInsetPadding(BuildContext context) {
  final screenWidth = MediaQuery.sizeOf(context).width;
  final isNarrow = screenWidth < _narrowDialogBreakpoint;
  return EdgeInsets.symmetric(
    horizontal: isNarrow ? 8 : 40,
    vertical: isNarrow ? 12 : 24,
  );
}

Widget _wrapWithResponsiveDialogTheme(BuildContext context, Widget? child) {
  final themed = Theme.of(context).copyWith(
    dialogTheme: Theme.of(context).dialogTheme.copyWith(
      insetPadding: _responsiveDialogInsetPadding(context),
    ),
  );
  return Theme(data: themed, child: child ?? const SizedBox.shrink());
}

/// Builds the application [ThemeData] for the given [brightness]. Shared by
/// every `MaterialApp` so the light and dark themes stay consistent.
ThemeData _buildAppTheme(Brightness brightness) {
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.blue,
      brightness: brightness,
    ),
    useMaterial3: true,
  );
}

/// Sub-window application for detached tabs
class SubWindowApp extends StatefulWidget {
  final WindowController windowController;
  final Map<String, dynamic> argument;

  const SubWindowApp({
    super.key,
    required this.windowController,
    required this.argument,
  });

  @override
  State<SubWindowApp> createState() => _SubWindowAppState();
}

class _SubWindowAppState extends State<SubWindowApp> with WindowListener {
  static const _windowsCloseChannel = MethodChannel(
    'htcommander/detached_window',
  );

  late final String tabTitle;
  late final Widget tabContent;

  bool get _usesWindowsCloseChannel => !kIsWeb && Platform.isWindows;

  @override
  void initState() {
    super.initState();
    final windowType = widget.argument['window'] as String? ?? '';

    switch (windowType) {
      case 'comms':
        tabTitle = 'Communications';
        tabContent = const CommsTab();
      case 'audio':
        tabTitle = 'Audio';
        tabContent = const AudioTab();
      case 'aprs':
        tabTitle = 'APRS';
        tabContent = const AprsTab();
      case 'meshcore':
        tabTitle = 'MeshCore';
        tabContent = const MeshCoreTab();
      case 'sdr':
        tabTitle = 'SDR';
        tabContent = const DetachedSdrTab();
      case 'map':
        tabTitle = 'Map';
        tabContent = const MapTab();
      case 'timeline':
        tabTitle = 'Timeline';
        tabContent = const TimelineTab();
      case 'satellite':
        tabTitle = 'Satellite';
        tabContent = const SatelliteTab();
      case 'mail':
        tabTitle = 'Mail';
        tabContent = const MailTab();
      case 'terminal':
        tabTitle = 'Terminal';
        tabContent = const TerminalTab();
      case 'contacts':
        tabTitle = 'Contacts';
        tabContent = const ContactsTab();
      case 'bbs':
        tabTitle = 'BBS';
        tabContent = const BbsTab();
      case 'torrent':
        tabTitle = 'Torrent';
        tabContent = const TorrentTab();
      case 'packets':
        tabTitle = 'Packets';
        tabContent = const PacketsTab();
      case 'debug':
        tabTitle = 'Debug';
        tabContent = const DebugTab();
      default:
        tabTitle = 'Unknown';
        tabContent = Center(child: Text('Unknown window type: $windowType'));
    }

    _configureWindow();
  }

  Future<void> _configureWindow() async {
    try {
      if (_usesWindowsCloseChannel) {
        _windowsCloseChannel.setMethodCallHandler((call) async {
          if (call.method != 'closeRequested') {
            throw MissingPluginException(
              'Unknown window method ${call.method}',
            );
          }
          await onWindowClose();
        });
        await _windowsCloseChannel.invokeMethod<void>('preventClose');
        return;
      }
      await windowManager.ensureInitialized();
      await windowManager.setTitle('Handi-Talkie Commander - $tabTitle');
      await windowManager.setMinimumSize(const Size(550, 600));
      // Intercept the close so we can cleanly detach from the host's data
      // broker BEFORE this window's engine is torn down. Skipping this lets the
      // host invoke a method channel on a destroyed engine, crashing the app.
      await windowManager.setPreventClose(true);
      windowManager.addListener(this);
    } catch (e) {
      debugPrint('SubWindow: unable to configure detached window: $e');
    }
  }

  @override
  Future<void> onWindowClose() async {
    // Finish hand-offs (e.g. returning the SDR session to the main window)
    // while still connected to the host's broker.
    for (final handler in List.of(windowService.closeHandlers)) {
      try {
        await handler();
      } catch (e) {
        debugPrint('SubWindow: error in close handler: $e');
      }
    }
    // Announce the close to the host so it stops forwarding broker dispatches
    // to this window, then tear the window down.
    try {
      await DataBroker.shutdownClient();
    } catch (e) {
      debugPrint('SubWindow: error detaching from host: $e');
    }
    try {
      if (_usesWindowsCloseChannel) {
        await _windowsCloseChannel.invokeMethod<void>('close');
        return;
      }
      windowManager.removeListener(this);
      await windowManager.setPreventClose(false);
      if (!kIsWeb && Platform.isMacOS) {
        // On macOS, window_manager's destroy() calls NSApp.terminate(), which
        // quits the whole app, not just this detached window. close() runs
        // performClose on this engine's own window instead, which now goes
        // through because prevent-close was just cleared.
        await windowManager.close();
      } else {
        await windowManager.destroy();
      }
    } catch (e) {
      debugPrint('SubWindow: error closing window: $e');
    }
  }

  @override
  void dispose() {
    if (_usesWindowsCloseChannel) {
      _windowsCloseChannel.setMethodCallHandler(null);
    } else {
      windowManager.removeListener(this);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale?>(
      valueListenable: LocaleController.instance.locale,
      builder: (context, locale, _) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: ThemeController.instance.themeMode,
          builder: (context, themeMode, _) {
            return MaterialApp(
              title: 'Handi-Talkie Commander - $tabTitle',
              debugShowCheckedModeBanner: false,
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              localeListResolutionCallback:
                  LocaleController.localeListResolutionCallback,
              builder: (context, child) =>
                  _wrapWithResponsiveDialogTheme(context, child),
              theme: _buildAppTheme(Brightness.light),
              darkTheme: _buildAppTheme(Brightness.dark),
              themeMode: themeMode,
              home: Scaffold(body: tabContent),
            );
          },
        );
      },
    );
  }
}

class HTCommanderApp extends StatelessWidget {
  const HTCommanderApp({super.key});

  /// Shared observer that clears focus whenever a route is pushed, preventing
  /// the keyboard from re-appearing when a dialog is dismissed.
  static final NavigatorObserver _unfocusOnPushObserver =
      _UnfocusOnPushObserver();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale?>(
      valueListenable: LocaleController.instance.locale,
      builder: (context, locale, _) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: ThemeController.instance.themeMode,
          builder: (context, themeMode, _) {
            return MaterialApp(
              onGenerateTitle: (context) =>
                  AppLocalizations.of(context).appTitle,
              debugShowCheckedModeBanner: false,
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              localeListResolutionCallback:
                  LocaleController.localeListResolutionCallback,
              navigatorObservers: [_unfocusOnPushObserver],
              builder: (context, child) =>
                  _wrapWithResponsiveDialogTheme(context, child),
              theme: _buildAppTheme(Brightness.light),
              darkTheme: _buildAppTheme(Brightness.dark),
              themeMode: themeMode,
              home: const MainForm(),
            );
          },
        );
      },
    );
  }
}

/// Clears the keyboard focus whenever a new route (such as a dialog) is pushed.
///
/// Flutter's default behavior restores focus to the previously focused widget
/// when a modal route is popped. Combined with the keep-alive tabs, that caused
/// the soft keyboard to reappear on the main form's text inputs every time a
/// dialog was closed — even when a tab with no text input was showing. By
/// dropping focus at push time there is no remembered node to restore, so the
/// three message inputs only receive focus when explicitly requested. A dialog
/// that sets `autofocus` on its own fields is unaffected, because that focus is
/// requested after the route is pushed.
class _UnfocusOnPushObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    FocusManager.instance.primaryFocus?.unfocus();
    super.didPush(route, previousRoute);
  }
}

// ============================================================================
// Unified Menu Definition
// ============================================================================

/// Represents a menu item that can be rendered as both native macOS menu
/// and Flutter in-app menu.
sealed class AppMenuItem {
  const AppMenuItem();
}

class AppMenuAction extends AppMenuItem {
  final String label;
  final VoidCallback? onPressed;
  final MenuSerializableShortcut? shortcut;
  final bool checked;
  final bool hideOnMacOS;

  const AppMenuAction({
    required this.label,
    this.onPressed,
    this.shortcut,
    this.checked = false,
    this.hideOnMacOS = false,
  });
}

class AppMenuDivider extends AppMenuItem {
  final bool hideOnMacOS;
  const AppMenuDivider({this.hideOnMacOS = false});
}

class AppSubmenu extends AppMenuItem {
  final String label;
  final String? macOSLabel;
  final List<AppMenuItem> children;

  /// When false the submenu is shown grayed out and cannot be opened (used to
  /// disable e.g. the whole Audio menu for radios that don't support it).
  final bool enabled;

  const AppSubmenu({
    required this.label,
    this.macOSLabel,
    required this.children,
    this.enabled = true,
  });
}

// ============================================================================
// Main Form
// ============================================================================

class MainForm extends StatefulWidget {
  const MainForm({super.key});

  @override
  State<MainForm> createState() => _MainFormState();
}

class _MainFormState extends State<MainForm>
    with TickerProviderStateMixin, WindowListener {
  late TabController _tabController;

  /// Index of the currently-shown tab, published so each tab can learn whether
  /// it is on-screen (via [TabVisibility]) and skip work while hidden. Updated
  /// only when the index actually changes, so it doesn't churn during swipes.
  final ValueNotifier<int> _visibleTabIndex = ValueNotifier<int>(0);
  final ScrollController _tabListScrollController = ScrollController();
  late List<_TabInfo> _currentTabs;
  bool _radioVisible = true;
  bool _showTabNames = true;
  // Whether the tab navigation is shown. Only togglable while
  // in compact mode; always shown when not in compact mode.
  bool _tabsVisible = true;
  bool _compactTabsOnRight = false;
  bool _showAllChannels = false;
  // Whether channel tiles show the frequency under the name. Toggled from the
  // View menu to declutter the channel grid. Disabled by default.
  bool _showChannelFrequency = false;
  // Default status bar visibility: off on mobile (Android/iOS), on elsewhere.
  static bool get _defaultShowStatusBar =>
      kIsWeb || !(Platform.isAndroid || Platform.isIOS);
  // Whether the bottom status bar is shown. Toggled from the View menu.
  // Defaults on for desktop/web, off on mobile (Android/iOS).
  bool _showStatusBar = _defaultShowStatusBar;
  // Whether the app checks for updates in the background (on start and when the
  // menu item is toggled on). Enabled by default.
  bool _checkForUpdatesEnabled = true;
  // Set once the main window has begun closing/destroying. Guards against
  // querying window_manager (isMaximized/getSize/...) from late resize/state
  // events GTK fires during teardown: on Linux the native view is already gone
  // by then, so the query would call gtk_window_is_maximized(NULL) and SIGSEGV.
  // See https://github.com/Ylianst/HTCommander/issues/68.
  bool _isClosing = false;
  late List<_TabInfo> _orderedTabs;
  Set<String> _hiddenTabs = {};
  // When false, the Satellite tab is hidden and satellite tracking is off.
  bool _satelliteSupport = false;
  bool _meshCoreSupport = false;
  bool _sdrSupport = false;
  SdrReceiver? _sdrReceiver;
  SdrRadioController? _sdrRadioController;
  // Set while a detached window owns the SDR session; empty while it opens.
  String? _sdrWindowId;
  StreamSubscription<String>? _childClosedSub;
  final _sdrTabKey = GlobalKey<SdrTabState>();
  bool _isCompactMode = false;
  // A saved tab label that wasn't available at startup (e.g. "Radio", which
  // only exists in compact mode). Selected once the tab set is rebuilt.
  String? _pendingRestoreTab;
  String _statusText = '';
  int _batteryPercentage =
      -1; // Battery percentage of the currently displayed radio (-1 = unknown)
  bool _dualWatchEnabled =
      false; // Dual-watch state of the currently displayed radio
  bool _scanEnabled = false; // Scan state of the currently displayed radio
  bool _audioEnabled =
      false; // Audio path state of the currently displayed radio
  bool _gpsEnabled =
      false; // GPS enabled state of the currently displayed radio
  String _softwareModemMode = 'none'; // Current software modem mode
  bool _softwareModemFec = true; // FX.25 FEC on transmit (software modem)
  bool _hostAudioEnabled = false; // Hosted web: play the host's mirrored audio
  bool _xaraWide = false; // XARA FM bandwidth: wide (true) or narrow
  bool _vardeFmWide = false; // VardeFM bandwidth: wide (true) or narrow
  bool _data2gFmWide = false; // Data2G FM bandwidth cap: WIDE (true) or NARROW
  String _aprsModemMode = 'none'; // APRS modem mode (off or AFSK 1200)
  bool _aprsModemFec = true; // FX.25 FEC on transmit (APRS modem)
  int _regionCount =
      0; // Number of regions offered by the currently displayed radio
  // True once every channel of the currently displayed radio has been read
  // back. Channel export/import/RepeaterBook are gated on this.
  bool _allChannelsLoaded = false;
  // Whether the currently displayed radio has a built-in FM broadcast receiver.
  bool _supportRadio = false;
  int _currRegion = 0; // Current region index of the currently displayed radio
  // Last time the "transmit stalled" warning was shown, to avoid repeating it
  // for every queued frame while the channel stays busy.
  DateTime? _lastTransmitStalledWarning;
  // Whether the currently displayed radio is locked for a usage (e.g. a torrent
  // transfer or satellite pass). Region programming is blocked while locked.
  bool _radioLocked = false;
  // Names of the regions offered by the currently displayed radio, indexed by
  // region id. Entries may be null until the radio reports the name.
  List<String?> _regionNames = const [];

  // DataBroker client for subscriptions
  final DataBrokerClient _broker = DataBrokerClient();

  // Starting device ID for radios (each connected radio gets 100, 101, 102, etc.)
  // ignore: unused_field
  static const int startingDeviceId = 100;

  // Connected radios tracking (list of device IDs)
  List<int> _connectedRadioIds = [];

  // Radio connection dialog state: whether it is open, and the in-flight radio
  // scan (shared so reopening the dialog does not start a second scan).
  bool _connectDialogOpen = false;
  bool _webRadioConnecting = false;
  Future<RadioScanOutcome>? _radioScan;
  final List<CompatibleDevice> _radioScanFound = <CompatibleDevice>[];
  final Set<void Function(CompatibleDevice)> _radioScanListeners =
      <void Function(CompatibleDevice)>{};

  // Hosted web build: the host's radios (each {deviceId, name}) and which one is
  // bridged, so the browser can show the current radio and offer a switcher.
  List<Map<String, dynamic>> _hostRadioList = const [];
  int _hostSelectedRadioId = -1;

  // Whether the internet-only EchoLink radio (device 200) is available. It is
  // deliberately kept out of `ConnectedRadios` so the data tabs never target
  // it, but it can still be selected as the displayed radio.
  bool _echoLinkAvailable = false;

  // Whether EchoLink is currently online (connected as a radio: logged into the
  // directory server). Unlike `_echoLinkAvailable` (which only means EchoLink is
  // configured and offered in the connection dialog), this drives whether
  // EchoLink appears in the radio switcher and can be disconnected, mirroring a
  // Bluetooth radio's connected state.
  bool _echoLinkOnline = false;

  // True when EchoLink is currently shown only because it was auto-selected as
  // a fallback (no physical radio). Lets a real radio take over when it later
  // connects, while an explicit user choice of EchoLink is preserved.
  bool _echoLinkAutoSelected = false;

  // Whether the internet-only AllStarLink radio (device 202) is available (at
  // least one node configured). Kept out of `ConnectedRadios` like EchoLink.
  bool _allStarAvailable = false;

  // Whether AllStarLink is currently online (its IAX2 transport is open),
  // driving whether it appears in the radio switcher and can be disconnected.
  bool _allStarOnline = false;

  // True when AllStarLink is shown only because it was auto-selected as a
  // fallback; a real radio takes over when it connects.
  bool _allStarAutoSelected = false;

  bool _sdrOnline = false;
  bool _sdrAutoSelected = false;

  // Current radio panel device ID (the radio being displayed/controlled)
  int _currentRadioDeviceId = -1;

  // Menu state from DataBroker
  String _callSign = '';
  int _stationId = 0;
  bool _allowTransmit =
      false; // Tab visibility (Winlink/Mail, Terminal, BBS, Torrent)
  bool _winlinkPasswordSet =
      false; // Winlink/Mail tab visibility (requires a password)
  bool _repeaterBookTokenSet =
      false; // "RepeaterBook..." menu item visibility (requires a valid token)

  // Width threshold for compact mode (Radio becomes a tab instead of side panel)
  static const double compactWidthThreshold = 800;
  static const double hideStatusBarHeightThreshold = 400;

  // Set to true to force built-in menus even on macOS (for debugging)
  bool _forceBuiltInMenus = false;

  // Computed property: should we show built-in menus?
  bool get _showBuiltInMenus {
    if (_forceBuiltInMenus) return true;
    // On macOS, use native menus (don't show built-in)
    // On web, Platform is unavailable so always show built-in menus
    if (!kIsWeb && Platform.isMacOS) return false;
    return true;
  }

  static const List<_TabInfo> _defaultTabs = [
    _TabInfo('Radio', 'assets/images/Radio.png', Icons.radio),
    _TabInfo('Comms', 'assets/images/tabs/voice.png', Icons.mic),
    _TabInfo('Audio', 'assets/images/tabs/audio.png', Icons.volume_up),
    _TabInfo('APRS', 'assets/images/tabs/aprs.png', Icons.people),
    _TabInfo('MeshCore', null, Icons.hub),
    _TabInfo('Map', 'assets/images/tabs/map.png', Icons.public),
    _TabInfo('Timeline', null, Icons.view_timeline),
    _TabInfo(
      'Satellite',
      'assets/images/tabs/satellite.png',
      Icons.satellite_alt,
    ),
    _TabInfo('SDR', null, Icons.graphic_eq),
    _TabInfo('Mail', 'assets/images/tabs/email.png', Icons.mail),
    _TabInfo('Terminal', 'assets/images/tabs/terminal.png', Icons.terminal),
    _TabInfo('Contacts', 'assets/images/tabs/contacts.png', Icons.contacts),
    _TabInfo('BBS', 'assets/images/tabs/bbs.png', Icons.forum),
    _TabInfo('Torrent', 'assets/images/tabs/torrent.png', Icons.swap_horiz),
    _TabInfo('Packets', 'assets/images/tabs/packets.png', Icons.search),
    _TabInfo('Debug', 'assets/images/tabs/debug.png', Icons.info),
  ];

  static final _tabsByLabel = {for (final tab in _defaultTabs) tab.label: tab};

  static List<_TabInfo> _resolveTabOrder(Iterable<String> labels) => {
    ...labels.map((label) => _tabsByLabel[label]).nonNulls,
    ..._defaultTabs,
  }.toList();

  // Tabs that are only useful when the application is allowed to transmit.
  // These are hidden entirely when the "AllowTransmit" setting is disabled.
  static const Set<String> _transmitOnlyTabs = {
    'Mail', // Winlink
    'Terminal',
    'BBS',
    'Torrent',
  };

  bool _isTabAvailable(_TabInfo tab) {
    // The web build talks to the radio over the BLE control channel only; there
    // is no audio channel. The Audio tab is still shown (restricted to the
    // Radio volume/squelch controls), but the "BBS" and "Torrent" tabs are
    // hidden on the web. The "Comms" tab is kept but restricted to "Chat" mode
    // (control-channel data only).
    final label = tab.label;
    if (kIsWeb && (label == 'BBS' || label == 'Torrent')) return false;
    if (!_allowTransmit && _transmitOnlyTabs.contains(label)) return false;
    return switch (label) {
      'Radio' => _isCompactMode,
      'Mail' => _winlinkPasswordSet,
      'Satellite' => _satelliteSupport,
      'MeshCore' => _meshCoreSupport,
      'SDR' => isDesktop && _sdrSupport,
      // The history lives in the local SQLite archive, unavailable on web.
      'Timeline' => !kIsWeb,
      _ => true,
    };
  }

  /// Returns the tabs for the current mode, filtering out user-hidden tabs.
  List<_TabInfo> _getVisibleTabs() {
    final all = _orderedTabs.where(_isTabAvailable).toList();
    if (_hiddenTabs.isEmpty) return all;
    final visible = all.where((t) => !_hiddenTabs.contains(t.label)).toList();
    // Always show at least one tab.
    return visible.isEmpty ? all : visible;
  }

  @override
  void initState() {
    super.initState();

    // Load settings from DataBroker
    _loadSettingsFromBroker();
    _sdrRadioController = SdrRadioController(
      () => _sdr,
      isActive: () => _sdrWindowId == null,
    );

    // Subscribe to settings changes
    _broker.subscribeMultiple(
      deviceId: 0,
      names: [
        'CallSign',
        'StationId',
        'AllowTransmit',
        'WinlinkPassword',
        HostBridge.hostCredentialsValue,
        'CheckForUpdates',
        'ShowAllChannels',
        'ShowChannelFrequency',
        'ShowStatusBar',
        'ShowRadio',
        'CompactTabsOnRight',
        'ShowTabNames',
        'SatelliteSupport',
        'MeshCoreSupport',
        'SdrSupport',
      ],
      callback: _onSettingsChanged,
    );

    // Subscribe to connected radios list from device 1
    _broker.subscribe(
      deviceId: 1,
      name: 'ConnectedRadios',
      callback: _onConnectedRadiosChanged,
    );

    // Hosted web build: the host's radio list (name + selection) drives the
    // current radio name and the radio switcher.
    _broker.subscribe(
      deviceId: 1,
      name: 'HostRadioList',
      callback: _onHostRadioListChanged,
    );

    // Subscribe to EchoLink availability (device 1) so it can be offered as a
    // selectable radio in the radio panel switcher.
    _broker.subscribe(
      deviceId: 1,
      name: 'EchoLinkAvailable',
      callback: _onEchoLinkAvailableChanged,
    );
    // Seed the current EchoLink availability: the manager may have published it
    // (retained) during startup before this subscription was registered.
    // Availability only controls whether EchoLink is offered in the connection
    // dialog; the switcher/selection follow the online state seeded below.
    _echoLinkAvailable =
        _broker.getValue<bool>(1, 'EchoLinkAvailable', false) ?? false;

    // Subscribe to EchoLink's own connection state (device 200). Going online
    // makes EchoLink behave like a connected radio: it appears in the switcher
    // and can be disconnected from the menu.
    _broker.subscribe(
      deviceId: echoLinkDeviceId,
      name: 'State',
      callback: _onEchoLinkStateChanged,
    );
    _echoLinkOnline = _isEchoLinkOnlineState(
      _broker.getValue<String>(echoLinkDeviceId, 'State'),
    );
    if (_echoLinkOnline) {
      _maybeAutoSelectEchoLink();
    }

    // AllStarLink availability (device 1) + connection state (device 202),
    // mirroring EchoLink so it can be offered and selected as a radio.
    _broker.subscribe(
      deviceId: 1,
      name: 'AllStarAvailable',
      callback: _onAllStarAvailableChanged,
    );
    _allStarAvailable =
        _broker.getValue<bool>(1, 'AllStarAvailable', false) ?? false;
    _broker.subscribe(
      deviceId: allStarDeviceId,
      name: 'State',
      callback: _onAllStarStateChanged,
    );
    _allStarOnline = _isAllStarOnlineState(
      _broker.getValue<String>(allStarDeviceId, 'State'),
    );
    if (_allStarOnline) {
      _maybeAutoSelectAllStar();
    }

    _broker.subscribe(
      deviceId: sdrRadioDeviceId,
      name: 'State',
      callback: _onSdrStateChanged,
    );
    _sdrOnline = _isAllStarOnlineState(
      _broker.getValue<String>(sdrRadioDeviceId, 'State'),
    );
    if (_sdrOnline) _maybeAutoSelectSdr();

    // Subscribe to RadioConnect request (from RadioPanelControl)
    _broker.subscribe(
      deviceId: 1,
      name: 'RadioConnect',
      callback: _onRadioConnectRequested,
    );

    // Subscribe to SetPreferredRadio command (from menus, the radio panel
    // context menu or external DataBroker clients) to switch the active radio.
    _broker.subscribe(
      deviceId: 1,
      name: 'SetPreferredRadio',
      callback: _onSetPreferredRadioRequested,
    );

    // Subscribe to RequestSelectTab so other tabs (e.g. the Map's station
    // context menu) can bring a tab to the front by label.
    _broker.subscribe(
      deviceId: 0,
      name: 'RequestSelectTab',
      callback: _onRequestSelectTab,
    );

    // Tapping a message notification opens its APRS or MeshCore conversation.
    // Registered after RequestSelectTab so a tap that launched the app (held
    // by the service until now) is handled by this window.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) NotificationService.instance.onTap = _onNotificationTap;
    });

    // Subscribe to BatteryAsPercentage from all radio devices
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'BatteryAsPercentage',
      callback: _onBatteryPercentageChanged,
    );

    // Subscribe to Settings changes from all radio devices (for dual-watch/scan state)
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Settings',
      callback: _onRadioSettingsChanged,
    );

    // Subscribe to AudioState changes from all radio devices (audio path on/off)
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'AudioState',
      callback: _onAudioStateChanged,
    );

    // Subscribe to GpsEnabled changes from all radio devices (GPS on/off)
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'GpsEnabled',
      callback: _onGpsEnabledChanged,
    );

    // Subscribe to Info changes from all radio devices (region count)
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Info',
      callback: _onRadioInfoChanged,
    );

    // Subscribe to HtStatus changes from all radio devices (current region)
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'HtStatus',
      callback: _onHtStatusChanged,
    );

    // Warn the user when a radio was given a data frame but never keyed up.
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'TransmitStalled',
      callback: _onTransmitStalled,
    );

    // Subscribe to RegionNames changes from all radio devices (region names)
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'RegionNames',
      callback: _onRegionNamesChanged,
    );

    // Subscribe to LockState changes so the Regions > Storage item is disabled
    // while the radio is locked for a usage.
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'LockState',
      callback: _onLockStateChanged,
    );

    // Subscribe to AllChannelsLoaded so the channel export/import/RepeaterBook
    // items only appear once every channel has been read from the radio.
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'AllChannelsLoaded',
      callback: _onAllChannelsLoadedChanged,
    );

    // Subscribe to software modem mode changes
    _broker.subscribe(
      deviceId: 0,
      name: 'SoftwareModemMode',
      callback: _onSoftwareModemModeChanged,
    );
    // Load initial value
    _softwareModemMode = normalizeModemSetting(
      _broker.getValue<String>(0, 'SoftwareModemMode', 'none') ?? 'none',
    ).toLowerCase();

    // Subscribe to software modem FX.25 FEC changes
    _broker.subscribe(
      deviceId: 0,
      name: 'SoftwareModemFec',
      callback: _onSoftwareModemFecChanged,
    );
    // Load initial value
    _softwareModemFec =
        _broker.getValue<bool>(0, 'SoftwareModemFec', true) ?? true;

    _broker.subscribe(
      deviceId: 0,
      name: 'XaraWide',
      callback: _onXaraWideChanged,
    );
    _xaraWide = _broker.getValue<bool>(0, 'XaraWide', false) ?? false;

    _broker.subscribe(
      deviceId: 0,
      name: 'VardeFmWide',
      callback: _onVardeFmWideChanged,
    );
    _vardeFmWide = _broker.getValue<bool>(0, 'VardeFmWide', false) ?? false;

    _broker.subscribe(
      deviceId: 0,
      name: 'Data2gFmWide',
      callback: _onData2gFmWideChanged,
    );
    _data2gFmWide = _broker.getValue<bool>(0, 'Data2gFmWide', false) ?? false;

    // Subscribe to the independent APRS modem mode / FEC changes
    _broker.subscribe(
      deviceId: 0,
      name: 'AprsSoftwareModemMode',
      callback: _onAprsModemModeChanged,
    );
    _aprsModemMode = normalizeModemSetting(
      _broker.getValue<String>(0, 'AprsSoftwareModemMode', 'none') ?? 'none',
    ).toLowerCase();
    _broker.subscribe(
      deviceId: 0,
      name: 'AprsSoftwareModemFec',
      callback: _onAprsModemFecChanged,
    );
    _aprsModemFec =
        _broker.getValue<bool>(0, 'AprsSoftwareModemFec', true) ?? true;

    // A detached SDR window saves its connection address through this window.
    _broker.subscribe(
      deviceId: 1,
      name: sdrSaveConnectionTargetName,
      callback: (_, _, data) {
        final target = SdrConnectionPreferences.decode(data);
        if (target != null) unawaited(SdrConnectionPreferences.save(target));
      },
    );
    _broker.subscribe(
      deviceId: 1,
      name: sdrFmSaveChannels,
      callback: (_, _, data) {
        if (decodeSdrFmSettings(data) == null) {
          _broker.logError('SDR: Invalid FM channel save request.');
          return;
        }
        _broker.dispatch(deviceId: 0, name: sdrFmChannelsKey, data: data);
      },
    );
    _broker.subscribe(
      deviceId: 1,
      name: sdrFmSaveSelectedChannel,
      callback: (_, _, data) {
        if (data != null && data is! int) {
          _broker.logError('SDR: Invalid selected FM channel save request.');
          return;
        }
        _broker.dispatch(
          deviceId: 0,
          name: sdrFmSelectedChannelKey,
          data: data,
        );
      },
    );
    _childClosedSub = windowService.childClosed.listen((windowId) {
      if (windowId == _sdrWindowId) _resumeSdr();
    });

    // Initialize tabs with saved index
    _currentTabs = _getVisibleTabs();
    final savedTabName =
        DataBroker.getValue<String>(0, 'SelectedTabName', '') ?? '';
    int initialIndex = 0;
    if (savedTabName.isNotEmpty) {
      final idx = _currentTabs.indexWhere((t) => t.label == savedTabName);
      if (idx >= 0) {
        initialIndex = idx;
      } else {
        // The saved tab isn't available yet (e.g. "Radio" only exists in
        // compact mode, which isn't determined until first layout). Remember
        // it so it can be selected once the tab set is rebuilt.
        _pendingRestoreTab = savedTabName;
      }
    } else {
      // Backward compatibility: fall back to the legacy saved index.
      final savedTabIndex =
          DataBroker.getValue<int>(0, 'SelectedTabIndex', 0) ?? 0;
      initialIndex = savedTabIndex.clamp(0, _currentTabs.length - 1);
    }
    _tabController = TabController(
      length: _currentTabs.length,
      vsync: this,
      initialIndex: initialIndex,
    );

    // Listen for tab changes to save
    _tabController.addListener(_onTabChanged);
    _visibleTabIndex.value = initialIndex;

    _initWindowManager();
    _updateWindowTitle();

    // Check for updates in the background shortly after startup (throttled to
    // once a day). Deferred to after the first frame so a dialog can be shown.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scheduleStartupTipsAndUpdates();
      if (mounted && isDesktop && _sdrSupport) {
        unawaited(_autoConnectSdr());
      }
      if (mounted) {
        // On the HTCommander-hosted web build, connect to the host's shared
        // radio over the WebSocket bridge. Standalone web Bluetooth needs a
        // user gesture to open the picker, so only auto-reconnect on native.
        if (HostBridge.isHosted) {
          unawaited(_connectHostRadioIfHosted());
        } else if (!kIsWeb) {
          unawaited(_autoReconnectRadios());
        }
      }
    });
  }

  Future<void> _autoConnectSdr() async {
    final target = await SdrConnectionPreferences.load();
    if (!mounted ||
        !_sdrSupport ||
        _isClosing ||
        _sdrWindowId != null ||
        target == null ||
        !target.autoConnect) {
      return;
    }
    final receiver = _sdr;
    await receiver.connect(target.source, receiver.settings);
  }

  SdrReceiver get _sdr {
    final receiver = _sdrReceiver ??= SdrReceiver();
    unawaited(receiver.loadFmChannels());
    _sdrRadioController?.bind(receiver);
    return receiver;
  }

  /// Hands the SDR session to a new detached SDR window. rtl_tcp accepts one
  /// client and a USB dongle one process, so this window disconnects and the
  /// detached window reconnects with the same source and settings.
  Future<void> _detachSdr() async {
    if (_sdrWindowId != null) return;
    setState(() => _sdrWindowId = '');
    // Publishes the saved address for the detached window's connect dialog.
    await SdrConnectionPreferences.load();
    final receiver = _sdr;
    publishSdrSession(sdrSessionOf(receiver));
    receiver.disconnect();
    DataBroker.getDataHandler<SdrFmRouter>('SdrFmRouter')?.setDetached(true);
    String? windowId;
    try {
      windowId = (await windowService.createWindow('sdr'))?.windowId;
    } catch (e) {
      debugPrint('SDR: could not open a detached window: $e');
    }
    if (!mounted || _sdrWindowId != '') return;
    if (windowId == null ||
        !windowService.childWindows.any((w) => w.windowId == windowId)) {
      _resumeSdr();
      return;
    }
    _sdrWindowId = windowId;
  }

  /// Takes the session back after the detached SDR window closed.
  void _resumeSdr() {
    if (_sdrWindowId == null || !mounted) return;
    setState(() => _sdrWindowId = null);
    DataBroker.getDataHandler<SdrFmRouter>('SdrFmRouter')?.setDetached(false);
    if (_isClosing) return;
    unawaited(
      resumeSdrSession(_sdr, readSdrSession(), allowConnect: _sdrSupport),
    );
  }

  /// Whether a Winlink password is set. The hosted web UI never receives the
  /// host's credentials, only which ones are configured.
  bool _readWinlinkPasswordSet() =>
      HostBridge.isCredentialSet('WinlinkPassword');

  /// Load settings from DataBroker (device 0).
  void _loadSettingsFromBroker() {
    _callSign = DataBroker.getValue<String>(0, 'CallSign', '') ?? '';
    _stationId = DataBroker.getValue<int>(0, 'StationId', 0) ?? 0;
    _allowTransmit =
        (DataBroker.getValue<int>(0, 'AllowTransmit', 0) ?? 0) == 1;
    _winlinkPasswordSet = _readWinlinkPasswordSet();
    _repeaterBookTokenSet = _isValidRepeaterBookToken(
      DataBroker.getValue<String>(0, 'RepeaterBookToken', '') ?? '',
    );
    _satelliteSupport =
        (DataBroker.getValue<int>(0, 'SatelliteSupport', 0) ?? 0) == 1;
    _meshCoreSupport =
        (DataBroker.getValue<int>(0, 'MeshCoreSupport', 0) ?? 0) == 1;
    _sdrSupport = DataBroker.getValue<int>(0, 'SdrSupport', 0) == 1;
    _showTabNames = (DataBroker.getValue<int>(0, 'ShowTabNames', 1) ?? 1) == 1;
    _radioVisible = (DataBroker.getValue<int>(0, 'ShowRadio', 1) ?? 1) == 1;
    _compactTabsOnRight =
        (DataBroker.getValue<int>(0, 'CompactTabsOnRight', 0) ?? 0) == 1;
    _showAllChannels =
        (DataBroker.getValue<int>(0, 'ShowAllChannels', 0) ?? 0) == 1;
    _showChannelFrequency =
        (DataBroker.getValue<int>(0, 'ShowChannelFrequency', 0) ?? 0) == 1;
    _showStatusBar =
        (DataBroker.getValue<int>(
              0,
              'ShowStatusBar',
              _defaultShowStatusBar ? 1 : 0,
            ) ??
            (_defaultShowStatusBar ? 1 : 0)) ==
        1;
    _checkForUpdatesEnabled =
        (DataBroker.getValue<int>(0, 'CheckForUpdates', 1) ?? 1) == 1;
    final hiddenTabsStr =
        DataBroker.getValue<String>(0, 'HiddenTabs', '') ?? '';
    _hiddenTabs = hiddenTabsStr.isEmpty ? {} : hiddenTabsStr.split(',').toSet();
    final tabOrder = DataBroker.getValue<String>(0, 'TabOrder', '') ?? '';
    _orderedTabs = _resolveTabOrder(tabOrder.split(','));
  }

  /// RepeaterBook personal API tokens are issued with an `rbuapp_` prefix. This
  /// is a lightweight sanity check so the "RepeaterBook..." menu item only
  /// appears once a plausibly valid token has been entered in Settings.
  static bool _isValidRepeaterBookToken(String token) {
    const prefix = 'rbuapp_';
    final t = token.trim();
    return t.toLowerCase().startsWith(prefix) && t.length > prefix.length;
  }

  /// On the HTCommander-hosted web build, establish the persistent session to
  /// the host over the WebSocket bridge. The session keeps itself open (and
  /// reconnects if the socket drops) and relays the host's radio state, so no
  /// polling / retry loop is needed here.
  Future<void> _connectHostRadioIfHosted() async {
    try {
      await BluetoothService().connectToHostRadio();
    } catch (e) {
      _broker.logError('Host radio connect failed: $e');
    }
  }

  /// Silently reconnect to the radios that were connected when the app last
  /// closed. Scans for compatible radios and connects to any whose MAC address
  /// is in the persisted "previously connected" list, without showing any
  /// dialogs. The stored list is only changed by explicit connect/disconnect,
  /// so closing the app (or a radio going out of range) leaves it intact.
  Future<void> _autoReconnectRadios() async {
    final bluetoothService = BluetoothService();
    final knownMacs = bluetoothService.previouslyConnectedRadioMacs().toSet();
    if (knownMacs.isEmpty) return;

    // Silently probe Bluetooth; bail without warnings if it is unavailable.
    bool bluetoothAvailable;
    try {
      bluetoothAvailable = await BluetoothService.checkBluetooth();
    } catch (_) {
      return;
    }
    if (!bluetoothAvailable) return;

    List<DiscoveredDevice> allDevices;
    try {
      allDevices = await bluetoothService.findCompatibleDevices(
        timeout: const Duration(seconds: 5),
      );
    } catch (e) {
      _broker.logError('Auto-reconnect scan failed: $e');
      return;
    }
    if (allDevices.isEmpty) return;

    // Skip radios that are already connected.
    final connectedMacs = <String>{};
    for (final radioId in _connectedRadioIds) {
      final mac = DataBroker.getValue<String>(radioId, 'MacAddress', '');
      if (mac != null && mac.isNotEmpty) connectedMacs.add(mac.toUpperCase());
    }

    final devicesToReconnect = allDevices.where((d) {
      final mac = d.id.toUpperCase();
      return knownMacs.contains(mac) && !connectedMacs.contains(mac);
    }).toList();
    if (devicesToReconnect.isEmpty) return;

    // Reuse the stored friendly names so reconnected radios keep their labels.
    final compatibleDevices = _applyStoredFriendlyNames(devicesToReconnect);
    for (final device in compatibleDevices) {
      _broker.logInfo('Auto-reconnecting to ${device.name}...');
      try {
        await bluetoothService.connectToRadio(device.mac, device.name);
      } catch (e) {
        _broker.logError('Auto-reconnect to ${device.name} failed: $e');
      }
    }
  }

  /// Handle settings changes from DataBroker.
  void _onSettingsChanged(int deviceId, String name, Object? data) {
    setState(() {
      switch (name) {
        case 'CallSign':
          _callSign = data as String? ?? '';
          _updateWindowTitle();
          break;
        case 'StationId':
          _stationId = data as int? ?? 0;
          _updateWindowTitle();
          break;
        case 'AllowTransmit':
          _allowTransmit = (data as int?) == 1;
          _rebuildTabList();
          break;
        case 'WinlinkPassword':
        case HostBridge.hostCredentialsValue:
          _winlinkPasswordSet = _readWinlinkPasswordSet();
          _rebuildTabList();
          break;
        case 'ShowAllChannels':
          _showAllChannels = (data as int?) == 1;
          break;
        case 'ShowChannelFrequency':
          _showChannelFrequency = (data as int?) == 1;
          break;
        case 'ShowStatusBar':
          _showStatusBar = (data as int?) == 1;
          break;
        case 'ShowRadio':
          _radioVisible = (data as int?) == 1;
          break;
        case 'CompactTabsOnRight':
          _compactTabsOnRight = (data as int?) == 1;
          break;
        case 'ShowTabNames':
          _showTabNames = (data as int?) != 0;
          break;
        case 'CheckForUpdates':
          _checkForUpdatesEnabled = (data as int?) == 1;
          break;
        case 'SatelliteSupport':
          _satelliteSupport = (data as int?) == 1;
          _rebuildTabList();
          break;
        case 'MeshCoreSupport':
          _meshCoreSupport = (data as int?) == 1;
          _rebuildTabList();
          break;
        case 'SdrSupport':
          _sdrSupport = (data as int?) == 1;
          if (!_sdrSupport) _sdrReceiver?.disconnect();
          _rebuildTabList();
          break;
      }
    });
  }

  /// Handle connected radios list changes.
  void _onConnectedRadiosChanged(int deviceId, String name, Object? data) {
    if (data == null) {
      setState(() {
        _connectedRadioIds = [];
      });
      return;
    }

    // Extract device IDs from the connected radios list (de-duplicated - the
    // broker list can contain repeated entries for the same radio).
    if (data is List) {
      final ids = <int>[];
      for (final radio in data) {
        if (radio is Map && radio['DeviceId'] != null) {
          final id = radio['DeviceId'] as int;
          if (!ids.contains(id)) ids.add(id);
        }
      }
      final previousPreferred = _currentRadioDeviceId;
      setState(() {
        _connectedRadioIds = ids;
        // If we have no current radio selected and radios are connected, select the first
        if (_currentRadioDeviceId < 0 && ids.isNotEmpty) {
          _currentRadioDeviceId = ids.first;
          // Load battery percentage for the newly selected radio
          _loadBatteryForCurrentRadio();
          _loadSettingsForCurrentRadio();
        }
        // A physical radio connecting takes over from an auto-selected EchoLink
        // fallback (but not from an explicit EchoLink choice).
        else if (_currentRadioDeviceId == echoLinkDeviceId &&
            _echoLinkAutoSelected &&
            ids.isNotEmpty) {
          _echoLinkAutoSelected = false;
          _currentRadioDeviceId = ids.first;
          _loadBatteryForCurrentRadio();
          _loadSettingsForCurrentRadio();
        }
        // Same for an auto-selected AllStarLink fallback.
        else if (_currentRadioDeviceId == allStarDeviceId &&
            _allStarAutoSelected &&
            ids.isNotEmpty) {
          _allStarAutoSelected = false;
          _currentRadioDeviceId = ids.first;
          _loadBatteryForCurrentRadio();
          _loadSettingsForCurrentRadio();
        } else if (_currentRadioDeviceId == sdrRadioDeviceId &&
            _sdrAutoSelected &&
            ids.isNotEmpty) {
          _sdrAutoSelected = false;
          _currentRadioDeviceId = ids.first;
          _loadBatteryForCurrentRadio();
          _loadSettingsForCurrentRadio();
        }
        // If current radio disconnected, switch to another or reset. EchoLink
        // (device 200) is not part of this list, so leave it selected when it
        // is the current radio.
        if (_currentRadioDeviceId >= 0 &&
            _currentRadioDeviceId != echoLinkDeviceId &&
            _currentRadioDeviceId != allStarDeviceId &&
            _currentRadioDeviceId != sdrRadioDeviceId &&
            !ids.contains(_currentRadioDeviceId)) {
          _currentRadioDeviceId = ids.isNotEmpty
              ? ids.first
              : (_echoLinkOnline
                    ? echoLinkDeviceId
                    : (_allStarOnline
                          ? allStarDeviceId
                          : (_sdrOnline ? sdrRadioDeviceId : -1)));
          if (_currentRadioDeviceId == echoLinkDeviceId) {
            _echoLinkAutoSelected = true;
          }
          if (_currentRadioDeviceId == allStarDeviceId) {
            _allStarAutoSelected = true;
          }
          if (_currentRadioDeviceId == sdrRadioDeviceId) {
            _sdrAutoSelected = true;
          }
          // Load battery percentage for the newly selected radio (or reset)
          _loadBatteryForCurrentRadio();
          _loadSettingsForCurrentRadio();
        }
      });
      // Publish the preferred radio if it changed as a result of the connect /
      // disconnect, so other components stay in sync.
      if (_currentRadioDeviceId != previousPreferred) {
        _broker.dispatch(
          deviceId: 1,
          name: 'SelectedRadioDeviceId',
          data: _currentRadioDeviceId,
        );
      }
    }
  }

  /// Hosted web build: the desktop host's radio list changed. Tracks the radios
  /// and which one is bridged so the File menu can offer a switcher.
  void _onHostRadioListChanged(int deviceId, String name, Object? data) {
    if (!mounted || data is! Map) return;
    final radiosRaw = data['radios'];
    final radios = <Map<String, dynamic>>[];
    if (radiosRaw is List) {
      for (final r in radiosRaw) {
        if (r is Map && r['deviceId'] is int) {
          radios.add(<String, dynamic>{
            'deviceId': r['deviceId'],
            'name': (r['name'] is String && (r['name'] as String).isNotEmpty)
                ? r['name']
                : 'Radio ${r['deviceId']}',
          });
        }
      }
    }
    setState(() {
      _hostRadioList = radios;
      _hostSelectedRadioId = data['selected'] is int ? data['selected'] : -1;
    });
  }

  /// Sets the preferred (active) radio to [radioId] and notifies the rest of the
  /// app via the DataBroker. Ignores unknown radios. This is the single entry
  /// point used by the menus, the radio panel context menu and the
  /// `SetPreferredRadio` DataBroker command.
  void _setPreferredRadio(int radioId) {
    if (radioId == _currentRadioDeviceId) return;
    if (radioId != echoLinkDeviceId &&
        radioId != allStarDeviceId &&
        radioId != sdrRadioDeviceId &&
        !_connectedRadioIds.contains(radioId)) {
      return;
    }
    if (radioId == echoLinkDeviceId && !_echoLinkOnline) return;
    if (radioId == allStarDeviceId && !_allStarOnline) return;
    if (radioId == sdrRadioDeviceId && !_sdrOnline) return;
    setState(() {
      _currentRadioDeviceId = radioId;
      // An explicit choice is never treated as an auto-selection fallback.
      _echoLinkAutoSelected = false;
      _sdrAutoSelected = false;
      _loadBatteryForCurrentRadio();
      _loadSettingsForCurrentRadio();
    });
    // Publish the selected radio device ID so every subscriber updates.
    _broker.dispatch(deviceId: 1, name: 'SelectedRadioDeviceId', data: radioId);
  }

  /// Handle a `SetPreferredRadio` DataBroker command (device 1). The payload is
  /// the target radio device ID (int).
  void _onSetPreferredRadioRequested(int deviceId, String name, Object? data) {
    if (data is int) {
      _setPreferredRadio(data);
    }
  }

  /// Handle EchoLink availability changes (device 1). Availability only means
  /// EchoLink is configured (callsign + password) and can be offered in the
  /// connection dialog; whether it is shown in the switcher follows its online
  /// state (device-200 `State`). If EchoLink becomes unavailable while it is the
  /// displayed radio, fall back to another radio.
  void _onEchoLinkAvailableChanged(int deviceId, String name, Object? data) {
    final available = data == true;
    if (available == _echoLinkAvailable) return;
    setState(() {
      _echoLinkAvailable = available;
      if (!available && _currentRadioDeviceId == echoLinkDeviceId) {
        _echoLinkAutoSelected = false;
        _currentRadioDeviceId = _connectedRadioIds.isNotEmpty
            ? _connectedRadioIds.first
            : (_allStarOnline
                  ? allStarDeviceId
                  : (_sdrOnline ? sdrRadioDeviceId : -1));
        _broker.dispatch(
          deviceId: 1,
          name: 'SelectedRadioDeviceId',
          data: _currentRadioDeviceId,
        );
      }
    });
  }

  /// Returns true when the EchoLink device-200 `State` means it is online, i.e.
  /// connected as a radio (logged into the directory, possibly in a QSO).
  bool _isEchoLinkOnlineState(String? state) {
    return state == 'Online' || state == 'Connecting' || state == 'Connected';
  }

  /// Handle EchoLink connection-state changes (device 200). Going online makes
  /// EchoLink behave like a radio that just connected: it appears in the
  /// switcher and is auto-selected when nothing else is shown. Going offline
  /// removes it from the switcher and, if it was the displayed radio, falls back
  /// to another connected radio.
  void _onEchoLinkStateChanged(int deviceId, String name, Object? data) {
    final bool online = _isEchoLinkOnlineState(data is String ? data : null);
    if (online == _echoLinkOnline) return;
    setState(() {
      _echoLinkOnline = online;
      if (online) {
        _maybeAutoSelectEchoLink();
      } else if (_currentRadioDeviceId == echoLinkDeviceId) {
        _echoLinkAutoSelected = false;
        _currentRadioDeviceId = _connectedRadioIds.isNotEmpty
            ? _connectedRadioIds.first
            : (_allStarOnline
                  ? allStarDeviceId
                  : (_sdrOnline ? sdrRadioDeviceId : -1));
        _loadBatteryForCurrentRadio();
        _loadSettingsForCurrentRadio();
        _broker.dispatch(
          deviceId: 1,
          name: 'SelectedRadioDeviceId',
          data: _currentRadioDeviceId,
        );
      }
    });
  }

  /// Selects EchoLink as the displayed radio when it is online and nothing else
  /// is connected/selected, so the panel shows it as a connected radio. Marks
  /// the selection as automatic so a real radio can take over when it connects.
  /// Must be called inside setState.
  void _maybeAutoSelectEchoLink() {
    if (!_echoLinkOnline) return;
    if (_connectedRadioIds.isNotEmpty) return;
    if (_currentRadioDeviceId >= 0 &&
        _currentRadioDeviceId != echoLinkDeviceId) {
      return;
    }
    if (_currentRadioDeviceId == echoLinkDeviceId) return;
    _currentRadioDeviceId = echoLinkDeviceId;
    _echoLinkAutoSelected = true;
    _broker.dispatch(
      deviceId: 1,
      name: 'SelectedRadioDeviceId',
      data: echoLinkDeviceId,
    );
  }

  /// Returns true when the AllStarLink device-202 `State` means it is online.
  bool _isAllStarOnlineState(String? state) {
    return state == 'Online' || state == 'Connecting' || state == 'Connected';
  }

  /// Availability changed (device 1): if AllStarLink becomes unavailable while
  /// it is the displayed radio, fall back to another radio.
  void _onAllStarAvailableChanged(int deviceId, String name, Object? data) {
    final available = data == true;
    if (available == _allStarAvailable) return;
    setState(() {
      _allStarAvailable = available;
      if (!available && _currentRadioDeviceId == allStarDeviceId) {
        _allStarAutoSelected = false;
        _currentRadioDeviceId = _connectedRadioIds.isNotEmpty
            ? _connectedRadioIds.first
            : (_echoLinkOnline
                  ? echoLinkDeviceId
                  : (_sdrOnline ? sdrRadioDeviceId : -1));
        _broker.dispatch(
          deviceId: 1,
          name: 'SelectedRadioDeviceId',
          data: _currentRadioDeviceId,
        );
      }
    });
  }

  /// AllStarLink connection-state changed (device 202): mirrors EchoLink.
  void _onAllStarStateChanged(int deviceId, String name, Object? data) {
    final bool online = _isAllStarOnlineState(data is String ? data : null);
    if (online == _allStarOnline) return;
    setState(() {
      _allStarOnline = online;
      if (online) {
        _maybeAutoSelectAllStar();
      } else if (_currentRadioDeviceId == allStarDeviceId) {
        _allStarAutoSelected = false;
        _currentRadioDeviceId = _connectedRadioIds.isNotEmpty
            ? _connectedRadioIds.first
            : (_echoLinkOnline
                  ? echoLinkDeviceId
                  : (_sdrOnline ? sdrRadioDeviceId : -1));
        _loadBatteryForCurrentRadio();
        _loadSettingsForCurrentRadio();
        _broker.dispatch(
          deviceId: 1,
          name: 'SelectedRadioDeviceId',
          data: _currentRadioDeviceId,
        );
      }
    });
  }

  /// Selects AllStarLink as the displayed radio when it is online and nothing
  /// else is connected/selected. Must be called inside setState.
  void _maybeAutoSelectAllStar() {
    if (!_allStarOnline) return;
    if (_connectedRadioIds.isNotEmpty) return;
    if (_currentRadioDeviceId >= 0 &&
        _currentRadioDeviceId != allStarDeviceId) {
      return;
    }
    if (_currentRadioDeviceId == allStarDeviceId) return;
    _currentRadioDeviceId = allStarDeviceId;
    _allStarAutoSelected = true;
    _broker.dispatch(
      deviceId: 1,
      name: 'SelectedRadioDeviceId',
      data: allStarDeviceId,
    );
  }

  void _onSdrStateChanged(int deviceId, String name, Object? data) {
    final online = _isAllStarOnlineState(data is String ? data : null);
    if (online == _sdrOnline) return;
    setState(() {
      _sdrOnline = online;
      if (online) {
        _maybeAutoSelectSdr();
      } else if (_currentRadioDeviceId == sdrRadioDeviceId) {
        _sdrAutoSelected = false;
        _currentRadioDeviceId = _connectedRadioIds.isNotEmpty
            ? _connectedRadioIds.first
            : (_echoLinkOnline
                  ? echoLinkDeviceId
                  : (_allStarOnline ? allStarDeviceId : -1));
        _loadBatteryForCurrentRadio();
        _loadSettingsForCurrentRadio();
        _broker.dispatch(
          deviceId: 1,
          name: 'SelectedRadioDeviceId',
          data: _currentRadioDeviceId,
        );
      }
    });
  }

  void _maybeAutoSelectSdr() {
    if (!_sdrOnline || _connectedRadioIds.isNotEmpty) return;
    if (_currentRadioDeviceId >= 0 &&
        _currentRadioDeviceId != sdrRadioDeviceId) {
      return;
    }
    if (_currentRadioDeviceId == sdrRadioDeviceId) return;
    _currentRadioDeviceId = sdrRadioDeviceId;
    _sdrAutoSelected = true;
    _broker.dispatch(
      deviceId: 1,
      name: 'SelectedRadioDeviceId',
      data: sdrRadioDeviceId,
    );
  }

  /// Handle radio connect request from RadioPanelControl.
  void _onRadioConnectRequested(int deviceId, String name, Object? data) {
    _onConnect();
  }

  /// Handle battery percentage changes from any radio device.
  void _onBatteryPercentageChanged(int deviceId, String name, Object? data) {
    // Only update if this is for the currently displayed radio
    if (deviceId == _currentRadioDeviceId && data is int) {
      setState(() {
        _batteryPercentage = data;
      });
    }
  }

  /// Load battery percentage for the currently selected radio from DataBroker.
  void _loadBatteryForCurrentRadio() {
    if (_currentRadioDeviceId > 0) {
      final battery = DataBroker.getValue<int>(
        _currentRadioDeviceId,
        'BatteryAsPercentage',
      );
      _batteryPercentage = battery ?? -1;
    } else {
      _batteryPercentage = -1;
    }
  }

  /// Handle Settings changes from any radio device (dual-watch / scan state).
  void _onRadioSettingsChanged(int deviceId, String name, Object? data) {
    // Only update if this is for the currently displayed radio
    if (deviceId == _currentRadioDeviceId && data is Map) {
      setState(() {
        _dualWatchEnabled =
            (data['doubleChannel'] as int? ??
                data['double_channel'] as int? ??
                0) !=
            0;
        _scanEnabled = data['scan'] as bool? ?? false;
      });
    }
  }

  /// Handle AudioState changes from any radio device (audio path enabled/disabled).
  void _onAudioStateChanged(int deviceId, String name, Object? data) {
    // Only update if this is for the currently displayed radio
    if (deviceId == _currentRadioDeviceId && data is bool) {
      setState(() {
        _audioEnabled = data;
      });
    }
  }

  /// Handle SoftwareModemMode changes from the DataBroker.
  void _onSoftwareModemModeChanged(int deviceId, String name, Object? data) {
    if (data is String) {
      setState(() {
        _softwareModemMode = normalizeModemSetting(data).toLowerCase();
      });
    }
  }

  /// Handle SoftwareModemFec changes from the DataBroker.
  void _onSoftwareModemFecChanged(int deviceId, String name, Object? data) {
    if (data is bool) {
      setState(() {
        _softwareModemFec = data;
      });
    }
  }

  void _onXaraWideChanged(int deviceId, String name, Object? data) {
    if (data is bool) setState(() => _xaraWide = data);
  }

  void _onVardeFmWideChanged(int deviceId, String name, Object? data) {
    if (data is bool) setState(() => _vardeFmWide = data);
  }

  void _onData2gFmWideChanged(int deviceId, String name, Object? data) {
    if (data is bool) setState(() => _data2gFmWide = data);
  }

  /// Handle APRS modem mode changes from the DataBroker.
  void _onAprsModemModeChanged(int deviceId, String name, Object? data) {
    if (data is String) {
      setState(() {
        _aprsModemMode = normalizeModemSetting(data).toLowerCase();
      });
    }
  }

  /// Handle APRS modem FX.25 FEC changes from the DataBroker.
  void _onAprsModemFecChanged(int deviceId, String name, Object? data) {
    if (data is bool) {
      setState(() {
        _aprsModemFec = data;
      });
    }
  }

  /// Handle GpsEnabled changes from any radio device (GPS enabled/disabled).
  void _onGpsEnabledChanged(int deviceId, String name, Object? data) {
    // Only update if this is for the currently displayed radio
    if (deviceId == _currentRadioDeviceId && data is bool) {
      setState(() {
        _gpsEnabled = data;
      });
    }
  }

  /// Handle Info changes from any radio device (region count).
  void _onRadioInfoChanged(int deviceId, String name, Object? data) {
    if (deviceId == _currentRadioDeviceId && data is Map) {
      final newRegionCount = data['regionCount'] as int? ?? 0;
      final newSupportRadio = data['supportRadio'] as bool? ?? false;
      // Only rebuild when the value the menu actually depends on changes.
      // Info messages can arrive frequently; rebuilding on every one would
      // recreate the (Platform)MenuBar and dismiss any open menu.
      if (newRegionCount != _regionCount || newSupportRadio != _supportRadio) {
        setState(() {
          _regionCount = newRegionCount;
          _supportRadio = newSupportRadio;
        });
      }
    }
  }

  /// Handle HtStatus changes from any radio device (current region).
  void _onHtStatusChanged(int deviceId, String name, Object? data) {
    if (deviceId == _currentRadioDeviceId && data is Map) {
      final newCurrRegion = data['currRegion'] as int? ?? 0;
      // HtStatus updates arrive continuously (they carry RSSI and other live
      // values). Only rebuild when the current region actually changes so an
      // RSSI update doesn't recreate the menu bar and close an open menu.
      if (newCurrRegion != _currRegion) {
        setState(() {
          _currRegion = newCurrRegion;
        });
      }
    }
  }

  /// Handle TransmitStalled from any radio: a data frame was handed to the radio
  /// but it did not start transmitting, most likely because the channel never
  /// appears clear (e.g. squelch set to 0).
  void _onTransmitStalled(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final now = DateTime.now();
    final last = _lastTransmitStalledWarning;
    if (last != null && now.difference(last) < const Duration(seconds: 30)) {
      return;
    }
    _lastTransmitStalledWarning = now;
    final seconds = (data is Map ? data['timeoutSeconds'] as int? : null) ?? 10;
    _broker.logInfo(
      'Radio $deviceId has not transmitted a queued data frame after '
      '${seconds}s, channel may be busy (squelch too low?)',
    );
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context).radioTransmitStalled(seconds),
        ),
        duration: const Duration(seconds: 10),
        showCloseIcon: true,
      ),
    );
  }

  /// Handle RegionNames changes from any radio device. Rebuilds the menu so the
  /// Regions submenu shows the up-to-date names.
  void _onRegionNamesChanged(int deviceId, String name, Object? data) {
    if (deviceId == _currentRadioDeviceId && data is List) {
      setState(() {
        _regionNames = data.map((e) => e is String ? e : null).toList();
      });
    }
  }

  /// Handle LockState changes for the current radio so the Regions > Storage
  /// menu item can be disabled while the radio is locked for a usage.
  void _onLockStateChanged(int deviceId, String name, Object? data) {
    if (deviceId != _currentRadioDeviceId) return;
    final locked = data is Map && (data['isLocked'] as bool? ?? false);
    if (locked != _radioLocked) {
      setState(() => _radioLocked = locked);
    }
  }

  /// Handle AllChannelsLoaded changes for the current radio so the channel
  /// export/import/RepeaterBook menu items appear only once loading finished.
  void _onAllChannelsLoadedChanged(int deviceId, String name, Object? data) {
    if (deviceId != _currentRadioDeviceId) return;
    final loaded = data is bool ? data : false;
    if (loaded != _allChannelsLoaded) {
      setState(() => _allChannelsLoaded = loaded);
    }
  }

  /// Select a region on the currently selected radio (mirrors the C#
  /// regionToolStripMenuItem region item click). Dispatches a Region event
  /// which the radio handles by switching to the requested region.
  void _onSelectRegion(int regionIndex) {
    final deviceId = _currentRadioDeviceId;
    if (deviceId <= 0) return;
    _broker.dispatch(
      deviceId: deviceId,
      name: 'Region',
      data: regionIndex,
      store: false,
    );
  }

  /// Toggle GPS on the currently selected radio (mirrors the C#
  /// gPSEnabledToolStripMenuItem_Click). Dispatches a SetGPS event which the
  /// radio handles by enabling/disabling GPS notifications.
  void _onToggleGps() {
    final deviceId = _currentRadioDeviceId;
    if (deviceId <= 0) return;
    // Persist the user's GPS-enabled preference (device 0) so GPS is
    // automatically enabled when a radio connects. Radios without GPS
    // support silently ignore the enable command.
    _broker.dispatch(
      deviceId: 0,
      name: 'GpsEnabled',
      data: !_gpsEnabled,
      store: true,
    );
    _broker.dispatch(
      deviceId: deviceId,
      name: 'SetGPS',
      data: !_gpsEnabled,
      store: false,
    );
  }

  /// Toggle the audio path on the currently selected radio.
  void _onToggleAudio() {
    final deviceId = _currentRadioDeviceId;
    if (deviceId <= 0) return;
    // Toggle audio state - read the current state from the broker and dispatch
    // the opposite (mirrors the C# audioEnabledToolStripMenuItem_Click).
    final currentlyEnabled =
        DataBroker.getValue<bool>(deviceId, 'AudioState', false) ?? false;
    // Persist the user's audio-enabled preference (device 0) so the audio
    // channel is automatically enabled when a radio connects.
    _broker.dispatch(
      deviceId: 0,
      name: 'AudioEnabled',
      data: !currentlyEnabled,
      store: true,
    );
    _broker.dispatch(
      deviceId: deviceId,
      name: 'SetAudio',
      data: !currentlyEnabled,
      store: false,
    );
  }

  /// Hosted web build: toggles playing the desktop host's mirrored audio in this
  /// browser. Runs from the menu tap (a user gesture) so the browser allows the
  /// audio context to start.
  Future<void> _onToggleHostAudio() async {
    final on = !_hostAudioEnabled;
    await BluetoothService().setHostAudioEnabled(on);
    if (!mounted) return;
    setState(() => _hostAudioEnabled = on);
  }

  /// Dispatches a software-modem control change. On the hosted web build the
  /// software modem runs on the desktop host, so the persisted [setting] is
  /// written (the settings bridge forwards it to the host, which applies and
  /// re-broadcasts it) instead of the local [command] event that only a local
  /// SoftwareModem handler would consume.
  void _dispatchModemControl({
    required String command,
    required String setting,
    required Object? value,
  }) {
    if (HostBridge.isHosted) {
      _broker.dispatch(deviceId: 0, name: setting, data: value, store: true);
    } else {
      _broker.dispatch(deviceId: 0, name: command, data: value, store: false);
    }
  }

  /// Set the software modem mode via the DataBroker.
  void _setSoftwareModemMode(String mode) {
    _dispatchModemControl(
      command: 'SetSoftwareModemMode',
      setting: 'SoftwareModemMode',
      value: mode,
    );
  }

  /// Toggle FX.25 FEC on the software modem via the DataBroker. When disabled,
  /// packets are sent as plain AX.25 (no FEC).
  void _toggleSoftwareModemFec() {
    _dispatchModemControl(
      command: 'SetSoftwareModemFec',
      setting: 'SoftwareModemFec',
      value: !_softwareModemFec,
    );
  }

  /// Select narrow or wide XARA FM via the DataBroker.
  void _setXaraWide(bool wide) {
    _dispatchModemControl(
      command: 'SetXaraWide',
      setting: 'XaraWide',
      value: wide,
    );
  }

  /// Select narrow or wide VardeFM via the DataBroker.
  void _setVardeFmWide(bool wide) {
    _dispatchModemControl(
      command: 'SetVardeFmWide',
      setting: 'VardeFmWide',
      value: wide,
    );
  }

  /// Select the Data2G FM bandwidth cap (NARROW or WIDE) via the DataBroker.
  void _setData2gFmWide(bool wide) {
    _dispatchModemControl(
      command: 'SetData2gFmWide',
      setting: 'Data2gFmWide',
      value: wide,
    );
  }

  /// Set the independent APRS modem mode via the DataBroker.
  void _setAprsModemMode(String mode) {
    _dispatchModemControl(
      command: 'SetAprsSoftwareModemMode',
      setting: 'AprsSoftwareModemMode',
      value: mode,
    );
  }

  /// Toggle FX.25 FEC on the APRS modem via the DataBroker (independent of the
  /// general software modem's FEC setting).
  void _toggleAprsModemFec() {
    _dispatchModemControl(
      command: 'SetAprsSoftwareModemFec',
      setting: 'AprsSoftwareModemFec',
      value: !_aprsModemFec,
    );
  }

  /// Load dual-watch and scan state for the currently selected radio from DataBroker.
  void _loadSettingsForCurrentRadio() {
    _audioEnabled = _currentRadioDeviceId > 0
        ? (DataBroker.getValue<bool>(
                _currentRadioDeviceId,
                'AudioState',
                false,
              ) ??
              false)
        : false;
    _gpsEnabled = _currentRadioDeviceId > 0
        ? (DataBroker.getValue<bool>(
                _currentRadioDeviceId,
                'GpsEnabled',
                false,
              ) ??
              false)
        : false;
    if (_currentRadioDeviceId > 0) {
      final info = DataBroker.getValueDynamic(_currentRadioDeviceId, 'Info');
      _regionCount = (info is Map ? info['regionCount'] as int? : null) ?? 0;
      _supportRadio =
          (info is Map ? info['supportRadio'] as bool? : null) ?? false;
      _allChannelsLoaded =
          (DataBroker.getValueDynamic(
                _currentRadioDeviceId,
                'AllChannelsLoaded',
              )
              as bool?) ??
          false;
      final htStatus = DataBroker.getValueDynamic(
        _currentRadioDeviceId,
        'HtStatus',
      );
      _currRegion =
          (htStatus is Map ? htStatus['currRegion'] as int? : null) ?? 0;
      final lockState = DataBroker.getValueDynamic(
        _currentRadioDeviceId,
        'LockState',
      );
      _radioLocked =
          lockState is Map && (lockState['isLocked'] as bool? ?? false);
    } else {
      _regionCount = 0;
      _supportRadio = false;
      _allChannelsLoaded = false;
      _currRegion = 0;
      _radioLocked = false;
    }
    if (_currentRadioDeviceId > 0) {
      final regionNames = DataBroker.getValueDynamic(
        _currentRadioDeviceId,
        'RegionNames',
      );
      _regionNames = regionNames is List
          ? regionNames.map((e) => e is String ? e : null).toList()
          : const [];
    } else {
      _regionNames = const [];
    }
    if (_currentRadioDeviceId > 0) {
      final settings = DataBroker.getValue<Map<String, dynamic>>(
        _currentRadioDeviceId,
        'Settings',
      );
      if (settings != null) {
        _dualWatchEnabled =
            (settings['doubleChannel'] as int? ??
                settings['double_channel'] as int? ??
                0) !=
            0;
        _scanEnabled = settings['scan'] as bool? ?? false;
        return;
      }
    }
    _dualWatchEnabled = false;
    _scanEnabled = false;
  }

  /// Toggle dual-watch on the currently selected radio.
  void _onToggleDualWatch() {
    if (_currentRadioDeviceId <= 0) return;
    _broker.dispatch(
      deviceId: _currentRadioDeviceId,
      name: 'DualWatch',
      data: !_dualWatchEnabled,
      store: false,
    );
  }

  /// Toggle scan on the currently selected radio.
  void _onToggleScan() {
    if (_currentRadioDeviceId <= 0) return;
    _broker.dispatch(
      deviceId: _currentRadioDeviceId,
      name: 'Scan',
      data: !_scanEnabled,
      store: false,
    );
  }

  /// Export the channels of the currently selected radio to a CSV file.
  ///
  /// Mirrors `exportChannelsToolStripMenuItem_Click` in the C# MainForm: the
  /// user picks a format (native HTCommander CSV or CHIRP CSV) and a
  /// destination file, then all configured channels are written out.
  Future<void> _onExportChannels() async {
    // Read the channels for the radio currently shown in the radio panel.
    final raw = _broker.getValueDynamic(_currentRadioDeviceId, 'Channels');
    final channels = (raw is List)
        ? raw.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList()
        : <Map<String, dynamic>>[];

    // Ask the user which format to export.
    final format = await showDialog<ChannelExportFormat>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Export Channels'),
        children: [
          SimpleDialogOption(
            onPressed: () =>
                Navigator.of(context).pop(ChannelExportFormat.native),
            child: const Text('Native Channel File (CSV)'),
          ),
          SimpleDialogOption(
            onPressed: () =>
                Navigator.of(context).pop(ChannelExportFormat.chirp),
            child: const Text('CHIRP Channel File (CSV)'),
          ),
          // Exports every region and every channel slot to a proprietary JSON
          // file. Only offered when the radio reports regions.
          if (_regionCount > 0)
            SimpleDialogOption(
              onPressed: () =>
                  Navigator.of(context).pop(ChannelExportFormat.allRegions),
              child: const Text('All Regions (HTCommander File)'),
            ),
          // Full radio backup: every region and channel plus all radio settings
          // (paired devices excluded). Only offered when the radio reports
          // regions.
          if (_regionCount > 0)
            SimpleDialogOption(
              onPressed: () =>
                  Navigator.of(context).pop(ChannelExportFormat.fullBackup),
              child: const Text('Full Radio Backup'),
            ),
        ],
      ),
    );
    if (format == null) return; // Cancelled.

    // All-regions export reads every region off the radio; it is not limited to
    // the current region, so it skips the current-region emptiness check.
    if (format == ChannelExportFormat.allRegions) {
      await _exportAllRegions();
      return;
    }

    // A full backup adds all radio settings to the all-regions data.
    if (format == ChannelExportFormat.fullBackup) {
      if (mounted) await _exportFullBackup();
      return;
    }

    // The CSV formats only export the currently displayed region. Require at
    // least one channel with a valid RX frequency before continuing.
    final hasExportable = channels.any(
      (c) => ((c['rxFreq'] ?? c['rx_freq'] ?? 0) as int) > 0,
    );

    if (channels.isEmpty || !hasExportable) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Export Channels'),
          content: const Text('No channels available to export.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final content = format == ChannelExportFormat.native
        ? ChannelExport.exportToNativeFormat(channels)
        : ChannelExport.exportToChirpFormat(channels);

    final defaultFileName = format == ChannelExportFormat.native
        ? 'channels.csv'
        : 'channels_chirp.csv';

    // Web and mobile require the bytes up front (the picker writes the file
    // itself); desktop returns a path that we write to ourselves.
    final needsBytes = kIsWeb || Platform.isAndroid || Platform.isIOS;

    // Show the save dialog and write the file.
    try {
      final outputPath = await FilePicker.saveFile(
        dialogTitle: 'Export Channels',
        fileName: defaultFileName,
        type: needsBytes ? FileType.any : FileType.custom,
        allowedExtensions: needsBytes ? null : const ['csv'],
        bytes: needsBytes ? Uint8List.fromList(utf8.encode(content)) : null,
      );
      if (outputPath == null) return; // Cancelled.

      // On desktop the picker only returns a path, so we still write the file.
      // On web/mobile the bytes were already written by the picker.
      if (!needsBytes) {
        await File(outputPath).writeAsString(content);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Channels exported to $defaultFileName')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error exporting channels: $e')));
    }
  }

  /// Reads every region and channel off the radio and saves them to a
  /// proprietary HTCommander JSON file. Every channel slot is kept (even
  /// unused ones) so the file can later re-program the radio exactly.
  Future<void> _exportAllRegions() async {
    if (_currentRadioDeviceId <= 0 || _regionCount <= 0) return;
    final info = DataBroker.getValueDynamic(_currentRadioDeviceId, 'Info');
    final channelCount =
        (info is Map ? info['channelCount'] as int? : null) ?? 0;
    if (channelCount <= 0) return;

    // Read all regions off the radio (shows a progress dialog while switching
    // through each region).
    final data = await showExportAllRegionsDialog(
      context,
      deviceId: _currentRadioDeviceId,
      regionCount: _regionCount,
      channelCount: channelCount,
    );
    if (data == null || !mounted) return; // Cancelled or failed.

    final content = data.toJsonString();
    const defaultFileName = 'channels_all_regions.json';
    final needsBytes = kIsWeb || Platform.isAndroid || Platform.isIOS;

    try {
      final outputPath = await FilePicker.saveFile(
        dialogTitle: 'Export All Regions',
        fileName: defaultFileName,
        type: needsBytes ? FileType.any : FileType.custom,
        allowedExtensions: needsBytes ? null : const ['json'],
        bytes: needsBytes ? Uint8List.fromList(utf8.encode(content)) : null,
      );
      if (outputPath == null) return; // Cancelled.

      if (!needsBytes) {
        await File(outputPath).writeAsString(content);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('All regions exported to $defaultFileName')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error exporting regions: $e')));
    }
  }

  /// Reads every region/channel off the radio and bundles them with all radio
  /// settings (main settings, BSS/APRS settings and beacon path) into a full
  /// backup JSON file. Paired/trusted Bluetooth devices are intentionally left
  /// out so restoring never touches the radio's pairings.
  Future<void> _exportFullBackup() async {
    final deviceId = _currentRadioDeviceId;
    final l10n = AppLocalizations.of(context);
    final info = _radioBackupInfo(deviceId);
    final settingsRaw = _broker.getValueDynamic(deviceId, 'SettingsRaw');
    if (info == null || settingsRaw is! String) {
      _showRadioBackupMessage(l10n.radioBackupUnavailable);
      return;
    }

    // Kick off a read of the programmable-function (button) table now; the
    // single reply arrives well before the multi-region read below finishes.
    _broker.dispatch(
      deviceId: deviceId,
      name: 'QueryProgFunctions',
      data: null,
      store: false,
    );

    // Read all regions off the radio (shows a progress dialog while switching
    // through each region).
    final regions = await showExportAllRegionsDialog(
      context,
      deviceId: deviceId,
      regionCount: info.regionCount,
      channelCount: info.channelCount,
      requireRegionNames: true,
    );
    if (regions == null || !mounted) return; // Cancelled or failed.

    if (_radioBackupInfo(deviceId) != info) {
      _showRadioBackupMessage(l10n.radioBackupUnavailable);
      return;
    }
    final bss = _broker.getValueDynamic(deviceId, 'BssSettings');
    final aprsPath = _broker.getValueDynamic(deviceId, 'AprsPath');
    final rawPf = _broker.getValueDynamic(deviceId, 'PfTable');
    final pfTable = rawPf is List
        ? rawPf.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList()
        : null;

    final backup = RadioBackupFile(
      regionCount: regions.regionCount,
      channelCount: regions.channelCount,
      regions: regions.regions,
      radioModel: info.model,
      settingsRaw: settingsRaw,
      bssSettings: bss is Map ? bss.cast<String, dynamic>() : null,
      aprsPath: aprsPath is String ? aprsPath : null,
      pfTable: pfTable,
    );
    if (!backup.hasAllChannelSlots) {
      _showRadioBackupMessage(l10n.radioBackupIncomplete);
      return;
    }

    final content = backup.toJsonString();
    const defaultFileName = 'radio_backup.json';
    try {
      final outputPath = await FilePicker.saveFile(
        dialogTitle: l10n.menuRadioBackup,
        fileName: defaultFileName,
        type: FileType.custom,
        allowedExtensions: const ['json'],
        bytes: utf8.encode(content),
      );
      if (kIsWeb) {
        _showRadioBackupMessage(l10n.radioBackupDownloadStarted);
      } else if (outputPath != null) {
        _showRadioBackupMessage(l10n.radioBackupSaved);
      }
    } on Exception catch (e) {
      _broker.logError('Error saving radio backup: $e');
      _showRadioBackupMessage(l10n.radioBackupSaveFailed);
    }
  }

  Future<void> _onRestoreRadio() async {
    final deviceId = _currentRadioDeviceId;
    final l10n = AppLocalizations.of(context);
    if (_radioBackupInfo(deviceId) == null) {
      _showRadioBackupMessage(l10n.radioBackupUnavailable);
      return;
    }
    final String? content;
    try {
      content = await _pickRadioImportFile(l10n.menuRadioRestore);
    } on Exception catch (e) {
      _broker.logError('Error opening radio backup: $e');
      _showRadioBackupMessage(l10n.radioBackupOpenFailed);
      return;
    }
    if (content == null || !mounted) return;
    final backup = RadioBackupFile.tryParse(content);
    if (backup == null) {
      _showRadioBackupMessage(l10n.radioBackupInvalid);
      return;
    }
    await _importFullBackup(backup, deviceId: deviceId);
  }

  Future<String?> _pickRadioImportFile(
    String title, {
    bool allowMalformed = false,
  }) async {
    final result = await FilePicker.pickFiles(
      dialogTitle: title,
      type: FileType.any,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final file = result.files.single;
    final bytes = file.bytes;
    if (bytes != null) {
      return utf8.decode(bytes, allowMalformed: allowMalformed);
    }
    final path = file.path;
    if (!kIsWeb && path != null) return File(path).readAsString();
    throw const FormatException('The picker returned no file data');
  }

  /// Import channels from a CSV file (CHIRP, native HTCommander, or Repeater
  /// Book format) and open the import dialog so the user can assign them to the
  /// radio's channel slots.
  ///
  /// Mirrors `importChannelsToolStripMenuItem_Click` in the C# MainForm.
  Future<void> _onImportChannels() async {
    final messenger = mounted ? ScaffoldMessenger.of(context) : null;
    final deviceId = _currentRadioDeviceId;

    // Read the radio's existing channels (the right column of the dialog).
    final raw = _broker.getValueDynamic(_currentRadioDeviceId, 'Channels');
    final radioChannels = (raw is List)
        ? raw
              .whereType<Map>()
              .map((m) => RadioChannelInfo.fromJson(m.cast<String, dynamic>()))
              .toList()
        : <RadioChannelInfo>[];

    // Pick a CSV file. Request the bytes directly so it works on web and
    // mobile, where a filesystem path may not be available.
    final String? content;
    try {
      content = await _pickRadioImportFile(
        'Import Channels',
        allowMalformed: true,
      );
    } on Exception catch (e) {
      if (mounted) {
        messenger?.showSnackBar(
          SnackBar(content: Text('Could not open the selected file: $e')),
        );
      }
      return;
    }
    if (content == null || !mounted) return;

    // Detect the proprietary formats first. A full radio backup restores both
    // channels and settings; an all-regions file restores channels only. Both
    // program every region at once (after an explicit confirmation) instead of
    // opening the per-region channel assignment dialog.
    final backup = RadioBackupFile.tryParse(content);
    if (backup != null) {
      await _importFullBackup(backup, deviceId: deviceId);
      return;
    }
    final allRegions = AllRegionsFile.tryParse(content);
    if (allRegions != null) {
      await _importAllRegions(allRegions);
      return;
    }

    final importedChannels = ChannelImport.parseChannelsFromCsv(content);
    if (importedChannels.isEmpty) {
      messenger?.showSnackBar(
        const SnackBar(content: Text('No channels found in the selected file')),
      );
      return;
    }

    if (!mounted) return;
    final radioName = _broker.getValue<String>(
      _currentRadioDeviceId,
      'FriendlyName',
      '',
    );
    await showImportChannelsDialog(
      context,
      deviceId: _currentRadioDeviceId,
      radioName: radioName,
      importedChannels: importedChannels,
      radioChannels: radioChannels,
    );
  }

  /// Opens the RepeaterBook dialog. The user needs a personal API token (set on
  /// the Comms tab in Settings). Search results appear on the left and can be
  /// dragged onto the radio's channel slots on the right; nothing is written
  /// until the user confirms.
  Future<void> _onSearchRepeaterBook() async {
    final messenger = mounted ? ScaffoldMessenger.of(context) : null;

    final token = (_broker.getValue<String>(0, 'RepeaterBookToken', '') ?? '')
        .trim();
    if (token.isEmpty) {
      messenger?.showSnackBar(
        SnackBar(
          content: const Text(
            'Set your RepeaterBook API token in Settings → Comms first.',
          ),
          action: SnackBarAction(label: 'Settings', onPressed: _onSettings),
        ),
      );
      return;
    }

    // Current location (for nearest-first sorting): live GPS fix, else the
    // manually configured location from the License tab.
    double? lat;
    double? lon;
    final gps = _broker.getValueDynamic(1, 'GpsData');
    if (gps is GpsData && gps.isFixed) {
      lat = gps.latitude;
      lon = gps.longitude;
    } else if (gps is Map) {
      final g = GpsData.fromJson(gps.cast<String, dynamic>());
      if (g.isFixed) {
        lat = g.latitude;
        lon = g.longitude;
      }
    }
    if (lat == null) {
      final mLat = _broker.getValue<double>(0, 'ManualLatitude', 0.0) ?? 0.0;
      final mLon = _broker.getValue<double>(0, 'ManualLongitude', 0.0) ?? 0.0;
      if (mLat != 0 || mLon != 0) {
        lat = mLat;
        lon = mLon;
      }
    }

    // The radio's current channels (right column). Empty when no radio is
    // connected; the dialog still lets the user browse the search results.
    final raw = _broker.getValueDynamic(_currentRadioDeviceId, 'Channels');
    final radioChannels = (raw is List)
        ? raw
              .whereType<Map>()
              .map((m) => RadioChannelInfo.fromJson(m.cast<String, dynamic>()))
              .toList()
        : <RadioChannelInfo>[];
    final radioName = _broker.getValue<String>(
      _currentRadioDeviceId,
      'FriendlyName',
      '',
    );

    if (!mounted) return;
    await showRepeaterBookDialog(
      context,
      token: token,
      deviceId: _currentRadioDeviceId,
      radioName: radioName,
      radioChannels: radioChannels,
      currentLat: lat,
      currentLon: lon,
    );
  }

  /// Programs every region of the connected radio from a previously exported
  /// all-regions file. Confirms first, since every region is reprogrammed.
  Future<void> _importAllRegions(AllRegionsFile data) async {
    if (_currentRadioDeviceId <= 0 || _regionCount <= 0) return;
    final info = DataBroker.getValueDynamic(_currentRadioDeviceId, 'Info');
    final channelCount =
        (info is Map ? info['channelCount'] as int? : null) ?? 0;
    if (channelCount <= 0) return;

    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import All Regions'),
        content: Text(
          'This will reprogram all $_regionCount regions on the radio, '
          'overwriting every channel. This cannot be undone.\n\n'
          'Do you want to continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reprogram All Regions'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ok = await showImportAllRegionsDialog(
      context,
      deviceId: _currentRadioDeviceId,
      regionCount: _regionCount,
      channelCount: channelCount,
      data: data,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'All regions reprogrammed' : 'Region import cancelled',
        ),
      ),
    );
  }

  ({int model, int regionCount, int channelCount})? _radioBackupInfo(
    int deviceId,
  ) {
    if (!_connectedRadioIds.contains(deviceId)) return null;
    final lock = _broker.getValueDynamic(deviceId, 'LockState');
    if (lock is Map && lock['isLocked'] == true) return null;
    final info = _broker.getValueDynamic(deviceId, 'Info');
    if (info is! Map) return null;
    final vendor = info['vendorId'];
    final product = info['productId'];
    final regions = info['regionCount'];
    final channels = info['channelCount'];
    if (vendor is! int ||
        product is! int ||
        regions is! int ||
        regions <= 0 ||
        channels is! int ||
        channels <= 0) {
      return null;
    }
    return (
      model: (vendor << 16) | product,
      regionCount: regions,
      channelCount: channels,
    );
  }

  void _showRadioBackupMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _importFullBackup(
    RadioBackupFile backup, {
    required int deviceId,
  }) async {
    final l10n = AppLocalizations.of(context);
    final info = _radioBackupInfo(deviceId);
    if (info == null) {
      _showRadioBackupMessage(l10n.radioBackupUnavailable);
      return;
    }
    if (backup.regionCount != info.regionCount ||
        backup.channelCount != info.channelCount ||
        (backup.radioModel != null && backup.radioModel != info.model)) {
      _showRadioBackupMessage(l10n.radioBackupIncompatible);
      return;
    }
    final Uint8List? settings;
    final RadioBssSettings? bss;
    final bssJson = backup.bssSettings;
    try {
      settings = backup.settingsPayload;
      bss = bssJson == null ? null : RadioBssSettings.fromJson(bssJson);
    } on FormatException {
      _showRadioBackupMessage(l10n.radioBackupInvalid);
      return;
    } on TypeError {
      _showRadioBackupMessage(l10n.radioBackupInvalid);
      return;
    }
    if (!backup.hasAllChannelSlots || settings == null) {
      _showRadioBackupMessage(l10n.radioBackupIncomplete);
      return;
    }
    final targetSettings = _broker.getValueDynamic(deviceId, 'SettingsRaw');
    if (targetSettings is! String) {
      _showRadioBackupMessage(l10n.radioBackupUnavailable);
      return;
    }
    if (base64Decode(targetSettings).length != settings.length + 5) {
      _showRadioBackupMessage(l10n.radioBackupIncompatible);
      return;
    }

    final radioName = _radioMenuLabel(deviceId);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.menuRadioRestore),
        content: Text(l10n.radioRestoreConfirm(radioName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.radioRestoreAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    if (_radioBackupInfo(deviceId) != info) {
      _showRadioBackupMessage(l10n.radioBackupUnavailable);
      return;
    }

    final ok = await showImportAllRegionsDialog(
      context,
      deviceId: deviceId,
      regionCount: info.regionCount,
      channelCount: info.channelCount,
      data: backup.toAllRegionsFile(),
    );
    if (!mounted) return;
    if (!ok || _radioBackupInfo(deviceId) != info) {
      _showRadioBackupMessage(l10n.radioRestoreInterrupted);
      return;
    }

    _broker.dispatch(
      deviceId: deviceId,
      name: 'WriteSettings',
      data: settings,
      store: false,
    );
    if (bss != null) {
      _broker.dispatch(
        deviceId: deviceId,
        name: 'SetBssSettings',
        data: bss,
        store: false,
      );
    }

    final aprsPath = backup.aprsPath;
    if (aprsPath != null) {
      _broker.dispatch(
        deviceId: deviceId,
        name: 'SetAprsPath',
        data: aprsPath,
        store: false,
      );
    }

    // Programmable-function (button) table. SET_PF takes one effect byte per
    // slot, in the slot order the table was read.
    final pfTable = backup.pfTable;
    if (pfTable != null && pfTable.isNotEmpty) {
      final effectBytes = <int>[
        for (final slot in pfTable) slot['effectValue'] as int,
      ];
      _broker.dispatch(
        deviceId: deviceId,
        name: 'SetProgFunctions',
        data: Uint8List.fromList(effectBytes),
        store: false,
      );
    }
    _showRadioBackupMessage(l10n.radioRestoreSent);
  }

  /// Called when the connect button is pressed in RadioPanelControl.
  void _onRadioConnect() {
    final state = _currentRadioDeviceId > 0
        ? _broker.getValue<String>(
            _currentRadioDeviceId,
            'State',
            'Disconnected',
          )
        : null;
    if (state == 'Connecting') {
      _onDisconnect();
    } else {
      _onConnect();
    }
  }

  /// Brings the tab with the given [label] to the front, if it is currently
  /// visible. Dispatched via the `RequestSelectTab` event (device 0) so other
  /// tabs can navigate the user to a different tab.
  void _onRequestSelectTab(int deviceId, String name, dynamic data) {
    if (data is! String || data.isEmpty || !mounted) return;
    final idx = _currentTabs.indexWhere((t) => t.label == data);
    if (idx < 0) {
      // Tab isn't present in the current mode yet; remember it so it can be
      // selected once the tab set is rebuilt.
      _pendingRestoreTab = data;
      return;
    }
    if (_tabController.index != idx) _tabController.animateTo(idx);
  }

  /// Brings the main window to the front (desktop) and opens the conversation
  /// the tapped notification belongs to.
  Future<void> _onNotificationTap(String? payload) async {
    if (isDesktop && !_isClosing) {
      try {
        if (await windowManager.isMinimized()) await windowManager.restore();
        await windowManager.show();
        await windowManager.focus();
      } catch (_) {}
    }
    if (!mounted) return;
    routeNotificationTap(payload);
  }

  /// Called when tab selection changes.
  void _onTabChanged() {
    final idx = _tabController.index;
    if (_visibleTabIndex.value != idx) {
      _visibleTabIndex.value = idx;
      // Clear the outgoing tab's focus, but not the incoming tab's focus when
      // the controller notifies again at the end of the animation.
      FocusManager.instance.primaryFocus?.unfocus();
    }

    if (!_tabController.indexIsChanging) {
      // Save the selected tab by label (not index) so the same tab is restored
      // regardless of which tabs are present at startup (e.g. the Radio tab in
      // compact mode or hidden transmit-only tabs shift the indices).
      final label = (idx >= 0 && idx < _currentTabs.length)
          ? _currentTabs[idx].label
          : '';
      _broker.dispatch(deviceId: 0, name: 'SelectedTabName', data: label);
    }
  }

  /// Update the window title based on call sign and station ID.
  Future<void> _updateWindowTitle() async {
    if (!isDesktop) return;

    String title = 'HTCommander';
    if (_callSign.isNotEmpty) {
      if (_stationId == 0) {
        title = 'HTCommander - $_callSign';
      } else {
        title = 'HTCommander - $_callSign-$_stationId';
      }
    }

    await windowManager.setTitle(title);
  }

  Future<void> _initWindowManager() async {
    if (isDesktop) {
      await windowManager.ensureInitialized();
      windowManager.addListener(this);
      // Match the macOS native minimum window size (set in MainMenu.xib).
      await windowManager.setMinimumSize(const Size(550, 600));
      // Intercept close to clean up child windows
      await windowManager.setPreventClose(true);
    }
  }

  @override
  void onWindowClose() async {
    // Persist the final window size before closing so it is restored next launch
    // (also covers platforms where onWindowResized doesn't fire, e.g. Linux).
    // Save while the native view is still alive, then mark the window as closing
    // so late resize/state events don't query a destroyed view during teardown.
    await _saveMainWindowSize();
    _isClosing = true;
    _sdrReceiver?.disconnect();
    // Flush any debounced history writes (e.g. a just-received SSTV image) so
    // they are durably stored before the app terminates. The comms history is
    // written on a short debounce, so without this the most recently received
    // entries would be lost when the window is destroyed below.
    try {
      await _flushPersistentStores();
    } catch (e) {
      debugPrint('Main: error flushing comms history on close: $e');
    }
    // Close all child windows before closing main window
    await windowService.closeAllChildren();
    await windowManager.destroy();
  }

  @override
  void onWindowResized() {
    // Fired when the user finishes resizing the window (macOS/Windows). GTK also
    // fires this during teardown on Linux; skip once closing so we don't query a
    // destroyed native window (see _isClosing).
    if (_isClosing) return;
    _saveMainWindowSize();
  }

  @override
  void onWindowFocus() {
    NotificationService.instance.setWindowFocused(true);
  }

  @override
  void onWindowBlur() {
    NotificationService.instance.setWindowFocused(false);
  }

  @override
  void onWindowMinimize() {
    NotificationService.instance.setWindowFocused(false);
  }

  @override
  void onWindowRestore() {
    NotificationService.instance.setWindowFocused(true);
  }

  /// Persists the current main window size so it can be restored on the next
  /// launch. Skipped while maximized/minimized/fullscreen so the restored size
  /// is always a sensible "normal" window size. Best-effort: failures are
  /// ignored.
  Future<void> _saveMainWindowSize() async {
    if (!isDesktop) return;
    // macOS never restores the size on startup, so there is nothing to save.
    if (Platform.isMacOS) return;
    // Don't touch window_manager once teardown has begun: on Linux the native
    // view may already be destroyed, making isMaximized()/getSize() crash.
    if (_isClosing) return;
    try {
      if (await windowManager.isMaximized() ||
          await windowManager.isMinimized() ||
          await windowManager.isFullScreen()) {
        return;
      }
      final size = await windowManager.getSize();
      if (size.width < _kMinMainWindowSize.width ||
          size.height < _kMinMainWindowSize.height) {
        return;
      }
      DataBroker.dispatch(
        deviceId: 0,
        name: 'MainWindowWidth',
        data: size.width,
      );
      DataBroker.dispatch(
        deviceId: 0,
        name: 'MainWindowHeight',
        data: size.height,
      );
    } catch (_) {
      // Ignore: persisting the window size is best-effort.
    }
  }

  /// Exits the application (File -> Exit). On desktop this closes child windows
  /// and destroys the main window; elsewhere it falls back to popping the route.
  void _onExit() async {
    if (isDesktop) {
      // Save size while the native view is still alive, then guard against late
      // teardown events before destroying the window.
      await _saveMainWindowSize();
      _isClosing = true;
      await windowService.closeAllChildren();
      await windowManager.destroy();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    unawaited(_childClosedSub?.cancel());
    _sdrRadioController?.dispose();
    _sdrReceiver?.dispose();
    _broker.dispose();
    NotificationService.instance.onTap = null;
    if (isDesktop) {
      windowManager.removeListener(this);
    }
    _tabController.dispose();
    _tabListScrollController.dispose();
    _visibleTabIndex.dispose();
    super.dispose();
  }

  void _toggleTabsVisible() {
    setState(() {
      _tabsVisible = !_tabsVisible;
    });
  }

  void _updateCompactMode(bool isCompact) {
    if (!mounted || _isCompactMode == isCompact) return;
    setState(() {
      _isCompactMode = isCompact;
      _rebuildTabList(restorePending: true);
    });
  }

  // ============================================================================
  // Unified Menu Definition - Single source of truth for all menus
  // ============================================================================

  /// Whether we have at least one connected radio.
  bool get _hasConnectedRadio => _connectedRadioIds.isNotEmpty;

  bool get _usesWebRadioPicker => kIsWeb && !HostBridge.isHosted;

  bool get _canBackupRadio =>
      _allChannelsLoaded && _radioBackupInfo(_currentRadioDeviceId) != null;

  /// Whether the Disconnect menu action is available. True when a physical radio
  /// is connected, or when EchoLink is the displayed radio and online. Kept
  /// separate from [_hasConnectedRadio] so radio-only menu items stay gated on
  /// physical radios only.
  bool get _canDisconnect =>
      _hasConnectedRadio ||
      (_isEchoLink && _echoLinkOnline) ||
      (_isAllStar && _allStarOnline) ||
      (_isSdr && _sdrOnline);

  /// Whether the currently displayed radio is the internet-only EchoLink
  /// radio, which does not support physical-radio features (dual-watch, scan,
  /// GPS, trusted devices, buttons, channel import/export, audio modems).
  bool get _isEchoLink => _currentRadioDeviceId == echoLinkDeviceId;

  /// Whether the currently displayed radio is the internet-only AllStarLink
  /// radio, which likewise does not support physical-radio features.
  bool get _isAllStar => _currentRadioDeviceId == allStarDeviceId;

  bool get _isSdr => _currentRadioDeviceId == sdrRadioDeviceId;

  /// Whether GPS serial port is configured.
  bool get _hasGpsConfigured {
    if (!_serialGpsSupported) return false;
    final gpsPort =
        DataBroker.getValue<String>(0, 'GpsSerialPort', 'None') ?? 'None';
    return gpsPort.isNotEmpty && gpsPort != 'None';
  }

  /// Resolves a display label for a radio [deviceId] from the `ConnectedRadios`
  /// list (device 1), preferring the friendly name (e.g. "UV-PRO") and falling
  /// back to "Radio $deviceId" when none is available.
  String _radioMenuLabel(int deviceId) {
    // EchoLink (device 200) is not part of `ConnectedRadios`, but is offered in
    // the switcher as a selectable radio when available.
    if (deviceId == echoLinkDeviceId) return 'EchoLink';
    if (deviceId == allStarDeviceId) return 'AllStarLink';
    if (deviceId == sdrRadioDeviceId) return 'SDR';
    final radios = DataBroker.getValueDynamic(1, 'ConnectedRadios', null);
    if (radios is List) {
      for (final radio in radios) {
        if (radio is Map && radio['DeviceId'] == deviceId) {
          final name = radio['FriendlyName'];
          if (name is String && name.isNotEmpty) return name;
        }
      }
    }
    return 'Radio $deviceId';
  }

  /// Returns the list of radios the user can switch between: every physically
  /// connected radio plus EchoLink (device 200) when it is available. EchoLink
  /// is appended last so physical radios keep their natural order.
  List<int> _selectableRadioIds() {
    final ids = <int>[..._connectedRadioIds];
    if (_echoLinkOnline && !ids.contains(echoLinkDeviceId)) {
      ids.add(echoLinkDeviceId);
    }
    if (_allStarOnline && !ids.contains(allStarDeviceId)) {
      ids.add(allStarDeviceId);
    }
    if (_sdrOnline && !ids.contains(sdrRadioDeviceId)) {
      ids.add(sdrRadioDeviceId);
    }
    return ids;
  }

  /// Builds the items for the Radio > Regions submenu (mirrors the C#
  /// regionToolStripMenuItem_DropDownOpening logic). One checkable item per
  /// region the radio reports; the currently active region shows a checkmark.
  /// A separator and a "Rename..." item at the bottom open the rename dialog.
  List<AppMenuItem> _buildRegionMenuItems() {
    if (!_hasConnectedRadio || _regionCount <= 0) {
      return const [AppMenuAction(label: 'No Regions', onPressed: null)];
    }
    return [
      ...List<AppMenuItem>.generate(
        _regionCount,
        (i) => AppMenuAction(
          label: _regionLabel(i),
          checked: i == _currRegion,
          onPressed: () => _onSelectRegion(i),
        ),
      ),
      const AppMenuDivider(),
      AppMenuAction(label: 'Rename...', onPressed: _onRenameRegions),
      AppMenuAction(
        label: 'Storage...',
        onPressed: _radioLocked ? null : _onRegionStorage,
      ),
    ];
  }

  /// Returns the display label for region [index]: the radio-reported name when
  /// available, otherwise a generic "Region N" fallback.
  String _regionLabel(int index) {
    final name = index < _regionNames.length ? _regionNames[index] : null;
    if (name != null && name.isNotEmpty) return name;
    return 'Region ${index + 1}';
  }

  /// Opens the Rename Regions dialog for the currently selected radio.
  void _onRenameRegions() {
    if (_currentRadioDeviceId <= 0 || _regionCount <= 0) return;
    showRenameRegionsDialog(
      context,
      deviceId: _currentRadioDeviceId,
      regionCount: _regionCount,
    );
  }

  /// Opens the Region Storage dialog for the currently selected radio, letting
  /// the user park entire regions in local storage and swap them back in.
  void _onRegionStorage() {
    if (_currentRadioDeviceId <= 0 || _regionCount <= 0) return;
    if (_radioLocked) return;
    final info = DataBroker.getValueDynamic(_currentRadioDeviceId, 'Info');
    final channelCount =
        (info is Map ? info['channelCount'] as int? : null) ?? 0;
    if (channelCount <= 0) return;
    final radioName = _broker.getValue<String>(
      _currentRadioDeviceId,
      'FriendlyName',
      '',
    );
    showRegionStorageDialog(
      context,
      deviceId: _currentRadioDeviceId,
      radioName: radioName,
      regionCount: _regionCount,
      channelCount: channelCount,
    );
  }

  List<AppSubmenu> _buildMenuDefinition() {
    final l10n = AppLocalizations.of(context);
    return [
      // Radio menu (Connect/Disconnect on top, radio settings below)
      AppSubmenu(
        label: l10n.menuFile,
        macOSLabel: l10n.menuMacRadio,
        children: [
          AppMenuAction(
            label: l10n.menuConnect,
            onPressed:
                _usesWebRadioPicker &&
                    (_webRadioConnecting || _hasConnectedRadio)
                ? null
                : _onConnect,
            shortcut: const SingleActivator(
              LogicalKeyboardKey.keyO,
              meta: true,
            ),
          ),
          AppMenuAction(
            label: l10n.menuDisconnect,
            onPressed: _canDisconnect ? _onDisconnect : null,
          ),
          if (_usesWebRadioPicker && _echoLinkAvailable)
            AppMenuAction(
              label: '${l10n.commonConnect} (EchoLink)',
              onPressed: _echoLinkOnline
                  ? null
                  : () => _broker.dispatch(
                      deviceId: echoLinkDeviceId,
                      name: 'EchoLinkGoOnline',
                      data: null,
                      store: false,
                    ),
            ),
          if (_usesWebRadioPicker && _allStarAvailable)
            AppMenuAction(
              label: '${l10n.commonConnect} (AllStarLink)',
              onPressed: _allStarOnline
                  ? null
                  : () => _broker.dispatch(
                      deviceId: allStarDeviceId,
                      name: 'AllStarGoOnline',
                      data: null,
                      store: false,
                    ),
            ),
          // When more than one radio is selectable (physical radios plus
          // EchoLink when available), show a "Radios" submenu that lists each
          // one with a checkmark next to the preferred (active) one, so the
          // user can switch between them.
          if (_selectableRadioIds().length >= 2)
            AppSubmenu(
              label: l10n.menuRadios,
              children: [
                for (final radioId in _selectableRadioIds())
                  AppMenuAction(
                    label: _radioMenuLabel(radioId),
                    onPressed: () => _setPreferredRadio(radioId),
                    checked: radioId == _currentRadioDeviceId,
                  ),
              ],
            ),
          // Hosted web build: switch which of the desktop host's radios is
          // shared over the bridge.
          if (HostBridge.isHosted && _hostRadioList.length >= 2)
            AppSubmenu(
              label: l10n.menuRadios,
              children: [
                for (final r in _hostRadioList)
                  AppMenuAction(
                    label: (r['name'] as String?) ?? 'Radio ${r['deviceId']}',
                    onPressed: () {
                      final id = r['deviceId'];
                      if (id is int) BluetoothService().selectHostRadio(id);
                    },
                    checked: r['deviceId'] == _hostSelectedRadioId,
                  ),
              ],
            ),
          const AppMenuDivider(),
          // These items control physical-radio features and are shown only for
          // real radios, not the internet-only EchoLink radio, and only while a
          // radio is actually connected. The set of items here is specific to
          // the radio currently displayed.
          if (!_isEchoLink && _hasConnectedRadio) ...[
            AppMenuAction(
              label: 'Radio Settings...',
              onPressed: () => showHardwareRadioSettingsDialog(
                context,
                deviceId: _currentRadioDeviceId,
                radioName: _radioMenuLabel(_currentRadioDeviceId),
              ),
            ),
            const AppMenuDivider(),
            AppMenuAction(
              label: l10n.menuDualWatch,
              onPressed: _radioLocked ? null : _onToggleDualWatch,
              checked: _dualWatchEnabled,
            ),
            AppMenuAction(
              label: l10n.menuScan,
              onPressed: _radioLocked || _dualWatchEnabled
                  ? null
                  : _onToggleScan,
              checked: _scanEnabled,
            ),
            AppMenuAction(
              label: 'GPS',
              onPressed: _onToggleGps,
              checked: _gpsEnabled,
            ),
            // Show the Regions submenu when the radio reports regions;
            // otherwise show a disabled (grayed) entry with no sub-menu. The
            // whole submenu is disabled while the radio is locked for a usage,
            // since region switching/programming is blocked in that state.
            if (_regionCount > 0)
              AppSubmenu(
                label: l10n.menuRegions,
                enabled: !_radioLocked,
                children: _buildRegionMenuItems(),
              )
            else
              AppMenuAction(label: l10n.menuRegions, onPressed: null),
            AppMenuAction(
              label: l10n.menuFmRadio,
              onPressed: (_supportRadio && !_radioLocked)
                  ? () => showFmRadioDialog(
                      context,
                      deviceId: _currentRadioDeviceId,
                    )
                  : null,
            ),
            // Channel programming needs every channel read back first, so these
            // only appear once the radio has finished loading all channels.
            if (_allChannelsLoaded) ...[
              const AppMenuDivider(),
              AppMenuAction(
                label: l10n.menuExportChannels,
                onPressed: _radioLocked ? null : _onExportChannels,
              ),
              AppMenuAction(
                label: l10n.menuImportChannels,
                onPressed: _radioLocked ? null : _onImportChannels,
              ),
              if (_repeaterBookTokenSet)
                AppMenuAction(
                  label: 'RepeaterBook...',
                  onPressed: _radioLocked ? null : _onSearchRepeaterBook,
                ),
            ],
          ],
          const AppMenuDivider(hideOnMacOS: true),
          AppMenuAction(
            label: l10n.menuSettings,
            onPressed: _onSettings,
            shortcut: const SingleActivator(
              LogicalKeyboardKey.comma,
              meta: true,
            ),
            hideOnMacOS: true,
          ),
          // The web build runs in the browser and cannot quit itself, and iOS
          // and Android apps are not expected to quit themselves, so the "Exit"
          // item (and its divider) are omitted there.
          if (!kIsWeb && !Platform.isIOS && !Platform.isAndroid) ...[
            const AppMenuDivider(hideOnMacOS: true),
            AppMenuAction(
              label: l10n.menuExit,
              onPressed: () => _onExit(),
              hideOnMacOS: true,
            ),
          ],
        ],
      ),
      // Audio menu (hidden on web and iOS: no audio channel over BLE
      // control-only transport).
      // Hosted web build: the desktop Audio menu is hidden (no local audio); a
      // single toggle plays the host's mirrored audio in this browser instead.
      if (HostBridge.isHosted)
        AppSubmenu(
          label: l10n.menuAudio,
          children: [
            AppMenuAction(
              label: 'Play Host Audio',
              onPressed: _onToggleHostAudio,
              checked: _hostAudioEnabled,
            ),
          ],
        ),
      if (!kIsWeb && !Platform.isIOS)
        AppSubmenu(
          label: l10n.menuAudio,
          enabled: !_isEchoLink,
          children: [
            AppMenuAction(
              label: l10n.menuAudioEnabled,
              onPressed: _hasConnectedRadio && !_isEchoLink
                  ? _onToggleAudio
                  : null,
              checked: _audioEnabled,
            ),
            const AppMenuDivider(),
            AppSubmenu(
              label: l10n.menuSoftwareModem,
              children: [
                AppMenuAction(
                  label: l10n.menuModemDisabled,
                  onPressed: () => _setSoftwareModemMode('None'),
                  checked: _softwareModemMode == 'none',
                ),
                AppMenuAction(
                  label: 'AFSK 1200',
                  onPressed: () => _setSoftwareModemMode('AFSK1200'),
                  checked: _softwareModemMode == 'afsk1200',
                ),
                AppMenuAction(
                  label: 'PSK 2400',
                  onPressed: () => _setSoftwareModemMode('PSK2400'),
                  checked: _softwareModemMode == 'psk2400',
                ),
                AppMenuAction(
                  label: 'XARA FM',
                  onPressed: () => _setSoftwareModemMode('XARA'),
                  checked: _softwareModemMode == 'xara',
                ),
                AppMenuAction(
                  label: 'VardeFM',
                  onPressed: () => _setSoftwareModemMode('VardeFM'),
                  checked: _softwareModemMode == 'vardefm',
                ),
                AppMenuAction(
                  label: 'Data2G FM',
                  onPressed: () => _setSoftwareModemMode('Data2GFM'),
                  checked: _softwareModemMode == 'data2gfm',
                ),
                if (_softwareModemMode != 'vardefm' &&
                    _softwareModemMode != 'data2gfm') ...[
                  const AppMenuDivider(),
                  AppMenuAction(
                    label: 'FX.25 FEC',
                    onPressed: _toggleSoftwareModemFec,
                    checked: _softwareModemFec,
                  ),
                ],
              ],
            ),
            if (_softwareModemMode == 'xara')
              AppSubmenu(
                label: 'XARA FM',
                children: [
                  AppMenuAction(
                    label: 'Narrow',
                    onPressed: () => _setXaraWide(false),
                    checked: !_xaraWide,
                  ),
                  AppMenuAction(
                    label: 'Wide',
                    onPressed: () => _setXaraWide(true),
                    checked: _xaraWide,
                  ),
                  const AppMenuDivider(),
                  AppMenuAction(
                    label: l10n.menuSettings,
                    onPressed: () => showXaraSettingsDialog(context),
                  ),
                ],
              ),
            if (_softwareModemMode == 'vardefm')
              AppSubmenu(
                label: 'VardeFM',
                children: [
                  AppMenuAction(
                    label: 'Narrow',
                    onPressed: () => _setVardeFmWide(false),
                    checked: !_vardeFmWide,
                  ),
                  AppMenuAction(
                    label: 'Wide',
                    onPressed: () => _setVardeFmWide(true),
                    checked: _vardeFmWide,
                  ),
                ],
              ),
            if (_softwareModemMode == 'data2gfm')
              AppSubmenu(
                label: 'Data2G FM',
                children: [
                  AppMenuAction(
                    label: 'Narrow',
                    onPressed: () => _setData2gFmWide(false),
                    checked: !_data2gFmWide,
                  ),
                  AppMenuAction(
                    label: 'Wide',
                    onPressed: () => _setData2gFmWide(true),
                    checked: _data2gFmWide,
                  ),
                  const AppMenuDivider(),
                  AppMenuAction(
                    label: l10n.menuSettings,
                    onPressed: () =>
                        showTimingSettingsDialog(context, TimingModem.data2gFm),
                  ),
                ],
              ),
            AppSubmenu(
              label: l10n.menuAprsModem,
              children: [
                AppMenuAction(
                  label: l10n.menuModemDisabled,
                  onPressed: () => _setAprsModemMode('None'),
                  checked: _aprsModemMode == 'none',
                ),
                AppMenuAction(
                  label: 'AFSK 1200',
                  onPressed: () => _setAprsModemMode('AFSK1200'),
                  checked: _aprsModemMode == 'afsk1200',
                ),
                const AppMenuDivider(),
                AppMenuAction(
                  label: 'FX.25 FEC',
                  onPressed: _toggleAprsModemFec,
                  checked: _aprsModemFec,
                ),
              ],
            ),
            const AppMenuDivider(),
            AppMenuAction(
              label: 'Audio Devices...',
              onPressed: () => showAudioRxDevicesDialog(context),
            ),
          ],
        ),
      // View menu (renamed on macOS to avoid automatic system items like "Show Tab Bar")
      AppSubmenu(
        label: l10n.menuView,
        macOSLabel: l10n.menuMacDisplay,
        children: [
          // Only show Radio toggle when not in compact mode
          if (!_isCompactMode)
            AppMenuAction(
              label: l10n.menuRadio,
              onPressed: () => _broker.dispatch(
                deviceId: 0,
                name: 'ShowRadio',
                data: _radioVisible ? 0 : 1,
              ),
              checked: _radioVisible,
            ),
          // Only show Tabs toggle when in compact mode
          if (_isCompactMode)
            AppMenuAction(
              label: l10n.menuTabs,
              onPressed: _toggleTabsVisible,
              checked: _tabsVisible,
            ),
          if (_isCompactMode)
            AppMenuAction(
              label: l10n.menuTabsOnRight,
              onPressed: () => _broker.dispatch(
                deviceId: 0,
                name: 'CompactTabsOnRight',
                data: _compactTabsOnRight ? 0 : 1,
              ),
              checked: _compactTabsOnRight,
            ),
          AppMenuAction(
            label: l10n.menuTabNames,
            onPressed: () {
              setState(() {
                _showTabNames = !_showTabNames;
              });
              _broker.dispatch(
                deviceId: 0,
                name: 'ShowTabNames',
                data: _showTabNames ? 1 : 0,
              );
            },
            checked: _showTabNames,
          ),
          AppMenuAction(
            label: l10n.menuCustomizeTabs,
            onPressed: _showCustomizeTabsDialog,
          ),
          AppMenuAction(
            label: l10n.menuAllChannels,
            onPressed: () {
              final newValue = !_showAllChannels;
              setState(() {
                _showAllChannels = newValue;
              });
              _broker.dispatch(
                deviceId: 0,
                name: 'ShowAllChannels',
                data: newValue ? 1 : 0,
              );
            },
            checked: _showAllChannels,
          ),
          AppMenuAction(
            label: l10n.menuChannelFrequency,
            onPressed: () {
              final newValue = !_showChannelFrequency;
              setState(() {
                _showChannelFrequency = newValue;
              });
              _broker.dispatch(
                deviceId: 0,
                name: 'ShowChannelFrequency',
                data: newValue ? 1 : 0,
              );
            },
            checked: _showChannelFrequency,
          ),
          AppMenuAction(
            label: l10n.menuStatusBar,
            onPressed: () {
              final newValue = !_showStatusBar;
              setState(() {
                _showStatusBar = newValue;
              });
              _broker.dispatch(
                deviceId: 0,
                name: 'ShowStatusBar',
                data: newValue ? 1 : 0,
              );
            },
            checked: _showStatusBar,
          ),
        ],
      ),
      // Help/About menu
      AppSubmenu(
        label: l10n.menuHelp,
        children: [
          AppMenuAction(label: l10n.tipsTitle, onPressed: _onTips),
          AppMenuAction(
            label: l10n.menuRadioInformation,
            onPressed: _hasConnectedRadio
                ? () => showRadioInfoDialog(
                    context,
                    initialDeviceId: _currentRadioDeviceId,
                  )
                : null,
          ),
          AppMenuAction(
            label: l10n.menuRadioBackup,
            onPressed: _canBackupRadio ? _exportFullBackup : null,
          ),
          AppMenuAction(
            label: l10n.menuRadioRestore,
            onPressed: _canBackupRadio ? _onRestoreRadio : null,
          ),
          // Firmware update is only supported over Bluetooth Classic transports.
          if (!kIsWeb &&
              (Platform.isWindows || Platform.isMacOS || Platform.isAndroid))
            AppMenuAction(
              label: l10n.debugFirmwareUpdate,
              onPressed: _hasConnectedRadio && !_isEchoLink
                  ? _onFirmwareUpdate
                  : null,
            ),
          if (_hasGpsConfigured)
            AppMenuAction(
              label: l10n.menuGpsInformation,
              onPressed: () => showGpsSerialInfoDialog(context),
            ),
          if (CallsignLookupService.instance.isSupported)
            AppMenuAction(
              label: '${l10n.cslTitle}...',
              onPressed: () => CallsignLookupDialog.show(context),
            ),
          const AppMenuDivider(),
          if (UpdateService.instance.isSupported)
            AppMenuAction(
              label: l10n.menuCheckForUpdates,
              onPressed: _onToggleCheckForUpdates,
              checked: _checkForUpdatesEnabled,
            ),
          AppMenuAction(
            label: l10n.menuAbout,
            onPressed: _onAbout,
            hideOnMacOS: true,
          ),
        ],
      ),
    ];
  }

  // ============================================================================
  // Build Methods
  // ============================================================================

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Check if we should be in compact mode based on width
        final shouldBeCompact = constraints.maxWidth < compactWidthThreshold;
        // Schedule mode update for after build if needed
        if (shouldBeCompact != _isCompactMode) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _updateCompactMode(shouldBeCompact);
          });
        }

        final content = Scaffold(
          body: SafeArea(
            top: true,
            // Inset above the Android system navigation bar. Android 15 / One UI
            // force edge-to-edge, so without this the nav bar overlaps content
            // (e.g. the APRS message input). iOS keeps bottom:false so the
            // status bar can draw to the physical edge (see _buildStatusBar's
            // rounded-corner handling which reads viewPadding.bottom).
            bottom: !kIsWeb && Platform.isAndroid,
            child: Column(
              children: [
                // Menu bar (only show built-in if not using native macOS menus)
                if (_showBuiltInMenus) _buildBuiltInMenuBar(),
                // Compact-mode radio status bar (below menu, above tabs). Only
                // shown when the Radio tab is not the currently selected tab.
                if (_isCompactMode)
                  AnimatedBuilder(
                    animation: _tabController,
                    builder: (context, _) {
                      if (_isRadioTabSelected) return const SizedBox.shrink();
                      return _buildRadioStatusBar();
                    },
                  ),
                // Main content
                Expanded(
                  child: Row(
                    children: [
                      // Left: Radio panel (hidden in compact mode - Radio becomes a tab)
                      if (_hasAdjacentRadioPanel) _buildRadioPanel(),
                      // Right: Tab control
                      Expanded(child: _buildTabPanel()),
                    ],
                  ),
                ),
                // Shown while test agents control this station (with Stop).
                if (!kIsWeb) const AgentControlBanner(),
                // Status bar (hidden when disabled, height is too small, or
                // keyboard is shown)
                if (_showStatusBar &&
                    constraints.maxHeight >= hideStatusBarHeightThreshold &&
                    MediaQuery.of(context).viewInsets.bottom == 0)
                  _buildStatusBar(),
              ],
            ),
          ),
        );

        // Wrap with PlatformMenuBar for native macOS menus
        // Always show native menus on macOS (even when debugging with built-in menus)
        // Skip on web where Platform is unavailable
        if (!kIsWeb && Platform.isMacOS) {
          return PlatformMenuBar(menus: _buildPlatformMenus(), child: content);
        }

        return content;
      },
    );
  }

  // ============================================================================
  // Native macOS Platform Menus
  // ============================================================================

  List<PlatformMenuItem> _buildPlatformMenus() {
    final menuDef = _buildMenuDefinition();
    return [
      // Standard macOS app menu
      PlatformMenu(
        label: 'Handi-Talky Commander',
        menus: [
          PlatformMenuItemGroup(
            members: [
              PlatformMenuItem(
                label: 'About Handi-Talky Commander',
                onSelected: _onAbout,
              ),
            ],
          ),
          PlatformMenuItemGroup(
            members: [
              PlatformMenuItem(
                label: 'Settings...',
                shortcut: const SingleActivator(
                  LogicalKeyboardKey.comma,
                  meta: true,
                ),
                onSelected: _onSettings,
              ),
            ],
          ),
          const PlatformMenuItemGroup(
            members: [
              PlatformMenuItem(
                label: 'Hide Handi-Talky Commander',
                shortcut: SingleActivator(LogicalKeyboardKey.keyH, meta: true),
              ),
              PlatformMenuItem(
                label: 'Hide Others',
                shortcut: SingleActivator(
                  LogicalKeyboardKey.keyH,
                  meta: true,
                  alt: true,
                ),
              ),
              PlatformMenuItem(label: 'Show All'),
            ],
          ),
          PlatformMenuItemGroup(
            members: [
              PlatformMenuItem(
                label: 'Quit Handi-Talky Commander',
                shortcut: const SingleActivator(
                  LogicalKeyboardKey.keyQ,
                  meta: true,
                ),
                onSelected: () => SystemNavigator.pop(),
              ),
            ],
          ),
        ],
      ),
      // Convert our menu definitions to platform menus
      ...menuDef.map(_convertToPlatformMenu),
    ];
  }

  PlatformMenu _convertToPlatformMenu(AppSubmenu submenu) {
    return PlatformMenu(
      label: submenu.macOSLabel ?? submenu.label,
      menus: _convertMenuItems(submenu.children),
    );
  }

  List<PlatformMenuItem> _convertMenuItems(List<AppMenuItem> items) {
    final result = <PlatformMenuItem>[];
    final List<PlatformMenuItem> currentGroup = [];

    for (final item in items) {
      if (item is AppMenuDivider) {
        // Skip dividers marked as hidden on macOS
        if (item.hideOnMacOS) continue;
        if (currentGroup.isNotEmpty) {
          result.add(PlatformMenuItemGroup(members: List.from(currentGroup)));
          currentGroup.clear();
        }
      } else if (item is AppMenuAction) {
        // Skip items marked as hidden on macOS
        if (item.hideOnMacOS) continue;
        currentGroup.add(
          PlatformMenuItem(
            label: item.checked ? '✓ ${item.label}' : item.label,
            shortcut: item.shortcut,
            onSelected: item.onPressed,
          ),
        );
      } else if (item is AppSubmenu) {
        // Flush current group first
        if (currentGroup.isNotEmpty) {
          result.add(PlatformMenuItemGroup(members: List.from(currentGroup)));
          currentGroup.clear();
        }
        // A disabled submenu is shown as a single grayed-out (unselectable)
        // item, since PlatformMenu has no notion of a disabled submenu.
        if (!item.enabled) {
          currentGroup.add(
            PlatformMenuItem(label: item.label, onSelected: null),
          );
          result.add(PlatformMenuItemGroup(members: List.from(currentGroup)));
          currentGroup.clear();
        } else {
          result.add(
            PlatformMenu(
              label: item.label,
              menus: _convertMenuItems(item.children),
            ),
          );
        }
      }
    }

    // Flush remaining items
    if (currentGroup.isNotEmpty) {
      result.add(PlatformMenuItemGroup(members: currentGroup));
    }

    return result;
  }

  // ============================================================================
  // Built-in Flutter MenuBar
  // ============================================================================

  Widget _buildBuiltInMenuBar() {
    final menuDef = _buildMenuDefinition();

    // Compact menu style for menu bar items
    final menuStyle = MenuStyle(
      padding: WidgetStatePropertyAll(EdgeInsets.zero),
      minimumSize: WidgetStatePropertyAll(Size.zero),
    );

    // Compact style for dropdown menu items
    final menuItemStyle = ButtonStyle(
      padding: WidgetStatePropertyAll(
        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      minimumSize: WidgetStatePropertyAll(const Size(0, 32)),
    );

    // Compact style for top-level menu buttons
    final submenuStyle = ButtonStyle(
      padding: WidgetStatePropertyAll(
        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      minimumSize: WidgetStatePropertyAll(const Size(0, 28)),
    );

    return Container(
      width: double.infinity,
      color: Theme.of(context).colorScheme.surface,
      child: Stack(
        children: [
          Row(
            children: [
              Expanded(
                child: MenuBar(
                  style: menuStyle,
                  children: menuDef.map((submenu) {
                    return SubmenuButton(
                      style: submenuStyle,
                      menuStyle: menuStyle,
                      menuChildren: _buildBuiltInMenuItems(
                        submenu.children,
                        menuItemStyle,
                        menuStyle,
                      ),
                      child: Text(submenu.label),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          // Hosted web build: a tappable headphone indicator showing whether
          // the host's mirrored audio is playing in this browser. Overlaid on
          // the menu bar's empty right side so it never covers menu items.
          if (HostBridge.isHosted)
            Positioned(
              top: 0,
              bottom: 0,
              right: _isCompactMode ? 44 : 8,
              child: Center(
                child: IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: _hostAudioEnabled
                      ? 'Host audio on — tap to mute'
                      : 'Host audio off — tap to listen',
                  icon: Icon(
                    _hostAudioEnabled ? Icons.headset : Icons.headset_off,
                    size: 20,
                    color: _hostAudioEnabled
                        ? Theme.of(context).colorScheme.primary
                        : null,
                  ),
                  onPressed: _onToggleHostAudio,
                ),
              ),
            ),
          // Toggle tab navigation (only meaningful in compact mode).
          // Overlaid on top of the menu bar so the menu keeps its normal layout.
          if (_isCompactMode)
            Positioned(
              top: 0,
              bottom: 0,
              right: 4,
              child: Center(
                child: IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: _tabsVisible ? 'Hide tabs' : 'Show tabs',
                  icon: Icon(
                    _tabsVisible ? Icons.tab : Icons.tab_unselected,
                    size: 20,
                  ),
                  onPressed: _toggleTabsVisible,
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildBuiltInMenuItems(
    List<AppMenuItem> items,
    ButtonStyle menuItemStyle,
    MenuStyle menuStyle,
  ) {
    return items.map((item) {
      if (item is AppMenuDivider) {
        return const Divider(height: 1);
      } else if (item is AppMenuAction) {
        return MenuItemButton(
          style: menuItemStyle,
          onPressed: item.onPressed,
          // Android devices typically have no physical keyboard, so suppress
          // the shortcut hint (e.g. for Connect/Settings) shown in menus.
          shortcut: (!kIsWeb && Platform.isAndroid) ? null : item.shortcut,
          leadingIcon: item.checked
              ? const Icon(Icons.check, size: 16)
              : (items.any((i) => i is AppMenuAction && i.checked)
                    ? const SizedBox(width: 16)
                    : null),
          child: Text(item.label),
        );
      } else if (item is AppSubmenu) {
        return SubmenuButton(
          style: menuItemStyle,
          menuStyle: menuStyle,
          // Align the label with sibling actions when any of them shows a
          // leading checkmark (e.g. Dual-Watch/Scan/GPS in the File menu).
          leadingIcon: items.any((i) => i is AppMenuAction && i.checked)
              ? const SizedBox(width: 16)
              : null,
          // An empty child list disables the SubmenuButton, graying it out
          // (used for the Audio menu on radios that don't support it).
          menuChildren: item.enabled
              ? _buildBuiltInMenuItems(item.children, menuItemStyle, menuStyle)
              : const <Widget>[],
          child: Text(item.label),
        );
      }
      return const SizedBox.shrink();
    }).toList();
  }

  // ============================================================================
  // Other UI Components
  // ============================================================================

  bool get _hasAdjacentRadioPanel => _radioVisible && !_isCompactMode;

  Widget _buildRadioPanel() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 300,
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: scheme.outlineVariant)),
      ),
      child: RadioPanelControl(
        deviceId: _currentRadioDeviceId,
        onConnectPressed: _usesWebRadioPicker ? _onConnect : null,
        sdrTuner: _activeSdrTuner,
      ),
    );
  }

  ValueChanged<int>? _activeSdrTuner() {
    if (_sdrWindowId != null) {
      return _sdrWindowId!.isNotEmpty && readSdrSession()?.connected == true
          ? requestSdrFrequency
          : null;
    }
    final index = _tabController.index;
    final receiver = _sdrReceiver;
    if (index < 0 ||
        index >= _currentTabs.length ||
        _currentTabs[index].label != 'SDR' ||
        receiver == null ||
        receiver.status == SdrStatus.connecting) {
      return null;
    }
    return _sdrTabKey.currentState?.showFrequency;
  }

  // True when the currently selected tab is the (compact-only) Radio tab.
  bool get _isRadioTabSelected {
    final index = _tabController.index;
    if (index < 0 || index >= _currentTabs.length) return false;
    return _currentTabs[index].label == 'Radio';
  }

  Widget _buildRadioStatusBar() {
    return RadioStatusBar(
      deviceId: _currentRadioDeviceId,
      onConnectPressed: _onRadioConnect,
    );
  }

  Widget _buildTabPanel() {
    // Scaffold removes body insets, so read keyboard visibility above it.
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    // Use a key based on compact mode to force clean rebuild when mode changes
    return Column(
      key: ValueKey('tab_panel_${_isCompactMode}_${_currentTabs.length}'),
      children: [
        // Tabs on the right side (vertical)
        Expanded(
          child: Row(
            children: [
              // Tab content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: <Widget>[
                    for (int i = 0; i < _currentTabs.length; i++)
                      // Wrap each tab so its subtree knows whether it is the
                      // one currently shown. The tab content itself is built
                      // once (passed as `child`); only the visibility flag
                      // updates when the selected tab changes, and dependents
                      // rebuild only when their own visibility flips.
                      ValueListenableBuilder<int>(
                        key: ValueKey(_currentTabs[i].label),
                        valueListenable: _visibleTabIndex,
                        child: _buildTabContent(_currentTabs[i]),
                        builder: (context, current, child) =>
                            TabVisibility(visible: current == i, child: child!),
                      ),
                  ],
                ),
              ),
              // Hide the tab list only in compact mode when the user toggles it off
              if (!_isCompactMode || (_tabsVisible && _compactTabsOnRight))
                _buildVerticalTabList(),
            ],
          ),
        ),
        if (_isCompactMode && _tabsVisible && !_compactTabsOnRight)
          AnimatedBuilder(
            animation: _tabController,
            builder: (context, _) => CompactTabBar(
              destinations: [
                for (final tab in _currentTabs)
                  NavigationDestination(
                    icon: tab.buildIcon(),
                    label: _tabDisplayName(tab.label),
                  ),
              ],
              selectedIndex: _tabController.index,
              onSelected: _selectTab,
              moreLabel: AppLocalizations.of(context).chMore,
              showNames: _showTabNames,
              keyboardVisible: keyboardVisible,
              onContextMenu: (index, position) =>
                  _showTabContextMenu(context, position, _currentTabs[index]),
            ),
          ),
      ],
    );
  }

  void _selectTab(int index) {
    final tab = _currentTabs[index];
    if (_tabController.index == index && tab.label == 'APRS') {
      _broker.dispatch(
        deviceId: 1,
        name: 'AprsShowContactList',
        data: null,
        store: false,
      );
    }
    if (_tabController.index == index && tab.label == 'MeshCore') {
      _broker.dispatch(
        deviceId: meshCoreDeviceId,
        name: 'MeshCoreShowContactList',
        data: null,
        store: false,
      );
    }
    if (_tabController.index == index && tab.label == 'Mail') {
      _broker.dispatch(
        deviceId: 0,
        name: 'MailShowList',
        data: null,
        store: false,
      );
    }
    _tabController.animateTo(index);
  }

  Widget _buildVerticalTabList() {
    final colorScheme = Theme.of(context).colorScheme;
    final tabWidth = _showTabNames ? 92.0 : 56.0;

    return SizedBox(
      width: tabWidth,
      child: AnimatedBuilder(
        animation: _tabController,
        builder: (context, child) {
          return Scrollbar(
            controller: _tabListScrollController,
            thumbVisibility: true,
            child: ListView.builder(
              controller: _tabListScrollController,
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
              itemCount: _currentTabs.length,
              itemBuilder: (context, index) {
                final tab = _currentTabs[index];
                final isSelected = _tabController.index == index;

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Material(
                    color: Colors.transparent,
                    child: GestureDetector(
                      onSecondaryTapUp: (details) {
                        _showTabContextMenu(
                          context,
                          details.globalPosition,
                          tab,
                        );
                      },
                      onLongPressStart: (details) {
                        _showTabContextMenu(
                          context,
                          details.globalPosition,
                          tab,
                        );
                      },
                      child: InkWell(
                        onTap: () => _selectTab(index),
                        child: Stack(
                          children: [
                            // Selection marker on the leading edge, matching the
                            // previous TabBar indicator.
                            Positioned(
                              top: 0,
                              bottom: 0,
                              left: 0,
                              child: Center(
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  width: 3,
                                  height: isSelected ? 36 : 0,
                                  decoration: BoxDecoration(
                                    color: colorScheme.primary,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                                horizontal: 6,
                              ),
                              child: SizedBox(
                                width: double.infinity,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    tab.buildIcon(
                                      color: isSelected
                                          ? colorScheme.primary
                                          : Colors.grey,
                                    ),
                                    if (_showTabNames) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        _tabDisplayName(tab.label),
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: isSelected
                                              ? colorScheme.primary
                                              : Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  /// Shows the actions available for a tab.
  void _showTabContextMenu(
    BuildContext context,
    Offset position,
    _TabInfo tab,
  ) {
    final l10n = AppLocalizations.of(context);
    final isHidden = _hiddenTabs.contains(tab.label);
    // Radio is tied to the main window, and only one window can own the SDR.
    // Other tabs can detach only on desktop platforms in the main window
    // (windowService.canDetach is false on iOS/Android/Web and in
    // already-detached child windows).
    final canDetachTab =
        windowService.canDetach &&
        tab.label != 'Radio' &&
        !(tab.label == 'SDR' && _sdrWindowId != null);
    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy,
        position.dx,
        position.dy,
      ),
      items: [
        CheckedPopupMenuItem<String>(
          value: 'toggle',
          checked: !isHidden,
          child: Text(l10n.tabShow),
        ),
        if (canDetachTab)
          PopupMenuItem<String>(value: 'detach', child: Text(l10n.tabDetach)),
        PopupMenuItem<String>(
          value: 'customize',
          child: Text(l10n.tabCustomize),
        ),
      ],
    ).then((value) {
      if (!mounted) return;
      if (value == 'toggle') {
        _toggleTabHidden(tab.label);
      } else if (value == 'detach') {
        if (tab.label == 'SDR') {
          unawaited(_detachSdr());
        } else {
          windowService.createWindow(tab.label.toLowerCase());
        }
      } else if (value == 'customize') {
        _showCustomizeTabsDialog();
      }
    });
  }

  Future<void> _showCustomizeTabsDialog() async {
    final result = await showDialog<({List<String> order, Set<String> hidden})>(
      context: context,
      builder: (context) => CustomizeTabsDialog(
        tabs: {
          for (final tab in _orderedTabs)
            tab.label: (
              label: _tabDisplayName(tab.label),
              icon: tab.buildIcon(),
            ),
        },
        defaultOrder: [for (final tab in _defaultTabs) tab.label],
        hidden: _hiddenTabs,
        available: _orderedTabs
            .where(_isTabAvailable)
            .map((t) => t.label)
            .toSet(),
      ),
    );
    if (!mounted || result == null) return;

    final selected = _currentTabs[_tabController.index].label;
    setState(() {
      _orderedTabs = _resolveTabOrder(result.order);
      _hiddenTabs = result.hidden;
      _rebuildTabList();
    });
    _broker.dispatch(
      deviceId: 0,
      name: 'TabOrder',
      data: listEquals(_orderedTabs, _defaultTabs)
          ? ''
          : result.order.join(','),
    );
    _persistHiddenTabs();
    if (_currentTabs[_tabController.index].label != selected) _onTabChanged();
  }

  /// Toggles a tab's hidden state and rebuilds the tab list.
  void _toggleTabHidden(String label) {
    setState(() {
      if (_hiddenTabs.contains(label)) {
        _hiddenTabs.remove(label);
      } else {
        _hiddenTabs.add(label);
      }
      _persistHiddenTabs();
      _rebuildTabList();
    });
  }

  /// Persists the hidden tabs set to DataBroker.
  void _persistHiddenTabs() {
    _broker.dispatch(
      deviceId: 0,
      name: 'HiddenTabs',
      data: _hiddenTabs.join(','),
    );
  }

  /// Updates the controller inside the caller's setState, preserving selection
  /// by label when tabs are added, removed, or reordered.
  void _rebuildTabList({bool restorePending = false}) {
    final newTabs = _getVisibleTabs();
    var selected = _currentTabs[_tabController.index].label;
    if (restorePending) {
      final pending = _pendingRestoreTab;
      if (pending != null && newTabs.any((t) => t.label == pending)) {
        selected = pending;
      }
      _pendingRestoreTab = null;
    }

    final index = newTabs.indexWhere((t) => t.label == selected);
    final newIndex = index < 0 ? 0 : index;
    if (listEquals(newTabs, _currentTabs) && newIndex == _tabController.index) {
      return;
    }

    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();

    _currentTabs = newTabs;
    _tabController = TabController(
      length: _currentTabs.length,
      vsync: this,
      initialIndex: newIndex,
    );
    _tabController.addListener(_onTabChanged);
    _visibleTabIndex.value = newIndex;
  }

  /// Maps an internal tab [label] (used throughout as an identifier) to its
  /// localized display name shown in the tab strip.
  String _tabDisplayName(String label) {
    final l10n = AppLocalizations.of(context);
    switch (label) {
      case 'Comms':
        return l10n.tabComms;
      case 'Audio':
        return l10n.tabAudio;
      case 'APRS':
        return l10n.tabAprs;
      case 'Map':
        return l10n.tabMap;
      case 'Timeline':
        return l10n.tabTimeline;
      case 'Mail':
        return l10n.tabMail;
      case 'Terminal':
        return l10n.tabTerminal;
      case 'Contacts':
        return l10n.tabContacts;
      case 'BBS':
        return l10n.tabBbs;
      case 'Torrent':
        return l10n.tabTorrent;
      case 'Packets':
        return l10n.tabPackets;
      case 'Debug':
        return l10n.tabDebug;
      case 'Radio':
        return l10n.tabRadio;
      default:
        return label;
    }
  }

  Widget _buildTabContent(_TabInfo tab) {
    // Return the appropriate widget based on tab label
    switch (tab.label) {
      case 'Radio':
        return RadioPanelControl(
          deviceId: _currentRadioDeviceId,
          onConnectPressed: _usesWebRadioPicker ? _onConnect : null,
        );
      case 'Comms':
        return const CommsTab();
      case 'Audio':
        return const AudioTab();
      case 'APRS':
        return const AprsTab();
      case 'MeshCore':
        return const MeshCoreTab();
      case 'Map':
        return const MapTab();
      case 'Timeline':
        return const TimelineTab();
      case 'Satellite':
        return const SatelliteTab();
      case 'SDR':
        if (_sdrWindowId != null) return const SdrDetachedPlaceholder();
        return SdrTab(
          key: _sdrTabKey,
          receiver: _sdr,
          adjacentRadioDeviceId: _hasAdjacentRadioPanel
              ? _currentRadioDeviceId
              : null,
        );
      case 'Mail':
        return const MailTab();
      case 'Terminal':
        return const TerminalTab();
      case 'Contacts':
        return const ContactsTab();
      case 'BBS':
        return const BbsTab();
      case 'Torrent':
        return const TorrentTab();
      case 'Packets':
        return const PacketsTab();
      case 'Debug':
        return DebugTab(
          showBuiltInMenus: _forceBuiltInMenus,
          onShowBuiltInMenusChanged: (value) {
            setState(() => _forceBuiltInMenus = value);
          },
        );
      default:
        return Center(child: Text('Unknown tab: ${tab.label}'));
    }
  }

  Widget _buildStatusBar() {
    final theme = Theme.of(context);
    final mq = MediaQuery.of(context);
    // iPhones without a home button have rounded screen corners, which clip
    // content placed at the extreme bottom-left / bottom-right edges. Such
    // devices report a non-zero bottom safe-area inset. On those, center the
    // status text and battery level so they are not hidden by the rounding.
    final bool roundedScreen =
        !kIsWeb && Platform.isIOS && mq.viewPadding.bottom > 0;

    final Text statusText = Text(_statusText, style: theme.textTheme.bodySmall);
    final bool showBattery =
        _currentRadioDeviceId > 0 && _batteryPercentage >= 0;
    final Text? batteryText = showBattery
        ? Text(
            AppLocalizations.of(context).statusBattery(_batteryPercentage),
            style: theme.textTheme.bodySmall,
          )
        : null;

    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: roundedScreen
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(child: statusText),
                if (batteryText != null) ...[
                  const SizedBox(width: 12),
                  batteryText,
                ],
              ],
            )
          : Row(
              children: [
                Expanded(child: statusText),
                // Battery percentage on the right (only show when connected and
                // battery info available)
                ?batteryText,
              ],
            ),
    );
  }

  // ============================================================================
  // Menu Actions
  // ============================================================================

  void _onConnect() async {
    if (_usesWebRadioPicker) {
      await _connectWebRadio();
      return;
    }

    // Ignore repeated Connect clicks while the dialog is already showing.
    if (_connectDialogOpen) return;
    _connectDialogOpen = true;

    // EchoLink and AllStarLink can be connected over the internet even when
    // Bluetooth is unavailable or no radios are found, so they are always
    // offered in the dialog when configured.
    final List<CompatibleDevice> internetDevices = <CompatibleDevice>[
      if (_echoLinkAvailable) _echoLinkCompatibleDevice(),
      if (_allStarAvailable) _allStarCompatibleDevice(),
      if (_sdrSupport) CompatibleDevice(name: 'SDR', mac: 'SDR', isSdr: true),
    ];

    setState(() => _statusText = '');
    try {
      await RadioConnectionDialog.show(
        context,
        internetDevices,
        scanner: _scanForRadios,
        scanOnOpen: !kIsWeb,
      );
    } finally {
      _connectDialogOpen = false;
    }
  }

  Future<void> _connectWebRadio() async {
    if (_webRadioConnecting || _hasConnectedRadio) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _webRadioConnecting = true;
      _statusText = l10n.stateConnecting;
    });

    try {
      await BluetoothService().pickAndConnectWebRadio(
        friendlyNameFor: (device) =>
            _applyStoredFriendlyNames([device]).single.name,
      );
      if (mounted) setState(() => _statusText = '');
    } catch (error) {
      _broker.logError('Error connecting to the selected radio: $error');
      if (!mounted) return;
      setState(() => _statusText = l10n.stateUnableToConnect);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is UnsupportedBluetoothRadioException
                ? l10n.connectUnsupportedBluetoothRadio
                : '${l10n.stateUnableToConnect}\n$error',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _webRadioConnecting = false);
    }
  }

  /// Background radio scan used by the connection dialog. Reports each radio
  /// (with its stored friendly name) through [onFound] as soon as it is
  /// discovered. If a scan is already running, joins it instead of starting
  /// another one.
  Future<RadioScanOutcome> _scanForRadios(
    void Function(CompatibleDevice device) onFound,
  ) {
    final Future<RadioScanOutcome>? running = _radioScan;
    if (running != null) {
      _radioScanFound.forEach(onFound);
      _radioScanListeners.add(onFound);
      return running.whenComplete(() => _radioScanListeners.remove(onFound));
    }

    _radioScanFound.clear();
    _radioScanListeners.add(onFound);
    final Future<RadioScanOutcome> scan = _runRadioScan().whenComplete(() {
      _radioScan = null;
      _radioScanListeners.clear();
    });
    _radioScan = scan;
    return scan;
  }

  Future<RadioScanOutcome> _runRadioScan() async {
    if (!kIsWeb) {
      _broker.logInfo('Connect requested - checking Bluetooth...');
      final availability = await BluetoothService.getBluetoothAvailability();
      if (availability == BluetoothAvailability.unauthorized) {
        _broker.logError('Bluetooth permission denied for this app');
        return RadioScanOutcome.bluetoothUnauthorized;
      }
      if (availability != BluetoothAvailability.available) {
        _broker.logError('Bluetooth not available (${availability.name})');
        return RadioScanOutcome.bluetoothUnavailable;
      }
    }

    CompatibleDevice displayDevice(DiscoveredDevice device) =>
        _applyStoredFriendlyNames([device]).single;

    void report(DiscoveredDevice device) {
      _broker.logInfo('  Found ${device.name} (${device.id})');
      final compatible = displayDevice(device);
      _radioScanFound.add(compatible);
      for (final listener in List.of(_radioScanListeners)) {
        listener(compatible);
      }
    }

    final bluetooth = BluetoothService();
    try {
      _broker.logInfo('Scanning for compatible radios...');
      final devices = await bluetooth.findCompatibleDevices(
        timeout: const Duration(seconds: 5),
        onDeviceFound: report,
      );
      _broker.logInfo('Found ${devices.length} compatible device(s)');
      return RadioScanOutcome.completed;
    } catch (e) {
      _broker.logError('Error scanning for radios: $e');
      rethrow;
    }
  }

  /// Builds the EchoLink entry shown in the connection dialog. EchoLink connects
  /// by going online with the directory server rather than over Bluetooth.
  CompatibleDevice _echoLinkCompatibleDevice() {
    return CompatibleDevice(name: 'EchoLink', mac: '', isEchoLink: true);
  }

  /// Builds the AllStarLink entry shown in the connection dialog. AllStarLink
  /// connects by going online (opening its IAX2 transport) rather than over
  /// Bluetooth.
  CompatibleDevice _allStarCompatibleDevice() {
    return CompatibleDevice(name: 'AllStarLink', mac: '', isAllStar: true);
  }

  /// Apply stored friendly names to discovered devices
  List<CompatibleDevice> _applyStoredFriendlyNames(
    List<DiscoveredDevice> devices,
  ) {
    final result = <CompatibleDevice>[];

    // Get stored custom names dictionary
    final customNames = DataBroker.getValue<Map<String, dynamic>>(
      0,
      'DeviceFriendlyName',
    );

    for (final device in devices) {
      // Look up stored custom name by MAC address (uppercase with dashes removed)
      final macKey = device.id
          .toUpperCase()
          .replaceAll(':', '-')
          .replaceAll('-', '');
      final macKeyColons = device.id.toUpperCase();

      String customName = '';
      if (customNames != null) {
        // Try both formats for the key
        customName =
            customNames[macKey] as String? ??
            customNames[macKeyColons] as String? ??
            customNames[device.id.toUpperCase()] as String? ??
            '';
      }

      result.add(
        CompatibleDevice(
          name: customName.isNotEmpty ? customName : device.name,
          mac: device.id,
          bluetoothName: device.name,
        ),
      );
    }

    return result;
  }

  void _onDisconnect() async {
    // Disconnect the radio currently being viewed. EchoLink (device 200) is not
    // part of `ConnectedRadios`; going offline is its disconnect.
    if (_isEchoLink && _echoLinkOnline) {
      _broker.logInfo('Disconnecting EchoLink...');
      setState(() {
        _statusText = AppLocalizations.of(context).statusDisconnecting;
      });
      _broker.dispatch(
        deviceId: echoLinkDeviceId,
        name: 'EchoLinkGoOffline',
        data: null,
        store: false,
      );
      return;
    }

    // AllStarLink (device 202): going offline is its disconnect.
    if (_isAllStar && _allStarOnline) {
      _broker.logInfo('Disconnecting AllStarLink...');
      setState(() {
        _statusText = AppLocalizations.of(context).statusDisconnecting;
      });
      _broker.dispatch(
        deviceId: allStarDeviceId,
        name: 'AllStarGoOffline',
        data: null,
        store: false,
      );
      return;
    }

    if (_isSdr && _sdrOnline) {
      _broker.dispatch(
        deviceId: 1,
        name: sdrRadioCommand,
        data: const {'action': 'disconnect'},
        store: false,
      );
      return;
    }

    if (_connectedRadioIds.isEmpty) return;

    final bluetoothService = BluetoothService();

    // On the hosted web build, "Disconnect" means disconnect the radio on the
    // desktop host, not tear down this browser's session.
    if (HostBridge.isHosted) {
      _broker.logInfo('Requesting host radio disconnect...');
      setState(() {
        _statusText = AppLocalizations.of(context).statusDisconnecting;
      });
      bluetoothService.requestHostDisconnect();
      return;
    }

    // If only one radio, disconnect it directly
    if (_connectedRadioIds.length == 1) {
      final deviceId = _connectedRadioIds.first;
      _broker.logInfo('Disconnecting radio (deviceId: $deviceId)...');
      setState(() {
        _statusText = AppLocalizations.of(context).statusDisconnecting;
      });

      await bluetoothService.disconnectRadio(deviceId);

      if (!mounted) return;
      _broker.logInfo('Disconnected');
      setState(() {
        _statusText = AppLocalizations.of(context).stateDisconnected;
      });
    } else {
      // Show radio selection dialog for disconnect
      // For now, disconnect the current selected radio
      if (_currentRadioDeviceId >= 0) {
        _broker.logInfo(
          'Disconnecting radio (deviceId: $_currentRadioDeviceId)...',
        );
        setState(() {
          _statusText = AppLocalizations.of(context).statusDisconnecting;
        });

        await bluetoothService.disconnectRadio(_currentRadioDeviceId);

        if (!mounted) return;
        _broker.logInfo('Disconnected');
        setState(() {
          _statusText = AppLocalizations.of(context).stateDisconnected;
        });
      }
    }
  }

  bool _settingsDialogOpen = false;
  bool _tipsDialogOpen = false;

  void _scheduleStartupTipsAndUpdates() {
    const ready = HostBridge.hostSettingsReadyValue;
    if (DataBroker.device0RemoteMode &&
        _broker.getValue<bool>(1, ready) != true) {
      _broker.subscribe(
        deviceId: 1,
        name: ready,
        callback: (_, _, _) {
          _broker.unsubscribe(1, ready);
          if (mounted) unawaited(_showStartupTipsAndUpdates());
        },
      );
      return;
    }
    unawaited(_showStartupTipsAndUpdates());
  }

  Future<void> _showStartupTipsAndUpdates() async {
    if (TipsDialog.showOnStart) await _onTips();
    if (mounted) await _checkForUpdatesInBackground();
  }

  Future<void> _onTips() async {
    if (_tipsDialogOpen || _settingsDialogOpen) return;
    _tipsDialogOpen = true;
    try {
      await showDialog<void>(
        context: context,
        builder: (_) => TipsDialog(
          onOpenSettings: (tab) => _onSettings(initialTabName: tab),
          onOpenTab: (tab) {
            if (_hiddenTabs.contains(tab)) _toggleTabHidden(tab);
            _onRequestSelectTab(0, 'RequestSelectTab', tab);
          },
        ),
      );
    } finally {
      _tipsDialogOpen = false;
    }
  }

  Future<void> _onSettings({String? initialTabName}) async {
    if (_settingsDialogOpen) return;
    _settingsDialogOpen = true;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => SettingsDialog(initialTabName: initialTabName),
    );
    _settingsDialogOpen = false;
    if (mounted && result == true) {
      // Settings were saved to DataBroker
      // Reload settings to update UI
      _loadSettingsFromBroker();
      setState(() {});
    }
  }

  void _onToggleCheckForUpdates() {
    final newValue = !_checkForUpdatesEnabled;
    setState(() {
      _checkForUpdatesEnabled = newValue;
    });
    _broker.dispatch(
      deviceId: 0,
      name: 'CheckForUpdates',
      data: newValue ? 1 : 0,
    );
    // When the user turns the option on, check right away (ignoring the
    // once-a-day throttle) so they get immediate feedback.
    if (newValue) {
      _checkForUpdatesInBackground(force: true);
    }
  }

  /// Silently checks for updates in the background and, if one is available,
  /// pops up the update dialog.
  ///
  /// On application start ([force] false) this checks at most once per day; the
  /// timestamp of the last successful check is stored in DataBroker device 0.
  /// Any failure (e.g. no network) is ignored silently.
  Future<void> _checkForUpdatesInBackground({bool force = false}) async {
    if (!UpdateService.instance.isSupported) return;
    if (!_checkForUpdatesEnabled) return;

    if (!force) {
      final lastCheckMs =
          DataBroker.getValue<int>(0, 'LastUpdateCheck', 0) ?? 0;
      if (lastCheckMs > 0) {
        final lastCheck = DateTime.fromMillisecondsSinceEpoch(lastCheckMs);
        if (DateTime.now().difference(lastCheck) < const Duration(days: 1)) {
          return;
        }
      }
    }

    final result = await UpdateService.instance.checkForUpdatesInBackground();
    // A failed check (e.g. no network) is ignored silently and not recorded,
    // so the next launch will try again.
    if (result == BackgroundUpdateCheck.failed ||
        result == BackgroundUpdateCheck.unsupported) {
      return;
    }

    // Record the successful check time so we don't check again for a day.
    _broker.dispatch(
      deviceId: 0,
      name: 'LastUpdateCheck',
      data: DateTime.now().millisecondsSinceEpoch,
    );

    if (!mounted) return;
    if (result == BackgroundUpdateCheck.updateAvailable) {
      _broker.logInfo('Update available, opening Check for Updates dialog');
      showDialog(context: context, builder: (context) => const UpdateDialog());
    }
  }

  void _onAbout() {
    _broker.logInfo('Opening About dialog');
    showDialog(context: context, builder: (context) => const HTAboutDialog());
  }

  void _onFirmwareUpdate() {
    final id = _currentRadioDeviceId;
    if (id <= 0 ||
        id == echoLinkDeviceId ||
        id == allStarDeviceId ||
        id == sdrRadioDeviceId) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).commonNoRadioConnected),
        ),
      );
      return;
    }
    showFirmwareUpdateDialog(context, id);
  }
}

// ============================================================================
// Tab Info
// ============================================================================

class _TabInfo {
  final String label;
  final String? assetPath;
  final IconData fallbackIcon;

  const _TabInfo(this.label, this.assetPath, this.fallbackIcon);

  Widget buildIcon({Color? color}) {
    final path = assetPath;
    if (label == 'MeshCore') return const MeshCoreTabIcon();
    if (label == 'SDR') return const SdrTabIcon();
    if (label == 'Timeline') return const TimelineTabIcon();
    if (path == null) return Icon(fallbackIcon, size: 32, color: color);
    return Image.asset(
      path,
      width: 32,
      height: 32,
      errorBuilder: (context, error, stackTrace) =>
          Icon(fallbackIcon, size: 32, color: color),
    );
  }
}
