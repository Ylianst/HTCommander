// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get sdrFeature => 'SDR (RTL-SDR)';

  @override
  String get sdrHost => 'Host rtl_tcp';

  @override
  String get sdrPort => 'Porta TCP';

  @override
  String get sdrTrustedNetwork =>
      'rtl_tcp non usa autenticazione né cifratura. Usa localhost o una rete locale fidata.';

  @override
  String sdrConnectionError(String details) {
    return 'Errore di connessione SDR: $details';
  }

  @override
  String get sdrZoomIn => 'Ingrandisci';

  @override
  String get sdrZoomOut => 'Riduci';

  @override
  String get sdrReconnectOnStartup => 'Riconnetti all\'avvio';

  @override
  String get sdrInvalidValue => 'Inserisci un valore valido.';

  @override
  String get sdrSettings => 'Impostazioni SDR';

  @override
  String get sdrVfoTracking => 'Segui la frequenza centrale dell\'SDR';

  @override
  String get sdrShowChannel => 'Mostra in SDR';

  @override
  String get sdrFrequencyCorrection => 'Correzione (PPM)';

  @override
  String get sdrManualGain => 'Guadagno manuale del sintonizzatore';

  @override
  String get sdrGain => 'Guadagno (dB)';

  @override
  String get sdrDigitalAgc => 'AGC digitale';

  @override
  String get sdrApply => 'Applica';

  @override
  String get sdrWaitingForIq => 'In attesa dei campioni IQ...';

  @override
  String get sdrSetVfoA => 'Imposta VFO A';

  @override
  String get sdrSetVfoB => 'Imposta VFO B';

  @override
  String get sdrWaterfallHint =>
      'Collega una chiavetta RTL-SDR o un server rtl_tcp per avviare lo spettrogramma.';

  @override
  String get sdrSourceUsb => 'Chiavetta USB';

  @override
  String get sdrSourceNetwork => 'Server rtl_tcp';

  @override
  String get sdrUsbDevice => 'Chiavetta';

  @override
  String get sdrUsbRefresh => 'Aggiorna';

  @override
  String get sdrUsbNoDevices =>
      'Nessuna chiavetta RTL-SDR trovata. Collegala, quindi seleziona Aggiorna.';

  @override
  String get sdrUsbNeedsDriverWindows =>
      'Windows richiede il driver WinUSB per questa chiavetta. Esegui Zadig una volta, seleziona \"Bulk-In, Interface (Interface 0)\", scegli WinUSB e seleziona Replace Driver.';

  @override
  String get sdrUsbDownloadZadig => 'Scarica Zadig';

  @override
  String get sdrUsbNeedsPermission =>
      'Nessuna autorizzazione per aprire la chiavetta. Installa il pacchetto deb o rpm di HTCommander (o aggiungi una regola udev per l\'ID USB 0bda:2838), quindi ricollega la chiavetta.';

  @override
  String get sdrUsbBusy => 'La chiavetta ? in uso da un\'altra applicazione.';

  @override
  String get sdrUsbDisconnected => 'La chiavetta ? stata scollegata.';

  @override
  String get sdrOpenInSeparateWindow =>
      'L\'SDR ? aperto in una finestra separata.';

  @override
  String get sdrFmChannels => 'Canali FM';

  @override
  String get sdrFmNoChannels => 'Nessun canale FM salvato.';

  @override
  String get sdrFmAdd => 'Aggiungi canale FM';

  @override
  String get sdrFmEdit => 'Modifica canale FM';

  @override
  String get sdrFmSave => 'Salva';

  @override
  String get sdrFmSaveError => 'Non è stato possibile salvare i canali FM.';

  @override
  String get sdrFmEnabled => 'Abilita canale';

  @override
  String get sdrFmMonitor => 'Ascolta la voce';

  @override
  String get sdrFmStopMonitor => 'Interrompi l’ascolto della voce';

  @override
  String get sdrFmNameRequired => 'Inserisci un nome per il canale.';

  @override
  String get sdrFmReservedName =>
      'APRS è riservato e non può essere usato come nome di un canale Comms.';

  @override
  String get sdrFmUsage => 'Utilizzo';

  @override
  String get sdrFmNarrow => 'FM stretta';

  @override
  String get sdrFmWide => 'FM larga';

  @override
  String get sdrFmAfsk1200 => 'Comms (AFSK 1200)';

  @override
  String get sdrFmPsk2400 => 'Comms (PSK 2400)';

  @override
  String get sdrFmOutOfRange => 'Fuori dall’intervallo di ricezione';

  @override
  String get sdrFmCapacity => 'Limite di canali attivi raggiunto';

  @override
  String get sdrFmSquelched => 'Silenziato dallo squelch';

  @override
  String get sdrFmListening => 'In ascolto';

  @override
  String get meshBlocked => 'Bloccati';

  @override
  String get meshBlockStation => 'Blocca stazione';

  @override
  String get meshUnblockStation => 'Sblocca stazione';

  @override
  String get meshNoBlockedStations => 'Nessuna stazione bloccata';

  @override
  String get meshUserShort => 'Utente';

  @override
  String get meshReply => 'Rispondi';

  @override
  String get meshReact => 'Reagisci';

  @override
  String get meshReplyConversationChanged =>
      'La chat è cambiata. Apri il menu del messaggio nella chat corrente per rispondere.';

  @override
  String get meshHideChat => 'Nascondi chat';

  @override
  String get meshHideChatPrompt =>
      'Nascondere questa chat dall\'elenco? Il contatto e la cronologia dei messaggi vengono conservati. I nuovi messaggi ricevuti la mostreranno di nuovo.';

  @override
  String get meshRetries => 'Tentativi ripetuti';

  @override
  String get meshHeardRepeats => 'Ritrasmissioni ricevute';

  @override
  String get meshInvalidValue => 'Inserisci un valore valido.';

  @override
  String get meshRadioTools => 'Strumenti radio';

  @override
  String get meshRouting => 'Instradamento';

  @override
  String get meshAutoRoute => 'Automatico (percorso appreso, poi flood)';

  @override
  String get meshFloodRoute => 'Flood';

  @override
  String get meshDirectRoute => 'Diretto (zero salti)';

  @override
  String get meshManualRoute => 'Percorso manuale';

  @override
  String get meshPathHex => 'Hash dei salti (hex)';

  @override
  String get meshHashWidth => 'Byte per salto';

  @override
  String get meshRouteHistory => 'Percorsi recenti';

  @override
  String get meshStats => 'Statistiche';

  @override
  String get meshTelemetry => 'Telemetria';

  @override
  String get meshPackets => 'Pacchetti';

  @override
  String get meshPacketCapture => 'Acquisisci pacchetti ricevuti';

  @override
  String get meshPacketCaptureHelp =>
      'Conserva fino a 100 pacchetti ricevuti mentre questa finestra è aperta. I dati possono contenere nomi o posizioni. Non vengono salvati su disco né decifrati.';

  @override
  String get meshRadioChangeWarning =>
      'Le modifiche si applicano subito e possono disconnettere altri nodi. Usa frequenze e potenza consentite nella tua regione. Se un comando fallisce, le modifiche precedenti potrebbero essere già applicate; aggiorna prima di riprovare.';

  @override
  String get meshRadioReboot => 'Riavvia radio';

  @override
  String get meshSyncClock => 'Sincronizza orologio';

  @override
  String get meshAllowNone => 'Nessuno';

  @override
  String get meshAllowContacts => 'Permessi per contatto';

  @override
  String get meshAllowAll => 'Tutti';

  @override
  String get meshLocationAdvert => 'Includi la posizione negli annunci';

  @override
  String get meshAutoAdd => 'Aggiungi automaticamente i nodi scoperti';

  @override
  String get meshOverwrite => 'Sovrascrivi il più vecchio quando pieno';

  @override
  String get meshPathToolsHelp =>
      'Automatico conserva i percorsi appresi e l\'ultimo tentativo in flood. Le scelte esplicite valgono per ogni tentativo. I percorsi manuali usano hash completi di 1–3 byte per salto; i prefissi ambigui non verificano le identità dei nodi.';

  @override
  String get meshNoiseFloor => 'Rumore di fondo (dBm)';

  @override
  String get meshTxAirtime => 'Tempo di trasmissione (s)';

  @override
  String get meshRxAirtime => 'Tempo di ricezione (s)';

  @override
  String get meshUptime => 'Tempo di attività (s)';

  @override
  String get meshBase => 'Base';

  @override
  String get meshEnvironment => 'Ambiente';

  @override
  String get meshStorage => 'Memoria';

  @override
  String get meshManage => 'Contatti e canali';

  @override
  String get meshDiscovery => 'Scoperta';

  @override
  String get meshScanNearby => 'Cerca nelle vicinanze';

  @override
  String get meshSavedContacts => 'Contatti della radio';

  @override
  String get meshSaveToRadio => 'Salva sulla radio';

  @override
  String get meshCopyLink => 'Copia link';

  @override
  String get meshShowChannelQr => 'Mostra codice QR';

  @override
  String get meshChannelActions => 'Azioni del canale';

  @override
  String get meshContactActions => 'Azioni del contatto';

  @override
  String get meshChannelQrWarning =>
      'Chiunque abbia questo codice può leggere e inviare messaggi sul canale.';

  @override
  String get meshBroadcastContact => 'Trasmetti contatto';

  @override
  String get meshImportLink => 'Importa link';

  @override
  String get meshLink => 'Link MeshCore';

  @override
  String get meshHistorySearch => 'Cerca nella cronologia';

  @override
  String get meshLoadOlder => 'Carica precedenti';

  @override
  String get meshSearchHint => 'Cerca testo del messaggio o mittente';

  @override
  String get meshNoResults => 'Nessun messaggio corrispondente';

  @override
  String get meshWrongRadio =>
      'Questo messaggio appartiene a un\'altra radio companion.';

  @override
  String get meshRemoveRadioContactPrompt =>
      'Rimuovere questo contatto dalla radio attuale? La rubrica condivisa e la cronologia dei messaggi vengono conservate. Questa radio non aggiungerà di nuovo il contatto automaticamente.';

  @override
  String meshUnreadCount(int count) {
    return '$count non letti';
  }

  @override
  String get sstvReportTitle => 'Rapporto del segnale SSTV';

  @override
  String get sstvReportCompletion => 'Linee decodificate';

  @override
  String get sstvReportComplete => 'Completo';

  @override
  String get sstvReportPartial => 'Parziale';

  @override
  String get sstvReportAudioDuration => 'Audio misurato';

  @override
  String get sstvReportSampleRate => 'Frequenza di campionamento';

  @override
  String get sstvReportRms => 'Livello audio RMS';

  @override
  String get sstvReportPeak => 'Livello audio di picco';

  @override
  String get sstvReportClipping => 'Campioni a fondo scala';

  @override
  String get sstvReportSyncCount => 'Impulsi di sincronizzazione accettati';

  @override
  String get sstvReportOffset =>
      'Scostamento medio della frequenza di sincronizzazione';

  @override
  String get sstvReportTiming =>
      'Errore RMS della temporizzazione di sincronizzazione';

  @override
  String get sstvReportSilence => 'Silenzio (-inf dBFS)';

  @override
  String get settingsAprsIsBulletins => 'Ricevi bollettini e annunci';

  @override
  String get aprsAllBulletins => 'Tutti i bollettini';

  @override
  String get aprsBulletins => 'Bollettini';

  @override
  String get aprsBulletinCleared => 'Bollettino cancellato';

  @override
  String get aprsBulletinReadOnly => 'Avvisi trasmessi - sola lettura';

  @override
  String get aprsPostBulletinMenu => 'Pubblica bollettino...';

  @override
  String get aprsPostBulletinTitle => 'Pubblica bollettino APRS';

  @override
  String get aprsPostBulletin => 'Pubblica';

  @override
  String get aprsBulletinType => 'Tipo';

  @override
  String get aprsBulletinTypeGeneral => 'Bollettino generale';

  @override
  String get aprsBulletinTypeGroup => 'Bollettino di gruppo';

  @override
  String get aprsBulletinTypeAnnouncement => 'Annuncio';

  @override
  String get aprsBulletinLine => 'Riga';

  @override
  String get aprsBulletinGroup => 'Gruppo';

  @override
  String get aprsBulletinText => 'Testo';

  @override
  String get aprsClearBulletinMenu => 'Cancella bollettino...';

  @override
  String get aprsClearBulletinTitle => 'Cancella bollettino APRS';

  @override
  String get aprsClearBulletinHelp =>
      'Invia un bollettino vuoto per cancellare la riga selezionata sulle stazioni riceventi.';

  @override
  String aprsBulletinBytes(int count) {
    return '$count/67 byte';
  }

  @override
  String get aprsBulletinSendVia => 'Invia tramite';

  @override
  String aprsBulletinAddress(String address) {
    return 'Inviato a $address dal tuo nominativo';
  }

  @override
  String get aprsBulletinHelp =>
      'I bollettini vengono trasmessi una volta e non vengono confermati. Pubblicare di nuovo la stessa riga la sostituisce.';

  @override
  String get aprsBulletinTooLong =>
      'Il testo del bollettino non può superare 67 byte.';

  @override
  String get otaSendBeacon => 'Invia beacon';

  @override
  String get aprsWinlinkCommands => 'Comandi APRSLink';

  @override
  String get aprsJokeCommands => 'Comandi JOKE';

  @override
  String get aprsWinlinkListMail => 'Elenca messaggi in attesa';

  @override
  String get aprsWinlinkReadMail => 'Leggi messaggio';

  @override
  String get aprsWinlinkGateways => 'Trova 3 gateway vicini';

  @override
  String get aprsWinlinkAliases => 'Elenca alias email';

  @override
  String get aprsWinlinkHelp => 'Aiuto';

  @override
  String get aprsWinlinkInfo => 'Informazioni sul servizio';

  @override
  String get aprsWinlinkLogoff => 'Disconnetti';

  @override
  String get aprsWinlinkMessageNumber =>
      'Numero del messaggio dall\'ultimo elenco L';

  @override
  String get aprsWinlinkReplaceDraft =>
      'La bozza attuale verrà sostituita. Controlla il comando, poi premi Invia; nulla viene inviato automaticamente.';

  @override
  String get aprsWinlinkPrepareResponse => 'Prepara risposta di accesso';

  @override
  String get aprsWinlinkPasswordRequired =>
      'Imposta prima la password Winlink nelle Impostazioni. Nel browser ospitato, prepara la risposta nell\'app host; la sua password non viene mai condivisa con il browser.';

  @override
  String get aprsWinlinkInvalidPassword =>
      'La password Winlink salvata è troppo corta per questa richiesta o contiene un carattere richiesto che non può essere inviato via APRS. Controlla la password nelle Impostazioni.';

  @override
  String get otaCommands => 'Comandi OTA';

  @override
  String otaGridCenterTitle(String grid) {
    return '$grid - centro del locatore (approssimativo)';
  }

  @override
  String otaInfoQsos(int count) {
    return 'QSO confermati: $count';
  }

  @override
  String otaInfoWaiting(int count) {
    return 'In attesa di QSL: $count';
  }

  @override
  String otaInfoPoints(int count) {
    return 'Punti: $count';
  }

  @override
  String get otaStartPosition =>
      'Posizione iniziale dell\'operazione (non in diretta)';

  @override
  String get otaNoPosition => 'Nessuna posizione segnalata';

  @override
  String get otaTitle => 'APRS OTA';

  @override
  String get otaCollapse => 'Comprimi strumenti OTA';

  @override
  String get otaExpand => 'Espandi strumenti OTA';

  @override
  String get otaCheckSetup => 'Verifica configurazione';

  @override
  String get otaFindOps => 'Cerca attivazioni';

  @override
  String get otaHost => 'Avvia un\'attivazione';

  @override
  String get otaChase => 'Cerca un contatto';

  @override
  String get otaDetails => 'Dettagli';

  @override
  String get otaBeaconSettings => 'Impostazioni del beacon';

  @override
  String get otaHandbook => 'Manuale';

  @override
  String get otaMyActivity => 'La mia attività';

  @override
  String get otaEndOp => 'Termina attivazione';

  @override
  String get otaViewOp => 'Visualizza attivazione';

  @override
  String get otaOnAir => 'Attivazioni segnalate via radio';

  @override
  String get otaGuide =>
      'I comandi restano in questa conversazione OTA. CHASE richiede un rapporto di posizione; il QSL dell\'attivatore completa il contatto. Un ACK APRS conferma la consegna, non un QSO. Le richieste sono manuali e condividono i limiti di frequenza del bot.';

  @override
  String get otaPositionHelp =>
      'Invia un rapporto di posizione APRS nativo entro 5 minuti, dallo stesso nominativo e SSID. Un locator digitato non vale. Per attivare, sia il comando sia il beacon devono raggiungere OTA via radio. Verifica separatamente il percorso del beacon; la tua posizione sarà pubblica.';

  @override
  String otaWaitingPosition(String station) {
    return 'In attesa della posizione di $station (finestra di 5 minuti; la consegna può subire ritardi)';
  }

  @override
  String otaWaitingQsl(String station) {
    return 'Ricerca contatto con $station: in attesa del QSL dell\'attivatore';
  }

  @override
  String otaPendingQsl(String station) {
    return 'Inoltrato da $station: in attesa del tuo QSL';
  }

  @override
  String otaConfirmed(String station) {
    return 'QSO confermato da $station';
  }

  @override
  String otaHosting(String station) {
    return 'Attivazione: $station';
  }

  @override
  String otaNotHosting(String station) {
    return '$station non ha un\'attivazione in corso';
  }

  @override
  String otaMinutes(int minutes) {
    return 'Restano circa $minutes min';
  }

  @override
  String otaTimer(int minutes, int cap) {
    return 'OTA indica $minutes min rimanenti, $cap min al limite di 2 ore';
  }

  @override
  String otaStats(int qsos, int waiting, int points) {
    return '$qsos QSO, $waiting in attesa di QSL, $points punti';
  }

  @override
  String otaPages(int received, int pages, int shown, int total) {
    return '$received/$pages pagine ricevute; visualizzate $shown/$total stazioni';
  }

  @override
  String get otaNoneReported => 'Nessuna stazione segnalata in questa risposta';

  @override
  String get otaUncertain =>
      'Pagine di risposta discordanti. Aggiorna prima di usare questo elenco.';

  @override
  String get otaStale =>
      'Lo stato potrebbe essere obsoleto; richiedi un aggiornamento';

  @override
  String get otaOpenFailed => 'Impossibile aprire il sito web APRS OTA.';

  @override
  String get otaPrepareCommand => 'Prepara comando OTA';

  @override
  String get otaCommand => 'Messaggio a OTA';

  @override
  String get otaCommandHelp =>
      'Modifica il comando o aggiungi un saluto. Usa comando lo inserisce nell\'editor; premi Invia quando sei pronto.';

  @override
  String get otaUseCommand => 'Usa comando';

  @override
  String get otaReplaceDraft => 'Questo comando sostituirà la bozza attuale.';

  @override
  String get otaBlastWarning =>
      'BLAST invia molti messaggi su un canale radio condiviso. Aggiungi il testo e usalo con moderazione.';

  @override
  String get otaDoneWarning =>
      'Durante un\'attivazione, ogni DONE termina la tua attivazione, anche se aggiungi il nominativo di un altro attivatore. Il saluto finale viene salvato, non inviato ai cacciatori.';

  @override
  String get otaRfRequired =>
      'HOST e il QSL dell\'attivatore usano solo la radio. È richiesta una radio APRS collegata e disponibile; non esiste un\'alternativa via internet. Il percorso del beacon è indipendente.';

  @override
  String get otaUnavailable =>
      'Trasmissione OTA non disponibile. Verifica nominativo, radio, permesso di trasmissione e collegamento selezionato.';

  @override
  String get otaSingleMessage =>
      'I comandi OTA devono rientrare in un solo messaggio APRS. Accorcia il testo; i comandi non possono essere suddivisi.';

  @override
  String otaCooldown(int seconds) {
    return 'Attesa tra richieste/comandi OTA: circa $seconds secondi. Anche altri client possono usare la tua quota del bot.';
  }

  @override
  String get mapWeatherRadar => 'Radar meteo (USA)';

  @override
  String get mapLayers => 'Livelli';

  @override
  String get mapLayerTracks => 'Tracce APRS';

  @override
  String get mapLayerAirplanes => 'Aerei';

  @override
  String get mapLayerAprsIs => 'APRS-IS';

  @override
  String get mapLayerAprsRf => 'APRS-RF';

  @override
  String get mapLayerWinlinkGateways => 'Gateway Winlink';

  @override
  String get mapLayerMeshCore => 'Stazioni MeshCore';

  @override
  String get mapWeatherRadarLoading => 'Caricamento radar...';

  @override
  String get mapWeatherRadarOffline => 'Radar nascosto in modalità offline';

  @override
  String get mapWeatherRadarPaused => 'Radar in pausa';

  @override
  String get mapWeatherRadarUnavailable =>
      'Radar non disponibile; nuovo tentativo ogni 5 minuti';

  @override
  String get mapWeatherRadarStale => 'Radar di almeno 15 minuti fa; nascosto';

  @override
  String get mapWeatherRadarTilesUnavailable =>
      'Alcune tessere radar non sono disponibili';

  @override
  String get mapWeatherRadarRefreshFailed =>
      'Aggiornamento non riuscito; radar precedente';

  @override
  String mapWeatherRadarTime(String time) {
    return 'Osservato: $time UTC';
  }

  @override
  String get mapWeatherRadarOpacity => 'Opacità';

  @override
  String get mapWeatherRadarLegend =>
      'Legenda della riflettività di base NEXRAD in dBZ';

  @override
  String get commsTransferFile => 'Trasferisci file...';

  @override
  String get fileTransferChoose => 'Scegli file';

  @override
  String get fileTransferCallsign =>
      'Nominativo di destinazione (SSID incluso)';

  @override
  String get fileTransferTransmit => 'Trasmetti';

  @override
  String get fileTransferAccept => 'Accetta';

  @override
  String get fileTransferReject => 'Rifiuta';

  @override
  String get fileTransferResume => 'Riprendi';

  @override
  String get fileTransferSave => 'Salva file...';

  @override
  String get fileTransferWarning =>
      'Usa PACSAT su AX.25. Concorda prima una frequenza dedicata ai pacchetti con l\'altra stazione. Non trasferire file sul canale APRS condiviso. Dimensione massima del file: 64 KiB.';

  @override
  String get fileTransferQueued => 'In coda';

  @override
  String get fileTransferOutgoingOffer => 'In attesa di accettazione';

  @override
  String get fileTransferIncomingOffer => 'Offerta di file';

  @override
  String get fileTransferReceiving => 'Ricezione in corso';

  @override
  String get fileTransferSending => 'Trasmissione in corso';

  @override
  String get fileTransferVerifying => 'Verifica e salvataggio';

  @override
  String get fileTransferCompleted => 'Completato';

  @override
  String get fileTransferRejected => 'Rifiutato';

  @override
  String get fileTransferCanceled => 'Annullato';

  @override
  String get fileTransferCancelNote =>
      'Un pacchetto già passato alla radio potrebbe ancora essere trasmesso.';

  @override
  String get fileTransferNoResponse => 'Nessuna risposta';

  @override
  String get fileTransferPaused => 'In pausa';

  @override
  String get fileTransferExpired => 'Offerta scaduta';

  @override
  String get fileTransferFailed => 'Non riuscito';

  @override
  String fileTransferSize(int original, int sent) {
    return '$original byte originali / $sent byte via radio';
  }

  @override
  String fileTransferProgress(int done, int total) {
    return '$done / $total byte confermati';
  }

  @override
  String fileTransferError(String detail) {
    return 'Trasferimento file: $detail';
  }

  @override
  String get fileTransferTooLarge => 'Il file supera 64 KiB';

  @override
  String get fileTransferUnconfirmed =>
      'Nessuna conferma di accodamento. Controlla la chat prima di trasmettere di nuovo.';

  @override
  String fileTransferSelectedFile(String name, int size) {
    return '$name ($size byte)';
  }

  @override
  String get aprsOutbox => 'Posta in uscita APRS';

  @override
  String get aprsLinkAutomatic => 'Automatico';

  @override
  String get aprsLinkRfOnly => 'Solo RF';

  @override
  String get aprsLinkInternetOnly => 'Solo internet';

  @override
  String get aprsLinkBoth => 'RF + internet';

  @override
  String get aprsObservations => 'Osservazioni di ricezione';

  @override
  String get aprsObservationsHelp =>
      'Ultime 1.000 osservazioni dei decoder. I dati storici non dimostrano mai la raggiungibilità RF attuale.';

  @override
  String get aprsObservationDirect => 'RF diretta';

  @override
  String get aprsObservationDigipeated => 'RF ripetuta';

  @override
  String get aprsObservationThirdParty => 'Pacchetto di terze parti';

  @override
  String get aprsObservationLoopback => 'Loopback';

  @override
  String get aprsObservationInvalid => 'APRS non valido';

  @override
  String get aprsObservationLive => 'In diretta';

  @override
  String get aprsObservationHistory => 'Storico';

  @override
  String get aprsObservationPending => 'Non ancora archiviato';

  @override
  String get aprsObservationSameDecoder =>
      'Decodifica ripetuta su questo collegamento';

  @override
  String get aprsObservationOtherDecoder =>
      'Altro decoder su questo collegamento';

  @override
  String aprsObservationStorageError(String detail) {
    return 'Errore dell\'archivio osservazioni: $detail';
  }

  @override
  String get aprsQueueUnconfirmed =>
      'Nessuna conferma ricevuta. La bozza è conservata; controlla la posta in uscita prima di reinviare.';

  @override
  String get aprsOutboxEmpty => 'Nessun messaggio APRS in uscita';

  @override
  String get aprsDeliveryQueued => 'In coda';

  @override
  String get aprsDeliverySent => 'Inoltrato al trasporto';

  @override
  String get aprsDeliveryDigipeated => 'Ricevuto tramite ripetitore digitale';

  @override
  String get aprsDeliveryDelivered => 'Confermato';

  @override
  String get aprsDeliveryRejected => 'Rifiutato';

  @override
  String get aprsDeliveryFailed => 'Nessuna conferma';

  @override
  String get aprsDeliveryPaused => 'In pausa';

  @override
  String get aprsDeliveryStopped => 'Interrotto';

  @override
  String get aprsRetryResume => 'Riprova / riprendi';

  @override
  String get aprsStopRetries => 'Interrompi i tentativi';

  @override
  String get aprsStopNote =>
      'L\'inoltro al trasporto non prova la consegna. L\'interruzione impedisce nuovi tentativi; una copia già inoltrata potrebbe ancora essere trasmessa.';

  @override
  String get aprsRetrySettings => 'Tentativi predefiniti per i nuovi messaggi';

  @override
  String get aprsRetryAttempts => 'Tentativi totali';

  @override
  String get aprsRetrySeconds => 'Attesa base (secondi)';

  @override
  String get aprsEmptyMessage => 'Inserisci un messaggio APRS.';

  @override
  String get aprsControlChars =>
      'I messaggi APRS non possono contenere caratteri di controllo come interruzioni di riga o tabulazioni.';

  @override
  String get aprsReservedText =>
      'Il testo APRS non può contenere parentesi graffe, barre verticali o tilde.';

  @override
  String get aprsTooLong => 'Il messaggio APRS supera il limite di 20 parti.';

  @override
  String get aprsInvalidAddress =>
      'Nominativo, destinazione o percorso APRS non valido.';

  @override
  String aprsSendFailed(String detail) {
    return 'Richiesta APRS non riuscita: $detail';
  }

  @override
  String get tipsTitle => 'Suggerimenti';

  @override
  String get tipsShowOnStart => 'Mostra all\'avvio';

  @override
  String get tipsPrevious => 'Precedente';

  @override
  String get tipsNext => 'Successivo';

  @override
  String get tipsDone => 'Fatto';

  @override
  String get tipsTodo => 'Da fare';

  @override
  String tipsOpenSettings(String tab) {
    return 'Apri Impostazioni / $tab';
  }

  @override
  String tipsOpenFeature(String feature) {
    return 'Apri $feature';
  }

  @override
  String tipsPosition(int current) {
    return 'Suggerimento n. $current';
  }

  @override
  String get tipsLicenseTitle =>
      'Sblocca le funzioni di trasmissione di HTCommander';

  @override
  String get tipsLicenseBody =>
      'Se hai una licenza radioamatoriale, inserisci il tuo nominativo e scegli un ID stazione da 0 a 15 in Impostazioni / Licenza. Seleziona «Consenti a questa applicazione di trasmettere» e salva. Questo sblocca messaggi, posta Winlink, terminale, BBS e altre funzioni di trasmissione. Abilita la trasmissione solo se la tua licenza lo consente.';

  @override
  String get tipsWinlinkTitle => 'Configura la posta Winlink';

  @override
  String get tipsWinlinkBody =>
      'Crea un account su Winlink.org per il tuo nominativo, poi inserisci la password del tuo account Winlink in Impostazioni / Winlink e salva. Con nominativo e permesso di trasmissione configurati, viene abilitata la scheda Posta. La password Winlink è diversa dal codice di accesso APRS-IS.';

  @override
  String get tipsAprsIsTitle => 'Connettiti ad APRS via Internet';

  @override
  String get tipsAprsIsBody =>
      'In Impostazioni / APRS, abilita APRS-IS, scegli una regione del server e inserisci il codice di accesso APRS-IS per il tuo nominativo autorizzato. Scegli un raggio di ricezione e salva. APRS-IS permette di seguire le stazioni vicine e scambiare messaggi APRS via Internet senza un gateway radio locale.';

  @override
  String get tipsPushTitle => 'Ricevi notifiche push APRS';

  @override
  String get tipsPushBody =>
      'Su Android o iOS, abilita prima APRS-IS con un codice di accesso valido. Poi abilita le notifiche APRS nel cloud in Impostazioni / APRS e autorizza le notifiche quando richiesto. I messaggi indirizzati alla tua stazione potranno così avvisarti anche quando l\'app è in background. Questa opzione non è disponibile su desktop o sul Web.';

  @override
  String get tipsSatelliteTitle => 'Esplora la modalità satellite';

  @override
  String get tipsSatelliteBody =>
      'Abilita il supporto satelliti in Impostazioni / Applicazione per mostrare la scheda Satellite. Imposta la tua posizione in Impostazioni / Licenza oppure usa il GPS, così le previsioni dei passaggi saranno calcolate per la tua stazione. Apri Satellite per esplorare i prossimi passaggi e le funzioni di inseguimento radio supportate.';

  @override
  String get tipsFccTitle =>
      'Cerca nominativi radioamatoriali statunitensi offline';

  @override
  String get tipsFccBody =>
      'Apri Ricerca nominativo dal menu Aiuto e scarica il database dei nominativi FCC. Potrai così cercare radioamatori statunitensi senza connessione Internet. Mantieni aggiornato il database per includere le modifiche recenti alle licenze. I database offline possono essere scaricati nelle app native, non nei browser Web.';

  @override
  String get tipsGatewaysTitle => 'Trova gateway Winlink offline';

  @override
  String get tipsGatewaysBody =>
      'In Impostazioni / Winlink, scarica l\'elenco offline dei gateway Winlink prima di andare in luoghi senza Internet. In Mappa, abilita «Mostra gateway Winlink» per trovare gateway vicini e le loro frequenze. Seleziona un gateway compatibile per sincronizzare la posta. I download richiedono Internet e non sono disponibili sul Web.';

  @override
  String get tipsSpeechTitle => 'Trasforma la voce ricevuta in testo';

  @override
  String get tipsSpeechBody =>
      'Sulle piattaforme con supporto audio, apri Impostazioni / Comunicazioni per configurare la conversione da voce a testo. Su desktop, scegli e scarica un modello di riconoscimento e seleziona la sua lingua. Android usa il riconoscimento locale del dispositivo. In Comunicazioni, abilita la conversione da voce a testo e ricevi audio radio per vedere le trascrizioni. La disponibilità dipende dal dispositivo; non è supportata sul Web o su iOS.';

  @override
  String get tipsFirstMailTitle => 'Invia la tua prima email Winlink';

  @override
  String get tipsFirstMailBody =>
      'Dopo aver configurato il tuo account Winlink, apri Posta e scrivi una breve email di prova. Mettila in coda per l\'invio, poi sincronizza con un gateway Winlink compatibile. Puoi anche selezionare un gateway sulla Mappa e avviare la sincronizzazione della posta. Mantieni piccoli messaggi e allegati per velocizzare i trasferimenti radio.';

  @override
  String get tipsWeatherTitle => 'Ottieni un bollettino meteo tramite APRS';

  @override
  String get tipsWeatherBody =>
      'Con nominativo e permesso di trasmissione configurati, apri il menu della scheda APRS e scegli «Richiedi bollettino meteo». Seleziona posizione, orario e tipo di bollettino, poi invia la richiesta a WxBot. Serve un percorso APRS verso il servizio, tramite APRS-IS o un gateway radio; le risposte appaiono come messaggi APRS.';

  @override
  String get tipsSmsTitle => 'Invia un SMS tramite APRS';

  @override
  String get tipsSmsBody =>
      'Apri il menu della scheda APRS e scegli APRS SMS. Inserisci un numero di telefono supportato e un breve messaggio. Il destinatario deve prima aderire al servizio del gateway usando il link nella finestra SMS. È necessario un percorso APRS verso il servizio. I paesi e i formati dei numeri supportati sono spiegati nella finestra.';

  @override
  String get tipsLocationTitle => 'Imposta la posizione della tua stazione';

  @override
  String get tipsLocationBody =>
      'In Impostazioni / Licenza, scegli una posizione manuale o una sorgente GPS disponibile. Una posizione corretta migliora le mappe APRS, le ricerche di gateway vicini e le previsioni dei passaggi satellitari. Aggiorna la posizione manuale quando ti sposti.';

  @override
  String get tipsContactsTitle => 'Salva le stazioni utili in Contatti';

  @override
  String get tipsContactsBody =>
      'Usa Contatti per salvare le stazioni a cui invii messaggi o ti connetti spesso. Aggiungi stazioni APRS utili, gateway Winlink e stazioni packet radio per ritrovarli rapidamente senza digitare di nuovo i nominativi.';

  @override
  String get tipsPacketsTitle => 'Scopri cosa succede sulle frequenze radio';

  @override
  String get tipsPacketsBody =>
      'Apri Pacchetti per esaminare il traffico di pacchetti ricevuto e i dati decodificati. È utile per imparare APRS o diagnosticare problemi di connessione radio. Il solo ascolto non richiede di abilitare la trasmissione.';

  @override
  String get commsOriginalSpeech => 'Riconoscimento vocale originale';

  @override
  String commsSpeechDiagnostics(int queueMs, int decodeMs) {
    return 'Voce in testo: audio in coda $queueMs ms; ultima decodifica $decodeMs ms';
  }

  @override
  String get settingsCustomMapEnabled =>
      'Usa una sorgente di mappe personalizzata';

  @override
  String get settingsCustomMapUrl => 'URL delle tessere della mappa';

  @override
  String get settingsCustomMapAttribution => 'Attribuzione (facoltativa)';

  @override
  String get settingsCustomMapHelp =>
      'Usa un URL di tessere raster XYZ in Web Mercator (PNG, JPEG o WebP). Rispetta l’attribuzione e le condizioni d’uso del fornitore; scarica mappe offline solo se consentito. Sul Web il server deve consentire CORS e le pagine HTTPS richiedono tessere HTTPS. Le tessere personalizzate mantengono i colori originali in modalità scura.';

  @override
  String get settingsCustomMapInvalid =>
      'Inserisci un URL raster XYZ HTTP/HTTPS valido con tutti e tre i segnaposto delle coordinate dell’esempio. Le pagine HTTPS richiedono tessere HTTPS.';

  @override
  String get mapDownloadFailed =>
      'Download della mappa non riuscito. Alcune tessere potrebbero non essere nella cache; controlla la scheda Debug e riprova.';

  @override
  String get appTitle => 'Handi-Talkie Commander';

  @override
  String get menuFile => 'File';

  @override
  String get menuConnect => 'Connetti...';

  @override
  String get menuDisconnect => 'Disconnetti';

  @override
  String get menuSettings => 'Impostazioni...';

  @override
  String get menuExit => 'Esci';

  @override
  String get menuRadios => 'Radio';

  @override
  String get menuDualWatch => 'Doppio ascolto';

  @override
  String get menuScan => 'Scansione';

  @override
  String get menuRegions => 'Regioni';

  @override
  String get menuFmRadio => 'Radio FM...';

  @override
  String get menuExportChannels => 'Esporta canali...';

  @override
  String get menuImportChannels => 'Importa canali...';

  @override
  String get menuMacRadio => 'Radio';

  @override
  String get menuMacDisplay => 'Schermo';

  @override
  String get fmRadioTitle => 'Radio FM';

  @override
  String fmRadioMhz(String value) {
    return '${value}MHz';
  }

  @override
  String get fmRadioOff => 'Spenta';

  @override
  String get fmRadioPowerTooltip => 'Accendi o spegni la radio FM';

  @override
  String get radioPowerTooltip => 'Accendi o spegni la radio';

  @override
  String get radioPoweredOff => 'La radio è spenta';

  @override
  String get fmRadioSeekDownTooltip => 'Cerca indietro';

  @override
  String get fmRadioStepDownTooltip => 'Sintonizza in giù';

  @override
  String get fmRadioStopTooltip => 'Spegni';

  @override
  String get fmRadioStepUpTooltip => 'Sintonizza in su';

  @override
  String get fmRadioSeekUpTooltip => 'Cerca avanti';

  @override
  String get fmRadioStationsHeader => 'Stazioni preferite';

  @override
  String get fmRadioAddStationTooltip => 'Aggiungi la frequenza corrente';

  @override
  String get fmRadioNoStations => 'Nessuna stazione preferita';

  @override
  String get fmRadioStationNameLabel => 'Nome stazione';

  @override
  String get fmRadioRenameTitle => 'Nome stazione';

  @override
  String get fmRadioDeleteTitle => 'Elimina stazione';

  @override
  String fmRadioDeleteMessage(String name) {
    return 'Rimuovere \"$name\" dalle stazioni preferite?';
  }

  @override
  String get commonClose => 'Chiudi';

  @override
  String get commonCancel => 'Annulla';

  @override
  String get commonOk => 'OK';

  @override
  String get stationConnectErrorTitle => 'Impossibile connettersi';

  @override
  String get stationConnectErrorEdit => 'Modifica contatto';

  @override
  String stationConnectErrorRegion(String region) {
    return 'La regione \"$region\" configurata per questo contatto non è stata trovata sulla radio. Vuoi modificare il contatto?';
  }

  @override
  String stationConnectErrorChannel(String channel) {
    return 'Il canale \"$channel\" configurato per questo contatto non è stato trovato sulla radio. Vuoi modificare il contatto?';
  }

  @override
  String get stationConnectErrorNoChannel =>
      'Nessun canale è configurato per questo contatto. Vuoi modificare il contatto?';

  @override
  String get aboutCheckForUpdates => 'Verifica aggiornamenti';

  @override
  String aboutVersionAuthor(String version) {
    return 'Versione $version\nYlian Saint-Hilaire, KK7VZT\nOpen Source, licenza Apache 2.0';
  }

  @override
  String get settingsLanguage => 'Lingua';

  @override
  String get settingsLanguageHint =>
      'Scegli la lingua usata dall\'applicazione. \'Predefinita di sistema\' segue la lingua del dispositivo.';

  @override
  String get settingsThemeMode => 'Tema';

  @override
  String get settingsThemeModeHint =>
      'Scegli l\'aspetto chiaro o scuro. \'Predefinito di sistema\' segue l\'impostazione del dispositivo.';

  @override
  String get settingsThemeModeSystem => 'Predefinito di sistema';

  @override
  String get settingsThemeModeLight => 'Chiaro';

  @override
  String get settingsThemeModeDark => 'Scuro';

  @override
  String get languageSystem => 'Predefinita di sistema';

  @override
  String get languageEnglish => 'Inglese';

  @override
  String get languageFrench => 'Francese';

  @override
  String get languageSpanish => 'Spagnolo';

  @override
  String get languageChinese => 'Cinese';

  @override
  String get languageJapanese => 'Giapponese';

  @override
  String get languageHindi => 'Hindi';

  @override
  String get languageGerman => 'Tedesco';

  @override
  String get languagePolish => 'Polacco';

  @override
  String get languageItalian => 'Italiano';

  @override
  String get menuAudio => 'Audio';

  @override
  String get menuAudioEnabled => 'Audio abilitato';

  @override
  String get menuSoftwareModem => 'Modem software';

  @override
  String get menuModemDisabled => 'Disabilitato';

  @override
  String get menuAprsModem => 'Modem APRS';

  @override
  String get menuView => 'Visualizza';

  @override
  String get menuRadio => 'Radio';

  @override
  String get menuTabs => 'Schede';

  @override
  String get menuTabNames => 'Nomi delle schede';

  @override
  String get menuTabsOnRight => 'Schede a destra';

  @override
  String get menuAllChannels => 'Tutti i canali';

  @override
  String get menuChannelFrequency => 'Frequenza del canale';

  @override
  String get menuStatusBar => 'Barra di stato';

  @override
  String get menuHelp => 'Aiuto';

  @override
  String get menuRadioInformation => 'Informazioni radio...';

  @override
  String get menuRadioBackup => 'Backup della radio...';

  @override
  String get menuRadioRestore => 'Ripristina radio...';

  @override
  String get radioBackupUnavailable =>
      'Collega una radio sbloccata con i canali caricati prima di creare o ripristinare un backup.';

  @override
  String get radioBackupIncomplete =>
      'Nel backup mancano canali o impostazioni della radio.';

  @override
  String get radioBackupInvalid =>
      'Il file selezionato non è un backup valido di una radio HTCommander.';

  @override
  String get radioBackupIncompatible =>
      'Questo backup non è compatibile con il modello della radio collegata o con la struttura dei suoi canali o delle sue impostazioni.';

  @override
  String get radioBackupSaved => 'Backup della radio salvato.';

  @override
  String get radioBackupDownloadStarted =>
      'È iniziato il download del backup della radio.';

  @override
  String get radioBackupSaveFailed =>
      'Impossibile salvare il backup della radio.';

  @override
  String get radioBackupOpenFailed =>
      'Impossibile aprire il file di backup della radio.';

  @override
  String radioRestoreConfirm(String radioName) {
    return 'Ripristinare questo backup su $radioName? Verranno sovrascritti tutti i canali e le impostazioni della radio incluse. L\'operazione non può essere annullata. Gli abbinamenti Bluetooth non verranno modificati.';
  }

  @override
  String get radioRestoreAction => 'Ripristina backup';

  @override
  String get radioRestoreInterrupted =>
      'Il ripristino della radio non è stato completato. Alcuni canali potrebbero essere già stati modificati.';

  @override
  String get radioRestoreSent =>
      'Comandi di ripristino inviati. Controlla canali e impostazioni della radio prima di utilizzarla.';

  @override
  String get radioRegionTransferFailed =>
      'Tempo scaduto durante l\'attesa del caricamento dei canali della radio.';

  @override
  String get menuGpsInformation => 'Informazioni GPS...';

  @override
  String get menuCheckForUpdatesEllipsis => 'Verifica aggiornamenti...';

  @override
  String get menuCheckForUpdates => 'Verifica aggiornamenti';

  @override
  String get menuAbout => 'Informazioni su...';

  @override
  String get tabComms => 'Comunicazioni';

  @override
  String get tabAudio => 'Audio';

  @override
  String get tabAprs => 'APRS';

  @override
  String get tabMap => 'Mappa';

  @override
  String get tabMail => 'Posta';

  @override
  String get tabTerminal => 'Terminale';

  @override
  String get tabContacts => 'Contatti';

  @override
  String get tabBbs => 'BBS';

  @override
  String get tabTorrent => 'Torrent';

  @override
  String get tabPackets => 'Pacchetti';

  @override
  String get tabDebug => 'Debug';

  @override
  String get tabRadio => 'Radio';

  @override
  String get stateDisconnected => 'Disconnesso';

  @override
  String get stateConnecting => 'Connessione in corso...';

  @override
  String get stateConnected => 'Connesso';

  @override
  String get stateUnableToConnect => 'Impossibile connettersi';

  @override
  String get radioCannotConnectTitle => 'Impossibile connettersi alla radio';

  @override
  String get radioCannotConnectBody =>
      'Avvicina la radio e riprova. Assicurati inoltre che la radio non sia già connessa a un altro dispositivo o a un\'altra applicazione. In tal caso, disconnettila lì prima di riconnetterla in HTCommander.';

  @override
  String get radioCannotConnectImageDescription =>
      'L\'icona della radio connessa e il pulsante di disconnessione nell\'app del produttore';

  @override
  String get stateAccessDenied => 'Accesso negato';

  @override
  String get stateSelectRadio => 'Seleziona radio';

  @override
  String statusBattery(int percent) {
    return 'Batteria: $percent%';
  }

  @override
  String get statusCheckingBluetooth => 'Verifica del Bluetooth...';

  @override
  String get statusBluetoothNotAvailable => 'Bluetooth non disponibile';

  @override
  String get statusBluetoothNotAuthorized => 'Autorizzazione Bluetooth negata';

  @override
  String get statusScanningForRadios => 'Ricerca di radio...';

  @override
  String get statusErrorScanning => 'Errore durante la ricerca di radio';

  @override
  String get statusNoCompatibleRadios => 'Nessuna radio compatibile trovata';

  @override
  String get statusAllRadiosConnected => 'Tutte le radio sono già connesse';

  @override
  String statusConnectingTo(String name) {
    return 'Connessione a $name...';
  }

  @override
  String statusConnectedTo(String name) {
    return 'Connesso a $name';
  }

  @override
  String statusFailedToConnect(String name) {
    return 'Connessione a $name non riuscita';
  }

  @override
  String get statusDisconnecting => 'Disconnessione in corso...';

  @override
  String get settingsTabLicense => 'Licenza';

  @override
  String get settingsTabAprs => 'APRS';

  @override
  String get settingsTabComms => 'Comunicazioni';

  @override
  String get settingsTabWinlink => 'Winlink';

  @override
  String get settingsTabEchoLink => 'EchoLink';

  @override
  String get settingsTabAllStar => 'AllStarLink';

  @override
  String get settingsAllStarIntro =>
      'Connettiti a un nodo AllStarLink tramite internet usando IAX2.';

  @override
  String get settingsAllStarNodes => 'Nodi salvati';

  @override
  String get settingsAllStarNoNodes =>
      'Nessun nodo configurato. Aggiungi un nodo per connetterti.';

  @override
  String get settingsAllStarAddNode => 'Aggiungi nodo';

  @override
  String get settingsAllStarEditNode => 'Modifica nodo';

  @override
  String get settingsAllStarNodeName => 'Nome';

  @override
  String get settingsAllStarNodeNameHint => 'es. Il mio ripetitore';

  @override
  String get settingsAllStarNodeHost => 'Host';

  @override
  String get settingsAllStarNodePort => 'Porta';

  @override
  String get settingsAllStarNodeUser => 'Nome utente IAX';

  @override
  String get settingsAllStarNodeSecret => 'Secret IAX';

  @override
  String get settingsAllStarNodeNumber => 'Numero nodo';

  @override
  String get settingsAllStarNodeHelp =>
      'L\'host, il nome utente IAX e il secret provengono dal file iax.conf del nodo; il numero del nodo è il nodo AllStarLink a cui vuoi connetterti.';

  @override
  String get settingsAllStarDeleteNode => 'Elimina nodo';

  @override
  String settingsAllStarDeleteNodeConfirm(String name) {
    return 'Rimuovere \"$name\" dai nodi salvati?';
  }

  @override
  String get settingsAllStarAccount => 'Account AllStarLink';

  @override
  String get settingsAllStarAccountIntro =>
      'Usa il tuo account del portale AllStarLink per connetterti ai nodi pubblici (WT) senza credenziali per singolo nodo.';

  @override
  String get settingsAllStarAccountForCallsign =>
      'Inserisci la password dell\'account del portale AllStarLink del tuo nominativo.';

  @override
  String get settingsAllStarAccountPassword => 'Password account';

  @override
  String get settingsAllStarAuthenticate => 'Autentica';

  @override
  String get settingsAllStarReauthenticate => 'Autentica di nuovo';

  @override
  String settingsAllStarAccountAuthorized(String callsign) {
    return 'Autorizzato come $callsign';
  }

  @override
  String get settingsAllStarAccountNotAuthorized => 'Non autorizzato';

  @override
  String get settingsAllStarAuthSuccess => 'Autenticazione riuscita.';

  @override
  String settingsAllStarAuthFailed(String message) {
    return 'Autenticazione non riuscita: $message';
  }

  @override
  String get settingsAllStarNoCallsign =>
      'Imposta il tuo nominativo nelle impostazioni del nominativo prima di autenticarti.';

  @override
  String get settingsAllStarAuthMode => 'Autenticazione';

  @override
  String get settingsAllStarAuthModeAccount => 'Account (WT)';

  @override
  String get settingsAllStarAuthModeNode => 'Credenziali nodo';

  @override
  String get settingsAllStarHostTitle => 'Ospita un nodo';

  @override
  String get settingsAllStarHostIntro =>
      'Instrada l\'audio tra una radio e la rete AllStarLink. Ottieni un numero di nodo e una password da allstarlink.org, poi blocca una radio su AllStarLink nella scheda Comms.';

  @override
  String get settingsAllStarHostPassword => 'Password nodo';

  @override
  String get settingsAllStarHostPort => 'Porta IAX';

  @override
  String get settingsAllStarHostRegistration => 'Registrazione';

  @override
  String get settingsAllStarHostRegIax => 'AllStarLink (IAX)';

  @override
  String get settingsAllStarHostRegHttp => 'AllStarLink (HTTP)';

  @override
  String get settingsAllStarHostRegNone => 'Nessuna (privato)';

  @override
  String get settingsAllStarHostAllowWt =>
      'Consenti connessioni Web Transceiver';

  @override
  String get settingsAllStarHostAllowWtHint =>
      'Consenti alle persone che usano il client pubblico Web Transceiver di AllStarLink di connettersi al tuo nodo. Il token del portale di ogni chiamante viene verificato con AllStarLink.';

  @override
  String settingsAllStarHostNote(int port) {
    return 'L\'hosting richiede l\'inoltro di UDP $port a questo computer. In qualità di operatore di controllo sei responsabile di tutto l\'audio instradato verso l\'RF.';
  }

  @override
  String get settingsTabServers => 'Server';

  @override
  String get settingsTabMap => 'Mappa';

  @override
  String get settingsTabLimits => 'Limiti';

  @override
  String get settingsTabApplication => 'Applicazione';

  @override
  String get settingsAdd => 'Aggiungi';

  @override
  String get settingsRemove => 'Rimuovi';

  @override
  String get settingsDownload => 'Scarica';

  @override
  String get settingsRetry => 'Riprova';

  @override
  String get settingsPreview => 'Anteprima';

  @override
  String get settingsNone => 'Nessuno';

  @override
  String get settingsLicenseInfo =>
      'Negli Stati Uniti è necessaria una licenza di radioamatore per trasmettere. Visita il sito web dell\'ARRL per maggiori informazioni su come ottenere la licenza.';

  @override
  String get settingsCallSignStationId => 'Nominativo e ID stazione';

  @override
  String get settingsCallSign => 'Nominativo';

  @override
  String get settingsCallSignHint => 'es. W1AW';

  @override
  String get settingsStationId => 'ID stazione';

  @override
  String get settingsAllowTransmit =>
      'Consenti a questa applicazione di trasmettere';

  @override
  String get settingsCallSignHelp =>
      'Inserisci un nominativo valido (almeno 3 caratteri) per abilitare la trasmissione';

  @override
  String get settingsLocation => 'Posizione';

  @override
  String get settingsLocationInfo =>
      'Scegli da dove proviene la tua posizione attuale. Viene inviata alla radio e usata per APRS-IS e il tracciamento dei satelliti.';

  @override
  String get settingsLocationSourceGps => 'Dal GPS (radio o GPS seriale)';

  @override
  String get settingsLocationSourceManual => 'Imposta manualmente';

  @override
  String get settingsLocationSourcePhone =>
      'Usa la posizione di questo dispositivo';

  @override
  String get settingsLocationPhoneDenied =>
      'L\'accesso alla posizione è stato negato o non è disponibile. HTCommander non può usare la posizione di questo dispositivo.';

  @override
  String get settingsLocationPhoneOpenSettings => 'Apri impostazioni';

  @override
  String get settingsLocationLatitude => 'Latitudine';

  @override
  String get settingsLocationLongitude => 'Longitudine';

  @override
  String get settingsLocationSelectOnMap => 'Seleziona sulla mappa…';

  @override
  String get settingsLocationNotSet =>
      'Nessuna posizione impostata. Seleziona una posizione sulla mappa.';

  @override
  String get locationPickerTitle => 'Seleziona posizione';

  @override
  String get locationPickerHint =>
      'Sposta e ingrandisci la mappa in modo che l\'indicatore sia sulla tua posizione, poi premi OK.';

  @override
  String get settingsAprsIntro =>
      'Configura i percorsi di instradamento APRS per la trasmissione dei pacchetti.';

  @override
  String get settingsAprsRoutes => 'Percorsi APRS';

  @override
  String get settingsAprsIsTitle => 'Gateway internet';

  @override
  String get settingsAprsIsIntro =>
      'Connettiti alla rete APRS-IS per inviare e ricevere pacchetti APRS tramite internet e per instradare i pacchetti tra internet e l\'RF.';

  @override
  String get settingsAprsIsNoCallSign =>
      'Imposta il tuo nominativo nella scheda Licenza per abilitare APRS-IS.';

  @override
  String get settingsAprsIsEnable => 'Abilita APRS-IS';

  @override
  String get settingsAprsIsPasscode => 'Codice di accesso';

  @override
  String settingsAprsIsPasscodeFor(String callSign) {
    return 'Passcode per $callSign';
  }

  @override
  String get settingsAprsIsPasscodeHint => 'Inserisci il tuo passcode APRS-IS';

  @override
  String get settingsAprsIsServer => 'Server';

  @override
  String get settingsAprsIsServerRegion => 'Regione del server';

  @override
  String get settingsAprsIsRegionWorldwide => 'Mondiale';

  @override
  String get settingsAprsIsRegionNorthAmerica => 'Nord America';

  @override
  String get settingsAprsIsRegionSouthAmerica => 'Sud America';

  @override
  String get settingsAprsIsRegionEurope => 'Europa';

  @override
  String get settingsAprsIsRegionAsia => 'Asia';

  @override
  String get settingsAprsIsRegionOceania => 'Oceania';

  @override
  String get settingsAprsIsRegionCustom => 'Personalizzato';

  @override
  String get settingsAprsIsRange => 'Raggio';

  @override
  String get settingsAprsIsRangeOff => 'Solo messaggi per me';

  @override
  String settingsAprsIsRangeMiles(int miles) {
    return '$miles miglia';
  }

  @override
  String settingsAprsIsRangeKm(int km) {
    return '$km km';
  }

  @override
  String get settingsAprsIsCenter => 'Centro (ultimo GPS)';

  @override
  String get settingsAprsIsNoPosition => 'Nessuna posizione GPS ancora';

  @override
  String get settingsAprsIsRangeHelp =>
      'Ricevi il traffico APRS entro questo raggio dalla tua ultima posizione GPS confermata, ottenuta da una radio o da un GPS seriale.';

  @override
  String get settingsAprsIsGateToRf =>
      'Instrada i messaggi da internet all\'RF (IGate)';

  @override
  String get settingsAprsIsGateToRfHelp =>
      'Trasmetti sull\'RF i messaggi provenienti da internet per le stazioni ascoltate localmente nell\'ultima ora. Richiede una radio con un canale APRS.';

  @override
  String get settingsAprsCloudNotifications =>
      'Notifiche push (aprs.meshcentral.com)';

  @override
  String get settingsAprsCloudNotificationsHelp =>
      'Registrati al server aprs.meshcentral.com per ricevere come notifiche push i messaggi APRS indirizzati alla tua stazione, anche quando l\'app è chiusa. Richiede che APRS-IS sia abilitato con un passcode valido.';

  @override
  String get settingsAprsFiTitle => 'Recupero da APRS.fi';

  @override
  String get settingsAprsFiIntro =>
      'Fornisci la tua chiave API personale di aprs.fi per recuperare i messaggi APRS indirizzati a te ricevuti mentre questa app era offline. I messaggi vengono uniti a quelli che hai già.';

  @override
  String get settingsAprsFiApiKey => 'Chiave API aprs.fi';

  @override
  String get settingsAprsFiApiKeyHint => 'Inserisci la tua chiave API aprs.fi';

  @override
  String get settingsAprsFiTestNoKey => 'Inserisci prima una chiave API.';

  @override
  String get settingsAprsFiTestNoCallSign => 'Imposta prima il tuo nominativo.';

  @override
  String get settingsAprsFiTestMessagesTitle => 'Messaggi di test APRS.fi';

  @override
  String settingsAprsFiTestSuccess(int count) {
    return 'Riuscito, trovati $count messaggi.';
  }

  @override
  String get settingsEditRoute => 'Modifica percorso';

  @override
  String get settingsEditRouteProtected =>
      'Il percorso integrato non può essere modificato';

  @override
  String get settingsDeleteRoute => 'Elimina percorso';

  @override
  String get settingsDeleteRouteProtected =>
      'Il percorso integrato non può essere rimosso';

  @override
  String get settingsMoveRouteUp => 'Sposta su';

  @override
  String get settingsMoveRouteDown => 'Sposta giù';

  @override
  String get settingsCommsIntro =>
      'Configura le impostazioni di riconoscimento vocale e sintesi vocale.';

  @override
  String get settingsSpeechToText => 'Da voce a testo';

  @override
  String get settingsSpeechAdvanced => 'Opzioni avanzate';

  @override
  String get settingsSpeechToTextInfo =>
      'Trascrive in testo l\'audio radio ricevuto. Funziona completamente offline su questo dispositivo.';

  @override
  String get settingsSpeechFuzzyCallsigns =>
      'Suggerisci nominativi noti nelle trascrizioni finali';

  @override
  String get settingsSpeechFuzzyCallsignsHelp =>
      'Corregge i probabili errori solo quando corrisponde una sola stazione nota. I nominativi validi non vengono modificati.';

  @override
  String get settingsSpeechReplacements => 'Sostituzioni nella trascrizione';

  @override
  String get settingsSpeechReplacementsHelp =>
      'Inserisci una frase e la relativa sostituzione per riga, ad esempio: cue ess ell => QSL.';

  @override
  String get settingsSpeechReplacementsInvalid =>
      'Usa una frase diversa e non vuota per riga, seguita da => e dalla sostituzione.';

  @override
  String get settingsSpeechAlerts => 'Avvisi vocali';

  @override
  String get settingsSpeechAlertsHelp =>
      'Avvisa quando il tuo nominativo o un termine monitorato appare in una trascrizione finale mentre HTCommander è in background.';

  @override
  String get settingsSpeechAlertTerms =>
      'Nominativi e parole chiave monitorati';

  @override
  String get settingsSpeechAlertTermsHelp =>
      'Inserisci un nominativo o una parola chiave per riga. Il nominativo configurato è sempre incluso.';

  @override
  String get settingsSpeechAlertTermsInvalid =>
      'Inserisci al massimo 64 termini, ognuno lungo non più di 80 caratteri.';

  @override
  String get settingsModel => 'Modello';

  @override
  String get settingsRecognitionLanguage => 'Lingua di riconoscimento';

  @override
  String get settingsRecognitionLanguageHelp =>
      'Le modifiche alla lingua hanno effetto al successivo avvio del motore.';

  @override
  String get settingsStatus => 'Stato';

  @override
  String settingsModelInstalled(String suffix) {
    return 'Modello installato$suffix';
  }

  @override
  String settingsDownloadingModelPct(String percent) {
    return 'Download del modello… $percent%';
  }

  @override
  String get settingsDownloadingModel => 'Download del modello…';

  @override
  String settingsInstallingModelPct(String percent) {
    return 'Installazione del modello… $percent%';
  }

  @override
  String get settingsInstallingModel => 'Installazione del modello…';

  @override
  String get settingsModelInstallError => 'Impossibile installare il modello.';

  @override
  String settingsModelNotDownloaded(String downloadLabel) {
    return 'Modello non scaricato. $downloadLabel avviene una sola volta e viene memorizzato in cache su questo dispositivo.';
  }

  @override
  String settingsBytesOf(String received, String total) {
    return '$received di $total';
  }

  @override
  String get settingsRemoveSttModelTitle =>
      'Rimuovere il modello da voce a testo?';

  @override
  String settingsRemoveSttModelBody(String name) {
    return 'Il modello \"$name\" scaricato verrà eliminato per liberare spazio su disco. Verrà scaricato di nuovo al successivo utilizzo.';
  }

  @override
  String get settingsTextToSpeech => 'Da testo a voce';

  @override
  String get settingsTextToSpeechInfo =>
      'Usato quando si invia testo in modalità \"Parla\" dalla scheda Comms.';

  @override
  String get settingsTtsUnavailableTitle =>
      'La sintesi vocale non è disponibile';

  @override
  String get settingsVoice => 'Voce';

  @override
  String get settingsSpeechRate => 'Velocità del parlato';

  @override
  String get settingsPitch => 'Tono';

  @override
  String get settingsLoadingVoices => 'Caricamento delle voci…';

  @override
  String get settingsSystemDefault => 'Predefinito di sistema';

  @override
  String get settingsLangAutoDetect => 'Rilevamento automatico';

  @override
  String get settingsLangChinese => 'Cinese';

  @override
  String get settingsLangJapanese => 'Giapponese';

  @override
  String get settingsLangKorean => 'Coreano';

  @override
  String get settingsLangCantonese => 'Cantonese';

  @override
  String get settingsWinlinkIntro =>
      'Configura le impostazioni email Winlink per l\'email via radio.';

  @override
  String get settingsWinlinkAccount => 'Account Winlink';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsWinlinkAccountHelp =>
      'Basato sul tuo nominativo dalla scheda Licenza';

  @override
  String get settingsPassword => 'Password';

  @override
  String settingsPasswordFor(String account) {
    return 'Password per $account';
  }

  @override
  String get settingsUseStationIdWinlink => 'Usa l\'ID stazione per Winlink';

  @override
  String get settingsWinlinkGzipCompression =>
      'Usa la compressione GZIP con le stazioni compatibili';

  @override
  String get settingsWinlinkGzipCompressionHelp =>
      'GZIP viene usato solo se anche l\'altra stazione lo supporta. Tutte le altre stazioni continuano a usare la compressione Winlink standard.';

  @override
  String get settingsEchoLinkIntro =>
      'Configura EchoLink per parlare con altre stazioni tramite internet.';

  @override
  String get settingsEchoLinkAccount => 'Account EchoLink';

  @override
  String get settingsEchoLinkAccountHelp =>
      'Basato sul tuo nominativo dalla scheda Licenza';

  @override
  String get settingsEchoLinkPasswordKeepBlank =>
      'Lascia vuoto per mantenere la password attuale.';

  @override
  String get settingsEchoLinkLocation => 'Posizione';

  @override
  String get settingsEchoLinkLocationHelp =>
      'Mostrata alle altre stazioni nella directory, come la tua città e regione.';

  @override
  String get settingsEchoLinkProxyTitle => 'Connessione di rete';

  @override
  String get settingsEchoLinkProxyHelp =>
      'Usa un proxy EchoLink per connetterti da reti che bloccano il traffico EchoLink diretto, come i dati mobili dietro NAT dell\'operatore (CGNAT).';

  @override
  String get settingsEchoLinkProxyEnable =>
      'Connetti tramite un proxy EchoLink';

  @override
  String get settingsEchoLinkProxyAuto =>
      'Seleziona automaticamente un proxy pubblico';

  @override
  String get settingsEchoLinkProxyAutoHelp =>
      'Sceglie per te un proxy pubblico disponibile e si riconnette a un altro se uno è occupato. Disattiva per inserire un proxy specifico qui sotto.';

  @override
  String get settingsEchoLinkProxyHost => 'Host del proxy';

  @override
  String get settingsEchoLinkProxyPort => 'Porta';

  @override
  String get settingsEchoLinkProxyPassword => 'Password del proxy';

  @override
  String get settingsEchoLinkProxyPasswordHelp =>
      'Inserisci PUBLIC per usare un proxy pubblico. Vedi www.echolink.org/proxylist.jsp per i proxy pubblici disponibili.';

  @override
  String get settingsEchoLinkNoCallSign =>
      'Inserisci il tuo nominativo nella scheda Licenza per abilitare EchoLink.';

  @override
  String get settingsEchoLinkTestSuccess => 'Le credenziali sono valide.';

  @override
  String get settingsEchoLinkTestBadPassword => 'Password errata.';

  @override
  String get settingsEchoLinkTestValidation =>
      'Il tuo nominativo è in fase di convalida da parte di EchoLink. Può richiedere fino a un giorno.';

  @override
  String get settingsEchoLinkTestUnreachable =>
      'Impossibile raggiungere il server della directory EchoLink.';

  @override
  String get settingsEchoLinkTestInconclusive =>
      'Impossibile verificare le credenziali. Consulta il log di debug per la risposta del server.';

  @override
  String get settingsEchoLinkCreateAccount => 'Crea un nuovo account EchoLink';

  @override
  String get settingsEchoLinkCreateAccountHelp =>
      'Non hai ancora un account EchoLink? Registra il tuo nominativo con un indirizzo email e una nuova password.';

  @override
  String get settingsEchoLinkCreateAccountButton => 'Crea account';

  @override
  String get settingsEchoLinkCreateAccountTitle => 'Crea account EchoLink';

  @override
  String settingsEchoLinkCreateAccountIntro(String callsign) {
    return 'Registra $callsign con EchoLink. Dopo la creazione dell\'account devi convalidare il tuo nominativo fornendo la prova della licenza prima di poterti connettere.';
  }

  @override
  String get settingsEchoLinkEmail => 'Email';

  @override
  String get settingsEchoLinkEmailInvalid =>
      'Inserisci un indirizzo email valido.';

  @override
  String get settingsEchoLinkNewPassword => 'Nuova password';

  @override
  String get settingsEchoLinkConfirmPassword => 'Conferma password';

  @override
  String get settingsEchoLinkPasswordMismatch =>
      'Le password non corrispondono.';

  @override
  String get settingsEchoLinkCreating => 'Creazione dell\'account…';

  @override
  String get settingsEchoLinkAccountCreated =>
      'Account creato. Convalida il tuo nominativo per attivarlo.';

  @override
  String get settingsEchoLinkAccountAlreadyValid =>
      'Questo nominativo è già registrato e pronto all\'uso.';

  @override
  String get settingsEchoLinkAccountExists =>
      'Questo nominativo è già registrato con una password diversa. Inserisci la tua password esistente oppure reimpostala sul sito web di EchoLink.';

  @override
  String get settingsEchoLinkValidatePrompt =>
      'Il tuo account è stato creato. Ora devi convalidare il tuo nominativo fornendo la prova della licenza sul sito web di EchoLink. Aprirlo ora?';

  @override
  String get settingsEchoLinkValidateNow => 'Convalida ora';

  @override
  String get settingsServersIntro =>
      'Configura le impostazioni dei server locali.';

  @override
  String get settingsLocalServers => 'Server locali';

  @override
  String get settingsEnableWebServer => 'Abilita server web';

  @override
  String get settingsWebServerPassword => 'Password di accesso web';

  @override
  String get settingsWebServerPasswordHint =>
      'Lascia vuoto per mantenere la password attuale';

  @override
  String get settingsWebServerRequireAuth => 'Richiedi autenticazione';

  @override
  String get settingsWebServerNoAuthWarning =>
      'Chiunque possa raggiungere il server può usare HTCommander senza accedere.';

  @override
  String get settingsWebServerPasswordHelp =>
      'Usa HTTPS per l’accesso remoto e scegli una password di almeno 12 caratteri.';

  @override
  String get settingsWebServerLocalOnly => 'Accessibile solo da questo PC';

  @override
  String get settingsWebServerLocalOnlyHelp =>
      'Usalo con un gateway HTTPS in esecuzione su questo PC. Gli altri dispositivi della LAN non potranno connettersi direttamente; il gateway locale potrà comunque inoltrare le richieste.';

  @override
  String get settingsWebServerPasswordRequired =>
      'Imposta una password di almeno 12 caratteri per abilitare l’autenticazione.';

  @override
  String get settingsEnableAgentApi =>
      'Consenti agenti di test (API di automazione)';

  @override
  String agentControlActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count agenti di test stanno controllando questa stazione',
      one: 'Un agente di test sta controllando questa stazione',
    );
    return '$_temp0';
  }

  @override
  String agentControlActiveRadios(int count, String radios) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count agenti di test stanno controllando questa stazione',
      one: 'Un agente di test sta controllando questa stazione',
    );
    return '$_temp0 - radio: $radios';
  }

  @override
  String get agentControlStop => 'Arresta e disabilita';

  @override
  String get settingsAgentApiToken => 'Token:';

  @override
  String get settingsAgentApiCopyToken => 'Copia token';

  @override
  String get settingsAgentApiNewToken => 'Genera un nuovo token';

  @override
  String get settingsAgentApiTokenCopied =>
      'Token dell\'agente copiato negli appunti';

  @override
  String get settingsAgentApiWarning =>
      'I client con questo token possono leggere la cattura dei pacchetti e i registri di questa stazione, bloccare le radio, eseguire il BBS e stabilire connessioni XARA che effettuano trasmissioni. Finché un agente è connesso, viene visualizzato un banner con un pulsante di arresto. Condividi il token solo con strumenti affidabili e non esporre mai la porta del server web a Internet.';

  @override
  String get settingsPort => 'Porta:';

  @override
  String get settingsEnableAgwpeServer => 'Abilita server AGWPE';

  @override
  String get settingsEnableSmtpServer => 'Abilita server SMTP locale';

  @override
  String get settingsEnablePop3Server => 'Abilita server POP3 locale';

  @override
  String get settingsMailServerPassword => 'Password del ponte di posta';

  @override
  String get settingsMailServerCopyPassword =>
      'Copia password del ponte di posta';

  @override
  String get settingsMailServerNewPassword =>
      'Genera una nuova password del ponte';

  @override
  String get settingsMailServerPasswordCopied => 'Password del ponte copiata';

  @override
  String settingsMailServerNote(String account) {
    return 'Solo desktop. Connettersi a 127.0.0.1 con sicurezza Nessuna. Usare $account@winlink.org come indirizzo e nome utente, con questa password del ponte (non quella di Winlink). SMTP accoda la posta fino alla sincronizzazione Winlink. POP3 espone la posta in arrivo; lasciare i messaggi sul server per conservarli in HTCommander. Le eliminazioni dal client spostano la posta nel cestino.';
  }

  @override
  String get settingsMailServerInvalidSettings =>
      'Impostare un nominativo, una password del ponte di almeno 12 caratteri ASCII stampabili e porte tra 1 e 65535. I server SMTP e POP3 abilitati devono usare porte diverse.';

  @override
  String get settingsEnableBbsWebServer => 'Abilita server BBS HTTP';

  @override
  String get settingsBbsWebServerNote =>
      'Fornisce un terminale web tramite il quale chiunque possa raggiungere questa porta può connettersi al BBS inserendo un nominativo valido. Non è richiesta alcuna password.';

  @override
  String get settingsHomeAssistant => 'Home Assistant';

  @override
  String get settingsHomeAssistantDescription =>
      'Esponi le radio connesse a Home Assistant tramite MQTT. Vengono pubblicati anche i pacchetti BSS e, facoltativamente, i pacchetti grezzi.';

  @override
  String get settingsEnableHomeAssistant => 'Abilita Home Assistant';

  @override
  String get settingsHomeAssistantMqttUrl => 'URL MQTT';

  @override
  String get settingsHomeAssistantUsername => 'Nome utente';

  @override
  String get settingsHomeAssistantPassword => 'Password';

  @override
  String get settingsHomeAssistantPublishPackets =>
      'Pubblica tutti i dati dei pacchetti, inclusi nominativi e posizioni';

  @override
  String get settingsHomeAssistantPublishTrackers =>
      'Crea tracker sulla mappa per le posizioni delle stazioni BSS';

  @override
  String get settingsHomeAssistantTestSuccess =>
      'Successo: connesso al broker.';

  @override
  String get settingsMapIntroGps =>
      'Configura le origini dati per il GPS e il tracciamento aerei.';

  @override
  String get settingsMapIntroNoGps =>
      'Configura le origini dati per il tracciamento aerei.';

  @override
  String get settingsGpsSerialPort => 'Porta seriale GPS';

  @override
  String get settingsSerialPort => 'Porta seriale';

  @override
  String get settingsBaudRate => 'Velocità in baud';

  @override
  String get settingsShareGpsLocation =>
      'Condividi la posizione del GPS seriale';

  @override
  String get settingsShareGpsLocationHelp =>
      'Invia la posizione del GPS seriale alla radio connessa affinché trasmetta la tua posizione attuale.';

  @override
  String get settingsAirplaneTracking => 'Tracciamento aerei (dump1090)';

  @override
  String get settingsServerUrl => 'URL del server';

  @override
  String get settingsTestConnection => 'Prova connessione';

  @override
  String get settingsTest => 'Prova';

  @override
  String get settingsTestTesting => 'Prova in corso...';

  @override
  String get settingsTestEmptyAddress =>
      'Non riuscita: indirizzo del server vuoto';

  @override
  String settingsTestFailedHttp(int code) {
    return 'Non riuscita: HTTP $code';
  }

  @override
  String settingsTestSuccess(int count) {
    return 'Successo, $count aerei trovati.';
  }

  @override
  String get settingsTestUnexpectedJson =>
      'Non riuscita: formato JSON imprevisto';

  @override
  String get settingsTestTimedOut => 'Non riuscita: richiesta scaduta';

  @override
  String get settingsTestInvalidJson =>
      'Non riuscita: risposta JSON non valida';

  @override
  String get settingsTestFailed => 'Non riuscita';

  @override
  String get settingsRepeaterBookTokenRequired =>
      'Inserisci un token RepeaterBook per provarlo.';

  @override
  String settingsRepeaterBookTokenSuccess(int count) {
    return 'Il token RepeaterBook funziona. Restituiti $count ripetitori.';
  }

  @override
  String settingsRepeaterBookTokenFailure(String details) {
    return 'Test RepeaterBook non riuscito: $details';
  }

  @override
  String get settingsTestConnectionFailedTitle =>
      'Prova di connessione non riuscita';

  @override
  String get settingsLimitsIntro =>
      'Limita quanti elementi cronologici vengono conservati tra i riavvii dell\'app. Imposta su \"Illimitato\" per conservare tutto.';

  @override
  String get settingsHistoryLimits => 'Limiti della cronologia';

  @override
  String get chatHistory => 'Cronologia salvata';

  @override
  String get chatShowMore => 'Mostra altro';

  @override
  String get chatReadMore => 'Leggi altro';

  @override
  String get settingsUnlimited => 'Illimitato';

  @override
  String get settingsLimitAprsMessages => 'Messaggi APRS';

  @override
  String get settingsLimitPackets => 'Pacchetti';

  @override
  String get settingsLimitSstvImages => 'Immagini SSTV';

  @override
  String get settingsLimitCommEvents => 'Eventi di comunicazione';

  @override
  String get settingsLimitAudioRecordings => 'Registrazioni audio';

  @override
  String settingsRecordingStorageUsed(String size) {
    return 'Spazio su disco utilizzato: $size';
  }

  @override
  String get settingsRecordingLimitWarning =>
      'Le registrazioni meno recenti verranno eliminate';

  @override
  String settingsLimitCurrent(int count) {
    return 'Attuale: $count';
  }

  @override
  String settingsLimitItemsDeleted(int count) {
    return '$count elementi verranno eliminati';
  }

  @override
  String get settingsDeleteHistoryTitle =>
      'Eliminare gli elementi della cronologia?';

  @override
  String settingsDeleteHistoryBody(String items) {
    return 'Questi limiti elimineranno definitivamente i più vecchi:\n\n$items\n\nQuesta operazione non può essere annullata.';
  }

  @override
  String settingsDeleteAprsMessages(int count) {
    return '$count messaggi APRS';
  }

  @override
  String settingsDeletePackets(int count) {
    return '$count pacchetti';
  }

  @override
  String settingsDeleteSstvImages(int count) {
    return '$count immagini SSTV';
  }

  @override
  String settingsDeleteCommEvents(int count) {
    return '$count eventi di comunicazione';
  }

  @override
  String get settingsAddAprsRoute => 'Aggiungi percorso APRS';

  @override
  String get settingsEditAprsRoute => 'Modifica percorso APRS';

  @override
  String get settingsName => 'Nome';

  @override
  String get settingsNameHint => 'es. Standard';

  @override
  String get settingsDuplicateRoute =>
      'Esiste già un percorso con questo nome.';

  @override
  String get settingsPath => 'Percorso';

  @override
  String get commonError => 'Errore';

  @override
  String get commonConnect => 'Connetti';

  @override
  String get commonDisconnect => 'Disconnetti';

  @override
  String get commonRename => 'Rinomina';

  @override
  String get commonRemove => 'Rimuovi';

  @override
  String connectScanError(String error) {
    return 'Ricerca dei dispositivi Bluetooth non riuscita: $error';
  }

  @override
  String get connectUnsupportedBluetoothRadio =>
      'Il dispositivo Bluetooth selezionato non è una radio compatibile. Scegli un altro dispositivo.';

  @override
  String get connectNoRadiosTitle => 'Nessuna radio trovata';

  @override
  String get connectNoRadiosBody =>
      'Non è stato trovato alcun dispositivo radio compatibile.\n\nAssicurati che la tua radio sia accesa e che il Bluetooth sia abilitato.';

  @override
  String get connectAllConnectedTitle => 'Tutte connesse';

  @override
  String get connectAllConnectedBody =>
      'Tutti i dispositivi radio rilevati sono già connessi.';

  @override
  String get connectBluetoothOffTitle => 'Bluetooth non disponibile';

  @override
  String get connectBluetoothOffBody =>
      'Il Bluetooth non è disponibile o è disattivato.\n\nAbilita il Bluetooth nelle impostazioni del dispositivo e riprova.';

  @override
  String get connectBluetoothUnauthorizedBody =>
      'HTCommander non ha l\'autorizzazione per usare il Bluetooth.\n\nApri Impostazioni, seleziona HTCommander, consenti l\'accesso al Bluetooth e riprova.';

  @override
  String get radioConnectionTitle => 'Connessione radio';

  @override
  String get radioConnectionEmpty =>
      'Nessuna radio compatibile trovata.\nAssicurati che la tua radio sia accesa e che il Bluetooth sia abilitato.';

  @override
  String get radioConnectionInternet => 'Internet';

  @override
  String get radioRenameTitle => 'Rinomina radio';

  @override
  String get radioRenamePrompt =>
      'Inserisci un nome personalizzato per questa radio:';

  @override
  String get radioRenameHint => 'Lascia vuoto per usare il nome predefinito';

  @override
  String get updateTitle => 'Aggiornamento software';

  @override
  String get updateChecking => 'Verifica degli aggiornamenti...';

  @override
  String updateVersionAvailable(String version) {
    return 'La versione $version è disponibile.';
  }

  @override
  String updateFreshDownload(String version) {
    return 'La versione $version richiede un nuovo download.';
  }

  @override
  String updateUnsupported(String version) {
    return 'Questa versione non è più supportata. Aggiorna alla $version.';
  }

  @override
  String get updateUpToDate => 'Stai usando la versione più recente.';

  @override
  String updateCheckFailed(String error) {
    return 'Verifica aggiornamenti non riuscita: $error';
  }

  @override
  String get updateDownloading => 'Download dell\'aggiornamento...';

  @override
  String get updateDownloaded =>
      'Aggiornamento scaricato. Pronto per l\'installazione.';

  @override
  String updateDownloadFailed(String error) {
    return 'Download non riuscito: $error';
  }

  @override
  String updateInstallFailed(String error) {
    return 'Installazione non riuscita: $error';
  }

  @override
  String updateDiagnosticsLog(String path) {
    return 'Se l\'aggiornamento non si completa, consulta il log diagnostico:\n$path';
  }

  @override
  String get updateInstallRestart => 'Installa e riavvia';

  @override
  String get updateCheckAgain => 'Controlla di nuovo';

  @override
  String get regionsTitle => 'Rinomina regioni';

  @override
  String regionsMaxChars(int count) {
    return 'I nomi delle regioni possono avere fino a $count caratteri.';
  }

  @override
  String regionLabel(int number) {
    return 'Regione $number';
  }

  @override
  String get gpsInfoTitle => 'Informazioni GPS';

  @override
  String get gpsSectionConnection => 'Connessione';

  @override
  String get gpsSectionFix => 'Fix GPS';

  @override
  String get gpsSectionPosition => 'Posizione';

  @override
  String get gpsSectionMotion => 'Movimento';

  @override
  String get gpsSectionTime => 'Ora';

  @override
  String get gpsPortStatus => 'Stato della porta';

  @override
  String get gpsNotConfigured => 'Non configurata';

  @override
  String get gpsOpenReceiving => 'Aperta — Ricezione dati';

  @override
  String get gpsPermDeniedLinux =>
      'Autorizzazione negata — aggiungi il tuo utente al gruppo \'dialout\' (sudo usermod -aG dialout \$USER), poi esci e accedi di nuovo.';

  @override
  String get gpsPermDenied =>
      'Autorizzazione negata — l\'app non può accedere a questa porta.';

  @override
  String get gpsPortError =>
      'Errore della porta — impossibile aprire la porta seriale.';

  @override
  String get gpsFix => 'Fix';

  @override
  String get gpsFixQuality => 'Qualità del fix';

  @override
  String get gpsSatellites => 'Satelliti';

  @override
  String get gpsNoData => 'Nessun dato';

  @override
  String get gpsActive => 'Attivo';

  @override
  String get gpsNoFix => 'Nessun fix';

  @override
  String get gpsQualGps => 'Fix GPS (1)';

  @override
  String get gpsQualDgps => 'Fix DGPS (2)';

  @override
  String get gpsQualInvalid => 'Non valido (0)';

  @override
  String gpsQualUnknown(int quality) {
    return '$quality (sconosciuto)';
  }

  @override
  String get gpsLatitude => 'Latitudine';

  @override
  String get gpsLatitudeDms => 'Latitudine (DMS)';

  @override
  String get gpsLongitude => 'Longitudine';

  @override
  String get gpsLongitudeDms => 'Longitudine (DMS)';

  @override
  String get gpsAltitude => 'Altitudine';

  @override
  String get gpsSpeed => 'Velocità';

  @override
  String get gpsHeading => 'Direzione';

  @override
  String get gpsTimeUtc => 'Ora GPS (UTC)';

  @override
  String get gpsDate => 'Data GPS';

  @override
  String get gpsLastUpdate => 'Ultimo aggiornamento';

  @override
  String get trustedDevicesTitle => 'Dispositivi attendibili';

  @override
  String get trustedRemoveTitle => 'Rimuovi dispositivo attendibile';

  @override
  String trustedRemoveMessage(String name) {
    return 'Rimuovere \"$name\" dall\'elenco dei dispositivi attendibili della radio?';
  }

  @override
  String get trustedNoDevices => 'Nessun dispositivo attendibile trovato.';

  @override
  String get pfConfigTitle => 'Configura pulsanti';

  @override
  String get pfSaveToRadio => 'Salva sulla radio';

  @override
  String get pfNoRadio => 'Nessuna radio connessa.';

  @override
  String get pfNoButtons =>
      'Questa radio non ha segnalato pulsanti programmabili.';

  @override
  String get pfIntro =>
      'Scegli cosa fa ciascun pulsante programmabile per ogni tipo di pressione. Le modifiche vengono scritte sulla radio quando salvi.';

  @override
  String pfButtonLabel(int number) {
    return 'Pulsante $number';
  }

  @override
  String get pfActionShort => 'Pressione breve';

  @override
  String get pfActionLong => 'Pressione lunga';

  @override
  String get pfActionVeryLong => 'Pressione molto lunga';

  @override
  String get pfActionVeryVeryLong => 'Pressione lunghissima';

  @override
  String get pfActionDouble => 'Doppia pressione';

  @override
  String get pfActionTriple => 'Tripla pressione';

  @override
  String get pfActionRepeat => 'Ripetizione';

  @override
  String get pfActionPressDown => 'Premuto';

  @override
  String get pfActionRelease => 'Rilascio';

  @override
  String get pfActionLongRelease => 'Rilascio lungo';

  @override
  String get pfActionVeryLongRelease => 'Rilascio molto lungo';

  @override
  String get pfActionVeryVeryLongRelease => 'Rilascio lunghissimo';

  @override
  String pfActionUnknown(int action) {
    return 'Azione $action';
  }

  @override
  String get pfEffectDisabled => 'Disabilitato';

  @override
  String get pfEffectAlarm => 'Allarme';

  @override
  String get pfEffectAlarmAndMute => 'Allarme e silenzia';

  @override
  String get pfEffectToggleOffline => 'Attiva/disattiva offline';

  @override
  String get pfEffectToggleRadioTx => 'Attiva/disattiva TX radio';

  @override
  String get pfEffectToggleTxPower => 'Attiva/disattiva potenza TX';

  @override
  String get pfEffectToggleFm => 'Attiva/disattiva radio FM';

  @override
  String get pfEffectPrevChannel => 'Canale precedente';

  @override
  String get pfEffectNextChannel => 'Canale successivo';

  @override
  String get pfEffectTCall => 'T-Call (1750 Hz)';

  @override
  String get pfEffectPrevRegion => 'Regione precedente';

  @override
  String get pfEffectNextRegion => 'Regione successiva';

  @override
  String get pfEffectToggleChScan => 'Attiva/disattiva scansione canali';

  @override
  String get pfEffectMainPtt => 'PTT principale';

  @override
  String get pfEffectSubPtt => 'PTT secondario';

  @override
  String get pfEffectToggleMonitor => 'Attiva/disattiva monitor';

  @override
  String get pfEffectBtPairing => 'Associazione Bluetooth';

  @override
  String get pfEffectToggleDoubleCh => 'Attiva/disattiva doppio canale';

  @override
  String get pfEffectToggleAbCh => 'Attiva/disattiva canale A/B';

  @override
  String get pfEffectSendLocation => 'Invia posizione';

  @override
  String get pfEffectOneClickLink => 'Collegamento con un clic';

  @override
  String get pfEffectVolDown => 'Abbassa volume';

  @override
  String get pfEffectVolUp => 'Alza volume';

  @override
  String get pfEffectToggleMute => 'Attiva/disattiva silenzia';

  @override
  String pfEffectUnknown(int effect) {
    return 'Sconosciuto ($effect)';
  }

  @override
  String get importChannelsTitle => 'Importa canali';

  @override
  String importChannelsTitleWith(String name) {
    return 'Importa canali — $name';
  }

  @override
  String get importIntro =>
      'Trascina un canale dalla sinistra su uno slot della radio, oppure seleziona un canale e uno slot e premi la freccia. Tocca l\'icona info per i dettagli. I canali vengono scritti sulla radio solo quando premi OK.';

  @override
  String importOkCount(int count) {
    return 'OK ($count)';
  }

  @override
  String importImportedHeader(int count) {
    return 'Importati ($count)';
  }

  @override
  String get importNoChannels => 'Nessun canale importato.';

  @override
  String importRadioChannelsHeader(int count) {
    return 'Canali radio ($count)';
  }

  @override
  String get importNoRadioChannels => 'Nessun canale radio.';

  @override
  String get importMoveTooltip =>
      'Sposta il canale selezionato nello slot selezionato';

  @override
  String get importCopyAllTooltip =>
      'Copia tutti i canali importati negli slot della radio 1:1';

  @override
  String importChannelShort(int number) {
    return 'Can $number';
  }

  @override
  String get importClearTooltip => 'Annulla l\'assegnazione in sospeso';

  @override
  String get importChannelDetails => 'Dettagli canale';

  @override
  String get riTitle => 'Informazioni radio';

  @override
  String get riNoRadioConnected => 'Nessuna radio connessa';

  @override
  String get riConnectPrompt =>
      'Connetti una radio per visualizzarne le informazioni.';

  @override
  String riRadioFallback(int id) {
    return 'Radio $id';
  }

  @override
  String get riSectionRadio => 'Radio';

  @override
  String get riSectionDeviceInfo => 'Informazioni dispositivo';

  @override
  String get riSectionDeviceStatus => 'Stato dispositivo';

  @override
  String get riSectionDeviceSettings => 'Impostazioni dispositivo';

  @override
  String get riSectionBss => 'Impostazioni BSS';

  @override
  String get riSectionPosition => 'Posizione';

  @override
  String get riSectionFreqRanges => 'Gamme di frequenza';

  @override
  String get riName => 'Nome';

  @override
  String get riStatus => 'Stato';

  @override
  String get riSettingsLabel => 'Impostazioni';

  @override
  String get riNoData => 'Nessun dato';

  @override
  String get riNoGpsData => 'Nessun dato GPS';

  @override
  String get riNoGpsLock => 'Nessun aggancio GPS';

  @override
  String get riGpsLocked => 'GPS agganciato';

  @override
  String get riTrue => 'Vero';

  @override
  String get riFalse => 'Falso';

  @override
  String get riPresent => 'Presente';

  @override
  String get riNotPresent => 'Non presente';

  @override
  String get riSupported => 'Supportato';

  @override
  String get riNotSupported => 'Non supportato';

  @override
  String get riCurrent => 'Attuale';

  @override
  String get riOff => 'Spento';

  @override
  String riChannelValue(int number) {
    return 'Canale $number';
  }

  @override
  String riSeconds(int count) {
    return '$count secondo/i';
  }

  @override
  String riMeters(String value) {
    return '$value metri';
  }

  @override
  String riDegrees(String value) {
    return '$value gradi';
  }

  @override
  String get riProductId => 'ID prodotto';

  @override
  String get riVendorId => 'ID fornitore';

  @override
  String get riDmrSupport => 'Supporto DMR';

  @override
  String get riGmrsSupport => 'Supporto GMRS';

  @override
  String get riHardwareSpeaker => 'Altoparlante hardware';

  @override
  String get riHardwareVersion => 'Versione hardware';

  @override
  String get riSoftwareVersion => 'Versione software';

  @override
  String get riRegionCount => 'Numero di regioni';

  @override
  String get riMediumPower => 'Potenza media';

  @override
  String get riChannelCount => 'Numero di canali';

  @override
  String get riNoaa => 'NOAA';

  @override
  String get riWeather => 'Meteo';

  @override
  String riWeatherChannel(int number) {
    return 'Meteo $number';
  }

  @override
  String get riBroadcastFm => 'FM broadcast';

  @override
  String get riRadioLabel => 'Radio';

  @override
  String get riVfo => 'VFO';

  @override
  String get riFreqRangeCount => 'Numero di gamme di frequenza';

  @override
  String get riPowerOn => 'Acceso';

  @override
  String get riInTx => 'In TX';

  @override
  String get riInRx => 'In RX';

  @override
  String get riDoubleChannelLabel => 'Doppio canale';

  @override
  String get riScanning => 'Scansione';

  @override
  String get riCurrentChannelId => 'ID canale corrente';

  @override
  String get riGpsLockedLabel => 'GPS agganciato';

  @override
  String get riHfpConnected => 'HFP connesso';

  @override
  String get riAocConnected => 'AOC connesso';

  @override
  String get riRssi => 'RSSI';

  @override
  String get riCurrentRegion => 'Regione corrente';

  @override
  String get riAccuracy => 'Precisione';

  @override
  String get riReceivedTime => 'Ora di ricezione';

  @override
  String get riGpsTimeLocal => 'Ora GPS locale';

  @override
  String get riGpsTimeUtcLabel => 'Ora GPS UTC';

  @override
  String get tabDetach => 'Stacca...';

  @override
  String get tabShow => 'Mostra scheda';

  @override
  String get tabCustomize => 'Personalizza...';

  @override
  String get menuCustomizeTabs => 'Personalizza schede...';

  @override
  String get commonSave => 'Salva';

  @override
  String get radioReorder => 'Riordina...';

  @override
  String get radioReorderTitle => 'Riordina canali';

  @override
  String get radioReorderHint =>
      'Trascina le maniglie o usa le frecce per cambiare l\'ordine dei canali.';

  @override
  String get radioReorderChanged =>
      'L\'elenco dei canali è cambiato. Riapri la finestra per riprovare.';

  @override
  String get tabCustomizeTitle => 'Personalizza schede';

  @override
  String get tabCustomizeHint =>
      'Seleziona le schede da mostrare e trascina le maniglie per riordinarle. Alcune schede appaiono solo se la funzione o il layout corrispondente è disponibile.';

  @override
  String get tabCustomizeKeepOne =>
      'Mantieni visibile almeno una scheda disponibile.';

  @override
  String get tabRestoreDefaults => 'Ripristina valori predefiniti';

  @override
  String get tabClear => 'Cancella';

  @override
  String get tabSaveToFile => 'Salva su file...';

  @override
  String get commonNoRadioConnected => 'Nessuna radio connessa.';

  @override
  String errorOpeningFileDialog(String error) {
    return 'Errore durante l\'apertura della finestra dei file: $error';
  }

  @override
  String errorSavingFile(String error) {
    return 'Errore durante il salvataggio del file: $error';
  }

  @override
  String get debugSaveTitle => 'Salva log di debug';

  @override
  String debugLogSavedTo(String path) {
    return 'Log di debug salvato in $path';
  }

  @override
  String get debugShowBluetoothFrames => 'Mostra frame Bluetooth';

  @override
  String get debugLoopbackMode => 'Modalità loopback';

  @override
  String get debugQueryDeviceNames => 'Interroga i nomi dei dispositivi';

  @override
  String get debugRawCommand => 'Comando grezzo...';

  @override
  String get debugAutoScroll => 'Scorrimento automatico';

  @override
  String get debugFirmwareUpdate => 'Aggiornamento firmware...';

  @override
  String get debugShowBuiltInMenus => 'Mostra menu integrati';

  @override
  String get packetsCopyHex => 'Copia pacchetto HEX';

  @override
  String get packetsHexCopied => 'Pacchetto HEX copiato negli appunti';

  @override
  String get packetsCopyPackets => 'Copia pacchetti';

  @override
  String packetsCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pacchetti copiati negli appunti',
      one: '1 pacchetto copiato negli appunti',
    );
    return '$_temp0';
  }

  @override
  String get packetsSaveTitle => 'Salva cattura pacchetti';

  @override
  String get packetsSaved => 'Cattura pacchetti salvata';

  @override
  String packetsSavedTo(String path) {
    return 'Cattura pacchetti salvata in $path';
  }

  @override
  String get packetsShowDecode => 'Mostra decodifica pacchetti';

  @override
  String get packetsEmpty => 'Nessun pacchetto catturato';

  @override
  String get packetsColTime => 'Ora';

  @override
  String get packetsColChannel => 'Canale';

  @override
  String get packetsColRadio => 'Radio';

  @override
  String get packetsColData => 'Dati';

  @override
  String get commonAdd => 'Aggiungi';

  @override
  String get commonEdit => 'Modifica';

  @override
  String get commonEditEllipsis => 'Modifica...';

  @override
  String get commonAddEllipsis => 'Aggiungi...';

  @override
  String get commonExportEllipsis => 'Esporta...';

  @override
  String get commonImportEllipsis => 'Importa...';

  @override
  String get contactsTypeGeneric => 'Stazioni generiche';

  @override
  String get contactsTypeAprs => 'Stazioni APRS';

  @override
  String get contactsTypeTerminal => 'Stazioni terminale';

  @override
  String get contactsTypeBbs => 'Stazioni BBS';

  @override
  String get contactsTypeWinlink => 'Stazioni Winlink';

  @override
  String get contactsTypeTorrent => 'Stazioni Torrent';

  @override
  String get contactsTypeAgwpe => 'Stazioni AGWPE';

  @override
  String get contactsTypeSms => 'Contatti SMS / telefono';

  @override
  String get contactsTypeEmail => 'Contatti email';

  @override
  String get contactsTypeMeshCore => 'Utenti MeshCore';

  @override
  String get contactsExists =>
      'Esiste già una stazione con questo nominativo e tipo';

  @override
  String get contactsRemovePrompt => 'Rimuovere la stazione selezionata?';

  @override
  String get contactsNoExport => 'Non ci sono stazioni da esportare';

  @override
  String get contactsExportTitle => 'Esporta stazioni';

  @override
  String get contactsImportTitle => 'Importa stazioni';

  @override
  String contactsExported(int count) {
    return 'Esportate $count stazioni';
  }

  @override
  String contactsImported(int count) {
    return 'Importate $count stazioni';
  }

  @override
  String get contactsUnableOpen => 'Impossibile aprire la rubrica';

  @override
  String get contactsInvalid => 'Rubrica non valida';

  @override
  String get contactsColCallsign => 'Nominativo';

  @override
  String get contactsColId => 'ID';

  @override
  String get contactsColName => 'Nome';

  @override
  String get contactsColDescription => 'Descrizione';

  @override
  String terminalHeaderWith(String callsign) {
    return 'Terminale - $callsign';
  }

  @override
  String get terminalNoRadio => 'Nessuna radio disponibile per la connessione.';

  @override
  String get terminalShowCallsign => 'Mostra nominativo';

  @override
  String get terminalWordWrap => 'A capo automatico';

  @override
  String get terminalWaitForConnection => 'Attendi connessione...';

  @override
  String get terminalConnectLocalBbs => 'Connetti al BBS locale';

  @override
  String get terminalWaitingForConnection => 'In attesa di connessione...';

  @override
  String terminalConnectedFrom(String callsign) {
    return 'Connesso da $callsign';
  }

  @override
  String get terminalSend => 'Invia';

  @override
  String terminalConnectedTo(String callsign) {
    return 'Connesso a $callsign';
  }

  @override
  String terminalConnectingTo(String callsign) {
    return 'Connessione a $callsign...';
  }

  @override
  String get terminalInvalidCallsignDest =>
      'Nominativo/destinazione non valido';

  @override
  String get terminalInvalidCallsign => 'Nominativo non valido';

  @override
  String get terminalNotConnected => 'Non connesso';

  @override
  String get terminalBusy => 'Il terminale è già in uso';

  @override
  String get terminalXaraRequiresAudio =>
      'Abilita l\'audio della radio per usare XARA. XARA non è disponibile sul web o su iOS.';

  @override
  String get terminalXaraNoAnswer =>
      'La connessione XARA non è riuscita o ha superato il tempo di attesa.';

  @override
  String get terminalXaraLockTimeout =>
      'Impossibile bloccare la radio e sintonizzarla sul canale del terminale.';

  @override
  String get terminalXaraDisconnectTimeout =>
      'La disconnessione XARA ha superato il tempo di attesa; il collegamento è stato interrotto.';

  @override
  String get terminalXaraPathInvalid =>
      'Inserisci fino a due nominativi di digipeater validi, separati da virgole.';

  @override
  String terminalError(String error) {
    return 'Errore: $error';
  }

  @override
  String get terminalBrotli =>
      'Ricevuto un pacchetto compresso con Brotli (non supportato)';

  @override
  String get terminalSendFile => 'Invia file...';

  @override
  String get terminalSaveFileTitle => 'Salva file ricevuto';

  @override
  String get terminalCancelTransfer => 'Annulla trasferimento';

  @override
  String get terminalTransferInProgress =>
      'Un trasferimento di file è già in corso';

  @override
  String terminalSendingFile(String filename) {
    return 'Invio di $filename...';
  }

  @override
  String terminalReceivingFile(String filename) {
    return 'Ricezione di $filename...';
  }

  @override
  String terminalFileSent(String filename) {
    return 'File inviato: $filename';
  }

  @override
  String terminalFileReceived(String filename, int bytes) {
    return 'File ricevuto: $filename ($bytes byte)';
  }

  @override
  String terminalFileTransferError(String message) {
    return 'Errore nel trasferimento del file: $message';
  }

  @override
  String get audioSectionDevices => 'Dispositivi';

  @override
  String get audioRefreshDevices => 'Aggiorna l\'elenco dei dispositivi';

  @override
  String get audioOutput => 'Uscita';

  @override
  String get audioInput => 'Ingresso';

  @override
  String get audioVolume => 'Volume';

  @override
  String get audioSquelch => 'Squelch';

  @override
  String get audioSectionComputer => 'Applicazione';

  @override
  String get audioApplication => 'Volume';

  @override
  String get audioMaster => 'Master';

  @override
  String get audioMicGain => 'Guadagno microfono';

  @override
  String get audioMicNotAvailable =>
      'L\'acquisizione dal microfono non è disponibile su questa piattaforma.';

  @override
  String get audioMicNotSupported =>
      'L\'acquisizione dal microfono non è supportata qui.';

  @override
  String get audioSpectRadio => 'Spettrografo radio';

  @override
  String get audioSpectMic => 'Spettrografo microfono';

  @override
  String get audioSpectNone => 'Spettrografo';

  @override
  String get audioSpectMenuNone => 'Nessuno spettrografo';

  @override
  String audioSignalQuality(String protocol) {
    return 'Qualità di ricezione $protocol';
  }

  @override
  String audioSignalAnalysis(String protocol) {
    return 'Analisi del segnale $protocol';
  }

  @override
  String get audioDefault => 'Predefinito';

  @override
  String get audioMute => 'Silenzia';

  @override
  String get audioUnmute => 'Riattiva audio';

  @override
  String get audioEnable => 'Abilita';

  @override
  String get audioDisable => 'Disabilita';

  @override
  String get audioNa => 'N/D';

  @override
  String get bbsCustomize => 'Personalizza...';

  @override
  String get bbsCustomizeTitle => 'Personalizza BBS';

  @override
  String get bbsCustomizeGeneral => 'Generale';

  @override
  String get bbsCustomizeGames => 'Giochi';

  @override
  String get bbsCustomizeAprs => 'APRS';

  @override
  String get bbsWelcomeMessage => 'Messaggio di benvenuto';

  @override
  String get bbsWelcomeMessageHelp =>
      'Mostrato in cima al menu principale del BBS.';

  @override
  String get bbsAnnouncement => 'Annuncio';

  @override
  String get bbsAnnouncementEnable => 'Abilita annuncio';

  @override
  String get bbsAnnouncementText => 'Testo dell\'annuncio';

  @override
  String get bbsAnnouncementHelp =>
      'Aggiunge al menu del BBS un\'opzione [N]ews che mostra questo testo. Le stazioni ne vengono informate alla connessione.';

  @override
  String get bbsCallsignLookup => 'Ricerca nominativo';

  @override
  String get bbsCallsignLookupEnable => 'Abilita ricerca nominativo';

  @override
  String get bbsCallsignLookupHelp =>
      'Le stazioni possono consultare i dati di licenza nel database offline dei nominativi con C <nominativo>, se è installato un database.';

  @override
  String get bbsUploads => 'Caricamenti';

  @override
  String get bbsMaxUploadSize => 'Dimensione massima caricamento (KB)';

  @override
  String bbsMaxUploadSizeInvalid(int max) {
    return 'Inserisci una dimensione tra 1 e $max KB';
  }

  @override
  String get bbsUploadsHelp =>
      'Le stazioni caricano file con YAPP su una connessione AX.25 o dal BBS web.';

  @override
  String get bbsDownloads => 'Download';

  @override
  String get bbsDownloadsHelp =>
      'Ogni file nell\'area file del BBS è offerto per il download. Aggiungi o elimina file per scegliere cosa offrire.';

  @override
  String get bbsManageFiles => 'Gestisci file...';

  @override
  String get bbsGamesEnable => 'Abilita giochi';

  @override
  String get bbsGamesHelp =>
      'Le stazioni elencano i giochi con G, ne avviano uno con G <numero> ed escono con QUIT.';

  @override
  String get bbsGameGuess => 'Indovina il numero';

  @override
  String get bbsGameHangman => 'Impiccato';

  @override
  String get bbsGameMorse => 'Quiz Morse';

  @override
  String get bbsGameTtt => 'Tris';

  @override
  String get bbsAprsMessagesEnable => 'Abilita messaggi APRS';

  @override
  String get bbsAprsMessagesHelp =>
      'Le stazioni possono elencare i messaggi APRS ascoltati con A e quelli indirizzati a loro con AM.';

  @override
  String get bbsAprsLookupEnable => 'Abilita ricerca stazioni APRS';

  @override
  String get bbsAprsLookupHelp =>
      'Le stazioni possono vedere l\'ultima posizione, il commento e il meteo ricevuti da una stazione APRS con AP <nominativo>.';

  @override
  String get bbsAprsHeardEnable => 'Abilita elenco stazioni APRS ascoltate';

  @override
  String get bbsAprsHeardHelp =>
      'Le stazioni possono elencare le stazioni APRS ascoltate più di recente con AH.';

  @override
  String get bbsCustomizeWinlink => 'Winlink';

  @override
  String get bbsWinlinkGateway => 'Gateway Winlink';

  @override
  String get bbsWinlinkGatewayEnable => 'Funziona come gateway Winlink';

  @override
  String get bbsWinlinkGatewayHelp =>
      'Le stazioni Winlink che si collegano vengono inoltrate al CMS Winlink via Internet con il proprio nominativo. Se disattivato, o se il CMS non è raggiungibile, la posta viene scambiata con la casella locale di questa stazione.';

  @override
  String get bbsCustomizeAccess => 'Accesso';

  @override
  String get bbsAccessMode => 'Accesso stazioni';

  @override
  String get bbsAccessOpen =>
      'Aperto a tutte le stazioni, tranne quelle nella lista di blocco';

  @override
  String get bbsAccessAllowListOnly =>
      'Solo le stazioni nella lista consentiti';

  @override
  String get bbsAccessHelp =>
      'Un nominativo senza SSID (N0CALL) corrisponde a tutti i suoi SSID; con SSID (N0CALL-7) solo a quello. Vale per le connessioni radio e web. I nominativi web non sono verificati.';

  @override
  String get bbsAllowList => 'Lista consentiti';

  @override
  String get bbsDenyList => 'Lista di blocco';

  @override
  String get bbsAccessCallsign => 'Nominativo';

  @override
  String get bbsAccessAdd => 'Aggiungi';

  @override
  String get bbsAccessRemove => 'Rimuovi';

  @override
  String get bbsAccessEmpty => 'Nessuna stazione';

  @override
  String get bbsAccessInvalidCallsign => 'Inserisci un nominativo valido';

  @override
  String get bbsHeaderActive => 'BBS - Attivo';

  @override
  String get bbsActivate => 'Attiva';

  @override
  String get bbsDeactivate => 'Disattiva';

  @override
  String get bbsViewTraffic => 'Visualizza traffico';

  @override
  String get bbsClearTraffic => 'Cancella traffico';

  @override
  String get bbsClearStats => 'Cancella statistiche';

  @override
  String get bbsColCallSign => 'Nominativo';

  @override
  String get bbsColLastSeen => 'Visto l\'ultima volta';

  @override
  String get bbsColStats => 'Statistiche';

  @override
  String get bbsTraffic => 'Traffico';

  @override
  String get bbsJustNow => 'Proprio ora';

  @override
  String get bbsFiles => 'File';

  @override
  String get bbsFilesTitle => 'File del BBS';

  @override
  String get bbsFilesAdd => 'Aggiungi file...';

  @override
  String get bbsFilesOpenFolder => 'Apri cartella';

  @override
  String get bbsFilesEmpty =>
      'Nessun file. Aggiungi file qui, copiali nella cartella o lascia che le stazioni li carichino.';

  @override
  String get bbsFilesAllowUploads =>
      'Consenti alle stazioni di caricare file sul BBS';

  @override
  String get bbsFilesColName => 'Nome';

  @override
  String get bbsFilesColSize => 'Dimensione';

  @override
  String get bbsFilesColUploader => 'Caricato da';

  @override
  String get bbsFilesColDate => 'Data';

  @override
  String get bbsFilesSysop => 'Sysop';

  @override
  String bbsFilesDeleteConfirm(String name) {
    return 'Eliminare $name?';
  }

  @override
  String bbsFilesAddFailed(String name) {
    return 'Impossibile aggiungere $name.';
  }

  @override
  String get bbsAllSessions => 'Tutte le sessioni';

  @override
  String bbsAllSessionsCount(int count) {
    return 'Tutte le sessioni ($count attive)';
  }

  @override
  String get bbsSessionEnded => 'terminata';

  @override
  String get bbsNoActiveSessions => 'Nessuna sessione attiva';

  @override
  String get bbsSessionPickerTooltip => 'Scegli la sessione da seguire';

  @override
  String get bbsShowSessionTraffic => 'Mostra traffico della sessione';

  @override
  String bbsMinAgo(int n) {
    return '$n min fa';
  }

  @override
  String bbsHoursAgo(int n) {
    return '$n h fa';
  }

  @override
  String bbsDaysAgo(int n) {
    return '$n g fa';
  }

  @override
  String get commonDelete => 'Elimina';

  @override
  String get torrentAddFile => 'Aggiungi file';

  @override
  String get torrentShowDetails => 'Mostra dettagli';

  @override
  String get torrentFileSaved => 'File salvato.';

  @override
  String get torrentFileDataUnavailable =>
      'Errore nel salvataggio del file: dati del file non disponibili';

  @override
  String get torrentUnknownError => 'Errore sconosciuto';

  @override
  String get torrentSaveTitle => 'Salva file torrent';

  @override
  String get torrentNoRadios =>
      'Nessuna radio connessa. Connetti prima una radio.';

  @override
  String get torrentMultiRadio =>
      'La modalità torrent multi-radio non è ancora supportata.';

  @override
  String get torrentDropSingle => 'Trascina un solo file.';

  @override
  String get torrentDeletePrompt => 'Eliminare il file torrent selezionato?';

  @override
  String get torrentPause => 'Pausa';

  @override
  String get torrentShare => 'Condividi';

  @override
  String get torrentRequest => 'Richiedi';

  @override
  String get torrentSaveAs => 'Salva con nome...';

  @override
  String get torrentDropToShare => 'Trascina un file per condividerlo';

  @override
  String get torrentNoFiles =>
      'Nessun file torrent. Aggiungi o trascina un file per condividerlo.';

  @override
  String get torrentUnknownSource => 'Sconosciuta';

  @override
  String get torrentColFile => 'File';

  @override
  String get torrentColMode => 'Modalità';

  @override
  String get torrentDetailFileName => 'Nome file';

  @override
  String get torrentDetailSource => 'Origine';

  @override
  String get torrentDetailFileSize => 'Dimensione file';

  @override
  String torrentBytes(int count) {
    return '$count byte';
  }

  @override
  String get torrentDetailCompression => 'Compressione';

  @override
  String get torrentDetailBlocks => 'Blocchi';

  @override
  String get torrentDetailsTitle => 'Dettagli torrent';

  @override
  String get torrentSelectPrompt =>
      'Seleziona un torrent per visualizzarne i dettagli';

  @override
  String get torrentModePaused => 'In pausa';

  @override
  String get torrentModeSharing => 'In condivisione';

  @override
  String get torrentModeRequesting => 'In richiesta';

  @override
  String get torrentModeError => 'Errore';

  @override
  String get torrentCompUnknown => 'Sconosciuta';

  @override
  String get mailInbox => 'Posta in arrivo';

  @override
  String get mailOutbox => 'Posta in uscita';

  @override
  String get mailDraft => 'Bozza';

  @override
  String get mailSent => 'Inviata';

  @override
  String get mailArchive => 'Archivio';

  @override
  String get mailTrash => 'Cestino';

  @override
  String get mailInternet => 'Internet';

  @override
  String get mailDeleteTitle => 'Elimina posta';

  @override
  String get mailMoveToTrashTitle => 'Sposta nel cestino';

  @override
  String get mailDeletePermanent =>
      'Eliminare definitivamente la posta selezionata? Questa operazione non può essere annullata.';

  @override
  String get mailMoveToTrashPrompt =>
      'Spostare la posta selezionata nel cestino?';

  @override
  String get mailMove => 'Sposta';

  @override
  String get mailMoveToMenu => 'Sposta in';

  @override
  String mailSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messaggi selezionati',
      one: '1 messaggio selezionato',
    );
    return '$_temp0';
  }

  @override
  String mailMoveToTrashPromptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Spostare i $count messaggi selezionati nel cestino?',
      one: 'Spostare la posta selezionata nel cestino?',
    );
    return '$_temp0';
  }

  @override
  String mailDeletePermanentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Eliminare definitivamente i $count messaggi selezionati? Questa operazione non può essere annullata.',
      one:
          'Eliminare definitivamente la posta selezionata? Questa operazione non può essere annullata.',
    );
    return '$_temp0';
  }

  @override
  String mailMoveTo(String mailbox) {
    return 'Sposta in $mailbox';
  }

  @override
  String get mailOpen => 'Apri';

  @override
  String get mailReply => 'Rispondi';

  @override
  String get mailReplyAll => 'Rispondi a tutti';

  @override
  String get mailForward => 'Inoltra';

  @override
  String get mailShowPreview => 'Mostra anteprima';

  @override
  String get mailBackup => 'Backup della posta...';

  @override
  String get mailRestore => 'Ripristina posta...';

  @override
  String get mailShowTraffic => 'Mostra traffico...';

  @override
  String mailBackupFailed(String error) {
    return 'Backup non riuscito: $error';
  }

  @override
  String get mailBackupTitle => 'Backup della posta';

  @override
  String get mailBackupSuccess => 'Backup completato con successo.';

  @override
  String get mailRestoreTitle => 'Ripristina posta';

  @override
  String get mailRestoreUnableOpen => 'Impossibile aprire il file di backup';

  @override
  String mailRestoreFailed(String error) {
    return 'Ripristino non riuscito: $error';
  }

  @override
  String get mailNew => 'Nuova';

  @override
  String get mailNewMail => 'Nuova posta';

  @override
  String get mailColTime => 'Ora';

  @override
  String get mailColTo => 'A';

  @override
  String get mailColFrom => 'Da';

  @override
  String get mailColSubject => 'Oggetto';

  @override
  String get mailSelectPreview => 'Seleziona un messaggio per l\'anteprima';

  @override
  String get commonUnknown => 'Sconosciuto';

  @override
  String get mapOfflineMode => 'Modalità offline';

  @override
  String get mapOfflineMap => 'Mappa offline';

  @override
  String get mapCacheArea => 'Memorizza area...';

  @override
  String get mapCenterGps => 'Centra sul GPS';

  @override
  String get mapShowTracks => 'Mostra tracce APRS';

  @override
  String get mapShowAprsRf => 'Mostra APRS-RF';

  @override
  String get mapShowMarkers => 'Mostra indicatori';

  @override
  String get mapShowAirplanes => 'Mostra aerei';

  @override
  String get mapLargeMarkers => 'Indicatori grandi';

  @override
  String get mapShowAprsSymbols => 'Mostra simboli APRS';

  @override
  String get mapShowWinlinkGateways => 'Mostra gateway Winlink';

  @override
  String get mapShowMeshCore => 'Mostra stazioni MeshCore';

  @override
  String get meshTypeCompanion => 'Radio associata';

  @override
  String get meshTypeRepeater => 'Ripetitore';

  @override
  String get meshTypeRoom => 'Server stanza';

  @override
  String get meshTypeSensor => 'Sensore';

  @override
  String get winlinkGatewayFrequencies => 'Frequenze';

  @override
  String get mapShowContactsOnly => 'Mostra solo i contatti';

  @override
  String get mapFilterAll => 'Tutti';

  @override
  String get mapFilterLast30 => 'Ultimi 30 minuti';

  @override
  String get mapFilterLastHour => 'Ultima ora';

  @override
  String get mapFilterLast6 => 'Ultime 6 ore';

  @override
  String get mapFilterLast12 => 'Ultime 12 ore';

  @override
  String get mapFilterLast24 => 'Ultime 24 ore';

  @override
  String get mapCacheTitle => 'Memorizza area della mappa';

  @override
  String mapCachePrompt(int count, int minZoom, int maxZoom) {
    return 'Scaricare $count tile per i livelli di zoom $minZoom–$maxZoom?\n\nQuesto memorizzerà l\'area selezionata per l\'uso offline.';
  }

  @override
  String get mapDownloadingTitle => 'Download dei tile';

  @override
  String mapTilesProgress(int done, int total) {
    return '$done / $total tile';
  }

  @override
  String get mapDragToSelect =>
      'Trascina per selezionare l\'area da memorizzare';

  @override
  String get mapMeasureTool => 'Misura distanza';

  @override
  String get mapStationMessage => 'Invia messaggio';

  @override
  String get mapStationCenter => 'Zoom sulla stazione';

  @override
  String get mapStationAddContact => 'Aggiungi contatto';

  @override
  String get mapStationAddWinlink => 'Aggiungi Winlink';

  @override
  String get mapStationsHere => 'Stazioni qui';

  @override
  String get mapWinlinkSyncMail => 'Sincronizza posta';

  @override
  String get mapWinlinkSyncUnavailable =>
      'Nessuna radio libera pu? raggiungere questo gateway oppure ? gi? in corso una sincronizzazione della posta';

  @override
  String get mapWinlinkChooseFrequency => 'Frequenza e protocollo';

  @override
  String get mapWinlinkChooseRadio => 'Radio';

  @override
  String get aprsNoChannel => 'Nessuna radio con un canale APRS è disponibile';

  @override
  String get aprsNoLoadedChannels =>
      'Nessuna radio con canali caricati è disponibile';

  @override
  String get aprsDetails => 'Dettagli...';

  @override
  String get aprsShowLocation => 'Mostra posizione...';

  @override
  String get aprsSetReceiver => 'Imposta come ricevitore';

  @override
  String get aprsCopyMessage => 'Copia messaggio';

  @override
  String get aprsCopyCallsign => 'Copia nominativo';

  @override
  String get callsignLookup => 'Cerca...';

  @override
  String get aprsCopyChannel => 'Copia canale';

  @override
  String get aprsClearTitle => 'Cancella messaggi APRS';

  @override
  String get aprsClearPrompt =>
      'Cancellare tutti i messaggi APRS? Questo rimuove anche tutti gli indicatori APRS dalla mappa. Questa operazione non può essere annullata.';

  @override
  String get aprsClearContactPrompt =>
      'Cancellare tutti i messaggi con questo contatto? Questa operazione non può essere annullata.';

  @override
  String get aprsShowAll => 'Mostra telemetria';

  @override
  String get aprsShowAprsIs => 'Mostra APRS-IS';

  @override
  String get aprsMessengerMode => 'Modalità messenger';

  @override
  String get aprsAllMessages => 'Tutti i messaggi APRS';

  @override
  String get aprsAddContact => 'Aggiungi contatto...';

  @override
  String get aprsNoConversations => 'Nessuna conversazione';

  @override
  String get aprsSelectConversation => 'Seleziona una conversazione';

  @override
  String get aprsSendSms => 'Invia messaggio SMS...';

  @override
  String get aprsWeatherReport => 'Bollettino meteo...';

  @override
  String get aprsBeaconSettingsMenu => 'Impostazioni beacon...';

  @override
  String get aprsSoftwareBeaconMenu => 'Beacon software...';

  @override
  String get softwareBeaconTitle => 'Beacon software';

  @override
  String get softwareBeaconIntro =>
      'Il beacon software trasmette periodicamente la tua posizione o il tuo stato APRS sul canale \"APRS\" utilizzando il tuo nominativo. Viene inviato tramite Internet (APRS-IS) quando configurato e anche tramite la radio selezionata, quando ne viene scelta una.';

  @override
  String get softwareBeaconSymbol => 'Simbolo APRS';

  @override
  String get softwareBeaconMessage => 'Messaggio';

  @override
  String get softwareBeaconMessageHint => 'Testo di stato facoltativo';

  @override
  String get softwareBeaconIncludeLocation => 'Includi la mia posizione';

  @override
  String get softwareBeaconRadio => 'Radio preferita';

  @override
  String get softwareBeaconInternetOnly => 'Solo Internet';

  @override
  String get softwareBeaconNoCallsign =>
      'Configura il tuo nominativo nelle Impostazioni prima di usare il beacon software.';

  @override
  String get softwareBeaconManual => 'Manuale';

  @override
  String aprsSoftwareBeaconActive(String interval) {
    return 'Il beacon software è attivo, intervallo: $interval. Fai clic per le opzioni.';
  }

  @override
  String get aprsSoftwareBeaconManualMode =>
      'Il beacon software è in modalità manuale. Fai clic per le opzioni.';

  @override
  String get aprsSoftwareBeaconSendNow => 'Invia beacon ora';

  @override
  String get aprsSoftwareBeaconSent => 'Beacon inviato.';

  @override
  String get aprsSoftwareBeaconNotSent =>
      'Beacon non inviato. Imposta il tuo nominativo e includi la tua posizione o un messaggio.';

  @override
  String get aprsSoftwareBeaconNoLocation =>
      'Beacon non inviato. Nessuna posizione ancora disponibile. Imposta una fonte di posizione (manuale, dispositivo, GPS o GPS della radio) o aggiungi un messaggio beacon.';

  @override
  String get softwareBeaconSmartHint =>
      'Invia un beacon aggiuntivo tra i beacon a intervallo quando ti sposti di una distanza significativa o cambi direzione.';

  @override
  String get aprsDigipeaterMenu => 'Digipeater...';

  @override
  String get digipeaterTitle => 'Digipeater APRS';

  @override
  String get digipeaterIntro =>
      'Il digipeater ritrasmette i pacchetti APRS idonei che ascolta sul canale APRS. Quando è abilitato, la radio selezionata è bloccata sul canale APRS.';

  @override
  String get digipeaterEnable => 'Abilita digipeater';

  @override
  String get digipeaterRadio => 'Radio';

  @override
  String get digipeaterHandleWideN => 'Ripeti i pacchetti WIDEn-N';

  @override
  String get digipeaterFillIn => 'Solo fill-in (WIDE1-1)';

  @override
  String get digipeaterSubstituteCall =>
      'Inserisci il mio nominativo nel percorso';

  @override
  String get digipeaterMaxHops => 'Salti massimi';

  @override
  String get digipeaterDedupSeconds => 'Finestra di deduplicazione (s)';

  @override
  String get digipeaterAliases => 'Alias personalizzati';

  @override
  String get digipeaterAliasesHint => 'es. RELAY, WIDE1-1';

  @override
  String get digipeaterAliasesInvalid =>
      'Uno o più alias non sono nominativi validi.';

  @override
  String get digipeaterNoCallsign =>
      'Configura il tuo nominativo nelle impostazioni prima di usare il digipeater.';

  @override
  String get digipeaterNoAprsChannel =>
      'La radio selezionata non ha un canale APRS. Configurane uno per abilitare il digipeater.';

  @override
  String get aprsDropShare => 'Trascina per condividere questo canale';

  @override
  String get aprsBeaconWarning =>
      'Il beacon è abilitato sul canale corrente, cosa non consigliata.';

  @override
  String aprsBeaconActive(String interval) {
    return 'Il beacon radio è attivo, intervallo: $interval.';
  }

  @override
  String get aprsBeaconSettings => 'Impostazioni beacon';

  @override
  String aprsIntervalSeconds(int count) {
    return '$count secondi';
  }

  @override
  String get aprsIntervalMinute => '1 minuto';

  @override
  String aprsIntervalMinutes(int count) {
    return '$count minuti';
  }

  @override
  String get aprsMissingChannel =>
      'Nessun canale \"APRS\" è configurato sulla radio connessa. Aggiungi un canale APRS per inviare e ricevere messaggi APRS.';

  @override
  String aprsMissingRoute(String route) {
    return 'Il percorso APRS \"$route\" per questo contatto non esiste più. I messaggi verranno inviati senza percorso digipeater finché non aggiorni il contatto.';
  }

  @override
  String get aprsSetup => 'Configura';

  @override
  String get aprsTypeMessage => 'Scrivi un messaggio...';

  @override
  String get commonYes => 'Sì';

  @override
  String get commonNo => 'No';

  @override
  String get commonSend => 'Invia';

  @override
  String commonSavedTo(String path) {
    return 'Salvato in $path';
  }

  @override
  String commsFailedLoadImage(String error) {
    return 'Impossibile caricare l\'immagine: $error';
  }

  @override
  String commsFailedSaveImage(String error) {
    return 'Impossibile salvare l\'immagine: $error';
  }

  @override
  String commsFailedEncodeSstv(String error) {
    return 'Impossibile codificare l\'audio SSTV: $error';
  }

  @override
  String commsFailedLoadAudio(String error) {
    return 'Impossibile caricare l\'audio: $error';
  }

  @override
  String get commsUnsupportedWav => 'File WAV non supportato o vuoto.';

  @override
  String get commsSstvWebUnavailable =>
      'Il salvataggio/trasmissione di immagini SSTV non è disponibile sul web.';

  @override
  String get commsNoRadioVoice =>
      'Nessuna radio è connessa per la trasmissione vocale.';

  @override
  String get commsSelectImageTitle => 'Seleziona immagine per SSTV';

  @override
  String get commsSelectWavTitle => 'Seleziona audio WAV';

  @override
  String get commsRecordingWebUnavailable =>
      'La riproduzione di registrazioni da file non è disponibile sul web.';

  @override
  String get commsFileNoLongerExists => 'Il file non esiste più.';

  @override
  String get commsSaveAsTitle => 'Salva con nome';

  @override
  String get commsExportCsv => 'Salva come CSV...';

  @override
  String get commsExportTxt => 'Salva come TXT...';

  @override
  String get commsSearchHistory => 'Cerca nella cronologia...';

  @override
  String get commsSearchTitle => 'Cerca nella cronologia';

  @override
  String get commsSearchHint => 'Cerca testo, nominativi o canali';

  @override
  String get commsSearchTypeAll => 'Tutti i tipi';

  @override
  String get commsSearchTypeSpeech => 'Voce';

  @override
  String get commsSearchTypeMessages => 'Messaggi di testo';

  @override
  String get commsSearchTypeMorse => 'Morse';

  @override
  String get commsSearchTypeRecordings => 'Registrazioni';

  @override
  String get commsSearchTypePictures => 'Immagini';

  @override
  String get commsSearchTypeOther => 'Altro';

  @override
  String get commsSearchDirectionAll => 'Ricevuti e inviati';

  @override
  String get commsSearchDirectionReceived => 'Ricevuti';

  @override
  String get commsSearchDirectionSent => 'Inviati';

  @override
  String get commsSearchAnyDate => 'Qualsiasi data';

  @override
  String get commsSearchClearDates => 'Cancella date';

  @override
  String commsSearchMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count corrispondenze',
      one: '1 corrispondenza',
    );
    return '$_temp0';
  }

  @override
  String commsSearchPageResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count risultati in questa pagina',
      one: '1 risultato in questa pagina',
    );
    return '$_temp0';
  }

  @override
  String get commsSearchNoResults => 'Nessun record corrispondente';

  @override
  String get commsSearchSaveResults => 'Salva risultati';

  @override
  String commsSearchExportLimited(int count) {
    return 'Sono stati salvati solo i $count record corrispondenti pi? recenti.';
  }

  @override
  String get commsNoMessagesToSave => 'Non ci sono messaggi da salvare';

  @override
  String get commsTransmitDisabledAprs =>
      'La trasmissione è disabilitata mentre il VFO A è impostato sul canale APRS.';

  @override
  String get commsAprsSatelliteUseAprsTab =>
      'Tracciamento di un satellite APRS. Usa la scheda APRS per trasmettere.';

  @override
  String get commsWaitTransmission =>
      'Attendi il completamento della trasmissione corrente.';

  @override
  String get commsConnectRadioChat =>
      'Connetti una radio prima di inviare un messaggio in chat.';

  @override
  String get commsEnableAudioMode =>
      'Abilita l\'audio (il pulsante Abilita) prima di inviare in questa modalità.';

  @override
  String get commsMicNotSupported =>
      'L\'acquisizione dal microfono non è supportata su questa piattaforma.';

  @override
  String get commsConnectRadioPtt =>
      'Connetti una radio prima di usare il push-to-talk.';

  @override
  String get commsEnableAudioPtt =>
      'Abilita l\'audio (il pulsante Abilita) prima di usare il push-to-talk.';

  @override
  String get commsSwitchChatShare =>
      'Passa alla modalità Chat per condividere un canale.';

  @override
  String get commsModePtt => 'PTT';

  @override
  String get commsModeChat => 'Chat';

  @override
  String get commsModeSpeak => 'Parla';

  @override
  String get commsModeMorse => 'Morse';

  @override
  String get morseBeaconMenu => 'Beacon Morse…';

  @override
  String get morseBeaconTitle => 'Beacon Morse';

  @override
  String get morseBeaconInterval => 'Intervallo (minuti)';

  @override
  String get morseBeaconClear => 'Tempo minimo con canale libero (secondi)';

  @override
  String morseBeaconSpeed(int wpm) {
    return 'Velocità: $wpm parole/min';
  }

  @override
  String get morseBeaconListen => 'Ascolta';

  @override
  String get morseBeaconStart => 'Avvia beacon';

  @override
  String morseBeaconNext(String time) {
    return 'Prossimo invio tra $time';
  }

  @override
  String get morseBeaconWaiting => 'In attesa che il canale si liberi';

  @override
  String get morseBeaconSending => 'Trasmissione in corso';

  @override
  String get morseBeaconSendNow => 'Invia ora';

  @override
  String get morseBeaconPreviewFailed =>
      'Impossibile riprodurre l’anteprima Morse.';

  @override
  String get morseBeaconUnavailable =>
      'Seleziona un canale FM abilitato alla trasmissione su una radio connessa con audio attivo.';

  @override
  String get morseBeaconFailed =>
      'Trasmissione interrotta o non riuscita. Riavvia il beacon per riprovare.';

  @override
  String get commsModeDtmf => 'DTMF';

  @override
  String get commsRecordAudio => 'Registra audio';

  @override
  String get commsSendImage => 'Invia immagine...';

  @override
  String get commsSendAudio => 'Invia audio...';

  @override
  String get commsPttReleaseSettings => 'Impostazioni rilascio PTT...';

  @override
  String get commsClearHistory => 'Cancella cronologia';

  @override
  String get commsShowImage => 'Mostra immagine...';

  @override
  String get commsPlayRecording => 'Riproduci registrazione...';

  @override
  String get commsSaveAsMenu => 'Salva con nome...';

  @override
  String get commsShowLocation => 'Mostra posizione';

  @override
  String get commsClearHistoryPrompt =>
      'Vuoi davvero cancellare la cronologia vocale?';

  @override
  String get commsAudioMuted => 'L\'audio è silenziato.';

  @override
  String get commsUnmute => 'Riattiva audio';

  @override
  String get commsDeemphasisWarning =>
      'La de-enfasi del canale VFO A è attiva e degraderà i trasferimenti di dati.';

  @override
  String get commsAudioRelay => 'Relè audio';

  @override
  String get commsAudioRelayWarning =>
      'Attiva il relè audio per registrare la voce ricevuta e inviare la registrazione memorizzata subito dopo la fine della ricezione, realizzando la funzione di relè a eco. Generalmente usato per l\'inoltro da punti elevati o tra due luoghi non direttamente collegati tramite terzi. Se attivato in una normale stazione ripetitrice, causerà confusione nelle comunicazioni.';

  @override
  String get commsAudioRelayEnable => 'Attiva';

  @override
  String get commsAudioRelayEnabledBanner =>
      'Il relè audio è attivo. La radio ritrasmette tutto ciò che riceve.';

  @override
  String get commsAudioRelayDisable => 'Disattiva';

  @override
  String get commsPttTransmitting => 'Trasmissione in corso';

  @override
  String get commsPttHold => 'PTT - Tieni premuto per trasmettere';

  @override
  String get commsDtmfHint => 'Inserisci cifre DTMF (0-9, *, #)...';

  @override
  String get commsChannelInfo => 'Informazioni canale';

  @override
  String get commsAllStarNodeTitle => 'Nodo AllStarLink';

  @override
  String get commsAllStarNodeStart => 'Avvia nodo';

  @override
  String get commsAllStarNodeNotConfigured =>
      'Imposta il numero del nodo AllStarLink e la password in Impostazioni → AllStarLink prima di ospitare un nodo.';

  @override
  String commsAllStarNodeControlOpNotice(String node) {
    return 'Ospitare il nodo AllStarLink $node? Questa radio instraderà tutto l\'audio della rete verso l\'RF. Sei l\'operatore di controllo e sei responsabile di tutte le trasmissioni.';
  }

  @override
  String commsAllStarNodeHosting(int count) {
    return 'Hosting del nodo AllStarLink ($count collegati)';
  }

  @override
  String get mailComposeNewTitle => 'Nuovo messaggio';

  @override
  String get mailComposeEditTitle => 'Modifica messaggio';

  @override
  String get mailDiscardChanges => 'Ignorare le modifiche a questo messaggio?';

  @override
  String get mailDiscardMessage => 'Ignorare questo messaggio?';

  @override
  String get mailDiscard => 'Ignora';

  @override
  String get mailAddCc => 'Aggiungi Cc';

  @override
  String get mailCc => 'Cc';

  @override
  String get mailRemoveCc => 'Rimuovi Cc';

  @override
  String get mailAddContact => 'Aggiungi dai contatti';

  @override
  String get mailContactsTitle => 'Contatti';

  @override
  String get mailNoContacts => 'Nessun contatto trovato';

  @override
  String get mailAddToContacts => 'Aggiungi ai contatti';

  @override
  String get mailMessageLabel => 'Messaggio';

  @override
  String get mailSaveDraft => 'Salva bozza';

  @override
  String get mailAttachmentsLabel => 'Allegati';

  @override
  String get mailAddAttachment => 'Aggiungi allegato';

  @override
  String get mailRemoveAttachment => 'Rimuovi allegato';

  @override
  String get mailSaveAttachment => 'Salva allegato';

  @override
  String get mailAttachmentDropHint => 'Trascina qui i file per allegarli';

  @override
  String mailAttachmentReadFailed(String name) {
    return 'Impossibile leggere il file: $name';
  }

  @override
  String mailAttachmentSaved(String name) {
    return 'Salvato \"$name\"';
  }

  @override
  String mailAttachmentLargeWarning(String size) {
    return 'Gli allegati di grandi dimensioni ($size) possono richiedere molto tempo per l\'invio via radio.';
  }

  @override
  String get smsTitle => 'APRS SMS';

  @override
  String get smsPhoneNumber => 'Numero di telefono';

  @override
  String get smsAliasLabel => 'Alias';

  @override
  String get smsOperation => 'Operazione';

  @override
  String get smsOpSendPhone => 'Invia un messaggio a un numero di telefono';

  @override
  String get smsOpSendAlias => 'Invia un messaggio a un alias';

  @override
  String get smsOpCreateAlias => 'Crea un alias';

  @override
  String get smsOpRemoveAlias => 'Rimuovi un alias';

  @override
  String get smsOpCheckMissed => 'Controlla i messaggi persi';

  @override
  String get smsOpDeleteMissed => 'Elimina i messaggi persi';

  @override
  String get smsHelpSendPhone =>
      'Inserisci il numero di telefono di destinazione e il tuo messaggio. I numeri hanno 10 cifre negli USA, in Canada e a Porto Rico, 11 in Australia e 12 nel Regno Unito, senza l\'1 iniziale.';

  @override
  String get smsHelpSendAlias =>
      'Inserisci un alias creato in precedenza e il tuo messaggio.';

  @override
  String get smsHelpCreateAlias =>
      'Crea un alias breve per un numero di telefono così da non doverlo digitare ogni volta. Usa un numero di 10 cifre senza l\'1 iniziale (Regno Unito: 12 cifre).';

  @override
  String get smsHelpRemoveAlias =>
      'Rimuovi un alias creato in precedenza. Il numero di telefono deve corrispondere a quello usato per crearlo.';

  @override
  String get smsHelpCheckMissed =>
      'Chiedi al gateway di reinviare i messaggi che potresti aver perso. Non è richiesto altro.';

  @override
  String get smsHelpDeleteMissed =>
      'Elimina tutti i messaggi persi in coda per il tuo nominativo, inclusi tutti gli SSID. Questa azione non può essere annullata.';

  @override
  String get smsIntro =>
      'Puoi inviare messaggi SMS ai telefoni in USA, Porto Rico, Canada, Australia e Regno Unito purché il numero abbia già aderito al servizio. Puoi aderire su: ';

  @override
  String get locationTitle => 'Posizione';

  @override
  String get beaconIntro =>
      'Modifica il modo in cui la radio trasmette le informazioni su se stessa, inclusi posizione, tensione e un messaggio personalizzato. Le altre stazioni nei dintorni potranno vedere queste informazioni.';

  @override
  String beaconRadio(String name) {
    return 'Radio: $name';
  }

  @override
  String get beaconSection => 'Beacon';

  @override
  String get beaconPacketFormat => 'Formato pacchetto';

  @override
  String get beaconInterval => 'Intervallo beacon';

  @override
  String get beaconAprsCallsign => 'Nominativo APRS';

  @override
  String get beaconCallsignHint => 'Nominativo - ID stazione';

  @override
  String get beaconCallsignInvalid =>
      'Inserisci un nominativo e un ID stazione validi (es. W1AW-5)';

  @override
  String get beaconAprsMessage => 'Messaggio APRS';

  @override
  String get beaconAprsPath => 'Percorso APRS';

  @override
  String get beaconAprsPathInvalid =>
      'Inserisci una o due stazioni valide separate da una virgola (es. WIDE1-1,WIDE2-1)';

  @override
  String get beaconShareLocation => 'Condividi posizione';

  @override
  String get beaconSendVoltage => 'Invia tensione';

  @override
  String get beaconAllowPositionCheck => 'Consenti verifica posizione';

  @override
  String get beaconSmartBeacon => 'Beaconing intelligente';

  @override
  String get beaconChannelCurrent => 'Attuale (non consigliato)';

  @override
  String beaconEverySeconds(int n) {
    return 'Ogni $n secondi';
  }

  @override
  String beaconEveryMinutes(int n) {
    return 'Ogni $n minuti';
  }

  @override
  String get xaraSettingsTitle => 'Impostazioni XARA';

  @override
  String get xaraSettingsKeyUp => 'Silenzio prima della trasmissione (ms)';

  @override
  String get xaraSettingsKeyUpHelp =>
      'Silenzio prima di ogni raffica affinché la radio possa iniziare a trasmettere e lo squelch della stazione remota possa aprirsi.';

  @override
  String get xaraSettingsLatency => 'Latenza di trasmissione (ms)';

  @override
  String get xaraSettingsLatencyHelp =>
      'Ritardo dalla consegna dell\'audio alla radio fino alla sua ricezione da parte della stazione remota. Non includere il silenzio prima della trasmissione; XARA lo aggiunge automaticamente. Una latenza troppo bassa può causare la perdita di risposte.';

  @override
  String xaraSettingsDefaultMs(int value) {
    return 'Predefinito: $value ms. Intervallo: 0-5000 ms.';
  }

  @override
  String get xaraSettingsTimingInvalid =>
      'Inserisci un numero intero da 0 a 5000.';

  @override
  String get xaraSettingsLinkWarning =>
      'Queste impostazioni si applicano a tutte le radio XARA. Il salvataggio di tempi modificati disconnette tutti i collegamenti XARA attivi.';

  @override
  String get xaraSettingsRestoreDefaults => 'Ripristina valori predefiniti';

  @override
  String get xaraSettingsSave => 'Salva';

  @override
  String get data2gSettingsTitle => 'Impostazioni Data2G FM';

  @override
  String get data2gSettingsLatencyHelp =>
      'Ritardo dalla consegna dell\'audio alla radio fino alla sua ricezione da parte della stazione remota. Non includere il silenzio prima della trasmissione; Data2G lo aggiunge automaticamente. Una latenza troppo bassa può causare la perdita di risposte.';

  @override
  String get data2gSettingsApplyNote =>
      'Queste impostazioni si applicano a tutte le radio Data2G FM e hanno effetto immediato, senza interrompere un collegamento attivo.';

  @override
  String get assConnectTerminal => 'Connetti alla stazione terminale';

  @override
  String get assConnectBbs => 'Connetti alla stazione BBS';

  @override
  String get assConnectWinlink => 'Connetti al gateway Winlink';

  @override
  String get assConnectStation => 'Connetti alla stazione';

  @override
  String get assNew => 'Nuova…';

  @override
  String get attSelectFile => 'Seleziona il file da condividere';

  @override
  String get attCompressing => 'Compressione in corso...';

  @override
  String get attTitle => 'Aggiungi file torrent';

  @override
  String get attSelect => 'Seleziona...';

  @override
  String get attDescriptionOptional => 'Descrizione (facoltativa)';

  @override
  String get stationTitleVoice => 'Stazione vocale';

  @override
  String get stationTitleAprs => 'Stazione APRS';

  @override
  String get stationTitleTerminal => 'Stazione terminale';

  @override
  String get stationTitleWinlink => 'Gateway Winlink';

  @override
  String get stationTitleGeneric => 'Stazione';

  @override
  String get stationTitleSms => 'Contatto SMS / telefono';

  @override
  String get stationTitleEmail => 'Contatto email';

  @override
  String get stationPhoneNumber => 'Numero di telefono';

  @override
  String get stationEmail => 'Indirizzo email';

  @override
  String get stationInvalidEmail => 'Indirizzo email non valido';

  @override
  String get contactAvatarCustomize => 'Personalizza avatar';

  @override
  String get contactAvatarChooseLogo => 'Scegli logo...';

  @override
  String get contactAvatarChooseImage => 'Scegli immagine...';

  @override
  String get contactAvatarPaste => 'Incolla';

  @override
  String get contactAvatarReset => 'Ripristina predefinito';

  @override
  String get contactAvatarCropTitle => 'Ritaglia immagine';

  @override
  String get contactAvatarImageError => 'Impossibile caricare l\'immagine';

  @override
  String get stationTypeOptionVoice => 'Stazione vocale / generica';

  @override
  String get stationTypeLabel => 'Tipo di stazione';

  @override
  String get stationAprsRoute => 'Percorso APRS';

  @override
  String get stationUseAuth => 'Usa l\'autenticazione dei messaggi';

  @override
  String get stationAuthPassword => 'Password di autenticazione';

  @override
  String get stationPasswordRequired => 'Password richiesta';

  @override
  String get stationTerminalProtocol => 'Protocollo terminale';

  @override
  String get stationAx25Destination => 'Destinazione AX.25 (es. CALL-1)';

  @override
  String get stationAx25Invalid => 'Indirizzo AX.25 non valido';

  @override
  String get stationAx25Path => 'Percorso digipeater (es. RELAY-1,WIDE1-1)';

  @override
  String get stationAx25PathInvalid =>
      'Percorso digipeater non valido (max 8 hop)';

  @override
  String get stationModem => 'Modem';

  @override
  String get apdTitle => 'Dettagli pacchetto APRS';

  @override
  String get apdCopyAll => 'Copia tutto';

  @override
  String get apdCopyValue => 'Copia valore';

  @override
  String get apdValueCopied => 'Valore copiato';

  @override
  String get apdAllValuesCopied => 'Tutti i valori copiati';

  @override
  String get apdNoDetails => 'Nessun dettaglio disponibile.';

  @override
  String get apdShowLocation => 'Mostra posizione...';

  @override
  String get acfgTitle => 'Configura canale APRS';

  @override
  String get acfgIntro =>
      'La frequenza APRS cambia a seconda della regione del mondo. Usa questo sito per trovare la frequenza corretta per configurare il canale APRS.';

  @override
  String get acfgConfiguration => 'Configurazione APRS';

  @override
  String get acfgFrequency => 'Frequenza';

  @override
  String get acfgFrequencyHint => '144.39 in Nord America\n144.80 in Europa';

  @override
  String get acfgChannelOverwritten =>
      'Il canale selezionato verrà sovrascritto';

  @override
  String get sstvSendTitle => 'Invia immagine SSTV';

  @override
  String sstvSendTitleNamed(String name) {
    return 'Invia immagine SSTV - $name';
  }

  @override
  String get sstvMode => 'Modalità:';

  @override
  String get sstvDragCrop => 'Trascina la foto per regolare il ritaglio.';

  @override
  String get sstvDragText =>
      'Tocca il testo per selezionarlo o trascinalo per spostarlo.';

  @override
  String get sstvAddText => 'Aggiungi testo';

  @override
  String get sstvOverlayText => 'Testo sovrapposto';

  @override
  String get sstvFont => 'Carattere';

  @override
  String get sstvFontSans => 'Senza grazie';

  @override
  String get sstvFontSerif => 'Con grazie';

  @override
  String get sstvFontMono => 'Monospaziato';

  @override
  String get sstvFontSize => 'Dimensione del carattere';

  @override
  String get sstvTextColor => 'Colore del testo';

  @override
  String get sstvBackgroundColor => 'Colore di sfondo';

  @override
  String get sstvBackgroundOpacity => 'Opacità dello sfondo';

  @override
  String get sstvRenderFailed => 'Impossibile preparare l’immagine. Riprova.';

  @override
  String sstvTransmitTime(String time) {
    return 'Tempo di trasmissione: ~$time';
  }

  @override
  String get msgdTitle => 'Dettagli messaggio';

  @override
  String get msgdFieldType => 'Tipo';

  @override
  String get msgdFieldDirection => 'Direzione';

  @override
  String get msgdFieldTime => 'Ora';

  @override
  String get msgdFieldSource => 'Origine';

  @override
  String get msgdFieldReceiver => 'Ricevitore';

  @override
  String get msgdFieldDuration => 'Durata';

  @override
  String get msgdFieldLatitude => 'Latitudine';

  @override
  String get msgdFieldLongitude => 'Longitudine';

  @override
  String get msgdFieldMessage => 'Messaggio';

  @override
  String get msgdFieldFile => 'File';

  @override
  String get msgdDirReceived => 'Ricevuto';

  @override
  String get msgdDirSent => 'Inviato';

  @override
  String get msgdTypeVoice => 'Voce';

  @override
  String get msgdTypeVoiceClip => 'Clip vocale';

  @override
  String get msgdTypeRecording => 'Registrazione';

  @override
  String get msgdTypeSstvPicture => 'Immagine SSTV';

  @override
  String get msgdTypeIdentification => 'Identificazione';

  @override
  String get msgdTypeChatMessage => 'Messaggio chat';

  @override
  String get msgdTypeAx25Packet => 'Pacchetto AX.25';

  @override
  String get rpbFailedToLoad => 'Impossibile caricare la registrazione.';

  @override
  String get ivwFailedToLoad => 'Impossibile caricare l\'immagine.';

  @override
  String get rawTitle => 'Comando radio grezzo';

  @override
  String get rawCommand => 'Comando';

  @override
  String get rawHexPayload => 'Payload HEX (facoltativo)';

  @override
  String get rawResponse => 'Risposta';

  @override
  String get identTitle => 'Impostazioni rilascio PTT';

  @override
  String get identDescription =>
      'Se abilitato, invia il tuo nominativo e/o le informazioni sulla posizione ogni volta che rilasci il PTT sul canale su cui stai trasmettendo.';

  @override
  String get identCallsignHint => 'Inserisci nominativo - ID stazione';

  @override
  String get identCallsignDisplayNote =>
      'Il nominativo inserito qui viene mostrato sul display della radio.';

  @override
  String get identSendCallsign => 'Invia nominativo';

  @override
  String get identSendPosition => 'Invia posizione';

  @override
  String get commonOn => 'Attivo';

  @override
  String get commonOff => 'Spento';

  @override
  String get commonNone => 'Nessuno';

  @override
  String chChannelNumber(int n) {
    return 'Canale $n';
  }

  @override
  String chChShort(int n) {
    return 'Can $n';
  }

  @override
  String get chMoreSettings => 'Altre impostazioni';

  @override
  String get chMore => 'Altro';

  @override
  String get chChannelNameHint => 'Nome canale';

  @override
  String get chFrequencyMhz => 'Frequenza (MHz)';

  @override
  String get chReceiveMhz => 'Ricezione (MHz)';

  @override
  String get chTransmitMhz => 'Trasmissione (MHz)';

  @override
  String get chMode => 'Modalità';

  @override
  String get chPower => 'Potenza';

  @override
  String get chBandwidth => 'Larghezza di banda';

  @override
  String get chReceiveTone => 'Tono di ricezione (CTCSS / DCS)';

  @override
  String get chTransmitTone => 'Tono di trasmissione (CTCSS / DCS)';

  @override
  String get chDisableTransmit => 'Disabilita trasmissione';

  @override
  String get chMute => 'Silenzia';

  @override
  String get chScan => 'Scansione';

  @override
  String get chTalkAround => 'Modalità diretta';

  @override
  String get chDeemphasis => 'De-enfasi';

  @override
  String get chPowerHigh => 'Alta';

  @override
  String get chPowerMedium => 'Media';

  @override
  String get chPowerLow => 'Bassa';

  @override
  String get chBandwidthWide => '25 KHz larga';

  @override
  String get chBandwidthNarrow => '12,5 KHz stretta';

  @override
  String get channelImportFetching => 'Recupero del canale dalla pagina web…';

  @override
  String get channelImportUnsupportedSite =>
      'Questo sito web non è supportato per l\'importazione dei canali.';

  @override
  String get channelImportFetchFailed => 'Impossibile scaricare la pagina web.';

  @override
  String get channelImportParseFailed =>
      'Impossibile trovare i dettagli del canale in quella pagina.';

  @override
  String get chClearTitle => 'Cancella canale';

  @override
  String chClearConfirm(int n) {
    return 'Cancellare il canale $n?\n\nQuesto rimuove la frequenza, il nome e le impostazioni da questo slot sulla radio.';
  }

  @override
  String get cdRxFrequency => 'Frequenza RX';

  @override
  String get cdTxFrequency => 'Frequenza TX';

  @override
  String get cdRxModulation => 'Modulazione RX';

  @override
  String get cdTxModulation => 'Modulazione TX';

  @override
  String get cdRxTone => 'Tono RX';

  @override
  String get cdTxTone => 'Tono TX';

  @override
  String get cdTxDisabled => 'TX disabilitata';

  @override
  String get cdTalkAround => 'Modalità diretta';

  @override
  String get cdEmpty => '(vuoto)';

  @override
  String get cdBandwidthWide => '25 kHz (larga)';

  @override
  String get cdBandwidthNarrow => '12,5 kHz (stretta)';

  @override
  String get gpsDetailsTitle => 'Dettagli GPS';

  @override
  String get gpsDisabled => 'GPS disabilitato';

  @override
  String get gpsLock => 'Aggancio GPS';

  @override
  String get gpsNoLock => 'Nessun aggancio GPS';

  @override
  String get mdbgTitle => 'Traffico Winlink';

  @override
  String get mdbgNoTraffic => 'Nessun traffico ancora.';

  @override
  String get fwTitle => 'Aggiornamento firmware radio';

  @override
  String get fwPendingUpdatePrompt =>
      'Su questa radio è già in sospeso un\'altra immagine firmware. Scartare quell\'aggiornamento e trasferire l\'immagine selezionata? Tenere la radio accesa e disattivare il Bluetooth dei telefoni vicini durante l\'aggiornamento.';

  @override
  String get fwPendingKeep => 'Mantieni aggiornamento in sospeso';

  @override
  String get fwPendingReplace => 'Scarta e sostituisci';

  @override
  String get fwPendingPreserved =>
      'L\'aggiornamento firmware in sospeso è stato mantenuto. Non è stata trasferita alcuna immagine sostitutiva.';

  @override
  String get fwStatusInitial =>
      'Controlla online la disponibilità di un aggiornamento firmware oppure carica un file firmware dal disco.';

  @override
  String get fwErrNotConnected => 'La radio non è connessa.';

  @override
  String get fwErrNoDeviceInfo =>
      'Le informazioni sul dispositivo radio non sono ancora disponibili.';

  @override
  String get fwStatusChecking => 'Verifica di un aggiornamento firmware…';

  @override
  String get fwErrNoServerInfo =>
      'Il server del fornitore non ha restituito informazioni sul firmware.';

  @override
  String fwUpdateAvailable(String version) {
    return 'È disponibile un aggiornamento firmware $version. Consulta le note di rilascio qui sotto, quindi scarica per aggiornare.';
  }

  @override
  String fwErrCheckFailed(String error) {
    return 'Verifica aggiornamento non riuscita: $error';
  }

  @override
  String get fwPickTitle => 'Seleziona file firmware';

  @override
  String fwLoaded(String name, String size, String md5) {
    return 'Caricato $name: $size (MD5 $md5…).';
  }

  @override
  String fwErrLoadFailed(String error) {
    return 'Impossibile caricare il file firmware: $error';
  }

  @override
  String get fwSaveTitle => 'Salva file firmware';

  @override
  String fwSavedTo(String path) {
    return 'Firmware salvato in $path';
  }

  @override
  String fwErrSaveFailed(String error) {
    return 'Impossibile salvare il file firmware: $error';
  }

  @override
  String get fwStatusDownloading => 'Download e assemblaggio del firmware…';

  @override
  String get fwProgressStarting => 'Avvio…';

  @override
  String fwReady(String size, String md5) {
    return 'Firmware pronto: $size (MD5 $md5…).';
  }

  @override
  String fwErrDownloadFailed(String error) {
    return 'Download non riuscito: $error';
  }

  @override
  String get fwStatusWriting =>
      'Scrittura del firmware sulla radio. Non spegnerla.';

  @override
  String get fwProgressTransferring => 'Trasferimento…';

  @override
  String fwErrTransferFailed(String error) {
    return 'Trasferimento del firmware non riuscito: $error';
  }

  @override
  String get fwStatusRebooting => 'La radio si sta riavviando. Riconnessione…';

  @override
  String get fwProgressWaitingRestart => 'In attesa del riavvio della radio…';

  @override
  String fwErrReconnectFailed(String error) {
    return 'Riconnessione non riuscita dopo il riavvio: $error';
  }

  @override
  String get fwErrReconnectNull =>
      'Impossibile riconnettersi alla radio dopo il riavvio. Il firmware è stato trasferito ma non confermato. Riconnettiti manualmente e riprova.';

  @override
  String get fwStatusFinalising => 'Finalizzazione dell\'aggiornamento…';

  @override
  String get fwProgressConfirming => 'Conferma…';

  @override
  String fwErrConfirmFailed(String error) {
    return 'Conferma dell\'aggiornamento non riuscita: $error';
  }

  @override
  String get fwStatusComplete =>
      'Aggiornamento firmware completato! La radio ora esegue il nuovo firmware.';

  @override
  String get fwProgressDownloadPatch => 'Download della patch';

  @override
  String get fwProgressDownloadBase => 'Download dell\'immagine di base';

  @override
  String get fwProgressAssemble => 'Assemblaggio del firmware';

  @override
  String fwProgressBytes(String label, String done, String total) {
    return '$label ($done / $total)';
  }

  @override
  String fwProgressTransferringBytes(String done, String total) {
    return 'Trasferimento ($done / $total)';
  }

  @override
  String fwCurrentFirmware(String version) {
    return 'Firmware attuale: $version';
  }

  @override
  String get fwErrGeneric => 'Si è verificato un errore.';

  @override
  String get fwIdleDisclosure =>
      'La verifica online contatta il server del fornitore della radio (rpc.benshikj.com) e invia solo l\'ID prodotto della tua radio. Non viene inviato nulla finché non premi Verifica aggiornamento.';

  @override
  String get fwWhatsNew => 'Novità';

  @override
  String get fwConfirmWarning =>
      'Attenzione: tieni la radio accesa, carica e nel raggio del Bluetooth per l\'intero processo. La radio si riavvierà a metà del processo. Interrompere l\'aggiornamento può richiedere un ripristino manuale.';

  @override
  String get fwFromFile => 'Da file…';

  @override
  String get fwCheckForUpdate => 'Verifica aggiornamento';

  @override
  String get fwDownload => 'Scarica';

  @override
  String get fwSave => 'Salva…';

  @override
  String get fwFlashNow => 'Flash ora';

  @override
  String get fwRetry => 'Riprova';

  @override
  String get wxTitle => 'Richiedi bollettino meteo';

  @override
  String get wxIntro => 'Richiedi un bollettino meteo usando APRS. ';

  @override
  String get wxLocation => 'Posizione';

  @override
  String get wxLocationHelper =>
      'Città/stato USA o codice postale USA, oppure coordinate 41.123/-121.334';

  @override
  String get wxTime => 'Ora';

  @override
  String get wxReport => 'Bollettino';

  @override
  String get wxToday => 'Oggi';

  @override
  String get wxTonight => 'Stanotte';

  @override
  String get wxTomorrow => 'Domani';

  @override
  String get wxTomorrowNight => 'Domani notte';

  @override
  String get wxMonday => 'Lunedì';

  @override
  String get wxMondayNight => 'Lunedì notte';

  @override
  String get wxTuesday => 'Martedì';

  @override
  String get wxTuesdayNight => 'Martedì notte';

  @override
  String get wxWednesday => 'Mercoledì';

  @override
  String get wxWednesdayNight => 'Mercoledì notte';

  @override
  String get wxThursday => 'Giovedì';

  @override
  String get wxThursdayNight => 'Giovedì notte';

  @override
  String get wxFriday => 'Venerdì';

  @override
  String get wxFridayNight => 'Venerdì notte';

  @override
  String get wxSaturday => 'Sabato';

  @override
  String get wxSaturdayNight => 'Sabato notte';

  @override
  String get wxSunday => 'Domenica';

  @override
  String get wxSundayNight => 'Domenica notte';

  @override
  String get wxReportBrief => 'Sintetico, previsione breve, solo USA';

  @override
  String get wxReportFull => 'Completo, previsione più dettagliata, solo USA';

  @override
  String get wxReportCurrent => 'Attuale, stazione NWS più vicina, solo USA';

  @override
  String get wxReportMetar => 'METAR, stazione ICAO in formato METAR';

  @override
  String get wxReportCwop => 'CWOP, stazione CWOP più vicina';

  @override
  String get cslViewCallsign => 'Cerca nominativo...';

  @override
  String get cslAddContact => 'Aggiungi come contatto';

  @override
  String get cslTitle => 'Ricerca nominativo';

  @override
  String cslLookingUp(String callsign) {
    return 'Ricerca di $callsign...';
  }

  @override
  String cslNotFound(String callsign) {
    return 'Nessun record trovato per $callsign.';
  }

  @override
  String get cslNoDatabase =>
      'Nessun database di nominativi è installato. Scaricalo nelle Impostazioni per abilitare le ricerche offline.';

  @override
  String get cslUnsupported =>
      'La ricerca offline dei nominativi non è disponibile su questa piattaforma.';

  @override
  String get cslFieldCallsign => 'Nominativo';

  @override
  String get cslFieldName => 'Nome';

  @override
  String get cslFieldClass => 'Classe di licenza';

  @override
  String get cslFieldStatus => 'Stato';

  @override
  String get cslFieldLocation => 'Posizione';

  @override
  String get cslFieldExpires => 'Scadenza';

  @override
  String get cslFieldCountry => 'Paese';

  @override
  String get cslFieldContinent => 'Continente';

  @override
  String get cslFieldQualifications => 'Qualifiche';

  @override
  String get cslUsDetails => 'Dettagli licenza USA';

  @override
  String get cslCaDetails => 'Dettagli licenza canadese';

  @override
  String get cslSourceUs => 'Stati Uniti (FCC)';

  @override
  String get cslSourceCanada => 'Canada (ISED)';

  @override
  String get cslSectionTitle => 'Database nominativi';

  @override
  String get cslButtonDatabases => 'Database';

  @override
  String get cslButtonLookup => 'Ricerca';

  @override
  String get cslSectionIntro =>
      'Ricerca offline dei nominativi dei radioamatori statunitensi usando i dati del database delle licenze FCC.';

  @override
  String get cslNotInstalled => 'Non installato';

  @override
  String cslInstalledInfo(String version) {
    return '$version';
  }

  @override
  String get cslDownload => 'Scarica';

  @override
  String get cslUpdate => 'Verifica aggiornamento';

  @override
  String get cslDelete => 'Elimina';

  @override
  String cslDownloading(String percent) {
    return 'Download $percent%';
  }

  @override
  String get cslInstalling => 'Installazione...';

  @override
  String get cslUpToDate => 'Il database dei nominativi è aggiornato.';

  @override
  String get cslUpToDateButton => 'Aggiornato';

  @override
  String cslDownloadFailed(String error) {
    return 'Download non riuscito: $error';
  }

  @override
  String get cslDeleteTitle => 'Elimina database nominativi';

  @override
  String get cslDeleteMessage =>
      'Eliminare il database dei nominativi scaricato? Potrai scaricarlo di nuovo in seguito.';

  @override
  String get cslAutoUpdateWifi => 'Aggiornamento automatico tramite Wi-Fi';

  @override
  String get cslAutoUpdateWifiSubtitle =>
      'Mantieni aggiornati automaticamente i database installati, solo tramite Wi-Fi o connessioni cablate, per evitare costi di dati mobili.';

  @override
  String get settingsWinlinkGatewayDbTitle => 'Elenco gateway offline';

  @override
  String get settingsWinlinkGatewayDbInfo =>
      'Scarica un piccolo elenco offline di gateway packet e XARA-FM Winlink per trovare le stazioni vicine e le loro frequenze sulla mappa.';

  @override
  String settingsWinlinkGatewayDbInstalled(String version, int count) {
    return 'Installato: $version ($count gateway)';
  }

  @override
  String get settingsWinlinkGatewayDbNotInstalled => 'Non installato';

  @override
  String get settingsWinlinkGatewayDbDownload => 'Scarica';

  @override
  String get settingsWinlinkGatewayDbUpdated => 'Elenco gateway aggiornato.';

  @override
  String get settingsWinlinkGatewayDbUpToDate => 'Già aggiornato.';

  @override
  String settingsWinlinkGatewayDbFailed(String error) {
    return 'Download non riuscito: $error';
  }

  @override
  String get settingsWinlinkGatewayDbAuto =>
      'Mantieni aggiornato automaticamente';

  @override
  String get settingsWinlinkGatewayDbAutoSubtitle =>
      'Aggiorna in background tramite Wi-Fi o connessione cablata.';

  @override
  String radioTransmitStalled(int seconds) {
    return 'Il pacchetto dati non è stato trasmesso dopo $seconds secondi. Il canale potrebbe essere occupato. Questo accade spesso quando lo squelch è impostato troppo basso (ad esempio 0), per cui la radio non rileva mai un canale libero. Prova ad alzare il livello dello squelch.';
  }

  @override
  String get tabMessaging => 'Messaggi';

  @override
  String get meshAllMessages => 'Tutti i messaggi MeshCore';

  @override
  String get meshConnectionMenu => 'Connessione MeshCore...';

  @override
  String get meshConnectionTitle => 'Connessione MeshCore';

  @override
  String get meshUser => 'Utente MeshCore';

  @override
  String get meshGroup => 'Gruppo';

  @override
  String get meshAddGroupTitle => 'Aggiungi gruppo MeshCore';

  @override
  String get meshName => 'Nome';

  @override
  String get meshPublicKey => 'Chiave pubblica';

  @override
  String get meshPublicKeyHint => '64 cifre esadecimali';

  @override
  String get meshKnownUsers => 'Utenti noti alla radio MeshCore';

  @override
  String get meshInvalidPublicKey =>
      'Inserisci una chiave pubblica di 64 cifre esadecimali.';

  @override
  String get meshInvalidName => 'Inserisci un nome.';

  @override
  String get meshGroupType => 'Tipo di gruppo';

  @override
  String get meshGroupPublic => 'Pubblico';

  @override
  String get meshGroupHashtag => 'Hashtag';

  @override
  String get meshGroupPrivate => 'Privato';

  @override
  String get meshGroupPublicHelp =>
      'Il canale pubblico noto. Chiunque può leggerlo.';

  @override
  String get meshGroupHashtagHelp =>
      'Cifrato via radio, ma chiunque conosca o indovini il nome può leggerlo.';

  @override
  String get meshGroupPrivateHelp =>
      'Solo chi possiede la chiave segreta può leggerlo. Condividi la chiave in privato.';

  @override
  String get meshDefaultFloodScope =>
      'Ambito di flooding predefinito del dispositivo';

  @override
  String get meshDefaultFloodScopeHelp =>
      'Imposta la regione di flooding predefinita della radio per annunci e messaggi diretti inoltrati via flooding. Lascia vuoto per inviare senza ambito.';

  @override
  String get meshRegionNameHint => 'Nome della regione, ad es. #pt-lisboa';

  @override
  String get meshRegionScope => 'Ambito di flooding';

  @override
  String get meshScopeDefault => 'Usa l\'ambito predefinito del dispositivo';

  @override
  String get meshScopeRegion => 'Regione';

  @override
  String get meshScopeUnscoped => 'Senza ambito';

  @override
  String get meshRegionScopeHelp =>
      'Un messaggio con ambito viene consegnato solo ai ripetitori e ai destinatari che riconoscono questa regione. Usa lo stesso nome di regione degli altri partecipanti.';

  @override
  String get meshScopeNameRequired => 'Inserisci il nome di una regione.';

  @override
  String get meshSecret => 'Chiave segreta';

  @override
  String get meshSecretHint => '32 cifre esadecimali';

  @override
  String get meshInvalidSecret =>
      'Inserisci una chiave segreta di 32 cifre esadecimali.';

  @override
  String get meshGenerate => 'Genera';

  @override
  String get meshScan => 'Cerca';

  @override
  String get meshScanning => 'Ricerca in corso...';

  @override
  String get meshNoDevices =>
      'Nessun dispositivo MeshCore trovato. Assicurati che la radio companion sia accesa e non connessa a un altro telefono o computer.';

  @override
  String get meshPin => 'PIN';

  @override
  String get meshPinHint =>
      'Mostrato sullo schermo del dispositivo, oppure 123456 se non ha uno schermo';

  @override
  String get meshPinSystemPrompt =>
      'Alla prima connessione il sistema chiede il PIN mostrato sul dispositivo MeshCore (123456 se non ha uno schermo).';

  @override
  String get meshBluetooth => 'Bluetooth';

  @override
  String get meshUsb => 'USB';

  @override
  String get meshWifi => 'Wi-Fi';

  @override
  String get meshSerialPort => 'Porta seriale';

  @override
  String get meshNoSerialPorts =>
      'Nessuna porta seriale trovata. Collega il dispositivo MeshCore con un cavo USB.';

  @override
  String get meshUsbHelp => 'Richiede il firmware companion MeshCore per USB.';

  @override
  String get meshHost => 'Nome host o indirizzo IP';

  @override
  String get meshTcpPort => 'Porta';

  @override
  String get meshInvalidHost =>
      'Inserisci un nome host o un indirizzo IP valido.';

  @override
  String get meshInvalidPort => 'Inserisci una porta tra 1 e 65535.';

  @override
  String get meshWifiHelp =>
      'Richiede il firmware companion MeshCore per Wi-Fi. La porta predefinita è 5000.';

  @override
  String get meshForgetPairing => 'Dimentica associazione';

  @override
  String get meshSendAdvert => 'Invia annuncio';

  @override
  String get meshRefresh => 'Aggiorna';

  @override
  String get meshAutoConnect => 'Riconnetti automaticamente all\'avvio';

  @override
  String get meshStatusDisconnected => 'Disconnesso';

  @override
  String get meshStatusPairing => 'Associazione...';

  @override
  String get meshStatusConnecting => 'Connessione...';

  @override
  String get meshStatusSyncing => 'Sincronizzazione...';

  @override
  String get meshStatusConnected => 'Connesso';

  @override
  String get meshStatusError => 'Connessione non riuscita';

  @override
  String get meshDevice => 'Dispositivo';

  @override
  String get meshFirmware => 'Firmware';

  @override
  String get meshRadio => 'Radio';

  @override
  String get meshBattery => 'Batteria';

  @override
  String get meshCopyPublicKey => 'Copia chiave pubblica';

  @override
  String get meshNotConnected => 'MeshCore non è connesso.';

  @override
  String get meshTypeMessage => 'Scrivi un messaggio MeshCore...';

  @override
  String get meshInsertEmoji => 'Inserisci emoji';

  @override
  String get meshEmojiSmileys => 'Faccine';

  @override
  String get meshEmojiNature => 'Natura';

  @override
  String get meshEmojiObjects => 'Oggetti';

  @override
  String get meshEmojiSymbols => 'Simboli';

  @override
  String meshBytesLeft(int count) {
    return '$count byte rimanenti';
  }

  @override
  String get meshResend => 'Invia di nuovo';

  @override
  String get meshRemoveGroup => 'Rimuovi gruppo dalla radio';

  @override
  String get meshDirect => 'Diretto';

  @override
  String meshHops(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count salti',
      one: '1 salto',
    );
    return '$_temp0';
  }

  @override
  String meshActionFailed(String error) {
    return 'MeshCore: $error';
  }

  @override
  String get meshErrorSelectedRadioChanged =>
      'La radio selezionata è cambiata. Riprova.';

  @override
  String get meshErrorInvalidChannelIndex =>
      'L’indice del canale non è valido.';

  @override
  String get meshErrorNotPaired => 'Il dispositivo non è associato.';

  @override
  String get meshErrorMessageNotRetryable =>
      'Questo messaggio non può essere inviato di nuovo ora.';

  @override
  String get meshErrorHostAcceptTimeout =>
      'Tempo scaduto in attesa che l’host accetti il messaggio.';

  @override
  String get meshAdvertSent => 'Annuncio inviato.';

  @override
  String get meshPairingForgotten =>
      'Associazione rimossa. Inserisci il PIN alla prossima connessione.';

  @override
  String get meshClearPrompt =>
      'Cancellare tutti i messaggi MeshCore? Questa operazione non può essere annullata.';

  @override
  String meshRemoveGroupPrompt(String name) {
    return 'Rimuovere il gruppo \"$name\" dalla radio MeshCore? La cronologia dei messaggi viene conservata.';
  }

  @override
  String get meshDetailsTitle => 'Dettagli messaggio MeshCore';

  @override
  String get meshDetailType => 'Tipo';

  @override
  String get meshDirectMessage => 'Messaggio diretto';

  @override
  String get meshGroupMessage => 'Messaggio di gruppo';

  @override
  String get meshDetailConversation => 'Conversazione';

  @override
  String get meshDetailFrom => 'Da';

  @override
  String get meshDetailTo => 'A';

  @override
  String get meshDetailKeyPrefix => 'Prefisso della chiave';

  @override
  String get meshDetailTime => 'Ora';

  @override
  String get meshDetailSenderTime => 'Ora del mittente';

  @override
  String get meshDetailRoute => 'Percorso';

  @override
  String get meshDetailRegionScope => 'Ambito regionale';

  @override
  String get meshRegionScopeUnknown =>
      'Sconosciuto (pacchetto corrispondente non ricevuto)';

  @override
  String get meshRegionUnscoped => 'Senza ambito';

  @override
  String meshRegionScopedUnknown(String code) {
    return 'Con ambito (regione sconosciuta; codice $code)';
  }

  @override
  String get meshDetailDelivery => 'Consegna';

  @override
  String get meshDetailLength => 'Lunghezza';

  @override
  String meshDetailBytes(int count) {
    return '$count byte';
  }

  @override
  String get meshDetailMessage => 'Messaggio';

  @override
  String get meshUnverified => 'non verificato';

  @override
  String get meshDeliveryPending => 'In attesa';

  @override
  String get meshDeliverySent => 'Inviato';

  @override
  String get meshDeliveryDelivered => 'Consegnato';

  @override
  String get meshDeliveryFailed => 'Non riuscito';

  @override
  String get meshDeliveryReceived => 'Ricevuto';

  @override
  String get vfoDialogTitle => 'Modalità frequenza';

  @override
  String get vfoDialogChannelMode => 'Modalità canale';

  @override
  String get vfoDialogFrequency => 'Frequenza (MHz)';

  @override
  String get vfoDialogModulation => 'Modulazione';

  @override
  String get vfoDialogBandwidth => 'Larghezza di banda';

  @override
  String get vfoDialogStep => 'Passo';

  @override
  String vfoDialogAllowed(String ranges) {
    return 'Consentito: $ranges';
  }

  @override
  String get vfoDialogOutOfRange =>
      'Fuori dall\'intervallo consentito della radio';

  @override
  String get vfoDialogTune => 'Sintonizza';

  @override
  String get vfoDialogExit => 'Esci dalla modalità frequenza';

  @override
  String get vfoDialogStepDown => 'Passo giù';

  @override
  String get vfoDialogStepUp => 'Passo su';

  @override
  String get vfoDialogSavedHeader => 'Frequenze salvate';

  @override
  String get vfoDialogSaveTooltip => 'Salva frequenza corrente';

  @override
  String get vfoDialogNoSaved => 'Nessuna frequenza salvata';

  @override
  String get vfoDialogNameTitle => 'Nome frequenza';

  @override
  String get rpbSearchProgress => 'Ricerca su RepeaterBook…';

  @override
  String rpbSearchFailed(String details) {
    return 'Ricerca RepeaterBook non riuscita: $details';
  }

  @override
  String get rpbNoResults =>
      'Nessun ripetitore aperto e attivo trovato per questa ricerca.';

  @override
  String get rpbSearchButton => 'Cerca';

  @override
  String get rpbChooseArea => 'Tocca Cerca per scegliere un\'area.';

  @override
  String get rpbSearchListHint => 'Cerca per elencare i ripetitori.';

  @override
  String get rpbSearchMapHint => 'Cerca per vedere le stazioni sulla mappa.';

  @override
  String get rpbToggleMap => 'Mostra le stazioni sulla mappa';

  @override
  String get rpbToggleList => 'Mostra i canali importati';

  @override
  String get rpbCourtesy => 'Dati forniti da RepeaterBook.com';

  @override
  String rpbWriteCount(int count) {
    return 'Scrivi sulla radio ($count)';
  }

  @override
  String get rpbConnectRadioHelp =>
      'Collega una radio per programmare i canali.';

  @override
  String rpbResultsHeader(int count) {
    return 'RepeaterBook ($count)';
  }

  @override
  String get rpbAssign =>
      'Assegna il ripetitore selezionato allo slot selezionato';

  @override
  String get rpbSearchTitle => 'Cerca su RepeaterBook';

  @override
  String get rpbCountry => 'Paese';

  @override
  String get rpbCountryName => 'Nome del paese';

  @override
  String get rpbCountryExample => 'es. Svizzera';

  @override
  String get rpbStateProvince => 'Stato / provincia';

  @override
  String get rpbStateExample => 'es. Virginia o VA';

  @override
  String get rpbCityOptional => 'Città (facoltativa)';

  @override
  String get rpbEnterCountry => 'Inserisci un paese.';

  @override
  String get rpbEnterStateOrCity =>
      'Inserisci uno stato/una provincia o una città.';

  @override
  String get rpbOtherCountry => 'Altro';

  @override
  String get rpbRepeater => 'Ripetitore';

  @override
  String get rpbDragToRadioChannel =>
      'Trascina un ripetitore su un canale radio per selezionarlo.';

  @override
  String get vfoDialogNameLabel => 'Nome';

  @override
  String get vfoDialogDeleteTitle => 'Elimina frequenza';

  @override
  String vfoDialogDeleteMessage(String name) {
    return 'Rimuovere \"$name\" dalle frequenze salvate?';
  }

  @override
  String get vfoDialogWide => 'Larga';

  @override
  String get vfoDialogNarrow => 'Stretta';

  @override
  String get webBbsUpload => 'Carica file';

  @override
  String get webBbsFontSize => 'Dimensione del testo';

  @override
  String get webBbsFontSmall => 'P';

  @override
  String get webBbsFontMedium => 'M';

  @override
  String get webBbsFontLarge => 'G';

  @override
  String get webBbsCommand => 'Digita un comando e premi Invio';

  @override
  String get webBbsLogin => 'Connetti al BBS';

  @override
  String get webBbsUseLight => 'Passa al tema chiaro';

  @override
  String get webBbsUseDark => 'Passa al tema scuro';

  @override
  String get webBbsInvalidCallsign =>
      'Inserisci un indicativo valido, ad es. W1AW o VE2ABC-7';

  @override
  String webBbsConnected(String callsign) {
    return 'Connesso come $callsign';
  }

  @override
  String webBbsBytes(String size) {
    return '$size byte';
  }

  @override
  String webBbsTooLarge(String file, String size, String limit) {
    return 'Il file $file è troppo grande ($size, limite $limit)';
  }

  @override
  String webBbsUploading(String file, String size) {
    return 'Caricamento di $file ($size)...';
  }

  @override
  String webBbsUploadHttpError(String status) {
    return 'Caricamento non riuscito (HTTP $status)';
  }

  @override
  String get webBbsUploadFailed => 'Caricamento non riuscito';

  @override
  String get webBbsConfirmClear => 'Cancellare tutto il testo del terminale?';

  @override
  String get webLoginTitle => 'Accesso remoto a HTCommander';

  @override
  String get webLoginPrompt =>
      'Inserisci la password di accesso web configurata nelle impostazioni.';

  @override
  String get webLoginSubmit => 'Accedi';

  @override
  String get webLoginHttpsOnly =>
      'Usa l’indirizzo HTTPS per accedere. Questa connessione non è cifrata.';

  @override
  String get webLoginBusy =>
      'Il servizio di accesso è occupato. Riprova più tardi.';

  @override
  String get webLoginRateLimited =>
      'Troppi tentativi di accesso. Riprova più tardi.';

  @override
  String get webLoginWrongPassword => 'Password errata. Riprova.';

  @override
  String get webLoginSessionsFull =>
      'Limite di sessioni remote raggiunto. Riprova più tardi.';

  @override
  String get rpbErrorMissingToken =>
      'Inserisci un token API di RepeaterBook nelle impostazioni.';

  @override
  String get rpbErrorTimeout =>
      'La richiesta a RepeaterBook è scaduta. Controlla la connessione e riprova.';

  @override
  String get rpbErrorTooLarge =>
      'La risposta di RepeaterBook era troppo grande. Restringi la ricerca.';

  @override
  String get rpbErrorNetwork => 'Impossibile connettersi a RepeaterBook.';

  @override
  String get rpbErrorRateLimited =>
      'Troppe richieste a RepeaterBook. Riprova più tardi.';

  @override
  String get rpbErrorTokenRejected =>
      'RepeaterBook ha rifiutato il token API. Controlla le impostazioni.';

  @override
  String rpbErrorHttp(int code) {
    return 'RepeaterBook ha restituito HTTP $code.';
  }

  @override
  String get rpbErrorInvalidResponse =>
      'Impossibile leggere la risposta di RepeaterBook.';

  @override
  String winlinkErrorMissingChannel(String channel) {
    return 'Il canale Winlink \"$channel\" non è disponibile sulla radio.';
  }

  @override
  String get winlinkErrorInvalidCallsign =>
      'Il nominativo non è valido per questa sessione AX.25.';

  @override
  String get winlinkErrorRadioDisconnected =>
      'La radio si è disconnessa. La sessione Winlink è terminata.';

  @override
  String winlinkErrorTcpSend(String details) {
    return 'Invio TCP non riuscito: $details';
  }

  @override
  String winlinkErrorTcpConnect(String details) {
    return 'Connessione TCP non riuscita: $details';
  }

  @override
  String winlinkErrorTcpReceive(String details) {
    return 'Ricezione TCP non riuscita: $details';
  }

  @override
  String winlinkErrorSession(String details) {
    return 'Errore della sessione Winlink: $details';
  }

  @override
  String get winlinkErrorServerClosed =>
      'Il server ha chiuso ripetutamente la connessione prima dell\'avvio della sessione Winlink. Riprova più tardi.';

  @override
  String get winlinkErrorMailTooLarge =>
      'L\'email Winlink ricevuta supera il limite di dimensione.';

  @override
  String get winlinkErrorChecksum =>
      'Verifica del checksum dell\'email Winlink non riuscita.';

  @override
  String get winlinkErrorMailDecode =>
      'Impossibile decodificare l\'email Winlink.';

  @override
  String get meshErrorSaveConversation =>
      'Impossibile salvare lo stato di visualizzazione della conversazione.';

  @override
  String get meshErrorRemoveGroup => 'La radio non ha rimosso il gruppo.';

  @override
  String get meshErrorPathFirmware =>
      'I percorsi multi-byte richiedono il firmware versione 10 o successiva.';

  @override
  String get meshErrorContactMissing => 'Il contatto non esiste o è ambiguo.';

  @override
  String meshErrorSaveMessage(String details) {
    return 'Impossibile salvare il messaggio: $details';
  }

  @override
  String get tabTimeline => 'Cronologia';

  @override
  String get timelineRowConversations => 'Conversazioni';

  @override
  String get timelineRowTelemetry => 'Telemetria';

  @override
  String get timelineRowDirectMessages => 'Messaggi diretti';

  @override
  String get timelineRowUnknownChannel => 'Nessun canale';

  @override
  String get timelineZoomIn => 'Ingrandisci';

  @override
  String get timelineZoomOut => 'Riduci';

  @override
  String get timelineNow => 'Adesso';

  @override
  String get timelineFitAll => 'Mostra tutta la cronologia';

  @override
  String get timelineRefresh => 'Aggiorna';

  @override
  String get timelineExpandAll => 'Espandi tutto';

  @override
  String get timelineCollapseAll => 'Comprimi tutto';

  @override
  String get timelineUnavailable =>
      'La cronologia richiede il database delle attività, che qui non è disponibile.';

  @override
  String get timelineLoading =>
      'Indicizzazione della cronologia delle attività…';

  @override
  String get timelineEmpty =>
      'Nessuna attività registrata finora. Il traffico Comms, APRS e MeshCore apparirà qui non appena ricevuto.';

  @override
  String get timelineNoTracks =>
      'Tutte le tracce sono nascoste. Usa il menu per mostrare una traccia.';

  @override
  String timelineEventCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count eventi',
      one: '1 evento',
    );
    return '$_temp0';
  }

  @override
  String get timelinePlay => 'Riproduci';

  @override
  String get timelinePause => 'Pausa';

  @override
  String get timelineRecordingMissing =>
      'Il file di registrazione non è più disponibile.';

  @override
  String get timelineViewPicture => 'Visualizza immagine';

  @override
  String get timelineSent => 'Inviato';

  @override
  String get timelineReceived => 'Ricevuto';

  @override
  String get timelineZoomToEvent => 'Zoom sull\'evento';

  @override
  String get timelineFrom => 'Da';

  @override
  String get timelineTo => 'A';

  @override
  String get timelineChannel => 'Canale';

  @override
  String get timelineDuration => 'Durata';

  @override
  String get timelineKindMessage => 'Messaggio';

  @override
  String get timelineKindBulletin => 'Bollettino';

  @override
  String get timelineKindAnnouncement => 'Annuncio';

  @override
  String get timelineKindTelemetry => 'Telemetria';

  @override
  String get timelineKindGroup => 'Messaggio di canale';

  @override
  String get timelineKindDirect => 'Messaggio diretto';

  @override
  String timelineShowTrack(String track) {
    return 'Mostra tutti gli eventi $track';
  }

  @override
  String timelineError(String details) {
    return 'Impossibile caricare la cronologia: $details';
  }
}
