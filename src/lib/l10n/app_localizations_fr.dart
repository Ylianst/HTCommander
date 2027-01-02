// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get sdrFeature => 'SDR (RTL-SDR)';

  @override
  String get sdrHost => 'Hôte rtl_tcp';

  @override
  String get sdrPort => 'Port TCP';

  @override
  String get sdrTrustedNetwork =>
      'rtl_tcp ne fournit ni authentification ni chiffrement. Utilisez localhost ou un réseau local de confiance.';

  @override
  String sdrConnectionError(String details) {
    return 'Erreur de connexion SDR : $details';
  }

  @override
  String get sdrZoomIn => 'Zoom avant';

  @override
  String get sdrZoomOut => 'Zoom arrière';

  @override
  String get sdrReconnectOnStartup => 'Se reconnecter au démarrage';

  @override
  String get sdrInvalidValue => 'Saisissez une valeur valide.';

  @override
  String get sdrSettings => 'Paramètres SDR';

  @override
  String get sdrVfoTracking => 'Suivre la fréquence centrale du SDR';

  @override
  String get sdrShowChannel => 'Afficher dans SDR';

  @override
  String get sdrFrequencyCorrection => 'Correction (PPM)';

  @override
  String get sdrManualGain => 'Gain manuel du tuner';

  @override
  String get sdrGain => 'Gain (dB)';

  @override
  String get sdrDigitalAgc => 'CAG numérique';

  @override
  String get sdrApply => 'Appliquer';

  @override
  String get sdrWaitingForIq => 'En attente des échantillons IQ...';

  @override
  String get sdrSetVfoA => 'Définir le VFO A';

  @override
  String get sdrSetVfoB => 'Définir le VFO B';

  @override
  String get sdrWaterfallHint =>
      'Connectez une cl? RTL-SDR ou un serveur rtl_tcp pour d?marrer le spectrogramme.';

  @override
  String get sdrSourceUsb => 'Cl? USB';

  @override
  String get sdrSourceNetwork => 'Serveur rtl_tcp';

  @override
  String get sdrUsbDevice => 'Cl?';

  @override
  String get sdrUsbRefresh => 'Actualiser';

  @override
  String get sdrUsbNoDevices =>
      'Aucune cl? RTL-SDR trouv?e. Branchez-la, puis s?lectionnez Actualiser.';

  @override
  String get sdrUsbNeedsDriverWindows =>
      'Windows a besoin du pilote WinUSB pour cette cl?. Ex?cutez Zadig une fois, s?lectionnez \"Bulk-In, Interface (Interface 0)\", choisissez WinUSB puis Replace Driver.';

  @override
  String get sdrUsbDownloadZadig => 'T?l?charger Zadig';

  @override
  String get sdrUsbNeedsPermission =>
      'Pas l\'autorisation d\'ouvrir la cl?. Installez le paquet deb ou rpm de HTCommander (ou ajoutez une r?gle udev pour l\'ID USB 0bda:2838), puis rebranchez la cl?.';

  @override
  String get sdrUsbBusy => 'La cl? est utilis?e par une autre application.';

  @override
  String get sdrUsbDisconnected => 'La cl? a ?t? d?connect?e.';

  @override
  String get sdrOpenInSeparateWindow =>
      'Le SDR est ouvert dans une fen?tre s?par?e.';

  @override
  String get sdrFmChannels => 'Canaux FM';

  @override
  String get sdrFmNoChannels => 'Aucun canal FM enregistré.';

  @override
  String get sdrFmAdd => 'Ajouter un canal FM';

  @override
  String get sdrFmEdit => 'Modifier le canal FM';

  @override
  String get sdrFmSave => 'Enregistrer';

  @override
  String get sdrFmSaveError => 'Impossible d’enregistrer les canaux FM.';

  @override
  String get sdrFmEnabled => 'Activer le canal';

  @override
  String get sdrFmMonitor => 'Écouter la voix';

  @override
  String get sdrFmStopMonitor => 'Arrêter l’écoute de la voix';

  @override
  String get sdrFmNameRequired => 'Saisissez un nom de canal.';

  @override
  String get sdrFmReservedName =>
      'APRS est réservé et ne peut pas être utilisé comme nom de canal Comms.';

  @override
  String get sdrFmUsage => 'Utilisation';

  @override
  String get sdrFmNarrow => 'FM étroite';

  @override
  String get sdrFmWide => 'FM large';

  @override
  String get sdrFmAfsk1200 => 'Comms (AFSK 1200)';

  @override
  String get sdrFmPsk2400 => 'Comms (PSK 2400)';

  @override
  String get sdrFmOutOfRange => 'Hors de la plage de capture';

  @override
  String get sdrFmCapacity => 'Limite de canaux actifs atteinte';

  @override
  String get sdrFmSquelched => 'Bloqué par le squelch';

  @override
  String get sdrFmListening => 'À l’écoute';

  @override
  String get meshBlocked => 'Bloqués';

  @override
  String get meshBlockStation => 'Bloquer la station';

  @override
  String get meshUnblockStation => 'Débloquer la station';

  @override
  String get meshNoBlockedStations => 'Aucune station bloquée';

  @override
  String get meshUserShort => 'Utilisateur';

  @override
  String get meshReply => 'Répondre';

  @override
  String get meshReact => 'Réagir';

  @override
  String get meshReplyConversationChanged =>
      'La conversation a changé. Ouvrez le menu du message dans la conversation actuelle pour répondre.';

  @override
  String get meshHideChat => 'Masquer la discussion';

  @override
  String get meshHideChatPrompt =>
      'Masquer cette discussion de la liste ? Le contact et l\'historique des messages sont conservés. De nouveaux messages reçus la feront réapparaître.';

  @override
  String get meshRetries => 'Nouvelles tentatives';

  @override
  String get meshHeardRepeats => 'Retransmissions reçues';

  @override
  String get meshInvalidValue => 'Saisissez une valeur valide.';

  @override
  String get meshRadioTools => 'Outils radio';

  @override
  String get meshRouting => 'Routage';

  @override
  String get meshAutoRoute => 'Automatique (route apprise, puis diffusion)';

  @override
  String get meshFloodRoute => 'Diffusion';

  @override
  String get meshDirectRoute => 'Direct (aucun saut)';

  @override
  String get meshManualRoute => 'Chemin manuel';

  @override
  String get meshPathHex => 'Empreintes des sauts (hex)';

  @override
  String get meshHashWidth => 'Octets par saut';

  @override
  String get meshRouteHistory => 'Chemins récents';

  @override
  String get meshStats => 'Statistiques';

  @override
  String get meshTelemetry => 'Télémétrie';

  @override
  String get meshPackets => 'Paquets';

  @override
  String get meshPacketCapture => 'Capturer les paquets reçus';

  @override
  String get meshPacketCaptureHelp =>
      'Conserve jusqu\'à 100 paquets reçus tant que cette boîte de dialogue est ouverte. Les données peuvent contenir des noms ou des positions. Elles ne sont ni enregistrées sur disque ni déchiffrées.';

  @override
  String get meshRadioChangeWarning =>
      'Les changements s\'appliquent immédiatement et peuvent déconnecter les autres nœuds. Utilisez les fréquences et puissances autorisées dans votre région. Si une commande échoue, les changements précédents peuvent déjà être appliqués ; actualisez avant de réessayer.';

  @override
  String get meshRadioReboot => 'Redémarrer la radio';

  @override
  String get meshSyncClock => 'Synchroniser l\'horloge';

  @override
  String get meshAllowNone => 'Personne';

  @override
  String get meshAllowContacts => 'Permissions par contact';

  @override
  String get meshAllowAll => 'Tout le monde';

  @override
  String get meshLocationAdvert => 'Inclure la position dans les annonces';

  @override
  String get meshAutoAdd => 'Ajouter automatiquement les nœuds découverts';

  @override
  String get meshOverwrite => 'Remplacer le plus ancien si plein';

  @override
  String get meshPathToolsHelp =>
      'Automatique conserve les routes apprises et le dernier essai en diffusion. Les choix explicites s\'appliquent à chaque essai. Les chemins manuels utilisent des empreintes complètes de 1–3 octets par saut ; les préfixes ambigus ne confirment pas l\'identité d\'un nœud.';

  @override
  String get meshNoiseFloor => 'Bruit de fond (dBm)';

  @override
  String get meshTxAirtime => 'Temps d\'émission (s)';

  @override
  String get meshRxAirtime => 'Temps de réception (s)';

  @override
  String get meshUptime => 'Durée de fonctionnement (s)';

  @override
  String get meshBase => 'Base';

  @override
  String get meshEnvironment => 'Environnement';

  @override
  String get meshStorage => 'Stockage';

  @override
  String get meshManage => 'Contacts et canaux';

  @override
  String get meshDiscovery => 'Découverte';

  @override
  String get meshScanNearby => 'Rechercher à proximité';

  @override
  String get meshSavedContacts => 'Contacts de la radio';

  @override
  String get meshSaveToRadio => 'Enregistrer sur la radio';

  @override
  String get meshCopyLink => 'Copier le lien';

  @override
  String get meshShowChannelQr => 'Afficher le code QR';

  @override
  String get meshChannelActions => 'Actions du canal';

  @override
  String get meshContactActions => 'Actions du contact';

  @override
  String get meshChannelQrWarning =>
      'Toute personne qui possède ce code peut lire et envoyer des messages sur le canal.';

  @override
  String get meshBroadcastContact => 'Diffuser le contact';

  @override
  String get meshImportLink => 'Importer un lien';

  @override
  String get meshLink => 'Lien MeshCore';

  @override
  String get meshHistorySearch => 'Rechercher dans l\'historique';

  @override
  String get meshLoadOlder => 'Charger les anciens';

  @override
  String get meshSearchHint =>
      'Rechercher le texte du message ou l\'expéditeur';

  @override
  String get meshNoResults => 'Aucun message correspondant';

  @override
  String get meshWrongRadio =>
      'Ce message appartient à une autre radio compagnon.';

  @override
  String get meshRemoveRadioContactPrompt =>
      'Supprimer ce contact de la radio actuelle ? Le carnet d\'adresses partagé et l\'historique des messages sont conservés. Cette radio ne rajoutera pas automatiquement le contact.';

  @override
  String meshUnreadCount(int count) {
    return '$count non lus';
  }

  @override
  String get sstvReportTitle => 'Rapport de signal SSTV';

  @override
  String get sstvReportCompletion => 'Lignes décodées';

  @override
  String get sstvReportComplete => 'Complet';

  @override
  String get sstvReportPartial => 'Partiel';

  @override
  String get sstvReportAudioDuration => 'Audio mesuré';

  @override
  String get sstvReportSampleRate => 'Fréquence d\'échantillonnage';

  @override
  String get sstvReportRms => 'Niveau audio RMS';

  @override
  String get sstvReportPeak => 'Niveau audio de crête';

  @override
  String get sstvReportClipping => 'Échantillons à pleine échelle';

  @override
  String get sstvReportSyncCount => 'Impulsions de synchronisation acceptées';

  @override
  String get sstvReportOffset => 'Écart moyen de fréquence de synchronisation';

  @override
  String get sstvReportTiming =>
      'Erreur RMS de temporisation de synchronisation';

  @override
  String get sstvReportSilence => 'Silence (-inf dBFS)';

  @override
  String get settingsAprsIsBulletins => 'Recevoir les bulletins et annonces';

  @override
  String get aprsAllBulletins => 'Tous les bulletins';

  @override
  String get aprsBulletins => 'Bulletins';

  @override
  String get aprsBulletinCleared => 'Bulletin effacé';

  @override
  String get aprsBulletinReadOnly => 'Avis diffusés - lecture seule';

  @override
  String get aprsPostBulletinMenu => 'Publier un bulletin...';

  @override
  String get aprsPostBulletinTitle => 'Publier un bulletin APRS';

  @override
  String get aprsPostBulletin => 'Publier';

  @override
  String get aprsBulletinType => 'Type';

  @override
  String get aprsBulletinTypeGeneral => 'Bulletin général';

  @override
  String get aprsBulletinTypeGroup => 'Bulletin de groupe';

  @override
  String get aprsBulletinTypeAnnouncement => 'Annonce';

  @override
  String get aprsBulletinLine => 'Ligne';

  @override
  String get aprsBulletinGroup => 'Groupe';

  @override
  String get aprsBulletinText => 'Texte';

  @override
  String get aprsClearBulletinMenu => 'Effacer un bulletin...';

  @override
  String get aprsClearBulletinTitle => 'Effacer un bulletin APRS';

  @override
  String get aprsClearBulletinHelp =>
      'Envoie un bulletin vide pour effacer la ligne sélectionnée sur les stations réceptrices.';

  @override
  String aprsBulletinBytes(int count) {
    return '$count/67 octets';
  }

  @override
  String get aprsBulletinSendVia => 'Envoyer via';

  @override
  String aprsBulletinAddress(String address) {
    return 'Envoyé à $address depuis votre indicatif';
  }

  @override
  String get aprsBulletinHelp =>
      'Les bulletins sont diffusés une fois et ne sont pas acquittés. Republier la même ligne la remplace.';

  @override
  String get aprsBulletinTooLong =>
      'Le texte du bulletin ne peut pas dépasser 67 octets.';

  @override
  String get otaSendBeacon => 'Envoyer une balise';

  @override
  String get aprsWinlinkCommands => 'Commandes APRSLink';

  @override
  String get aprsJokeCommands => 'Commandes JOKE';

  @override
  String get aprsWinlinkListMail => 'Lister les messages en attente';

  @override
  String get aprsWinlinkReadMail => 'Lire un message';

  @override
  String get aprsWinlinkGateways => 'Trouver 3 passerelles proches';

  @override
  String get aprsWinlinkAliases => 'Lister les alias de courriel';

  @override
  String get aprsWinlinkHelp => 'Aide';

  @override
  String get aprsWinlinkInfo => 'Informations du service';

  @override
  String get aprsWinlinkLogoff => 'Se déconnecter';

  @override
  String get aprsWinlinkMessageNumber =>
      'Numéro du message dans la dernière liste L';

  @override
  String get aprsWinlinkReplaceDraft =>
      'Cela remplace votre brouillon actuel. Vérifiez la commande, puis appuyez sur Envoyer ; rien n\'est envoyé automatiquement.';

  @override
  String get aprsWinlinkPrepareResponse => 'Préparer la réponse de connexion';

  @override
  String get aprsWinlinkPasswordRequired =>
      'Définissez d\'abord votre mot de passe Winlink dans les paramètres. Dans le navigateur hébergé, préparez cette réponse dans l\'application hôte ; son mot de passe n\'est jamais partagé avec le navigateur.';

  @override
  String get aprsWinlinkInvalidPassword =>
      'Le mot de passe Winlink enregistré est trop court pour ce défi ou contient un caractère demandé qui ne peut pas être envoyé par APRS. Vérifiez votre mot de passe dans les paramètres.';

  @override
  String get otaCommands => 'Commandes OTA';

  @override
  String otaGridCenterTitle(String grid) {
    return '$grid - centre du locator (approximatif)';
  }

  @override
  String otaInfoQsos(int count) {
    return 'QSO confirmés : $count';
  }

  @override
  String otaInfoWaiting(int count) {
    return 'En attente de QSL : $count';
  }

  @override
  String otaInfoPoints(int count) {
    return 'Points obtenus : $count';
  }

  @override
  String get otaStartPosition =>
      'Position au début de l\'opération (pas en direct)';

  @override
  String get otaNoPosition => 'Aucune position signalée';

  @override
  String get otaTitle => 'APRS OTA';

  @override
  String get otaCollapse => 'Réduire les outils OTA';

  @override
  String get otaExpand => 'Développer les outils OTA';

  @override
  String get otaCheckSetup => 'Vérifier la configuration';

  @override
  String get otaFindOps => 'Rechercher des activations';

  @override
  String get otaHost => 'Démarrer une activation';

  @override
  String get otaChase => 'Rechercher un contact';

  @override
  String get otaDetails => 'Détails';

  @override
  String get otaBeaconSettings => 'Paramètres de la balise';

  @override
  String get otaHandbook => 'Manuel';

  @override
  String get otaMyActivity => 'Mon activité';

  @override
  String get otaEndOp => 'Terminer l\'activation';

  @override
  String get otaViewOp => 'Voir l\'activation';

  @override
  String get otaOnAir => 'Activations signalées par radio';

  @override
  String get otaGuide =>
      'Les commandes restent dans ce fil OTA. CHASE nécessite un rapport de position ; le QSL de l\'activateur termine le contact. Un ACK APRS confirme la livraison, pas un QSO. Les requêtes sont manuelles et partagent les limites de fréquence du bot.';

  @override
  String get otaPositionHelp =>
      'Envoyez un rapport de position APRS natif dans les 5 minutes, avec le même indicatif et le même SSID. Un locator saisi ne compte pas. Pour activer, la commande et la balise doivent toutes deux atteindre OTA par radio. Vérifiez séparément le chemin de la balise ; votre position sera publique.';

  @override
  String otaWaitingPosition(String station) {
    return 'En attente de la position de $station (délai de 5 minutes ; livraison potentiellement retardée)';
  }

  @override
  String otaWaitingQsl(String station) {
    return 'Recherche de contact avec $station : en attente du QSL de l\'activateur';
  }

  @override
  String otaPendingQsl(String station) {
    return 'Relayé depuis $station : en attente de votre QSL';
  }

  @override
  String otaConfirmed(String station) {
    return 'QSO confirmé par $station';
  }

  @override
  String otaHosting(String station) {
    return 'Activation : $station';
  }

  @override
  String otaNotHosting(String station) {
    return '$station n\'a aucune activation en cours';
  }

  @override
  String otaMinutes(int minutes) {
    return 'Il reste environ $minutes min';
  }

  @override
  String otaTimer(int minutes, int cap) {
    return 'OTA indique $minutes min restantes, $cap min avant la limite de 2 heures';
  }

  @override
  String otaStats(int qsos, int waiting, int points) {
    return '$qsos QSOs, $waiting en attente de QSL, $points points';
  }

  @override
  String otaPages(int received, int pages, int shown, int total) {
    return '$received/$pages pages reçues ; $shown/$total stations affichées';
  }

  @override
  String get otaNoneReported => 'Aucune station signalée dans cette réponse';

  @override
  String get otaUncertain =>
      'Pages de réponse contradictoires. Actualisez avant d\'utiliser cette liste.';

  @override
  String get otaStale => 'L\'état peut être périmé ; demandez une mise à jour';

  @override
  String get otaOpenFailed => 'Impossible d\'ouvrir le site web APRS OTA.';

  @override
  String get otaPrepareCommand => 'Préparer une commande OTA';

  @override
  String get otaCommand => 'Message à OTA';

  @override
  String get otaCommandHelp =>
      'Modifiez la commande ou ajoutez une salutation. Utiliser la commande la place dans l\'éditeur ; appuyez sur Envoyer lorsque vous êtes prêt.';

  @override
  String get otaUseCommand => 'Utiliser la commande';

  @override
  String get otaReplaceDraft =>
      'Cette commande remplacera votre brouillon actuel.';

  @override
  String get otaBlastWarning =>
      'BLAST envoie de nombreux messages sur un canal radio partagé. Ajoutez votre texte et utilisez-le avec parcimonie.';

  @override
  String get otaDoneWarning =>
      'Pendant une activation, chaque DONE termine votre propre activation, même si vous ajoutez l\'indicatif d\'un autre activateur. Le message de clôture est enregistré, pas envoyé aux chasseurs.';

  @override
  String get otaRfRequired =>
      'HOST et le QSL de l\'activateur passent uniquement par radio. Une radio APRS connectée et disponible est requise ; aucune solution de repli par internet. Le routage de la balise est indépendant.';

  @override
  String get otaUnavailable =>
      'La transmission OTA est indisponible. Vérifiez votre indicatif, la radio, l\'autorisation d\'émettre et la liaison sélectionnée.';

  @override
  String get otaSingleMessage =>
      'Les commandes OTA doivent tenir dans un seul message APRS. Raccourcissez le texte ; les commandes ne peuvent pas être découpées.';

  @override
  String otaCooldown(int seconds) {
    return 'Délai entre requêtes/commandes OTA : attendez environ $seconds secondes. D\'autres clients peuvent aussi utiliser votre quota du bot.';
  }

  @override
  String get mapWeatherRadar => 'Radar météo (États-Unis)';

  @override
  String get mapLayers => 'Calques';

  @override
  String get mapLayerTracks => 'Traces APRS';

  @override
  String get mapLayerAirplanes => 'Avions';

  @override
  String get mapLayerAprsIs => 'APRS-IS';

  @override
  String get mapLayerAprsRf => 'APRS-RF';

  @override
  String get mapLayerWinlinkGateways => 'Passerelles Winlink';

  @override
  String get mapLayerMeshCore => 'Stations MeshCore';

  @override
  String get mapWeatherRadarLoading => 'Chargement du radar...';

  @override
  String get mapWeatherRadarOffline => 'Radar masqué en mode hors ligne';

  @override
  String get mapWeatherRadarPaused => 'Radar en pause';

  @override
  String get mapWeatherRadarUnavailable =>
      'Radar indisponible ; nouvelle tentative toutes les 5 minutes';

  @override
  String get mapWeatherRadarStale =>
      'Radar datant de 15 minutes ou plus ; masqué';

  @override
  String get mapWeatherRadarTilesUnavailable =>
      'Certaines tuiles radar sont indisponibles';

  @override
  String get mapWeatherRadarRefreshFailed =>
      'Échec de l\'actualisation ; radar précédent affiché';

  @override
  String mapWeatherRadarTime(String time) {
    return 'Observation : $time UTC';
  }

  @override
  String get mapWeatherRadarOpacity => 'Opacité';

  @override
  String get mapWeatherRadarLegend =>
      'Légende de réflectivité de base NEXRAD en dBZ';

  @override
  String get commsTransferFile => 'Transférer un fichier...';

  @override
  String get fileTransferChoose => 'Choisir un fichier';

  @override
  String get fileTransferCallsign => 'Indicatif de destination (SSID inclus)';

  @override
  String get fileTransferTransmit => 'Émettre';

  @override
  String get fileTransferAccept => 'Accepter';

  @override
  String get fileTransferReject => 'Refuser';

  @override
  String get fileTransferResume => 'Reprendre';

  @override
  String get fileTransferSave => 'Enregistrer le fichier...';

  @override
  String get fileTransferWarning =>
      'Utilise PACSAT sur AX.25. Convenez d\'abord d\'une fréquence dédiée aux paquets avec l\'autre station. Ne transférez pas de fichiers sur le canal APRS partagé. Taille maximale du fichier : 64 Kio.';

  @override
  String get fileTransferQueued => 'En file d\'attente';

  @override
  String get fileTransferOutgoingOffer => 'En attente d\'acceptation';

  @override
  String get fileTransferIncomingOffer => 'Proposition de fichier';

  @override
  String get fileTransferReceiving => 'Réception en cours';

  @override
  String get fileTransferSending => 'Émission en cours';

  @override
  String get fileTransferVerifying => 'Vérification et enregistrement';

  @override
  String get fileTransferCompleted => 'Terminé';

  @override
  String get fileTransferRejected => 'Refusé';

  @override
  String get fileTransferCanceled => 'Annulé';

  @override
  String get fileTransferCancelNote =>
      'Un paquet déjà transmis à la radio peut encore être émis.';

  @override
  String get fileTransferNoResponse => 'Aucune réponse';

  @override
  String get fileTransferPaused => 'En pause';

  @override
  String get fileTransferExpired => 'Proposition expirée';

  @override
  String get fileTransferFailed => 'Échec';

  @override
  String fileTransferSize(int original, int sent) {
    return '$original octets d\'origine / $sent octets par radio';
  }

  @override
  String fileTransferProgress(int done, int total) {
    return '$done / $total octets confirmés';
  }

  @override
  String fileTransferError(String detail) {
    return 'Transfert de fichier : $detail';
  }

  @override
  String get fileTransferTooLarge => 'Le fichier dépasse 64 Kio';

  @override
  String get fileTransferUnconfirmed =>
      'Aucune confirmation de mise en file. Vérifiez le chat avant d\'émettre à nouveau.';

  @override
  String fileTransferSelectedFile(String name, int size) {
    return '$name ($size octets)';
  }

  @override
  String get aprsOutbox => 'Boîte d\'envoi APRS';

  @override
  String get aprsLinkAutomatic => 'Automatique';

  @override
  String get aprsLinkRfOnly => 'RF uniquement';

  @override
  String get aprsLinkInternetOnly => 'Internet uniquement';

  @override
  String get aprsLinkBoth => 'RF + internet';

  @override
  String get aprsObservations => 'Observations de réception';

  @override
  String get aprsObservationsHelp =>
      'Les 1 000 dernières observations des décodeurs. L\'historique ne prouve jamais une joignabilité RF actuelle.';

  @override
  String get aprsObservationDirect => 'RF directe';

  @override
  String get aprsObservationDigipeated => 'RF répétée';

  @override
  String get aprsObservationThirdParty => 'Paquet tiers';

  @override
  String get aprsObservationLoopback => 'Bouclage';

  @override
  String get aprsObservationInvalid => 'APRS invalide';

  @override
  String get aprsObservationLive => 'En direct';

  @override
  String get aprsObservationHistory => 'Historique';

  @override
  String get aprsObservationPending => 'Pas encore archivé';

  @override
  String get aprsObservationSameDecoder => 'Décodage répété sur ce lien';

  @override
  String get aprsObservationOtherDecoder => 'Autre décodeur sur ce lien';

  @override
  String aprsObservationStorageError(String detail) {
    return 'Erreur d\'archivage des observations : $detail';
  }

  @override
  String get aprsQueueUnconfirmed =>
      'Aucune confirmation reçue. Le brouillon est conservé ; vérifiez la boîte d\'envoi avant de renvoyer.';

  @override
  String get aprsOutboxEmpty => 'Aucun message APRS sortant';

  @override
  String get aprsDeliveryQueued => 'En attente';

  @override
  String get aprsDeliverySent => 'Transmis au transport';

  @override
  String get aprsDeliveryDigipeated => 'Reçu via un répéteur numérique';

  @override
  String get aprsDeliveryDelivered => 'Accusé de réception reçu';

  @override
  String get aprsDeliveryRejected => 'Rejeté';

  @override
  String get aprsDeliveryFailed => 'Sans accusé de réception';

  @override
  String get aprsDeliveryPaused => 'En pause';

  @override
  String get aprsDeliveryStopped => 'Arrêté';

  @override
  String get aprsRetryResume => 'Réessayer / reprendre';

  @override
  String get aprsStopRetries => 'Arrêter les tentatives';

  @override
  String get aprsStopNote =>
      'La remise au transport ne prouve pas la livraison. L\'arrêt empêche les nouvelles tentatives ; une copie déjà remise peut encore être transmise.';

  @override
  String get aprsRetrySettings =>
      'Tentatives par défaut pour les nouveaux messages';

  @override
  String get aprsRetryAttempts => 'Nombre total de tentatives';

  @override
  String get aprsRetrySeconds => 'Délai de base (secondes)';

  @override
  String get aprsEmptyMessage => 'Saisissez un message APRS.';

  @override
  String get aprsControlChars =>
      'Les messages APRS ne peuvent pas contenir de caractères de contrôle comme des sauts de ligne ou des tabulations.';

  @override
  String get aprsReservedText =>
      'Le texte APRS ne peut pas contenir d\'accolades, de barre verticale ou de tilde.';

  @override
  String get aprsTooLong => 'Le message APRS dépasse la limite de 20 parties.';

  @override
  String get aprsInvalidAddress =>
      'Indicatif, destination ou chemin APRS invalide.';

  @override
  String aprsSendFailed(String detail) {
    return 'Échec de la demande APRS : $detail';
  }

  @override
  String get tipsTitle => 'Conseils';

  @override
  String get tipsShowOnStart => 'Afficher au démarrage';

  @override
  String get tipsPrevious => 'Précédent';

  @override
  String get tipsNext => 'Suivant';

  @override
  String get tipsDone => 'Terminé';

  @override
  String get tipsTodo => 'À faire';

  @override
  String tipsOpenSettings(String tab) {
    return 'Ouvrir Paramètres / $tab';
  }

  @override
  String tipsOpenFeature(String feature) {
    return 'Ouvrir $feature';
  }

  @override
  String tipsPosition(int current) {
    return 'Conseil n° $current';
  }

  @override
  String get tipsLicenseTitle =>
      'Débloquer les fonctions d\'émission de HTCommander';

  @override
  String get tipsLicenseBody =>
      'Si vous possédez une licence radioamateur, saisissez votre indicatif et choisissez un identifiant de station de 0 à 15 dans Paramètres / Licence. Cochez « Autoriser cette application à émettre » et enregistrez. Cela débloque la messagerie, le courrier Winlink, le terminal, le BBS et d\'autres fonctions d\'émission. N\'activez l\'émission que si votre licence le permet.';

  @override
  String get tipsWinlinkTitle => 'Configurer le courrier Winlink';

  @override
  String get tipsWinlinkBody =>
      'Créez un compte sur Winlink.org pour votre indicatif, puis saisissez le mot de passe de votre compte Winlink dans Paramètres / Winlink et enregistrez. Une fois votre indicatif et l\'autorisation d\'émettre configurés, l\'onglet Courrier devient disponible. Votre mot de passe Winlink est différent de votre code d\'accès APRS-IS.';

  @override
  String get tipsAprsIsTitle => 'Se connecter à APRS par Internet';

  @override
  String get tipsAprsIsBody =>
      'Dans Paramètres / APRS, activez APRS-IS, choisissez une région de serveur et saisissez le code d\'accès APRS-IS correspondant à votre indicatif autorisé. Choisissez un rayon de réception et enregistrez. APRS-IS permet de suivre les stations proches et d\'échanger des messages APRS par Internet sans passerelle radio locale.';

  @override
  String get tipsPushTitle => 'Recevoir des notifications push APRS';

  @override
  String get tipsPushBody =>
      'Sur Android ou iOS, activez d\'abord APRS-IS avec un code d\'accès valide. Activez ensuite les notifications APRS dans le cloud dans Paramètres / APRS et autorisez les notifications lorsque cela vous est demandé. Les messages adressés à votre station peuvent alors vous avertir même lorsque l\'application est en arrière-plan. Cette option n\'est pas disponible sur ordinateur ni sur le Web.';

  @override
  String get tipsSatelliteTitle => 'Découvrir le mode satellite';

  @override
  String get tipsSatelliteBody =>
      'Activez la prise en charge des satellites dans Paramètres / Application pour afficher l\'onglet Satellite. Définissez votre position dans Paramètres / Licence ou utilisez le GPS afin que les prévisions de passages correspondent à votre station. Ouvrez Satellite pour découvrir les prochains passages et les fonctions de suivi radio prises en charge.';

  @override
  String get tipsFccTitle =>
      'Rechercher des indicatifs radioamateurs américains hors ligne';

  @override
  String get tipsFccBody =>
      'Ouvrez Recherche d\'indicatif dans le menu Aide et téléchargez la base d\'indicatifs de la FCC. Vous pourrez alors rechercher des opérateurs radioamateurs américains sans connexion Internet. Gardez la base à jour pour tenir compte des changements récents de licences. Les bases hors ligne peuvent être téléchargées dans les applications natives, mais pas dans les navigateurs Web.';

  @override
  String get tipsGatewaysTitle => 'Trouver des passerelles Winlink hors ligne';

  @override
  String get tipsGatewaysBody =>
      'Dans Paramètres / Winlink, téléchargez l\'annuaire hors ligne des passerelles Winlink avant de partir sans accès à Internet. Dans Carte, activez « Afficher les passerelles Winlink » pour trouver les passerelles proches et leurs fréquences. Sélectionnez une passerelle compatible pour synchroniser le courrier. Les téléchargements nécessitent Internet et ne sont pas disponibles sur le Web.';

  @override
  String get tipsSpeechTitle => 'Convertir la parole reçue en texte';

  @override
  String get tipsSpeechBody =>
      'Sur les plateformes avec prise en charge audio, ouvrez Paramètres / Communications pour configurer la reconnaissance vocale. Sur ordinateur, choisissez et téléchargez un modèle de reconnaissance, puis sélectionnez sa langue. Android utilise la reconnaissance locale de l\'appareil. Dans Communications, activez la reconnaissance vocale et recevez de l\'audio radio pour voir les transcriptions. La disponibilité dépend de votre appareil ; cette fonction n\'est pas prise en charge sur le Web ni sur iOS.';

  @override
  String get tipsFirstMailTitle => 'Envoyer votre premier courriel Winlink';

  @override
  String get tipsFirstMailBody =>
      'Après avoir configuré votre compte Winlink, ouvrez Courrier et rédigez un court courriel de test. Placez-le dans la file d\'envoi, puis synchronisez avec une passerelle Winlink compatible. Vous pouvez aussi sélectionner une passerelle sur la Carte et lancer la synchronisation du courrier. Limitez la taille des messages et des pièces jointes pour accélérer les transferts radio.';

  @override
  String get tipsWeatherTitle => 'Obtenir un bulletin météo par APRS';

  @override
  String get tipsWeatherBody =>
      'Une fois votre indicatif et l\'autorisation d\'émettre configurés, ouvrez le menu de l\'onglet APRS et choisissez « Demander un bulletin météo ». Sélectionnez une position, une heure et un type de bulletin, puis envoyez la demande à WxBot. Un chemin APRS vers le service est nécessaire, via APRS-IS ou une passerelle radio ; les réponses apparaissent sous forme de messages APRS.';

  @override
  String get tipsSmsTitle => 'Envoyer un SMS par APRS';

  @override
  String get tipsSmsBody =>
      'Ouvrez le menu de l\'onglet APRS et choisissez APRS SMS. Saisissez un numéro de téléphone pris en charge et un court message. Le destinataire doit d\'abord accepter le service de la passerelle via le lien du dialogue SMS. Un chemin APRS vers le service est nécessaire. Les pays et formats de numéros pris en charge sont expliqués dans le dialogue.';

  @override
  String get tipsLocationTitle => 'Définir la position de votre station';

  @override
  String get tipsLocationBody =>
      'Dans Paramètres / Licence, choisissez une position manuelle ou une source GPS disponible. Une position correcte améliore les cartes APRS, la recherche de passerelles proches et les prévisions de passages de satellites. Mettez à jour votre position manuelle lorsque vous vous déplacez.';

  @override
  String get tipsContactsTitle =>
      'Enregistrer les stations utiles dans Contacts';

  @override
  String get tipsContactsBody =>
      'Utilisez Contacts pour enregistrer les stations auxquelles vous envoyez souvent des messages ou vous connectez. Ajoutez des stations APRS utiles, des passerelles Winlink et des stations packet radio pour les retrouver rapidement sans ressaisir leurs indicatifs.';

  @override
  String get tipsPacketsTitle => 'Voir ce qui se passe sur les ondes';

  @override
  String get tipsPacketsBody =>
      'Ouvrez Paquets pour examiner le trafic de paquets reçu et les données décodées. Cela aide à apprendre APRS ou à diagnostiquer une connexion radio. L\'écoute en réception seule ne nécessite pas d\'activer l\'émission.';

  @override
  String get commsOriginalSpeech => 'Reconnaissance vocale originale';

  @override
  String commsSpeechDiagnostics(int queueMs, int decodeMs) {
    return 'Parole en texte : audio en attente $queueMs ms ; dernier décodage $decodeMs ms';
  }

  @override
  String get settingsCustomMapEnabled =>
      'Utiliser une source de carte personnalisée';

  @override
  String get settingsCustomMapUrl => 'URL des tuiles de carte';

  @override
  String get settingsCustomMapAttribution => 'Attribution (facultative)';

  @override
  String get settingsCustomMapHelp =>
      'Utilisez une URL de tuiles raster XYZ en Web Mercator (PNG, JPEG ou WebP). Respectez les conditions d’utilisation et d’attribution du fournisseur ; ne téléchargez des cartes hors ligne que si cela est autorisé. Sur le Web, le serveur doit autoriser CORS et les pages HTTPS exigent des tuiles HTTPS. Les tuiles personnalisées conservent leurs couleurs en mode sombre.';

  @override
  String get settingsCustomMapInvalid =>
      'Saisissez une URL raster XYZ HTTP/HTTPS valide contenant les trois paramètres de coordonnées de l’exemple. Les pages HTTPS exigent des tuiles HTTPS.';

  @override
  String get mapDownloadFailed =>
      'Échec du téléchargement de la carte. Certaines tuiles peuvent manquer du cache ; consultez l’onglet Débogage et réessayez.';

  @override
  String get appTitle => 'Handi-Talkie Commander';

  @override
  String get menuFile => 'Fichier';

  @override
  String get menuConnect => 'Connexion...';

  @override
  String get menuDisconnect => 'Déconnexion';

  @override
  String get menuSettings => 'Paramètres...';

  @override
  String get menuExit => 'Quitter';

  @override
  String get menuRadios => 'Radios';

  @override
  String get menuDualWatch => 'Double veille';

  @override
  String get menuScan => 'Balayage';

  @override
  String get menuRegions => 'Régions';

  @override
  String get menuFmRadio => 'Radio FM...';

  @override
  String get menuExportChannels => 'Exporter les canaux...';

  @override
  String get menuImportChannels => 'Importer les canaux...';

  @override
  String get menuMacRadio => 'Radio';

  @override
  String get menuMacDisplay => 'Affichage';

  @override
  String get fmRadioTitle => 'Radio FM';

  @override
  String fmRadioMhz(String value) {
    return '${value}MHz';
  }

  @override
  String get fmRadioOff => 'Éteint';

  @override
  String get fmRadioPowerTooltip => 'Activer ou désactiver la radio FM';

  @override
  String get radioPowerTooltip => 'Allumer ou éteindre la radio';

  @override
  String get radioPoweredOff => 'La radio est éteinte';

  @override
  String get fmRadioSeekDownTooltip => 'Rechercher vers le bas';

  @override
  String get fmRadioStepDownTooltip => 'Diminuer la fréquence';

  @override
  String get fmRadioStopTooltip => 'Éteindre';

  @override
  String get fmRadioStepUpTooltip => 'Augmenter la fréquence';

  @override
  String get fmRadioSeekUpTooltip => 'Rechercher vers le haut';

  @override
  String get fmRadioStationsHeader => 'Stations préférées';

  @override
  String get fmRadioAddStationTooltip => 'Ajouter la fréquence actuelle';

  @override
  String get fmRadioNoStations => 'Aucune station préférée';

  @override
  String get fmRadioStationNameLabel => 'Nom de la station';

  @override
  String get fmRadioRenameTitle => 'Nom de la station';

  @override
  String get fmRadioDeleteTitle => 'Supprimer la station';

  @override
  String fmRadioDeleteMessage(String name) {
    return 'Retirer « $name » de vos stations préférées ?';
  }

  @override
  String get commonClose => 'Fermer';

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonOk => 'OK';

  @override
  String get stationConnectErrorTitle => 'Connexion impossible';

  @override
  String get stationConnectErrorEdit => 'Modifier le contact';

  @override
  String stationConnectErrorRegion(String region) {
    return 'La région « $region » configurée pour ce contact est introuvable sur la radio. Voulez-vous modifier le contact ?';
  }

  @override
  String stationConnectErrorChannel(String channel) {
    return 'Le canal « $channel » configuré pour ce contact est introuvable sur la radio. Voulez-vous modifier le contact ?';
  }

  @override
  String get stationConnectErrorNoChannel =>
      'Aucun canal n\'est configuré pour ce contact. Voulez-vous modifier le contact ?';

  @override
  String get aboutCheckForUpdates => 'Rechercher des mises à jour';

  @override
  String aboutVersionAuthor(String version) {
    return 'Version $version\nYlian Saint-Hilaire, KK7VZT\nLogiciel libre, licence Apache 2.0';
  }

  @override
  String get settingsLanguage => 'Langue';

  @override
  String get settingsLanguageHint =>
      'Choisissez la langue utilisée par l\'application. « Langue du système » suit la langue de votre appareil.';

  @override
  String get settingsThemeMode => 'Thème';

  @override
  String get settingsThemeModeHint =>
      'Choisissez l\'apparence claire ou sombre. « Par défaut du système » suit le réglage de votre appareil.';

  @override
  String get settingsThemeModeSystem => 'Par défaut du système';

  @override
  String get settingsThemeModeLight => 'Clair';

  @override
  String get settingsThemeModeDark => 'Sombre';

  @override
  String get languageSystem => 'Langue du système';

  @override
  String get languageEnglish => 'Anglais';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageSpanish => 'Espagnol';

  @override
  String get languageChinese => 'Chinois';

  @override
  String get languageJapanese => 'Japonais';

  @override
  String get languageHindi => 'Hindi';

  @override
  String get languageGerman => 'Allemand';

  @override
  String get languagePolish => 'Polonais';

  @override
  String get languageItalian => 'Italien';

  @override
  String get menuAudio => 'Audio';

  @override
  String get menuAudioEnabled => 'Audio activé';

  @override
  String get menuSoftwareModem => 'Modem logiciel';

  @override
  String get menuModemDisabled => 'Désactivé';

  @override
  String get menuAprsModem => 'Modem APRS';

  @override
  String get menuView => 'Affichage';

  @override
  String get menuRadio => 'Radio';

  @override
  String get menuTabs => 'Onglets';

  @override
  String get menuTabNames => 'Noms des onglets';

  @override
  String get menuTabsOnRight => 'Onglets à droite';

  @override
  String get menuAllChannels => 'Tous les canaux';

  @override
  String get menuChannelFrequency => 'Fréquence du canal';

  @override
  String get menuStatusBar => 'Barre d\'état';

  @override
  String get menuHelp => 'Aide';

  @override
  String get menuRadioInformation => 'Informations sur la radio...';

  @override
  String get menuRadioBackup => 'Sauvegarder la radio...';

  @override
  String get menuRadioRestore => 'Restaurer la radio...';

  @override
  String get radioBackupUnavailable =>
      'Connectez une radio déverrouillée dont les canaux sont chargés avant de créer ou de restaurer une sauvegarde.';

  @override
  String get radioBackupIncomplete =>
      'La sauvegarde ne contient pas tous les canaux ou paramètres radio.';

  @override
  String get radioBackupInvalid =>
      'Le fichier sélectionné n\'est pas une sauvegarde HTCommander valide.';

  @override
  String get radioBackupIncompatible =>
      'Cette sauvegarde ne correspond pas au modèle de la radio connectée ni à sa structure de canaux ou de paramètres.';

  @override
  String get radioBackupSaved => 'Sauvegarde radio enregistrée.';

  @override
  String get radioBackupDownloadStarted =>
      'Le téléchargement de la sauvegarde radio a commencé.';

  @override
  String get radioBackupSaveFailed =>
      'Impossible d\'enregistrer la sauvegarde radio.';

  @override
  String get radioBackupOpenFailed =>
      'Impossible d\'ouvrir le fichier de sauvegarde radio.';

  @override
  String radioRestoreConfirm(String radioName) {
    return 'Restaurer cette sauvegarde sur $radioName ? Tous les canaux et paramètres radio inclus seront remplacés. Cette opération est irréversible. Les jumelages Bluetooth ne seront pas modifiés.';
  }

  @override
  String get radioRestoreAction => 'Restaurer la sauvegarde';

  @override
  String get radioRestoreInterrupted =>
      'La restauration de la radio n\'a pas abouti. Certains canaux ont peut-être déjà été modifiés.';

  @override
  String get radioRestoreSent =>
      'Les commandes de restauration ont été envoyées. Vérifiez les canaux et les paramètres de la radio avant de l\'utiliser.';

  @override
  String get radioRegionTransferFailed =>
      'Délai d\'attente dépassé lors du chargement des canaux de la radio.';

  @override
  String get menuGpsInformation => 'Informations GPS...';

  @override
  String get menuCheckForUpdatesEllipsis => 'Rechercher des mises à jour...';

  @override
  String get menuCheckForUpdates => 'Rechercher des mises à jour';

  @override
  String get menuAbout => 'À propos...';

  @override
  String get tabComms => 'Communications';

  @override
  String get tabAudio => 'Audio';

  @override
  String get tabAprs => 'APRS';

  @override
  String get tabMap => 'Carte';

  @override
  String get tabMail => 'Courrier';

  @override
  String get tabTerminal => 'Terminal';

  @override
  String get tabContacts => 'Contacts';

  @override
  String get tabBbs => 'BBS';

  @override
  String get tabTorrent => 'Torrent';

  @override
  String get tabPackets => 'Paquets';

  @override
  String get tabDebug => 'Débogage';

  @override
  String get tabRadio => 'Radio';

  @override
  String get stateDisconnected => 'Déconnecté';

  @override
  String get stateConnecting => 'Connexion...';

  @override
  String get stateConnected => 'Connecté';

  @override
  String get stateUnableToConnect => 'Connexion impossible';

  @override
  String get radioCannotConnectTitle => 'Impossible de se connecter à la radio';

  @override
  String get radioCannotConnectBody =>
      'Rapprochez la radio et réessayez. Vérifiez également qu\'elle n\'est pas déjà connectée à un autre appareil ou à une autre application. Si c\'est le cas, déconnectez-la à cet endroit avant de la reconnecter dans HTCommander.';

  @override
  String get radioCannotConnectImageDescription =>
      'L\'icône indiquant que la radio est connectée et le bouton de déconnexion dans l\'application du fabricant';

  @override
  String get stateAccessDenied => 'Accès refusé';

  @override
  String get stateSelectRadio => 'Sélectionner une radio';

  @override
  String statusBattery(int percent) {
    return 'Batterie : $percent %';
  }

  @override
  String get statusCheckingBluetooth => 'Vérification du Bluetooth...';

  @override
  String get statusBluetoothNotAvailable => 'Bluetooth non disponible';

  @override
  String get statusBluetoothNotAuthorized => 'Autorisation Bluetooth refus?e';

  @override
  String get statusScanningForRadios => 'Recherche de radios...';

  @override
  String get statusErrorScanning => 'Erreur lors de la recherche de radios';

  @override
  String get statusNoCompatibleRadios => 'Aucune radio compatible trouvée';

  @override
  String get statusAllRadiosConnected =>
      'Toutes les radios sont déjà connectées';

  @override
  String statusConnectingTo(String name) {
    return 'Connexion à $name...';
  }

  @override
  String statusConnectedTo(String name) {
    return 'Connecté à $name';
  }

  @override
  String statusFailedToConnect(String name) {
    return 'Échec de la connexion à $name';
  }

  @override
  String get statusDisconnecting => 'Déconnexion...';

  @override
  String get settingsTabLicense => 'Licence';

  @override
  String get settingsTabAprs => 'APRS';

  @override
  String get settingsTabComms => 'Communications';

  @override
  String get settingsTabWinlink => 'Winlink';

  @override
  String get settingsTabEchoLink => 'EchoLink';

  @override
  String get settingsTabAllStar => 'AllStarLink';

  @override
  String get settingsAllStarIntro =>
      'Connectez-vous à un nœud AllStarLink via Internet en utilisant IAX2.';

  @override
  String get settingsAllStarNodes => 'Nœuds enregistrés';

  @override
  String get settingsAllStarNoNodes =>
      'Aucun nœud configuré pour l\'instant. Ajoutez un nœud pour vous y connecter.';

  @override
  String get settingsAllStarAddNode => 'Ajouter un nœud';

  @override
  String get settingsAllStarEditNode => 'Modifier le nœud';

  @override
  String get settingsAllStarNodeName => 'Nom';

  @override
  String get settingsAllStarNodeNameHint => 'p. ex. Mon relais';

  @override
  String get settingsAllStarNodeHost => 'Hôte';

  @override
  String get settingsAllStarNodePort => 'Port';

  @override
  String get settingsAllStarNodeUser => 'Nom d\'utilisateur IAX';

  @override
  String get settingsAllStarNodeSecret => 'Secret IAX';

  @override
  String get settingsAllStarNodeNumber => 'Numéro de nœud';

  @override
  String get settingsAllStarNodeHelp =>
      'L\'hôte, le nom d\'utilisateur IAX et le secret proviennent du fichier iax.conf du nœud ; le numéro de nœud est le nœud AllStarLink auquel vous souhaitez vous connecter.';

  @override
  String get settingsAllStarDeleteNode => 'Supprimer le nœud';

  @override
  String settingsAllStarDeleteNodeConfirm(String name) {
    return 'Retirer « $name » de vos nœuds enregistrés ?';
  }

  @override
  String get settingsAllStarAccount => 'Compte AllStarLink';

  @override
  String get settingsAllStarAccountIntro =>
      'Utilisez votre compte du portail AllStarLink pour vous connecter aux nœuds publics (WT) sans identifiants par nœud.';

  @override
  String get settingsAllStarAccountForCallsign =>
      'Saisissez le mot de passe du compte du portail AllStarLink de votre indicatif.';

  @override
  String get settingsAllStarAccountPassword => 'Mot de passe du compte';

  @override
  String get settingsAllStarAuthenticate => 'Authentifier';

  @override
  String get settingsAllStarReauthenticate => 'Ré-authentifier';

  @override
  String settingsAllStarAccountAuthorized(String callsign) {
    return 'Autorisé en tant que $callsign';
  }

  @override
  String get settingsAllStarAccountNotAuthorized => 'Non autorisé';

  @override
  String get settingsAllStarAuthSuccess => 'Authentification réussie.';

  @override
  String settingsAllStarAuthFailed(String message) {
    return 'Échec de l\'authentification : $message';
  }

  @override
  String get settingsAllStarNoCallsign =>
      'Définissez votre indicatif dans les paramètres d\'indicatif avant de vous authentifier.';

  @override
  String get settingsAllStarAuthMode => 'Authentification';

  @override
  String get settingsAllStarAuthModeAccount => 'Compte (WT)';

  @override
  String get settingsAllStarAuthModeNode => 'Identifiants du nœud';

  @override
  String get settingsAllStarHostTitle => 'Héberger un nœud';

  @override
  String get settingsAllStarHostIntro =>
      'Relaie l\'audio entre une radio et le réseau AllStarLink. Obtenez un numéro de nœud et un mot de passe sur allstarlink.org, puis verrouillez une radio sur AllStarLink dans l\'onglet Comms.';

  @override
  String get settingsAllStarHostPassword => 'Mot de passe du nœud';

  @override
  String get settingsAllStarHostPort => 'Port IAX';

  @override
  String get settingsAllStarHostRegistration => 'Enregistrement';

  @override
  String get settingsAllStarHostRegIax => 'AllStarLink (IAX)';

  @override
  String get settingsAllStarHostRegHttp => 'AllStarLink (HTTP)';

  @override
  String get settingsAllStarHostRegNone => 'Aucun (privé)';

  @override
  String get settingsAllStarHostAllowWt =>
      'Autoriser les connexions Web Transceiver';

  @override
  String get settingsAllStarHostAllowWtHint =>
      'Permet aux personnes utilisant le client public Web Transceiver d\'AllStarLink de se connecter à votre nœud. Le jeton de portail de chaque appelant est vérifié auprès d\'AllStarLink.';

  @override
  String settingsAllStarHostNote(int port) {
    return 'L\'hébergement nécessite de rediriger le port UDP $port vers cet ordinateur. En tant qu\'opérateur de contrôle, vous êtes responsable de tout l\'audio relayé en RF.';
  }

  @override
  String get settingsTabServers => 'Serveurs';

  @override
  String get settingsTabMap => 'Carte';

  @override
  String get settingsTabLimits => 'Limites';

  @override
  String get settingsTabApplication => 'Application';

  @override
  String get settingsAdd => 'Ajouter';

  @override
  String get settingsRemove => 'Supprimer';

  @override
  String get settingsDownload => 'Télécharger';

  @override
  String get settingsRetry => 'Réessayer';

  @override
  String get settingsPreview => 'Aperçu';

  @override
  String get settingsNone => 'Aucun';

  @override
  String get settingsLicenseInfo =>
      'Aux États-Unis, vous avez besoin d\'une licence de radioamateur pour émettre. Consultez le site Web de l\'ARRL pour plus d\'informations sur l\'obtention d\'une licence.';

  @override
  String get settingsCallSignStationId => 'Indicatif et ID de station';

  @override
  String get settingsCallSign => 'Indicatif';

  @override
  String get settingsCallSignHint => 'ex. W1AW';

  @override
  String get settingsStationId => 'ID de station';

  @override
  String get settingsAllowTransmit => 'Autoriser cette application à émettre';

  @override
  String get settingsCallSignHelp =>
      'Saisissez un indicatif valide (au moins 3 caractères) pour activer l\'émission';

  @override
  String get settingsLocation => 'Position';

  @override
  String get settingsLocationInfo =>
      'Choisissez la provenance de votre position actuelle. Elle est envoyée à la radio et utilisée pour l\'APRS-IS et le suivi des satellites.';

  @override
  String get settingsLocationSourceGps => 'Depuis le GPS (radio ou GPS série)';

  @override
  String get settingsLocationSourceManual => 'Définir manuellement';

  @override
  String get settingsLocationSourcePhone =>
      'Utiliser la position de cet appareil';

  @override
  String get settingsLocationPhoneDenied =>
      'L\'accès à la localisation a été refusé ou n\'est pas disponible. HTCommander ne peut pas utiliser la position de cet appareil.';

  @override
  String get settingsLocationPhoneOpenSettings => 'Ouvrir les réglages';

  @override
  String get settingsLocationLatitude => 'Latitude';

  @override
  String get settingsLocationLongitude => 'Longitude';

  @override
  String get settingsLocationSelectOnMap => 'Sélectionner sur la carte…';

  @override
  String get settingsLocationNotSet =>
      'Aucune position définie. Sélectionnez une position sur la carte.';

  @override
  String get locationPickerTitle => 'Sélectionner une position';

  @override
  String get locationPickerHint =>
      'Déplacez et zoomez la carte pour que le marqueur soit sur votre position, puis appuyez sur OK.';

  @override
  String get settingsAprsIntro =>
      'Configurez les chemins de routage APRS pour la transmission de paquets.';

  @override
  String get settingsAprsRoutes => 'Routes APRS';

  @override
  String get settingsAprsIsTitle => 'Passerelle Internet';

  @override
  String get settingsAprsIsIntro =>
      'Connectez-vous au réseau APRS-IS pour envoyer et recevoir des paquets APRS via Internet et relayer les paquets entre Internet et la RF.';

  @override
  String get settingsAprsIsNoCallSign =>
      'Définissez votre indicatif dans l\'onglet Licence pour activer APRS-IS.';

  @override
  String get settingsAprsIsEnable => 'Activer APRS-IS';

  @override
  String get settingsAprsIsPasscode => 'Code d\'accès';

  @override
  String settingsAprsIsPasscodeFor(String callSign) {
    return 'Code d\'accès pour $callSign';
  }

  @override
  String get settingsAprsIsPasscodeHint =>
      'Saisissez votre code d\'accès APRS-IS';

  @override
  String get settingsAprsIsServer => 'Serveur';

  @override
  String get settingsAprsIsServerRegion => 'Région du serveur';

  @override
  String get settingsAprsIsRegionWorldwide => 'Mondial';

  @override
  String get settingsAprsIsRegionNorthAmerica => 'Amérique du Nord';

  @override
  String get settingsAprsIsRegionSouthAmerica => 'Amérique du Sud';

  @override
  String get settingsAprsIsRegionEurope => 'Europe';

  @override
  String get settingsAprsIsRegionAsia => 'Asie';

  @override
  String get settingsAprsIsRegionOceania => 'Océanie';

  @override
  String get settingsAprsIsRegionCustom => 'Personnalisé';

  @override
  String get settingsAprsIsRange => 'Portée';

  @override
  String get settingsAprsIsRangeOff => 'Messages pour moi uniquement';

  @override
  String settingsAprsIsRangeMiles(int miles) {
    return '$miles miles';
  }

  @override
  String settingsAprsIsRangeKm(int km) {
    return '$km km';
  }

  @override
  String get settingsAprsIsCenter => 'Centre (dernier GPS)';

  @override
  String get settingsAprsIsNoPosition => 'Aucune position GPS pour le moment';

  @override
  String get settingsAprsIsRangeHelp =>
      'Recevez le trafic APRS dans cette portée de votre dernière position GPS confirmée, obtenue depuis une radio ou un GPS série.';

  @override
  String get settingsAprsIsGateToRf =>
      'Relayer les messages Internet vers la RF (IGate)';

  @override
  String get settingsAprsIsGateToRfHelp =>
      'Transmettez les messages Internet sur la RF pour les stations entendues localement au cours de la dernière heure. Nécessite une radio avec un canal APRS.';

  @override
  String get settingsAprsCloudNotifications =>
      'Notifications push (aprs.meshcentral.com)';

  @override
  String get settingsAprsCloudNotificationsHelp =>
      'Enregistrez-vous auprès du serveur aprs.meshcentral.com pour recevoir les messages APRS adressés à votre station sous forme de notifications push, même lorsque l\'application est fermée. Nécessite que l\'APRS-IS soit activé avec un code d\'accès valide.';

  @override
  String get settingsAprsFiTitle => 'Récupération APRS.fi';

  @override
  String get settingsAprsFiIntro =>
      'Indiquez votre clé API personnelle aprs.fi pour récupérer les messages APRS qui vous sont adressés et qui ont été reçus pendant que cette application était hors ligne. Les messages sont fusionnés avec ceux que vous avez déjà.';

  @override
  String get settingsAprsFiApiKey => 'Clé API aprs.fi';

  @override
  String get settingsAprsFiApiKeyHint => 'Saisissez votre clé API aprs.fi';

  @override
  String get settingsAprsFiTestNoKey => 'Saisissez d\'abord une clé API.';

  @override
  String get settingsAprsFiTestNoCallSign =>
      'Définissez d\'abord votre indicatif.';

  @override
  String get settingsAprsFiTestMessagesTitle => 'Messages de test APRS.fi';

  @override
  String settingsAprsFiTestSuccess(int count) {
    return 'Réussi, $count message(s) trouvé(s).';
  }

  @override
  String get settingsEditRoute => 'Modifier la route';

  @override
  String get settingsEditRouteProtected =>
      'La route intégrée ne peut pas être modifiée';

  @override
  String get settingsDeleteRoute => 'Supprimer la route';

  @override
  String get settingsDeleteRouteProtected =>
      'La route intégrée ne peut pas être supprimée';

  @override
  String get settingsMoveRouteUp => 'Déplacer vers le haut';

  @override
  String get settingsMoveRouteDown => 'Déplacer vers le bas';

  @override
  String get settingsCommsIntro =>
      'Configurez les paramètres de reconnaissance et de synthèse vocale.';

  @override
  String get settingsSpeechToText => 'Reconnaissance vocale';

  @override
  String get settingsSpeechAdvanced => 'Options avancées';

  @override
  String get settingsSpeechToTextInfo =>
      'Transcrit en texte l\'audio radio reçu. Fonctionne entièrement hors ligne sur cet appareil.';

  @override
  String get settingsSpeechFuzzyCallsigns =>
      'Suggérer des indicatifs connus dans les transcriptions finales';

  @override
  String get settingsSpeechFuzzyCallsignsHelp =>
      'Corrige les erreurs probables uniquement si une seule station connue correspond. Les indicatifs valides restent inchangés.';

  @override
  String get settingsSpeechReplacements =>
      'Remplacements dans la transcription';

  @override
  String get settingsSpeechReplacementsHelp =>
      'Saisissez une expression et son remplacement par ligne, par exemple : cue ess ell => QSL.';

  @override
  String get settingsSpeechReplacementsInvalid =>
      'Utilisez une expression différente et non vide par ligne, suivie de => et de son remplacement.';

  @override
  String get settingsSpeechAlerts => 'Alertes vocales';

  @override
  String get settingsSpeechAlertsHelp =>
      'Alerter lorsque votre indicatif ou un terme surveillé apparaît dans une transcription finale alors que HTCommander est en arrière-plan.';

  @override
  String get settingsSpeechAlertTerms => 'Indicatifs et mots-clés surveillés';

  @override
  String get settingsSpeechAlertTermsHelp =>
      'Saisissez un indicatif ou un mot-clé par ligne. Votre indicatif configuré est toujours inclus.';

  @override
  String get settingsSpeechAlertTermsInvalid =>
      'Utilisez au maximum 64 termes de 80 caractères chacun.';

  @override
  String get settingsModel => 'Modèle';

  @override
  String get settingsRecognitionLanguage => 'Langue de reconnaissance';

  @override
  String get settingsRecognitionLanguageHelp =>
      'Les changements de langue prennent effet au prochain démarrage du moteur.';

  @override
  String get settingsStatus => 'État';

  @override
  String settingsModelInstalled(String suffix) {
    return 'Modèle installé$suffix';
  }

  @override
  String settingsDownloadingModelPct(String percent) {
    return 'Téléchargement du modèle… $percent %';
  }

  @override
  String get settingsDownloadingModel => 'Téléchargement du modèle…';

  @override
  String settingsInstallingModelPct(String percent) {
    return 'Installation du modèle… $percent %';
  }

  @override
  String get settingsInstallingModel => 'Installation du modèle…';

  @override
  String get settingsModelInstallError =>
      'Le modèle n\'a pas pu être installé.';

  @override
  String settingsModelNotDownloaded(String downloadLabel) {
    return 'Modèle non téléchargé. $downloadLabel n\'a lieu qu\'une seule fois et est mis en cache sur cet appareil.';
  }

  @override
  String settingsBytesOf(String received, String total) {
    return '$received sur $total';
  }

  @override
  String get settingsRemoveSttModelTitle =>
      'Supprimer le modèle de reconnaissance vocale ?';

  @override
  String settingsRemoveSttModelBody(String name) {
    return 'Le modèle « $name » téléchargé sera supprimé pour libérer de l\'espace disque. Il sera téléchargé à nouveau lors de sa prochaine utilisation.';
  }

  @override
  String get settingsTextToSpeech => 'Synthèse vocale';

  @override
  String get settingsTextToSpeechInfo =>
      'Utilisée lors de l\'envoi de texte en mode « Voix » depuis l\'onglet Communications.';

  @override
  String get settingsTtsUnavailableTitle =>
      'La synthèse vocale n\'est pas disponible';

  @override
  String get settingsVoice => 'Voix';

  @override
  String get settingsSpeechRate => 'Débit de parole';

  @override
  String get settingsPitch => 'Hauteur';

  @override
  String get settingsLoadingVoices => 'Chargement des voix…';

  @override
  String get settingsSystemDefault => 'Valeur par défaut du système';

  @override
  String get settingsLangAutoDetect => 'Détection automatique';

  @override
  String get settingsLangChinese => 'Chinois';

  @override
  String get settingsLangJapanese => 'Japonais';

  @override
  String get settingsLangKorean => 'Coréen';

  @override
  String get settingsLangCantonese => 'Cantonais';

  @override
  String get settingsWinlinkIntro =>
      'Configurez les paramètres de messagerie Winlink pour le courriel par radio.';

  @override
  String get settingsWinlinkAccount => 'Compte Winlink';

  @override
  String get settingsAccount => 'Compte';

  @override
  String get settingsWinlinkAccountHelp =>
      'Basé sur votre indicatif de l\'onglet Licence';

  @override
  String get settingsPassword => 'Mot de passe';

  @override
  String settingsPasswordFor(String account) {
    return 'Mot de passe pour $account';
  }

  @override
  String get settingsUseStationIdWinlink =>
      'Utiliser l\'ID de station pour Winlink';

  @override
  String get settingsWinlinkGzipCompression =>
      'Utiliser la compression GZIP avec les stations compatibles';

  @override
  String get settingsWinlinkGzipCompressionHelp =>
      'GZIP n\'est utilisé que si l\'autre station le prend aussi en charge. Les autres stations continuent d\'utiliser la compression Winlink standard.';

  @override
  String get settingsEchoLinkIntro =>
      'Configurez EchoLink pour communiquer avec d\'autres stations via Internet.';

  @override
  String get settingsEchoLinkAccount => 'Compte EchoLink';

  @override
  String get settingsEchoLinkAccountHelp =>
      'Basé sur votre indicatif de l\'onglet Licence';

  @override
  String get settingsEchoLinkPasswordKeepBlank =>
      'Laissez vide pour conserver votre mot de passe actuel.';

  @override
  String get settingsEchoLinkLocation => 'Emplacement';

  @override
  String get settingsEchoLinkLocationHelp =>
      'Affiché aux autres stations dans l\'annuaire, comme votre ville et votre région.';

  @override
  String get settingsEchoLinkProxyTitle => 'Connexion réseau';

  @override
  String get settingsEchoLinkProxyHelp =>
      'Utilisez un proxy EchoLink pour vous connecter depuis des réseaux qui bloquent le trafic EchoLink direct, comme les données mobiles derrière un NAT d\'opérateur (CGNAT).';

  @override
  String get settingsEchoLinkProxyEnable =>
      'Se connecter via un proxy EchoLink';

  @override
  String get settingsEchoLinkProxyAuto =>
      'Sélectionner automatiquement un proxy public';

  @override
  String get settingsEchoLinkProxyAutoHelp =>
      'Choisit pour vous un proxy public disponible et se reconnecte à un autre si l\'un est occupé. Désactivez pour saisir un proxy spécifique ci-dessous.';

  @override
  String get settingsEchoLinkProxyHost => 'Hôte du proxy';

  @override
  String get settingsEchoLinkProxyPort => 'Port';

  @override
  String get settingsEchoLinkProxyPassword => 'Mot de passe du proxy';

  @override
  String get settingsEchoLinkProxyPasswordHelp =>
      'Saisissez PUBLIC pour utiliser un proxy public. Consultez www.echolink.org/proxylist.jsp pour les proxys publics disponibles.';

  @override
  String get settingsEchoLinkNoCallSign =>
      'Saisissez votre indicatif dans l\'onglet Licence pour activer EchoLink.';

  @override
  String get settingsEchoLinkTestSuccess => 'Les identifiants sont valides.';

  @override
  String get settingsEchoLinkTestBadPassword => 'Mot de passe incorrect.';

  @override
  String get settingsEchoLinkTestValidation =>
      'Votre indicatif est en cours de validation par EchoLink. Cela peut prendre jusqu\'à une journée.';

  @override
  String get settingsEchoLinkTestUnreachable =>
      'Impossible de joindre le serveur d\'annuaire EchoLink.';

  @override
  String get settingsEchoLinkTestInconclusive =>
      'Impossible de vérifier les identifiants. Consultez le journal de débogage pour la réponse du serveur.';

  @override
  String get settingsEchoLinkCreateAccount =>
      'Créer un nouveau compte EchoLink';

  @override
  String get settingsEchoLinkCreateAccountHelp =>
      'Vous n\'avez pas encore de compte EchoLink ? Enregistrez votre indicatif avec une adresse e-mail et un nouveau mot de passe.';

  @override
  String get settingsEchoLinkCreateAccountButton => 'Créer un compte';

  @override
  String get settingsEchoLinkCreateAccountTitle => 'Créer un compte EchoLink';

  @override
  String settingsEchoLinkCreateAccountIntro(String callsign) {
    return 'Enregistrez $callsign auprès d\'EchoLink. Une fois votre compte créé, vous devez valider votre indicatif en fournissant une preuve de licence avant de pouvoir vous connecter.';
  }

  @override
  String get settingsEchoLinkEmail => 'E-mail';

  @override
  String get settingsEchoLinkEmailInvalid =>
      'Saisissez une adresse e-mail valide.';

  @override
  String get settingsEchoLinkNewPassword => 'Nouveau mot de passe';

  @override
  String get settingsEchoLinkConfirmPassword => 'Confirmer le mot de passe';

  @override
  String get settingsEchoLinkPasswordMismatch =>
      'Les mots de passe ne correspondent pas.';

  @override
  String get settingsEchoLinkCreating => 'Création du compte…';

  @override
  String get settingsEchoLinkAccountCreated =>
      'Compte créé. Validez votre indicatif pour l\'activer.';

  @override
  String get settingsEchoLinkAccountAlreadyValid =>
      'Cet indicatif est déjà enregistré et prêt à l\'emploi.';

  @override
  String get settingsEchoLinkAccountExists =>
      'Cet indicatif est déjà enregistré avec un mot de passe différent. Saisissez votre mot de passe existant ou réinitialisez-le sur le site web d\'EchoLink.';

  @override
  String get settingsEchoLinkValidatePrompt =>
      'Votre compte a été créé. Vous devez maintenant valider votre indicatif en fournissant une preuve de licence sur le site web d\'EchoLink. L\'ouvrir maintenant ?';

  @override
  String get settingsEchoLinkValidateNow => 'Valider maintenant';

  @override
  String get settingsServersIntro =>
      'Configurez les paramètres des serveurs locaux.';

  @override
  String get settingsLocalServers => 'Serveurs locaux';

  @override
  String get settingsEnableWebServer => 'Activer le serveur Web';

  @override
  String get settingsWebServerPassword => 'Mot de passe d’accès Web';

  @override
  String get settingsWebServerPasswordHint =>
      'Laissez vide pour conserver le mot de passe actuel';

  @override
  String get settingsWebServerRequireAuth => 'Exiger une authentification';

  @override
  String get settingsWebServerNoAuthWarning =>
      'Toute personne pouvant accéder au serveur peut utiliser HTCommander sans se connecter.';

  @override
  String get settingsWebServerPasswordHelp =>
      'Utilisez HTTPS pour l’accès à distance et choisissez un mot de passe d’au moins 12 caractères.';

  @override
  String get settingsWebServerLocalOnly => 'Accessible uniquement depuis ce PC';

  @override
  String get settingsWebServerLocalOnlyHelp =>
      'À utiliser avec une passerelle HTTPS exécutée sur ce PC. Les autres appareils du réseau local ne pourront pas se connecter directement ; la passerelle locale pourra toujours transférer les requêtes.';

  @override
  String get settingsWebServerPasswordRequired =>
      'Définissez un mot de passe d’au moins 12 caractères pour activer l’authentification.';

  @override
  String get settingsEnableAgentApi =>
      'Autoriser les agents de test (API d\'automatisation)';

  @override
  String agentControlActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count agents de test contrôlent cette station',
      one: 'Un agent de test contrôle cette station',
    );
    return '$_temp0';
  }

  @override
  String agentControlActiveRadios(int count, String radios) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count agents de test contrôlent cette station',
      one: 'Un agent de test contrôle cette station',
    );
    return '$_temp0 - radios : $radios';
  }

  @override
  String get agentControlStop => 'Arrêter et désactiver';

  @override
  String get settingsAgentApiToken => 'Jeton :';

  @override
  String get settingsAgentApiCopyToken => 'Copier le jeton';

  @override
  String get settingsAgentApiNewToken => 'Générer un nouveau jeton';

  @override
  String get settingsAgentApiTokenCopied =>
      'Jeton de l\'agent copié dans le presse-papiers';

  @override
  String get settingsAgentApiWarning =>
      'Les clients disposant de ce jeton peuvent lire la capture de paquets et les journaux de cette station, verrouiller les radios, exécuter le BBS et établir des connexions XARA qui émettent. Une bannière avec un bouton d\'arrêt s\'affiche tant qu\'un agent est connecté. Ne partagez le jeton qu\'avec des outils de confiance et n\'exposez jamais le port du serveur web à Internet.';

  @override
  String get settingsPort => 'Port :';

  @override
  String get settingsEnableAgwpeServer => 'Activer le serveur AGWPE';

  @override
  String get settingsEnableSmtpServer => 'Activer le serveur SMTP local';

  @override
  String get settingsEnablePop3Server => 'Activer le serveur POP3 local';

  @override
  String get settingsMailServerPassword => 'Mot de passe du pont de messagerie';

  @override
  String get settingsMailServerCopyPassword => 'Copier le mot de passe du pont';

  @override
  String get settingsMailServerNewPassword =>
      'Générer un nouveau mot de passe du pont';

  @override
  String get settingsMailServerPasswordCopied => 'Mot de passe du pont copié';

  @override
  String settingsMailServerNote(String account) {
    return 'Ordinateur uniquement. Connectez-vous à 127.0.0.1 avec la sécurité réglée sur Aucune. Utilisez $account@winlink.org comme adresse et nom d\'utilisateur, avec ce mot de passe du pont (pas celui de Winlink). SMTP met le courrier en attente jusqu\'à la synchronisation Winlink. POP3 expose la boîte de réception ; laissez les messages sur le serveur pour les conserver dans HTCommander. Les suppressions du client déplacent le courrier dans la corbeille.';
  }

  @override
  String get settingsMailServerInvalidSettings =>
      'Définissez un indicatif, un mot de passe du pont d\'au moins 12 caractères ASCII imprimables et des ports entre 1 et 65535. Les serveurs SMTP et POP3 activés doivent utiliser des ports différents.';

  @override
  String get settingsEnableBbsWebServer => 'Activer le serveur BBS HTTP';

  @override
  String get settingsBbsWebServerNote =>
      'Fournit un terminal web permettant à toute personne pouvant joindre ce port de se connecter au BBS en saisissant un indicatif valide. Aucun mot de passe n\'est requis.';

  @override
  String get settingsHomeAssistant => 'Home Assistant';

  @override
  String get settingsHomeAssistantDescription =>
      'Exposez les radios connectées à Home Assistant via MQTT. Les paquets BSS et, en option, les paquets bruts sont également publiés.';

  @override
  String get settingsEnableHomeAssistant => 'Activer Home Assistant';

  @override
  String get settingsHomeAssistantMqttUrl => 'URL MQTT';

  @override
  String get settingsHomeAssistantUsername => 'Nom d\'utilisateur';

  @override
  String get settingsHomeAssistantPassword => 'Mot de passe';

  @override
  String get settingsHomeAssistantPublishPackets =>
      'Publier toutes les données des paquets, y compris les indicatifs et les positions';

  @override
  String get settingsHomeAssistantPublishTrackers =>
      'Créer des traceurs cartographiques pour les positions des stations BSS';

  @override
  String get settingsHomeAssistantTestSuccess => 'Succès : connecté au broker.';

  @override
  String get settingsMapIntroGps =>
      'Configurez les sources de données GPS et de suivi des avions.';

  @override
  String get settingsMapIntroNoGps =>
      'Configurez les sources de données de suivi des avions.';

  @override
  String get settingsGpsSerialPort => 'Port série GPS';

  @override
  String get settingsSerialPort => 'Port série';

  @override
  String get settingsBaudRate => 'Débit en bauds';

  @override
  String get settingsShareGpsLocation => 'Partager la position GPS série';

  @override
  String get settingsShareGpsLocationHelp =>
      'Envoie la position GPS série à la radio connectée pour qu\'elle diffuse votre position actuelle.';

  @override
  String get settingsAirplaneTracking => 'Suivi des avions (dump1090)';

  @override
  String get settingsServerUrl => 'URL du serveur';

  @override
  String get settingsTestConnection => 'Tester la connexion';

  @override
  String get settingsTest => 'Tester';

  @override
  String get settingsTestTesting => 'Test en cours...';

  @override
  String get settingsTestEmptyAddress => 'Échec : adresse du serveur vide';

  @override
  String settingsTestFailedHttp(int code) {
    return 'Échec : HTTP $code';
  }

  @override
  String settingsTestSuccess(int count) {
    return 'Succès, $count avion(s) trouvé(s).';
  }

  @override
  String get settingsTestUnexpectedJson => 'Échec : format JSON inattendu';

  @override
  String get settingsTestTimedOut => 'Échec : délai d\'attente dépassé';

  @override
  String get settingsTestInvalidJson => 'Échec : réponse JSON invalide';

  @override
  String get settingsTestFailed => 'Échec';

  @override
  String get settingsRepeaterBookTokenRequired =>
      'Saisissez un jeton RepeaterBook pour le tester.';

  @override
  String settingsRepeaterBookTokenSuccess(int count) {
    return 'Le jeton RepeaterBook fonctionne. $count relais renvoyés.';
  }

  @override
  String settingsRepeaterBookTokenFailure(String details) {
    return 'Échec du test RepeaterBook : $details';
  }

  @override
  String get settingsTestConnectionFailedTitle => 'Échec du test de connexion';

  @override
  String get settingsLimitsIntro =>
      'Limitez le nombre d\'éléments d\'historique conservés d\'un démarrage à l\'autre. Réglez sur « Illimité » pour tout conserver.';

  @override
  String get settingsHistoryLimits => 'Limites d\'historique';

  @override
  String get chatHistory => 'Historique enregistré';

  @override
  String get chatShowMore => 'Afficher plus';

  @override
  String get chatReadMore => 'Lire la suite';

  @override
  String get settingsUnlimited => 'Illimité';

  @override
  String get settingsLimitAprsMessages => 'Messages APRS';

  @override
  String get settingsLimitPackets => 'Paquets';

  @override
  String get settingsLimitSstvImages => 'Images SSTV';

  @override
  String get settingsLimitCommEvents => 'Événements de communication';

  @override
  String get settingsLimitAudioRecordings => 'Enregistrements audio';

  @override
  String settingsRecordingStorageUsed(String size) {
    return 'Espace disque utilisé : $size';
  }

  @override
  String get settingsRecordingLimitWarning =>
      'Les enregistrements les plus anciens seront supprimés';

  @override
  String settingsLimitCurrent(int count) {
    return 'Actuel : $count';
  }

  @override
  String settingsLimitItemsDeleted(int count) {
    return '$count éléments seront supprimés';
  }

  @override
  String get settingsDeleteHistoryTitle =>
      'Supprimer les éléments d\'historique ?';

  @override
  String settingsDeleteHistoryBody(String items) {
    return 'Ces limites supprimeront définitivement les plus anciens :\n\n$items\n\nCette action est irréversible.';
  }

  @override
  String settingsDeleteAprsMessages(int count) {
    return '$count messages APRS';
  }

  @override
  String settingsDeletePackets(int count) {
    return '$count paquets';
  }

  @override
  String settingsDeleteSstvImages(int count) {
    return '$count images SSTV';
  }

  @override
  String settingsDeleteCommEvents(int count) {
    return '$count événements de communication';
  }

  @override
  String get settingsAddAprsRoute => 'Ajouter une route APRS';

  @override
  String get settingsEditAprsRoute => 'Modifier une route APRS';

  @override
  String get settingsName => 'Nom';

  @override
  String get settingsNameHint => 'ex. Standard';

  @override
  String get settingsDuplicateRoute => 'Une route portant ce nom existe déjà.';

  @override
  String get settingsPath => 'Chemin';

  @override
  String get commonError => 'Erreur';

  @override
  String get commonConnect => 'Connexion';

  @override
  String get commonDisconnect => 'Déconnexion';

  @override
  String get commonRename => 'Renommer';

  @override
  String get commonRemove => 'Supprimer';

  @override
  String connectScanError(String error) {
    return 'Échec de la recherche d\'appareils Bluetooth : $error';
  }

  @override
  String get connectUnsupportedBluetoothRadio =>
      'L\'appareil Bluetooth sélectionné n\'est pas une radio compatible. Choisissez un autre appareil.';

  @override
  String get connectNoRadiosTitle => 'Aucune radio trouvée';

  @override
  String get connectNoRadiosBody =>
      'Aucun appareil radio compatible n\'a été trouvé.\n\nAssurez-vous que votre radio est allumée et que le Bluetooth est activé.';

  @override
  String get connectAllConnectedTitle => 'Toutes connectées';

  @override
  String get connectAllConnectedBody =>
      'Tous les appareils radio détectés sont déjà connectés.';

  @override
  String get connectBluetoothOffTitle => 'Bluetooth non disponible';

  @override
  String get connectBluetoothOffBody =>
      'Le Bluetooth n\'est pas disponible ou est désactivé.\n\nVeuillez activer le Bluetooth dans les paramètres de votre appareil et réessayer.';

  @override
  String get connectBluetoothUnauthorizedBody =>
      'HTCommander n\'a pas l\'autorisation d\'utiliser le Bluetooth.\n\nOuvrez les R?glages, s?lectionnez HTCommander, autorisez l\'acc?s Bluetooth, puis r?essayez.';

  @override
  String get radioConnectionTitle => 'Connexion radio';

  @override
  String get radioConnectionEmpty =>
      'Aucune radio compatible trouvée.\nAssurez-vous que votre radio est allumée et que le Bluetooth est activé.';

  @override
  String get radioConnectionInternet => 'Internet';

  @override
  String get radioRenameTitle => 'Renommer la radio';

  @override
  String get radioRenamePrompt =>
      'Saisissez un nom personnalisé pour cette radio :';

  @override
  String get radioRenameHint => 'Laissez vide pour utiliser le nom par défaut';

  @override
  String get updateTitle => 'Mise à jour du logiciel';

  @override
  String get updateChecking => 'Recherche de mises à jour...';

  @override
  String updateVersionAvailable(String version) {
    return 'La version $version est disponible.';
  }

  @override
  String updateFreshDownload(String version) {
    return 'La version $version nécessite un nouveau téléchargement.';
  }

  @override
  String updateUnsupported(String version) {
    return 'Cette version n\'est plus prise en charge. Mettez à jour vers $version.';
  }

  @override
  String get updateUpToDate => 'Vous utilisez la dernière version.';

  @override
  String updateCheckFailed(String error) {
    return 'Échec de la vérification des mises à jour : $error';
  }

  @override
  String get updateDownloading => 'Téléchargement de la mise à jour...';

  @override
  String get updateDownloaded => 'Mise à jour téléchargée. Prête à installer.';

  @override
  String updateDownloadFailed(String error) {
    return 'Échec du téléchargement : $error';
  }

  @override
  String updateInstallFailed(String error) {
    return 'Échec de l\'installation : $error';
  }

  @override
  String updateDiagnosticsLog(String path) {
    return 'Si la mise à jour ne se termine pas, consultez le journal de diagnostic :\n$path';
  }

  @override
  String get updateInstallRestart => 'Installer et redémarrer';

  @override
  String get updateCheckAgain => 'Vérifier à nouveau';

  @override
  String get regionsTitle => 'Renommer les régions';

  @override
  String regionsMaxChars(int count) {
    return 'Les noms de région peuvent comporter jusqu\'à $count caractères.';
  }

  @override
  String regionLabel(int number) {
    return 'Région $number';
  }

  @override
  String get gpsInfoTitle => 'Informations GPS';

  @override
  String get gpsSectionConnection => 'Connexion';

  @override
  String get gpsSectionFix => 'Fix GPS';

  @override
  String get gpsSectionPosition => 'Position';

  @override
  String get gpsSectionMotion => 'Mouvement';

  @override
  String get gpsSectionTime => 'Heure';

  @override
  String get gpsPortStatus => 'État du port';

  @override
  String get gpsNotConfigured => 'Non configuré';

  @override
  String get gpsOpenReceiving => 'Ouvert — réception de données';

  @override
  String get gpsPermDeniedLinux =>
      'Permission refusée — ajoutez votre utilisateur au groupe « dialout » (sudo usermod -aG dialout \$USER), puis déconnectez-vous et reconnectez-vous.';

  @override
  String get gpsPermDenied =>
      'Permission refusée — l\'application ne peut pas accéder à ce port.';

  @override
  String get gpsPortError =>
      'Erreur de port — impossible d\'ouvrir le port série.';

  @override
  String get gpsFix => 'Fix';

  @override
  String get gpsFixQuality => 'Qualité du point';

  @override
  String get gpsSatellites => 'Satellites';

  @override
  String get gpsNoData => 'Aucune donnée';

  @override
  String get gpsActive => 'Actif';

  @override
  String get gpsNoFix => 'Aucun point';

  @override
  String get gpsQualGps => 'Point GPS (1)';

  @override
  String get gpsQualDgps => 'Point DGPS (2)';

  @override
  String get gpsQualInvalid => 'Invalide (0)';

  @override
  String gpsQualUnknown(int quality) {
    return '$quality (inconnu)';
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
  String get gpsSpeed => 'Vitesse';

  @override
  String get gpsHeading => 'Cap';

  @override
  String get gpsTimeUtc => 'Heure GPS (UTC)';

  @override
  String get gpsDate => 'Date GPS';

  @override
  String get gpsLastUpdate => 'Dernière mise à jour';

  @override
  String get trustedDevicesTitle => 'Appareils de confiance';

  @override
  String get trustedRemoveTitle => 'Supprimer l\'appareil de confiance';

  @override
  String trustedRemoveMessage(String name) {
    return 'Retirer « $name » de la liste des appareils de confiance de la radio ?';
  }

  @override
  String get trustedNoDevices => 'Aucun appareil de confiance trouvé.';

  @override
  String get pfConfigTitle => 'Configurer les boutons';

  @override
  String get pfSaveToRadio => 'Enregistrer sur la radio';

  @override
  String get pfNoRadio => 'Aucune radio connectée.';

  @override
  String get pfNoButtons => 'Cette radio ne signale aucun bouton programmable.';

  @override
  String get pfIntro =>
      'Choisissez l\'action de chaque bouton programmable pour chaque type d\'appui. Les changements sont écrits sur la radio lorsque vous enregistrez.';

  @override
  String pfButtonLabel(int number) {
    return 'Bouton $number';
  }

  @override
  String get pfActionShort => 'Appui court';

  @override
  String get pfActionLong => 'Appui long';

  @override
  String get pfActionVeryLong => 'Appui très long';

  @override
  String get pfActionVeryVeryLong => 'Appui très très long';

  @override
  String get pfActionDouble => 'Double appui';

  @override
  String get pfActionTriple => 'Triple appui';

  @override
  String get pfActionRepeat => 'Répétition';

  @override
  String get pfActionPressDown => 'Appui enfoncé';

  @override
  String get pfActionRelease => 'Relâchement';

  @override
  String get pfActionLongRelease => 'Relâchement long';

  @override
  String get pfActionVeryLongRelease => 'Relâchement très long';

  @override
  String get pfActionVeryVeryLongRelease => 'Relâchement très très long';

  @override
  String pfActionUnknown(int action) {
    return 'Action $action';
  }

  @override
  String get pfEffectDisabled => 'Désactivé';

  @override
  String get pfEffectAlarm => 'Alarme';

  @override
  String get pfEffectAlarmAndMute => 'Alarme et sourdine';

  @override
  String get pfEffectToggleOffline => 'Basculer hors ligne';

  @override
  String get pfEffectToggleRadioTx => 'Basculer émission radio';

  @override
  String get pfEffectToggleTxPower => 'Basculer la puissance d\'émission';

  @override
  String get pfEffectToggleFm => 'Basculer la radio FM';

  @override
  String get pfEffectPrevChannel => 'Canal précédent';

  @override
  String get pfEffectNextChannel => 'Canal suivant';

  @override
  String get pfEffectTCall => 'Tonalité T (1750 Hz)';

  @override
  String get pfEffectPrevRegion => 'Région précédente';

  @override
  String get pfEffectNextRegion => 'Région suivante';

  @override
  String get pfEffectToggleChScan => 'Basculer le balayage des canaux';

  @override
  String get pfEffectMainPtt => 'PTT principal';

  @override
  String get pfEffectSubPtt => 'PTT secondaire';

  @override
  String get pfEffectToggleMonitor => 'Basculer le monitoring';

  @override
  String get pfEffectBtPairing => 'Appairage Bluetooth';

  @override
  String get pfEffectToggleDoubleCh => 'Basculer le double canal';

  @override
  String get pfEffectToggleAbCh => 'Basculer le canal A/B';

  @override
  String get pfEffectSendLocation => 'Envoyer la position';

  @override
  String get pfEffectOneClickLink => 'Lien en un clic';

  @override
  String get pfEffectVolDown => 'Baisser le volume';

  @override
  String get pfEffectVolUp => 'Augmenter le volume';

  @override
  String get pfEffectToggleMute => 'Basculer la sourdine';

  @override
  String pfEffectUnknown(int effect) {
    return 'Inconnu ($effect)';
  }

  @override
  String get importChannelsTitle => 'Importer des canaux';

  @override
  String importChannelsTitleWith(String name) {
    return 'Importer des canaux — $name';
  }

  @override
  String get importIntro =>
      'Faites glisser un canal depuis la gauche sur un emplacement de la radio, ou sélectionnez un canal et un emplacement puis appuyez sur la flèche. Appuyez sur l\'icône d\'information pour les détails. Les canaux ne sont écrits sur la radio que lorsque vous appuyez sur OK.';

  @override
  String importOkCount(int count) {
    return 'OK ($count)';
  }

  @override
  String importImportedHeader(int count) {
    return 'Importés ($count)';
  }

  @override
  String get importNoChannels => 'Aucun canal importé.';

  @override
  String importRadioChannelsHeader(int count) {
    return 'Canaux de la radio ($count)';
  }

  @override
  String get importNoRadioChannels => 'Aucun canal radio.';

  @override
  String get importMoveTooltip =>
      'Déplacer le canal sélectionné vers l\'emplacement sélectionné';

  @override
  String get importCopyAllTooltip =>
      'Copier tous les canaux importés vers les emplacements de la radio 1:1';

  @override
  String importChannelShort(int number) {
    return 'Canal $number';
  }

  @override
  String get importClearTooltip => 'Effacer l\'affectation en attente';

  @override
  String get importChannelDetails => 'Détails du canal';

  @override
  String get riTitle => 'Informations sur la radio';

  @override
  String get riNoRadioConnected => 'Aucune radio connectée';

  @override
  String get riConnectPrompt =>
      'Connectez une radio pour afficher ses informations.';

  @override
  String riRadioFallback(int id) {
    return 'Radio $id';
  }

  @override
  String get riSectionRadio => 'Radio';

  @override
  String get riSectionDeviceInfo => 'Informations sur l\'appareil';

  @override
  String get riSectionDeviceStatus => 'État de l\'appareil';

  @override
  String get riSectionDeviceSettings => 'Paramètres de l\'appareil';

  @override
  String get riSectionBss => 'Paramètres BSS';

  @override
  String get riSectionPosition => 'Position';

  @override
  String get riSectionFreqRanges => 'Plages de fréquences';

  @override
  String get riName => 'Nom';

  @override
  String get riStatus => 'État';

  @override
  String get riSettingsLabel => 'Paramètres';

  @override
  String get riNoData => 'Aucune donnée';

  @override
  String get riNoGpsData => 'Aucune donnée GPS';

  @override
  String get riNoGpsLock => 'Aucun point GPS';

  @override
  String get riGpsLocked => 'Point GPS acquis';

  @override
  String get riTrue => 'Vrai';

  @override
  String get riFalse => 'Faux';

  @override
  String get riPresent => 'Présent';

  @override
  String get riNotPresent => 'Absent';

  @override
  String get riSupported => 'Pris en charge';

  @override
  String get riNotSupported => 'Non pris en charge';

  @override
  String get riCurrent => 'Actuel';

  @override
  String get riOff => 'Désactivé';

  @override
  String riChannelValue(int number) {
    return 'Canal $number';
  }

  @override
  String riSeconds(int count) {
    return '$count seconde(s)';
  }

  @override
  String riMeters(String value) {
    return '$value mètres';
  }

  @override
  String riDegrees(String value) {
    return '$value degrés';
  }

  @override
  String get riProductId => 'ID de produit';

  @override
  String get riVendorId => 'ID de fournisseur';

  @override
  String get riDmrSupport => 'Prise en charge DMR';

  @override
  String get riGmrsSupport => 'Prise en charge GMRS';

  @override
  String get riHardwareSpeaker => 'Haut-parleur matériel';

  @override
  String get riHardwareVersion => 'Version matérielle';

  @override
  String get riSoftwareVersion => 'Version logicielle';

  @override
  String get riRegionCount => 'Nombre de régions';

  @override
  String get riMediumPower => 'Puissance moyenne';

  @override
  String get riChannelCount => 'Nombre de canaux';

  @override
  String get riNoaa => 'NOAA';

  @override
  String get riWeather => 'Météo';

  @override
  String riWeatherChannel(int number) {
    return 'Météo $number';
  }

  @override
  String get riBroadcastFm => 'Radio FM';

  @override
  String get riRadioLabel => 'Radio';

  @override
  String get riVfo => 'VFO';

  @override
  String get riFreqRangeCount => 'Nombre de plages de fréquences';

  @override
  String get riPowerOn => 'Sous tension';

  @override
  String get riInTx => 'En émission';

  @override
  String get riInRx => 'En réception';

  @override
  String get riDoubleChannelLabel => 'Double canal';

  @override
  String get riScanning => 'Balayage';

  @override
  String get riCurrentChannelId => 'ID du canal actuel';

  @override
  String get riGpsLockedLabel => 'GPS verrouillé';

  @override
  String get riHfpConnected => 'HFP connecté';

  @override
  String get riAocConnected => 'AOC connecté';

  @override
  String get riRssi => 'RSSI';

  @override
  String get riCurrentRegion => 'Région actuelle';

  @override
  String get riAccuracy => 'Précision';

  @override
  String get riReceivedTime => 'Heure de réception';

  @override
  String get riGpsTimeLocal => 'Heure GPS locale';

  @override
  String get riGpsTimeUtcLabel => 'Heure GPS UTC';

  @override
  String get tabDetach => 'Détacher...';

  @override
  String get tabShow => 'Afficher l’onglet';

  @override
  String get tabCustomize => 'Personnaliser...';

  @override
  String get menuCustomizeTabs => 'Personnaliser les onglets...';

  @override
  String get commonSave => 'Enregistrer';

  @override
  String get radioReorder => 'Réorganiser...';

  @override
  String get radioReorderTitle => 'Réorganiser les canaux';

  @override
  String get radioReorderHint =>
      'Faites glisser les poignées ou utilisez les flèches pour modifier l\'ordre des canaux.';

  @override
  String get radioReorderChanged =>
      'La liste des canaux a changé. Rouvrez la boîte de dialogue pour réessayer.';

  @override
  String get tabCustomizeTitle => 'Personnaliser les onglets';

  @override
  String get tabCustomizeHint =>
      'Cochez les onglets à afficher et faites glisser les poignées pour modifier leur ordre. Certains onglets ne s’affichent que si la fonction ou la disposition correspondante est disponible.';

  @override
  String get tabCustomizeKeepOne =>
      'Laissez au moins un onglet disponible visible.';

  @override
  String get tabRestoreDefaults => 'Rétablir les valeurs par défaut';

  @override
  String get tabClear => 'Effacer';

  @override
  String get tabSaveToFile => 'Enregistrer dans un fichier...';

  @override
  String get commonNoRadioConnected => 'Aucune radio connectée.';

  @override
  String errorOpeningFileDialog(String error) {
    return 'Erreur à l\'ouverture de la boîte de dialogue de fichier : $error';
  }

  @override
  String errorSavingFile(String error) {
    return 'Erreur lors de l\'enregistrement du fichier : $error';
  }

  @override
  String get debugSaveTitle => 'Enregistrer le journal de débogage';

  @override
  String debugLogSavedTo(String path) {
    return 'Journal de débogage enregistré dans $path';
  }

  @override
  String get debugShowBluetoothFrames => 'Afficher les trames Bluetooth';

  @override
  String get debugLoopbackMode => 'Mode boucle';

  @override
  String get debugQueryDeviceNames => 'Interroger les noms des appareils';

  @override
  String get debugRawCommand => 'Commande brute...';

  @override
  String get debugAutoScroll => 'Défilement automatique';

  @override
  String get debugFirmwareUpdate => 'Mise à jour du micrologiciel...';

  @override
  String get debugShowBuiltInMenus => 'Afficher les menus intégrés';

  @override
  String get packetsCopyHex => 'Copier le paquet HEX';

  @override
  String get packetsHexCopied => 'Paquet HEX copié dans le presse-papiers';

  @override
  String get packetsCopyPackets => 'Copier les paquets';

  @override
  String packetsCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paquets copiés dans le presse-papiers',
      one: '1 paquet copié dans le presse-papiers',
    );
    return '$_temp0';
  }

  @override
  String get packetsSaveTitle => 'Enregistrer la capture de paquets';

  @override
  String get packetsSaved => 'Capture de paquets enregistrée';

  @override
  String packetsSavedTo(String path) {
    return 'Capture de paquets enregistrée dans $path';
  }

  @override
  String get packetsShowDecode => 'Afficher le décodage des paquets';

  @override
  String get packetsEmpty => 'Aucun paquet capturé';

  @override
  String get packetsColTime => 'Heure';

  @override
  String get packetsColChannel => 'Canal';

  @override
  String get packetsColRadio => 'Radio';

  @override
  String get packetsColData => 'Données';

  @override
  String get commonAdd => 'Ajouter';

  @override
  String get commonEdit => 'Modifier';

  @override
  String get commonEditEllipsis => 'Modifier...';

  @override
  String get commonAddEllipsis => 'Ajouter...';

  @override
  String get commonExportEllipsis => 'Exporter...';

  @override
  String get commonImportEllipsis => 'Importer...';

  @override
  String get contactsTypeGeneric => 'Stations génériques';

  @override
  String get contactsTypeAprs => 'Stations APRS';

  @override
  String get contactsTypeTerminal => 'Stations Terminal';

  @override
  String get contactsTypeBbs => 'Stations BBS';

  @override
  String get contactsTypeWinlink => 'Stations Winlink';

  @override
  String get contactsTypeTorrent => 'Stations Torrent';

  @override
  String get contactsTypeAgwpe => 'Stations AGWPE';

  @override
  String get contactsTypeSms => 'Contacts SMS / téléphone';

  @override
  String get contactsTypeEmail => 'Contacts e-mail';

  @override
  String get contactsTypeMeshCore => 'Utilisateurs MeshCore';

  @override
  String get contactsExists =>
      'Une station avec cet indicatif et ce type existe déjà';

  @override
  String get contactsRemovePrompt => 'Supprimer la station sélectionnée ?';

  @override
  String get contactsNoExport => 'Aucune station à exporter';

  @override
  String get contactsExportTitle => 'Exporter les stations';

  @override
  String get contactsImportTitle => 'Importer les stations';

  @override
  String contactsExported(int count) {
    return '$count stations exportées';
  }

  @override
  String contactsImported(int count) {
    return '$count stations importées';
  }

  @override
  String get contactsUnableOpen => 'Impossible d\'ouvrir le carnet d\'adresses';

  @override
  String get contactsInvalid => 'Carnet d\'adresses invalide';

  @override
  String get contactsColCallsign => 'Indicatif';

  @override
  String get contactsColId => 'ID';

  @override
  String get contactsColName => 'Nom';

  @override
  String get contactsColDescription => 'Description';

  @override
  String terminalHeaderWith(String callsign) {
    return 'Terminal - $callsign';
  }

  @override
  String get terminalNoRadio => 'Aucune radio disponible pour la connexion.';

  @override
  String get terminalShowCallsign => 'Afficher l\'indicatif';

  @override
  String get terminalWordWrap => 'Retour à la ligne';

  @override
  String get terminalWaitForConnection => 'Attendre une connexion...';

  @override
  String get terminalConnectLocalBbs => 'Se connecter au BBS local';

  @override
  String get terminalWaitingForConnection => 'En attente d\'une connexion...';

  @override
  String terminalConnectedFrom(String callsign) {
    return 'Connecté depuis $callsign';
  }

  @override
  String get terminalSend => 'Envoyer';

  @override
  String terminalConnectedTo(String callsign) {
    return 'Connecté à $callsign';
  }

  @override
  String terminalConnectingTo(String callsign) {
    return 'Connexion à $callsign...';
  }

  @override
  String get terminalInvalidCallsignDest => 'Indicatif/destination invalide';

  @override
  String get terminalInvalidCallsign => 'Indicatif invalide';

  @override
  String get terminalNotConnected => 'Non connecté';

  @override
  String get terminalBusy => 'Le terminal est déjà utilisé';

  @override
  String get terminalXaraRequiresAudio =>
      'Activez l\'audio de la radio pour utiliser XARA. XARA n\'est pas disponible sur le web ni sur iOS.';

  @override
  String get terminalXaraNoAnswer =>
      'La connexion XARA a échoué ou a dépassé le délai d\'attente.';

  @override
  String get terminalXaraLockTimeout =>
      'Impossible de verrouiller la radio et de la régler sur le canal du terminal.';

  @override
  String get terminalXaraDisconnectTimeout =>
      'La déconnexion XARA a dépassé le délai d\'attente ; la liaison a été interrompue.';

  @override
  String get terminalXaraPathInvalid =>
      'Saisissez jusqu\'à deux indicatifs de digipeater valides, séparés par des virgules.';

  @override
  String terminalError(String error) {
    return 'Erreur : $error';
  }

  @override
  String get terminalBrotli =>
      'Paquet compressé Brotli reçu (non pris en charge)';

  @override
  String get terminalSendFile => 'Envoyer un fichier...';

  @override
  String get terminalSaveFileTitle => 'Enregistrer le fichier reçu';

  @override
  String get terminalCancelTransfer => 'Annuler le transfert';

  @override
  String get terminalTransferInProgress =>
      'Un transfert de fichier est déjà en cours';

  @override
  String terminalSendingFile(String filename) {
    return 'Envoi de $filename...';
  }

  @override
  String terminalReceivingFile(String filename) {
    return 'Réception de $filename...';
  }

  @override
  String terminalFileSent(String filename) {
    return 'Fichier envoyé : $filename';
  }

  @override
  String terminalFileReceived(String filename, int bytes) {
    return 'Fichier reçu : $filename ($bytes octets)';
  }

  @override
  String terminalFileTransferError(String message) {
    return 'Erreur de transfert de fichier : $message';
  }

  @override
  String get audioSectionDevices => 'Périphériques';

  @override
  String get audioRefreshDevices => 'Actualiser la liste des périphériques';

  @override
  String get audioOutput => 'Sortie';

  @override
  String get audioInput => 'Entrée';

  @override
  String get audioVolume => 'Volume';

  @override
  String get audioSquelch => 'Squelch';

  @override
  String get audioSectionComputer => 'Application';

  @override
  String get audioApplication => 'Volume';

  @override
  String get audioMaster => 'Principal';

  @override
  String get audioMicGain => 'Gain micro';

  @override
  String get audioMicNotAvailable =>
      'La capture du microphone n\'est pas disponible sur cette plateforme.';

  @override
  String get audioMicNotSupported =>
      'La capture du microphone n\'est pas prise en charge ici.';

  @override
  String get audioSpectRadio => 'Spectrographe radio';

  @override
  String get audioSpectMic => 'Spectrographe microphone';

  @override
  String get audioSpectNone => 'Spectrographe';

  @override
  String get audioSpectMenuNone => 'Aucun spectrographe';

  @override
  String audioSignalQuality(String protocol) {
    return 'Qualité de réception $protocol';
  }

  @override
  String audioSignalAnalysis(String protocol) {
    return 'Analyse du signal $protocol';
  }

  @override
  String get audioDefault => 'Par défaut';

  @override
  String get audioMute => 'Muet';

  @override
  String get audioUnmute => 'Réactiver le son';

  @override
  String get audioEnable => 'Activer';

  @override
  String get audioDisable => 'Désactiver';

  @override
  String get audioNa => 'N/D';

  @override
  String get bbsCustomize => 'Personnaliser...';

  @override
  String get bbsCustomizeTitle => 'Personnaliser le BBS';

  @override
  String get bbsCustomizeGeneral => 'Général';

  @override
  String get bbsCustomizeGames => 'Jeux';

  @override
  String get bbsCustomizeAprs => 'APRS';

  @override
  String get bbsWelcomeMessage => 'Message de bienvenue';

  @override
  String get bbsWelcomeMessageHelp =>
      'Affiché en haut du menu principal du BBS.';

  @override
  String get bbsAnnouncement => 'Annonce';

  @override
  String get bbsAnnouncementEnable => 'Activer l\'annonce';

  @override
  String get bbsAnnouncementText => 'Texte de l\'annonce';

  @override
  String get bbsAnnouncementHelp =>
      'Ajoute une option [N]ews au menu du BBS qui affiche ce texte. Les stations en sont averties à la connexion.';

  @override
  String get bbsCallsignLookup => 'Recherche d\'indicatif';

  @override
  String get bbsCallsignLookupEnable => 'Activer la recherche d\'indicatif';

  @override
  String get bbsCallsignLookupHelp =>
      'Les stations peuvent consulter les détails de licence dans la base d\'indicatifs hors ligne avec C <indicatif>, lorsqu\'une base est installée.';

  @override
  String get bbsUploads => 'Téléversements';

  @override
  String get bbsMaxUploadSize => 'Taille maximale de téléversement (Ko)';

  @override
  String bbsMaxUploadSizeInvalid(int max) {
    return 'Entrez une taille entre 1 et $max Ko';
  }

  @override
  String get bbsUploadsHelp =>
      'Les stations téléversent des fichiers avec YAPP sur une connexion AX.25 ou depuis le BBS web.';

  @override
  String get bbsDownloads => 'Téléchargements';

  @override
  String get bbsDownloadsHelp =>
      'Chaque fichier de la zone de fichiers du BBS est proposé au téléchargement. Ajoutez ou supprimez des fichiers pour choisir ce qui est proposé.';

  @override
  String get bbsManageFiles => 'Gérer les fichiers...';

  @override
  String get bbsGamesEnable => 'Activer les jeux';

  @override
  String get bbsGamesHelp =>
      'Les stations listent les jeux avec G, en lancent un avec G <numéro> et quittent avec QUIT.';

  @override
  String get bbsGameGuess => 'Devine le nombre';

  @override
  String get bbsGameHangman => 'Pendu';

  @override
  String get bbsGameMorse => 'Quiz Morse';

  @override
  String get bbsGameTtt => 'Morpion';

  @override
  String get bbsAprsMessagesEnable => 'Activer les messages APRS';

  @override
  String get bbsAprsMessagesHelp =>
      'Les stations peuvent lister les messages APRS entendus avec A, et ceux qui leur sont adressés avec AM.';

  @override
  String get bbsAprsLookupEnable => 'Activer la recherche de stations APRS';

  @override
  String get bbsAprsLookupHelp =>
      'Les stations peuvent voir la dernière position, le commentaire et la météo reçus d\'une station APRS avec AP <indicatif>.';

  @override
  String get bbsAprsHeardEnable =>
      'Activer la liste des stations APRS entendues';

  @override
  String get bbsAprsHeardHelp =>
      'Les stations peuvent lister les stations APRS entendues le plus récemment avec AH.';

  @override
  String get bbsCustomizeWinlink => 'Winlink';

  @override
  String get bbsWinlinkGateway => 'Passerelle Winlink';

  @override
  String get bbsWinlinkGatewayEnable => 'Agir comme passerelle Winlink';

  @override
  String get bbsWinlinkGatewayHelp =>
      'Les stations Winlink qui se connectent sont relayées vers le CMS Winlink par Internet avec leur propre indicatif. Si désactivé, ou si le CMS est injoignable, le courrier est échangé avec la boîte locale de cette station.';

  @override
  String get bbsCustomizeAccess => 'Accès';

  @override
  String get bbsAccessMode => 'Accès des stations';

  @override
  String get bbsAccessOpen =>
      'Ouvert à toutes les stations, sauf celles de la liste de refus';

  @override
  String get bbsAccessAllowListOnly =>
      'Seulement les stations de la liste d\'autorisation';

  @override
  String get bbsAccessHelp =>
      'Un indicatif sans SSID (N0CALL) correspond à tous ses SSID ; avec un SSID (N0CALL-7), seulement à celui-ci. S\'applique aux connexions radio et web. Les indicatifs web ne sont pas vérifiés.';

  @override
  String get bbsAllowList => 'Liste d\'autorisation';

  @override
  String get bbsDenyList => 'Liste de refus';

  @override
  String get bbsAccessCallsign => 'Indicatif';

  @override
  String get bbsAccessAdd => 'Ajouter';

  @override
  String get bbsAccessRemove => 'Retirer';

  @override
  String get bbsAccessEmpty => 'Aucune station';

  @override
  String get bbsAccessInvalidCallsign => 'Entrez un indicatif valide';

  @override
  String get bbsHeaderActive => 'BBS - Actif';

  @override
  String get bbsActivate => 'Activer';

  @override
  String get bbsDeactivate => 'Désactiver';

  @override
  String get bbsViewTraffic => 'Afficher le trafic';

  @override
  String get bbsClearTraffic => 'Effacer le trafic';

  @override
  String get bbsClearStats => 'Effacer les statistiques';

  @override
  String get bbsColCallSign => 'Indicatif';

  @override
  String get bbsColLastSeen => 'Dernière activité';

  @override
  String get bbsColStats => 'Statistiques';

  @override
  String get bbsTraffic => 'Trafic';

  @override
  String get bbsJustNow => 'À l\'instant';

  @override
  String get bbsFiles => 'Fichiers';

  @override
  String get bbsFilesTitle => 'Fichiers du BBS';

  @override
  String get bbsFilesAdd => 'Ajouter des fichiers...';

  @override
  String get bbsFilesOpenFolder => 'Ouvrir le dossier';

  @override
  String get bbsFilesEmpty =>
      'Aucun fichier pour le moment. Ajoutez des fichiers ici, copiez-les dans le dossier ou laissez les stations les téléverser.';

  @override
  String get bbsFilesAllowUploads =>
      'Autoriser les stations à téléverser des fichiers sur le BBS';

  @override
  String get bbsFilesColName => 'Nom';

  @override
  String get bbsFilesColSize => 'Taille';

  @override
  String get bbsFilesColUploader => 'Téléversé par';

  @override
  String get bbsFilesColDate => 'Date';

  @override
  String get bbsFilesSysop => 'Sysop';

  @override
  String bbsFilesDeleteConfirm(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String bbsFilesAddFailed(String name) {
    return 'Impossible d\'ajouter $name.';
  }

  @override
  String get bbsAllSessions => 'Toutes les sessions';

  @override
  String bbsAllSessionsCount(int count) {
    return 'Toutes les sessions ($count actives)';
  }

  @override
  String get bbsSessionEnded => 'terminée';

  @override
  String get bbsNoActiveSessions => 'Aucune session active';

  @override
  String get bbsSessionPickerTooltip => 'Choisir la session à suivre';

  @override
  String get bbsShowSessionTraffic => 'Afficher le trafic de la session';

  @override
  String bbsMinAgo(int n) {
    return 'il y a $n min';
  }

  @override
  String bbsHoursAgo(int n) {
    return 'il y a $n h';
  }

  @override
  String bbsDaysAgo(int n) {
    return 'il y a $n j';
  }

  @override
  String get commonDelete => 'Supprimer';

  @override
  String get torrentAddFile => 'Ajouter un fichier';

  @override
  String get torrentShowDetails => 'Afficher les détails';

  @override
  String get torrentFileSaved => 'Fichier enregistré.';

  @override
  String get torrentFileDataUnavailable =>
      'Erreur d\'enregistrement : données du fichier non disponibles';

  @override
  String get torrentUnknownError => 'Erreur inconnue';

  @override
  String get torrentSaveTitle => 'Enregistrer le fichier torrent';

  @override
  String get torrentNoRadios =>
      'Aucune radio connectée. Connectez d\'abord une radio.';

  @override
  String get torrentMultiRadio =>
      'Le mode torrent multi-radio n\'est pas encore pris en charge.';

  @override
  String get torrentDropSingle => 'Veuillez déposer un seul fichier.';

  @override
  String get torrentDeletePrompt =>
      'Supprimer le fichier torrent sélectionné ?';

  @override
  String get torrentPause => 'Pause';

  @override
  String get torrentShare => 'Partager';

  @override
  String get torrentRequest => 'Demander';

  @override
  String get torrentSaveAs => 'Enregistrer sous...';

  @override
  String get torrentDropToShare => 'Déposez un fichier à partager';

  @override
  String get torrentNoFiles =>
      'Aucun fichier torrent. Ajoutez ou déposez un fichier à partager.';

  @override
  String get torrentUnknownSource => 'Inconnu';

  @override
  String get torrentColFile => 'Fichier';

  @override
  String get torrentColMode => 'Mode';

  @override
  String get torrentDetailFileName => 'Nom du fichier';

  @override
  String get torrentDetailSource => 'Source';

  @override
  String get torrentDetailFileSize => 'Taille du fichier';

  @override
  String torrentBytes(int count) {
    return '$count octets';
  }

  @override
  String get torrentDetailCompression => 'Compression';

  @override
  String get torrentDetailBlocks => 'Blocs';

  @override
  String get torrentDetailsTitle => 'Détails du torrent';

  @override
  String get torrentSelectPrompt =>
      'Sélectionnez un torrent pour afficher les détails';

  @override
  String get torrentModePaused => 'En pause';

  @override
  String get torrentModeSharing => 'Partage';

  @override
  String get torrentModeRequesting => 'Demande en cours';

  @override
  String get torrentModeError => 'Erreur';

  @override
  String get torrentCompUnknown => 'Inconnu';

  @override
  String get mailInbox => 'Boîte de réception';

  @override
  String get mailOutbox => 'Boîte d\'envoi';

  @override
  String get mailDraft => 'Brouillon';

  @override
  String get mailSent => 'Envoyés';

  @override
  String get mailArchive => 'Archive';

  @override
  String get mailTrash => 'Corbeille';

  @override
  String get mailInternet => 'Internet';

  @override
  String get mailDeleteTitle => 'Supprimer le courrier';

  @override
  String get mailMoveToTrashTitle => 'Déplacer vers la corbeille';

  @override
  String get mailDeletePermanent =>
      'Supprimer définitivement le courrier sélectionné ? Cette action est irréversible.';

  @override
  String get mailMoveToTrashPrompt =>
      'Déplacer le courrier sélectionné vers la corbeille ?';

  @override
  String get mailMove => 'Déplacer';

  @override
  String get mailMoveToMenu => 'D?placer vers';

  @override
  String mailSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages sélectionnés',
      one: '1 message sélectionné',
    );
    return '$_temp0';
  }

  @override
  String mailMoveToTrashPromptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Déplacer les $count messages sélectionnés vers la corbeille ?',
      one: 'Déplacer le courrier sélectionné vers la corbeille ?',
    );
    return '$_temp0';
  }

  @override
  String mailDeletePermanentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Supprimer définitivement les $count messages sélectionnés ? Cette action est irréversible.',
      one:
          'Supprimer définitivement le courrier sélectionné ? Cette action est irréversible.',
    );
    return '$_temp0';
  }

  @override
  String mailMoveTo(String mailbox) {
    return 'Déplacer vers $mailbox';
  }

  @override
  String get mailOpen => 'Ouvrir';

  @override
  String get mailReply => 'Répondre';

  @override
  String get mailReplyAll => 'Répondre à tous';

  @override
  String get mailForward => 'Transférer';

  @override
  String get mailShowPreview => 'Afficher l\'aperçu';

  @override
  String get mailBackup => 'Sauvegarder le courrier...';

  @override
  String get mailRestore => 'Restaurer le courrier...';

  @override
  String get mailShowTraffic => 'Afficher le trafic...';

  @override
  String mailBackupFailed(String error) {
    return 'Échec de la sauvegarde : $error';
  }

  @override
  String get mailBackupTitle => 'Sauvegarder le courrier';

  @override
  String get mailBackupSuccess => 'Sauvegarde terminée avec succès.';

  @override
  String get mailRestoreTitle => 'Restaurer le courrier';

  @override
  String get mailRestoreUnableOpen =>
      'Impossible d\'ouvrir le fichier de sauvegarde';

  @override
  String mailRestoreFailed(String error) {
    return 'Échec de la restauration : $error';
  }

  @override
  String get mailNew => 'Nouveau';

  @override
  String get mailNewMail => 'Nouveau courrier';

  @override
  String get mailColTime => 'Heure';

  @override
  String get mailColTo => 'À';

  @override
  String get mailColFrom => 'De';

  @override
  String get mailColSubject => 'Objet';

  @override
  String get mailSelectPreview => 'Sélectionnez un message pour l\'aperçu';

  @override
  String get commonUnknown => 'Inconnu';

  @override
  String get mapOfflineMode => 'Mode hors ligne';

  @override
  String get mapOfflineMap => 'Carte hors ligne';

  @override
  String get mapCacheArea => 'Mettre en cache la zone...';

  @override
  String get mapCenterGps => 'Centrer sur le GPS';

  @override
  String get mapShowTracks => 'Afficher les traces APRS';

  @override
  String get mapShowAprsRf => 'Afficher APRS-RF';

  @override
  String get mapShowMarkers => 'Afficher les marqueurs';

  @override
  String get mapShowAirplanes => 'Afficher les avions';

  @override
  String get mapLargeMarkers => 'Grands marqueurs';

  @override
  String get mapShowAprsSymbols => 'Afficher les symboles APRS';

  @override
  String get mapShowWinlinkGateways => 'Afficher les passerelles Winlink';

  @override
  String get mapShowMeshCore => 'Afficher les stations MeshCore';

  @override
  String get meshTypeCompanion => 'Compagnon';

  @override
  String get meshTypeRepeater => 'Répéteur';

  @override
  String get meshTypeRoom => 'Serveur de salon';

  @override
  String get meshTypeSensor => 'Capteur';

  @override
  String get winlinkGatewayFrequencies => 'Fréquences';

  @override
  String get mapShowContactsOnly => 'Afficher uniquement les contacts';

  @override
  String get mapFilterAll => 'Tout';

  @override
  String get mapFilterLast30 => '30 dernières minutes';

  @override
  String get mapFilterLastHour => 'Dernière heure';

  @override
  String get mapFilterLast6 => '6 dernières heures';

  @override
  String get mapFilterLast12 => '12 dernières heures';

  @override
  String get mapFilterLast24 => '24 dernières heures';

  @override
  String get mapCacheTitle => 'Mettre en cache la zone de carte';

  @override
  String mapCachePrompt(int count, int minZoom, int maxZoom) {
    return 'Télécharger $count tuiles pour les niveaux de zoom $minZoom–$maxZoom ?\n\nCela mettra la zone sélectionnée en cache pour une utilisation hors ligne.';
  }

  @override
  String get mapDownloadingTitle => 'Téléchargement des tuiles';

  @override
  String mapTilesProgress(int done, int total) {
    return '$done / $total tuiles';
  }

  @override
  String get mapDragToSelect =>
      'Faites glisser pour sélectionner la zone à mettre en cache';

  @override
  String get mapMeasureTool => 'Mesurer la distance';

  @override
  String get mapStationMessage => 'Envoyer un message';

  @override
  String get mapStationCenter => 'Zoomer sur la station';

  @override
  String get mapStationAddContact => 'Ajouter un contact';

  @override
  String get mapStationAddWinlink => 'Ajouter Winlink';

  @override
  String get mapStationsHere => 'Stations ici';

  @override
  String get mapWinlinkSyncMail => 'Synchroniser le courrier';

  @override
  String get mapWinlinkSyncUnavailable =>
      'Aucune radio libre ne peut joindre cette passerelle, ou une synchronisation du courrier est d?j? en cours';

  @override
  String get mapWinlinkChooseFrequency => 'Fr?quence et protocole';

  @override
  String get mapWinlinkChooseRadio => 'Radio';

  @override
  String get aprsNoChannel =>
      'Aucune radio avec un canal APRS n\'est disponible';

  @override
  String get aprsNoLoadedChannels =>
      'Aucune radio avec des canaux chargés n\'est disponible';

  @override
  String get aprsDetails => 'Détails...';

  @override
  String get aprsShowLocation => 'Afficher la position...';

  @override
  String get aprsSetReceiver => 'Définir comme destinataire';

  @override
  String get aprsCopyMessage => 'Copier le message';

  @override
  String get aprsCopyCallsign => 'Copier l\'indicatif';

  @override
  String get callsignLookup => 'Rechercher...';

  @override
  String get aprsCopyChannel => 'Copier le canal';

  @override
  String get aprsClearTitle => 'Effacer les messages APRS';

  @override
  String get aprsClearPrompt =>
      'Effacer tous les messages APRS ? Cela supprime également tous les marqueurs APRS de la carte. Cette action est irréversible.';

  @override
  String get aprsClearContactPrompt =>
      'Effacer tous les messages avec ce contact ? Cette action est irréversible.';

  @override
  String get aprsShowAll => 'Afficher la télémétrie';

  @override
  String get aprsShowAprsIs => 'Afficher APRS-IS';

  @override
  String get aprsMessengerMode => 'Mode messagerie';

  @override
  String get aprsAllMessages => 'Tous les messages APRS';

  @override
  String get aprsAddContact => 'Ajouter un contact...';

  @override
  String get aprsNoConversations => 'Aucune conversation pour le moment';

  @override
  String get aprsSelectConversation => 'Sélectionner une conversation';

  @override
  String get aprsSendSms => 'Envoyer un message SMS...';

  @override
  String get aprsWeatherReport => 'Rapport météo...';

  @override
  String get aprsBeaconSettingsMenu => 'Paramètres de balise...';

  @override
  String get aprsSoftwareBeaconMenu => 'Balise logicielle...';

  @override
  String get softwareBeaconTitle => 'Balise logicielle';

  @override
  String get softwareBeaconIntro =>
      'La balise logicielle transmet périodiquement votre position ou votre statut APRS sur le canal « APRS » en utilisant votre indicatif. Elle est envoyée par Internet (APRS-IS) lorsque cela est configuré, et aussi par la radio sélectionnée lorsqu\'une radio est choisie.';

  @override
  String get softwareBeaconSymbol => 'Symbole APRS';

  @override
  String get softwareBeaconMessage => 'Message';

  @override
  String get softwareBeaconMessageHint => 'Texte de statut facultatif';

  @override
  String get softwareBeaconIncludeLocation => 'Inclure ma position';

  @override
  String get softwareBeaconRadio => 'Radio préférée';

  @override
  String get softwareBeaconInternetOnly => 'Internet uniquement';

  @override
  String get softwareBeaconNoCallsign =>
      'Configurez votre indicatif dans les Paramètres avant d\'utiliser la balise logicielle.';

  @override
  String get softwareBeaconManual => 'Manuel';

  @override
  String aprsSoftwareBeaconActive(String interval) {
    return 'La balise logicielle est active, intervalle : $interval. Cliquez pour les options.';
  }

  @override
  String get aprsSoftwareBeaconManualMode =>
      'La balise logicielle est en mode manuel. Cliquez pour les options.';

  @override
  String get aprsSoftwareBeaconSendNow => 'Envoyer la balise maintenant';

  @override
  String get aprsSoftwareBeaconSent => 'Balise envoyée.';

  @override
  String get aprsSoftwareBeaconNotSent =>
      'Balise non envoyée. Définissez votre indicatif et incluez votre position ou un message.';

  @override
  String get aprsSoftwareBeaconNoLocation =>
      'Balise non envoyée. Aucune position n\'est encore disponible. Définissez une source de position (manuelle, appareil, GPS ou GPS de la radio) ou ajoutez un message de balise.';

  @override
  String get softwareBeaconSmartHint =>
      'Envoie une balise supplémentaire entre les balises d\'intervalle lorsque vous vous déplacez de manière significative ou changez de direction.';

  @override
  String get aprsDigipeaterMenu => 'Digipeater...';

  @override
  String get digipeaterTitle => 'Digipeater APRS';

  @override
  String get digipeaterIntro =>
      'Le digipeater retransmet les paquets APRS éligibles qu\'il reçoit sur le canal APRS. Lorsqu\'il est activé, la radio sélectionnée est verrouillée sur le canal APRS.';

  @override
  String get digipeaterEnable => 'Activer le digipeater';

  @override
  String get digipeaterRadio => 'Radio';

  @override
  String get digipeaterHandleWideN => 'Répéter les paquets WIDEn-N';

  @override
  String get digipeaterFillIn => 'Remplissage uniquement (WIDE1-1)';

  @override
  String get digipeaterSubstituteCall => 'Insérer mon indicatif dans le chemin';

  @override
  String get digipeaterMaxHops => 'Sauts max.';

  @override
  String get digipeaterDedupSeconds => 'Fenêtre anti-doublons (s)';

  @override
  String get digipeaterAliases => 'Alias personnalisés';

  @override
  String get digipeaterAliasesHint => 'ex. RELAY, WIDE1-1';

  @override
  String get digipeaterAliasesInvalid =>
      'Un ou plusieurs alias ne sont pas des indicatifs valides.';

  @override
  String get digipeaterNoCallsign =>
      'Configurez votre indicatif dans les Paramètres avant d\'utiliser le digipeater.';

  @override
  String get digipeaterNoAprsChannel =>
      'La radio sélectionnée n\'a pas de canal APRS. Configurez-en un pour activer le digipeater.';

  @override
  String get aprsDropShare => 'Déposez pour partager ce canal';

  @override
  String get aprsBeaconWarning =>
      'La diffusion de balise est activée sur le canal actuel, ce qui n\'est pas recommandé.';

  @override
  String aprsBeaconActive(String interval) {
    return 'La balise radio est active, intervalle : $interval.';
  }

  @override
  String get aprsBeaconSettings => 'Paramètres de balise';

  @override
  String aprsIntervalSeconds(int count) {
    return '$count secondes';
  }

  @override
  String get aprsIntervalMinute => '1 minute';

  @override
  String aprsIntervalMinutes(int count) {
    return '$count minutes';
  }

  @override
  String get aprsMissingChannel =>
      'Aucun canal « APRS » n\'est configuré sur la radio connectée. Ajoutez un canal APRS pour envoyer et recevoir des messages APRS.';

  @override
  String aprsMissingRoute(String route) {
    return 'La route APRS « $route » de ce contact n\'existe plus. Les messages seront envoyés sans chemin de digipéteur jusqu\'à ce que vous mettiez à jour le contact.';
  }

  @override
  String get aprsSetup => 'Configurer';

  @override
  String get aprsTypeMessage => 'Saisissez un message...';

  @override
  String get commonYes => 'Oui';

  @override
  String get commonNo => 'Non';

  @override
  String get commonSend => 'Envoyer';

  @override
  String commonSavedTo(String path) {
    return 'Enregistré dans $path';
  }

  @override
  String commsFailedLoadImage(String error) {
    return 'Échec du chargement de l\'image : $error';
  }

  @override
  String commsFailedSaveImage(String error) {
    return 'Échec de l\'enregistrement de l\'image : $error';
  }

  @override
  String commsFailedEncodeSstv(String error) {
    return 'Échec de l\'encodage audio SSTV : $error';
  }

  @override
  String commsFailedLoadAudio(String error) {
    return 'Échec du chargement de l\'audio : $error';
  }

  @override
  String get commsUnsupportedWav => 'Fichier WAV non pris en charge ou vide.';

  @override
  String get commsSstvWebUnavailable =>
      'L\'enregistrement/la transmission d\'images SSTV n\'est pas disponible sur le Web.';

  @override
  String get commsNoRadioVoice =>
      'Aucune radio n\'est connectée pour la transmission vocale.';

  @override
  String get commsSelectImageTitle => 'Sélectionner une image pour le SSTV';

  @override
  String get commsSelectWavTitle => 'Sélectionner un fichier audio WAV';

  @override
  String get commsRecordingWebUnavailable =>
      'La lecture d\'enregistrements à partir de fichiers n\'est pas disponible sur le Web.';

  @override
  String get commsFileNoLongerExists => 'Le fichier n\'existe plus.';

  @override
  String get commsSaveAsTitle => 'Enregistrer sous';

  @override
  String get commsExportCsv => 'Enregistrer au format CSV...';

  @override
  String get commsExportTxt => 'Enregistrer au format TXT...';

  @override
  String get commsSearchHistory => 'Rechercher dans l\'historique...';

  @override
  String get commsSearchTitle => 'Rechercher dans l\'historique';

  @override
  String get commsSearchHint =>
      'Rechercher du texte, des indicatifs ou des canaux';

  @override
  String get commsSearchTypeAll => 'Tous les types';

  @override
  String get commsSearchTypeSpeech => 'Parole';

  @override
  String get commsSearchTypeMessages => 'Messages texte';

  @override
  String get commsSearchTypeMorse => 'Morse';

  @override
  String get commsSearchTypeRecordings => 'Enregistrements';

  @override
  String get commsSearchTypePictures => 'Images';

  @override
  String get commsSearchTypeOther => 'Autres';

  @override
  String get commsSearchDirectionAll => 'Re?us et envoy?s';

  @override
  String get commsSearchDirectionReceived => 'Re?us';

  @override
  String get commsSearchDirectionSent => 'Envoy?s';

  @override
  String get commsSearchAnyDate => 'Toutes les dates';

  @override
  String get commsSearchClearDates => 'Effacer les dates';

  @override
  String commsSearchMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count r?sultats',
      one: '1 r?sultat',
    );
    return '$_temp0';
  }

  @override
  String commsSearchPageResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count r?sultats sur cette page',
      one: '1 r?sultat sur cette page',
    );
    return '$_temp0';
  }

  @override
  String get commsSearchNoResults => 'Aucun enregistrement correspondant';

  @override
  String get commsSearchSaveResults => 'Enregistrer les r?sultats';

  @override
  String commsSearchExportLimited(int count) {
    return 'Seuls les $count enregistrements correspondants les plus r?cents ont ?t? enregistr?s.';
  }

  @override
  String get commsNoMessagesToSave => 'Il n\'y a aucun message à enregistrer';

  @override
  String get commsTransmitDisabledAprs =>
      'La transmission est désactivée lorsque le VFO A est réglé sur le canal APRS.';

  @override
  String get commsAprsSatelliteUseAprsTab =>
      'Suivi d\'un satellite APRS. Utilisez l\'onglet APRS pour transmettre.';

  @override
  String get commsWaitTransmission =>
      'Veuillez attendre la fin de la transmission en cours.';

  @override
  String get commsConnectRadioChat =>
      'Connectez une radio avant d\'envoyer un message de discussion.';

  @override
  String get commsEnableAudioMode =>
      'Activez l\'audio (le bouton Activer) avant d\'envoyer dans ce mode.';

  @override
  String get commsMicNotSupported =>
      'La capture du microphone n\'est pas prise en charge sur cette plateforme.';

  @override
  String get commsConnectRadioPtt =>
      'Connectez une radio avant d\'utiliser la fonction push-to-talk.';

  @override
  String get commsEnableAudioPtt =>
      'Activez l\'audio (le bouton Activer) avant d\'utiliser la fonction push-to-talk.';

  @override
  String get commsSwitchChatShare =>
      'Passez en mode Chat pour partager un canal.';

  @override
  String get commsModePtt => 'PTT';

  @override
  String get commsModeChat => 'Chat';

  @override
  String get commsModeSpeak => 'Parler';

  @override
  String get commsModeMorse => 'Morse';

  @override
  String get morseBeaconMenu => 'Balise Morse…';

  @override
  String get morseBeaconTitle => 'Balise Morse';

  @override
  String get morseBeaconInterval => 'Intervalle (minutes)';

  @override
  String get morseBeaconClear => 'Durée minimale de canal libre (secondes)';

  @override
  String morseBeaconSpeed(int wpm) {
    return 'Vitesse : $wpm mots/min';
  }

  @override
  String get morseBeaconListen => 'Écouter';

  @override
  String get morseBeaconStart => 'Démarrer la balise';

  @override
  String morseBeaconNext(String time) {
    return 'Prochaine émission dans $time';
  }

  @override
  String get morseBeaconWaiting => 'En attente d’un canal libre';

  @override
  String get morseBeaconSending => 'Émission en cours';

  @override
  String get morseBeaconSendNow => 'Envoyer maintenant';

  @override
  String get morseBeaconPreviewFailed => 'Impossible de lire l’aperçu Morse.';

  @override
  String get morseBeaconUnavailable =>
      'Sélectionnez un canal FM autorisant l’émission sur une radio connectée dont l’audio est activé.';

  @override
  String get morseBeaconFailed =>
      'L’émission a été interrompue ou a échoué. Redémarrez la balise pour réessayer.';

  @override
  String get commsModeDtmf => 'DTMF';

  @override
  String get commsRecordAudio => 'Enregistrer l\'audio';

  @override
  String get commsSendImage => 'Envoyer une image...';

  @override
  String get commsSendAudio => 'Envoyer un audio...';

  @override
  String get commsPttReleaseSettings => 'Paramètres de relâchement PTT...';

  @override
  String get commsClearHistory => 'Effacer l\'historique';

  @override
  String get commsShowImage => 'Afficher l\'image...';

  @override
  String get commsPlayRecording => 'Lire l\'enregistrement...';

  @override
  String get commsSaveAsMenu => 'Enregistrer sous...';

  @override
  String get commsShowLocation => 'Afficher la position';

  @override
  String get commsClearHistoryPrompt =>
      'Voulez-vous vraiment effacer l\'historique vocal ?';

  @override
  String get commsAudioMuted => 'L\'audio est en sourdine.';

  @override
  String get commsUnmute => 'Réactiver le son';

  @override
  String get commsDeemphasisWarning =>
      'La désaccentuation du canal VFO A est activée et dégradera les transferts de données.';

  @override
  String get commsAudioRelay => 'Relais audio';

  @override
  String get commsAudioRelayWarning =>
      'Activez le relais audio pour enregistrer la voix reçue et envoyer l\'enregistrement mis en mémoire immédiatement après la fin de la réception, afin de réaliser la fonction de relais en écho. Généralement utilisé pour le relayage depuis un point haut ou entre deux lieux non directement reliés par un tiers. S\'il est activé sur une station relais ordinaire, il provoquera une confusion dans les communications.';

  @override
  String get commsAudioRelayEnable => 'Activer';

  @override
  String get commsAudioRelayEnabledBanner =>
      'Le relais audio est activé. La radio retransmet tout ce qu\'elle reçoit.';

  @override
  String get commsAudioRelayDisable => 'Désactiver';

  @override
  String get commsPttTransmitting => 'Transmission en cours';

  @override
  String get commsPttHold => 'PTT - Maintenir pour transmettre';

  @override
  String get commsDtmfHint => 'Saisissez des chiffres DTMF (0-9, *, #)...';

  @override
  String get commsChannelInfo => 'Informations sur le canal';

  @override
  String get commsAllStarNodeTitle => 'Nœud AllStarLink';

  @override
  String get commsAllStarNodeStart => 'Démarrer le nœud';

  @override
  String get commsAllStarNodeNotConfigured =>
      'Définissez votre numéro de nœud et votre mot de passe AllStarLink dans Paramètres → AllStarLink avant d\'héberger un nœud.';

  @override
  String commsAllStarNodeControlOpNotice(String node) {
    return 'Héberger le nœud AllStarLink $node ? Cette radio relaiera tout l\'audio du réseau en RF. Vous êtes l\'opérateur de contrôle et responsable de toutes les émissions.';
  }

  @override
  String commsAllStarNodeHosting(int count) {
    return 'Hébergement du nœud AllStarLink ($count connectés)';
  }

  @override
  String get mailComposeNewTitle => 'Nouveau message';

  @override
  String get mailComposeEditTitle => 'Modifier le message';

  @override
  String get mailDiscardChanges => 'Ignorer les modifications de ce message ?';

  @override
  String get mailDiscardMessage => 'Ignorer ce message ?';

  @override
  String get mailDiscard => 'Ignorer';

  @override
  String get mailAddCc => 'Ajouter Cc';

  @override
  String get mailCc => 'Cc';

  @override
  String get mailRemoveCc => 'Supprimer Cc';

  @override
  String get mailAddContact => 'Ajouter depuis les contacts';

  @override
  String get mailContactsTitle => 'Contacts';

  @override
  String get mailNoContacts => 'Aucun contact trouvé';

  @override
  String get mailAddToContacts => 'Ajouter aux contacts';

  @override
  String get mailMessageLabel => 'Message';

  @override
  String get mailSaveDraft => 'Enregistrer le brouillon';

  @override
  String get mailAttachmentsLabel => 'Pièces jointes';

  @override
  String get mailAddAttachment => 'Ajouter une pièce jointe';

  @override
  String get mailRemoveAttachment => 'Supprimer la pièce jointe';

  @override
  String get mailSaveAttachment => 'Enregistrer la pièce jointe';

  @override
  String get mailAttachmentDropHint =>
      'Glissez-déposez des fichiers ici pour les joindre';

  @override
  String mailAttachmentReadFailed(String name) {
    return 'Échec de la lecture du fichier : $name';
  }

  @override
  String mailAttachmentSaved(String name) {
    return 'Enregistré « $name »';
  }

  @override
  String mailAttachmentLargeWarning(String size) {
    return 'Les pièces jointes volumineuses ($size) peuvent prendre beaucoup de temps à envoyer par radio.';
  }

  @override
  String get smsTitle => 'APRS SMS';

  @override
  String get smsPhoneNumber => 'Numéro de téléphone';

  @override
  String get smsAliasLabel => 'Alias';

  @override
  String get smsOperation => 'Opération';

  @override
  String get smsOpSendPhone => 'Envoyer un message à un numéro de téléphone';

  @override
  String get smsOpSendAlias => 'Envoyer un message à un alias';

  @override
  String get smsOpCreateAlias => 'Créer un alias';

  @override
  String get smsOpRemoveAlias => 'Supprimer un alias';

  @override
  String get smsOpCheckMissed => 'Vérifier les messages manqués';

  @override
  String get smsOpDeleteMissed => 'Supprimer les messages manqués';

  @override
  String get smsHelpSendPhone =>
      'Saisissez le numéro de téléphone de destination et votre message. Les numéros comptent 10 chiffres aux États-Unis, au Canada et à Porto Rico, 11 en Australie et 12 au Royaume-Uni, sans le 1 initial.';

  @override
  String get smsHelpSendAlias =>
      'Saisissez un alias que vous avez créé précédemment et votre message.';

  @override
  String get smsHelpCreateAlias =>
      'Créez un alias court pour un numéro de téléphone afin de ne pas avoir à le saisir à chaque fois. Utilisez un numéro à 10 chiffres sans le 1 initial (Royaume-Uni : 12 chiffres).';

  @override
  String get smsHelpRemoveAlias =>
      'Supprimez un alias que vous avez créé précédemment. Le numéro de téléphone doit correspondre à celui utilisé pour le créer.';

  @override
  String get smsHelpCheckMissed =>
      'Demandez à la passerelle de renvoyer les messages que vous auriez manqués. Aucune autre saisie n\'est nécessaire.';

  @override
  String get smsHelpDeleteMissed =>
      'Supprimez tous les messages manqués en file d\'attente pour votre indicatif, y compris tous les SSID. Cette action est irréversible.';

  @override
  String get smsIntro =>
      'Vous pouvez envoyer des SMS vers des téléphones aux États-Unis, à Porto Rico, au Canada, en Australie et au Royaume-Uni, à condition que le numéro ait déjà accepté le service. Vous pouvez vous inscrire sur : ';

  @override
  String get locationTitle => 'Position';

  @override
  String get beaconIntro =>
      'Modifiez la façon dont la radio diffuse des informations sur elle-même, notamment la position, la tension et un message personnalisé. Les autres stations à proximité pourront voir ces informations.';

  @override
  String beaconRadio(String name) {
    return 'Radio : $name';
  }

  @override
  String get beaconSection => 'Balise';

  @override
  String get beaconPacketFormat => 'Format de paquet';

  @override
  String get beaconInterval => 'Intervalle de balise';

  @override
  String get beaconAprsCallsign => 'Indicatif APRS';

  @override
  String get beaconCallsignHint => 'Indicatif - ID de station';

  @override
  String get beaconCallsignInvalid =>
      'Saisissez un indicatif et un ID de station valides (ex. W1AW-5)';

  @override
  String get beaconAprsMessage => 'Message APRS';

  @override
  String get beaconAprsPath => 'Route APRS';

  @override
  String get beaconAprsPathInvalid =>
      'Saisissez une ou deux stations valides séparées par une virgule (ex. WIDE1-1,WIDE2-1)';

  @override
  String get beaconShareLocation => 'Partager la position';

  @override
  String get beaconSendVoltage => 'Envoyer la tension';

  @override
  String get beaconAllowPositionCheck =>
      'Autoriser la vérification de position';

  @override
  String get beaconSmartBeacon => 'Balise intelligente';

  @override
  String get beaconChannelCurrent => 'Actuel (non recommandé)';

  @override
  String beaconEverySeconds(int n) {
    return 'Toutes les $n secondes';
  }

  @override
  String beaconEveryMinutes(int n) {
    return 'Toutes les $n minutes';
  }

  @override
  String get xaraSettingsTitle => 'Paramètres XARA';

  @override
  String get xaraSettingsKeyUp => 'Silence avant émission (ms)';

  @override
  String get xaraSettingsKeyUpHelp =>
      'Silence avant chaque salve pour que la radio puisse passer en émission et que le squelch de la station distante puisse s\'ouvrir.';

  @override
  String get xaraSettingsLatency => 'Latence de transmission (ms)';

  @override
  String get xaraSettingsLatencyHelp =>
      'Délai entre la transmission de l\'audio à la radio et sa réception par la station distante. N\'incluez pas le silence avant émission ; XARA l\'ajoute automatiquement. Une latence trop faible peut entraîner des réponses manquées.';

  @override
  String xaraSettingsDefaultMs(int value) {
    return 'Par défaut : $value ms. Plage : 0-5000 ms.';
  }

  @override
  String get xaraSettingsTimingInvalid =>
      'Saisissez un nombre entier entre 0 et 5000.';

  @override
  String get xaraSettingsLinkWarning =>
      'Ces paramètres s\'appliquent à toutes les radios XARA. L\'enregistrement de délais modifiés déconnecte toutes les liaisons XARA actives.';

  @override
  String get xaraSettingsRestoreDefaults => 'Rétablir les valeurs par défaut';

  @override
  String get xaraSettingsSave => 'Enregistrer';

  @override
  String get data2gSettingsTitle => 'Paramètres Data2G FM';

  @override
  String get data2gSettingsLatencyHelp =>
      'Délai entre la transmission de l\'audio à la radio et sa réception par la station distante. N\'incluez pas le silence avant émission ; Data2G l\'ajoute automatiquement. Une latence trop faible peut entraîner des réponses manquées.';

  @override
  String get data2gSettingsApplyNote =>
      'Ces paramètres s\'appliquent à toutes les radios Data2G FM et prennent effet immédiatement, sans interrompre une liaison active.';

  @override
  String get assConnectTerminal => 'Se connecter à la station Terminal';

  @override
  String get assConnectBbs => 'Se connecter à la station BBS';

  @override
  String get assConnectWinlink => 'Se connecter à la passerelle Winlink';

  @override
  String get assConnectStation => 'Se connecter à la station';

  @override
  String get assNew => 'Nouveau…';

  @override
  String get attSelectFile => 'Sélectionner un fichier à partager';

  @override
  String get attCompressing => 'Compression...';

  @override
  String get attTitle => 'Ajouter un fichier torrent';

  @override
  String get attSelect => 'Sélectionner...';

  @override
  String get attDescriptionOptional => 'Description (facultative)';

  @override
  String get stationTitleVoice => 'Station vocale';

  @override
  String get stationTitleAprs => 'Station APRS';

  @override
  String get stationTitleTerminal => 'Station terminal';

  @override
  String get stationTitleWinlink => 'Passerelle Winlink';

  @override
  String get stationTitleGeneric => 'Station';

  @override
  String get stationTitleSms => 'Contact SMS / téléphone';

  @override
  String get stationTitleEmail => 'Contact e-mail';

  @override
  String get stationPhoneNumber => 'Numéro de téléphone';

  @override
  String get stationEmail => 'Adresse e-mail';

  @override
  String get stationInvalidEmail => 'Adresse e-mail invalide';

  @override
  String get contactAvatarCustomize => 'Personnaliser l\'avatar';

  @override
  String get contactAvatarChooseLogo => 'Choisir un logo...';

  @override
  String get contactAvatarChooseImage => 'Choisir une image...';

  @override
  String get contactAvatarPaste => 'Coller';

  @override
  String get contactAvatarReset => 'Réinitialiser par défaut';

  @override
  String get contactAvatarCropTitle => 'Recadrer l\'image';

  @override
  String get contactAvatarImageError => 'Impossible de charger l\'image';

  @override
  String get stationTypeOptionVoice => 'Station vocale / générique';

  @override
  String get stationTypeLabel => 'Type de station';

  @override
  String get stationAprsRoute => 'Route APRS';

  @override
  String get stationUseAuth => 'Utiliser l\'authentification des messages';

  @override
  String get stationAuthPassword => 'Mot de passe d\'authentification';

  @override
  String get stationPasswordRequired => 'Mot de passe requis';

  @override
  String get stationTerminalProtocol => 'Protocole terminal';

  @override
  String get stationAx25Destination => 'Destination AX.25 (ex. CALL-1)';

  @override
  String get stationAx25Invalid => 'Adresse AX.25 non valide';

  @override
  String get stationAx25Path => 'Chemin digipeater (ex. RELAY-1,WIDE1-1)';

  @override
  String get stationAx25PathInvalid =>
      'Chemin digipeater non valide (8 sauts max.)';

  @override
  String get stationModem => 'Modem';

  @override
  String get apdTitle => 'Détails du paquet APRS';

  @override
  String get apdCopyAll => 'Tout copier';

  @override
  String get apdCopyValue => 'Copier la valeur';

  @override
  String get apdValueCopied => 'Valeur copiée';

  @override
  String get apdAllValuesCopied => 'Toutes les valeurs copiées';

  @override
  String get apdNoDetails => 'Aucun détail disponible.';

  @override
  String get apdShowLocation => 'Afficher l\'emplacement...';

  @override
  String get acfgTitle => 'Configurer le canal APRS';

  @override
  String get acfgIntro =>
      'La fréquence APRS varie selon la région du monde. Utilisez ce site pour trouver la fréquence appropriée afin de configurer le canal APRS.';

  @override
  String get acfgConfiguration => 'Configuration APRS';

  @override
  String get acfgFrequency => 'Fréquence';

  @override
  String get acfgFrequencyHint =>
      '144.39 en Amérique du Nord\n144.80 en Europe';

  @override
  String get acfgChannelOverwritten => 'Le canal sélectionné sera écrasé';

  @override
  String get sstvSendTitle => 'Envoyer une image SSTV';

  @override
  String sstvSendTitleNamed(String name) {
    return 'Envoyer une image SSTV - $name';
  }

  @override
  String get sstvMode => 'Mode :';

  @override
  String get sstvDragCrop => 'Faites glisser la photo pour ajuster le cadrage.';

  @override
  String get sstvDragText =>
      'Touchez le texte pour le sélectionner ou faites-le glisser pour le déplacer.';

  @override
  String get sstvAddText => 'Ajouter du texte';

  @override
  String get sstvOverlayText => 'Texte superposé';

  @override
  String get sstvFont => 'Police';

  @override
  String get sstvFontSans => 'Sans empattement';

  @override
  String get sstvFontSerif => 'Avec empattement';

  @override
  String get sstvFontMono => 'À chasse fixe';

  @override
  String get sstvFontSize => 'Taille du texte';

  @override
  String get sstvTextColor => 'Couleur du texte';

  @override
  String get sstvBackgroundColor => 'Couleur de fond';

  @override
  String get sstvBackgroundOpacity => 'Opacité du fond';

  @override
  String get sstvRenderFailed =>
      'Impossible de préparer l’image. Veuillez réessayer.';

  @override
  String sstvTransmitTime(String time) {
    return 'Temps de transmission : ~$time';
  }

  @override
  String get msgdTitle => 'Détails du message';

  @override
  String get msgdFieldType => 'Type';

  @override
  String get msgdFieldDirection => 'Direction';

  @override
  String get msgdFieldTime => 'Heure';

  @override
  String get msgdFieldSource => 'Source';

  @override
  String get msgdFieldReceiver => 'Destinataire';

  @override
  String get msgdFieldDuration => 'Durée';

  @override
  String get msgdFieldLatitude => 'Latitude';

  @override
  String get msgdFieldLongitude => 'Longitude';

  @override
  String get msgdFieldMessage => 'Message';

  @override
  String get msgdFieldFile => 'Fichier';

  @override
  String get msgdDirReceived => 'Reçu';

  @override
  String get msgdDirSent => 'Envoyé';

  @override
  String get msgdTypeVoice => 'Voix';

  @override
  String get msgdTypeVoiceClip => 'Clip vocal';

  @override
  String get msgdTypeRecording => 'Enregistrement';

  @override
  String get msgdTypeSstvPicture => 'Image SSTV';

  @override
  String get msgdTypeIdentification => 'Identification';

  @override
  String get msgdTypeChatMessage => 'Message de discussion';

  @override
  String get msgdTypeAx25Packet => 'Paquet AX.25';

  @override
  String get rpbFailedToLoad => 'Échec du chargement de l\'enregistrement.';

  @override
  String get ivwFailedToLoad => 'Échec du chargement de l\'image.';

  @override
  String get rawTitle => 'Commande radio brute';

  @override
  String get rawCommand => 'Commande';

  @override
  String get rawHexPayload => 'Charge utile HEX (facultative)';

  @override
  String get rawResponse => 'Réponse';

  @override
  String get identTitle => 'Paramètres de relâchement PTT';

  @override
  String get identDescription =>
      'Si activé, envoie votre indicatif et/ou vos informations de localisation chaque fois que vous relâchez le PTT sur le canal sur lequel vous transmettez.';

  @override
  String get identCallsignHint => 'Saisir l\'indicatif - ID de station';

  @override
  String get identCallsignDisplayNote =>
      'L\'indicatif saisi ici s\'affiche sur l\'écran de la radio.';

  @override
  String get identSendCallsign => 'Envoyer l\'indicatif';

  @override
  String get identSendPosition => 'Envoyer la position';

  @override
  String get commonOn => 'Activé';

  @override
  String get commonOff => 'Désactivé';

  @override
  String get commonNone => 'Aucun';

  @override
  String chChannelNumber(int n) {
    return 'Canal $n';
  }

  @override
  String chChShort(int n) {
    return 'Canal $n';
  }

  @override
  String get chMoreSettings => 'Plus de paramètres';

  @override
  String get chMore => 'Plus';

  @override
  String get chChannelNameHint => 'Nom du canal';

  @override
  String get chFrequencyMhz => 'Fréquence (MHz)';

  @override
  String get chReceiveMhz => 'Réception (MHz)';

  @override
  String get chTransmitMhz => 'Émission (MHz)';

  @override
  String get chMode => 'Mode';

  @override
  String get chPower => 'Puissance';

  @override
  String get chBandwidth => 'Largeur de bande';

  @override
  String get chReceiveTone => 'Tonalité de réception (CTCSS / DCS)';

  @override
  String get chTransmitTone => 'Tonalité d\'émission (CTCSS / DCS)';

  @override
  String get chDisableTransmit => 'Désactiver l\'émission';

  @override
  String get chMute => 'Muet';

  @override
  String get chScan => 'Balayage';

  @override
  String get chTalkAround => 'Mode direct';

  @override
  String get chDeemphasis => 'Désaccentuation';

  @override
  String get chPowerHigh => 'Élevée';

  @override
  String get chPowerMedium => 'Moyenne';

  @override
  String get chPowerLow => 'Faible';

  @override
  String get chBandwidthWide => '25 KHz large';

  @override
  String get chBandwidthNarrow => '12.5 KHz étroite';

  @override
  String get channelImportFetching =>
      'Récupération du canal depuis la page web…';

  @override
  String get channelImportUnsupportedSite =>
      'Ce site web n\'est pas pris en charge pour l\'importation de canaux.';

  @override
  String get channelImportFetchFailed =>
      'Impossible de télécharger la page web.';

  @override
  String get channelImportParseFailed =>
      'Impossible de trouver les détails du canal sur cette page.';

  @override
  String get chClearTitle => 'Effacer le canal';

  @override
  String chClearConfirm(int n) {
    return 'Effacer le canal $n ?\n\nCeci supprime la fréquence, le nom et les paramètres de cet emplacement sur la radio.';
  }

  @override
  String get cdRxFrequency => 'Fréquence RX';

  @override
  String get cdTxFrequency => 'Fréquence TX';

  @override
  String get cdRxModulation => 'Modulation RX';

  @override
  String get cdTxModulation => 'Modulation TX';

  @override
  String get cdRxTone => 'Tonalité RX';

  @override
  String get cdTxTone => 'Tonalité TX';

  @override
  String get cdTxDisabled => 'Émission désactivée';

  @override
  String get cdTalkAround => 'Mode direct';

  @override
  String get cdEmpty => '(vide)';

  @override
  String get cdBandwidthWide => '25 kHz (large)';

  @override
  String get cdBandwidthNarrow => '12.5 kHz (étroite)';

  @override
  String get gpsDetailsTitle => 'Détails GPS';

  @override
  String get gpsDisabled => 'GPS désactivé';

  @override
  String get gpsLock => 'Verrouillage GPS';

  @override
  String get gpsNoLock => 'Aucun verrouillage GPS';

  @override
  String get mdbgTitle => 'Trafic Winlink';

  @override
  String get mdbgNoTraffic => 'Aucun trafic pour le moment.';

  @override
  String get fwTitle => 'Mise à jour du micrologiciel de la radio';

  @override
  String get fwPendingUpdatePrompt =>
      'Une autre image de micrologiciel est déjà en attente sur cette radio. Abandonner cette mise à jour et transférer l\'image sélectionnée à la place ? Gardez la radio allumée et désactivez le Bluetooth des téléphones à proximité pendant la mise à jour.';

  @override
  String get fwPendingKeep => 'Conserver la mise à jour en attente';

  @override
  String get fwPendingReplace => 'Abandonner et remplacer';

  @override
  String get fwPendingPreserved =>
      'La mise à jour du micrologiciel en attente a été conservée. Aucune image de remplacement n\'a été transférée.';

  @override
  String get fwStatusInitial =>
      'Recherchez une mise à jour du micrologiciel en ligne, ou chargez un fichier de micrologiciel depuis le disque.';

  @override
  String get fwErrNotConnected => 'La radio n\'est pas connectée.';

  @override
  String get fwErrNoDeviceInfo =>
      'Les informations de l\'appareil radio ne sont pas encore disponibles.';

  @override
  String get fwStatusChecking =>
      'Recherche d\'une mise à jour du micrologiciel…';

  @override
  String get fwErrNoServerInfo =>
      'Le serveur du fournisseur n\'a pas renvoyé d\'informations sur le micrologiciel.';

  @override
  String fwUpdateAvailable(String version) {
    return 'Une mise à jour du micrologiciel est disponible $version. Consultez les notes de version ci-dessous, puis téléchargez pour mettre à jour.';
  }

  @override
  String fwErrCheckFailed(String error) {
    return 'Échec de la recherche de mise à jour : $error';
  }

  @override
  String get fwPickTitle => 'Sélectionner un fichier de micrologiciel';

  @override
  String fwLoaded(String name, String size, String md5) {
    return '$name chargé : $size (MD5 $md5…).';
  }

  @override
  String fwErrLoadFailed(String error) {
    return 'Impossible de charger le fichier de micrologiciel : $error';
  }

  @override
  String get fwSaveTitle => 'Enregistrer le fichier de micrologiciel';

  @override
  String fwSavedTo(String path) {
    return 'Micrologiciel enregistré dans $path';
  }

  @override
  String fwErrSaveFailed(String error) {
    return 'Impossible d\'enregistrer le fichier de micrologiciel : $error';
  }

  @override
  String get fwStatusDownloading =>
      'Téléchargement et assemblage du micrologiciel…';

  @override
  String get fwProgressStarting => 'Démarrage…';

  @override
  String fwReady(String size, String md5) {
    return 'Micrologiciel prêt : $size (MD5 $md5…).';
  }

  @override
  String fwErrDownloadFailed(String error) {
    return 'Échec du téléchargement : $error';
  }

  @override
  String get fwStatusWriting =>
      'Écriture du micrologiciel sur la radio. Ne l\'éteignez pas.';

  @override
  String get fwProgressTransferring => 'Transfert…';

  @override
  String fwErrTransferFailed(String error) {
    return 'Échec du transfert du micrologiciel : $error';
  }

  @override
  String get fwStatusRebooting => 'La radio redémarre. Reconnexion…';

  @override
  String get fwProgressWaitingRestart =>
      'En attente du redémarrage de la radio…';

  @override
  String fwErrReconnectFailed(String error) {
    return 'Échec de la reconnexion après le redémarrage : $error';
  }

  @override
  String get fwErrReconnectNull =>
      'Impossible de se reconnecter à la radio après son redémarrage. Le micrologiciel a été transféré mais non confirmé. Reconnectez-vous manuellement et réessayez.';

  @override
  String get fwStatusFinalising => 'Finalisation de la mise à jour…';

  @override
  String get fwProgressConfirming => 'Confirmation…';

  @override
  String fwErrConfirmFailed(String error) {
    return 'Échec de la confirmation de la mise à jour : $error';
  }

  @override
  String get fwStatusComplete =>
      'Mise à jour du micrologiciel terminée ! La radio exécute maintenant le nouveau micrologiciel.';

  @override
  String get fwProgressDownloadPatch => 'Téléchargement du correctif';

  @override
  String get fwProgressDownloadBase => 'Téléchargement de l\'image de base';

  @override
  String get fwProgressAssemble => 'Assemblage du micrologiciel';

  @override
  String fwProgressBytes(String label, String done, String total) {
    return '$label ($done / $total)';
  }

  @override
  String fwProgressTransferringBytes(String done, String total) {
    return 'Transfert ($done / $total)';
  }

  @override
  String fwCurrentFirmware(String version) {
    return 'Micrologiciel actuel : $version';
  }

  @override
  String get fwErrGeneric => 'Une erreur s\'est produite.';

  @override
  String get fwIdleDisclosure =>
      'La vérification en ligne contacte le serveur du fournisseur de la radio (rpc.benshikj.com) et n\'envoie que l\'identifiant de produit de votre radio. Rien n\'est envoyé tant que vous n\'appuyez pas sur Rechercher une mise à jour.';

  @override
  String get fwWhatsNew => 'Nouveautés';

  @override
  String get fwConfirmWarning =>
      'Avertissement : gardez la radio allumée, chargée et à portée Bluetooth pendant tout le processus. La radio redémarrera en cours de route. Interrompre la mise à jour peut nécessiter une récupération manuelle.';

  @override
  String get fwFromFile => 'Depuis un fichier…';

  @override
  String get fwCheckForUpdate => 'Rechercher une mise à jour';

  @override
  String get fwDownload => 'Télécharger';

  @override
  String get fwSave => 'Enregistrer…';

  @override
  String get fwFlashNow => 'Flasher maintenant';

  @override
  String get fwRetry => 'Réessayer';

  @override
  String get wxTitle => 'Demander un bulletin météo';

  @override
  String get wxIntro => 'Demandez un bulletin météo via APRS. ';

  @override
  String get wxLocation => 'Emplacement';

  @override
  String get wxLocationHelper =>
      'Ville/état US ou code postal US, ou coordonnées 41.123/-121.334';

  @override
  String get wxTime => 'Moment';

  @override
  String get wxReport => 'Rapport';

  @override
  String get wxToday => 'Aujourd\'hui';

  @override
  String get wxTonight => 'Ce soir';

  @override
  String get wxTomorrow => 'Demain';

  @override
  String get wxTomorrowNight => 'Demain soir';

  @override
  String get wxMonday => 'Lundi';

  @override
  String get wxMondayNight => 'Lundi soir';

  @override
  String get wxTuesday => 'Mardi';

  @override
  String get wxTuesdayNight => 'Mardi soir';

  @override
  String get wxWednesday => 'Mercredi';

  @override
  String get wxWednesdayNight => 'Mercredi soir';

  @override
  String get wxThursday => 'Jeudi';

  @override
  String get wxThursdayNight => 'Jeudi soir';

  @override
  String get wxFriday => 'Vendredi';

  @override
  String get wxFridayNight => 'Vendredi soir';

  @override
  String get wxSaturday => 'Samedi';

  @override
  String get wxSaturdayNight => 'Samedi soir';

  @override
  String get wxSunday => 'Dimanche';

  @override
  String get wxSundayNight => 'Dimanche soir';

  @override
  String get wxReportBrief => 'Bref, Prévision courte, US uniquement';

  @override
  String get wxReportFull => 'Complet, Prévision plus détaillée, US uniquement';

  @override
  String get wxReportCurrent =>
      'Actuel, Station NWS la plus proche, US uniquement';

  @override
  String get wxReportMetar => 'METAR, Station OACI au format METAR';

  @override
  String get wxReportCwop => 'CWOP, Station CWOP la plus proche';

  @override
  String get cslViewCallsign => 'Rechercher l\'indicatif...';

  @override
  String get cslAddContact => 'Ajouter comme contact';

  @override
  String get cslTitle => 'Recherche d\'indicatif';

  @override
  String cslLookingUp(String callsign) {
    return 'Recherche de $callsign...';
  }

  @override
  String cslNotFound(String callsign) {
    return 'Aucun enregistrement trouvé pour $callsign.';
  }

  @override
  String get cslNoDatabase =>
      'Aucune base de données d\'indicatifs n\'est installée. Téléchargez-la dans les paramètres pour activer la recherche hors ligne.';

  @override
  String get cslUnsupported =>
      'La recherche d\'indicatifs hors ligne n\'est pas disponible sur cette plateforme.';

  @override
  String get cslFieldCallsign => 'Indicatif';

  @override
  String get cslFieldName => 'Nom';

  @override
  String get cslFieldClass => 'Classe de licence';

  @override
  String get cslFieldStatus => 'Statut';

  @override
  String get cslFieldLocation => 'Emplacement';

  @override
  String get cslFieldExpires => 'Expiration';

  @override
  String get cslFieldCountry => 'Pays';

  @override
  String get cslFieldContinent => 'Continent';

  @override
  String get cslFieldQualifications => 'Qualifications';

  @override
  String get cslUsDetails => 'Détails de la licence américaine';

  @override
  String get cslCaDetails => 'Détails de la licence canadienne';

  @override
  String get cslSourceUs => 'États-Unis (FCC)';

  @override
  String get cslSourceCanada => 'Canada (ISED)';

  @override
  String get cslSectionTitle => 'Base de données d\'indicatifs';

  @override
  String get cslButtonDatabases => 'Bases de données';

  @override
  String get cslButtonLookup => 'Recherche';

  @override
  String get cslSectionIntro =>
      'Recherche hors ligne des indicatifs radioamateurs américains à partir des données de la base de licences de la FCC.';

  @override
  String get cslNotInstalled => 'Non installée';

  @override
  String cslInstalledInfo(String version) {
    return '$version';
  }

  @override
  String get cslDownload => 'Télécharger';

  @override
  String get cslUpdate => 'Rechercher une mise à jour';

  @override
  String get cslDelete => 'Supprimer';

  @override
  String cslDownloading(String percent) {
    return 'Téléchargement $percent %';
  }

  @override
  String get cslInstalling => 'Installation...';

  @override
  String get cslUpToDate => 'La base de données d\'indicatifs est à jour.';

  @override
  String get cslUpToDateButton => 'À jour';

  @override
  String cslDownloadFailed(String error) {
    return 'Échec du téléchargement : $error';
  }

  @override
  String get cslDeleteTitle => 'Supprimer la base de données d\'indicatifs';

  @override
  String get cslDeleteMessage =>
      'Supprimer la base de données d\'indicatifs téléchargée ? Vous pourrez la télécharger à nouveau plus tard.';

  @override
  String get cslAutoUpdateWifi => 'Mise à jour automatique en Wi-Fi';

  @override
  String get cslAutoUpdateWifiSubtitle =>
      'Maintenez automatiquement à jour les bases de données installées, uniquement en Wi-Fi ou par connexion filaire, afin d\'éviter les frais de données mobiles.';

  @override
  String get settingsWinlinkGatewayDbTitle =>
      'Répertoire de passerelles hors ligne';

  @override
  String get settingsWinlinkGatewayDbInfo =>
      'Téléchargez une petite liste hors ligne des passerelles Winlink pour trouver les stations proches et leurs fréquences sur la carte.';

  @override
  String settingsWinlinkGatewayDbInstalled(String version, int count) {
    return 'Installé : $version ($count passerelles)';
  }

  @override
  String get settingsWinlinkGatewayDbNotInstalled => 'Non installé';

  @override
  String get settingsWinlinkGatewayDbDownload => 'Télécharger';

  @override
  String get settingsWinlinkGatewayDbUpdated =>
      'Répertoire des passerelles mis à jour.';

  @override
  String get settingsWinlinkGatewayDbUpToDate => 'Déjà à jour.';

  @override
  String settingsWinlinkGatewayDbFailed(String error) {
    return 'Échec du téléchargement : $error';
  }

  @override
  String get settingsWinlinkGatewayDbAuto => 'Maintenir à jour automatiquement';

  @override
  String get settingsWinlinkGatewayDbAutoSubtitle =>
      'Actualiser en arrière-plan via Wi-Fi ou connexion filaire.';

  @override
  String radioTransmitStalled(int seconds) {
    return 'Le paquet de données n\'a pas été transmis après $seconds secondes. Le canal est peut-être occupé. Cela se produit souvent lorsque le squelch est réglé trop bas (par exemple 0) : la radio ne détecte alors jamais de canal libre. Essayez d\'augmenter le niveau de squelch.';
  }

  @override
  String get tabMessaging => 'Messagerie';

  @override
  String get meshAllMessages => 'Tous les messages MeshCore';

  @override
  String get meshConnectionMenu => 'Connexion MeshCore...';

  @override
  String get meshConnectionTitle => 'Connexion MeshCore';

  @override
  String get meshUser => 'Utilisateur MeshCore';

  @override
  String get meshGroup => 'Groupe';

  @override
  String get meshAddGroupTitle => 'Ajouter un groupe MeshCore';

  @override
  String get meshName => 'Nom';

  @override
  String get meshPublicKey => 'Clé publique';

  @override
  String get meshPublicKeyHint => '64 chiffres hexadécimaux';

  @override
  String get meshKnownUsers => 'Utilisateurs connus de la radio MeshCore';

  @override
  String get meshInvalidPublicKey =>
      'Saisissez une clé publique de 64 chiffres hexadécimaux.';

  @override
  String get meshInvalidName => 'Saisissez un nom.';

  @override
  String get meshGroupType => 'Type de groupe';

  @override
  String get meshGroupPublic => 'Public';

  @override
  String get meshGroupHashtag => 'Hashtag';

  @override
  String get meshGroupPrivate => 'Privé';

  @override
  String get meshGroupPublicHelp =>
      'Le canal public bien connu. Tout le monde peut le lire.';

  @override
  String get meshGroupHashtagHelp =>
      'Chiffré sur les ondes, mais toute personne qui connaît ou devine le nom peut le lire.';

  @override
  String get meshGroupPrivateHelp =>
      'Seules les personnes qui possèdent la clé secrète peuvent le lire. Partagez la clé en privé.';

  @override
  String get meshDefaultFloodScope =>
      'Portée de diffusion par défaut de l\'appareil';

  @override
  String get meshDefaultFloodScopeHelp =>
      'Définit la région de diffusion par défaut de la radio pour les annonces et les messages directs diffusés. Laissez vide pour envoyer sans portée.';

  @override
  String get meshRegionNameHint => 'Nom de région, par ex. #pt-lisboa';

  @override
  String get meshRegionScope => 'Portée de diffusion';

  @override
  String get meshScopeDefault => 'Utiliser la portée par défaut de l\'appareil';

  @override
  String get meshScopeRegion => 'Région';

  @override
  String get meshScopeUnscoped => 'Sans portée';

  @override
  String get meshRegionScopeHelp =>
      'Un message avec portée est remis uniquement aux répéteurs et destinataires qui reconnaissent cette région. Utilisez le même nom de région que les autres participants.';

  @override
  String get meshScopeNameRequired => 'Saisissez un nom de région.';

  @override
  String get meshSecret => 'Clé secrète';

  @override
  String get meshSecretHint => '32 chiffres hexadécimaux';

  @override
  String get meshInvalidSecret =>
      'Saisissez une clé secrète de 32 chiffres hexadécimaux.';

  @override
  String get meshGenerate => 'Générer';

  @override
  String get meshScan => 'Rechercher';

  @override
  String get meshScanning => 'Recherche...';

  @override
  String get meshNoDevices =>
      'Aucun appareil MeshCore trouvé. Vérifiez que la radio compagnon est allumée et qu\'elle n\'est pas connectée à un autre téléphone ou ordinateur.';

  @override
  String get meshPin => 'PIN';

  @override
  String get meshPinHint =>
      'Affiché sur l\'écran de l\'appareil, ou 123456 s\'il n\'a pas d\'écran';

  @override
  String get meshPinSystemPrompt =>
      'Lors de la première connexion, votre système demande le PIN affiché sur l\'appareil MeshCore (123456 s\'il n\'a pas d\'écran).';

  @override
  String get meshBluetooth => 'Bluetooth';

  @override
  String get meshUsb => 'USB';

  @override
  String get meshWifi => 'Wi-Fi';

  @override
  String get meshSerialPort => 'Port série';

  @override
  String get meshNoSerialPorts =>
      'Aucun port série trouvé. Connectez l\'appareil MeshCore avec un câble USB.';

  @override
  String get meshUsbHelp =>
      'Nécessite le micrologiciel compagnon MeshCore pour USB.';

  @override
  String get meshHost => 'Nom d\'hôte ou adresse IP';

  @override
  String get meshTcpPort => 'Port';

  @override
  String get meshInvalidHost =>
      'Saisissez un nom d\'hôte ou une adresse IP valide.';

  @override
  String get meshInvalidPort => 'Saisissez un port entre 1 et 65535.';

  @override
  String get meshWifiHelp =>
      'Nécessite le micrologiciel compagnon MeshCore pour Wi-Fi. Le port par défaut est 5000.';

  @override
  String get meshForgetPairing => 'Oublier l\'appairage';

  @override
  String get meshSendAdvert => 'Envoyer une annonce';

  @override
  String get meshRefresh => 'Actualiser';

  @override
  String get meshAutoConnect => 'Se reconnecter automatiquement au démarrage';

  @override
  String get meshStatusDisconnected => 'Déconnecté';

  @override
  String get meshStatusPairing => 'Appairage...';

  @override
  String get meshStatusConnecting => 'Connexion...';

  @override
  String get meshStatusSyncing => 'Synchronisation...';

  @override
  String get meshStatusConnected => 'Connecté';

  @override
  String get meshStatusError => 'Échec de la connexion';

  @override
  String get meshDevice => 'Appareil';

  @override
  String get meshFirmware => 'Micrologiciel';

  @override
  String get meshRadio => 'Radio';

  @override
  String get meshBattery => 'Batterie';

  @override
  String get meshCopyPublicKey => 'Copier la clé publique';

  @override
  String get meshNotConnected => 'MeshCore n\'est pas connecté.';

  @override
  String get meshTypeMessage => 'Saisissez un message MeshCore...';

  @override
  String get meshInsertEmoji => 'Insérer un emoji';

  @override
  String get meshEmojiSmileys => 'Smileys';

  @override
  String get meshEmojiNature => 'Nature';

  @override
  String get meshEmojiObjects => 'Objets';

  @override
  String get meshEmojiSymbols => 'Symboles';

  @override
  String meshBytesLeft(int count) {
    return '$count octets restants';
  }

  @override
  String get meshResend => 'Renvoyer';

  @override
  String get meshRemoveGroup => 'Retirer le groupe de la radio';

  @override
  String get meshDirect => 'Direct';

  @override
  String meshHops(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sauts',
      one: '1 saut',
    );
    return '$_temp0';
  }

  @override
  String meshActionFailed(String error) {
    return 'MeshCore : $error';
  }

  @override
  String get meshErrorSelectedRadioChanged =>
      'La radio sélectionnée a changé. Réessayez.';

  @override
  String get meshErrorInvalidChannelIndex =>
      'L’indice du canal n’est pas valide.';

  @override
  String get meshErrorNotPaired => 'L’appareil n’est pas jumelé.';

  @override
  String get meshErrorMessageNotRetryable =>
      'Ce message ne peut pas être renvoyé pour le moment.';

  @override
  String get meshErrorHostAcceptTimeout =>
      'Délai dépassé en attendant que l’hôte accepte le message.';

  @override
  String get meshAdvertSent => 'Annonce envoyée.';

  @override
  String get meshPairingForgotten =>
      'Appairage supprimé. Saisissez le PIN lors de la prochaine connexion.';

  @override
  String get meshClearPrompt =>
      'Effacer tous les messages MeshCore ? Cette action est irréversible.';

  @override
  String meshRemoveGroupPrompt(String name) {
    return 'Retirer le groupe « $name » de la radio MeshCore ? Son historique des messages est conservé.';
  }

  @override
  String get meshDetailsTitle => 'Détails du message MeshCore';

  @override
  String get meshDetailType => 'Type';

  @override
  String get meshDirectMessage => 'Message direct';

  @override
  String get meshGroupMessage => 'Message de groupe';

  @override
  String get meshDetailConversation => 'Conversation';

  @override
  String get meshDetailFrom => 'De';

  @override
  String get meshDetailTo => 'À';

  @override
  String get meshDetailKeyPrefix => 'Préfixe de clé';

  @override
  String get meshDetailTime => 'Heure';

  @override
  String get meshDetailSenderTime => 'Heure de l\'expéditeur';

  @override
  String get meshDetailRoute => 'Route';

  @override
  String get meshDetailRegionScope => 'Portée régionale';

  @override
  String get meshRegionScopeUnknown =>
      'Inconnue (paquet correspondant non reçu)';

  @override
  String get meshRegionUnscoped => 'Sans portée';

  @override
  String meshRegionScopedUnknown(String code) {
    return 'Avec portée (région inconnue ; code $code)';
  }

  @override
  String get meshDetailDelivery => 'Remise';

  @override
  String get meshDetailLength => 'Longueur';

  @override
  String meshDetailBytes(int count) {
    return '$count octets';
  }

  @override
  String get meshDetailMessage => 'Message';

  @override
  String get meshUnverified => 'non vérifié';

  @override
  String get meshDeliveryPending => 'En attente';

  @override
  String get meshDeliverySent => 'Envoyé';

  @override
  String get meshDeliveryDelivered => 'Remis';

  @override
  String get meshDeliveryFailed => 'Échec';

  @override
  String get meshDeliveryReceived => 'Reçu';

  @override
  String get vfoDialogTitle => 'Mode fréquence';

  @override
  String get vfoDialogChannelMode => 'Mode canal';

  @override
  String get vfoDialogFrequency => 'Fréquence (MHz)';

  @override
  String get vfoDialogModulation => 'Modulation';

  @override
  String get vfoDialogBandwidth => 'Largeur de bande';

  @override
  String get vfoDialogStep => 'Pas';

  @override
  String vfoDialogAllowed(String ranges) {
    return 'Autorisé : $ranges';
  }

  @override
  String get vfoDialogOutOfRange => 'Hors de la plage autorisée de la radio';

  @override
  String get vfoDialogTune => 'Accorder';

  @override
  String get vfoDialogExit => 'Quitter le mode fréquence';

  @override
  String get vfoDialogStepDown => 'Pas vers le bas';

  @override
  String get vfoDialogStepUp => 'Pas vers le haut';

  @override
  String get vfoDialogSavedHeader => 'Fréquences enregistrées';

  @override
  String get vfoDialogSaveTooltip => 'Enregistrer la fréquence actuelle';

  @override
  String get vfoDialogNoSaved => 'Aucune fréquence enregistrée';

  @override
  String get vfoDialogNameTitle => 'Nom de la fréquence';

  @override
  String get rpbSearchProgress => 'Recherche sur RepeaterBook…';

  @override
  String rpbSearchFailed(String details) {
    return 'Échec de la recherche RepeaterBook : $details';
  }

  @override
  String get rpbNoResults =>
      'Aucun relais ouvert et actif trouvé pour cette recherche.';

  @override
  String get rpbSearchButton => 'Rechercher';

  @override
  String get rpbChooseArea => 'Touchez Rechercher pour choisir une zone.';

  @override
  String get rpbSearchListHint => 'Recherchez pour afficher les relais.';

  @override
  String get rpbSearchMapHint =>
      'Recherchez pour afficher les stations sur la carte.';

  @override
  String get rpbToggleMap => 'Afficher les stations sur la carte';

  @override
  String get rpbToggleList => 'Afficher les canaux importés';

  @override
  String get rpbCourtesy => 'Données fournies par RepeaterBook.com';

  @override
  String rpbWriteCount(int count) {
    return 'Écrire dans la radio ($count)';
  }

  @override
  String get rpbConnectRadioHelp =>
      'Connectez une radio pour programmer les canaux.';

  @override
  String rpbResultsHeader(int count) {
    return 'RepeaterBook ($count)';
  }

  @override
  String get rpbAssign =>
      'Attribuer le relais sélectionné à l\'emplacement choisi';

  @override
  String get rpbSearchTitle => 'Rechercher sur RepeaterBook';

  @override
  String get rpbCountry => 'Pays';

  @override
  String get rpbCountryName => 'Nom du pays';

  @override
  String get rpbCountryExample => 'ex. : Suisse';

  @override
  String get rpbStateProvince => 'État / province';

  @override
  String get rpbStateExample => 'ex. : Virginie ou VA';

  @override
  String get rpbCityOptional => 'Ville (facultatif)';

  @override
  String get rpbEnterCountry => 'Saisissez un pays.';

  @override
  String get rpbEnterStateOrCity =>
      'Saisissez un état/une province ou une ville.';

  @override
  String get rpbOtherCountry => 'Autre';

  @override
  String get rpbRepeater => 'Relais';

  @override
  String get rpbDragToRadioChannel =>
      'Faites glisser un relais sur un canal radio pour le préparer.';

  @override
  String get vfoDialogNameLabel => 'Nom';

  @override
  String get vfoDialogDeleteTitle => 'Supprimer la fréquence';

  @override
  String vfoDialogDeleteMessage(String name) {
    return 'Retirer « $name » de vos fréquences enregistrées ?';
  }

  @override
  String get vfoDialogWide => 'Large';

  @override
  String get vfoDialogNarrow => 'Étroit';

  @override
  String get webBbsUpload => 'Téléverser un fichier';

  @override
  String get webBbsFontSize => 'Taille du texte';

  @override
  String get webBbsFontSmall => 'P';

  @override
  String get webBbsFontMedium => 'M';

  @override
  String get webBbsFontLarge => 'G';

  @override
  String get webBbsCommand => 'Saisissez une commande et appuyez sur Entrée';

  @override
  String get webBbsLogin => 'Se connecter au BBS';

  @override
  String get webBbsUseLight => 'Passer au thème clair';

  @override
  String get webBbsUseDark => 'Passer au thème sombre';

  @override
  String get webBbsInvalidCallsign =>
      'Saisissez un indicatif valide, p. ex. W1AW ou VE2ABC-7';

  @override
  String webBbsConnected(String callsign) {
    return 'Connecté en tant que $callsign';
  }

  @override
  String webBbsBytes(String size) {
    return '$size octets';
  }

  @override
  String webBbsTooLarge(String file, String size, String limit) {
    return 'Le fichier $file est trop volumineux ($size, limite $limit)';
  }

  @override
  String webBbsUploading(String file, String size) {
    return 'Téléversement de $file ($size)...';
  }

  @override
  String webBbsUploadHttpError(String status) {
    return 'Échec du téléversement (HTTP $status)';
  }

  @override
  String get webBbsUploadFailed => 'Échec du téléversement';

  @override
  String get webBbsConfirmClear => 'Effacer tout le texte du terminal ?';

  @override
  String get webLoginTitle => 'Accès à distance à HTCommander';

  @override
  String get webLoginPrompt =>
      'Saisissez le mot de passe d’accès Web défini dans les paramètres.';

  @override
  String get webLoginSubmit => 'Se connecter';

  @override
  String get webLoginHttpsOnly =>
      'Utilisez l’adresse HTTPS pour vous connecter. Cette connexion n’est pas chiffrée.';

  @override
  String get webLoginBusy =>
      'Le service de connexion est occupé. Réessayez plus tard.';

  @override
  String get webLoginRateLimited =>
      'Trop de tentatives de connexion. Réessayez plus tard.';

  @override
  String get webLoginWrongPassword => 'Mot de passe incorrect. Réessayez.';

  @override
  String get webLoginSessionsFull =>
      'La limite de sessions à distance est atteinte. Réessayez plus tard.';

  @override
  String get rpbErrorMissingToken =>
      'Saisissez un jeton d’API RepeaterBook dans les paramètres.';

  @override
  String get rpbErrorTimeout =>
      'La requête RepeaterBook a expiré. Vérifiez la connexion et réessayez.';

  @override
  String get rpbErrorTooLarge =>
      'La réponse de RepeaterBook était trop volumineuse. Affinez la recherche.';

  @override
  String get rpbErrorNetwork => 'Impossible de se connecter à RepeaterBook.';

  @override
  String get rpbErrorRateLimited =>
      'Trop de requêtes RepeaterBook. Réessayez plus tard.';

  @override
  String get rpbErrorTokenRejected =>
      'RepeaterBook a rejeté le jeton d’API. Vérifiez les paramètres.';

  @override
  String rpbErrorHttp(int code) {
    return 'RepeaterBook a renvoyé HTTP $code.';
  }

  @override
  String get rpbErrorInvalidResponse =>
      'Impossible de lire la réponse de RepeaterBook.';

  @override
  String winlinkErrorMissingChannel(String channel) {
    return 'Le canal Winlink « $channel » n\'est pas disponible sur la radio.';
  }

  @override
  String get winlinkErrorInvalidCallsign =>
      'L\'indicatif n\'est pas valide pour cette session AX.25.';

  @override
  String get winlinkErrorRadioDisconnected =>
      'La radio s\'est déconnectée. La session Winlink est terminée.';

  @override
  String winlinkErrorTcpSend(String details) {
    return 'Échec de l\'envoi TCP : $details';
  }

  @override
  String winlinkErrorTcpConnect(String details) {
    return 'Échec de la connexion TCP : $details';
  }

  @override
  String winlinkErrorTcpReceive(String details) {
    return 'Échec de la réception TCP : $details';
  }

  @override
  String winlinkErrorSession(String details) {
    return 'Erreur de session Winlink : $details';
  }

  @override
  String get winlinkErrorServerClosed =>
      'Le serveur a fermé la connexion à plusieurs reprises avant le début de la session Winlink. Réessayez plus tard.';

  @override
  String get winlinkErrorMailTooLarge =>
      'Le courriel Winlink reçu dépasse la limite de taille.';

  @override
  String get winlinkErrorChecksum =>
      'La vérification de la somme de contrôle du courriel Winlink a échoué.';

  @override
  String get winlinkErrorMailDecode =>
      'Impossible de décoder le courriel Winlink.';

  @override
  String get meshErrorSaveConversation =>
      'Impossible d\'enregistrer l\'état d\'affichage de la conversation.';

  @override
  String get meshErrorRemoveGroup => 'La radio n\'a pas supprimé le groupe.';

  @override
  String get meshErrorPathFirmware =>
      'Les chemins multioctets nécessitent le micrologiciel version 10 ou ultérieure.';

  @override
  String get meshErrorContactMissing => 'Le contact est introuvable ou ambigu.';

  @override
  String meshErrorSaveMessage(String details) {
    return 'Impossible d\'enregistrer le message : $details';
  }

  @override
  String get tabTimeline => 'Chronologie';

  @override
  String get timelineRowConversations => 'Conversations';

  @override
  String get timelineRowTelemetry => 'Télémesure';

  @override
  String get timelineRowDirectMessages => 'Messages directs';

  @override
  String get timelineRowUnknownChannel => 'Aucun canal';

  @override
  String get timelineZoomIn => 'Zoom avant';

  @override
  String get timelineZoomOut => 'Zoom arrière';

  @override
  String get timelineNow => 'Maintenant';

  @override
  String get timelineFitAll => 'Afficher tout l\'historique';

  @override
  String get timelineRefresh => 'Actualiser';

  @override
  String get timelineExpandAll => 'Tout développer';

  @override
  String get timelineCollapseAll => 'Tout réduire';

  @override
  String get timelineUnavailable =>
      'La chronologie nécessite la base de données d\'activité, qui n\'est pas disponible ici.';

  @override
  String get timelineLoading => 'Indexation de l\'historique d\'activité…';

  @override
  String get timelineEmpty =>
      'Aucune activité enregistrée pour l\'instant. Le trafic Comms, APRS et MeshCore apparaîtra ici dès sa réception.';

  @override
  String get timelineNoTracks =>
      'Toutes les pistes sont masquées. Utilisez le menu pour afficher une piste.';

  @override
  String timelineEventCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count événements',
      one: '1 événement',
    );
    return '$_temp0';
  }

  @override
  String get timelinePlay => 'Lire';

  @override
  String get timelinePause => 'Pause';

  @override
  String get timelineRecordingMissing =>
      'Le fichier d\'enregistrement n\'est plus disponible.';

  @override
  String get timelineViewPicture => 'Voir l\'image';

  @override
  String get timelineSent => 'Envoyé';

  @override
  String get timelineReceived => 'Reçu';

  @override
  String get timelineZoomToEvent => 'Zoomer sur l\'événement';

  @override
  String get timelineFrom => 'De';

  @override
  String get timelineTo => 'À';

  @override
  String get timelineChannel => 'Canal';

  @override
  String get timelineDuration => 'Durée';

  @override
  String get timelineKindMessage => 'Message';

  @override
  String get timelineKindBulletin => 'Bulletin';

  @override
  String get timelineKindAnnouncement => 'Annonce';

  @override
  String get timelineKindTelemetry => 'Télémesure';

  @override
  String get timelineKindGroup => 'Message de canal';

  @override
  String get timelineKindDirect => 'Message direct';

  @override
  String timelineShowTrack(String track) {
    return 'Afficher tous les événements $track';
  }

  @override
  String timelineError(String details) {
    return 'Impossible de charger la chronologie : $details';
  }
}
