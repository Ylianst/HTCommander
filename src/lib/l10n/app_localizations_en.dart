// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get sdrFeature => 'SDR (RTL-SDR)';

  @override
  String get sdrHost => 'rtl_tcp host';

  @override
  String get sdrPort => 'TCP port';

  @override
  String get sdrTrustedNetwork =>
      'rtl_tcp is not authenticated or encrypted. Use localhost or a trusted LAN.';

  @override
  String sdrConnectionError(String details) {
    return 'SDR connection error: $details';
  }

  @override
  String get sdrZoomIn => 'Zoom in';

  @override
  String get sdrZoomOut => 'Zoom out';

  @override
  String get sdrReconnectOnStartup => 'Reconnect on startup';

  @override
  String get sdrInvalidValue => 'Enter a valid value.';

  @override
  String get sdrSettings => 'SDR Settings';

  @override
  String get sdrVfoTracking => 'Track SDR Center';

  @override
  String get sdrShowChannel => 'Show in SDR';

  @override
  String get sdrFrequencyCorrection => 'Correction (PPM)';

  @override
  String get sdrManualGain => 'Manual tuner gain';

  @override
  String get sdrGain => 'Gain (dB)';

  @override
  String get sdrDigitalAgc => 'Digital AGC';

  @override
  String get sdrApply => 'Apply';

  @override
  String get sdrWaitingForIq => 'Waiting for IQ samples...';

  @override
  String get sdrSetVfoA => 'Set VFO A';

  @override
  String get sdrSetVfoB => 'Set VFO B';

  @override
  String get sdrWaterfallHint =>
      'Connect an RTL-SDR dongle or an rtl_tcp server to start the waterfall.';

  @override
  String get sdrSourceUsb => 'USB dongle';

  @override
  String get sdrSourceNetwork => 'rtl_tcp server';

  @override
  String get sdrUsbDevice => 'Dongle';

  @override
  String get sdrUsbRefresh => 'Refresh';

  @override
  String get sdrUsbNoDevices =>
      'No RTL-SDR dongle found. Plug it in, then select Refresh.';

  @override
  String get sdrUsbNeedsDriverWindows =>
      'Windows needs the WinUSB driver for this dongle. Run Zadig once, select \"Bulk-In, Interface (Interface 0)\", choose WinUSB and select Replace Driver.';

  @override
  String get sdrUsbDownloadZadig => 'Download Zadig';

  @override
  String get sdrUsbNeedsPermission =>
      'No permission to open the dongle. Install the HTCommander deb or rpm package (or add a udev rule for USB ID 0bda:2838), then reconnect the dongle.';

  @override
  String get sdrUsbBusy => 'The dongle is in use by another application.';

  @override
  String get sdrUsbDisconnected => 'The dongle was disconnected.';

  @override
  String get sdrOpenInSeparateWindow => 'The SDR is open in a separate window.';

  @override
  String get sdrFmChannels => 'FM Channels';

  @override
  String get sdrFmNoChannels => 'No saved FM channels.';

  @override
  String get sdrFmAdd => 'Add FM Channel';

  @override
  String get sdrFmEdit => 'Edit FM Channel';

  @override
  String get sdrFmSave => 'Save';

  @override
  String get sdrFmSaveError => 'Could not save the FM channels.';

  @override
  String get sdrFmEnabled => 'Enable channel';

  @override
  String get sdrFmMonitor => 'Monitor voice';

  @override
  String get sdrFmStopMonitor => 'Stop monitoring voice';

  @override
  String get sdrFmNameRequired => 'Enter a channel name.';

  @override
  String get sdrFmReservedName =>
      'APRS is reserved and cannot be used as a Comms channel name.';

  @override
  String get sdrFmUsage => 'Usage';

  @override
  String get sdrFmNarrow => 'Narrow FM';

  @override
  String get sdrFmWide => 'Wide FM';

  @override
  String get sdrFmAfsk1200 => 'Comms (AFSK 1200)';

  @override
  String get sdrFmPsk2400 => 'Comms (PSK 2400)';

  @override
  String get sdrFmOutOfRange => 'Outside capture range';

  @override
  String get sdrFmCapacity => 'Active channel limit reached';

  @override
  String get sdrFmSquelched => 'Squelched';

  @override
  String get sdrFmListening => 'Listening';

  @override
  String get meshBlocked => 'Blocked';

  @override
  String get meshBlockStation => 'Block station';

  @override
  String get meshUnblockStation => 'Unblock station';

  @override
  String get meshNoBlockedStations => 'No blocked stations';

  @override
  String get meshUserShort => 'User';

  @override
  String get meshReply => 'Replay';

  @override
  String get meshReact => 'React';

  @override
  String get meshReplyConversationChanged =>
      'The chat changed. Open the message menu in the current chat to reply.';

  @override
  String get meshHideChat => 'Hide chat';

  @override
  String get meshHideChatPrompt =>
      'Hide this chat from the list? Its contact and message history are kept. New incoming messages will show it again.';

  @override
  String get meshRetries => 'Retries';

  @override
  String get meshHeardRepeats => 'Heard repeats';

  @override
  String get meshInvalidValue => 'Enter a valid value.';

  @override
  String get meshRadioTools => 'Radio tools';

  @override
  String get meshRouting => 'Routing';

  @override
  String get meshAutoRoute => 'Auto (learned route, then flood)';

  @override
  String get meshFloodRoute => 'Flood';

  @override
  String get meshDirectRoute => 'Direct (zero hops)';

  @override
  String get meshManualRoute => 'Manual path';

  @override
  String get meshPathHex => 'Hop hashes (hex)';

  @override
  String get meshHashWidth => 'Bytes per hop';

  @override
  String get meshRouteHistory => 'Recent paths';

  @override
  String get meshStats => 'Statistics';

  @override
  String get meshTelemetry => 'Telemetry';

  @override
  String get meshPackets => 'Packets';

  @override
  String get meshPacketCapture => 'Capture received packets';

  @override
  String get meshPacketCaptureHelp =>
      'Keeps up to 100 received packets while this dialog is open. Packet data may contain names or locations. It is not saved to disk or decrypted.';

  @override
  String get meshRadioChangeWarning =>
      'Changes apply immediately and can disconnect peers. Use frequencies and TX power permitted in your region. If a command fails, earlier changes may already have applied; refresh before retrying.';

  @override
  String get meshRadioReboot => 'Reboot radio';

  @override
  String get meshSyncClock => 'Sync clock';

  @override
  String get meshAllowNone => 'Nobody';

  @override
  String get meshAllowContacts => 'Per-contact permissions';

  @override
  String get meshAllowAll => 'Everyone';

  @override
  String get meshLocationAdvert => 'Include location in advertisements';

  @override
  String get meshAutoAdd => 'Automatically add discovered nodes';

  @override
  String get meshOverwrite => 'Overwrite oldest when full';

  @override
  String get meshPathToolsHelp =>
      'Auto preserves learned routing and the final flood retry. Explicit overrides apply to every retry. Manual paths use complete 1-3 byte hop hashes; ambiguous prefixes are not verified node identities.';

  @override
  String get meshNoiseFloor => 'Noise floor (dBm)';

  @override
  String get meshTxAirtime => 'TX airtime (s)';

  @override
  String get meshRxAirtime => 'RX airtime (s)';

  @override
  String get meshUptime => 'Uptime (s)';

  @override
  String get meshBase => 'Base';

  @override
  String get meshEnvironment => 'Environment';

  @override
  String get meshStorage => 'Storage';

  @override
  String get meshManage => 'Contacts and channels';

  @override
  String get meshDiscovery => 'Discovery';

  @override
  String get meshScanNearby => 'Scan nearby';

  @override
  String get meshSavedContacts => 'Radio contacts';

  @override
  String get meshSaveToRadio => 'Save to radio';

  @override
  String get meshCopyLink => 'Copy link';

  @override
  String get meshShowChannelQr => 'Show QR code';

  @override
  String get meshChannelActions => 'Channel actions';

  @override
  String get meshContactActions => 'Contact actions';

  @override
  String get meshChannelQrWarning =>
      'Anyone with this code can read and send messages on the channel.';

  @override
  String get meshBroadcastContact => 'Broadcast contact';

  @override
  String get meshImportLink => 'Import link';

  @override
  String get meshLink => 'MeshCore link';

  @override
  String get meshHistorySearch => 'Search history';

  @override
  String get meshLoadOlder => 'Load older';

  @override
  String get meshSearchHint => 'Search message text or sender';

  @override
  String get meshNoResults => 'No matching messages';

  @override
  String get meshWrongRadio =>
      'This message belongs to a different companion radio.';

  @override
  String get meshRemoveRadioContactPrompt =>
      'Remove this contact from the current radio? The shared address book and message history are kept. This radio will not automatically re-add the contact.';

  @override
  String meshUnreadCount(int count) {
    return '$count unread';
  }

  @override
  String get sstvReportTitle => 'SSTV signal report';

  @override
  String get sstvReportCompletion => 'Decoded lines';

  @override
  String get sstvReportComplete => 'Complete';

  @override
  String get sstvReportPartial => 'Partial';

  @override
  String get sstvReportAudioDuration => 'Measured audio';

  @override
  String get sstvReportSampleRate => 'Sample rate';

  @override
  String get sstvReportRms => 'RMS audio level';

  @override
  String get sstvReportPeak => 'Peak audio level';

  @override
  String get sstvReportClipping => 'Full-scale samples';

  @override
  String get sstvReportSyncCount => 'Accepted sync pulses';

  @override
  String get sstvReportOffset => 'Mean sync frequency offset';

  @override
  String get sstvReportTiming => 'RMS sync timing error';

  @override
  String get sstvReportSilence => 'Silence (-inf dBFS)';

  @override
  String get settingsAprsIsBulletins => 'Receive bulletins and announcements';

  @override
  String get aprsAllBulletins => 'All Bulletins';

  @override
  String get aprsBulletins => 'Bulletins';

  @override
  String get aprsBulletinCleared => 'Bulletin cleared';

  @override
  String get aprsBulletinReadOnly => 'Broadcast notices - read only';

  @override
  String get aprsPostBulletinMenu => 'Post Bulletin...';

  @override
  String get aprsPostBulletinTitle => 'Post APRS Bulletin';

  @override
  String get aprsPostBulletin => 'Post';

  @override
  String get aprsBulletinType => 'Type';

  @override
  String get aprsBulletinTypeGeneral => 'General bulletin';

  @override
  String get aprsBulletinTypeGroup => 'Group bulletin';

  @override
  String get aprsBulletinTypeAnnouncement => 'Announcement';

  @override
  String get aprsBulletinLine => 'Line';

  @override
  String get aprsBulletinGroup => 'Group';

  @override
  String get aprsBulletinText => 'Text';

  @override
  String get aprsClearBulletinMenu => 'Clear Bulletin...';

  @override
  String get aprsClearBulletinTitle => 'Clear APRS Bulletin';

  @override
  String get aprsClearBulletinHelp =>
      'Sends an empty bulletin to clear the selected line at receiving stations.';

  @override
  String aprsBulletinBytes(int count) {
    return '$count/67 bytes';
  }

  @override
  String get aprsBulletinSendVia => 'Send via';

  @override
  String aprsBulletinAddress(String address) {
    return 'Sent to $address from your callsign';
  }

  @override
  String get aprsBulletinHelp =>
      'Bulletins are broadcast once and are not acknowledged. Posting the same line again replaces it.';

  @override
  String get aprsBulletinTooLong => 'Bulletin text cannot exceed 67 bytes.';

  @override
  String get otaSendBeacon => 'Send Beacon';

  @override
  String get aprsWinlinkCommands => 'APRSLink commands';

  @override
  String get aprsJokeCommands => 'JOKE commands';

  @override
  String get aprsWinlinkListMail => 'List pending mail';

  @override
  String get aprsWinlinkReadMail => 'Read mail';

  @override
  String get aprsWinlinkGateways => 'Find 3 nearby gateways';

  @override
  String get aprsWinlinkAliases => 'List email aliases';

  @override
  String get aprsWinlinkHelp => 'Help';

  @override
  String get aprsWinlinkInfo => 'Service information';

  @override
  String get aprsWinlinkLogoff => 'Log out';

  @override
  String get aprsWinlinkMessageNumber =>
      'Message number from the latest L list';

  @override
  String get aprsWinlinkReplaceDraft =>
      'This replaces your current draft. Review the command, then press Send; nothing is sent automatically.';

  @override
  String get aprsWinlinkPrepareResponse => 'Prepare login response';

  @override
  String get aprsWinlinkPasswordRequired =>
      'Set your Winlink password in Settings first. In the hosted browser, prepare this response in the host app; its password is never shared with the browser.';

  @override
  String get aprsWinlinkInvalidPassword =>
      'The saved Winlink password is too short for this challenge or contains a requested character that cannot be sent via APRS. Check your password in Settings.';

  @override
  String get otaCommands => 'OTA commands';

  @override
  String otaGridCenterTitle(String grid) {
    return '$grid - grid center (approximate)';
  }

  @override
  String otaInfoQsos(int count) {
    return 'Confirmed QSOs: $count';
  }

  @override
  String otaInfoWaiting(int count) {
    return 'Awaiting QSL: $count';
  }

  @override
  String otaInfoPoints(int count) {
    return 'Points: $count';
  }

  @override
  String get otaStartPosition => 'Position that started the op (not live)';

  @override
  String get otaNoPosition => 'No position reported';

  @override
  String get otaTitle => 'APRS OTA';

  @override
  String get otaCollapse => 'Collapse OTA tools';

  @override
  String get otaExpand => 'Expand OTA tools';

  @override
  String get otaCheckSetup => 'Check setup';

  @override
  String get otaFindOps => 'Find ops';

  @override
  String get otaHost => 'Host an op';

  @override
  String get otaChase => 'Chase';

  @override
  String get otaDetails => 'Details';

  @override
  String get otaBeaconSettings => 'Beacon settings';

  @override
  String get otaHandbook => 'Handbook';

  @override
  String get otaMyActivity => 'My activity';

  @override
  String get otaEndOp => 'End op';

  @override
  String get otaViewOp => 'View op';

  @override
  String get otaOnAir => 'Ops reported on the air';

  @override
  String get otaGuide =>
      'Commands stay in this OTA thread. CHASE needs a position report; the host\'s QSL completes the contact. An APRS ACK confirms delivery, not a QSO. Queries are manual and share the bot\'s rate limits.';

  @override
  String get otaPositionHelp =>
      'Send a native APRS position report within 5 minutes, from the same callsign and SSID. A typed grid does not count. Hosting requires both the command and beacon to reach OTA over RF. Check the beacon path separately; your location will be public.';

  @override
  String otaWaitingPosition(String station) {
    return 'Waiting for position from $station (5-minute window; delivery may be delayed)';
  }

  @override
  String otaWaitingQsl(String station) {
    return 'Chasing $station: waiting for host QSL';
  }

  @override
  String otaPendingQsl(String station) {
    return 'Relayed from $station: waiting for your QSL';
  }

  @override
  String otaConfirmed(String station) {
    return 'QSO confirmed by $station';
  }

  @override
  String otaHosting(String station) {
    return 'Hosting: $station';
  }

  @override
  String otaNotHosting(String station) {
    return '$station has no active op';
  }

  @override
  String otaMinutes(int minutes) {
    return 'Approximately $minutes min left';
  }

  @override
  String otaTimer(int minutes, int cap) {
    return 'OTA reported $minutes min left, $cap min to the 2-hour cap';
  }

  @override
  String otaStats(int qsos, int waiting, int points) {
    return '$qsos QSOs, $waiting awaiting QSL, $points points';
  }

  @override
  String otaPages(int received, int pages, int shown, int total) {
    return '$received/$pages pages received; showing $shown/$total stations';
  }

  @override
  String get otaNoneReported => 'No stations reported in this response';

  @override
  String get otaUncertain =>
      'Conflicting response pages. Refresh before using this list.';

  @override
  String get otaStale => 'Status may be stale; request an update';

  @override
  String get otaOpenFailed => 'Unable to open the APRS OTA website.';

  @override
  String get otaPrepareCommand => 'Prepare OTA command';

  @override
  String get otaCommand => 'Message to OTA';

  @override
  String get otaCommandHelp =>
      'Edit the command or add a greeting. Use command puts it in the composer; press Send when ready.';

  @override
  String get otaUseCommand => 'Use command';

  @override
  String get otaReplaceDraft =>
      'Using this command will replace your current draft.';

  @override
  String get otaBlastWarning =>
      'BLAST sends many messages over a shared RF channel. Add your text and use sparingly.';

  @override
  String get otaDoneWarning =>
      'While hosting, every DONE ends your own op, even if you add another host\'s callsign. The sign-off is saved, not sent to chasers.';

  @override
  String get otaRfRequired =>
      'HOST and host QSL use RF only. A connected, available APRS radio is required; there is no internet fallback. Beacon routing is independent.';

  @override
  String get otaUnavailable =>
      'OTA transmission is not available. Check your callsign, radio, transmit permission, and selected link.';

  @override
  String get otaSingleMessage =>
      'OTA commands must fit in one APRS message. Shorten the text; commands cannot be split into parts.';

  @override
  String otaCooldown(int seconds) {
    return 'OTA query/command cooldown: wait approximately $seconds seconds. Other clients may also use your bot budget.';
  }

  @override
  String get mapWeatherRadar => 'Weather radar (US)';

  @override
  String get mapLayers => 'Layers';

  @override
  String get mapLayerTracks => 'APRS Tracks';

  @override
  String get mapLayerAirplanes => 'Airplanes';

  @override
  String get mapLayerAprsIs => 'APRS-IS';

  @override
  String get mapLayerAprsRf => 'APRS-RF';

  @override
  String get mapLayerWinlinkGateways => 'Winlink Gateways';

  @override
  String get mapLayerMeshCore => 'MeshCore Stations';

  @override
  String get mapWeatherRadarLoading => 'Loading radar...';

  @override
  String get mapWeatherRadarOffline => 'Radar hidden in offline mode';

  @override
  String get mapWeatherRadarPaused => 'Radar paused';

  @override
  String get mapWeatherRadarUnavailable =>
      'Radar unavailable; retrying every 5 minutes';

  @override
  String get mapWeatherRadarStale => 'Radar is 15+ minutes old; hidden';

  @override
  String get mapWeatherRadarTilesUnavailable =>
      'Some radar tiles are unavailable';

  @override
  String get mapWeatherRadarRefreshFailed =>
      'Refresh failed; showing previous radar';

  @override
  String mapWeatherRadarTime(String time) {
    return 'Observed: $time UTC';
  }

  @override
  String get mapWeatherRadarOpacity => 'Opacity';

  @override
  String get mapWeatherRadarLegend => 'NEXRAD base reflectivity legend in dBZ';

  @override
  String get commsTransferFile => 'Send File...';

  @override
  String get fileTransferChoose => 'Choose file';

  @override
  String get fileTransferCallsign => 'Destination callsign (including SSID)';

  @override
  String get fileTransferTransmit => 'Transmit';

  @override
  String get fileTransferAccept => 'Accept';

  @override
  String get fileTransferReject => 'Reject';

  @override
  String get fileTransferResume => 'Resume';

  @override
  String get fileTransferSave => 'Save file...';

  @override
  String get fileTransferWarning =>
      'Uses PACSAT over AX.25. Agree a dedicated packet frequency with the other station first. Do not transfer files on the shared APRS channel. Maximum file size: 64 KiB.';

  @override
  String get fileTransferQueued => 'Queued';

  @override
  String get fileTransferOutgoingOffer => 'Waiting for acceptance';

  @override
  String get fileTransferIncomingOffer => 'File offer';

  @override
  String get fileTransferReceiving => 'Receiving';

  @override
  String get fileTransferSending => 'Transmitting';

  @override
  String get fileTransferVerifying => 'Verifying and saving';

  @override
  String get fileTransferCompleted => 'Completed';

  @override
  String get fileTransferRejected => 'Rejected';

  @override
  String get fileTransferCanceled => 'Canceled';

  @override
  String get fileTransferCancelNote =>
      'A packet already submitted to the radio may still transmit.';

  @override
  String get fileTransferNoResponse => 'No response';

  @override
  String get fileTransferPaused => 'Paused';

  @override
  String get fileTransferExpired => 'Offer expired';

  @override
  String get fileTransferFailed => 'Failed';

  @override
  String fileTransferSize(int original, int sent) {
    return '$original bytes original / $sent bytes over radio';
  }

  @override
  String fileTransferProgress(int done, int total) {
    return '$done / $total bytes confirmed';
  }

  @override
  String fileTransferError(String detail) {
    return 'File transfer: $detail';
  }

  @override
  String get fileTransferTooLarge => 'File exceeds 64 KiB';

  @override
  String get fileTransferUnconfirmed =>
      'No queue confirmation. Check the chat before transmitting again.';

  @override
  String fileTransferSelectedFile(String name, int size) {
    return '$name ($size bytes)';
  }

  @override
  String get aprsOutbox => 'APRS outbox';

  @override
  String get aprsLinkAutomatic => 'Automatic';

  @override
  String get aprsLinkRfOnly => 'RF only';

  @override
  String get aprsLinkInternetOnly => 'Internet only';

  @override
  String get aprsLinkBoth => 'RF + internet';

  @override
  String get aprsObservations => 'Receive observations';

  @override
  String get aprsObservationsHelp =>
      'Last 1,000 decoder observations. Historical records never establish live RF reachability.';

  @override
  String get aprsObservationDirect => 'Direct RF';

  @override
  String get aprsObservationDigipeated => 'Digipeated RF';

  @override
  String get aprsObservationThirdParty => 'Third-party packet';

  @override
  String get aprsObservationLoopback => 'Loopback';

  @override
  String get aprsObservationInvalid => 'Invalid APRS';

  @override
  String get aprsObservationLive => 'Live';

  @override
  String get aprsObservationHistory => 'Historical';

  @override
  String get aprsObservationPending => 'Not archived yet';

  @override
  String get aprsObservationSameDecoder => 'Repeated decode on this link';

  @override
  String get aprsObservationOtherDecoder => 'Another decoder on this link';

  @override
  String aprsObservationStorageError(String detail) {
    return 'Observation archive error: $detail';
  }

  @override
  String get aprsQueueUnconfirmed =>
      'No queue confirmation received. Your draft was kept; check the outbox before resending.';

  @override
  String get aprsOutboxEmpty => 'No outgoing APRS messages';

  @override
  String get aprsDeliveryQueued => 'Queued';

  @override
  String get aprsDeliverySent => 'Submitted';

  @override
  String get aprsDeliveryDigipeated => 'Heard via digipeater';

  @override
  String get aprsDeliveryDelivered => 'Acknowledged';

  @override
  String get aprsDeliveryRejected => 'Rejected';

  @override
  String get aprsDeliveryFailed => 'No acknowledgement';

  @override
  String get aprsDeliveryPaused => 'Paused';

  @override
  String get aprsDeliveryStopped => 'Stopped';

  @override
  String get aprsRetryResume => 'Retry / resume';

  @override
  String get aprsStopRetries => 'Stop retries';

  @override
  String get aprsStopNote =>
      'Submitted is not proof of delivery. Stopping prevents retries; a copy already submitted may still transmit.';

  @override
  String get aprsRetrySettings => 'Retry defaults for new messages';

  @override
  String get aprsRetryAttempts => 'Total attempts';

  @override
  String get aprsRetrySeconds => 'Base delay (seconds)';

  @override
  String get aprsEmptyMessage => 'Enter an APRS message.';

  @override
  String get aprsControlChars =>
      'APRS messages cannot contain control characters such as line breaks or tabs.';

  @override
  String get aprsReservedText =>
      'APRS message text cannot contain braces, a vertical bar or a tilde.';

  @override
  String get aprsTooLong => 'The APRS message exceeds the 20-part limit.';

  @override
  String get aprsInvalidAddress =>
      'Invalid APRS callsign, destination or route.';

  @override
  String aprsSendFailed(String detail) {
    return 'APRS request failed: $detail';
  }

  @override
  String get tipsTitle => 'Tips';

  @override
  String get tipsShowOnStart => 'Show on start';

  @override
  String get tipsPrevious => 'Previous';

  @override
  String get tipsNext => 'Next';

  @override
  String get tipsDone => 'Done';

  @override
  String get tipsTodo => 'Todo';

  @override
  String tipsOpenSettings(String tab) {
    return 'Open Settings / $tab';
  }

  @override
  String tipsOpenFeature(String feature) {
    return 'Open $feature';
  }

  @override
  String tipsPosition(int current) {
    return 'Tip #$current';
  }

  @override
  String get tipsLicenseTitle => 'Unlock HTCommander\'s transmit features';

  @override
  String get tipsLicenseBody =>
      'If you have an amateur radio license, enter your callsign and choose a station ID from 0 to 15 in Settings / License. Select \"Enable transmit\" and save. This unlocks messaging, Winlink mail, terminal, BBS and other transmit features. Only enable transmission when your license permits it.';

  @override
  String get tipsWinlinkTitle => 'Set up Winlink email';

  @override
  String get tipsWinlinkBody =>
      'Create a Winlink.org account for your callsign, then enter your Winlink account password in Settings / Winlink and save. With your callsign and transmit permission configured, this enables the Mail tab. Your Winlink password is different from an APRS-IS passcode.';

  @override
  String get tipsAprsIsTitle => 'Connect to APRS over the internet';

  @override
  String get tipsAprsIsBody =>
      'In Settings / APRS, enable APRS-IS, choose a server region and enter the APRS-IS passcode for your licensed callsign. Choose a receive range and save. APRS-IS lets you follow nearby stations and exchange APRS messages over the internet without a local radio gateway.';

  @override
  String get tipsPushTitle => 'Receive APRS push notifications';

  @override
  String get tipsPushBody =>
      'On Android or iOS, first enable APRS-IS with a valid passcode. Then enable APRS cloud notifications in Settings / APRS and allow notifications when prompted. Messages addressed to your station can then notify you while the app is in the background. This option is not available on desktop or web.';

  @override
  String get tipsSatelliteTitle => 'Explore satellite mode';

  @override
  String get tipsSatelliteBody =>
      'Enable satellite support in Settings / Application to reveal the Satellite tab. Set your location in Settings / License or use GPS so pass predictions are for your station. Open Satellite to explore upcoming passes and supported radio tracking features.';

  @override
  String get tipsFccTitle => 'Look up US amateur callsigns offline';

  @override
  String get tipsFccBody =>
      'Open Callsign Lookup from the Help menu and download the FCC callsign database. You can then look up US amateur operators without an internet connection. Keep the database updated for recent license changes. Offline database downloads are available in native apps, not web browsers.';

  @override
  String get tipsGatewaysTitle => 'Find Winlink gateways offline';

  @override
  String get tipsGatewaysBody =>
      'In Settings / Winlink, download the offline Winlink gateway directory before going off-grid. In Map, enable Show Winlink Gateways to find nearby gateways and their frequencies. Select a compatible gateway to sync mail. Downloads require internet access and are not available on web.';

  @override
  String get tipsSpeechTitle => 'Turn received speech into text';

  @override
  String get tipsSpeechBody =>
      'On supported audio platforms, open Settings / Comms to configure speech-to-text. On desktop, choose and download a recognition model and select its language. Android uses its on-device recognizer. In Comms, enable speech-to-text and receive radio audio to see transcriptions. Recognition availability depends on your device; it is not supported on web or iOS.';

  @override
  String get tipsFirstMailTitle => 'Send your first Winlink email';

  @override
  String get tipsFirstMailBody =>
      'After setting up your Winlink account, open Mail and compose a short test email. Queue it for sending, then sync with a compatible Winlink gateway. You can also select a gateway on the Map and choose Sync mail. Keep messages and attachments small for faster radio transfers.';

  @override
  String get tipsWeatherTitle => 'Get a weather report using APRS';

  @override
  String get tipsWeatherBody =>
      'With your callsign and transmit permission configured, open the APRS tab\'s menu and choose Weather Report. Select a location, time and report type, then send the request to WxBot. You need an APRS path to the service, through APRS-IS or a radio gateway; replies appear as APRS messages.';

  @override
  String get tipsSmsTitle => 'Send an SMS using APRS';

  @override
  String get tipsSmsBody =>
      'Open the APRS tab\'s menu and choose APRS SMS. Enter a supported phone number and a short message. The recipient must first opt in to the gateway service using the link in the SMS dialog. An APRS path to the service is required. Supported countries and number formats are explained in the dialog.';

  @override
  String get tipsLocationTitle => 'Set your station\'s location';

  @override
  String get tipsLocationBody =>
      'In Settings / License, choose a manual location or an available GPS source. A correct location makes APRS maps, nearby gateway searches and satellite pass predictions more useful. Update a manual location when you move.';

  @override
  String get tipsContactsTitle => 'Keep useful stations in Contacts';

  @override
  String get tipsContactsBody =>
      'Use Contacts to save stations you message or connect to often. Add useful APRS stations, Winlink gateways and packet stations so you can find them again quickly instead of retyping callsigns.';

  @override
  String get tipsPacketsTitle => 'See what is happening on the air';

  @override
  String get tipsPacketsBody =>
      'Open Packets to inspect received packet traffic and decoded data. This is useful when learning APRS or troubleshooting a radio connection. Receive-only listening does not require enabling transmit.';

  @override
  String get commsOriginalSpeech => 'Original speech recognition';

  @override
  String commsSpeechDiagnostics(int queueMs, int decodeMs) {
    return 'Speech-to-text: queued audio $queueMs ms; last decode $decodeMs ms';
  }

  @override
  String get settingsCustomMapEnabled => 'Use custom map source';

  @override
  String get settingsCustomMapUrl => 'Map tile URL';

  @override
  String get settingsCustomMapAttribution => 'Attribution (optional)';

  @override
  String get settingsCustomMapHelp =>
      'Use a raster XYZ tile URL in Web Mercator (PNG, JPEG or WebP). Follow the provider\'s attribution and usage terms; download offline maps only if permitted. On web, the server must allow CORS and HTTPS pages require HTTPS tiles. Custom tiles keep their original colors in dark mode.';

  @override
  String get settingsCustomMapInvalid =>
      'Enter a valid HTTP/HTTPS raster XYZ URL containing all three coordinate placeholders shown in the example. HTTPS web pages require HTTPS tiles.';

  @override
  String get mapDownloadFailed =>
      'Map download failed. Some tiles may not be cached; check the Debug tab and try again.';

  @override
  String get appTitle => 'Handi-Talkie Commander';

  @override
  String get menuFile => 'File';

  @override
  String get menuConnect => 'Connect...';

  @override
  String get menuDisconnect => 'Disconnect';

  @override
  String get menuSettings => 'Settings...';

  @override
  String get menuExit => 'Exit';

  @override
  String get menuRadios => 'Radios';

  @override
  String get menuDualWatch => 'Dual-Watch';

  @override
  String get menuScan => 'Scan';

  @override
  String get menuRegions => 'Regions';

  @override
  String get menuFmRadio => 'FM Radio...';

  @override
  String get menuExportChannels => 'Export Channels...';

  @override
  String get menuImportChannels => 'Import Channels...';

  @override
  String get menuMacRadio => 'Radio';

  @override
  String get menuMacDisplay => 'Display';

  @override
  String get fmRadioTitle => 'FM Radio';

  @override
  String fmRadioMhz(String value) {
    return '${value}MHz';
  }

  @override
  String get fmRadioOff => 'Off';

  @override
  String get fmRadioPowerTooltip => 'Turn FM radio on or off';

  @override
  String get radioPowerTooltip => 'Turn radio on or off';

  @override
  String get radioPoweredOff => 'Radio is off';

  @override
  String get fmRadioSeekDownTooltip => 'Seek down';

  @override
  String get fmRadioStepDownTooltip => 'Tune down';

  @override
  String get fmRadioStopTooltip => 'Turn off';

  @override
  String get fmRadioStepUpTooltip => 'Tune up';

  @override
  String get fmRadioSeekUpTooltip => 'Seek up';

  @override
  String get fmRadioStationsHeader => 'Preferred Stations';

  @override
  String get fmRadioAddStationTooltip => 'Add current frequency';

  @override
  String get fmRadioNoStations => 'No preferred stations';

  @override
  String get fmRadioStationNameLabel => 'Station name';

  @override
  String get fmRadioRenameTitle => 'Station Name';

  @override
  String get fmRadioDeleteTitle => 'Delete Station';

  @override
  String fmRadioDeleteMessage(String name) {
    return 'Remove \"$name\" from your preferred stations?';
  }

  @override
  String get commonClose => 'Close';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonOk => 'OK';

  @override
  String get stationConnectErrorTitle => 'Cannot Connect';

  @override
  String get stationConnectErrorEdit => 'Edit Contact';

  @override
  String stationConnectErrorRegion(String region) {
    return 'The region \"$region\" configured for this contact could not be found on the radio. Would you like to edit the contact?';
  }

  @override
  String stationConnectErrorChannel(String channel) {
    return 'The channel \"$channel\" configured for this contact could not be found on the radio. Would you like to edit the contact?';
  }

  @override
  String get stationConnectErrorNoChannel =>
      'No channel is configured for this contact. Would you like to edit the contact?';

  @override
  String get aboutCheckForUpdates => 'Check for Updates';

  @override
  String aboutVersionAuthor(String version) {
    return 'Version $version\nYlian Saint-Hilaire, KK7VZT\nOpen Source, Apache 2.0 License';
  }

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageHint =>
      'Choose the language used by the application. \'System default\' follows your device language.';

  @override
  String get settingsThemeMode => 'Theme';

  @override
  String get settingsThemeModeHint =>
      'Choose the light or dark appearance. \'System default\' follows your device setting.';

  @override
  String get settingsThemeModeSystem => 'System default';

  @override
  String get settingsThemeModeLight => 'Light';

  @override
  String get settingsThemeModeDark => 'Dark';

  @override
  String get languageSystem => 'System default';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'French';

  @override
  String get languageSpanish => 'Spanish';

  @override
  String get languageChinese => 'Chinese';

  @override
  String get languageJapanese => 'Japanese';

  @override
  String get languageHindi => 'Hindi';

  @override
  String get languageGerman => 'German';

  @override
  String get languagePolish => 'Polish';

  @override
  String get languageItalian => 'Italian';

  @override
  String get menuAudio => 'Audio';

  @override
  String get menuAudioEnabled => 'Audio Enabled';

  @override
  String get menuSoftwareModem => 'Software Modem';

  @override
  String get menuModemDisabled => 'Disabled';

  @override
  String get menuAprsModem => 'APRS Modem';

  @override
  String get menuView => 'View';

  @override
  String get menuRadio => 'Radio';

  @override
  String get menuTabs => 'Tabs';

  @override
  String get menuTabNames => 'Tab Names';

  @override
  String get menuTabsOnRight => 'Tabs on Right';

  @override
  String get menuAllChannels => 'All Channels';

  @override
  String get menuChannelFrequency => 'Channel Frequency';

  @override
  String get menuStatusBar => 'Status Bar';

  @override
  String get menuHelp => 'Help';

  @override
  String get menuRadioInformation => 'Radio Information...';

  @override
  String get menuRadioBackup => 'Radio Backup...';

  @override
  String get menuRadioRestore => 'Radio Restore...';

  @override
  String get radioBackupUnavailable =>
      'Connect an unlocked radio with loaded channels before backing up or restoring.';

  @override
  String get radioBackupIncomplete =>
      'The backup is missing channels or radio settings.';

  @override
  String get radioBackupInvalid =>
      'The selected file is not a valid HTCommander radio backup.';

  @override
  String get radioBackupIncompatible =>
      'This backup does not match the connected radio model or its channel or settings layout.';

  @override
  String get radioBackupSaved => 'Radio backup saved.';

  @override
  String get radioBackupDownloadStarted => 'Radio backup download started.';

  @override
  String get radioBackupSaveFailed => 'Could not save the radio backup.';

  @override
  String get radioBackupOpenFailed => 'Could not open the radio backup file.';

  @override
  String radioRestoreConfirm(String radioName) {
    return 'Restore this backup to $radioName? This overwrites every channel and the included radio settings and cannot be undone. Bluetooth pairings are not changed.';
  }

  @override
  String get radioRestoreAction => 'Restore Backup';

  @override
  String get radioRestoreInterrupted =>
      'Radio restore did not finish. Some channels may already have changed.';

  @override
  String get radioRestoreSent =>
      'Restore commands sent. Check the channels and settings on the radio before using it.';

  @override
  String get radioRegionTransferFailed =>
      'Timed out waiting for the radio to load its channels.';

  @override
  String get menuGpsInformation => 'GPS Information...';

  @override
  String get menuCheckForUpdatesEllipsis => 'Check for Updates...';

  @override
  String get menuCheckForUpdates => 'Check for Updates';

  @override
  String get menuAbout => 'About...';

  @override
  String get tabComms => 'Comms';

  @override
  String get tabAudio => 'Audio';

  @override
  String get tabAprs => 'APRS';

  @override
  String get tabMap => 'Map';

  @override
  String get tabMail => 'Mail';

  @override
  String get tabTerminal => 'Terminal';

  @override
  String get tabContacts => 'Contacts';

  @override
  String get tabBbs => 'BBS';

  @override
  String get tabTorrent => 'Torrent';

  @override
  String get tabPackets => 'Packets';

  @override
  String get tabDebug => 'Debug';

  @override
  String get tabRadio => 'Radio';

  @override
  String get stateDisconnected => 'Disconnected';

  @override
  String get stateConnecting => 'Connecting...';

  @override
  String get stateConnected => 'Connected';

  @override
  String get stateUnableToConnect => 'Unable to Connect';

  @override
  String get radioCannotConnectTitle => 'Cannot Connect to Radio';

  @override
  String get radioCannotConnectBody =>
      'Move the radio closer and try again. Also make sure the radio is not already connected to another device or application. If it is, disconnect it there before reconnecting in HTCommander.';

  @override
  String get radioCannotConnectImageDescription =>
      'The radio connected icon and the disconnect button in the manufacturer\'s app';

  @override
  String get stateAccessDenied => 'Access Denied';

  @override
  String get stateSelectRadio => 'Select Radio';

  @override
  String statusBattery(int percent) {
    return 'Battery: $percent%';
  }

  @override
  String get statusCheckingBluetooth => 'Checking Bluetooth...';

  @override
  String get statusBluetoothNotAvailable => 'Bluetooth not available';

  @override
  String get statusBluetoothNotAuthorized => 'Bluetooth permission denied';

  @override
  String get statusScanningForRadios => 'Scanning for radios...';

  @override
  String get statusErrorScanning => 'Error scanning for radios';

  @override
  String get statusNoCompatibleRadios => 'No compatible radios found';

  @override
  String get statusAllRadiosConnected => 'All radios already connected';

  @override
  String statusConnectingTo(String name) {
    return 'Connecting to $name...';
  }

  @override
  String statusConnectedTo(String name) {
    return 'Connected to $name';
  }

  @override
  String statusFailedToConnect(String name) {
    return 'Failed to connect to $name';
  }

  @override
  String get statusDisconnecting => 'Disconnecting...';

  @override
  String get settingsTabLicense => 'License';

  @override
  String get settingsTabAprs => 'APRS';

  @override
  String get settingsTabComms => 'Comms';

  @override
  String get settingsTabWinlink => 'Winlink';

  @override
  String get settingsTabEchoLink => 'EchoLink';

  @override
  String get settingsTabAllStar => 'AllStarLink';

  @override
  String get settingsAllStarIntro =>
      'Connect to an AllStarLink node over the internet using IAX2.';

  @override
  String get settingsAllStarNodes => 'Saved Nodes';

  @override
  String get settingsAllStarNoNodes =>
      'No nodes configured yet. Add a node to connect to it.';

  @override
  String get settingsAllStarAddNode => 'Add Node';

  @override
  String get settingsAllStarEditNode => 'Edit Node';

  @override
  String get settingsAllStarNodeName => 'Name';

  @override
  String get settingsAllStarNodeNameHint => 'e.g. My Repeater';

  @override
  String get settingsAllStarNodeHost => 'Host';

  @override
  String get settingsAllStarNodePort => 'Port';

  @override
  String get settingsAllStarNodeUser => 'IAX Username';

  @override
  String get settingsAllStarNodeSecret => 'IAX Secret';

  @override
  String get settingsAllStarNodeNumber => 'Node Number';

  @override
  String get settingsAllStarNodeHelp =>
      'The host, IAX username and secret come from the node\'s iax.conf; the node number is the AllStarLink node you want to connect to.';

  @override
  String get settingsAllStarDeleteNode => 'Delete node';

  @override
  String settingsAllStarDeleteNodeConfirm(String name) {
    return 'Remove \"$name\" from your saved nodes?';
  }

  @override
  String get settingsAllStarAccount => 'AllStarLink Account';

  @override
  String get settingsAllStarAccountIntro =>
      'Use your AllStarLink portal account to connect to public (WT) nodes without per-node credentials.';

  @override
  String get settingsAllStarAccountForCallsign =>
      'Enter the password for your call sign\'s AllStarLink portal account.';

  @override
  String get settingsAllStarAccountPassword => 'Account Password';

  @override
  String get settingsAllStarAuthenticate => 'Authenticate';

  @override
  String get settingsAllStarReauthenticate => 'Re-authenticate';

  @override
  String settingsAllStarAccountAuthorized(String callsign) {
    return 'Authorized as $callsign';
  }

  @override
  String get settingsAllStarAccountNotAuthorized => 'Not authorized';

  @override
  String get settingsAllStarAuthSuccess => 'Authentication successful.';

  @override
  String settingsAllStarAuthFailed(String message) {
    return 'Authentication failed: $message';
  }

  @override
  String get settingsAllStarNoCallsign =>
      'Set your call sign in the Call Sign settings before authenticating.';

  @override
  String get settingsAllStarAuthMode => 'Authentication';

  @override
  String get settingsAllStarAuthModeAccount => 'Account (WT)';

  @override
  String get settingsAllStarAuthModeNode => 'Node Credentials';

  @override
  String get settingsAllStarHostTitle => 'Host a Node';

  @override
  String get settingsAllStarHostIntro =>
      'Relay audio between a radio and the AllStarLink network. Get a node number and password from allstarlink.org, then lock a radio to AllStarLink in the Comms tab.';

  @override
  String get settingsAllStarHostPassword => 'Node Password';

  @override
  String get settingsAllStarHostPort => 'IAX Port';

  @override
  String get settingsAllStarHostRegistration => 'Registration';

  @override
  String get settingsAllStarHostRegIax => 'AllStarLink (IAX)';

  @override
  String get settingsAllStarHostRegHttp => 'AllStarLink (HTTP)';

  @override
  String get settingsAllStarHostRegNone => 'None (private)';

  @override
  String get settingsAllStarHostAllowWt => 'Allow Web Transceiver connections';

  @override
  String get settingsAllStarHostAllowWtHint =>
      'Let people using the AllStarLink public Web Transceiver client connect to your node. Each caller\'s portal token is verified with AllStarLink.';

  @override
  String settingsAllStarHostNote(int port) {
    return 'Hosting requires forwarding UDP $port to this computer. As the control operator you are responsible for all audio relayed to RF.';
  }

  @override
  String get settingsTabServers => 'Servers';

  @override
  String get settingsTabMap => 'Map';

  @override
  String get settingsTabLimits => 'Limits';

  @override
  String get settingsTabApplication => 'Application';

  @override
  String get settingsAdd => 'Add';

  @override
  String get settingsRemove => 'Remove';

  @override
  String get settingsDownload => 'Download';

  @override
  String get settingsRetry => 'Retry';

  @override
  String get settingsPreview => 'Preview';

  @override
  String get settingsNone => 'None';

  @override
  String get settingsLicenseInfo =>
      'In the United States, you need an amateur radio license to transmit. Visit the ARRL website for more information on getting licensed.';

  @override
  String get settingsCallSignStationId => 'Call Sign & Station ID';

  @override
  String get settingsCallSign => 'Call Sign';

  @override
  String get settingsCallSignHint => 'e.g. W1AW';

  @override
  String get settingsStationId => 'Station ID';

  @override
  String get settingsAllowTransmit => 'Allow this application to transmit';

  @override
  String get settingsCallSignHelp =>
      'Enter a valid call sign (at least 3 characters) to enable transmit';

  @override
  String get settingsLocation => 'Location';

  @override
  String get settingsLocationInfo =>
      'Choose where your current location comes from. It is sent to the radio and used for APRS-IS and satellite tracking.';

  @override
  String get settingsLocationSourceGps => 'From GPS (radio or serial GPS)';

  @override
  String get settingsLocationSourceManual => 'Set manually';

  @override
  String get settingsLocationSourcePhone => 'Use this device\'s location';

  @override
  String get settingsLocationPhoneDenied =>
      'Location access was denied or is not available. HTCommander cannot use this device\'s location.';

  @override
  String get settingsLocationPhoneOpenSettings => 'Open Settings';

  @override
  String get settingsLocationLatitude => 'Latitude';

  @override
  String get settingsLocationLongitude => 'Longitude';

  @override
  String get settingsLocationSelectOnMap => 'Select on map…';

  @override
  String get settingsLocationNotSet =>
      'No location set. Select a location on the map.';

  @override
  String get locationPickerTitle => 'Select Location';

  @override
  String get locationPickerHint =>
      'Pan and zoom the map so the marker is on your location, then press OK.';

  @override
  String get settingsAprsIntro =>
      'Configure APRS routing paths for packet transmission.';

  @override
  String get settingsAprsRoutes => 'APRS Routes';

  @override
  String get settingsAprsIsTitle => 'Internet Gateway';

  @override
  String get settingsAprsIsIntro =>
      'Connect to the APRS-IS network to send and receive APRS packets over the internet, and gate packets between the internet and RF.';

  @override
  String get settingsAprsIsNoCallSign =>
      'Set your call sign on the License tab to enable APRS-IS.';

  @override
  String get settingsAprsIsEnable => 'Enable APRS-IS';

  @override
  String get settingsAprsIsPasscode => 'Passcode';

  @override
  String settingsAprsIsPasscodeFor(String callSign) {
    return 'Passcode for $callSign';
  }

  @override
  String get settingsAprsIsPasscodeHint => 'Enter your APRS-IS passcode';

  @override
  String get settingsAprsIsServer => 'Server';

  @override
  String get settingsAprsIsServerRegion => 'Server region';

  @override
  String get settingsAprsIsRegionWorldwide => 'Worldwide';

  @override
  String get settingsAprsIsRegionNorthAmerica => 'North America';

  @override
  String get settingsAprsIsRegionSouthAmerica => 'South America';

  @override
  String get settingsAprsIsRegionEurope => 'Europe';

  @override
  String get settingsAprsIsRegionAsia => 'Asia';

  @override
  String get settingsAprsIsRegionOceania => 'Oceania';

  @override
  String get settingsAprsIsRegionCustom => 'Custom';

  @override
  String get settingsAprsIsRange => 'Range';

  @override
  String get settingsAprsIsRangeOff => 'Messages to me only';

  @override
  String settingsAprsIsRangeMiles(int miles) {
    return '$miles miles';
  }

  @override
  String settingsAprsIsRangeKm(int km) {
    return '$km km';
  }

  @override
  String get settingsAprsIsCenter => 'Center (last GPS)';

  @override
  String get settingsAprsIsNoPosition => 'No GPS position yet';

  @override
  String get settingsAprsIsRangeHelp =>
      'Receive APRS traffic within this range of your last confirmed GPS position, obtained from a radio or serial GPS.';

  @override
  String get settingsAprsIsGateToRf => 'Gate internet messages to RF (IGate)';

  @override
  String get settingsAprsIsGateToRfHelp =>
      'Transmit messages from the internet on RF for stations heard locally within the last hour. Requires a radio with an APRS channel.';

  @override
  String get settingsAprsCloudNotifications =>
      'Push notifications (aprs.meshcentral.com)';

  @override
  String get settingsAprsCloudNotificationsHelp =>
      'Register with the aprs.meshcentral.com server to receive APRS messages addressed to your station as push notifications, even when the app is closed. Requires APRS-IS to be enabled with a valid passcode.';

  @override
  String get settingsAprsFiTitle => 'APRS.fi backfill';

  @override
  String get settingsAprsFiIntro =>
      'Provide your personal aprs.fi API key to pull in APRS messages addressed to you that were received while this app was offline. Messages are merged with the ones you already have.';

  @override
  String get settingsAprsFiApiKey => 'aprs.fi API key';

  @override
  String get settingsAprsFiApiKeyHint => 'Enter your aprs.fi API key';

  @override
  String get settingsAprsFiTestNoKey => 'Enter an API key first.';

  @override
  String get settingsAprsFiTestNoCallSign => 'Set your call sign first.';

  @override
  String get settingsAprsFiTestMessagesTitle => 'APRS.fi test messages';

  @override
  String settingsAprsFiTestSuccess(int count) {
    return 'Success, $count message(s) found.';
  }

  @override
  String get settingsEditRoute => 'Edit route';

  @override
  String get settingsEditRouteProtected => 'Built-in route cannot be edited';

  @override
  String get settingsDeleteRoute => 'Delete route';

  @override
  String get settingsDeleteRouteProtected => 'Built-in route cannot be removed';

  @override
  String get settingsMoveRouteUp => 'Move up';

  @override
  String get settingsMoveRouteDown => 'Move down';

  @override
  String get settingsCommsIntro =>
      'Configure speech recognition and text-to-speech settings.';

  @override
  String get settingsSpeechToText => 'Speech-to-Text';

  @override
  String get settingsSpeechAdvanced => 'Advanced';

  @override
  String get settingsSpeechToTextInfo =>
      'Transcribes received radio audio to text. Runs fully offline on this device.';

  @override
  String get settingsSpeechFuzzyCallsigns =>
      'Suggest known callsigns in final transcripts';

  @override
  String get settingsSpeechFuzzyCallsignsHelp =>
      'Correct likely mishearings only when one known station matches. Valid callsigns are left unchanged.';

  @override
  String get settingsSpeechReplacements => 'Transcript replacements';

  @override
  String get settingsSpeechReplacementsHelp =>
      'Enter one phrase => replacement per line, for example: cue ess ell => QSL.';

  @override
  String get settingsSpeechReplacementsInvalid =>
      'Use a different nonempty phrase on each line, followed by => and the replacement.';

  @override
  String get settingsSpeechAlerts => 'Speech alerts';

  @override
  String get settingsSpeechAlertsHelp =>
      'Notify when your callsign or a watched term appears in a final transcript while HTCommander is in the background.';

  @override
  String get settingsSpeechAlertTerms => 'Watched callsigns and keywords';

  @override
  String get settingsSpeechAlertTermsHelp =>
      'Enter one callsign or keyword per line. Your configured callsign is always included.';

  @override
  String get settingsSpeechAlertTermsInvalid =>
      'Use at most 64 terms, each no longer than 80 characters.';

  @override
  String get settingsModel => 'Model';

  @override
  String get settingsRecognitionLanguage => 'Recognition Language';

  @override
  String get settingsRecognitionLanguageHelp =>
      'Language changes take effect the next time the engine starts.';

  @override
  String get settingsStatus => 'Status';

  @override
  String settingsModelInstalled(String suffix) {
    return 'Model installed$suffix';
  }

  @override
  String settingsDownloadingModelPct(String percent) {
    return 'Downloading model… $percent%';
  }

  @override
  String get settingsDownloadingModel => 'Downloading model…';

  @override
  String settingsInstallingModelPct(String percent) {
    return 'Installing model… $percent%';
  }

  @override
  String get settingsInstallingModel => 'Installing model…';

  @override
  String get settingsModelInstallError => 'Model could not be installed.';

  @override
  String settingsModelNotDownloaded(String downloadLabel) {
    return 'Model not downloaded. $downloadLabel happens once and is cached on this device.';
  }

  @override
  String settingsBytesOf(String received, String total) {
    return '$received of $total';
  }

  @override
  String get settingsRemoveSttModelTitle => 'Remove speech-to-text model?';

  @override
  String settingsRemoveSttModelBody(String name) {
    return 'The downloaded \"$name\" model will be deleted to reclaim disk space. It will be downloaded again the next time it is used.';
  }

  @override
  String get settingsTextToSpeech => 'Text-to-Speech';

  @override
  String get settingsTextToSpeechInfo =>
      'Used when sending text in \"Speech\" mode from the Comms tab.';

  @override
  String get settingsTtsUnavailableTitle => 'Text-to-speech is unavailable';

  @override
  String get settingsVoice => 'Voice';

  @override
  String get settingsSpeechRate => 'Speech Rate';

  @override
  String get settingsPitch => 'Pitch';

  @override
  String get settingsLoadingVoices => 'Loading voices…';

  @override
  String get settingsSystemDefault => 'System Default';

  @override
  String get settingsLangAutoDetect => 'Auto-detect';

  @override
  String get settingsLangChinese => 'Chinese';

  @override
  String get settingsLangJapanese => 'Japanese';

  @override
  String get settingsLangKorean => 'Korean';

  @override
  String get settingsLangCantonese => 'Cantonese';

  @override
  String get settingsWinlinkIntro =>
      'Configure Winlink email settings for radio email.';

  @override
  String get settingsWinlinkAccount => 'Winlink Account';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsWinlinkAccountHelp =>
      'Based on your call sign from the License tab';

  @override
  String get settingsPassword => 'Password';

  @override
  String settingsPasswordFor(String account) {
    return 'Password for $account';
  }

  @override
  String get settingsUseStationIdWinlink => 'Use Station ID for Winlink';

  @override
  String get settingsWinlinkGzipCompression =>
      'Use GZIP compression with compatible stations';

  @override
  String get settingsWinlinkGzipCompressionHelp =>
      'GZIP is only used when the other station also supports it. All other stations keep using standard Winlink compression.';

  @override
  String get settingsEchoLinkIntro =>
      'Configure EchoLink to talk to other stations over the internet.';

  @override
  String get settingsEchoLinkAccount => 'EchoLink Account';

  @override
  String get settingsEchoLinkAccountHelp =>
      'Based on your call sign from the License tab';

  @override
  String get settingsEchoLinkPasswordKeepBlank =>
      'Leave blank to keep your current password.';

  @override
  String get settingsEchoLinkLocation => 'Location';

  @override
  String get settingsEchoLinkLocationHelp =>
      'Shown to other stations in the directory, such as your city and state.';

  @override
  String get settingsEchoLinkProxyTitle => 'Network Connection';

  @override
  String get settingsEchoLinkProxyHelp =>
      'Use an EchoLink proxy to connect from networks that block direct EchoLink traffic, such as mobile data behind carrier-grade NAT (CGNAT).';

  @override
  String get settingsEchoLinkProxyEnable => 'Connect through an EchoLink proxy';

  @override
  String get settingsEchoLinkProxyAuto => 'Select a public proxy automatically';

  @override
  String get settingsEchoLinkProxyAutoHelp =>
      'Picks an available public proxy for you and reconnects to another if one is busy. Turn off to enter a specific proxy below.';

  @override
  String get settingsEchoLinkProxyHost => 'Proxy host';

  @override
  String get settingsEchoLinkProxyPort => 'Port';

  @override
  String get settingsEchoLinkProxyPassword => 'Proxy password';

  @override
  String get settingsEchoLinkProxyPasswordHelp =>
      'Enter PUBLIC to use a public proxy. See www.echolink.org/proxylist.jsp for available public proxies.';

  @override
  String get settingsEchoLinkNoCallSign =>
      'Enter your call sign in the License tab to enable EchoLink.';

  @override
  String get settingsEchoLinkTestSuccess => 'Credentials are valid.';

  @override
  String get settingsEchoLinkTestBadPassword => 'Incorrect password.';

  @override
  String get settingsEchoLinkTestValidation =>
      'Your call sign is being validated by EchoLink. This can take up to a day.';

  @override
  String get settingsEchoLinkTestUnreachable =>
      'Could not reach the EchoLink directory server.';

  @override
  String get settingsEchoLinkTestInconclusive =>
      'Could not verify the credentials. See the debug log for the server reply.';

  @override
  String get settingsEchoLinkCreateAccount => 'Create a new EchoLink account';

  @override
  String get settingsEchoLinkCreateAccountHelp =>
      'Don\'t have an EchoLink account yet? Register your call sign with an email address and a new password.';

  @override
  String get settingsEchoLinkCreateAccountButton => 'Create Account';

  @override
  String get settingsEchoLinkCreateAccountTitle => 'Create EchoLink Account';

  @override
  String settingsEchoLinkCreateAccountIntro(String callsign) {
    return 'Register $callsign with EchoLink. After your account is created you must validate your call sign by providing proof of license before you can connect.';
  }

  @override
  String get settingsEchoLinkEmail => 'Email';

  @override
  String get settingsEchoLinkEmailInvalid => 'Enter a valid email address.';

  @override
  String get settingsEchoLinkNewPassword => 'New Password';

  @override
  String get settingsEchoLinkConfirmPassword => 'Confirm Password';

  @override
  String get settingsEchoLinkPasswordMismatch => 'Passwords do not match.';

  @override
  String get settingsEchoLinkCreating => 'Creating account…';

  @override
  String get settingsEchoLinkAccountCreated =>
      'Account created. Validate your call sign to activate it.';

  @override
  String get settingsEchoLinkAccountAlreadyValid =>
      'This call sign is already registered and ready to use.';

  @override
  String get settingsEchoLinkAccountExists =>
      'This call sign is already registered with a different password. Enter your existing password, or reset it on the EchoLink website.';

  @override
  String get settingsEchoLinkValidatePrompt =>
      'Your account was created. You now need to validate your call sign by providing proof of license on the EchoLink website. Open it now?';

  @override
  String get settingsEchoLinkValidateNow => 'Validate Now';

  @override
  String get settingsServersIntro => 'Configure local server settings.';

  @override
  String get settingsLocalServers => 'Local Servers';

  @override
  String get settingsEnableWebServer => 'Enable Web Server';

  @override
  String get settingsWebServerPassword => 'Web access password';

  @override
  String get settingsWebServerPasswordHint =>
      'Leave blank to keep the current password';

  @override
  String get settingsWebServerRequireAuth => 'Require authentication';

  @override
  String get settingsWebServerNoAuthWarning =>
      'Anyone who can reach the server can access HTCommander without signing in.';

  @override
  String get settingsWebServerPasswordHelp =>
      'Use HTTPS for remote access and choose a password of at least 12 characters.';

  @override
  String get settingsWebServerLocalOnly => 'Listen on this PC only';

  @override
  String get settingsWebServerLocalOnlyHelp =>
      'Use this with an HTTPS gateway running on this PC. Direct connections from other devices on the LAN will be unavailable; the local gateway can still forward requests.';

  @override
  String get settingsWebServerPasswordRequired =>
      'Set a password of at least 12 characters to enable authentication.';

  @override
  String get settingsEnableAgentApi => 'Allow test agents (automation API)';

  @override
  String agentControlActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count test agents are controlling this station',
      one: 'A test agent is controlling this station',
    );
    return '$_temp0';
  }

  @override
  String agentControlActiveRadios(int count, String radios) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count test agents are controlling this station',
      one: 'A test agent is controlling this station',
    );
    return '$_temp0 - radios: $radios';
  }

  @override
  String get agentControlStop => 'Stop & disable';

  @override
  String get settingsAgentApiToken => 'Token:';

  @override
  String get settingsAgentApiCopyToken => 'Copy token';

  @override
  String get settingsAgentApiNewToken => 'Generate a new token';

  @override
  String get settingsAgentApiTokenCopied => 'Agent token copied to clipboard';

  @override
  String get settingsAgentApiWarning =>
      'Clients with this token can read this station\'s packet capture and logs, and can lock radios, run the BBS and make XARA connections, which transmit. A banner with a Stop button is shown while an agent is connected. Share the token only with tools you trust, and never expose the web server port to the internet.';

  @override
  String get settingsPort => 'Port:';

  @override
  String get settingsEnableAgwpeServer => 'Enable local-only AGWPE server';

  @override
  String get settingsEnableSmtpServer => 'Enable local SMTP server';

  @override
  String get settingsEnablePop3Server => 'Enable local POP3 server';

  @override
  String get settingsMailServerPassword => 'Mail bridge password';

  @override
  String get settingsMailServerCopyPassword => 'Copy mail bridge password';

  @override
  String get settingsMailServerNewPassword =>
      'Generate a new mail bridge password';

  @override
  String get settingsMailServerPasswordCopied => 'Mail bridge password copied';

  @override
  String settingsMailServerNote(String account) {
    return 'Desktop only. Connect to 127.0.0.1 with security set to None. Use $account@winlink.org as the email address and username, with this bridge password (not your Winlink password). SMTP queues mail until you sync Winlink. POP3 exposes Inbox; leave messages on the server to keep them in HTCommander. Client deletions move mail to Trash.';
  }

  @override
  String get settingsMailServerInvalidSettings =>
      'Set a callsign, a bridge password of at least 12 printable ASCII characters, and ports between 1 and 65535. Enabled SMTP and POP3 servers must use different ports.';

  @override
  String get settingsEnableBbsWebServer => 'Enable HTTP BBS Server';

  @override
  String get settingsBbsWebServerNote =>
      'Serves a web terminal where anyone who can reach this port can connect to the BBS by entering a valid callsign. No password is required.';

  @override
  String get settingsHomeAssistant => 'Home Assistant';

  @override
  String get settingsHomeAssistantDescription =>
      'Expose connected radios to Home Assistant over MQTT. BSS packets and optional raw packet data are also published.';

  @override
  String get settingsEnableHomeAssistant => 'Enable Home Assistant';

  @override
  String get settingsHomeAssistantMqttUrl => 'MQTT URL';

  @override
  String get settingsHomeAssistantUsername => 'Username';

  @override
  String get settingsHomeAssistantPassword => 'Password';

  @override
  String get settingsHomeAssistantPublishPackets =>
      'Publish all packet data, including callsigns and locations';

  @override
  String get settingsHomeAssistantPublishTrackers =>
      'Create map trackers for BSS station locations';

  @override
  String get settingsHomeAssistantTestSuccess =>
      'Success: connected to broker.';

  @override
  String get settingsMapIntroGps =>
      'Configure GPS and airplane tracking data sources.';

  @override
  String get settingsMapIntroNoGps =>
      'Configure airplane tracking data sources.';

  @override
  String get settingsGpsSerialPort => 'GPS Serial Port';

  @override
  String get settingsSerialPort => 'Serial Port';

  @override
  String get settingsBaudRate => 'Baud Rate';

  @override
  String get settingsShareGpsLocation => 'Share serial GPS location';

  @override
  String get settingsShareGpsLocationHelp =>
      'Send the serial GPS position to the connected radio so it beacons your current location.';

  @override
  String get settingsAirplaneTracking => 'Airplane Tracking (dump1090)';

  @override
  String get settingsServerUrl => 'Server URL';

  @override
  String get settingsTestConnection => 'Test Connection';

  @override
  String get settingsTest => 'Test';

  @override
  String get settingsTestTesting => 'Testing...';

  @override
  String get settingsTestEmptyAddress => 'Failed: empty server address';

  @override
  String settingsTestFailedHttp(int code) {
    return 'Failed: HTTP $code';
  }

  @override
  String settingsTestSuccess(int count) {
    return 'Success, $count aircraft found.';
  }

  @override
  String get settingsTestUnexpectedJson => 'Failed: unexpected JSON format';

  @override
  String get settingsTestTimedOut => 'Failed: request timed out';

  @override
  String get settingsTestInvalidJson => 'Failed: invalid JSON response';

  @override
  String get settingsTestFailed => 'Failed';

  @override
  String get settingsRepeaterBookTokenRequired =>
      'Enter a RepeaterBook token to test.';

  @override
  String settingsRepeaterBookTokenSuccess(int count) {
    return 'The RepeaterBook token works. $count repeater(s) returned.';
  }

  @override
  String settingsRepeaterBookTokenFailure(String details) {
    return 'RepeaterBook test failed: $details';
  }

  @override
  String get settingsTestConnectionFailedTitle => 'Test Connection Failed';

  @override
  String get settingsLimitsIntro =>
      'Limit how many historical items are kept across app restarts. Set to \"Unlimited\" to keep everything.';

  @override
  String get settingsHistoryLimits => 'History Limits';

  @override
  String get chatHistory => 'Stored History';

  @override
  String get chatShowMore => 'Show more';

  @override
  String get chatReadMore => 'Read more';

  @override
  String get settingsUnlimited => 'Unlimited';

  @override
  String get settingsLimitAprsMessages => 'APRS Messages';

  @override
  String get settingsLimitPackets => 'Packets';

  @override
  String get settingsLimitSstvImages => 'SSTV Images';

  @override
  String get settingsLimitCommEvents => 'Communication Events';

  @override
  String get settingsLimitAudioRecordings => 'Audio recordings';

  @override
  String settingsRecordingStorageUsed(String size) {
    return 'Disk space used: $size';
  }

  @override
  String get settingsRecordingLimitWarning =>
      'The oldest recordings will be deleted';

  @override
  String settingsLimitCurrent(int count) {
    return 'Current: $count';
  }

  @override
  String settingsLimitItemsDeleted(int count) {
    return '$count items will be deleted';
  }

  @override
  String get settingsDeleteHistoryTitle => 'Delete History Items?';

  @override
  String settingsDeleteHistoryBody(String items) {
    return 'These limits will permanently delete the oldest:\n\n$items\n\nThis cannot be undone.';
  }

  @override
  String settingsDeleteAprsMessages(int count) {
    return '$count APRS messages';
  }

  @override
  String settingsDeletePackets(int count) {
    return '$count packets';
  }

  @override
  String settingsDeleteSstvImages(int count) {
    return '$count SSTV images';
  }

  @override
  String settingsDeleteCommEvents(int count) {
    return '$count communication events';
  }

  @override
  String get settingsAddAprsRoute => 'Add APRS Route';

  @override
  String get settingsEditAprsRoute => 'Edit APRS Route';

  @override
  String get settingsName => 'Name';

  @override
  String get settingsNameHint => 'e.g. Standard';

  @override
  String get settingsDuplicateRoute => 'A route with this name already exists.';

  @override
  String get settingsPath => 'Path';

  @override
  String get commonError => 'Error';

  @override
  String get commonConnect => 'Connect';

  @override
  String get commonDisconnect => 'Disconnect';

  @override
  String get commonRename => 'Rename';

  @override
  String get commonRemove => 'Remove';

  @override
  String connectScanError(String error) {
    return 'Failed to scan for Bluetooth devices: $error';
  }

  @override
  String get connectUnsupportedBluetoothRadio =>
      'The selected Bluetooth device is not a compatible radio. Choose another device.';

  @override
  String get connectNoRadiosTitle => 'No Radios Found';

  @override
  String get connectNoRadiosBody =>
      'No compatible radio devices were found.\n\nMake sure your radio is powered on and Bluetooth is enabled.';

  @override
  String get connectAllConnectedTitle => 'All Connected';

  @override
  String get connectAllConnectedBody =>
      'All detected radio devices are already connected.';

  @override
  String get connectBluetoothOffTitle => 'Bluetooth Not Available';

  @override
  String get connectBluetoothOffBody =>
      'Bluetooth is not available or is turned off.\n\nPlease enable Bluetooth in your device settings and try again.';

  @override
  String get connectBluetoothUnauthorizedBody =>
      'HTCommander does not have permission to use Bluetooth.\n\nOpen Settings, select HTCommander and allow Bluetooth access, then try again.';

  @override
  String get radioConnectionTitle => 'Radio Connection';

  @override
  String get radioConnectionEmpty =>
      'No compatible radios found.\nMake sure your radio is powered on and Bluetooth is enabled.';

  @override
  String get radioConnectionInternet => 'Internet';

  @override
  String get radioRenameTitle => 'Rename Radio';

  @override
  String get radioRenamePrompt => 'Enter a custom name for this radio:';

  @override
  String get radioRenameHint => 'Leave blank to use the default name';

  @override
  String get updateTitle => 'Software Update';

  @override
  String get updateChecking => 'Checking for updates...';

  @override
  String updateVersionAvailable(String version) {
    return 'Version $version is available.';
  }

  @override
  String updateFreshDownload(String version) {
    return 'Version $version requires a fresh download.';
  }

  @override
  String updateUnsupported(String version) {
    return 'This version is no longer supported. Update to $version.';
  }

  @override
  String get updateUpToDate => 'You are running the latest version.';

  @override
  String updateCheckFailed(String error) {
    return 'Update check failed: $error';
  }

  @override
  String get updateDownloading => 'Downloading update...';

  @override
  String get updateDownloaded => 'Update downloaded. Ready to install.';

  @override
  String updateDownloadFailed(String error) {
    return 'Download failed: $error';
  }

  @override
  String updateInstallFailed(String error) {
    return 'Install failed: $error';
  }

  @override
  String updateDiagnosticsLog(String path) {
    return 'If the update does not complete, see the diagnostics log:\n$path';
  }

  @override
  String get updateInstallRestart => 'Install & Restart';

  @override
  String get updateCheckAgain => 'Check Again';

  @override
  String get regionsTitle => 'Rename Regions';

  @override
  String regionsMaxChars(int count) {
    return 'Region names can be up to $count characters.';
  }

  @override
  String regionLabel(int number) {
    return 'Region $number';
  }

  @override
  String get gpsInfoTitle => 'GPS Information';

  @override
  String get gpsSectionConnection => 'Connection';

  @override
  String get gpsSectionFix => 'GPS Fix';

  @override
  String get gpsSectionPosition => 'Position';

  @override
  String get gpsSectionMotion => 'Motion';

  @override
  String get gpsSectionTime => 'Time';

  @override
  String get gpsPortStatus => 'Port Status';

  @override
  String get gpsNotConfigured => 'Not Configured';

  @override
  String get gpsOpenReceiving => 'Open — Receiving Data';

  @override
  String get gpsPermDeniedLinux =>
      'Permission denied — add your user to the \'dialout\' group (sudo usermod -aG dialout \$USER), then log out and back in.';

  @override
  String get gpsPermDenied =>
      'Permission denied — the app cannot access this port.';

  @override
  String get gpsPortError => 'Port error — could not open the serial port.';

  @override
  String get gpsFix => 'Fix';

  @override
  String get gpsFixQuality => 'Fix Quality';

  @override
  String get gpsSatellites => 'Satellites';

  @override
  String get gpsNoData => 'No Data';

  @override
  String get gpsActive => 'Active';

  @override
  String get gpsNoFix => 'No Fix';

  @override
  String get gpsQualGps => 'GPS Fix (1)';

  @override
  String get gpsQualDgps => 'DGPS Fix (2)';

  @override
  String get gpsQualInvalid => 'Invalid (0)';

  @override
  String gpsQualUnknown(int quality) {
    return '$quality (unknown)';
  }

  @override
  String get gpsLatitude => 'Latitude';

  @override
  String get gpsLatitudeDms => 'Latitude (DMS)';

  @override
  String get gpsLongitude => 'Longitude';

  @override
  String get gpsLongitudeDms => 'Longitude (DMS)';

  @override
  String get gpsAltitude => 'Altitude';

  @override
  String get gpsSpeed => 'Speed';

  @override
  String get gpsHeading => 'Heading';

  @override
  String get gpsTimeUtc => 'GPS Time (UTC)';

  @override
  String get gpsDate => 'GPS Date';

  @override
  String get gpsLastUpdate => 'Last Update';

  @override
  String get trustedDevicesTitle => 'Trusted Devices';

  @override
  String get trustedRemoveTitle => 'Remove Trusted Device';

  @override
  String trustedRemoveMessage(String name) {
    return 'Remove \"$name\" from the radio\'s trusted device list?';
  }

  @override
  String get trustedNoDevices => 'No trusted devices found.';

  @override
  String get pfConfigTitle => 'Configure Buttons';

  @override
  String get pfSaveToRadio => 'Save to Radio';

  @override
  String get pfNoRadio => 'No radio connected.';

  @override
  String get pfNoButtons => 'This radio reported no programmable buttons.';

  @override
  String get pfIntro =>
      'Choose what each programmable button does for every press type. Changes are written to the radio when you save.';

  @override
  String pfButtonLabel(int number) {
    return 'Button $number';
  }

  @override
  String get pfActionShort => 'Short press';

  @override
  String get pfActionLong => 'Long press';

  @override
  String get pfActionVeryLong => 'Very long press';

  @override
  String get pfActionVeryVeryLong => 'Very-very long press';

  @override
  String get pfActionDouble => 'Double press';

  @override
  String get pfActionTriple => 'Triple press';

  @override
  String get pfActionRepeat => 'Repeat';

  @override
  String get pfActionPressDown => 'Press down';

  @override
  String get pfActionRelease => 'Release';

  @override
  String get pfActionLongRelease => 'Long release';

  @override
  String get pfActionVeryLongRelease => 'Very long release';

  @override
  String get pfActionVeryVeryLongRelease => 'Very-very long release';

  @override
  String pfActionUnknown(int action) {
    return 'Action $action';
  }

  @override
  String get pfEffectDisabled => 'Disabled';

  @override
  String get pfEffectAlarm => 'Alarm';

  @override
  String get pfEffectAlarmAndMute => 'Alarm and Mute';

  @override
  String get pfEffectToggleOffline => 'Toggle Offline';

  @override
  String get pfEffectToggleRadioTx => 'Toggle Radio TX';

  @override
  String get pfEffectToggleTxPower => 'Toggle TX Power';

  @override
  String get pfEffectToggleFm => 'Toggle FM Radio';

  @override
  String get pfEffectPrevChannel => 'Previous Channel';

  @override
  String get pfEffectNextChannel => 'Next Channel';

  @override
  String get pfEffectTCall => 'T-Call (1750 Hz)';

  @override
  String get pfEffectPrevRegion => 'Previous Region';

  @override
  String get pfEffectNextRegion => 'Next Region';

  @override
  String get pfEffectToggleChScan => 'Toggle Channel Scan';

  @override
  String get pfEffectMainPtt => 'Main PTT';

  @override
  String get pfEffectSubPtt => 'Sub PTT';

  @override
  String get pfEffectToggleMonitor => 'Toggle Monitor';

  @override
  String get pfEffectBtPairing => 'Bluetooth Pairing';

  @override
  String get pfEffectToggleDoubleCh => 'Toggle Dual Channel';

  @override
  String get pfEffectToggleAbCh => 'Toggle A/B Channel';

  @override
  String get pfEffectSendLocation => 'Send Location';

  @override
  String get pfEffectOneClickLink => 'One-Click Link';

  @override
  String get pfEffectVolDown => 'Volume Down';

  @override
  String get pfEffectVolUp => 'Volume Up';

  @override
  String get pfEffectToggleMute => 'Toggle Mute';

  @override
  String pfEffectUnknown(int effect) {
    return 'Unknown ($effect)';
  }

  @override
  String get importChannelsTitle => 'Import Channels';

  @override
  String importChannelsTitleWith(String name) {
    return 'Import Channels — $name';
  }

  @override
  String get importIntro =>
      'Drag a channel from the left onto a radio slot, or select a channel and a slot and press the arrow. Tap the info icon for details. Channels are written to the radio only when you press OK.';

  @override
  String importOkCount(int count) {
    return 'OK ($count)';
  }

  @override
  String importImportedHeader(int count) {
    return 'Imported ($count)';
  }

  @override
  String get importNoChannels => 'No channels imported.';

  @override
  String importRadioChannelsHeader(int count) {
    return 'Radio Channels ($count)';
  }

  @override
  String get importNoRadioChannels => 'No radio channels.';

  @override
  String get importMoveTooltip => 'Move selected channel to selected slot';

  @override
  String get importCopyAllTooltip =>
      'Copy all imported channels to radio slots 1:1';

  @override
  String importChannelShort(int number) {
    return 'Ch $number';
  }

  @override
  String get importClearTooltip => 'Clear pending assignment';

  @override
  String get importChannelDetails => 'Channel details';

  @override
  String get riTitle => 'Radio Information';

  @override
  String get riNoRadioConnected => 'No radio connected';

  @override
  String get riConnectPrompt => 'Connect a radio to view its information.';

  @override
  String riRadioFallback(int id) {
    return 'Radio $id';
  }

  @override
  String get riSectionRadio => 'Radio';

  @override
  String get riSectionDeviceInfo => 'Device Information';

  @override
  String get riSectionDeviceStatus => 'Device Status';

  @override
  String get riSectionDeviceSettings => 'Device Settings';

  @override
  String get riSectionBss => 'BSS Settings';

  @override
  String get riSectionPosition => 'Position';

  @override
  String get riSectionFreqRanges => 'Frequency Ranges';

  @override
  String get riName => 'Name';

  @override
  String get riStatus => 'Status';

  @override
  String get riSettingsLabel => 'Settings';

  @override
  String get riNoData => 'No data';

  @override
  String get riNoGpsData => 'No GPS data';

  @override
  String get riNoGpsLock => 'No GPS lock';

  @override
  String get riGpsLocked => 'GPS locked';

  @override
  String get riTrue => 'True';

  @override
  String get riFalse => 'False';

  @override
  String get riPresent => 'Present';

  @override
  String get riNotPresent => 'Not-Present';

  @override
  String get riSupported => 'Supported';

  @override
  String get riNotSupported => 'Not-Supported';

  @override
  String get riCurrent => 'Current';

  @override
  String get riOff => 'Off';

  @override
  String riChannelValue(int number) {
    return 'Channel $number';
  }

  @override
  String riSeconds(int count) {
    return '$count second(s)';
  }

  @override
  String riMeters(String value) {
    return '$value meters';
  }

  @override
  String riDegrees(String value) {
    return '$value degrees';
  }

  @override
  String get riProductId => 'Product ID';

  @override
  String get riVendorId => 'Vendor ID';

  @override
  String get riDmrSupport => 'DMR Support';

  @override
  String get riGmrsSupport => 'GMRS Support';

  @override
  String get riHardwareSpeaker => 'Hardware Speaker';

  @override
  String get riHardwareVersion => 'Hardware Version';

  @override
  String get riSoftwareVersion => 'Software Version';

  @override
  String get riRegionCount => 'Region Count';

  @override
  String get riMediumPower => 'Medium Power';

  @override
  String get riChannelCount => 'Channel Count';

  @override
  String get riNoaa => 'NOAA';

  @override
  String get riWeather => 'Weather';

  @override
  String riWeatherChannel(int number) {
    return 'Weather $number';
  }

  @override
  String get riBroadcastFm => 'Broadcast FM';

  @override
  String get riRadioLabel => 'Radio';

  @override
  String get riVfo => 'VFO';

  @override
  String get riFreqRangeCount => 'Freq Range Count';

  @override
  String get riPowerOn => 'Power On';

  @override
  String get riInTx => 'In TX';

  @override
  String get riInRx => 'In RX';

  @override
  String get riDoubleChannelLabel => 'Double Channel';

  @override
  String get riScanning => 'Scanning';

  @override
  String get riCurrentChannelId => 'Current Channel ID';

  @override
  String get riGpsLockedLabel => 'GPS Locked';

  @override
  String get riHfpConnected => 'HFP Connected';

  @override
  String get riAocConnected => 'AOC Connected';

  @override
  String get riRssi => 'RSSI';

  @override
  String get riCurrentRegion => 'Current Region';

  @override
  String get riAccuracy => 'Accuracy';

  @override
  String get riReceivedTime => 'Received Time';

  @override
  String get riGpsTimeLocal => 'GPS Time Local';

  @override
  String get riGpsTimeUtcLabel => 'GPS Time UTC';

  @override
  String get tabDetach => 'Detach...';

  @override
  String get tabShow => 'Show Tab';

  @override
  String get tabCustomize => 'Customize...';

  @override
  String get menuCustomizeTabs => 'Customize Tabs...';

  @override
  String get commonSave => 'Save';

  @override
  String get radioReorder => 'Reorder...';

  @override
  String get radioReorderTitle => 'Reorder Channels';

  @override
  String get radioReorderHint =>
      'Drag the handles or use the arrows to change the channel order.';

  @override
  String get radioReorderChanged =>
      'The channel list changed. Reopen Reorder to try again.';

  @override
  String get tabCustomizeTitle => 'Customize Tabs';

  @override
  String get tabCustomizeHint =>
      'Check tabs to show them and drag the handles to reorder them. Some tabs only appear when their feature or layout is available.';

  @override
  String get tabCustomizeKeepOne => 'Keep at least one available tab visible.';

  @override
  String get tabRestoreDefaults => 'Restore Defaults';

  @override
  String get tabClear => 'Clear';

  @override
  String get tabSaveToFile => 'Save to File...';

  @override
  String get commonNoRadioConnected => 'No radio connected.';

  @override
  String errorOpeningFileDialog(String error) {
    return 'Error opening file dialog: $error';
  }

  @override
  String errorSavingFile(String error) {
    return 'Error saving file: $error';
  }

  @override
  String get debugSaveTitle => 'Save Debug Log';

  @override
  String debugLogSavedTo(String path) {
    return 'Debug log saved to $path';
  }

  @override
  String get debugShowBluetoothFrames => 'Show Bluetooth Frames';

  @override
  String get debugLoopbackMode => 'Loopback Mode';

  @override
  String get debugQueryDeviceNames => 'Query Device Names';

  @override
  String get debugRawCommand => 'Raw Command...';

  @override
  String get debugAutoScroll => 'Auto Scroll';

  @override
  String get debugFirmwareUpdate => 'Firmware Update...';

  @override
  String get debugShowBuiltInMenus => 'Show Built-in Menus';

  @override
  String get packetsCopyHex => 'Copy HEX packet';

  @override
  String get packetsHexCopied => 'HEX packet copied to clipboard';

  @override
  String get packetsCopyPackets => 'Copy Packets';

  @override
  String packetsCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count packets copied to clipboard',
      one: '1 packet copied to clipboard',
    );
    return '$_temp0';
  }

  @override
  String get packetsSaveTitle => 'Save Packet Capture';

  @override
  String get packetsSaved => 'Packet capture saved';

  @override
  String packetsSavedTo(String path) {
    return 'Packet capture saved to $path';
  }

  @override
  String get packetsShowDecode => 'Show Packet Decode';

  @override
  String get packetsEmpty => 'No packets captured';

  @override
  String get packetsColTime => 'Time';

  @override
  String get packetsColChannel => 'Channel';

  @override
  String get packetsColRadio => 'Radio';

  @override
  String get packetsColData => 'Data';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonEditEllipsis => 'Edit...';

  @override
  String get commonAddEllipsis => 'Add...';

  @override
  String get commonExportEllipsis => 'Export...';

  @override
  String get commonImportEllipsis => 'Import...';

  @override
  String get contactsTypeGeneric => 'Generic Stations';

  @override
  String get contactsTypeAprs => 'APRS Stations';

  @override
  String get contactsTypeTerminal => 'Terminal Stations';

  @override
  String get contactsTypeBbs => 'BBS Stations';

  @override
  String get contactsTypeWinlink => 'Winlink Stations';

  @override
  String get contactsTypeTorrent => 'Torrent Stations';

  @override
  String get contactsTypeAgwpe => 'AGWPE Stations';

  @override
  String get contactsTypeSms => 'SMS / Phone Contacts';

  @override
  String get contactsTypeEmail => 'Email Contacts';

  @override
  String get contactsTypeMeshCore => 'MeshCore Users';

  @override
  String get contactsExists =>
      'A station with this callsign and type already exists';

  @override
  String get contactsRemovePrompt => 'Remove selected station?';

  @override
  String get contactsNoExport => 'There are no stations to export';

  @override
  String get contactsExportTitle => 'Export Stations';

  @override
  String get contactsImportTitle => 'Import Stations';

  @override
  String contactsExported(int count) {
    return 'Exported $count stations';
  }

  @override
  String contactsImported(int count) {
    return 'Imported $count stations';
  }

  @override
  String get contactsUnableOpen => 'Unable to open address book';

  @override
  String get contactsInvalid => 'Invalid address book';

  @override
  String get contactsColCallsign => 'Callsign';

  @override
  String get contactsColId => 'ID';

  @override
  String get contactsColName => 'Name';

  @override
  String get contactsColDescription => 'Description';

  @override
  String terminalHeaderWith(String callsign) {
    return 'Terminal - $callsign';
  }

  @override
  String get terminalNoRadio => 'No available radio to connect.';

  @override
  String get terminalShowCallsign => 'Show Callsign';

  @override
  String get terminalWordWrap => 'Word Wrap';

  @override
  String get terminalWaitForConnection => 'Wait for Connection...';

  @override
  String get terminalConnectLocalBbs => 'Connect to Local BBS';

  @override
  String get terminalWaitingForConnection => 'Waiting for connection...';

  @override
  String terminalConnectedFrom(String callsign) {
    return 'Connected from $callsign';
  }

  @override
  String get terminalSend => 'Send';

  @override
  String terminalConnectedTo(String callsign) {
    return 'Connected to $callsign';
  }

  @override
  String terminalConnectingTo(String callsign) {
    return 'Connecting to $callsign...';
  }

  @override
  String get terminalInvalidCallsignDest => 'Invalid callsign/destination';

  @override
  String get terminalInvalidCallsign => 'Invalid callsign';

  @override
  String get terminalNotConnected => 'Not connected';

  @override
  String get terminalBusy => 'The terminal is already in use';

  @override
  String get terminalXaraRequiresAudio =>
      'Enable the radio audio to use XARA. XARA is not available on web or iOS.';

  @override
  String get terminalXaraNoAnswer => 'The XARA connection failed or timed out.';

  @override
  String get terminalXaraLockTimeout =>
      'Could not lock and tune the radio to the terminal channel.';

  @override
  String get terminalXaraDisconnectTimeout =>
      'The XARA disconnect timed out; the link was aborted.';

  @override
  String get terminalXaraPathInvalid =>
      'Enter up to two valid digipeater callsigns, separated by commas.';

  @override
  String terminalError(String error) {
    return 'Error: $error';
  }

  @override
  String get terminalBrotli =>
      'Received a Brotli-compressed packet (not supported)';

  @override
  String get terminalSendFile => 'Send File...';

  @override
  String get terminalSaveFileTitle => 'Save Received File';

  @override
  String get terminalCancelTransfer => 'Cancel transfer';

  @override
  String get terminalTransferInProgress =>
      'A file transfer is already in progress';

  @override
  String terminalSendingFile(String filename) {
    return 'Sending $filename...';
  }

  @override
  String terminalReceivingFile(String filename) {
    return 'Receiving $filename...';
  }

  @override
  String terminalFileSent(String filename) {
    return 'File sent: $filename';
  }

  @override
  String terminalFileReceived(String filename, int bytes) {
    return 'File received: $filename ($bytes bytes)';
  }

  @override
  String terminalFileTransferError(String message) {
    return 'File transfer error: $message';
  }

  @override
  String get audioSectionDevices => 'Devices';

  @override
  String get audioRefreshDevices => 'Refresh device list';

  @override
  String get audioOutput => 'Output';

  @override
  String get audioInput => 'Input';

  @override
  String get audioVolume => 'Volume';

  @override
  String get audioSquelch => 'Squelch';

  @override
  String get audioSectionComputer => 'Application';

  @override
  String get audioApplication => 'Volume';

  @override
  String get audioMaster => 'Master';

  @override
  String get audioMicGain => 'Mic Gain';

  @override
  String get audioMicNotAvailable =>
      'Microphone capture is not available on this platform.';

  @override
  String get audioMicNotSupported =>
      'Microphone capture is not supported here.';

  @override
  String get audioSpectRadio => 'Radio Spectrograph';

  @override
  String get audioSpectMic => 'Microphone Spectrograph';

  @override
  String get audioSpectNone => 'Spectrograph';

  @override
  String get audioSpectMenuNone => 'No Spectrograph';

  @override
  String audioSignalQuality(String protocol) {
    return '$protocol Reception Quality';
  }

  @override
  String audioSignalAnalysis(String protocol) {
    return '$protocol Signal Analysis';
  }

  @override
  String get audioDefault => 'Default';

  @override
  String get audioMute => 'Mute';

  @override
  String get audioUnmute => 'Unmute';

  @override
  String get audioEnable => 'Enable';

  @override
  String get audioDisable => 'Disable';

  @override
  String get audioNa => 'N/A';

  @override
  String get bbsCustomize => 'Customize...';

  @override
  String get bbsCustomizeTitle => 'Customize BBS';

  @override
  String get bbsCustomizeGeneral => 'General';

  @override
  String get bbsCustomizeGames => 'Games';

  @override
  String get bbsCustomizeAprs => 'APRS';

  @override
  String get bbsWelcomeMessage => 'Welcome Message';

  @override
  String get bbsWelcomeMessageHelp => 'Shown at the top of the BBS main menu.';

  @override
  String get bbsAnnouncement => 'Announcement';

  @override
  String get bbsAnnouncementEnable => 'Enable announcement';

  @override
  String get bbsAnnouncementText => 'Announcement text';

  @override
  String get bbsAnnouncementHelp =>
      'Adds a [N]ews option to the BBS menu that shows this text. Stations are told about it when they connect.';

  @override
  String get bbsCallsignLookup => 'Callsign Lookup';

  @override
  String get bbsCallsignLookupEnable => 'Enable callsign lookup';

  @override
  String get bbsCallsignLookupHelp =>
      'Stations can look up license details in the offline callsign database with C <callsign>, when a database is installed.';

  @override
  String get bbsUploads => 'Uploads';

  @override
  String get bbsMaxUploadSize => 'Maximum upload size (KB)';

  @override
  String bbsMaxUploadSizeInvalid(int max) {
    return 'Enter a size between 1 and $max KB';
  }

  @override
  String get bbsUploadsHelp =>
      'Stations upload files with YAPP over an AX.25 connection or from the web BBS.';

  @override
  String get bbsDownloads => 'Downloads';

  @override
  String get bbsDownloadsHelp =>
      'Every file in the BBS file area is offered for download. Add or delete files to choose what is offered.';

  @override
  String get bbsManageFiles => 'Manage Files...';

  @override
  String get bbsGamesEnable => 'Enable games';

  @override
  String get bbsGamesHelp =>
      'Stations list games with G, start one with G <number> and leave with QUIT.';

  @override
  String get bbsGameGuess => 'Guess the number';

  @override
  String get bbsGameHangman => 'Hangman';

  @override
  String get bbsGameMorse => 'Morse quiz';

  @override
  String get bbsGameTtt => 'Tic-tac-toe';

  @override
  String get bbsAprsMessagesEnable => 'Enable APRS messages';

  @override
  String get bbsAprsMessagesHelp =>
      'Stations can list the APRS messages heard with A, and the ones addressed to them with AM.';

  @override
  String get bbsAprsLookupEnable => 'Enable APRS station lookup';

  @override
  String get bbsAprsLookupHelp =>
      'Stations can see the last position, comment and weather heard from an APRS station with AP <callsign>.';

  @override
  String get bbsAprsHeardEnable => 'Enable list of heard APRS stations';

  @override
  String get bbsAprsHeardHelp =>
      'Stations can list the most recently heard APRS stations with AH.';

  @override
  String get bbsCustomizeWinlink => 'Winlink';

  @override
  String get bbsWinlinkGateway => 'Winlink Gateway';

  @override
  String get bbsWinlinkGatewayEnable => 'Act as a Winlink gateway';

  @override
  String get bbsWinlinkGatewayHelp =>
      'Winlink stations that connect are relayed to the Winlink CMS over the Internet using their own callsign. When off, or when the CMS cannot be reached, mail is exchanged with this station\'s local mailbox instead.';

  @override
  String get bbsCustomizeAccess => 'Access';

  @override
  String get bbsAccessMode => 'Station Access';

  @override
  String get bbsAccessOpen =>
      'Open to all stations, except those on the deny list';

  @override
  String get bbsAccessAllowListOnly => 'Only stations on the allow list';

  @override
  String get bbsAccessHelp =>
      'A callsign without an SSID (N0CALL) matches all of its SSIDs; with an SSID (N0CALL-7) it matches only that one. Applies to radio and web BBS connections. Web callsigns are not verified.';

  @override
  String get bbsAllowList => 'Allow List';

  @override
  String get bbsDenyList => 'Deny List';

  @override
  String get bbsAccessCallsign => 'Callsign';

  @override
  String get bbsAccessAdd => 'Add';

  @override
  String get bbsAccessRemove => 'Remove';

  @override
  String get bbsAccessEmpty => 'No stations';

  @override
  String get bbsAccessInvalidCallsign => 'Enter a valid callsign';

  @override
  String get bbsHeaderActive => 'BBS - Active';

  @override
  String get bbsActivate => 'Activate';

  @override
  String get bbsDeactivate => 'Deactivate';

  @override
  String get bbsViewTraffic => 'View Traffic';

  @override
  String get bbsClearTraffic => 'Clear Traffic';

  @override
  String get bbsClearStats => 'Clear Stats';

  @override
  String get bbsColCallSign => 'Call Sign';

  @override
  String get bbsColLastSeen => 'Last Seen';

  @override
  String get bbsColStats => 'Stats';

  @override
  String get bbsTraffic => 'Traffic';

  @override
  String get bbsJustNow => 'Just now';

  @override
  String get bbsFiles => 'Files';

  @override
  String get bbsFilesTitle => 'BBS Files';

  @override
  String get bbsFilesAdd => 'Add Files...';

  @override
  String get bbsFilesOpenFolder => 'Open Folder';

  @override
  String get bbsFilesEmpty =>
      'No files yet. Add files here, copy them into the folder, or let stations upload them.';

  @override
  String get bbsFilesAllowUploads =>
      'Allow stations to upload files to the BBS';

  @override
  String get bbsFilesColName => 'Name';

  @override
  String get bbsFilesColSize => 'Size';

  @override
  String get bbsFilesColUploader => 'Uploaded By';

  @override
  String get bbsFilesColDate => 'Date';

  @override
  String get bbsFilesSysop => 'Sysop';

  @override
  String bbsFilesDeleteConfirm(String name) {
    return 'Delete $name?';
  }

  @override
  String bbsFilesAddFailed(String name) {
    return 'Could not add $name.';
  }

  @override
  String get bbsAllSessions => 'All Sessions';

  @override
  String bbsAllSessionsCount(int count) {
    return 'All sessions ($count active)';
  }

  @override
  String get bbsSessionEnded => 'ended';

  @override
  String get bbsNoActiveSessions => 'No active sessions';

  @override
  String get bbsSessionPickerTooltip => 'Choose which session to follow';

  @override
  String get bbsShowSessionTraffic => 'Show Session Traffic';

  @override
  String bbsMinAgo(int n) {
    return '${n}m ago';
  }

  @override
  String bbsHoursAgo(int n) {
    return '${n}h ago';
  }

  @override
  String bbsDaysAgo(int n) {
    return '${n}d ago';
  }

  @override
  String get commonDelete => 'Delete';

  @override
  String get torrentAddFile => 'Add File';

  @override
  String get torrentShowDetails => 'Show Details';

  @override
  String get torrentFileSaved => 'File saved.';

  @override
  String get torrentFileDataUnavailable =>
      'Error saving file: file data not available';

  @override
  String get torrentUnknownError => 'Unknown error';

  @override
  String get torrentSaveTitle => 'Save Torrent File';

  @override
  String get torrentNoRadios => 'No radios connected. Connect a radio first.';

  @override
  String get torrentMultiRadio =>
      'Multi-radio torrent mode is not yet supported.';

  @override
  String get torrentDropSingle => 'Please drop a single file.';

  @override
  String get torrentDeletePrompt => 'Delete selected torrent file?';

  @override
  String get torrentPause => 'Pause';

  @override
  String get torrentShare => 'Share';

  @override
  String get torrentRequest => 'Request';

  @override
  String get torrentSaveAs => 'Save As...';

  @override
  String get torrentDropToShare => 'Drop a file to share';

  @override
  String get torrentNoFiles => 'No torrent files. Add or drop a file to share.';

  @override
  String get torrentUnknownSource => 'Unknown';

  @override
  String get torrentColFile => 'File';

  @override
  String get torrentColMode => 'Mode';

  @override
  String get torrentDetailFileName => 'File name';

  @override
  String get torrentDetailSource => 'Source';

  @override
  String get torrentDetailFileSize => 'File size';

  @override
  String torrentBytes(int count) {
    return '$count bytes';
  }

  @override
  String get torrentDetailCompression => 'Compression';

  @override
  String get torrentDetailBlocks => 'Blocks';

  @override
  String get torrentDetailsTitle => 'Torrent Details';

  @override
  String get torrentSelectPrompt => 'Select a torrent to view details';

  @override
  String get torrentModePaused => 'Paused';

  @override
  String get torrentModeSharing => 'Sharing';

  @override
  String get torrentModeRequesting => 'Requesting';

  @override
  String get torrentModeError => 'Error';

  @override
  String get torrentCompUnknown => 'Unknown';

  @override
  String get mailInbox => 'Inbox';

  @override
  String get mailOutbox => 'Outbox';

  @override
  String get mailDraft => 'Draft';

  @override
  String get mailSent => 'Sent';

  @override
  String get mailArchive => 'Archive';

  @override
  String get mailTrash => 'Trash';

  @override
  String get mailInternet => 'Internet';

  @override
  String get mailDeleteTitle => 'Delete Mail';

  @override
  String get mailMoveToTrashTitle => 'Move to Trash';

  @override
  String get mailDeletePermanent =>
      'Permanently delete the selected mail? This cannot be undone.';

  @override
  String get mailMoveToTrashPrompt => 'Move the selected mail to Trash?';

  @override
  String get mailMove => 'Move';

  @override
  String get mailMoveToMenu => 'Move To';

  @override
  String mailSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages selected',
      one: '1 message selected',
    );
    return '$_temp0';
  }

  @override
  String mailMoveToTrashPromptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Move the $count selected messages to Trash?',
      one: 'Move the selected mail to Trash?',
    );
    return '$_temp0';
  }

  @override
  String mailDeletePermanentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Permanently delete the $count selected messages? This cannot be undone.',
      one: 'Permanently delete the selected mail? This cannot be undone.',
    );
    return '$_temp0';
  }

  @override
  String mailMoveTo(String mailbox) {
    return 'Move to $mailbox';
  }

  @override
  String get mailOpen => 'Open';

  @override
  String get mailReply => 'Reply';

  @override
  String get mailReplyAll => 'Reply All';

  @override
  String get mailForward => 'Forward';

  @override
  String get mailShowPreview => 'Show Preview';

  @override
  String get mailBackup => 'Backup Mail...';

  @override
  String get mailRestore => 'Restore Mail...';

  @override
  String get mailShowTraffic => 'Show Traffic...';

  @override
  String mailBackupFailed(String error) {
    return 'Backup failed: $error';
  }

  @override
  String get mailBackupTitle => 'Backup Mail';

  @override
  String get mailBackupSuccess => 'Backup completed successfully.';

  @override
  String get mailRestoreTitle => 'Restore Mail';

  @override
  String get mailRestoreUnableOpen => 'Unable to open backup file';

  @override
  String mailRestoreFailed(String error) {
    return 'Restore failed: $error';
  }

  @override
  String get mailNew => 'New';

  @override
  String get mailNewMail => 'New Mail';

  @override
  String get mailColTime => 'Time';

  @override
  String get mailColTo => 'To';

  @override
  String get mailColFrom => 'From';

  @override
  String get mailColSubject => 'Subject';

  @override
  String get mailSelectPreview => 'Select a message to preview';

  @override
  String get commonUnknown => 'Unknown';

  @override
  String get mapOfflineMode => 'Offline Mode';

  @override
  String get mapOfflineMap => 'Offline Map';

  @override
  String get mapCacheArea => 'Cache Area...';

  @override
  String get mapCenterGps => 'Center to GPS';

  @override
  String get mapShowTracks => 'Show APRS Tracks';

  @override
  String get mapShowAprsRf => 'Show APRS-RF';

  @override
  String get mapShowMarkers => 'Show Markers';

  @override
  String get mapShowAirplanes => 'Show Airplanes';

  @override
  String get mapLargeMarkers => 'Large Markers';

  @override
  String get mapShowAprsSymbols => 'Show APRS Symbols';

  @override
  String get mapShowWinlinkGateways => 'Show Winlink Gateways';

  @override
  String get mapShowMeshCore => 'Show MeshCore Stations';

  @override
  String get meshTypeCompanion => 'Companion';

  @override
  String get meshTypeRepeater => 'Repeater';

  @override
  String get meshTypeRoom => 'Room Server';

  @override
  String get meshTypeSensor => 'Sensor';

  @override
  String get winlinkGatewayFrequencies => 'Frequencies';

  @override
  String get mapShowContactsOnly => 'Show Contacts Only';

  @override
  String get mapFilterAll => 'All';

  @override
  String get mapFilterLast30 => 'Last 30 Minutes';

  @override
  String get mapFilterLastHour => 'Last Hour';

  @override
  String get mapFilterLast6 => 'Last 6 Hours';

  @override
  String get mapFilterLast12 => 'Last 12 Hours';

  @override
  String get mapFilterLast24 => 'Last 24 Hours';

  @override
  String get mapCacheTitle => 'Cache Map Area';

  @override
  String mapCachePrompt(int count, int minZoom, int maxZoom) {
    return 'Download $count tiles for zoom levels $minZoom–$maxZoom?\n\nThis will cache the selected area for offline use.';
  }

  @override
  String get mapDownloadingTitle => 'Downloading Tiles';

  @override
  String mapTilesProgress(int done, int total) {
    return '$done / $total tiles';
  }

  @override
  String get mapDragToSelect => 'Drag to select area to cache';

  @override
  String get mapMeasureTool => 'Measure distance';

  @override
  String get mapStationMessage => 'Send Message';

  @override
  String get mapStationCenter => 'Zoom to Station';

  @override
  String get mapStationAddContact => 'Add Contact';

  @override
  String get mapStationAddWinlink => 'Add Winlink';

  @override
  String get mapStationsHere => 'Stations Here';

  @override
  String get mapWinlinkSyncMail => 'Sync mail';

  @override
  String get mapWinlinkSyncUnavailable =>
      'No free radio can reach this gateway, or a mail sync is already running';

  @override
  String get mapWinlinkChooseFrequency => 'Frequency and protocol';

  @override
  String get mapWinlinkChooseRadio => 'Radio';

  @override
  String get aprsNoChannel => 'No radio with an APRS channel is available';

  @override
  String get aprsNoLoadedChannels =>
      'No radio with loaded channels is available';

  @override
  String get aprsDetails => 'Details...';

  @override
  String get aprsShowLocation => 'Show Location...';

  @override
  String get aprsSetReceiver => 'Set as receiver';

  @override
  String get aprsCopyMessage => 'Copy Message';

  @override
  String get aprsCopyCallsign => 'Copy Callsign';

  @override
  String get callsignLookup => 'Lookup...';

  @override
  String get aprsCopyChannel => 'Copy Channel';

  @override
  String get aprsClearTitle => 'Clear APRS Messages';

  @override
  String get aprsClearPrompt =>
      'Clear all APRS messages? This also removes all APRS markers from the map. This cannot be undone.';

  @override
  String get aprsClearContactPrompt =>
      'Clear all messages with this contact? This cannot be undone.';

  @override
  String get aprsShowAll => 'Show Telemetry';

  @override
  String get aprsShowAprsIs => 'Show APRS-IS';

  @override
  String get aprsMessengerMode => 'Messenger Mode';

  @override
  String get aprsAllMessages => 'All APRS Messages';

  @override
  String get aprsAddContact => 'Add Contact...';

  @override
  String get aprsNoConversations => 'No conversations yet';

  @override
  String get aprsSelectConversation => 'Select a conversation';

  @override
  String get aprsSendSms => 'Send SMS Message...';

  @override
  String get aprsWeatherReport => 'Weather Report...';

  @override
  String get aprsBeaconSettingsMenu => 'Radio Beacon...';

  @override
  String get aprsSoftwareBeaconMenu => 'Software Beacon...';

  @override
  String get softwareBeaconTitle => 'Software Beacon';

  @override
  String get softwareBeaconIntro =>
      'The software beacon periodically transmits your APRS position or status on the \"APRS\" channel using your callsign. It is sent to the Internet (APRS-IS) when configured, and also over the selected radio when one is chosen.';

  @override
  String get softwareBeaconSymbol => 'APRS Symbol';

  @override
  String get softwareBeaconMessage => 'Message';

  @override
  String get softwareBeaconMessageHint => 'Optional status text';

  @override
  String get softwareBeaconIncludeLocation => 'Include my location';

  @override
  String get softwareBeaconRadio => 'Preferred radio';

  @override
  String get softwareBeaconInternetOnly => 'Internet only';

  @override
  String get softwareBeaconNoCallsign =>
      'Configure your callsign in Settings before using the software beacon.';

  @override
  String get softwareBeaconManual => 'Manual';

  @override
  String aprsSoftwareBeaconActive(String interval) {
    return 'Software beacon is active, interval: $interval. Click for options.';
  }

  @override
  String get aprsSoftwareBeaconManualMode =>
      'Software beacon is in manual mode. Click for options.';

  @override
  String get aprsSoftwareBeaconSendNow => 'Send Beacon Now';

  @override
  String get aprsSoftwareBeaconSent => 'Beacon sent.';

  @override
  String get aprsSoftwareBeaconNotSent =>
      'Beacon not sent. Set your callsign and include your location or a message.';

  @override
  String get aprsSoftwareBeaconNoLocation =>
      'Beacon not sent. No location fix is available yet. Set a location source (manual, device, GPS or radio GPS) or add a beacon message.';

  @override
  String get softwareBeaconSmartHint =>
      'Sends an extra beacon when you move a significant distance or change direction, between interval beacons.';

  @override
  String get aprsDigipeaterMenu => 'Digipeater...';

  @override
  String get digipeaterTitle => 'APRS Digipeater';

  @override
  String get digipeaterIntro =>
      'The digipeater re-transmits eligible APRS packets it hears on the APRS channel. While enabled, the selected radio is locked to the APRS channel.';

  @override
  String get digipeaterEnable => 'Enable digipeater';

  @override
  String get digipeaterRadio => 'Radio';

  @override
  String get digipeaterHandleWideN => 'Repeat WIDEn-N packets';

  @override
  String get digipeaterFillIn => 'Fill-in only (WIDE1-1)';

  @override
  String get digipeaterSubstituteCall => 'Insert my callsign into the path';

  @override
  String get digipeaterMaxHops => 'Max hops';

  @override
  String get digipeaterDedupSeconds => 'Dedup window (s)';

  @override
  String get digipeaterAliases => 'Custom aliases';

  @override
  String get digipeaterAliasesHint => 'e.g. RELAY, WIDE1-1';

  @override
  String get digipeaterAliasesInvalid =>
      'One or more aliases are not valid callsigns.';

  @override
  String get digipeaterNoCallsign =>
      'Configure your callsign in Settings before using the digipeater.';

  @override
  String get digipeaterNoAprsChannel =>
      'The selected radio has no APRS channel. Configure one to enable the digipeater.';

  @override
  String get aprsDropShare => 'Drop to share this channel';

  @override
  String get aprsBeaconWarning =>
      'Beaconing is enabled on the current channel which is not recommended.';

  @override
  String aprsBeaconActive(String interval) {
    return 'Radio beacon is active, interval: $interval.';
  }

  @override
  String get aprsBeaconSettings => 'Beacon Settings';

  @override
  String aprsIntervalSeconds(int count) {
    return '$count seconds';
  }

  @override
  String get aprsIntervalMinute => '1 minute';

  @override
  String aprsIntervalMinutes(int count) {
    return '$count minutes';
  }

  @override
  String get aprsMissingChannel =>
      'No \"APRS\" channel is configured on the connected radio. Add an APRS channel to send and receive APRS messages.';

  @override
  String aprsMissingRoute(String route) {
    return 'The APRS route \"$route\" for this contact no longer exists. Messages will be sent without a digipeater path until you update the contact.';
  }

  @override
  String get aprsSetup => 'Set up';

  @override
  String get aprsTypeMessage => 'Type a message...';

  @override
  String get commonYes => 'Yes';

  @override
  String get commonNo => 'No';

  @override
  String get commonSend => 'Send';

  @override
  String commonSavedTo(String path) {
    return 'Saved to $path';
  }

  @override
  String commsFailedLoadImage(String error) {
    return 'Failed to load image: $error';
  }

  @override
  String commsFailedSaveImage(String error) {
    return 'Failed to save image: $error';
  }

  @override
  String commsFailedEncodeSstv(String error) {
    return 'Failed to encode SSTV audio: $error';
  }

  @override
  String commsFailedLoadAudio(String error) {
    return 'Failed to load audio: $error';
  }

  @override
  String get commsUnsupportedWav => 'Unsupported or empty WAV file.';

  @override
  String get commsSstvWebUnavailable =>
      'SSTV image save/transmit is not available on web.';

  @override
  String get commsNoRadioVoice =>
      'No radio is connected for voice transmission.';

  @override
  String get commsSelectImageTitle => 'Select Image for SSTV';

  @override
  String get commsSelectWavTitle => 'Select WAV Audio';

  @override
  String get commsRecordingWebUnavailable =>
      'Recording playback from files is unavailable on web.';

  @override
  String get commsFileNoLongerExists => 'The file no longer exists.';

  @override
  String get commsSaveAsTitle => 'Save As';

  @override
  String get commsExportCsv => 'Save as CSV...';

  @override
  String get commsExportTxt => 'Save as TXT...';

  @override
  String get commsSearchHistory => 'Search History...';

  @override
  String get commsSearchTitle => 'Search History';

  @override
  String get commsSearchHint => 'Search text, callsigns or channels';

  @override
  String get commsSearchTypeAll => 'All types';

  @override
  String get commsSearchTypeSpeech => 'Speech';

  @override
  String get commsSearchTypeMessages => 'Text messages';

  @override
  String get commsSearchTypeMorse => 'Morse';

  @override
  String get commsSearchTypeRecordings => 'Recordings';

  @override
  String get commsSearchTypePictures => 'Pictures';

  @override
  String get commsSearchTypeOther => 'Other';

  @override
  String get commsSearchDirectionAll => 'Received and sent';

  @override
  String get commsSearchDirectionReceived => 'Received';

  @override
  String get commsSearchDirectionSent => 'Sent';

  @override
  String get commsSearchAnyDate => 'Any date';

  @override
  String get commsSearchClearDates => 'Clear dates';

  @override
  String commsSearchMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matches',
      one: '1 match',
    );
    return '$_temp0';
  }

  @override
  String commsSearchPageResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results on this page',
      one: '1 result on this page',
    );
    return '$_temp0';
  }

  @override
  String get commsSearchNoResults => 'No matching records';

  @override
  String get commsSearchSaveResults => 'Save results';

  @override
  String commsSearchExportLimited(int count) {
    return 'Only the newest $count matching records were saved.';
  }

  @override
  String get commsNoMessagesToSave => 'There are no messages to save';

  @override
  String get commsTransmitDisabledAprs =>
      'Transmit is disabled while VFO A is set to the APRS channel.';

  @override
  String get commsAprsSatelliteUseAprsTab =>
      'Tracking an APRS satellite. Use the APRS tab to transmit.';

  @override
  String get commsWaitTransmission =>
      'Please wait for the current transmission to finish.';

  @override
  String get commsConnectRadioChat =>
      'Connect a radio before sending a chat message.';

  @override
  String get commsEnableAudioMode =>
      'Enable audio (the Enable button) before sending in this mode.';

  @override
  String get commsMicNotSupported =>
      'Microphone capture is not supported on this platform.';

  @override
  String get commsConnectRadioPtt =>
      'Connect a radio before using push-to-talk.';

  @override
  String get commsEnableAudioPtt =>
      'Enable audio (the Enable button) before using push-to-talk.';

  @override
  String get commsSwitchChatShare => 'Switch to Chat mode to share a channel.';

  @override
  String get commsModePtt => 'PTT';

  @override
  String get commsModeChat => 'Chat';

  @override
  String get commsModeSpeak => 'Speak';

  @override
  String get commsModeMorse => 'Morse';

  @override
  String get morseBeaconMenu => 'Morse Beacon…';

  @override
  String get morseBeaconTitle => 'Morse Beacon';

  @override
  String get morseBeaconInterval => 'Interval (minutes)';

  @override
  String get morseBeaconClear => 'Clear channel required (seconds)';

  @override
  String morseBeaconSpeed(int wpm) {
    return 'Speed: $wpm WPM';
  }

  @override
  String get morseBeaconListen => 'Listen';

  @override
  String get morseBeaconStart => 'Start Beacon';

  @override
  String morseBeaconNext(String time) {
    return 'Next in $time';
  }

  @override
  String get morseBeaconWaiting => 'Waiting for a clear channel';

  @override
  String get morseBeaconSending => 'Sending';

  @override
  String get morseBeaconSendNow => 'Send now';

  @override
  String get morseBeaconPreviewFailed => 'Could not play the Morse preview.';

  @override
  String get morseBeaconUnavailable =>
      'Select a transmit-enabled FM channel on a connected radio with audio enabled.';

  @override
  String get morseBeaconFailed =>
      'Transmission stopped or failed. Start the beacon again to retry.';

  @override
  String get commsModeDtmf => 'DTMF';

  @override
  String get commsRecordAudio => 'Record Audio';

  @override
  String get commsSendImage => 'Send Image...';

  @override
  String get commsSendAudio => 'Send Audio...';

  @override
  String get commsPttReleaseSettings => 'PTT Release Settings...';

  @override
  String get commsClearHistory => 'Clear History';

  @override
  String get commsShowImage => 'Show Image...';

  @override
  String get commsPlayRecording => 'Play Recording...';

  @override
  String get commsSaveAsMenu => 'Save as...';

  @override
  String get commsShowLocation => 'Show Location';

  @override
  String get commsClearHistoryPrompt =>
      'Are you sure you want to clear the voice history?';

  @override
  String get commsAudioMuted => 'Audio is muted.';

  @override
  String get commsUnmute => 'Un-mute';

  @override
  String get commsDeemphasisWarning =>
      'VFO A channel de-emphasis is on and will degrade data transfers.';

  @override
  String get commsAudioRelay => 'Audio Relay';

  @override
  String get commsAudioRelayWarning =>
      'Turn on the Audio relay to record the received voice, and send the buffered recording immediately after the reception stops, to realize the echo relay function. Generally used for high-point forwarding or non-directly connected to the two places for third-party forwarding. If it is opened in a general relay station, it will cause communication confusion.';

  @override
  String get commsAudioRelayEnable => 'Enable';

  @override
  String get commsAudioRelayEnabledBanner =>
      'Audio Relay is enabled. The radio re-transmits everything it receives.';

  @override
  String get commsAudioRelayDisable => 'Disable';

  @override
  String get commsPttTransmitting => 'Transmitting';

  @override
  String get commsPttHold => 'PTT - Hold to Transmit';

  @override
  String get commsDtmfHint => 'Enter DTMF digits (0-9, *, #)...';

  @override
  String get commsChannelInfo => 'Channel Information';

  @override
  String get commsAllStarNodeTitle => 'AllStarLink Node';

  @override
  String get commsAllStarNodeStart => 'Start Node';

  @override
  String get commsAllStarNodeNotConfigured =>
      'Set your AllStarLink node number and password in Settings → AllStarLink before hosting a node.';

  @override
  String commsAllStarNodeControlOpNotice(String node) {
    return 'Host AllStarLink node $node? This radio will relay all network audio to RF. You are the control operator and are responsible for all transmissions.';
  }

  @override
  String commsAllStarNodeHosting(int count) {
    return 'Hosting AllStarLink node ($count linked)';
  }

  @override
  String get mailComposeNewTitle => 'New Message';

  @override
  String get mailComposeEditTitle => 'Edit Message';

  @override
  String get mailDiscardChanges => 'Discard changes to this message?';

  @override
  String get mailDiscardMessage => 'Discard this message?';

  @override
  String get mailDiscard => 'Discard';

  @override
  String get mailAddCc => 'Add Cc';

  @override
  String get mailCc => 'Cc';

  @override
  String get mailRemoveCc => 'Remove Cc';

  @override
  String get mailAddContact => 'Add from contacts';

  @override
  String get mailContactsTitle => 'Contacts';

  @override
  String get mailNoContacts => 'No contacts found';

  @override
  String get mailAddToContacts => 'Add to contacts';

  @override
  String get mailMessageLabel => 'Message';

  @override
  String get mailSaveDraft => 'Save Draft';

  @override
  String get mailAttachmentsLabel => 'Attachments';

  @override
  String get mailAddAttachment => 'Add Attachment';

  @override
  String get mailRemoveAttachment => 'Remove attachment';

  @override
  String get mailSaveAttachment => 'Save Attachment';

  @override
  String get mailAttachmentDropHint => 'Drag & drop files here to attach';

  @override
  String mailAttachmentReadFailed(String name) {
    return 'Failed to read file: $name';
  }

  @override
  String mailAttachmentSaved(String name) {
    return 'Saved \"$name\"';
  }

  @override
  String mailAttachmentLargeWarning(String size) {
    return 'Large attachments ($size) may take a long time to send over radio.';
  }

  @override
  String get smsTitle => 'APRS SMS';

  @override
  String get smsPhoneNumber => 'Phone Number';

  @override
  String get smsAliasLabel => 'Alias';

  @override
  String get smsOperation => 'Operation';

  @override
  String get smsOpSendPhone => 'Send a message to a phone number';

  @override
  String get smsOpSendAlias => 'Send a message to an alias';

  @override
  String get smsOpCreateAlias => 'Create an alias';

  @override
  String get smsOpRemoveAlias => 'Remove an alias';

  @override
  String get smsOpCheckMissed => 'Check for missed messages';

  @override
  String get smsOpDeleteMissed => 'Delete missed messages';

  @override
  String get smsHelpSendPhone =>
      'Enter the destination phone number and your message. Numbers use 10 digits in the US, Canada & Puerto Rico, 11 in Australia and 12 in the UK, with no leading 1.';

  @override
  String get smsHelpSendAlias =>
      'Enter an alias you created earlier and your message.';

  @override
  String get smsHelpCreateAlias =>
      'Create a short alias for a phone number so you don\'t have to type the number each time. Use a 10-digit number with no leading 1 (UK: 12 digits).';

  @override
  String get smsHelpRemoveAlias =>
      'Remove an alias you created earlier. The phone number must match the one used to create it.';

  @override
  String get smsHelpCheckMissed =>
      'Ask the gateway to resend any messages you may have missed. No other input is required.';

  @override
  String get smsHelpDeleteMissed =>
      'Delete all missed messages queued for your callsign, including every SSID. This cannot be undone.';

  @override
  String get smsIntro =>
      'You can send SMS messages to phones in the USA, Puerto Rico, Canada, Australia & UK as long as the phone number has already opted in to the service. You can opt-in at: ';

  @override
  String get locationTitle => 'Location';

  @override
  String get beaconIntro =>
      'Change how the radio will beacon information about itself including position, voltage and a custom message. Other stations around will be able to see this information.';

  @override
  String beaconRadio(String name) {
    return 'Radio: $name';
  }

  @override
  String get beaconSection => 'Beacon';

  @override
  String get beaconPacketFormat => 'Packet Format';

  @override
  String get beaconInterval => 'Beacon Interval';

  @override
  String get beaconAprsCallsign => 'APRS Callsign';

  @override
  String get beaconCallsignHint => 'Callsign - Station ID';

  @override
  String get beaconCallsignInvalid =>
      'Enter a valid callsign and station ID (e.g. W1AW-5)';

  @override
  String get beaconAprsMessage => 'APRS Message';

  @override
  String get beaconAprsPath => 'APRS Route';

  @override
  String get beaconAprsPathInvalid =>
      'Enter one or two valid stations separated by a comma (e.g. WIDE1-1,WIDE2-1)';

  @override
  String get beaconShareLocation => 'Should Share Location';

  @override
  String get beaconSendVoltage => 'Send Voltage';

  @override
  String get beaconAllowPositionCheck => 'Allow Position Check';

  @override
  String get beaconSmartBeacon => 'Smart Beaconing';

  @override
  String get beaconChannelCurrent => 'Current (Not Recommended)';

  @override
  String beaconEverySeconds(int n) {
    return 'Every $n seconds';
  }

  @override
  String beaconEveryMinutes(int n) {
    return 'Every $n minutes';
  }

  @override
  String get xaraSettingsTitle => 'XARA Settings';

  @override
  String get xaraSettingsKeyUp => 'Key-up pre-roll (ms)';

  @override
  String get xaraSettingsKeyUpHelp =>
      'Silence before each burst so the radio can key up and the remote squelch can open.';

  @override
  String get xaraSettingsLatency => 'Transmit latency (ms)';

  @override
  String get xaraSettingsLatencyHelp =>
      'Delay from handing audio to the radio until the remote station hears it. Do not include the key-up pre-roll; XARA adds it automatically. Too little latency can cause missed replies.';

  @override
  String xaraSettingsDefaultMs(int value) {
    return 'Default: $value ms. Range: 0-5000 ms.';
  }

  @override
  String get xaraSettingsTimingInvalid =>
      'Enter a whole number from 0 to 5000.';

  @override
  String get xaraSettingsLinkWarning =>
      'These settings apply to all XARA radios. Saving changed timings disconnects any active XARA links.';

  @override
  String get xaraSettingsRestoreDefaults => 'Restore Defaults';

  @override
  String get xaraSettingsSave => 'Save';

  @override
  String get data2gSettingsTitle => 'Data2G FM Settings';

  @override
  String get data2gSettingsLatencyHelp =>
      'Delay from handing audio to the radio until the remote station hears it. Do not include the key-up pre-roll; Data2G adds it automatically. Too little latency can cause missed replies.';

  @override
  String get data2gSettingsApplyNote =>
      'These settings apply to all Data2G FM radios and take effect immediately, without dropping an active link.';

  @override
  String get assConnectTerminal => 'Connect to Terminal Station';

  @override
  String get assConnectBbs => 'Connect to BBS Station';

  @override
  String get assConnectWinlink => 'Connect to Winlink Gateway';

  @override
  String get assConnectStation => 'Connect to Station';

  @override
  String get assNew => 'New…';

  @override
  String get attSelectFile => 'Select File to Share';

  @override
  String get attCompressing => 'Compressing...';

  @override
  String get attTitle => 'Add Torrent File';

  @override
  String get attSelect => 'Select...';

  @override
  String get attDescriptionOptional => 'Description (optional)';

  @override
  String get stationTitleVoice => 'Voice Station';

  @override
  String get stationTitleAprs => 'APRS Station';

  @override
  String get stationTitleTerminal => 'Terminal Station';

  @override
  String get stationTitleWinlink => 'Winlink Gateway';

  @override
  String get stationTitleGeneric => 'Station';

  @override
  String get stationTitleSms => 'SMS / Phone Contact';

  @override
  String get stationTitleEmail => 'Email Contact';

  @override
  String get stationPhoneNumber => 'Phone Number';

  @override
  String get stationEmail => 'Email Address';

  @override
  String get stationInvalidEmail => 'Invalid email address';

  @override
  String get contactAvatarCustomize => 'Customize avatar';

  @override
  String get contactAvatarChooseLogo => 'Choose Logo...';

  @override
  String get contactAvatarChooseImage => 'Choose Image...';

  @override
  String get contactAvatarPaste => 'Paste';

  @override
  String get contactAvatarReset => 'Reset to Default';

  @override
  String get contactAvatarCropTitle => 'Crop Image';

  @override
  String get contactAvatarImageError => 'Unable to load image';

  @override
  String get stationTypeOptionVoice => 'Voice / Generic Station';

  @override
  String get stationTypeLabel => 'Station Type';

  @override
  String get stationAprsRoute => 'APRS Route';

  @override
  String get stationUseAuth => 'Use message authentication';

  @override
  String get stationAuthPassword => 'Auth Password';

  @override
  String get stationPasswordRequired => 'Password required';

  @override
  String get stationTerminalProtocol => 'Terminal Protocol';

  @override
  String get stationAx25Destination => 'AX.25 Destination (e.g. CALL-1)';

  @override
  String get stationAx25Invalid => 'Invalid AX.25 address';

  @override
  String get stationAx25Path => 'Digipeater Path (e.g. RELAY-1,WIDE1-1)';

  @override
  String get stationAx25PathInvalid => 'Invalid digipeater path (max 8 hops)';

  @override
  String get stationModem => 'Modem';

  @override
  String get apdTitle => 'APRS Packet Details';

  @override
  String get apdCopyAll => 'Copy All';

  @override
  String get apdCopyValue => 'Copy Value';

  @override
  String get apdValueCopied => 'Value copied';

  @override
  String get apdAllValuesCopied => 'All values copied';

  @override
  String get apdNoDetails => 'No details available.';

  @override
  String get apdShowLocation => 'Show Location...';

  @override
  String get acfgTitle => 'Set up APRS Channel';

  @override
  String get acfgIntro =>
      'The APRS frequency changes depending on the region of the world. Use this site to find the right frequency to configure the APRS channel.';

  @override
  String get acfgConfiguration => 'APRS Configuration';

  @override
  String get acfgFrequency => 'Frequency';

  @override
  String get acfgFrequencyHint => '144.39 in North America\n144.80 in Europe';

  @override
  String get acfgChannelOverwritten =>
      'The selected channel will be overwritten';

  @override
  String get sstvSendTitle => 'Send SSTV Image';

  @override
  String sstvSendTitleNamed(String name) {
    return 'Send SSTV Image - $name';
  }

  @override
  String get sstvMode => 'Mode:';

  @override
  String get sstvDragCrop => 'Drag the photo to adjust the crop.';

  @override
  String get sstvDragText => 'Tap text to select it, or drag it to move it.';

  @override
  String get sstvAddText => 'Add text';

  @override
  String get sstvOverlayText => 'Overlay text';

  @override
  String get sstvFont => 'Font';

  @override
  String get sstvFontSans => 'Sans serif';

  @override
  String get sstvFontSerif => 'Serif';

  @override
  String get sstvFontMono => 'Monospace';

  @override
  String get sstvFontSize => 'Font size';

  @override
  String get sstvTextColor => 'Text color';

  @override
  String get sstvBackgroundColor => 'Background color';

  @override
  String get sstvBackgroundOpacity => 'Background opacity';

  @override
  String get sstvRenderFailed =>
      'Could not prepare the image. Please try again.';

  @override
  String sstvTransmitTime(String time) {
    return 'Transmit time: ~$time';
  }

  @override
  String get msgdTitle => 'Message Details';

  @override
  String get msgdFieldType => 'Type';

  @override
  String get msgdFieldDirection => 'Direction';

  @override
  String get msgdFieldTime => 'Time';

  @override
  String get msgdFieldSource => 'Source';

  @override
  String get msgdFieldReceiver => 'Receiver';

  @override
  String get msgdFieldDuration => 'Duration';

  @override
  String get msgdFieldLatitude => 'Latitude';

  @override
  String get msgdFieldLongitude => 'Longitude';

  @override
  String get msgdFieldMessage => 'Message';

  @override
  String get msgdFieldFile => 'File';

  @override
  String get msgdDirReceived => 'Received';

  @override
  String get msgdDirSent => 'Sent';

  @override
  String get msgdTypeVoice => 'Voice';

  @override
  String get msgdTypeVoiceClip => 'Voice Clip';

  @override
  String get msgdTypeRecording => 'Recording';

  @override
  String get msgdTypeSstvPicture => 'SSTV Picture';

  @override
  String get msgdTypeIdentification => 'Identification';

  @override
  String get msgdTypeChatMessage => 'Chat Message';

  @override
  String get msgdTypeAx25Packet => 'AX.25 Packet';

  @override
  String get rpbFailedToLoad => 'Failed to load recording.';

  @override
  String get ivwFailedToLoad => 'Failed to load image.';

  @override
  String get rawTitle => 'Raw Radio Command';

  @override
  String get rawCommand => 'Command';

  @override
  String get rawHexPayload => 'HEX Payload (optional)';

  @override
  String get rawResponse => 'Response';

  @override
  String get identTitle => 'PTT Release Settings';

  @override
  String get identDescription =>
      'If enabled, sends your callsign and/or location information each time you release the PTT on the channel you are transmitting on.';

  @override
  String get identCallsignHint => 'Enter Callsign - Station ID';

  @override
  String get identCallsignDisplayNote =>
      'The callsign entered here is shown on the radio\'s display.';

  @override
  String get identSendCallsign => 'Send Callsign';

  @override
  String get identSendPosition => 'Send Position';

  @override
  String get commonOn => 'On';

  @override
  String get commonOff => 'Off';

  @override
  String get commonNone => 'None';

  @override
  String chChannelNumber(int n) {
    return 'Channel $n';
  }

  @override
  String chChShort(int n) {
    return 'Ch $n';
  }

  @override
  String get chMoreSettings => 'More settings';

  @override
  String get chMore => 'More';

  @override
  String get chChannelNameHint => 'Channel name';

  @override
  String get chFrequencyMhz => 'Frequency (MHz)';

  @override
  String get chReceiveMhz => 'Receive (MHz)';

  @override
  String get chTransmitMhz => 'Transmit (MHz)';

  @override
  String get chMode => 'Mode';

  @override
  String get chPower => 'Power';

  @override
  String get chBandwidth => 'Bandwidth';

  @override
  String get chReceiveTone => 'Receive tone (CTCSS / DCS)';

  @override
  String get chTransmitTone => 'Transmit tone (CTCSS / DCS)';

  @override
  String get chDisableTransmit => 'Disable transmit';

  @override
  String get chMute => 'Mute';

  @override
  String get chScan => 'Scan';

  @override
  String get chTalkAround => 'Talk around';

  @override
  String get chDeemphasis => 'De-emphasis';

  @override
  String get chPowerHigh => 'High';

  @override
  String get chPowerMedium => 'Medium';

  @override
  String get chPowerLow => 'Low';

  @override
  String get chBandwidthWide => '25 KHz Wide';

  @override
  String get chBandwidthNarrow => '12.5 KHz Narrow';

  @override
  String get channelImportFetching => 'Fetching channel from web page…';

  @override
  String get channelImportUnsupportedSite =>
      'This web site isn\'t supported for channel import.';

  @override
  String get channelImportFetchFailed => 'Couldn\'t download the web page.';

  @override
  String get channelImportParseFailed =>
      'Couldn\'t find channel details on that page.';

  @override
  String get chClearTitle => 'Clear channel';

  @override
  String chClearConfirm(int n) {
    return 'Clear channel $n?\n\nThis removes the frequency, name and settings from this slot on the radio.';
  }

  @override
  String get cdRxFrequency => 'RX Frequency';

  @override
  String get cdTxFrequency => 'TX Frequency';

  @override
  String get cdRxModulation => 'RX Modulation';

  @override
  String get cdTxModulation => 'TX Modulation';

  @override
  String get cdRxTone => 'RX Tone';

  @override
  String get cdTxTone => 'TX Tone';

  @override
  String get cdTxDisabled => 'TX Disabled';

  @override
  String get cdTalkAround => 'Talk Around';

  @override
  String get cdEmpty => '(empty)';

  @override
  String get cdBandwidthWide => '25 kHz (Wide)';

  @override
  String get cdBandwidthNarrow => '12.5 kHz (Narrow)';

  @override
  String get gpsDetailsTitle => 'GPS Details';

  @override
  String get gpsDisabled => 'GPS Disabled';

  @override
  String get gpsLock => 'GPS Lock';

  @override
  String get gpsNoLock => 'No GPS Lock';

  @override
  String get mdbgTitle => 'Winlink Traffic';

  @override
  String get mdbgNoTraffic => 'No traffic yet.';

  @override
  String get fwTitle => 'Radio Firmware Update';

  @override
  String get fwPendingUpdatePrompt =>
      'A different firmware image is already pending on this radio. Discard that pending update and transfer the selected image instead? Keep the radio powered on and turn off Bluetooth on nearby phones during the update.';

  @override
  String get fwPendingKeep => 'Keep pending update';

  @override
  String get fwPendingReplace => 'Discard and replace';

  @override
  String get fwPendingPreserved =>
      'The pending firmware update was kept. No replacement image was transferred.';

  @override
  String get fwStatusInitial =>
      'Check online for a firmware update, or load a firmware file from disk.';

  @override
  String get fwErrNotConnected => 'Radio is not connected.';

  @override
  String get fwErrNoDeviceInfo =>
      'Radio device information is not available yet.';

  @override
  String get fwStatusChecking => 'Checking for a firmware update…';

  @override
  String get fwErrNoServerInfo =>
      'The vendor server did not return firmware information.';

  @override
  String fwUpdateAvailable(String version) {
    return 'A firmware update is available $version. Review the release notes below, then download to update.';
  }

  @override
  String fwErrCheckFailed(String error) {
    return 'Update check failed: $error';
  }

  @override
  String get fwPickTitle => 'Select Firmware File';

  @override
  String fwLoaded(String name, String size, String md5) {
    return 'Loaded $name: $size (MD5 $md5…).';
  }

  @override
  String fwErrLoadFailed(String error) {
    return 'Could not load firmware file: $error';
  }

  @override
  String get fwSaveTitle => 'Save Firmware File';

  @override
  String fwSavedTo(String path) {
    return 'Firmware saved to $path';
  }

  @override
  String fwErrSaveFailed(String error) {
    return 'Could not save firmware file: $error';
  }

  @override
  String get fwStatusDownloading => 'Downloading and assembling firmware…';

  @override
  String get fwProgressStarting => 'Starting…';

  @override
  String fwReady(String size, String md5) {
    return 'Firmware ready: $size (MD5 $md5…).';
  }

  @override
  String fwErrDownloadFailed(String error) {
    return 'Download failed: $error';
  }

  @override
  String get fwStatusWriting =>
      'Writing firmware to the radio. Do not power it off.';

  @override
  String get fwProgressTransferring => 'Transferring…';

  @override
  String fwErrTransferFailed(String error) {
    return 'Firmware transfer failed: $error';
  }

  @override
  String get fwStatusRebooting => 'Radio is rebooting. Reconnecting…';

  @override
  String get fwProgressWaitingRestart => 'Waiting for the radio to restart…';

  @override
  String fwErrReconnectFailed(String error) {
    return 'Reconnect failed after reboot: $error';
  }

  @override
  String get fwErrReconnectNull =>
      'Could not reconnect to the radio after it rebooted. The firmware was transferred but not confirmed. Reconnect manually and retry.';

  @override
  String get fwStatusFinalising => 'Finalising the update…';

  @override
  String get fwProgressConfirming => 'Confirming…';

  @override
  String fwErrConfirmFailed(String error) {
    return 'Update confirmation failed: $error';
  }

  @override
  String get fwStatusComplete =>
      'Firmware update complete! The radio is now running the new firmware.';

  @override
  String get fwProgressDownloadPatch => 'Downloading patch';

  @override
  String get fwProgressDownloadBase => 'Downloading base image';

  @override
  String get fwProgressAssemble => 'Assembling firmware';

  @override
  String fwProgressBytes(String label, String done, String total) {
    return '$label ($done / $total)';
  }

  @override
  String fwProgressTransferringBytes(String done, String total) {
    return 'Transferring ($done / $total)';
  }

  @override
  String fwCurrentFirmware(String version) {
    return 'Current firmware: $version';
  }

  @override
  String get fwErrGeneric => 'An error occurred.';

  @override
  String get fwIdleDisclosure =>
      'Checking online contacts the radio vendor\'s server (rpc.benshikj.com) and sends only your radio\'s product ID. Nothing is sent until you press Check for Update.';

  @override
  String get fwWhatsNew => 'What\'s new';

  @override
  String get fwConfirmWarning =>
      'Warning: keep the radio powered on, charged, and within Bluetooth range for the entire process. The radio will reboot partway through. Interrupting the update may require a manual recovery.';

  @override
  String get fwFromFile => 'From File…';

  @override
  String get fwCheckForUpdate => 'Check for Update';

  @override
  String get fwDownload => 'Download';

  @override
  String get fwSave => 'Save…';

  @override
  String get fwFlashNow => 'Flash Now';

  @override
  String get fwRetry => 'Retry';

  @override
  String get wxTitle => 'Request Weather Report';

  @override
  String get wxIntro => 'Request a weather report using APRS. ';

  @override
  String get wxLocation => 'Location';

  @override
  String get wxLocationHelper =>
      'US city/state or US zipcode, or coordinates 41.123/-121.334';

  @override
  String get wxTime => 'Time';

  @override
  String get wxReport => 'Report';

  @override
  String get wxToday => 'Today';

  @override
  String get wxTonight => 'Tonight';

  @override
  String get wxTomorrow => 'Tomorrow';

  @override
  String get wxTomorrowNight => 'Tomorrow night';

  @override
  String get wxMonday => 'Monday';

  @override
  String get wxMondayNight => 'Monday night';

  @override
  String get wxTuesday => 'Tuesday';

  @override
  String get wxTuesdayNight => 'Tuesday night';

  @override
  String get wxWednesday => 'Wednesday';

  @override
  String get wxWednesdayNight => 'Wednesday night';

  @override
  String get wxThursday => 'Thursday';

  @override
  String get wxThursdayNight => 'Thursday night';

  @override
  String get wxFriday => 'Friday';

  @override
  String get wxFridayNight => 'Friday night';

  @override
  String get wxSaturday => 'Saturday';

  @override
  String get wxSaturdayNight => 'Saturday night';

  @override
  String get wxSunday => 'Sunday';

  @override
  String get wxSundayNight => 'Sunday night';

  @override
  String get wxReportBrief => 'Brief, Short forecast, US only';

  @override
  String get wxReportFull => 'Full, More complete forecast, US only';

  @override
  String get wxReportCurrent => 'Current, Nearest NWS station, US only';

  @override
  String get wxReportMetar => 'METAR, ICAO station in METAR form';

  @override
  String get wxReportCwop => 'CWOP, Nearest CWOP station';

  @override
  String get cslViewCallsign => 'Look Up Callsign...';

  @override
  String get cslAddContact => 'Add as contact';

  @override
  String get cslTitle => 'Callsign Lookup';

  @override
  String cslLookingUp(String callsign) {
    return 'Looking up $callsign...';
  }

  @override
  String cslNotFound(String callsign) {
    return 'No record found for $callsign.';
  }

  @override
  String get cslNoDatabase =>
      'No callsign database is installed. Download it in Settings to enable offline lookups.';

  @override
  String get cslUnsupported =>
      'Offline callsign lookup is not available on this platform.';

  @override
  String get cslFieldCallsign => 'Callsign';

  @override
  String get cslFieldName => 'Name';

  @override
  String get cslFieldClass => 'License Class';

  @override
  String get cslFieldStatus => 'Status';

  @override
  String get cslFieldLocation => 'Location';

  @override
  String get cslFieldExpires => 'Expires';

  @override
  String get cslFieldCountry => 'Country';

  @override
  String get cslFieldContinent => 'Continent';

  @override
  String get cslFieldQualifications => 'Qualifications';

  @override
  String get cslUsDetails => 'US License Details';

  @override
  String get cslCaDetails => 'Canadian License Details';

  @override
  String get cslSourceUs => 'United States (FCC)';

  @override
  String get cslSourceCanada => 'Canada (ISED)';

  @override
  String get cslSectionTitle => 'Callsign Database';

  @override
  String get cslButtonDatabases => 'Databases';

  @override
  String get cslButtonLookup => 'Lookup';

  @override
  String get cslSectionIntro =>
      'Offline lookup of US amateur radio callsigns using data from the FCC license database.';

  @override
  String get cslNotInstalled => 'Not installed';

  @override
  String cslInstalledInfo(String version) {
    return '$version';
  }

  @override
  String get cslDownload => 'Download';

  @override
  String get cslUpdate => 'Check for Update';

  @override
  String get cslDelete => 'Delete';

  @override
  String cslDownloading(String percent) {
    return 'Downloading $percent%';
  }

  @override
  String get cslInstalling => 'Installing...';

  @override
  String get cslUpToDate => 'The callsign database is up to date.';

  @override
  String get cslUpToDateButton => 'Up to date';

  @override
  String cslDownloadFailed(String error) {
    return 'Download failed: $error';
  }

  @override
  String get cslDeleteTitle => 'Delete Callsign Database';

  @override
  String get cslDeleteMessage =>
      'Delete the downloaded callsign database? You can download it again later.';

  @override
  String get cslAutoUpdateWifi => 'Auto-update on Wi-Fi';

  @override
  String get cslAutoUpdateWifiSubtitle =>
      'Keep installed databases up to date automatically, only over Wi-Fi or wired connections to avoid mobile data charges.';

  @override
  String get settingsWinlinkGatewayDbTitle => 'Offline Gateway Directory';

  @override
  String get settingsWinlinkGatewayDbInfo =>
      'Download a small offline list of Winlink packet and XARA-FM gateways to find nearby stations, frequencies and supported modes on the map.';

  @override
  String settingsWinlinkGatewayDbInstalled(String version, int count) {
    return 'Installed: $version ($count gateways)';
  }

  @override
  String get settingsWinlinkGatewayDbNotInstalled => 'Not installed';

  @override
  String get settingsWinlinkGatewayDbDownload => 'Download';

  @override
  String get settingsWinlinkGatewayDbUpdated => 'Gateway directory updated.';

  @override
  String get settingsWinlinkGatewayDbUpToDate => 'Already up to date.';

  @override
  String settingsWinlinkGatewayDbFailed(String error) {
    return 'Download failed: $error';
  }

  @override
  String get settingsWinlinkGatewayDbAuto => 'Automatically keep updated';

  @override
  String get settingsWinlinkGatewayDbAutoSubtitle =>
      'Refresh over Wi-Fi or wired connections in the background.';

  @override
  String radioTransmitStalled(int seconds) {
    return 'The data packet has not been transmitted after $seconds seconds. The channel may be busy. This often happens when the squelch is set too low (for example 0), so the radio never sees a clear channel. Try raising the squelch level.';
  }

  @override
  String get tabMessaging => 'Messaging';

  @override
  String get meshAllMessages => 'All MeshCore Messages';

  @override
  String get meshConnectionMenu => 'MeshCore Connection...';

  @override
  String get meshConnectionTitle => 'MeshCore Connection';

  @override
  String get meshUser => 'MeshCore User';

  @override
  String get meshGroup => 'Group';

  @override
  String get meshAddGroupTitle => 'Add MeshCore Group';

  @override
  String get meshName => 'Name';

  @override
  String get meshPublicKey => 'Public key';

  @override
  String get meshPublicKeyHint => '64 hexadecimal digits';

  @override
  String get meshKnownUsers => 'Users known to the MeshCore radio';

  @override
  String get meshInvalidPublicKey => 'Enter a 64-digit hexadecimal public key.';

  @override
  String get meshInvalidName => 'Enter a name.';

  @override
  String get meshGroupType => 'Group type';

  @override
  String get meshGroupPublic => 'Public';

  @override
  String get meshGroupHashtag => 'Hashtag';

  @override
  String get meshGroupPrivate => 'Private';

  @override
  String get meshGroupPublicHelp =>
      'The well-known public channel. Anyone can read it.';

  @override
  String get meshGroupHashtagHelp =>
      'Encrypted on air, but anyone who knows or guesses the name can read it.';

  @override
  String get meshGroupPrivateHelp =>
      'Only people who have the secret key can read it. Share the key privately.';

  @override
  String get meshDefaultFloodScope => 'Device default flood scope';

  @override
  String get meshDefaultFloodScopeHelp =>
      'Set the radio\'s default flood region for broadcasts and direct-message floods. Leave blank for unscoped floods.';

  @override
  String get meshRegionNameHint => 'Region name, e.g. #pt-lisboa';

  @override
  String get meshRegionScope => 'Flood scope';

  @override
  String get meshScopeDefault => 'Use device default';

  @override
  String get meshScopeRegion => 'Region';

  @override
  String get meshScopeUnscoped => 'Unscoped';

  @override
  String get meshRegionScopeHelp =>
      'A scoped message is only delivered to repeaters and recipients that recognize this region. Use the same region name as other participants.';

  @override
  String get meshScopeNameRequired => 'Enter a region name.';

  @override
  String get meshSecret => 'Secret key';

  @override
  String get meshSecretHint => '32 hexadecimal digits';

  @override
  String get meshInvalidSecret => 'Enter a 32-digit hexadecimal secret key.';

  @override
  String get meshGenerate => 'Generate';

  @override
  String get meshScan => 'Scan';

  @override
  String get meshScanning => 'Scanning...';

  @override
  String get meshNoDevices =>
      'No MeshCore devices found. Make sure the companion radio is powered on and not connected to another phone or computer.';

  @override
  String get meshPin => 'PIN';

  @override
  String get meshPinHint =>
      'Shown on the device screen, or 123456 if it has no screen';

  @override
  String get meshPinSystemPrompt =>
      'When you connect for the first time, your system asks for the PIN shown on the MeshCore device (123456 if it has no screen).';

  @override
  String get meshBluetooth => 'Bluetooth';

  @override
  String get meshUsb => 'USB';

  @override
  String get meshWifi => 'Wi-Fi';

  @override
  String get meshSerialPort => 'Serial port';

  @override
  String get meshNoSerialPorts =>
      'No serial ports found. Connect the MeshCore device with a USB cable.';

  @override
  String get meshUsbHelp => 'Requires the MeshCore USB companion firmware.';

  @override
  String get meshHost => 'Host name or IP address';

  @override
  String get meshTcpPort => 'Port';

  @override
  String get meshInvalidHost => 'Enter a valid host name or IP address.';

  @override
  String get meshInvalidPort => 'Enter a port from 1 to 65535.';

  @override
  String get meshWifiHelp =>
      'Requires the MeshCore Wi-Fi companion firmware. The default port is 5000.';

  @override
  String get meshForgetPairing => 'Forget Pairing';

  @override
  String get meshSendAdvert => 'Send Advert';

  @override
  String get meshRefresh => 'Refresh';

  @override
  String get meshAutoConnect => 'Reconnect automatically at startup';

  @override
  String get meshStatusDisconnected => 'Disconnected';

  @override
  String get meshStatusPairing => 'Pairing...';

  @override
  String get meshStatusConnecting => 'Connecting...';

  @override
  String get meshStatusSyncing => 'Synchronizing...';

  @override
  String get meshStatusConnected => 'Connected';

  @override
  String get meshStatusError => 'Connection failed';

  @override
  String get meshDevice => 'Device';

  @override
  String get meshFirmware => 'Firmware';

  @override
  String get meshRadio => 'Radio';

  @override
  String get meshBattery => 'Battery';

  @override
  String get meshCopyPublicKey => 'Copy Public Key';

  @override
  String get meshNotConnected => 'MeshCore is not connected.';

  @override
  String get meshTypeMessage => 'Type a MeshCore message...';

  @override
  String get meshInsertEmoji => 'Insert emoji';

  @override
  String get meshEmojiSmileys => 'Smileys';

  @override
  String get meshEmojiNature => 'Nature';

  @override
  String get meshEmojiObjects => 'Objects';

  @override
  String get meshEmojiSymbols => 'Symbols';

  @override
  String meshBytesLeft(int count) {
    return '$count bytes left';
  }

  @override
  String get meshResend => 'Resend';

  @override
  String get meshRemoveGroup => 'Remove Group from Radio';

  @override
  String get meshDirect => 'Direct';

  @override
  String meshHops(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hops',
      one: '1 hop',
    );
    return '$_temp0';
  }

  @override
  String meshActionFailed(String error) {
    return 'MeshCore: $error';
  }

  @override
  String get meshErrorSelectedRadioChanged =>
      'The selected radio changed. Try again.';

  @override
  String get meshErrorInvalidChannelIndex => 'The channel index is invalid.';

  @override
  String get meshErrorNotPaired => 'The device is not paired.';

  @override
  String get meshErrorMessageNotRetryable =>
      'This message cannot be retried right now.';

  @override
  String get meshErrorHostAcceptTimeout =>
      'Timed out waiting for the host to accept the message.';

  @override
  String get meshAdvertSent => 'Advert sent.';

  @override
  String get meshPairingForgotten =>
      'Pairing removed. Enter the PIN on the next connection.';

  @override
  String get meshClearPrompt =>
      'Clear all MeshCore messages? This cannot be undone.';

  @override
  String meshRemoveGroupPrompt(String name) {
    return 'Remove the group \"$name\" from the MeshCore radio? Its message history is kept.';
  }

  @override
  String get meshDetailsTitle => 'MeshCore Message Details';

  @override
  String get meshDetailType => 'Type';

  @override
  String get meshDirectMessage => 'Direct message';

  @override
  String get meshGroupMessage => 'Group message';

  @override
  String get meshDetailConversation => 'Conversation';

  @override
  String get meshDetailFrom => 'From';

  @override
  String get meshDetailTo => 'To';

  @override
  String get meshDetailKeyPrefix => 'Key prefix';

  @override
  String get meshDetailTime => 'Time';

  @override
  String get meshDetailSenderTime => 'Sender time';

  @override
  String get meshDetailRoute => 'Route';

  @override
  String get meshDetailRegionScope => 'Region scope';

  @override
  String get meshRegionScopeUnknown => 'Unknown (matching packet not seen)';

  @override
  String get meshRegionUnscoped => 'Unscoped';

  @override
  String meshRegionScopedUnknown(String code) {
    return 'Scoped (region unknown; tag $code)';
  }

  @override
  String get meshDetailDelivery => 'Delivery';

  @override
  String get meshDetailLength => 'Length';

  @override
  String meshDetailBytes(int count) {
    return '$count bytes';
  }

  @override
  String get meshDetailMessage => 'Message';

  @override
  String get meshUnverified => 'unverified';

  @override
  String get meshDeliveryPending => 'Pending';

  @override
  String get meshDeliverySent => 'Sent';

  @override
  String get meshDeliveryDelivered => 'Delivered';

  @override
  String get meshDeliveryFailed => 'Failed';

  @override
  String get meshDeliveryReceived => 'Received';

  @override
  String get vfoDialogTitle => 'Frequency Mode';

  @override
  String get vfoDialogChannelMode => 'Channel Mode';

  @override
  String get vfoDialogFrequency => 'Frequency (MHz)';

  @override
  String get vfoDialogModulation => 'Modulation';

  @override
  String get vfoDialogBandwidth => 'Bandwidth';

  @override
  String get vfoDialogStep => 'Step';

  @override
  String vfoDialogAllowed(String ranges) {
    return 'Allowed: $ranges';
  }

  @override
  String get vfoDialogOutOfRange => 'Outside the radio\'s allowed range';

  @override
  String get vfoDialogTune => 'Tune';

  @override
  String get vfoDialogExit => 'Exit Frequency Mode';

  @override
  String get vfoDialogStepDown => 'Step down';

  @override
  String get vfoDialogStepUp => 'Step up';

  @override
  String get vfoDialogSavedHeader => 'Saved Frequencies';

  @override
  String get vfoDialogSaveTooltip => 'Save current frequency';

  @override
  String get vfoDialogNoSaved => 'No saved frequencies';

  @override
  String get vfoDialogNameTitle => 'Frequency Name';

  @override
  String get rpbSearchProgress => 'Searching RepeaterBook…';

  @override
  String rpbSearchFailed(String details) {
    return 'RepeaterBook search failed: $details';
  }

  @override
  String get rpbNoResults => 'No open, on-air repeaters found for that search.';

  @override
  String get rpbSearchButton => 'Search';

  @override
  String get rpbChooseArea => 'Tap Search to choose an area.';

  @override
  String get rpbSearchListHint => 'Search to list repeaters.';

  @override
  String get rpbSearchMapHint => 'Search to see stations on the map.';

  @override
  String get rpbToggleMap => 'Show stations on map';

  @override
  String get rpbToggleList => 'Show channel imports';

  @override
  String get rpbCourtesy => 'Data courtesy of RepeaterBook.com';

  @override
  String rpbWriteCount(int count) {
    return 'Write to radio ($count)';
  }

  @override
  String get rpbConnectRadioHelp => 'Connect a radio to program channels.';

  @override
  String rpbResultsHeader(int count) {
    return 'RepeaterBook ($count)';
  }

  @override
  String get rpbAssign => 'Assign selected repeater to selected slot';

  @override
  String get rpbSearchTitle => 'Search RepeaterBook';

  @override
  String get rpbCountry => 'Country';

  @override
  String get rpbCountryName => 'Country name';

  @override
  String get rpbCountryExample => 'e.g. Switzerland';

  @override
  String get rpbStateProvince => 'State / Province';

  @override
  String get rpbStateExample => 'e.g. Virginia or VA';

  @override
  String get rpbCityOptional => 'City (optional)';

  @override
  String get rpbEnterCountry => 'Enter a country.';

  @override
  String get rpbEnterStateOrCity => 'Enter a state/province, or a city.';

  @override
  String get rpbOtherCountry => 'Other';

  @override
  String get rpbRepeater => 'Repeater';

  @override
  String get rpbDragToRadioChannel =>
      'Drag a repeater onto a radio channel to stage it.';

  @override
  String get vfoDialogNameLabel => 'Name';

  @override
  String get vfoDialogDeleteTitle => 'Delete Frequency';

  @override
  String vfoDialogDeleteMessage(String name) {
    return 'Remove \"$name\" from your saved frequencies?';
  }

  @override
  String get vfoDialogWide => 'Wide';

  @override
  String get vfoDialogNarrow => 'Narrow';

  @override
  String get webBbsUpload => 'Upload File';

  @override
  String get webBbsFontSize => 'Font size';

  @override
  String get webBbsFontSmall => 'S';

  @override
  String get webBbsFontMedium => 'M';

  @override
  String get webBbsFontLarge => 'L';

  @override
  String get webBbsCommand => 'Type a command and press Enter';

  @override
  String get webBbsLogin => 'Connect to BBS';

  @override
  String get webBbsUseLight => 'Switch to light theme';

  @override
  String get webBbsUseDark => 'Switch to dark theme';

  @override
  String get webBbsInvalidCallsign =>
      'Enter a valid callsign, e.g. W1AW or VE2ABC-7';

  @override
  String webBbsConnected(String callsign) {
    return 'Connected as $callsign';
  }

  @override
  String webBbsBytes(String size) {
    return '$size bytes';
  }

  @override
  String webBbsTooLarge(String file, String size, String limit) {
    return 'File $file is too large ($size, limit $limit)';
  }

  @override
  String webBbsUploading(String file, String size) {
    return 'Uploading $file ($size)...';
  }

  @override
  String webBbsUploadHttpError(String status) {
    return 'Upload failed (HTTP $status)';
  }

  @override
  String get webBbsUploadFailed => 'Upload failed';

  @override
  String get webBbsConfirmClear => 'Clear all text from the terminal?';

  @override
  String get webLoginTitle => 'HTCommander Remote Access';

  @override
  String get webLoginPrompt =>
      'Enter the web access password configured in Settings.';

  @override
  String get webLoginSubmit => 'Log in';

  @override
  String get webLoginHttpsOnly =>
      'Use the HTTPS address to log in. This connection is not encrypted.';

  @override
  String get webLoginBusy => 'The login service is busy. Try again later.';

  @override
  String get webLoginRateLimited => 'Too many login attempts. Try again later.';

  @override
  String get webLoginWrongPassword => 'Incorrect password. Try again.';

  @override
  String get webLoginSessionsFull =>
      'The remote session limit has been reached. Try again later.';

  @override
  String get rpbErrorMissingToken =>
      'Enter a RepeaterBook API token in Settings.';

  @override
  String get rpbErrorTimeout =>
      'The RepeaterBook request timed out. Check your connection and try again.';

  @override
  String get rpbErrorTooLarge =>
      'The RepeaterBook response was too large. Try a narrower search.';

  @override
  String get rpbErrorNetwork => 'Could not connect to RepeaterBook.';

  @override
  String get rpbErrorRateLimited =>
      'Too many RepeaterBook requests. Try again later.';

  @override
  String get rpbErrorTokenRejected =>
      'RepeaterBook rejected the API token. Check Settings.';

  @override
  String rpbErrorHttp(int code) {
    return 'RepeaterBook returned HTTP $code.';
  }

  @override
  String get rpbErrorInvalidResponse =>
      'Could not read the RepeaterBook response.';

  @override
  String winlinkErrorMissingChannel(String channel) {
    return 'Winlink channel \"$channel\" is not available on the radio.';
  }

  @override
  String get winlinkErrorInvalidCallsign =>
      'The callsign is invalid for this AX.25 session.';

  @override
  String get winlinkErrorRadioDisconnected =>
      'The radio disconnected. The Winlink session has ended.';

  @override
  String winlinkErrorTcpSend(String details) {
    return 'TCP send failed: $details';
  }

  @override
  String winlinkErrorTcpConnect(String details) {
    return 'TCP connection failed: $details';
  }

  @override
  String winlinkErrorTcpReceive(String details) {
    return 'TCP receive failed: $details';
  }

  @override
  String winlinkErrorSession(String details) {
    return 'Winlink session error: $details';
  }

  @override
  String get winlinkErrorServerClosed =>
      'The server repeatedly closed the connection before the Winlink session started. Try again later.';

  @override
  String get winlinkErrorMailTooLarge =>
      'The received Winlink email exceeds the size limit.';

  @override
  String get winlinkErrorChecksum =>
      'Winlink email checksum verification failed.';

  @override
  String get winlinkErrorMailDecode => 'Could not decode the Winlink email.';

  @override
  String get meshErrorSaveConversation =>
      'Could not save the conversation display state.';

  @override
  String get meshErrorRemoveGroup => 'The radio did not remove the group.';

  @override
  String get meshErrorPathFirmware =>
      'Multi-byte paths require firmware version 10 or later.';

  @override
  String get meshErrorContactMissing => 'The contact is missing or ambiguous.';

  @override
  String meshErrorSaveMessage(String details) {
    return 'Could not save the message: $details';
  }

  @override
  String get tabTimeline => 'Timeline';

  @override
  String get timelineRowConversations => 'Conversations';

  @override
  String get timelineRowTelemetry => 'Telemetry';

  @override
  String get timelineRowDirectMessages => 'Direct messages';

  @override
  String get timelineRowUnknownChannel => 'No channel';

  @override
  String get timelineZoomIn => 'Zoom in';

  @override
  String get timelineZoomOut => 'Zoom out';

  @override
  String get timelineNow => 'Now';

  @override
  String get timelineFitAll => 'Show all history';

  @override
  String get timelineRefresh => 'Refresh';

  @override
  String get timelineExpandAll => 'Expand all';

  @override
  String get timelineCollapseAll => 'Collapse all';

  @override
  String get timelineUnavailable =>
      'The timeline needs the activity database, which is not available here.';

  @override
  String get timelineLoading => 'Indexing your activity history…';

  @override
  String get timelineEmpty =>
      'No activity recorded yet. Comms, APRS and MeshCore traffic will appear here as it is received.';

  @override
  String get timelineNoTracks =>
      'All tracks are hidden. Use the menu to show a track.';

  @override
  String timelineEventCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '1 event',
    );
    return '$_temp0';
  }

  @override
  String get timelinePlay => 'Play';

  @override
  String get timelinePause => 'Pause';

  @override
  String get timelineRecordingMissing =>
      'The recording file is no longer available.';

  @override
  String get timelineViewPicture => 'View picture';

  @override
  String get timelineSent => 'Sent';

  @override
  String get timelineReceived => 'Received';

  @override
  String get timelineZoomToEvent => 'Zoom to event';

  @override
  String get timelineFrom => 'From';

  @override
  String get timelineTo => 'To';

  @override
  String get timelineChannel => 'Channel';

  @override
  String get timelineDuration => 'Duration';

  @override
  String get timelineKindMessage => 'Message';

  @override
  String get timelineKindBulletin => 'Bulletin';

  @override
  String get timelineKindAnnouncement => 'Announcement';

  @override
  String get timelineKindTelemetry => 'Telemetry';

  @override
  String get timelineKindGroup => 'Channel message';

  @override
  String get timelineKindDirect => 'Direct message';

  @override
  String timelineShowTrack(String track) {
    return 'Show all $track events';
  }

  @override
  String timelineError(String details) {
    return 'Could not load the timeline: $details';
  }
}
