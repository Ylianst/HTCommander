// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get sdrFeature => 'SDR (RTL-SDR)';

  @override
  String get sdrHost => 'rtl_tcp-Host';

  @override
  String get sdrPort => 'TCP-Port';

  @override
  String get sdrTrustedNetwork =>
      'rtl_tcp ist weder authentifiziert noch verschlüsselt. Verwenden Sie localhost oder ein vertrauenswürdiges LAN.';

  @override
  String sdrConnectionError(String details) {
    return 'SDR-Verbindungsfehler: $details';
  }

  @override
  String get sdrZoomIn => 'Vergrößern';

  @override
  String get sdrZoomOut => 'Verkleinern';

  @override
  String get sdrReconnectOnStartup => 'Beim Start erneut verbinden';

  @override
  String get sdrInvalidValue => 'Geben Sie einen gültigen Wert ein.';

  @override
  String get sdrSettings => 'SDR-Einstellungen';

  @override
  String get sdrVfoTracking => 'SDR-Mittenfrequenz folgen';

  @override
  String get sdrShowChannel => 'Im SDR anzeigen';

  @override
  String get sdrFrequencyCorrection => 'Korrektur (PPM)';

  @override
  String get sdrManualGain => 'Manuelle Tunerverstärkung';

  @override
  String get sdrGain => 'Verstärkung (dB)';

  @override
  String get sdrDigitalAgc => 'Digitale AGC';

  @override
  String get sdrApply => 'Anwenden';

  @override
  String get sdrWaitingForIq => 'Warte auf IQ-Daten...';

  @override
  String get sdrSetVfoA => 'VFO A setzen';

  @override
  String get sdrSetVfoB => 'VFO B setzen';

  @override
  String get sdrWaterfallHint =>
      'Verbinden Sie einen RTL-SDR-Stick oder einen rtl_tcp-Server, um das Wasserfalldiagramm zu starten.';

  @override
  String get sdrSourceUsb => 'USB-Stick';

  @override
  String get sdrSourceNetwork => 'rtl_tcp-Server';

  @override
  String get sdrUsbDevice => 'Stick';

  @override
  String get sdrUsbRefresh => 'Aktualisieren';

  @override
  String get sdrUsbNoDevices =>
      'Kein RTL-SDR-Stick gefunden. Stecken Sie ihn ein und w?hlen Sie Aktualisieren.';

  @override
  String get sdrUsbNeedsDriverWindows =>
      'Windows ben?tigt f?r diesen Stick den WinUSB-Treiber. F?hren Sie Zadig einmal aus, w?hlen Sie \"Bulk-In, Interface (Interface 0)\", dann WinUSB und Replace Driver.';

  @override
  String get sdrUsbDownloadZadig => 'Zadig herunterladen';

  @override
  String get sdrUsbNeedsPermission =>
      'Keine Berechtigung zum ?ffnen des Sticks. Installieren Sie das HTCommander-deb- oder -rpm-Paket (oder f?gen Sie eine udev-Regel f?r die USB-ID 0bda:2838 hinzu) und stecken Sie den Stick neu ein.';

  @override
  String get sdrUsbBusy =>
      'Der Stick wird von einer anderen Anwendung verwendet.';

  @override
  String get sdrUsbDisconnected => 'Der Stick wurde getrennt.';

  @override
  String get sdrOpenInSeparateWindow =>
      'Das SDR ist in einem separaten Fenster ge?ffnet.';

  @override
  String get sdrFmChannels => 'FM-Kanäle';

  @override
  String get sdrFmNoChannels => 'Keine gespeicherten FM-Kanäle.';

  @override
  String get sdrFmAdd => 'FM-Kanal hinzufügen';

  @override
  String get sdrFmEdit => 'FM-Kanal bearbeiten';

  @override
  String get sdrFmSave => 'Speichern';

  @override
  String get sdrFmSaveError =>
      'Die FM-Kanäle konnten nicht gespeichert werden.';

  @override
  String get sdrFmEnabled => 'Kanal aktivieren';

  @override
  String get sdrFmMonitor => 'Sprache mithören';

  @override
  String get sdrFmStopMonitor => 'Mithören beenden';

  @override
  String get sdrFmNameRequired => 'Geben Sie einen Kanalnamen ein.';

  @override
  String get sdrFmReservedName =>
      'APRS ist reserviert und kann nicht als Comms-Kanalname verwendet werden.';

  @override
  String get sdrFmUsage => 'Verwendung';

  @override
  String get sdrFmNarrow => 'Schmalband-FM';

  @override
  String get sdrFmWide => 'Breitband-FM';

  @override
  String get sdrFmAfsk1200 => 'Comms (AFSK 1200)';

  @override
  String get sdrFmPsk2400 => 'Comms (PSK 2400)';

  @override
  String get sdrFmOutOfRange => 'Außerhalb des Empfangsbereichs';

  @override
  String get sdrFmCapacity => 'Limit aktiver Kanäle erreicht';

  @override
  String get sdrFmSquelched => 'Rauschsperre geschlossen';

  @override
  String get sdrFmListening => 'Empfang aktiv';

  @override
  String get meshBlocked => 'Blockiert';

  @override
  String get meshBlockStation => 'Station blockieren';

  @override
  String get meshUnblockStation => 'Station entsperren';

  @override
  String get meshNoBlockedStations => 'Keine blockierten Stationen';

  @override
  String get meshUserShort => 'Benutzer';

  @override
  String get meshReply => 'Antworten';

  @override
  String get meshReact => 'Reagieren';

  @override
  String get meshReplyConversationChanged =>
      'Der Chat wurde gewechselt. Öffnen Sie das Nachrichtenmenü im aktuellen Chat, um zu antworten.';

  @override
  String get meshHideChat => 'Chat ausblenden';

  @override
  String get meshHideChatPrompt =>
      'Diesen Chat aus der Liste ausblenden? Kontakt und Nachrichtenverlauf bleiben erhalten. Neue eingehende Nachrichten zeigen ihn wieder an.';

  @override
  String get meshRetries => 'Wiederholungsversuche';

  @override
  String get meshHeardRepeats => 'Gehörte Weiterleitungen';

  @override
  String get meshInvalidValue => 'Geben Sie einen gültigen Wert ein.';

  @override
  String get meshRadioTools => 'Funkgerätwerkzeuge';

  @override
  String get meshRouting => 'Routing';

  @override
  String get meshAutoRoute => 'Automatisch (gelernte Route, dann Flood)';

  @override
  String get meshFloodRoute => 'Flood';

  @override
  String get meshDirectRoute => 'Direkt (keine Hops)';

  @override
  String get meshManualRoute => 'Manueller Pfad';

  @override
  String get meshPathHex => 'Hop-Hashes (Hex)';

  @override
  String get meshHashWidth => 'Bytes pro Hop';

  @override
  String get meshRouteHistory => 'Letzte Pfade';

  @override
  String get meshStats => 'Statistik';

  @override
  String get meshTelemetry => 'Telemetrie';

  @override
  String get meshPackets => 'Pakete';

  @override
  String get meshPacketCapture => 'Empfangene Pakete aufzeichnen';

  @override
  String get meshPacketCaptureHelp =>
      'Hält bis zu 100 empfangene Pakete, solange dieser Dialog geöffnet ist. Paketdaten können Namen oder Standorte enthalten. Sie werden weder auf Datenträger gespeichert noch entschlüsselt.';

  @override
  String get meshRadioChangeWarning =>
      'Änderungen gelten sofort und können Verbindungen zu anderen Geräten unterbrechen. Verwenden Sie nur regional erlaubte Frequenzen und Sendeleistungen. Schlägt ein Befehl fehl, können frühere Änderungen bereits gelten; aktualisieren Sie vor einem erneuten Versuch.';

  @override
  String get meshRadioReboot => 'Funkgerät neu starten';

  @override
  String get meshSyncClock => 'Uhr synchronisieren';

  @override
  String get meshAllowNone => 'Niemand';

  @override
  String get meshAllowContacts => 'Berechtigungen je Kontakt';

  @override
  String get meshAllowAll => 'Alle';

  @override
  String get meshLocationAdvert => 'Standort in Ankündigungen aufnehmen';

  @override
  String get meshAutoAdd => 'Entdeckte Knoten automatisch hinzufügen';

  @override
  String get meshOverwrite => 'Bei vollem Speicher ältesten überschreiben';

  @override
  String get meshPathToolsHelp =>
      'Automatisch behält gelernte Routen und den letzten Flood-Versuch bei. Explizite Vorgaben gelten für jeden Versuch. Manuelle Pfade verwenden vollständige Hop-Hashes von 1–3 Bytes; mehrdeutige Präfixe sind keine bestätigten Knotenidentitäten.';

  @override
  String get meshNoiseFloor => 'Rauschpegel (dBm)';

  @override
  String get meshTxAirtime => 'Sendezeit (s)';

  @override
  String get meshRxAirtime => 'Empfangszeit (s)';

  @override
  String get meshUptime => 'Betriebszeit (s)';

  @override
  String get meshBase => 'Basis';

  @override
  String get meshEnvironment => 'Umgebung';

  @override
  String get meshStorage => 'Speicher';

  @override
  String get meshManage => 'Kontakte und Kanäle';

  @override
  String get meshDiscovery => 'Entdeckung';

  @override
  String get meshScanNearby => 'Umgebung scannen';

  @override
  String get meshSavedContacts => 'Funkgerätkontakte';

  @override
  String get meshSaveToRadio => 'Auf Funkgerät speichern';

  @override
  String get meshCopyLink => 'Link kopieren';

  @override
  String get meshShowChannelQr => 'QR-Code anzeigen';

  @override
  String get meshChannelActions => 'Kanalaktionen';

  @override
  String get meshContactActions => 'Kontaktaktionen';

  @override
  String get meshChannelQrWarning =>
      'Wer diesen Code hat, kann Nachrichten im Kanal lesen und senden.';

  @override
  String get meshBroadcastContact => 'Kontakt senden';

  @override
  String get meshImportLink => 'Link importieren';

  @override
  String get meshLink => 'MeshCore-Link';

  @override
  String get meshHistorySearch => 'Verlauf durchsuchen';

  @override
  String get meshLoadOlder => 'Ältere laden';

  @override
  String get meshSearchHint => 'Nach Nachrichtentext oder Absender suchen';

  @override
  String get meshNoResults => 'Keine passenden Nachrichten';

  @override
  String get meshWrongRadio =>
      'Diese Nachricht gehört zu einem anderen Begleitfunkgerät.';

  @override
  String get meshRemoveRadioContactPrompt =>
      'Diesen Kontakt vom aktuellen Funkgerät entfernen? Das gemeinsame Adressbuch und der Nachrichtenverlauf bleiben erhalten. Dieses Funkgerät fügt den Kontakt nicht automatisch erneut hinzu.';

  @override
  String meshUnreadCount(int count) {
    return '$count ungelesen';
  }

  @override
  String get sstvReportTitle => 'SSTV-Signalbericht';

  @override
  String get sstvReportCompletion => 'Dekodierte Zeilen';

  @override
  String get sstvReportComplete => 'Vollständig';

  @override
  String get sstvReportPartial => 'Teilweise';

  @override
  String get sstvReportAudioDuration => 'Gemessenes Audio';

  @override
  String get sstvReportSampleRate => 'Abtastrate';

  @override
  String get sstvReportRms => 'RMS-Audiopegel';

  @override
  String get sstvReportPeak => 'Audio-Spitzenpegel';

  @override
  String get sstvReportClipping => 'Vollaussteuerungs-Samples';

  @override
  String get sstvReportSyncCount => 'Akzeptierte Sync-Impulse';

  @override
  String get sstvReportOffset => 'Mittlerer Sync-Frequenzversatz';

  @override
  String get sstvReportTiming => 'RMS-Sync-Zeitfehler';

  @override
  String get sstvReportSilence => 'Stille (-inf dBFS)';

  @override
  String get settingsAprsIsBulletins => 'Bulletins und Ankündigungen empfangen';

  @override
  String get aprsAllBulletins => 'Alle Bulletins';

  @override
  String get aprsBulletins => 'Bulletins';

  @override
  String get aprsBulletinCleared => 'Bulletin gelöscht';

  @override
  String get aprsBulletinReadOnly => 'Rundmeldungen - nur lesen';

  @override
  String get aprsPostBulletinMenu => 'Bulletin veröffentlichen...';

  @override
  String get aprsPostBulletinTitle => 'APRS-Bulletin veröffentlichen';

  @override
  String get aprsPostBulletin => 'Veröffentlichen';

  @override
  String get aprsBulletinType => 'Typ';

  @override
  String get aprsBulletinTypeGeneral => 'Allgemeines Bulletin';

  @override
  String get aprsBulletinTypeGroup => 'Gruppen-Bulletin';

  @override
  String get aprsBulletinTypeAnnouncement => 'Ankündigung';

  @override
  String get aprsBulletinLine => 'Zeile';

  @override
  String get aprsBulletinGroup => 'Gruppe';

  @override
  String get aprsBulletinText => 'Text';

  @override
  String get aprsClearBulletinMenu => 'Bulletin löschen...';

  @override
  String get aprsClearBulletinTitle => 'APRS-Bulletin löschen';

  @override
  String get aprsClearBulletinHelp =>
      'Sendet ein leeres Bulletin, um die ausgewählte Zeile bei den Empfangsstationen zu löschen.';

  @override
  String aprsBulletinBytes(int count) {
    return '$count/67 Bytes';
  }

  @override
  String get aprsBulletinSendVia => 'Senden über';

  @override
  String aprsBulletinAddress(String address) {
    return 'Gesendet an $address von Ihrem Rufzeichen';
  }

  @override
  String get aprsBulletinHelp =>
      'Bulletins werden einmal gesendet und nicht bestätigt. Erneutes Veröffentlichen derselben Zeile ersetzt sie.';

  @override
  String get aprsBulletinTooLong =>
      'Bulletin-Text darf 67 Bytes nicht überschreiten.';

  @override
  String get otaSendBeacon => 'Bake senden';

  @override
  String get aprsWinlinkCommands => 'APRSLink-Befehle';

  @override
  String get aprsJokeCommands => 'JOKE-Befehle';

  @override
  String get aprsWinlinkListMail => 'Ausstehende Nachrichten auflisten';

  @override
  String get aprsWinlinkReadMail => 'Nachricht lesen';

  @override
  String get aprsWinlinkGateways => '3 nahe Gateways finden';

  @override
  String get aprsWinlinkAliases => 'E-Mail-Aliase auflisten';

  @override
  String get aprsWinlinkHelp => 'Hilfe';

  @override
  String get aprsWinlinkInfo => 'Dienstinformationen';

  @override
  String get aprsWinlinkLogoff => 'Abmelden';

  @override
  String get aprsWinlinkMessageNumber =>
      'Nachrichtennummer aus der letzten L-Liste';

  @override
  String get aprsWinlinkReplaceDraft =>
      'Ihr aktueller Entwurf wird ersetzt. Prüfen Sie den Befehl und drücken Sie dann Senden; nichts wird automatisch gesendet.';

  @override
  String get aprsWinlinkPrepareResponse => 'Login-Antwort vorbereiten';

  @override
  String get aprsWinlinkPasswordRequired =>
      'Legen Sie zuerst Ihr Winlink-Passwort in den Einstellungen fest. Bereiten Sie die Antwort im gehosteten Browser stattdessen in der Host-App vor; deren Passwort wird nie mit dem Browser geteilt.';

  @override
  String get aprsWinlinkInvalidPassword =>
      'Das gespeicherte Winlink-Passwort ist für diese Abfrage zu kurz oder enthält ein angefordertes Zeichen, das nicht per APRS gesendet werden kann. Prüfen Sie Ihr Passwort in den Einstellungen.';

  @override
  String get otaCommands => 'OTA-Befehle';

  @override
  String otaGridCenterTitle(String grid) {
    return '$grid - Feldmitte (ungefähr)';
  }

  @override
  String otaInfoQsos(int count) {
    return 'Bestätigte QSOs: $count';
  }

  @override
  String otaInfoWaiting(int count) {
    return 'Warten auf QSL: $count';
  }

  @override
  String otaInfoPoints(int count) {
    return 'Punkte: $count';
  }

  @override
  String get otaStartPosition =>
      'Position zu Beginn der Aktivierung (nicht live)';

  @override
  String get otaNoPosition => 'Keine Position gemeldet';

  @override
  String get otaTitle => 'APRS OTA';

  @override
  String get otaCollapse => 'OTA-Werkzeuge einklappen';

  @override
  String get otaExpand => 'OTA-Werkzeuge ausklappen';

  @override
  String get otaCheckSetup => 'Einrichtung prüfen';

  @override
  String get otaFindOps => 'Aktivierungen suchen';

  @override
  String get otaHost => 'Aktivierung starten';

  @override
  String get otaChase => 'Kontakt suchen';

  @override
  String get otaDetails => 'Einzelheiten';

  @override
  String get otaBeaconSettings => 'Bakeneinstellungen';

  @override
  String get otaHandbook => 'Handbuch';

  @override
  String get otaMyActivity => 'Meine Aktivität';

  @override
  String get otaEndOp => 'Aktivierung beenden';

  @override
  String get otaViewOp => 'Aktivierung anzeigen';

  @override
  String get otaOnAir => 'Über Funk gemeldete Aktivierungen';

  @override
  String get otaGuide =>
      'Befehle bleiben in diesem OTA-Chat. CHASE benötigt eine Positionsmeldung; das QSL des Aktivierers schließt den Kontakt ab. Ein APRS-ACK bestätigt die Zustellung, kein QSO. Abfragen erfolgen manuell und unterliegen den gemeinsamen Ratenlimits des Bots.';

  @override
  String get otaPositionHelp =>
      'Senden Sie innerhalb von 5 Minuten eine native APRS-Positionsmeldung mit demselben Rufzeichen und derselben SSID. Ein eingegebener Locator zählt nicht. Zum Aktivieren müssen sowohl der Befehl als auch die Bake OTA über Funk erreichen. Prüfen Sie den Bakenpfad separat; Ihr Standort wird öffentlich.';

  @override
  String otaWaitingPosition(String station) {
    return 'Warte auf Position von $station (5-Minuten-Fenster; Zustellung kann verzögert sein)';
  }

  @override
  String otaWaitingQsl(String station) {
    return 'Kontaktsuche mit $station: warte auf QSL des Aktivierers';
  }

  @override
  String otaPendingQsl(String station) {
    return 'Weitergeleitet von $station: warte auf Ihr QSL';
  }

  @override
  String otaConfirmed(String station) {
    return 'QSO von $station bestätigt';
  }

  @override
  String otaHosting(String station) {
    return 'Aktivierung: $station';
  }

  @override
  String otaNotHosting(String station) {
    return '$station hat keine aktive Aktivierung';
  }

  @override
  String otaMinutes(int minutes) {
    return 'Noch ungefähr $minutes Min.';
  }

  @override
  String otaTimer(int minutes, int cap) {
    return 'OTA meldet noch $minutes Min., $cap Min. bis zur 2-Stunden-Grenze';
  }

  @override
  String otaStats(int qsos, int waiting, int points) {
    return '$qsos QSOs, $waiting warten auf QSL, $points Punkte';
  }

  @override
  String otaPages(int received, int pages, int shown, int total) {
    return '$received/$pages Seiten empfangen; $shown/$total Stationen angezeigt';
  }

  @override
  String get otaNoneReported => 'Keine Stationen in dieser Antwort gemeldet';

  @override
  String get otaUncertain =>
      'Widersprüchliche Antwortseiten. Vor Verwendung dieser Liste aktualisieren.';

  @override
  String get otaStale =>
      'Status möglicherweise veraltet; Aktualisierung anfordern';

  @override
  String get otaOpenFailed =>
      'Die APRS-OTA-Website konnte nicht geöffnet werden.';

  @override
  String get otaPrepareCommand => 'OTA-Befehl vorbereiten';

  @override
  String get otaCommand => 'Nachricht an OTA';

  @override
  String get otaCommandHelp =>
      'Bearbeiten Sie den Befehl oder fügen Sie einen Gruß hinzu. „Befehl verwenden“ übernimmt ihn in das Eingabefeld; drücken Sie anschließend Senden.';

  @override
  String get otaUseCommand => 'Befehl verwenden';

  @override
  String get otaReplaceDraft =>
      'Dieser Befehl ersetzt Ihren aktuellen Entwurf.';

  @override
  String get otaBlastWarning =>
      'BLAST sendet viele Nachrichten über einen gemeinsam genutzten Funkkanal. Fügen Sie Ihren Text hinzu und verwenden Sie es sparsam.';

  @override
  String get otaDoneWarning =>
      'Während einer Aktivierung beendet jeder DONE-Befehl Ihre eigene Aktivierung, auch wenn Sie das Rufzeichen eines anderen Aktivierers hinzufügen. Der Abschiedsgruß wird gespeichert, nicht an Kontaktsuchende gesendet.';

  @override
  String get otaRfRequired =>
      'HOST und das QSL des Aktivierers verwenden ausschließlich Funk. Ein verbundenes, verfügbares APRS-Funkgerät ist erforderlich; es gibt keinen Internet-Ersatzweg. Die Bakenroute ist unabhängig.';

  @override
  String get otaUnavailable =>
      'OTA-Übertragung nicht verfügbar. Prüfen Sie Rufzeichen, Funkgerät, Sendeberechtigung und ausgewählten Verbindungsweg.';

  @override
  String get otaSingleMessage =>
      'OTA-Befehle müssen in eine APRS-Nachricht passen. Kürzen Sie den Text; Befehle können nicht aufgeteilt werden.';

  @override
  String otaCooldown(int seconds) {
    return 'Wartezeit für OTA-Abfragen/Befehle: ungefähr $seconds Sekunden. Andere Clients können ebenfalls Ihr Bot-Kontingent nutzen.';
  }

  @override
  String get mapWeatherRadar => 'Wetterradar (USA)';

  @override
  String get mapLayers => 'Ebenen';

  @override
  String get mapLayerTracks => 'APRS-Spuren';

  @override
  String get mapLayerAirplanes => 'Flugzeuge';

  @override
  String get mapLayerAprsIs => 'APRS-IS';

  @override
  String get mapLayerAprsRf => 'APRS-RF';

  @override
  String get mapLayerWinlinkGateways => 'Winlink-Gateways';

  @override
  String get mapLayerMeshCore => 'MeshCore-Stationen';

  @override
  String get mapWeatherRadarLoading => 'Radar wird geladen...';

  @override
  String get mapWeatherRadarOffline => 'Radar im Offline-Modus ausgeblendet';

  @override
  String get mapWeatherRadarPaused => 'Radar pausiert';

  @override
  String get mapWeatherRadarUnavailable =>
      'Radar nicht verfügbar; neuer Versuch alle 5 Minuten';

  @override
  String get mapWeatherRadarStale =>
      'Radar mindestens 15 Minuten alt; ausgeblendet';

  @override
  String get mapWeatherRadarTilesUnavailable =>
      'Einige Radarkacheln sind nicht verfügbar';

  @override
  String get mapWeatherRadarRefreshFailed =>
      'Aktualisierung fehlgeschlagen; vorheriges Radar';

  @override
  String mapWeatherRadarTime(String time) {
    return 'Beobachtet: $time UTC';
  }

  @override
  String get mapWeatherRadarOpacity => 'Deckkraft';

  @override
  String get mapWeatherRadarLegend =>
      'Legende der NEXRAD-Basisreflektivität in dBZ';

  @override
  String get commsTransferFile => 'Datei übertragen...';

  @override
  String get fileTransferChoose => 'Datei auswählen';

  @override
  String get fileTransferCallsign => 'Zielrufzeichen (einschließlich SSID)';

  @override
  String get fileTransferTransmit => 'Senden';

  @override
  String get fileTransferAccept => 'Annehmen';

  @override
  String get fileTransferReject => 'Ablehnen';

  @override
  String get fileTransferResume => 'Fortsetzen';

  @override
  String get fileTransferSave => 'Datei speichern...';

  @override
  String get fileTransferWarning =>
      'Verwendet PACSAT über AX.25. Vereinbaren Sie zuerst eine separate Packet-Frequenz mit der anderen Station. Übertragen Sie keine Dateien auf dem gemeinsamen APRS-Kanal. Maximale Dateigröße: 64 KiB.';

  @override
  String get fileTransferQueued => 'In Warteschlange';

  @override
  String get fileTransferOutgoingOffer => 'Warte auf Annahme';

  @override
  String get fileTransferIncomingOffer => 'Dateiangebot';

  @override
  String get fileTransferReceiving => 'Empfang läuft';

  @override
  String get fileTransferSending => 'Übertragung läuft';

  @override
  String get fileTransferVerifying => 'Prüfen und speichern';

  @override
  String get fileTransferCompleted => 'Abgeschlossen';

  @override
  String get fileTransferRejected => 'Abgelehnt';

  @override
  String get fileTransferCanceled => 'Abgebrochen';

  @override
  String get fileTransferCancelNote =>
      'Ein bereits an das Funkgerät übergebenes Paket kann noch gesendet werden.';

  @override
  String get fileTransferNoResponse => 'Keine Antwort';

  @override
  String get fileTransferPaused => 'Pausiert';

  @override
  String get fileTransferExpired => 'Angebot abgelaufen';

  @override
  String get fileTransferFailed => 'Fehlgeschlagen';

  @override
  String fileTransferSize(int original, int sent) {
    return '$original Bytes ursprünglich / $sent Bytes über Funk';
  }

  @override
  String fileTransferProgress(int done, int total) {
    return '$done / $total Bytes bestätigt';
  }

  @override
  String fileTransferError(String detail) {
    return 'Dateiübertragung: $detail';
  }

  @override
  String get fileTransferTooLarge => 'Datei überschreitet 64 KiB';

  @override
  String get fileTransferUnconfirmed =>
      'Keine Warteschlangenbestätigung. Prüfen Sie den Chat, bevor Sie erneut senden.';

  @override
  String fileTransferSelectedFile(String name, int size) {
    return '$name ($size Bytes)';
  }

  @override
  String get aprsOutbox => 'APRS-Postausgang';

  @override
  String get aprsLinkAutomatic => 'Automatisch';

  @override
  String get aprsLinkRfOnly => 'Nur Funk';

  @override
  String get aprsLinkInternetOnly => 'Nur Internet';

  @override
  String get aprsLinkBoth => 'Funk + Internet';

  @override
  String get aprsObservations => 'Empfangsbeobachtungen';

  @override
  String get aprsObservationsHelp =>
      'Die letzten 1.000 Decoderbeobachtungen. Historische Einträge belegen nie aktuelle Funkerreichbarkeit.';

  @override
  String get aprsObservationDirect => 'Direkter Funkempfang';

  @override
  String get aprsObservationDigipeated => 'Über Digipeater empfangen';

  @override
  String get aprsObservationThirdParty => 'Drittanbieterpaket';

  @override
  String get aprsObservationLoopback => 'Loopback';

  @override
  String get aprsObservationInvalid => 'Ungültiges APRS';

  @override
  String get aprsObservationLive => 'Aktuell';

  @override
  String get aprsObservationHistory => 'Historisch';

  @override
  String get aprsObservationPending => 'Noch nicht archiviert';

  @override
  String get aprsObservationSameDecoder =>
      'Wiederholte Decodierung auf diesem Link';

  @override
  String get aprsObservationOtherDecoder => 'Anderer Decoder auf diesem Link';

  @override
  String aprsObservationStorageError(String detail) {
    return 'Fehler im Beobachtungsarchiv: $detail';
  }

  @override
  String get aprsQueueUnconfirmed =>
      'Keine Warteschlangenbestätigung erhalten. Der Entwurf bleibt erhalten; vor erneutem Senden den Postausgang prüfen.';

  @override
  String get aprsOutboxEmpty => 'Keine ausgehenden APRS-Nachrichten';

  @override
  String get aprsDeliveryQueued => 'Wartend';

  @override
  String get aprsDeliverySent => 'Übergeben';

  @override
  String get aprsDeliveryDigipeated => 'Über Digipeater empfangen';

  @override
  String get aprsDeliveryDelivered => 'Bestätigt';

  @override
  String get aprsDeliveryRejected => 'Abgelehnt';

  @override
  String get aprsDeliveryFailed => 'Keine Bestätigung';

  @override
  String get aprsDeliveryPaused => 'Pausiert';

  @override
  String get aprsDeliveryStopped => 'Gestoppt';

  @override
  String get aprsRetryResume => 'Wiederholen / fortsetzen';

  @override
  String get aprsStopRetries => 'Wiederholungen stoppen';

  @override
  String get aprsStopNote =>
      'Übergeben bedeutet nicht zugestellt. Stoppen verhindert Wiederholungen; bereits übergebene Kopien können noch gesendet werden.';

  @override
  String get aprsRetrySettings => 'Wiederholungsvorgaben für neue Nachrichten';

  @override
  String get aprsRetryAttempts => 'Versuche insgesamt';

  @override
  String get aprsRetrySeconds => 'Grundintervall (Sekunden)';

  @override
  String get aprsEmptyMessage => 'APRS-Nachricht eingeben.';

  @override
  String get aprsControlChars =>
      'APRS-Nachrichten dürfen keine Steuerzeichen wie Zeilenumbrüche oder Tabulatoren enthalten.';

  @override
  String get aprsReservedText =>
      'APRS-Nachrichten dürfen keine geschweiften Klammern, senkrechten Striche oder Tilden enthalten.';

  @override
  String get aprsTooLong =>
      'Die APRS-Nachricht überschreitet die Grenze von 20 Teilen.';

  @override
  String get aprsInvalidAddress =>
      'Ungültiges APRS-Rufzeichen, Ziel oder Route.';

  @override
  String aprsSendFailed(String detail) {
    return 'APRS-Anfrage fehlgeschlagen: $detail';
  }

  @override
  String get tipsTitle => 'Tipps';

  @override
  String get tipsShowOnStart => 'Beim Start anzeigen';

  @override
  String get tipsPrevious => 'Zurück';

  @override
  String get tipsNext => 'Weiter';

  @override
  String get tipsDone => 'Erledigt';

  @override
  String get tipsTodo => 'Offen';

  @override
  String tipsOpenSettings(String tab) {
    return 'Einstellungen / $tab öffnen';
  }

  @override
  String tipsOpenFeature(String feature) {
    return '$feature öffnen';
  }

  @override
  String tipsPosition(int current) {
    return 'Tipp #$current';
  }

  @override
  String get tipsLicenseTitle =>
      'Die Sendefunktionen von HTCommander freischalten';

  @override
  String get tipsLicenseBody =>
      'Wenn Sie eine Amateurfunklizenz haben, geben Sie unter Einstellungen / Lizenz Ihr Rufzeichen ein und wählen Sie eine Stations-ID von 0 bis 15. Aktivieren Sie „Dieser Anwendung das Senden erlauben“ und speichern Sie. Dadurch werden Nachrichten, Winlink-E-Mail, Terminal, BBS und weitere Sendefunktionen freigeschaltet. Aktivieren Sie das Senden nur, wenn Ihre Lizenz es erlaubt.';

  @override
  String get tipsWinlinkTitle => 'Winlink-E-Mail einrichten';

  @override
  String get tipsWinlinkBody =>
      'Erstellen Sie auf Winlink.org ein Konto für Ihr Rufzeichen. Geben Sie dann unter Einstellungen / Winlink das Passwort Ihres Winlink-Kontos ein und speichern Sie. Wenn Rufzeichen und Sendeerlaubnis eingerichtet sind, wird der Tab E-Mail verfügbar. Ihr Winlink-Passwort ist nicht dasselbe wie Ihr APRS-IS-Zugangscode.';

  @override
  String get tipsAprsIsTitle => 'APRS über das Internet nutzen';

  @override
  String get tipsAprsIsBody =>
      'Aktivieren Sie unter Einstellungen / APRS die Option APRS-IS, wählen Sie eine Serverregion und geben Sie den APRS-IS-Zugangscode für Ihr lizenziertes Rufzeichen ein. Wählen Sie einen Empfangsradius und speichern Sie. Mit APRS-IS können Sie Stationen in der Nähe verfolgen und APRS-Nachrichten über das Internet austauschen, ohne ein lokales Funk-Gateway zu benötigen.';

  @override
  String get tipsPushTitle => 'APRS-Push-Benachrichtigungen empfangen';

  @override
  String get tipsPushBody =>
      'Aktivieren Sie auf Android oder iOS zunächst APRS-IS mit einem gültigen Zugangscode. Aktivieren Sie danach unter Einstellungen / APRS die APRS-Cloud-Benachrichtigungen und erlauben Sie Benachrichtigungen, wenn Sie dazu aufgefordert werden. Nachrichten an Ihre Station können Sie dann auch benachrichtigen, wenn die App im Hintergrund läuft. Diese Option ist auf Desktop-Systemen und im Web nicht verfügbar.';

  @override
  String get tipsSatelliteTitle => 'Den Satellitenmodus entdecken';

  @override
  String get tipsSatelliteBody =>
      'Aktivieren Sie unter Einstellungen / Anwendung die Satellitenunterstützung, um den Satelliten-Tab einzublenden. Legen Sie unter Einstellungen / Lizenz Ihren Standort fest oder verwenden Sie GPS, damit die Überflugvorhersagen für Ihre Station berechnet werden. Öffnen Sie den Satelliten-Tab, um kommende Überflüge und unterstützte Funkgerät-Nachführfunktionen zu erkunden.';

  @override
  String get tipsFccTitle => 'US-Amateurfunkrufzeichen offline nachschlagen';

  @override
  String get tipsFccBody =>
      'Öffnen Sie im Menü Hilfe die Rufzeichensuche und laden Sie die FCC-Rufzeichendatenbank herunter. Damit können Sie US-Funkamateure auch ohne Internetverbindung nachschlagen. Halten Sie die Datenbank aktuell, damit jüngste Lizenzänderungen berücksichtigt werden. Offline-Datenbanken können in nativen Apps heruntergeladen werden, nicht im Webbrowser.';

  @override
  String get tipsGatewaysTitle => 'Winlink-Gateways offline finden';

  @override
  String get tipsGatewaysBody =>
      'Laden Sie unter Einstellungen / Winlink das Offline-Verzeichnis der Winlink-Gateways herunter, bevor Sie ohne Internet unterwegs sind. Aktivieren Sie in der Karte „Winlink-Gateways anzeigen“, um Gateways in der Nähe und deren Frequenzen zu finden. Wählen Sie ein kompatibles Gateway, um E-Mails zu synchronisieren. Downloads benötigen Internetzugang und sind im Web nicht verfügbar.';

  @override
  String get tipsSpeechTitle => 'Empfangene Sprache in Text umwandeln';

  @override
  String get tipsSpeechBody =>
      'Öffnen Sie auf Plattformen mit Audiounterstützung Einstellungen / Kommunikation, um die Spracherkennung einzurichten. Wählen und laden Sie auf Desktop-Systemen ein Erkennungsmodell herunter und wählen Sie dessen Sprache. Android verwendet die lokale Spracherkennung des Geräts. Aktivieren Sie im Tab Kommunikation die Spracherkennung und empfangen Sie Funk-Audio, um Transkriptionen zu sehen. Die Verfügbarkeit hängt von Ihrem Gerät ab; im Web und auf iOS wird sie nicht unterstützt.';

  @override
  String get tipsFirstMailTitle => 'Ihre erste Winlink-E-Mail senden';

  @override
  String get tipsFirstMailBody =>
      'Öffnen Sie nach dem Einrichten Ihres Winlink-Kontos den Tab E-Mail und verfassen Sie eine kurze Test-E-Mail. Stellen Sie sie zum Senden in die Warteschlange und synchronisieren Sie dann mit einem kompatiblen Winlink-Gateway. Sie können auch ein Gateway auf der Karte auswählen und die E-Mail-Synchronisierung starten. Halten Sie Nachrichten und Anhänge klein, damit die Funkübertragung schneller geht.';

  @override
  String get tipsWeatherTitle => 'Einen Wetterbericht über APRS abrufen';

  @override
  String get tipsWeatherBody =>
      'Wenn Rufzeichen und Sendeerlaubnis eingerichtet sind, öffnen Sie das Menü des APRS-Tabs und wählen Sie „Wetterbericht anfordern“. Wählen Sie Standort, Zeitpunkt und Berichtstyp und senden Sie die Anfrage an WxBot. Sie benötigen einen APRS-Pfad zum Dienst über APRS-IS oder ein Funk-Gateway. Antworten erscheinen als APRS-Nachrichten.';

  @override
  String get tipsSmsTitle => 'Eine SMS über APRS senden';

  @override
  String get tipsSmsBody =>
      'Öffnen Sie das Menü des APRS-Tabs und wählen Sie APRS SMS. Geben Sie eine unterstützte Telefonnummer und eine kurze Nachricht ein. Der Empfänger muss sich zunächst über den Link im SMS-Dialog für den Gateway-Dienst anmelden. Ein APRS-Pfad zum Dienst ist erforderlich. Unterstützte Länder und Nummernformate werden im Dialog erklärt.';

  @override
  String get tipsLocationTitle => 'Den Standort Ihrer Station festlegen';

  @override
  String get tipsLocationBody =>
      'Wählen Sie unter Einstellungen / Lizenz einen manuellen Standort oder eine verfügbare GPS-Quelle. Ein korrekter Standort verbessert APRS-Karten, die Suche nach nahen Gateways und Satelliten-Überflugvorhersagen. Aktualisieren Sie einen manuell eingestellten Standort, wenn Sie sich bewegen.';

  @override
  String get tipsContactsTitle =>
      'Nützliche Stationen in den Kontakten speichern';

  @override
  String get tipsContactsBody =>
      'Speichern Sie in den Kontakten Stationen, denen Sie häufig Nachrichten senden oder zu denen Sie sich verbinden. Fügen Sie nützliche APRS-Stationen, Winlink-Gateways und Packet-Radio-Stationen hinzu, um sie schnell wiederzufinden, statt Rufzeichen erneut einzugeben.';

  @override
  String get tipsPacketsTitle => 'Sehen, was auf den Funkfrequenzen passiert';

  @override
  String get tipsPacketsBody =>
      'Öffnen Sie den Tab Pakete, um empfangenen Paketverkehr und dekodierte Daten zu untersuchen. Das hilft beim Erlernen von APRS oder bei der Fehlersuche an einer Funkverbindung. Für reines Empfangshören muss das Senden nicht aktiviert werden.';

  @override
  String get commsOriginalSpeech => 'Ursprüngliche Spracherkennung';

  @override
  String commsSpeechDiagnostics(int queueMs, int decodeMs) {
    return 'Sprache zu Text: Audio-Warteschlange $queueMs ms; letzte Dekodierung $decodeMs ms';
  }

  @override
  String get settingsCustomMapEnabled => 'Eigene Kartenquelle verwenden';

  @override
  String get settingsCustomMapUrl => 'URL der Kartenkacheln';

  @override
  String get settingsCustomMapAttribution => 'Quellenangabe (optional)';

  @override
  String get settingsCustomMapHelp =>
      'Verwenden Sie eine Raster-XYZ-Kachel-URL in Web Mercator (PNG, JPEG oder WebP). Beachten Sie die Nutzungsbedingungen und Quellenangaben des Anbieters; laden Sie Offlinekarten nur herunter, wenn dies erlaubt ist. Im Web muss der Server CORS zulassen, und HTTPS-Seiten benötigen HTTPS-Kacheln. Eigene Kacheln behalten im Dunkelmodus ihre Originalfarben.';

  @override
  String get settingsCustomMapInvalid =>
      'Geben Sie eine gültige HTTP/HTTPS-Raster-XYZ-URL mit allen drei Koordinatenplatzhaltern aus dem Beispiel ein. HTTPS-Seiten benötigen HTTPS-Kacheln.';

  @override
  String get mapDownloadFailed =>
      'Kartendownload fehlgeschlagen. Einige Kacheln sind möglicherweise nicht gespeichert; prüfen Sie den Debug-Tab und versuchen Sie es erneut.';

  @override
  String get appTitle => 'Handi-Talkie Commander';

  @override
  String get menuFile => 'Datei';

  @override
  String get menuConnect => 'Verbinden...';

  @override
  String get menuDisconnect => 'Trennen';

  @override
  String get menuSettings => 'Einstellungen...';

  @override
  String get menuExit => 'Beenden';

  @override
  String get menuRadios => 'Funkgeräte';

  @override
  String get menuDualWatch => 'Zweikanalüberwachung';

  @override
  String get menuScan => 'Suchlauf';

  @override
  String get menuRegions => 'Regionen';

  @override
  String get menuFmRadio => 'UKW-Radio...';

  @override
  String get menuExportChannels => 'Kanäle exportieren...';

  @override
  String get menuImportChannels => 'Kanäle importieren...';

  @override
  String get menuMacRadio => 'Funkgerät';

  @override
  String get menuMacDisplay => 'Anzeige';

  @override
  String get fmRadioTitle => 'UKW-Radio';

  @override
  String fmRadioMhz(String value) {
    return '${value}MHz';
  }

  @override
  String get fmRadioOff => 'Aus';

  @override
  String get fmRadioPowerTooltip => 'UKW-Radio ein-/ausschalten';

  @override
  String get radioPowerTooltip => 'Funkgerät ein-/ausschalten';

  @override
  String get radioPoweredOff => 'Funkgerät ist ausgeschaltet';

  @override
  String get fmRadioSeekDownTooltip => 'Abwärts suchen';

  @override
  String get fmRadioStepDownTooltip => 'Frequenz verringern';

  @override
  String get fmRadioStopTooltip => 'Ausschalten';

  @override
  String get fmRadioStepUpTooltip => 'Frequenz erhöhen';

  @override
  String get fmRadioSeekUpTooltip => 'Aufwärts suchen';

  @override
  String get fmRadioStationsHeader => 'Bevorzugte Sender';

  @override
  String get fmRadioAddStationTooltip => 'Aktuelle Frequenz hinzufügen';

  @override
  String get fmRadioNoStations => 'Keine bevorzugten Sender';

  @override
  String get fmRadioStationNameLabel => 'Sendername';

  @override
  String get fmRadioRenameTitle => 'Sendername';

  @override
  String get fmRadioDeleteTitle => 'Sender löschen';

  @override
  String fmRadioDeleteMessage(String name) {
    return '„$name“ aus Ihren bevorzugten Sendern entfernen?';
  }

  @override
  String get commonClose => 'Schließen';

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String get commonOk => 'OK';

  @override
  String get stationConnectErrorTitle => 'Verbindung nicht möglich';

  @override
  String get stationConnectErrorEdit => 'Kontakt bearbeiten';

  @override
  String stationConnectErrorRegion(String region) {
    return 'Die für diesen Kontakt konfigurierte Region „$region“ wurde auf dem Funkgerät nicht gefunden. Möchten Sie den Kontakt bearbeiten?';
  }

  @override
  String stationConnectErrorChannel(String channel) {
    return 'Der für diesen Kontakt konfigurierte Kanal „$channel“ wurde auf dem Funkgerät nicht gefunden. Möchten Sie den Kontakt bearbeiten?';
  }

  @override
  String get stationConnectErrorNoChannel =>
      'Für diesen Kontakt ist kein Kanal konfiguriert. Möchten Sie den Kontakt bearbeiten?';

  @override
  String get aboutCheckForUpdates => 'Nach Updates suchen';

  @override
  String aboutVersionAuthor(String version) {
    return 'Version $version\nYlian Saint-Hilaire, KK7VZT\nOpen Source, Apache 2.0-Lizenz';
  }

  @override
  String get settingsLanguage => 'Sprache';

  @override
  String get settingsLanguageHint =>
      'Wählen Sie die von der Anwendung verwendete Sprache. „Systemstandard“ folgt der Sprache Ihres Geräts.';

  @override
  String get settingsThemeMode => 'Design';

  @override
  String get settingsThemeModeHint =>
      'Wählen Sie das helle oder dunkle Erscheinungsbild. „Systemstandard“ folgt der Einstellung Ihres Geräts.';

  @override
  String get settingsThemeModeSystem => 'Systemstandard';

  @override
  String get settingsThemeModeLight => 'Hell';

  @override
  String get settingsThemeModeDark => 'Dunkel';

  @override
  String get languageSystem => 'Systemstandard';

  @override
  String get languageEnglish => 'Englisch';

  @override
  String get languageFrench => 'Französisch';

  @override
  String get languageSpanish => 'Spanisch';

  @override
  String get languageChinese => 'Chinesisch';

  @override
  String get languageJapanese => 'Japanisch';

  @override
  String get languageHindi => 'Hindi';

  @override
  String get languageGerman => 'Deutsch';

  @override
  String get languagePolish => 'Polnisch';

  @override
  String get languageItalian => 'Italienisch';

  @override
  String get menuAudio => 'Audio';

  @override
  String get menuAudioEnabled => 'Audio aktiviert';

  @override
  String get menuSoftwareModem => 'Software-Modem';

  @override
  String get menuModemDisabled => 'Deaktiviert';

  @override
  String get menuAprsModem => 'APRS-Modem';

  @override
  String get menuView => 'Ansicht';

  @override
  String get menuRadio => 'Funkgerät';

  @override
  String get menuTabs => 'Registerkarten';

  @override
  String get menuTabNames => 'Tab-Namen';

  @override
  String get menuTabsOnRight => 'Tabs rechts';

  @override
  String get menuAllChannels => 'Alle Kanäle';

  @override
  String get menuChannelFrequency => 'Kanalfrequenz';

  @override
  String get menuStatusBar => 'Statusleiste';

  @override
  String get menuHelp => 'Hilfe';

  @override
  String get menuRadioInformation => 'Funkgerät-Informationen...';

  @override
  String get menuRadioBackup => 'Funkgerät sichern...';

  @override
  String get menuRadioRestore => 'Funkgerät wiederherstellen...';

  @override
  String get radioBackupUnavailable =>
      'Verbinden Sie ein entsperrtes Funkgerät, dessen Kanäle geladen wurden, bevor Sie eine Sicherung erstellen oder wiederherstellen.';

  @override
  String get radioBackupIncomplete =>
      'Der Sicherung fehlen Kanäle oder Funkgeräteinstellungen.';

  @override
  String get radioBackupInvalid =>
      'Die ausgewählte Datei ist keine gültige HTCommander-Funksicherung.';

  @override
  String get radioBackupIncompatible =>
      'Diese Sicherung passt nicht zum Modell des verbundenen Funkgeräts oder zu dessen Kanal- oder Einstellungslayout.';

  @override
  String get radioBackupSaved => 'Funksicherung gespeichert.';

  @override
  String get radioBackupDownloadStarted =>
      'Der Download der Funksicherung wurde gestartet.';

  @override
  String get radioBackupSaveFailed =>
      'Die Funksicherung konnte nicht gespeichert werden.';

  @override
  String get radioBackupOpenFailed =>
      'Die Funksicherungsdatei konnte nicht geöffnet werden.';

  @override
  String radioRestoreConfirm(String radioName) {
    return 'Diese Sicherung auf $radioName wiederherstellen? Dadurch werden alle Kanäle und die enthaltenen Funkgeräteeinstellungen überschrieben. Dieser Vorgang kann nicht rückgängig gemacht werden. Bluetooth-Kopplungen bleiben unverändert.';
  }

  @override
  String get radioRestoreAction => 'Sicherung wiederherstellen';

  @override
  String get radioRestoreInterrupted =>
      'Die Wiederherstellung wurde nicht abgeschlossen. Einige Kanäle wurden möglicherweise bereits geändert.';

  @override
  String get radioRestoreSent =>
      'Wiederherstellungsbefehle gesendet. Überprüfen Sie vor der Verwendung die Kanäle und Einstellungen am Funkgerät.';

  @override
  String get radioRegionTransferFailed =>
      'Zeitüberschreitung beim Warten auf das Laden der Kanäle durch das Funkgerät.';

  @override
  String get menuGpsInformation => 'GPS-Informationen...';

  @override
  String get menuCheckForUpdatesEllipsis => 'Nach Updates suchen...';

  @override
  String get menuCheckForUpdates => 'Nach Updates suchen';

  @override
  String get menuAbout => 'Über...';

  @override
  String get tabComms => 'Kommunikation';

  @override
  String get tabAudio => 'Audio';

  @override
  String get tabAprs => 'APRS';

  @override
  String get tabMap => 'Karte';

  @override
  String get tabMail => 'E-Mail';

  @override
  String get tabTerminal => 'Terminal';

  @override
  String get tabContacts => 'Kontakte';

  @override
  String get tabBbs => 'BBS';

  @override
  String get tabTorrent => 'Torrent';

  @override
  String get tabPackets => 'Pakete';

  @override
  String get tabDebug => 'Debug';

  @override
  String get tabRadio => 'Funkgerät';

  @override
  String get stateDisconnected => 'Getrennt';

  @override
  String get stateConnecting => 'Verbinde...';

  @override
  String get stateConnected => 'Verbunden';

  @override
  String get stateUnableToConnect => 'Verbindung nicht möglich';

  @override
  String get radioCannotConnectTitle =>
      'Verbindung zum Funkgerät nicht möglich';

  @override
  String get radioCannotConnectBody =>
      'Bringen Sie das Funkgerät näher heran und versuchen Sie es erneut. Stellen Sie außerdem sicher, dass das Funkgerät nicht bereits mit einem anderen Gerät oder einer anderen Anwendung verbunden ist. Falls doch, trennen Sie dort die Verbindung, bevor Sie es erneut mit HTCommander verbinden.';

  @override
  String get radioCannotConnectImageDescription =>
      'Das Symbol für ein verbundenes Funkgerät und die Schaltfläche zum Trennen in der App des Herstellers';

  @override
  String get stateAccessDenied => 'Zugriff verweigert';

  @override
  String get stateSelectRadio => 'Funkgerät auswählen';

  @override
  String statusBattery(int percent) {
    return 'Akku: $percent %';
  }

  @override
  String get statusCheckingBluetooth => 'Bluetooth wird geprüft...';

  @override
  String get statusBluetoothNotAvailable => 'Bluetooth nicht verfügbar';

  @override
  String get statusBluetoothNotAuthorized =>
      'Bluetooth-Berechtigung verweigert';

  @override
  String get statusScanningForRadios => 'Suche nach Funkgeräten...';

  @override
  String get statusErrorScanning => 'Fehler bei der Suche nach Funkgeräten';

  @override
  String get statusNoCompatibleRadios =>
      'Keine kompatiblen Funkgeräte gefunden';

  @override
  String get statusAllRadiosConnected =>
      'Alle Funkgeräte sind bereits verbunden';

  @override
  String statusConnectingTo(String name) {
    return 'Verbinde mit $name...';
  }

  @override
  String statusConnectedTo(String name) {
    return 'Mit $name verbunden';
  }

  @override
  String statusFailedToConnect(String name) {
    return 'Verbindung mit $name fehlgeschlagen';
  }

  @override
  String get statusDisconnecting => 'Trenne Verbindung...';

  @override
  String get settingsTabLicense => 'Lizenz';

  @override
  String get settingsTabAprs => 'APRS';

  @override
  String get settingsTabComms => 'Kommunikation';

  @override
  String get settingsTabWinlink => 'Winlink';

  @override
  String get settingsTabEchoLink => 'EchoLink';

  @override
  String get settingsTabAllStar => 'AllStarLink';

  @override
  String get settingsAllStarIntro =>
      'Verbinden Sie sich über das Internet per IAX2 mit einem AllStarLink-Knoten.';

  @override
  String get settingsAllStarNodes => 'Gespeicherte Knoten';

  @override
  String get settingsAllStarNoNodes =>
      'Noch keine Knoten konfiguriert. Fügen Sie einen Knoten hinzu, um sich zu verbinden.';

  @override
  String get settingsAllStarAddNode => 'Knoten hinzufügen';

  @override
  String get settingsAllStarEditNode => 'Knoten bearbeiten';

  @override
  String get settingsAllStarNodeName => 'Name';

  @override
  String get settingsAllStarNodeNameHint => 'z. B. Mein Relais';

  @override
  String get settingsAllStarNodeHost => 'Host';

  @override
  String get settingsAllStarNodePort => 'Port';

  @override
  String get settingsAllStarNodeUser => 'IAX-Benutzername';

  @override
  String get settingsAllStarNodeSecret => 'IAX-Geheimnis';

  @override
  String get settingsAllStarNodeNumber => 'Knotennummer';

  @override
  String get settingsAllStarNodeHelp =>
      'Host, IAX-Benutzername und Geheimnis stammen aus der iax.conf des Knotens; die Knotennummer ist der AllStarLink-Knoten, mit dem Sie sich verbinden möchten.';

  @override
  String get settingsAllStarDeleteNode => 'Knoten löschen';

  @override
  String settingsAllStarDeleteNodeConfirm(String name) {
    return '„$name“ aus Ihren gespeicherten Knoten entfernen?';
  }

  @override
  String get settingsAllStarAccount => 'AllStarLink-Konto';

  @override
  String get settingsAllStarAccountIntro =>
      'Verwenden Sie Ihr AllStarLink-Portalkonto, um sich ohne knotenspezifische Anmeldedaten mit öffentlichen (WT-)Knoten zu verbinden.';

  @override
  String get settingsAllStarAccountForCallsign =>
      'Geben Sie das Passwort für das AllStarLink-Portalkonto Ihres Rufzeichens ein.';

  @override
  String get settingsAllStarAccountPassword => 'Kontopasswort';

  @override
  String get settingsAllStarAuthenticate => 'Authentifizieren';

  @override
  String get settingsAllStarReauthenticate => 'Erneut authentifizieren';

  @override
  String settingsAllStarAccountAuthorized(String callsign) {
    return 'Autorisiert als $callsign';
  }

  @override
  String get settingsAllStarAccountNotAuthorized => 'Nicht autorisiert';

  @override
  String get settingsAllStarAuthSuccess => 'Authentifizierung erfolgreich.';

  @override
  String settingsAllStarAuthFailed(String message) {
    return 'Authentifizierung fehlgeschlagen: $message';
  }

  @override
  String get settingsAllStarNoCallsign =>
      'Legen Sie Ihr Rufzeichen in den Rufzeichen-Einstellungen fest, bevor Sie sich authentifizieren.';

  @override
  String get settingsAllStarAuthMode => 'Authentifizierung';

  @override
  String get settingsAllStarAuthModeAccount => 'Konto (WT)';

  @override
  String get settingsAllStarAuthModeNode => 'Knoten-Anmeldedaten';

  @override
  String get settingsAllStarHostTitle => 'Knoten hosten';

  @override
  String get settingsAllStarHostIntro =>
      'Leiten Sie Audio zwischen einem Funkgerät und dem AllStarLink-Netzwerk weiter. Holen Sie sich eine Knotennummer und ein Passwort von allstarlink.org und sperren Sie dann im Comms-Tab ein Funkgerät auf AllStarLink.';

  @override
  String get settingsAllStarHostPassword => 'Knoten-Passwort';

  @override
  String get settingsAllStarHostPort => 'IAX-Port';

  @override
  String get settingsAllStarHostRegistration => 'Registrierung';

  @override
  String get settingsAllStarHostRegIax => 'AllStarLink (IAX)';

  @override
  String get settingsAllStarHostRegHttp => 'AllStarLink (HTTP)';

  @override
  String get settingsAllStarHostRegNone => 'Keine (privat)';

  @override
  String get settingsAllStarHostAllowWt =>
      'Web-Transceiver-Verbindungen zulassen';

  @override
  String get settingsAllStarHostAllowWtHint =>
      'Erlauben Sie Personen, die den öffentlichen AllStarLink-Web-Transceiver-Client verwenden, sich mit Ihrem Knoten zu verbinden. Das Portal-Token jedes Anrufers wird bei AllStarLink überprüft.';

  @override
  String settingsAllStarHostNote(int port) {
    return 'Zum Hosten muss UDP $port an diesen Computer weitergeleitet werden. Als Kontrolloperator sind Sie für alle an HF weitergeleiteten Audiosignale verantwortlich.';
  }

  @override
  String get settingsTabServers => 'Server';

  @override
  String get settingsTabMap => 'Karte';

  @override
  String get settingsTabLimits => 'Grenzwerte';

  @override
  String get settingsTabApplication => 'Anwendung';

  @override
  String get settingsAdd => 'Hinzufügen';

  @override
  String get settingsRemove => 'Entfernen';

  @override
  String get settingsDownload => 'Herunterladen';

  @override
  String get settingsRetry => 'Wiederholen';

  @override
  String get settingsPreview => 'Vorschau';

  @override
  String get settingsNone => 'Keine';

  @override
  String get settingsLicenseInfo =>
      'In den USA benötigen Sie eine Amateurfunklizenz, um zu senden. Weitere Informationen zum Erwerb einer Lizenz finden Sie auf der ARRL-Website.';

  @override
  String get settingsCallSignStationId => 'Rufzeichen und Stations-ID';

  @override
  String get settingsCallSign => 'Rufzeichen';

  @override
  String get settingsCallSignHint => 'z. B. W1AW';

  @override
  String get settingsStationId => 'Stations-ID';

  @override
  String get settingsAllowTransmit => 'Dieser Anwendung das Senden erlauben';

  @override
  String get settingsCallSignHelp =>
      'Geben Sie ein gültiges Rufzeichen (mindestens 3 Zeichen) ein, um das Senden zu aktivieren';

  @override
  String get settingsLocation => 'Standort';

  @override
  String get settingsLocationInfo =>
      'Wählen Sie, woher Ihr aktueller Standort stammt. Er wird an das Funkgerät gesendet und für APRS-IS und die Satellitenverfolgung verwendet.';

  @override
  String get settingsLocationSourceGps =>
      'Vom GPS (Funkgerät oder serielles GPS)';

  @override
  String get settingsLocationSourceManual => 'Manuell festlegen';

  @override
  String get settingsLocationSourcePhone => 'Standort dieses Geräts verwenden';

  @override
  String get settingsLocationPhoneDenied =>
      'Der Standortzugriff wurde verweigert oder ist nicht verfügbar. HTCommander kann den Standort dieses Geräts nicht verwenden.';

  @override
  String get settingsLocationPhoneOpenSettings => 'Einstellungen öffnen';

  @override
  String get settingsLocationLatitude => 'Breitengrad';

  @override
  String get settingsLocationLongitude => 'Längengrad';

  @override
  String get settingsLocationSelectOnMap => 'Auf Karte auswählen…';

  @override
  String get settingsLocationNotSet =>
      'Kein Standort festgelegt. Wählen Sie einen Standort auf der Karte aus.';

  @override
  String get locationPickerTitle => 'Standort auswählen';

  @override
  String get locationPickerHint =>
      'Verschieben und zoomen Sie die Karte, sodass die Markierung auf Ihrem Standort liegt, und drücken Sie dann OK.';

  @override
  String get settingsAprsIntro =>
      'Konfigurieren Sie die APRS-Routing-Pfade für die Paketübertragung.';

  @override
  String get settingsAprsRoutes => 'APRS-Routen';

  @override
  String get settingsAprsIsTitle => 'Internet-Gateway';

  @override
  String get settingsAprsIsIntro =>
      'Verbinden Sie sich mit dem APRS-IS-Netzwerk, um APRS-Pakete über das Internet zu senden und zu empfangen und Pakete zwischen Internet und HF weiterzuleiten.';

  @override
  String get settingsAprsIsNoCallSign =>
      'Legen Sie Ihr Rufzeichen auf der Registerkarte „Lizenz“ fest, um APRS-IS zu aktivieren.';

  @override
  String get settingsAprsIsEnable => 'APRS-IS aktivieren';

  @override
  String get settingsAprsIsPasscode => 'Zugangscode';

  @override
  String settingsAprsIsPasscodeFor(String callSign) {
    return 'Passcode für $callSign';
  }

  @override
  String get settingsAprsIsPasscodeHint =>
      'Geben Sie Ihren APRS-IS-Passcode ein';

  @override
  String get settingsAprsIsServer => 'Server';

  @override
  String get settingsAprsIsServerRegion => 'Serverregion';

  @override
  String get settingsAprsIsRegionWorldwide => 'Weltweit';

  @override
  String get settingsAprsIsRegionNorthAmerica => 'Nordamerika';

  @override
  String get settingsAprsIsRegionSouthAmerica => 'Südamerika';

  @override
  String get settingsAprsIsRegionEurope => 'Europa';

  @override
  String get settingsAprsIsRegionAsia => 'Asien';

  @override
  String get settingsAprsIsRegionOceania => 'Ozeanien';

  @override
  String get settingsAprsIsRegionCustom => 'Benutzerdefiniert';

  @override
  String get settingsAprsIsRange => 'Bereich';

  @override
  String get settingsAprsIsRangeOff => 'Nur Nachrichten an mich';

  @override
  String settingsAprsIsRangeMiles(int miles) {
    return '$miles Meilen';
  }

  @override
  String settingsAprsIsRangeKm(int km) {
    return '$km km';
  }

  @override
  String get settingsAprsIsCenter => 'Zentrum (letztes GPS)';

  @override
  String get settingsAprsIsNoPosition => 'Noch keine GPS-Position';

  @override
  String get settingsAprsIsRangeHelp =>
      'Empfangen Sie APRS-Verkehr innerhalb dieses Bereichs Ihrer letzten bestätigten GPS-Position, die von einem Funkgerät oder seriellen GPS stammt.';

  @override
  String get settingsAprsIsGateToRf =>
      'Internet-Nachrichten an HF weiterleiten (IGate)';

  @override
  String get settingsAprsIsGateToRfHelp =>
      'Übertragen Sie Nachrichten aus dem Internet auf HF für Stationen, die in der letzten Stunde lokal gehört wurden. Erfordert ein Funkgerät mit einem APRS-Kanal.';

  @override
  String get settingsAprsCloudNotifications =>
      'Push-Benachrichtigungen (aprs.meshcentral.com)';

  @override
  String get settingsAprsCloudNotificationsHelp =>
      'Registrieren Sie sich beim Server aprs.meshcentral.com, um APRS-Nachrichten, die an Ihre Station adressiert sind, als Push-Benachrichtigungen zu erhalten, auch wenn die App geschlossen ist. Erfordert aktiviertes APRS-IS mit einem gültigen Passcode.';

  @override
  String get settingsAprsFiTitle => 'APRS.fi-Nachladen';

  @override
  String get settingsAprsFiIntro =>
      'Geben Sie Ihren persönlichen aprs.fi-API-Schlüssel ein, um an Sie gerichtete APRS-Nachrichten abzurufen, die empfangen wurden, während diese App offline war. Die Nachrichten werden mit den bereits vorhandenen zusammengeführt.';

  @override
  String get settingsAprsFiApiKey => 'aprs.fi-API-Schlüssel';

  @override
  String get settingsAprsFiApiKeyHint =>
      'Geben Sie Ihren aprs.fi-API-Schlüssel ein';

  @override
  String get settingsAprsFiTestNoKey =>
      'Geben Sie zuerst einen API-Schlüssel ein.';

  @override
  String get settingsAprsFiTestNoCallSign =>
      'Legen Sie zuerst Ihr Rufzeichen fest.';

  @override
  String get settingsAprsFiTestMessagesTitle => 'APRS.fi-Testnachrichten';

  @override
  String settingsAprsFiTestSuccess(int count) {
    return 'Erfolg, $count Nachricht(en) gefunden.';
  }

  @override
  String get settingsEditRoute => 'Route bearbeiten';

  @override
  String get settingsEditRouteProtected =>
      'Die integrierte Route kann nicht bearbeitet werden';

  @override
  String get settingsDeleteRoute => 'Route löschen';

  @override
  String get settingsDeleteRouteProtected =>
      'Die integrierte Route kann nicht gelöscht werden';

  @override
  String get settingsMoveRouteUp => 'Nach oben';

  @override
  String get settingsMoveRouteDown => 'Nach unten';

  @override
  String get settingsCommsIntro =>
      'Konfigurieren Sie die Einstellungen für Spracherkennung und Sprachsynthese.';

  @override
  String get settingsSpeechToText => 'Spracherkennung';

  @override
  String get settingsSpeechAdvanced => 'Erweitert';

  @override
  String get settingsSpeechToTextInfo =>
      'Transkribiert empfangenes Funk-Audio in Text. Funktioniert vollständig offline auf diesem Gerät.';

  @override
  String get settingsSpeechFuzzyCallsigns =>
      'Bekannte Rufzeichen in endgültigen Transkripten vorschlagen';

  @override
  String get settingsSpeechFuzzyCallsignsHelp =>
      'Korrigiert wahrscheinliche Hörfehler nur, wenn genau eine bekannte Station passt. Gültige Rufzeichen bleiben unverändert.';

  @override
  String get settingsSpeechReplacements => 'Ersetzungen im Transkript';

  @override
  String get settingsSpeechReplacementsHelp =>
      'Geben Sie pro Zeile einen Ausdruck und seine Ersetzung ein, z. B. cue ess ell => QSL.';

  @override
  String get settingsSpeechReplacementsInvalid =>
      'Verwenden Sie in jeder Zeile einen anderen, nicht leeren Ausdruck, gefolgt von => und der Ersetzung.';

  @override
  String get settingsSpeechAlerts => 'Sprachbenachrichtigungen';

  @override
  String get settingsSpeechAlertsHelp =>
      'Benachrichtigen, wenn Ihr Rufzeichen oder ein beobachteter Begriff in einem fertigen Transkript erscheint, während HTCommander im Hintergrund läuft.';

  @override
  String get settingsSpeechAlertTerms =>
      'Beobachtete Rufzeichen und Schlüsselwörter';

  @override
  String get settingsSpeechAlertTermsHelp =>
      'Geben Sie pro Zeile ein Rufzeichen oder Schlüsselwort ein. Ihr konfiguriertes Rufzeichen wird immer berücksichtigt.';

  @override
  String get settingsSpeechAlertTermsInvalid =>
      'Verwenden Sie höchstens 64 Begriffe mit jeweils maximal 80 Zeichen.';

  @override
  String get settingsModel => 'Modell';

  @override
  String get settingsRecognitionLanguage => 'Erkennungssprache';

  @override
  String get settingsRecognitionLanguageHelp =>
      'Sprachänderungen werden beim nächsten Start der Engine wirksam.';

  @override
  String get settingsStatus => 'Status';

  @override
  String settingsModelInstalled(String suffix) {
    return 'Modell installiert$suffix';
  }

  @override
  String settingsDownloadingModelPct(String percent) {
    return 'Modell wird heruntergeladen… $percent %';
  }

  @override
  String get settingsDownloadingModel => 'Modell wird heruntergeladen…';

  @override
  String settingsInstallingModelPct(String percent) {
    return 'Modell wird installiert… $percent %';
  }

  @override
  String get settingsInstallingModel => 'Modell wird installiert…';

  @override
  String get settingsModelInstallError =>
      'Das Modell konnte nicht installiert werden.';

  @override
  String settingsModelNotDownloaded(String downloadLabel) {
    return 'Modell nicht heruntergeladen. $downloadLabel erfolgt nur einmal und wird auf diesem Gerät zwischengespeichert.';
  }

  @override
  String settingsBytesOf(String received, String total) {
    return '$received von $total';
  }

  @override
  String get settingsRemoveSttModelTitle => 'Spracherkennungsmodell entfernen?';

  @override
  String settingsRemoveSttModelBody(String name) {
    return 'Das heruntergeladene Modell „$name“ wird entfernt, um Speicherplatz freizugeben. Es wird beim nächsten Gebrauch erneut heruntergeladen.';
  }

  @override
  String get settingsTextToSpeech => 'Sprachsynthese';

  @override
  String get settingsTextToSpeechInfo =>
      'Wird beim Senden von Text im Modus „Sprache“ auf der Registerkarte Kommunikation verwendet.';

  @override
  String get settingsTtsUnavailableTitle =>
      'Sprachsynthese ist nicht verfügbar';

  @override
  String get settingsVoice => 'Stimme';

  @override
  String get settingsSpeechRate => 'Sprechgeschwindigkeit';

  @override
  String get settingsPitch => 'Tonhöhe';

  @override
  String get settingsLoadingVoices => 'Stimmen werden geladen…';

  @override
  String get settingsSystemDefault => 'Systemstandard';

  @override
  String get settingsLangAutoDetect => 'Automatische Erkennung';

  @override
  String get settingsLangChinese => 'Chinesisch';

  @override
  String get settingsLangJapanese => 'Japanisch';

  @override
  String get settingsLangKorean => 'Koreanisch';

  @override
  String get settingsLangCantonese => 'Kantonesisch';

  @override
  String get settingsWinlinkIntro =>
      'Konfigurieren Sie die Winlink-Nachrichteneinstellungen für E-Mail über Funk.';

  @override
  String get settingsWinlinkAccount => 'Winlink-Konto';

  @override
  String get settingsAccount => 'Konto';

  @override
  String get settingsWinlinkAccountHelp =>
      'Basierend auf Ihrem Rufzeichen auf der Registerkarte Lizenz';

  @override
  String get settingsPassword => 'Passwort';

  @override
  String settingsPasswordFor(String account) {
    return 'Passwort für $account';
  }

  @override
  String get settingsUseStationIdWinlink => 'Stations-ID für Winlink verwenden';

  @override
  String get settingsWinlinkGzipCompression =>
      'GZIP-Komprimierung mit kompatiblen Stationen verwenden';

  @override
  String get settingsWinlinkGzipCompressionHelp =>
      'GZIP wird nur verwendet, wenn die Gegenstation es ebenfalls unterstützt. Alle anderen Stationen verwenden weiterhin die Standard-Winlink-Komprimierung.';

  @override
  String get settingsEchoLinkIntro =>
      'Konfigurieren Sie EchoLink, um über das Internet mit anderen Stationen zu kommunizieren.';

  @override
  String get settingsEchoLinkAccount => 'EchoLink-Konto';

  @override
  String get settingsEchoLinkAccountHelp =>
      'Basierend auf Ihrem Rufzeichen auf der Registerkarte Lizenz';

  @override
  String get settingsEchoLinkPasswordKeepBlank =>
      'Leer lassen, um Ihr aktuelles Passwort beizubehalten.';

  @override
  String get settingsEchoLinkLocation => 'Standort';

  @override
  String get settingsEchoLinkLocationHelp =>
      'Wird anderen Stationen im Verzeichnis angezeigt, z. B. Ihre Stadt und Ihr Bundesland.';

  @override
  String get settingsEchoLinkProxyTitle => 'Netzwerkverbindung';

  @override
  String get settingsEchoLinkProxyHelp =>
      'Verwenden Sie einen EchoLink-Proxy, um sich aus Netzwerken zu verbinden, die direkten EchoLink-Verkehr blockieren, etwa Mobilfunk hinter Carrier-Grade-NAT (CGNAT).';

  @override
  String get settingsEchoLinkProxyEnable =>
      'Über einen EchoLink-Proxy verbinden';

  @override
  String get settingsEchoLinkProxyAuto =>
      'Öffentlichen Proxy automatisch auswählen';

  @override
  String get settingsEchoLinkProxyAutoHelp =>
      'Wählt einen verfügbaren öffentlichen Proxy für Sie aus und verbindet sich mit einem anderen, falls einer belegt ist. Deaktivieren Sie dies, um unten einen bestimmten Proxy einzugeben.';

  @override
  String get settingsEchoLinkProxyHost => 'Proxy-Host';

  @override
  String get settingsEchoLinkProxyPort => 'Port';

  @override
  String get settingsEchoLinkProxyPassword => 'Proxy-Passwort';

  @override
  String get settingsEchoLinkProxyPasswordHelp =>
      'Geben Sie PUBLIC ein, um einen öffentlichen Proxy zu verwenden. Verfügbare öffentliche Proxys unter www.echolink.org/proxylist.jsp.';

  @override
  String get settingsEchoLinkNoCallSign =>
      'Geben Sie Ihr Rufzeichen auf der Registerkarte Lizenz ein, um EchoLink zu aktivieren.';

  @override
  String get settingsEchoLinkTestSuccess => 'Die Anmeldedaten sind gültig.';

  @override
  String get settingsEchoLinkTestBadPassword => 'Falsches Passwort.';

  @override
  String get settingsEchoLinkTestValidation =>
      'Ihr Rufzeichen wird von EchoLink überprüft. Dies kann bis zu einen Tag dauern.';

  @override
  String get settingsEchoLinkTestUnreachable =>
      'Der EchoLink-Verzeichnisserver konnte nicht erreicht werden.';

  @override
  String get settingsEchoLinkTestInconclusive =>
      'Die Anmeldedaten konnten nicht überprüft werden. Weitere Informationen finden Sie im Debug-Protokoll der Serverantwort.';

  @override
  String get settingsEchoLinkCreateAccount => 'Neues EchoLink-Konto erstellen';

  @override
  String get settingsEchoLinkCreateAccountHelp =>
      'Sie haben noch kein EchoLink-Konto? Registrieren Sie Ihr Rufzeichen mit einer E-Mail-Adresse und einem neuen Passwort.';

  @override
  String get settingsEchoLinkCreateAccountButton => 'Konto erstellen';

  @override
  String get settingsEchoLinkCreateAccountTitle => 'EchoLink-Konto erstellen';

  @override
  String settingsEchoLinkCreateAccountIntro(String callsign) {
    return 'Registrieren Sie $callsign bei EchoLink. Nachdem Ihr Konto erstellt wurde, müssen Sie Ihr Rufzeichen durch einen Lizenznachweis bestätigen, bevor Sie sich verbinden können.';
  }

  @override
  String get settingsEchoLinkEmail => 'E-Mail';

  @override
  String get settingsEchoLinkEmailInvalid =>
      'Geben Sie eine gültige E-Mail-Adresse ein.';

  @override
  String get settingsEchoLinkNewPassword => 'Neues Passwort';

  @override
  String get settingsEchoLinkConfirmPassword => 'Passwort bestätigen';

  @override
  String get settingsEchoLinkPasswordMismatch =>
      'Die Passwörter stimmen nicht überein.';

  @override
  String get settingsEchoLinkCreating => 'Konto wird erstellt…';

  @override
  String get settingsEchoLinkAccountCreated =>
      'Konto erstellt. Bestätigen Sie Ihr Rufzeichen, um es zu aktivieren.';

  @override
  String get settingsEchoLinkAccountAlreadyValid =>
      'Dieses Rufzeichen ist bereits registriert und einsatzbereit.';

  @override
  String get settingsEchoLinkAccountExists =>
      'Dieses Rufzeichen ist bereits mit einem anderen Passwort registriert. Geben Sie Ihr vorhandenes Passwort ein oder setzen Sie es auf der EchoLink-Website zurück.';

  @override
  String get settingsEchoLinkValidatePrompt =>
      'Ihr Konto wurde erstellt. Sie müssen nun Ihr Rufzeichen durch einen Lizenznachweis auf der EchoLink-Website bestätigen. Jetzt öffnen?';

  @override
  String get settingsEchoLinkValidateNow => 'Jetzt bestätigen';

  @override
  String get settingsServersIntro =>
      'Konfigurieren Sie die Einstellungen für lokale Server.';

  @override
  String get settingsLocalServers => 'Lokale Server';

  @override
  String get settingsEnableWebServer => 'Webserver aktivieren';

  @override
  String get settingsWebServerPassword => 'Webzugriffspasswort';

  @override
  String get settingsWebServerPasswordHint =>
      'Leer lassen, um das aktuelle Passwort beizubehalten';

  @override
  String get settingsWebServerRequireAuth => 'Authentifizierung verlangen';

  @override
  String get settingsWebServerNoAuthWarning =>
      'Jeder, der den Server erreichen kann, kann HTCommander ohne Anmeldung nutzen.';

  @override
  String get settingsWebServerPasswordHelp =>
      'Verwenden Sie für den Fernzugriff HTTPS und ein Passwort mit mindestens 12 Zeichen.';

  @override
  String get settingsWebServerLocalOnly => 'Nur auf diesem PC erreichbar';

  @override
  String get settingsWebServerLocalOnlyHelp =>
      'Für ein HTTPS-Gateway auf diesem PC. Andere Geräte im LAN können keine direkte Verbindung herstellen; das lokale Gateway kann Anfragen weiterhin weiterleiten.';

  @override
  String get settingsWebServerPasswordRequired =>
      'Legen Sie ein Passwort mit mindestens 12 Zeichen fest, um die Authentifizierung zu aktivieren.';

  @override
  String get settingsEnableAgentApi =>
      'Testagenten zulassen (Automatisierungs-API)';

  @override
  String agentControlActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Testagenten steuern diese Station',
      one: 'Ein Testagent steuert diese Station',
    );
    return '$_temp0';
  }

  @override
  String agentControlActiveRadios(int count, String radios) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Testagenten steuern diese Station',
      one: 'Ein Testagent steuert diese Station',
    );
    return '$_temp0 - Funkgeräte: $radios';
  }

  @override
  String get agentControlStop => 'Stoppen & deaktivieren';

  @override
  String get settingsAgentApiToken => 'Token:';

  @override
  String get settingsAgentApiCopyToken => 'Token kopieren';

  @override
  String get settingsAgentApiNewToken => 'Neues Token erzeugen';

  @override
  String get settingsAgentApiTokenCopied =>
      'Agenten-Token in die Zwischenablage kopiert';

  @override
  String get settingsAgentApiWarning =>
      'Clients mit diesem Token können die Paketaufzeichnung und Protokolle dieser Station lesen, Funkgeräte sperren, die BBS betreiben und XARA-Verbindungen herstellen, die Aussendungen auslösen. Solange ein Agent verbunden ist, wird ein Banner mit einer Stopp-Schaltfläche angezeigt. Teilen Sie das Token nur mit vertrauenswürdigen Tools und machen Sie den Webserver-Port niemals über das Internet zugänglich.';

  @override
  String get settingsPort => 'Port:';

  @override
  String get settingsEnableAgwpeServer => 'AGWPE-Server aktivieren';

  @override
  String get settingsEnableSmtpServer => 'Lokalen SMTP-Server aktivieren';

  @override
  String get settingsEnablePop3Server => 'Lokalen POP3-Server aktivieren';

  @override
  String get settingsMailServerPassword => 'Passwort der Mail-Brücke';

  @override
  String get settingsMailServerCopyPassword =>
      'Passwort der Mail-Brücke kopieren';

  @override
  String get settingsMailServerNewPassword =>
      'Neues Passwort der Mail-Brücke erzeugen';

  @override
  String get settingsMailServerPasswordCopied =>
      'Passwort der Mail-Brücke kopiert';

  @override
  String settingsMailServerNote(String account) {
    return 'Nur Desktop. Mit 127.0.0.1 verbinden und Sicherheit auf Keine setzen. E-Mail-Adresse und Benutzername: $account@winlink.org. Dieses Brückenpasswort verwenden, nicht das Winlink-Passwort. SMTP stellt Nachrichten bis zur Winlink-Synchronisierung in die Warteschlange. POP3 zeigt den Posteingang; Nachrichten auf dem Server belassen, um sie in HTCommander zu behalten. Löschungen im Client verschieben Nachrichten in den Papierkorb.';
  }

  @override
  String get settingsMailServerInvalidSettings =>
      'Rufzeichen, Brückenpasswort mit mindestens 12 druckbaren ASCII-Zeichen und Ports zwischen 1 und 65535 festlegen. Aktivierte SMTP- und POP3-Server müssen verschiedene Ports verwenden.';

  @override
  String get settingsEnableBbsWebServer => 'HTTP-BBS-Server aktivieren';

  @override
  String get settingsBbsWebServerNote =>
      'Stellt ein Web-Terminal bereit, über das sich jeder, der diesen Port erreicht, mit einem gültigen Rufzeichen mit der BBS verbinden kann. Es ist kein Passwort erforderlich.';

  @override
  String get settingsHomeAssistant => 'Home Assistant';

  @override
  String get settingsHomeAssistantDescription =>
      'Verbundene Funkgeräte über MQTT in Home Assistant anzeigen. BSS-Pakete und optionale Rohpakete werden ebenfalls gesendet.';

  @override
  String get settingsEnableHomeAssistant => 'Home Assistant aktivieren';

  @override
  String get settingsHomeAssistantMqttUrl => 'MQTT-URL';

  @override
  String get settingsHomeAssistantUsername => 'Benutzername';

  @override
  String get settingsHomeAssistantPassword => 'Passwort';

  @override
  String get settingsHomeAssistantPublishPackets =>
      'Alle Paketdaten einschließlich Rufzeichen und Standorten veröffentlichen';

  @override
  String get settingsHomeAssistantPublishTrackers =>
      'Karten-Tracker für BSS-Stationen mit Standort erstellen';

  @override
  String get settingsHomeAssistantTestSuccess =>
      'Erfolg: Mit Broker verbunden.';

  @override
  String get settingsMapIntroGps =>
      'Konfigurieren Sie die Datenquellen für GPS und Flugzeugverfolgung.';

  @override
  String get settingsMapIntroNoGps =>
      'Konfigurieren Sie die Datenquellen für die Flugzeugverfolgung.';

  @override
  String get settingsGpsSerialPort => 'GPS-Seriellport';

  @override
  String get settingsSerialPort => 'Serieller Port';

  @override
  String get settingsBaudRate => 'Baudrate';

  @override
  String get settingsShareGpsLocation => 'Serielle GPS-Position teilen';

  @override
  String get settingsShareGpsLocationHelp =>
      'Sendet die serielle GPS-Position an das verbundene Funkgerät, damit es Ihre aktuelle Position sendet.';

  @override
  String get settingsAirplaneTracking => 'Flugzeugverfolgung (dump1090)';

  @override
  String get settingsServerUrl => 'Server-URL';

  @override
  String get settingsTestConnection => 'Verbindung testen';

  @override
  String get settingsTest => 'Testen';

  @override
  String get settingsTestTesting => 'Test läuft...';

  @override
  String get settingsTestEmptyAddress =>
      'Fehlgeschlagen: Serveradresse ist leer';

  @override
  String settingsTestFailedHttp(int code) {
    return 'Fehlgeschlagen: HTTP $code';
  }

  @override
  String settingsTestSuccess(int count) {
    return 'Erfolgreich, $count Flugzeug(e) gefunden.';
  }

  @override
  String get settingsTestUnexpectedJson =>
      'Fehlgeschlagen: unerwartetes JSON-Format';

  @override
  String get settingsTestTimedOut => 'Fehlgeschlagen: Zeitüberschreitung';

  @override
  String get settingsTestInvalidJson =>
      'Fehlgeschlagen: ungültige JSON-Antwort';

  @override
  String get settingsTestFailed => 'Fehlgeschlagen';

  @override
  String get settingsRepeaterBookTokenRequired =>
      'Geben Sie zum Testen ein RepeaterBook-Token ein.';

  @override
  String settingsRepeaterBookTokenSuccess(int count) {
    return 'Das RepeaterBook-Token funktioniert. $count Relais zurückgegeben.';
  }

  @override
  String settingsRepeaterBookTokenFailure(String details) {
    return 'RepeaterBook-Test fehlgeschlagen: $details';
  }

  @override
  String get settingsTestConnectionFailedTitle =>
      'Verbindungstest fehlgeschlagen';

  @override
  String get settingsLimitsIntro =>
      'Begrenzen Sie die Anzahl der zwischen den Starts beibehaltenen Verlaufseinträge. Auf „Unbegrenzt“ setzen, um alles zu behalten.';

  @override
  String get settingsHistoryLimits => 'Verlaufslimits';

  @override
  String get chatHistory => 'Gespeicherter Verlauf';

  @override
  String get chatShowMore => 'Mehr anzeigen';

  @override
  String get chatReadMore => 'Weiterlesen';

  @override
  String get settingsUnlimited => 'Unbegrenzt';

  @override
  String get settingsLimitAprsMessages => 'APRS-Nachrichten';

  @override
  String get settingsLimitPackets => 'Pakete';

  @override
  String get settingsLimitSstvImages => 'SSTV-Bilder';

  @override
  String get settingsLimitCommEvents => 'Kommunikationsereignisse';

  @override
  String get settingsLimitAudioRecordings => 'Audioaufnahmen';

  @override
  String settingsRecordingStorageUsed(String size) {
    return 'Belegter Speicherplatz: $size';
  }

  @override
  String get settingsRecordingLimitWarning =>
      'Die ältesten Aufnahmen werden gelöscht';

  @override
  String settingsLimitCurrent(int count) {
    return 'Aktuell: $count';
  }

  @override
  String settingsLimitItemsDeleted(int count) {
    return '$count Einträge werden gelöscht';
  }

  @override
  String get settingsDeleteHistoryTitle => 'Verlaufseinträge löschen?';

  @override
  String settingsDeleteHistoryBody(String items) {
    return 'Diese Limits löschen dauerhaft die ältesten Einträge:\n\n$items\n\nDiese Aktion kann nicht rückgängig gemacht werden.';
  }

  @override
  String settingsDeleteAprsMessages(int count) {
    return '$count APRS-Nachrichten';
  }

  @override
  String settingsDeletePackets(int count) {
    return '$count Pakete';
  }

  @override
  String settingsDeleteSstvImages(int count) {
    return '$count SSTV-Bilder';
  }

  @override
  String settingsDeleteCommEvents(int count) {
    return '$count Kommunikationsereignisse';
  }

  @override
  String get settingsAddAprsRoute => 'APRS-Route hinzufügen';

  @override
  String get settingsEditAprsRoute => 'APRS-Route bearbeiten';

  @override
  String get settingsName => 'Name';

  @override
  String get settingsNameHint => 'z. B. Standard';

  @override
  String get settingsDuplicateRoute =>
      'Eine Route mit diesem Namen existiert bereits.';

  @override
  String get settingsPath => 'Pfad';

  @override
  String get commonError => 'Fehler';

  @override
  String get commonConnect => 'Verbinden';

  @override
  String get commonDisconnect => 'Trennen';

  @override
  String get commonRename => 'Umbenennen';

  @override
  String get commonRemove => 'Entfernen';

  @override
  String connectScanError(String error) {
    return 'Suche nach Bluetooth-Geräten fehlgeschlagen: $error';
  }

  @override
  String get connectUnsupportedBluetoothRadio =>
      'Das ausgewählte Bluetooth-Gerät ist kein kompatibles Funkgerät. Wählen Sie ein anderes Gerät aus.';

  @override
  String get connectNoRadiosTitle => 'Keine Funkgeräte gefunden';

  @override
  String get connectNoRadiosBody =>
      'Es wurde kein kompatibles Funkgerät gefunden.\n\nStellen Sie sicher, dass Ihr Funkgerät eingeschaltet und Bluetooth aktiviert ist.';

  @override
  String get connectAllConnectedTitle => 'Alle verbunden';

  @override
  String get connectAllConnectedBody =>
      'Alle erkannten Funkgeräte sind bereits verbunden.';

  @override
  String get connectBluetoothOffTitle => 'Bluetooth nicht verfügbar';

  @override
  String get connectBluetoothOffBody =>
      'Bluetooth ist nicht verfügbar oder deaktiviert.\n\nBitte aktivieren Sie Bluetooth in den Einstellungen Ihres Geräts und versuchen Sie es erneut.';

  @override
  String get connectBluetoothUnauthorizedBody =>
      'HTCommander hat keine Berechtigung, Bluetooth zu verwenden.\n\n?ffnen Sie die Einstellungen, w?hlen Sie HTCommander aus, erlauben Sie den Bluetooth-Zugriff und versuchen Sie es erneut.';

  @override
  String get radioConnectionTitle => 'Funkgerät-Verbindung';

  @override
  String get radioConnectionEmpty =>
      'Keine kompatiblen Funkgeräte gefunden.\nStellen Sie sicher, dass Ihr Funkgerät eingeschaltet und Bluetooth aktiviert ist.';

  @override
  String get radioConnectionInternet => 'Internet';

  @override
  String get radioRenameTitle => 'Funkgerät umbenennen';

  @override
  String get radioRenamePrompt =>
      'Geben Sie einen benutzerdefinierten Namen für dieses Funkgerät ein:';

  @override
  String get radioRenameHint =>
      'Leer lassen, um den Standardnamen zu verwenden';

  @override
  String get updateTitle => 'Software-Update';

  @override
  String get updateChecking => 'Suche nach Updates...';

  @override
  String updateVersionAvailable(String version) {
    return 'Version $version ist verfügbar.';
  }

  @override
  String updateFreshDownload(String version) {
    return 'Version $version erfordert einen erneuten Download.';
  }

  @override
  String updateUnsupported(String version) {
    return 'Diese Version wird nicht mehr unterstützt. Aktualisieren Sie auf $version.';
  }

  @override
  String get updateUpToDate => 'Sie verwenden die neueste Version.';

  @override
  String updateCheckFailed(String error) {
    return 'Suche nach Updates fehlgeschlagen: $error';
  }

  @override
  String get updateDownloading => 'Update wird heruntergeladen...';

  @override
  String get updateDownloaded =>
      'Update heruntergeladen. Bereit zur Installation.';

  @override
  String updateDownloadFailed(String error) {
    return 'Download fehlgeschlagen: $error';
  }

  @override
  String updateInstallFailed(String error) {
    return 'Installation fehlgeschlagen: $error';
  }

  @override
  String updateDiagnosticsLog(String path) {
    return 'Wenn das Update nicht abgeschlossen wird, sehen Sie im Diagnoseprotokoll nach:\n$path';
  }

  @override
  String get updateInstallRestart => 'Installieren und neu starten';

  @override
  String get updateCheckAgain => 'Erneut prüfen';

  @override
  String get regionsTitle => 'Regionen umbenennen';

  @override
  String regionsMaxChars(int count) {
    return 'Regionsnamen können bis zu $count Zeichen lang sein.';
  }

  @override
  String regionLabel(int number) {
    return 'Region $number';
  }

  @override
  String get gpsInfoTitle => 'GPS-Informationen';

  @override
  String get gpsSectionConnection => 'Verbindung';

  @override
  String get gpsSectionFix => 'GPS-Fix';

  @override
  String get gpsSectionPosition => 'Position';

  @override
  String get gpsSectionMotion => 'Bewegung';

  @override
  String get gpsSectionTime => 'Zeit';

  @override
  String get gpsPortStatus => 'Portstatus';

  @override
  String get gpsNotConfigured => 'Nicht konfiguriert';

  @override
  String get gpsOpenReceiving => 'Geöffnet — Daten werden empfangen';

  @override
  String get gpsPermDeniedLinux =>
      'Zugriff verweigert — fügen Sie Ihren Benutzer zur Gruppe „dialout“ hinzu (sudo usermod -aG dialout \$USER), melden Sie sich dann ab und wieder an.';

  @override
  String get gpsPermDenied =>
      'Zugriff verweigert — die Anwendung kann nicht auf diesen Port zugreifen.';

  @override
  String get gpsPortError =>
      'Portfehler — der serielle Port konnte nicht geöffnet werden.';

  @override
  String get gpsFix => 'Fix';

  @override
  String get gpsFixQuality => 'Fix-Qualität';

  @override
  String get gpsSatellites => 'Satelliten';

  @override
  String get gpsNoData => 'Keine Daten';

  @override
  String get gpsActive => 'Aktiv';

  @override
  String get gpsNoFix => 'Kein Fix';

  @override
  String get gpsQualGps => 'GPS-Fix (1)';

  @override
  String get gpsQualDgps => 'DGPS-Fix (2)';

  @override
  String get gpsQualInvalid => 'Ungültig (0)';

  @override
  String gpsQualUnknown(int quality) {
    return '$quality (unbekannt)';
  }

  @override
  String get gpsLatitude => 'Breitengrad';

  @override
  String get gpsLatitudeDms => 'Breitengrad (DMS)';

  @override
  String get gpsLongitude => 'Längengrad';

  @override
  String get gpsLongitudeDms => 'Längengrad (DMS)';

  @override
  String get gpsAltitude => 'Höhe';

  @override
  String get gpsSpeed => 'Geschwindigkeit';

  @override
  String get gpsHeading => 'Kurs';

  @override
  String get gpsTimeUtc => 'GPS-Zeit (UTC)';

  @override
  String get gpsDate => 'GPS-Datum';

  @override
  String get gpsLastUpdate => 'Letzte Aktualisierung';

  @override
  String get trustedDevicesTitle => 'Vertrauenswürdige Geräte';

  @override
  String get trustedRemoveTitle => 'Vertrauenswürdiges Gerät entfernen';

  @override
  String trustedRemoveMessage(String name) {
    return '„$name“ aus der Liste der vertrauenswürdigen Geräte des Funkgeräts entfernen?';
  }

  @override
  String get trustedNoDevices => 'Keine vertrauenswürdigen Geräte gefunden.';

  @override
  String get pfConfigTitle => 'Tasten konfigurieren';

  @override
  String get pfSaveToRadio => 'Auf Funkgerät speichern';

  @override
  String get pfNoRadio => 'Kein Funkgerät verbunden.';

  @override
  String get pfNoButtons =>
      'Dieses Funkgerät meldet keine programmierbaren Tasten.';

  @override
  String get pfIntro =>
      'Wählen Sie für jede programmierbare Taste die Aktion für jeden Tastendruck-Typ. Änderungen werden beim Speichern auf das Funkgerät geschrieben.';

  @override
  String pfButtonLabel(int number) {
    return 'Taste $number';
  }

  @override
  String get pfActionShort => 'Kurzer Druck';

  @override
  String get pfActionLong => 'Langer Druck';

  @override
  String get pfActionVeryLong => 'Sehr langer Druck';

  @override
  String get pfActionVeryVeryLong => 'Sehr sehr langer Druck';

  @override
  String get pfActionDouble => 'Doppelter Druck';

  @override
  String get pfActionTriple => 'Dreifacher Druck';

  @override
  String get pfActionRepeat => 'Wiederholung';

  @override
  String get pfActionPressDown => 'Gedrückt halten';

  @override
  String get pfActionRelease => 'Loslassen';

  @override
  String get pfActionLongRelease => 'Langes Loslassen';

  @override
  String get pfActionVeryLongRelease => 'Sehr langes Loslassen';

  @override
  String get pfActionVeryVeryLongRelease => 'Sehr sehr langes Loslassen';

  @override
  String pfActionUnknown(int action) {
    return 'Aktion $action';
  }

  @override
  String get pfEffectDisabled => 'Deaktiviert';

  @override
  String get pfEffectAlarm => 'Alarm';

  @override
  String get pfEffectAlarmAndMute => 'Alarm und Stummschaltung';

  @override
  String get pfEffectToggleOffline => 'Offline umschalten';

  @override
  String get pfEffectToggleRadioTx => 'Funksenden umschalten';

  @override
  String get pfEffectToggleTxPower => 'Sendeleistung umschalten';

  @override
  String get pfEffectToggleFm => 'FM-Radio umschalten';

  @override
  String get pfEffectPrevChannel => 'Vorheriger Kanal';

  @override
  String get pfEffectNextChannel => 'Nächster Kanal';

  @override
  String get pfEffectTCall => 'T-Ton (1750 Hz)';

  @override
  String get pfEffectPrevRegion => 'Vorherige Region';

  @override
  String get pfEffectNextRegion => 'Nächste Region';

  @override
  String get pfEffectToggleChScan => 'Kanalsuchlauf umschalten';

  @override
  String get pfEffectMainPtt => 'Haupt-PTT';

  @override
  String get pfEffectSubPtt => 'Neben-PTT';

  @override
  String get pfEffectToggleMonitor => 'Monitor umschalten';

  @override
  String get pfEffectBtPairing => 'Bluetooth-Kopplung';

  @override
  String get pfEffectToggleDoubleCh => 'Doppelkanal umschalten';

  @override
  String get pfEffectToggleAbCh => 'A/B-Kanal umschalten';

  @override
  String get pfEffectSendLocation => 'Position senden';

  @override
  String get pfEffectOneClickLink => 'Ein-Klick-Verbindung';

  @override
  String get pfEffectVolDown => 'Lautstärke verringern';

  @override
  String get pfEffectVolUp => 'Lautstärke erhöhen';

  @override
  String get pfEffectToggleMute => 'Stummschaltung umschalten';

  @override
  String pfEffectUnknown(int effect) {
    return 'Unbekannt ($effect)';
  }

  @override
  String get importChannelsTitle => 'Kanäle importieren';

  @override
  String importChannelsTitleWith(String name) {
    return 'Kanäle importieren — $name';
  }

  @override
  String get importIntro =>
      'Ziehen Sie einen Kanal von links auf einen Steckplatz des Funkgeräts oder wählen Sie einen Kanal und einen Steckplatz aus und tippen Sie dann auf den Pfeil. Tippen Sie auf das Info-Symbol für Details. Kanäle werden nur dann auf das Funkgerät geschrieben, wenn Sie auf OK tippen.';

  @override
  String importOkCount(int count) {
    return 'OK ($count)';
  }

  @override
  String importImportedHeader(int count) {
    return 'Importiert ($count)';
  }

  @override
  String get importNoChannels => 'Keine importierten Kanäle.';

  @override
  String importRadioChannelsHeader(int count) {
    return 'Funkgerät-Kanäle ($count)';
  }

  @override
  String get importNoRadioChannels => 'Keine Funkgerät-Kanäle.';

  @override
  String get importMoveTooltip =>
      'Ausgewählten Kanal auf ausgewählten Steckplatz verschieben';

  @override
  String get importCopyAllTooltip =>
      'Alle importierten Kanäle 1:1 auf die Funkgerät-Steckplätze kopieren';

  @override
  String importChannelShort(int number) {
    return 'Kanal $number';
  }

  @override
  String get importClearTooltip => 'Ausstehende Zuweisung löschen';

  @override
  String get importChannelDetails => 'Kanaldetails';

  @override
  String get riTitle => 'Funkgerät-Informationen';

  @override
  String get riNoRadioConnected => 'Kein Funkgerät verbunden';

  @override
  String get riConnectPrompt =>
      'Verbinden Sie ein Funkgerät, um dessen Informationen anzuzeigen.';

  @override
  String riRadioFallback(int id) {
    return 'Funkgerät $id';
  }

  @override
  String get riSectionRadio => 'Funkgerät';

  @override
  String get riSectionDeviceInfo => 'Geräteinformationen';

  @override
  String get riSectionDeviceStatus => 'Gerätestatus';

  @override
  String get riSectionDeviceSettings => 'Geräteeinstellungen';

  @override
  String get riSectionBss => 'BSS-Einstellungen';

  @override
  String get riSectionPosition => 'Position';

  @override
  String get riSectionFreqRanges => 'Frequenzbereiche';

  @override
  String get riName => 'Name';

  @override
  String get riStatus => 'Status';

  @override
  String get riSettingsLabel => 'Einstellungen';

  @override
  String get riNoData => 'Keine Daten';

  @override
  String get riNoGpsData => 'Keine GPS-Daten';

  @override
  String get riNoGpsLock => 'Kein GPS-Fix';

  @override
  String get riGpsLocked => 'GPS-Fix erhalten';

  @override
  String get riTrue => 'Ja';

  @override
  String get riFalse => 'Nein';

  @override
  String get riPresent => 'Vorhanden';

  @override
  String get riNotPresent => 'Nicht vorhanden';

  @override
  String get riSupported => 'Unterstützt';

  @override
  String get riNotSupported => 'Nicht unterstützt';

  @override
  String get riCurrent => 'Aktuell';

  @override
  String get riOff => 'Aus';

  @override
  String riChannelValue(int number) {
    return 'Kanal $number';
  }

  @override
  String riSeconds(int count) {
    return '$count Sekunde(n)';
  }

  @override
  String riMeters(String value) {
    return '$value Meter';
  }

  @override
  String riDegrees(String value) {
    return '$value Grad';
  }

  @override
  String get riProductId => 'Produkt-ID';

  @override
  String get riVendorId => 'Hersteller-ID';

  @override
  String get riDmrSupport => 'DMR-Unterstützung';

  @override
  String get riGmrsSupport => 'GMRS-Unterstützung';

  @override
  String get riHardwareSpeaker => 'Hardware-Lautsprecher';

  @override
  String get riHardwareVersion => 'Hardware-Version';

  @override
  String get riSoftwareVersion => 'Software-Version';

  @override
  String get riRegionCount => 'Anzahl der Regionen';

  @override
  String get riMediumPower => 'Mittlere Leistung';

  @override
  String get riChannelCount => 'Anzahl der Kanäle';

  @override
  String get riNoaa => 'NOAA';

  @override
  String get riWeather => 'Wetter';

  @override
  String riWeatherChannel(int number) {
    return 'Wetter $number';
  }

  @override
  String get riBroadcastFm => 'UKW-Radio';

  @override
  String get riRadioLabel => 'Funkgerät';

  @override
  String get riVfo => 'VFO';

  @override
  String get riFreqRangeCount => 'Anzahl der Frequenzbereiche';

  @override
  String get riPowerOn => 'Eingeschaltet';

  @override
  String get riInTx => 'Sendet';

  @override
  String get riInRx => 'Empfängt';

  @override
  String get riDoubleChannelLabel => 'Doppelkanal';

  @override
  String get riScanning => 'Suchlauf';

  @override
  String get riCurrentChannelId => 'Aktuelle Kanal-ID';

  @override
  String get riGpsLockedLabel => 'GPS gesperrt';

  @override
  String get riHfpConnected => 'HFP verbunden';

  @override
  String get riAocConnected => 'AOC verbunden';

  @override
  String get riRssi => 'RSSI';

  @override
  String get riCurrentRegion => 'Aktuelle Region';

  @override
  String get riAccuracy => 'Genauigkeit';

  @override
  String get riReceivedTime => 'Empfangszeit';

  @override
  String get riGpsTimeLocal => 'GPS-Ortszeit';

  @override
  String get riGpsTimeUtcLabel => 'GPS-UTC-Zeit';

  @override
  String get tabDetach => 'Ablösen...';

  @override
  String get tabShow => 'Tab anzeigen';

  @override
  String get tabCustomize => 'Anpassen...';

  @override
  String get menuCustomizeTabs => 'Tabs anpassen...';

  @override
  String get commonSave => 'Speichern';

  @override
  String get radioReorder => 'Neu anordnen...';

  @override
  String get radioReorderTitle => 'Kanäle neu anordnen';

  @override
  String get radioReorderHint =>
      'Ziehe an den Griffen oder verwende die Pfeile, um die Kanalreihenfolge zu ändern.';

  @override
  String get radioReorderChanged =>
      'Die Kanalliste wurde geändert. Öffne den Dialog erneut, um es noch einmal zu versuchen.';

  @override
  String get tabCustomizeTitle => 'Tabs anpassen';

  @override
  String get tabCustomizeHint =>
      'Markieren Sie die anzuzeigenden Tabs und ziehen Sie die Griffe, um die Reihenfolge zu ändern. Manche Tabs erscheinen nur, wenn die entsprechende Funktion oder Ansicht verfügbar ist.';

  @override
  String get tabCustomizeKeepOne =>
      'Mindestens ein verfügbarer Tab muss sichtbar bleiben.';

  @override
  String get tabRestoreDefaults => 'Standardwerte wiederherstellen';

  @override
  String get tabClear => 'Löschen';

  @override
  String get tabSaveToFile => 'In Datei speichern...';

  @override
  String get commonNoRadioConnected => 'Kein Funkgerät verbunden.';

  @override
  String errorOpeningFileDialog(String error) {
    return 'Fehler beim Öffnen des Dateidialogs: $error';
  }

  @override
  String errorSavingFile(String error) {
    return 'Fehler beim Speichern der Datei: $error';
  }

  @override
  String get debugSaveTitle => 'Debug-Protokoll speichern';

  @override
  String debugLogSavedTo(String path) {
    return 'Debug-Protokoll gespeichert in $path';
  }

  @override
  String get debugShowBluetoothFrames => 'Bluetooth-Frames anzeigen';

  @override
  String get debugLoopbackMode => 'Loopback-Modus';

  @override
  String get debugQueryDeviceNames => 'Gerätenamen abfragen';

  @override
  String get debugRawCommand => 'Rohbefehl...';

  @override
  String get debugAutoScroll => 'Automatisches Scrollen';

  @override
  String get debugFirmwareUpdate => 'Firmware-Update...';

  @override
  String get debugShowBuiltInMenus => 'Integrierte Menüs anzeigen';

  @override
  String get packetsCopyHex => 'HEX-Paket kopieren';

  @override
  String get packetsHexCopied => 'HEX-Paket in die Zwischenablage kopiert';

  @override
  String get packetsCopyPackets => 'Pakete kopieren';

  @override
  String packetsCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Pakete in die Zwischenablage kopiert',
      one: '1 Paket in die Zwischenablage kopiert',
    );
    return '$_temp0';
  }

  @override
  String get packetsSaveTitle => 'Paketaufzeichnung speichern';

  @override
  String get packetsSaved => 'Paketaufzeichnung gespeichert';

  @override
  String packetsSavedTo(String path) {
    return 'Paketaufzeichnung gespeichert in $path';
  }

  @override
  String get packetsShowDecode => 'Paketdekodierung anzeigen';

  @override
  String get packetsEmpty => 'Keine Pakete aufgezeichnet';

  @override
  String get packetsColTime => 'Zeit';

  @override
  String get packetsColChannel => 'Kanal';

  @override
  String get packetsColRadio => 'Funkgerät';

  @override
  String get packetsColData => 'Daten';

  @override
  String get commonAdd => 'Hinzufügen';

  @override
  String get commonEdit => 'Bearbeiten';

  @override
  String get commonEditEllipsis => 'Bearbeiten...';

  @override
  String get commonAddEllipsis => 'Hinzufügen...';

  @override
  String get commonExportEllipsis => 'Exportieren...';

  @override
  String get commonImportEllipsis => 'Importieren...';

  @override
  String get contactsTypeGeneric => 'Generische Stationen';

  @override
  String get contactsTypeAprs => 'APRS-Stationen';

  @override
  String get contactsTypeTerminal => 'Terminal-Stationen';

  @override
  String get contactsTypeBbs => 'BBS-Stationen';

  @override
  String get contactsTypeWinlink => 'Winlink-Stationen';

  @override
  String get contactsTypeTorrent => 'Torrent-Stationen';

  @override
  String get contactsTypeAgwpe => 'AGWPE-Stationen';

  @override
  String get contactsTypeSms => 'SMS-/Telefon-Kontakte';

  @override
  String get contactsTypeEmail => 'E-Mail-Kontakte';

  @override
  String get contactsTypeMeshCore => 'MeshCore-Benutzer';

  @override
  String get contactsExists =>
      'Eine Station mit diesem Rufzeichen und Typ existiert bereits';

  @override
  String get contactsRemovePrompt => 'Ausgewählte Station entfernen?';

  @override
  String get contactsNoExport => 'Keine Stationen zum Exportieren';

  @override
  String get contactsExportTitle => 'Stationen exportieren';

  @override
  String get contactsImportTitle => 'Stationen importieren';

  @override
  String contactsExported(int count) {
    return '$count Stationen exportiert';
  }

  @override
  String contactsImported(int count) {
    return '$count Stationen importiert';
  }

  @override
  String get contactsUnableOpen => 'Adressbuch kann nicht geöffnet werden';

  @override
  String get contactsInvalid => 'Ungültiges Adressbuch';

  @override
  String get contactsColCallsign => 'Rufzeichen';

  @override
  String get contactsColId => 'ID';

  @override
  String get contactsColName => 'Name';

  @override
  String get contactsColDescription => 'Beschreibung';

  @override
  String terminalHeaderWith(String callsign) {
    return 'Terminal - $callsign';
  }

  @override
  String get terminalNoRadio => 'Kein Funkgerät für die Verbindung verfügbar.';

  @override
  String get terminalShowCallsign => 'Rufzeichen anzeigen';

  @override
  String get terminalWordWrap => 'Zeilenumbruch';

  @override
  String get terminalWaitForConnection => 'Auf Verbindung warten...';

  @override
  String get terminalConnectLocalBbs => 'Mit lokalem BBS verbinden';

  @override
  String get terminalWaitingForConnection => 'Warte auf Verbindung...';

  @override
  String terminalConnectedFrom(String callsign) {
    return 'Verbunden von $callsign';
  }

  @override
  String get terminalSend => 'Senden';

  @override
  String terminalConnectedTo(String callsign) {
    return 'Mit $callsign verbunden';
  }

  @override
  String terminalConnectingTo(String callsign) {
    return 'Verbinde mit $callsign...';
  }

  @override
  String get terminalInvalidCallsignDest => 'Ungültiges Rufzeichen/Ziel';

  @override
  String get terminalInvalidCallsign => 'Ungültiges Rufzeichen';

  @override
  String get terminalNotConnected => 'Nicht verbunden';

  @override
  String get terminalBusy => 'Das Terminal wird bereits verwendet';

  @override
  String get terminalXaraRequiresAudio =>
      'Aktivieren Sie das Funkgeräte-Audio, um XARA zu verwenden. XARA ist im Web und unter iOS nicht verfügbar.';

  @override
  String get terminalXaraNoAnswer =>
      'Die XARA-Verbindung ist fehlgeschlagen oder hat das Zeitlimit überschritten.';

  @override
  String get terminalXaraLockTimeout =>
      'Das Funkgerät konnte nicht gesperrt und auf den Terminalkanal eingestellt werden.';

  @override
  String get terminalXaraDisconnectTimeout =>
      'Das Zeitlimit zum Trennen der XARA-Verbindung wurde überschritten; die Verbindung wurde abgebrochen.';

  @override
  String get terminalXaraPathInvalid =>
      'Geben Sie bis zu zwei gültige Digipeater-Rufzeichen ein, durch Kommas getrennt.';

  @override
  String terminalError(String error) {
    return 'Fehler: $error';
  }

  @override
  String get terminalBrotli =>
      'Brotli-komprimiertes Paket empfangen (nicht unterstützt)';

  @override
  String get terminalSendFile => 'Datei senden...';

  @override
  String get terminalSaveFileTitle => 'Empfangene Datei speichern';

  @override
  String get terminalCancelTransfer => 'Übertragung abbrechen';

  @override
  String get terminalTransferInProgress =>
      'Eine Dateiübertragung läuft bereits';

  @override
  String terminalSendingFile(String filename) {
    return 'Sende $filename...';
  }

  @override
  String terminalReceivingFile(String filename) {
    return 'Empfange $filename...';
  }

  @override
  String terminalFileSent(String filename) {
    return 'Datei gesendet: $filename';
  }

  @override
  String terminalFileReceived(String filename, int bytes) {
    return 'Datei empfangen: $filename ($bytes Bytes)';
  }

  @override
  String terminalFileTransferError(String message) {
    return 'Fehler bei der Dateiübertragung: $message';
  }

  @override
  String get audioSectionDevices => 'Geräte';

  @override
  String get audioRefreshDevices => 'Geräteliste aktualisieren';

  @override
  String get audioOutput => 'Ausgang';

  @override
  String get audioInput => 'Eingang';

  @override
  String get audioVolume => 'Lautstärke';

  @override
  String get audioSquelch => 'Rauschsperre';

  @override
  String get audioSectionComputer => 'Anwendung';

  @override
  String get audioApplication => 'Lautstärke';

  @override
  String get audioMaster => 'Master';

  @override
  String get audioMicGain => 'Mikrofonverstärkung';

  @override
  String get audioMicNotAvailable =>
      'Mikrofonaufnahme ist auf dieser Plattform nicht verfügbar.';

  @override
  String get audioMicNotSupported =>
      'Mikrofonaufnahme wird hier nicht unterstützt.';

  @override
  String get audioSpectRadio => 'Funk-Spektrograf';

  @override
  String get audioSpectMic => 'Mikrofon-Spektrograf';

  @override
  String get audioSpectNone => 'Spektrograf';

  @override
  String get audioSpectMenuNone => 'Kein Spektrograf';

  @override
  String audioSignalQuality(String protocol) {
    return '$protocol-Empfangsqualität';
  }

  @override
  String audioSignalAnalysis(String protocol) {
    return '$protocol-Signalanalyse';
  }

  @override
  String get audioDefault => 'Standard';

  @override
  String get audioMute => 'Stummschalten';

  @override
  String get audioUnmute => 'Stummschaltung aufheben';

  @override
  String get audioEnable => 'Aktivieren';

  @override
  String get audioDisable => 'Deaktivieren';

  @override
  String get audioNa => 'N/V';

  @override
  String get bbsCustomize => 'Anpassen...';

  @override
  String get bbsCustomizeTitle => 'BBS anpassen';

  @override
  String get bbsCustomizeGeneral => 'Allgemein';

  @override
  String get bbsCustomizeGames => 'Spiele';

  @override
  String get bbsCustomizeAprs => 'APRS';

  @override
  String get bbsWelcomeMessage => 'Willkommensnachricht';

  @override
  String get bbsWelcomeMessageHelp => 'Wird oben im BBS-Hauptmenü angezeigt.';

  @override
  String get bbsAnnouncement => 'Ankündigung';

  @override
  String get bbsAnnouncementEnable => 'Ankündigung aktivieren';

  @override
  String get bbsAnnouncementText => 'Ankündigungstext';

  @override
  String get bbsAnnouncementHelp =>
      'Fügt dem BBS-Menü eine Option [N]ews hinzu, die diesen Text anzeigt. Stationen werden beim Verbinden darauf hingewiesen.';

  @override
  String get bbsCallsignLookup => 'Rufzeichensuche';

  @override
  String get bbsCallsignLookupEnable => 'Rufzeichensuche aktivieren';

  @override
  String get bbsCallsignLookupHelp =>
      'Stationen können mit C <Rufzeichen> Lizenzdaten in der Offline-Rufzeichendatenbank nachschlagen, wenn eine Datenbank installiert ist.';

  @override
  String get bbsUploads => 'Uploads';

  @override
  String get bbsMaxUploadSize => 'Maximale Upload-Größe (KB)';

  @override
  String bbsMaxUploadSizeInvalid(int max) {
    return 'Geben Sie eine Größe zwischen 1 und $max KB ein';
  }

  @override
  String get bbsUploadsHelp =>
      'Stationen laden Dateien mit YAPP über eine AX.25-Verbindung oder über das Web-BBS hoch.';

  @override
  String get bbsDownloads => 'Downloads';

  @override
  String get bbsDownloadsHelp =>
      'Jede Datei im BBS-Dateibereich wird zum Download angeboten. Fügen Sie Dateien hinzu oder löschen Sie sie, um das Angebot festzulegen.';

  @override
  String get bbsManageFiles => 'Dateien verwalten...';

  @override
  String get bbsGamesEnable => 'Spiele aktivieren';

  @override
  String get bbsGamesHelp =>
      'Stationen listen Spiele mit G auf, starten eines mit G <Nummer> und beenden es mit QUIT.';

  @override
  String get bbsGameGuess => 'Zahlenraten';

  @override
  String get bbsGameHangman => 'Galgenmännchen';

  @override
  String get bbsGameMorse => 'Morse-Quiz';

  @override
  String get bbsGameTtt => 'Tic-Tac-Toe';

  @override
  String get bbsAprsMessagesEnable => 'APRS-Nachrichten aktivieren';

  @override
  String get bbsAprsMessagesHelp =>
      'Stationen können mit A die gehörten APRS-Nachrichten auflisten und mit AM die an sie gerichteten.';

  @override
  String get bbsAprsLookupEnable => 'APRS-Stationssuche aktivieren';

  @override
  String get bbsAprsLookupHelp =>
      'Stationen können mit AP <Rufzeichen> die zuletzt empfangene Position, den Kommentar und das Wetter einer APRS-Station abrufen.';

  @override
  String get bbsAprsHeardEnable => 'Liste gehörter APRS-Stationen aktivieren';

  @override
  String get bbsAprsHeardHelp =>
      'Stationen können mit AH die zuletzt gehörten APRS-Stationen auflisten.';

  @override
  String get bbsCustomizeWinlink => 'Winlink';

  @override
  String get bbsWinlinkGateway => 'Winlink-Gateway';

  @override
  String get bbsWinlinkGatewayEnable => 'Als Winlink-Gateway arbeiten';

  @override
  String get bbsWinlinkGatewayHelp =>
      'Verbindende Winlink-Stationen werden mit ihrem eigenen Rufzeichen über das Internet an das Winlink-CMS weitergeleitet. Wenn aus, oder wenn das CMS nicht erreichbar ist, wird die Post mit dem lokalen Postfach dieser Station ausgetauscht.';

  @override
  String get bbsCustomizeAccess => 'Zugriff';

  @override
  String get bbsAccessMode => 'Stationszugriff';

  @override
  String get bbsAccessOpen =>
      'Offen für alle Stationen, außer denen auf der Sperrliste';

  @override
  String get bbsAccessAllowListOnly => 'Nur Stationen auf der Erlaubnisliste';

  @override
  String get bbsAccessHelp =>
      'Ein Rufzeichen ohne SSID (N0CALL) gilt für alle SSIDs; mit SSID (N0CALL-7) nur für diese. Gilt für Funk- und Web-Verbindungen. Web-Rufzeichen werden nicht überprüft.';

  @override
  String get bbsAllowList => 'Erlaubnisliste';

  @override
  String get bbsDenyList => 'Sperrliste';

  @override
  String get bbsAccessCallsign => 'Rufzeichen';

  @override
  String get bbsAccessAdd => 'Hinzufügen';

  @override
  String get bbsAccessRemove => 'Entfernen';

  @override
  String get bbsAccessEmpty => 'Keine Stationen';

  @override
  String get bbsAccessInvalidCallsign => 'Gültiges Rufzeichen eingeben';

  @override
  String get bbsHeaderActive => 'BBS - Aktiv';

  @override
  String get bbsActivate => 'Aktivieren';

  @override
  String get bbsDeactivate => 'Deaktivieren';

  @override
  String get bbsViewTraffic => 'Datenverkehr anzeigen';

  @override
  String get bbsClearTraffic => 'Datenverkehr löschen';

  @override
  String get bbsClearStats => 'Statistiken löschen';

  @override
  String get bbsColCallSign => 'Rufzeichen';

  @override
  String get bbsColLastSeen => 'Zuletzt gesehen';

  @override
  String get bbsColStats => 'Statistiken';

  @override
  String get bbsTraffic => 'Datenverkehr';

  @override
  String get bbsJustNow => 'Gerade eben';

  @override
  String get bbsFiles => 'Dateien';

  @override
  String get bbsFilesTitle => 'BBS-Dateien';

  @override
  String get bbsFilesAdd => 'Dateien hinzufügen...';

  @override
  String get bbsFilesOpenFolder => 'Ordner öffnen';

  @override
  String get bbsFilesEmpty =>
      'Noch keine Dateien. Fügen Sie hier Dateien hinzu, kopieren Sie sie in den Ordner oder lassen Sie Stationen sie hochladen.';

  @override
  String get bbsFilesAllowUploads =>
      'Stationen erlauben, Dateien in das BBS hochzuladen';

  @override
  String get bbsFilesColName => 'Name';

  @override
  String get bbsFilesColSize => 'Größe';

  @override
  String get bbsFilesColUploader => 'Hochgeladen von';

  @override
  String get bbsFilesColDate => 'Datum';

  @override
  String get bbsFilesSysop => 'Sysop';

  @override
  String bbsFilesDeleteConfirm(String name) {
    return '$name löschen?';
  }

  @override
  String bbsFilesAddFailed(String name) {
    return '$name konnte nicht hinzugefügt werden.';
  }

  @override
  String get bbsAllSessions => 'Alle Sitzungen';

  @override
  String bbsAllSessionsCount(int count) {
    return 'Alle Sitzungen ($count aktiv)';
  }

  @override
  String get bbsSessionEnded => 'beendet';

  @override
  String get bbsNoActiveSessions => 'Keine aktiven Sitzungen';

  @override
  String get bbsSessionPickerTooltip => 'Zu verfolgende Sitzung wählen';

  @override
  String get bbsShowSessionTraffic => 'Sitzungsverkehr anzeigen';

  @override
  String bbsMinAgo(int n) {
    return 'vor $n Min.';
  }

  @override
  String bbsHoursAgo(int n) {
    return 'vor $n Std.';
  }

  @override
  String bbsDaysAgo(int n) {
    return 'vor $n Tg.';
  }

  @override
  String get commonDelete => 'Löschen';

  @override
  String get torrentAddFile => 'Datei hinzufügen';

  @override
  String get torrentShowDetails => 'Details anzeigen';

  @override
  String get torrentFileSaved => 'Datei gespeichert.';

  @override
  String get torrentFileDataUnavailable =>
      'Speicherfehler: Dateidaten nicht verfügbar';

  @override
  String get torrentUnknownError => 'Unbekannter Fehler';

  @override
  String get torrentSaveTitle => 'Torrent-Datei speichern';

  @override
  String get torrentNoRadios =>
      'Kein Funkgerät verbunden. Verbinden Sie zuerst ein Funkgerät.';

  @override
  String get torrentMultiRadio =>
      'Der Torrent-Modus mit mehreren Funkgeräten wird noch nicht unterstützt.';

  @override
  String get torrentDropSingle => 'Bitte legen Sie nur eine Datei ab.';

  @override
  String get torrentDeletePrompt => 'Ausgewählte Torrent-Datei löschen?';

  @override
  String get torrentPause => 'Pause';

  @override
  String get torrentShare => 'Teilen';

  @override
  String get torrentRequest => 'Anfordern';

  @override
  String get torrentSaveAs => 'Speichern unter...';

  @override
  String get torrentDropToShare => 'Legen Sie eine Datei zum Teilen ab';

  @override
  String get torrentNoFiles =>
      'Keine Torrent-Dateien. Fügen Sie eine Datei hinzu oder legen Sie eine zum Teilen ab.';

  @override
  String get torrentUnknownSource => 'Unbekannt';

  @override
  String get torrentColFile => 'Datei';

  @override
  String get torrentColMode => 'Modus';

  @override
  String get torrentDetailFileName => 'Dateiname';

  @override
  String get torrentDetailSource => 'Quelle';

  @override
  String get torrentDetailFileSize => 'Dateigröße';

  @override
  String torrentBytes(int count) {
    return '$count Bytes';
  }

  @override
  String get torrentDetailCompression => 'Komprimierung';

  @override
  String get torrentDetailBlocks => 'Blöcke';

  @override
  String get torrentDetailsTitle => 'Torrent-Details';

  @override
  String get torrentSelectPrompt =>
      'Wählen Sie einen Torrent, um Details anzuzeigen';

  @override
  String get torrentModePaused => 'Angehalten';

  @override
  String get torrentModeSharing => 'Wird geteilt';

  @override
  String get torrentModeRequesting => 'Wird angefordert';

  @override
  String get torrentModeError => 'Fehler';

  @override
  String get torrentCompUnknown => 'Unbekannt';

  @override
  String get mailInbox => 'Posteingang';

  @override
  String get mailOutbox => 'Postausgang';

  @override
  String get mailDraft => 'Entwurf';

  @override
  String get mailSent => 'Gesendet';

  @override
  String get mailArchive => 'Archiv';

  @override
  String get mailTrash => 'Papierkorb';

  @override
  String get mailInternet => 'Internet';

  @override
  String get mailDeleteTitle => 'E-Mail löschen';

  @override
  String get mailMoveToTrashTitle => 'In den Papierkorb verschieben';

  @override
  String get mailDeletePermanent =>
      'Ausgewählte E-Mail dauerhaft löschen? Diese Aktion kann nicht rückgängig gemacht werden.';

  @override
  String get mailMoveToTrashPrompt =>
      'Ausgewählte E-Mail in den Papierkorb verschieben?';

  @override
  String get mailMove => 'Verschieben';

  @override
  String get mailMoveToMenu => 'Verschieben nach';

  @override
  String mailSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Nachrichten ausgewählt',
      one: '1 Nachricht ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String mailMoveToTrashPromptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Die $count ausgewählten Nachrichten in den Papierkorb verschieben?',
      one: 'Ausgewählte E-Mail in den Papierkorb verschieben?',
    );
    return '$_temp0';
  }

  @override
  String mailDeletePermanentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Die $count ausgewählten Nachrichten dauerhaft löschen? Diese Aktion kann nicht rückgängig gemacht werden.',
      one:
          'Ausgewählte E-Mail dauerhaft löschen? Diese Aktion kann nicht rückgängig gemacht werden.',
    );
    return '$_temp0';
  }

  @override
  String mailMoveTo(String mailbox) {
    return 'Verschieben nach $mailbox';
  }

  @override
  String get mailOpen => 'Öffnen';

  @override
  String get mailReply => 'Antworten';

  @override
  String get mailReplyAll => 'Allen antworten';

  @override
  String get mailForward => 'Weiterleiten';

  @override
  String get mailShowPreview => 'Vorschau anzeigen';

  @override
  String get mailBackup => 'E-Mail sichern...';

  @override
  String get mailRestore => 'E-Mail wiederherstellen...';

  @override
  String get mailShowTraffic => 'Datenverkehr anzeigen...';

  @override
  String mailBackupFailed(String error) {
    return 'Sicherung fehlgeschlagen: $error';
  }

  @override
  String get mailBackupTitle => 'E-Mail sichern';

  @override
  String get mailBackupSuccess => 'Sicherung erfolgreich abgeschlossen.';

  @override
  String get mailRestoreTitle => 'E-Mail wiederherstellen';

  @override
  String get mailRestoreUnableOpen =>
      'Sicherungsdatei kann nicht geöffnet werden';

  @override
  String mailRestoreFailed(String error) {
    return 'Wiederherstellung fehlgeschlagen: $error';
  }

  @override
  String get mailNew => 'Neu';

  @override
  String get mailNewMail => 'Neue E-Mail';

  @override
  String get mailColTime => 'Zeit';

  @override
  String get mailColTo => 'An';

  @override
  String get mailColFrom => 'Von';

  @override
  String get mailColSubject => 'Betreff';

  @override
  String get mailSelectPreview => 'Wählen Sie eine Nachricht für die Vorschau';

  @override
  String get commonUnknown => 'Unbekannt';

  @override
  String get mapOfflineMode => 'Offline-Modus';

  @override
  String get mapOfflineMap => 'Offline-Karte';

  @override
  String get mapCacheArea => 'Bereich zwischenspeichern...';

  @override
  String get mapCenterGps => 'Auf GPS zentrieren';

  @override
  String get mapShowTracks => 'APRS-Spuren anzeigen';

  @override
  String get mapShowAprsRf => 'APRS-RF anzeigen';

  @override
  String get mapShowMarkers => 'Markierungen anzeigen';

  @override
  String get mapShowAirplanes => 'Flugzeuge anzeigen';

  @override
  String get mapLargeMarkers => 'Große Markierungen';

  @override
  String get mapShowAprsSymbols => 'APRS-Symbole anzeigen';

  @override
  String get mapShowWinlinkGateways => 'Winlink-Gateways anzeigen';

  @override
  String get mapShowMeshCore => 'MeshCore-Stationen anzeigen';

  @override
  String get meshTypeCompanion => 'Begleitfunkgerät';

  @override
  String get meshTypeRepeater => 'Repeater';

  @override
  String get meshTypeRoom => 'Raum-Server';

  @override
  String get meshTypeSensor => 'Sensor';

  @override
  String get winlinkGatewayFrequencies => 'Frequenzen';

  @override
  String get mapShowContactsOnly => 'Nur Kontakte anzeigen';

  @override
  String get mapFilterAll => 'Alle';

  @override
  String get mapFilterLast30 => 'Letzte 30 Minuten';

  @override
  String get mapFilterLastHour => 'Letzte Stunde';

  @override
  String get mapFilterLast6 => 'Letzte 6 Stunden';

  @override
  String get mapFilterLast12 => 'Letzte 12 Stunden';

  @override
  String get mapFilterLast24 => 'Letzte 24 Stunden';

  @override
  String get mapCacheTitle => 'Kartenbereich zwischenspeichern';

  @override
  String mapCachePrompt(int count, int minZoom, int maxZoom) {
    return '$count Kacheln für die Zoomstufen $minZoom–$maxZoom herunterladen?\n\nDadurch wird der ausgewählte Bereich für die Offline-Nutzung zwischengespeichert.';
  }

  @override
  String get mapDownloadingTitle => 'Kacheln werden heruntergeladen';

  @override
  String mapTilesProgress(int done, int total) {
    return '$done / $total Kacheln';
  }

  @override
  String get mapDragToSelect =>
      'Ziehen Sie, um den zwischenzuspeichernden Bereich auszuwählen';

  @override
  String get mapMeasureTool => 'Entfernung messen';

  @override
  String get mapStationMessage => 'Nachricht senden';

  @override
  String get mapStationCenter => 'Zur Station zoomen';

  @override
  String get mapStationAddContact => 'Kontakt hinzufügen';

  @override
  String get mapStationAddWinlink => 'Winlink hinzufügen';

  @override
  String get mapStationsHere => 'Stationen hier';

  @override
  String get mapWinlinkSyncMail => 'E-Mail synchronisieren';

  @override
  String get mapWinlinkSyncUnavailable =>
      'Kein freies Funkger?t erreicht dieses Gateway oder eine E-Mail-Synchronisierung l?uft bereits';

  @override
  String get mapWinlinkChooseFrequency => 'Frequenz und Protokoll';

  @override
  String get mapWinlinkChooseRadio => 'Funkger?t';

  @override
  String get aprsNoChannel => 'Kein Funkgerät mit APRS-Kanal verfügbar';

  @override
  String get aprsNoLoadedChannels =>
      'Kein Funkgerät mit geladenen Kanälen verfügbar';

  @override
  String get aprsDetails => 'Details...';

  @override
  String get aprsShowLocation => 'Position anzeigen...';

  @override
  String get aprsSetReceiver => 'Als Empfänger festlegen';

  @override
  String get aprsCopyMessage => 'Nachricht kopieren';

  @override
  String get aprsCopyCallsign => 'Rufzeichen kopieren';

  @override
  String get callsignLookup => 'Nachschlagen...';

  @override
  String get aprsCopyChannel => 'Kanal kopieren';

  @override
  String get aprsClearTitle => 'APRS-Nachrichten löschen';

  @override
  String get aprsClearPrompt =>
      'Alle APRS-Nachrichten löschen? Dadurch werden auch alle APRS-Markierungen von der Karte entfernt. Diese Aktion kann nicht rückgängig gemacht werden.';

  @override
  String get aprsClearContactPrompt =>
      'Alle Nachrichten mit diesem Kontakt löschen? Diese Aktion kann nicht rückgängig gemacht werden.';

  @override
  String get aprsShowAll => 'Telemetrie anzeigen';

  @override
  String get aprsShowAprsIs => 'APRS-IS anzeigen';

  @override
  String get aprsMessengerMode => 'Messenger-Modus';

  @override
  String get aprsAllMessages => 'Alle APRS-Nachrichten';

  @override
  String get aprsAddContact => 'Kontakt hinzufügen...';

  @override
  String get aprsNoConversations => 'Noch keine Unterhaltungen';

  @override
  String get aprsSelectConversation => 'Unterhaltung auswählen';

  @override
  String get aprsSendSms => 'SMS-Nachricht senden...';

  @override
  String get aprsWeatherReport => 'Wetterbericht...';

  @override
  String get aprsBeaconSettingsMenu => 'Baken-Einstellungen...';

  @override
  String get aprsSoftwareBeaconMenu => 'Software-Bake...';

  @override
  String get softwareBeaconTitle => 'Software-Bake';

  @override
  String get softwareBeaconIntro =>
      'Die Software-Bake sendet regelmäßig Ihre APRS-Position oder Ihren Status auf dem \"APRS\"-Kanal unter Verwendung Ihres Rufzeichens. Sie wird bei entsprechender Konfiguration über das Internet (APRS-IS) gesendet und zusätzlich über das ausgewählte Funkgerät, sofern eines gewählt wurde.';

  @override
  String get softwareBeaconSymbol => 'APRS-Symbol';

  @override
  String get softwareBeaconMessage => 'Nachricht';

  @override
  String get softwareBeaconMessageHint => 'Optionaler Statustext';

  @override
  String get softwareBeaconIncludeLocation => 'Meinen Standort einschließen';

  @override
  String get softwareBeaconRadio => 'Bevorzugtes Funkgerät';

  @override
  String get softwareBeaconInternetOnly => 'Nur Internet';

  @override
  String get softwareBeaconNoCallsign =>
      'Konfigurieren Sie Ihr Rufzeichen in den Einstellungen, bevor Sie die Software-Bake verwenden.';

  @override
  String get softwareBeaconManual => 'Manuell';

  @override
  String aprsSoftwareBeaconActive(String interval) {
    return 'Die Software-Bake ist aktiv, Intervall: $interval. Für Optionen klicken.';
  }

  @override
  String get aprsSoftwareBeaconManualMode =>
      'Die Software-Bake ist im manuellen Modus. Für Optionen klicken.';

  @override
  String get aprsSoftwareBeaconSendNow => 'Bake jetzt senden';

  @override
  String get aprsSoftwareBeaconSent => 'Bake gesendet.';

  @override
  String get aprsSoftwareBeaconNotSent =>
      'Bake nicht gesendet. Legen Sie Ihr Rufzeichen fest und fügen Sie Ihren Standort oder eine Nachricht hinzu.';

  @override
  String get aprsSoftwareBeaconNoLocation =>
      'Bake nicht gesendet. Es ist noch keine Standortbestimmung verfügbar. Legen Sie eine Standortquelle fest (manuell, Gerät, GPS oder Funkgerät-GPS) oder fügen Sie eine Baken-Nachricht hinzu.';

  @override
  String get softwareBeaconSmartHint =>
      'Sendet zwischen den Intervall-Baken eine zusätzliche Bake, wenn Sie sich deutlich bewegen oder die Richtung ändern.';

  @override
  String get aprsDigipeaterMenu => 'Digipeater...';

  @override
  String get digipeaterTitle => 'APRS-Digipeater';

  @override
  String get digipeaterIntro =>
      'Der Digipeater sendet geeignete APRS-Pakete erneut, die er auf dem APRS-Kanal empfängt. Wenn aktiviert, wird das ausgewählte Funkgerät auf den APRS-Kanal gesperrt.';

  @override
  String get digipeaterEnable => 'Digipeater aktivieren';

  @override
  String get digipeaterRadio => 'Funkgerät';

  @override
  String get digipeaterHandleWideN => 'WIDEn-N-Pakete wiederholen';

  @override
  String get digipeaterFillIn => 'Nur Fill-in (WIDE1-1)';

  @override
  String get digipeaterSubstituteCall => 'Mein Rufzeichen in den Pfad einfügen';

  @override
  String get digipeaterMaxHops => 'Max. Hops';

  @override
  String get digipeaterDedupSeconds => 'Dedup-Fenster (s)';

  @override
  String get digipeaterAliases => 'Benutzerdefinierte Aliase';

  @override
  String get digipeaterAliasesHint => 'z. B. RELAY, WIDE1-1';

  @override
  String get digipeaterAliasesInvalid =>
      'Ein oder mehrere Aliase sind keine gültigen Rufzeichen.';

  @override
  String get digipeaterNoCallsign =>
      'Konfigurieren Sie Ihr Rufzeichen in den Einstellungen, bevor Sie den Digipeater verwenden.';

  @override
  String get digipeaterNoAprsChannel =>
      'Das ausgewählte Funkgerät hat keinen APRS-Kanal. Konfigurieren Sie einen, um den Digipeater zu aktivieren.';

  @override
  String get aprsDropShare => 'Ablegen, um diesen Kanal zu teilen';

  @override
  String get aprsBeaconWarning =>
      'Die Baken-Aussendung ist auf dem aktuellen Kanal aktiviert, was nicht empfohlen wird.';

  @override
  String aprsBeaconActive(String interval) {
    return 'Die Funkbake ist aktiv, Intervall: $interval.';
  }

  @override
  String get aprsBeaconSettings => 'Baken-Einstellungen';

  @override
  String aprsIntervalSeconds(int count) {
    return '$count Sekunden';
  }

  @override
  String get aprsIntervalMinute => '1 Minute';

  @override
  String aprsIntervalMinutes(int count) {
    return '$count Minuten';
  }

  @override
  String get aprsMissingChannel =>
      'Auf dem verbundenen Funkgerät ist kein „APRS“-Kanal konfiguriert. Fügen Sie einen APRS-Kanal hinzu, um APRS-Nachrichten zu senden und zu empfangen.';

  @override
  String aprsMissingRoute(String route) {
    return 'Die APRS-Route „$route“ für diesen Kontakt existiert nicht mehr. Nachrichten werden ohne Digipeater-Pfad gesendet, bis Sie den Kontakt aktualisieren.';
  }

  @override
  String get aprsSetup => 'Einrichten';

  @override
  String get aprsTypeMessage => 'Nachricht eingeben...';

  @override
  String get commonYes => 'Ja';

  @override
  String get commonNo => 'Nein';

  @override
  String get commonSend => 'Senden';

  @override
  String commonSavedTo(String path) {
    return 'Gespeichert in $path';
  }

  @override
  String commsFailedLoadImage(String error) {
    return 'Bild konnte nicht geladen werden: $error';
  }

  @override
  String commsFailedSaveImage(String error) {
    return 'Bild konnte nicht gespeichert werden: $error';
  }

  @override
  String commsFailedEncodeSstv(String error) {
    return 'SSTV-Audio konnte nicht codiert werden: $error';
  }

  @override
  String commsFailedLoadAudio(String error) {
    return 'Audio konnte nicht geladen werden: $error';
  }

  @override
  String get commsUnsupportedWav => 'Nicht unterstützte oder leere WAV-Datei.';

  @override
  String get commsSstvWebUnavailable =>
      'SSTV-Bildaufnahme/-übertragung ist im Web nicht verfügbar.';

  @override
  String get commsNoRadioVoice =>
      'Kein Funkgerät für die Sprachübertragung verbunden.';

  @override
  String get commsSelectImageTitle => 'Bild für SSTV auswählen';

  @override
  String get commsSelectWavTitle => 'WAV-Audiodatei auswählen';

  @override
  String get commsRecordingWebUnavailable =>
      'Das Abspielen von Aufnahmen aus Dateien ist im Web nicht verfügbar.';

  @override
  String get commsFileNoLongerExists => 'Die Datei existiert nicht mehr.';

  @override
  String get commsSaveAsTitle => 'Speichern unter';

  @override
  String get commsExportCsv => 'Als CSV speichern...';

  @override
  String get commsExportTxt => 'Als TXT speichern...';

  @override
  String get commsSearchHistory => 'Verlauf durchsuchen...';

  @override
  String get commsSearchTitle => 'Verlauf durchsuchen';

  @override
  String get commsSearchHint => 'Text, Rufzeichen oder Kan?le suchen';

  @override
  String get commsSearchTypeAll => 'Alle Typen';

  @override
  String get commsSearchTypeSpeech => 'Sprache';

  @override
  String get commsSearchTypeMessages => 'Textnachrichten';

  @override
  String get commsSearchTypeMorse => 'Morse';

  @override
  String get commsSearchTypeRecordings => 'Aufnahmen';

  @override
  String get commsSearchTypePictures => 'Bilder';

  @override
  String get commsSearchTypeOther => 'Sonstiges';

  @override
  String get commsSearchDirectionAll => 'Empfangen und gesendet';

  @override
  String get commsSearchDirectionReceived => 'Empfangen';

  @override
  String get commsSearchDirectionSent => 'Gesendet';

  @override
  String get commsSearchAnyDate => 'Beliebiges Datum';

  @override
  String get commsSearchClearDates => 'Datum l?schen';

  @override
  String commsSearchMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Treffer',
      one: '1 Treffer',
    );
    return '$_temp0';
  }

  @override
  String commsSearchPageResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ergebnisse auf dieser Seite',
      one: '1 Ergebnis auf dieser Seite',
    );
    return '$_temp0';
  }

  @override
  String get commsSearchNoResults => 'Keine passenden Eintr?ge';

  @override
  String get commsSearchSaveResults => 'Ergebnisse speichern';

  @override
  String commsSearchExportLimited(int count) {
    return 'Nur die neuesten $count passenden Eintr?ge wurden gespeichert.';
  }

  @override
  String get commsNoMessagesToSave => 'Es gibt keine Nachrichten zum Speichern';

  @override
  String get commsTransmitDisabledAprs =>
      'Die Übertragung ist deaktiviert, wenn VFO A auf den APRS-Kanal eingestellt ist.';

  @override
  String get commsAprsSatelliteUseAprsTab =>
      'Ein APRS-Satellit wird verfolgt. Verwenden Sie zum Senden den APRS-Tab.';

  @override
  String get commsWaitTransmission =>
      'Bitte warten Sie, bis die aktuelle Übertragung abgeschlossen ist.';

  @override
  String get commsConnectRadioChat =>
      'Verbinden Sie ein Funkgerät, bevor Sie eine Chat-Nachricht senden.';

  @override
  String get commsEnableAudioMode =>
      'Aktivieren Sie Audio (die Schaltfläche Aktivieren), bevor Sie in diesem Modus senden.';

  @override
  String get commsMicNotSupported =>
      'Mikrofonaufnahme wird auf dieser Plattform nicht unterstützt.';

  @override
  String get commsConnectRadioPtt =>
      'Verbinden Sie ein Funkgerät, bevor Sie Push-to-Talk verwenden.';

  @override
  String get commsEnableAudioPtt =>
      'Aktivieren Sie Audio (die Schaltfläche Aktivieren), bevor Sie Push-to-Talk verwenden.';

  @override
  String get commsSwitchChatShare =>
      'Wechseln Sie in den Chat-Modus, um einen Kanal zu teilen.';

  @override
  String get commsModePtt => 'PTT';

  @override
  String get commsModeChat => 'Chat';

  @override
  String get commsModeSpeak => 'Sprechen';

  @override
  String get commsModeMorse => 'Morse';

  @override
  String get morseBeaconMenu => 'Morsebake…';

  @override
  String get morseBeaconTitle => 'Morsebake';

  @override
  String get morseBeaconInterval => 'Intervall (Minuten)';

  @override
  String get morseBeaconClear => 'Kanal muss frei sein (Sekunden)';

  @override
  String morseBeaconSpeed(int wpm) {
    return 'Geschwindigkeit: $wpm WPM';
  }

  @override
  String get morseBeaconListen => 'Anhören';

  @override
  String get morseBeaconStart => 'Bake starten';

  @override
  String morseBeaconNext(String time) {
    return 'Nächste Aussendung in $time';
  }

  @override
  String get morseBeaconWaiting => 'Warte auf einen freien Kanal';

  @override
  String get morseBeaconSending => 'Wird gesendet';

  @override
  String get morseBeaconSendNow => 'Jetzt senden';

  @override
  String get morseBeaconPreviewFailed =>
      'Die Morsevorschau konnte nicht abgespielt werden.';

  @override
  String get morseBeaconUnavailable =>
      'Wählen Sie einen sendefähigen FM-Kanal auf einem verbundenen Funkgerät mit aktivierter Audioverbindung.';

  @override
  String get morseBeaconFailed =>
      'Die Aussendung wurde abgebrochen oder ist fehlgeschlagen. Starten Sie die Bake erneut.';

  @override
  String get commsModeDtmf => 'DTMF';

  @override
  String get commsRecordAudio => 'Audio aufnehmen';

  @override
  String get commsSendImage => 'Bild senden...';

  @override
  String get commsSendAudio => 'Audio senden...';

  @override
  String get commsPttReleaseSettings => 'PTT-Loslass-Einstellungen...';

  @override
  String get commsClearHistory => 'Verlauf löschen';

  @override
  String get commsShowImage => 'Bild anzeigen...';

  @override
  String get commsPlayRecording => 'Aufnahme abspielen...';

  @override
  String get commsSaveAsMenu => 'Speichern unter...';

  @override
  String get commsShowLocation => 'Position anzeigen';

  @override
  String get commsClearHistoryPrompt =>
      'Möchten Sie den Sprachverlauf wirklich löschen?';

  @override
  String get commsAudioMuted => 'Audio ist stummgeschaltet.';

  @override
  String get commsUnmute => 'Stummschaltung aufheben';

  @override
  String get commsDeemphasisWarning =>
      'Die De-Emphasis des VFO-A-Kanals ist aktiviert und beeinträchtigt Datenübertragungen.';

  @override
  String get commsAudioRelay => 'Audio-Relais';

  @override
  String get commsAudioRelayWarning =>
      'Aktivieren Sie das Audio-Relais, um die empfangene Sprache aufzunehmen und die gepufferte Aufnahme unmittelbar nach dem Ende des Empfangs zu senden, um die Echo-Relaisfunktion zu realisieren. Wird im Allgemeinen für die Weiterleitung von erhöhten Standorten oder zwischen zwei nicht direkt verbundenen Orten über Dritte verwendet. Wenn es an einer allgemeinen Relaisstation aktiviert wird, führt dies zu Kommunikationsverwirrung.';

  @override
  String get commsAudioRelayEnable => 'Aktivieren';

  @override
  String get commsAudioRelayEnabledBanner =>
      'Das Audio-Relais ist aktiviert. Das Funkgerät sendet alles Empfangene erneut aus.';

  @override
  String get commsAudioRelayDisable => 'Deaktivieren';

  @override
  String get commsPttTransmitting => 'Übertragung läuft';

  @override
  String get commsPttHold => 'PTT - Zum Senden gedrückt halten';

  @override
  String get commsDtmfHint => 'DTMF-Ziffern eingeben (0-9, *, #)...';

  @override
  String get commsChannelInfo => 'Kanalinformationen';

  @override
  String get commsAllStarNodeTitle => 'AllStarLink-Knoten';

  @override
  String get commsAllStarNodeStart => 'Knoten starten';

  @override
  String get commsAllStarNodeNotConfigured =>
      'Legen Sie Ihre AllStarLink-Knotennummer und Ihr Passwort unter Einstellungen → AllStarLink fest, bevor Sie einen Knoten hosten.';

  @override
  String commsAllStarNodeControlOpNotice(String node) {
    return 'AllStarLink-Knoten $node hosten? Dieses Funkgerät leitet den gesamten Netzwerk-Audio an HF weiter. Sie sind der Kontrolloperator und für alle Aussendungen verantwortlich.';
  }

  @override
  String commsAllStarNodeHosting(int count) {
    return 'AllStarLink-Knoten wird gehostet ($count verbunden)';
  }

  @override
  String get mailComposeNewTitle => 'Neue Nachricht';

  @override
  String get mailComposeEditTitle => 'Nachricht bearbeiten';

  @override
  String get mailDiscardChanges => 'Änderungen an dieser Nachricht verwerfen?';

  @override
  String get mailDiscardMessage => 'Diese Nachricht verwerfen?';

  @override
  String get mailDiscard => 'Verwerfen';

  @override
  String get mailAddCc => 'Cc hinzufügen';

  @override
  String get mailCc => 'Cc';

  @override
  String get mailRemoveCc => 'Cc entfernen';

  @override
  String get mailAddContact => 'Aus Kontakten hinzufügen';

  @override
  String get mailContactsTitle => 'Kontakte';

  @override
  String get mailNoContacts => 'Keine Kontakte gefunden';

  @override
  String get mailAddToContacts => 'Zu Kontakten hinzufügen';

  @override
  String get mailMessageLabel => 'Nachricht';

  @override
  String get mailSaveDraft => 'Entwurf speichern';

  @override
  String get mailAttachmentsLabel => 'Anhänge';

  @override
  String get mailAddAttachment => 'Anhang hinzufügen';

  @override
  String get mailRemoveAttachment => 'Anhang entfernen';

  @override
  String get mailSaveAttachment => 'Anhang speichern';

  @override
  String get mailAttachmentDropHint => 'Dateien zum Anhängen hierher ziehen';

  @override
  String mailAttachmentReadFailed(String name) {
    return 'Datei konnte nicht gelesen werden: $name';
  }

  @override
  String mailAttachmentSaved(String name) {
    return '„$name“ gespeichert';
  }

  @override
  String mailAttachmentLargeWarning(String size) {
    return 'Große Anhänge ($size) können beim Senden über Funk lange dauern.';
  }

  @override
  String get smsTitle => 'APRS SMS';

  @override
  String get smsPhoneNumber => 'Telefonnummer';

  @override
  String get smsAliasLabel => 'Alias';

  @override
  String get smsOperation => 'Vorgang';

  @override
  String get smsOpSendPhone => 'Nachricht an eine Telefonnummer senden';

  @override
  String get smsOpSendAlias => 'Nachricht an einen Alias senden';

  @override
  String get smsOpCreateAlias => 'Alias erstellen';

  @override
  String get smsOpRemoveAlias => 'Alias entfernen';

  @override
  String get smsOpCheckMissed => 'Verpasste Nachrichten abrufen';

  @override
  String get smsOpDeleteMissed => 'Verpasste Nachrichten löschen';

  @override
  String get smsHelpSendPhone =>
      'Geben Sie die Zieltelefonnummer und Ihre Nachricht ein. Nummern haben 10 Stellen in den USA, Kanada und Puerto Rico, 11 in Australien und 12 im Vereinigten Königreich, ohne führende 1.';

  @override
  String get smsHelpSendAlias =>
      'Geben Sie einen zuvor erstellten Alias und Ihre Nachricht ein.';

  @override
  String get smsHelpCreateAlias =>
      'Erstellen Sie einen kurzen Alias für eine Telefonnummer, damit Sie die Nummer nicht jedes Mal eingeben müssen. Verwenden Sie eine 10-stellige Nummer ohne führende 1 (UK: 12 Stellen).';

  @override
  String get smsHelpRemoveAlias =>
      'Entfernen Sie einen zuvor erstellten Alias. Die Telefonnummer muss mit der bei der Erstellung verwendeten übereinstimmen.';

  @override
  String get smsHelpCheckMissed =>
      'Bitten Sie das Gateway, verpasste Nachrichten erneut zu senden. Keine weitere Eingabe erforderlich.';

  @override
  String get smsHelpDeleteMissed =>
      'Löschen Sie alle verpassten Nachrichten für Ihr Rufzeichen, einschließlich aller SSIDs. Dies kann nicht rückgängig gemacht werden.';

  @override
  String get smsIntro =>
      'Sie können SMS-Nachrichten an Telefone in den USA, Puerto Rico, Kanada, Australien und dem Vereinigten Königreich senden, sofern die Nummer den Dienst bereits akzeptiert hat. Sie können sich hier registrieren: ';

  @override
  String get locationTitle => 'Position';

  @override
  String get beaconIntro =>
      'Ändern Sie, wie das Funkgerät Informationen über sich selbst aussendet, einschließlich Position, Spannung und einer benutzerdefinierten Nachricht. Andere Stationen in der Nähe können diese Informationen sehen.';

  @override
  String beaconRadio(String name) {
    return 'Funkgerät: $name';
  }

  @override
  String get beaconSection => 'Bake';

  @override
  String get beaconPacketFormat => 'Paketformat';

  @override
  String get beaconInterval => 'Baken-Intervall';

  @override
  String get beaconAprsCallsign => 'APRS-Rufzeichen';

  @override
  String get beaconCallsignHint => 'Rufzeichen - Stations-ID';

  @override
  String get beaconCallsignInvalid =>
      'Geben Sie ein gültiges Rufzeichen und eine gültige Stations-ID ein (z. B. W1AW-5)';

  @override
  String get beaconAprsMessage => 'APRS-Nachricht';

  @override
  String get beaconAprsPath => 'APRS-Route';

  @override
  String get beaconAprsPathInvalid =>
      'Geben Sie ein oder zwei gültige Stationen durch Komma getrennt ein (z. B. WIDE1-1,WIDE2-1)';

  @override
  String get beaconShareLocation => 'Position teilen';

  @override
  String get beaconSendVoltage => 'Spannung senden';

  @override
  String get beaconAllowPositionCheck => 'Positionsprüfung zulassen';

  @override
  String get beaconSmartBeacon => 'Smart-Beaconing';

  @override
  String get beaconChannelCurrent => 'Aktuell (nicht empfohlen)';

  @override
  String beaconEverySeconds(int n) {
    return 'Alle $n Sekunden';
  }

  @override
  String beaconEveryMinutes(int n) {
    return 'Alle $n Minuten';
  }

  @override
  String get xaraSettingsTitle => 'XARA-Einstellungen';

  @override
  String get xaraSettingsKeyUp => 'Sendevorlauf (ms)';

  @override
  String get xaraSettingsKeyUpHelp =>
      'Stille vor jedem Sendeburst, damit das Funkgerät auf Sendung gehen und die Rauschsperre der Gegenstation öffnen kann.';

  @override
  String get xaraSettingsLatency => 'Sendelatenz (ms)';

  @override
  String get xaraSettingsLatencyHelp =>
      'Verzögerung von der Audioübergabe an das Funkgerät bis zum Empfang an der Gegenstation. Den Sendevorlauf nicht einrechnen; XARA addiert ihn automatisch. Eine zu geringe Latenz kann dazu führen, dass Antworten verpasst werden.';

  @override
  String xaraSettingsDefaultMs(int value) {
    return 'Standard: $value ms. Bereich: 0-5000 ms.';
  }

  @override
  String get xaraSettingsTimingInvalid =>
      'Geben Sie eine ganze Zahl von 0 bis 5000 ein.';

  @override
  String get xaraSettingsLinkWarning =>
      'Diese Einstellungen gelten für alle XARA-Funkgeräte. Das Speichern geänderter Zeitwerte trennt alle aktiven XARA-Verbindungen.';

  @override
  String get xaraSettingsRestoreDefaults => 'Standardwerte wiederherstellen';

  @override
  String get xaraSettingsSave => 'Speichern';

  @override
  String get data2gSettingsTitle => 'Data2G FM-Einstellungen';

  @override
  String get data2gSettingsLatencyHelp =>
      'Verzögerung von der Audioübergabe an das Funkgerät bis zum Empfang an der Gegenstation. Den Sendevorlauf nicht einrechnen; Data2G addiert ihn automatisch. Eine zu geringe Latenz kann dazu führen, dass Antworten verpasst werden.';

  @override
  String get data2gSettingsApplyNote =>
      'Diese Einstellungen gelten für alle Data2G-FM-Funkgeräte und wirken sofort, ohne eine aktive Verbindung zu trennen.';

  @override
  String get assConnectTerminal => 'Mit Terminal-Station verbinden';

  @override
  String get assConnectBbs => 'Mit BBS-Station verbinden';

  @override
  String get assConnectWinlink => 'Mit Winlink-Gateway verbinden';

  @override
  String get assConnectStation => 'Mit Station verbinden';

  @override
  String get assNew => 'Neu…';

  @override
  String get attSelectFile => 'Datei zum Teilen auswählen';

  @override
  String get attCompressing => 'Wird komprimiert...';

  @override
  String get attTitle => 'Torrent-Datei hinzufügen';

  @override
  String get attSelect => 'Auswählen...';

  @override
  String get attDescriptionOptional => 'Beschreibung (optional)';

  @override
  String get stationTitleVoice => 'Sprachstation';

  @override
  String get stationTitleAprs => 'APRS-Station';

  @override
  String get stationTitleTerminal => 'Terminal-Station';

  @override
  String get stationTitleWinlink => 'Winlink-Gateway';

  @override
  String get stationTitleGeneric => 'Station';

  @override
  String get stationTitleSms => 'SMS-/Telefon-Kontakt';

  @override
  String get stationTitleEmail => 'E-Mail-Kontakt';

  @override
  String get stationPhoneNumber => 'Telefonnummer';

  @override
  String get stationEmail => 'E-Mail-Adresse';

  @override
  String get stationInvalidEmail => 'Ungültige E-Mail-Adresse';

  @override
  String get contactAvatarCustomize => 'Avatar anpassen';

  @override
  String get contactAvatarChooseLogo => 'Logo wählen...';

  @override
  String get contactAvatarChooseImage => 'Bild wählen...';

  @override
  String get contactAvatarPaste => 'Einfügen';

  @override
  String get contactAvatarReset => 'Auf Standard zurücksetzen';

  @override
  String get contactAvatarCropTitle => 'Bild zuschneiden';

  @override
  String get contactAvatarImageError => 'Bild kann nicht geladen werden';

  @override
  String get stationTypeOptionVoice => 'Sprach- / generische Station';

  @override
  String get stationTypeLabel => 'Stationstyp';

  @override
  String get stationAprsRoute => 'APRS-Route';

  @override
  String get stationUseAuth => 'Nachrichtenauthentifizierung verwenden';

  @override
  String get stationAuthPassword => 'Authentifizierungspasswort';

  @override
  String get stationPasswordRequired => 'Passwort erforderlich';

  @override
  String get stationTerminalProtocol => 'Terminal-Protokoll';

  @override
  String get stationAx25Destination => 'AX.25-Ziel (z. B. CALL-1)';

  @override
  String get stationAx25Invalid => 'Ungültige AX.25-Adresse';

  @override
  String get stationAx25Path => 'Digipeater-Pfad (z. B. RELAY-1,WIDE1-1)';

  @override
  String get stationAx25PathInvalid =>
      'Ungültiger Digipeater-Pfad (max. 8 Sprünge)';

  @override
  String get stationModem => 'Modem';

  @override
  String get apdTitle => 'APRS-Paketdetails';

  @override
  String get apdCopyAll => 'Alles kopieren';

  @override
  String get apdCopyValue => 'Wert kopieren';

  @override
  String get apdValueCopied => 'Wert kopiert';

  @override
  String get apdAllValuesCopied => 'Alle Werte kopiert';

  @override
  String get apdNoDetails => 'Keine Details verfügbar.';

  @override
  String get apdShowLocation => 'Position anzeigen...';

  @override
  String get acfgTitle => 'APRS-Kanal konfigurieren';

  @override
  String get acfgIntro =>
      'Die APRS-Frequenz variiert je nach Weltregion. Verwenden Sie diese Website, um die passende Frequenz zur Konfiguration des APRS-Kanals zu finden.';

  @override
  String get acfgConfiguration => 'APRS-Konfiguration';

  @override
  String get acfgFrequency => 'Frequenz';

  @override
  String get acfgFrequencyHint => '144.39 in Nordamerika\n144.80 in Europa';

  @override
  String get acfgChannelOverwritten =>
      'Der ausgewählte Kanal wird überschrieben';

  @override
  String get sstvSendTitle => 'SSTV-Bild senden';

  @override
  String sstvSendTitleNamed(String name) {
    return 'SSTV-Bild senden - $name';
  }

  @override
  String get sstvMode => 'Modus:';

  @override
  String get sstvDragCrop => 'Ziehe das Foto, um den Ausschnitt anzupassen.';

  @override
  String get sstvDragText =>
      'Tippe auf Text, um ihn auszuwählen, oder ziehe ihn, um ihn zu verschieben.';

  @override
  String get sstvAddText => 'Text hinzufügen';

  @override
  String get sstvOverlayText => 'Text im Bild';

  @override
  String get sstvFont => 'Schriftart';

  @override
  String get sstvFontSans => 'Serifenlos';

  @override
  String get sstvFontSerif => 'Mit Serifen';

  @override
  String get sstvFontMono => 'Feste Zeichenbreite';

  @override
  String get sstvFontSize => 'Schriftgröße';

  @override
  String get sstvTextColor => 'Textfarbe';

  @override
  String get sstvBackgroundColor => 'Hintergrundfarbe';

  @override
  String get sstvBackgroundOpacity => 'Deckkraft des Hintergrunds';

  @override
  String get sstvRenderFailed =>
      'Das Bild konnte nicht vorbereitet werden. Bitte versuche es erneut.';

  @override
  String sstvTransmitTime(String time) {
    return 'Sendezeit: ~$time';
  }

  @override
  String get msgdTitle => 'Nachrichtendetails';

  @override
  String get msgdFieldType => 'Typ';

  @override
  String get msgdFieldDirection => 'Richtung';

  @override
  String get msgdFieldTime => 'Zeit';

  @override
  String get msgdFieldSource => 'Quelle';

  @override
  String get msgdFieldReceiver => 'Empfänger';

  @override
  String get msgdFieldDuration => 'Dauer';

  @override
  String get msgdFieldLatitude => 'Breitengrad';

  @override
  String get msgdFieldLongitude => 'Längengrad';

  @override
  String get msgdFieldMessage => 'Nachricht';

  @override
  String get msgdFieldFile => 'Datei';

  @override
  String get msgdDirReceived => 'Empfangen';

  @override
  String get msgdDirSent => 'Gesendet';

  @override
  String get msgdTypeVoice => 'Sprache';

  @override
  String get msgdTypeVoiceClip => 'Sprachclip';

  @override
  String get msgdTypeRecording => 'Aufnahme';

  @override
  String get msgdTypeSstvPicture => 'SSTV-Bild';

  @override
  String get msgdTypeIdentification => 'Identifikation';

  @override
  String get msgdTypeChatMessage => 'Chat-Nachricht';

  @override
  String get msgdTypeAx25Packet => 'AX.25-Paket';

  @override
  String get rpbFailedToLoad => 'Aufnahme konnte nicht geladen werden.';

  @override
  String get ivwFailedToLoad => 'Bild konnte nicht geladen werden.';

  @override
  String get rawTitle => 'Roher Funkbefehl';

  @override
  String get rawCommand => 'Befehl';

  @override
  String get rawHexPayload => 'HEX-Nutzdaten (optional)';

  @override
  String get rawResponse => 'Antwort';

  @override
  String get identTitle => 'PTT-Loslass-Einstellungen';

  @override
  String get identDescription =>
      'Wenn aktiviert, sendet es Ihr Rufzeichen und/oder Ihre Positionsinformationen jedes Mal, wenn Sie die PTT-Taste auf dem Kanal loslassen, auf dem Sie senden.';

  @override
  String get identCallsignHint => 'Rufzeichen - Stations-ID eingeben';

  @override
  String get identCallsignDisplayNote =>
      'Das hier eingegebene Rufzeichen wird auf dem Display des Funkgeräts angezeigt.';

  @override
  String get identSendCallsign => 'Rufzeichen senden';

  @override
  String get identSendPosition => 'Position senden';

  @override
  String get commonOn => 'Ein';

  @override
  String get commonOff => 'Aus';

  @override
  String get commonNone => 'Keine';

  @override
  String chChannelNumber(int n) {
    return 'Kanal $n';
  }

  @override
  String chChShort(int n) {
    return 'Kanal $n';
  }

  @override
  String get chMoreSettings => 'Weitere Einstellungen';

  @override
  String get chMore => 'Mehr';

  @override
  String get chChannelNameHint => 'Kanalname';

  @override
  String get chFrequencyMhz => 'Frequenz (MHz)';

  @override
  String get chReceiveMhz => 'Empfang (MHz)';

  @override
  String get chTransmitMhz => 'Senden (MHz)';

  @override
  String get chMode => 'Modus';

  @override
  String get chPower => 'Leistung';

  @override
  String get chBandwidth => 'Bandbreite';

  @override
  String get chReceiveTone => 'Empfangston (CTCSS / DCS)';

  @override
  String get chTransmitTone => 'Sendeton (CTCSS / DCS)';

  @override
  String get chDisableTransmit => 'Senden deaktivieren';

  @override
  String get chMute => 'Stummschalten';

  @override
  String get chScan => 'Suchlauf';

  @override
  String get chTalkAround => 'Direktbetrieb';

  @override
  String get chDeemphasis => 'Deemphasis';

  @override
  String get chPowerHigh => 'Hoch';

  @override
  String get chPowerMedium => 'Mittel';

  @override
  String get chPowerLow => 'Niedrig';

  @override
  String get chBandwidthWide => '25 KHz breit';

  @override
  String get chBandwidthNarrow => '12.5 KHz schmal';

  @override
  String get channelImportFetching => 'Kanal wird von der Webseite abgerufen…';

  @override
  String get channelImportUnsupportedSite =>
      'Diese Website wird für den Kanalimport nicht unterstützt.';

  @override
  String get channelImportFetchFailed =>
      'Die Webseite konnte nicht heruntergeladen werden.';

  @override
  String get channelImportParseFailed =>
      'Auf dieser Seite wurden keine Kanaldetails gefunden.';

  @override
  String get chClearTitle => 'Kanal löschen';

  @override
  String chClearConfirm(int n) {
    return 'Kanal $n löschen?\n\nDadurch werden Frequenz, Name und Einstellungen dieses Steckplatzes auf dem Funkgerät entfernt.';
  }

  @override
  String get cdRxFrequency => 'RX-Frequenz';

  @override
  String get cdTxFrequency => 'TX-Frequenz';

  @override
  String get cdRxModulation => 'RX-Modulation';

  @override
  String get cdTxModulation => 'TX-Modulation';

  @override
  String get cdRxTone => 'RX-Ton';

  @override
  String get cdTxTone => 'TX-Ton';

  @override
  String get cdTxDisabled => 'Senden deaktiviert';

  @override
  String get cdTalkAround => 'Direktbetrieb';

  @override
  String get cdEmpty => '(leer)';

  @override
  String get cdBandwidthWide => '25 kHz (breit)';

  @override
  String get cdBandwidthNarrow => '12.5 kHz (schmal)';

  @override
  String get gpsDetailsTitle => 'GPS-Details';

  @override
  String get gpsDisabled => 'GPS deaktiviert';

  @override
  String get gpsLock => 'GPS-Sperre';

  @override
  String get gpsNoLock => 'Keine GPS-Sperre';

  @override
  String get mdbgTitle => 'Winlink-Datenverkehr';

  @override
  String get mdbgNoTraffic => 'Derzeit kein Datenverkehr.';

  @override
  String get fwTitle => 'Funkgerät-Firmware-Update';

  @override
  String get fwPendingUpdatePrompt =>
      'Auf diesem Funkgerät steht bereits ein anderes Firmware-Update aus. Dieses verwerfen und stattdessen das ausgewählte Image übertragen? Lassen Sie das Funkgerät eingeschaltet und deaktivieren Sie während des Updates Bluetooth auf Handys in der Nähe.';

  @override
  String get fwPendingKeep => 'Ausstehendes Update behalten';

  @override
  String get fwPendingReplace => 'Verwerfen und ersetzen';

  @override
  String get fwPendingPreserved =>
      'Das ausstehende Firmware-Update wurde beibehalten. Es wurde kein Ersatz-Image übertragen.';

  @override
  String get fwStatusInitial =>
      'Suchen Sie online nach einem Firmware-Update oder laden Sie eine Firmware-Datei von der Festplatte.';

  @override
  String get fwErrNotConnected => 'Das Funkgerät ist nicht verbunden.';

  @override
  String get fwErrNoDeviceInfo =>
      'Die Funkgerät-Geräteinformationen sind noch nicht verfügbar.';

  @override
  String get fwStatusChecking => 'Suche nach einem Firmware-Update…';

  @override
  String get fwErrNoServerInfo =>
      'Der Herstellerserver hat keine Firmware-Informationen zurückgegeben.';

  @override
  String fwUpdateAvailable(String version) {
    return 'Ein Firmware-Update ist verfügbar $version. Sehen Sie sich die Versionshinweise unten an und laden Sie es dann herunter, um zu aktualisieren.';
  }

  @override
  String fwErrCheckFailed(String error) {
    return 'Suche nach Update fehlgeschlagen: $error';
  }

  @override
  String get fwPickTitle => 'Firmware-Datei auswählen';

  @override
  String fwLoaded(String name, String size, String md5) {
    return '$name geladen: $size (MD5 $md5…).';
  }

  @override
  String fwErrLoadFailed(String error) {
    return 'Firmware-Datei kann nicht geladen werden: $error';
  }

  @override
  String get fwSaveTitle => 'Firmware-Datei speichern';

  @override
  String fwSavedTo(String path) {
    return 'Firmware gespeichert in $path';
  }

  @override
  String fwErrSaveFailed(String error) {
    return 'Firmware-Datei kann nicht gespeichert werden: $error';
  }

  @override
  String get fwStatusDownloading =>
      'Firmware wird heruntergeladen und zusammengesetzt…';

  @override
  String get fwProgressStarting => 'Wird gestartet…';

  @override
  String fwReady(String size, String md5) {
    return 'Firmware bereit: $size (MD5 $md5…).';
  }

  @override
  String fwErrDownloadFailed(String error) {
    return 'Download fehlgeschlagen: $error';
  }

  @override
  String get fwStatusWriting =>
      'Firmware wird auf das Funkgerät geschrieben. Schalten Sie es nicht aus.';

  @override
  String get fwProgressTransferring => 'Wird übertragen…';

  @override
  String fwErrTransferFailed(String error) {
    return 'Firmware-Übertragung fehlgeschlagen: $error';
  }

  @override
  String get fwStatusRebooting =>
      'Das Funkgerät wird neu gestartet. Verbindung wird wiederhergestellt…';

  @override
  String get fwProgressWaitingRestart =>
      'Warten auf den Neustart des Funkgeräts…';

  @override
  String fwErrReconnectFailed(String error) {
    return 'Erneute Verbindung nach dem Neustart fehlgeschlagen: $error';
  }

  @override
  String get fwErrReconnectNull =>
      'Nach dem Neustart konnte keine erneute Verbindung mit dem Funkgerät hergestellt werden. Die Firmware wurde übertragen, aber nicht bestätigt. Stellen Sie die Verbindung manuell wieder her und versuchen Sie es erneut.';

  @override
  String get fwStatusFinalising => 'Update wird abgeschlossen…';

  @override
  String get fwProgressConfirming => 'Wird bestätigt…';

  @override
  String fwErrConfirmFailed(String error) {
    return 'Bestätigung des Updates fehlgeschlagen: $error';
  }

  @override
  String get fwStatusComplete =>
      'Firmware-Update abgeschlossen! Das Funkgerät führt jetzt die neue Firmware aus.';

  @override
  String get fwProgressDownloadPatch => 'Patch wird heruntergeladen';

  @override
  String get fwProgressDownloadBase => 'Basis-Image wird heruntergeladen';

  @override
  String get fwProgressAssemble => 'Firmware wird zusammengesetzt';

  @override
  String fwProgressBytes(String label, String done, String total) {
    return '$label ($done / $total)';
  }

  @override
  String fwProgressTransferringBytes(String done, String total) {
    return 'Wird übertragen ($done / $total)';
  }

  @override
  String fwCurrentFirmware(String version) {
    return 'Aktuelle Firmware: $version';
  }

  @override
  String get fwErrGeneric => 'Ein Fehler ist aufgetreten.';

  @override
  String get fwIdleDisclosure =>
      'Die Online-Prüfung kontaktiert den Server des Funkgerät-Herstellers (rpc.benshikj.com) und sendet nur die Produktkennung Ihres Funkgeräts. Es wird nichts gesendet, bis Sie auf Nach Update suchen tippen.';

  @override
  String get fwWhatsNew => 'Neuigkeiten';

  @override
  String get fwConfirmWarning =>
      'Warnung: Halten Sie das Funkgerät während des gesamten Vorgangs eingeschaltet, geladen und in Bluetooth-Reichweite. Das Funkgerät wird währenddessen neu gestartet. Ein Abbruch des Updates kann eine manuelle Wiederherstellung erfordern.';

  @override
  String get fwFromFile => 'Aus Datei…';

  @override
  String get fwCheckForUpdate => 'Nach Update suchen';

  @override
  String get fwDownload => 'Herunterladen';

  @override
  String get fwSave => 'Speichern…';

  @override
  String get fwFlashNow => 'Jetzt flashen';

  @override
  String get fwRetry => 'Wiederholen';

  @override
  String get wxTitle => 'Wetterbericht anfordern';

  @override
  String get wxIntro => 'Fordern Sie einen Wetterbericht über APRS an. ';

  @override
  String get wxLocation => 'Standort';

  @override
  String get wxLocationHelper =>
      'US-Stadt/Bundesstaat oder US-Postleitzahl oder Koordinaten 41.123/-121.334';

  @override
  String get wxTime => 'Zeitpunkt';

  @override
  String get wxReport => 'Bericht';

  @override
  String get wxToday => 'Heute';

  @override
  String get wxTonight => 'Heute Abend';

  @override
  String get wxTomorrow => 'Morgen';

  @override
  String get wxTomorrowNight => 'Morgen Abend';

  @override
  String get wxMonday => 'Montag';

  @override
  String get wxMondayNight => 'Montagabend';

  @override
  String get wxTuesday => 'Dienstag';

  @override
  String get wxTuesdayNight => 'Dienstagabend';

  @override
  String get wxWednesday => 'Mittwoch';

  @override
  String get wxWednesdayNight => 'Mittwochabend';

  @override
  String get wxThursday => 'Donnerstag';

  @override
  String get wxThursdayNight => 'Donnerstagabend';

  @override
  String get wxFriday => 'Freitag';

  @override
  String get wxFridayNight => 'Freitagabend';

  @override
  String get wxSaturday => 'Samstag';

  @override
  String get wxSaturdayNight => 'Samstagabend';

  @override
  String get wxSunday => 'Sonntag';

  @override
  String get wxSundayNight => 'Sonntagabend';

  @override
  String get wxReportBrief => 'Kurz, Kurzvorhersage, nur USA';

  @override
  String get wxReportFull => 'Vollständig, Detailliertere Vorhersage, nur USA';

  @override
  String get wxReportCurrent => 'Aktuell, Nächstgelegene NWS-Station, nur USA';

  @override
  String get wxReportMetar => 'METAR, ICAO-Station im METAR-Format';

  @override
  String get wxReportCwop => 'CWOP, Nächstgelegene CWOP-Station';

  @override
  String get cslViewCallsign => 'Rufzeichen nachschlagen...';

  @override
  String get cslAddContact => 'Als Kontakt hinzufügen';

  @override
  String get cslTitle => 'Rufzeichensuche';

  @override
  String cslLookingUp(String callsign) {
    return '$callsign wird nachgeschlagen...';
  }

  @override
  String cslNotFound(String callsign) {
    return 'Kein Eintrag für $callsign gefunden.';
  }

  @override
  String get cslNoDatabase =>
      'Es ist keine Rufzeichen-Datenbank installiert. Laden Sie sie in den Einstellungen herunter, um die Offline-Suche zu aktivieren.';

  @override
  String get cslUnsupported =>
      'Die Offline-Rufzeichensuche ist auf dieser Plattform nicht verfügbar.';

  @override
  String get cslFieldCallsign => 'Rufzeichen';

  @override
  String get cslFieldName => 'Name';

  @override
  String get cslFieldClass => 'Lizenzklasse';

  @override
  String get cslFieldStatus => 'Status';

  @override
  String get cslFieldLocation => 'Standort';

  @override
  String get cslFieldExpires => 'Läuft ab';

  @override
  String get cslFieldCountry => 'Land';

  @override
  String get cslFieldContinent => 'Kontinent';

  @override
  String get cslFieldQualifications => 'Qualifikationen';

  @override
  String get cslUsDetails => 'US-Lizenzdetails';

  @override
  String get cslCaDetails => 'Kanadische Lizenzdetails';

  @override
  String get cslSourceUs => 'Vereinigte Staaten (FCC)';

  @override
  String get cslSourceCanada => 'Kanada (ISED)';

  @override
  String get cslSectionTitle => 'Rufzeichen-Datenbank';

  @override
  String get cslButtonDatabases => 'Datenbanken';

  @override
  String get cslButtonLookup => 'Suche';

  @override
  String get cslSectionIntro =>
      'Offline-Suche von US-Amateurfunk-Rufzeichen anhand von Daten der FCC-Lizenzdatenbank.';

  @override
  String get cslNotInstalled => 'Nicht installiert';

  @override
  String cslInstalledInfo(String version) {
    return '$version';
  }

  @override
  String get cslDownload => 'Herunterladen';

  @override
  String get cslUpdate => 'Nach Update suchen';

  @override
  String get cslDelete => 'Löschen';

  @override
  String cslDownloading(String percent) {
    return '$percent % werden heruntergeladen';
  }

  @override
  String get cslInstalling => 'Wird installiert...';

  @override
  String get cslUpToDate => 'Die Rufzeichen-Datenbank ist aktuell.';

  @override
  String get cslUpToDateButton => 'Aktuell';

  @override
  String cslDownloadFailed(String error) {
    return 'Download fehlgeschlagen: $error';
  }

  @override
  String get cslDeleteTitle => 'Rufzeichen-Datenbank löschen';

  @override
  String get cslDeleteMessage =>
      'Heruntergeladene Rufzeichen-Datenbank löschen? Sie können sie später erneut herunterladen.';

  @override
  String get cslAutoUpdateWifi => 'Automatische Aktualisierung über WLAN';

  @override
  String get cslAutoUpdateWifiSubtitle =>
      'Installierte Datenbanken automatisch aktuell halten, nur über WLAN oder kabelgebundene Verbindungen, um mobile Datennutzung zu vermeiden.';

  @override
  String get settingsWinlinkGatewayDbTitle => 'Offline-Gateway-Verzeichnis';

  @override
  String get settingsWinlinkGatewayDbInfo =>
      'Laden Sie eine kleine Offline-Liste von Winlink-Packet- und XARA-FM-Gateways herunter, um nahegelegene Stationen und ihre Frequenzen auf der Karte zu finden.';

  @override
  String settingsWinlinkGatewayDbInstalled(String version, int count) {
    return 'Installiert: $version ($count Gateways)';
  }

  @override
  String get settingsWinlinkGatewayDbNotInstalled => 'Nicht installiert';

  @override
  String get settingsWinlinkGatewayDbDownload => 'Herunterladen';

  @override
  String get settingsWinlinkGatewayDbUpdated =>
      'Gateway-Verzeichnis aktualisiert.';

  @override
  String get settingsWinlinkGatewayDbUpToDate => 'Bereits aktuell.';

  @override
  String settingsWinlinkGatewayDbFailed(String error) {
    return 'Download fehlgeschlagen: $error';
  }

  @override
  String get settingsWinlinkGatewayDbAuto => 'Automatisch aktuell halten';

  @override
  String get settingsWinlinkGatewayDbAutoSubtitle =>
      'Im Hintergrund über WLAN oder Kabelverbindung aktualisieren.';

  @override
  String radioTransmitStalled(int seconds) {
    return 'Das Datenpaket wurde nach $seconds Sekunden noch nicht gesendet. Der Kanal ist möglicherweise belegt. Das passiert häufig, wenn die Rauschsperre (Squelch) zu niedrig eingestellt ist (zum Beispiel 0), sodass das Funkgerät nie einen freien Kanal erkennt. Erhöhen Sie die Rauschsperre.';
  }

  @override
  String get tabMessaging => 'Nachrichten';

  @override
  String get meshAllMessages => 'Alle MeshCore-Nachrichten';

  @override
  String get meshConnectionMenu => 'MeshCore-Verbindung...';

  @override
  String get meshConnectionTitle => 'MeshCore-Verbindung';

  @override
  String get meshUser => 'MeshCore-Benutzer';

  @override
  String get meshGroup => 'Gruppe';

  @override
  String get meshAddGroupTitle => 'MeshCore-Gruppe hinzufügen';

  @override
  String get meshName => 'Name';

  @override
  String get meshPublicKey => 'Öffentlicher Schlüssel';

  @override
  String get meshPublicKeyHint => '64 Hexadezimalziffern';

  @override
  String get meshKnownUsers => 'Dem MeshCore-Funkgerät bekannte Benutzer';

  @override
  String get meshInvalidPublicKey =>
      'Öffentlichen Schlüssel mit 64 Hexadezimalziffern eingeben.';

  @override
  String get meshInvalidName => 'Namen eingeben.';

  @override
  String get meshGroupType => 'Gruppentyp';

  @override
  String get meshGroupPublic => 'Öffentlich';

  @override
  String get meshGroupHashtag => 'Hashtag';

  @override
  String get meshGroupPrivate => 'Privat';

  @override
  String get meshGroupPublicHelp =>
      'Der bekannte öffentliche Kanal. Jeder kann ihn lesen.';

  @override
  String get meshGroupHashtagHelp =>
      'Über Funk verschlüsselt, aber jeder, der den Namen kennt oder errät, kann ihn lesen.';

  @override
  String get meshGroupPrivateHelp =>
      'Nur wer den geheimen Schlüssel hat, kann ihn lesen. Den Schlüssel vertraulich weitergeben.';

  @override
  String get meshDefaultFloodScope => 'Standard-Flood-Scope des Geräts';

  @override
  String get meshDefaultFloodScopeHelp =>
      'Legt die Standard-Flood-Region des Radios für Aussendungen und geflutete Direktnachrichten fest. Leer lassen, um ohne Scope zu senden.';

  @override
  String get meshRegionNameHint => 'Regionsname, z. B. #pt-lisboa';

  @override
  String get meshRegionScope => 'Flood-Scope';

  @override
  String get meshScopeDefault => 'Geräte-Standard verwenden';

  @override
  String get meshScopeRegion => 'Region';

  @override
  String get meshScopeUnscoped => 'Ohne Scope';

  @override
  String get meshRegionScopeHelp =>
      'Eine Nachricht mit Scope wird nur an Repeater und Empfänger zugestellt, die diese Region erkennen. Verwenden Sie denselben Regionsnamen wie die anderen Teilnehmer.';

  @override
  String get meshScopeNameRequired => 'Geben Sie einen Regionsnamen ein.';

  @override
  String get meshSecret => 'Geheimer Schlüssel';

  @override
  String get meshSecretHint => '32 Hexadezimalziffern';

  @override
  String get meshInvalidSecret =>
      'Geheimen Schlüssel mit 32 Hexadezimalziffern eingeben.';

  @override
  String get meshGenerate => 'Erzeugen';

  @override
  String get meshScan => 'Suchen';

  @override
  String get meshScanning => 'Suche läuft...';

  @override
  String get meshNoDevices =>
      'Keine MeshCore-Geräte gefunden. Prüfen Sie, ob das Companion-Funkgerät eingeschaltet und nicht mit einem anderen Telefon oder Computer verbunden ist.';

  @override
  String get meshPin => 'PIN';

  @override
  String get meshPinHint =>
      'Wird auf dem Gerätedisplay angezeigt, oder 123456, wenn es kein Display hat';

  @override
  String get meshPinSystemPrompt =>
      'Beim ersten Verbinden fragt Ihr System nach der PIN, die auf dem MeshCore-Gerät angezeigt wird (123456, wenn es kein Display hat).';

  @override
  String get meshBluetooth => 'Bluetooth';

  @override
  String get meshUsb => 'USB';

  @override
  String get meshWifi => 'WLAN';

  @override
  String get meshSerialPort => 'Serieller Anschluss';

  @override
  String get meshNoSerialPorts =>
      'Keine seriellen Anschlüsse gefunden. Verbinden Sie das MeshCore-Gerät mit einem USB-Kabel.';

  @override
  String get meshUsbHelp =>
      'Erfordert die MeshCore-Companion-Firmware für USB.';

  @override
  String get meshHost => 'Hostname oder IP-Adresse';

  @override
  String get meshTcpPort => 'Port';

  @override
  String get meshInvalidHost =>
      'Gültigen Hostnamen oder gültige IP-Adresse eingeben.';

  @override
  String get meshInvalidPort => 'Port zwischen 1 und 65535 eingeben.';

  @override
  String get meshWifiHelp =>
      'Erfordert die MeshCore-Companion-Firmware für WLAN. Der Standardport ist 5000.';

  @override
  String get meshForgetPairing => 'Kopplung entfernen';

  @override
  String get meshSendAdvert => 'Ankündigung senden';

  @override
  String get meshRefresh => 'Aktualisieren';

  @override
  String get meshAutoConnect => 'Beim Start automatisch neu verbinden';

  @override
  String get meshStatusDisconnected => 'Getrennt';

  @override
  String get meshStatusPairing => 'Kopplung...';

  @override
  String get meshStatusConnecting => 'Verbindung wird hergestellt...';

  @override
  String get meshStatusSyncing => 'Synchronisierung...';

  @override
  String get meshStatusConnected => 'Verbunden';

  @override
  String get meshStatusError => 'Verbindung fehlgeschlagen';

  @override
  String get meshDevice => 'Gerät';

  @override
  String get meshFirmware => 'Firmware';

  @override
  String get meshRadio => 'Funk';

  @override
  String get meshBattery => 'Akku';

  @override
  String get meshCopyPublicKey => 'Öffentlichen Schlüssel kopieren';

  @override
  String get meshNotConnected => 'MeshCore ist nicht verbunden.';

  @override
  String get meshTypeMessage => 'MeshCore-Nachricht eingeben...';

  @override
  String get meshInsertEmoji => 'Emoji einfügen';

  @override
  String get meshEmojiSmileys => 'Smileys';

  @override
  String get meshEmojiNature => 'Natur';

  @override
  String get meshEmojiObjects => 'Objekte';

  @override
  String get meshEmojiSymbols => 'Symbole';

  @override
  String meshBytesLeft(int count) {
    return 'Noch $count Bytes';
  }

  @override
  String get meshResend => 'Erneut senden';

  @override
  String get meshRemoveGroup => 'Gruppe vom Funkgerät entfernen';

  @override
  String get meshDirect => 'Direkt';

  @override
  String meshHops(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Hops',
      one: '1 Hop',
    );
    return '$_temp0';
  }

  @override
  String meshActionFailed(String error) {
    return 'MeshCore: $error';
  }

  @override
  String get meshErrorSelectedRadioChanged =>
      'Das ausgewählte Funkgerät wurde geändert. Bitte erneut versuchen.';

  @override
  String get meshErrorInvalidChannelIndex => 'Der Kanalindex ist ungültig.';

  @override
  String get meshErrorNotPaired => 'Das Gerät ist nicht gekoppelt.';

  @override
  String get meshErrorMessageNotRetryable =>
      'Diese Nachricht kann derzeit nicht erneut gesendet werden.';

  @override
  String get meshErrorHostAcceptTimeout =>
      'Zeitüberschreitung beim Warten auf die Annahme der Nachricht durch den Host.';

  @override
  String get meshAdvertSent => 'Ankündigung gesendet.';

  @override
  String get meshPairingForgotten =>
      'Kopplung entfernt. Bei der nächsten Verbindung die PIN eingeben.';

  @override
  String get meshClearPrompt =>
      'Alle MeshCore-Nachrichten löschen? Diese Aktion kann nicht rückgängig gemacht werden.';

  @override
  String meshRemoveGroupPrompt(String name) {
    return 'Die Gruppe „$name“ vom MeshCore-Funkgerät entfernen? Der Nachrichtenverlauf bleibt erhalten.';
  }

  @override
  String get meshDetailsTitle => 'MeshCore-Nachrichtendetails';

  @override
  String get meshDetailType => 'Typ';

  @override
  String get meshDirectMessage => 'Direktnachricht';

  @override
  String get meshGroupMessage => 'Gruppennachricht';

  @override
  String get meshDetailConversation => 'Unterhaltung';

  @override
  String get meshDetailFrom => 'Von';

  @override
  String get meshDetailTo => 'An';

  @override
  String get meshDetailKeyPrefix => 'Schlüsselpräfix';

  @override
  String get meshDetailTime => 'Zeit';

  @override
  String get meshDetailSenderTime => 'Zeit des Absenders';

  @override
  String get meshDetailRoute => 'Route';

  @override
  String get meshDetailRegionScope => 'Regionsbereich';

  @override
  String get meshRegionScopeUnknown =>
      'Unbekannt (passendes Paket nicht empfangen)';

  @override
  String get meshRegionUnscoped => 'Ohne Bereich';

  @override
  String meshRegionScopedUnknown(String code) {
    return 'Mit Bereich (Region unbekannt; Kennung $code)';
  }

  @override
  String get meshDetailDelivery => 'Zustellung';

  @override
  String get meshDetailLength => 'Länge';

  @override
  String meshDetailBytes(int count) {
    return '$count Bytes';
  }

  @override
  String get meshDetailMessage => 'Nachricht';

  @override
  String get meshUnverified => 'nicht verifiziert';

  @override
  String get meshDeliveryPending => 'Ausstehend';

  @override
  String get meshDeliverySent => 'Gesendet';

  @override
  String get meshDeliveryDelivered => 'Zugestellt';

  @override
  String get meshDeliveryFailed => 'Fehlgeschlagen';

  @override
  String get meshDeliveryReceived => 'Empfangen';

  @override
  String get vfoDialogTitle => 'Frequenzmodus';

  @override
  String get vfoDialogChannelMode => 'Kanalmodus';

  @override
  String get vfoDialogFrequency => 'Frequenz (MHz)';

  @override
  String get vfoDialogModulation => 'Modulation';

  @override
  String get vfoDialogBandwidth => 'Bandbreite';

  @override
  String get vfoDialogStep => 'Schritt';

  @override
  String vfoDialogAllowed(String ranges) {
    return 'Erlaubt: $ranges';
  }

  @override
  String get vfoDialogOutOfRange =>
      'Außerhalb des erlaubten Bereichs des Funkgeräts';

  @override
  String get vfoDialogTune => 'Abstimmen';

  @override
  String get vfoDialogExit => 'Frequenzmodus beenden';

  @override
  String get vfoDialogStepDown => 'Schritt abwärts';

  @override
  String get vfoDialogStepUp => 'Schritt aufwärts';

  @override
  String get vfoDialogSavedHeader => 'Gespeicherte Frequenzen';

  @override
  String get vfoDialogSaveTooltip => 'Aktuelle Frequenz speichern';

  @override
  String get vfoDialogNoSaved => 'Keine gespeicherten Frequenzen';

  @override
  String get vfoDialogNameTitle => 'Frequenzname';

  @override
  String get rpbSearchProgress => 'RepeaterBook wird durchsucht…';

  @override
  String rpbSearchFailed(String details) {
    return 'RepeaterBook-Suche fehlgeschlagen: $details';
  }

  @override
  String get rpbNoResults =>
      'Keine offenen, aktiven Relais für diese Suche gefunden.';

  @override
  String get rpbSearchButton => 'Suchen';

  @override
  String get rpbChooseArea => 'Tippe auf „Suchen“, um ein Gebiet auszuwählen.';

  @override
  String get rpbSearchListHint => 'Suche, um Relais aufzulisten.';

  @override
  String get rpbSearchMapHint => 'Suche, um Stationen auf der Karte zu sehen.';

  @override
  String get rpbToggleMap => 'Stationen auf der Karte anzeigen';

  @override
  String get rpbToggleList => 'Kanalliste anzeigen';

  @override
  String get rpbCourtesy => 'Daten bereitgestellt von RepeaterBook.com';

  @override
  String rpbWriteCount(int count) {
    return 'Ins Funkgerät schreiben ($count)';
  }

  @override
  String get rpbConnectRadioHelp =>
      'Verbinde ein Funkgerät, um Kanäle zu programmieren.';

  @override
  String rpbResultsHeader(int count) {
    return 'RepeaterBook ($count)';
  }

  @override
  String get rpbAssign =>
      'Ausgewähltes Relais dem ausgewählten Speicherplatz zuweisen';

  @override
  String get rpbSearchTitle => 'RepeaterBook durchsuchen';

  @override
  String get rpbCountry => 'Land';

  @override
  String get rpbCountryName => 'Ländername';

  @override
  String get rpbCountryExample => 'z. B. Schweiz';

  @override
  String get rpbStateProvince => 'Bundesstaat / Provinz';

  @override
  String get rpbStateExample => 'z. B. Virginia oder VA';

  @override
  String get rpbCityOptional => 'Stadt (optional)';

  @override
  String get rpbEnterCountry => 'Gib ein Land ein.';

  @override
  String get rpbEnterStateOrCity =>
      'Gib einen Bundesstaat/eine Provinz oder eine Stadt ein.';

  @override
  String get rpbOtherCountry => 'Andere';

  @override
  String get rpbRepeater => 'Relais';

  @override
  String get rpbDragToRadioChannel =>
      'Ziehe einen Repeater auf einen Funkkanal, um ihn vorzumerken.';

  @override
  String get vfoDialogNameLabel => 'Name';

  @override
  String get vfoDialogDeleteTitle => 'Frequenz löschen';

  @override
  String vfoDialogDeleteMessage(String name) {
    return '\"$name\" aus den gespeicherten Frequenzen entfernen?';
  }

  @override
  String get vfoDialogWide => 'Breit';

  @override
  String get vfoDialogNarrow => 'Schmal';

  @override
  String get webBbsUpload => 'Datei hochladen';

  @override
  String get webBbsFontSize => 'Schriftgröße';

  @override
  String get webBbsFontSmall => 'K';

  @override
  String get webBbsFontMedium => 'M';

  @override
  String get webBbsFontLarge => 'G';

  @override
  String get webBbsCommand => 'Befehl eingeben und Eingabetaste drücken';

  @override
  String get webBbsLogin => 'Mit BBS verbinden';

  @override
  String get webBbsUseLight => 'Zum hellen Design wechseln';

  @override
  String get webBbsUseDark => 'Zum dunklen Design wechseln';

  @override
  String get webBbsInvalidCallsign =>
      'Gültiges Rufzeichen eingeben, z. B. W1AW oder VE2ABC-7';

  @override
  String webBbsConnected(String callsign) {
    return 'Verbunden als $callsign';
  }

  @override
  String webBbsBytes(String size) {
    return '$size Byte';
  }

  @override
  String webBbsTooLarge(String file, String size, String limit) {
    return 'Datei $file ist zu groß ($size, maximal $limit)';
  }

  @override
  String webBbsUploading(String file, String size) {
    return '$file wird hochgeladen ($size)...';
  }

  @override
  String webBbsUploadHttpError(String status) {
    return 'Hochladen fehlgeschlagen (HTTP $status)';
  }

  @override
  String get webBbsUploadFailed => 'Hochladen fehlgeschlagen';

  @override
  String get webBbsConfirmClear => 'Gesamten Text im Terminal löschen?';

  @override
  String get webLoginTitle => 'HTCommander-Fernzugriff';

  @override
  String get webLoginPrompt =>
      'Geben Sie das in den Einstellungen festgelegte Webzugriffspasswort ein.';

  @override
  String get webLoginSubmit => 'Anmelden';

  @override
  String get webLoginHttpsOnly =>
      'Melden Sie sich über die HTTPS-Adresse an. Diese Verbindung ist nicht verschlüsselt.';

  @override
  String get webLoginBusy =>
      'Der Anmeldedienst ist ausgelastet. Versuchen Sie es später erneut.';

  @override
  String get webLoginRateLimited =>
      'Zu viele Anmeldeversuche. Versuchen Sie es später erneut.';

  @override
  String get webLoginWrongPassword =>
      'Falsches Passwort. Versuchen Sie es erneut.';

  @override
  String get webLoginSessionsFull =>
      'Die Höchstzahl der Fernsitzungen ist erreicht. Versuchen Sie es später erneut.';

  @override
  String get rpbErrorMissingToken =>
      'Geben Sie in den Einstellungen ein RepeaterBook-API-Token ein.';

  @override
  String get rpbErrorTimeout =>
      'Die RepeaterBook-Anfrage hat zu lange gedauert. Prüfen Sie die Verbindung und versuchen Sie es erneut.';

  @override
  String get rpbErrorTooLarge =>
      'Die RepeaterBook-Antwort war zu groß. Grenzen Sie die Suche ein.';

  @override
  String get rpbErrorNetwork => 'Keine Verbindung zu RepeaterBook möglich.';

  @override
  String get rpbErrorRateLimited =>
      'Zu viele RepeaterBook-Anfragen. Versuchen Sie es später erneut.';

  @override
  String get rpbErrorTokenRejected =>
      'RepeaterBook hat das API-Token abgelehnt. Prüfen Sie die Einstellungen.';

  @override
  String rpbErrorHttp(int code) {
    return 'RepeaterBook hat HTTP $code zurückgegeben.';
  }

  @override
  String get rpbErrorInvalidResponse =>
      'Die Antwort von RepeaterBook konnte nicht gelesen werden.';

  @override
  String winlinkErrorMissingChannel(String channel) {
    return 'Der Winlink-Kanal \"$channel\" ist auf dem Funkgerät nicht verfügbar.';
  }

  @override
  String get winlinkErrorInvalidCallsign =>
      'Das Rufzeichen ist für diese AX.25-Sitzung ungültig.';

  @override
  String get winlinkErrorRadioDisconnected =>
      'Die Verbindung zum Funkgerät wurde getrennt. Die Winlink-Sitzung ist beendet.';

  @override
  String winlinkErrorTcpSend(String details) {
    return 'TCP-Senden fehlgeschlagen: $details';
  }

  @override
  String winlinkErrorTcpConnect(String details) {
    return 'TCP-Verbindung fehlgeschlagen: $details';
  }

  @override
  String winlinkErrorTcpReceive(String details) {
    return 'TCP-Empfang fehlgeschlagen: $details';
  }

  @override
  String winlinkErrorSession(String details) {
    return 'Winlink-Sitzungsfehler: $details';
  }

  @override
  String get winlinkErrorServerClosed =>
      'Der Server hat die Verbindung wiederholt geschlossen, bevor die Winlink-Sitzung begann. Versuchen Sie es später erneut.';

  @override
  String get winlinkErrorMailTooLarge =>
      'Die empfangene Winlink-E-Mail überschreitet die Größenbegrenzung.';

  @override
  String get winlinkErrorChecksum =>
      'Die Prüfsumme der Winlink-E-Mail konnte nicht bestätigt werden.';

  @override
  String get winlinkErrorMailDecode =>
      'Die Winlink-E-Mail konnte nicht decodiert werden.';

  @override
  String get meshErrorSaveConversation =>
      'Der Anzeigestatus der Unterhaltung konnte nicht gespeichert werden.';

  @override
  String get meshErrorRemoveGroup =>
      'Das Funkgerät hat die Gruppe nicht entfernt.';

  @override
  String get meshErrorPathFirmware =>
      'Mehrbytepfade erfordern Firmwareversion 10 oder höher.';

  @override
  String get meshErrorContactMissing =>
      'Der Kontakt fehlt oder ist nicht eindeutig.';

  @override
  String meshErrorSaveMessage(String details) {
    return 'Die Nachricht konnte nicht gespeichert werden: $details';
  }

  @override
  String get tabTimeline => 'Zeitleiste';

  @override
  String get timelineRowConversations => 'Unterhaltungen';

  @override
  String get timelineRowTelemetry => 'Telemetrie';

  @override
  String get timelineRowDirectMessages => 'Direktnachrichten';

  @override
  String get timelineRowUnknownChannel => 'Kein Kanal';

  @override
  String get timelineZoomIn => 'Vergrößern';

  @override
  String get timelineZoomOut => 'Verkleinern';

  @override
  String get timelineNow => 'Jetzt';

  @override
  String get timelineFitAll => 'Gesamten Verlauf anzeigen';

  @override
  String get timelineRefresh => 'Aktualisieren';

  @override
  String get timelineExpandAll => 'Alle aufklappen';

  @override
  String get timelineCollapseAll => 'Alle zuklappen';

  @override
  String get timelineUnavailable =>
      'Die Zeitleiste benötigt die Aktivitätsdatenbank, die hier nicht verfügbar ist.';

  @override
  String get timelineLoading => 'Aktivitätsverlauf wird indiziert…';

  @override
  String get timelineEmpty =>
      'Noch keine Aktivität aufgezeichnet. Comms-, APRS- und MeshCore-Verkehr erscheint hier, sobald er empfangen wird.';

  @override
  String get timelineNoTracks =>
      'Alle Spuren sind ausgeblendet. Verwenden Sie das Menü, um eine Spur anzuzeigen.';

  @override
  String timelineEventCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ereignisse',
      one: '1 Ereignis',
    );
    return '$_temp0';
  }

  @override
  String get timelinePlay => 'Abspielen';

  @override
  String get timelinePause => 'Pause';

  @override
  String get timelineRecordingMissing =>
      'Die Aufnahmedatei ist nicht mehr verfügbar.';

  @override
  String get timelineViewPicture => 'Bild anzeigen';

  @override
  String get timelineSent => 'Gesendet';

  @override
  String get timelineReceived => 'Empfangen';

  @override
  String get timelineZoomToEvent => 'Zum Ereignis zoomen';

  @override
  String get timelineFrom => 'Von';

  @override
  String get timelineTo => 'An';

  @override
  String get timelineChannel => 'Kanal';

  @override
  String get timelineDuration => 'Dauer';

  @override
  String get timelineKindMessage => 'Nachricht';

  @override
  String get timelineKindBulletin => 'Bulletin';

  @override
  String get timelineKindAnnouncement => 'Ankündigung';

  @override
  String get timelineKindTelemetry => 'Telemetrie';

  @override
  String get timelineKindGroup => 'Kanalnachricht';

  @override
  String get timelineKindDirect => 'Direktnachricht';

  @override
  String timelineShowTrack(String track) {
    return 'Alle $track-Ereignisse anzeigen';
  }

  @override
  String timelineError(String details) {
    return 'Die Zeitleiste konnte nicht geladen werden: $details';
  }
}
