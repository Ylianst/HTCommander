// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class AppLocalizationsPl extends AppLocalizations {
  AppLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get sdrFeature => 'SDR (RTL-SDR)';

  @override
  String get sdrHost => 'Host rtl_tcp';

  @override
  String get sdrPort => 'Port TCP';

  @override
  String get sdrTrustedNetwork =>
      'rtl_tcp nie używa uwierzytelniania ani szyfrowania. Użyj localhost lub zaufanej sieci lokalnej.';

  @override
  String sdrConnectionError(String details) {
    return 'Błąd połączenia SDR: $details';
  }

  @override
  String get sdrZoomIn => 'Powiększ';

  @override
  String get sdrZoomOut => 'Pomniejsz';

  @override
  String get sdrReconnectOnStartup => 'Połącz ponownie przy uruchomieniu';

  @override
  String get sdrInvalidValue => 'Wprowadź prawidłową wartość.';

  @override
  String get sdrSettings => 'Ustawienia SDR';

  @override
  String get sdrVfoTracking => 'Śledź częstotliwość środkową SDR';

  @override
  String get sdrShowChannel => 'Pokaż w SDR';

  @override
  String get sdrFrequencyCorrection => 'Korekcja (PPM)';

  @override
  String get sdrManualGain => 'Ręczne wzmocnienie tunera';

  @override
  String get sdrGain => 'Wzmocnienie (dB)';

  @override
  String get sdrDigitalAgc => 'Cyfrowe AGC';

  @override
  String get sdrApply => 'Zastosuj';

  @override
  String get sdrWaitingForIq => 'Oczekiwanie na próbki IQ...';

  @override
  String get sdrSetVfoA => 'Ustaw VFO A';

  @override
  String get sdrSetVfoB => 'Ustaw VFO B';

  @override
  String get sdrWaterfallHint =>
      'Pod??cz klucz RTL-SDR lub serwer rtl_tcp, aby uruchomi? wykres wodospadowy.';

  @override
  String get sdrSourceUsb => 'Klucz USB';

  @override
  String get sdrSourceNetwork => 'Serwer rtl_tcp';

  @override
  String get sdrUsbDevice => 'Klucz';

  @override
  String get sdrUsbRefresh => 'Od?wie?';

  @override
  String get sdrUsbNoDevices =>
      'Nie znaleziono klucza RTL-SDR. Pod??cz go, a nast?pnie wybierz Od?wie?.';

  @override
  String get sdrUsbNeedsDriverWindows =>
      'Windows wymaga sterownika WinUSB dla tego klucza. Uruchom raz Zadig, wybierz \"Bulk-In, Interface (Interface 0)\", wybierz WinUSB i kliknij Replace Driver.';

  @override
  String get sdrUsbDownloadZadig => 'Pobierz Zadig';

  @override
  String get sdrUsbNeedsPermission =>
      'Brak uprawnie? do otwarcia klucza. Zainstaluj pakiet deb lub rpm HTCommander (albo dodaj regu?? udev dla USB ID 0bda:2838), a nast?pnie pod??cz klucz ponownie.';

  @override
  String get sdrUsbBusy => 'Klucz jest u?ywany przez inn? aplikacj?.';

  @override
  String get sdrUsbDisconnected => 'Klucz zosta? od??czony.';

  @override
  String get sdrOpenInSeparateWindow => 'SDR jest otwarty w osobnym oknie.';

  @override
  String get sdrFmChannels => 'Kanały FM';

  @override
  String get sdrFmNoChannels => 'Brak zapisanych kanałów FM.';

  @override
  String get sdrFmAdd => 'Dodaj kanał FM';

  @override
  String get sdrFmEdit => 'Edytuj kanał FM';

  @override
  String get sdrFmSave => 'Zapisz';

  @override
  String get sdrFmSaveError => 'Nie udało się zapisać kanałów FM.';

  @override
  String get sdrFmEnabled => 'Włącz kanał';

  @override
  String get sdrFmMonitor => 'Odsłuchuj głos';

  @override
  String get sdrFmStopMonitor => 'Zakończ odsłuch głosu';

  @override
  String get sdrFmNameRequired => 'Wprowadź nazwę kanału.';

  @override
  String get sdrFmReservedName =>
      'Nazwa APRS jest zastrzeżona i nie może być nazwą kanału Comms.';

  @override
  String get sdrFmUsage => 'Przeznaczenie';

  @override
  String get sdrFmNarrow => 'Wąskie FM';

  @override
  String get sdrFmWide => 'Szerokie FM';

  @override
  String get sdrFmAfsk1200 => 'Comms (AFSK 1200)';

  @override
  String get sdrFmPsk2400 => 'Comms (PSK 2400)';

  @override
  String get sdrFmOutOfRange => 'Poza zakresem odbioru';

  @override
  String get sdrFmCapacity => 'Osiągnięto limit aktywnych kanałów';

  @override
  String get sdrFmSquelched => 'Blokada szumów zamknięta';

  @override
  String get sdrFmListening => 'Nasłuch';

  @override
  String get meshBlocked => 'Zablokowane';

  @override
  String get meshBlockStation => 'Zablokuj stację';

  @override
  String get meshUnblockStation => 'Odblokuj stację';

  @override
  String get meshNoBlockedStations => 'Brak zablokowanych stacji';

  @override
  String get meshUserShort => 'Użytkownik';

  @override
  String get meshReply => 'Odpowiedz';

  @override
  String get meshReact => 'Zareaguj';

  @override
  String get meshReplyConversationChanged =>
      'Czat został zmieniony. Otwórz menu wiadomości w bieżącym czacie, aby odpowiedzieć.';

  @override
  String get meshHideChat => 'Ukryj czat';

  @override
  String get meshHideChatPrompt =>
      'Ukryć ten czat na liście? Kontakt i historia wiadomości zostaną zachowane. Nowe przychodzące wiadomości pokażą go ponownie.';

  @override
  String get meshRetries => 'Ponowne próby';

  @override
  String get meshHeardRepeats => 'Odebrane retransmisje';

  @override
  String get meshInvalidValue => 'Wprowadź prawidłową wartość.';

  @override
  String get meshRadioTools => 'Narzędzia radia';

  @override
  String get meshRouting => 'Trasowanie';

  @override
  String get meshAutoRoute => 'Automatycznie (poznana trasa, potem flood)';

  @override
  String get meshFloodRoute => 'Flood';

  @override
  String get meshDirectRoute => 'Bezpośrednio (zero skoków)';

  @override
  String get meshManualRoute => 'Trasa ręczna';

  @override
  String get meshPathHex => 'Skróty skoków (hex)';

  @override
  String get meshHashWidth => 'Bajtów na skok';

  @override
  String get meshRouteHistory => 'Ostatnie trasy';

  @override
  String get meshStats => 'Statystyki';

  @override
  String get meshTelemetry => 'Telemetria';

  @override
  String get meshPackets => 'Pakiety';

  @override
  String get meshPacketCapture => 'Przechwytuj odebrane pakiety';

  @override
  String get meshPacketCaptureHelp =>
      'Zachowuje do 100 odebranych pakietów, gdy to okno jest otwarte. Dane mogą zawierać nazwy lub lokalizacje. Nie są zapisywane na dysku ani odszyfrowywane.';

  @override
  String get meshRadioChangeWarning =>
      'Zmiany obowiązują natychmiast i mogą rozłączyć inne węzły. Używaj częstotliwości i mocy dozwolonych w swoim regionie. Jeśli polecenie zawiedzie, wcześniejsze zmiany mogą już obowiązywać; odśwież przed ponowną próbą.';

  @override
  String get meshRadioReboot => 'Uruchom radio ponownie';

  @override
  String get meshSyncClock => 'Synchronizuj zegar';

  @override
  String get meshAllowNone => 'Nikt';

  @override
  String get meshAllowContacts => 'Uprawnienia poszczególnych kontaktów';

  @override
  String get meshAllowAll => 'Wszyscy';

  @override
  String get meshLocationAdvert => 'Dołącz lokalizację do ogłoszeń';

  @override
  String get meshAutoAdd => 'Automatycznie dodawaj wykryte węzły';

  @override
  String get meshOverwrite => 'Nadpisz najstarszy po zapełnieniu';

  @override
  String get meshPathToolsHelp =>
      'Automatycznie zachowuje poznane trasy i ostatnią próbę flood. Jawne ustawienia dotyczą każdej próby. Ręczne trasy używają pełnych skrótów po 1–3 bajty na skok; niejednoznaczne prefiksy nie potwierdzają tożsamości węzłów.';

  @override
  String get meshNoiseFloor => 'Poziom szumu (dBm)';

  @override
  String get meshTxAirtime => 'Czas nadawania (s)';

  @override
  String get meshRxAirtime => 'Czas odbioru (s)';

  @override
  String get meshUptime => 'Czas pracy (s)';

  @override
  String get meshBase => 'Podstawowa';

  @override
  String get meshEnvironment => 'Środowisko';

  @override
  String get meshStorage => 'Pamięć';

  @override
  String get meshManage => 'Kontakty i kanały';

  @override
  String get meshDiscovery => 'Wykrywanie';

  @override
  String get meshScanNearby => 'Skanuj okolicę';

  @override
  String get meshSavedContacts => 'Kontakty radia';

  @override
  String get meshSaveToRadio => 'Zapisz w radiu';

  @override
  String get meshCopyLink => 'Kopiuj link';

  @override
  String get meshShowChannelQr => 'Pokaż kod QR';

  @override
  String get meshChannelActions => 'Działania kanału';

  @override
  String get meshContactActions => 'Dzia?ania kontaktu';

  @override
  String get meshChannelQrWarning =>
      'Każdy, kto ma ten kod, może czytać i wysyłać wiadomości na kanale.';

  @override
  String get meshBroadcastContact => 'Rozgłoś kontakt';

  @override
  String get meshImportLink => 'Importuj link';

  @override
  String get meshLink => 'Link MeshCore';

  @override
  String get meshHistorySearch => 'Przeszukaj historię';

  @override
  String get meshLoadOlder => 'Wczytaj starsze';

  @override
  String get meshSearchHint => 'Szukaj treści wiadomości lub nadawcy';

  @override
  String get meshNoResults => 'Brak pasujących wiadomości';

  @override
  String get meshWrongRadio => 'Ta wiadomość należy do innego radia companion.';

  @override
  String get meshRemoveRadioContactPrompt =>
      'Usunąć ten kontakt z bieżącego radia? Wspólna książka adresowa i historia wiadomości zostaną zachowane. To radio nie doda ponownie kontaktu automatycznie.';

  @override
  String meshUnreadCount(int count) {
    return '$count nieprzeczytanych';
  }

  @override
  String get sstvReportTitle => 'Raport sygnału SSTV';

  @override
  String get sstvReportCompletion => 'Zdekodowane linie';

  @override
  String get sstvReportComplete => 'Kompletny';

  @override
  String get sstvReportPartial => 'Częściowy';

  @override
  String get sstvReportAudioDuration => 'Zmierzony dźwięk';

  @override
  String get sstvReportSampleRate => 'Częstotliwość próbkowania';

  @override
  String get sstvReportRms => 'Poziom RMS dźwięku';

  @override
  String get sstvReportPeak => 'Szczytowy poziom dźwięku';

  @override
  String get sstvReportClipping => 'Próbki pełnej skali';

  @override
  String get sstvReportSyncCount => 'Zaakceptowane impulsy synchronizacji';

  @override
  String get sstvReportOffset =>
      'Średnie przesunięcie częstotliwości synchronizacji';

  @override
  String get sstvReportTiming => 'Błąd RMS czasu synchronizacji';

  @override
  String get sstvReportSilence => 'Cisza (-inf dBFS)';

  @override
  String get settingsAprsIsBulletins => 'Odbieraj biuletyny i ogłoszenia';

  @override
  String get aprsAllBulletins => 'Wszystkie biuletyny';

  @override
  String get aprsBulletins => 'Biuletyny';

  @override
  String get aprsBulletinCleared => 'Biuletyn usunięty';

  @override
  String get aprsBulletinReadOnly =>
      'Komunikaty rozgłoszeniowe - tylko do odczytu';

  @override
  String get aprsPostBulletinMenu => 'Opublikuj biuletyn...';

  @override
  String get aprsPostBulletinTitle => 'Opublikuj biuletyn APRS';

  @override
  String get aprsPostBulletin => 'Opublikuj';

  @override
  String get aprsBulletinType => 'Typ';

  @override
  String get aprsBulletinTypeGeneral => 'Biuletyn ogólny';

  @override
  String get aprsBulletinTypeGroup => 'Biuletyn grupowy';

  @override
  String get aprsBulletinTypeAnnouncement => 'Ogłoszenie';

  @override
  String get aprsBulletinLine => 'Linia';

  @override
  String get aprsBulletinGroup => 'Grupa';

  @override
  String get aprsBulletinText => 'Tekst';

  @override
  String get aprsClearBulletinMenu => 'Wyczyść biuletyn...';

  @override
  String get aprsClearBulletinTitle => 'Wyczyść biuletyn APRS';

  @override
  String get aprsClearBulletinHelp =>
      'Wysyła pusty biuletyn, aby wyczyścić wybraną linię w stacjach odbiorczych.';

  @override
  String aprsBulletinBytes(int count) {
    return '$count/67 bajtów';
  }

  @override
  String get aprsBulletinSendVia => 'Wyślij przez';

  @override
  String aprsBulletinAddress(String address) {
    return 'Wysłano do $address z Twojego znaku';
  }

  @override
  String get aprsBulletinHelp =>
      'Biuletyny są nadawane raz i nie są potwierdzane. Ponowne opublikowanie tej samej linii ją zastępuje.';

  @override
  String get aprsBulletinTooLong =>
      'Tekst biuletynu nie może przekraczać 67 bajtów.';

  @override
  String get otaSendBeacon => 'Wyślij beacon';

  @override
  String get aprsWinlinkCommands => 'Polecenia APRSLink';

  @override
  String get aprsJokeCommands => 'Polecenia JOKE';

  @override
  String get aprsWinlinkListMail => 'Lista oczekujących wiadomości';

  @override
  String get aprsWinlinkReadMail => 'Czytaj wiadomość';

  @override
  String get aprsWinlinkGateways => 'Znajdź 3 pobliskie bramy';

  @override
  String get aprsWinlinkAliases => 'Lista aliasów email';

  @override
  String get aprsWinlinkHelp => 'Pomoc';

  @override
  String get aprsWinlinkInfo => 'Informacje o usłudze';

  @override
  String get aprsWinlinkLogoff => 'Wyloguj';

  @override
  String get aprsWinlinkMessageNumber => 'Numer wiadomości z ostatniej listy L';

  @override
  String get aprsWinlinkReplaceDraft =>
      'Bieżący szkic zostanie zastąpiony. Sprawdź polecenie, a następnie naciśnij Wyślij; nic nie jest wysyłane automatycznie.';

  @override
  String get aprsWinlinkPrepareResponse => 'Przygotuj odpowiedź logowania';

  @override
  String get aprsWinlinkPasswordRequired =>
      'Najpierw ustaw hasło Winlink w Ustawieniach. W przeglądarce hostowanej przygotuj odpowiedź w aplikacji hosta; jej hasło nigdy nie jest udostępniane przeglądarce.';

  @override
  String get aprsWinlinkInvalidPassword =>
      'Zapisane hasło Winlink jest za krótkie dla tego wyzwania lub zawiera żądany znak, którego nie można wysłać przez APRS. Sprawdź hasło w Ustawieniach.';

  @override
  String get otaCommands => 'Polecenia OTA';

  @override
  String otaGridCenterTitle(String grid) {
    return '$grid - środek lokatora (przybliżony)';
  }

  @override
  String otaInfoQsos(int count) {
    return 'Potwierdzone QSO: $count';
  }

  @override
  String otaInfoWaiting(int count) {
    return 'Oczekujące na QSL: $count';
  }

  @override
  String otaInfoPoints(int count) {
    return 'Punkty: $count';
  }

  @override
  String get otaStartPosition => 'Pozycja na początku aktywacji (nie bieżąca)';

  @override
  String get otaNoPosition => 'Nie zgłoszono pozycji';

  @override
  String get otaTitle => 'APRS OTA';

  @override
  String get otaCollapse => 'Zwiń narzędzia OTA';

  @override
  String get otaExpand => 'Rozwiń narzędzia OTA';

  @override
  String get otaCheckSetup => 'Sprawdź konfigurację';

  @override
  String get otaFindOps => 'Znajdź aktywacje';

  @override
  String get otaHost => 'Rozpocznij aktywację';

  @override
  String get otaChase => 'Szukaj łączności';

  @override
  String get otaDetails => 'Szczegóły';

  @override
  String get otaBeaconSettings => 'Ustawienia bikonu';

  @override
  String get otaHandbook => 'Podręcznik';

  @override
  String get otaMyActivity => 'Moja aktywność';

  @override
  String get otaEndOp => 'Zakończ aktywację';

  @override
  String get otaViewOp => 'Pokaż aktywację';

  @override
  String get otaOnAir => 'Aktywacje zgłoszone przez radio';

  @override
  String get otaGuide =>
      'Polecenia pozostają w tym wątku OTA. CHASE wymaga raportu pozycji; QSL aktywatora kończy łączność. APRS ACK potwierdza dostarczenie, a nie QSO. Zapytania są ręczne i współdzielą limity częstotliwości bota.';

  @override
  String get otaPositionHelp =>
      'Wyślij natywny raport pozycji APRS w ciągu 5 minut z tym samym znakiem i SSID. Wpisany lokator się nie liczy. Aktywacja wymaga, aby zarówno polecenie, jak i bikon dotarły do OTA drogą radiową. Sprawdź osobno ścieżkę bikonu; Twoja pozycja będzie publiczna.';

  @override
  String otaWaitingPosition(String station) {
    return 'Oczekiwanie na pozycję $station (okno 5 minut; dostarczenie może być opóźnione)';
  }

  @override
  String otaWaitingQsl(String station) {
    return 'Próba łączności z $station: oczekiwanie na QSL aktywatora';
  }

  @override
  String otaPendingQsl(String station) {
    return 'Przekazano z $station: oczekiwanie na Twoje QSL';
  }

  @override
  String otaConfirmed(String station) {
    return 'QSO potwierdzone przez $station';
  }

  @override
  String otaHosting(String station) {
    return 'Aktywacja: $station';
  }

  @override
  String otaNotHosting(String station) {
    return '$station nie prowadzi aktywacji';
  }

  @override
  String otaMinutes(int minutes) {
    return 'Pozostało około $minutes min';
  }

  @override
  String otaTimer(int minutes, int cap) {
    return 'OTA zgłasza $minutes min do końca, $cap min do limitu 2 godzin';
  }

  @override
  String otaStats(int qsos, int waiting, int points) {
    return '$qsos QSO, $waiting oczekuje na QSL, punkty: $points';
  }

  @override
  String otaPages(int received, int pages, int shown, int total) {
    return 'Odebrano $received/$pages stron; pokazano $shown/$total stacji';
  }

  @override
  String get otaNoneReported => 'W tej odpowiedzi nie zgłoszono żadnych stacji';

  @override
  String get otaUncertain =>
      'Sprzeczne strony odpowiedzi. Odśwież listę przed użyciem.';

  @override
  String get otaStale => 'Stan może być nieaktualny; poproś o aktualizację';

  @override
  String get otaOpenFailed => 'Nie można otworzyć witryny APRS OTA.';

  @override
  String get otaPrepareCommand => 'Przygotuj polecenie OTA';

  @override
  String get otaCommand => 'Wiadomość do OTA';

  @override
  String get otaCommandHelp =>
      'Edytuj polecenie lub dodaj pozdrowienie. Użyj polecenia wstawia je do edytora; naciśnij Wyślij, gdy będzie gotowe.';

  @override
  String get otaUseCommand => 'Użyj polecenia';

  @override
  String get otaReplaceDraft => 'Użycie tego polecenia zastąpi bieżący szkic.';

  @override
  String get otaBlastWarning =>
      'BLAST wysyła wiele wiadomości przez wspólny kanał radiowy. Dodaj tekst i używaj oszczędnie.';

  @override
  String get otaDoneWarning =>
      'Podczas aktywacji każde DONE kończy Twoją własną aktywację, nawet jeśli dodasz znak innego aktywatora. Pożegnanie jest zapisywane, a nie wysyłane do łowców.';

  @override
  String get otaRfRequired =>
      'HOST i QSL aktywatora korzystają wyłącznie z radia. Wymagane jest podłączone, dostępne radio APRS; nie ma zastępczej drogi przez internet. Trasa bikonu jest niezależna.';

  @override
  String get otaUnavailable =>
      'Transmisja OTA jest niedostępna. Sprawdź znak, radio, uprawnienia do nadawania i wybrane łącze.';

  @override
  String get otaSingleMessage =>
      'Polecenia OTA muszą mieścić się w jednej wiadomości APRS. Skróć tekst; poleceń nie można dzielić na części.';

  @override
  String otaCooldown(int seconds) {
    return 'Przerwa między zapytaniami/poleceniami OTA: poczekaj około $seconds sekund. Inne klienty mogą też korzystać z Twojego limitu bota.';
  }

  @override
  String get mapWeatherRadar => 'Radar pogodowy (USA)';

  @override
  String get mapLayers => 'Warstwy';

  @override
  String get mapLayerTracks => 'Ślady APRS';

  @override
  String get mapLayerAirplanes => 'Samoloty';

  @override
  String get mapLayerAprsIs => 'APRS-IS';

  @override
  String get mapLayerAprsRf => 'APRS-RF';

  @override
  String get mapLayerWinlinkGateways => 'Bramki Winlink';

  @override
  String get mapLayerMeshCore => 'Stacje MeshCore';

  @override
  String get mapWeatherRadarLoading => 'Ładowanie radaru...';

  @override
  String get mapWeatherRadarOffline => 'Radar ukryty w trybie offline';

  @override
  String get mapWeatherRadarPaused => 'Radar wstrzymany';

  @override
  String get mapWeatherRadarUnavailable =>
      'Radar niedostępny; ponawianie co 5 minut';

  @override
  String get mapWeatherRadarStale => 'Radar ma co najmniej 15 minut; ukryty';

  @override
  String get mapWeatherRadarTilesUnavailable =>
      'Niektóre kafelki radaru są niedostępne';

  @override
  String get mapWeatherRadarRefreshFailed =>
      'Aktualizacja nieudana; wyświetlany poprzedni radar';

  @override
  String mapWeatherRadarTime(String time) {
    return 'Obserwacja: $time UTC';
  }

  @override
  String get mapWeatherRadarOpacity => 'Krycie';

  @override
  String get mapWeatherRadarLegend =>
      'Legenda podstawowej odbiciowości NEXRAD w dBZ';

  @override
  String get commsTransferFile => 'Prześlij plik...';

  @override
  String get fileTransferChoose => 'Wybierz plik';

  @override
  String get fileTransferCallsign => 'Znak docelowy (wraz z SSID)';

  @override
  String get fileTransferTransmit => 'Nadaj';

  @override
  String get fileTransferAccept => 'Akceptuj';

  @override
  String get fileTransferReject => 'Odrzuć';

  @override
  String get fileTransferResume => 'Wznów';

  @override
  String get fileTransferSave => 'Zapisz plik...';

  @override
  String get fileTransferWarning =>
      'Używa PACSAT przez AX.25. Najpierw uzgodnij z drugą stacją osobną częstotliwość dla transmisji pakietowej. Nie przesyłaj plików na wspólnym kanale APRS. Maksymalny rozmiar pliku: 64 KiB.';

  @override
  String get fileTransferQueued => 'W kolejce';

  @override
  String get fileTransferOutgoingOffer => 'Oczekiwanie na akceptację';

  @override
  String get fileTransferIncomingOffer => 'Oferta pliku';

  @override
  String get fileTransferReceiving => 'Odbieranie';

  @override
  String get fileTransferSending => 'Nadawanie';

  @override
  String get fileTransferVerifying => 'Weryfikowanie i zapisywanie';

  @override
  String get fileTransferCompleted => 'Zakończono';

  @override
  String get fileTransferRejected => 'Odrzucono';

  @override
  String get fileTransferCanceled => 'Anulowano';

  @override
  String get fileTransferCancelNote =>
      'Pakiet już przekazany do radia może nadal zostać nadany.';

  @override
  String get fileTransferNoResponse => 'Brak odpowiedzi';

  @override
  String get fileTransferPaused => 'Wstrzymano';

  @override
  String get fileTransferExpired => 'Oferta wygasła';

  @override
  String get fileTransferFailed => 'Niepowodzenie';

  @override
  String fileTransferSize(int original, int sent) {
    return '$original bajtów oryginału / $sent bajtów przez radio';
  }

  @override
  String fileTransferProgress(int done, int total) {
    return '$done / $total bajtów potwierdzonych';
  }

  @override
  String fileTransferError(String detail) {
    return 'Przesyłanie pliku: $detail';
  }

  @override
  String get fileTransferTooLarge => 'Plik przekracza 64 KiB';

  @override
  String get fileTransferUnconfirmed =>
      'Brak potwierdzenia dodania do kolejki. Sprawdź czat przed ponownym nadawaniem.';

  @override
  String fileTransferSelectedFile(String name, int size) {
    return '$name ($size bajtów)';
  }

  @override
  String get aprsOutbox => 'Skrzynka nadawcza APRS';

  @override
  String get aprsLinkAutomatic => 'Automatycznie';

  @override
  String get aprsLinkRfOnly => 'Tylko RF';

  @override
  String get aprsLinkInternetOnly => 'Tylko internet';

  @override
  String get aprsLinkBoth => 'RF + internet';

  @override
  String get aprsObservations => 'Obserwacje odbioru';

  @override
  String get aprsObservationsHelp =>
      'Ostatnie 1000 obserwacji dekoderów. Dane historyczne nigdy nie potwierdzają bieżącej osiągalności RF.';

  @override
  String get aprsObservationDirect => 'Bezpośredni RF';

  @override
  String get aprsObservationDigipeated => 'RF przez digipeater';

  @override
  String get aprsObservationThirdParty => 'Pakiet strony trzeciej';

  @override
  String get aprsObservationLoopback => 'Pętla zwrotna';

  @override
  String get aprsObservationInvalid => 'Nieprawidłowy APRS';

  @override
  String get aprsObservationLive => 'Bieżące';

  @override
  String get aprsObservationHistory => 'Historyczne';

  @override
  String get aprsObservationPending => 'Jeszcze niezarchiwizowane';

  @override
  String get aprsObservationSameDecoder => 'Powtórne dekodowanie na tym łączu';

  @override
  String get aprsObservationOtherDecoder => 'Inny dekoder na tym łączu';

  @override
  String aprsObservationStorageError(String detail) {
    return 'Błąd archiwum obserwacji: $detail';
  }

  @override
  String get aprsQueueUnconfirmed =>
      'Nie otrzymano potwierdzenia. Zachowano szkic; przed ponownym wysłaniem sprawdź skrzynkę nadawczą.';

  @override
  String get aprsOutboxEmpty => 'Brak wychodzących wiadomości APRS';

  @override
  String get aprsDeliveryQueued => 'W kolejce';

  @override
  String get aprsDeliverySent => 'Przekazano do wysłania';

  @override
  String get aprsDeliveryDigipeated => 'Odebrano przez przemiennik cyfrowy';

  @override
  String get aprsDeliveryDelivered => 'Potwierdzono odbiór';

  @override
  String get aprsDeliveryRejected => 'Odrzucono';

  @override
  String get aprsDeliveryFailed => 'Brak potwierdzenia';

  @override
  String get aprsDeliveryPaused => 'Wstrzymano';

  @override
  String get aprsDeliveryStopped => 'Zatrzymano';

  @override
  String get aprsRetryResume => 'Ponów / wznów';

  @override
  String get aprsStopRetries => 'Zatrzymaj ponawianie';

  @override
  String get aprsStopNote =>
      'Przekazanie nie potwierdza dostarczenia. Zatrzymanie zapobiega ponawianiu; wcześniej przekazana kopia nadal może zostać wysłana.';

  @override
  String get aprsRetrySettings => 'Domyślne ponawianie nowych wiadomości';

  @override
  String get aprsRetryAttempts => 'Łączna liczba prób';

  @override
  String get aprsRetrySeconds => 'Podstawowy odstęp (sekundy)';

  @override
  String get aprsEmptyMessage => 'Wpisz wiadomość APRS.';

  @override
  String get aprsControlChars =>
      'Wiadomości APRS nie mogą zawierać znaków sterujących, takich jak podziały wierszy lub tabulatory.';

  @override
  String get aprsReservedText =>
      'Tekst APRS nie może zawierać nawiasów klamrowych, pionowej kreski ani tyldy.';

  @override
  String get aprsTooLong => 'Wiadomość APRS przekracza limit 20 części.';

  @override
  String get aprsInvalidAddress =>
      'Nieprawidłowy znak wywoławczy, cel lub trasa APRS.';

  @override
  String aprsSendFailed(String detail) {
    return 'Żądanie APRS nie powiodło się: $detail';
  }

  @override
  String get tipsTitle => 'Wskazówki';

  @override
  String get tipsShowOnStart => 'Pokaż przy starcie';

  @override
  String get tipsPrevious => 'Poprzednia';

  @override
  String get tipsNext => 'Następna';

  @override
  String get tipsDone => 'Gotowe';

  @override
  String get tipsTodo => 'Do zrobienia';

  @override
  String tipsOpenSettings(String tab) {
    return 'Otwórz Ustawienia / $tab';
  }

  @override
  String tipsOpenFeature(String feature) {
    return 'Otwórz $feature';
  }

  @override
  String tipsPosition(int current) {
    return 'Wskazówka nr $current';
  }

  @override
  String get tipsLicenseTitle => 'Odblokuj funkcje nadawania w HTCommander';

  @override
  String get tipsLicenseBody =>
      'Jeśli masz licencję krótkofalarską, wpisz swój znak wywoławczy i wybierz identyfikator stacji od 0 do 15 w Ustawienia / Licencja. Zaznacz „Zezwól tej aplikacji na nadawanie” i zapisz. Odblokuje to wiadomości, pocztę Winlink, terminal, BBS i inne funkcje nadawania. Włączaj nadawanie tylko wtedy, gdy zezwala na to Twoja licencja.';

  @override
  String get tipsWinlinkTitle => 'Skonfiguruj pocztę Winlink';

  @override
  String get tipsWinlinkBody =>
      'Utwórz konto na Winlink.org dla swojego znaku wywoławczego, a następnie wpisz hasło do konta Winlink w Ustawienia / Winlink i zapisz. Po skonfigurowaniu znaku i zezwolenia na nadawanie dostępna będzie karta Poczta. Hasło Winlink różni się od kodu dostępu APRS-IS.';

  @override
  String get tipsAprsIsTitle => 'Połącz się z APRS przez Internet';

  @override
  String get tipsAprsIsBody =>
      'W Ustawienia / APRS włącz APRS-IS, wybierz region serwera i wpisz kod dostępu APRS-IS dla znaku wywoławczego przyznanego w Twojej licencji. Wybierz zasięg odbioru i zapisz. APRS-IS umożliwia śledzenie pobliskich stacji i wymianę wiadomości APRS przez Internet bez lokalnej bramki radiowej.';

  @override
  String get tipsPushTitle => 'Odbieraj powiadomienia push APRS';

  @override
  String get tipsPushBody =>
      'Na Androidzie lub iOS najpierw włącz APRS-IS z prawidłowym kodem dostępu. Następnie w Ustawienia / APRS włącz powiadomienia APRS z chmury i zezwól na powiadomienia, gdy pojawi się prośba. Wiadomości adresowane do Twojej stacji mogą wtedy wywoływać powiadomienia, gdy aplikacja działa w tle. Ta opcja nie jest dostępna na komputerach ani w przeglądarce.';

  @override
  String get tipsSatelliteTitle => 'Poznaj tryb satelitarny';

  @override
  String get tipsSatelliteBody =>
      'Włącz obsługę satelitów w Ustawienia / Aplikacja, aby wyświetlić kartę satelitów. Ustaw swoją lokalizację w Ustawienia / Licencja lub użyj GPS, aby prognozy przelotów dotyczyły Twojej stacji. Otwórz kartę satelitów, aby sprawdzić nadchodzące przeloty i obsługiwane funkcje śledzenia za pomocą radia.';

  @override
  String get tipsFccTitle =>
      'Wyszukuj amerykańskie znaki krótkofalarskie offline';

  @override
  String get tipsFccBody =>
      'Otwórz Wyszukiwanie znaku wywoławczego w menu Pomoc i pobierz bazę znaków FCC. Możesz wtedy wyszukiwać amerykańskich krótkofalowców bez połączenia z Internetem. Aktualizuj bazę, aby uwzględniała najnowsze zmiany licencji. Bazy offline można pobierać w aplikacjach natywnych, ale nie w przeglądarkach.';

  @override
  String get tipsGatewaysTitle => 'Znajdź bramki Winlink offline';

  @override
  String get tipsGatewaysBody =>
      'W Ustawienia / Winlink pobierz katalog bramek Winlink offline, zanim wyruszysz poza zasięg Internetu. Na karcie Mapa włącz „Pokaż bramki Winlink”, aby znaleźć pobliskie bramki i ich częstotliwości. Wybierz zgodną bramkę, aby zsynchronizować pocztę. Pobieranie wymaga dostępu do Internetu i nie jest dostępne w przeglądarce.';

  @override
  String get tipsSpeechTitle => 'Zamień odbieraną mowę na tekst';

  @override
  String get tipsSpeechBody =>
      'Na platformach z obsługą dźwięku otwórz Ustawienia / Komunikacja, aby skonfigurować rozpoznawanie mowy. Na komputerze wybierz i pobierz model rozpoznawania oraz wybierz jego język. Android korzysta z rozpoznawania lokalnego na urządzeniu. Na karcie Komunikacja włącz rozpoznawanie mowy i odbieraj dźwięk z radia, aby zobaczyć transkrypcje. Dostępność zależy od urządzenia; funkcja nie jest obsługiwana w przeglądarce ani na iOS.';

  @override
  String get tipsFirstMailTitle => 'Wyślij swój pierwszy email Winlink';

  @override
  String get tipsFirstMailBody =>
      'Po skonfigurowaniu konta Winlink otwórz Pocztę i napisz krótki email testowy. Dodaj go do kolejki wysyłania, a następnie zsynchronizuj pocztę przez zgodną bramkę Winlink. Możesz też wybrać bramkę na Mapie i uruchomić synchronizację poczty. Małe wiadomości i załączniki przyspieszają przesyłanie przez radio.';

  @override
  String get tipsWeatherTitle => 'Uzyskaj raport pogodowy przez APRS';

  @override
  String get tipsWeatherBody =>
      'Po skonfigurowaniu znaku i zezwolenia na nadawanie otwórz menu karty APRS i wybierz „Zażądaj raportu pogodowego”. Wybierz lokalizację, czas i typ raportu, a następnie wyślij żądanie do WxBot. Potrzebna jest ścieżka APRS do usługi przez APRS-IS lub bramkę radiową; odpowiedzi pojawiają się jako wiadomości APRS.';

  @override
  String get tipsSmsTitle => 'Wyślij SMS przez APRS';

  @override
  String get tipsSmsBody =>
      'Otwórz menu karty APRS i wybierz APRS SMS. Wpisz obsługiwany numer telefonu i krótką wiadomość. Odbiorca musi najpierw wyrazić zgodę na korzystanie z usługi bramki za pomocą odnośnika w oknie SMS. Wymagana jest ścieżka APRS do usługi. Obsługiwane kraje i formaty numerów są wyjaśnione w tym oknie.';

  @override
  String get tipsLocationTitle => 'Ustaw lokalizację swojej stacji';

  @override
  String get tipsLocationBody =>
      'W Ustawienia / Licencja wybierz lokalizację ręczną lub dostępne źródło GPS. Prawidłowa lokalizacja poprawia przydatność map APRS, wyszukiwania pobliskich bramek i prognoz przelotów satelitów. Aktualizuj lokalizację ręczną, gdy zmieniasz położenie.';

  @override
  String get tipsContactsTitle => 'Zapisuj przydatne stacje w Kontaktach';

  @override
  String get tipsContactsBody =>
      'Używaj Kontaktów, aby zapisywać stacje, z którymi często wymieniasz wiadomości lub nawiązujesz połączenia. Dodaj przydatne stacje APRS, bramki Winlink i stacje packet radio, aby szybko je odnaleźć bez ponownego wpisywania znaków wywoławczych.';

  @override
  String get tipsPacketsTitle => 'Zobacz, co dzieje się na falach radiowych';

  @override
  String get tipsPacketsBody =>
      'Otwórz Pakiety, aby przejrzeć odbierany ruch pakietowy i zdekodowane dane. To przydatne podczas nauki APRS lub diagnozowania połączenia radiowego. Sam nasłuch nie wymaga włączania nadawania.';

  @override
  String get commsOriginalSpeech => 'Oryginalne rozpoznanie mowy';

  @override
  String commsSpeechDiagnostics(int queueMs, int decodeMs) {
    return 'Mowa na tekst: dźwięk w kolejce $queueMs ms; ostatnie dekodowanie $decodeMs ms';
  }

  @override
  String get settingsCustomMapEnabled => 'Użyj własnego źródła map';

  @override
  String get settingsCustomMapUrl => 'URL kafelków mapy';

  @override
  String get settingsCustomMapAttribution =>
      'Informacja o autorstwie (opcjonalna)';

  @override
  String get settingsCustomMapHelp =>
      'Użyj adresu URL rastrowych kafelków XYZ w Web Mercator (PNG, JPEG lub WebP). Przestrzegaj warunków użytkowania i zasad podawania autorstwa dostawcy; pobieraj mapy offline tylko wtedy, gdy jest to dozwolone. W przeglądarce serwer musi zezwalać na CORS, a strony HTTPS wymagają kafelków HTTPS. Własne kafelki zachowują oryginalne kolory w trybie ciemnym.';

  @override
  String get settingsCustomMapInvalid =>
      'Wprowadź poprawny adres URL HTTP/HTTPS rastrowych kafelków XYZ zawierający wszystkie trzy symbole współrzędnych z przykładu. Strony HTTPS wymagają kafelków HTTPS.';

  @override
  String get mapDownloadFailed =>
      'Pobieranie mapy nie powiodło się. Niektóre kafelki mogą nie być zapisane; sprawdź kartę Debugowanie i spróbuj ponownie.';

  @override
  String get appTitle => 'Handi-Talkie Commander';

  @override
  String get menuFile => 'Plik';

  @override
  String get menuConnect => 'Połącz...';

  @override
  String get menuDisconnect => 'Rozłącz';

  @override
  String get menuSettings => 'Ustawienia...';

  @override
  String get menuExit => 'Zakończ';

  @override
  String get menuRadios => 'Radiotelefony';

  @override
  String get menuDualWatch => 'Podwójny nasłuch';

  @override
  String get menuScan => 'Skanowanie';

  @override
  String get menuRegions => 'Regiony';

  @override
  String get menuFmRadio => 'Radio FM...';

  @override
  String get menuExportChannels => 'Eksportuj kanały...';

  @override
  String get menuImportChannels => 'Importuj kanały...';

  @override
  String get menuMacRadio => 'Radiotelefon';

  @override
  String get menuMacDisplay => 'Wyświetlanie';

  @override
  String get fmRadioTitle => 'Radio FM';

  @override
  String fmRadioMhz(String value) {
    return '${value}MHz';
  }

  @override
  String get fmRadioOff => 'Wył.';

  @override
  String get fmRadioPowerTooltip => 'Włącz/wyłącz radio FM';

  @override
  String get radioPowerTooltip => 'Włącz/wyłącz radio';

  @override
  String get radioPoweredOff => 'Radio jest wyłączone';

  @override
  String get fmRadioSeekDownTooltip => 'Szukaj w dół';

  @override
  String get fmRadioStepDownTooltip => 'Zmniejsz częstotliwość';

  @override
  String get fmRadioStopTooltip => 'Wyłącz';

  @override
  String get fmRadioStepUpTooltip => 'Zwiększ częstotliwość';

  @override
  String get fmRadioSeekUpTooltip => 'Szukaj w górę';

  @override
  String get fmRadioStationsHeader => 'Ulubione stacje';

  @override
  String get fmRadioAddStationTooltip => 'Dodaj bieżącą częstotliwość';

  @override
  String get fmRadioNoStations => 'Brak ulubionych stacji';

  @override
  String get fmRadioStationNameLabel => 'Nazwa stacji';

  @override
  String get fmRadioRenameTitle => 'Nazwa stacji';

  @override
  String get fmRadioDeleteTitle => 'Usuń stację';

  @override
  String fmRadioDeleteMessage(String name) {
    return 'Usunąć „$name” z ulubionych stacji?';
  }

  @override
  String get commonClose => 'Zamknij';

  @override
  String get commonCancel => 'Anuluj';

  @override
  String get commonOk => 'OK';

  @override
  String get stationConnectErrorTitle => 'Nie można połączyć';

  @override
  String get stationConnectErrorEdit => 'Edytuj kontakt';

  @override
  String stationConnectErrorRegion(String region) {
    return 'Region „$region” skonfigurowany dla tego kontaktu nie został znaleziony w radiotelefonie. Czy chcesz edytować kontakt?';
  }

  @override
  String stationConnectErrorChannel(String channel) {
    return 'Kanał „$channel” skonfigurowany dla tego kontaktu nie został znaleziony w radiotelefonie. Czy chcesz edytować kontakt?';
  }

  @override
  String get stationConnectErrorNoChannel =>
      'Dla tego kontaktu nie skonfigurowano żadnego kanału. Czy chcesz edytować kontakt?';

  @override
  String get aboutCheckForUpdates => 'Sprawdź aktualizacje';

  @override
  String aboutVersionAuthor(String version) {
    return 'Wersja $version\nYlian Saint-Hilaire, KK7VZT\nOtwarte oprogramowanie, licencja Apache 2.0';
  }

  @override
  String get settingsLanguage => 'Język';

  @override
  String get settingsLanguageHint =>
      'Wybierz język używany przez aplikację. „Domyślny systemowy” podąża za językiem urządzenia.';

  @override
  String get settingsThemeMode => 'Motyw';

  @override
  String get settingsThemeModeHint =>
      'Wybierz jasny lub ciemny wygląd. „Domyślny systemowy” podąża za ustawieniem urządzenia.';

  @override
  String get settingsThemeModeSystem => 'Domyślny systemowy';

  @override
  String get settingsThemeModeLight => 'Jasny';

  @override
  String get settingsThemeModeDark => 'Ciemny';

  @override
  String get languageSystem => 'Domyślny systemowy';

  @override
  String get languageEnglish => 'Angielski';

  @override
  String get languageFrench => 'Francuski';

  @override
  String get languageSpanish => 'Hiszpański';

  @override
  String get languageChinese => 'Chiński';

  @override
  String get languageJapanese => 'Japoński';

  @override
  String get languageHindi => 'Hindi';

  @override
  String get languageGerman => 'Niemiecki';

  @override
  String get languagePolish => 'Polski';

  @override
  String get languageItalian => 'Włoski';

  @override
  String get menuAudio => 'Dźwięk';

  @override
  String get menuAudioEnabled => 'Dźwięk włączony';

  @override
  String get menuSoftwareModem => 'Modem programowy';

  @override
  String get menuModemDisabled => 'Wyłączony';

  @override
  String get menuAprsModem => 'Modem APRS';

  @override
  String get menuView => 'Widok';

  @override
  String get menuRadio => 'Radiotelefon';

  @override
  String get menuTabs => 'Karty';

  @override
  String get menuTabNames => 'Nazwy kart';

  @override
  String get menuTabsOnRight => 'Karty po prawej';

  @override
  String get menuAllChannels => 'Wszystkie kanały';

  @override
  String get menuChannelFrequency => 'Częstotliwość kanału';

  @override
  String get menuStatusBar => 'Pasek stanu';

  @override
  String get menuHelp => 'Pomoc';

  @override
  String get menuRadioInformation => 'Informacje o radiotelefonie...';

  @override
  String get menuRadioBackup => 'Kopia zapasowa radiotelefonu...';

  @override
  String get menuRadioRestore => 'Przywróć radiotelefon...';

  @override
  String get radioBackupUnavailable =>
      'Przed utworzeniem lub przywróceniem kopii zapasowej podłącz odblokowany radiotelefon z załadowanymi kanałami.';

  @override
  String get radioBackupIncomplete =>
      'W kopii zapasowej brakuje kanałów lub ustawień radiotelefonu.';

  @override
  String get radioBackupInvalid =>
      'Wybrany plik nie jest prawidłową kopią zapasową radiotelefonu HTCommander.';

  @override
  String get radioBackupIncompatible =>
      'Ta kopia zapasowa nie pasuje do modelu podłączonego radiotelefonu ani do układu jego kanałów lub ustawień.';

  @override
  String get radioBackupSaved => 'Zapisano kopię zapasową radiotelefonu.';

  @override
  String get radioBackupDownloadStarted =>
      'Rozpoczęto pobieranie kopii zapasowej radiotelefonu.';

  @override
  String get radioBackupSaveFailed =>
      'Nie udało się zapisać kopii zapasowej radiotelefonu.';

  @override
  String get radioBackupOpenFailed =>
      'Nie udało się otworzyć pliku kopii zapasowej radiotelefonu.';

  @override
  String radioRestoreConfirm(String radioName) {
    return 'Przywrócić tę kopię zapasową do urządzenia $radioName? Zastąpi to wszystkie kanały i zawarte w kopii ustawienia radiotelefonu. Tej operacji nie można cofnąć. Parowanie Bluetooth pozostanie bez zmian.';
  }

  @override
  String get radioRestoreAction => 'Przywróć kopię zapasową';

  @override
  String get radioRestoreInterrupted =>
      'Przywracanie radiotelefonu nie zostało ukończone. Niektóre kanały mogły już ulec zmianie.';

  @override
  String get radioRestoreSent =>
      'Wysłano polecenia przywracania. Przed użyciem sprawdź kanały i ustawienia radiotelefonu.';

  @override
  String get radioRegionTransferFailed =>
      'Przekroczono limit czasu oczekiwania na załadowanie kanałów radiotelefonu.';

  @override
  String get menuGpsInformation => 'Informacje GPS...';

  @override
  String get menuCheckForUpdatesEllipsis => 'Sprawdź aktualizacje...';

  @override
  String get menuCheckForUpdates => 'Sprawdź aktualizacje';

  @override
  String get menuAbout => 'O programie...';

  @override
  String get tabComms => 'Komunikacja';

  @override
  String get tabAudio => 'Dźwięk';

  @override
  String get tabAprs => 'APRS';

  @override
  String get tabMap => 'Mapa';

  @override
  String get tabMail => 'Poczta';

  @override
  String get tabTerminal => 'Terminal';

  @override
  String get tabContacts => 'Kontakty';

  @override
  String get tabBbs => 'BBS';

  @override
  String get tabTorrent => 'Torrent';

  @override
  String get tabPackets => 'Pakiety';

  @override
  String get tabDebug => 'Debug';

  @override
  String get tabRadio => 'Radiotelefon';

  @override
  String get stateDisconnected => 'Rozłączono';

  @override
  String get stateConnecting => 'Łączenie...';

  @override
  String get stateConnected => 'Połączono';

  @override
  String get stateUnableToConnect => 'Nie można połączyć';

  @override
  String get radioCannotConnectTitle =>
      'Nie można połączyć się z radiotelefonem';

  @override
  String get radioCannotConnectBody =>
      'Przysuń radiotelefon bliżej i spróbuj ponownie. Upewnij się również, że radiotelefon nie jest już połączony z innym urządzeniem lub aplikacją. Jeśli jest, rozłącz go tam przed ponownym połączeniem w HTCommander.';

  @override
  String get radioCannotConnectImageDescription =>
      'Ikona połączonego radiotelefonu i przycisk rozłączania w aplikacji producenta';

  @override
  String get stateAccessDenied => 'Odmowa dostępu';

  @override
  String get stateSelectRadio => 'Wybierz radiotelefon';

  @override
  String statusBattery(int percent) {
    return 'Bateria: $percent%';
  }

  @override
  String get statusCheckingBluetooth => 'Sprawdzanie Bluetooth...';

  @override
  String get statusBluetoothNotAvailable => 'Bluetooth niedostępny';

  @override
  String get statusBluetoothNotAuthorized => 'Odmowa uprawnie? Bluetooth';

  @override
  String get statusScanningForRadios => 'Wyszukiwanie radiotelefonów...';

  @override
  String get statusErrorScanning => 'Błąd wyszukiwania radiotelefonów';

  @override
  String get statusNoCompatibleRadios =>
      'Nie znaleziono zgodnych radiotelefonów';

  @override
  String get statusAllRadiosConnected =>
      'Wszystkie radiotelefony są już połączone';

  @override
  String statusConnectingTo(String name) {
    return 'Łączenie z $name...';
  }

  @override
  String statusConnectedTo(String name) {
    return 'Połączono z $name';
  }

  @override
  String statusFailedToConnect(String name) {
    return 'Nie udało się połączyć z $name';
  }

  @override
  String get statusDisconnecting => 'Rozłączanie...';

  @override
  String get settingsTabLicense => 'Licencja';

  @override
  String get settingsTabAprs => 'APRS';

  @override
  String get settingsTabComms => 'Komunikacja';

  @override
  String get settingsTabWinlink => 'Winlink';

  @override
  String get settingsTabEchoLink => 'EchoLink';

  @override
  String get settingsTabAllStar => 'AllStarLink';

  @override
  String get settingsAllStarIntro =>
      'Połącz się z węzłem AllStarLink przez internet za pomocą IAX2.';

  @override
  String get settingsAllStarNodes => 'Zapisane węzły';

  @override
  String get settingsAllStarNoNodes =>
      'Nie skonfigurowano jeszcze żadnych węzłów. Dodaj węzeł, aby się z nim połączyć.';

  @override
  String get settingsAllStarAddNode => 'Dodaj węzeł';

  @override
  String get settingsAllStarEditNode => 'Edytuj węzeł';

  @override
  String get settingsAllStarNodeName => 'Nazwa';

  @override
  String get settingsAllStarNodeNameHint => 'np. Mój przemiennik';

  @override
  String get settingsAllStarNodeHost => 'Host';

  @override
  String get settingsAllStarNodePort => 'Port';

  @override
  String get settingsAllStarNodeUser => 'Nazwa użytkownika IAX';

  @override
  String get settingsAllStarNodeSecret => 'Sekret IAX';

  @override
  String get settingsAllStarNodeNumber => 'Numer węzła';

  @override
  String get settingsAllStarNodeHelp =>
      'Host, nazwa użytkownika IAX i sekret pochodzą z pliku iax.conf węzła; numer węzła to węzeł AllStarLink, z którym chcesz się połączyć.';

  @override
  String get settingsAllStarDeleteNode => 'Usuń węzeł';

  @override
  String settingsAllStarDeleteNodeConfirm(String name) {
    return 'Usunąć „$name” z zapisanych węzłów?';
  }

  @override
  String get settingsAllStarAccount => 'Konto AllStarLink';

  @override
  String get settingsAllStarAccountIntro =>
      'Użyj konta portalu AllStarLink, aby łączyć się z publicznymi węzłami (WT) bez poświadczeń dla poszczególnych węzłów.';

  @override
  String get settingsAllStarAccountForCallsign =>
      'Wprowadź hasło do konta portalu AllStarLink dla swojego znaku wywoławczego.';

  @override
  String get settingsAllStarAccountPassword => 'Hasło do konta';

  @override
  String get settingsAllStarAuthenticate => 'Uwierzytelnij';

  @override
  String get settingsAllStarReauthenticate => 'Uwierzytelnij ponownie';

  @override
  String settingsAllStarAccountAuthorized(String callsign) {
    return 'Autoryzowano jako $callsign';
  }

  @override
  String get settingsAllStarAccountNotAuthorized => 'Nieautoryzowany';

  @override
  String get settingsAllStarAuthSuccess => 'Uwierzytelnianie powiodło się.';

  @override
  String settingsAllStarAuthFailed(String message) {
    return 'Uwierzytelnianie nie powiodło się: $message';
  }

  @override
  String get settingsAllStarNoCallsign =>
      'Ustaw swój znak wywoławczy w ustawieniach znaku wywoławczego przed uwierzytelnieniem.';

  @override
  String get settingsAllStarAuthMode => 'Uwierzytelnianie';

  @override
  String get settingsAllStarAuthModeAccount => 'Konto (WT)';

  @override
  String get settingsAllStarAuthModeNode => 'Poświadczenia węzła';

  @override
  String get settingsAllStarHostTitle => 'Hostuj węzeł';

  @override
  String get settingsAllStarHostIntro =>
      'Przekazuj dźwięk między radiem a siecią AllStarLink. Uzyskaj numer węzła i hasło na allstarlink.org, a następnie zablokuj radio na AllStarLink w karcie Comms.';

  @override
  String get settingsAllStarHostPassword => 'Hasło węzła';

  @override
  String get settingsAllStarHostPort => 'Port IAX';

  @override
  String get settingsAllStarHostRegistration => 'Rejestracja';

  @override
  String get settingsAllStarHostRegIax => 'AllStarLink (IAX)';

  @override
  String get settingsAllStarHostRegHttp => 'AllStarLink (HTTP)';

  @override
  String get settingsAllStarHostRegNone => 'Brak (prywatny)';

  @override
  String get settingsAllStarHostAllowWt =>
      'Zezwól na połączenia Web Transceiver';

  @override
  String get settingsAllStarHostAllowWtHint =>
      'Pozwól osobom korzystającym z publicznego klienta Web Transceiver AllStarLink łączyć się z Twoim węzłem. Token portalu każdego dzwoniącego jest weryfikowany w AllStarLink.';

  @override
  String settingsAllStarHostNote(int port) {
    return 'Hostowanie wymaga przekierowania portu UDP $port na ten komputer. Jako operator kontrolny odpowiadasz za cały dźwięk przekazywany na RF.';
  }

  @override
  String get settingsTabServers => 'Serwery';

  @override
  String get settingsTabMap => 'Mapa';

  @override
  String get settingsTabLimits => 'Limity';

  @override
  String get settingsTabApplication => 'Aplikacja';

  @override
  String get settingsAdd => 'Dodaj';

  @override
  String get settingsRemove => 'Usuń';

  @override
  String get settingsDownload => 'Pobierz';

  @override
  String get settingsRetry => 'Ponów';

  @override
  String get settingsPreview => 'Podgląd';

  @override
  String get settingsNone => 'Brak';

  @override
  String get settingsLicenseInfo =>
      'W USA do nadawania wymagana jest licencja krótkofalarska. Więcej informacji o uzyskaniu licencji znajdziesz na stronie ARRL.';

  @override
  String get settingsCallSignStationId => 'Znak wywoławczy i ID stacji';

  @override
  String get settingsCallSign => 'Znak wywoławczy';

  @override
  String get settingsCallSignHint => 'np. W1AW';

  @override
  String get settingsStationId => 'ID stacji';

  @override
  String get settingsAllowTransmit => 'Zezwól tej aplikacji na nadawanie';

  @override
  String get settingsCallSignHelp =>
      'Wprowadź prawidłowy znak wywoławczy (co najmniej 3 znaki), aby włączyć nadawanie';

  @override
  String get settingsLocation => 'Lokalizacja';

  @override
  String get settingsLocationInfo =>
      'Wybierz źródło swojej bieżącej lokalizacji. Jest ona wysyłana do radia i używana w APRS-IS oraz do śledzenia satelitów.';

  @override
  String get settingsLocationSourceGps => 'Z GPS (radio lub GPS szeregowy)';

  @override
  String get settingsLocationSourceManual => 'Ustaw ręcznie';

  @override
  String get settingsLocationSourcePhone => 'Użyj lokalizacji tego urządzenia';

  @override
  String get settingsLocationPhoneDenied =>
      'Dostęp do lokalizacji został odrzucony lub jest niedostępny. HTCommander nie może używać lokalizacji tego urządzenia.';

  @override
  String get settingsLocationPhoneOpenSettings => 'Otwórz ustawienia';

  @override
  String get settingsLocationLatitude => 'Szerokość geograficzna';

  @override
  String get settingsLocationLongitude => 'Długość geograficzna';

  @override
  String get settingsLocationSelectOnMap => 'Wybierz na mapie…';

  @override
  String get settingsLocationNotSet =>
      'Nie ustawiono lokalizacji. Wybierz lokalizację na mapie.';

  @override
  String get locationPickerTitle => 'Wybierz lokalizację';

  @override
  String get locationPickerHint =>
      'Przesuń i przybliż mapę tak, aby znacznik znalazł się na Twojej lokalizacji, a następnie naciśnij OK.';

  @override
  String get settingsAprsIntro =>
      'Skonfiguruj ścieżki routingu APRS do transmisji pakietów.';

  @override
  String get settingsAprsRoutes => 'Trasy APRS';

  @override
  String get settingsAprsIsTitle => 'Brama internetowa';

  @override
  String get settingsAprsIsIntro =>
      'Połącz się z siecią APRS-IS, aby wysyłać i odbierać pakiety APRS przez internet oraz przekazywać pakiety między internetem a RF.';

  @override
  String get settingsAprsIsNoCallSign =>
      'Ustaw swój znak wywoławczy na karcie Licencja, aby włączyć APRS-IS.';

  @override
  String get settingsAprsIsEnable => 'Włącz APRS-IS';

  @override
  String get settingsAprsIsPasscode => 'Kod dostępu';

  @override
  String settingsAprsIsPasscodeFor(String callSign) {
    return 'Kod dostępu dla $callSign';
  }

  @override
  String get settingsAprsIsPasscodeHint => 'Wprowadź swój kod dostępu APRS-IS';

  @override
  String get settingsAprsIsServer => 'Serwer';

  @override
  String get settingsAprsIsServerRegion => 'Region serwera';

  @override
  String get settingsAprsIsRegionWorldwide => 'Ogólnoświatowy';

  @override
  String get settingsAprsIsRegionNorthAmerica => 'Ameryka Północna';

  @override
  String get settingsAprsIsRegionSouthAmerica => 'Ameryka Południowa';

  @override
  String get settingsAprsIsRegionEurope => 'Europa';

  @override
  String get settingsAprsIsRegionAsia => 'Azja';

  @override
  String get settingsAprsIsRegionOceania => 'Oceania';

  @override
  String get settingsAprsIsRegionCustom => 'Niestandardowy';

  @override
  String get settingsAprsIsRange => 'Zasięg';

  @override
  String get settingsAprsIsRangeOff => 'Tylko wiadomości do mnie';

  @override
  String settingsAprsIsRangeMiles(int miles) {
    return '$miles mil';
  }

  @override
  String settingsAprsIsRangeKm(int km) {
    return '$km km';
  }

  @override
  String get settingsAprsIsCenter => 'Środek (ostatni GPS)';

  @override
  String get settingsAprsIsNoPosition => 'Brak pozycji GPS';

  @override
  String get settingsAprsIsRangeHelp =>
      'Odbieraj ruch APRS w tym zasięgu od ostatniej potwierdzonej pozycji GPS, uzyskanej z radia lub szeregowego GPS.';

  @override
  String get settingsAprsIsGateToRf =>
      'Przekazuj wiadomości internetowe do RF (IGate)';

  @override
  String get settingsAprsIsGateToRfHelp =>
      'Nadawaj wiadomości z internetu na RF dla stacji słyszanych lokalnie w ciągu ostatniej godziny. Wymaga radia z kanałem APRS.';

  @override
  String get settingsAprsCloudNotifications =>
      'Powiadomienia push (aprs.meshcentral.com)';

  @override
  String get settingsAprsCloudNotificationsHelp =>
      'Zarejestruj się na serwerze aprs.meshcentral.com, aby otrzymywać wiadomości APRS adresowane do Twojej stacji jako powiadomienia push, nawet gdy aplikacja jest zamknięta. Wymaga włączonego APRS-IS z prawidłowym kodem dostępu.';

  @override
  String get settingsAprsFiTitle => 'Uzupełnianie z APRS.fi';

  @override
  String get settingsAprsFiIntro =>
      'Podaj swój osobisty klucz API aprs.fi, aby pobrać adresowane do Ciebie wiadomości APRS odebrane, gdy ta aplikacja była offline. Wiadomości są scalane z tymi, które już masz.';

  @override
  String get settingsAprsFiApiKey => 'Klucz API aprs.fi';

  @override
  String get settingsAprsFiApiKeyHint => 'Wprowadź swój klucz API aprs.fi';

  @override
  String get settingsAprsFiTestNoKey => 'Najpierw wprowadź klucz API.';

  @override
  String get settingsAprsFiTestNoCallSign =>
      'Najpierw ustaw swój znak wywoławczy.';

  @override
  String get settingsAprsFiTestMessagesTitle => 'Wiadomości testowe APRS.fi';

  @override
  String settingsAprsFiTestSuccess(int count) {
    return 'Sukces, znaleziono $count wiadomości.';
  }

  @override
  String get settingsEditRoute => 'Edytuj trasę';

  @override
  String get settingsEditRouteProtected =>
      'Wbudowanej trasy nie można edytować';

  @override
  String get settingsDeleteRoute => 'Usuń trasę';

  @override
  String get settingsDeleteRouteProtected =>
      'Wbudowanej trasy nie można usunąć';

  @override
  String get settingsMoveRouteUp => 'Przenieś w górę';

  @override
  String get settingsMoveRouteDown => 'Przenieś w dół';

  @override
  String get settingsCommsIntro =>
      'Skonfiguruj ustawienia rozpoznawania i syntezy mowy.';

  @override
  String get settingsSpeechToText => 'Rozpoznawanie mowy';

  @override
  String get settingsSpeechAdvanced => 'Zaawansowane';

  @override
  String get settingsSpeechToTextInfo =>
      'Transkrybuje odebrany dźwięk radiowy na tekst. Działa całkowicie offline na tym urządzeniu.';

  @override
  String get settingsSpeechFuzzyCallsigns =>
      'Sugeruj znane znaki wywoławcze w końcowych transkrypcjach';

  @override
  String get settingsSpeechFuzzyCallsignsHelp =>
      'Poprawia prawdopodobne błędy tylko wtedy, gdy pasuje jedna znana stacja. Poprawne znaki wywoławcze pozostają bez zmian.';

  @override
  String get settingsSpeechReplacements => 'Zamiany w transkrypcji';

  @override
  String get settingsSpeechReplacementsHelp =>
      'W każdym wierszu wpisz frazę i tekst zastępczy, np. cue ess ell => QSL.';

  @override
  String get settingsSpeechReplacementsInvalid =>
      'W każdym wierszu wpisz inną, niepustą frazę, następnie => i tekst zastępczy.';

  @override
  String get settingsSpeechAlerts => 'Alerty głosowe';

  @override
  String get settingsSpeechAlertsHelp =>
      'Powiadom, gdy Twój znak wywoławczy lub obserwowane hasło pojawi się w końcowej transkrypcji, gdy HTCommander działa w tle.';

  @override
  String get settingsSpeechAlertTerms =>
      'Obserwowane znaki wywoławcze i słowa kluczowe';

  @override
  String get settingsSpeechAlertTermsHelp =>
      'Wpisz jeden znak wywoławczy lub słowo kluczowe w każdym wierszu. Skonfigurowany znak wywoławczy jest zawsze uwzględniany.';

  @override
  String get settingsSpeechAlertTermsInvalid =>
      'Wpisz maksymalnie 64 hasła, każde o długości do 80 znaków.';

  @override
  String get settingsModel => 'Model';

  @override
  String get settingsRecognitionLanguage => 'Język rozpoznawania';

  @override
  String get settingsRecognitionLanguageHelp =>
      'Zmiany języka zaczną obowiązywać przy następnym uruchomieniu silnika.';

  @override
  String get settingsStatus => 'Stan';

  @override
  String settingsModelInstalled(String suffix) {
    return 'Model zainstalowany$suffix';
  }

  @override
  String settingsDownloadingModelPct(String percent) {
    return 'Pobieranie modelu… $percent%';
  }

  @override
  String get settingsDownloadingModel => 'Pobieranie modelu…';

  @override
  String settingsInstallingModelPct(String percent) {
    return 'Instalowanie modelu… $percent%';
  }

  @override
  String get settingsInstallingModel => 'Instalowanie modelu…';

  @override
  String get settingsModelInstallError => 'Nie udało się zainstalować modelu.';

  @override
  String settingsModelNotDownloaded(String downloadLabel) {
    return 'Model nie został pobrany. $downloadLabel następuje tylko raz i jest zapisywany w pamięci podręcznej tego urządzenia.';
  }

  @override
  String settingsBytesOf(String received, String total) {
    return '$received z $total';
  }

  @override
  String get settingsRemoveSttModelTitle => 'Usunąć model rozpoznawania mowy?';

  @override
  String settingsRemoveSttModelBody(String name) {
    return 'Pobrany model „$name” zostanie usunięty, aby zwolnić miejsce. Zostanie ponownie pobrany przy następnym użyciu.';
  }

  @override
  String get settingsTextToSpeech => 'Synteza mowy';

  @override
  String get settingsTextToSpeechInfo =>
      'Używane podczas wysyłania tekstu w trybie „Mowa” na karcie Komunikacja.';

  @override
  String get settingsTtsUnavailableTitle => 'Synteza mowy jest niedostępna';

  @override
  String get settingsVoice => 'Głos';

  @override
  String get settingsSpeechRate => 'Szybkość mowy';

  @override
  String get settingsPitch => 'Wysokość tonu';

  @override
  String get settingsLoadingVoices => 'Ładowanie głosów…';

  @override
  String get settingsSystemDefault => 'Domyślny systemowy';

  @override
  String get settingsLangAutoDetect => 'Wykrywanie automatyczne';

  @override
  String get settingsLangChinese => 'Chiński';

  @override
  String get settingsLangJapanese => 'Japoński';

  @override
  String get settingsLangKorean => 'Koreański';

  @override
  String get settingsLangCantonese => 'Kantoński';

  @override
  String get settingsWinlinkIntro =>
      'Skonfiguruj ustawienia wiadomości Winlink dla poczty e-mail przez radio.';

  @override
  String get settingsWinlinkAccount => 'Konto Winlink';

  @override
  String get settingsAccount => 'Konto';

  @override
  String get settingsWinlinkAccountHelp =>
      'Na podstawie znaku wywoławczego z karty Licencja';

  @override
  String get settingsPassword => 'Hasło';

  @override
  String settingsPasswordFor(String account) {
    return 'Hasło dla $account';
  }

  @override
  String get settingsUseStationIdWinlink => 'Użyj ID stacji dla Winlink';

  @override
  String get settingsWinlinkGzipCompression =>
      'Używaj kompresji GZIP ze zgodnymi stacjami';

  @override
  String get settingsWinlinkGzipCompressionHelp =>
      'GZIP jest używany tylko wtedy, gdy druga stacja również go obsługuje. Pozostałe stacje nadal używają standardowej kompresji Winlink.';

  @override
  String get settingsEchoLinkIntro =>
      'Skonfiguruj EchoLink, aby rozmawiać z innymi stacjami przez internet.';

  @override
  String get settingsEchoLinkAccount => 'Konto EchoLink';

  @override
  String get settingsEchoLinkAccountHelp =>
      'Na podstawie Twojego znaku wywoławczego z zakładki Licencja';

  @override
  String get settingsEchoLinkPasswordKeepBlank =>
      'Pozostaw puste, aby zachować bieżące hasło.';

  @override
  String get settingsEchoLinkLocation => 'Lokalizacja';

  @override
  String get settingsEchoLinkLocationHelp =>
      'Wyświetlane innym stacjom w katalogu, np. Twoje miasto i województwo.';

  @override
  String get settingsEchoLinkProxyTitle => 'Połączenie sieciowe';

  @override
  String get settingsEchoLinkProxyHelp =>
      'Użyj serwera proxy EchoLink, aby łączyć się z sieci blokujących bezpośredni ruch EchoLink, takich jak dane komórkowe za NAT operatora (CGNAT).';

  @override
  String get settingsEchoLinkProxyEnable =>
      'Połącz przez serwer proxy EchoLink';

  @override
  String get settingsEchoLinkProxyAuto =>
      'Automatycznie wybierz publiczny serwer proxy';

  @override
  String get settingsEchoLinkProxyAutoHelp =>
      'Wybiera dostępny publiczny serwer proxy i łączy się z innym, jeśli któryś jest zajęty. Wyłącz, aby wpisać konkretny serwer proxy poniżej.';

  @override
  String get settingsEchoLinkProxyHost => 'Host serwera proxy';

  @override
  String get settingsEchoLinkProxyPort => 'Port';

  @override
  String get settingsEchoLinkProxyPassword => 'Hasło serwera proxy';

  @override
  String get settingsEchoLinkProxyPasswordHelp =>
      'Wpisz PUBLIC, aby użyć publicznego serwera proxy. Dostępne publiczne serwery proxy: www.echolink.org/proxylist.jsp.';

  @override
  String get settingsEchoLinkNoCallSign =>
      'Wprowadź swój znak wywoławczy w zakładce Licencja, aby włączyć EchoLink.';

  @override
  String get settingsEchoLinkTestSuccess => 'Poświadczenia są prawidłowe.';

  @override
  String get settingsEchoLinkTestBadPassword => 'Nieprawidłowe hasło.';

  @override
  String get settingsEchoLinkTestValidation =>
      'Twój znak wywoławczy jest weryfikowany przez EchoLink. Może to potrwać do jednego dnia.';

  @override
  String get settingsEchoLinkTestUnreachable =>
      'Nie można połączyć się z serwerem katalogowym EchoLink.';

  @override
  String get settingsEchoLinkTestInconclusive =>
      'Nie można zweryfikować poświadczeń. Sprawdź dziennik debugowania, aby zobaczyć odpowiedź serwera.';

  @override
  String get settingsEchoLinkCreateAccount => 'Utwórz nowe konto EchoLink';

  @override
  String get settingsEchoLinkCreateAccountHelp =>
      'Nie masz jeszcze konta EchoLink? Zarejestruj swój znak wywoławczy za pomocą adresu e-mail i nowego hasła.';

  @override
  String get settingsEchoLinkCreateAccountButton => 'Utwórz konto';

  @override
  String get settingsEchoLinkCreateAccountTitle => 'Utwórz konto EchoLink';

  @override
  String settingsEchoLinkCreateAccountIntro(String callsign) {
    return 'Zarejestruj $callsign w EchoLink. Po utworzeniu konta musisz zweryfikować swój znak wywoławczy, przedstawiając dowód licencji, zanim będziesz mógł się połączyć.';
  }

  @override
  String get settingsEchoLinkEmail => 'E-mail';

  @override
  String get settingsEchoLinkEmailInvalid =>
      'Wprowadź prawidłowy adres e-mail.';

  @override
  String get settingsEchoLinkNewPassword => 'Nowe hasło';

  @override
  String get settingsEchoLinkConfirmPassword => 'Potwierdź hasło';

  @override
  String get settingsEchoLinkPasswordMismatch => 'Hasła nie są zgodne.';

  @override
  String get settingsEchoLinkCreating => 'Tworzenie konta…';

  @override
  String get settingsEchoLinkAccountCreated =>
      'Konto utworzone. Zweryfikuj swój znak wywoławczy, aby je aktywować.';

  @override
  String get settingsEchoLinkAccountAlreadyValid =>
      'Ten znak wywoławczy jest już zarejestrowany i gotowy do użycia.';

  @override
  String get settingsEchoLinkAccountExists =>
      'Ten znak wywoławczy jest już zarejestrowany z innym hasłem. Wprowadź istniejące hasło lub zresetuj je na stronie internetowej EchoLink.';

  @override
  String get settingsEchoLinkValidatePrompt =>
      'Twoje konto zostało utworzone. Teraz musisz zweryfikować swój znak wywoławczy, przedstawiając dowód licencji na stronie internetowej EchoLink. Otworzyć ją teraz?';

  @override
  String get settingsEchoLinkValidateNow => 'Zweryfikuj teraz';

  @override
  String get settingsServersIntro =>
      'Skonfiguruj ustawienia serwerów lokalnych.';

  @override
  String get settingsLocalServers => 'Serwery lokalne';

  @override
  String get settingsEnableWebServer => 'Włącz serwer WWW';

  @override
  String get settingsWebServerPassword => 'Hasło dostępu do WWW';

  @override
  String get settingsWebServerPasswordHint =>
      'Pozostaw puste, aby zachować obecne hasło';

  @override
  String get settingsWebServerRequireAuth => 'Wymagaj uwierzytelniania';

  @override
  String get settingsWebServerNoAuthWarning =>
      'Każdy, kto ma dostęp do serwera, może korzystać z HTCommander bez logowania.';

  @override
  String get settingsWebServerPasswordHelp =>
      'Do zdalnego dostępu używaj HTTPS i hasła o długości co najmniej 12 znaków.';

  @override
  String get settingsWebServerLocalOnly => 'Dostęp tylko z tego komputera';

  @override
  String get settingsWebServerLocalOnlyHelp =>
      'Użyj tej opcji z bramą HTTPS działającą na tym komputerze. Inne urządzenia w sieci LAN nie połączą się bezpośrednio; lokalna brama nadal będzie przekazywać żądania.';

  @override
  String get settingsWebServerPasswordRequired =>
      'Ustaw hasło o długości co najmniej 12 znaków, aby włączyć uwierzytelnianie.';

  @override
  String get settingsEnableAgentApi =>
      'Zezwól na agentów testowych (API automatyzacji)';

  @override
  String agentControlActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count agenta testowego steruje tą stacją',
      many: '$count agentów testowych steruje tą stacją',
      few: '$count agenci testowi sterują tą stacją',
      one: 'Agent testowy steruje tą stacją',
    );
    return '$_temp0';
  }

  @override
  String agentControlActiveRadios(int count, String radios) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count agenta testowego steruje tą stacją',
      many: '$count agentów testowych steruje tą stacją',
      few: '$count agenci testowi sterują tą stacją',
      one: 'Agent testowy steruje tą stacją',
    );
    return '$_temp0 - radia: $radios';
  }

  @override
  String get agentControlStop => 'Zatrzymaj i wyłącz';

  @override
  String get settingsAgentApiToken => 'Token:';

  @override
  String get settingsAgentApiCopyToken => 'Kopiuj token';

  @override
  String get settingsAgentApiNewToken => 'Wygeneruj nowy token';

  @override
  String get settingsAgentApiTokenCopied =>
      'Token agenta skopiowany do schowka';

  @override
  String get settingsAgentApiWarning =>
      'Klienci z tym tokenem mogą odczytywać przechwycone pakiety i dzienniki tej stacji, blokować radia, uruchamiać BBS i nawiązywać połączenia XARA, które powodują nadawanie. Gdy agent jest połączony, wyświetlany jest baner z przyciskiem zatrzymania. Udostępniaj token tylko zaufanym narzędziom i nigdy nie udostępniaj portu serwera WWW w Internecie.';

  @override
  String get settingsPort => 'Port:';

  @override
  String get settingsEnableAgwpeServer => 'Włącz serwer AGWPE';

  @override
  String get settingsEnableSmtpServer => 'Włącz lokalny serwer SMTP';

  @override
  String get settingsEnablePop3Server => 'Włącz lokalny serwer POP3';

  @override
  String get settingsMailServerPassword => 'Hasło mostu pocztowego';

  @override
  String get settingsMailServerCopyPassword => 'Kopiuj hasło mostu pocztowego';

  @override
  String get settingsMailServerNewPassword => 'Wygeneruj nowe hasło mostu';

  @override
  String get settingsMailServerPasswordCopied =>
      'Skopiowano hasło mostu pocztowego';

  @override
  String settingsMailServerNote(String account) {
    return 'Tylko komputery. Połącz z 127.0.0.1, ustawiając zabezpieczenia na Brak. Użyj $account@winlink.org jako adresu i nazwy użytkownika oraz tego hasła mostu (nie hasła Winlink). SMTP kolejkuje pocztę do synchronizacji Winlink. POP3 udostępnia skrzynkę odbiorczą; pozostaw wiadomości na serwerze, aby zachować je w HTCommander. Usunięcie w kliencie przenosi pocztę do kosza.';
  }

  @override
  String get settingsMailServerInvalidSettings =>
      'Ustaw znak wywoławczy, hasło mostu z co najmniej 12 drukowalnych znaków ASCII i porty od 1 do 65535. Włączone serwery SMTP i POP3 muszą używać różnych portów.';

  @override
  String get settingsEnableBbsWebServer => 'Włącz serwer BBS HTTP';

  @override
  String get settingsBbsWebServerNote =>
      'Udostępnia terminal webowy, przez który każdy, kto ma dostęp do tego portu, może połączyć się z BBS, podając poprawny znak wywoławczy. Hasło nie jest wymagane.';

  @override
  String get settingsHomeAssistant => 'Home Assistant';

  @override
  String get settingsHomeAssistantDescription =>
      'Udostępnij połączone radiotelefony w Home Assistant przez MQTT. Publikowane są też pakiety BSS i opcjonalnie pakiety surowe.';

  @override
  String get settingsEnableHomeAssistant => 'Włącz Home Assistant';

  @override
  String get settingsHomeAssistantMqttUrl => 'Adres URL MQTT';

  @override
  String get settingsHomeAssistantUsername => 'Nazwa użytkownika';

  @override
  String get settingsHomeAssistantPassword => 'Hasło';

  @override
  String get settingsHomeAssistantPublishPackets =>
      'Publikuj wszystkie dane pakietów, w tym znaki wywoławcze i lokalizacje';

  @override
  String get settingsHomeAssistantPublishTrackers =>
      'Utwórz lokalizatory mapy dla lokalizacji stacji BSS';

  @override
  String get settingsHomeAssistantTestSuccess =>
      'Sukces: połączono z brokerem.';

  @override
  String get settingsMapIntroGps =>
      'Skonfiguruj źródła danych dla GPS i śledzenia samolotów.';

  @override
  String get settingsMapIntroNoGps =>
      'Skonfiguruj źródła danych dla śledzenia samolotów.';

  @override
  String get settingsGpsSerialPort => 'Port szeregowy GPS';

  @override
  String get settingsSerialPort => 'Port szeregowy';

  @override
  String get settingsBaudRate => 'Prędkość transmisji';

  @override
  String get settingsShareGpsLocation =>
      'Udostępniaj pozycję GPS z portu szeregowego';

  @override
  String get settingsShareGpsLocationHelp =>
      'Wysyła pozycję GPS z portu szeregowego do połączonego radiotelefonu, aby nadawał Twoją bieżącą lokalizację.';

  @override
  String get settingsAirplaneTracking => 'Śledzenie samolotów (dump1090)';

  @override
  String get settingsServerUrl => 'Adres URL serwera';

  @override
  String get settingsTestConnection => 'Testuj połączenie';

  @override
  String get settingsTest => 'Testuj';

  @override
  String get settingsTestTesting => 'Testowanie...';

  @override
  String get settingsTestEmptyAddress =>
      'Niepowodzenie: adres serwera jest pusty';

  @override
  String settingsTestFailedHttp(int code) {
    return 'Niepowodzenie: HTTP $code';
  }

  @override
  String settingsTestSuccess(int count) {
    return 'Sukces, znaleziono $count samolot(ów).';
  }

  @override
  String get settingsTestUnexpectedJson =>
      'Niepowodzenie: nieoczekiwany format JSON';

  @override
  String get settingsTestTimedOut => 'Niepowodzenie: przekroczono limit czasu';

  @override
  String get settingsTestInvalidJson =>
      'Niepowodzenie: nieprawidłowa odpowiedź JSON';

  @override
  String get settingsTestFailed => 'Niepowodzenie';

  @override
  String get settingsRepeaterBookTokenRequired =>
      'Wpisz token RepeaterBook, aby go przetestować.';

  @override
  String settingsRepeaterBookTokenSuccess(int count) {
    return 'Token RepeaterBook działa. Zwrócono $count przemienników.';
  }

  @override
  String settingsRepeaterBookTokenFailure(String details) {
    return 'Test RepeaterBook nie powiódł się: $details';
  }

  @override
  String get settingsTestConnectionFailedTitle =>
      'Test połączenia nie powiódł się';

  @override
  String get settingsLimitsIntro =>
      'Ogranicz liczbę wpisów historii zachowywanych między uruchomieniami. Ustaw na „Bez ograniczeń”, aby zachować wszystko.';

  @override
  String get settingsHistoryLimits => 'Limity historii';

  @override
  String get chatHistory => 'Zapisana historia';

  @override
  String get chatShowMore => 'Pokaż więcej';

  @override
  String get chatReadMore => 'Czytaj więcej';

  @override
  String get settingsUnlimited => 'Bez ograniczeń';

  @override
  String get settingsLimitAprsMessages => 'Wiadomości APRS';

  @override
  String get settingsLimitPackets => 'Pakiety';

  @override
  String get settingsLimitSstvImages => 'Obrazy SSTV';

  @override
  String get settingsLimitCommEvents => 'Zdarzenia komunikacji';

  @override
  String get settingsLimitAudioRecordings => 'Nagrania dźwiękowe';

  @override
  String settingsRecordingStorageUsed(String size) {
    return 'Zajęte miejsce na dysku: $size';
  }

  @override
  String get settingsRecordingLimitWarning =>
      'Najstarsze nagrania zostaną usunięte';

  @override
  String settingsLimitCurrent(int count) {
    return 'Bieżąco: $count';
  }

  @override
  String settingsLimitItemsDeleted(int count) {
    return '$count wpisów zostanie usuniętych';
  }

  @override
  String get settingsDeleteHistoryTitle => 'Usunąć wpisy historii?';

  @override
  String settingsDeleteHistoryBody(String items) {
    return 'Te limity trwale usuną najstarsze wpisy:\n\n$items\n\nTej operacji nie można cofnąć.';
  }

  @override
  String settingsDeleteAprsMessages(int count) {
    return '$count wiadomości APRS';
  }

  @override
  String settingsDeletePackets(int count) {
    return '$count pakietów';
  }

  @override
  String settingsDeleteSstvImages(int count) {
    return '$count obrazów SSTV';
  }

  @override
  String settingsDeleteCommEvents(int count) {
    return '$count zdarzeń komunikacji';
  }

  @override
  String get settingsAddAprsRoute => 'Dodaj trasę APRS';

  @override
  String get settingsEditAprsRoute => 'Edytuj trasę APRS';

  @override
  String get settingsName => 'Nazwa';

  @override
  String get settingsNameHint => 'np. Domyślna';

  @override
  String get settingsDuplicateRoute => 'Trasa o tej nazwie już istnieje.';

  @override
  String get settingsPath => 'Ścieżka';

  @override
  String get commonError => 'Błąd';

  @override
  String get commonConnect => 'Połącz';

  @override
  String get commonDisconnect => 'Rozłącz';

  @override
  String get commonRename => 'Zmień nazwę';

  @override
  String get commonRemove => 'Usuń';

  @override
  String connectScanError(String error) {
    return 'Wyszukiwanie urządzeń Bluetooth nie powiodło się: $error';
  }

  @override
  String get connectUnsupportedBluetoothRadio =>
      'Wybrane urządzenie Bluetooth nie jest zgodnym radiotelefonem. Wybierz inne urządzenie.';

  @override
  String get connectNoRadiosTitle => 'Nie znaleziono radiotelefonów';

  @override
  String get connectNoRadiosBody =>
      'Nie znaleziono zgodnego radiotelefonu.\n\nUpewnij się, że radiotelefon jest włączony, a Bluetooth aktywny.';

  @override
  String get connectAllConnectedTitle => 'Wszystkie połączone';

  @override
  String get connectAllConnectedBody =>
      'Wszystkie wykryte radiotelefony są już połączone.';

  @override
  String get connectBluetoothOffTitle => 'Bluetooth niedostępny';

  @override
  String get connectBluetoothOffBody =>
      'Bluetooth jest niedostępny lub wyłączony.\n\nWłącz Bluetooth w ustawieniach urządzenia i spróbuj ponownie.';

  @override
  String get connectBluetoothUnauthorizedBody =>
      'HTCommander nie ma uprawnie? do korzystania z Bluetooth.\n\nOtw?rz Ustawienia, wybierz HTCommander, zezw?l na dost?p do Bluetooth i spr?buj ponownie.';

  @override
  String get radioConnectionTitle => 'Połączenie radiotelefonu';

  @override
  String get radioConnectionEmpty =>
      'Nie znaleziono zgodnych radiotelefonów.\nUpewnij się, że radiotelefon jest włączony, a Bluetooth aktywny.';

  @override
  String get radioConnectionInternet => 'Internet';

  @override
  String get radioRenameTitle => 'Zmień nazwę radiotelefonu';

  @override
  String get radioRenamePrompt =>
      'Wprowadź niestandardową nazwę tego radiotelefonu:';

  @override
  String get radioRenameHint => 'Pozostaw puste, aby użyć nazwy domyślnej';

  @override
  String get updateTitle => 'Aktualizacja oprogramowania';

  @override
  String get updateChecking => 'Sprawdzanie aktualizacji...';

  @override
  String updateVersionAvailable(String version) {
    return 'Dostępna jest wersja $version.';
  }

  @override
  String updateFreshDownload(String version) {
    return 'Wersja $version wymaga ponownego pobrania.';
  }

  @override
  String updateUnsupported(String version) {
    return 'Ta wersja nie jest już obsługiwana. Zaktualizuj do $version.';
  }

  @override
  String get updateUpToDate => 'Używasz najnowszej wersji.';

  @override
  String updateCheckFailed(String error) {
    return 'Sprawdzanie aktualizacji nie powiodło się: $error';
  }

  @override
  String get updateDownloading => 'Pobieranie aktualizacji...';

  @override
  String get updateDownloaded => 'Aktualizacja pobrana. Gotowa do instalacji.';

  @override
  String updateDownloadFailed(String error) {
    return 'Pobieranie nie powiodło się: $error';
  }

  @override
  String updateInstallFailed(String error) {
    return 'Instalacja nie powiodła się: $error';
  }

  @override
  String updateDiagnosticsLog(String path) {
    return 'Jeśli aktualizacja się nie zakończy, sprawdź dziennik diagnostyczny:\n$path';
  }

  @override
  String get updateInstallRestart => 'Zainstaluj i uruchom ponownie';

  @override
  String get updateCheckAgain => 'Sprawdź ponownie';

  @override
  String get regionsTitle => 'Zmień nazwy regionów';

  @override
  String regionsMaxChars(int count) {
    return 'Nazwy regionów mogą mieć do $count znaków.';
  }

  @override
  String regionLabel(int number) {
    return 'Region $number';
  }

  @override
  String get gpsInfoTitle => 'Informacje GPS';

  @override
  String get gpsSectionConnection => 'Połączenie';

  @override
  String get gpsSectionFix => 'Ustalenie pozycji GPS';

  @override
  String get gpsSectionPosition => 'Pozycja';

  @override
  String get gpsSectionMotion => 'Ruch';

  @override
  String get gpsSectionTime => 'Czas';

  @override
  String get gpsPortStatus => 'Stan portu';

  @override
  String get gpsNotConfigured => 'Nie skonfigurowano';

  @override
  String get gpsOpenReceiving => 'Otwarty — odbieranie danych';

  @override
  String get gpsPermDeniedLinux =>
      'Odmowa dostępu — dodaj użytkownika do grupy „dialout” (sudo usermod -aG dialout \$USER), następnie wyloguj się i zaloguj ponownie.';

  @override
  String get gpsPermDenied =>
      'Odmowa dostępu — aplikacja nie może uzyskać dostępu do tego portu.';

  @override
  String get gpsPortError =>
      'Błąd portu — nie udało się otworzyć portu szeregowego.';

  @override
  String get gpsFix => 'Ustalenie pozycji';

  @override
  String get gpsFixQuality => 'Jakość ustalenia pozycji';

  @override
  String get gpsSatellites => 'Satelity';

  @override
  String get gpsNoData => 'Brak danych';

  @override
  String get gpsActive => 'Aktywny';

  @override
  String get gpsNoFix => 'Brak pozycji';

  @override
  String get gpsQualGps => 'Pozycja GPS (1)';

  @override
  String get gpsQualDgps => 'Pozycja DGPS (2)';

  @override
  String get gpsQualInvalid => 'Nieprawidłowa (0)';

  @override
  String gpsQualUnknown(int quality) {
    return '$quality (nieznana)';
  }

  @override
  String get gpsLatitude => 'Szerokość geograficzna';

  @override
  String get gpsLatitudeDms => 'Szerokość geograficzna (DMS)';

  @override
  String get gpsLongitude => 'Długość geograficzna';

  @override
  String get gpsLongitudeDms => 'Długość geograficzna (DMS)';

  @override
  String get gpsAltitude => 'Wysokość';

  @override
  String get gpsSpeed => 'Prędkość';

  @override
  String get gpsHeading => 'Kurs';

  @override
  String get gpsTimeUtc => 'Czas GPS (UTC)';

  @override
  String get gpsDate => 'Data GPS';

  @override
  String get gpsLastUpdate => 'Ostatnia aktualizacja';

  @override
  String get trustedDevicesTitle => 'Zaufane urządzenia';

  @override
  String get trustedRemoveTitle => 'Usuń zaufane urządzenie';

  @override
  String trustedRemoveMessage(String name) {
    return 'Usunąć „$name” z listy zaufanych urządzeń radiotelefonu?';
  }

  @override
  String get trustedNoDevices => 'Nie znaleziono zaufanych urządzeń.';

  @override
  String get pfConfigTitle => 'Konfiguruj przyciski';

  @override
  String get pfSaveToRadio => 'Zapisz w radiotelefonie';

  @override
  String get pfNoRadio => 'Brak połączonego radiotelefonu.';

  @override
  String get pfNoButtons =>
      'Ten radiotelefon nie zgłasza programowalnych przycisków.';

  @override
  String get pfIntro =>
      'Dla każdego programowalnego przycisku wybierz akcję dla każdego typu naciśnięcia. Zmiany zostaną zapisane w radiotelefonie po zapisaniu.';

  @override
  String pfButtonLabel(int number) {
    return 'Przycisk $number';
  }

  @override
  String get pfActionShort => 'Krótkie naciśnięcie';

  @override
  String get pfActionLong => 'Długie naciśnięcie';

  @override
  String get pfActionVeryLong => 'Bardzo długie naciśnięcie';

  @override
  String get pfActionVeryVeryLong => 'Bardzo bardzo długie naciśnięcie';

  @override
  String get pfActionDouble => 'Podwójne naciśnięcie';

  @override
  String get pfActionTriple => 'Potrójne naciśnięcie';

  @override
  String get pfActionRepeat => 'Powtórzenie';

  @override
  String get pfActionPressDown => 'Przytrzymanie';

  @override
  String get pfActionRelease => 'Zwolnienie';

  @override
  String get pfActionLongRelease => 'Długie zwolnienie';

  @override
  String get pfActionVeryLongRelease => 'Bardzo długie zwolnienie';

  @override
  String get pfActionVeryVeryLongRelease => 'Bardzo bardzo długie zwolnienie';

  @override
  String pfActionUnknown(int action) {
    return 'Akcja $action';
  }

  @override
  String get pfEffectDisabled => 'Wyłączone';

  @override
  String get pfEffectAlarm => 'Alarm';

  @override
  String get pfEffectAlarmAndMute => 'Alarm i wyciszenie';

  @override
  String get pfEffectToggleOffline => 'Przełącz tryb offline';

  @override
  String get pfEffectToggleRadioTx => 'Przełącz nadawanie radiowe';

  @override
  String get pfEffectToggleTxPower => 'Przełącz moc nadawania';

  @override
  String get pfEffectToggleFm => 'Przełącz radio FM';

  @override
  String get pfEffectPrevChannel => 'Poprzedni kanał';

  @override
  String get pfEffectNextChannel => 'Następny kanał';

  @override
  String get pfEffectTCall => 'Ton T (1750 Hz)';

  @override
  String get pfEffectPrevRegion => 'Poprzedni region';

  @override
  String get pfEffectNextRegion => 'Następny region';

  @override
  String get pfEffectToggleChScan => 'Przełącz skanowanie kanałów';

  @override
  String get pfEffectMainPtt => 'Główny PTT';

  @override
  String get pfEffectSubPtt => 'Dodatkowy PTT';

  @override
  String get pfEffectToggleMonitor => 'Przełącz monitor';

  @override
  String get pfEffectBtPairing => 'Parowanie Bluetooth';

  @override
  String get pfEffectToggleDoubleCh => 'Przełącz podwójny kanał';

  @override
  String get pfEffectToggleAbCh => 'Przełącz kanał A/B';

  @override
  String get pfEffectSendLocation => 'Wyślij lokalizację';

  @override
  String get pfEffectOneClickLink => 'Połączenie jednym kliknięciem';

  @override
  String get pfEffectVolDown => 'Zmniejsz głośność';

  @override
  String get pfEffectVolUp => 'Zwiększ głośność';

  @override
  String get pfEffectToggleMute => 'Przełącz wyciszenie';

  @override
  String pfEffectUnknown(int effect) {
    return 'Nieznane ($effect)';
  }

  @override
  String get importChannelsTitle => 'Importuj kanały';

  @override
  String importChannelsTitleWith(String name) {
    return 'Importuj kanały — $name';
  }

  @override
  String get importIntro =>
      'Przeciągnij kanał z lewej strony na slot radiotelefonu lub wybierz kanał i slot, a następnie dotknij strzałki. Dotknij ikony informacji, aby zobaczyć szczegóły. Kanały są zapisywane w radiotelefonie tylko po dotknięciu OK.';

  @override
  String importOkCount(int count) {
    return 'OK ($count)';
  }

  @override
  String importImportedHeader(int count) {
    return 'Zaimportowane ($count)';
  }

  @override
  String get importNoChannels => 'Brak zaimportowanych kanałów.';

  @override
  String importRadioChannelsHeader(int count) {
    return 'Kanały radiotelefonu ($count)';
  }

  @override
  String get importNoRadioChannels => 'Brak kanałów radiotelefonu.';

  @override
  String get importMoveTooltip => 'Przenieś wybrany kanał do wybranego slotu';

  @override
  String get importCopyAllTooltip =>
      'Skopiuj wszystkie zaimportowane kanały 1:1 do slotów radiotelefonu';

  @override
  String importChannelShort(int number) {
    return 'Kanał $number';
  }

  @override
  String get importClearTooltip => 'Wyczyść oczekujące przypisanie';

  @override
  String get importChannelDetails => 'Szczegóły kanału';

  @override
  String get riTitle => 'Informacje o radiotelefonie';

  @override
  String get riNoRadioConnected => 'Brak połączonego radiotelefonu';

  @override
  String get riConnectPrompt =>
      'Połącz radiotelefon, aby wyświetlić jego informacje.';

  @override
  String riRadioFallback(int id) {
    return 'Radiotelefon $id';
  }

  @override
  String get riSectionRadio => 'Radiotelefon';

  @override
  String get riSectionDeviceInfo => 'Informacje o urządzeniu';

  @override
  String get riSectionDeviceStatus => 'Stan urządzenia';

  @override
  String get riSectionDeviceSettings => 'Ustawienia urządzenia';

  @override
  String get riSectionBss => 'Ustawienia BSS';

  @override
  String get riSectionPosition => 'Pozycja';

  @override
  String get riSectionFreqRanges => 'Zakresy częstotliwości';

  @override
  String get riName => 'Nazwa';

  @override
  String get riStatus => 'Stan';

  @override
  String get riSettingsLabel => 'Ustawienia';

  @override
  String get riNoData => 'Brak danych';

  @override
  String get riNoGpsData => 'Brak danych GPS';

  @override
  String get riNoGpsLock => 'Brak pozycji GPS';

  @override
  String get riGpsLocked => 'Ustalono pozycję GPS';

  @override
  String get riTrue => 'Tak';

  @override
  String get riFalse => 'Nie';

  @override
  String get riPresent => 'Obecny';

  @override
  String get riNotPresent => 'Nieobecny';

  @override
  String get riSupported => 'Obsługiwane';

  @override
  String get riNotSupported => 'Nieobsługiwane';

  @override
  String get riCurrent => 'Bieżący';

  @override
  String get riOff => 'Wył.';

  @override
  String riChannelValue(int number) {
    return 'Kanał $number';
  }

  @override
  String riSeconds(int count) {
    return '$count sekund(y)';
  }

  @override
  String riMeters(String value) {
    return '$value metrów';
  }

  @override
  String riDegrees(String value) {
    return '$value stopni';
  }

  @override
  String get riProductId => 'ID produktu';

  @override
  String get riVendorId => 'ID producenta';

  @override
  String get riDmrSupport => 'Obsługa DMR';

  @override
  String get riGmrsSupport => 'Obsługa GMRS';

  @override
  String get riHardwareSpeaker => 'Głośnik sprzętowy';

  @override
  String get riHardwareVersion => 'Wersja sprzętu';

  @override
  String get riSoftwareVersion => 'Wersja oprogramowania';

  @override
  String get riRegionCount => 'Liczba regionów';

  @override
  String get riMediumPower => 'Średnia moc';

  @override
  String get riChannelCount => 'Liczba kanałów';

  @override
  String get riNoaa => 'NOAA';

  @override
  String get riWeather => 'Pogoda';

  @override
  String riWeatherChannel(int number) {
    return 'Pogoda $number';
  }

  @override
  String get riBroadcastFm => 'Radio FM';

  @override
  String get riRadioLabel => 'Radiotelefon';

  @override
  String get riVfo => 'VFO';

  @override
  String get riFreqRangeCount => 'Liczba zakresów częstotliwości';

  @override
  String get riPowerOn => 'Włączone';

  @override
  String get riInTx => 'Nadawanie';

  @override
  String get riInRx => 'Odbieranie';

  @override
  String get riDoubleChannelLabel => 'Podwójny kanał';

  @override
  String get riScanning => 'Skanowanie';

  @override
  String get riCurrentChannelId => 'ID bieżącego kanału';

  @override
  String get riGpsLockedLabel => 'GPS zablokowany';

  @override
  String get riHfpConnected => 'HFP połączony';

  @override
  String get riAocConnected => 'AOC połączony';

  @override
  String get riRssi => 'RSSI';

  @override
  String get riCurrentRegion => 'Bieżący region';

  @override
  String get riAccuracy => 'Dokładność';

  @override
  String get riReceivedTime => 'Czas odbioru';

  @override
  String get riGpsTimeLocal => 'Czas lokalny GPS';

  @override
  String get riGpsTimeUtcLabel => 'Czas UTC GPS';

  @override
  String get tabDetach => 'Odłącz...';

  @override
  String get tabShow => 'Pokaż kartę';

  @override
  String get tabCustomize => 'Dostosuj...';

  @override
  String get menuCustomizeTabs => 'Dostosuj karty...';

  @override
  String get commonSave => 'Zapisz';

  @override
  String get radioReorder => 'Zmień kolejność...';

  @override
  String get radioReorderTitle => 'Zmień kolejność kanałów';

  @override
  String get radioReorderHint =>
      'Przeciągnij uchwyty lub użyj strzałek, aby zmienić kolejność kanałów.';

  @override
  String get radioReorderChanged =>
      'Lista kanałów się zmieniła. Otwórz ponownie okno zmiany kolejności, aby spróbować jeszcze raz.';

  @override
  String get tabCustomizeTitle => 'Dostosuj karty';

  @override
  String get tabCustomizeHint =>
      'Zaznacz karty, które mają być widoczne, i przeciągnij uchwyty, aby zmienić ich kolejność. Niektóre karty pojawiają się tylko wtedy, gdy dostępna jest odpowiednia funkcja lub układ.';

  @override
  String get tabCustomizeKeepOne =>
      'Pozostaw widoczną co najmniej jedną dostępną kartę.';

  @override
  String get tabRestoreDefaults => 'Przywróć domyślne';

  @override
  String get tabClear => 'Wyczyść';

  @override
  String get tabSaveToFile => 'Zapisz do pliku...';

  @override
  String get commonNoRadioConnected => 'Brak połączonego radiotelefonu.';

  @override
  String errorOpeningFileDialog(String error) {
    return 'Błąd podczas otwierania okna dialogowego pliku: $error';
  }

  @override
  String errorSavingFile(String error) {
    return 'Błąd podczas zapisywania pliku: $error';
  }

  @override
  String get debugSaveTitle => 'Zapisz dziennik debugowania';

  @override
  String debugLogSavedTo(String path) {
    return 'Dziennik debugowania zapisany w $path';
  }

  @override
  String get debugShowBluetoothFrames => 'Pokaż ramki Bluetooth';

  @override
  String get debugLoopbackMode => 'Tryb pętli zwrotnej';

  @override
  String get debugQueryDeviceNames => 'Zapytaj o nazwy urządzeń';

  @override
  String get debugRawCommand => 'Surowe polecenie...';

  @override
  String get debugAutoScroll => 'Automatyczne przewijanie';

  @override
  String get debugFirmwareUpdate => 'Aktualizacja oprogramowania układowego...';

  @override
  String get debugShowBuiltInMenus => 'Pokaż wbudowane menu';

  @override
  String get packetsCopyHex => 'Kopiuj pakiet HEX';

  @override
  String get packetsHexCopied => 'Pakiet HEX skopiowany do schowka';

  @override
  String get packetsCopyPackets => 'Kopiuj pakiety';

  @override
  String packetsCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Skopiowano $count pakietu do schowka',
      many: 'Skopiowano $count pakietów do schowka',
      few: 'Skopiowano $count pakiety do schowka',
      one: 'Skopiowano 1 pakiet do schowka',
    );
    return '$_temp0';
  }

  @override
  String get packetsSaveTitle => 'Zapisz zapis pakietów';

  @override
  String get packetsSaved => 'Zapis pakietów zapisany';

  @override
  String packetsSavedTo(String path) {
    return 'Zapis pakietów zapisany w $path';
  }

  @override
  String get packetsShowDecode => 'Pokaż dekodowanie pakietów';

  @override
  String get packetsEmpty => 'Brak zarejestrowanych pakietów';

  @override
  String get packetsColTime => 'Czas';

  @override
  String get packetsColChannel => 'Kanał';

  @override
  String get packetsColRadio => 'Radiotelefon';

  @override
  String get packetsColData => 'Dane';

  @override
  String get commonAdd => 'Dodaj';

  @override
  String get commonEdit => 'Edytuj';

  @override
  String get commonEditEllipsis => 'Edytuj...';

  @override
  String get commonAddEllipsis => 'Dodaj...';

  @override
  String get commonExportEllipsis => 'Eksportuj...';

  @override
  String get commonImportEllipsis => 'Importuj...';

  @override
  String get contactsTypeGeneric => 'Stacje ogólne';

  @override
  String get contactsTypeAprs => 'Stacje APRS';

  @override
  String get contactsTypeTerminal => 'Stacje terminalowe';

  @override
  String get contactsTypeBbs => 'Stacje BBS';

  @override
  String get contactsTypeWinlink => 'Stacje Winlink';

  @override
  String get contactsTypeTorrent => 'Stacje Torrent';

  @override
  String get contactsTypeAgwpe => 'Stacje AGWPE';

  @override
  String get contactsTypeSms => 'Kontakty SMS / telefon';

  @override
  String get contactsTypeEmail => 'Kontakty e-mail';

  @override
  String get contactsTypeMeshCore => 'Użytkownicy MeshCore';

  @override
  String get contactsExists =>
      'Stacja o tym znaku wywoławczym i typie już istnieje';

  @override
  String get contactsRemovePrompt => 'Usunąć wybraną stację?';

  @override
  String get contactsNoExport => 'Brak stacji do wyeksportowania';

  @override
  String get contactsExportTitle => 'Eksportuj stacje';

  @override
  String get contactsImportTitle => 'Importuj stacje';

  @override
  String contactsExported(int count) {
    return 'Wyeksportowano $count stacji';
  }

  @override
  String contactsImported(int count) {
    return 'Zaimportowano $count stacji';
  }

  @override
  String get contactsUnableOpen => 'Nie można otworzyć książki adresowej';

  @override
  String get contactsInvalid => 'Nieprawidłowa książka adresowa';

  @override
  String get contactsColCallsign => 'Znak wywoławczy';

  @override
  String get contactsColId => 'ID';

  @override
  String get contactsColName => 'Nazwa';

  @override
  String get contactsColDescription => 'Opis';

  @override
  String terminalHeaderWith(String callsign) {
    return 'Terminal - $callsign';
  }

  @override
  String get terminalNoRadio => 'Brak radiotelefonu dostępnego do połączenia.';

  @override
  String get terminalShowCallsign => 'Pokaż znak wywoławczy';

  @override
  String get terminalWordWrap => 'Zawijanie wierszy';

  @override
  String get terminalWaitForConnection => 'Oczekiwanie na połączenie...';

  @override
  String get terminalConnectLocalBbs => 'Połącz z lokalnym BBS';

  @override
  String get terminalWaitingForConnection => 'Oczekiwanie na połączenie...';

  @override
  String terminalConnectedFrom(String callsign) {
    return 'Połączono z $callsign';
  }

  @override
  String get terminalSend => 'Wyślij';

  @override
  String terminalConnectedTo(String callsign) {
    return 'Połączono z $callsign';
  }

  @override
  String terminalConnectingTo(String callsign) {
    return 'Łączenie z $callsign...';
  }

  @override
  String get terminalInvalidCallsignDest => 'Nieprawidłowy znak wywoławczy/cel';

  @override
  String get terminalInvalidCallsign => 'Nieprawidłowy znak wywoławczy';

  @override
  String get terminalNotConnected => 'Nie połączono';

  @override
  String get terminalBusy => 'Terminal jest już używany';

  @override
  String get terminalXaraRequiresAudio =>
      'Włącz dźwięk radia, aby używać XARA. XARA nie jest dostępne w przeglądarce ani w systemie iOS.';

  @override
  String get terminalXaraNoAnswer =>
      'Połączenie XARA nie powiodło się lub przekroczono czas oczekiwania.';

  @override
  String get terminalXaraLockTimeout =>
      'Nie udało się zablokować radia i dostroić go do kanału terminala.';

  @override
  String get terminalXaraDisconnectTimeout =>
      'Przekroczono czas oczekiwania na rozłączenie XARA; łącze zostało przerwane.';

  @override
  String get terminalXaraPathInvalid =>
      'Wprowadź maksymalnie dwa prawidłowe znaki wywoławcze digipeaterów, oddzielone przecinkami.';

  @override
  String terminalError(String error) {
    return 'Błąd: $error';
  }

  @override
  String get terminalBrotli =>
      'Odebrano pakiet skompresowany Brotli (nieobsługiwany)';

  @override
  String get terminalSendFile => 'Wyślij plik...';

  @override
  String get terminalSaveFileTitle => 'Zapisz odebrany plik';

  @override
  String get terminalCancelTransfer => 'Anuluj transfer';

  @override
  String get terminalTransferInProgress => 'Transfer pliku jest już w toku';

  @override
  String terminalSendingFile(String filename) {
    return 'Wysyłanie $filename...';
  }

  @override
  String terminalReceivingFile(String filename) {
    return 'Odbieranie $filename...';
  }

  @override
  String terminalFileSent(String filename) {
    return 'Plik wysłany: $filename';
  }

  @override
  String terminalFileReceived(String filename, int bytes) {
    return 'Plik odebrany: $filename ($bytes bajtów)';
  }

  @override
  String terminalFileTransferError(String message) {
    return 'Błąd transferu pliku: $message';
  }

  @override
  String get audioSectionDevices => 'Urządzenia';

  @override
  String get audioRefreshDevices => 'Odśwież listę urządzeń';

  @override
  String get audioOutput => 'Wyjście';

  @override
  String get audioInput => 'Wejście';

  @override
  String get audioVolume => 'Głośność';

  @override
  String get audioSquelch => 'Squelch';

  @override
  String get audioSectionComputer => 'Aplikacja';

  @override
  String get audioApplication => 'Głośność';

  @override
  String get audioMaster => 'Główny';

  @override
  String get audioMicGain => 'Wzmocnienie mikrofonu';

  @override
  String get audioMicNotAvailable =>
      'Nagrywanie z mikrofonu jest niedostępne na tej platformie.';

  @override
  String get audioMicNotSupported =>
      'Nagrywanie z mikrofonu nie jest tutaj obsługiwane.';

  @override
  String get audioSpectRadio => 'Spektrograf radiowy';

  @override
  String get audioSpectMic => 'Spektrograf mikrofonu';

  @override
  String get audioSpectNone => 'Spektrograf';

  @override
  String get audioSpectMenuNone => 'Brak spektrografu';

  @override
  String audioSignalQuality(String protocol) {
    return 'Jakość odbioru $protocol';
  }

  @override
  String audioSignalAnalysis(String protocol) {
    return 'Analiza sygnału $protocol';
  }

  @override
  String get audioDefault => 'Domyślne';

  @override
  String get audioMute => 'Wycisz';

  @override
  String get audioUnmute => 'Wyłącz wyciszenie';

  @override
  String get audioEnable => 'Włącz';

  @override
  String get audioDisable => 'Wyłącz';

  @override
  String get audioNa => 'Nd.';

  @override
  String get bbsCustomize => 'Dostosuj...';

  @override
  String get bbsCustomizeTitle => 'Dostosuj BBS';

  @override
  String get bbsCustomizeGeneral => 'Ogólne';

  @override
  String get bbsCustomizeGames => 'Gry';

  @override
  String get bbsCustomizeAprs => 'APRS';

  @override
  String get bbsWelcomeMessage => 'Wiadomość powitalna';

  @override
  String get bbsWelcomeMessageHelp => 'Wyświetlana na górze menu głównego BBS.';

  @override
  String get bbsAnnouncement => 'Ogłoszenie';

  @override
  String get bbsAnnouncementEnable => 'Włącz ogłoszenie';

  @override
  String get bbsAnnouncementText => 'Treść ogłoszenia';

  @override
  String get bbsAnnouncementHelp =>
      'Dodaje do menu BBS opcję [N]ews, która wyświetla ten tekst. Stacje są o nim informowane po połączeniu.';

  @override
  String get bbsCallsignLookup => 'Wyszukiwanie znaków';

  @override
  String get bbsCallsignLookupEnable => 'Włącz wyszukiwanie znaków';

  @override
  String get bbsCallsignLookupHelp =>
      'Stacje mogą sprawdzić dane licencji w lokalnej bazie znaków poleceniem C <znak>, gdy baza jest zainstalowana.';

  @override
  String get bbsUploads => 'Przesyłanie';

  @override
  String get bbsMaxUploadSize => 'Maksymalny rozmiar przesyłania (KB)';

  @override
  String bbsMaxUploadSizeInvalid(int max) {
    return 'Podaj rozmiar od 1 do $max KB';
  }

  @override
  String get bbsUploadsHelp =>
      'Stacje przesyłają pliki przez YAPP w połączeniu AX.25 lub z webowego BBS.';

  @override
  String get bbsDownloads => 'Pobieranie';

  @override
  String get bbsDownloadsHelp =>
      'Każdy plik w obszarze plików BBS jest udostępniany do pobrania. Dodaj lub usuń pliki, aby wybrać, co jest udostępniane.';

  @override
  String get bbsManageFiles => 'Zarządzaj plikami...';

  @override
  String get bbsGamesEnable => 'Włącz gry';

  @override
  String get bbsGamesHelp =>
      'Stacje wyświetlają gry poleceniem G, uruchamiają grę poleceniem G <numer> i kończą poleceniem QUIT.';

  @override
  String get bbsGameGuess => 'Zgadnij liczbę';

  @override
  String get bbsGameHangman => 'Wisielec';

  @override
  String get bbsGameMorse => 'Quiz Morse\'a';

  @override
  String get bbsGameTtt => 'Kółko i krzyżyk';

  @override
  String get bbsAprsMessagesEnable => 'Włącz wiadomości APRS';

  @override
  String get bbsAprsMessagesHelp =>
      'Stacje mogą wyświetlić usłyszane wiadomości APRS poleceniem A, a te zaadresowane do nich poleceniem AM.';

  @override
  String get bbsAprsLookupEnable => 'Włącz wyszukiwanie stacji APRS';

  @override
  String get bbsAprsLookupHelp =>
      'Stacje mogą zobaczyć ostatnią pozycję, komentarz i pogodę odebrane od stacji APRS poleceniem AP <znak>.';

  @override
  String get bbsAprsHeardEnable => 'Włącz listę słyszanych stacji APRS';

  @override
  String get bbsAprsHeardHelp =>
      'Stacje mogą wyświetlić ostatnio słyszane stacje APRS poleceniem AH.';

  @override
  String get bbsCustomizeWinlink => 'Winlink';

  @override
  String get bbsWinlinkGateway => 'Bramka Winlink';

  @override
  String get bbsWinlinkGatewayEnable => 'Działaj jako bramka Winlink';

  @override
  String get bbsWinlinkGatewayHelp =>
      'Łączące się stacje Winlink są przekazywane do CMS Winlink przez Internet z ich własnym znakiem. Gdy wyłączone lub CMS jest nieosiągalny, poczta jest wymieniana z lokalną skrzynką tej stacji.';

  @override
  String get bbsCustomizeAccess => 'Dostęp';

  @override
  String get bbsAccessMode => 'Dostęp stacji';

  @override
  String get bbsAccessOpen =>
      'Otwarte dla wszystkich stacji poza listą zablokowanych';

  @override
  String get bbsAccessAllowListOnly => 'Tylko stacje z listy dozwolonych';

  @override
  String get bbsAccessHelp =>
      'Znak bez SSID (N0CALL) pasuje do wszystkich jego SSID; z SSID (N0CALL-7) tylko do tego. Dotyczy połączeń radiowych i webowych. Znaki webowe nie są weryfikowane.';

  @override
  String get bbsAllowList => 'Lista dozwolonych';

  @override
  String get bbsDenyList => 'Lista zablokowanych';

  @override
  String get bbsAccessCallsign => 'Znak';

  @override
  String get bbsAccessAdd => 'Dodaj';

  @override
  String get bbsAccessRemove => 'Usuń';

  @override
  String get bbsAccessEmpty => 'Brak stacji';

  @override
  String get bbsAccessInvalidCallsign => 'Wpisz poprawny znak';

  @override
  String get bbsHeaderActive => 'BBS - Aktywny';

  @override
  String get bbsActivate => 'Aktywuj';

  @override
  String get bbsDeactivate => 'Dezaktywuj';

  @override
  String get bbsViewTraffic => 'Wyświetl ruch';

  @override
  String get bbsClearTraffic => 'Wyczyść ruch';

  @override
  String get bbsClearStats => 'Wyczyść statystyki';

  @override
  String get bbsColCallSign => 'Znak wywoławczy';

  @override
  String get bbsColLastSeen => 'Ostatnio widziany';

  @override
  String get bbsColStats => 'Statystyki';

  @override
  String get bbsTraffic => 'Ruch';

  @override
  String get bbsJustNow => 'Przed chwilą';

  @override
  String get bbsFiles => 'Pliki';

  @override
  String get bbsFilesTitle => 'Pliki BBS';

  @override
  String get bbsFilesAdd => 'Dodaj pliki...';

  @override
  String get bbsFilesOpenFolder => 'Otwórz folder';

  @override
  String get bbsFilesEmpty =>
      'Brak plików. Dodaj pliki tutaj, skopiuj je do folderu lub pozwól stacjom je przesłać.';

  @override
  String get bbsFilesAllowUploads =>
      'Zezwalaj stacjom na przesyłanie plików do BBS';

  @override
  String get bbsFilesColName => 'Nazwa';

  @override
  String get bbsFilesColSize => 'Rozmiar';

  @override
  String get bbsFilesColUploader => 'Przesłane przez';

  @override
  String get bbsFilesColDate => 'Data';

  @override
  String get bbsFilesSysop => 'Sysop';

  @override
  String bbsFilesDeleteConfirm(String name) {
    return 'Usunąć $name?';
  }

  @override
  String bbsFilesAddFailed(String name) {
    return 'Nie można dodać $name.';
  }

  @override
  String get bbsAllSessions => 'Wszystkie sesje';

  @override
  String bbsAllSessionsCount(int count) {
    return 'Wszystkie sesje (aktywne: $count)';
  }

  @override
  String get bbsSessionEnded => 'zakończona';

  @override
  String get bbsNoActiveSessions => 'Brak aktywnych sesji';

  @override
  String get bbsSessionPickerTooltip => 'Wybierz sesję do śledzenia';

  @override
  String get bbsShowSessionTraffic => 'Pokaż ruch sesji';

  @override
  String bbsMinAgo(int n) {
    return '$n min temu';
  }

  @override
  String bbsHoursAgo(int n) {
    return '$n godz. temu';
  }

  @override
  String bbsDaysAgo(int n) {
    return '$n dni temu';
  }

  @override
  String get commonDelete => 'Usuń';

  @override
  String get torrentAddFile => 'Dodaj plik';

  @override
  String get torrentShowDetails => 'Pokaż szczegóły';

  @override
  String get torrentFileSaved => 'Plik zapisany.';

  @override
  String get torrentFileDataUnavailable =>
      'Błąd zapisu: dane pliku niedostępne';

  @override
  String get torrentUnknownError => 'Nieznany błąd';

  @override
  String get torrentSaveTitle => 'Zapisz plik torrent';

  @override
  String get torrentNoRadios =>
      'Brak połączonego radiotelefonu. Najpierw połącz radiotelefon.';

  @override
  String get torrentMultiRadio =>
      'Tryb torrent z wieloma radiotelefonami nie jest jeszcze obsługiwany.';

  @override
  String get torrentDropSingle => 'Upuść tylko jeden plik.';

  @override
  String get torrentDeletePrompt => 'Usunąć wybrany plik torrent?';

  @override
  String get torrentPause => 'Wstrzymaj';

  @override
  String get torrentShare => 'Udostępnij';

  @override
  String get torrentRequest => 'Zażądaj';

  @override
  String get torrentSaveAs => 'Zapisz jako...';

  @override
  String get torrentDropToShare => 'Upuść plik, aby udostępnić';

  @override
  String get torrentNoFiles =>
      'Brak plików torrent. Dodaj plik lub upuść jeden, aby udostępnić.';

  @override
  String get torrentUnknownSource => 'Nieznane';

  @override
  String get torrentColFile => 'Plik';

  @override
  String get torrentColMode => 'Tryb';

  @override
  String get torrentDetailFileName => 'Nazwa pliku';

  @override
  String get torrentDetailSource => 'Źródło';

  @override
  String get torrentDetailFileSize => 'Rozmiar pliku';

  @override
  String torrentBytes(int count) {
    return '$count bajtów';
  }

  @override
  String get torrentDetailCompression => 'Kompresja';

  @override
  String get torrentDetailBlocks => 'Bloki';

  @override
  String get torrentDetailsTitle => 'Szczegóły torrent';

  @override
  String get torrentSelectPrompt => 'Wybierz torrent, aby wyświetlić szczegóły';

  @override
  String get torrentModePaused => 'Wstrzymany';

  @override
  String get torrentModeSharing => 'Udostępnianie';

  @override
  String get torrentModeRequesting => 'Żądanie';

  @override
  String get torrentModeError => 'Błąd';

  @override
  String get torrentCompUnknown => 'Nieznana';

  @override
  String get mailInbox => 'Odebrane';

  @override
  String get mailOutbox => 'Wychodzące';

  @override
  String get mailDraft => 'Robocze';

  @override
  String get mailSent => 'Wysłane';

  @override
  String get mailArchive => 'Archiwum';

  @override
  String get mailTrash => 'Kosz';

  @override
  String get mailInternet => 'Internet';

  @override
  String get mailDeleteTitle => 'Usuń wiadomość';

  @override
  String get mailMoveToTrashTitle => 'Przenieś do kosza';

  @override
  String get mailDeletePermanent =>
      'Trwale usunąć wybraną wiadomość? Tej operacji nie można cofnąć.';

  @override
  String get mailMoveToTrashPrompt => 'Przenieść wybraną wiadomość do kosza?';

  @override
  String get mailMove => 'Przenieś';

  @override
  String get mailMoveToMenu => 'Przenie? do';

  @override
  String mailSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zaznaczono $count wiadomości',
      many: 'Zaznaczono $count wiadomości',
      few: 'Zaznaczono $count wiadomości',
      one: 'Zaznaczono 1 wiadomość',
    );
    return '$_temp0';
  }

  @override
  String mailMoveToTrashPromptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Przenieść $count wybranej wiadomości do kosza?',
      many: 'Przenieść $count wybranych wiadomości do kosza?',
      few: 'Przenieść $count wybrane wiadomości do kosza?',
      one: 'Przenieść wybraną wiadomość do kosza?',
    );
    return '$_temp0';
  }

  @override
  String mailDeletePermanentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Trwale usunąć $count wybranej wiadomości? Tej operacji nie można cofnąć.',
      many:
          'Trwale usunąć $count wybranych wiadomości? Tej operacji nie można cofnąć.',
      few:
          'Trwale usunąć $count wybrane wiadomości? Tej operacji nie można cofnąć.',
      one: 'Trwale usunąć wybraną wiadomość? Tej operacji nie można cofnąć.',
    );
    return '$_temp0';
  }

  @override
  String mailMoveTo(String mailbox) {
    return 'Przenieś do: $mailbox';
  }

  @override
  String get mailOpen => 'Otwórz';

  @override
  String get mailReply => 'Odpowiedz';

  @override
  String get mailReplyAll => 'Odpowiedz wszystkim';

  @override
  String get mailForward => 'Prześlij dalej';

  @override
  String get mailShowPreview => 'Pokaż podgląd';

  @override
  String get mailBackup => 'Utwórz kopię zapasową poczty...';

  @override
  String get mailRestore => 'Przywróć pocztę...';

  @override
  String get mailShowTraffic => 'Wyświetl ruch...';

  @override
  String mailBackupFailed(String error) {
    return 'Tworzenie kopii zapasowej nie powiodło się: $error';
  }

  @override
  String get mailBackupTitle => 'Kopia zapasowa poczty';

  @override
  String get mailBackupSuccess => 'Kopia zapasowa zakończona pomyślnie.';

  @override
  String get mailRestoreTitle => 'Przywróć pocztę';

  @override
  String get mailRestoreUnableOpen =>
      'Nie można otworzyć pliku kopii zapasowej';

  @override
  String mailRestoreFailed(String error) {
    return 'Przywracanie nie powiodło się: $error';
  }

  @override
  String get mailNew => 'Nowa';

  @override
  String get mailNewMail => 'Nowa wiadomość';

  @override
  String get mailColTime => 'Czas';

  @override
  String get mailColTo => 'Do';

  @override
  String get mailColFrom => 'Od';

  @override
  String get mailColSubject => 'Temat';

  @override
  String get mailSelectPreview => 'Wybierz wiadomość do podglądu';

  @override
  String get commonUnknown => 'Nieznane';

  @override
  String get mapOfflineMode => 'Tryb offline';

  @override
  String get mapOfflineMap => 'Mapa offline';

  @override
  String get mapCacheArea => 'Zapisz obszar w pamięci podręcznej...';

  @override
  String get mapCenterGps => 'Wyśrodkuj na GPS';

  @override
  String get mapShowTracks => 'Pokaż ślady APRS';

  @override
  String get mapShowAprsRf => 'Pokaż APRS-RF';

  @override
  String get mapShowMarkers => 'Pokaż znaczniki';

  @override
  String get mapShowAirplanes => 'Pokaż samoloty';

  @override
  String get mapLargeMarkers => 'Duże znaczniki';

  @override
  String get mapShowAprsSymbols => 'Pokaż symbole APRS';

  @override
  String get mapShowWinlinkGateways => 'Pokaż bramki Winlink';

  @override
  String get mapShowMeshCore => 'Pokaż stacje MeshCore';

  @override
  String get meshTypeCompanion => 'Radio towarzyszące';

  @override
  String get meshTypeRepeater => 'Przemiennik';

  @override
  String get meshTypeRoom => 'Serwer pokoju';

  @override
  String get meshTypeSensor => 'Czujnik';

  @override
  String get winlinkGatewayFrequencies => 'Częstotliwości';

  @override
  String get mapShowContactsOnly => 'Pokaż tylko kontakty';

  @override
  String get mapFilterAll => 'Wszystkie';

  @override
  String get mapFilterLast30 => 'Ostatnie 30 minut';

  @override
  String get mapFilterLastHour => 'Ostatnia godzina';

  @override
  String get mapFilterLast6 => 'Ostatnie 6 godzin';

  @override
  String get mapFilterLast12 => 'Ostatnie 12 godzin';

  @override
  String get mapFilterLast24 => 'Ostatnie 24 godziny';

  @override
  String get mapCacheTitle => 'Zapisz obszar mapy w pamięci podręcznej';

  @override
  String mapCachePrompt(int count, int minZoom, int maxZoom) {
    return 'Pobrać $count kafelków dla poziomów powiększenia $minZoom–$maxZoom?\n\nSpowoduje to zapisanie wybranego obszaru w pamięci podręcznej do użytku offline.';
  }

  @override
  String get mapDownloadingTitle => 'Pobieranie kafelków';

  @override
  String mapTilesProgress(int done, int total) {
    return '$done / $total kafelków';
  }

  @override
  String get mapDragToSelect =>
      'Przeciągnij, aby wybrać obszar do zapisania w pamięci podręcznej';

  @override
  String get mapMeasureTool => 'Zmierz odległość';

  @override
  String get mapStationMessage => 'Wyślij wiadomość';

  @override
  String get mapStationCenter => 'Powiększ do stacji';

  @override
  String get mapStationAddContact => 'Dodaj kontakt';

  @override
  String get mapStationAddWinlink => 'Dodaj Winlink';

  @override
  String get mapStationsHere => 'Stacje tutaj';

  @override
  String get mapWinlinkSyncMail => 'Synchronizuj poczt?';

  @override
  String get mapWinlinkSyncUnavailable =>
      '?aden wolny radiotelefon nie si?ga tej bramki lub synchronizacja poczty ju? trwa';

  @override
  String get mapWinlinkChooseFrequency => 'Cz?stotliwo?? i protok??';

  @override
  String get mapWinlinkChooseRadio => 'Radiotelefon';

  @override
  String get aprsNoChannel => 'Brak radiotelefonu z kanałem APRS';

  @override
  String get aprsNoLoadedChannels =>
      'Brak radiotelefonu z załadowanymi kanałami';

  @override
  String get aprsDetails => 'Szczegóły...';

  @override
  String get aprsShowLocation => 'Pokaż lokalizację...';

  @override
  String get aprsSetReceiver => 'Ustaw jako odbiorcę';

  @override
  String get aprsCopyMessage => 'Kopiuj wiadomość';

  @override
  String get aprsCopyCallsign => 'Kopiuj znak wywoławczy';

  @override
  String get callsignLookup => 'Wyszukaj...';

  @override
  String get aprsCopyChannel => 'Kopiuj kanał';

  @override
  String get aprsClearTitle => 'Wyczyść wiadomości APRS';

  @override
  String get aprsClearPrompt =>
      'Wyczyścić wszystkie wiadomości APRS? Spowoduje to również usunięcie wszystkich znaczników APRS z mapy. Tej operacji nie można cofnąć.';

  @override
  String get aprsClearContactPrompt =>
      'Wyczyścić wszystkie wiadomości z tym kontaktem? Tej operacji nie można cofnąć.';

  @override
  String get aprsShowAll => 'Pokaż telemetrię';

  @override
  String get aprsShowAprsIs => 'Pokaż APRS-IS';

  @override
  String get aprsMessengerMode => 'Tryb komunikatora';

  @override
  String get aprsAllMessages => 'Wszystkie wiadomości APRS';

  @override
  String get aprsAddContact => 'Dodaj kontakt...';

  @override
  String get aprsNoConversations => 'Brak rozmów';

  @override
  String get aprsSelectConversation => 'Wybierz rozmowę';

  @override
  String get aprsSendSms => 'Wyślij wiadomość SMS...';

  @override
  String get aprsWeatherReport => 'Raport pogodowy...';

  @override
  String get aprsBeaconSettingsMenu => 'Ustawienia beacona...';

  @override
  String get aprsSoftwareBeaconMenu => 'Beacon programowy...';

  @override
  String get softwareBeaconTitle => 'Beacon programowy';

  @override
  String get softwareBeaconIntro =>
      'Beacon programowy okresowo nadaje Twoją pozycję lub status APRS na kanale „APRS” przy użyciu Twojego znaku wywoławczego. Jest wysyłany przez Internet (APRS-IS), gdy jest skonfigurowany, a także przez wybrane radio, jeśli zostało wybrane.';

  @override
  String get softwareBeaconSymbol => 'Symbol APRS';

  @override
  String get softwareBeaconMessage => 'Wiadomość';

  @override
  String get softwareBeaconMessageHint => 'Opcjonalny tekst statusu';

  @override
  String get softwareBeaconIncludeLocation => 'Dołącz moją lokalizację';

  @override
  String get softwareBeaconRadio => 'Preferowane radio';

  @override
  String get softwareBeaconInternetOnly => 'Tylko Internet';

  @override
  String get softwareBeaconNoCallsign =>
      'Skonfiguruj swój znak wywoławczy w Ustawieniach przed użyciem beacona programowego.';

  @override
  String get softwareBeaconManual => 'Ręcznie';

  @override
  String aprsSoftwareBeaconActive(String interval) {
    return 'Beacon programowy jest aktywny, interwał: $interval. Kliknij, aby zobaczyć opcje.';
  }

  @override
  String get aprsSoftwareBeaconManualMode =>
      'Beacon programowy działa w trybie ręcznym. Kliknij, aby zobaczyć opcje.';

  @override
  String get aprsSoftwareBeaconSendNow => 'Wyślij beacon teraz';

  @override
  String get aprsSoftwareBeaconSent => 'Beacon wysłany.';

  @override
  String get aprsSoftwareBeaconNotSent =>
      'Beacon nie został wysłany. Ustaw swój znak wywoławczy i dołącz swoją lokalizację lub wiadomość.';

  @override
  String get aprsSoftwareBeaconNoLocation =>
      'Beacon nie został wysłany. Pozycja nie jest jeszcze dostępna. Ustaw źródło lokalizacji (ręczne, urządzenie, GPS lub GPS radia) albo dodaj wiadomość beaconu.';

  @override
  String get softwareBeaconSmartHint =>
      'Wysyła dodatkowy beacon między beaconami interwałowymi, gdy przemieścisz się na znaczną odległość lub zmienisz kierunek.';

  @override
  String get aprsDigipeaterMenu => 'Digipeater...';

  @override
  String get digipeaterTitle => 'Digipeater APRS';

  @override
  String get digipeaterIntro =>
      'Digipeater retransmituje kwalifikujące się pakiety APRS, które odbiera na kanale APRS. Gdy jest włączony, wybrane radio jest zablokowane na kanale APRS.';

  @override
  String get digipeaterEnable => 'Włącz digipeater';

  @override
  String get digipeaterRadio => 'Radio';

  @override
  String get digipeaterHandleWideN => 'Powtarzaj pakiety WIDEn-N';

  @override
  String get digipeaterFillIn => 'Tylko fill-in (WIDE1-1)';

  @override
  String get digipeaterSubstituteCall => 'Wstaw mój znak wywoławczy do ścieżki';

  @override
  String get digipeaterMaxHops => 'Maks. przeskoków';

  @override
  String get digipeaterDedupSeconds => 'Okno deduplikacji (s)';

  @override
  String get digipeaterAliases => 'Własne aliasy';

  @override
  String get digipeaterAliasesHint => 'np. RELAY, WIDE1-1';

  @override
  String get digipeaterAliasesInvalid =>
      'Jeden lub więcej aliasów nie jest prawidłowym znakiem wywoławczym.';

  @override
  String get digipeaterNoCallsign =>
      'Skonfiguruj swój znak wywoławczy w Ustawieniach przed użyciem digipeatera.';

  @override
  String get digipeaterNoAprsChannel =>
      'Wybrane radio nie ma kanału APRS. Skonfiguruj go, aby włączyć digipeater.';

  @override
  String get aprsDropShare => 'Upuść, aby udostępnić ten kanał';

  @override
  String get aprsBeaconWarning =>
      'Nadawanie beacona jest włączone na bieżącym kanale, co nie jest zalecane.';

  @override
  String aprsBeaconActive(String interval) {
    return 'Beacon radiowy jest aktywny, interwał: $interval.';
  }

  @override
  String get aprsBeaconSettings => 'Ustawienia beacona';

  @override
  String aprsIntervalSeconds(int count) {
    return '$count sekund';
  }

  @override
  String get aprsIntervalMinute => '1 minuta';

  @override
  String aprsIntervalMinutes(int count) {
    return '$count minut';
  }

  @override
  String get aprsMissingChannel =>
      'Na połączonym radiotelefonie nie skonfigurowano kanału „APRS”. Dodaj kanał APRS, aby wysyłać i odbierać wiadomości APRS.';

  @override
  String aprsMissingRoute(String route) {
    return 'Trasa APRS „$route” dla tego kontaktu już nie istnieje. Wiadomości będą wysyłane bez ścieżki digipeatera, dopóki nie zaktualizujesz kontaktu.';
  }

  @override
  String get aprsSetup => 'Konfiguruj';

  @override
  String get aprsTypeMessage => 'Wpisz wiadomość...';

  @override
  String get commonYes => 'Tak';

  @override
  String get commonNo => 'Nie';

  @override
  String get commonSend => 'Wyślij';

  @override
  String commonSavedTo(String path) {
    return 'Zapisano w $path';
  }

  @override
  String commsFailedLoadImage(String error) {
    return 'Nie udało się załadować obrazu: $error';
  }

  @override
  String commsFailedSaveImage(String error) {
    return 'Nie udało się zapisać obrazu: $error';
  }

  @override
  String commsFailedEncodeSstv(String error) {
    return 'Nie udało się zakodować dźwięku SSTV: $error';
  }

  @override
  String commsFailedLoadAudio(String error) {
    return 'Nie udało się załadować dźwięku: $error';
  }

  @override
  String get commsUnsupportedWav => 'Nieobsługiwany lub pusty plik WAV.';

  @override
  String get commsSstvWebUnavailable =>
      'Przechwytywanie/transmisja obrazu SSTV jest niedostępne w wersji web.';

  @override
  String get commsNoRadioVoice =>
      'Brak radiotelefonu połączonego do transmisji głosowej.';

  @override
  String get commsSelectImageTitle => 'Wybierz obraz dla SSTV';

  @override
  String get commsSelectWavTitle => 'Wybierz plik audio WAV';

  @override
  String get commsRecordingWebUnavailable =>
      'Odtwarzanie nagrań z plików jest niedostępne w wersji web.';

  @override
  String get commsFileNoLongerExists => 'Plik już nie istnieje.';

  @override
  String get commsSaveAsTitle => 'Zapisz jako';

  @override
  String get commsExportCsv => 'Zapisz jako CSV...';

  @override
  String get commsExportTxt => 'Zapisz jako TXT...';

  @override
  String get commsSearchHistory => 'Przeszukaj histori?...';

  @override
  String get commsSearchTitle => 'Przeszukaj histori?';

  @override
  String get commsSearchHint =>
      'Szukaj tekstu, znak?w wywo?awczych lub kana??w';

  @override
  String get commsSearchTypeAll => 'Wszystkie typy';

  @override
  String get commsSearchTypeSpeech => 'Mowa';

  @override
  String get commsSearchTypeMessages => 'Wiadomo?ci tekstowe';

  @override
  String get commsSearchTypeMorse => 'Morse';

  @override
  String get commsSearchTypeRecordings => 'Nagrania';

  @override
  String get commsSearchTypePictures => 'Obrazy';

  @override
  String get commsSearchTypeOther => 'Inne';

  @override
  String get commsSearchDirectionAll => 'Odebrane i wys?ane';

  @override
  String get commsSearchDirectionReceived => 'Odebrane';

  @override
  String get commsSearchDirectionSent => 'Wys?ane';

  @override
  String get commsSearchAnyDate => 'Dowolna data';

  @override
  String get commsSearchClearDates => 'Wyczy?? daty';

  @override
  String commsSearchMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dopasowania',
      many: '$count dopasowa?',
      few: '$count dopasowania',
      one: '1 dopasowanie',
    );
    return '$_temp0';
  }

  @override
  String commsSearchPageResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wyniku na tej stronie',
      many: '$count wynik?w na tej stronie',
      few: '$count wyniki na tej stronie',
      one: '1 wynik na tej stronie',
    );
    return '$_temp0';
  }

  @override
  String get commsSearchNoResults => 'Brak pasuj?cych wpis?w';

  @override
  String get commsSearchSaveResults => 'Zapisz wyniki';

  @override
  String commsSearchExportLimited(int count) {
    return 'Zapisano tylko $count najnowszych pasuj?cych wpis?w.';
  }

  @override
  String get commsNoMessagesToSave => 'Brak wiadomości do zapisania';

  @override
  String get commsTransmitDisabledAprs =>
      'Transmisja jest wyłączona, gdy VFO A jest ustawione na kanał APRS.';

  @override
  String get commsAprsSatelliteUseAprsTab =>
      'Śledzenie satelity APRS. Do nadawania użyj karty APRS.';

  @override
  String get commsWaitTransmission =>
      'Poczekaj na zakończenie bieżącej transmisji.';

  @override
  String get commsConnectRadioChat =>
      'Połącz radiotelefon przed wysłaniem wiadomości czatu.';

  @override
  String get commsEnableAudioMode =>
      'Włącz dźwięk (przycisk Włącz) przed nadawaniem w tym trybie.';

  @override
  String get commsMicNotSupported =>
      'Nagrywanie z mikrofonu nie jest obsługiwane na tej platformie.';

  @override
  String get commsConnectRadioPtt =>
      'Połącz radiotelefon przed użyciem funkcji Push-to-Talk.';

  @override
  String get commsEnableAudioPtt =>
      'Włącz dźwięk (przycisk Włącz) przed użyciem funkcji Push-to-Talk.';

  @override
  String get commsSwitchChatShare =>
      'Przełącz na tryb czatu, aby udostępnić kanał.';

  @override
  String get commsModePtt => 'PTT';

  @override
  String get commsModeChat => 'Czat';

  @override
  String get commsModeSpeak => 'Mowa';

  @override
  String get commsModeMorse => 'Morse';

  @override
  String get morseBeaconMenu => 'Radiolatarnia Morse’a…';

  @override
  String get morseBeaconTitle => 'Radiolatarnia Morse’a';

  @override
  String get morseBeaconInterval => 'Odstęp (minuty)';

  @override
  String get morseBeaconClear => 'Wymagany czas wolnego kanału (sekundy)';

  @override
  String morseBeaconSpeed(int wpm) {
    return 'Prędkość: $wpm słów/min';
  }

  @override
  String get morseBeaconListen => 'Odsłuchaj';

  @override
  String get morseBeaconStart => 'Uruchom radiolatarnię';

  @override
  String morseBeaconNext(String time) {
    return 'Następna transmisja za $time';
  }

  @override
  String get morseBeaconWaiting => 'Oczekiwanie na wolny kanał';

  @override
  String get morseBeaconSending => 'Nadawanie';

  @override
  String get morseBeaconSendNow => 'Nadaj teraz';

  @override
  String get morseBeaconPreviewFailed => 'Nie można odtworzyć sygnału Morse’a.';

  @override
  String get morseBeaconUnavailable =>
      'Wybierz kanał FM z włączonym nadawaniem w podłączonym radiu z aktywnym dźwiękiem.';

  @override
  String get morseBeaconFailed =>
      'Nadawanie przerwano lub nie powiodło się. Uruchom radiolatarnię ponownie.';

  @override
  String get commsModeDtmf => 'DTMF';

  @override
  String get commsRecordAudio => 'Nagraj dźwięk';

  @override
  String get commsSendImage => 'Wyślij obraz...';

  @override
  String get commsSendAudio => 'Wyślij dźwięk...';

  @override
  String get commsPttReleaseSettings => 'Ustawienia zwolnienia PTT...';

  @override
  String get commsClearHistory => 'Wyczyść historię';

  @override
  String get commsShowImage => 'Pokaż obraz...';

  @override
  String get commsPlayRecording => 'Odtwórz nagranie...';

  @override
  String get commsSaveAsMenu => 'Zapisz jako...';

  @override
  String get commsShowLocation => 'Pokaż lokalizację';

  @override
  String get commsClearHistoryPrompt =>
      'Czy na pewno chcesz wyczyścić historię głosową?';

  @override
  String get commsAudioMuted => 'Dźwięk jest wyciszony.';

  @override
  String get commsUnmute => 'Wyłącz wyciszenie';

  @override
  String get commsDeemphasisWarning =>
      'Deemfaza kanału VFO A jest włączona i pogorszy transfery danych.';

  @override
  String get commsAudioRelay => 'Przekaźnik audio';

  @override
  String get commsAudioRelayWarning =>
      'Włącz przekaźnik audio, aby nagrywać odebrany głos i wysyłać zbuforowane nagranie natychmiast po zakończeniu odbioru, realizując funkcję przekaźnika echa. Zwykle używany do przekazywania z wysoko położonych miejsc lub między dwoma miejscami bez bezpośredniego połączenia za pośrednictwem stacji trzeciej. Włączenie go na zwykłej stacji przekaźnikowej spowoduje zamieszanie w łączności.';

  @override
  String get commsAudioRelayEnable => 'Włącz';

  @override
  String get commsAudioRelayEnabledBanner =>
      'Przekaźnik audio jest włączony. Radio retransmituje wszystko, co odbierze.';

  @override
  String get commsAudioRelayDisable => 'Wyłącz';

  @override
  String get commsPttTransmitting => 'Trwa transmisja';

  @override
  String get commsPttHold => 'PTT - Przytrzymaj, aby nadawać';

  @override
  String get commsDtmfHint => 'Wprowadź cyfry DTMF (0-9, *, #)...';

  @override
  String get commsChannelInfo => 'Informacje o kanale';

  @override
  String get commsAllStarNodeTitle => 'Węzeł AllStarLink';

  @override
  String get commsAllStarNodeStart => 'Uruchom węzeł';

  @override
  String get commsAllStarNodeNotConfigured =>
      'Ustaw numer węzła i hasło AllStarLink w Ustawienia → AllStarLink przed hostowaniem węzła.';

  @override
  String commsAllStarNodeControlOpNotice(String node) {
    return 'Hostować węzeł AllStarLink $node? To radio będzie przekazywać cały dźwięk sieciowy na RF. Jesteś operatorem kontrolnym i odpowiadasz za wszystkie transmisje.';
  }

  @override
  String commsAllStarNodeHosting(int count) {
    return 'Hostowanie węzła AllStarLink (połączono $count)';
  }

  @override
  String get mailComposeNewTitle => 'Nowa wiadomość';

  @override
  String get mailComposeEditTitle => 'Edytuj wiadomość';

  @override
  String get mailDiscardChanges => 'Odrzucić zmiany w tej wiadomości?';

  @override
  String get mailDiscardMessage => 'Odrzucić tę wiadomość?';

  @override
  String get mailDiscard => 'Odrzuć';

  @override
  String get mailAddCc => 'Dodaj DW';

  @override
  String get mailCc => 'DW';

  @override
  String get mailRemoveCc => 'Usuń DW';

  @override
  String get mailAddContact => 'Dodaj z kontaktów';

  @override
  String get mailContactsTitle => 'Kontakty';

  @override
  String get mailNoContacts => 'Nie znaleziono kontaktów';

  @override
  String get mailAddToContacts => 'Dodaj do kontaktów';

  @override
  String get mailMessageLabel => 'Wiadomość';

  @override
  String get mailSaveDraft => 'Zapisz wersję roboczą';

  @override
  String get mailAttachmentsLabel => 'Załączniki';

  @override
  String get mailAddAttachment => 'Dodaj załącznik';

  @override
  String get mailRemoveAttachment => 'Usuń załącznik';

  @override
  String get mailSaveAttachment => 'Zapisz załącznik';

  @override
  String get mailAttachmentDropHint =>
      'Przeciągnij pliki tutaj, aby je załączyć';

  @override
  String mailAttachmentReadFailed(String name) {
    return 'Nie udało się odczytać pliku: $name';
  }

  @override
  String mailAttachmentSaved(String name) {
    return 'Zapisano „$name”';
  }

  @override
  String mailAttachmentLargeWarning(String size) {
    return 'Duże załączniki ($size) mogą wymagać dużo czasu podczas wysyłania przez radio.';
  }

  @override
  String get smsTitle => 'APRS SMS';

  @override
  String get smsPhoneNumber => 'Numer telefonu';

  @override
  String get smsAliasLabel => 'Alias';

  @override
  String get smsOperation => 'Operacja';

  @override
  String get smsOpSendPhone => 'Wyślij wiadomość na numer telefonu';

  @override
  String get smsOpSendAlias => 'Wyślij wiadomość na alias';

  @override
  String get smsOpCreateAlias => 'Utwórz alias';

  @override
  String get smsOpRemoveAlias => 'Usuń alias';

  @override
  String get smsOpCheckMissed => 'Sprawdź pominięte wiadomości';

  @override
  String get smsOpDeleteMissed => 'Usuń pominięte wiadomości';

  @override
  String get smsHelpSendPhone =>
      'Wpisz docelowy numer telefonu i swoją wiadomość. Numery mają 10 cyfr w USA, Kanadzie i Portoryko, 11 w Australii i 12 w Wielkiej Brytanii, bez początkowej 1.';

  @override
  String get smsHelpSendAlias =>
      'Wpisz wcześniej utworzony alias i swoją wiadomość.';

  @override
  String get smsHelpCreateAlias =>
      'Utwórz krótki alias dla numeru telefonu, aby nie wpisywać numeru za każdym razem. Użyj 10-cyfrowego numeru bez początkowej 1 (Wielka Brytania: 12 cyfr).';

  @override
  String get smsHelpRemoveAlias =>
      'Usuń wcześniej utworzony alias. Numer telefonu musi być zgodny z użytym podczas tworzenia.';

  @override
  String get smsHelpCheckMissed =>
      'Poproś bramkę o ponowne wysłanie wiadomości, które mogłeś przegapić. Nie są wymagane żadne inne dane.';

  @override
  String get smsHelpDeleteMissed =>
      'Usuń wszystkie pominięte wiadomości w kolejce dla Twojego znaku wywoławczego, w tym wszystkie SSID. Tej operacji nie można cofnąć.';

  @override
  String get smsIntro =>
      'Możesz wysyłać wiadomości SMS do telefonów w USA, Portoryko, Kanadzie, Australii i Wielkiej Brytanii, jeśli numer wcześniej zaakceptował usługę. Możesz zarejestrować się tutaj: ';

  @override
  String get locationTitle => 'Lokalizacja';

  @override
  String get beaconIntro =>
      'Zmień sposób, w jaki radiotelefon nadaje informacje o sobie, w tym lokalizację, napięcie i niestandardową wiadomość. Inne stacje w pobliżu mogą zobaczyć te informacje.';

  @override
  String beaconRadio(String name) {
    return 'Radiotelefon: $name';
  }

  @override
  String get beaconSection => 'Beacon';

  @override
  String get beaconPacketFormat => 'Format pakietu';

  @override
  String get beaconInterval => 'Interwał beacona';

  @override
  String get beaconAprsCallsign => 'Znak wywoławczy APRS';

  @override
  String get beaconCallsignHint => 'Znak wywoławczy - ID stacji';

  @override
  String get beaconCallsignInvalid =>
      'Wprowadź prawidłowy znak wywoławczy i ID stacji (np. W1AW-5)';

  @override
  String get beaconAprsMessage => 'Wiadomość APRS';

  @override
  String get beaconAprsPath => 'Trasa APRS';

  @override
  String get beaconAprsPathInvalid =>
      'Wprowadź jedną lub dwie prawidłowe stacje oddzielone przecinkiem (np. WIDE1-1,WIDE2-1)';

  @override
  String get beaconShareLocation => 'Udostępnij lokalizację';

  @override
  String get beaconSendVoltage => 'Wyślij napięcie';

  @override
  String get beaconAllowPositionCheck => 'Zezwól na sprawdzanie pozycji';

  @override
  String get beaconSmartBeacon => 'Inteligentne beaconowanie';

  @override
  String get beaconChannelCurrent => 'Bieżący (niezalecane)';

  @override
  String beaconEverySeconds(int n) {
    return 'Co $n sekund';
  }

  @override
  String beaconEveryMinutes(int n) {
    return 'Co $n minut';
  }

  @override
  String get xaraSettingsTitle => 'Ustawienia XARA';

  @override
  String get xaraSettingsKeyUp => 'Cisza przed nadawaniem (ms)';

  @override
  String get xaraSettingsKeyUpHelp =>
      'Cisza przed każdą serią transmisji, aby radio mogło rozpocząć nadawanie, a blokada szumów stacji zdalnej mogła się otworzyć.';

  @override
  String get xaraSettingsLatency => 'Opóźnienie transmisji (ms)';

  @override
  String get xaraSettingsLatencyHelp =>
      'Opóźnienie od przekazania dźwięku do radia do jego usłyszenia przez stację zdalną. Nie uwzględniaj ciszy przed nadawaniem; XARA dodaje ją automatycznie. Zbyt małe opóźnienie może powodować utratę odpowiedzi.';

  @override
  String xaraSettingsDefaultMs(int value) {
    return 'Domyślnie: $value ms. Zakres: 0-5000 ms.';
  }

  @override
  String get xaraSettingsTimingInvalid =>
      'Wprowadź liczbę całkowitą od 0 do 5000.';

  @override
  String get xaraSettingsLinkWarning =>
      'Te ustawienia dotyczą wszystkich radiostacji XARA. Zapisanie zmienionych czasów rozłącza wszystkie aktywne łącza XARA.';

  @override
  String get xaraSettingsRestoreDefaults => 'Przywróć domyślne';

  @override
  String get xaraSettingsSave => 'Zapisz';

  @override
  String get data2gSettingsTitle => 'Ustawienia Data2G FM';

  @override
  String get data2gSettingsLatencyHelp =>
      'Opóźnienie od przekazania dźwięku do radia do jego usłyszenia przez stację zdalną. Nie uwzględniaj ciszy przed nadawaniem; Data2G dodaje ją automatycznie. Zbyt małe opóźnienie może powodować utratę odpowiedzi.';

  @override
  String get data2gSettingsApplyNote =>
      'Te ustawienia dotyczą wszystkich radiotelefonów Data2G FM i zaczynają działać natychmiast, bez zrywania aktywnego połączenia.';

  @override
  String get assConnectTerminal => 'Połącz ze stacją terminalową';

  @override
  String get assConnectBbs => 'Połącz ze stacją BBS';

  @override
  String get assConnectWinlink => 'Połącz z bramą Winlink';

  @override
  String get assConnectStation => 'Połącz ze stacją';

  @override
  String get assNew => 'Nowa…';

  @override
  String get attSelectFile => 'Wybierz plik do udostępnienia';

  @override
  String get attCompressing => 'Kompresowanie...';

  @override
  String get attTitle => 'Dodaj plik torrent';

  @override
  String get attSelect => 'Wybierz...';

  @override
  String get attDescriptionOptional => 'Opis (opcjonalnie)';

  @override
  String get stationTitleVoice => 'Stacja głosowa';

  @override
  String get stationTitleAprs => 'Stacja APRS';

  @override
  String get stationTitleTerminal => 'Stacja terminalowa';

  @override
  String get stationTitleWinlink => 'Brama Winlink';

  @override
  String get stationTitleGeneric => 'Stacja';

  @override
  String get stationTitleSms => 'Kontakt SMS / telefon';

  @override
  String get stationTitleEmail => 'Kontakt e-mail';

  @override
  String get stationPhoneNumber => 'Numer telefonu';

  @override
  String get stationEmail => 'Adres e-mail';

  @override
  String get stationInvalidEmail => 'Nieprawidłowy adres e-mail';

  @override
  String get contactAvatarCustomize => 'Dostosuj awatar';

  @override
  String get contactAvatarChooseLogo => 'Wybierz logo...';

  @override
  String get contactAvatarChooseImage => 'Wybierz obraz...';

  @override
  String get contactAvatarPaste => 'Wklej';

  @override
  String get contactAvatarReset => 'Przywróć domyślny';

  @override
  String get contactAvatarCropTitle => 'Przytnij obraz';

  @override
  String get contactAvatarImageError => 'Nie można załadować obrazu';

  @override
  String get stationTypeOptionVoice => 'Stacja głosowa / ogólna';

  @override
  String get stationTypeLabel => 'Typ stacji';

  @override
  String get stationAprsRoute => 'Trasa APRS';

  @override
  String get stationUseAuth => 'Użyj uwierzytelniania wiadomości';

  @override
  String get stationAuthPassword => 'Hasło uwierzytelniania';

  @override
  String get stationPasswordRequired => 'Wymagane hasło';

  @override
  String get stationTerminalProtocol => 'Protokół terminalowy';

  @override
  String get stationAx25Destination => 'Cel AX.25 (np. CALL-1)';

  @override
  String get stationAx25Invalid => 'Nieprawidłowy adres AX.25';

  @override
  String get stationAx25Path => 'Ścieżka digipeatera (np. RELAY-1,WIDE1-1)';

  @override
  String get stationAx25PathInvalid =>
      'Nieprawidłowa ścieżka digipeatera (maks. 8 przeskoków)';

  @override
  String get stationModem => 'Modem';

  @override
  String get apdTitle => 'Szczegóły pakietu APRS';

  @override
  String get apdCopyAll => 'Kopiuj wszystko';

  @override
  String get apdCopyValue => 'Kopiuj wartość';

  @override
  String get apdValueCopied => 'Wartość skopiowana';

  @override
  String get apdAllValuesCopied => 'Wszystkie wartości skopiowane';

  @override
  String get apdNoDetails => 'Brak dostępnych szczegółów.';

  @override
  String get apdShowLocation => 'Pokaż lokalizację...';

  @override
  String get acfgTitle => 'Konfiguruj kanał APRS';

  @override
  String get acfgIntro =>
      'Częstotliwość APRS różni się w zależności od regionu świata. Skorzystaj z tej strony, aby znaleźć odpowiednią częstotliwość do skonfigurowania kanału APRS.';

  @override
  String get acfgConfiguration => 'Konfiguracja APRS';

  @override
  String get acfgFrequency => 'Częstotliwość';

  @override
  String get acfgFrequencyHint =>
      '144.39 w Ameryce Północnej\n144.80 w Europie';

  @override
  String get acfgChannelOverwritten => 'Wybrany kanał zostanie nadpisany';

  @override
  String get sstvSendTitle => 'Wyślij obraz SSTV';

  @override
  String sstvSendTitleNamed(String name) {
    return 'Wyślij obraz SSTV - $name';
  }

  @override
  String get sstvMode => 'Tryb:';

  @override
  String get sstvDragCrop => 'Przeciągnij zdjęcie, aby zmienić kadr.';

  @override
  String get sstvDragText =>
      'Dotknij tekstu, aby go zaznaczyć, lub przeciągnij, aby go przesunąć.';

  @override
  String get sstvAddText => 'Dodaj tekst';

  @override
  String get sstvOverlayText => 'Tekst na obrazie';

  @override
  String get sstvFont => 'Krój pisma';

  @override
  String get sstvFontSans => 'Bezszeryfowy';

  @override
  String get sstvFontSerif => 'Szeryfowy';

  @override
  String get sstvFontMono => 'O stałej szerokości';

  @override
  String get sstvFontSize => 'Rozmiar czcionki';

  @override
  String get sstvTextColor => 'Kolor tekstu';

  @override
  String get sstvBackgroundColor => 'Kolor tła';

  @override
  String get sstvBackgroundOpacity => 'Krycie tła';

  @override
  String get sstvRenderFailed =>
      'Nie udało się przygotować obrazu. Spróbuj ponownie.';

  @override
  String sstvTransmitTime(String time) {
    return 'Czas transmisji: ~$time';
  }

  @override
  String get msgdTitle => 'Szczegóły wiadomości';

  @override
  String get msgdFieldType => 'Typ';

  @override
  String get msgdFieldDirection => 'Kierunek';

  @override
  String get msgdFieldTime => 'Czas';

  @override
  String get msgdFieldSource => 'Źródło';

  @override
  String get msgdFieldReceiver => 'Odbiorca';

  @override
  String get msgdFieldDuration => 'Czas trwania';

  @override
  String get msgdFieldLatitude => 'Szerokość geograficzna';

  @override
  String get msgdFieldLongitude => 'Długość geograficzna';

  @override
  String get msgdFieldMessage => 'Wiadomość';

  @override
  String get msgdFieldFile => 'Plik';

  @override
  String get msgdDirReceived => 'Odebrano';

  @override
  String get msgdDirSent => 'Wysłano';

  @override
  String get msgdTypeVoice => 'Głos';

  @override
  String get msgdTypeVoiceClip => 'Klip głosowy';

  @override
  String get msgdTypeRecording => 'Nagranie';

  @override
  String get msgdTypeSstvPicture => 'Obraz SSTV';

  @override
  String get msgdTypeIdentification => 'Identyfikacja';

  @override
  String get msgdTypeChatMessage => 'Wiadomość czatu';

  @override
  String get msgdTypeAx25Packet => 'Pakiet AX.25';

  @override
  String get rpbFailedToLoad => 'Nie udało się załadować nagrania.';

  @override
  String get ivwFailedToLoad => 'Nie udało się załadować obrazu.';

  @override
  String get rawTitle => 'Surowe polecenie radiowe';

  @override
  String get rawCommand => 'Polecenie';

  @override
  String get rawHexPayload => 'Ładunek HEX (opcjonalnie)';

  @override
  String get rawResponse => 'Odpowiedź';

  @override
  String get identTitle => 'Ustawienia zwolnienia PTT';

  @override
  String get identDescription =>
      'Gdy włączone, wysyła Twój znak wywoławczy i/lub informacje o pozycji za każdym razem, gdy zwolnisz przycisk PTT na kanale, na którym nadajesz.';

  @override
  String get identCallsignHint => 'Wprowadź znak wywoławczy - ID stacji';

  @override
  String get identCallsignDisplayNote =>
      'Wprowadzony tutaj znak wywoławczy jest wyświetlany na ekranie radia.';

  @override
  String get identSendCallsign => 'Wyślij znak wywoławczy';

  @override
  String get identSendPosition => 'Wyślij pozycję';

  @override
  String get commonOn => 'Wł.';

  @override
  String get commonOff => 'Wył.';

  @override
  String get commonNone => 'Brak';

  @override
  String chChannelNumber(int n) {
    return 'Kanał $n';
  }

  @override
  String chChShort(int n) {
    return 'Kanał $n';
  }

  @override
  String get chMoreSettings => 'Więcej ustawień';

  @override
  String get chMore => 'Więcej';

  @override
  String get chChannelNameHint => 'Nazwa kanału';

  @override
  String get chFrequencyMhz => 'Częstotliwość (MHz)';

  @override
  String get chReceiveMhz => 'Odbiór (MHz)';

  @override
  String get chTransmitMhz => 'Nadawanie (MHz)';

  @override
  String get chMode => 'Tryb';

  @override
  String get chPower => 'Moc';

  @override
  String get chBandwidth => 'Szerokość pasma';

  @override
  String get chReceiveTone => 'Ton odbioru (CTCSS / DCS)';

  @override
  String get chTransmitTone => 'Ton nadawania (CTCSS / DCS)';

  @override
  String get chDisableTransmit => 'Wyłącz nadawanie';

  @override
  String get chMute => 'Wycisz';

  @override
  String get chScan => 'Skanowanie';

  @override
  String get chTalkAround => 'Tryb bezpośredni';

  @override
  String get chDeemphasis => 'Deemphasis';

  @override
  String get chPowerHigh => 'Wysoka';

  @override
  String get chPowerMedium => 'Średnia';

  @override
  String get chPowerLow => 'Niska';

  @override
  String get chBandwidthWide => '25 KHz szerokie';

  @override
  String get chBandwidthNarrow => '12.5 KHz wąskie';

  @override
  String get channelImportFetching =>
      'Pobieranie kanału ze strony internetowej…';

  @override
  String get channelImportUnsupportedSite =>
      'Ta witryna nie jest obsługiwana przy imporcie kanałów.';

  @override
  String get channelImportFetchFailed =>
      'Nie udało się pobrać strony internetowej.';

  @override
  String get channelImportParseFailed =>
      'Nie znaleziono szczegółów kanału na tej stronie.';

  @override
  String get chClearTitle => 'Wyczyść kanał';

  @override
  String chClearConfirm(int n) {
    return 'Wyczyścić kanał $n?\n\nSpowoduje to usunięcie częstotliwości, nazwy i ustawień tego slotu z radiotelefonu.';
  }

  @override
  String get cdRxFrequency => 'Częstotliwość RX';

  @override
  String get cdTxFrequency => 'Częstotliwość TX';

  @override
  String get cdRxModulation => 'Modulacja RX';

  @override
  String get cdTxModulation => 'Modulacja TX';

  @override
  String get cdRxTone => 'Ton RX';

  @override
  String get cdTxTone => 'Ton TX';

  @override
  String get cdTxDisabled => 'Nadawanie wyłączone';

  @override
  String get cdTalkAround => 'Tryb bezpośredni';

  @override
  String get cdEmpty => '(puste)';

  @override
  String get cdBandwidthWide => '25 kHz (szerokie)';

  @override
  String get cdBandwidthNarrow => '12.5 kHz (wąskie)';

  @override
  String get gpsDetailsTitle => 'Szczegóły GPS';

  @override
  String get gpsDisabled => 'GPS wyłączony';

  @override
  String get gpsLock => 'Blokada GPS';

  @override
  String get gpsNoLock => 'Brak blokady GPS';

  @override
  String get mdbgTitle => 'Ruch Winlink';

  @override
  String get mdbgNoTraffic => 'Obecnie brak ruchu.';

  @override
  String get fwTitle => 'Aktualizacja oprogramowania radiotelefonu';

  @override
  String get fwPendingUpdatePrompt =>
      'Na tym radiotelefonie oczekuje już inny obraz oprogramowania. Odrzucić tę aktualizację i przesłać wybrany obraz? Pozostaw radiotelefon włączony i wyłącz Bluetooth w pobliskich telefonach na czas aktualizacji.';

  @override
  String get fwPendingKeep => 'Zachowaj oczekującą aktualizację';

  @override
  String get fwPendingReplace => 'Odrzuć i zastąp';

  @override
  String get fwPendingPreserved =>
      'Oczekująca aktualizacja oprogramowania została zachowana. Nie przesłano obrazu zastępczego.';

  @override
  String get fwStatusInitial =>
      'Sprawdź dostępność aktualizacji oprogramowania online lub załaduj plik oprogramowania z dysku.';

  @override
  String get fwErrNotConnected => 'Radiotelefon nie jest połączony.';

  @override
  String get fwErrNoDeviceInfo =>
      'Informacje o urządzeniu radiotelefonu nie są jeszcze dostępne.';

  @override
  String get fwStatusChecking =>
      'Sprawdzanie dostępności aktualizacji oprogramowania…';

  @override
  String get fwErrNoServerInfo =>
      'Serwer producenta nie zwrócił informacji o oprogramowaniu.';

  @override
  String fwUpdateAvailable(String version) {
    return 'Dostępna jest aktualizacja oprogramowania $version. Zapoznaj się z informacjami o wydaniu poniżej, a następnie pobierz, aby zaktualizować.';
  }

  @override
  String fwErrCheckFailed(String error) {
    return 'Sprawdzanie aktualizacji nie powiodło się: $error';
  }

  @override
  String get fwPickTitle => 'Wybierz plik oprogramowania';

  @override
  String fwLoaded(String name, String size, String md5) {
    return 'Załadowano $name: $size (MD5 $md5…).';
  }

  @override
  String fwErrLoadFailed(String error) {
    return 'Nie można załadować pliku oprogramowania: $error';
  }

  @override
  String get fwSaveTitle => 'Zapisz plik oprogramowania';

  @override
  String fwSavedTo(String path) {
    return 'Oprogramowanie zapisane w $path';
  }

  @override
  String fwErrSaveFailed(String error) {
    return 'Nie można zapisać pliku oprogramowania: $error';
  }

  @override
  String get fwStatusDownloading => 'Pobieranie i składanie oprogramowania…';

  @override
  String get fwProgressStarting => 'Rozpoczynanie…';

  @override
  String fwReady(String size, String md5) {
    return 'Oprogramowanie gotowe: $size (MD5 $md5…).';
  }

  @override
  String fwErrDownloadFailed(String error) {
    return 'Pobieranie nie powiodło się: $error';
  }

  @override
  String get fwStatusWriting =>
      'Zapisywanie oprogramowania w radiotelefonie. Nie wyłączaj go.';

  @override
  String get fwProgressTransferring => 'Przesyłanie…';

  @override
  String fwErrTransferFailed(String error) {
    return 'Przesyłanie oprogramowania nie powiodło się: $error';
  }

  @override
  String get fwStatusRebooting =>
      'Radiotelefon jest uruchamiany ponownie. Ponowne łączenie…';

  @override
  String get fwProgressWaitingRestart =>
      'Oczekiwanie na ponowne uruchomienie radiotelefonu…';

  @override
  String fwErrReconnectFailed(String error) {
    return 'Ponowne połączenie po ponownym uruchomieniu nie powiodło się: $error';
  }

  @override
  String get fwErrReconnectNull =>
      'Nie udało się ponownie połączyć z radiotelefonem po ponownym uruchomieniu. Oprogramowanie zostało przesłane, ale niepotwierdzone. Połącz ponownie ręcznie i spróbuj jeszcze raz.';

  @override
  String get fwStatusFinalising => 'Finalizowanie aktualizacji…';

  @override
  String get fwProgressConfirming => 'Potwierdzanie…';

  @override
  String fwErrConfirmFailed(String error) {
    return 'Potwierdzenie aktualizacji nie powiodło się: $error';
  }

  @override
  String get fwStatusComplete =>
      'Aktualizacja oprogramowania zakończona! Radiotelefon działa teraz na nowym oprogramowaniu.';

  @override
  String get fwProgressDownloadPatch => 'Pobieranie łatki';

  @override
  String get fwProgressDownloadBase => 'Pobieranie obrazu bazowego';

  @override
  String get fwProgressAssemble => 'Składanie oprogramowania';

  @override
  String fwProgressBytes(String label, String done, String total) {
    return '$label ($done / $total)';
  }

  @override
  String fwProgressTransferringBytes(String done, String total) {
    return 'Przesyłanie ($done / $total)';
  }

  @override
  String fwCurrentFirmware(String version) {
    return 'Bieżące oprogramowanie: $version';
  }

  @override
  String get fwErrGeneric => 'Wystąpił błąd.';

  @override
  String get fwIdleDisclosure =>
      'Sprawdzanie online kontaktuje się z serwerem producenta radiotelefonu (rpc.benshikj.com) i wysyła tylko identyfikator produktu Twojego radiotelefonu. Nic nie jest wysyłane, dopóki nie dotkniesz opcji Sprawdź aktualizacje.';

  @override
  String get fwWhatsNew => 'Nowości';

  @override
  String get fwConfirmWarning =>
      'Ostrzeżenie: Utrzymuj radiotelefon włączony, naładowany i w zasięgu Bluetooth przez cały proces. Radiotelefon zostanie w tym czasie ponownie uruchomiony. Przerwanie aktualizacji może wymagać ręcznego odzyskiwania.';

  @override
  String get fwFromFile => 'Z pliku…';

  @override
  String get fwCheckForUpdate => 'Sprawdź aktualizacje';

  @override
  String get fwDownload => 'Pobierz';

  @override
  String get fwSave => 'Zapisz…';

  @override
  String get fwFlashNow => 'Wgraj teraz';

  @override
  String get fwRetry => 'Ponów';

  @override
  String get wxTitle => 'Zażądaj raportu pogodowego';

  @override
  String get wxIntro => 'Zażądaj raportu pogodowego przez APRS. ';

  @override
  String get wxLocation => 'Lokalizacja';

  @override
  String get wxLocationHelper =>
      'Miasto/stan w USA lub kod pocztowy USA lub współrzędne 41.123/-121.334';

  @override
  String get wxTime => 'Czas';

  @override
  String get wxReport => 'Raport';

  @override
  String get wxToday => 'Dziś';

  @override
  String get wxTonight => 'Dziś wieczorem';

  @override
  String get wxTomorrow => 'Jutro';

  @override
  String get wxTomorrowNight => 'Jutro wieczorem';

  @override
  String get wxMonday => 'Poniedziałek';

  @override
  String get wxMondayNight => 'Poniedziałek wieczorem';

  @override
  String get wxTuesday => 'Wtorek';

  @override
  String get wxTuesdayNight => 'Wtorek wieczorem';

  @override
  String get wxWednesday => 'Środa';

  @override
  String get wxWednesdayNight => 'Środa wieczorem';

  @override
  String get wxThursday => 'Czwartek';

  @override
  String get wxThursdayNight => 'Czwartek wieczorem';

  @override
  String get wxFriday => 'Piątek';

  @override
  String get wxFridayNight => 'Piątek wieczorem';

  @override
  String get wxSaturday => 'Sobota';

  @override
  String get wxSaturdayNight => 'Sobota wieczorem';

  @override
  String get wxSunday => 'Niedziela';

  @override
  String get wxSundayNight => 'Niedziela wieczorem';

  @override
  String get wxReportBrief => 'Krótki, Skrócona prognoza, tylko USA';

  @override
  String get wxReportFull => 'Pełny, Bardziej szczegółowa prognoza, tylko USA';

  @override
  String get wxReportCurrent => 'Bieżący, Najbliższa stacja NWS, tylko USA';

  @override
  String get wxReportMetar => 'METAR, Stacja ICAO w formacie METAR';

  @override
  String get wxReportCwop => 'CWOP, Najbliższa stacja CWOP';

  @override
  String get cslViewCallsign => 'Wyszukaj znak wywoławczy...';

  @override
  String get cslAddContact => 'Dodaj jako kontakt';

  @override
  String get cslTitle => 'Wyszukiwanie znaku wywoławczego';

  @override
  String cslLookingUp(String callsign) {
    return 'Wyszukiwanie $callsign...';
  }

  @override
  String cslNotFound(String callsign) {
    return 'Nie znaleziono wpisu dla $callsign.';
  }

  @override
  String get cslNoDatabase =>
      'Nie zainstalowano bazy danych znaków wywoławczych. Pobierz ją w Ustawieniach, aby włączyć wyszukiwanie offline.';

  @override
  String get cslUnsupported =>
      'Wyszukiwanie znaków wywoławczych offline nie jest dostępne na tej platformie.';

  @override
  String get cslFieldCallsign => 'Znak wywoławczy';

  @override
  String get cslFieldName => 'Nazwa';

  @override
  String get cslFieldClass => 'Klasa licencji';

  @override
  String get cslFieldStatus => 'Stan';

  @override
  String get cslFieldLocation => 'Lokalizacja';

  @override
  String get cslFieldExpires => 'Wygasa';

  @override
  String get cslFieldCountry => 'Kraj';

  @override
  String get cslFieldContinent => 'Kontynent';

  @override
  String get cslFieldQualifications => 'Kwalifikacje';

  @override
  String get cslUsDetails => 'Szczegóły licencji USA';

  @override
  String get cslCaDetails => 'Szczegóły licencji kanadyjskiej';

  @override
  String get cslSourceUs => 'Stany Zjednoczone (FCC)';

  @override
  String get cslSourceCanada => 'Kanada (ISED)';

  @override
  String get cslSectionTitle => 'Baza danych znaków wywoławczych';

  @override
  String get cslButtonDatabases => 'Bazy danych';

  @override
  String get cslButtonLookup => 'Wyszukiwanie';

  @override
  String get cslSectionIntro =>
      'Wyszukiwanie offline amerykańskich znaków wywoławczych krótkofalarskich na podstawie danych z bazy licencji FCC.';

  @override
  String get cslNotInstalled => 'Nie zainstalowano';

  @override
  String cslInstalledInfo(String version) {
    return '$version';
  }

  @override
  String get cslDownload => 'Pobierz';

  @override
  String get cslUpdate => 'Sprawdź aktualizacje';

  @override
  String get cslDelete => 'Usuń';

  @override
  String cslDownloading(String percent) {
    return 'Pobieranie $percent %';
  }

  @override
  String get cslInstalling => 'Instalowanie...';

  @override
  String get cslUpToDate => 'Baza danych znaków wywoławczych jest aktualna.';

  @override
  String get cslUpToDateButton => 'Aktualne';

  @override
  String cslDownloadFailed(String error) {
    return 'Pobieranie nie powiodło się: $error';
  }

  @override
  String get cslDeleteTitle => 'Usuń bazę danych znaków wywoławczych';

  @override
  String get cslDeleteMessage =>
      'Usunąć pobraną bazę danych znaków wywoławczych? Możesz pobrać ją ponownie później.';

  @override
  String get cslAutoUpdateWifi => 'Automatyczna aktualizacja przez Wi-Fi';

  @override
  String get cslAutoUpdateWifiSubtitle =>
      'Automatycznie aktualizuj zainstalowane bazy danych, tylko przez Wi-Fi lub połączenia przewodowe, aby uniknąć opłat za dane komórkowe.';

  @override
  String get settingsWinlinkGatewayDbTitle => 'Katalog bramek offline';

  @override
  String get settingsWinlinkGatewayDbInfo =>
      'Pobierz małą listę offline bramek packet i XARA-FM Winlink, aby znaleźć pobliskie stacje i ich częstotliwości na mapie.';

  @override
  String settingsWinlinkGatewayDbInstalled(String version, int count) {
    return 'Zainstalowano: $version ($count bramek)';
  }

  @override
  String get settingsWinlinkGatewayDbNotInstalled => 'Nie zainstalowano';

  @override
  String get settingsWinlinkGatewayDbDownload => 'Pobierz';

  @override
  String get settingsWinlinkGatewayDbUpdated =>
      'Katalog bramek zaktualizowany.';

  @override
  String get settingsWinlinkGatewayDbUpToDate => 'Już aktualny.';

  @override
  String settingsWinlinkGatewayDbFailed(String error) {
    return 'Pobieranie nie powiodło się: $error';
  }

  @override
  String get settingsWinlinkGatewayDbAuto => 'Automatycznie aktualizuj';

  @override
  String get settingsWinlinkGatewayDbAutoSubtitle =>
      'Odśwież w tle przez Wi-Fi lub połączenie przewodowe.';

  @override
  String radioTransmitStalled(int seconds) {
    return 'Pakiet danych nie został wysłany po $seconds sekundach. Kanał może być zajęty. Często dzieje się tak, gdy blokada szumów (squelch) jest ustawiona zbyt nisko (np. 0), przez co radio nigdy nie wykrywa wolnego kanału. Spróbuj zwiększyć poziom blokady szumów.';
  }

  @override
  String get tabMessaging => 'Wiadomości';

  @override
  String get meshAllMessages => 'Wszystkie wiadomości MeshCore';

  @override
  String get meshConnectionMenu => 'Połączenie MeshCore...';

  @override
  String get meshConnectionTitle => 'Połączenie MeshCore';

  @override
  String get meshUser => 'Użytkownik MeshCore';

  @override
  String get meshGroup => 'Grupa';

  @override
  String get meshAddGroupTitle => 'Dodaj grupę MeshCore';

  @override
  String get meshName => 'Nazwa';

  @override
  String get meshPublicKey => 'Klucz publiczny';

  @override
  String get meshPublicKeyHint => '64 cyfry szesnastkowe';

  @override
  String get meshKnownUsers => 'Użytkownicy znani radiu MeshCore';

  @override
  String get meshInvalidPublicKey =>
      'Wpisz klucz publiczny składający się z 64 cyfr szesnastkowych.';

  @override
  String get meshInvalidName => 'Wpisz nazwę.';

  @override
  String get meshGroupType => 'Typ grupy';

  @override
  String get meshGroupPublic => 'Publiczna';

  @override
  String get meshGroupHashtag => 'Hashtag';

  @override
  String get meshGroupPrivate => 'Prywatna';

  @override
  String get meshGroupPublicHelp =>
      'Powszechnie znany kanał publiczny. Każdy może go czytać.';

  @override
  String get meshGroupHashtagHelp =>
      'Szyfrowany w eterze, ale każdy, kto zna lub odgadnie nazwę, może go czytać.';

  @override
  String get meshGroupPrivateHelp =>
      'Mogą go czytać tylko osoby, które mają tajny klucz. Udostępniaj klucz prywatnie.';

  @override
  String get meshDefaultFloodScope => 'Domyślny zakres flood urządzenia';

  @override
  String get meshDefaultFloodScopeHelp =>
      'Ustawia domyślny region flood radia dla ogłoszeń i bezpośrednich wiadomości wysyłanych przez flood. Pozostaw puste, aby wysyłać bez zakresu.';

  @override
  String get meshRegionNameHint => 'Nazwa regionu, np. #pt-lisboa';

  @override
  String get meshRegionScope => 'Zakres flood';

  @override
  String get meshScopeDefault => 'Użyj domyślnego zakresu urządzenia';

  @override
  String get meshScopeRegion => 'Region';

  @override
  String get meshScopeUnscoped => 'Bez zakresu';

  @override
  String get meshRegionScopeHelp =>
      'Wiadomość z zakresem dociera tylko do repeaterów i odbiorców rozpoznających ten region. Użyj tej samej nazwy regionu co pozostali uczestnicy.';

  @override
  String get meshScopeNameRequired => 'Wpisz nazwę regionu.';

  @override
  String get meshSecret => 'Tajny klucz';

  @override
  String get meshSecretHint => '32 cyfry szesnastkowe';

  @override
  String get meshInvalidSecret =>
      'Wpisz tajny klucz składający się z 32 cyfr szesnastkowych.';

  @override
  String get meshGenerate => 'Generuj';

  @override
  String get meshScan => 'Skanuj';

  @override
  String get meshScanning => 'Skanowanie...';

  @override
  String get meshNoDevices =>
      'Nie znaleziono urządzeń MeshCore. Upewnij się, że radio towarzyszące jest włączone i nie jest połączone z innym telefonem ani komputerem.';

  @override
  String get meshPin => 'PIN';

  @override
  String get meshPinHint =>
      'Wyświetlany na ekranie urządzenia lub 123456, jeśli nie ma ono ekranu';

  @override
  String get meshPinSystemPrompt =>
      'Przy pierwszym połączeniu system poprosi o PIN wyświetlany na urządzeniu MeshCore (123456, jeśli nie ma ono ekranu).';

  @override
  String get meshBluetooth => 'Bluetooth';

  @override
  String get meshUsb => 'USB';

  @override
  String get meshWifi => 'Wi-Fi';

  @override
  String get meshSerialPort => 'Port szeregowy';

  @override
  String get meshNoSerialPorts =>
      'Nie znaleziono portów szeregowych. Podłącz urządzenie MeshCore kablem USB.';

  @override
  String get meshUsbHelp =>
      'Wymaga oprogramowania towarzyszącego MeshCore dla USB.';

  @override
  String get meshHost => 'Nazwa hosta lub adres IP';

  @override
  String get meshTcpPort => 'Port';

  @override
  String get meshInvalidHost => 'Wpisz prawidłową nazwę hosta lub adres IP.';

  @override
  String get meshInvalidPort => 'Wpisz port od 1 do 65535.';

  @override
  String get meshWifiHelp =>
      'Wymaga oprogramowania towarzyszącego MeshCore dla Wi-Fi. Domyślny port to 5000.';

  @override
  String get meshForgetPairing => 'Zapomnij parowanie';

  @override
  String get meshSendAdvert => 'Wyślij ogłoszenie';

  @override
  String get meshRefresh => 'Odśwież';

  @override
  String get meshAutoConnect => 'Łącz ponownie automatycznie przy uruchomieniu';

  @override
  String get meshStatusDisconnected => 'Rozłączono';

  @override
  String get meshStatusPairing => 'Parowanie...';

  @override
  String get meshStatusConnecting => 'Łączenie...';

  @override
  String get meshStatusSyncing => 'Synchronizowanie...';

  @override
  String get meshStatusConnected => 'Połączono';

  @override
  String get meshStatusError => 'Połączenie nie powiodło się';

  @override
  String get meshDevice => 'Urządzenie';

  @override
  String get meshFirmware => 'Oprogramowanie';

  @override
  String get meshRadio => 'Radio';

  @override
  String get meshBattery => 'Bateria';

  @override
  String get meshCopyPublicKey => 'Kopiuj klucz publiczny';

  @override
  String get meshNotConnected => 'MeshCore nie jest połączony.';

  @override
  String get meshTypeMessage => 'Wpisz wiadomość MeshCore...';

  @override
  String get meshInsertEmoji => 'Wstaw emoji';

  @override
  String get meshEmojiSmileys => 'Buźki';

  @override
  String get meshEmojiNature => 'Przyroda';

  @override
  String get meshEmojiObjects => 'Przedmioty';

  @override
  String get meshEmojiSymbols => 'Symbole';

  @override
  String meshBytesLeft(int count) {
    return 'Pozostało bajtów: $count';
  }

  @override
  String get meshResend => 'Wyślij ponownie';

  @override
  String get meshRemoveGroup => 'Usuń grupę z radia';

  @override
  String get meshDirect => 'Bezpośrednio';

  @override
  String meshHops(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count przeskoku',
      many: '$count przeskoków',
      few: '$count przeskoki',
      one: '1 przeskok',
    );
    return '$_temp0';
  }

  @override
  String meshActionFailed(String error) {
    return 'MeshCore: $error';
  }

  @override
  String get meshErrorSelectedRadioChanged =>
      'Wybrane radio zostało zmienione. Spróbuj ponownie.';

  @override
  String get meshErrorInvalidChannelIndex =>
      'Indeks kanału jest nieprawidłowy.';

  @override
  String get meshErrorNotPaired => 'Urządzenie nie jest sparowane.';

  @override
  String get meshErrorMessageNotRetryable =>
      'Nie można teraz ponowić wysłania tej wiadomości.';

  @override
  String get meshErrorHostAcceptTimeout =>
      'Przekroczono czas oczekiwania na zaakceptowanie wiadomości przez hosta.';

  @override
  String get meshAdvertSent => 'Wysłano ogłoszenie.';

  @override
  String get meshPairingForgotten =>
      'Usunięto parowanie. Przy następnym połączeniu wpisz PIN.';

  @override
  String get meshClearPrompt =>
      'Wyczyścić wszystkie wiadomości MeshCore? Tej operacji nie można cofnąć.';

  @override
  String meshRemoveGroupPrompt(String name) {
    return 'Usunąć grupę „$name” z radia MeshCore? Historia wiadomości zostanie zachowana.';
  }

  @override
  String get meshDetailsTitle => 'Szczegóły wiadomości MeshCore';

  @override
  String get meshDetailType => 'Typ';

  @override
  String get meshDirectMessage => 'Wiadomość bezpośrednia';

  @override
  String get meshGroupMessage => 'Wiadomość grupowa';

  @override
  String get meshDetailConversation => 'Rozmowa';

  @override
  String get meshDetailFrom => 'Od';

  @override
  String get meshDetailTo => 'Do';

  @override
  String get meshDetailKeyPrefix => 'Prefiks klucza';

  @override
  String get meshDetailTime => 'Czas';

  @override
  String get meshDetailSenderTime => 'Czas nadawcy';

  @override
  String get meshDetailRoute => 'Trasa';

  @override
  String get meshDetailRegionScope => 'Zakres regionu';

  @override
  String get meshRegionScopeUnknown =>
      'Nieznany (nie odebrano pasującego pakietu)';

  @override
  String get meshRegionUnscoped => 'Bez zakresu';

  @override
  String meshRegionScopedUnknown(String code) {
    return 'Z zakresem (nieznany region; kod $code)';
  }

  @override
  String get meshDetailDelivery => 'Doręczenie';

  @override
  String get meshDetailLength => 'Długość';

  @override
  String meshDetailBytes(int count) {
    return 'Bajty: $count';
  }

  @override
  String get meshDetailMessage => 'Wiadomość';

  @override
  String get meshUnverified => 'niezweryfikowany';

  @override
  String get meshDeliveryPending => 'Oczekuje';

  @override
  String get meshDeliverySent => 'Wysłano';

  @override
  String get meshDeliveryDelivered => 'Doręczono';

  @override
  String get meshDeliveryFailed => 'Niepowodzenie';

  @override
  String get meshDeliveryReceived => 'Odebrano';

  @override
  String get vfoDialogTitle => 'Tryb częstotliwości';

  @override
  String get vfoDialogChannelMode => 'Tryb kanału';

  @override
  String get vfoDialogFrequency => 'Częstotliwość (MHz)';

  @override
  String get vfoDialogModulation => 'Modulacja';

  @override
  String get vfoDialogBandwidth => 'Szerokość pasma';

  @override
  String get vfoDialogStep => 'Krok';

  @override
  String vfoDialogAllowed(String ranges) {
    return 'Dozwolone: $ranges';
  }

  @override
  String get vfoDialogOutOfRange => 'Poza dozwolonym zakresem radia';

  @override
  String get vfoDialogTune => 'Dostrój';

  @override
  String get vfoDialogExit => 'Wyjdź z trybu częstotliwości';

  @override
  String get vfoDialogStepDown => 'Krok w dół';

  @override
  String get vfoDialogStepUp => 'Krok w górę';

  @override
  String get vfoDialogSavedHeader => 'Zapisane częstotliwości';

  @override
  String get vfoDialogSaveTooltip => 'Zapisz bieżącą częstotliwość';

  @override
  String get vfoDialogNoSaved => 'Brak zapisanych częstotliwości';

  @override
  String get vfoDialogNameTitle => 'Nazwa częstotliwości';

  @override
  String get rpbSearchProgress => 'Wyszukiwanie w RepeaterBook…';

  @override
  String rpbSearchFailed(String details) {
    return 'Wyszukiwanie w RepeaterBook nie powiodło się: $details';
  }

  @override
  String get rpbNoResults =>
      'Nie znaleziono otwartych i działających przemienników dla tego wyszukiwania.';

  @override
  String get rpbSearchButton => 'Szukaj';

  @override
  String get rpbChooseArea => 'Dotknij Szukaj, aby wybrać obszar.';

  @override
  String get rpbSearchListHint => 'Wyszukaj, aby wyświetlić przemienniki.';

  @override
  String get rpbSearchMapHint => 'Wyszukaj, aby zobaczyć stacje na mapie.';

  @override
  String get rpbToggleMap => 'Pokaż stacje na mapie';

  @override
  String get rpbToggleList => 'Pokaż zaimportowane kanały';

  @override
  String get rpbCourtesy => 'Dane udostępnia RepeaterBook.com';

  @override
  String rpbWriteCount(int count) {
    return 'Zapisz do radiotelefonu ($count)';
  }

  @override
  String get rpbConnectRadioHelp =>
      'Podłącz radiotelefon, aby zaprogramować kanały.';

  @override
  String rpbResultsHeader(int count) {
    return 'RepeaterBook ($count)';
  }

  @override
  String get rpbAssign => 'Przypisz wybrany przemiennik do wybranego miejsca';

  @override
  String get rpbSearchTitle => 'Szukaj w RepeaterBook';

  @override
  String get rpbCountry => 'Kraj';

  @override
  String get rpbCountryName => 'Nazwa kraju';

  @override
  String get rpbCountryExample => 'np. Szwajcaria';

  @override
  String get rpbStateProvince => 'Stan / prowincja';

  @override
  String get rpbStateExample => 'np. Virginia lub VA';

  @override
  String get rpbCityOptional => 'Miasto (opcjonalnie)';

  @override
  String get rpbEnterCountry => 'Wpisz kraj.';

  @override
  String get rpbEnterStateOrCity => 'Wpisz stan/prowincję lub miasto.';

  @override
  String get rpbOtherCountry => 'Inny';

  @override
  String get rpbRepeater => 'Przemiennik';

  @override
  String get rpbDragToRadioChannel =>
      'Przeciągnij przemiennik na kanał radiowy, aby go przygotować.';

  @override
  String get vfoDialogNameLabel => 'Nazwa';

  @override
  String get vfoDialogDeleteTitle => 'Usuń częstotliwość';

  @override
  String vfoDialogDeleteMessage(String name) {
    return 'Usunąć \"$name\" z zapisanych częstotliwości?';
  }

  @override
  String get vfoDialogWide => 'Szeroki';

  @override
  String get vfoDialogNarrow => 'Wąski';

  @override
  String get webBbsUpload => 'Prześlij plik';

  @override
  String get webBbsFontSize => 'Rozmiar czcionki';

  @override
  String get webBbsFontSmall => 'Mały';

  @override
  String get webBbsFontMedium => 'Średni';

  @override
  String get webBbsFontLarge => 'Duży';

  @override
  String get webBbsCommand => 'Wpisz polecenie i naciśnij Enter';

  @override
  String get webBbsLogin => 'Połącz z BBS';

  @override
  String get webBbsUseLight => 'Przełącz na jasny motyw';

  @override
  String get webBbsUseDark => 'Przełącz na ciemny motyw';

  @override
  String get webBbsInvalidCallsign =>
      'Wpisz poprawny znak wywoławczy, np. W1AW lub VE2ABC-7';

  @override
  String webBbsConnected(String callsign) {
    return 'Połączono jako $callsign';
  }

  @override
  String webBbsBytes(String size) {
    return 'Liczba bajtów: $size';
  }

  @override
  String webBbsTooLarge(String file, String size, String limit) {
    return 'Plik $file jest za duży ($size, limit $limit)';
  }

  @override
  String webBbsUploading(String file, String size) {
    return 'Przesyłanie pliku $file ($size)...';
  }

  @override
  String webBbsUploadHttpError(String status) {
    return 'Nie udało się przesłać pliku (HTTP $status)';
  }

  @override
  String get webBbsUploadFailed => 'Nie udało się przesłać pliku';

  @override
  String get webBbsConfirmClear => 'Wyczyścić cały tekst w terminalu?';

  @override
  String get webLoginTitle => 'Zdalny dostęp do HTCommander';

  @override
  String get webLoginPrompt =>
      'Wpisz hasło dostępu przez WWW skonfigurowane w ustawieniach.';

  @override
  String get webLoginSubmit => 'Zaloguj się';

  @override
  String get webLoginHttpsOnly =>
      'Zaloguj się przez adres HTTPS. To połączenie nie jest szyfrowane.';

  @override
  String get webLoginBusy =>
      'Usługa logowania jest zajęta. Spróbuj ponownie później.';

  @override
  String get webLoginRateLimited =>
      'Zbyt wiele prób logowania. Spróbuj ponownie później.';

  @override
  String get webLoginWrongPassword => 'Nieprawidłowe hasło. Spróbuj ponownie.';

  @override
  String get webLoginSessionsFull =>
      'Osiągnięto limit sesji zdalnych. Spróbuj ponownie później.';

  @override
  String get rpbErrorMissingToken =>
      'Wpisz token API RepeaterBook w ustawieniach.';

  @override
  String get rpbErrorTimeout =>
      'Przekroczono czas oczekiwania na RepeaterBook. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get rpbErrorTooLarge =>
      'Odpowiedź RepeaterBook była zbyt duża. Zawęź wyszukiwanie.';

  @override
  String get rpbErrorNetwork => 'Nie udało się połączyć z RepeaterBook.';

  @override
  String get rpbErrorRateLimited =>
      'Zbyt wiele żądań do RepeaterBook. Spróbuj ponownie później.';

  @override
  String get rpbErrorTokenRejected =>
      'RepeaterBook odrzucił token API. Sprawdź ustawienia.';

  @override
  String rpbErrorHttp(int code) {
    return 'RepeaterBook zwrócił HTTP $code.';
  }

  @override
  String get rpbErrorInvalidResponse =>
      'Nie udało się odczytać odpowiedzi RepeaterBook.';

  @override
  String winlinkErrorMissingChannel(String channel) {
    return 'Kanał Winlink „$channel” jest niedostępny w radiu.';
  }

  @override
  String get winlinkErrorInvalidCallsign =>
      'Znak wywoławczy jest nieprawidłowy dla tej sesji AX.25.';

  @override
  String get winlinkErrorRadioDisconnected =>
      'Radio zostało rozłączone. Sesja Winlink została zakończona.';

  @override
  String winlinkErrorTcpSend(String details) {
    return 'Wysyłanie TCP nie powiodło się: $details';
  }

  @override
  String winlinkErrorTcpConnect(String details) {
    return 'Połączenie TCP nie powiodło się: $details';
  }

  @override
  String winlinkErrorTcpReceive(String details) {
    return 'Odbieranie TCP nie powiodło się: $details';
  }

  @override
  String winlinkErrorSession(String details) {
    return 'Błąd sesji Winlink: $details';
  }

  @override
  String get winlinkErrorServerClosed =>
      'Serwer wielokrotnie zamykał połączenie przed rozpoczęciem sesji Winlink. Spróbuj ponownie później.';

  @override
  String get winlinkErrorMailTooLarge =>
      'Odebrana wiadomość Winlink przekracza limit rozmiaru.';

  @override
  String get winlinkErrorChecksum =>
      'Weryfikacja sumy kontrolnej wiadomości Winlink nie powiodła się.';

  @override
  String get winlinkErrorMailDecode =>
      'Nie udało się zdekodować wiadomości Winlink.';

  @override
  String get meshErrorSaveConversation =>
      'Nie udało się zapisać stanu wyświetlania rozmowy.';

  @override
  String get meshErrorRemoveGroup => 'Radio nie usunęło grupy.';

  @override
  String get meshErrorPathFirmware =>
      'Ścieżki wielobajtowe wymagają oprogramowania układowego w wersji 10 lub nowszej.';

  @override
  String get meshErrorContactMissing =>
      'Kontakt nie istnieje lub nie można go jednoznacznie zidentyfikować.';

  @override
  String meshErrorSaveMessage(String details) {
    return 'Nie udało się zapisać wiadomości: $details';
  }

  @override
  String get tabTimeline => 'Oś czasu';

  @override
  String get timelineRowConversations => 'Rozmowy';

  @override
  String get timelineRowTelemetry => 'Telemetria';

  @override
  String get timelineRowDirectMessages => 'Wiadomości bezpośrednie';

  @override
  String get timelineRowUnknownChannel => 'Brak kanału';

  @override
  String get timelineZoomIn => 'Powiększ';

  @override
  String get timelineZoomOut => 'Pomniejsz';

  @override
  String get timelineNow => 'Teraz';

  @override
  String get timelineFitAll => 'Pokaż całą historię';

  @override
  String get timelineRefresh => 'Odśwież';

  @override
  String get timelineExpandAll => 'Rozwiń wszystko';

  @override
  String get timelineCollapseAll => 'Zwiń wszystko';

  @override
  String get timelineUnavailable =>
      'Oś czasu wymaga bazy danych aktywności, która nie jest tutaj dostępna.';

  @override
  String get timelineLoading => 'Indeksowanie historii aktywności…';

  @override
  String get timelineEmpty =>
      'Nie zarejestrowano jeszcze żadnej aktywności. Ruch Comms, APRS i MeshCore pojawi się tutaj po odebraniu.';

  @override
  String get timelineNoTracks =>
      'Wszystkie ścieżki są ukryte. Użyj menu, aby pokazać ścieżkę.';

  @override
  String timelineEventCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zdarzenia',
      many: '$count zdarzeń',
      few: '$count zdarzenia',
      one: '1 zdarzenie',
    );
    return '$_temp0';
  }

  @override
  String get timelinePlay => 'Odtwórz';

  @override
  String get timelinePause => 'Wstrzymaj';

  @override
  String get timelineRecordingMissing => 'Plik nagrania nie jest już dostępny.';

  @override
  String get timelineViewPicture => 'Pokaż obraz';

  @override
  String get timelineSent => 'Wysłane';

  @override
  String get timelineReceived => 'Odebrane';

  @override
  String get timelineZoomToEvent => 'Przybliż do zdarzenia';

  @override
  String get timelineFrom => 'Od';

  @override
  String get timelineTo => 'Do';

  @override
  String get timelineChannel => 'Kanał';

  @override
  String get timelineDuration => 'Czas trwania';

  @override
  String get timelineKindMessage => 'Wiadomość';

  @override
  String get timelineKindBulletin => 'Biuletyn';

  @override
  String get timelineKindAnnouncement => 'Ogłoszenie';

  @override
  String get timelineKindTelemetry => 'Telemetria';

  @override
  String get timelineKindGroup => 'Wiadomość kanałowa';

  @override
  String get timelineKindDirect => 'Wiadomość bezpośrednia';

  @override
  String timelineShowTrack(String track) {
    return 'Pokaż wszystkie zdarzenia $track';
  }

  @override
  String timelineError(String details) {
    return 'Nie można wczytać osi czasu: $details';
  }
}
