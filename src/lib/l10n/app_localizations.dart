import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_it.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_pl.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('hi'),
    Locale('it'),
    Locale('ja'),
    Locale('pl'),
    Locale('zh'),
  ];

  /// No description provided for @sdrFeature.
  ///
  /// In en, this message translates to:
  /// **'SDR (RTL-SDR)'**
  String get sdrFeature;

  /// No description provided for @sdrHost.
  ///
  /// In en, this message translates to:
  /// **'rtl_tcp host'**
  String get sdrHost;

  /// No description provided for @sdrPort.
  ///
  /// In en, this message translates to:
  /// **'TCP port'**
  String get sdrPort;

  /// No description provided for @sdrTrustedNetwork.
  ///
  /// In en, this message translates to:
  /// **'rtl_tcp is not authenticated or encrypted. Use localhost or a trusted LAN.'**
  String get sdrTrustedNetwork;

  /// No description provided for @sdrConnectionError.
  ///
  /// In en, this message translates to:
  /// **'SDR connection error: {details}'**
  String sdrConnectionError(String details);

  /// No description provided for @sdrZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get sdrZoomIn;

  /// No description provided for @sdrZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get sdrZoomOut;

  /// No description provided for @sdrReconnectOnStartup.
  ///
  /// In en, this message translates to:
  /// **'Reconnect on startup'**
  String get sdrReconnectOnStartup;

  /// No description provided for @sdrInvalidValue.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid value.'**
  String get sdrInvalidValue;

  /// No description provided for @sdrSettings.
  ///
  /// In en, this message translates to:
  /// **'SDR Settings'**
  String get sdrSettings;

  /// No description provided for @sdrVfoTracking.
  ///
  /// In en, this message translates to:
  /// **'Track SDR Center'**
  String get sdrVfoTracking;

  /// No description provided for @sdrShowChannel.
  ///
  /// In en, this message translates to:
  /// **'Show in SDR'**
  String get sdrShowChannel;

  /// No description provided for @sdrFrequencyCorrection.
  ///
  /// In en, this message translates to:
  /// **'Correction (PPM)'**
  String get sdrFrequencyCorrection;

  /// No description provided for @sdrManualGain.
  ///
  /// In en, this message translates to:
  /// **'Manual tuner gain'**
  String get sdrManualGain;

  /// No description provided for @sdrGain.
  ///
  /// In en, this message translates to:
  /// **'Gain (dB)'**
  String get sdrGain;

  /// No description provided for @sdrDigitalAgc.
  ///
  /// In en, this message translates to:
  /// **'Digital AGC'**
  String get sdrDigitalAgc;

  /// No description provided for @sdrApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get sdrApply;

  /// No description provided for @sdrWaitingForIq.
  ///
  /// In en, this message translates to:
  /// **'Waiting for IQ samples...'**
  String get sdrWaitingForIq;

  /// No description provided for @sdrSetVfoA.
  ///
  /// In en, this message translates to:
  /// **'Set VFO A'**
  String get sdrSetVfoA;

  /// No description provided for @sdrSetVfoB.
  ///
  /// In en, this message translates to:
  /// **'Set VFO B'**
  String get sdrSetVfoB;

  /// No description provided for @sdrWaterfallHint.
  ///
  /// In en, this message translates to:
  /// **'Connect an RTL-SDR dongle or an rtl_tcp server to start the waterfall.'**
  String get sdrWaterfallHint;

  /// No description provided for @sdrSourceUsb.
  ///
  /// In en, this message translates to:
  /// **'USB dongle'**
  String get sdrSourceUsb;

  /// No description provided for @sdrSourceNetwork.
  ///
  /// In en, this message translates to:
  /// **'rtl_tcp server'**
  String get sdrSourceNetwork;

  /// No description provided for @sdrUsbDevice.
  ///
  /// In en, this message translates to:
  /// **'Dongle'**
  String get sdrUsbDevice;

  /// No description provided for @sdrUsbRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get sdrUsbRefresh;

  /// No description provided for @sdrUsbNoDevices.
  ///
  /// In en, this message translates to:
  /// **'No RTL-SDR dongle found. Plug it in, then select Refresh.'**
  String get sdrUsbNoDevices;

  /// No description provided for @sdrUsbNeedsDriverWindows.
  ///
  /// In en, this message translates to:
  /// **'Windows needs the WinUSB driver for this dongle. Run Zadig once, select \"Bulk-In, Interface (Interface 0)\", choose WinUSB and select Replace Driver.'**
  String get sdrUsbNeedsDriverWindows;

  /// No description provided for @sdrUsbDownloadZadig.
  ///
  /// In en, this message translates to:
  /// **'Download Zadig'**
  String get sdrUsbDownloadZadig;

  /// No description provided for @sdrUsbNeedsPermission.
  ///
  /// In en, this message translates to:
  /// **'No permission to open the dongle. Install the HTCommander deb or rpm package (or add a udev rule for USB ID 0bda:2838), then reconnect the dongle.'**
  String get sdrUsbNeedsPermission;

  /// No description provided for @sdrUsbBusy.
  ///
  /// In en, this message translates to:
  /// **'The dongle is in use by another application.'**
  String get sdrUsbBusy;

  /// No description provided for @sdrUsbDisconnected.
  ///
  /// In en, this message translates to:
  /// **'The dongle was disconnected.'**
  String get sdrUsbDisconnected;

  /// No description provided for @sdrOpenInSeparateWindow.
  ///
  /// In en, this message translates to:
  /// **'The SDR is open in a separate window.'**
  String get sdrOpenInSeparateWindow;

  /// No description provided for @sdrFmChannels.
  ///
  /// In en, this message translates to:
  /// **'FM Channels'**
  String get sdrFmChannels;

  /// No description provided for @sdrFmNoChannels.
  ///
  /// In en, this message translates to:
  /// **'No saved FM channels.'**
  String get sdrFmNoChannels;

  /// No description provided for @sdrFmAdd.
  ///
  /// In en, this message translates to:
  /// **'Add FM Channel'**
  String get sdrFmAdd;

  /// No description provided for @sdrFmEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit FM Channel'**
  String get sdrFmEdit;

  /// No description provided for @sdrFmSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get sdrFmSave;

  /// No description provided for @sdrFmSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save the FM channels.'**
  String get sdrFmSaveError;

  /// No description provided for @sdrFmEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enable channel'**
  String get sdrFmEnabled;

  /// No description provided for @sdrFmMonitor.
  ///
  /// In en, this message translates to:
  /// **'Monitor voice'**
  String get sdrFmMonitor;

  /// No description provided for @sdrFmStopMonitor.
  ///
  /// In en, this message translates to:
  /// **'Stop monitoring voice'**
  String get sdrFmStopMonitor;

  /// No description provided for @sdrFmNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a channel name.'**
  String get sdrFmNameRequired;

  /// No description provided for @sdrFmReservedName.
  ///
  /// In en, this message translates to:
  /// **'APRS is reserved and cannot be used as a Comms channel name.'**
  String get sdrFmReservedName;

  /// No description provided for @sdrFmUsage.
  ///
  /// In en, this message translates to:
  /// **'Usage'**
  String get sdrFmUsage;

  /// No description provided for @sdrFmNarrow.
  ///
  /// In en, this message translates to:
  /// **'Narrow FM'**
  String get sdrFmNarrow;

  /// No description provided for @sdrFmWide.
  ///
  /// In en, this message translates to:
  /// **'Wide FM'**
  String get sdrFmWide;

  /// No description provided for @sdrFmAfsk1200.
  ///
  /// In en, this message translates to:
  /// **'Comms (AFSK 1200)'**
  String get sdrFmAfsk1200;

  /// No description provided for @sdrFmPsk2400.
  ///
  /// In en, this message translates to:
  /// **'Comms (PSK 2400)'**
  String get sdrFmPsk2400;

  /// No description provided for @sdrFmOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Outside capture range'**
  String get sdrFmOutOfRange;

  /// No description provided for @sdrFmCapacity.
  ///
  /// In en, this message translates to:
  /// **'Active channel limit reached'**
  String get sdrFmCapacity;

  /// No description provided for @sdrFmSquelched.
  ///
  /// In en, this message translates to:
  /// **'Squelched'**
  String get sdrFmSquelched;

  /// No description provided for @sdrFmListening.
  ///
  /// In en, this message translates to:
  /// **'Listening'**
  String get sdrFmListening;

  /// No description provided for @meshBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get meshBlocked;

  /// No description provided for @meshBlockStation.
  ///
  /// In en, this message translates to:
  /// **'Block station'**
  String get meshBlockStation;

  /// No description provided for @meshUnblockStation.
  ///
  /// In en, this message translates to:
  /// **'Unblock station'**
  String get meshUnblockStation;

  /// No description provided for @meshNoBlockedStations.
  ///
  /// In en, this message translates to:
  /// **'No blocked stations'**
  String get meshNoBlockedStations;

  /// No description provided for @meshUserShort.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get meshUserShort;

  /// Prepares a reply mention in the composer without sending or resending a message.
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get meshReply;

  /// No description provided for @meshReact.
  ///
  /// In en, this message translates to:
  /// **'React'**
  String get meshReact;

  /// No description provided for @meshReplyConversationChanged.
  ///
  /// In en, this message translates to:
  /// **'The chat changed. Open the message menu in the current chat to reply.'**
  String get meshReplyConversationChanged;

  /// No description provided for @meshHideChat.
  ///
  /// In en, this message translates to:
  /// **'Hide chat'**
  String get meshHideChat;

  /// No description provided for @meshHideChatPrompt.
  ///
  /// In en, this message translates to:
  /// **'Hide this chat from the list? Its contact and message history are kept. New incoming messages will show it again.'**
  String get meshHideChatPrompt;

  /// No description provided for @meshRetries.
  ///
  /// In en, this message translates to:
  /// **'Retries'**
  String get meshRetries;

  /// No description provided for @meshHeardRepeats.
  ///
  /// In en, this message translates to:
  /// **'Heard repeats'**
  String get meshHeardRepeats;

  /// No description provided for @meshInvalidValue.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid value.'**
  String get meshInvalidValue;

  /// No description provided for @meshRadioTools.
  ///
  /// In en, this message translates to:
  /// **'Radio tools'**
  String get meshRadioTools;

  /// No description provided for @meshRouting.
  ///
  /// In en, this message translates to:
  /// **'Routing'**
  String get meshRouting;

  /// No description provided for @meshAutoRoute.
  ///
  /// In en, this message translates to:
  /// **'Auto (learned route, then flood)'**
  String get meshAutoRoute;

  /// No description provided for @meshFloodRoute.
  ///
  /// In en, this message translates to:
  /// **'Flood'**
  String get meshFloodRoute;

  /// No description provided for @meshDirectRoute.
  ///
  /// In en, this message translates to:
  /// **'Direct (zero hops)'**
  String get meshDirectRoute;

  /// No description provided for @meshManualRoute.
  ///
  /// In en, this message translates to:
  /// **'Manual path'**
  String get meshManualRoute;

  /// No description provided for @meshPathHex.
  ///
  /// In en, this message translates to:
  /// **'Hop hashes (hex)'**
  String get meshPathHex;

  /// No description provided for @meshHashWidth.
  ///
  /// In en, this message translates to:
  /// **'Bytes per hop'**
  String get meshHashWidth;

  /// No description provided for @meshRouteHistory.
  ///
  /// In en, this message translates to:
  /// **'Recent paths'**
  String get meshRouteHistory;

  /// No description provided for @meshStats.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get meshStats;

  /// No description provided for @meshTelemetry.
  ///
  /// In en, this message translates to:
  /// **'Telemetry'**
  String get meshTelemetry;

  /// No description provided for @meshPackets.
  ///
  /// In en, this message translates to:
  /// **'Packets'**
  String get meshPackets;

  /// No description provided for @meshPacketCapture.
  ///
  /// In en, this message translates to:
  /// **'Capture received packets'**
  String get meshPacketCapture;

  /// No description provided for @meshPacketCaptureHelp.
  ///
  /// In en, this message translates to:
  /// **'Keeps up to 100 received packets while this dialog is open. Packet data may contain names or locations. It is not saved to disk or decrypted.'**
  String get meshPacketCaptureHelp;

  /// No description provided for @meshRadioChangeWarning.
  ///
  /// In en, this message translates to:
  /// **'Changes apply immediately and can disconnect peers. Use frequencies and TX power permitted in your region. If a command fails, earlier changes may already have applied; refresh before retrying.'**
  String get meshRadioChangeWarning;

  /// No description provided for @meshRadioReboot.
  ///
  /// In en, this message translates to:
  /// **'Reboot radio'**
  String get meshRadioReboot;

  /// No description provided for @meshSyncClock.
  ///
  /// In en, this message translates to:
  /// **'Sync clock'**
  String get meshSyncClock;

  /// No description provided for @meshAllowNone.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get meshAllowNone;

  /// No description provided for @meshAllowContacts.
  ///
  /// In en, this message translates to:
  /// **'Per-contact permissions'**
  String get meshAllowContacts;

  /// No description provided for @meshAllowAll.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get meshAllowAll;

  /// No description provided for @meshLocationAdvert.
  ///
  /// In en, this message translates to:
  /// **'Include location in advertisements'**
  String get meshLocationAdvert;

  /// No description provided for @meshAutoAdd.
  ///
  /// In en, this message translates to:
  /// **'Automatically add discovered nodes'**
  String get meshAutoAdd;

  /// No description provided for @meshOverwrite.
  ///
  /// In en, this message translates to:
  /// **'Overwrite oldest when full'**
  String get meshOverwrite;

  /// No description provided for @meshPathToolsHelp.
  ///
  /// In en, this message translates to:
  /// **'Auto preserves learned routing and the final flood retry. Explicit overrides apply to every retry. Manual paths use complete 1-3 byte hop hashes; ambiguous prefixes are not verified node identities.'**
  String get meshPathToolsHelp;

  /// No description provided for @meshNoiseFloor.
  ///
  /// In en, this message translates to:
  /// **'Noise floor (dBm)'**
  String get meshNoiseFloor;

  /// No description provided for @meshTxAirtime.
  ///
  /// In en, this message translates to:
  /// **'TX airtime (s)'**
  String get meshTxAirtime;

  /// No description provided for @meshRxAirtime.
  ///
  /// In en, this message translates to:
  /// **'RX airtime (s)'**
  String get meshRxAirtime;

  /// No description provided for @meshUptime.
  ///
  /// In en, this message translates to:
  /// **'Uptime (s)'**
  String get meshUptime;

  /// No description provided for @meshBase.
  ///
  /// In en, this message translates to:
  /// **'Base'**
  String get meshBase;

  /// No description provided for @meshEnvironment.
  ///
  /// In en, this message translates to:
  /// **'Environment'**
  String get meshEnvironment;

  /// No description provided for @meshStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get meshStorage;

  /// No description provided for @meshManage.
  ///
  /// In en, this message translates to:
  /// **'Contacts and channels'**
  String get meshManage;

  /// No description provided for @meshDiscovery.
  ///
  /// In en, this message translates to:
  /// **'Discovery'**
  String get meshDiscovery;

  /// No description provided for @meshScanNearby.
  ///
  /// In en, this message translates to:
  /// **'Scan nearby'**
  String get meshScanNearby;

  /// No description provided for @meshSavedContacts.
  ///
  /// In en, this message translates to:
  /// **'Radio contacts'**
  String get meshSavedContacts;

  /// No description provided for @meshSaveToRadio.
  ///
  /// In en, this message translates to:
  /// **'Save to radio'**
  String get meshSaveToRadio;

  /// No description provided for @meshCopyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get meshCopyLink;

  /// No description provided for @meshShowChannelQr.
  ///
  /// In en, this message translates to:
  /// **'Show QR code'**
  String get meshShowChannelQr;

  /// No description provided for @meshChannelActions.
  ///
  /// In en, this message translates to:
  /// **'Channel actions'**
  String get meshChannelActions;

  /// No description provided for @meshContactActions.
  ///
  /// In en, this message translates to:
  /// **'Contact actions'**
  String get meshContactActions;

  /// No description provided for @meshChannelQrWarning.
  ///
  /// In en, this message translates to:
  /// **'Anyone with this code can read and send messages on the channel.'**
  String get meshChannelQrWarning;

  /// No description provided for @meshBroadcastContact.
  ///
  /// In en, this message translates to:
  /// **'Broadcast contact'**
  String get meshBroadcastContact;

  /// No description provided for @meshImportLink.
  ///
  /// In en, this message translates to:
  /// **'Import link'**
  String get meshImportLink;

  /// No description provided for @meshLink.
  ///
  /// In en, this message translates to:
  /// **'MeshCore link'**
  String get meshLink;

  /// No description provided for @meshHistorySearch.
  ///
  /// In en, this message translates to:
  /// **'Search history'**
  String get meshHistorySearch;

  /// No description provided for @meshLoadOlder.
  ///
  /// In en, this message translates to:
  /// **'Load older'**
  String get meshLoadOlder;

  /// No description provided for @meshSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search message text or sender'**
  String get meshSearchHint;

  /// No description provided for @meshNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching messages'**
  String get meshNoResults;

  /// No description provided for @meshWrongRadio.
  ///
  /// In en, this message translates to:
  /// **'This message belongs to a different companion radio.'**
  String get meshWrongRadio;

  /// No description provided for @meshRemoveRadioContactPrompt.
  ///
  /// In en, this message translates to:
  /// **'Remove this contact from the current radio? The shared address book and message history are kept. This radio will not automatically re-add the contact.'**
  String get meshRemoveRadioContactPrompt;

  /// No description provided for @meshUnreadCount.
  ///
  /// In en, this message translates to:
  /// **'{count} unread'**
  String meshUnreadCount(int count);

  /// No description provided for @sstvReportTitle.
  ///
  /// In en, this message translates to:
  /// **'SSTV signal report'**
  String get sstvReportTitle;

  /// No description provided for @sstvReportCompletion.
  ///
  /// In en, this message translates to:
  /// **'Decoded lines'**
  String get sstvReportCompletion;

  /// No description provided for @sstvReportComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get sstvReportComplete;

  /// No description provided for @sstvReportPartial.
  ///
  /// In en, this message translates to:
  /// **'Partial'**
  String get sstvReportPartial;

  /// No description provided for @sstvReportAudioDuration.
  ///
  /// In en, this message translates to:
  /// **'Measured audio'**
  String get sstvReportAudioDuration;

  /// No description provided for @sstvReportSampleRate.
  ///
  /// In en, this message translates to:
  /// **'Sample rate'**
  String get sstvReportSampleRate;

  /// No description provided for @sstvReportRms.
  ///
  /// In en, this message translates to:
  /// **'RMS audio level'**
  String get sstvReportRms;

  /// No description provided for @sstvReportPeak.
  ///
  /// In en, this message translates to:
  /// **'Peak audio level'**
  String get sstvReportPeak;

  /// No description provided for @sstvReportClipping.
  ///
  /// In en, this message translates to:
  /// **'Full-scale samples'**
  String get sstvReportClipping;

  /// No description provided for @sstvReportSyncCount.
  ///
  /// In en, this message translates to:
  /// **'Accepted sync pulses'**
  String get sstvReportSyncCount;

  /// No description provided for @sstvReportOffset.
  ///
  /// In en, this message translates to:
  /// **'Mean sync frequency offset'**
  String get sstvReportOffset;

  /// No description provided for @sstvReportTiming.
  ///
  /// In en, this message translates to:
  /// **'RMS sync timing error'**
  String get sstvReportTiming;

  /// No description provided for @sstvReportSilence.
  ///
  /// In en, this message translates to:
  /// **'Silence (-inf dBFS)'**
  String get sstvReportSilence;

  /// No description provided for @settingsAprsIsBulletins.
  ///
  /// In en, this message translates to:
  /// **'Receive bulletins and announcements'**
  String get settingsAprsIsBulletins;

  /// No description provided for @aprsAllBulletins.
  ///
  /// In en, this message translates to:
  /// **'All Bulletins'**
  String get aprsAllBulletins;

  /// No description provided for @aprsBulletins.
  ///
  /// In en, this message translates to:
  /// **'Bulletins'**
  String get aprsBulletins;

  /// No description provided for @aprsBulletinCleared.
  ///
  /// In en, this message translates to:
  /// **'Bulletin cleared'**
  String get aprsBulletinCleared;

  /// No description provided for @aprsBulletinReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Broadcast notices - read only'**
  String get aprsBulletinReadOnly;

  /// No description provided for @aprsPostBulletinMenu.
  ///
  /// In en, this message translates to:
  /// **'Post Bulletin...'**
  String get aprsPostBulletinMenu;

  /// No description provided for @aprsPostBulletinTitle.
  ///
  /// In en, this message translates to:
  /// **'Post APRS Bulletin'**
  String get aprsPostBulletinTitle;

  /// No description provided for @aprsPostBulletin.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get aprsPostBulletin;

  /// No description provided for @aprsBulletinType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get aprsBulletinType;

  /// No description provided for @aprsBulletinTypeGeneral.
  ///
  /// In en, this message translates to:
  /// **'General bulletin'**
  String get aprsBulletinTypeGeneral;

  /// No description provided for @aprsBulletinTypeGroup.
  ///
  /// In en, this message translates to:
  /// **'Group bulletin'**
  String get aprsBulletinTypeGroup;

  /// No description provided for @aprsBulletinTypeAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Announcement'**
  String get aprsBulletinTypeAnnouncement;

  /// No description provided for @aprsBulletinLine.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get aprsBulletinLine;

  /// No description provided for @aprsBulletinGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get aprsBulletinGroup;

  /// No description provided for @aprsBulletinText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get aprsBulletinText;

  /// No description provided for @aprsClearBulletinMenu.
  ///
  /// In en, this message translates to:
  /// **'Clear Bulletin...'**
  String get aprsClearBulletinMenu;

  /// No description provided for @aprsClearBulletinTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear APRS Bulletin'**
  String get aprsClearBulletinTitle;

  /// No description provided for @aprsClearBulletinHelp.
  ///
  /// In en, this message translates to:
  /// **'Sends an empty bulletin to clear the selected line at receiving stations.'**
  String get aprsClearBulletinHelp;

  /// No description provided for @aprsBulletinBytes.
  ///
  /// In en, this message translates to:
  /// **'{count}/67 bytes'**
  String aprsBulletinBytes(int count);

  /// No description provided for @aprsBulletinSendVia.
  ///
  /// In en, this message translates to:
  /// **'Send via'**
  String get aprsBulletinSendVia;

  /// No description provided for @aprsBulletinAddress.
  ///
  /// In en, this message translates to:
  /// **'Sent to {address} from your callsign'**
  String aprsBulletinAddress(String address);

  /// No description provided for @aprsBulletinHelp.
  ///
  /// In en, this message translates to:
  /// **'Bulletins are broadcast once and are not acknowledged. Posting the same line again replaces it.'**
  String get aprsBulletinHelp;

  /// No description provided for @aprsBulletinTooLong.
  ///
  /// In en, this message translates to:
  /// **'Bulletin text cannot exceed 67 bytes.'**
  String get aprsBulletinTooLong;

  /// No description provided for @otaSendBeacon.
  ///
  /// In en, this message translates to:
  /// **'Send Beacon'**
  String get otaSendBeacon;

  /// No description provided for @aprsWinlinkCommands.
  ///
  /// In en, this message translates to:
  /// **'APRSLink commands'**
  String get aprsWinlinkCommands;

  /// No description provided for @aprsJokeCommands.
  ///
  /// In en, this message translates to:
  /// **'JOKE commands'**
  String get aprsJokeCommands;

  /// No description provided for @aprsWinlinkListMail.
  ///
  /// In en, this message translates to:
  /// **'List pending mail'**
  String get aprsWinlinkListMail;

  /// No description provided for @aprsWinlinkReadMail.
  ///
  /// In en, this message translates to:
  /// **'Read mail'**
  String get aprsWinlinkReadMail;

  /// No description provided for @aprsWinlinkGateways.
  ///
  /// In en, this message translates to:
  /// **'Find 3 nearby gateways'**
  String get aprsWinlinkGateways;

  /// No description provided for @aprsWinlinkAliases.
  ///
  /// In en, this message translates to:
  /// **'List email aliases'**
  String get aprsWinlinkAliases;

  /// No description provided for @aprsWinlinkHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get aprsWinlinkHelp;

  /// No description provided for @aprsWinlinkInfo.
  ///
  /// In en, this message translates to:
  /// **'Service information'**
  String get aprsWinlinkInfo;

  /// No description provided for @aprsWinlinkLogoff.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get aprsWinlinkLogoff;

  /// No description provided for @aprsWinlinkMessageNumber.
  ///
  /// In en, this message translates to:
  /// **'Message number from the latest L list'**
  String get aprsWinlinkMessageNumber;

  /// No description provided for @aprsWinlinkReplaceDraft.
  ///
  /// In en, this message translates to:
  /// **'This replaces your current draft. Review the command, then press Send; nothing is sent automatically.'**
  String get aprsWinlinkReplaceDraft;

  /// No description provided for @aprsWinlinkPrepareResponse.
  ///
  /// In en, this message translates to:
  /// **'Prepare login response'**
  String get aprsWinlinkPrepareResponse;

  /// No description provided for @aprsWinlinkPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Set your Winlink password in Settings first. In the hosted browser, prepare this response in the host app; its password is never shared with the browser.'**
  String get aprsWinlinkPasswordRequired;

  /// No description provided for @aprsWinlinkInvalidPassword.
  ///
  /// In en, this message translates to:
  /// **'The saved Winlink password is too short for this challenge or contains a requested character that cannot be sent via APRS. Check your password in Settings.'**
  String get aprsWinlinkInvalidPassword;

  /// No description provided for @otaCommands.
  ///
  /// In en, this message translates to:
  /// **'OTA commands'**
  String get otaCommands;

  /// No description provided for @otaGridCenterTitle.
  ///
  /// In en, this message translates to:
  /// **'{grid} - grid center (approximate)'**
  String otaGridCenterTitle(String grid);

  /// No description provided for @otaInfoQsos.
  ///
  /// In en, this message translates to:
  /// **'Confirmed QSOs: {count}'**
  String otaInfoQsos(int count);

  /// No description provided for @otaInfoWaiting.
  ///
  /// In en, this message translates to:
  /// **'Awaiting QSL: {count}'**
  String otaInfoWaiting(int count);

  /// No description provided for @otaInfoPoints.
  ///
  /// In en, this message translates to:
  /// **'Points: {count}'**
  String otaInfoPoints(int count);

  /// No description provided for @otaStartPosition.
  ///
  /// In en, this message translates to:
  /// **'Position that started the op (not live)'**
  String get otaStartPosition;

  /// No description provided for @otaNoPosition.
  ///
  /// In en, this message translates to:
  /// **'No position reported'**
  String get otaNoPosition;

  /// No description provided for @otaTitle.
  ///
  /// In en, this message translates to:
  /// **'APRS OTA'**
  String get otaTitle;

  /// No description provided for @otaCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse OTA tools'**
  String get otaCollapse;

  /// No description provided for @otaExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand OTA tools'**
  String get otaExpand;

  /// No description provided for @otaCheckSetup.
  ///
  /// In en, this message translates to:
  /// **'Check setup'**
  String get otaCheckSetup;

  /// No description provided for @otaFindOps.
  ///
  /// In en, this message translates to:
  /// **'Find ops'**
  String get otaFindOps;

  /// No description provided for @otaHost.
  ///
  /// In en, this message translates to:
  /// **'Host an op'**
  String get otaHost;

  /// No description provided for @otaChase.
  ///
  /// In en, this message translates to:
  /// **'Chase'**
  String get otaChase;

  /// No description provided for @otaDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get otaDetails;

  /// No description provided for @otaBeaconSettings.
  ///
  /// In en, this message translates to:
  /// **'Beacon settings'**
  String get otaBeaconSettings;

  /// No description provided for @otaHandbook.
  ///
  /// In en, this message translates to:
  /// **'Handbook'**
  String get otaHandbook;

  /// No description provided for @otaMyActivity.
  ///
  /// In en, this message translates to:
  /// **'My activity'**
  String get otaMyActivity;

  /// No description provided for @otaEndOp.
  ///
  /// In en, this message translates to:
  /// **'End op'**
  String get otaEndOp;

  /// No description provided for @otaViewOp.
  ///
  /// In en, this message translates to:
  /// **'View op'**
  String get otaViewOp;

  /// No description provided for @otaOnAir.
  ///
  /// In en, this message translates to:
  /// **'Ops reported on the air'**
  String get otaOnAir;

  /// No description provided for @otaGuide.
  ///
  /// In en, this message translates to:
  /// **'Commands stay in this OTA thread. CHASE needs a position report; the host\'s QSL completes the contact. An APRS ACK confirms delivery, not a QSO. Queries are manual and share the bot\'s rate limits.'**
  String get otaGuide;

  /// No description provided for @otaPositionHelp.
  ///
  /// In en, this message translates to:
  /// **'Send a native APRS position report within 5 minutes, from the same callsign and SSID. A typed grid does not count. Hosting requires both the command and beacon to reach OTA over RF. Check the beacon path separately; your location will be public.'**
  String get otaPositionHelp;

  /// No description provided for @otaWaitingPosition.
  ///
  /// In en, this message translates to:
  /// **'Waiting for position from {station} (5-minute window; delivery may be delayed)'**
  String otaWaitingPosition(String station);

  /// No description provided for @otaWaitingQsl.
  ///
  /// In en, this message translates to:
  /// **'Chasing {station}: waiting for host QSL'**
  String otaWaitingQsl(String station);

  /// No description provided for @otaPendingQsl.
  ///
  /// In en, this message translates to:
  /// **'Relayed from {station}: waiting for your QSL'**
  String otaPendingQsl(String station);

  /// No description provided for @otaConfirmed.
  ///
  /// In en, this message translates to:
  /// **'QSO confirmed by {station}'**
  String otaConfirmed(String station);

  /// No description provided for @otaHosting.
  ///
  /// In en, this message translates to:
  /// **'Hosting: {station}'**
  String otaHosting(String station);

  /// No description provided for @otaNotHosting.
  ///
  /// In en, this message translates to:
  /// **'{station} has no active op'**
  String otaNotHosting(String station);

  /// No description provided for @otaMinutes.
  ///
  /// In en, this message translates to:
  /// **'Approximately {minutes} min left'**
  String otaMinutes(int minutes);

  /// No description provided for @otaTimer.
  ///
  /// In en, this message translates to:
  /// **'OTA reported {minutes} min left, {cap} min to the 2-hour cap'**
  String otaTimer(int minutes, int cap);

  /// No description provided for @otaStats.
  ///
  /// In en, this message translates to:
  /// **'{qsos} QSOs, {waiting} awaiting QSL, {points} points'**
  String otaStats(int qsos, int waiting, int points);

  /// No description provided for @otaPages.
  ///
  /// In en, this message translates to:
  /// **'{received}/{pages} pages received; showing {shown}/{total} stations'**
  String otaPages(int received, int pages, int shown, int total);

  /// No description provided for @otaNoneReported.
  ///
  /// In en, this message translates to:
  /// **'No stations reported in this response'**
  String get otaNoneReported;

  /// No description provided for @otaUncertain.
  ///
  /// In en, this message translates to:
  /// **'Conflicting response pages. Refresh before using this list.'**
  String get otaUncertain;

  /// No description provided for @otaStale.
  ///
  /// In en, this message translates to:
  /// **'Status may be stale; request an update'**
  String get otaStale;

  /// No description provided for @otaOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to open the APRS OTA website.'**
  String get otaOpenFailed;

  /// No description provided for @otaPrepareCommand.
  ///
  /// In en, this message translates to:
  /// **'Prepare OTA command'**
  String get otaPrepareCommand;

  /// No description provided for @otaCommand.
  ///
  /// In en, this message translates to:
  /// **'Message to OTA'**
  String get otaCommand;

  /// No description provided for @otaCommandHelp.
  ///
  /// In en, this message translates to:
  /// **'Edit the command or add a greeting. Use command puts it in the composer; press Send when ready.'**
  String get otaCommandHelp;

  /// No description provided for @otaUseCommand.
  ///
  /// In en, this message translates to:
  /// **'Use command'**
  String get otaUseCommand;

  /// No description provided for @otaReplaceDraft.
  ///
  /// In en, this message translates to:
  /// **'Using this command will replace your current draft.'**
  String get otaReplaceDraft;

  /// No description provided for @otaBlastWarning.
  ///
  /// In en, this message translates to:
  /// **'BLAST sends many messages over a shared RF channel. Add your text and use sparingly.'**
  String get otaBlastWarning;

  /// No description provided for @otaDoneWarning.
  ///
  /// In en, this message translates to:
  /// **'While hosting, every DONE ends your own op, even if you add another host\'s callsign. The sign-off is saved, not sent to chasers.'**
  String get otaDoneWarning;

  /// No description provided for @otaRfRequired.
  ///
  /// In en, this message translates to:
  /// **'HOST and host QSL use RF only. A connected, available APRS radio is required; there is no internet fallback. Beacon routing is independent.'**
  String get otaRfRequired;

  /// No description provided for @otaUnavailable.
  ///
  /// In en, this message translates to:
  /// **'OTA transmission is not available. Check your callsign, radio, transmit permission, and selected link.'**
  String get otaUnavailable;

  /// No description provided for @otaSingleMessage.
  ///
  /// In en, this message translates to:
  /// **'OTA commands must fit in one APRS message. Shorten the text; commands cannot be split into parts.'**
  String get otaSingleMessage;

  /// No description provided for @otaCooldown.
  ///
  /// In en, this message translates to:
  /// **'OTA query/command cooldown: wait approximately {seconds} seconds. Other clients may also use your bot budget.'**
  String otaCooldown(int seconds);

  /// No description provided for @mapWeatherRadar.
  ///
  /// In en, this message translates to:
  /// **'Weather radar (US)'**
  String get mapWeatherRadar;

  /// No description provided for @mapLayers.
  ///
  /// In en, this message translates to:
  /// **'Layers'**
  String get mapLayers;

  /// No description provided for @mapLayerTracks.
  ///
  /// In en, this message translates to:
  /// **'APRS Tracks'**
  String get mapLayerTracks;

  /// No description provided for @mapLayerAirplanes.
  ///
  /// In en, this message translates to:
  /// **'Airplanes'**
  String get mapLayerAirplanes;

  /// No description provided for @mapLayerAprsIs.
  ///
  /// In en, this message translates to:
  /// **'APRS-IS'**
  String get mapLayerAprsIs;

  /// No description provided for @mapLayerAprsRf.
  ///
  /// In en, this message translates to:
  /// **'APRS-RF'**
  String get mapLayerAprsRf;

  /// No description provided for @mapLayerWinlinkGateways.
  ///
  /// In en, this message translates to:
  /// **'Winlink Gateways'**
  String get mapLayerWinlinkGateways;

  /// No description provided for @mapLayerMeshCore.
  ///
  /// In en, this message translates to:
  /// **'MeshCore Stations'**
  String get mapLayerMeshCore;

  /// No description provided for @mapWeatherRadarLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading radar...'**
  String get mapWeatherRadarLoading;

  /// No description provided for @mapWeatherRadarOffline.
  ///
  /// In en, this message translates to:
  /// **'Radar hidden in offline mode'**
  String get mapWeatherRadarOffline;

  /// No description provided for @mapWeatherRadarPaused.
  ///
  /// In en, this message translates to:
  /// **'Radar paused'**
  String get mapWeatherRadarPaused;

  /// No description provided for @mapWeatherRadarUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Radar unavailable; retrying every 5 minutes'**
  String get mapWeatherRadarUnavailable;

  /// No description provided for @mapWeatherRadarStale.
  ///
  /// In en, this message translates to:
  /// **'Radar is 15+ minutes old; hidden'**
  String get mapWeatherRadarStale;

  /// No description provided for @mapWeatherRadarTilesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Some radar tiles are unavailable'**
  String get mapWeatherRadarTilesUnavailable;

  /// No description provided for @mapWeatherRadarRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Refresh failed; showing previous radar'**
  String get mapWeatherRadarRefreshFailed;

  /// No description provided for @mapWeatherRadarTime.
  ///
  /// In en, this message translates to:
  /// **'Observed: {time} UTC'**
  String mapWeatherRadarTime(String time);

  /// No description provided for @mapWeatherRadarOpacity.
  ///
  /// In en, this message translates to:
  /// **'Opacity'**
  String get mapWeatherRadarOpacity;

  /// No description provided for @mapWeatherRadarLegend.
  ///
  /// In en, this message translates to:
  /// **'NEXRAD base reflectivity legend in dBZ'**
  String get mapWeatherRadarLegend;

  /// No description provided for @commsTransferFile.
  ///
  /// In en, this message translates to:
  /// **'Send File...'**
  String get commsTransferFile;

  /// No description provided for @fileTransferChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get fileTransferChoose;

  /// No description provided for @fileTransferCallsign.
  ///
  /// In en, this message translates to:
  /// **'Destination callsign (including SSID)'**
  String get fileTransferCallsign;

  /// No description provided for @fileTransferTransmit.
  ///
  /// In en, this message translates to:
  /// **'Transmit'**
  String get fileTransferTransmit;

  /// No description provided for @fileTransferAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get fileTransferAccept;

  /// No description provided for @fileTransferReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get fileTransferReject;

  /// No description provided for @fileTransferResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get fileTransferResume;

  /// No description provided for @fileTransferSave.
  ///
  /// In en, this message translates to:
  /// **'Save file...'**
  String get fileTransferSave;

  /// No description provided for @fileTransferWarning.
  ///
  /// In en, this message translates to:
  /// **'Uses PACSAT over AX.25. Agree a dedicated packet frequency with the other station first. Do not transfer files on the shared APRS channel. Maximum file size: 64 KiB.'**
  String get fileTransferWarning;

  /// No description provided for @fileTransferQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get fileTransferQueued;

  /// No description provided for @fileTransferOutgoingOffer.
  ///
  /// In en, this message translates to:
  /// **'Waiting for acceptance'**
  String get fileTransferOutgoingOffer;

  /// No description provided for @fileTransferIncomingOffer.
  ///
  /// In en, this message translates to:
  /// **'File offer'**
  String get fileTransferIncomingOffer;

  /// No description provided for @fileTransferReceiving.
  ///
  /// In en, this message translates to:
  /// **'Receiving'**
  String get fileTransferReceiving;

  /// No description provided for @fileTransferSending.
  ///
  /// In en, this message translates to:
  /// **'Transmitting'**
  String get fileTransferSending;

  /// No description provided for @fileTransferVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying and saving'**
  String get fileTransferVerifying;

  /// No description provided for @fileTransferCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get fileTransferCompleted;

  /// No description provided for @fileTransferRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get fileTransferRejected;

  /// No description provided for @fileTransferCanceled.
  ///
  /// In en, this message translates to:
  /// **'Canceled'**
  String get fileTransferCanceled;

  /// No description provided for @fileTransferCancelNote.
  ///
  /// In en, this message translates to:
  /// **'A packet already submitted to the radio may still transmit.'**
  String get fileTransferCancelNote;

  /// No description provided for @fileTransferNoResponse.
  ///
  /// In en, this message translates to:
  /// **'No response'**
  String get fileTransferNoResponse;

  /// No description provided for @fileTransferPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get fileTransferPaused;

  /// No description provided for @fileTransferExpired.
  ///
  /// In en, this message translates to:
  /// **'Offer expired'**
  String get fileTransferExpired;

  /// No description provided for @fileTransferFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get fileTransferFailed;

  /// No description provided for @fileTransferSize.
  ///
  /// In en, this message translates to:
  /// **'{original} bytes original / {sent} bytes over radio'**
  String fileTransferSize(int original, int sent);

  /// No description provided for @fileTransferProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} bytes confirmed'**
  String fileTransferProgress(int done, int total);

  /// No description provided for @fileTransferError.
  ///
  /// In en, this message translates to:
  /// **'File transfer: {detail}'**
  String fileTransferError(String detail);

  /// No description provided for @fileTransferTooLarge.
  ///
  /// In en, this message translates to:
  /// **'File exceeds 64 KiB'**
  String get fileTransferTooLarge;

  /// No description provided for @fileTransferUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'No queue confirmation. Check the chat before transmitting again.'**
  String get fileTransferUnconfirmed;

  /// No description provided for @fileTransferSelectedFile.
  ///
  /// In en, this message translates to:
  /// **'{name} ({size} bytes)'**
  String fileTransferSelectedFile(String name, int size);

  /// No description provided for @aprsOutbox.
  ///
  /// In en, this message translates to:
  /// **'APRS outbox'**
  String get aprsOutbox;

  /// No description provided for @aprsLinkAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get aprsLinkAutomatic;

  /// No description provided for @aprsLinkRfOnly.
  ///
  /// In en, this message translates to:
  /// **'RF only'**
  String get aprsLinkRfOnly;

  /// No description provided for @aprsLinkInternetOnly.
  ///
  /// In en, this message translates to:
  /// **'Internet only'**
  String get aprsLinkInternetOnly;

  /// No description provided for @aprsLinkBoth.
  ///
  /// In en, this message translates to:
  /// **'RF + internet'**
  String get aprsLinkBoth;

  /// No description provided for @aprsObservations.
  ///
  /// In en, this message translates to:
  /// **'Receive observations'**
  String get aprsObservations;

  /// No description provided for @aprsObservationsHelp.
  ///
  /// In en, this message translates to:
  /// **'Last 1,000 decoder observations. Historical records never establish live RF reachability.'**
  String get aprsObservationsHelp;

  /// No description provided for @aprsObservationDirect.
  ///
  /// In en, this message translates to:
  /// **'Direct RF'**
  String get aprsObservationDirect;

  /// No description provided for @aprsObservationDigipeated.
  ///
  /// In en, this message translates to:
  /// **'Digipeated RF'**
  String get aprsObservationDigipeated;

  /// No description provided for @aprsObservationThirdParty.
  ///
  /// In en, this message translates to:
  /// **'Third-party packet'**
  String get aprsObservationThirdParty;

  /// No description provided for @aprsObservationLoopback.
  ///
  /// In en, this message translates to:
  /// **'Loopback'**
  String get aprsObservationLoopback;

  /// No description provided for @aprsObservationInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid APRS'**
  String get aprsObservationInvalid;

  /// No description provided for @aprsObservationLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get aprsObservationLive;

  /// No description provided for @aprsObservationHistory.
  ///
  /// In en, this message translates to:
  /// **'Historical'**
  String get aprsObservationHistory;

  /// No description provided for @aprsObservationPending.
  ///
  /// In en, this message translates to:
  /// **'Not archived yet'**
  String get aprsObservationPending;

  /// No description provided for @aprsObservationSameDecoder.
  ///
  /// In en, this message translates to:
  /// **'Repeated decode on this link'**
  String get aprsObservationSameDecoder;

  /// No description provided for @aprsObservationOtherDecoder.
  ///
  /// In en, this message translates to:
  /// **'Another decoder on this link'**
  String get aprsObservationOtherDecoder;

  /// No description provided for @aprsObservationStorageError.
  ///
  /// In en, this message translates to:
  /// **'Observation archive error: {detail}'**
  String aprsObservationStorageError(String detail);

  /// No description provided for @aprsQueueUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'No queue confirmation received. Your draft was kept; check the outbox before resending.'**
  String get aprsQueueUnconfirmed;

  /// No description provided for @aprsOutboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'No outgoing APRS messages'**
  String get aprsOutboxEmpty;

  /// No description provided for @aprsDeliveryQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get aprsDeliveryQueued;

  /// No description provided for @aprsDeliverySent.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get aprsDeliverySent;

  /// No description provided for @aprsDeliveryDigipeated.
  ///
  /// In en, this message translates to:
  /// **'Heard via digipeater'**
  String get aprsDeliveryDigipeated;

  /// No description provided for @aprsDeliveryDelivered.
  ///
  /// In en, this message translates to:
  /// **'Acknowledged'**
  String get aprsDeliveryDelivered;

  /// No description provided for @aprsDeliveryRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get aprsDeliveryRejected;

  /// No description provided for @aprsDeliveryFailed.
  ///
  /// In en, this message translates to:
  /// **'No acknowledgement'**
  String get aprsDeliveryFailed;

  /// No description provided for @aprsDeliveryPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get aprsDeliveryPaused;

  /// No description provided for @aprsDeliveryStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get aprsDeliveryStopped;

  /// No description provided for @aprsRetryResume.
  ///
  /// In en, this message translates to:
  /// **'Retry / resume'**
  String get aprsRetryResume;

  /// No description provided for @aprsStopRetries.
  ///
  /// In en, this message translates to:
  /// **'Stop retries'**
  String get aprsStopRetries;

  /// No description provided for @aprsStopNote.
  ///
  /// In en, this message translates to:
  /// **'Submitted is not proof of delivery. Stopping prevents retries; a copy already submitted may still transmit.'**
  String get aprsStopNote;

  /// No description provided for @aprsRetrySettings.
  ///
  /// In en, this message translates to:
  /// **'Retry defaults for new messages'**
  String get aprsRetrySettings;

  /// No description provided for @aprsRetryAttempts.
  ///
  /// In en, this message translates to:
  /// **'Total attempts'**
  String get aprsRetryAttempts;

  /// No description provided for @aprsRetrySeconds.
  ///
  /// In en, this message translates to:
  /// **'Base delay (seconds)'**
  String get aprsRetrySeconds;

  /// No description provided for @aprsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter an APRS message.'**
  String get aprsEmptyMessage;

  /// No description provided for @aprsControlChars.
  ///
  /// In en, this message translates to:
  /// **'APRS messages cannot contain control characters such as line breaks or tabs.'**
  String get aprsControlChars;

  /// No description provided for @aprsReservedText.
  ///
  /// In en, this message translates to:
  /// **'APRS message text cannot contain braces, a vertical bar or a tilde.'**
  String get aprsReservedText;

  /// No description provided for @aprsTooLong.
  ///
  /// In en, this message translates to:
  /// **'The APRS message exceeds the 20-part limit.'**
  String get aprsTooLong;

  /// No description provided for @aprsInvalidAddress.
  ///
  /// In en, this message translates to:
  /// **'Invalid APRS callsign, destination or route.'**
  String get aprsInvalidAddress;

  /// No description provided for @aprsSendFailed.
  ///
  /// In en, this message translates to:
  /// **'APRS request failed: {detail}'**
  String aprsSendFailed(String detail);

  /// No description provided for @tipsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tips'**
  String get tipsTitle;

  /// No description provided for @tipsShowOnStart.
  ///
  /// In en, this message translates to:
  /// **'Show on start'**
  String get tipsShowOnStart;

  /// No description provided for @tipsPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get tipsPrevious;

  /// No description provided for @tipsNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get tipsNext;

  /// No description provided for @tipsDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get tipsDone;

  /// No description provided for @tipsTodo.
  ///
  /// In en, this message translates to:
  /// **'Todo'**
  String get tipsTodo;

  /// No description provided for @tipsOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings / {tab}'**
  String tipsOpenSettings(String tab);

  /// No description provided for @tipsOpenFeature.
  ///
  /// In en, this message translates to:
  /// **'Open {feature}'**
  String tipsOpenFeature(String feature);

  /// No description provided for @tipsPosition.
  ///
  /// In en, this message translates to:
  /// **'Tip #{current}'**
  String tipsPosition(int current);

  /// No description provided for @tipsLicenseTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock HTCommander\'s transmit features'**
  String get tipsLicenseTitle;

  /// No description provided for @tipsLicenseBody.
  ///
  /// In en, this message translates to:
  /// **'If you have an amateur radio license, enter your callsign and choose a station ID from 0 to 15 in Settings / License. Select \"Enable transmit\" and save. This unlocks messaging, Winlink mail, terminal, BBS and other transmit features. Only enable transmission when your license permits it.'**
  String get tipsLicenseBody;

  /// No description provided for @tipsWinlinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up Winlink email'**
  String get tipsWinlinkTitle;

  /// No description provided for @tipsWinlinkBody.
  ///
  /// In en, this message translates to:
  /// **'Create a Winlink.org account for your callsign, then enter your Winlink account password in Settings / Winlink and save. With your callsign and transmit permission configured, this enables the Mail tab. Your Winlink password is different from an APRS-IS passcode.'**
  String get tipsWinlinkBody;

  /// No description provided for @tipsAprsIsTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect to APRS over the internet'**
  String get tipsAprsIsTitle;

  /// No description provided for @tipsAprsIsBody.
  ///
  /// In en, this message translates to:
  /// **'In Settings / APRS, enable APRS-IS, choose a server region and enter the APRS-IS passcode for your licensed callsign. Choose a receive range and save. APRS-IS lets you follow nearby stations and exchange APRS messages over the internet without a local radio gateway.'**
  String get tipsAprsIsBody;

  /// No description provided for @tipsPushTitle.
  ///
  /// In en, this message translates to:
  /// **'Receive APRS push notifications'**
  String get tipsPushTitle;

  /// No description provided for @tipsPushBody.
  ///
  /// In en, this message translates to:
  /// **'On Android or iOS, first enable APRS-IS with a valid passcode. Then enable APRS cloud notifications in Settings / APRS and allow notifications when prompted. Messages addressed to your station can then notify you while the app is in the background. This option is not available on desktop or web.'**
  String get tipsPushBody;

  /// No description provided for @tipsSatelliteTitle.
  ///
  /// In en, this message translates to:
  /// **'Explore satellite mode'**
  String get tipsSatelliteTitle;

  /// No description provided for @tipsSatelliteBody.
  ///
  /// In en, this message translates to:
  /// **'Enable satellite support in Settings / Application to reveal the Satellite tab. Set your location in Settings / License or use GPS so pass predictions are for your station. Open Satellite to explore upcoming passes and supported radio tracking features.'**
  String get tipsSatelliteBody;

  /// No description provided for @tipsFccTitle.
  ///
  /// In en, this message translates to:
  /// **'Look up US amateur callsigns offline'**
  String get tipsFccTitle;

  /// No description provided for @tipsFccBody.
  ///
  /// In en, this message translates to:
  /// **'Open Callsign Lookup from the Help menu and download the FCC callsign database. You can then look up US amateur operators without an internet connection. Keep the database updated for recent license changes. Offline database downloads are available in native apps, not web browsers.'**
  String get tipsFccBody;

  /// No description provided for @tipsGatewaysTitle.
  ///
  /// In en, this message translates to:
  /// **'Find Winlink gateways offline'**
  String get tipsGatewaysTitle;

  /// No description provided for @tipsGatewaysBody.
  ///
  /// In en, this message translates to:
  /// **'In Settings / Winlink, download the offline Winlink gateway directory before going off-grid. In Map, enable Show Winlink Gateways to find nearby gateways and their frequencies. Select a compatible gateway to sync mail. Downloads require internet access and are not available on web.'**
  String get tipsGatewaysBody;

  /// No description provided for @tipsSpeechTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn received speech into text'**
  String get tipsSpeechTitle;

  /// No description provided for @tipsSpeechBody.
  ///
  /// In en, this message translates to:
  /// **'On supported audio platforms, open Settings / Comms to configure speech-to-text. On desktop, choose and download a recognition model and select its language. Android uses its on-device recognizer. In Comms, enable speech-to-text and receive radio audio to see transcriptions. Recognition availability depends on your device; it is not supported on web or iOS.'**
  String get tipsSpeechBody;

  /// No description provided for @tipsFirstMailTitle.
  ///
  /// In en, this message translates to:
  /// **'Send your first Winlink email'**
  String get tipsFirstMailTitle;

  /// No description provided for @tipsFirstMailBody.
  ///
  /// In en, this message translates to:
  /// **'After setting up your Winlink account, open Mail and compose a short test email. Queue it for sending, then sync with a compatible Winlink gateway. You can also select a gateway on the Map and choose Sync mail. Keep messages and attachments small for faster radio transfers.'**
  String get tipsFirstMailBody;

  /// No description provided for @tipsWeatherTitle.
  ///
  /// In en, this message translates to:
  /// **'Get a weather report using APRS'**
  String get tipsWeatherTitle;

  /// No description provided for @tipsWeatherBody.
  ///
  /// In en, this message translates to:
  /// **'With your callsign and transmit permission configured, open the APRS tab\'s menu and choose Weather Report. Select a location, time and report type, then send the request to WxBot. You need an APRS path to the service, through APRS-IS or a radio gateway; replies appear as APRS messages.'**
  String get tipsWeatherBody;

  /// No description provided for @tipsSmsTitle.
  ///
  /// In en, this message translates to:
  /// **'Send an SMS using APRS'**
  String get tipsSmsTitle;

  /// No description provided for @tipsSmsBody.
  ///
  /// In en, this message translates to:
  /// **'Open the APRS tab\'s menu and choose APRS SMS. Enter a supported phone number and a short message. The recipient must first opt in to the gateway service using the link in the SMS dialog. An APRS path to the service is required. Supported countries and number formats are explained in the dialog.'**
  String get tipsSmsBody;

  /// No description provided for @tipsLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Set your station\'s location'**
  String get tipsLocationTitle;

  /// No description provided for @tipsLocationBody.
  ///
  /// In en, this message translates to:
  /// **'In Settings / License, choose a manual location or an available GPS source. A correct location makes APRS maps, nearby gateway searches and satellite pass predictions more useful. Update a manual location when you move.'**
  String get tipsLocationBody;

  /// No description provided for @tipsContactsTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep useful stations in Contacts'**
  String get tipsContactsTitle;

  /// No description provided for @tipsContactsBody.
  ///
  /// In en, this message translates to:
  /// **'Use Contacts to save stations you message or connect to often. Add useful APRS stations, Winlink gateways and packet stations so you can find them again quickly instead of retyping callsigns.'**
  String get tipsContactsBody;

  /// No description provided for @tipsPacketsTitle.
  ///
  /// In en, this message translates to:
  /// **'See what is happening on the air'**
  String get tipsPacketsTitle;

  /// No description provided for @tipsPacketsBody.
  ///
  /// In en, this message translates to:
  /// **'Open Packets to inspect received packet traffic and decoded data. This is useful when learning APRS or troubleshooting a radio connection. Receive-only listening does not require enabling transmit.'**
  String get tipsPacketsBody;

  /// No description provided for @commsOriginalSpeech.
  ///
  /// In en, this message translates to:
  /// **'Original speech recognition'**
  String get commsOriginalSpeech;

  /// No description provided for @commsSpeechDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Speech-to-text: queued audio {queueMs} ms; last decode {decodeMs} ms'**
  String commsSpeechDiagnostics(int queueMs, int decodeMs);

  /// No description provided for @settingsCustomMapEnabled.
  ///
  /// In en, this message translates to:
  /// **'Use custom map source'**
  String get settingsCustomMapEnabled;

  /// No description provided for @settingsCustomMapUrl.
  ///
  /// In en, this message translates to:
  /// **'Map tile URL'**
  String get settingsCustomMapUrl;

  /// No description provided for @settingsCustomMapAttribution.
  ///
  /// In en, this message translates to:
  /// **'Attribution (optional)'**
  String get settingsCustomMapAttribution;

  /// No description provided for @settingsCustomMapHelp.
  ///
  /// In en, this message translates to:
  /// **'Use a raster XYZ tile URL in Web Mercator (PNG, JPEG or WebP). Follow the provider\'s attribution and usage terms; download offline maps only if permitted. On web, the server must allow CORS and HTTPS pages require HTTPS tiles. Custom tiles keep their original colors in dark mode.'**
  String get settingsCustomMapHelp;

  /// No description provided for @settingsCustomMapInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid HTTP/HTTPS raster XYZ URL containing all three coordinate placeholders shown in the example. HTTPS web pages require HTTPS tiles.'**
  String get settingsCustomMapInvalid;

  /// No description provided for @mapDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Map download failed. Some tiles may not be cached; check the Debug tab and try again.'**
  String get mapDownloadFailed;

  /// The application product name. Do not translate.
  ///
  /// In en, this message translates to:
  /// **'Handi-Talkie Commander'**
  String get appTitle;

  /// Top-level File menu label (labeled 'Radio' on macOS).
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get menuFile;

  /// Menu item to connect to a radio.
  ///
  /// In en, this message translates to:
  /// **'Connect...'**
  String get menuConnect;

  /// Menu item to disconnect from a radio.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get menuDisconnect;

  /// Menu item that opens the settings dialog.
  ///
  /// In en, this message translates to:
  /// **'Settings...'**
  String get menuSettings;

  /// Menu item that quits the application.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get menuExit;

  /// Submenu listing connected radios so the user can pick the preferred (active) one.
  ///
  /// In en, this message translates to:
  /// **'Radios'**
  String get menuRadios;

  /// No description provided for @menuDualWatch.
  ///
  /// In en, this message translates to:
  /// **'Dual-Watch'**
  String get menuDualWatch;

  /// No description provided for @menuScan.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get menuScan;

  /// No description provided for @menuRegions.
  ///
  /// In en, this message translates to:
  /// **'Regions'**
  String get menuRegions;

  /// File/Radio menu item that opens the FM broadcast radio control dialog.
  ///
  /// In en, this message translates to:
  /// **'FM Radio...'**
  String get menuFmRadio;

  /// No description provided for @menuExportChannels.
  ///
  /// In en, this message translates to:
  /// **'Export Channels...'**
  String get menuExportChannels;

  /// No description provided for @menuImportChannels.
  ///
  /// In en, this message translates to:
  /// **'Import Channels...'**
  String get menuImportChannels;

  /// No description provided for @menuMacRadio.
  ///
  /// In en, this message translates to:
  /// **'Radio'**
  String get menuMacRadio;

  /// No description provided for @menuMacDisplay.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get menuMacDisplay;

  /// Title of the FM broadcast radio control dialog.
  ///
  /// In en, this message translates to:
  /// **'FM Radio'**
  String get fmRadioTitle;

  /// FM broadcast frequency shown in MHz (e.g. 91.5MHz).
  ///
  /// In en, this message translates to:
  /// **'{value}MHz'**
  String fmRadioMhz(String value);

  /// Shown in the FM frequency display when the receiver is turned off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get fmRadioOff;

  /// Tooltip for the FM Power button that toggles the receiver on/off.
  ///
  /// In en, this message translates to:
  /// **'Turn FM radio on or off'**
  String get fmRadioPowerTooltip;

  /// Tooltip for the radio power toggle button on the radio tab.
  ///
  /// In en, this message translates to:
  /// **'Turn radio on or off'**
  String get radioPowerTooltip;

  /// Shown on the radio display when the radio is connected but powered off.
  ///
  /// In en, this message translates to:
  /// **'Radio is off'**
  String get radioPoweredOff;

  /// Tooltip for the FM seek-down (previous station) button.
  ///
  /// In en, this message translates to:
  /// **'Seek down'**
  String get fmRadioSeekDownTooltip;

  /// Tooltip for the FM tune-down (one step lower) button.
  ///
  /// In en, this message translates to:
  /// **'Tune down'**
  String get fmRadioStepDownTooltip;

  /// Tooltip for the FM stop button that turns the receiver off.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get fmRadioStopTooltip;

  /// Tooltip for the FM tune-up (one step higher) button.
  ///
  /// In en, this message translates to:
  /// **'Tune up'**
  String get fmRadioStepUpTooltip;

  /// Tooltip for the FM seek-up (next station) button.
  ///
  /// In en, this message translates to:
  /// **'Seek up'**
  String get fmRadioSeekUpTooltip;

  /// Header above the list of saved FM broadcast stations.
  ///
  /// In en, this message translates to:
  /// **'Preferred Stations'**
  String get fmRadioStationsHeader;

  /// Tooltip for the button that saves the current FM frequency as a preferred station.
  ///
  /// In en, this message translates to:
  /// **'Add current frequency'**
  String get fmRadioAddStationTooltip;

  /// Placeholder shown when no preferred FM stations have been saved.
  ///
  /// In en, this message translates to:
  /// **'No preferred stations'**
  String get fmRadioNoStations;

  /// Text field label for a preferred FM station's name.
  ///
  /// In en, this message translates to:
  /// **'Station name'**
  String get fmRadioStationNameLabel;

  /// Title of the dialog used to name or rename a preferred FM station.
  ///
  /// In en, this message translates to:
  /// **'Station Name'**
  String get fmRadioRenameTitle;

  /// Title of the confirm dialog when removing a preferred FM station.
  ///
  /// In en, this message translates to:
  /// **'Delete Station'**
  String get fmRadioDeleteTitle;

  /// Confirmation message when removing a preferred FM station.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{name}\" from your preferred stations?'**
  String fmRadioDeleteMessage(String name);

  /// Generic Close button.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// Generic Cancel button.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// Generic confirm/OK button.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// Title of the dialog shown when a Terminal/Winlink station can't be reached because its region or channel is missing.
  ///
  /// In en, this message translates to:
  /// **'Cannot Connect'**
  String get stationConnectErrorTitle;

  /// Button that opens the contact editor from the connection-error dialog.
  ///
  /// In en, this message translates to:
  /// **'Edit Contact'**
  String get stationConnectErrorEdit;

  /// Message shown when a station's stored region no longer exists on the radio.
  ///
  /// In en, this message translates to:
  /// **'The region \"{region}\" configured for this contact could not be found on the radio. Would you like to edit the contact?'**
  String stationConnectErrorRegion(String region);

  /// Message shown when a station's stored channel can't be found on the radio.
  ///
  /// In en, this message translates to:
  /// **'The channel \"{channel}\" configured for this contact could not be found on the radio. Would you like to edit the contact?'**
  String stationConnectErrorChannel(String channel);

  /// Message shown when a Winlink station has no channel configured.
  ///
  /// In en, this message translates to:
  /// **'No channel is configured for this contact. Would you like to edit the contact?'**
  String get stationConnectErrorNoChannel;

  /// Button in the About dialog to check for application updates.
  ///
  /// In en, this message translates to:
  /// **'Check for Updates'**
  String get aboutCheckForUpdates;

  /// Version and author block in the About dialog.
  ///
  /// In en, this message translates to:
  /// **'Version {version}\nYlian Saint-Hilaire, KK7VZT\nOpen Source, Apache 2.0 License'**
  String aboutVersionAuthor(String version);

  /// Label for the application language selector in Settings.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// Helper text under the language selector.
  ///
  /// In en, this message translates to:
  /// **'Choose the language used by the application. \'System default\' follows your device language.'**
  String get settingsLanguageHint;

  /// Label for the application theme (light/dark) selector in Settings.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsThemeMode;

  /// Helper text under the theme selector.
  ///
  /// In en, this message translates to:
  /// **'Choose the light or dark appearance. \'System default\' follows your device setting.'**
  String get settingsThemeModeHint;

  /// Theme option that follows the operating system light/dark setting.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get settingsThemeModeSystem;

  /// Light theme option.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeModeLight;

  /// Dark theme option.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeModeDark;

  /// Language option that follows the operating system locale.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystem;

  /// English language option.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// French language option.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get languageFrench;

  /// Spanish language option.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get languageSpanish;

  /// Chinese language option.
  ///
  /// In en, this message translates to:
  /// **'Chinese'**
  String get languageChinese;

  /// Japanese language option.
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get languageJapanese;

  /// Hindi language option.
  ///
  /// In en, this message translates to:
  /// **'Hindi'**
  String get languageHindi;

  /// German language option.
  ///
  /// In en, this message translates to:
  /// **'German'**
  String get languageGerman;

  /// Polish language option.
  ///
  /// In en, this message translates to:
  /// **'Polish'**
  String get languagePolish;

  /// Italian language option.
  ///
  /// In en, this message translates to:
  /// **'Italian'**
  String get languageItalian;

  /// Top-level Audio menu label.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get menuAudio;

  /// Toggle that enables radio audio.
  ///
  /// In en, this message translates to:
  /// **'Audio Enabled'**
  String get menuAudioEnabled;

  /// Submenu selecting the software modem mode.
  ///
  /// In en, this message translates to:
  /// **'Software Modem'**
  String get menuSoftwareModem;

  /// Menu option that turns a modem off.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get menuModemDisabled;

  /// Submenu selecting the APRS modem mode.
  ///
  /// In en, this message translates to:
  /// **'APRS Modem'**
  String get menuAprsModem;

  /// Top-level View menu label (labeled 'Display' on macOS).
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get menuView;

  /// Radio label, used for the File menu on macOS and the View menu radio-panel toggle.
  ///
  /// In en, this message translates to:
  /// **'Radio'**
  String get menuRadio;

  /// Toggle that shows or hides the tab strip in compact mode.
  ///
  /// In en, this message translates to:
  /// **'Tabs'**
  String get menuTabs;

  /// Toggle that shows or hides the text names under tab icons.
  ///
  /// In en, this message translates to:
  /// **'Tab Names'**
  String get menuTabNames;

  /// Compact-mode override that places tabs on the right instead of the bottom.
  ///
  /// In en, this message translates to:
  /// **'Tabs on Right'**
  String get menuTabsOnRight;

  /// Toggle that shows all radio channels.
  ///
  /// In en, this message translates to:
  /// **'All Channels'**
  String get menuAllChannels;

  /// Toggle that shows the frequency under a channel name.
  ///
  /// In en, this message translates to:
  /// **'Channel Frequency'**
  String get menuChannelFrequency;

  /// Toggle that shows or hides the status bar at the bottom of the window.
  ///
  /// In en, this message translates to:
  /// **'Status Bar'**
  String get menuStatusBar;

  /// Top-level Help menu label.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get menuHelp;

  /// Menu item that opens the radio information dialog.
  ///
  /// In en, this message translates to:
  /// **'Radio Information...'**
  String get menuRadioInformation;

  /// No description provided for @menuRadioBackup.
  ///
  /// In en, this message translates to:
  /// **'Radio Backup...'**
  String get menuRadioBackup;

  /// No description provided for @menuRadioRestore.
  ///
  /// In en, this message translates to:
  /// **'Radio Restore...'**
  String get menuRadioRestore;

  /// No description provided for @radioBackupUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Connect an unlocked radio with loaded channels before backing up or restoring.'**
  String get radioBackupUnavailable;

  /// No description provided for @radioBackupIncomplete.
  ///
  /// In en, this message translates to:
  /// **'The backup is missing channels or radio settings.'**
  String get radioBackupIncomplete;

  /// No description provided for @radioBackupInvalid.
  ///
  /// In en, this message translates to:
  /// **'The selected file is not a valid HTCommander radio backup.'**
  String get radioBackupInvalid;

  /// No description provided for @radioBackupIncompatible.
  ///
  /// In en, this message translates to:
  /// **'This backup does not match the connected radio model or its channel or settings layout.'**
  String get radioBackupIncompatible;

  /// No description provided for @radioBackupSaved.
  ///
  /// In en, this message translates to:
  /// **'Radio backup saved.'**
  String get radioBackupSaved;

  /// No description provided for @radioBackupDownloadStarted.
  ///
  /// In en, this message translates to:
  /// **'Radio backup download started.'**
  String get radioBackupDownloadStarted;

  /// No description provided for @radioBackupSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the radio backup.'**
  String get radioBackupSaveFailed;

  /// No description provided for @radioBackupOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the radio backup file.'**
  String get radioBackupOpenFailed;

  /// No description provided for @radioRestoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup to {radioName}? This overwrites every channel and the included radio settings and cannot be undone. Bluetooth pairings are not changed.'**
  String radioRestoreConfirm(String radioName);

  /// No description provided for @radioRestoreAction.
  ///
  /// In en, this message translates to:
  /// **'Restore Backup'**
  String get radioRestoreAction;

  /// No description provided for @radioRestoreInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Radio restore did not finish. Some channels may already have changed.'**
  String get radioRestoreInterrupted;

  /// No description provided for @radioRestoreSent.
  ///
  /// In en, this message translates to:
  /// **'Restore commands sent. Check the channels and settings on the radio before using it.'**
  String get radioRestoreSent;

  /// No description provided for @radioRegionTransferFailed.
  ///
  /// In en, this message translates to:
  /// **'Timed out waiting for the radio to load its channels.'**
  String get radioRegionTransferFailed;

  /// Menu item that opens the GPS information dialog.
  ///
  /// In en, this message translates to:
  /// **'GPS Information...'**
  String get menuGpsInformation;

  /// Help menu item that checks for application updates.
  ///
  /// In en, this message translates to:
  /// **'Check for Updates...'**
  String get menuCheckForUpdatesEllipsis;

  /// Help menu item that toggles automatic checking for application updates.
  ///
  /// In en, this message translates to:
  /// **'Check for Updates'**
  String get menuCheckForUpdates;

  /// Menu item that opens the About dialog.
  ///
  /// In en, this message translates to:
  /// **'About...'**
  String get menuAbout;

  /// No description provided for @tabComms.
  ///
  /// In en, this message translates to:
  /// **'Comms'**
  String get tabComms;

  /// No description provided for @tabAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get tabAudio;

  /// No description provided for @tabAprs.
  ///
  /// In en, this message translates to:
  /// **'APRS'**
  String get tabAprs;

  /// No description provided for @tabMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get tabMap;

  /// No description provided for @tabMail.
  ///
  /// In en, this message translates to:
  /// **'Mail'**
  String get tabMail;

  /// No description provided for @tabTerminal.
  ///
  /// In en, this message translates to:
  /// **'Terminal'**
  String get tabTerminal;

  /// No description provided for @tabContacts.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get tabContacts;

  /// No description provided for @tabBbs.
  ///
  /// In en, this message translates to:
  /// **'BBS'**
  String get tabBbs;

  /// No description provided for @tabTorrent.
  ///
  /// In en, this message translates to:
  /// **'Torrent'**
  String get tabTorrent;

  /// No description provided for @tabPackets.
  ///
  /// In en, this message translates to:
  /// **'Packets'**
  String get tabPackets;

  /// No description provided for @tabDebug.
  ///
  /// In en, this message translates to:
  /// **'Debug'**
  String get tabDebug;

  /// Display names for the main navigation tabs.
  ///
  /// In en, this message translates to:
  /// **'Radio'**
  String get tabRadio;

  /// Radio connection state: not connected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get stateDisconnected;

  /// Radio connection state: connection in progress.
  ///
  /// In en, this message translates to:
  /// **'Connecting...'**
  String get stateConnecting;

  /// Radio connection state: connected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get stateConnected;

  /// Radio connection state: connection attempt failed.
  ///
  /// In en, this message translates to:
  /// **'Unable to Connect'**
  String get stateUnableToConnect;

  /// Title shown after all attempts to connect to a paired radio fail.
  ///
  /// In en, this message translates to:
  /// **'Cannot Connect to Radio'**
  String get radioCannotConnectTitle;

  /// Guidance shown after all attempts to connect to a paired radio fail.
  ///
  /// In en, this message translates to:
  /// **'Move the radio closer and try again. Also make sure the radio is not already connected to another device or application. If it is, disconnect it there before reconnecting in HTCommander.'**
  String get radioCannotConnectBody;

  /// Accessibility description for the cannot-connect help image.
  ///
  /// In en, this message translates to:
  /// **'The radio connected icon and the disconnect button in the manufacturer\'s app'**
  String get radioCannotConnectImageDescription;

  /// Radio connection state: Bluetooth access was denied.
  ///
  /// In en, this message translates to:
  /// **'Access Denied'**
  String get stateAccessDenied;

  /// Radio connection state: prompt to pick one of several radios.
  ///
  /// In en, this message translates to:
  /// **'Select Radio'**
  String get stateSelectRadio;

  /// Status bar battery indicator.
  ///
  /// In en, this message translates to:
  /// **'Battery: {percent}%'**
  String statusBattery(int percent);

  /// Status message shown while verifying Bluetooth availability.
  ///
  /// In en, this message translates to:
  /// **'Checking Bluetooth...'**
  String get statusCheckingBluetooth;

  /// Status message when Bluetooth is unavailable.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth not available'**
  String get statusBluetoothNotAvailable;

  /// No description provided for @statusBluetoothNotAuthorized.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth permission denied'**
  String get statusBluetoothNotAuthorized;

  /// Status message shown while scanning for radios.
  ///
  /// In en, this message translates to:
  /// **'Scanning for radios...'**
  String get statusScanningForRadios;

  /// Status message when a scan for radios fails.
  ///
  /// In en, this message translates to:
  /// **'Error scanning for radios'**
  String get statusErrorScanning;

  /// Status message when no compatible radios are found.
  ///
  /// In en, this message translates to:
  /// **'No compatible radios found'**
  String get statusNoCompatibleRadios;

  /// Status message when every detected radio is already connected.
  ///
  /// In en, this message translates to:
  /// **'All radios already connected'**
  String get statusAllRadiosConnected;

  /// Status message while connecting to a specific radio.
  ///
  /// In en, this message translates to:
  /// **'Connecting to {name}...'**
  String statusConnectingTo(String name);

  /// Status message after connecting to a specific radio.
  ///
  /// In en, this message translates to:
  /// **'Connected to {name}'**
  String statusConnectedTo(String name);

  /// Status message when connecting to a radio fails.
  ///
  /// In en, this message translates to:
  /// **'Failed to connect to {name}'**
  String statusFailedToConnect(String name);

  /// Status message while disconnecting from a radio.
  ///
  /// In en, this message translates to:
  /// **'Disconnecting...'**
  String get statusDisconnecting;

  /// No description provided for @settingsTabLicense.
  ///
  /// In en, this message translates to:
  /// **'License'**
  String get settingsTabLicense;

  /// No description provided for @settingsTabAprs.
  ///
  /// In en, this message translates to:
  /// **'APRS'**
  String get settingsTabAprs;

  /// No description provided for @settingsTabComms.
  ///
  /// In en, this message translates to:
  /// **'Comms'**
  String get settingsTabComms;

  /// No description provided for @settingsTabWinlink.
  ///
  /// In en, this message translates to:
  /// **'Winlink'**
  String get settingsTabWinlink;

  /// No description provided for @settingsTabEchoLink.
  ///
  /// In en, this message translates to:
  /// **'EchoLink'**
  String get settingsTabEchoLink;

  /// No description provided for @settingsTabAllStar.
  ///
  /// In en, this message translates to:
  /// **'AllStarLink'**
  String get settingsTabAllStar;

  /// No description provided for @settingsAllStarIntro.
  ///
  /// In en, this message translates to:
  /// **'Connect to an AllStarLink node over the internet using IAX2.'**
  String get settingsAllStarIntro;

  /// No description provided for @settingsAllStarNodes.
  ///
  /// In en, this message translates to:
  /// **'Saved Nodes'**
  String get settingsAllStarNodes;

  /// No description provided for @settingsAllStarNoNodes.
  ///
  /// In en, this message translates to:
  /// **'No nodes configured yet. Add a node to connect to it.'**
  String get settingsAllStarNoNodes;

  /// No description provided for @settingsAllStarAddNode.
  ///
  /// In en, this message translates to:
  /// **'Add Node'**
  String get settingsAllStarAddNode;

  /// No description provided for @settingsAllStarEditNode.
  ///
  /// In en, this message translates to:
  /// **'Edit Node'**
  String get settingsAllStarEditNode;

  /// No description provided for @settingsAllStarNodeName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get settingsAllStarNodeName;

  /// No description provided for @settingsAllStarNodeNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. My Repeater'**
  String get settingsAllStarNodeNameHint;

  /// No description provided for @settingsAllStarNodeHost.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get settingsAllStarNodeHost;

  /// No description provided for @settingsAllStarNodePort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get settingsAllStarNodePort;

  /// No description provided for @settingsAllStarNodeUser.
  ///
  /// In en, this message translates to:
  /// **'IAX Username'**
  String get settingsAllStarNodeUser;

  /// No description provided for @settingsAllStarNodeSecret.
  ///
  /// In en, this message translates to:
  /// **'IAX Secret'**
  String get settingsAllStarNodeSecret;

  /// No description provided for @settingsAllStarNodeNumber.
  ///
  /// In en, this message translates to:
  /// **'Node Number'**
  String get settingsAllStarNodeNumber;

  /// No description provided for @settingsAllStarNodeHelp.
  ///
  /// In en, this message translates to:
  /// **'The host, IAX username and secret come from the node\'s iax.conf; the node number is the AllStarLink node you want to connect to.'**
  String get settingsAllStarNodeHelp;

  /// No description provided for @settingsAllStarDeleteNode.
  ///
  /// In en, this message translates to:
  /// **'Delete node'**
  String get settingsAllStarDeleteNode;

  /// No description provided for @settingsAllStarDeleteNodeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{name}\" from your saved nodes?'**
  String settingsAllStarDeleteNodeConfirm(String name);

  /// No description provided for @settingsAllStarAccount.
  ///
  /// In en, this message translates to:
  /// **'AllStarLink Account'**
  String get settingsAllStarAccount;

  /// No description provided for @settingsAllStarAccountIntro.
  ///
  /// In en, this message translates to:
  /// **'Use your AllStarLink portal account to connect to public (WT) nodes without per-node credentials.'**
  String get settingsAllStarAccountIntro;

  /// No description provided for @settingsAllStarAccountForCallsign.
  ///
  /// In en, this message translates to:
  /// **'Enter the password for your call sign\'s AllStarLink portal account.'**
  String get settingsAllStarAccountForCallsign;

  /// No description provided for @settingsAllStarAccountPassword.
  ///
  /// In en, this message translates to:
  /// **'Account Password'**
  String get settingsAllStarAccountPassword;

  /// No description provided for @settingsAllStarAuthenticate.
  ///
  /// In en, this message translates to:
  /// **'Authenticate'**
  String get settingsAllStarAuthenticate;

  /// No description provided for @settingsAllStarReauthenticate.
  ///
  /// In en, this message translates to:
  /// **'Re-authenticate'**
  String get settingsAllStarReauthenticate;

  /// No description provided for @settingsAllStarAccountAuthorized.
  ///
  /// In en, this message translates to:
  /// **'Authorized as {callsign}'**
  String settingsAllStarAccountAuthorized(String callsign);

  /// No description provided for @settingsAllStarAccountNotAuthorized.
  ///
  /// In en, this message translates to:
  /// **'Not authorized'**
  String get settingsAllStarAccountNotAuthorized;

  /// No description provided for @settingsAllStarAuthSuccess.
  ///
  /// In en, this message translates to:
  /// **'Authentication successful.'**
  String get settingsAllStarAuthSuccess;

  /// No description provided for @settingsAllStarAuthFailed.
  ///
  /// In en, this message translates to:
  /// **'Authentication failed: {message}'**
  String settingsAllStarAuthFailed(String message);

  /// No description provided for @settingsAllStarNoCallsign.
  ///
  /// In en, this message translates to:
  /// **'Set your call sign in the Call Sign settings before authenticating.'**
  String get settingsAllStarNoCallsign;

  /// No description provided for @settingsAllStarAuthMode.
  ///
  /// In en, this message translates to:
  /// **'Authentication'**
  String get settingsAllStarAuthMode;

  /// No description provided for @settingsAllStarAuthModeAccount.
  ///
  /// In en, this message translates to:
  /// **'Account (WT)'**
  String get settingsAllStarAuthModeAccount;

  /// No description provided for @settingsAllStarAuthModeNode.
  ///
  /// In en, this message translates to:
  /// **'Node Credentials'**
  String get settingsAllStarAuthModeNode;

  /// No description provided for @settingsAllStarHostTitle.
  ///
  /// In en, this message translates to:
  /// **'Host a Node'**
  String get settingsAllStarHostTitle;

  /// No description provided for @settingsAllStarHostIntro.
  ///
  /// In en, this message translates to:
  /// **'Relay audio between a radio and the AllStarLink network. Get a node number and password from allstarlink.org, then lock a radio to AllStarLink in the Comms tab.'**
  String get settingsAllStarHostIntro;

  /// No description provided for @settingsAllStarHostPassword.
  ///
  /// In en, this message translates to:
  /// **'Node Password'**
  String get settingsAllStarHostPassword;

  /// No description provided for @settingsAllStarHostPort.
  ///
  /// In en, this message translates to:
  /// **'IAX Port'**
  String get settingsAllStarHostPort;

  /// No description provided for @settingsAllStarHostRegistration.
  ///
  /// In en, this message translates to:
  /// **'Registration'**
  String get settingsAllStarHostRegistration;

  /// No description provided for @settingsAllStarHostRegIax.
  ///
  /// In en, this message translates to:
  /// **'AllStarLink (IAX)'**
  String get settingsAllStarHostRegIax;

  /// No description provided for @settingsAllStarHostRegHttp.
  ///
  /// In en, this message translates to:
  /// **'AllStarLink (HTTP)'**
  String get settingsAllStarHostRegHttp;

  /// No description provided for @settingsAllStarHostRegNone.
  ///
  /// In en, this message translates to:
  /// **'None (private)'**
  String get settingsAllStarHostRegNone;

  /// No description provided for @settingsAllStarHostAllowWt.
  ///
  /// In en, this message translates to:
  /// **'Allow Web Transceiver connections'**
  String get settingsAllStarHostAllowWt;

  /// No description provided for @settingsAllStarHostAllowWtHint.
  ///
  /// In en, this message translates to:
  /// **'Let people using the AllStarLink public Web Transceiver client connect to your node. Each caller\'s portal token is verified with AllStarLink.'**
  String get settingsAllStarHostAllowWtHint;

  /// No description provided for @settingsAllStarHostNote.
  ///
  /// In en, this message translates to:
  /// **'Hosting requires forwarding UDP {port} to this computer. As the control operator you are responsible for all audio relayed to RF.'**
  String settingsAllStarHostNote(int port);

  /// No description provided for @settingsTabServers.
  ///
  /// In en, this message translates to:
  /// **'Servers'**
  String get settingsTabServers;

  /// No description provided for @settingsTabMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get settingsTabMap;

  /// Settings dialog tab titles.
  ///
  /// In en, this message translates to:
  /// **'Limits'**
  String get settingsTabLimits;

  /// No description provided for @settingsTabApplication.
  ///
  /// In en, this message translates to:
  /// **'Application'**
  String get settingsTabApplication;

  /// No description provided for @settingsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get settingsAdd;

  /// No description provided for @settingsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get settingsRemove;

  /// No description provided for @settingsDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get settingsDownload;

  /// No description provided for @settingsRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get settingsRetry;

  /// No description provided for @settingsPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get settingsPreview;

  /// Generic 'None' option, e.g. for the station ID selector.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get settingsNone;

  /// No description provided for @settingsLicenseInfo.
  ///
  /// In en, this message translates to:
  /// **'In the United States, you need an amateur radio license to transmit. Visit the ARRL website for more information on getting licensed.'**
  String get settingsLicenseInfo;

  /// No description provided for @settingsCallSignStationId.
  ///
  /// In en, this message translates to:
  /// **'Call Sign & Station ID'**
  String get settingsCallSignStationId;

  /// No description provided for @settingsCallSign.
  ///
  /// In en, this message translates to:
  /// **'Call Sign'**
  String get settingsCallSign;

  /// No description provided for @settingsCallSignHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. W1AW'**
  String get settingsCallSignHint;

  /// No description provided for @settingsStationId.
  ///
  /// In en, this message translates to:
  /// **'Station ID'**
  String get settingsStationId;

  /// No description provided for @settingsAllowTransmit.
  ///
  /// In en, this message translates to:
  /// **'Allow this application to transmit'**
  String get settingsAllowTransmit;

  /// No description provided for @settingsCallSignHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid call sign (at least 3 characters) to enable transmit'**
  String get settingsCallSignHelp;

  /// No description provided for @settingsLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get settingsLocation;

  /// No description provided for @settingsLocationInfo.
  ///
  /// In en, this message translates to:
  /// **'Choose where your current location comes from. It is sent to the radio and used for APRS-IS and satellite tracking.'**
  String get settingsLocationInfo;

  /// No description provided for @settingsLocationSourceGps.
  ///
  /// In en, this message translates to:
  /// **'From GPS (radio or serial GPS)'**
  String get settingsLocationSourceGps;

  /// No description provided for @settingsLocationSourceManual.
  ///
  /// In en, this message translates to:
  /// **'Set manually'**
  String get settingsLocationSourceManual;

  /// No description provided for @settingsLocationSourcePhone.
  ///
  /// In en, this message translates to:
  /// **'Use this device\'s location'**
  String get settingsLocationSourcePhone;

  /// No description provided for @settingsLocationPhoneDenied.
  ///
  /// In en, this message translates to:
  /// **'Location access was denied or is not available. HTCommander cannot use this device\'s location.'**
  String get settingsLocationPhoneDenied;

  /// No description provided for @settingsLocationPhoneOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get settingsLocationPhoneOpenSettings;

  /// No description provided for @settingsLocationLatitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get settingsLocationLatitude;

  /// No description provided for @settingsLocationLongitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get settingsLocationLongitude;

  /// No description provided for @settingsLocationSelectOnMap.
  ///
  /// In en, this message translates to:
  /// **'Select on map…'**
  String get settingsLocationSelectOnMap;

  /// No description provided for @settingsLocationNotSet.
  ///
  /// In en, this message translates to:
  /// **'No location set. Select a location on the map.'**
  String get settingsLocationNotSet;

  /// No description provided for @locationPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Location'**
  String get locationPickerTitle;

  /// No description provided for @locationPickerHint.
  ///
  /// In en, this message translates to:
  /// **'Pan and zoom the map so the marker is on your location, then press OK.'**
  String get locationPickerHint;

  /// No description provided for @settingsAprsIntro.
  ///
  /// In en, this message translates to:
  /// **'Configure APRS routing paths for packet transmission.'**
  String get settingsAprsIntro;

  /// No description provided for @settingsAprsRoutes.
  ///
  /// In en, this message translates to:
  /// **'APRS Routes'**
  String get settingsAprsRoutes;

  /// No description provided for @settingsAprsIsTitle.
  ///
  /// In en, this message translates to:
  /// **'Internet Gateway'**
  String get settingsAprsIsTitle;

  /// No description provided for @settingsAprsIsIntro.
  ///
  /// In en, this message translates to:
  /// **'Connect to the APRS-IS network to send and receive APRS packets over the internet, and gate packets between the internet and RF.'**
  String get settingsAprsIsIntro;

  /// No description provided for @settingsAprsIsNoCallSign.
  ///
  /// In en, this message translates to:
  /// **'Set your call sign on the License tab to enable APRS-IS.'**
  String get settingsAprsIsNoCallSign;

  /// No description provided for @settingsAprsIsEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable APRS-IS'**
  String get settingsAprsIsEnable;

  /// No description provided for @settingsAprsIsPasscode.
  ///
  /// In en, this message translates to:
  /// **'Passcode'**
  String get settingsAprsIsPasscode;

  /// No description provided for @settingsAprsIsPasscodeFor.
  ///
  /// In en, this message translates to:
  /// **'Passcode for {callSign}'**
  String settingsAprsIsPasscodeFor(String callSign);

  /// No description provided for @settingsAprsIsPasscodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your APRS-IS passcode'**
  String get settingsAprsIsPasscodeHint;

  /// No description provided for @settingsAprsIsServer.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get settingsAprsIsServer;

  /// No description provided for @settingsAprsIsServerRegion.
  ///
  /// In en, this message translates to:
  /// **'Server region'**
  String get settingsAprsIsServerRegion;

  /// No description provided for @settingsAprsIsRegionWorldwide.
  ///
  /// In en, this message translates to:
  /// **'Worldwide'**
  String get settingsAprsIsRegionWorldwide;

  /// No description provided for @settingsAprsIsRegionNorthAmerica.
  ///
  /// In en, this message translates to:
  /// **'North America'**
  String get settingsAprsIsRegionNorthAmerica;

  /// No description provided for @settingsAprsIsRegionSouthAmerica.
  ///
  /// In en, this message translates to:
  /// **'South America'**
  String get settingsAprsIsRegionSouthAmerica;

  /// No description provided for @settingsAprsIsRegionEurope.
  ///
  /// In en, this message translates to:
  /// **'Europe'**
  String get settingsAprsIsRegionEurope;

  /// No description provided for @settingsAprsIsRegionAsia.
  ///
  /// In en, this message translates to:
  /// **'Asia'**
  String get settingsAprsIsRegionAsia;

  /// No description provided for @settingsAprsIsRegionOceania.
  ///
  /// In en, this message translates to:
  /// **'Oceania'**
  String get settingsAprsIsRegionOceania;

  /// No description provided for @settingsAprsIsRegionCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get settingsAprsIsRegionCustom;

  /// No description provided for @settingsAprsIsRange.
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get settingsAprsIsRange;

  /// No description provided for @settingsAprsIsRangeOff.
  ///
  /// In en, this message translates to:
  /// **'Messages to me only'**
  String get settingsAprsIsRangeOff;

  /// No description provided for @settingsAprsIsRangeMiles.
  ///
  /// In en, this message translates to:
  /// **'{miles} miles'**
  String settingsAprsIsRangeMiles(int miles);

  /// No description provided for @settingsAprsIsRangeKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String settingsAprsIsRangeKm(int km);

  /// No description provided for @settingsAprsIsCenter.
  ///
  /// In en, this message translates to:
  /// **'Center (last GPS)'**
  String get settingsAprsIsCenter;

  /// No description provided for @settingsAprsIsNoPosition.
  ///
  /// In en, this message translates to:
  /// **'No GPS position yet'**
  String get settingsAprsIsNoPosition;

  /// No description provided for @settingsAprsIsRangeHelp.
  ///
  /// In en, this message translates to:
  /// **'Receive APRS traffic within this range of your last confirmed GPS position, obtained from a radio or serial GPS.'**
  String get settingsAprsIsRangeHelp;

  /// No description provided for @settingsAprsIsGateToRf.
  ///
  /// In en, this message translates to:
  /// **'Gate internet messages to RF (IGate)'**
  String get settingsAprsIsGateToRf;

  /// No description provided for @settingsAprsIsGateToRfHelp.
  ///
  /// In en, this message translates to:
  /// **'Transmit messages from the internet on RF for stations heard locally within the last hour. Requires a radio with an APRS channel.'**
  String get settingsAprsIsGateToRfHelp;

  /// No description provided for @settingsAprsCloudNotifications.
  ///
  /// In en, this message translates to:
  /// **'Push notifications (aprs.meshcentral.com)'**
  String get settingsAprsCloudNotifications;

  /// No description provided for @settingsAprsCloudNotificationsHelp.
  ///
  /// In en, this message translates to:
  /// **'Register with the aprs.meshcentral.com server to receive APRS messages addressed to your station as push notifications, even when the app is closed. Requires APRS-IS to be enabled with a valid passcode.'**
  String get settingsAprsCloudNotificationsHelp;

  /// No description provided for @settingsAprsFiTitle.
  ///
  /// In en, this message translates to:
  /// **'APRS.fi backfill'**
  String get settingsAprsFiTitle;

  /// No description provided for @settingsAprsFiIntro.
  ///
  /// In en, this message translates to:
  /// **'Provide your personal aprs.fi API key to pull in APRS messages addressed to you that were received while this app was offline. Messages are merged with the ones you already have.'**
  String get settingsAprsFiIntro;

  /// No description provided for @settingsAprsFiApiKey.
  ///
  /// In en, this message translates to:
  /// **'aprs.fi API key'**
  String get settingsAprsFiApiKey;

  /// No description provided for @settingsAprsFiApiKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your aprs.fi API key'**
  String get settingsAprsFiApiKeyHint;

  /// No description provided for @settingsAprsFiTestNoKey.
  ///
  /// In en, this message translates to:
  /// **'Enter an API key first.'**
  String get settingsAprsFiTestNoKey;

  /// No description provided for @settingsAprsFiTestNoCallSign.
  ///
  /// In en, this message translates to:
  /// **'Set your call sign first.'**
  String get settingsAprsFiTestNoCallSign;

  /// No description provided for @settingsAprsFiTestMessagesTitle.
  ///
  /// In en, this message translates to:
  /// **'APRS.fi test messages'**
  String get settingsAprsFiTestMessagesTitle;

  /// No description provided for @settingsAprsFiTestSuccess.
  ///
  /// In en, this message translates to:
  /// **'Success, {count} message(s) found.'**
  String settingsAprsFiTestSuccess(int count);

  /// No description provided for @settingsEditRoute.
  ///
  /// In en, this message translates to:
  /// **'Edit route'**
  String get settingsEditRoute;

  /// No description provided for @settingsEditRouteProtected.
  ///
  /// In en, this message translates to:
  /// **'Built-in route cannot be edited'**
  String get settingsEditRouteProtected;

  /// No description provided for @settingsDeleteRoute.
  ///
  /// In en, this message translates to:
  /// **'Delete route'**
  String get settingsDeleteRoute;

  /// No description provided for @settingsDeleteRouteProtected.
  ///
  /// In en, this message translates to:
  /// **'Built-in route cannot be removed'**
  String get settingsDeleteRouteProtected;

  /// No description provided for @settingsMoveRouteUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get settingsMoveRouteUp;

  /// No description provided for @settingsMoveRouteDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get settingsMoveRouteDown;

  /// No description provided for @settingsCommsIntro.
  ///
  /// In en, this message translates to:
  /// **'Configure speech recognition and text-to-speech settings.'**
  String get settingsCommsIntro;

  /// No description provided for @settingsSpeechToText.
  ///
  /// In en, this message translates to:
  /// **'Speech-to-Text'**
  String get settingsSpeechToText;

  /// No description provided for @settingsSpeechAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get settingsSpeechAdvanced;

  /// No description provided for @settingsSpeechToTextInfo.
  ///
  /// In en, this message translates to:
  /// **'Transcribes received radio audio to text. Runs fully offline on this device.'**
  String get settingsSpeechToTextInfo;

  /// No description provided for @settingsSpeechFuzzyCallsigns.
  ///
  /// In en, this message translates to:
  /// **'Suggest known callsigns in final transcripts'**
  String get settingsSpeechFuzzyCallsigns;

  /// No description provided for @settingsSpeechFuzzyCallsignsHelp.
  ///
  /// In en, this message translates to:
  /// **'Correct likely mishearings only when one known station matches. Valid callsigns are left unchanged.'**
  String get settingsSpeechFuzzyCallsignsHelp;

  /// No description provided for @settingsSpeechReplacements.
  ///
  /// In en, this message translates to:
  /// **'Transcript replacements'**
  String get settingsSpeechReplacements;

  /// No description provided for @settingsSpeechReplacementsHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter one phrase => replacement per line, for example: cue ess ell => QSL.'**
  String get settingsSpeechReplacementsHelp;

  /// No description provided for @settingsSpeechReplacementsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use a different nonempty phrase on each line, followed by => and the replacement.'**
  String get settingsSpeechReplacementsInvalid;

  /// No description provided for @settingsSpeechAlerts.
  ///
  /// In en, this message translates to:
  /// **'Speech alerts'**
  String get settingsSpeechAlerts;

  /// No description provided for @settingsSpeechAlertsHelp.
  ///
  /// In en, this message translates to:
  /// **'Notify when your callsign or a watched term appears in a final transcript while HTCommander is in the background.'**
  String get settingsSpeechAlertsHelp;

  /// No description provided for @settingsSpeechAlertTerms.
  ///
  /// In en, this message translates to:
  /// **'Watched callsigns and keywords'**
  String get settingsSpeechAlertTerms;

  /// No description provided for @settingsSpeechAlertTermsHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter one callsign or keyword per line. Your configured callsign is always included.'**
  String get settingsSpeechAlertTermsHelp;

  /// No description provided for @settingsSpeechAlertTermsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use at most 64 terms, each no longer than 80 characters.'**
  String get settingsSpeechAlertTermsInvalid;

  /// No description provided for @settingsModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get settingsModel;

  /// No description provided for @settingsRecognitionLanguage.
  ///
  /// In en, this message translates to:
  /// **'Recognition Language'**
  String get settingsRecognitionLanguage;

  /// No description provided for @settingsRecognitionLanguageHelp.
  ///
  /// In en, this message translates to:
  /// **'Language changes take effect the next time the engine starts.'**
  String get settingsRecognitionLanguageHelp;

  /// No description provided for @settingsStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get settingsStatus;

  /// No description provided for @settingsModelInstalled.
  ///
  /// In en, this message translates to:
  /// **'Model installed{suffix}'**
  String settingsModelInstalled(String suffix);

  /// No description provided for @settingsDownloadingModelPct.
  ///
  /// In en, this message translates to:
  /// **'Downloading model… {percent}%'**
  String settingsDownloadingModelPct(String percent);

  /// No description provided for @settingsDownloadingModel.
  ///
  /// In en, this message translates to:
  /// **'Downloading model…'**
  String get settingsDownloadingModel;

  /// No description provided for @settingsInstallingModelPct.
  ///
  /// In en, this message translates to:
  /// **'Installing model… {percent}%'**
  String settingsInstallingModelPct(String percent);

  /// No description provided for @settingsInstallingModel.
  ///
  /// In en, this message translates to:
  /// **'Installing model…'**
  String get settingsInstallingModel;

  /// No description provided for @settingsModelInstallError.
  ///
  /// In en, this message translates to:
  /// **'Model could not be installed.'**
  String get settingsModelInstallError;

  /// No description provided for @settingsModelNotDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Model not downloaded. {downloadLabel} happens once and is cached on this device.'**
  String settingsModelNotDownloaded(String downloadLabel);

  /// No description provided for @settingsBytesOf.
  ///
  /// In en, this message translates to:
  /// **'{received} of {total}'**
  String settingsBytesOf(String received, String total);

  /// No description provided for @settingsRemoveSttModelTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove speech-to-text model?'**
  String get settingsRemoveSttModelTitle;

  /// No description provided for @settingsRemoveSttModelBody.
  ///
  /// In en, this message translates to:
  /// **'The downloaded \"{name}\" model will be deleted to reclaim disk space. It will be downloaded again the next time it is used.'**
  String settingsRemoveSttModelBody(String name);

  /// No description provided for @settingsTextToSpeech.
  ///
  /// In en, this message translates to:
  /// **'Text-to-Speech'**
  String get settingsTextToSpeech;

  /// No description provided for @settingsTextToSpeechInfo.
  ///
  /// In en, this message translates to:
  /// **'Used when sending text in \"Speech\" mode from the Comms tab.'**
  String get settingsTextToSpeechInfo;

  /// No description provided for @settingsTtsUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Text-to-speech is unavailable'**
  String get settingsTtsUnavailableTitle;

  /// No description provided for @settingsVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get settingsVoice;

  /// No description provided for @settingsSpeechRate.
  ///
  /// In en, this message translates to:
  /// **'Speech Rate'**
  String get settingsSpeechRate;

  /// No description provided for @settingsPitch.
  ///
  /// In en, this message translates to:
  /// **'Pitch'**
  String get settingsPitch;

  /// No description provided for @settingsLoadingVoices.
  ///
  /// In en, this message translates to:
  /// **'Loading voices…'**
  String get settingsLoadingVoices;

  /// No description provided for @settingsSystemDefault.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get settingsSystemDefault;

  /// No description provided for @settingsLangAutoDetect.
  ///
  /// In en, this message translates to:
  /// **'Auto-detect'**
  String get settingsLangAutoDetect;

  /// No description provided for @settingsLangChinese.
  ///
  /// In en, this message translates to:
  /// **'Chinese'**
  String get settingsLangChinese;

  /// No description provided for @settingsLangJapanese.
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get settingsLangJapanese;

  /// No description provided for @settingsLangKorean.
  ///
  /// In en, this message translates to:
  /// **'Korean'**
  String get settingsLangKorean;

  /// No description provided for @settingsLangCantonese.
  ///
  /// In en, this message translates to:
  /// **'Cantonese'**
  String get settingsLangCantonese;

  /// No description provided for @settingsWinlinkIntro.
  ///
  /// In en, this message translates to:
  /// **'Configure Winlink email settings for radio email.'**
  String get settingsWinlinkIntro;

  /// No description provided for @settingsWinlinkAccount.
  ///
  /// In en, this message translates to:
  /// **'Winlink Account'**
  String get settingsWinlinkAccount;

  /// No description provided for @settingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccount;

  /// No description provided for @settingsWinlinkAccountHelp.
  ///
  /// In en, this message translates to:
  /// **'Based on your call sign from the License tab'**
  String get settingsWinlinkAccountHelp;

  /// No description provided for @settingsPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get settingsPassword;

  /// Label above the password input, showing the account it applies to.
  ///
  /// In en, this message translates to:
  /// **'Password for {account}'**
  String settingsPasswordFor(String account);

  /// No description provided for @settingsUseStationIdWinlink.
  ///
  /// In en, this message translates to:
  /// **'Use Station ID for Winlink'**
  String get settingsUseStationIdWinlink;

  /// No description provided for @settingsWinlinkGzipCompression.
  ///
  /// In en, this message translates to:
  /// **'Use GZIP compression with compatible stations'**
  String get settingsWinlinkGzipCompression;

  /// No description provided for @settingsWinlinkGzipCompressionHelp.
  ///
  /// In en, this message translates to:
  /// **'GZIP is only used when the other station also supports it. All other stations keep using standard Winlink compression.'**
  String get settingsWinlinkGzipCompressionHelp;

  /// No description provided for @settingsEchoLinkIntro.
  ///
  /// In en, this message translates to:
  /// **'Configure EchoLink to talk to other stations over the internet.'**
  String get settingsEchoLinkIntro;

  /// No description provided for @settingsEchoLinkAccount.
  ///
  /// In en, this message translates to:
  /// **'EchoLink Account'**
  String get settingsEchoLinkAccount;

  /// No description provided for @settingsEchoLinkAccountHelp.
  ///
  /// In en, this message translates to:
  /// **'Based on your call sign from the License tab'**
  String get settingsEchoLinkAccountHelp;

  /// No description provided for @settingsEchoLinkPasswordKeepBlank.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to keep your current password.'**
  String get settingsEchoLinkPasswordKeepBlank;

  /// No description provided for @settingsEchoLinkLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get settingsEchoLinkLocation;

  /// No description provided for @settingsEchoLinkLocationHelp.
  ///
  /// In en, this message translates to:
  /// **'Shown to other stations in the directory, such as your city and state.'**
  String get settingsEchoLinkLocationHelp;

  /// No description provided for @settingsEchoLinkProxyTitle.
  ///
  /// In en, this message translates to:
  /// **'Network Connection'**
  String get settingsEchoLinkProxyTitle;

  /// No description provided for @settingsEchoLinkProxyHelp.
  ///
  /// In en, this message translates to:
  /// **'Use an EchoLink proxy to connect from networks that block direct EchoLink traffic, such as mobile data behind carrier-grade NAT (CGNAT).'**
  String get settingsEchoLinkProxyHelp;

  /// No description provided for @settingsEchoLinkProxyEnable.
  ///
  /// In en, this message translates to:
  /// **'Connect through an EchoLink proxy'**
  String get settingsEchoLinkProxyEnable;

  /// No description provided for @settingsEchoLinkProxyAuto.
  ///
  /// In en, this message translates to:
  /// **'Select a public proxy automatically'**
  String get settingsEchoLinkProxyAuto;

  /// No description provided for @settingsEchoLinkProxyAutoHelp.
  ///
  /// In en, this message translates to:
  /// **'Picks an available public proxy for you and reconnects to another if one is busy. Turn off to enter a specific proxy below.'**
  String get settingsEchoLinkProxyAutoHelp;

  /// No description provided for @settingsEchoLinkProxyHost.
  ///
  /// In en, this message translates to:
  /// **'Proxy host'**
  String get settingsEchoLinkProxyHost;

  /// No description provided for @settingsEchoLinkProxyPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get settingsEchoLinkProxyPort;

  /// No description provided for @settingsEchoLinkProxyPassword.
  ///
  /// In en, this message translates to:
  /// **'Proxy password'**
  String get settingsEchoLinkProxyPassword;

  /// No description provided for @settingsEchoLinkProxyPasswordHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter PUBLIC to use a public proxy. See www.echolink.org/proxylist.jsp for available public proxies.'**
  String get settingsEchoLinkProxyPasswordHelp;

  /// No description provided for @settingsEchoLinkNoCallSign.
  ///
  /// In en, this message translates to:
  /// **'Enter your call sign in the License tab to enable EchoLink.'**
  String get settingsEchoLinkNoCallSign;

  /// No description provided for @settingsEchoLinkTestSuccess.
  ///
  /// In en, this message translates to:
  /// **'Credentials are valid.'**
  String get settingsEchoLinkTestSuccess;

  /// No description provided for @settingsEchoLinkTestBadPassword.
  ///
  /// In en, this message translates to:
  /// **'Incorrect password.'**
  String get settingsEchoLinkTestBadPassword;

  /// No description provided for @settingsEchoLinkTestValidation.
  ///
  /// In en, this message translates to:
  /// **'Your call sign is being validated by EchoLink. This can take up to a day.'**
  String get settingsEchoLinkTestValidation;

  /// No description provided for @settingsEchoLinkTestUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the EchoLink directory server.'**
  String get settingsEchoLinkTestUnreachable;

  /// No description provided for @settingsEchoLinkTestInconclusive.
  ///
  /// In en, this message translates to:
  /// **'Could not verify the credentials. See the debug log for the server reply.'**
  String get settingsEchoLinkTestInconclusive;

  /// No description provided for @settingsEchoLinkCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create a new EchoLink account'**
  String get settingsEchoLinkCreateAccount;

  /// No description provided for @settingsEchoLinkCreateAccountHelp.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an EchoLink account yet? Register your call sign with an email address and a new password.'**
  String get settingsEchoLinkCreateAccountHelp;

  /// No description provided for @settingsEchoLinkCreateAccountButton.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get settingsEchoLinkCreateAccountButton;

  /// No description provided for @settingsEchoLinkCreateAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Create EchoLink Account'**
  String get settingsEchoLinkCreateAccountTitle;

  /// No description provided for @settingsEchoLinkCreateAccountIntro.
  ///
  /// In en, this message translates to:
  /// **'Register {callsign} with EchoLink. After your account is created you must validate your call sign by providing proof of license before you can connect.'**
  String settingsEchoLinkCreateAccountIntro(String callsign);

  /// No description provided for @settingsEchoLinkEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get settingsEchoLinkEmail;

  /// No description provided for @settingsEchoLinkEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get settingsEchoLinkEmailInvalid;

  /// No description provided for @settingsEchoLinkNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get settingsEchoLinkNewPassword;

  /// No description provided for @settingsEchoLinkConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get settingsEchoLinkConfirmPassword;

  /// No description provided for @settingsEchoLinkPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get settingsEchoLinkPasswordMismatch;

  /// No description provided for @settingsEchoLinkCreating.
  ///
  /// In en, this message translates to:
  /// **'Creating account…'**
  String get settingsEchoLinkCreating;

  /// No description provided for @settingsEchoLinkAccountCreated.
  ///
  /// In en, this message translates to:
  /// **'Account created. Validate your call sign to activate it.'**
  String get settingsEchoLinkAccountCreated;

  /// No description provided for @settingsEchoLinkAccountAlreadyValid.
  ///
  /// In en, this message translates to:
  /// **'This call sign is already registered and ready to use.'**
  String get settingsEchoLinkAccountAlreadyValid;

  /// No description provided for @settingsEchoLinkAccountExists.
  ///
  /// In en, this message translates to:
  /// **'This call sign is already registered with a different password. Enter your existing password, or reset it on the EchoLink website.'**
  String get settingsEchoLinkAccountExists;

  /// No description provided for @settingsEchoLinkValidatePrompt.
  ///
  /// In en, this message translates to:
  /// **'Your account was created. You now need to validate your call sign by providing proof of license on the EchoLink website. Open it now?'**
  String get settingsEchoLinkValidatePrompt;

  /// No description provided for @settingsEchoLinkValidateNow.
  ///
  /// In en, this message translates to:
  /// **'Validate Now'**
  String get settingsEchoLinkValidateNow;

  /// No description provided for @settingsServersIntro.
  ///
  /// In en, this message translates to:
  /// **'Configure local server settings.'**
  String get settingsServersIntro;

  /// No description provided for @settingsLocalServers.
  ///
  /// In en, this message translates to:
  /// **'Local Servers'**
  String get settingsLocalServers;

  /// No description provided for @settingsEnableWebServer.
  ///
  /// In en, this message translates to:
  /// **'Enable Web Server'**
  String get settingsEnableWebServer;

  /// No description provided for @settingsWebServerPassword.
  ///
  /// In en, this message translates to:
  /// **'Web access password'**
  String get settingsWebServerPassword;

  /// No description provided for @settingsWebServerPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to keep the current password'**
  String get settingsWebServerPasswordHint;

  /// No description provided for @settingsWebServerRequireAuth.
  ///
  /// In en, this message translates to:
  /// **'Require authentication'**
  String get settingsWebServerRequireAuth;

  /// No description provided for @settingsWebServerNoAuthWarning.
  ///
  /// In en, this message translates to:
  /// **'Anyone who can reach the server can access HTCommander without signing in.'**
  String get settingsWebServerNoAuthWarning;

  /// No description provided for @settingsWebServerPasswordHelp.
  ///
  /// In en, this message translates to:
  /// **'Use HTTPS for remote access and choose a password of at least 12 characters.'**
  String get settingsWebServerPasswordHelp;

  /// No description provided for @settingsWebServerLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'Listen on this PC only'**
  String get settingsWebServerLocalOnly;

  /// No description provided for @settingsWebServerLocalOnlyHelp.
  ///
  /// In en, this message translates to:
  /// **'Use this with an HTTPS gateway running on this PC. Direct connections from other devices on the LAN will be unavailable; the local gateway can still forward requests.'**
  String get settingsWebServerLocalOnlyHelp;

  /// No description provided for @settingsWebServerPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Set a password of at least 12 characters to enable authentication.'**
  String get settingsWebServerPasswordRequired;

  /// No description provided for @settingsEnableAgentApi.
  ///
  /// In en, this message translates to:
  /// **'Allow test agents (automation API)'**
  String get settingsEnableAgentApi;

  /// No description provided for @agentControlActive.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{A test agent is controlling this station} other{{count} test agents are controlling this station}}'**
  String agentControlActive(int count);

  /// No description provided for @agentControlActiveRadios.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{A test agent is controlling this station} other{{count} test agents are controlling this station}} - radios: {radios}'**
  String agentControlActiveRadios(int count, String radios);

  /// No description provided for @agentControlStop.
  ///
  /// In en, this message translates to:
  /// **'Stop & disable'**
  String get agentControlStop;

  /// No description provided for @settingsAgentApiToken.
  ///
  /// In en, this message translates to:
  /// **'Token:'**
  String get settingsAgentApiToken;

  /// No description provided for @settingsAgentApiCopyToken.
  ///
  /// In en, this message translates to:
  /// **'Copy token'**
  String get settingsAgentApiCopyToken;

  /// No description provided for @settingsAgentApiNewToken.
  ///
  /// In en, this message translates to:
  /// **'Generate a new token'**
  String get settingsAgentApiNewToken;

  /// No description provided for @settingsAgentApiTokenCopied.
  ///
  /// In en, this message translates to:
  /// **'Agent token copied to clipboard'**
  String get settingsAgentApiTokenCopied;

  /// No description provided for @settingsAgentApiWarning.
  ///
  /// In en, this message translates to:
  /// **'Clients with this token can read this station\'s packet capture and logs, and can lock radios, run the BBS and make XARA connections, which transmit. A banner with a Stop button is shown while an agent is connected. Share the token only with tools you trust, and never expose the web server port to the internet.'**
  String get settingsAgentApiWarning;

  /// No description provided for @settingsPort.
  ///
  /// In en, this message translates to:
  /// **'Port:'**
  String get settingsPort;

  /// No description provided for @settingsEnableAgwpeServer.
  ///
  /// In en, this message translates to:
  /// **'Enable local-only AGWPE server'**
  String get settingsEnableAgwpeServer;

  /// No description provided for @settingsEnableSmtpServer.
  ///
  /// In en, this message translates to:
  /// **'Enable local SMTP server'**
  String get settingsEnableSmtpServer;

  /// No description provided for @settingsEnablePop3Server.
  ///
  /// In en, this message translates to:
  /// **'Enable local POP3 server'**
  String get settingsEnablePop3Server;

  /// No description provided for @settingsMailServerPassword.
  ///
  /// In en, this message translates to:
  /// **'Mail bridge password'**
  String get settingsMailServerPassword;

  /// No description provided for @settingsMailServerCopyPassword.
  ///
  /// In en, this message translates to:
  /// **'Copy mail bridge password'**
  String get settingsMailServerCopyPassword;

  /// No description provided for @settingsMailServerNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Generate a new mail bridge password'**
  String get settingsMailServerNewPassword;

  /// No description provided for @settingsMailServerPasswordCopied.
  ///
  /// In en, this message translates to:
  /// **'Mail bridge password copied'**
  String get settingsMailServerPasswordCopied;

  /// No description provided for @settingsMailServerNote.
  ///
  /// In en, this message translates to:
  /// **'Desktop only. Connect to 127.0.0.1 with security set to None. Use {account}@winlink.org as the email address and username, with this bridge password (not your Winlink password). SMTP queues mail until you sync Winlink. POP3 exposes Inbox; leave messages on the server to keep them in HTCommander. Client deletions move mail to Trash.'**
  String settingsMailServerNote(String account);

  /// No description provided for @settingsMailServerInvalidSettings.
  ///
  /// In en, this message translates to:
  /// **'Set a callsign, a bridge password of at least 12 printable ASCII characters, and ports between 1 and 65535. Enabled SMTP and POP3 servers must use different ports.'**
  String get settingsMailServerInvalidSettings;

  /// No description provided for @settingsEnableBbsWebServer.
  ///
  /// In en, this message translates to:
  /// **'Enable HTTP BBS Server'**
  String get settingsEnableBbsWebServer;

  /// No description provided for @settingsBbsWebServerNote.
  ///
  /// In en, this message translates to:
  /// **'Serves a web terminal where anyone who can reach this port can connect to the BBS by entering a valid callsign. No password is required.'**
  String get settingsBbsWebServerNote;

  /// Section title for the Home Assistant MQTT integration in Settings > Servers
  ///
  /// In en, this message translates to:
  /// **'Home Assistant'**
  String get settingsHomeAssistant;

  /// Explanatory text under the Home Assistant section heading
  ///
  /// In en, this message translates to:
  /// **'Expose connected radios to Home Assistant over MQTT. BSS packets and optional raw packet data are also published.'**
  String get settingsHomeAssistantDescription;

  /// Checkbox label to enable the Home Assistant MQTT bridge
  ///
  /// In en, this message translates to:
  /// **'Enable Home Assistant'**
  String get settingsEnableHomeAssistant;

  /// Label for the MQTT broker URL field
  ///
  /// In en, this message translates to:
  /// **'MQTT URL'**
  String get settingsHomeAssistantMqttUrl;

  /// Label for the MQTT username field
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get settingsHomeAssistantUsername;

  /// Label for the MQTT password field
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get settingsHomeAssistantPassword;

  /// Opt-in checkbox to publish full raw radio packets to Home Assistant MQTT
  ///
  /// In en, this message translates to:
  /// **'Publish all packet data, including callsigns and locations'**
  String get settingsHomeAssistantPublishPackets;

  /// Opt-in checkbox to create Home Assistant device trackers from BSS locations
  ///
  /// In en, this message translates to:
  /// **'Create map trackers for BSS station locations'**
  String get settingsHomeAssistantPublishTrackers;

  /// Message shown when the Home Assistant MQTT test connection succeeds
  ///
  /// In en, this message translates to:
  /// **'Success: connected to broker.'**
  String get settingsHomeAssistantTestSuccess;

  /// No description provided for @settingsMapIntroGps.
  ///
  /// In en, this message translates to:
  /// **'Configure GPS and airplane tracking data sources.'**
  String get settingsMapIntroGps;

  /// No description provided for @settingsMapIntroNoGps.
  ///
  /// In en, this message translates to:
  /// **'Configure airplane tracking data sources.'**
  String get settingsMapIntroNoGps;

  /// No description provided for @settingsGpsSerialPort.
  ///
  /// In en, this message translates to:
  /// **'GPS Serial Port'**
  String get settingsGpsSerialPort;

  /// No description provided for @settingsSerialPort.
  ///
  /// In en, this message translates to:
  /// **'Serial Port'**
  String get settingsSerialPort;

  /// No description provided for @settingsBaudRate.
  ///
  /// In en, this message translates to:
  /// **'Baud Rate'**
  String get settingsBaudRate;

  /// No description provided for @settingsShareGpsLocation.
  ///
  /// In en, this message translates to:
  /// **'Share serial GPS location'**
  String get settingsShareGpsLocation;

  /// No description provided for @settingsShareGpsLocationHelp.
  ///
  /// In en, this message translates to:
  /// **'Send the serial GPS position to the connected radio so it beacons your current location.'**
  String get settingsShareGpsLocationHelp;

  /// No description provided for @settingsAirplaneTracking.
  ///
  /// In en, this message translates to:
  /// **'Airplane Tracking (dump1090)'**
  String get settingsAirplaneTracking;

  /// No description provided for @settingsServerUrl.
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get settingsServerUrl;

  /// No description provided for @settingsTestConnection.
  ///
  /// In en, this message translates to:
  /// **'Test Connection'**
  String get settingsTestConnection;

  /// No description provided for @settingsTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get settingsTest;

  /// No description provided for @settingsTestTesting.
  ///
  /// In en, this message translates to:
  /// **'Testing...'**
  String get settingsTestTesting;

  /// No description provided for @settingsTestEmptyAddress.
  ///
  /// In en, this message translates to:
  /// **'Failed: empty server address'**
  String get settingsTestEmptyAddress;

  /// No description provided for @settingsTestFailedHttp.
  ///
  /// In en, this message translates to:
  /// **'Failed: HTTP {code}'**
  String settingsTestFailedHttp(int code);

  /// No description provided for @settingsTestSuccess.
  ///
  /// In en, this message translates to:
  /// **'Success, {count} aircraft found.'**
  String settingsTestSuccess(int count);

  /// No description provided for @settingsTestUnexpectedJson.
  ///
  /// In en, this message translates to:
  /// **'Failed: unexpected JSON format'**
  String get settingsTestUnexpectedJson;

  /// No description provided for @settingsTestTimedOut.
  ///
  /// In en, this message translates to:
  /// **'Failed: request timed out'**
  String get settingsTestTimedOut;

  /// No description provided for @settingsTestInvalidJson.
  ///
  /// In en, this message translates to:
  /// **'Failed: invalid JSON response'**
  String get settingsTestInvalidJson;

  /// No description provided for @settingsTestFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get settingsTestFailed;

  /// No description provided for @settingsRepeaterBookTokenRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a RepeaterBook token to test.'**
  String get settingsRepeaterBookTokenRequired;

  /// No description provided for @settingsRepeaterBookTokenSuccess.
  ///
  /// In en, this message translates to:
  /// **'The RepeaterBook token works. {count} repeater(s) returned.'**
  String settingsRepeaterBookTokenSuccess(int count);

  /// No description provided for @settingsRepeaterBookTokenFailure.
  ///
  /// In en, this message translates to:
  /// **'RepeaterBook test failed: {details}'**
  String settingsRepeaterBookTokenFailure(String details);

  /// No description provided for @settingsTestConnectionFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Test Connection Failed'**
  String get settingsTestConnectionFailedTitle;

  /// No description provided for @settingsLimitsIntro.
  ///
  /// In en, this message translates to:
  /// **'Limit how many historical items are kept across app restarts. Set to \"Unlimited\" to keep everything.'**
  String get settingsLimitsIntro;

  /// No description provided for @settingsHistoryLimits.
  ///
  /// In en, this message translates to:
  /// **'History Limits'**
  String get settingsHistoryLimits;

  /// No description provided for @chatHistory.
  ///
  /// In en, this message translates to:
  /// **'Stored History'**
  String get chatHistory;

  /// No description provided for @chatShowMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get chatShowMore;

  /// No description provided for @chatReadMore.
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get chatReadMore;

  /// No description provided for @settingsUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get settingsUnlimited;

  /// No description provided for @settingsLimitAprsMessages.
  ///
  /// In en, this message translates to:
  /// **'APRS Messages'**
  String get settingsLimitAprsMessages;

  /// No description provided for @settingsLimitPackets.
  ///
  /// In en, this message translates to:
  /// **'Packets'**
  String get settingsLimitPackets;

  /// No description provided for @settingsLimitSstvImages.
  ///
  /// In en, this message translates to:
  /// **'SSTV Images'**
  String get settingsLimitSstvImages;

  /// No description provided for @settingsLimitCommEvents.
  ///
  /// In en, this message translates to:
  /// **'Communication Events'**
  String get settingsLimitCommEvents;

  /// No description provided for @settingsLimitAudioRecordings.
  ///
  /// In en, this message translates to:
  /// **'Audio recordings'**
  String get settingsLimitAudioRecordings;

  /// No description provided for @settingsRecordingStorageUsed.
  ///
  /// In en, this message translates to:
  /// **'Disk space used: {size}'**
  String settingsRecordingStorageUsed(String size);

  /// No description provided for @settingsRecordingLimitWarning.
  ///
  /// In en, this message translates to:
  /// **'The oldest recordings will be deleted'**
  String get settingsRecordingLimitWarning;

  /// No description provided for @settingsLimitCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current: {count}'**
  String settingsLimitCurrent(int count);

  /// No description provided for @settingsLimitItemsDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count} items will be deleted'**
  String settingsLimitItemsDeleted(int count);

  /// No description provided for @settingsDeleteHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete History Items?'**
  String get settingsDeleteHistoryTitle;

  /// No description provided for @settingsDeleteHistoryBody.
  ///
  /// In en, this message translates to:
  /// **'These limits will permanently delete the oldest:\n\n{items}\n\nThis cannot be undone.'**
  String settingsDeleteHistoryBody(String items);

  /// No description provided for @settingsDeleteAprsMessages.
  ///
  /// In en, this message translates to:
  /// **'{count} APRS messages'**
  String settingsDeleteAprsMessages(int count);

  /// No description provided for @settingsDeletePackets.
  ///
  /// In en, this message translates to:
  /// **'{count} packets'**
  String settingsDeletePackets(int count);

  /// No description provided for @settingsDeleteSstvImages.
  ///
  /// In en, this message translates to:
  /// **'{count} SSTV images'**
  String settingsDeleteSstvImages(int count);

  /// No description provided for @settingsDeleteCommEvents.
  ///
  /// In en, this message translates to:
  /// **'{count} communication events'**
  String settingsDeleteCommEvents(int count);

  /// No description provided for @settingsAddAprsRoute.
  ///
  /// In en, this message translates to:
  /// **'Add APRS Route'**
  String get settingsAddAprsRoute;

  /// No description provided for @settingsEditAprsRoute.
  ///
  /// In en, this message translates to:
  /// **'Edit APRS Route'**
  String get settingsEditAprsRoute;

  /// No description provided for @settingsName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get settingsName;

  /// No description provided for @settingsNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Standard'**
  String get settingsNameHint;

  /// No description provided for @settingsDuplicateRoute.
  ///
  /// In en, this message translates to:
  /// **'A route with this name already exists.'**
  String get settingsDuplicateRoute;

  /// No description provided for @settingsPath.
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get settingsPath;

  /// No description provided for @commonError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get commonError;

  /// No description provided for @commonConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get commonConnect;

  /// No description provided for @commonDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get commonDisconnect;

  /// No description provided for @commonRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get commonRename;

  /// No description provided for @commonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// No description provided for @connectScanError.
  ///
  /// In en, this message translates to:
  /// **'Failed to scan for Bluetooth devices: {error}'**
  String connectScanError(String error);

  /// No description provided for @connectUnsupportedBluetoothRadio.
  ///
  /// In en, this message translates to:
  /// **'The selected Bluetooth device is not a compatible radio. Choose another device.'**
  String get connectUnsupportedBluetoothRadio;

  /// No description provided for @connectNoRadiosTitle.
  ///
  /// In en, this message translates to:
  /// **'No Radios Found'**
  String get connectNoRadiosTitle;

  /// No description provided for @connectNoRadiosBody.
  ///
  /// In en, this message translates to:
  /// **'No compatible radio devices were found.\n\nMake sure your radio is powered on and Bluetooth is enabled.'**
  String get connectNoRadiosBody;

  /// No description provided for @connectAllConnectedTitle.
  ///
  /// In en, this message translates to:
  /// **'All Connected'**
  String get connectAllConnectedTitle;

  /// No description provided for @connectAllConnectedBody.
  ///
  /// In en, this message translates to:
  /// **'All detected radio devices are already connected.'**
  String get connectAllConnectedBody;

  /// No description provided for @connectBluetoothOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth Not Available'**
  String get connectBluetoothOffTitle;

  /// No description provided for @connectBluetoothOffBody.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth is not available or is turned off.\n\nPlease enable Bluetooth in your device settings and try again.'**
  String get connectBluetoothOffBody;

  /// No description provided for @connectBluetoothUnauthorizedBody.
  ///
  /// In en, this message translates to:
  /// **'HTCommander does not have permission to use Bluetooth.\n\nOpen Settings, select HTCommander and allow Bluetooth access, then try again.'**
  String get connectBluetoothUnauthorizedBody;

  /// No description provided for @radioConnectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Radio Connection'**
  String get radioConnectionTitle;

  /// No description provided for @radioConnectionEmpty.
  ///
  /// In en, this message translates to:
  /// **'No compatible radios found.\nMake sure your radio is powered on and Bluetooth is enabled.'**
  String get radioConnectionEmpty;

  /// Subtitle shown for the EchoLink internet radio in the connection dialog
  ///
  /// In en, this message translates to:
  /// **'Internet'**
  String get radioConnectionInternet;

  /// No description provided for @radioRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename Radio'**
  String get radioRenameTitle;

  /// No description provided for @radioRenamePrompt.
  ///
  /// In en, this message translates to:
  /// **'Enter a custom name for this radio:'**
  String get radioRenamePrompt;

  /// No description provided for @radioRenameHint.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to use the default name'**
  String get radioRenameHint;

  /// No description provided for @updateTitle.
  ///
  /// In en, this message translates to:
  /// **'Software Update'**
  String get updateTitle;

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates...'**
  String get updateChecking;

  /// No description provided for @updateVersionAvailable.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available.'**
  String updateVersionAvailable(String version);

  /// No description provided for @updateFreshDownload.
  ///
  /// In en, this message translates to:
  /// **'Version {version} requires a fresh download.'**
  String updateFreshDownload(String version);

  /// No description provided for @updateUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This version is no longer supported. Update to {version}.'**
  String updateUnsupported(String version);

  /// No description provided for @updateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'You are running the latest version.'**
  String get updateUpToDate;

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Update check failed: {error}'**
  String updateCheckFailed(String error);

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading update...'**
  String get updateDownloading;

  /// No description provided for @updateDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Update downloaded. Ready to install.'**
  String get updateDownloaded;

  /// No description provided for @updateDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed: {error}'**
  String updateDownloadFailed(String error);

  /// No description provided for @updateInstallFailed.
  ///
  /// In en, this message translates to:
  /// **'Install failed: {error}'**
  String updateInstallFailed(String error);

  /// No description provided for @updateDiagnosticsLog.
  ///
  /// In en, this message translates to:
  /// **'If the update does not complete, see the diagnostics log:\n{path}'**
  String updateDiagnosticsLog(String path);

  /// No description provided for @updateInstallRestart.
  ///
  /// In en, this message translates to:
  /// **'Install & Restart'**
  String get updateInstallRestart;

  /// No description provided for @updateCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check Again'**
  String get updateCheckAgain;

  /// No description provided for @regionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename Regions'**
  String get regionsTitle;

  /// No description provided for @regionsMaxChars.
  ///
  /// In en, this message translates to:
  /// **'Region names can be up to {count} characters.'**
  String regionsMaxChars(int count);

  /// No description provided for @regionLabel.
  ///
  /// In en, this message translates to:
  /// **'Region {number}'**
  String regionLabel(int number);

  /// No description provided for @gpsInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'GPS Information'**
  String get gpsInfoTitle;

  /// No description provided for @gpsSectionConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get gpsSectionConnection;

  /// No description provided for @gpsSectionFix.
  ///
  /// In en, this message translates to:
  /// **'GPS Fix'**
  String get gpsSectionFix;

  /// No description provided for @gpsSectionPosition.
  ///
  /// In en, this message translates to:
  /// **'Position'**
  String get gpsSectionPosition;

  /// No description provided for @gpsSectionMotion.
  ///
  /// In en, this message translates to:
  /// **'Motion'**
  String get gpsSectionMotion;

  /// No description provided for @gpsSectionTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get gpsSectionTime;

  /// No description provided for @gpsPortStatus.
  ///
  /// In en, this message translates to:
  /// **'Port Status'**
  String get gpsPortStatus;

  /// No description provided for @gpsNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Not Configured'**
  String get gpsNotConfigured;

  /// No description provided for @gpsOpenReceiving.
  ///
  /// In en, this message translates to:
  /// **'Open — Receiving Data'**
  String get gpsOpenReceiving;

  /// No description provided for @gpsPermDeniedLinux.
  ///
  /// In en, this message translates to:
  /// **'Permission denied — add your user to the \'dialout\' group (sudo usermod -aG dialout \$USER), then log out and back in.'**
  String get gpsPermDeniedLinux;

  /// No description provided for @gpsPermDenied.
  ///
  /// In en, this message translates to:
  /// **'Permission denied — the app cannot access this port.'**
  String get gpsPermDenied;

  /// No description provided for @gpsPortError.
  ///
  /// In en, this message translates to:
  /// **'Port error — could not open the serial port.'**
  String get gpsPortError;

  /// No description provided for @gpsFix.
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get gpsFix;

  /// No description provided for @gpsFixQuality.
  ///
  /// In en, this message translates to:
  /// **'Fix Quality'**
  String get gpsFixQuality;

  /// No description provided for @gpsSatellites.
  ///
  /// In en, this message translates to:
  /// **'Satellites'**
  String get gpsSatellites;

  /// No description provided for @gpsNoData.
  ///
  /// In en, this message translates to:
  /// **'No Data'**
  String get gpsNoData;

  /// No description provided for @gpsActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get gpsActive;

  /// No description provided for @gpsNoFix.
  ///
  /// In en, this message translates to:
  /// **'No Fix'**
  String get gpsNoFix;

  /// No description provided for @gpsQualGps.
  ///
  /// In en, this message translates to:
  /// **'GPS Fix (1)'**
  String get gpsQualGps;

  /// No description provided for @gpsQualDgps.
  ///
  /// In en, this message translates to:
  /// **'DGPS Fix (2)'**
  String get gpsQualDgps;

  /// No description provided for @gpsQualInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid (0)'**
  String get gpsQualInvalid;

  /// No description provided for @gpsQualUnknown.
  ///
  /// In en, this message translates to:
  /// **'{quality} (unknown)'**
  String gpsQualUnknown(int quality);

  /// No description provided for @gpsLatitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get gpsLatitude;

  /// No description provided for @gpsLatitudeDms.
  ///
  /// In en, this message translates to:
  /// **'Latitude (DMS)'**
  String get gpsLatitudeDms;

  /// No description provided for @gpsLongitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get gpsLongitude;

  /// No description provided for @gpsLongitudeDms.
  ///
  /// In en, this message translates to:
  /// **'Longitude (DMS)'**
  String get gpsLongitudeDms;

  /// No description provided for @gpsAltitude.
  ///
  /// In en, this message translates to:
  /// **'Altitude'**
  String get gpsAltitude;

  /// No description provided for @gpsSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get gpsSpeed;

  /// No description provided for @gpsHeading.
  ///
  /// In en, this message translates to:
  /// **'Heading'**
  String get gpsHeading;

  /// No description provided for @gpsTimeUtc.
  ///
  /// In en, this message translates to:
  /// **'GPS Time (UTC)'**
  String get gpsTimeUtc;

  /// No description provided for @gpsDate.
  ///
  /// In en, this message translates to:
  /// **'GPS Date'**
  String get gpsDate;

  /// No description provided for @gpsLastUpdate.
  ///
  /// In en, this message translates to:
  /// **'Last Update'**
  String get gpsLastUpdate;

  /// No description provided for @trustedDevicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Trusted Devices'**
  String get trustedDevicesTitle;

  /// No description provided for @trustedRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove Trusted Device'**
  String get trustedRemoveTitle;

  /// No description provided for @trustedRemoveMessage.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{name}\" from the radio\'s trusted device list?'**
  String trustedRemoveMessage(String name);

  /// No description provided for @trustedNoDevices.
  ///
  /// In en, this message translates to:
  /// **'No trusted devices found.'**
  String get trustedNoDevices;

  /// No description provided for @pfConfigTitle.
  ///
  /// In en, this message translates to:
  /// **'Configure Buttons'**
  String get pfConfigTitle;

  /// No description provided for @pfSaveToRadio.
  ///
  /// In en, this message translates to:
  /// **'Save to Radio'**
  String get pfSaveToRadio;

  /// No description provided for @pfNoRadio.
  ///
  /// In en, this message translates to:
  /// **'No radio connected.'**
  String get pfNoRadio;

  /// No description provided for @pfNoButtons.
  ///
  /// In en, this message translates to:
  /// **'This radio reported no programmable buttons.'**
  String get pfNoButtons;

  /// No description provided for @pfIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose what each programmable button does for every press type. Changes are written to the radio when you save.'**
  String get pfIntro;

  /// No description provided for @pfButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Button {number}'**
  String pfButtonLabel(int number);

  /// No description provided for @pfActionShort.
  ///
  /// In en, this message translates to:
  /// **'Short press'**
  String get pfActionShort;

  /// No description provided for @pfActionLong.
  ///
  /// In en, this message translates to:
  /// **'Long press'**
  String get pfActionLong;

  /// No description provided for @pfActionVeryLong.
  ///
  /// In en, this message translates to:
  /// **'Very long press'**
  String get pfActionVeryLong;

  /// No description provided for @pfActionVeryVeryLong.
  ///
  /// In en, this message translates to:
  /// **'Very-very long press'**
  String get pfActionVeryVeryLong;

  /// No description provided for @pfActionDouble.
  ///
  /// In en, this message translates to:
  /// **'Double press'**
  String get pfActionDouble;

  /// No description provided for @pfActionTriple.
  ///
  /// In en, this message translates to:
  /// **'Triple press'**
  String get pfActionTriple;

  /// No description provided for @pfActionRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get pfActionRepeat;

  /// No description provided for @pfActionPressDown.
  ///
  /// In en, this message translates to:
  /// **'Press down'**
  String get pfActionPressDown;

  /// No description provided for @pfActionRelease.
  ///
  /// In en, this message translates to:
  /// **'Release'**
  String get pfActionRelease;

  /// No description provided for @pfActionLongRelease.
  ///
  /// In en, this message translates to:
  /// **'Long release'**
  String get pfActionLongRelease;

  /// No description provided for @pfActionVeryLongRelease.
  ///
  /// In en, this message translates to:
  /// **'Very long release'**
  String get pfActionVeryLongRelease;

  /// No description provided for @pfActionVeryVeryLongRelease.
  ///
  /// In en, this message translates to:
  /// **'Very-very long release'**
  String get pfActionVeryVeryLongRelease;

  /// No description provided for @pfActionUnknown.
  ///
  /// In en, this message translates to:
  /// **'Action {action}'**
  String pfActionUnknown(int action);

  /// No description provided for @pfEffectDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get pfEffectDisabled;

  /// No description provided for @pfEffectAlarm.
  ///
  /// In en, this message translates to:
  /// **'Alarm'**
  String get pfEffectAlarm;

  /// No description provided for @pfEffectAlarmAndMute.
  ///
  /// In en, this message translates to:
  /// **'Alarm and Mute'**
  String get pfEffectAlarmAndMute;

  /// No description provided for @pfEffectToggleOffline.
  ///
  /// In en, this message translates to:
  /// **'Toggle Offline'**
  String get pfEffectToggleOffline;

  /// No description provided for @pfEffectToggleRadioTx.
  ///
  /// In en, this message translates to:
  /// **'Toggle Radio TX'**
  String get pfEffectToggleRadioTx;

  /// No description provided for @pfEffectToggleTxPower.
  ///
  /// In en, this message translates to:
  /// **'Toggle TX Power'**
  String get pfEffectToggleTxPower;

  /// No description provided for @pfEffectToggleFm.
  ///
  /// In en, this message translates to:
  /// **'Toggle FM Radio'**
  String get pfEffectToggleFm;

  /// No description provided for @pfEffectPrevChannel.
  ///
  /// In en, this message translates to:
  /// **'Previous Channel'**
  String get pfEffectPrevChannel;

  /// No description provided for @pfEffectNextChannel.
  ///
  /// In en, this message translates to:
  /// **'Next Channel'**
  String get pfEffectNextChannel;

  /// No description provided for @pfEffectTCall.
  ///
  /// In en, this message translates to:
  /// **'T-Call (1750 Hz)'**
  String get pfEffectTCall;

  /// No description provided for @pfEffectPrevRegion.
  ///
  /// In en, this message translates to:
  /// **'Previous Region'**
  String get pfEffectPrevRegion;

  /// No description provided for @pfEffectNextRegion.
  ///
  /// In en, this message translates to:
  /// **'Next Region'**
  String get pfEffectNextRegion;

  /// No description provided for @pfEffectToggleChScan.
  ///
  /// In en, this message translates to:
  /// **'Toggle Channel Scan'**
  String get pfEffectToggleChScan;

  /// No description provided for @pfEffectMainPtt.
  ///
  /// In en, this message translates to:
  /// **'Main PTT'**
  String get pfEffectMainPtt;

  /// No description provided for @pfEffectSubPtt.
  ///
  /// In en, this message translates to:
  /// **'Sub PTT'**
  String get pfEffectSubPtt;

  /// No description provided for @pfEffectToggleMonitor.
  ///
  /// In en, this message translates to:
  /// **'Toggle Monitor'**
  String get pfEffectToggleMonitor;

  /// No description provided for @pfEffectBtPairing.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth Pairing'**
  String get pfEffectBtPairing;

  /// No description provided for @pfEffectToggleDoubleCh.
  ///
  /// In en, this message translates to:
  /// **'Toggle Dual Channel'**
  String get pfEffectToggleDoubleCh;

  /// No description provided for @pfEffectToggleAbCh.
  ///
  /// In en, this message translates to:
  /// **'Toggle A/B Channel'**
  String get pfEffectToggleAbCh;

  /// No description provided for @pfEffectSendLocation.
  ///
  /// In en, this message translates to:
  /// **'Send Location'**
  String get pfEffectSendLocation;

  /// No description provided for @pfEffectOneClickLink.
  ///
  /// In en, this message translates to:
  /// **'One-Click Link'**
  String get pfEffectOneClickLink;

  /// No description provided for @pfEffectVolDown.
  ///
  /// In en, this message translates to:
  /// **'Volume Down'**
  String get pfEffectVolDown;

  /// No description provided for @pfEffectVolUp.
  ///
  /// In en, this message translates to:
  /// **'Volume Up'**
  String get pfEffectVolUp;

  /// No description provided for @pfEffectToggleMute.
  ///
  /// In en, this message translates to:
  /// **'Toggle Mute'**
  String get pfEffectToggleMute;

  /// No description provided for @pfEffectUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown ({effect})'**
  String pfEffectUnknown(int effect);

  /// No description provided for @importChannelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Import Channels'**
  String get importChannelsTitle;

  /// No description provided for @importChannelsTitleWith.
  ///
  /// In en, this message translates to:
  /// **'Import Channels — {name}'**
  String importChannelsTitleWith(String name);

  /// No description provided for @importIntro.
  ///
  /// In en, this message translates to:
  /// **'Drag a channel from the left onto a radio slot, or select a channel and a slot and press the arrow. Tap the info icon for details. Channels are written to the radio only when you press OK.'**
  String get importIntro;

  /// No description provided for @importOkCount.
  ///
  /// In en, this message translates to:
  /// **'OK ({count})'**
  String importOkCount(int count);

  /// No description provided for @importImportedHeader.
  ///
  /// In en, this message translates to:
  /// **'Imported ({count})'**
  String importImportedHeader(int count);

  /// No description provided for @importNoChannels.
  ///
  /// In en, this message translates to:
  /// **'No channels imported.'**
  String get importNoChannels;

  /// No description provided for @importRadioChannelsHeader.
  ///
  /// In en, this message translates to:
  /// **'Radio Channels ({count})'**
  String importRadioChannelsHeader(int count);

  /// No description provided for @importNoRadioChannels.
  ///
  /// In en, this message translates to:
  /// **'No radio channels.'**
  String get importNoRadioChannels;

  /// No description provided for @importMoveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Move selected channel to selected slot'**
  String get importMoveTooltip;

  /// No description provided for @importCopyAllTooltip.
  ///
  /// In en, this message translates to:
  /// **'Copy all imported channels to radio slots 1:1'**
  String get importCopyAllTooltip;

  /// No description provided for @importChannelShort.
  ///
  /// In en, this message translates to:
  /// **'Ch {number}'**
  String importChannelShort(int number);

  /// No description provided for @importClearTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear pending assignment'**
  String get importClearTooltip;

  /// No description provided for @importChannelDetails.
  ///
  /// In en, this message translates to:
  /// **'Channel details'**
  String get importChannelDetails;

  /// No description provided for @riTitle.
  ///
  /// In en, this message translates to:
  /// **'Radio Information'**
  String get riTitle;

  /// No description provided for @riNoRadioConnected.
  ///
  /// In en, this message translates to:
  /// **'No radio connected'**
  String get riNoRadioConnected;

  /// No description provided for @riConnectPrompt.
  ///
  /// In en, this message translates to:
  /// **'Connect a radio to view its information.'**
  String get riConnectPrompt;

  /// No description provided for @riRadioFallback.
  ///
  /// In en, this message translates to:
  /// **'Radio {id}'**
  String riRadioFallback(int id);

  /// No description provided for @riSectionRadio.
  ///
  /// In en, this message translates to:
  /// **'Radio'**
  String get riSectionRadio;

  /// No description provided for @riSectionDeviceInfo.
  ///
  /// In en, this message translates to:
  /// **'Device Information'**
  String get riSectionDeviceInfo;

  /// No description provided for @riSectionDeviceStatus.
  ///
  /// In en, this message translates to:
  /// **'Device Status'**
  String get riSectionDeviceStatus;

  /// No description provided for @riSectionDeviceSettings.
  ///
  /// In en, this message translates to:
  /// **'Device Settings'**
  String get riSectionDeviceSettings;

  /// No description provided for @riSectionBss.
  ///
  /// In en, this message translates to:
  /// **'BSS Settings'**
  String get riSectionBss;

  /// No description provided for @riSectionPosition.
  ///
  /// In en, this message translates to:
  /// **'Position'**
  String get riSectionPosition;

  /// No description provided for @riSectionFreqRanges.
  ///
  /// In en, this message translates to:
  /// **'Frequency Ranges'**
  String get riSectionFreqRanges;

  /// No description provided for @riName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get riName;

  /// No description provided for @riStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get riStatus;

  /// No description provided for @riSettingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get riSettingsLabel;

  /// No description provided for @riNoData.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get riNoData;

  /// No description provided for @riNoGpsData.
  ///
  /// In en, this message translates to:
  /// **'No GPS data'**
  String get riNoGpsData;

  /// No description provided for @riNoGpsLock.
  ///
  /// In en, this message translates to:
  /// **'No GPS lock'**
  String get riNoGpsLock;

  /// No description provided for @riGpsLocked.
  ///
  /// In en, this message translates to:
  /// **'GPS locked'**
  String get riGpsLocked;

  /// No description provided for @riTrue.
  ///
  /// In en, this message translates to:
  /// **'True'**
  String get riTrue;

  /// No description provided for @riFalse.
  ///
  /// In en, this message translates to:
  /// **'False'**
  String get riFalse;

  /// No description provided for @riPresent.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get riPresent;

  /// No description provided for @riNotPresent.
  ///
  /// In en, this message translates to:
  /// **'Not-Present'**
  String get riNotPresent;

  /// No description provided for @riSupported.
  ///
  /// In en, this message translates to:
  /// **'Supported'**
  String get riSupported;

  /// No description provided for @riNotSupported.
  ///
  /// In en, this message translates to:
  /// **'Not-Supported'**
  String get riNotSupported;

  /// No description provided for @riCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get riCurrent;

  /// No description provided for @riOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get riOff;

  /// No description provided for @riChannelValue.
  ///
  /// In en, this message translates to:
  /// **'Channel {number}'**
  String riChannelValue(int number);

  /// No description provided for @riSeconds.
  ///
  /// In en, this message translates to:
  /// **'{count} second(s)'**
  String riSeconds(int count);

  /// No description provided for @riMeters.
  ///
  /// In en, this message translates to:
  /// **'{value} meters'**
  String riMeters(String value);

  /// No description provided for @riDegrees.
  ///
  /// In en, this message translates to:
  /// **'{value} degrees'**
  String riDegrees(String value);

  /// No description provided for @riProductId.
  ///
  /// In en, this message translates to:
  /// **'Product ID'**
  String get riProductId;

  /// No description provided for @riVendorId.
  ///
  /// In en, this message translates to:
  /// **'Vendor ID'**
  String get riVendorId;

  /// No description provided for @riDmrSupport.
  ///
  /// In en, this message translates to:
  /// **'DMR Support'**
  String get riDmrSupport;

  /// No description provided for @riGmrsSupport.
  ///
  /// In en, this message translates to:
  /// **'GMRS Support'**
  String get riGmrsSupport;

  /// No description provided for @riHardwareSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Hardware Speaker'**
  String get riHardwareSpeaker;

  /// No description provided for @riHardwareVersion.
  ///
  /// In en, this message translates to:
  /// **'Hardware Version'**
  String get riHardwareVersion;

  /// No description provided for @riSoftwareVersion.
  ///
  /// In en, this message translates to:
  /// **'Software Version'**
  String get riSoftwareVersion;

  /// No description provided for @riRegionCount.
  ///
  /// In en, this message translates to:
  /// **'Region Count'**
  String get riRegionCount;

  /// No description provided for @riMediumPower.
  ///
  /// In en, this message translates to:
  /// **'Medium Power'**
  String get riMediumPower;

  /// No description provided for @riChannelCount.
  ///
  /// In en, this message translates to:
  /// **'Channel Count'**
  String get riChannelCount;

  /// No description provided for @riNoaa.
  ///
  /// In en, this message translates to:
  /// **'NOAA'**
  String get riNoaa;

  /// No description provided for @riWeather.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get riWeather;

  /// No description provided for @riWeatherChannel.
  ///
  /// In en, this message translates to:
  /// **'Weather {number}'**
  String riWeatherChannel(int number);

  /// No description provided for @riBroadcastFm.
  ///
  /// In en, this message translates to:
  /// **'Broadcast FM'**
  String get riBroadcastFm;

  /// No description provided for @riRadioLabel.
  ///
  /// In en, this message translates to:
  /// **'Radio'**
  String get riRadioLabel;

  /// No description provided for @riVfo.
  ///
  /// In en, this message translates to:
  /// **'VFO'**
  String get riVfo;

  /// No description provided for @riFreqRangeCount.
  ///
  /// In en, this message translates to:
  /// **'Freq Range Count'**
  String get riFreqRangeCount;

  /// No description provided for @riPowerOn.
  ///
  /// In en, this message translates to:
  /// **'Power On'**
  String get riPowerOn;

  /// No description provided for @riInTx.
  ///
  /// In en, this message translates to:
  /// **'In TX'**
  String get riInTx;

  /// No description provided for @riInRx.
  ///
  /// In en, this message translates to:
  /// **'In RX'**
  String get riInRx;

  /// No description provided for @riDoubleChannelLabel.
  ///
  /// In en, this message translates to:
  /// **'Double Channel'**
  String get riDoubleChannelLabel;

  /// No description provided for @riScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning'**
  String get riScanning;

  /// No description provided for @riCurrentChannelId.
  ///
  /// In en, this message translates to:
  /// **'Current Channel ID'**
  String get riCurrentChannelId;

  /// No description provided for @riGpsLockedLabel.
  ///
  /// In en, this message translates to:
  /// **'GPS Locked'**
  String get riGpsLockedLabel;

  /// No description provided for @riHfpConnected.
  ///
  /// In en, this message translates to:
  /// **'HFP Connected'**
  String get riHfpConnected;

  /// No description provided for @riAocConnected.
  ///
  /// In en, this message translates to:
  /// **'AOC Connected'**
  String get riAocConnected;

  /// No description provided for @riRssi.
  ///
  /// In en, this message translates to:
  /// **'RSSI'**
  String get riRssi;

  /// No description provided for @riCurrentRegion.
  ///
  /// In en, this message translates to:
  /// **'Current Region'**
  String get riCurrentRegion;

  /// No description provided for @riAccuracy.
  ///
  /// In en, this message translates to:
  /// **'Accuracy'**
  String get riAccuracy;

  /// No description provided for @riReceivedTime.
  ///
  /// In en, this message translates to:
  /// **'Received Time'**
  String get riReceivedTime;

  /// No description provided for @riGpsTimeLocal.
  ///
  /// In en, this message translates to:
  /// **'GPS Time Local'**
  String get riGpsTimeLocal;

  /// No description provided for @riGpsTimeUtcLabel.
  ///
  /// In en, this message translates to:
  /// **'GPS Time UTC'**
  String get riGpsTimeUtcLabel;

  /// No description provided for @tabDetach.
  ///
  /// In en, this message translates to:
  /// **'Detach...'**
  String get tabDetach;

  /// No description provided for @tabShow.
  ///
  /// In en, this message translates to:
  /// **'Show Tab'**
  String get tabShow;

  /// No description provided for @tabCustomize.
  ///
  /// In en, this message translates to:
  /// **'Customize...'**
  String get tabCustomize;

  /// No description provided for @menuCustomizeTabs.
  ///
  /// In en, this message translates to:
  /// **'Customize Tabs...'**
  String get menuCustomizeTabs;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @radioReorder.
  ///
  /// In en, this message translates to:
  /// **'Reorder...'**
  String get radioReorder;

  /// No description provided for @radioReorderTitle.
  ///
  /// In en, this message translates to:
  /// **'Reorder Channels'**
  String get radioReorderTitle;

  /// No description provided for @radioReorderHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the handles or use the arrows to change the channel order.'**
  String get radioReorderHint;

  /// No description provided for @radioReorderChanged.
  ///
  /// In en, this message translates to:
  /// **'The channel list changed. Reopen Reorder to try again.'**
  String get radioReorderChanged;

  /// No description provided for @tabCustomizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Customize Tabs'**
  String get tabCustomizeTitle;

  /// No description provided for @tabCustomizeHint.
  ///
  /// In en, this message translates to:
  /// **'Check tabs to show them and drag the handles to reorder them. Some tabs only appear when their feature or layout is available.'**
  String get tabCustomizeHint;

  /// No description provided for @tabCustomizeKeepOne.
  ///
  /// In en, this message translates to:
  /// **'Keep at least one available tab visible.'**
  String get tabCustomizeKeepOne;

  /// No description provided for @tabRestoreDefaults.
  ///
  /// In en, this message translates to:
  /// **'Restore Defaults'**
  String get tabRestoreDefaults;

  /// No description provided for @tabClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get tabClear;

  /// No description provided for @tabSaveToFile.
  ///
  /// In en, this message translates to:
  /// **'Save to File...'**
  String get tabSaveToFile;

  /// No description provided for @commonNoRadioConnected.
  ///
  /// In en, this message translates to:
  /// **'No radio connected.'**
  String get commonNoRadioConnected;

  /// No description provided for @errorOpeningFileDialog.
  ///
  /// In en, this message translates to:
  /// **'Error opening file dialog: {error}'**
  String errorOpeningFileDialog(String error);

  /// No description provided for @errorSavingFile.
  ///
  /// In en, this message translates to:
  /// **'Error saving file: {error}'**
  String errorSavingFile(String error);

  /// No description provided for @debugSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Save Debug Log'**
  String get debugSaveTitle;

  /// No description provided for @debugLogSavedTo.
  ///
  /// In en, this message translates to:
  /// **'Debug log saved to {path}'**
  String debugLogSavedTo(String path);

  /// No description provided for @debugShowBluetoothFrames.
  ///
  /// In en, this message translates to:
  /// **'Show Bluetooth Frames'**
  String get debugShowBluetoothFrames;

  /// No description provided for @debugLoopbackMode.
  ///
  /// In en, this message translates to:
  /// **'Loopback Mode'**
  String get debugLoopbackMode;

  /// No description provided for @debugQueryDeviceNames.
  ///
  /// In en, this message translates to:
  /// **'Query Device Names'**
  String get debugQueryDeviceNames;

  /// No description provided for @debugRawCommand.
  ///
  /// In en, this message translates to:
  /// **'Raw Command...'**
  String get debugRawCommand;

  /// No description provided for @debugAutoScroll.
  ///
  /// In en, this message translates to:
  /// **'Auto Scroll'**
  String get debugAutoScroll;

  /// No description provided for @debugFirmwareUpdate.
  ///
  /// In en, this message translates to:
  /// **'Firmware Update...'**
  String get debugFirmwareUpdate;

  /// No description provided for @debugShowBuiltInMenus.
  ///
  /// In en, this message translates to:
  /// **'Show Built-in Menus'**
  String get debugShowBuiltInMenus;

  /// No description provided for @packetsCopyHex.
  ///
  /// In en, this message translates to:
  /// **'Copy HEX packet'**
  String get packetsCopyHex;

  /// No description provided for @packetsHexCopied.
  ///
  /// In en, this message translates to:
  /// **'HEX packet copied to clipboard'**
  String get packetsHexCopied;

  /// No description provided for @packetsCopyPackets.
  ///
  /// In en, this message translates to:
  /// **'Copy Packets'**
  String get packetsCopyPackets;

  /// No description provided for @packetsCopied.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 packet copied to clipboard} other{{count} packets copied to clipboard}}'**
  String packetsCopied(int count);

  /// No description provided for @packetsSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Save Packet Capture'**
  String get packetsSaveTitle;

  /// No description provided for @packetsSaved.
  ///
  /// In en, this message translates to:
  /// **'Packet capture saved'**
  String get packetsSaved;

  /// No description provided for @packetsSavedTo.
  ///
  /// In en, this message translates to:
  /// **'Packet capture saved to {path}'**
  String packetsSavedTo(String path);

  /// No description provided for @packetsShowDecode.
  ///
  /// In en, this message translates to:
  /// **'Show Packet Decode'**
  String get packetsShowDecode;

  /// No description provided for @packetsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No packets captured'**
  String get packetsEmpty;

  /// No description provided for @packetsColTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get packetsColTime;

  /// No description provided for @packetsColChannel.
  ///
  /// In en, this message translates to:
  /// **'Channel'**
  String get packetsColChannel;

  /// No description provided for @packetsColRadio.
  ///
  /// In en, this message translates to:
  /// **'Radio'**
  String get packetsColRadio;

  /// No description provided for @packetsColData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get packetsColData;

  /// No description provided for @commonAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonEditEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Edit...'**
  String get commonEditEllipsis;

  /// No description provided for @commonAddEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Add...'**
  String get commonAddEllipsis;

  /// No description provided for @commonExportEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Export...'**
  String get commonExportEllipsis;

  /// No description provided for @commonImportEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Import...'**
  String get commonImportEllipsis;

  /// No description provided for @contactsTypeGeneric.
  ///
  /// In en, this message translates to:
  /// **'Generic Stations'**
  String get contactsTypeGeneric;

  /// No description provided for @contactsTypeAprs.
  ///
  /// In en, this message translates to:
  /// **'APRS Stations'**
  String get contactsTypeAprs;

  /// No description provided for @contactsTypeTerminal.
  ///
  /// In en, this message translates to:
  /// **'Terminal Stations'**
  String get contactsTypeTerminal;

  /// No description provided for @contactsTypeBbs.
  ///
  /// In en, this message translates to:
  /// **'BBS Stations'**
  String get contactsTypeBbs;

  /// No description provided for @contactsTypeWinlink.
  ///
  /// In en, this message translates to:
  /// **'Winlink Stations'**
  String get contactsTypeWinlink;

  /// No description provided for @contactsTypeTorrent.
  ///
  /// In en, this message translates to:
  /// **'Torrent Stations'**
  String get contactsTypeTorrent;

  /// No description provided for @contactsTypeAgwpe.
  ///
  /// In en, this message translates to:
  /// **'AGWPE Stations'**
  String get contactsTypeAgwpe;

  /// No description provided for @contactsTypeSms.
  ///
  /// In en, this message translates to:
  /// **'SMS / Phone Contacts'**
  String get contactsTypeSms;

  /// No description provided for @contactsTypeEmail.
  ///
  /// In en, this message translates to:
  /// **'Email Contacts'**
  String get contactsTypeEmail;

  /// No description provided for @contactsTypeMeshCore.
  ///
  /// In en, this message translates to:
  /// **'MeshCore Users'**
  String get contactsTypeMeshCore;

  /// No description provided for @contactsExists.
  ///
  /// In en, this message translates to:
  /// **'A station with this callsign and type already exists'**
  String get contactsExists;

  /// No description provided for @contactsRemovePrompt.
  ///
  /// In en, this message translates to:
  /// **'Remove selected station?'**
  String get contactsRemovePrompt;

  /// No description provided for @contactsNoExport.
  ///
  /// In en, this message translates to:
  /// **'There are no stations to export'**
  String get contactsNoExport;

  /// No description provided for @contactsExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export Stations'**
  String get contactsExportTitle;

  /// No description provided for @contactsImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import Stations'**
  String get contactsImportTitle;

  /// No description provided for @contactsExported.
  ///
  /// In en, this message translates to:
  /// **'Exported {count} stations'**
  String contactsExported(int count);

  /// No description provided for @contactsImported.
  ///
  /// In en, this message translates to:
  /// **'Imported {count} stations'**
  String contactsImported(int count);

  /// No description provided for @contactsUnableOpen.
  ///
  /// In en, this message translates to:
  /// **'Unable to open address book'**
  String get contactsUnableOpen;

  /// No description provided for @contactsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid address book'**
  String get contactsInvalid;

  /// No description provided for @contactsColCallsign.
  ///
  /// In en, this message translates to:
  /// **'Callsign'**
  String get contactsColCallsign;

  /// No description provided for @contactsColId.
  ///
  /// In en, this message translates to:
  /// **'ID'**
  String get contactsColId;

  /// No description provided for @contactsColName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get contactsColName;

  /// No description provided for @contactsColDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get contactsColDescription;

  /// No description provided for @terminalHeaderWith.
  ///
  /// In en, this message translates to:
  /// **'Terminal - {callsign}'**
  String terminalHeaderWith(String callsign);

  /// No description provided for @terminalNoRadio.
  ///
  /// In en, this message translates to:
  /// **'No available radio to connect.'**
  String get terminalNoRadio;

  /// No description provided for @terminalShowCallsign.
  ///
  /// In en, this message translates to:
  /// **'Show Callsign'**
  String get terminalShowCallsign;

  /// No description provided for @terminalWordWrap.
  ///
  /// In en, this message translates to:
  /// **'Word Wrap'**
  String get terminalWordWrap;

  /// No description provided for @terminalWaitForConnection.
  ///
  /// In en, this message translates to:
  /// **'Wait for Connection...'**
  String get terminalWaitForConnection;

  /// No description provided for @terminalConnectLocalBbs.
  ///
  /// In en, this message translates to:
  /// **'Connect to Local BBS'**
  String get terminalConnectLocalBbs;

  /// No description provided for @terminalWaitingForConnection.
  ///
  /// In en, this message translates to:
  /// **'Waiting for connection...'**
  String get terminalWaitingForConnection;

  /// No description provided for @terminalConnectedFrom.
  ///
  /// In en, this message translates to:
  /// **'Connected from {callsign}'**
  String terminalConnectedFrom(String callsign);

  /// No description provided for @terminalSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get terminalSend;

  /// No description provided for @terminalConnectedTo.
  ///
  /// In en, this message translates to:
  /// **'Connected to {callsign}'**
  String terminalConnectedTo(String callsign);

  /// No description provided for @terminalConnectingTo.
  ///
  /// In en, this message translates to:
  /// **'Connecting to {callsign}...'**
  String terminalConnectingTo(String callsign);

  /// No description provided for @terminalInvalidCallsignDest.
  ///
  /// In en, this message translates to:
  /// **'Invalid callsign/destination'**
  String get terminalInvalidCallsignDest;

  /// No description provided for @terminalInvalidCallsign.
  ///
  /// In en, this message translates to:
  /// **'Invalid callsign'**
  String get terminalInvalidCallsign;

  /// No description provided for @terminalNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get terminalNotConnected;

  /// No description provided for @terminalBusy.
  ///
  /// In en, this message translates to:
  /// **'The terminal is already in use'**
  String get terminalBusy;

  /// No description provided for @terminalXaraRequiresAudio.
  ///
  /// In en, this message translates to:
  /// **'Enable the radio audio to use XARA. XARA is not available on web or iOS.'**
  String get terminalXaraRequiresAudio;

  /// No description provided for @terminalXaraNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'The XARA connection failed or timed out.'**
  String get terminalXaraNoAnswer;

  /// No description provided for @terminalXaraLockTimeout.
  ///
  /// In en, this message translates to:
  /// **'Could not lock and tune the radio to the terminal channel.'**
  String get terminalXaraLockTimeout;

  /// No description provided for @terminalXaraDisconnectTimeout.
  ///
  /// In en, this message translates to:
  /// **'The XARA disconnect timed out; the link was aborted.'**
  String get terminalXaraDisconnectTimeout;

  /// No description provided for @terminalXaraPathInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter up to two valid digipeater callsigns, separated by commas.'**
  String get terminalXaraPathInvalid;

  /// No description provided for @terminalError.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String terminalError(String error);

  /// No description provided for @terminalBrotli.
  ///
  /// In en, this message translates to:
  /// **'Received a Brotli-compressed packet (not supported)'**
  String get terminalBrotli;

  /// No description provided for @terminalSendFile.
  ///
  /// In en, this message translates to:
  /// **'Send File...'**
  String get terminalSendFile;

  /// No description provided for @terminalSaveFileTitle.
  ///
  /// In en, this message translates to:
  /// **'Save Received File'**
  String get terminalSaveFileTitle;

  /// No description provided for @terminalCancelTransfer.
  ///
  /// In en, this message translates to:
  /// **'Cancel transfer'**
  String get terminalCancelTransfer;

  /// No description provided for @terminalTransferInProgress.
  ///
  /// In en, this message translates to:
  /// **'A file transfer is already in progress'**
  String get terminalTransferInProgress;

  /// No description provided for @terminalSendingFile.
  ///
  /// In en, this message translates to:
  /// **'Sending {filename}...'**
  String terminalSendingFile(String filename);

  /// No description provided for @terminalReceivingFile.
  ///
  /// In en, this message translates to:
  /// **'Receiving {filename}...'**
  String terminalReceivingFile(String filename);

  /// No description provided for @terminalFileSent.
  ///
  /// In en, this message translates to:
  /// **'File sent: {filename}'**
  String terminalFileSent(String filename);

  /// No description provided for @terminalFileReceived.
  ///
  /// In en, this message translates to:
  /// **'File received: {filename} ({bytes} bytes)'**
  String terminalFileReceived(String filename, int bytes);

  /// No description provided for @terminalFileTransferError.
  ///
  /// In en, this message translates to:
  /// **'File transfer error: {message}'**
  String terminalFileTransferError(String message);

  /// No description provided for @audioSectionDevices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get audioSectionDevices;

  /// No description provided for @audioRefreshDevices.
  ///
  /// In en, this message translates to:
  /// **'Refresh device list'**
  String get audioRefreshDevices;

  /// No description provided for @audioOutput.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get audioOutput;

  /// No description provided for @audioInput.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get audioInput;

  /// No description provided for @audioVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get audioVolume;

  /// No description provided for @audioSquelch.
  ///
  /// In en, this message translates to:
  /// **'Squelch'**
  String get audioSquelch;

  /// No description provided for @audioSectionComputer.
  ///
  /// In en, this message translates to:
  /// **'Application'**
  String get audioSectionComputer;

  /// No description provided for @audioApplication.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get audioApplication;

  /// No description provided for @audioMaster.
  ///
  /// In en, this message translates to:
  /// **'Master'**
  String get audioMaster;

  /// No description provided for @audioMicGain.
  ///
  /// In en, this message translates to:
  /// **'Mic Gain'**
  String get audioMicGain;

  /// No description provided for @audioMicNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Microphone capture is not available on this platform.'**
  String get audioMicNotAvailable;

  /// No description provided for @audioMicNotSupported.
  ///
  /// In en, this message translates to:
  /// **'Microphone capture is not supported here.'**
  String get audioMicNotSupported;

  /// No description provided for @audioSpectRadio.
  ///
  /// In en, this message translates to:
  /// **'Radio Spectrograph'**
  String get audioSpectRadio;

  /// No description provided for @audioSpectMic.
  ///
  /// In en, this message translates to:
  /// **'Microphone Spectrograph'**
  String get audioSpectMic;

  /// No description provided for @audioSpectNone.
  ///
  /// In en, this message translates to:
  /// **'Spectrograph'**
  String get audioSpectNone;

  /// No description provided for @audioSpectMenuNone.
  ///
  /// In en, this message translates to:
  /// **'No Spectrograph'**
  String get audioSpectMenuNone;

  /// Audio tab reception analysis title for the selected software modem (XARA, VardeFM or Data2G).
  ///
  /// In en, this message translates to:
  /// **'{protocol} Reception Quality'**
  String audioSignalQuality(String protocol);

  /// Audio tab reception analysis title for the selected software modem (XARA, VardeFM or Data2G).
  ///
  /// In en, this message translates to:
  /// **'{protocol} Signal Analysis'**
  String audioSignalAnalysis(String protocol);

  /// No description provided for @audioDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get audioDefault;

  /// No description provided for @audioMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get audioMute;

  /// No description provided for @audioUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get audioUnmute;

  /// No description provided for @audioEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get audioEnable;

  /// No description provided for @audioDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get audioDisable;

  /// No description provided for @audioNa.
  ///
  /// In en, this message translates to:
  /// **'N/A'**
  String get audioNa;

  /// No description provided for @bbsCustomize.
  ///
  /// In en, this message translates to:
  /// **'Customize...'**
  String get bbsCustomize;

  /// No description provided for @bbsCustomizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Customize BBS'**
  String get bbsCustomizeTitle;

  /// No description provided for @bbsCustomizeGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get bbsCustomizeGeneral;

  /// No description provided for @bbsCustomizeGames.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get bbsCustomizeGames;

  /// No description provided for @bbsCustomizeAprs.
  ///
  /// In en, this message translates to:
  /// **'APRS'**
  String get bbsCustomizeAprs;

  /// No description provided for @bbsWelcomeMessage.
  ///
  /// In en, this message translates to:
  /// **'Welcome Message'**
  String get bbsWelcomeMessage;

  /// No description provided for @bbsWelcomeMessageHelp.
  ///
  /// In en, this message translates to:
  /// **'Shown at the top of the BBS main menu.'**
  String get bbsWelcomeMessageHelp;

  /// No description provided for @bbsAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Announcement'**
  String get bbsAnnouncement;

  /// No description provided for @bbsAnnouncementEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable announcement'**
  String get bbsAnnouncementEnable;

  /// No description provided for @bbsAnnouncementText.
  ///
  /// In en, this message translates to:
  /// **'Announcement text'**
  String get bbsAnnouncementText;

  /// No description provided for @bbsAnnouncementHelp.
  ///
  /// In en, this message translates to:
  /// **'Adds a [N]ews option to the BBS menu that shows this text. Stations are told about it when they connect.'**
  String get bbsAnnouncementHelp;

  /// No description provided for @bbsCallsignLookup.
  ///
  /// In en, this message translates to:
  /// **'Callsign Lookup'**
  String get bbsCallsignLookup;

  /// No description provided for @bbsCallsignLookupEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable callsign lookup'**
  String get bbsCallsignLookupEnable;

  /// No description provided for @bbsCallsignLookupHelp.
  ///
  /// In en, this message translates to:
  /// **'Stations can look up license details in the offline callsign database with C <callsign>, when a database is installed.'**
  String get bbsCallsignLookupHelp;

  /// No description provided for @bbsUploads.
  ///
  /// In en, this message translates to:
  /// **'Uploads'**
  String get bbsUploads;

  /// No description provided for @bbsMaxUploadSize.
  ///
  /// In en, this message translates to:
  /// **'Maximum upload size (KB)'**
  String get bbsMaxUploadSize;

  /// No description provided for @bbsMaxUploadSizeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a size between 1 and {max} KB'**
  String bbsMaxUploadSizeInvalid(int max);

  /// No description provided for @bbsUploadsHelp.
  ///
  /// In en, this message translates to:
  /// **'Stations upload files with YAPP over an AX.25 connection or from the web BBS.'**
  String get bbsUploadsHelp;

  /// No description provided for @bbsDownloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get bbsDownloads;

  /// No description provided for @bbsDownloadsHelp.
  ///
  /// In en, this message translates to:
  /// **'Every file in the BBS file area is offered for download. Add or delete files to choose what is offered.'**
  String get bbsDownloadsHelp;

  /// No description provided for @bbsManageFiles.
  ///
  /// In en, this message translates to:
  /// **'Manage Files...'**
  String get bbsManageFiles;

  /// No description provided for @bbsGamesEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable games'**
  String get bbsGamesEnable;

  /// No description provided for @bbsGamesHelp.
  ///
  /// In en, this message translates to:
  /// **'Stations list games with G, start one with G <number> and leave with QUIT.'**
  String get bbsGamesHelp;

  /// No description provided for @bbsGameGuess.
  ///
  /// In en, this message translates to:
  /// **'Guess the number'**
  String get bbsGameGuess;

  /// No description provided for @bbsGameHangman.
  ///
  /// In en, this message translates to:
  /// **'Hangman'**
  String get bbsGameHangman;

  /// No description provided for @bbsGameMorse.
  ///
  /// In en, this message translates to:
  /// **'Morse quiz'**
  String get bbsGameMorse;

  /// No description provided for @bbsGameTtt.
  ///
  /// In en, this message translates to:
  /// **'Tic-tac-toe'**
  String get bbsGameTtt;

  /// No description provided for @bbsAprsMessagesEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable APRS messages'**
  String get bbsAprsMessagesEnable;

  /// No description provided for @bbsAprsMessagesHelp.
  ///
  /// In en, this message translates to:
  /// **'Stations can list the APRS messages heard with A, and the ones addressed to them with AM.'**
  String get bbsAprsMessagesHelp;

  /// No description provided for @bbsAprsLookupEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable APRS station lookup'**
  String get bbsAprsLookupEnable;

  /// No description provided for @bbsAprsLookupHelp.
  ///
  /// In en, this message translates to:
  /// **'Stations can see the last position, comment and weather heard from an APRS station with AP <callsign>.'**
  String get bbsAprsLookupHelp;

  /// No description provided for @bbsAprsHeardEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable list of heard APRS stations'**
  String get bbsAprsHeardEnable;

  /// No description provided for @bbsAprsHeardHelp.
  ///
  /// In en, this message translates to:
  /// **'Stations can list the most recently heard APRS stations with AH.'**
  String get bbsAprsHeardHelp;

  /// No description provided for @bbsCustomizeWinlink.
  ///
  /// In en, this message translates to:
  /// **'Winlink'**
  String get bbsCustomizeWinlink;

  /// No description provided for @bbsWinlinkGateway.
  ///
  /// In en, this message translates to:
  /// **'Winlink Gateway'**
  String get bbsWinlinkGateway;

  /// No description provided for @bbsWinlinkGatewayEnable.
  ///
  /// In en, this message translates to:
  /// **'Act as a Winlink gateway'**
  String get bbsWinlinkGatewayEnable;

  /// No description provided for @bbsWinlinkGatewayHelp.
  ///
  /// In en, this message translates to:
  /// **'Winlink stations that connect are relayed to the Winlink CMS over the Internet using their own callsign. When off, or when the CMS cannot be reached, mail is exchanged with this station\'s local mailbox instead.'**
  String get bbsWinlinkGatewayHelp;

  /// No description provided for @bbsCustomizeAccess.
  ///
  /// In en, this message translates to:
  /// **'Access'**
  String get bbsCustomizeAccess;

  /// No description provided for @bbsAccessMode.
  ///
  /// In en, this message translates to:
  /// **'Station Access'**
  String get bbsAccessMode;

  /// No description provided for @bbsAccessOpen.
  ///
  /// In en, this message translates to:
  /// **'Open to all stations, except those on the deny list'**
  String get bbsAccessOpen;

  /// No description provided for @bbsAccessAllowListOnly.
  ///
  /// In en, this message translates to:
  /// **'Only stations on the allow list'**
  String get bbsAccessAllowListOnly;

  /// No description provided for @bbsAccessHelp.
  ///
  /// In en, this message translates to:
  /// **'A callsign without an SSID (N0CALL) matches all of its SSIDs; with an SSID (N0CALL-7) it matches only that one. Applies to radio and web BBS connections. Web callsigns are not verified.'**
  String get bbsAccessHelp;

  /// No description provided for @bbsAllowList.
  ///
  /// In en, this message translates to:
  /// **'Allow List'**
  String get bbsAllowList;

  /// No description provided for @bbsDenyList.
  ///
  /// In en, this message translates to:
  /// **'Deny List'**
  String get bbsDenyList;

  /// No description provided for @bbsAccessCallsign.
  ///
  /// In en, this message translates to:
  /// **'Callsign'**
  String get bbsAccessCallsign;

  /// No description provided for @bbsAccessAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get bbsAccessAdd;

  /// No description provided for @bbsAccessRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get bbsAccessRemove;

  /// No description provided for @bbsAccessEmpty.
  ///
  /// In en, this message translates to:
  /// **'No stations'**
  String get bbsAccessEmpty;

  /// No description provided for @bbsAccessInvalidCallsign.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid callsign'**
  String get bbsAccessInvalidCallsign;

  /// No description provided for @bbsHeaderActive.
  ///
  /// In en, this message translates to:
  /// **'BBS - Active'**
  String get bbsHeaderActive;

  /// No description provided for @bbsActivate.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get bbsActivate;

  /// No description provided for @bbsDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get bbsDeactivate;

  /// No description provided for @bbsViewTraffic.
  ///
  /// In en, this message translates to:
  /// **'View Traffic'**
  String get bbsViewTraffic;

  /// No description provided for @bbsClearTraffic.
  ///
  /// In en, this message translates to:
  /// **'Clear Traffic'**
  String get bbsClearTraffic;

  /// No description provided for @bbsClearStats.
  ///
  /// In en, this message translates to:
  /// **'Clear Stats'**
  String get bbsClearStats;

  /// No description provided for @bbsColCallSign.
  ///
  /// In en, this message translates to:
  /// **'Call Sign'**
  String get bbsColCallSign;

  /// No description provided for @bbsColLastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last Seen'**
  String get bbsColLastSeen;

  /// No description provided for @bbsColStats.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get bbsColStats;

  /// No description provided for @bbsTraffic.
  ///
  /// In en, this message translates to:
  /// **'Traffic'**
  String get bbsTraffic;

  /// No description provided for @bbsJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get bbsJustNow;

  /// No description provided for @bbsFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get bbsFiles;

  /// No description provided for @bbsFilesTitle.
  ///
  /// In en, this message translates to:
  /// **'BBS Files'**
  String get bbsFilesTitle;

  /// No description provided for @bbsFilesAdd.
  ///
  /// In en, this message translates to:
  /// **'Add Files...'**
  String get bbsFilesAdd;

  /// No description provided for @bbsFilesOpenFolder.
  ///
  /// In en, this message translates to:
  /// **'Open Folder'**
  String get bbsFilesOpenFolder;

  /// No description provided for @bbsFilesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No files yet. Add files here, copy them into the folder, or let stations upload them.'**
  String get bbsFilesEmpty;

  /// No description provided for @bbsFilesAllowUploads.
  ///
  /// In en, this message translates to:
  /// **'Allow stations to upload files to the BBS'**
  String get bbsFilesAllowUploads;

  /// No description provided for @bbsFilesColName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get bbsFilesColName;

  /// No description provided for @bbsFilesColSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get bbsFilesColSize;

  /// No description provided for @bbsFilesColUploader.
  ///
  /// In en, this message translates to:
  /// **'Uploaded By'**
  String get bbsFilesColUploader;

  /// No description provided for @bbsFilesColDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get bbsFilesColDate;

  /// No description provided for @bbsFilesSysop.
  ///
  /// In en, this message translates to:
  /// **'Sysop'**
  String get bbsFilesSysop;

  /// No description provided for @bbsFilesDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String bbsFilesDeleteConfirm(String name);

  /// No description provided for @bbsFilesAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not add {name}.'**
  String bbsFilesAddFailed(String name);

  /// No description provided for @bbsAllSessions.
  ///
  /// In en, this message translates to:
  /// **'All Sessions'**
  String get bbsAllSessions;

  /// No description provided for @bbsAllSessionsCount.
  ///
  /// In en, this message translates to:
  /// **'All sessions ({count} active)'**
  String bbsAllSessionsCount(int count);

  /// No description provided for @bbsSessionEnded.
  ///
  /// In en, this message translates to:
  /// **'ended'**
  String get bbsSessionEnded;

  /// No description provided for @bbsNoActiveSessions.
  ///
  /// In en, this message translates to:
  /// **'No active sessions'**
  String get bbsNoActiveSessions;

  /// No description provided for @bbsSessionPickerTooltip.
  ///
  /// In en, this message translates to:
  /// **'Choose which session to follow'**
  String get bbsSessionPickerTooltip;

  /// No description provided for @bbsShowSessionTraffic.
  ///
  /// In en, this message translates to:
  /// **'Show Session Traffic'**
  String get bbsShowSessionTraffic;

  /// No description provided for @bbsMinAgo.
  ///
  /// In en, this message translates to:
  /// **'{n}m ago'**
  String bbsMinAgo(int n);

  /// No description provided for @bbsHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{n}h ago'**
  String bbsHoursAgo(int n);

  /// No description provided for @bbsDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{n}d ago'**
  String bbsDaysAgo(int n);

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @torrentAddFile.
  ///
  /// In en, this message translates to:
  /// **'Add File'**
  String get torrentAddFile;

  /// No description provided for @torrentShowDetails.
  ///
  /// In en, this message translates to:
  /// **'Show Details'**
  String get torrentShowDetails;

  /// No description provided for @torrentFileSaved.
  ///
  /// In en, this message translates to:
  /// **'File saved.'**
  String get torrentFileSaved;

  /// No description provided for @torrentFileDataUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Error saving file: file data not available'**
  String get torrentFileDataUnavailable;

  /// No description provided for @torrentUnknownError.
  ///
  /// In en, this message translates to:
  /// **'Unknown error'**
  String get torrentUnknownError;

  /// No description provided for @torrentSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Save Torrent File'**
  String get torrentSaveTitle;

  /// No description provided for @torrentNoRadios.
  ///
  /// In en, this message translates to:
  /// **'No radios connected. Connect a radio first.'**
  String get torrentNoRadios;

  /// No description provided for @torrentMultiRadio.
  ///
  /// In en, this message translates to:
  /// **'Multi-radio torrent mode is not yet supported.'**
  String get torrentMultiRadio;

  /// No description provided for @torrentDropSingle.
  ///
  /// In en, this message translates to:
  /// **'Please drop a single file.'**
  String get torrentDropSingle;

  /// No description provided for @torrentDeletePrompt.
  ///
  /// In en, this message translates to:
  /// **'Delete selected torrent file?'**
  String get torrentDeletePrompt;

  /// No description provided for @torrentPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get torrentPause;

  /// No description provided for @torrentShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get torrentShare;

  /// No description provided for @torrentRequest.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get torrentRequest;

  /// No description provided for @torrentSaveAs.
  ///
  /// In en, this message translates to:
  /// **'Save As...'**
  String get torrentSaveAs;

  /// No description provided for @torrentDropToShare.
  ///
  /// In en, this message translates to:
  /// **'Drop a file to share'**
  String get torrentDropToShare;

  /// No description provided for @torrentNoFiles.
  ///
  /// In en, this message translates to:
  /// **'No torrent files. Add or drop a file to share.'**
  String get torrentNoFiles;

  /// No description provided for @torrentUnknownSource.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get torrentUnknownSource;

  /// No description provided for @torrentColFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get torrentColFile;

  /// No description provided for @torrentColMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get torrentColMode;

  /// No description provided for @torrentDetailFileName.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get torrentDetailFileName;

  /// No description provided for @torrentDetailSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get torrentDetailSource;

  /// No description provided for @torrentDetailFileSize.
  ///
  /// In en, this message translates to:
  /// **'File size'**
  String get torrentDetailFileSize;

  /// No description provided for @torrentBytes.
  ///
  /// In en, this message translates to:
  /// **'{count} bytes'**
  String torrentBytes(int count);

  /// No description provided for @torrentDetailCompression.
  ///
  /// In en, this message translates to:
  /// **'Compression'**
  String get torrentDetailCompression;

  /// No description provided for @torrentDetailBlocks.
  ///
  /// In en, this message translates to:
  /// **'Blocks'**
  String get torrentDetailBlocks;

  /// No description provided for @torrentDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Torrent Details'**
  String get torrentDetailsTitle;

  /// No description provided for @torrentSelectPrompt.
  ///
  /// In en, this message translates to:
  /// **'Select a torrent to view details'**
  String get torrentSelectPrompt;

  /// No description provided for @torrentModePaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get torrentModePaused;

  /// No description provided for @torrentModeSharing.
  ///
  /// In en, this message translates to:
  /// **'Sharing'**
  String get torrentModeSharing;

  /// No description provided for @torrentModeRequesting.
  ///
  /// In en, this message translates to:
  /// **'Requesting'**
  String get torrentModeRequesting;

  /// No description provided for @torrentModeError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get torrentModeError;

  /// No description provided for @torrentCompUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get torrentCompUnknown;

  /// No description provided for @mailInbox.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get mailInbox;

  /// No description provided for @mailOutbox.
  ///
  /// In en, this message translates to:
  /// **'Outbox'**
  String get mailOutbox;

  /// No description provided for @mailDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get mailDraft;

  /// No description provided for @mailSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get mailSent;

  /// No description provided for @mailArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get mailArchive;

  /// No description provided for @mailTrash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get mailTrash;

  /// No description provided for @mailInternet.
  ///
  /// In en, this message translates to:
  /// **'Internet'**
  String get mailInternet;

  /// No description provided for @mailDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Mail'**
  String get mailDeleteTitle;

  /// No description provided for @mailMoveToTrashTitle.
  ///
  /// In en, this message translates to:
  /// **'Move to Trash'**
  String get mailMoveToTrashTitle;

  /// No description provided for @mailDeletePermanent.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete the selected mail? This cannot be undone.'**
  String get mailDeletePermanent;

  /// No description provided for @mailMoveToTrashPrompt.
  ///
  /// In en, this message translates to:
  /// **'Move the selected mail to Trash?'**
  String get mailMoveToTrashPrompt;

  /// No description provided for @mailMove.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get mailMove;

  /// No description provided for @mailMoveToMenu.
  ///
  /// In en, this message translates to:
  /// **'Move To'**
  String get mailMoveToMenu;

  /// No description provided for @mailSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 message selected} other{{count} messages selected}}'**
  String mailSelectedCount(int count);

  /// No description provided for @mailMoveToTrashPromptCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Move the selected mail to Trash?} other{Move the {count} selected messages to Trash?}}'**
  String mailMoveToTrashPromptCount(int count);

  /// No description provided for @mailDeletePermanentCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Permanently delete the selected mail? This cannot be undone.} other{Permanently delete the {count} selected messages? This cannot be undone.}}'**
  String mailDeletePermanentCount(int count);

  /// No description provided for @mailMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to {mailbox}'**
  String mailMoveTo(String mailbox);

  /// No description provided for @mailOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get mailOpen;

  /// No description provided for @mailReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get mailReply;

  /// No description provided for @mailReplyAll.
  ///
  /// In en, this message translates to:
  /// **'Reply All'**
  String get mailReplyAll;

  /// No description provided for @mailForward.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get mailForward;

  /// No description provided for @mailShowPreview.
  ///
  /// In en, this message translates to:
  /// **'Show Preview'**
  String get mailShowPreview;

  /// No description provided for @mailBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup Mail...'**
  String get mailBackup;

  /// No description provided for @mailRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore Mail...'**
  String get mailRestore;

  /// No description provided for @mailShowTraffic.
  ///
  /// In en, this message translates to:
  /// **'Show Traffic...'**
  String get mailShowTraffic;

  /// No description provided for @mailBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup failed: {error}'**
  String mailBackupFailed(String error);

  /// No description provided for @mailBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup Mail'**
  String get mailBackupTitle;

  /// No description provided for @mailBackupSuccess.
  ///
  /// In en, this message translates to:
  /// **'Backup completed successfully.'**
  String get mailBackupSuccess;

  /// No description provided for @mailRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore Mail'**
  String get mailRestoreTitle;

  /// No description provided for @mailRestoreUnableOpen.
  ///
  /// In en, this message translates to:
  /// **'Unable to open backup file'**
  String get mailRestoreUnableOpen;

  /// No description provided for @mailRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Restore failed: {error}'**
  String mailRestoreFailed(String error);

  /// No description provided for @mailNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get mailNew;

  /// No description provided for @mailNewMail.
  ///
  /// In en, this message translates to:
  /// **'New Mail'**
  String get mailNewMail;

  /// No description provided for @mailColTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get mailColTime;

  /// No description provided for @mailColTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get mailColTo;

  /// No description provided for @mailColFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get mailColFrom;

  /// No description provided for @mailColSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get mailColSubject;

  /// No description provided for @mailSelectPreview.
  ///
  /// In en, this message translates to:
  /// **'Select a message to preview'**
  String get mailSelectPreview;

  /// No description provided for @commonUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get commonUnknown;

  /// No description provided for @mapOfflineMode.
  ///
  /// In en, this message translates to:
  /// **'Offline Mode'**
  String get mapOfflineMode;

  /// No description provided for @mapOfflineMap.
  ///
  /// In en, this message translates to:
  /// **'Offline Map'**
  String get mapOfflineMap;

  /// No description provided for @mapCacheArea.
  ///
  /// In en, this message translates to:
  /// **'Cache Area...'**
  String get mapCacheArea;

  /// No description provided for @mapCenterGps.
  ///
  /// In en, this message translates to:
  /// **'Center to GPS'**
  String get mapCenterGps;

  /// No description provided for @mapShowTracks.
  ///
  /// In en, this message translates to:
  /// **'Show APRS Tracks'**
  String get mapShowTracks;

  /// No description provided for @mapShowAprsRf.
  ///
  /// In en, this message translates to:
  /// **'Show APRS-RF'**
  String get mapShowAprsRf;

  /// No description provided for @mapShowMarkers.
  ///
  /// In en, this message translates to:
  /// **'Show Markers'**
  String get mapShowMarkers;

  /// No description provided for @mapShowAirplanes.
  ///
  /// In en, this message translates to:
  /// **'Show Airplanes'**
  String get mapShowAirplanes;

  /// No description provided for @mapLargeMarkers.
  ///
  /// In en, this message translates to:
  /// **'Large Markers'**
  String get mapLargeMarkers;

  /// No description provided for @mapShowAprsSymbols.
  ///
  /// In en, this message translates to:
  /// **'Show APRS Symbols'**
  String get mapShowAprsSymbols;

  /// No description provided for @mapShowWinlinkGateways.
  ///
  /// In en, this message translates to:
  /// **'Show Winlink Gateways'**
  String get mapShowWinlinkGateways;

  /// No description provided for @mapShowMeshCore.
  ///
  /// In en, this message translates to:
  /// **'Show MeshCore Stations'**
  String get mapShowMeshCore;

  /// No description provided for @meshTypeCompanion.
  ///
  /// In en, this message translates to:
  /// **'Companion'**
  String get meshTypeCompanion;

  /// No description provided for @meshTypeRepeater.
  ///
  /// In en, this message translates to:
  /// **'Repeater'**
  String get meshTypeRepeater;

  /// No description provided for @meshTypeRoom.
  ///
  /// In en, this message translates to:
  /// **'Room Server'**
  String get meshTypeRoom;

  /// No description provided for @meshTypeSensor.
  ///
  /// In en, this message translates to:
  /// **'Sensor'**
  String get meshTypeSensor;

  /// No description provided for @winlinkGatewayFrequencies.
  ///
  /// In en, this message translates to:
  /// **'Frequencies'**
  String get winlinkGatewayFrequencies;

  /// No description provided for @mapShowContactsOnly.
  ///
  /// In en, this message translates to:
  /// **'Show Contacts Only'**
  String get mapShowContactsOnly;

  /// No description provided for @mapFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get mapFilterAll;

  /// No description provided for @mapFilterLast30.
  ///
  /// In en, this message translates to:
  /// **'Last 30 Minutes'**
  String get mapFilterLast30;

  /// No description provided for @mapFilterLastHour.
  ///
  /// In en, this message translates to:
  /// **'Last Hour'**
  String get mapFilterLastHour;

  /// No description provided for @mapFilterLast6.
  ///
  /// In en, this message translates to:
  /// **'Last 6 Hours'**
  String get mapFilterLast6;

  /// No description provided for @mapFilterLast12.
  ///
  /// In en, this message translates to:
  /// **'Last 12 Hours'**
  String get mapFilterLast12;

  /// No description provided for @mapFilterLast24.
  ///
  /// In en, this message translates to:
  /// **'Last 24 Hours'**
  String get mapFilterLast24;

  /// No description provided for @mapCacheTitle.
  ///
  /// In en, this message translates to:
  /// **'Cache Map Area'**
  String get mapCacheTitle;

  /// No description provided for @mapCachePrompt.
  ///
  /// In en, this message translates to:
  /// **'Download {count} tiles for zoom levels {minZoom}–{maxZoom}?\n\nThis will cache the selected area for offline use.'**
  String mapCachePrompt(int count, int minZoom, int maxZoom);

  /// No description provided for @mapDownloadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloading Tiles'**
  String get mapDownloadingTitle;

  /// No description provided for @mapTilesProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} tiles'**
  String mapTilesProgress(int done, int total);

  /// No description provided for @mapDragToSelect.
  ///
  /// In en, this message translates to:
  /// **'Drag to select area to cache'**
  String get mapDragToSelect;

  /// No description provided for @mapMeasureTool.
  ///
  /// In en, this message translates to:
  /// **'Measure distance'**
  String get mapMeasureTool;

  /// No description provided for @mapStationMessage.
  ///
  /// In en, this message translates to:
  /// **'Send Message'**
  String get mapStationMessage;

  /// No description provided for @mapStationCenter.
  ///
  /// In en, this message translates to:
  /// **'Zoom to Station'**
  String get mapStationCenter;

  /// No description provided for @mapStationAddContact.
  ///
  /// In en, this message translates to:
  /// **'Add Contact'**
  String get mapStationAddContact;

  /// No description provided for @mapStationAddWinlink.
  ///
  /// In en, this message translates to:
  /// **'Add Winlink'**
  String get mapStationAddWinlink;

  /// No description provided for @mapStationsHere.
  ///
  /// In en, this message translates to:
  /// **'Stations Here'**
  String get mapStationsHere;

  /// No description provided for @mapWinlinkSyncMail.
  ///
  /// In en, this message translates to:
  /// **'Sync mail'**
  String get mapWinlinkSyncMail;

  /// No description provided for @mapWinlinkSyncUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No free radio can reach this gateway, or a mail sync is already running'**
  String get mapWinlinkSyncUnavailable;

  /// No description provided for @mapWinlinkChooseFrequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency and protocol'**
  String get mapWinlinkChooseFrequency;

  /// No description provided for @mapWinlinkChooseRadio.
  ///
  /// In en, this message translates to:
  /// **'Radio'**
  String get mapWinlinkChooseRadio;

  /// No description provided for @aprsNoChannel.
  ///
  /// In en, this message translates to:
  /// **'No radio with an APRS channel is available'**
  String get aprsNoChannel;

  /// No description provided for @aprsNoLoadedChannels.
  ///
  /// In en, this message translates to:
  /// **'No radio with loaded channels is available'**
  String get aprsNoLoadedChannels;

  /// No description provided for @aprsDetails.
  ///
  /// In en, this message translates to:
  /// **'Details...'**
  String get aprsDetails;

  /// No description provided for @aprsShowLocation.
  ///
  /// In en, this message translates to:
  /// **'Show Location...'**
  String get aprsShowLocation;

  /// No description provided for @aprsSetReceiver.
  ///
  /// In en, this message translates to:
  /// **'Set as receiver'**
  String get aprsSetReceiver;

  /// No description provided for @aprsCopyMessage.
  ///
  /// In en, this message translates to:
  /// **'Copy Message'**
  String get aprsCopyMessage;

  /// No description provided for @aprsCopyCallsign.
  ///
  /// In en, this message translates to:
  /// **'Copy Callsign'**
  String get aprsCopyCallsign;

  /// No description provided for @callsignLookup.
  ///
  /// In en, this message translates to:
  /// **'Lookup...'**
  String get callsignLookup;

  /// No description provided for @aprsCopyChannel.
  ///
  /// In en, this message translates to:
  /// **'Copy Channel'**
  String get aprsCopyChannel;

  /// No description provided for @aprsClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear APRS Messages'**
  String get aprsClearTitle;

  /// No description provided for @aprsClearPrompt.
  ///
  /// In en, this message translates to:
  /// **'Clear all APRS messages? This also removes all APRS markers from the map. This cannot be undone.'**
  String get aprsClearPrompt;

  /// No description provided for @aprsClearContactPrompt.
  ///
  /// In en, this message translates to:
  /// **'Clear all messages with this contact? This cannot be undone.'**
  String get aprsClearContactPrompt;

  /// No description provided for @aprsShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show Telemetry'**
  String get aprsShowAll;

  /// No description provided for @aprsShowAprsIs.
  ///
  /// In en, this message translates to:
  /// **'Show APRS-IS'**
  String get aprsShowAprsIs;

  /// No description provided for @aprsMessengerMode.
  ///
  /// In en, this message translates to:
  /// **'Messenger Mode'**
  String get aprsMessengerMode;

  /// No description provided for @aprsAllMessages.
  ///
  /// In en, this message translates to:
  /// **'All APRS Messages'**
  String get aprsAllMessages;

  /// No description provided for @aprsAddContact.
  ///
  /// In en, this message translates to:
  /// **'Add Contact...'**
  String get aprsAddContact;

  /// No description provided for @aprsNoConversations.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet'**
  String get aprsNoConversations;

  /// No description provided for @aprsSelectConversation.
  ///
  /// In en, this message translates to:
  /// **'Select a conversation'**
  String get aprsSelectConversation;

  /// No description provided for @aprsSendSms.
  ///
  /// In en, this message translates to:
  /// **'Send SMS Message...'**
  String get aprsSendSms;

  /// No description provided for @aprsWeatherReport.
  ///
  /// In en, this message translates to:
  /// **'Weather Report...'**
  String get aprsWeatherReport;

  /// No description provided for @aprsBeaconSettingsMenu.
  ///
  /// In en, this message translates to:
  /// **'Radio Beacon...'**
  String get aprsBeaconSettingsMenu;

  /// No description provided for @aprsSoftwareBeaconMenu.
  ///
  /// In en, this message translates to:
  /// **'Software Beacon...'**
  String get aprsSoftwareBeaconMenu;

  /// No description provided for @softwareBeaconTitle.
  ///
  /// In en, this message translates to:
  /// **'Software Beacon'**
  String get softwareBeaconTitle;

  /// No description provided for @softwareBeaconIntro.
  ///
  /// In en, this message translates to:
  /// **'The software beacon periodically transmits your APRS position or status on the \"APRS\" channel using your callsign. It is sent to the Internet (APRS-IS) when configured, and also over the selected radio when one is chosen.'**
  String get softwareBeaconIntro;

  /// No description provided for @softwareBeaconSymbol.
  ///
  /// In en, this message translates to:
  /// **'APRS Symbol'**
  String get softwareBeaconSymbol;

  /// No description provided for @softwareBeaconMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get softwareBeaconMessage;

  /// No description provided for @softwareBeaconMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Optional status text'**
  String get softwareBeaconMessageHint;

  /// No description provided for @softwareBeaconIncludeLocation.
  ///
  /// In en, this message translates to:
  /// **'Include my location'**
  String get softwareBeaconIncludeLocation;

  /// No description provided for @softwareBeaconRadio.
  ///
  /// In en, this message translates to:
  /// **'Preferred radio'**
  String get softwareBeaconRadio;

  /// No description provided for @softwareBeaconInternetOnly.
  ///
  /// In en, this message translates to:
  /// **'Internet only'**
  String get softwareBeaconInternetOnly;

  /// No description provided for @softwareBeaconNoCallsign.
  ///
  /// In en, this message translates to:
  /// **'Configure your callsign in Settings before using the software beacon.'**
  String get softwareBeaconNoCallsign;

  /// No description provided for @softwareBeaconManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get softwareBeaconManual;

  /// No description provided for @aprsSoftwareBeaconActive.
  ///
  /// In en, this message translates to:
  /// **'Software beacon is active, interval: {interval}. Click for options.'**
  String aprsSoftwareBeaconActive(String interval);

  /// No description provided for @aprsSoftwareBeaconManualMode.
  ///
  /// In en, this message translates to:
  /// **'Software beacon is in manual mode. Click for options.'**
  String get aprsSoftwareBeaconManualMode;

  /// No description provided for @aprsSoftwareBeaconSendNow.
  ///
  /// In en, this message translates to:
  /// **'Send Beacon Now'**
  String get aprsSoftwareBeaconSendNow;

  /// No description provided for @aprsSoftwareBeaconSent.
  ///
  /// In en, this message translates to:
  /// **'Beacon sent.'**
  String get aprsSoftwareBeaconSent;

  /// No description provided for @aprsSoftwareBeaconNotSent.
  ///
  /// In en, this message translates to:
  /// **'Beacon not sent. Set your callsign and include your location or a message.'**
  String get aprsSoftwareBeaconNotSent;

  /// No description provided for @aprsSoftwareBeaconNoLocation.
  ///
  /// In en, this message translates to:
  /// **'Beacon not sent. No location fix is available yet. Set a location source (manual, device, GPS or radio GPS) or add a beacon message.'**
  String get aprsSoftwareBeaconNoLocation;

  /// No description provided for @softwareBeaconSmartHint.
  ///
  /// In en, this message translates to:
  /// **'Sends an extra beacon when you move a significant distance or change direction, between interval beacons.'**
  String get softwareBeaconSmartHint;

  /// No description provided for @aprsDigipeaterMenu.
  ///
  /// In en, this message translates to:
  /// **'Digipeater...'**
  String get aprsDigipeaterMenu;

  /// No description provided for @digipeaterTitle.
  ///
  /// In en, this message translates to:
  /// **'APRS Digipeater'**
  String get digipeaterTitle;

  /// No description provided for @digipeaterIntro.
  ///
  /// In en, this message translates to:
  /// **'The digipeater re-transmits eligible APRS packets it hears on the APRS channel. While enabled, the selected radio is locked to the APRS channel.'**
  String get digipeaterIntro;

  /// No description provided for @digipeaterEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable digipeater'**
  String get digipeaterEnable;

  /// No description provided for @digipeaterRadio.
  ///
  /// In en, this message translates to:
  /// **'Radio'**
  String get digipeaterRadio;

  /// No description provided for @digipeaterHandleWideN.
  ///
  /// In en, this message translates to:
  /// **'Repeat WIDEn-N packets'**
  String get digipeaterHandleWideN;

  /// No description provided for @digipeaterFillIn.
  ///
  /// In en, this message translates to:
  /// **'Fill-in only (WIDE1-1)'**
  String get digipeaterFillIn;

  /// No description provided for @digipeaterSubstituteCall.
  ///
  /// In en, this message translates to:
  /// **'Insert my callsign into the path'**
  String get digipeaterSubstituteCall;

  /// No description provided for @digipeaterMaxHops.
  ///
  /// In en, this message translates to:
  /// **'Max hops'**
  String get digipeaterMaxHops;

  /// No description provided for @digipeaterDedupSeconds.
  ///
  /// In en, this message translates to:
  /// **'Dedup window (s)'**
  String get digipeaterDedupSeconds;

  /// No description provided for @digipeaterAliases.
  ///
  /// In en, this message translates to:
  /// **'Custom aliases'**
  String get digipeaterAliases;

  /// No description provided for @digipeaterAliasesHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. RELAY, WIDE1-1'**
  String get digipeaterAliasesHint;

  /// No description provided for @digipeaterAliasesInvalid.
  ///
  /// In en, this message translates to:
  /// **'One or more aliases are not valid callsigns.'**
  String get digipeaterAliasesInvalid;

  /// No description provided for @digipeaterNoCallsign.
  ///
  /// In en, this message translates to:
  /// **'Configure your callsign in Settings before using the digipeater.'**
  String get digipeaterNoCallsign;

  /// No description provided for @digipeaterNoAprsChannel.
  ///
  /// In en, this message translates to:
  /// **'The selected radio has no APRS channel. Configure one to enable the digipeater.'**
  String get digipeaterNoAprsChannel;

  /// No description provided for @aprsDropShare.
  ///
  /// In en, this message translates to:
  /// **'Drop to share this channel'**
  String get aprsDropShare;

  /// No description provided for @aprsBeaconWarning.
  ///
  /// In en, this message translates to:
  /// **'Beaconing is enabled on the current channel which is not recommended.'**
  String get aprsBeaconWarning;

  /// No description provided for @aprsBeaconActive.
  ///
  /// In en, this message translates to:
  /// **'Radio beacon is active, interval: {interval}.'**
  String aprsBeaconActive(String interval);

  /// No description provided for @aprsBeaconSettings.
  ///
  /// In en, this message translates to:
  /// **'Beacon Settings'**
  String get aprsBeaconSettings;

  /// No description provided for @aprsIntervalSeconds.
  ///
  /// In en, this message translates to:
  /// **'{count} seconds'**
  String aprsIntervalSeconds(int count);

  /// No description provided for @aprsIntervalMinute.
  ///
  /// In en, this message translates to:
  /// **'1 minute'**
  String get aprsIntervalMinute;

  /// No description provided for @aprsIntervalMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} minutes'**
  String aprsIntervalMinutes(int count);

  /// No description provided for @aprsMissingChannel.
  ///
  /// In en, this message translates to:
  /// **'No \"APRS\" channel is configured on the connected radio. Add an APRS channel to send and receive APRS messages.'**
  String get aprsMissingChannel;

  /// No description provided for @aprsMissingRoute.
  ///
  /// In en, this message translates to:
  /// **'The APRS route \"{route}\" for this contact no longer exists. Messages will be sent without a digipeater path until you update the contact.'**
  String aprsMissingRoute(String route);

  /// No description provided for @aprsSetup.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get aprsSetup;

  /// No description provided for @aprsTypeMessage.
  ///
  /// In en, this message translates to:
  /// **'Type a message...'**
  String get aprsTypeMessage;

  /// No description provided for @commonYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get commonYes;

  /// No description provided for @commonNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get commonNo;

  /// No description provided for @commonSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get commonSend;

  /// No description provided for @commonSavedTo.
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String commonSavedTo(String path);

  /// No description provided for @commsFailedLoadImage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load image: {error}'**
  String commsFailedLoadImage(String error);

  /// No description provided for @commsFailedSaveImage.
  ///
  /// In en, this message translates to:
  /// **'Failed to save image: {error}'**
  String commsFailedSaveImage(String error);

  /// No description provided for @commsFailedEncodeSstv.
  ///
  /// In en, this message translates to:
  /// **'Failed to encode SSTV audio: {error}'**
  String commsFailedEncodeSstv(String error);

  /// No description provided for @commsFailedLoadAudio.
  ///
  /// In en, this message translates to:
  /// **'Failed to load audio: {error}'**
  String commsFailedLoadAudio(String error);

  /// No description provided for @commsUnsupportedWav.
  ///
  /// In en, this message translates to:
  /// **'Unsupported or empty WAV file.'**
  String get commsUnsupportedWav;

  /// No description provided for @commsSstvWebUnavailable.
  ///
  /// In en, this message translates to:
  /// **'SSTV image save/transmit is not available on web.'**
  String get commsSstvWebUnavailable;

  /// No description provided for @commsNoRadioVoice.
  ///
  /// In en, this message translates to:
  /// **'No radio is connected for voice transmission.'**
  String get commsNoRadioVoice;

  /// No description provided for @commsSelectImageTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Image for SSTV'**
  String get commsSelectImageTitle;

  /// No description provided for @commsSelectWavTitle.
  ///
  /// In en, this message translates to:
  /// **'Select WAV Audio'**
  String get commsSelectWavTitle;

  /// No description provided for @commsRecordingWebUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Recording playback from files is unavailable on web.'**
  String get commsRecordingWebUnavailable;

  /// No description provided for @commsFileNoLongerExists.
  ///
  /// In en, this message translates to:
  /// **'The file no longer exists.'**
  String get commsFileNoLongerExists;

  /// No description provided for @commsSaveAsTitle.
  ///
  /// In en, this message translates to:
  /// **'Save As'**
  String get commsSaveAsTitle;

  /// No description provided for @commsExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Save as CSV...'**
  String get commsExportCsv;

  /// No description provided for @commsExportTxt.
  ///
  /// In en, this message translates to:
  /// **'Save as TXT...'**
  String get commsExportTxt;

  /// No description provided for @commsSearchHistory.
  ///
  /// In en, this message translates to:
  /// **'Search History...'**
  String get commsSearchHistory;

  /// No description provided for @commsSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search History'**
  String get commsSearchTitle;

  /// No description provided for @commsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search text, callsigns or channels'**
  String get commsSearchHint;

  /// No description provided for @commsSearchTypeAll.
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get commsSearchTypeAll;

  /// No description provided for @commsSearchTypeSpeech.
  ///
  /// In en, this message translates to:
  /// **'Speech'**
  String get commsSearchTypeSpeech;

  /// No description provided for @commsSearchTypeMessages.
  ///
  /// In en, this message translates to:
  /// **'Text messages'**
  String get commsSearchTypeMessages;

  /// No description provided for @commsSearchTypeMorse.
  ///
  /// In en, this message translates to:
  /// **'Morse'**
  String get commsSearchTypeMorse;

  /// No description provided for @commsSearchTypeRecordings.
  ///
  /// In en, this message translates to:
  /// **'Recordings'**
  String get commsSearchTypeRecordings;

  /// No description provided for @commsSearchTypePictures.
  ///
  /// In en, this message translates to:
  /// **'Pictures'**
  String get commsSearchTypePictures;

  /// No description provided for @commsSearchTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get commsSearchTypeOther;

  /// No description provided for @commsSearchDirectionAll.
  ///
  /// In en, this message translates to:
  /// **'Received and sent'**
  String get commsSearchDirectionAll;

  /// No description provided for @commsSearchDirectionReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get commsSearchDirectionReceived;

  /// No description provided for @commsSearchDirectionSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get commsSearchDirectionSent;

  /// No description provided for @commsSearchAnyDate.
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get commsSearchAnyDate;

  /// No description provided for @commsSearchClearDates.
  ///
  /// In en, this message translates to:
  /// **'Clear dates'**
  String get commsSearchClearDates;

  /// No description provided for @commsSearchMatches.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 match} other{{count} matches}}'**
  String commsSearchMatches(int count);

  /// No description provided for @commsSearchPageResults.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result on this page} other{{count} results on this page}}'**
  String commsSearchPageResults(int count);

  /// No description provided for @commsSearchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching records'**
  String get commsSearchNoResults;

  /// No description provided for @commsSearchSaveResults.
  ///
  /// In en, this message translates to:
  /// **'Save results'**
  String get commsSearchSaveResults;

  /// No description provided for @commsSearchExportLimited.
  ///
  /// In en, this message translates to:
  /// **'Only the newest {count} matching records were saved.'**
  String commsSearchExportLimited(int count);

  /// No description provided for @commsNoMessagesToSave.
  ///
  /// In en, this message translates to:
  /// **'There are no messages to save'**
  String get commsNoMessagesToSave;

  /// No description provided for @commsTransmitDisabledAprs.
  ///
  /// In en, this message translates to:
  /// **'Transmit is disabled while VFO A is set to the APRS channel.'**
  String get commsTransmitDisabledAprs;

  /// No description provided for @commsAprsSatelliteUseAprsTab.
  ///
  /// In en, this message translates to:
  /// **'Tracking an APRS satellite. Use the APRS tab to transmit.'**
  String get commsAprsSatelliteUseAprsTab;

  /// No description provided for @commsWaitTransmission.
  ///
  /// In en, this message translates to:
  /// **'Please wait for the current transmission to finish.'**
  String get commsWaitTransmission;

  /// No description provided for @commsConnectRadioChat.
  ///
  /// In en, this message translates to:
  /// **'Connect a radio before sending a chat message.'**
  String get commsConnectRadioChat;

  /// No description provided for @commsEnableAudioMode.
  ///
  /// In en, this message translates to:
  /// **'Enable audio (the Enable button) before sending in this mode.'**
  String get commsEnableAudioMode;

  /// No description provided for @commsMicNotSupported.
  ///
  /// In en, this message translates to:
  /// **'Microphone capture is not supported on this platform.'**
  String get commsMicNotSupported;

  /// No description provided for @commsConnectRadioPtt.
  ///
  /// In en, this message translates to:
  /// **'Connect a radio before using push-to-talk.'**
  String get commsConnectRadioPtt;

  /// No description provided for @commsEnableAudioPtt.
  ///
  /// In en, this message translates to:
  /// **'Enable audio (the Enable button) before using push-to-talk.'**
  String get commsEnableAudioPtt;

  /// No description provided for @commsSwitchChatShare.
  ///
  /// In en, this message translates to:
  /// **'Switch to Chat mode to share a channel.'**
  String get commsSwitchChatShare;

  /// No description provided for @commsModePtt.
  ///
  /// In en, this message translates to:
  /// **'PTT'**
  String get commsModePtt;

  /// No description provided for @commsModeChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get commsModeChat;

  /// No description provided for @commsModeSpeak.
  ///
  /// In en, this message translates to:
  /// **'Speak'**
  String get commsModeSpeak;

  /// No description provided for @commsModeMorse.
  ///
  /// In en, this message translates to:
  /// **'Morse'**
  String get commsModeMorse;

  /// No description provided for @morseBeaconMenu.
  ///
  /// In en, this message translates to:
  /// **'Morse Beacon…'**
  String get morseBeaconMenu;

  /// No description provided for @morseBeaconTitle.
  ///
  /// In en, this message translates to:
  /// **'Morse Beacon'**
  String get morseBeaconTitle;

  /// No description provided for @morseBeaconInterval.
  ///
  /// In en, this message translates to:
  /// **'Interval (minutes)'**
  String get morseBeaconInterval;

  /// No description provided for @morseBeaconClear.
  ///
  /// In en, this message translates to:
  /// **'Clear channel required (seconds)'**
  String get morseBeaconClear;

  /// No description provided for @morseBeaconSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed: {wpm} WPM'**
  String morseBeaconSpeed(int wpm);

  /// No description provided for @morseBeaconListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get morseBeaconListen;

  /// No description provided for @morseBeaconStart.
  ///
  /// In en, this message translates to:
  /// **'Start Beacon'**
  String get morseBeaconStart;

  /// No description provided for @morseBeaconNext.
  ///
  /// In en, this message translates to:
  /// **'Next in {time}'**
  String morseBeaconNext(String time);

  /// No description provided for @morseBeaconWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a clear channel'**
  String get morseBeaconWaiting;

  /// No description provided for @morseBeaconSending.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get morseBeaconSending;

  /// No description provided for @morseBeaconSendNow.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get morseBeaconSendNow;

  /// No description provided for @morseBeaconPreviewFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not play the Morse preview.'**
  String get morseBeaconPreviewFailed;

  /// No description provided for @morseBeaconUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Select a transmit-enabled FM channel on a connected radio with audio enabled.'**
  String get morseBeaconUnavailable;

  /// No description provided for @morseBeaconFailed.
  ///
  /// In en, this message translates to:
  /// **'Transmission stopped or failed. Start the beacon again to retry.'**
  String get morseBeaconFailed;

  /// No description provided for @commsModeDtmf.
  ///
  /// In en, this message translates to:
  /// **'DTMF'**
  String get commsModeDtmf;

  /// No description provided for @commsRecordAudio.
  ///
  /// In en, this message translates to:
  /// **'Record Audio'**
  String get commsRecordAudio;

  /// No description provided for @commsSendImage.
  ///
  /// In en, this message translates to:
  /// **'Send Image...'**
  String get commsSendImage;

  /// No description provided for @commsSendAudio.
  ///
  /// In en, this message translates to:
  /// **'Send Audio...'**
  String get commsSendAudio;

  /// No description provided for @commsPttReleaseSettings.
  ///
  /// In en, this message translates to:
  /// **'PTT Release Settings...'**
  String get commsPttReleaseSettings;

  /// No description provided for @commsClearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear History'**
  String get commsClearHistory;

  /// No description provided for @commsShowImage.
  ///
  /// In en, this message translates to:
  /// **'Show Image...'**
  String get commsShowImage;

  /// No description provided for @commsPlayRecording.
  ///
  /// In en, this message translates to:
  /// **'Play Recording...'**
  String get commsPlayRecording;

  /// No description provided for @commsSaveAsMenu.
  ///
  /// In en, this message translates to:
  /// **'Save as...'**
  String get commsSaveAsMenu;

  /// No description provided for @commsShowLocation.
  ///
  /// In en, this message translates to:
  /// **'Show Location'**
  String get commsShowLocation;

  /// No description provided for @commsClearHistoryPrompt.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to clear the voice history?'**
  String get commsClearHistoryPrompt;

  /// No description provided for @commsAudioMuted.
  ///
  /// In en, this message translates to:
  /// **'Audio is muted.'**
  String get commsAudioMuted;

  /// No description provided for @commsUnmute.
  ///
  /// In en, this message translates to:
  /// **'Un-mute'**
  String get commsUnmute;

  /// No description provided for @commsDeemphasisWarning.
  ///
  /// In en, this message translates to:
  /// **'VFO A channel de-emphasis is on and will degrade data transfers.'**
  String get commsDeemphasisWarning;

  /// No description provided for @commsAudioRelay.
  ///
  /// In en, this message translates to:
  /// **'Audio Relay'**
  String get commsAudioRelay;

  /// No description provided for @commsAudioRelayWarning.
  ///
  /// In en, this message translates to:
  /// **'Turn on the Audio relay to record the received voice, and send the buffered recording immediately after the reception stops, to realize the echo relay function. Generally used for high-point forwarding or non-directly connected to the two places for third-party forwarding. If it is opened in a general relay station, it will cause communication confusion.'**
  String get commsAudioRelayWarning;

  /// No description provided for @commsAudioRelayEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get commsAudioRelayEnable;

  /// No description provided for @commsAudioRelayEnabledBanner.
  ///
  /// In en, this message translates to:
  /// **'Audio Relay is enabled. The radio re-transmits everything it receives.'**
  String get commsAudioRelayEnabledBanner;

  /// No description provided for @commsAudioRelayDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get commsAudioRelayDisable;

  /// No description provided for @commsPttTransmitting.
  ///
  /// In en, this message translates to:
  /// **'Transmitting'**
  String get commsPttTransmitting;

  /// No description provided for @commsPttHold.
  ///
  /// In en, this message translates to:
  /// **'PTT - Hold to Transmit'**
  String get commsPttHold;

  /// No description provided for @commsDtmfHint.
  ///
  /// In en, this message translates to:
  /// **'Enter DTMF digits (0-9, *, #)...'**
  String get commsDtmfHint;

  /// No description provided for @commsChannelInfo.
  ///
  /// In en, this message translates to:
  /// **'Channel Information'**
  String get commsChannelInfo;

  /// No description provided for @commsAllStarNodeTitle.
  ///
  /// In en, this message translates to:
  /// **'AllStarLink Node'**
  String get commsAllStarNodeTitle;

  /// No description provided for @commsAllStarNodeStart.
  ///
  /// In en, this message translates to:
  /// **'Start Node'**
  String get commsAllStarNodeStart;

  /// No description provided for @commsAllStarNodeNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Set your AllStarLink node number and password in Settings → AllStarLink before hosting a node.'**
  String get commsAllStarNodeNotConfigured;

  /// No description provided for @commsAllStarNodeControlOpNotice.
  ///
  /// In en, this message translates to:
  /// **'Host AllStarLink node {node}? This radio will relay all network audio to RF. You are the control operator and are responsible for all transmissions.'**
  String commsAllStarNodeControlOpNotice(String node);

  /// No description provided for @commsAllStarNodeHosting.
  ///
  /// In en, this message translates to:
  /// **'Hosting AllStarLink node ({count} linked)'**
  String commsAllStarNodeHosting(int count);

  /// No description provided for @mailComposeNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New Message'**
  String get mailComposeNewTitle;

  /// No description provided for @mailComposeEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Message'**
  String get mailComposeEditTitle;

  /// No description provided for @mailDiscardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard changes to this message?'**
  String get mailDiscardChanges;

  /// No description provided for @mailDiscardMessage.
  ///
  /// In en, this message translates to:
  /// **'Discard this message?'**
  String get mailDiscardMessage;

  /// No description provided for @mailDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get mailDiscard;

  /// No description provided for @mailAddCc.
  ///
  /// In en, this message translates to:
  /// **'Add Cc'**
  String get mailAddCc;

  /// No description provided for @mailCc.
  ///
  /// In en, this message translates to:
  /// **'Cc'**
  String get mailCc;

  /// No description provided for @mailRemoveCc.
  ///
  /// In en, this message translates to:
  /// **'Remove Cc'**
  String get mailRemoveCc;

  /// No description provided for @mailAddContact.
  ///
  /// In en, this message translates to:
  /// **'Add from contacts'**
  String get mailAddContact;

  /// No description provided for @mailContactsTitle.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get mailContactsTitle;

  /// No description provided for @mailNoContacts.
  ///
  /// In en, this message translates to:
  /// **'No contacts found'**
  String get mailNoContacts;

  /// No description provided for @mailAddToContacts.
  ///
  /// In en, this message translates to:
  /// **'Add to contacts'**
  String get mailAddToContacts;

  /// No description provided for @mailMessageLabel.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get mailMessageLabel;

  /// No description provided for @mailSaveDraft.
  ///
  /// In en, this message translates to:
  /// **'Save Draft'**
  String get mailSaveDraft;

  /// No description provided for @mailAttachmentsLabel.
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get mailAttachmentsLabel;

  /// No description provided for @mailAddAttachment.
  ///
  /// In en, this message translates to:
  /// **'Add Attachment'**
  String get mailAddAttachment;

  /// No description provided for @mailRemoveAttachment.
  ///
  /// In en, this message translates to:
  /// **'Remove attachment'**
  String get mailRemoveAttachment;

  /// No description provided for @mailSaveAttachment.
  ///
  /// In en, this message translates to:
  /// **'Save Attachment'**
  String get mailSaveAttachment;

  /// No description provided for @mailAttachmentDropHint.
  ///
  /// In en, this message translates to:
  /// **'Drag & drop files here to attach'**
  String get mailAttachmentDropHint;

  /// No description provided for @mailAttachmentReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to read file: {name}'**
  String mailAttachmentReadFailed(String name);

  /// No description provided for @mailAttachmentSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved \"{name}\"'**
  String mailAttachmentSaved(String name);

  /// No description provided for @mailAttachmentLargeWarning.
  ///
  /// In en, this message translates to:
  /// **'Large attachments ({size}) may take a long time to send over radio.'**
  String mailAttachmentLargeWarning(String size);

  /// No description provided for @smsTitle.
  ///
  /// In en, this message translates to:
  /// **'APRS SMS'**
  String get smsTitle;

  /// No description provided for @smsPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get smsPhoneNumber;

  /// No description provided for @smsAliasLabel.
  ///
  /// In en, this message translates to:
  /// **'Alias'**
  String get smsAliasLabel;

  /// No description provided for @smsOperation.
  ///
  /// In en, this message translates to:
  /// **'Operation'**
  String get smsOperation;

  /// No description provided for @smsOpSendPhone.
  ///
  /// In en, this message translates to:
  /// **'Send a message to a phone number'**
  String get smsOpSendPhone;

  /// No description provided for @smsOpSendAlias.
  ///
  /// In en, this message translates to:
  /// **'Send a message to an alias'**
  String get smsOpSendAlias;

  /// No description provided for @smsOpCreateAlias.
  ///
  /// In en, this message translates to:
  /// **'Create an alias'**
  String get smsOpCreateAlias;

  /// No description provided for @smsOpRemoveAlias.
  ///
  /// In en, this message translates to:
  /// **'Remove an alias'**
  String get smsOpRemoveAlias;

  /// No description provided for @smsOpCheckMissed.
  ///
  /// In en, this message translates to:
  /// **'Check for missed messages'**
  String get smsOpCheckMissed;

  /// No description provided for @smsOpDeleteMissed.
  ///
  /// In en, this message translates to:
  /// **'Delete missed messages'**
  String get smsOpDeleteMissed;

  /// No description provided for @smsHelpSendPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter the destination phone number and your message. Numbers use 10 digits in the US, Canada & Puerto Rico, 11 in Australia and 12 in the UK, with no leading 1.'**
  String get smsHelpSendPhone;

  /// No description provided for @smsHelpSendAlias.
  ///
  /// In en, this message translates to:
  /// **'Enter an alias you created earlier and your message.'**
  String get smsHelpSendAlias;

  /// No description provided for @smsHelpCreateAlias.
  ///
  /// In en, this message translates to:
  /// **'Create a short alias for a phone number so you don\'t have to type the number each time. Use a 10-digit number with no leading 1 (UK: 12 digits).'**
  String get smsHelpCreateAlias;

  /// No description provided for @smsHelpRemoveAlias.
  ///
  /// In en, this message translates to:
  /// **'Remove an alias you created earlier. The phone number must match the one used to create it.'**
  String get smsHelpRemoveAlias;

  /// No description provided for @smsHelpCheckMissed.
  ///
  /// In en, this message translates to:
  /// **'Ask the gateway to resend any messages you may have missed. No other input is required.'**
  String get smsHelpCheckMissed;

  /// No description provided for @smsHelpDeleteMissed.
  ///
  /// In en, this message translates to:
  /// **'Delete all missed messages queued for your callsign, including every SSID. This cannot be undone.'**
  String get smsHelpDeleteMissed;

  /// No description provided for @smsIntro.
  ///
  /// In en, this message translates to:
  /// **'You can send SMS messages to phones in the USA, Puerto Rico, Canada, Australia & UK as long as the phone number has already opted in to the service. You can opt-in at: '**
  String get smsIntro;

  /// No description provided for @locationTitle.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get locationTitle;

  /// No description provided for @beaconIntro.
  ///
  /// In en, this message translates to:
  /// **'Change how the radio will beacon information about itself including position, voltage and a custom message. Other stations around will be able to see this information.'**
  String get beaconIntro;

  /// No description provided for @beaconRadio.
  ///
  /// In en, this message translates to:
  /// **'Radio: {name}'**
  String beaconRadio(String name);

  /// No description provided for @beaconSection.
  ///
  /// In en, this message translates to:
  /// **'Beacon'**
  String get beaconSection;

  /// No description provided for @beaconPacketFormat.
  ///
  /// In en, this message translates to:
  /// **'Packet Format'**
  String get beaconPacketFormat;

  /// No description provided for @beaconInterval.
  ///
  /// In en, this message translates to:
  /// **'Beacon Interval'**
  String get beaconInterval;

  /// No description provided for @beaconAprsCallsign.
  ///
  /// In en, this message translates to:
  /// **'APRS Callsign'**
  String get beaconAprsCallsign;

  /// No description provided for @beaconCallsignHint.
  ///
  /// In en, this message translates to:
  /// **'Callsign - Station ID'**
  String get beaconCallsignHint;

  /// No description provided for @beaconCallsignInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid callsign and station ID (e.g. W1AW-5)'**
  String get beaconCallsignInvalid;

  /// No description provided for @beaconAprsMessage.
  ///
  /// In en, this message translates to:
  /// **'APRS Message'**
  String get beaconAprsMessage;

  /// No description provided for @beaconAprsPath.
  ///
  /// In en, this message translates to:
  /// **'APRS Route'**
  String get beaconAprsPath;

  /// No description provided for @beaconAprsPathInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter one or two valid stations separated by a comma (e.g. WIDE1-1,WIDE2-1)'**
  String get beaconAprsPathInvalid;

  /// No description provided for @beaconShareLocation.
  ///
  /// In en, this message translates to:
  /// **'Should Share Location'**
  String get beaconShareLocation;

  /// No description provided for @beaconSendVoltage.
  ///
  /// In en, this message translates to:
  /// **'Send Voltage'**
  String get beaconSendVoltage;

  /// No description provided for @beaconAllowPositionCheck.
  ///
  /// In en, this message translates to:
  /// **'Allow Position Check'**
  String get beaconAllowPositionCheck;

  /// No description provided for @beaconSmartBeacon.
  ///
  /// In en, this message translates to:
  /// **'Smart Beaconing'**
  String get beaconSmartBeacon;

  /// No description provided for @beaconChannelCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current (Not Recommended)'**
  String get beaconChannelCurrent;

  /// No description provided for @beaconEverySeconds.
  ///
  /// In en, this message translates to:
  /// **'Every {n} seconds'**
  String beaconEverySeconds(int n);

  /// No description provided for @beaconEveryMinutes.
  ///
  /// In en, this message translates to:
  /// **'Every {n} minutes'**
  String beaconEveryMinutes(int n);

  /// No description provided for @xaraSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'XARA Settings'**
  String get xaraSettingsTitle;

  /// No description provided for @xaraSettingsKeyUp.
  ///
  /// In en, this message translates to:
  /// **'Key-up pre-roll (ms)'**
  String get xaraSettingsKeyUp;

  /// No description provided for @xaraSettingsKeyUpHelp.
  ///
  /// In en, this message translates to:
  /// **'Silence before each burst so the radio can key up and the remote squelch can open.'**
  String get xaraSettingsKeyUpHelp;

  /// No description provided for @xaraSettingsLatency.
  ///
  /// In en, this message translates to:
  /// **'Transmit latency (ms)'**
  String get xaraSettingsLatency;

  /// No description provided for @xaraSettingsLatencyHelp.
  ///
  /// In en, this message translates to:
  /// **'Delay from handing audio to the radio until the remote station hears it. Do not include the key-up pre-roll; XARA adds it automatically. Too little latency can cause missed replies.'**
  String get xaraSettingsLatencyHelp;

  /// No description provided for @xaraSettingsDefaultMs.
  ///
  /// In en, this message translates to:
  /// **'Default: {value} ms. Range: 0-5000 ms.'**
  String xaraSettingsDefaultMs(int value);

  /// No description provided for @xaraSettingsTimingInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 0 to 5000.'**
  String get xaraSettingsTimingInvalid;

  /// No description provided for @xaraSettingsLinkWarning.
  ///
  /// In en, this message translates to:
  /// **'These settings apply to all XARA radios. Saving changed timings disconnects any active XARA links.'**
  String get xaraSettingsLinkWarning;

  /// No description provided for @xaraSettingsRestoreDefaults.
  ///
  /// In en, this message translates to:
  /// **'Restore Defaults'**
  String get xaraSettingsRestoreDefaults;

  /// No description provided for @xaraSettingsSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get xaraSettingsSave;

  /// No description provided for @data2gSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Data2G FM Settings'**
  String get data2gSettingsTitle;

  /// No description provided for @data2gSettingsLatencyHelp.
  ///
  /// In en, this message translates to:
  /// **'Delay from handing audio to the radio until the remote station hears it. Do not include the key-up pre-roll; Data2G adds it automatically. Too little latency can cause missed replies.'**
  String get data2gSettingsLatencyHelp;

  /// No description provided for @data2gSettingsApplyNote.
  ///
  /// In en, this message translates to:
  /// **'These settings apply to all Data2G FM radios and take effect immediately, without dropping an active link.'**
  String get data2gSettingsApplyNote;

  /// No description provided for @assConnectTerminal.
  ///
  /// In en, this message translates to:
  /// **'Connect to Terminal Station'**
  String get assConnectTerminal;

  /// No description provided for @assConnectBbs.
  ///
  /// In en, this message translates to:
  /// **'Connect to BBS Station'**
  String get assConnectBbs;

  /// No description provided for @assConnectWinlink.
  ///
  /// In en, this message translates to:
  /// **'Connect to Winlink Gateway'**
  String get assConnectWinlink;

  /// No description provided for @assConnectStation.
  ///
  /// In en, this message translates to:
  /// **'Connect to Station'**
  String get assConnectStation;

  /// No description provided for @assNew.
  ///
  /// In en, this message translates to:
  /// **'New…'**
  String get assNew;

  /// No description provided for @attSelectFile.
  ///
  /// In en, this message translates to:
  /// **'Select File to Share'**
  String get attSelectFile;

  /// No description provided for @attCompressing.
  ///
  /// In en, this message translates to:
  /// **'Compressing...'**
  String get attCompressing;

  /// No description provided for @attTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Torrent File'**
  String get attTitle;

  /// No description provided for @attSelect.
  ///
  /// In en, this message translates to:
  /// **'Select...'**
  String get attSelect;

  /// No description provided for @attDescriptionOptional.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get attDescriptionOptional;

  /// No description provided for @stationTitleVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice Station'**
  String get stationTitleVoice;

  /// No description provided for @stationTitleAprs.
  ///
  /// In en, this message translates to:
  /// **'APRS Station'**
  String get stationTitleAprs;

  /// No description provided for @stationTitleTerminal.
  ///
  /// In en, this message translates to:
  /// **'Terminal Station'**
  String get stationTitleTerminal;

  /// No description provided for @stationTitleWinlink.
  ///
  /// In en, this message translates to:
  /// **'Winlink Gateway'**
  String get stationTitleWinlink;

  /// No description provided for @stationTitleGeneric.
  ///
  /// In en, this message translates to:
  /// **'Station'**
  String get stationTitleGeneric;

  /// No description provided for @stationTitleSms.
  ///
  /// In en, this message translates to:
  /// **'SMS / Phone Contact'**
  String get stationTitleSms;

  /// No description provided for @stationTitleEmail.
  ///
  /// In en, this message translates to:
  /// **'Email Contact'**
  String get stationTitleEmail;

  /// No description provided for @stationPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get stationPhoneNumber;

  /// No description provided for @stationEmail.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get stationEmail;

  /// No description provided for @stationInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Invalid email address'**
  String get stationInvalidEmail;

  /// No description provided for @contactAvatarCustomize.
  ///
  /// In en, this message translates to:
  /// **'Customize avatar'**
  String get contactAvatarCustomize;

  /// No description provided for @contactAvatarChooseLogo.
  ///
  /// In en, this message translates to:
  /// **'Choose Logo...'**
  String get contactAvatarChooseLogo;

  /// No description provided for @contactAvatarChooseImage.
  ///
  /// In en, this message translates to:
  /// **'Choose Image...'**
  String get contactAvatarChooseImage;

  /// No description provided for @contactAvatarPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get contactAvatarPaste;

  /// No description provided for @contactAvatarReset.
  ///
  /// In en, this message translates to:
  /// **'Reset to Default'**
  String get contactAvatarReset;

  /// No description provided for @contactAvatarCropTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop Image'**
  String get contactAvatarCropTitle;

  /// No description provided for @contactAvatarImageError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load image'**
  String get contactAvatarImageError;

  /// No description provided for @stationTypeOptionVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice / Generic Station'**
  String get stationTypeOptionVoice;

  /// No description provided for @stationTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Station Type'**
  String get stationTypeLabel;

  /// No description provided for @stationAprsRoute.
  ///
  /// In en, this message translates to:
  /// **'APRS Route'**
  String get stationAprsRoute;

  /// No description provided for @stationUseAuth.
  ///
  /// In en, this message translates to:
  /// **'Use message authentication'**
  String get stationUseAuth;

  /// No description provided for @stationAuthPassword.
  ///
  /// In en, this message translates to:
  /// **'Auth Password'**
  String get stationAuthPassword;

  /// No description provided for @stationPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Password required'**
  String get stationPasswordRequired;

  /// No description provided for @stationTerminalProtocol.
  ///
  /// In en, this message translates to:
  /// **'Terminal Protocol'**
  String get stationTerminalProtocol;

  /// No description provided for @stationAx25Destination.
  ///
  /// In en, this message translates to:
  /// **'AX.25 Destination (e.g. CALL-1)'**
  String get stationAx25Destination;

  /// No description provided for @stationAx25Invalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid AX.25 address'**
  String get stationAx25Invalid;

  /// No description provided for @stationAx25Path.
  ///
  /// In en, this message translates to:
  /// **'Digipeater Path (e.g. RELAY-1,WIDE1-1)'**
  String get stationAx25Path;

  /// No description provided for @stationAx25PathInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid digipeater path (max 8 hops)'**
  String get stationAx25PathInvalid;

  /// No description provided for @stationModem.
  ///
  /// In en, this message translates to:
  /// **'Modem'**
  String get stationModem;

  /// No description provided for @apdTitle.
  ///
  /// In en, this message translates to:
  /// **'APRS Packet Details'**
  String get apdTitle;

  /// No description provided for @apdCopyAll.
  ///
  /// In en, this message translates to:
  /// **'Copy All'**
  String get apdCopyAll;

  /// No description provided for @apdCopyValue.
  ///
  /// In en, this message translates to:
  /// **'Copy Value'**
  String get apdCopyValue;

  /// No description provided for @apdValueCopied.
  ///
  /// In en, this message translates to:
  /// **'Value copied'**
  String get apdValueCopied;

  /// No description provided for @apdAllValuesCopied.
  ///
  /// In en, this message translates to:
  /// **'All values copied'**
  String get apdAllValuesCopied;

  /// No description provided for @apdNoDetails.
  ///
  /// In en, this message translates to:
  /// **'No details available.'**
  String get apdNoDetails;

  /// No description provided for @apdShowLocation.
  ///
  /// In en, this message translates to:
  /// **'Show Location...'**
  String get apdShowLocation;

  /// No description provided for @acfgTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up APRS Channel'**
  String get acfgTitle;

  /// No description provided for @acfgIntro.
  ///
  /// In en, this message translates to:
  /// **'The APRS frequency changes depending on the region of the world. Use this site to find the right frequency to configure the APRS channel.'**
  String get acfgIntro;

  /// No description provided for @acfgConfiguration.
  ///
  /// In en, this message translates to:
  /// **'APRS Configuration'**
  String get acfgConfiguration;

  /// No description provided for @acfgFrequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get acfgFrequency;

  /// No description provided for @acfgFrequencyHint.
  ///
  /// In en, this message translates to:
  /// **'144.39 in North America\n144.80 in Europe'**
  String get acfgFrequencyHint;

  /// No description provided for @acfgChannelOverwritten.
  ///
  /// In en, this message translates to:
  /// **'The selected channel will be overwritten'**
  String get acfgChannelOverwritten;

  /// No description provided for @sstvSendTitle.
  ///
  /// In en, this message translates to:
  /// **'Send SSTV Image'**
  String get sstvSendTitle;

  /// No description provided for @sstvSendTitleNamed.
  ///
  /// In en, this message translates to:
  /// **'Send SSTV Image - {name}'**
  String sstvSendTitleNamed(String name);

  /// No description provided for @sstvMode.
  ///
  /// In en, this message translates to:
  /// **'Mode:'**
  String get sstvMode;

  /// No description provided for @sstvDragCrop.
  ///
  /// In en, this message translates to:
  /// **'Drag the photo to adjust the crop.'**
  String get sstvDragCrop;

  /// No description provided for @sstvDragText.
  ///
  /// In en, this message translates to:
  /// **'Tap text to select it, or drag it to move it.'**
  String get sstvDragText;

  /// No description provided for @sstvAddText.
  ///
  /// In en, this message translates to:
  /// **'Add text'**
  String get sstvAddText;

  /// No description provided for @sstvOverlayText.
  ///
  /// In en, this message translates to:
  /// **'Overlay text'**
  String get sstvOverlayText;

  /// No description provided for @sstvFont.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get sstvFont;

  /// No description provided for @sstvFontSans.
  ///
  /// In en, this message translates to:
  /// **'Sans serif'**
  String get sstvFontSans;

  /// No description provided for @sstvFontSerif.
  ///
  /// In en, this message translates to:
  /// **'Serif'**
  String get sstvFontSerif;

  /// No description provided for @sstvFontMono.
  ///
  /// In en, this message translates to:
  /// **'Monospace'**
  String get sstvFontMono;

  /// No description provided for @sstvFontSize.
  ///
  /// In en, this message translates to:
  /// **'Font size'**
  String get sstvFontSize;

  /// No description provided for @sstvTextColor.
  ///
  /// In en, this message translates to:
  /// **'Text color'**
  String get sstvTextColor;

  /// No description provided for @sstvBackgroundColor.
  ///
  /// In en, this message translates to:
  /// **'Background color'**
  String get sstvBackgroundColor;

  /// No description provided for @sstvBackgroundOpacity.
  ///
  /// In en, this message translates to:
  /// **'Background opacity'**
  String get sstvBackgroundOpacity;

  /// No description provided for @sstvRenderFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not prepare the image. Please try again.'**
  String get sstvRenderFailed;

  /// No description provided for @sstvTransmitTime.
  ///
  /// In en, this message translates to:
  /// **'Transmit time: ~{time}'**
  String sstvTransmitTime(String time);

  /// No description provided for @msgdTitle.
  ///
  /// In en, this message translates to:
  /// **'Message Details'**
  String get msgdTitle;

  /// No description provided for @msgdFieldType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get msgdFieldType;

  /// No description provided for @msgdFieldDirection.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get msgdFieldDirection;

  /// No description provided for @msgdFieldTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get msgdFieldTime;

  /// No description provided for @msgdFieldSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get msgdFieldSource;

  /// No description provided for @msgdFieldReceiver.
  ///
  /// In en, this message translates to:
  /// **'Receiver'**
  String get msgdFieldReceiver;

  /// No description provided for @msgdFieldDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get msgdFieldDuration;

  /// No description provided for @msgdFieldLatitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get msgdFieldLatitude;

  /// No description provided for @msgdFieldLongitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get msgdFieldLongitude;

  /// No description provided for @msgdFieldMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get msgdFieldMessage;

  /// No description provided for @msgdFieldFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get msgdFieldFile;

  /// No description provided for @msgdDirReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get msgdDirReceived;

  /// No description provided for @msgdDirSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get msgdDirSent;

  /// No description provided for @msgdTypeVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get msgdTypeVoice;

  /// No description provided for @msgdTypeVoiceClip.
  ///
  /// In en, this message translates to:
  /// **'Voice Clip'**
  String get msgdTypeVoiceClip;

  /// No description provided for @msgdTypeRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get msgdTypeRecording;

  /// No description provided for @msgdTypeSstvPicture.
  ///
  /// In en, this message translates to:
  /// **'SSTV Picture'**
  String get msgdTypeSstvPicture;

  /// No description provided for @msgdTypeIdentification.
  ///
  /// In en, this message translates to:
  /// **'Identification'**
  String get msgdTypeIdentification;

  /// No description provided for @msgdTypeChatMessage.
  ///
  /// In en, this message translates to:
  /// **'Chat Message'**
  String get msgdTypeChatMessage;

  /// No description provided for @msgdTypeAx25Packet.
  ///
  /// In en, this message translates to:
  /// **'AX.25 Packet'**
  String get msgdTypeAx25Packet;

  /// No description provided for @rpbFailedToLoad.
  ///
  /// In en, this message translates to:
  /// **'Failed to load recording.'**
  String get rpbFailedToLoad;

  /// No description provided for @ivwFailedToLoad.
  ///
  /// In en, this message translates to:
  /// **'Failed to load image.'**
  String get ivwFailedToLoad;

  /// No description provided for @rawTitle.
  ///
  /// In en, this message translates to:
  /// **'Raw Radio Command'**
  String get rawTitle;

  /// No description provided for @rawCommand.
  ///
  /// In en, this message translates to:
  /// **'Command'**
  String get rawCommand;

  /// No description provided for @rawHexPayload.
  ///
  /// In en, this message translates to:
  /// **'HEX Payload (optional)'**
  String get rawHexPayload;

  /// No description provided for @rawResponse.
  ///
  /// In en, this message translates to:
  /// **'Response'**
  String get rawResponse;

  /// No description provided for @identTitle.
  ///
  /// In en, this message translates to:
  /// **'PTT Release Settings'**
  String get identTitle;

  /// No description provided for @identDescription.
  ///
  /// In en, this message translates to:
  /// **'If enabled, sends your callsign and/or location information each time you release the PTT on the channel you are transmitting on.'**
  String get identDescription;

  /// No description provided for @identCallsignHint.
  ///
  /// In en, this message translates to:
  /// **'Enter Callsign - Station ID'**
  String get identCallsignHint;

  /// No description provided for @identCallsignDisplayNote.
  ///
  /// In en, this message translates to:
  /// **'The callsign entered here is shown on the radio\'s display.'**
  String get identCallsignDisplayNote;

  /// No description provided for @identSendCallsign.
  ///
  /// In en, this message translates to:
  /// **'Send Callsign'**
  String get identSendCallsign;

  /// No description provided for @identSendPosition.
  ///
  /// In en, this message translates to:
  /// **'Send Position'**
  String get identSendPosition;

  /// No description provided for @commonOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get commonOn;

  /// No description provided for @commonOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get commonOff;

  /// No description provided for @commonNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get commonNone;

  /// No description provided for @chChannelNumber.
  ///
  /// In en, this message translates to:
  /// **'Channel {n}'**
  String chChannelNumber(int n);

  /// No description provided for @chChShort.
  ///
  /// In en, this message translates to:
  /// **'Ch {n}'**
  String chChShort(int n);

  /// No description provided for @chMoreSettings.
  ///
  /// In en, this message translates to:
  /// **'More settings'**
  String get chMoreSettings;

  /// No description provided for @chMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get chMore;

  /// No description provided for @chChannelNameHint.
  ///
  /// In en, this message translates to:
  /// **'Channel name'**
  String get chChannelNameHint;

  /// No description provided for @chFrequencyMhz.
  ///
  /// In en, this message translates to:
  /// **'Frequency (MHz)'**
  String get chFrequencyMhz;

  /// No description provided for @chReceiveMhz.
  ///
  /// In en, this message translates to:
  /// **'Receive (MHz)'**
  String get chReceiveMhz;

  /// No description provided for @chTransmitMhz.
  ///
  /// In en, this message translates to:
  /// **'Transmit (MHz)'**
  String get chTransmitMhz;

  /// No description provided for @chMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get chMode;

  /// No description provided for @chPower.
  ///
  /// In en, this message translates to:
  /// **'Power'**
  String get chPower;

  /// No description provided for @chBandwidth.
  ///
  /// In en, this message translates to:
  /// **'Bandwidth'**
  String get chBandwidth;

  /// No description provided for @chReceiveTone.
  ///
  /// In en, this message translates to:
  /// **'Receive tone (CTCSS / DCS)'**
  String get chReceiveTone;

  /// No description provided for @chTransmitTone.
  ///
  /// In en, this message translates to:
  /// **'Transmit tone (CTCSS / DCS)'**
  String get chTransmitTone;

  /// No description provided for @chDisableTransmit.
  ///
  /// In en, this message translates to:
  /// **'Disable transmit'**
  String get chDisableTransmit;

  /// No description provided for @chMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get chMute;

  /// No description provided for @chScan.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get chScan;

  /// No description provided for @chTalkAround.
  ///
  /// In en, this message translates to:
  /// **'Talk around'**
  String get chTalkAround;

  /// No description provided for @chDeemphasis.
  ///
  /// In en, this message translates to:
  /// **'De-emphasis'**
  String get chDeemphasis;

  /// No description provided for @chPowerHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get chPowerHigh;

  /// No description provided for @chPowerMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get chPowerMedium;

  /// No description provided for @chPowerLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get chPowerLow;

  /// No description provided for @chBandwidthWide.
  ///
  /// In en, this message translates to:
  /// **'25 KHz Wide'**
  String get chBandwidthWide;

  /// No description provided for @chBandwidthNarrow.
  ///
  /// In en, this message translates to:
  /// **'12.5 KHz Narrow'**
  String get chBandwidthNarrow;

  /// Snackbar shown while a dropped web page URL is being downloaded and parsed into a channel.
  ///
  /// In en, this message translates to:
  /// **'Fetching channel from web page…'**
  String get channelImportFetching;

  /// Snackbar shown when a dropped URL is not from a site the channel importer understands.
  ///
  /// In en, this message translates to:
  /// **'This web site isn\'t supported for channel import.'**
  String get channelImportUnsupportedSite;

  /// Snackbar shown when the dropped web page URL could not be downloaded.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t download the web page.'**
  String get channelImportFetchFailed;

  /// Snackbar shown when the downloaded web page did not contain channel information.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t find channel details on that page.'**
  String get channelImportParseFailed;

  /// No description provided for @chClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear channel'**
  String get chClearTitle;

  /// No description provided for @chClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear channel {n}?\n\nThis removes the frequency, name and settings from this slot on the radio.'**
  String chClearConfirm(int n);

  /// No description provided for @cdRxFrequency.
  ///
  /// In en, this message translates to:
  /// **'RX Frequency'**
  String get cdRxFrequency;

  /// No description provided for @cdTxFrequency.
  ///
  /// In en, this message translates to:
  /// **'TX Frequency'**
  String get cdTxFrequency;

  /// No description provided for @cdRxModulation.
  ///
  /// In en, this message translates to:
  /// **'RX Modulation'**
  String get cdRxModulation;

  /// No description provided for @cdTxModulation.
  ///
  /// In en, this message translates to:
  /// **'TX Modulation'**
  String get cdTxModulation;

  /// No description provided for @cdRxTone.
  ///
  /// In en, this message translates to:
  /// **'RX Tone'**
  String get cdRxTone;

  /// No description provided for @cdTxTone.
  ///
  /// In en, this message translates to:
  /// **'TX Tone'**
  String get cdTxTone;

  /// No description provided for @cdTxDisabled.
  ///
  /// In en, this message translates to:
  /// **'TX Disabled'**
  String get cdTxDisabled;

  /// No description provided for @cdTalkAround.
  ///
  /// In en, this message translates to:
  /// **'Talk Around'**
  String get cdTalkAround;

  /// No description provided for @cdEmpty.
  ///
  /// In en, this message translates to:
  /// **'(empty)'**
  String get cdEmpty;

  /// No description provided for @cdBandwidthWide.
  ///
  /// In en, this message translates to:
  /// **'25 kHz (Wide)'**
  String get cdBandwidthWide;

  /// No description provided for @cdBandwidthNarrow.
  ///
  /// In en, this message translates to:
  /// **'12.5 kHz (Narrow)'**
  String get cdBandwidthNarrow;

  /// No description provided for @gpsDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'GPS Details'**
  String get gpsDetailsTitle;

  /// No description provided for @gpsDisabled.
  ///
  /// In en, this message translates to:
  /// **'GPS Disabled'**
  String get gpsDisabled;

  /// No description provided for @gpsLock.
  ///
  /// In en, this message translates to:
  /// **'GPS Lock'**
  String get gpsLock;

  /// No description provided for @gpsNoLock.
  ///
  /// In en, this message translates to:
  /// **'No GPS Lock'**
  String get gpsNoLock;

  /// No description provided for @mdbgTitle.
  ///
  /// In en, this message translates to:
  /// **'Winlink Traffic'**
  String get mdbgTitle;

  /// No description provided for @mdbgNoTraffic.
  ///
  /// In en, this message translates to:
  /// **'No traffic yet.'**
  String get mdbgNoTraffic;

  /// No description provided for @fwTitle.
  ///
  /// In en, this message translates to:
  /// **'Radio Firmware Update'**
  String get fwTitle;

  /// No description provided for @fwPendingUpdatePrompt.
  ///
  /// In en, this message translates to:
  /// **'A different firmware image is already pending on this radio. Discard that pending update and transfer the selected image instead? Keep the radio powered on and turn off Bluetooth on nearby phones during the update.'**
  String get fwPendingUpdatePrompt;

  /// No description provided for @fwPendingKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep pending update'**
  String get fwPendingKeep;

  /// No description provided for @fwPendingReplace.
  ///
  /// In en, this message translates to:
  /// **'Discard and replace'**
  String get fwPendingReplace;

  /// No description provided for @fwPendingPreserved.
  ///
  /// In en, this message translates to:
  /// **'The pending firmware update was kept. No replacement image was transferred.'**
  String get fwPendingPreserved;

  /// No description provided for @fwStatusInitial.
  ///
  /// In en, this message translates to:
  /// **'Check online for a firmware update, or load a firmware file from disk.'**
  String get fwStatusInitial;

  /// No description provided for @fwErrNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Radio is not connected.'**
  String get fwErrNotConnected;

  /// No description provided for @fwErrNoDeviceInfo.
  ///
  /// In en, this message translates to:
  /// **'Radio device information is not available yet.'**
  String get fwErrNoDeviceInfo;

  /// No description provided for @fwStatusChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking for a firmware update…'**
  String get fwStatusChecking;

  /// No description provided for @fwErrNoServerInfo.
  ///
  /// In en, this message translates to:
  /// **'The vendor server did not return firmware information.'**
  String get fwErrNoServerInfo;

  /// No description provided for @fwUpdateAvailable.
  ///
  /// In en, this message translates to:
  /// **'A firmware update is available {version}. Review the release notes below, then download to update.'**
  String fwUpdateAvailable(String version);

  /// No description provided for @fwErrCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Update check failed: {error}'**
  String fwErrCheckFailed(String error);

  /// No description provided for @fwPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Firmware File'**
  String get fwPickTitle;

  /// No description provided for @fwLoaded.
  ///
  /// In en, this message translates to:
  /// **'Loaded {name}: {size} (MD5 {md5}…).'**
  String fwLoaded(String name, String size, String md5);

  /// No description provided for @fwErrLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load firmware file: {error}'**
  String fwErrLoadFailed(String error);

  /// No description provided for @fwSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Save Firmware File'**
  String get fwSaveTitle;

  /// No description provided for @fwSavedTo.
  ///
  /// In en, this message translates to:
  /// **'Firmware saved to {path}'**
  String fwSavedTo(String path);

  /// No description provided for @fwErrSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save firmware file: {error}'**
  String fwErrSaveFailed(String error);

  /// No description provided for @fwStatusDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading and assembling firmware…'**
  String get fwStatusDownloading;

  /// No description provided for @fwProgressStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get fwProgressStarting;

  /// No description provided for @fwReady.
  ///
  /// In en, this message translates to:
  /// **'Firmware ready: {size} (MD5 {md5}…).'**
  String fwReady(String size, String md5);

  /// No description provided for @fwErrDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed: {error}'**
  String fwErrDownloadFailed(String error);

  /// No description provided for @fwStatusWriting.
  ///
  /// In en, this message translates to:
  /// **'Writing firmware to the radio. Do not power it off.'**
  String get fwStatusWriting;

  /// No description provided for @fwProgressTransferring.
  ///
  /// In en, this message translates to:
  /// **'Transferring…'**
  String get fwProgressTransferring;

  /// No description provided for @fwErrTransferFailed.
  ///
  /// In en, this message translates to:
  /// **'Firmware transfer failed: {error}'**
  String fwErrTransferFailed(String error);

  /// No description provided for @fwStatusRebooting.
  ///
  /// In en, this message translates to:
  /// **'Radio is rebooting. Reconnecting…'**
  String get fwStatusRebooting;

  /// No description provided for @fwProgressWaitingRestart.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the radio to restart…'**
  String get fwProgressWaitingRestart;

  /// No description provided for @fwErrReconnectFailed.
  ///
  /// In en, this message translates to:
  /// **'Reconnect failed after reboot: {error}'**
  String fwErrReconnectFailed(String error);

  /// No description provided for @fwErrReconnectNull.
  ///
  /// In en, this message translates to:
  /// **'Could not reconnect to the radio after it rebooted. The firmware was transferred but not confirmed. Reconnect manually and retry.'**
  String get fwErrReconnectNull;

  /// No description provided for @fwStatusFinalising.
  ///
  /// In en, this message translates to:
  /// **'Finalising the update…'**
  String get fwStatusFinalising;

  /// No description provided for @fwProgressConfirming.
  ///
  /// In en, this message translates to:
  /// **'Confirming…'**
  String get fwProgressConfirming;

  /// No description provided for @fwErrConfirmFailed.
  ///
  /// In en, this message translates to:
  /// **'Update confirmation failed: {error}'**
  String fwErrConfirmFailed(String error);

  /// No description provided for @fwStatusComplete.
  ///
  /// In en, this message translates to:
  /// **'Firmware update complete! The radio is now running the new firmware.'**
  String get fwStatusComplete;

  /// No description provided for @fwProgressDownloadPatch.
  ///
  /// In en, this message translates to:
  /// **'Downloading patch'**
  String get fwProgressDownloadPatch;

  /// No description provided for @fwProgressDownloadBase.
  ///
  /// In en, this message translates to:
  /// **'Downloading base image'**
  String get fwProgressDownloadBase;

  /// No description provided for @fwProgressAssemble.
  ///
  /// In en, this message translates to:
  /// **'Assembling firmware'**
  String get fwProgressAssemble;

  /// No description provided for @fwProgressBytes.
  ///
  /// In en, this message translates to:
  /// **'{label} ({done} / {total})'**
  String fwProgressBytes(String label, String done, String total);

  /// No description provided for @fwProgressTransferringBytes.
  ///
  /// In en, this message translates to:
  /// **'Transferring ({done} / {total})'**
  String fwProgressTransferringBytes(String done, String total);

  /// No description provided for @fwCurrentFirmware.
  ///
  /// In en, this message translates to:
  /// **'Current firmware: {version}'**
  String fwCurrentFirmware(String version);

  /// No description provided for @fwErrGeneric.
  ///
  /// In en, this message translates to:
  /// **'An error occurred.'**
  String get fwErrGeneric;

  /// No description provided for @fwIdleDisclosure.
  ///
  /// In en, this message translates to:
  /// **'Checking online contacts the radio vendor\'s server (rpc.benshikj.com) and sends only your radio\'s product ID. Nothing is sent until you press Check for Update.'**
  String get fwIdleDisclosure;

  /// No description provided for @fwWhatsNew.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get fwWhatsNew;

  /// No description provided for @fwConfirmWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning: keep the radio powered on, charged, and within Bluetooth range for the entire process. The radio will reboot partway through. Interrupting the update may require a manual recovery.'**
  String get fwConfirmWarning;

  /// No description provided for @fwFromFile.
  ///
  /// In en, this message translates to:
  /// **'From File…'**
  String get fwFromFile;

  /// No description provided for @fwCheckForUpdate.
  ///
  /// In en, this message translates to:
  /// **'Check for Update'**
  String get fwCheckForUpdate;

  /// No description provided for @fwDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get fwDownload;

  /// No description provided for @fwSave.
  ///
  /// In en, this message translates to:
  /// **'Save…'**
  String get fwSave;

  /// No description provided for @fwFlashNow.
  ///
  /// In en, this message translates to:
  /// **'Flash Now'**
  String get fwFlashNow;

  /// No description provided for @fwRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get fwRetry;

  /// No description provided for @wxTitle.
  ///
  /// In en, this message translates to:
  /// **'Request Weather Report'**
  String get wxTitle;

  /// No description provided for @wxIntro.
  ///
  /// In en, this message translates to:
  /// **'Request a weather report using APRS. '**
  String get wxIntro;

  /// No description provided for @wxLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get wxLocation;

  /// No description provided for @wxLocationHelper.
  ///
  /// In en, this message translates to:
  /// **'US city/state or US zipcode, or coordinates 41.123/-121.334'**
  String get wxLocationHelper;

  /// No description provided for @wxTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get wxTime;

  /// No description provided for @wxReport.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get wxReport;

  /// No description provided for @wxToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get wxToday;

  /// No description provided for @wxTonight.
  ///
  /// In en, this message translates to:
  /// **'Tonight'**
  String get wxTonight;

  /// No description provided for @wxTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get wxTomorrow;

  /// No description provided for @wxTomorrowNight.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow night'**
  String get wxTomorrowNight;

  /// No description provided for @wxMonday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get wxMonday;

  /// No description provided for @wxMondayNight.
  ///
  /// In en, this message translates to:
  /// **'Monday night'**
  String get wxMondayNight;

  /// No description provided for @wxTuesday.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get wxTuesday;

  /// No description provided for @wxTuesdayNight.
  ///
  /// In en, this message translates to:
  /// **'Tuesday night'**
  String get wxTuesdayNight;

  /// No description provided for @wxWednesday.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get wxWednesday;

  /// No description provided for @wxWednesdayNight.
  ///
  /// In en, this message translates to:
  /// **'Wednesday night'**
  String get wxWednesdayNight;

  /// No description provided for @wxThursday.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get wxThursday;

  /// No description provided for @wxThursdayNight.
  ///
  /// In en, this message translates to:
  /// **'Thursday night'**
  String get wxThursdayNight;

  /// No description provided for @wxFriday.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get wxFriday;

  /// No description provided for @wxFridayNight.
  ///
  /// In en, this message translates to:
  /// **'Friday night'**
  String get wxFridayNight;

  /// No description provided for @wxSaturday.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get wxSaturday;

  /// No description provided for @wxSaturdayNight.
  ///
  /// In en, this message translates to:
  /// **'Saturday night'**
  String get wxSaturdayNight;

  /// No description provided for @wxSunday.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get wxSunday;

  /// No description provided for @wxSundayNight.
  ///
  /// In en, this message translates to:
  /// **'Sunday night'**
  String get wxSundayNight;

  /// No description provided for @wxReportBrief.
  ///
  /// In en, this message translates to:
  /// **'Brief, Short forecast, US only'**
  String get wxReportBrief;

  /// No description provided for @wxReportFull.
  ///
  /// In en, this message translates to:
  /// **'Full, More complete forecast, US only'**
  String get wxReportFull;

  /// No description provided for @wxReportCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current, Nearest NWS station, US only'**
  String get wxReportCurrent;

  /// No description provided for @wxReportMetar.
  ///
  /// In en, this message translates to:
  /// **'METAR, ICAO station in METAR form'**
  String get wxReportMetar;

  /// No description provided for @wxReportCwop.
  ///
  /// In en, this message translates to:
  /// **'CWOP, Nearest CWOP station'**
  String get wxReportCwop;

  /// No description provided for @cslViewCallsign.
  ///
  /// In en, this message translates to:
  /// **'Look Up Callsign...'**
  String get cslViewCallsign;

  /// No description provided for @cslAddContact.
  ///
  /// In en, this message translates to:
  /// **'Add as contact'**
  String get cslAddContact;

  /// Title of the offline callsign lookup dialog
  ///
  /// In en, this message translates to:
  /// **'Callsign Lookup'**
  String get cslTitle;

  /// Progress text while looking up a callsign
  ///
  /// In en, this message translates to:
  /// **'Looking up {callsign}...'**
  String cslLookingUp(String callsign);

  /// Shown when a callsign is not in the database
  ///
  /// In en, this message translates to:
  /// **'No record found for {callsign}.'**
  String cslNotFound(String callsign);

  /// No description provided for @cslNoDatabase.
  ///
  /// In en, this message translates to:
  /// **'No callsign database is installed. Download it in Settings to enable offline lookups.'**
  String get cslNoDatabase;

  /// No description provided for @cslUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Offline callsign lookup is not available on this platform.'**
  String get cslUnsupported;

  /// No description provided for @cslFieldCallsign.
  ///
  /// In en, this message translates to:
  /// **'Callsign'**
  String get cslFieldCallsign;

  /// No description provided for @cslFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get cslFieldName;

  /// No description provided for @cslFieldClass.
  ///
  /// In en, this message translates to:
  /// **'License Class'**
  String get cslFieldClass;

  /// No description provided for @cslFieldStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get cslFieldStatus;

  /// No description provided for @cslFieldLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get cslFieldLocation;

  /// No description provided for @cslFieldExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires'**
  String get cslFieldExpires;

  /// No description provided for @cslFieldCountry.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get cslFieldCountry;

  /// No description provided for @cslFieldContinent.
  ///
  /// In en, this message translates to:
  /// **'Continent'**
  String get cslFieldContinent;

  /// No description provided for @cslFieldQualifications.
  ///
  /// In en, this message translates to:
  /// **'Qualifications'**
  String get cslFieldQualifications;

  /// No description provided for @cslUsDetails.
  ///
  /// In en, this message translates to:
  /// **'US License Details'**
  String get cslUsDetails;

  /// No description provided for @cslCaDetails.
  ///
  /// In en, this message translates to:
  /// **'Canadian License Details'**
  String get cslCaDetails;

  /// No description provided for @cslSourceUs.
  ///
  /// In en, this message translates to:
  /// **'United States (FCC)'**
  String get cslSourceUs;

  /// No description provided for @cslSourceCanada.
  ///
  /// In en, this message translates to:
  /// **'Canada (ISED)'**
  String get cslSourceCanada;

  /// No description provided for @cslSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Callsign Database'**
  String get cslSectionTitle;

  /// Footer button on the callsign lookup view that switches to the database management view
  ///
  /// In en, this message translates to:
  /// **'Databases'**
  String get cslButtonDatabases;

  /// Footer button on the callsign database view that switches back to the callsign lookup view
  ///
  /// In en, this message translates to:
  /// **'Lookup'**
  String get cslButtonLookup;

  /// No description provided for @cslSectionIntro.
  ///
  /// In en, this message translates to:
  /// **'Offline lookup of US amateur radio callsigns using data from the FCC license database.'**
  String get cslSectionIntro;

  /// No description provided for @cslNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get cslNotInstalled;

  /// Installed callsign database summary
  ///
  /// In en, this message translates to:
  /// **'{version}'**
  String cslInstalledInfo(String version);

  /// No description provided for @cslDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get cslDownload;

  /// No description provided for @cslUpdate.
  ///
  /// In en, this message translates to:
  /// **'Check for Update'**
  String get cslUpdate;

  /// No description provided for @cslDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get cslDelete;

  /// Download progress label
  ///
  /// In en, this message translates to:
  /// **'Downloading {percent}%'**
  String cslDownloading(String percent);

  /// No description provided for @cslInstalling.
  ///
  /// In en, this message translates to:
  /// **'Installing...'**
  String get cslInstalling;

  /// No description provided for @cslUpToDate.
  ///
  /// In en, this message translates to:
  /// **'The callsign database is up to date.'**
  String get cslUpToDate;

  /// No description provided for @cslUpToDateButton.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get cslUpToDateButton;

  /// Download error message
  ///
  /// In en, this message translates to:
  /// **'Download failed: {error}'**
  String cslDownloadFailed(String error);

  /// No description provided for @cslDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Callsign Database'**
  String get cslDeleteTitle;

  /// No description provided for @cslDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete the downloaded callsign database? You can download it again later.'**
  String get cslDeleteMessage;

  /// Label for the toggle that enables automatic background callsign database updates over non-metered connections
  ///
  /// In en, this message translates to:
  /// **'Auto-update on Wi-Fi'**
  String get cslAutoUpdateWifi;

  /// No description provided for @cslAutoUpdateWifiSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep installed databases up to date automatically, only over Wi-Fi or wired connections to avoid mobile data charges.'**
  String get cslAutoUpdateWifiSubtitle;

  /// No description provided for @settingsWinlinkGatewayDbTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline Gateway Directory'**
  String get settingsWinlinkGatewayDbTitle;

  /// No description provided for @settingsWinlinkGatewayDbInfo.
  ///
  /// In en, this message translates to:
  /// **'Download a small offline list of Winlink packet and XARA-FM gateways to find nearby stations, frequencies and supported modes on the map.'**
  String get settingsWinlinkGatewayDbInfo;

  /// Installed Winlink gateway directory version and gateway count
  ///
  /// In en, this message translates to:
  /// **'Installed: {version} ({count} gateways)'**
  String settingsWinlinkGatewayDbInstalled(String version, int count);

  /// No description provided for @settingsWinlinkGatewayDbNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get settingsWinlinkGatewayDbNotInstalled;

  /// No description provided for @settingsWinlinkGatewayDbDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get settingsWinlinkGatewayDbDownload;

  /// No description provided for @settingsWinlinkGatewayDbUpdated.
  ///
  /// In en, this message translates to:
  /// **'Gateway directory updated.'**
  String get settingsWinlinkGatewayDbUpdated;

  /// No description provided for @settingsWinlinkGatewayDbUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Already up to date.'**
  String get settingsWinlinkGatewayDbUpToDate;

  /// Winlink gateway directory download error
  ///
  /// In en, this message translates to:
  /// **'Download failed: {error}'**
  String settingsWinlinkGatewayDbFailed(String error);

  /// No description provided for @settingsWinlinkGatewayDbAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatically keep updated'**
  String get settingsWinlinkGatewayDbAuto;

  /// No description provided for @settingsWinlinkGatewayDbAutoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Refresh over Wi-Fi or wired connections in the background.'**
  String get settingsWinlinkGatewayDbAutoSubtitle;

  /// Shown when a data frame was sent to the radio but the radio did not start transmitting, usually because the squelch is too low.
  ///
  /// In en, this message translates to:
  /// **'The data packet has not been transmitted after {seconds} seconds. The channel may be busy. This often happens when the squelch is set too low (for example 0), so the radio never sees a clear channel. Try raising the squelch level.'**
  String radioTransmitStalled(int seconds);

  /// Tab that shows APRS and MeshCore conversations (formerly the APRS tab).
  ///
  /// In en, this message translates to:
  /// **'Messaging'**
  String get tabMessaging;

  /// No description provided for @meshAllMessages.
  ///
  /// In en, this message translates to:
  /// **'All MeshCore Messages'**
  String get meshAllMessages;

  /// No description provided for @meshConnectionMenu.
  ///
  /// In en, this message translates to:
  /// **'MeshCore Connection...'**
  String get meshConnectionMenu;

  /// No description provided for @meshConnectionTitle.
  ///
  /// In en, this message translates to:
  /// **'MeshCore Connection'**
  String get meshConnectionTitle;

  /// No description provided for @meshUser.
  ///
  /// In en, this message translates to:
  /// **'MeshCore User'**
  String get meshUser;

  /// No description provided for @meshGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get meshGroup;

  /// No description provided for @meshAddGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Add MeshCore Group'**
  String get meshAddGroupTitle;

  /// No description provided for @meshName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get meshName;

  /// No description provided for @meshPublicKey.
  ///
  /// In en, this message translates to:
  /// **'Public key'**
  String get meshPublicKey;

  /// No description provided for @meshPublicKeyHint.
  ///
  /// In en, this message translates to:
  /// **'64 hexadecimal digits'**
  String get meshPublicKeyHint;

  /// No description provided for @meshKnownUsers.
  ///
  /// In en, this message translates to:
  /// **'Users known to the MeshCore radio'**
  String get meshKnownUsers;

  /// No description provided for @meshInvalidPublicKey.
  ///
  /// In en, this message translates to:
  /// **'Enter a 64-digit hexadecimal public key.'**
  String get meshInvalidPublicKey;

  /// No description provided for @meshInvalidName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get meshInvalidName;

  /// No description provided for @meshGroupType.
  ///
  /// In en, this message translates to:
  /// **'Group type'**
  String get meshGroupType;

  /// No description provided for @meshGroupPublic.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get meshGroupPublic;

  /// No description provided for @meshGroupHashtag.
  ///
  /// In en, this message translates to:
  /// **'Hashtag'**
  String get meshGroupHashtag;

  /// No description provided for @meshGroupPrivate.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get meshGroupPrivate;

  /// No description provided for @meshGroupPublicHelp.
  ///
  /// In en, this message translates to:
  /// **'The well-known public channel. Anyone can read it.'**
  String get meshGroupPublicHelp;

  /// No description provided for @meshGroupHashtagHelp.
  ///
  /// In en, this message translates to:
  /// **'Encrypted on air, but anyone who knows or guesses the name can read it.'**
  String get meshGroupHashtagHelp;

  /// No description provided for @meshGroupPrivateHelp.
  ///
  /// In en, this message translates to:
  /// **'Only people who have the secret key can read it. Share the key privately.'**
  String get meshGroupPrivateHelp;

  /// No description provided for @meshDefaultFloodScope.
  ///
  /// In en, this message translates to:
  /// **'Device default flood scope'**
  String get meshDefaultFloodScope;

  /// No description provided for @meshDefaultFloodScopeHelp.
  ///
  /// In en, this message translates to:
  /// **'Set the radio\'s default flood region for broadcasts and direct-message floods. Leave blank for unscoped floods.'**
  String get meshDefaultFloodScopeHelp;

  /// No description provided for @meshRegionNameHint.
  ///
  /// In en, this message translates to:
  /// **'Region name, e.g. #pt-lisboa'**
  String get meshRegionNameHint;

  /// No description provided for @meshRegionScope.
  ///
  /// In en, this message translates to:
  /// **'Flood scope'**
  String get meshRegionScope;

  /// No description provided for @meshScopeDefault.
  ///
  /// In en, this message translates to:
  /// **'Use device default'**
  String get meshScopeDefault;

  /// No description provided for @meshScopeRegion.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get meshScopeRegion;

  /// No description provided for @meshScopeUnscoped.
  ///
  /// In en, this message translates to:
  /// **'Unscoped'**
  String get meshScopeUnscoped;

  /// No description provided for @meshRegionScopeHelp.
  ///
  /// In en, this message translates to:
  /// **'A scoped message is only delivered to repeaters and recipients that recognize this region. Use the same region name as other participants.'**
  String get meshRegionScopeHelp;

  /// No description provided for @meshScopeNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a region name.'**
  String get meshScopeNameRequired;

  /// No description provided for @meshSecret.
  ///
  /// In en, this message translates to:
  /// **'Secret key'**
  String get meshSecret;

  /// No description provided for @meshSecretHint.
  ///
  /// In en, this message translates to:
  /// **'32 hexadecimal digits'**
  String get meshSecretHint;

  /// No description provided for @meshInvalidSecret.
  ///
  /// In en, this message translates to:
  /// **'Enter a 32-digit hexadecimal secret key.'**
  String get meshInvalidSecret;

  /// No description provided for @meshGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate'**
  String get meshGenerate;

  /// No description provided for @meshScan.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get meshScan;

  /// No description provided for @meshScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning...'**
  String get meshScanning;

  /// No description provided for @meshNoDevices.
  ///
  /// In en, this message translates to:
  /// **'No MeshCore devices found. Make sure the companion radio is powered on and not connected to another phone or computer.'**
  String get meshNoDevices;

  /// No description provided for @meshPin.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get meshPin;

  /// No description provided for @meshPinHint.
  ///
  /// In en, this message translates to:
  /// **'Shown on the device screen, or 123456 if it has no screen'**
  String get meshPinHint;

  /// No description provided for @meshPinSystemPrompt.
  ///
  /// In en, this message translates to:
  /// **'When you connect for the first time, your system asks for the PIN shown on the MeshCore device (123456 if it has no screen).'**
  String get meshPinSystemPrompt;

  /// No description provided for @meshBluetooth.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get meshBluetooth;

  /// No description provided for @meshUsb.
  ///
  /// In en, this message translates to:
  /// **'USB'**
  String get meshUsb;

  /// No description provided for @meshWifi.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi'**
  String get meshWifi;

  /// No description provided for @meshSerialPort.
  ///
  /// In en, this message translates to:
  /// **'Serial port'**
  String get meshSerialPort;

  /// No description provided for @meshNoSerialPorts.
  ///
  /// In en, this message translates to:
  /// **'No serial ports found. Connect the MeshCore device with a USB cable.'**
  String get meshNoSerialPorts;

  /// No description provided for @meshUsbHelp.
  ///
  /// In en, this message translates to:
  /// **'Requires the MeshCore USB companion firmware.'**
  String get meshUsbHelp;

  /// No description provided for @meshHost.
  ///
  /// In en, this message translates to:
  /// **'Host name or IP address'**
  String get meshHost;

  /// No description provided for @meshTcpPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get meshTcpPort;

  /// No description provided for @meshInvalidHost.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid host name or IP address.'**
  String get meshInvalidHost;

  /// No description provided for @meshInvalidPort.
  ///
  /// In en, this message translates to:
  /// **'Enter a port from 1 to 65535.'**
  String get meshInvalidPort;

  /// No description provided for @meshWifiHelp.
  ///
  /// In en, this message translates to:
  /// **'Requires the MeshCore Wi-Fi companion firmware. The default port is 5000.'**
  String get meshWifiHelp;

  /// No description provided for @meshForgetPairing.
  ///
  /// In en, this message translates to:
  /// **'Forget Pairing'**
  String get meshForgetPairing;

  /// No description provided for @meshSendAdvert.
  ///
  /// In en, this message translates to:
  /// **'Send Advert'**
  String get meshSendAdvert;

  /// No description provided for @meshRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get meshRefresh;

  /// No description provided for @meshAutoConnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect automatically at startup'**
  String get meshAutoConnect;

  /// No description provided for @meshStatusDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get meshStatusDisconnected;

  /// No description provided for @meshStatusPairing.
  ///
  /// In en, this message translates to:
  /// **'Pairing...'**
  String get meshStatusPairing;

  /// No description provided for @meshStatusConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting...'**
  String get meshStatusConnecting;

  /// No description provided for @meshStatusSyncing.
  ///
  /// In en, this message translates to:
  /// **'Synchronizing...'**
  String get meshStatusSyncing;

  /// No description provided for @meshStatusConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get meshStatusConnected;

  /// No description provided for @meshStatusError.
  ///
  /// In en, this message translates to:
  /// **'Connection failed'**
  String get meshStatusError;

  /// No description provided for @meshDevice.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get meshDevice;

  /// No description provided for @meshFirmware.
  ///
  /// In en, this message translates to:
  /// **'Firmware'**
  String get meshFirmware;

  /// No description provided for @meshRadio.
  ///
  /// In en, this message translates to:
  /// **'Radio'**
  String get meshRadio;

  /// No description provided for @meshBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get meshBattery;

  /// No description provided for @meshCopyPublicKey.
  ///
  /// In en, this message translates to:
  /// **'Copy Public Key'**
  String get meshCopyPublicKey;

  /// No description provided for @meshNotConnected.
  ///
  /// In en, this message translates to:
  /// **'MeshCore is not connected.'**
  String get meshNotConnected;

  /// No description provided for @meshTypeMessage.
  ///
  /// In en, this message translates to:
  /// **'Type a MeshCore message...'**
  String get meshTypeMessage;

  /// No description provided for @meshInsertEmoji.
  ///
  /// In en, this message translates to:
  /// **'Insert emoji'**
  String get meshInsertEmoji;

  /// No description provided for @meshEmojiSmileys.
  ///
  /// In en, this message translates to:
  /// **'Smileys'**
  String get meshEmojiSmileys;

  /// No description provided for @meshEmojiNature.
  ///
  /// In en, this message translates to:
  /// **'Nature'**
  String get meshEmojiNature;

  /// No description provided for @meshEmojiObjects.
  ///
  /// In en, this message translates to:
  /// **'Objects'**
  String get meshEmojiObjects;

  /// No description provided for @meshEmojiSymbols.
  ///
  /// In en, this message translates to:
  /// **'Symbols'**
  String get meshEmojiSymbols;

  /// Remaining UTF-8 bytes in a MeshCore message.
  ///
  /// In en, this message translates to:
  /// **'{count} bytes left'**
  String meshBytesLeft(int count);

  /// No description provided for @meshResend.
  ///
  /// In en, this message translates to:
  /// **'Resend'**
  String get meshResend;

  /// No description provided for @meshRemoveGroup.
  ///
  /// In en, this message translates to:
  /// **'Remove Group from Radio'**
  String get meshRemoveGroup;

  /// No description provided for @meshDirect.
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get meshDirect;

  /// Number of repeater hops a MeshCore message travelled.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 hop} other{{count} hops}}'**
  String meshHops(int count);

  /// Error shown when a MeshCore action fails.
  ///
  /// In en, this message translates to:
  /// **'MeshCore: {error}'**
  String meshActionFailed(String error);

  /// No description provided for @meshErrorSelectedRadioChanged.
  ///
  /// In en, this message translates to:
  /// **'The selected radio changed. Try again.'**
  String get meshErrorSelectedRadioChanged;

  /// No description provided for @meshErrorInvalidChannelIndex.
  ///
  /// In en, this message translates to:
  /// **'The channel index is invalid.'**
  String get meshErrorInvalidChannelIndex;

  /// No description provided for @meshErrorNotPaired.
  ///
  /// In en, this message translates to:
  /// **'The device is not paired.'**
  String get meshErrorNotPaired;

  /// No description provided for @meshErrorMessageNotRetryable.
  ///
  /// In en, this message translates to:
  /// **'This message cannot be retried right now.'**
  String get meshErrorMessageNotRetryable;

  /// No description provided for @meshErrorHostAcceptTimeout.
  ///
  /// In en, this message translates to:
  /// **'Timed out waiting for the host to accept the message.'**
  String get meshErrorHostAcceptTimeout;

  /// No description provided for @meshAdvertSent.
  ///
  /// In en, this message translates to:
  /// **'Advert sent.'**
  String get meshAdvertSent;

  /// No description provided for @meshPairingForgotten.
  ///
  /// In en, this message translates to:
  /// **'Pairing removed. Enter the PIN on the next connection.'**
  String get meshPairingForgotten;

  /// No description provided for @meshClearPrompt.
  ///
  /// In en, this message translates to:
  /// **'Clear all MeshCore messages? This cannot be undone.'**
  String get meshClearPrompt;

  /// Confirmation before removing a MeshCore group channel from the companion radio.
  ///
  /// In en, this message translates to:
  /// **'Remove the group \"{name}\" from the MeshCore radio? Its message history is kept.'**
  String meshRemoveGroupPrompt(String name);

  /// No description provided for @meshDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'MeshCore Message Details'**
  String get meshDetailsTitle;

  /// No description provided for @meshDetailType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get meshDetailType;

  /// No description provided for @meshDirectMessage.
  ///
  /// In en, this message translates to:
  /// **'Direct message'**
  String get meshDirectMessage;

  /// No description provided for @meshGroupMessage.
  ///
  /// In en, this message translates to:
  /// **'Group message'**
  String get meshGroupMessage;

  /// No description provided for @meshDetailConversation.
  ///
  /// In en, this message translates to:
  /// **'Conversation'**
  String get meshDetailConversation;

  /// No description provided for @meshDetailFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get meshDetailFrom;

  /// No description provided for @meshDetailTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get meshDetailTo;

  /// No description provided for @meshDetailKeyPrefix.
  ///
  /// In en, this message translates to:
  /// **'Key prefix'**
  String get meshDetailKeyPrefix;

  /// No description provided for @meshDetailTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get meshDetailTime;

  /// No description provided for @meshDetailSenderTime.
  ///
  /// In en, this message translates to:
  /// **'Sender time'**
  String get meshDetailSenderTime;

  /// No description provided for @meshDetailRoute.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get meshDetailRoute;

  /// No description provided for @meshDetailRegionScope.
  ///
  /// In en, this message translates to:
  /// **'Region scope'**
  String get meshDetailRegionScope;

  /// No description provided for @meshRegionScopeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown (matching packet not seen)'**
  String get meshRegionScopeUnknown;

  /// No description provided for @meshRegionUnscoped.
  ///
  /// In en, this message translates to:
  /// **'Unscoped'**
  String get meshRegionUnscoped;

  /// Region scope tag displayed when a received packet is scoped but its region name is unknown.
  ///
  /// In en, this message translates to:
  /// **'Scoped (region unknown; tag {code})'**
  String meshRegionScopedUnknown(String code);

  /// No description provided for @meshDetailDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get meshDetailDelivery;

  /// No description provided for @meshDetailLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get meshDetailLength;

  /// Message length in UTF-8 bytes.
  ///
  /// In en, this message translates to:
  /// **'{count} bytes'**
  String meshDetailBytes(int count);

  /// No description provided for @meshDetailMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get meshDetailMessage;

  /// No description provided for @meshUnverified.
  ///
  /// In en, this message translates to:
  /// **'unverified'**
  String get meshUnverified;

  /// No description provided for @meshDeliveryPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get meshDeliveryPending;

  /// No description provided for @meshDeliverySent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get meshDeliverySent;

  /// No description provided for @meshDeliveryDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get meshDeliveryDelivered;

  /// No description provided for @meshDeliveryFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get meshDeliveryFailed;

  /// No description provided for @meshDeliveryReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get meshDeliveryReceived;

  /// Title of the dialog that tunes the radio keypad frequency (VFO) mode.
  ///
  /// In en, this message translates to:
  /// **'Frequency Mode'**
  String get vfoDialogTitle;

  /// Title of the frequency mode dialog when the radio is on a regular channel.
  ///
  /// In en, this message translates to:
  /// **'Channel Mode'**
  String get vfoDialogChannelMode;

  /// Label of the frequency input in the frequency mode dialog.
  ///
  /// In en, this message translates to:
  /// **'Frequency (MHz)'**
  String get vfoDialogFrequency;

  /// Label of the AM/FM selector in the frequency mode dialog.
  ///
  /// In en, this message translates to:
  /// **'Modulation'**
  String get vfoDialogModulation;

  /// Label of the wide/narrow selector in the frequency mode dialog.
  ///
  /// In en, this message translates to:
  /// **'Bandwidth'**
  String get vfoDialogBandwidth;

  /// Label of the tuning step size selector in the frequency mode dialog.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get vfoDialogStep;

  /// Lists the frequency ranges the radio allows for the selected modulation.
  ///
  /// In en, this message translates to:
  /// **'Allowed: {ranges}'**
  String vfoDialogAllowed(String ranges);

  /// Error shown when the entered frequency is outside the radio bands.
  ///
  /// In en, this message translates to:
  /// **'Outside the radio\'s allowed range'**
  String get vfoDialogOutOfRange;

  /// Button that tunes the radio to the entered frequency.
  ///
  /// In en, this message translates to:
  /// **'Tune'**
  String get vfoDialogTune;

  /// Button that returns the radio from frequency mode to its channel.
  ///
  /// In en, this message translates to:
  /// **'Exit Frequency Mode'**
  String get vfoDialogExit;

  /// Tooltip of the button that tunes one step lower.
  ///
  /// In en, this message translates to:
  /// **'Step down'**
  String get vfoDialogStepDown;

  /// Tooltip of the button that tunes one step higher.
  ///
  /// In en, this message translates to:
  /// **'Step up'**
  String get vfoDialogStepUp;

  /// Header of the saved frequency list in the frequency mode dialog.
  ///
  /// In en, this message translates to:
  /// **'Saved Frequencies'**
  String get vfoDialogSavedHeader;

  /// Tooltip of the button that saves the entered frequency to the list.
  ///
  /// In en, this message translates to:
  /// **'Save current frequency'**
  String get vfoDialogSaveTooltip;

  /// Shown when the frequency mode dialog has no saved frequencies.
  ///
  /// In en, this message translates to:
  /// **'No saved frequencies'**
  String get vfoDialogNoSaved;

  /// Title of the prompt that names a saved frequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency Name'**
  String get vfoDialogNameTitle;

  /// No description provided for @rpbSearchProgress.
  ///
  /// In en, this message translates to:
  /// **'Searching RepeaterBook…'**
  String get rpbSearchProgress;

  /// No description provided for @rpbSearchFailed.
  ///
  /// In en, this message translates to:
  /// **'RepeaterBook search failed: {details}'**
  String rpbSearchFailed(String details);

  /// No description provided for @rpbNoResults.
  ///
  /// In en, this message translates to:
  /// **'No open, on-air repeaters found for that search.'**
  String get rpbNoResults;

  /// No description provided for @rpbSearchButton.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get rpbSearchButton;

  /// No description provided for @rpbChooseArea.
  ///
  /// In en, this message translates to:
  /// **'Tap Search to choose an area.'**
  String get rpbChooseArea;

  /// No description provided for @rpbSearchListHint.
  ///
  /// In en, this message translates to:
  /// **'Search to list repeaters.'**
  String get rpbSearchListHint;

  /// No description provided for @rpbSearchMapHint.
  ///
  /// In en, this message translates to:
  /// **'Search to see stations on the map.'**
  String get rpbSearchMapHint;

  /// No description provided for @rpbToggleMap.
  ///
  /// In en, this message translates to:
  /// **'Show stations on map'**
  String get rpbToggleMap;

  /// No description provided for @rpbToggleList.
  ///
  /// In en, this message translates to:
  /// **'Show channel imports'**
  String get rpbToggleList;

  /// No description provided for @rpbCourtesy.
  ///
  /// In en, this message translates to:
  /// **'Data courtesy of RepeaterBook.com'**
  String get rpbCourtesy;

  /// No description provided for @rpbWriteCount.
  ///
  /// In en, this message translates to:
  /// **'Write to radio ({count})'**
  String rpbWriteCount(int count);

  /// No description provided for @rpbConnectRadioHelp.
  ///
  /// In en, this message translates to:
  /// **'Connect a radio to program channels.'**
  String get rpbConnectRadioHelp;

  /// No description provided for @rpbResultsHeader.
  ///
  /// In en, this message translates to:
  /// **'RepeaterBook ({count})'**
  String rpbResultsHeader(int count);

  /// No description provided for @rpbAssign.
  ///
  /// In en, this message translates to:
  /// **'Assign selected repeater to selected slot'**
  String get rpbAssign;

  /// No description provided for @rpbSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search RepeaterBook'**
  String get rpbSearchTitle;

  /// No description provided for @rpbCountry.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get rpbCountry;

  /// No description provided for @rpbCountryName.
  ///
  /// In en, this message translates to:
  /// **'Country name'**
  String get rpbCountryName;

  /// No description provided for @rpbCountryExample.
  ///
  /// In en, this message translates to:
  /// **'e.g. Switzerland'**
  String get rpbCountryExample;

  /// No description provided for @rpbStateProvince.
  ///
  /// In en, this message translates to:
  /// **'State / Province'**
  String get rpbStateProvince;

  /// No description provided for @rpbStateExample.
  ///
  /// In en, this message translates to:
  /// **'e.g. Virginia or VA'**
  String get rpbStateExample;

  /// No description provided for @rpbCityOptional.
  ///
  /// In en, this message translates to:
  /// **'City (optional)'**
  String get rpbCityOptional;

  /// No description provided for @rpbEnterCountry.
  ///
  /// In en, this message translates to:
  /// **'Enter a country.'**
  String get rpbEnterCountry;

  /// No description provided for @rpbEnterStateOrCity.
  ///
  /// In en, this message translates to:
  /// **'Enter a state/province, or a city.'**
  String get rpbEnterStateOrCity;

  /// No description provided for @rpbOtherCountry.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get rpbOtherCountry;

  /// No description provided for @rpbRepeater.
  ///
  /// In en, this message translates to:
  /// **'Repeater'**
  String get rpbRepeater;

  /// No description provided for @rpbDragToRadioChannel.
  ///
  /// In en, this message translates to:
  /// **'Drag a repeater onto a radio channel to stage it.'**
  String get rpbDragToRadioChannel;

  /// Label of the saved frequency name input.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get vfoDialogNameLabel;

  /// Title of the confirmation to delete a saved frequency.
  ///
  /// In en, this message translates to:
  /// **'Delete Frequency'**
  String get vfoDialogDeleteTitle;

  /// Confirmation message to delete a saved frequency.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{name}\" from your saved frequencies?'**
  String vfoDialogDeleteMessage(String name);

  /// Short label of the wide bandwidth toggle in the frequency mode dialog.
  ///
  /// In en, this message translates to:
  /// **'Wide'**
  String get vfoDialogWide;

  /// Short label of the narrow bandwidth toggle in the frequency mode dialog.
  ///
  /// In en, this message translates to:
  /// **'Narrow'**
  String get vfoDialogNarrow;

  /// No description provided for @webBbsUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload File'**
  String get webBbsUpload;

  /// No description provided for @webBbsFontSize.
  ///
  /// In en, this message translates to:
  /// **'Font size'**
  String get webBbsFontSize;

  /// No description provided for @webBbsFontSmall.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get webBbsFontSmall;

  /// No description provided for @webBbsFontMedium.
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get webBbsFontMedium;

  /// No description provided for @webBbsFontLarge.
  ///
  /// In en, this message translates to:
  /// **'L'**
  String get webBbsFontLarge;

  /// No description provided for @webBbsCommand.
  ///
  /// In en, this message translates to:
  /// **'Type a command and press Enter'**
  String get webBbsCommand;

  /// No description provided for @webBbsLogin.
  ///
  /// In en, this message translates to:
  /// **'Connect to BBS'**
  String get webBbsLogin;

  /// No description provided for @webBbsUseLight.
  ///
  /// In en, this message translates to:
  /// **'Switch to light theme'**
  String get webBbsUseLight;

  /// No description provided for @webBbsUseDark.
  ///
  /// In en, this message translates to:
  /// **'Switch to dark theme'**
  String get webBbsUseDark;

  /// No description provided for @webBbsInvalidCallsign.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid callsign, e.g. W1AW or VE2ABC-7'**
  String get webBbsInvalidCallsign;

  /// No description provided for @webBbsConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected as {callsign}'**
  String webBbsConnected(String callsign);

  /// No description provided for @webBbsBytes.
  ///
  /// In en, this message translates to:
  /// **'{size} bytes'**
  String webBbsBytes(String size);

  /// No description provided for @webBbsTooLarge.
  ///
  /// In en, this message translates to:
  /// **'File {file} is too large ({size}, limit {limit})'**
  String webBbsTooLarge(String file, String size, String limit);

  /// No description provided for @webBbsUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading {file} ({size})...'**
  String webBbsUploading(String file, String size);

  /// No description provided for @webBbsUploadHttpError.
  ///
  /// In en, this message translates to:
  /// **'Upload failed (HTTP {status})'**
  String webBbsUploadHttpError(String status);

  /// No description provided for @webBbsUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Upload failed'**
  String get webBbsUploadFailed;

  /// No description provided for @webBbsConfirmClear.
  ///
  /// In en, this message translates to:
  /// **'Clear all text from the terminal?'**
  String get webBbsConfirmClear;

  /// No description provided for @webLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'HTCommander Remote Access'**
  String get webLoginTitle;

  /// No description provided for @webLoginPrompt.
  ///
  /// In en, this message translates to:
  /// **'Enter the web access password configured in Settings.'**
  String get webLoginPrompt;

  /// No description provided for @webLoginSubmit.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get webLoginSubmit;

  /// No description provided for @webLoginHttpsOnly.
  ///
  /// In en, this message translates to:
  /// **'Use the HTTPS address to log in. This connection is not encrypted.'**
  String get webLoginHttpsOnly;

  /// No description provided for @webLoginBusy.
  ///
  /// In en, this message translates to:
  /// **'The login service is busy. Try again later.'**
  String get webLoginBusy;

  /// No description provided for @webLoginRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many login attempts. Try again later.'**
  String get webLoginRateLimited;

  /// No description provided for @webLoginWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Incorrect password. Try again.'**
  String get webLoginWrongPassword;

  /// No description provided for @webLoginSessionsFull.
  ///
  /// In en, this message translates to:
  /// **'The remote session limit has been reached. Try again later.'**
  String get webLoginSessionsFull;

  /// No description provided for @rpbErrorMissingToken.
  ///
  /// In en, this message translates to:
  /// **'Enter a RepeaterBook API token in Settings.'**
  String get rpbErrorMissingToken;

  /// No description provided for @rpbErrorTimeout.
  ///
  /// In en, this message translates to:
  /// **'The RepeaterBook request timed out. Check your connection and try again.'**
  String get rpbErrorTimeout;

  /// No description provided for @rpbErrorTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The RepeaterBook response was too large. Try a narrower search.'**
  String get rpbErrorTooLarge;

  /// No description provided for @rpbErrorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to RepeaterBook.'**
  String get rpbErrorNetwork;

  /// No description provided for @rpbErrorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many RepeaterBook requests. Try again later.'**
  String get rpbErrorRateLimited;

  /// No description provided for @rpbErrorTokenRejected.
  ///
  /// In en, this message translates to:
  /// **'RepeaterBook rejected the API token. Check Settings.'**
  String get rpbErrorTokenRejected;

  /// No description provided for @rpbErrorHttp.
  ///
  /// In en, this message translates to:
  /// **'RepeaterBook returned HTTP {code}.'**
  String rpbErrorHttp(int code);

  /// No description provided for @rpbErrorInvalidResponse.
  ///
  /// In en, this message translates to:
  /// **'Could not read the RepeaterBook response.'**
  String get rpbErrorInvalidResponse;

  /// No description provided for @winlinkErrorMissingChannel.
  ///
  /// In en, this message translates to:
  /// **'Winlink channel \"{channel}\" is not available on the radio.'**
  String winlinkErrorMissingChannel(String channel);

  /// No description provided for @winlinkErrorInvalidCallsign.
  ///
  /// In en, this message translates to:
  /// **'The callsign is invalid for this AX.25 session.'**
  String get winlinkErrorInvalidCallsign;

  /// No description provided for @winlinkErrorRadioDisconnected.
  ///
  /// In en, this message translates to:
  /// **'The radio disconnected. The Winlink session has ended.'**
  String get winlinkErrorRadioDisconnected;

  /// No description provided for @winlinkErrorTcpSend.
  ///
  /// In en, this message translates to:
  /// **'TCP send failed: {details}'**
  String winlinkErrorTcpSend(String details);

  /// No description provided for @winlinkErrorTcpConnect.
  ///
  /// In en, this message translates to:
  /// **'TCP connection failed: {details}'**
  String winlinkErrorTcpConnect(String details);

  /// No description provided for @winlinkErrorTcpReceive.
  ///
  /// In en, this message translates to:
  /// **'TCP receive failed: {details}'**
  String winlinkErrorTcpReceive(String details);

  /// No description provided for @winlinkErrorSession.
  ///
  /// In en, this message translates to:
  /// **'Winlink session error: {details}'**
  String winlinkErrorSession(String details);

  /// No description provided for @winlinkErrorServerClosed.
  ///
  /// In en, this message translates to:
  /// **'The server repeatedly closed the connection before the Winlink session started. Try again later.'**
  String get winlinkErrorServerClosed;

  /// No description provided for @winlinkErrorMailTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The received Winlink email exceeds the size limit.'**
  String get winlinkErrorMailTooLarge;

  /// No description provided for @winlinkErrorChecksum.
  ///
  /// In en, this message translates to:
  /// **'Winlink email checksum verification failed.'**
  String get winlinkErrorChecksum;

  /// No description provided for @winlinkErrorMailDecode.
  ///
  /// In en, this message translates to:
  /// **'Could not decode the Winlink email.'**
  String get winlinkErrorMailDecode;

  /// No description provided for @meshErrorSaveConversation.
  ///
  /// In en, this message translates to:
  /// **'Could not save the conversation display state.'**
  String get meshErrorSaveConversation;

  /// No description provided for @meshErrorRemoveGroup.
  ///
  /// In en, this message translates to:
  /// **'The radio did not remove the group.'**
  String get meshErrorRemoveGroup;

  /// No description provided for @meshErrorPathFirmware.
  ///
  /// In en, this message translates to:
  /// **'Multi-byte paths require firmware version 10 or later.'**
  String get meshErrorPathFirmware;

  /// No description provided for @meshErrorContactMissing.
  ///
  /// In en, this message translates to:
  /// **'The contact is missing or ambiguous.'**
  String get meshErrorContactMissing;

  /// No description provided for @meshErrorSaveMessage.
  ///
  /// In en, this message translates to:
  /// **'Could not save the message: {details}'**
  String meshErrorSaveMessage(String details);

  /// No description provided for @tabTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get tabTimeline;

  /// No description provided for @timelineRowConversations.
  ///
  /// In en, this message translates to:
  /// **'Conversations'**
  String get timelineRowConversations;

  /// No description provided for @timelineRowTelemetry.
  ///
  /// In en, this message translates to:
  /// **'Telemetry'**
  String get timelineRowTelemetry;

  /// No description provided for @timelineRowDirectMessages.
  ///
  /// In en, this message translates to:
  /// **'Direct messages'**
  String get timelineRowDirectMessages;

  /// No description provided for @timelineRowUnknownChannel.
  ///
  /// In en, this message translates to:
  /// **'No channel'**
  String get timelineRowUnknownChannel;

  /// No description provided for @timelineZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get timelineZoomIn;

  /// No description provided for @timelineZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get timelineZoomOut;

  /// No description provided for @timelineNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get timelineNow;

  /// No description provided for @timelineFitAll.
  ///
  /// In en, this message translates to:
  /// **'Show all history'**
  String get timelineFitAll;

  /// No description provided for @timelineRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get timelineRefresh;

  /// No description provided for @timelineExpandAll.
  ///
  /// In en, this message translates to:
  /// **'Expand all'**
  String get timelineExpandAll;

  /// No description provided for @timelineCollapseAll.
  ///
  /// In en, this message translates to:
  /// **'Collapse all'**
  String get timelineCollapseAll;

  /// No description provided for @timelineUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The timeline needs the activity database, which is not available here.'**
  String get timelineUnavailable;

  /// No description provided for @timelineLoading.
  ///
  /// In en, this message translates to:
  /// **'Indexing your activity history…'**
  String get timelineLoading;

  /// No description provided for @timelineEmpty.
  ///
  /// In en, this message translates to:
  /// **'No activity recorded yet. Comms, APRS and MeshCore traffic will appear here as it is received.'**
  String get timelineEmpty;

  /// No description provided for @timelineNoTracks.
  ///
  /// In en, this message translates to:
  /// **'All tracks are hidden. Use the menu to show a track.'**
  String get timelineNoTracks;

  /// No description provided for @timelineEventCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 event} other{{count} events}}'**
  String timelineEventCount(int count);

  /// No description provided for @timelinePlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get timelinePlay;

  /// No description provided for @timelinePause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get timelinePause;

  /// No description provided for @timelineRecordingMissing.
  ///
  /// In en, this message translates to:
  /// **'The recording file is no longer available.'**
  String get timelineRecordingMissing;

  /// No description provided for @timelineViewPicture.
  ///
  /// In en, this message translates to:
  /// **'View picture'**
  String get timelineViewPicture;

  /// No description provided for @timelineSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get timelineSent;

  /// No description provided for @timelineReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get timelineReceived;

  /// No description provided for @timelineZoomToEvent.
  ///
  /// In en, this message translates to:
  /// **'Zoom to event'**
  String get timelineZoomToEvent;

  /// No description provided for @timelineFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get timelineFrom;

  /// No description provided for @timelineTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get timelineTo;

  /// No description provided for @timelineChannel.
  ///
  /// In en, this message translates to:
  /// **'Channel'**
  String get timelineChannel;

  /// No description provided for @timelineDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get timelineDuration;

  /// No description provided for @timelineKindMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get timelineKindMessage;

  /// No description provided for @timelineKindBulletin.
  ///
  /// In en, this message translates to:
  /// **'Bulletin'**
  String get timelineKindBulletin;

  /// No description provided for @timelineKindAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Announcement'**
  String get timelineKindAnnouncement;

  /// No description provided for @timelineKindTelemetry.
  ///
  /// In en, this message translates to:
  /// **'Telemetry'**
  String get timelineKindTelemetry;

  /// No description provided for @timelineKindGroup.
  ///
  /// In en, this message translates to:
  /// **'Channel message'**
  String get timelineKindGroup;

  /// No description provided for @timelineKindDirect.
  ///
  /// In en, this message translates to:
  /// **'Direct message'**
  String get timelineKindDirect;

  /// No description provided for @timelineShowTrack.
  ///
  /// In en, this message translates to:
  /// **'Show all {track} events'**
  String timelineShowTrack(String track);

  /// No description provided for @timelineError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the timeline: {details}'**
  String timelineError(String details);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'hi',
    'it',
    'ja',
    'pl',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'hi':
      return AppLocalizationsHi();
    case 'it':
      return AppLocalizationsIt();
    case 'ja':
      return AppLocalizationsJa();
    case 'pl':
      return AppLocalizationsPl();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
