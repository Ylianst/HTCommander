// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get sdrFeature => 'SDR (RTL-SDR)';

  @override
  String get sdrHost => 'rtl_tcp होस्ट';

  @override
  String get sdrPort => 'TCP पोर्ट';

  @override
  String get sdrTrustedNetwork =>
      'rtl_tcp प्रमाणीकरण या एन्क्रिप्शन का उपयोग नहीं करता। localhost या किसी विश्वसनीय LAN का उपयोग करें।';

  @override
  String sdrConnectionError(String details) {
    return 'SDR कनेक्शन त्रुटि: $details';
  }

  @override
  String get sdrZoomIn => 'ज़ूम इन';

  @override
  String get sdrZoomOut => 'ज़ूम आउट';

  @override
  String get sdrReconnectOnStartup => 'स्टार्टअप पर फिर से कनेक्ट करें';

  @override
  String get sdrInvalidValue => 'मान्य मान दर्ज करें।';

  @override
  String get sdrSettings => 'SDR सेटिंग्स';

  @override
  String get sdrVfoTracking => 'SDR की केंद्र आवृत्ति का अनुसरण करें';

  @override
  String get sdrShowChannel => 'SDR में दिखाएँ';

  @override
  String get sdrFrequencyCorrection => 'आवृत्ति सुधार (PPM)';

  @override
  String get sdrManualGain => 'मैन्युअल ट्यूनर गेन';

  @override
  String get sdrGain => 'गेन (dB)';

  @override
  String get sdrDigitalAgc => 'डिजिटल AGC';

  @override
  String get sdrApply => 'लागू करें';

  @override
  String get sdrWaitingForIq => 'IQ नमूनों की प्रतीक्षा है...';

  @override
  String get sdrSetVfoA => 'VFO A सेट करें';

  @override
  String get sdrSetVfoB => 'VFO B सेट करें';

  @override
  String get sdrWaterfallHint =>
      '???????? ???? ???? ?? ??? RTL-SDR ????? ?? rtl_tcp ????? ?? ?????? ?????';

  @override
  String get sdrSourceUsb => 'USB ?????';

  @override
  String get sdrSourceNetwork => 'rtl_tcp ?????';

  @override
  String get sdrUsbDevice => '?????';

  @override
  String get sdrUsbRefresh => '???????? ????';

  @override
  String get sdrUsbNoDevices =>
      '??? RTL-SDR ????? ???? ????? ??? ?????, ??? ???????? ???? ??????';

  @override
  String get sdrUsbNeedsDriverWindows =>
      '?? ????? ?? ??? Windows ?? WinUSB ??????? ?????? Zadig ?? ??? ?????, \"Bulk-In, Interface (Interface 0)\" ?????, WinUSB ????? ?? Replace Driver ??????';

  @override
  String get sdrUsbDownloadZadig => 'Zadig ??????? ????';

  @override
  String get sdrUsbNeedsPermission =>
      '????? ????? ?? ?????? ???? ??? HTCommander ?? deb ?? rpm ????? ??????? ???? (?? USB ID 0bda:2838 ?? ??? udev ???? ??????), ??? ????? ?????? ??????';

  @override
  String get sdrUsbBusy => '????? ???? ???? ????????? ?????? ????? ??? ???';

  @override
  String get sdrUsbDisconnected => '????? ?????????? ?? ????';

  @override
  String get sdrOpenInSeparateWindow => 'SDR ?? ??? ????? ??? ???? ???';

  @override
  String get sdrFmChannels => 'FM चैनल';

  @override
  String get sdrFmNoChannels => 'कोई सहेजा गया FM चैनल नहीं है।';

  @override
  String get sdrFmAdd => 'FM चैनल जोड़ें';

  @override
  String get sdrFmEdit => 'FM चैनल संपादित करें';

  @override
  String get sdrFmSave => 'सहेजें';

  @override
  String get sdrFmSaveError => 'FM चैनल सहेजे नहीं जा सके।';

  @override
  String get sdrFmEnabled => 'चैनल चालू करें';

  @override
  String get sdrFmMonitor => 'आवाज़ सुनें';

  @override
  String get sdrFmStopMonitor => 'आवाज़ सुनना बंद करें';

  @override
  String get sdrFmNameRequired => 'चैनल का नाम दर्ज करें।';

  @override
  String get sdrFmReservedName =>
      'APRS आरक्षित है और इसे Comms चैनल का नाम नहीं बना सकते।';

  @override
  String get sdrFmUsage => 'उपयोग';

  @override
  String get sdrFmNarrow => 'संकीर्ण FM';

  @override
  String get sdrFmWide => 'चौड़ा FM';

  @override
  String get sdrFmAfsk1200 => 'Comms (AFSK 1200)';

  @override
  String get sdrFmPsk2400 => 'Comms (PSK 2400)';

  @override
  String get sdrFmOutOfRange => 'रिसेप्शन रेंज से बाहर';

  @override
  String get sdrFmCapacity => 'सक्रिय चैनलों की सीमा पूरी हुई';

  @override
  String get sdrFmSquelched => 'स्क्वेल्च से म्यूट';

  @override
  String get sdrFmListening => 'रिसेप्शन चालू है';

  @override
  String get meshBlocked => 'अवरुद्ध';

  @override
  String get meshBlockStation => 'स्टेशन को ब्लॉक करें';

  @override
  String get meshUnblockStation => 'स्टेशन को अनब्लॉक करें';

  @override
  String get meshNoBlockedStations => 'कोई अवरुद्ध स्टेशन नहीं';

  @override
  String get meshUserShort => 'उपयोगकर्ता';

  @override
  String get meshReply => 'जवाब दें';

  @override
  String get meshReact => 'प्रतिक्रिया दें';

  @override
  String get meshReplyConversationChanged =>
      'चैट बदल गई है। जवाब देने के लिए वर्तमान चैट में संदेश का मेनू खोलें।';

  @override
  String get meshHideChat => 'चैट छिपाएँ';

  @override
  String get meshHideChatPrompt =>
      'इस चैट को सूची से छिपाएँ? संपर्क और संदेश इतिहास सुरक्षित रहेंगे। नए संदेश आने पर यह फिर दिखाई देगी।';

  @override
  String get meshRetries => 'पुनः प्रयास';

  @override
  String get meshHeardRepeats => 'सुने गए पुनर्प्रसारण';

  @override
  String get meshInvalidValue => 'मान्य मान दर्ज करें।';

  @override
  String get meshRadioTools => 'रेडियो उपकरण';

  @override
  String get meshRouting => 'रूटिंग';

  @override
  String get meshAutoRoute => 'स्वचालित (सीखा मार्ग, फिर फ्लड)';

  @override
  String get meshFloodRoute => 'फ्लड';

  @override
  String get meshDirectRoute => 'सीधा (शून्य हॉप)';

  @override
  String get meshManualRoute => 'मैनुअल मार्ग';

  @override
  String get meshPathHex => 'हॉप हैश (हेक्स)';

  @override
  String get meshHashWidth => 'प्रति हॉप बाइट';

  @override
  String get meshRouteHistory => 'हाल के मार्ग';

  @override
  String get meshStats => 'आंकड़े';

  @override
  String get meshTelemetry => 'टेलीमेट्री';

  @override
  String get meshPackets => 'पैकेट';

  @override
  String get meshPacketCapture => 'प्राप्त पैकेट कैप्चर करें';

  @override
  String get meshPacketCaptureHelp =>
      'यह संवाद खुला रहने पर अधिकतम 100 प्राप्त पैकेट रखता है। डेटा में नाम या स्थान हो सकते हैं। इसे डिस्क पर सहेजा या डिक्रिप्ट नहीं किया जाता।';

  @override
  String get meshRadioChangeWarning =>
      'बदलाव तुरंत लागू होते हैं और अन्य नोड डिस्कनेक्ट हो सकते हैं। अपने क्षेत्र में अनुमत आवृत्तियों और प्रसारण शक्ति का उपयोग करें। कोई कमांड विफल होने पर पहले के बदलाव लागू हो सकते हैं; पुनः प्रयास से पहले रीफ्रेश करें।';

  @override
  String get meshRadioReboot => 'रेडियो पुनः शुरू करें';

  @override
  String get meshSyncClock => 'घड़ी सिंक करें';

  @override
  String get meshAllowNone => 'कोई नहीं';

  @override
  String get meshAllowContacts => 'प्रति-संपर्क अनुमतियां';

  @override
  String get meshAllowAll => 'सभी';

  @override
  String get meshLocationAdvert => 'विज्ञापनों में स्थान शामिल करें';

  @override
  String get meshAutoAdd => 'खोजे गए नोड स्वचालित रूप से जोड़ें';

  @override
  String get meshOverwrite => 'भर जाने पर सबसे पुराने को बदलें';

  @override
  String get meshPathToolsHelp =>
      'स्वचालित मोड सीखे गए मार्ग और अंतिम फ्लड प्रयास को बनाए रखता है। स्पष्ट विकल्प हर पुनः प्रयास पर लागू होते हैं। मैनुअल मार्ग प्रति हॉप पूरे 1–3 बाइट हैश उपयोग करते हैं; अस्पष्ट प्रीफिक्स नोड की पहचान सत्यापित नहीं करते।';

  @override
  String get meshNoiseFloor => 'शोर स्तर (dBm)';

  @override
  String get meshTxAirtime => 'प्रसारण समय (s)';

  @override
  String get meshRxAirtime => 'प्राप्ति समय (s)';

  @override
  String get meshUptime => 'चालू रहने का समय (s)';

  @override
  String get meshBase => 'मूल';

  @override
  String get meshEnvironment => 'पर्यावरण';

  @override
  String get meshStorage => 'संग्रहण';

  @override
  String get meshManage => 'संपर्क और चैनल';

  @override
  String get meshDiscovery => 'खोज';

  @override
  String get meshScanNearby => 'आस-पास स्कैन करें';

  @override
  String get meshSavedContacts => 'रेडियो के संपर्क';

  @override
  String get meshSaveToRadio => 'रेडियो में सहेजें';

  @override
  String get meshCopyLink => 'लिंक कॉपी करें';

  @override
  String get meshShowChannelQr => 'QR कोड दिखाएँ';

  @override
  String get meshChannelActions => 'चैनल की कार्रवाइयाँ';

  @override
  String get meshContactActions => '?????? ?? ???????????';

  @override
  String get meshChannelQrWarning =>
      'जिसके पास यह कोड है, वह चैनल में संदेश पढ़ और भेज सकता है।';

  @override
  String get meshBroadcastContact => 'संपर्क प्रसारित करें';

  @override
  String get meshImportLink => 'लिंक आयात करें';

  @override
  String get meshLink => 'MeshCore लिंक';

  @override
  String get meshHistorySearch => 'इतिहास में खोजें';

  @override
  String get meshLoadOlder => 'पुराने संदेश लोड करें';

  @override
  String get meshSearchHint => 'संदेश के पाठ या प्रेषक को खोजें';

  @override
  String get meshNoResults => 'कोई मेल खाने वाला संदेश नहीं';

  @override
  String get meshWrongRadio => 'यह संदेश किसी दूसरे कंपैनियन रेडियो का है।';

  @override
  String get meshRemoveRadioContactPrompt =>
      'इस संपर्क को वर्तमान रेडियो से हटाएं? साझा पता पुस्तिका और संदेश इतिहास बने रहेंगे। यह रेडियो संपर्क को स्वचालित रूप से दोबारा नहीं जोड़ेगा।';

  @override
  String meshUnreadCount(int count) {
    return '$count अपठित';
  }

  @override
  String get sstvReportTitle => 'SSTV सिग्नल रिपोर्ट';

  @override
  String get sstvReportCompletion => 'डिकोड की गई पंक्तियाँ';

  @override
  String get sstvReportComplete => 'पूर्ण';

  @override
  String get sstvReportPartial => 'आंशिक';

  @override
  String get sstvReportAudioDuration => 'मापा गया ऑडियो';

  @override
  String get sstvReportSampleRate => 'सैंपल दर';

  @override
  String get sstvReportRms => 'RMS ऑडियो स्तर';

  @override
  String get sstvReportPeak => 'अधिकतम ऑडियो स्तर';

  @override
  String get sstvReportClipping => 'पूर्ण-स्केल सैंपल';

  @override
  String get sstvReportSyncCount => 'स्वीकृत सिंक पल्स';

  @override
  String get sstvReportOffset => 'औसत सिंक आवृत्ति ऑफसेट';

  @override
  String get sstvReportTiming => 'RMS सिंक समय त्रुटि';

  @override
  String get sstvReportSilence => 'मौन (-inf dBFS)';

  @override
  String get settingsAprsIsBulletins => 'बुलेटिन और घोषणाएँ प्राप्त करें';

  @override
  String get aprsAllBulletins => 'सभी बुलेटिन';

  @override
  String get aprsBulletins => 'बुलेटिन';

  @override
  String get aprsBulletinCleared => 'बुलेटिन हटाया गया';

  @override
  String get aprsBulletinReadOnly => 'प्रसारण सूचनाएँ - केवल पढ़ने के लिए';

  @override
  String get aprsPostBulletinMenu => 'बुलेटिन पोस्ट करें...';

  @override
  String get aprsPostBulletinTitle => 'APRS बुलेटिन पोस्ट करें';

  @override
  String get aprsPostBulletin => 'पोस्ट करें';

  @override
  String get aprsBulletinType => 'प्रकार';

  @override
  String get aprsBulletinTypeGeneral => 'सामान्य बुलेटिन';

  @override
  String get aprsBulletinTypeGroup => 'समूह बुलेटिन';

  @override
  String get aprsBulletinTypeAnnouncement => 'घोषणा';

  @override
  String get aprsBulletinLine => 'पंक्ति';

  @override
  String get aprsBulletinGroup => 'समूह';

  @override
  String get aprsBulletinText => 'पाठ';

  @override
  String get aprsClearBulletinMenu => 'बुलेटिन साफ़ करें...';

  @override
  String get aprsClearBulletinTitle => 'APRS बुलेटिन साफ़ करें';

  @override
  String get aprsClearBulletinHelp =>
      'प्राप्तकर्ता स्टेशनों पर चुनी गई पंक्ति को साफ़ करने के लिए एक खाली बुलेटिन भेजता है।';

  @override
  String aprsBulletinBytes(int count) {
    return '$count/67 बाइट';
  }

  @override
  String get aprsBulletinSendVia => 'इसके माध्यम से भेजें';

  @override
  String aprsBulletinAddress(String address) {
    return 'आपके कॉलसाइन से $address को भेजा गया';
  }

  @override
  String get aprsBulletinHelp =>
      'बुलेटिन एक बार प्रसारित होते हैं और उनकी पावती नहीं मिलती। उसी पंक्ति को फिर से पोस्ट करने पर वह बदल जाती है।';

  @override
  String get aprsBulletinTooLong => 'बुलेटिन पाठ 67 बाइट से अधिक नहीं हो सकता।';

  @override
  String get otaSendBeacon => 'बीकन भेजें';

  @override
  String get aprsWinlinkCommands => 'APRSLink कमांड';

  @override
  String get aprsJokeCommands => 'JOKE कमांड';

  @override
  String get aprsWinlinkListMail => 'लंबित मेल की सूची';

  @override
  String get aprsWinlinkReadMail => 'मेल पढ़ें';

  @override
  String get aprsWinlinkGateways => 'पास के 3 गेटवे खोजें';

  @override
  String get aprsWinlinkAliases => 'ईमेल उपनामों की सूची';

  @override
  String get aprsWinlinkHelp => 'सहायता';

  @override
  String get aprsWinlinkInfo => 'सेवा की जानकारी';

  @override
  String get aprsWinlinkLogoff => 'लॉग आउट';

  @override
  String get aprsWinlinkMessageNumber => 'नवीनतम L सूची से संदेश संख्या';

  @override
  String get aprsWinlinkReplaceDraft =>
      'यह वर्तमान ड्राफ्ट को बदल देगा। कमांड जांचें, फिर भेजें दबाएं; कुछ भी अपने आप नहीं भेजा जाता।';

  @override
  String get aprsWinlinkPrepareResponse => 'लॉगिन उत्तर तैयार करें';

  @override
  String get aprsWinlinkPasswordRequired =>
      'पहले सेटिंग्स में अपना Winlink पासवर्ड सेट करें। होस्ट किए गए ब्राउज़र में, उत्तर होस्ट ऐप में तैयार करें; उसका पासवर्ड ब्राउज़र से कभी साझा नहीं होता।';

  @override
  String get aprsWinlinkInvalidPassword =>
      'सहेजा गया Winlink पासवर्ड इस चुनौती के लिए बहुत छोटा है या मांगा गया अक्षर APRS से नहीं भेजा जा सकता। सेटिंग्स में पासवर्ड जांचें।';

  @override
  String get otaCommands => 'OTA कमांड';

  @override
  String otaGridCenterTitle(String grid) {
    return '$grid - ग्रिड का केंद्र (अनुमानित)';
  }

  @override
  String otaInfoQsos(int count) {
    return 'पुष्ट QSO: $count';
  }

  @override
  String otaInfoWaiting(int count) {
    return 'QSL की प्रतीक्षा: $count';
  }

  @override
  String otaInfoPoints(int count) {
    return 'अंक: $count';
  }

  @override
  String get otaStartPosition => 'ऑपरेशन शुरू होने का स्थान (लाइव नहीं)';

  @override
  String get otaNoPosition => 'कोई स्थान रिपोर्ट नहीं किया गया';

  @override
  String get otaTitle => 'APRS OTA';

  @override
  String get otaCollapse => 'OTA उपकरण समेटें';

  @override
  String get otaExpand => 'OTA उपकरण विस्तार करें';

  @override
  String get otaCheckSetup => 'सेटअप जाँचें';

  @override
  String get otaFindOps => 'सक्रिय संचालन खोजें';

  @override
  String get otaHost => 'संचालन शुरू करें';

  @override
  String get otaChase => 'संपर्क खोजें';

  @override
  String get otaDetails => 'विवरण';

  @override
  String get otaBeaconSettings => 'बीकन सेटिंग्स';

  @override
  String get otaHandbook => 'मार्गदर्शिका';

  @override
  String get otaMyActivity => 'मेरी गतिविधि';

  @override
  String get otaEndOp => 'संचालन समाप्त करें';

  @override
  String get otaViewOp => 'संचालन देखें';

  @override
  String get otaOnAir => 'रेडियो पर रिपोर्ट किए गए संचालन';

  @override
  String get otaGuide =>
      'कमांड इसी OTA वार्तालाप में रहते हैं। CHASE के लिए स्थिति रिपोर्ट आवश्यक है; मेज़बान का QSL संपर्क पूरा करता है। APRS ACK संदेश की डिलीवरी की पुष्टि करता है, QSO की नहीं। प्रश्न मैन्युअल हैं और बॉट की साझा दर सीमाओं के अधीन हैं।';

  @override
  String get otaPositionHelp =>
      'उसी कॉलसाइन और SSID से 5 मिनट के भीतर मूल APRS स्थिति रिपोर्ट भेजें। टाइप किया गया ग्रिड मान्य नहीं है। मेज़बानी के लिए कमांड और बीकन दोनों को RF के माध्यम से OTA तक पहुँचना चाहिए। बीकन पथ अलग से जाँचें; आपका स्थान सार्वजनिक होगा।';

  @override
  String otaWaitingPosition(String station) {
    return '$station की स्थिति की प्रतीक्षा (5 मिनट की अवधि; डिलीवरी में देरी हो सकती है)';
  }

  @override
  String otaWaitingQsl(String station) {
    return '$station से संपर्क का प्रयास: मेज़बान के QSL की प्रतीक्षा';
  }

  @override
  String otaPendingQsl(String station) {
    return '$station से रिले किया गया: आपके QSL की प्रतीक्षा';
  }

  @override
  String otaConfirmed(String station) {
    return '$station ने QSO की पुष्टि की';
  }

  @override
  String otaHosting(String station) {
    return 'मेज़बानी: $station';
  }

  @override
  String otaNotHosting(String station) {
    return '$station का कोई सक्रिय संचालन नहीं है';
  }

  @override
  String otaMinutes(int minutes) {
    return 'लगभग $minutes मिनट शेष';
  }

  @override
  String otaTimer(int minutes, int cap) {
    return 'OTA के अनुसार $minutes मिनट शेष, 2 घंटे की सीमा तक $cap मिनट';
  }

  @override
  String otaStats(int qsos, int waiting, int points) {
    return '$qsos QSO, $waiting QSL की प्रतीक्षा में, $points अंक';
  }

  @override
  String otaPages(int received, int pages, int shown, int total) {
    return '$received/$pages पृष्ठ प्राप्त; $shown/$total स्टेशन दिखाए जा रहे हैं';
  }

  @override
  String get otaNoneReported => 'इस उत्तर में कोई स्टेशन रिपोर्ट नहीं किया गया';

  @override
  String get otaUncertain =>
      'उत्तर के पृष्ठों में विरोधाभास है। इस सूची का उपयोग करने से पहले रीफ़्रेश करें।';

  @override
  String get otaStale => 'स्थिति पुरानी हो सकती है; अपडेट का अनुरोध करें';

  @override
  String get otaOpenFailed => 'APRS OTA वेबसाइट नहीं खोली जा सकी।';

  @override
  String get otaPrepareCommand => 'OTA कमांड तैयार करें';

  @override
  String get otaCommand => 'OTA को संदेश';

  @override
  String get otaCommandHelp =>
      'कमांड संपादित करें या अभिवादन जोड़ें। कमांड उपयोग करें से यह संदेश संपादक में आ जाता है; तैयार होने पर भेजें दबाएँ।';

  @override
  String get otaUseCommand => 'कमांड उपयोग करें';

  @override
  String get otaReplaceDraft =>
      'इस कमांड का उपयोग करने से आपका वर्तमान ड्राफ़्ट बदल जाएगा।';

  @override
  String get otaBlastWarning =>
      'BLAST साझा RF चैनल पर कई संदेश भेजता है। अपना पाठ जोड़ें और संयम से उपयोग करें।';

  @override
  String get otaDoneWarning =>
      'मेज़बानी के दौरान हर DONE आपका अपना संचालन समाप्त करता है, भले ही आप किसी अन्य मेज़बान का कॉलसाइन जोड़ें। समापन संदेश सहेजा जाता है, संपर्क खोजने वालों को भेजा नहीं जाता।';

  @override
  String get otaRfRequired =>
      'HOST और मेज़बान का QSL केवल RF का उपयोग करते हैं। कनेक्ट किया हुआ, उपलब्ध APRS रेडियो आवश्यक है; इंटरनेट का वैकल्पिक मार्ग नहीं है। बीकन रूटिंग स्वतंत्र है।';

  @override
  String get otaUnavailable =>
      'OTA प्रसारण उपलब्ध नहीं है। अपना कॉलसाइन, रेडियो, प्रसारण अनुमति और चुना हुआ लिंक जाँचें।';

  @override
  String get otaSingleMessage =>
      'OTA कमांड एक APRS संदेश में समाने चाहिए। पाठ छोटा करें; कमांड को भागों में बाँटा नहीं जा सकता।';

  @override
  String otaCooldown(int seconds) {
    return 'OTA प्रश्न/कमांड के बीच प्रतीक्षा: लगभग $seconds सेकंड रुकें। अन्य क्लाइंट भी आपके बॉट कोटे का उपयोग कर सकते हैं।';
  }

  @override
  String get mapWeatherRadar => 'मौसम रडार (अमेरिका)';

  @override
  String get mapLayers => 'परतें';

  @override
  String get mapLayerTracks => 'APRS ट्रैक';

  @override
  String get mapLayerAirplanes => 'विमान';

  @override
  String get mapLayerAprsIs => 'APRS-IS';

  @override
  String get mapLayerAprsRf => 'APRS-RF';

  @override
  String get mapLayerWinlinkGateways => 'Winlink गेटवे';

  @override
  String get mapLayerMeshCore => 'MeshCore स्टेशन';

  @override
  String get mapWeatherRadarLoading => 'रडार लोड हो रहा है...';

  @override
  String get mapWeatherRadarOffline => 'ऑफ़लाइन मोड में रडार छिपा है';

  @override
  String get mapWeatherRadarPaused => 'रडार रुका हुआ है';

  @override
  String get mapWeatherRadarUnavailable =>
      'रडार उपलब्ध नहीं; हर 5 मिनट में पुनः प्रयास';

  @override
  String get mapWeatherRadarStale => 'रडार 15 मिनट या अधिक पुराना है; छिपा है';

  @override
  String get mapWeatherRadarTilesUnavailable => 'कुछ रडार टाइल उपलब्ध नहीं हैं';

  @override
  String get mapWeatherRadarRefreshFailed =>
      'अपडेट विफल; पिछला रडार दिखाया जा रहा है';

  @override
  String mapWeatherRadarTime(String time) {
    return 'अवलोकन: $time UTC';
  }

  @override
  String get mapWeatherRadarOpacity => 'अपारदर्शिता';

  @override
  String get mapWeatherRadarLegend =>
      'dBZ में NEXRAD बेस रिफ्लेक्टिविटी रंग संकेत';

  @override
  String get commsTransferFile => 'फ़ाइल स्थानांतरित करें...';

  @override
  String get fileTransferChoose => 'फ़ाइल चुनें';

  @override
  String get fileTransferCallsign => 'गंतव्य कॉलसाइन (SSID सहित)';

  @override
  String get fileTransferTransmit => 'प्रसारित करें';

  @override
  String get fileTransferAccept => 'स्वीकार करें';

  @override
  String get fileTransferReject => 'अस्वीकार करें';

  @override
  String get fileTransferResume => 'फिर से शुरू करें';

  @override
  String get fileTransferSave => 'फ़ाइल सहेजें...';

  @override
  String get fileTransferWarning =>
      'AX.25 पर PACSAT का उपयोग करता है। पहले दूसरे स्टेशन के साथ एक समर्पित पैकेट आवृत्ति तय करें। साझा APRS चैनल पर फ़ाइलें स्थानांतरित न करें। अधिकतम फ़ाइल आकार: 64 KiB।';

  @override
  String get fileTransferQueued => 'कतार में';

  @override
  String get fileTransferOutgoingOffer => 'स्वीकृति की प्रतीक्षा';

  @override
  String get fileTransferIncomingOffer => 'फ़ाइल का प्रस्ताव';

  @override
  String get fileTransferReceiving => 'प्राप्त हो रहा है';

  @override
  String get fileTransferSending => 'प्रसारण हो रहा है';

  @override
  String get fileTransferVerifying => 'सत्यापन और सहेजना';

  @override
  String get fileTransferCompleted => 'पूर्ण';

  @override
  String get fileTransferRejected => 'अस्वीकृत';

  @override
  String get fileTransferCanceled => 'रद्द';

  @override
  String get fileTransferCancelNote =>
      'रेडियो को पहले से दिया गया पैकेट अभी भी प्रसारित हो सकता है।';

  @override
  String get fileTransferNoResponse => 'कोई उत्तर नहीं';

  @override
  String get fileTransferPaused => 'रुका हुआ';

  @override
  String get fileTransferExpired => 'प्रस्ताव की समय सीमा समाप्त';

  @override
  String get fileTransferFailed => 'विफल';

  @override
  String fileTransferSize(int original, int sent) {
    return '$original बाइट मूल / $sent बाइट रेडियो पर';
  }

  @override
  String fileTransferProgress(int done, int total) {
    return '$done / $total बाइट की पुष्टि';
  }

  @override
  String fileTransferError(String detail) {
    return 'फ़ाइल स्थानांतरण: $detail';
  }

  @override
  String get fileTransferTooLarge => 'फ़ाइल 64 KiB से बड़ी है';

  @override
  String get fileTransferUnconfirmed =>
      'कतार की पुष्टि नहीं मिली। दोबारा प्रसारित करने से पहले चैट जाँचें।';

  @override
  String fileTransferSelectedFile(String name, int size) {
    return '$name ($size बाइट)';
  }

  @override
  String get aprsOutbox => 'APRS आउटबॉक्स';

  @override
  String get aprsLinkAutomatic => 'स्वचालित';

  @override
  String get aprsLinkRfOnly => 'केवल RF';

  @override
  String get aprsLinkInternetOnly => 'केवल इंटरनेट';

  @override
  String get aprsLinkBoth => 'RF + इंटरनेट';

  @override
  String get aprsObservations => 'प्राप्ति अवलोकन';

  @override
  String get aprsObservationsHelp =>
      'डिकोडर के पिछले 1,000 अवलोकन। ऐतिहासिक रिकॉर्ड कभी वर्तमान RF पहुंच का प्रमाण नहीं हैं।';

  @override
  String get aprsObservationDirect => 'सीधा RF';

  @override
  String get aprsObservationDigipeated => 'डिजिपीटर से RF';

  @override
  String get aprsObservationThirdParty => 'तृतीय-पक्ष पैकेट';

  @override
  String get aprsObservationLoopback => 'लूपबैक';

  @override
  String get aprsObservationInvalid => 'अमान्य APRS';

  @override
  String get aprsObservationLive => 'वर्तमान';

  @override
  String get aprsObservationHistory => 'ऐतिहासिक';

  @override
  String get aprsObservationPending => 'अभी संग्रहीत नहीं';

  @override
  String get aprsObservationSameDecoder => 'इस लिंक पर दोबारा डिकोड';

  @override
  String get aprsObservationOtherDecoder => 'इस लिंक पर दूसरा डिकोडर';

  @override
  String aprsObservationStorageError(String detail) {
    return 'अवलोकन संग्रह त्रुटि: $detail';
  }

  @override
  String get aprsQueueUnconfirmed =>
      'कतार की पुष्टि नहीं मिली। ड्राफ्ट रखा गया है; दोबारा भेजने से पहले आउटबॉक्स देखें।';

  @override
  String get aprsOutboxEmpty => 'कोई आउटगोइंग APRS संदेश नहीं';

  @override
  String get aprsDeliveryQueued => 'कतार में';

  @override
  String get aprsDeliverySent => 'भेजने के लिए सौंपा गया';

  @override
  String get aprsDeliveryDigipeated => 'डिजिपीटर से प्राप्त';

  @override
  String get aprsDeliveryDelivered => 'प्राप्ति की पुष्टि';

  @override
  String get aprsDeliveryRejected => 'अस्वीकृत';

  @override
  String get aprsDeliveryFailed => 'प्राप्ति की पुष्टि नहीं';

  @override
  String get aprsDeliveryPaused => 'रुका हुआ';

  @override
  String get aprsDeliveryStopped => 'बंद';

  @override
  String get aprsRetryResume => 'फिर कोशिश / जारी करें';

  @override
  String get aprsStopRetries => 'पुनः प्रयास बंद करें';

  @override
  String get aprsStopNote =>
      'सौंपा जाना डिलीवरी का प्रमाण नहीं है। रोकने से पुनः प्रयास बंद होते हैं; पहले सौंपा गया संदेश अभी भी प्रसारित हो सकता है।';

  @override
  String get aprsRetrySettings => 'नए संदेशों के लिए पुनः प्रयास सेटिंग';

  @override
  String get aprsRetryAttempts => 'कुल प्रयास';

  @override
  String get aprsRetrySeconds => 'मूल अंतराल (सेकंड)';

  @override
  String get aprsEmptyMessage => 'APRS संदेश दर्ज करें।';

  @override
  String get aprsControlChars =>
      'APRS संदेशों में लाइन ब्रेक या टैब जैसे नियंत्रण वर्ण नहीं हो सकते।';

  @override
  String get aprsReservedText =>
      'APRS संदेश में घुंघराले कोष्ठक, लंबवत बार या टिल्ड नहीं हो सकते।';

  @override
  String get aprsTooLong => 'APRS संदेश 20 भागों की सीमा से अधिक है।';

  @override
  String get aprsInvalidAddress => 'अमान्य APRS कॉलसाइन, गंतव्य या मार्ग।';

  @override
  String aprsSendFailed(String detail) {
    return 'APRS अनुरोध विफल: $detail';
  }

  @override
  String get tipsTitle => 'सुझाव';

  @override
  String get tipsShowOnStart => 'शुरू होने पर दिखाएँ';

  @override
  String get tipsPrevious => 'पिछला';

  @override
  String get tipsNext => 'अगला';

  @override
  String get tipsDone => 'पूर्ण';

  @override
  String get tipsTodo => 'बाकी';

  @override
  String tipsOpenSettings(String tab) {
    return 'सेटिंग्स / $tab खोलें';
  }

  @override
  String tipsOpenFeature(String feature) {
    return '$feature खोलें';
  }

  @override
  String tipsPosition(int current) {
    return 'सुझाव #$current';
  }

  @override
  String get tipsLicenseTitle => 'HTCommander की ट्रांसमिट सुविधाएँ चालू करें';

  @override
  String get tipsLicenseBody =>
      'यदि आपके पास एमेच्योर रेडियो लाइसेंस है, तो सेटिंग्स / लाइसेंस में अपना कॉलसाइन दर्ज करें और 0 से 15 के बीच स्टेशन ID चुनें। “इस एप्लिकेशन को ट्रांसमिट करने की अनुमति दें” चुनें और सहेजें। इससे संदेश, Winlink मेल, टर्मिनल, BBS और अन्य ट्रांसमिट सुविधाएँ उपलब्ध हो जाती हैं। ट्रांसमिट तभी चालू करें जब आपका लाइसेंस इसकी अनुमति देता हो।';

  @override
  String get tipsWinlinkTitle => 'Winlink ईमेल सेट करें';

  @override
  String get tipsWinlinkBody =>
      'अपने कॉलसाइन के लिए Winlink.org पर खाता बनाएँ, फिर सेटिंग्स / Winlink में अपने Winlink खाते का पासवर्ड दर्ज करें और सहेजें। कॉलसाइन और ट्रांसमिट की अनुमति सेट होने पर मेल टैब उपलब्ध हो जाता है। आपका Winlink पासवर्ड, APRS-IS पासकोड से अलग होता है।';

  @override
  String get tipsAprsIsTitle => 'इंटरनेट के माध्यम से APRS से जुड़ें';

  @override
  String get tipsAprsIsBody =>
      'सेटिंग्स / APRS में APRS-IS चालू करें, सर्वर क्षेत्र चुनें और अपने लाइसेंस वाले कॉलसाइन का APRS-IS पासकोड दर्ज करें। प्राप्ति का दायरा चुनें और सहेजें। APRS-IS से आप स्थानीय रेडियो गेटवे के बिना इंटरनेट पर आसपास के स्टेशन देख सकते हैं और APRS संदेशों का आदान-प्रदान कर सकते हैं।';

  @override
  String get tipsPushTitle => 'APRS पुश सूचनाएँ प्राप्त करें';

  @override
  String get tipsPushBody =>
      'Android या iOS पर पहले मान्य पासकोड के साथ APRS-IS चालू करें। फिर सेटिंग्स / APRS में APRS क्लाउड सूचनाएँ चालू करें और पूछे जाने पर सूचनाओं की अनुमति दें। इससे ऐप बैकग्राउंड में होने पर भी आपके स्टेशन को भेजे गए संदेशों की सूचना मिल सकती है। यह विकल्प डेस्कटॉप या वेब पर उपलब्ध नहीं है।';

  @override
  String get tipsSatelliteTitle => 'सैटेलाइट मोड का उपयोग करें';

  @override
  String get tipsSatelliteBody =>
      'सैटेलाइट टैब दिखाने के लिए सेटिंग्स / एप्लिकेशन में सैटेलाइट समर्थन चालू करें। सेटिंग्स / लाइसेंस में अपना स्थान सेट करें या GPS का उपयोग करें, ताकि उपग्रह के गुजरने के पूर्वानुमान आपके स्टेशन के लिए हों। आगामी उपग्रह पास और समर्थित रेडियो ट्रैकिंग सुविधाएँ देखने के लिए सैटेलाइट टैब खोलें।';

  @override
  String get tipsFccTitle => 'अमेरिकी एमेच्योर रेडियो कॉलसाइन ऑफ़लाइन खोजें';

  @override
  String get tipsFccBody =>
      'सहायता मेन्यू से कॉलसाइन खोज खोलें और FCC कॉलसाइन डेटाबेस डाउनलोड करें। इसके बाद आप इंटरनेट के बिना भी अमेरिकी एमेच्योर रेडियो ऑपरेटरों को खोज सकते हैं। लाइसेंस के हाल के बदलाव शामिल रखने के लिए डेटाबेस अपडेट करते रहें। ऑफ़लाइन डेटाबेस नेटिव ऐप में डाउनलोड किए जा सकते हैं, वेब ब्राउज़र में नहीं।';

  @override
  String get tipsGatewaysTitle => 'Winlink गेटवे ऑफ़लाइन खोजें';

  @override
  String get tipsGatewaysBody =>
      'इंटरनेट से दूर जाने से पहले सेटिंग्स / Winlink में ऑफ़लाइन Winlink गेटवे सूची डाउनलोड करें। मानचित्र में “Winlink गेटवे दिखाएँ” चालू करके आसपास के गेटवे और उनकी फ़्रीक्वेंसी खोजें। मेल सिंक करने के लिए संगत गेटवे चुनें। डाउनलोड के लिए इंटरनेट चाहिए और यह वेब पर उपलब्ध नहीं है।';

  @override
  String get tipsSpeechTitle => 'प्राप्त आवाज़ को पाठ में बदलें';

  @override
  String get tipsSpeechBody =>
      'ऑडियो समर्थित प्लेटफ़ॉर्म पर वाक् पहचान सेट करने के लिए सेटिंग्स / संचार खोलें। डेस्कटॉप पर पहचान मॉडल चुनकर डाउनलोड करें और उसकी भाषा चुनें। Android डिवाइस की स्थानीय वाक् पहचान का उपयोग करता है। संचार में वाक् पहचान चालू करें और रेडियो ऑडियो प्राप्त करें ताकि उसका पाठ दिखे। पहचान की उपलब्धता आपके डिवाइस पर निर्भर करती है; वेब या iOS पर इसका समर्थन नहीं है।';

  @override
  String get tipsFirstMailTitle => 'अपना पहला Winlink ईमेल भेजें';

  @override
  String get tipsFirstMailBody =>
      'Winlink खाता सेट करने के बाद मेल खोलें और परीक्षण के लिए छोटा ईमेल लिखें। उसे भेजने की कतार में जोड़ें, फिर संगत Winlink गेटवे से सिंक करें। आप मानचित्र पर गेटवे चुनकर मेल सिंक भी शुरू कर सकते हैं। रेडियो पर तेज़ स्थानांतरण के लिए संदेश और अटैचमेंट छोटे रखें।';

  @override
  String get tipsWeatherTitle => 'APRS से मौसम रिपोर्ट प्राप्त करें';

  @override
  String get tipsWeatherBody =>
      'कॉलसाइन और ट्रांसमिट की अनुमति सेट होने के बाद APRS टैब का मेन्यू खोलें और “मौसम रिपोर्ट का अनुरोध करें” चुनें। स्थान, समय और रिपोर्ट का प्रकार चुनकर WxBot को अनुरोध भेजें। APRS-IS या रेडियो गेटवे के माध्यम से सेवा तक पहुँचने वाला APRS पथ चाहिए; जवाब APRS संदेशों के रूप में दिखाई देते हैं।';

  @override
  String get tipsSmsTitle => 'APRS से SMS भेजें';

  @override
  String get tipsSmsBody =>
      'APRS टैब का मेन्यू खोलें और APRS SMS चुनें। समर्थित फ़ोन नंबर और छोटा संदेश दर्ज करें। प्राप्तकर्ता को पहले SMS संवाद के लिंक से गेटवे सेवा में शामिल होने की सहमति देनी होगी। सेवा तक APRS पथ आवश्यक है। समर्थित देशों और नंबर के प्रारूपों की जानकारी संवाद में दी गई है।';

  @override
  String get tipsLocationTitle => 'अपने स्टेशन का स्थान सेट करें';

  @override
  String get tipsLocationBody =>
      'सेटिंग्स / लाइसेंस में स्थान मैन्युअल रूप से चुनें या उपलब्ध GPS स्रोत चुनें। सही स्थान से APRS मानचित्र, आसपास के गेटवे की खोज और उपग्रह पास के पूर्वानुमान अधिक उपयोगी होते हैं। स्थान बदलने पर मैन्युअल स्थान अपडेट करें।';

  @override
  String get tipsContactsTitle => 'उपयोगी स्टेशन संपर्क में सहेजें';

  @override
  String get tipsContactsBody =>
      'जिन स्टेशनों को आप अक्सर संदेश भेजते हैं या जिनसे जुड़ते हैं, उन्हें संपर्क में सहेजें। उपयोगी APRS स्टेशन, Winlink गेटवे और पैकेट रेडियो स्टेशन जोड़ें, ताकि कॉलसाइन दोबारा लिखे बिना उन्हें जल्दी खोज सकें।';

  @override
  String get tipsPacketsTitle => 'रेडियो पर हो रही गतिविधि देखें';

  @override
  String get tipsPacketsBody =>
      'प्राप्त पैकेट ट्रैफ़िक और डिकोड किए गए डेटा की जाँच के लिए पैकेट खोलें। यह APRS सीखने या रेडियो कनेक्शन की समस्या पता करने में उपयोगी है। केवल प्राप्त करने और सुनने के लिए ट्रांसमिट चालू करना आवश्यक नहीं है।';

  @override
  String get commsOriginalSpeech => 'मूल वाक् पहचान';

  @override
  String commsSpeechDiagnostics(int queueMs, int decodeMs) {
    return 'वाक् से पाठ: कतार में ऑडियो $queueMs ms; अंतिम डिकोडिंग $decodeMs ms';
  }

  @override
  String get settingsCustomMapEnabled => 'कस्टम मानचित्र स्रोत का उपयोग करें';

  @override
  String get settingsCustomMapUrl => 'मानचित्र टाइल URL';

  @override
  String get settingsCustomMapAttribution => 'श्रेय (वैकल्पिक)';

  @override
  String get settingsCustomMapHelp =>
      'Web Mercator में रास्टर XYZ टाइल URL का उपयोग करें (PNG, JPEG या WebP)। प्रदाता की श्रेय और उपयोग शर्तों का पालन करें; अनुमति होने पर ही ऑफ़लाइन मानचित्र डाउनलोड करें। वेब पर सर्वर को CORS की अनुमति देनी होगी और HTTPS पृष्ठों के लिए HTTPS टाइलें आवश्यक हैं। कस्टम टाइलें डार्क मोड में अपने मूल रंग बनाए रखती हैं।';

  @override
  String get settingsCustomMapInvalid =>
      'उदाहरण में दिखाए गए तीनों निर्देशांक प्लेसहोल्डर वाला मान्य HTTP/HTTPS रास्टर XYZ URL दर्ज करें। HTTPS पृष्ठों के लिए HTTPS टाइलें आवश्यक हैं।';

  @override
  String get mapDownloadFailed =>
      'मानचित्र डाउनलोड विफल हुआ। कुछ टाइलें कैश में नहीं होंगी; डीबग टैब देखें और फिर से प्रयास करें।';

  @override
  String get appTitle => 'Handi-Talkie Commander';

  @override
  String get menuFile => 'फ़ाइल';

  @override
  String get menuConnect => 'कनेक्ट करें...';

  @override
  String get menuDisconnect => 'डिस्कनेक्ट करें';

  @override
  String get menuSettings => 'सेटिंग्स...';

  @override
  String get menuExit => 'बाहर निकलें';

  @override
  String get menuRadios => 'रेडियो';

  @override
  String get menuDualWatch => 'डुअल-वॉच';

  @override
  String get menuScan => 'स्कैन';

  @override
  String get menuRegions => 'क्षेत्र';

  @override
  String get menuFmRadio => 'FM रेडियो...';

  @override
  String get menuExportChannels => 'चैनल निर्यात करें...';

  @override
  String get menuImportChannels => 'चैनल आयात करें...';

  @override
  String get menuMacRadio => 'रेडियो';

  @override
  String get menuMacDisplay => 'डिस्प्ले';

  @override
  String get fmRadioTitle => 'FM रेडियो';

  @override
  String fmRadioMhz(String value) {
    return '${value}MHz';
  }

  @override
  String get fmRadioOff => 'बंद';

  @override
  String get fmRadioPowerTooltip => 'FM रेडियो चालू या बंद करें';

  @override
  String get radioPowerTooltip => 'रेडियो चालू या बंद करें';

  @override
  String get radioPoweredOff => 'रेडियो बंद है';

  @override
  String get fmRadioSeekDownTooltip => 'नीचे खोजें';

  @override
  String get fmRadioStepDownTooltip => 'आवृत्ति घटाएँ';

  @override
  String get fmRadioStopTooltip => 'बंद करें';

  @override
  String get fmRadioStepUpTooltip => 'आवृत्ति बढ़ाएँ';

  @override
  String get fmRadioSeekUpTooltip => 'ऊपर खोजें';

  @override
  String get fmRadioStationsHeader => 'पसंदीदा स्टेशन';

  @override
  String get fmRadioAddStationTooltip => 'वर्तमान आवृत्ति जोड़ें';

  @override
  String get fmRadioNoStations => 'कोई पसंदीदा स्टेशन नहीं';

  @override
  String get fmRadioStationNameLabel => 'स्टेशन का नाम';

  @override
  String get fmRadioRenameTitle => 'स्टेशन का नाम';

  @override
  String get fmRadioDeleteTitle => 'स्टेशन हटाएँ';

  @override
  String fmRadioDeleteMessage(String name) {
    return '\"$name\" को अपने पसंदीदा स्टेशनों से हटाएँ?';
  }

  @override
  String get commonClose => 'बंद करें';

  @override
  String get commonCancel => 'रद्द करें';

  @override
  String get commonOk => 'ठीक है';

  @override
  String get stationConnectErrorTitle => 'कनेक्ट नहीं हो सकता';

  @override
  String get stationConnectErrorEdit => 'संपर्क संपादित करें';

  @override
  String stationConnectErrorRegion(String region) {
    return 'इस संपर्क के लिए कॉन्फ़िगर किया गया क्षेत्र \'$region\' रेडियो पर नहीं मिला। क्या आप संपर्क संपादित करना चाहेंगे?';
  }

  @override
  String stationConnectErrorChannel(String channel) {
    return 'इस संपर्क के लिए कॉन्फ़िगर किया गया चैनल \'$channel\' रेडियो पर नहीं मिला। क्या आप संपर्क संपादित करना चाहेंगे?';
  }

  @override
  String get stationConnectErrorNoChannel =>
      'इस संपर्क के लिए कोई चैनल कॉन्फ़िगर नहीं किया गया है। क्या आप संपर्क संपादित करना चाहेंगे?';

  @override
  String get aboutCheckForUpdates => 'अपडेट के लिए जाँचें';

  @override
  String aboutVersionAuthor(String version) {
    return 'संस्करण $version\nYlian Saint-Hilaire, KK7VZT\nओपन सोर्स, Apache 2.0 लाइसेंस';
  }

  @override
  String get settingsLanguage => 'भाषा';

  @override
  String get settingsLanguageHint =>
      'एप्लिकेशन द्वारा उपयोग की जाने वाली भाषा चुनें। \'सिस्टम डिफ़ॉल्ट\' आपके डिवाइस की भाषा का अनुसरण करता है।';

  @override
  String get settingsThemeMode => 'थीम';

  @override
  String get settingsThemeModeHint =>
      'हल्का या गहरा रूप चुनें। \'सिस्टम डिफ़ॉल्ट\' आपके डिवाइस की सेटिंग का अनुसरण करता है।';

  @override
  String get settingsThemeModeSystem => 'सिस्टम डिफ़ॉल्ट';

  @override
  String get settingsThemeModeLight => 'हल्का';

  @override
  String get settingsThemeModeDark => 'गहरा';

  @override
  String get languageSystem => 'सिस्टम डिफ़ॉल्ट';

  @override
  String get languageEnglish => 'अंग्रेज़ी';

  @override
  String get languageFrench => 'फ़्रेंच';

  @override
  String get languageSpanish => 'स्पेनिश';

  @override
  String get languageChinese => 'चीनी';

  @override
  String get languageJapanese => 'जापानी';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get languageGerman => 'जर्मन';

  @override
  String get languagePolish => 'पोलिश';

  @override
  String get languageItalian => 'इतालवी';

  @override
  String get menuAudio => 'ऑडियो';

  @override
  String get menuAudioEnabled => 'ऑडियो सक्षम';

  @override
  String get menuSoftwareModem => 'सॉफ़्टवेयर मॉडेम';

  @override
  String get menuModemDisabled => 'अक्षम';

  @override
  String get menuAprsModem => 'APRS मॉडेम';

  @override
  String get menuView => 'देखें';

  @override
  String get menuRadio => 'रेडियो';

  @override
  String get menuTabs => 'टैब';

  @override
  String get menuTabNames => 'टैब नाम';

  @override
  String get menuTabsOnRight => 'दाईं ओर टैब';

  @override
  String get menuAllChannels => 'सभी चैनल';

  @override
  String get menuChannelFrequency => 'चैनल आवृत्ति';

  @override
  String get menuStatusBar => 'स्थिति पट्टी';

  @override
  String get menuHelp => 'सहायता';

  @override
  String get menuRadioInformation => 'रेडियो जानकारी...';

  @override
  String get menuRadioBackup => 'रेडियो बैकअप...';

  @override
  String get menuRadioRestore => 'रेडियो पुनर्स्थापित करें...';

  @override
  String get radioBackupUnavailable =>
      'बैकअप लेने या पुनर्स्थापित करने से पहले चैनल लोड होने तक अनलॉक रेडियो कनेक्ट करें।';

  @override
  String get radioBackupIncomplete =>
      'बैकअप में चैनल या रेडियो सेटिंग्स मौजूद नहीं हैं।';

  @override
  String get radioBackupInvalid =>
      'चुनी गई फ़ाइल मान्य HTCommander रेडियो बैकअप नहीं है।';

  @override
  String get radioBackupIncompatible =>
      'यह बैकअप कनेक्ट किए गए रेडियो मॉडल या उसके चैनल अथवा सेटिंग लेआउट से मेल नहीं खाता।';

  @override
  String get radioBackupSaved => 'रेडियो बैकअप सहेजा गया।';

  @override
  String get radioBackupDownloadStarted =>
      'रेडियो बैकअप डाउनलोड शुरू हो गया है।';

  @override
  String get radioBackupSaveFailed => 'रेडियो बैकअप सहेजा नहीं जा सका।';

  @override
  String get radioBackupOpenFailed => 'रेडियो बैकअप फ़ाइल खोली नहीं जा सकी।';

  @override
  String radioRestoreConfirm(String radioName) {
    return '$radioName पर यह बैकअप पुनर्स्थापित करें? इससे सभी चैनल और शामिल रेडियो सेटिंग्स बदल जाएंगी। इसे पूर्ववत नहीं किया जा सकता। Bluetooth पेयरिंग नहीं बदलेगी।';
  }

  @override
  String get radioRestoreAction => 'बैकअप पुनर्स्थापित करें';

  @override
  String get radioRestoreInterrupted =>
      'रेडियो पुनर्स्थापना पूरी नहीं हुई। कुछ चैनल पहले ही बदल गए हो सकते हैं।';

  @override
  String get radioRestoreSent =>
      'पुनर्स्थापना कमांड भेजे गए। रेडियो का उपयोग करने से पहले चैनल और सेटिंग्स जांचें।';

  @override
  String get radioRegionTransferFailed =>
      'रेडियो के चैनल लोड होने की प्रतीक्षा का समय समाप्त हो गया।';

  @override
  String get menuGpsInformation => 'GPS जानकारी...';

  @override
  String get menuCheckForUpdatesEllipsis => 'अपडेट के लिए जाँचें...';

  @override
  String get menuCheckForUpdates => 'अपडेट जांचें';

  @override
  String get menuAbout => 'बारे में...';

  @override
  String get tabComms => 'संचार';

  @override
  String get tabAudio => 'ऑडियो';

  @override
  String get tabAprs => 'APRS';

  @override
  String get tabMap => 'मानचित्र';

  @override
  String get tabMail => 'मेल';

  @override
  String get tabTerminal => 'टर्मिनल';

  @override
  String get tabContacts => 'संपर्क';

  @override
  String get tabBbs => 'BBS';

  @override
  String get tabTorrent => 'टोरेंट';

  @override
  String get tabPackets => 'पैकेट';

  @override
  String get tabDebug => 'डिबग';

  @override
  String get tabRadio => 'रेडियो';

  @override
  String get stateDisconnected => 'डिस्कनेक्ट किया गया';

  @override
  String get stateConnecting => 'कनेक्ट हो रहा है...';

  @override
  String get stateConnected => 'कनेक्ट किया गया';

  @override
  String get stateUnableToConnect => 'कनेक्ट करने में असमर्थ';

  @override
  String get radioCannotConnectTitle => 'रेडियो से कनेक्ट नहीं हो सका';

  @override
  String get radioCannotConnectBody =>
      'रेडियो को पास लाएँ और फिर से कोशिश करें। यह भी सुनिश्चित करें कि रेडियो पहले से किसी अन्य डिवाइस या ऐप से कनेक्ट न हो। अगर वह कनेक्ट है, तो HTCommander में दोबारा कनेक्ट करने से पहले वहाँ से उसे डिस्कनेक्ट करें।';

  @override
  String get radioCannotConnectImageDescription =>
      'निर्माता के ऐप में रेडियो कनेक्ट होने का आइकन और डिस्कनेक्ट बटन';

  @override
  String get stateAccessDenied => 'एक्सेस अस्वीकृत';

  @override
  String get stateSelectRadio => 'रेडियो चुनें';

  @override
  String statusBattery(int percent) {
    return 'बैटरी: $percent %';
  }

  @override
  String get statusCheckingBluetooth => 'ब्लूटूथ जाँच रहा है...';

  @override
  String get statusBluetoothNotAvailable => 'ब्लूटूथ उपलब्ध नहीं है';

  @override
  String get statusBluetoothNotAuthorized => '??????? ?????? ????????';

  @override
  String get statusScanningForRadios => 'रेडियो खोज रहा है...';

  @override
  String get statusErrorScanning => 'रेडियो खोजने में त्रुटि';

  @override
  String get statusNoCompatibleRadios => 'कोई संगत रेडियो नहीं मिला';

  @override
  String get statusAllRadiosConnected => 'सभी रेडियो पहले से कनेक्ट हैं';

  @override
  String statusConnectingTo(String name) {
    return '$name से कनेक्ट हो रहा है...';
  }

  @override
  String statusConnectedTo(String name) {
    return '$name से कनेक्ट किया गया';
  }

  @override
  String statusFailedToConnect(String name) {
    return '$name से कनेक्ट करने में विफल';
  }

  @override
  String get statusDisconnecting => 'डिस्कनेक्ट हो रहा है...';

  @override
  String get settingsTabLicense => 'लाइसेंस';

  @override
  String get settingsTabAprs => 'APRS';

  @override
  String get settingsTabComms => 'संचार';

  @override
  String get settingsTabWinlink => 'Winlink';

  @override
  String get settingsTabEchoLink => 'EchoLink';

  @override
  String get settingsTabAllStar => 'AllStarLink';

  @override
  String get settingsAllStarIntro =>
      'IAX2 का उपयोग करके इंटरनेट पर किसी AllStarLink नोड से जुड़ें।';

  @override
  String get settingsAllStarNodes => 'सहेजे गए नोड';

  @override
  String get settingsAllStarNoNodes =>
      'अभी तक कोई नोड कॉन्फ़िगर नहीं किया गया। जुड़ने के लिए एक नोड जोड़ें।';

  @override
  String get settingsAllStarAddNode => 'नोड जोड़ें';

  @override
  String get settingsAllStarEditNode => 'नोड संपादित करें';

  @override
  String get settingsAllStarNodeName => 'नाम';

  @override
  String get settingsAllStarNodeNameHint => 'जैसे मेरा रिपीटर';

  @override
  String get settingsAllStarNodeHost => 'होस्ट';

  @override
  String get settingsAllStarNodePort => 'पोर्ट';

  @override
  String get settingsAllStarNodeUser => 'IAX उपयोगकर्ता नाम';

  @override
  String get settingsAllStarNodeSecret => 'IAX सीक्रेट';

  @override
  String get settingsAllStarNodeNumber => 'नोड नंबर';

  @override
  String get settingsAllStarNodeHelp =>
      'होस्ट, IAX उपयोगकर्ता नाम और सीक्रेट नोड की iax.conf से आते हैं; नोड नंबर वह AllStarLink नोड है जिससे आप जुड़ना चाहते हैं।';

  @override
  String get settingsAllStarDeleteNode => 'नोड हटाएँ';

  @override
  String settingsAllStarDeleteNodeConfirm(String name) {
    return 'क्या \"$name\" को आपके सहेजे गए नोड से हटाएँ?';
  }

  @override
  String get settingsAllStarAccount => 'AllStarLink खाता';

  @override
  String get settingsAllStarAccountIntro =>
      'प्रति-नोड क्रेडेंशियल के बिना सार्वजनिक (WT) नोड्स से कनेक्ट करने के लिए अपने AllStarLink पोर्टल खाते का उपयोग करें।';

  @override
  String get settingsAllStarAccountForCallsign =>
      'अपने कॉल साइन के AllStarLink पोर्टल खाते का पासवर्ड दर्ज करें।';

  @override
  String get settingsAllStarAccountPassword => 'खाता पासवर्ड';

  @override
  String get settingsAllStarAuthenticate => 'प्रमाणित करें';

  @override
  String get settingsAllStarReauthenticate => 'पुनः प्रमाणित करें';

  @override
  String settingsAllStarAccountAuthorized(String callsign) {
    return '$callsign के रूप में अधिकृत';
  }

  @override
  String get settingsAllStarAccountNotAuthorized => 'अधिकृत नहीं';

  @override
  String get settingsAllStarAuthSuccess => 'प्रमाणीकरण सफल।';

  @override
  String settingsAllStarAuthFailed(String message) {
    return 'प्रमाणीकरण विफल: $message';
  }

  @override
  String get settingsAllStarNoCallsign =>
      'प्रमाणीकरण से पहले कॉल साइन सेटिंग्स में अपना कॉल साइन सेट करें।';

  @override
  String get settingsAllStarAuthMode => 'प्रमाणीकरण';

  @override
  String get settingsAllStarAuthModeAccount => 'खाता (WT)';

  @override
  String get settingsAllStarAuthModeNode => 'नोड क्रेडेंशियल';

  @override
  String get settingsAllStarHostTitle => 'नोड होस्ट करें';

  @override
  String get settingsAllStarHostIntro =>
      'किसी रेडियो और AllStarLink नेटवर्क के बीच ऑडियो रिले करें। allstarlink.org से नोड नंबर और पासवर्ड प्राप्त करें, फिर Comms टैब में किसी रेडियो को AllStarLink पर लॉक करें।';

  @override
  String get settingsAllStarHostPassword => 'नोड पासवर्ड';

  @override
  String get settingsAllStarHostPort => 'IAX पोर्ट';

  @override
  String get settingsAllStarHostRegistration => 'पंजीकरण';

  @override
  String get settingsAllStarHostRegIax => 'AllStarLink (IAX)';

  @override
  String get settingsAllStarHostRegHttp => 'AllStarLink (HTTP)';

  @override
  String get settingsAllStarHostRegNone => 'कोई नहीं (निजी)';

  @override
  String get settingsAllStarHostAllowWt =>
      'Web Transceiver कनेक्शन की अनुमति दें';

  @override
  String get settingsAllStarHostAllowWtHint =>
      'AllStarLink के सार्वजनिक Web Transceiver क्लाइंट का उपयोग करने वाले लोगों को आपके नोड से कनेक्ट होने दें। प्रत्येक कॉलर का पोर्टल टोकन AllStarLink से सत्यापित किया जाता है।';

  @override
  String settingsAllStarHostNote(int port) {
    return 'होस्टिंग के लिए इस कंप्यूटर पर UDP $port को फ़ॉरवर्ड करना आवश्यक है। नियंत्रण ऑपरेटर के रूप में, RF पर रिले किए गए सभी ऑडियो के लिए आप ज़िम्मेदार हैं।';
  }

  @override
  String get settingsTabServers => 'सर्वर';

  @override
  String get settingsTabMap => 'मानचित्र';

  @override
  String get settingsTabLimits => 'सीमाएँ';

  @override
  String get settingsTabApplication => 'एप्लिकेशन';

  @override
  String get settingsAdd => 'जोड़ें';

  @override
  String get settingsRemove => 'हटाएँ';

  @override
  String get settingsDownload => 'डाउनलोड करें';

  @override
  String get settingsRetry => 'पुनः प्रयास करें';

  @override
  String get settingsPreview => 'पूर्वावलोकन';

  @override
  String get settingsNone => 'कोई नहीं';

  @override
  String get settingsLicenseInfo =>
      'संयुक्त राज्य अमेरिका में, ट्रांसमिट करने के लिए आपको एक शौकिया रेडियो लाइसेंस की आवश्यकता होती है। लाइसेंस प्राप्त करने के बारे में अधिक जानकारी के लिए ARRL वेबसाइट देखें।';

  @override
  String get settingsCallSignStationId => 'कॉल साइन और स्टेशन ID';

  @override
  String get settingsCallSign => 'कॉल साइन';

  @override
  String get settingsCallSignHint => 'उदा. W1AW';

  @override
  String get settingsStationId => 'स्टेशन ID';

  @override
  String get settingsAllowTransmit =>
      'इस एप्लिकेशन को ट्रांसमिट करने की अनुमति दें';

  @override
  String get settingsCallSignHelp =>
      'ट्रांसमिट सक्षम करने के लिए एक मान्य कॉल साइन (कम से कम 3 अक्षर) दर्ज करें';

  @override
  String get settingsLocation => 'स्थान';

  @override
  String get settingsLocationInfo =>
      'चुनें कि आपका वर्तमान स्थान कहाँ से आता है। इसे रेडियो को भेजा जाता है और APRS-IS तथा उपग्रह ट्रैकिंग के लिए उपयोग किया जाता है।';

  @override
  String get settingsLocationSourceGps => 'GPS से (रेडियो या सीरियल GPS)';

  @override
  String get settingsLocationSourceManual => 'मैन्युअल रूप से सेट करें';

  @override
  String get settingsLocationSourcePhone => 'इस डिवाइस का स्थान उपयोग करें';

  @override
  String get settingsLocationPhoneDenied =>
      'स्थान पहुँच अस्वीकार कर दी गई या उपलब्ध नहीं है। HTCommander इस डिवाइस का स्थान उपयोग नहीं कर सकता।';

  @override
  String get settingsLocationPhoneOpenSettings => 'सेटिंग्स खोलें';

  @override
  String get settingsLocationLatitude => 'अक्षांश';

  @override
  String get settingsLocationLongitude => 'देशांतर';

  @override
  String get settingsLocationSelectOnMap => 'मानचित्र पर चुनें…';

  @override
  String get settingsLocationNotSet =>
      'कोई स्थान सेट नहीं है। मानचित्र पर एक स्थान चुनें।';

  @override
  String get locationPickerTitle => 'स्थान चुनें';

  @override
  String get locationPickerHint =>
      'मानचित्र को पैन और ज़ूम करें ताकि मार्कर आपके स्थान पर हो, फिर ठीक है दबाएँ।';

  @override
  String get settingsAprsIntro =>
      'पैकेट ट्रांसमिशन के लिए APRS रूटिंग पथ कॉन्फ़िगर करें।';

  @override
  String get settingsAprsRoutes => 'APRS रूट';

  @override
  String get settingsAprsIsTitle => 'इंटरनेट गेटवे';

  @override
  String get settingsAprsIsIntro =>
      'इंटरनेट पर APRS पैकेट भेजने और प्राप्त करने और इंटरनेट व RF के बीच पैकेट गेट करने के लिए APRS-IS नेटवर्क से कनेक्ट करें।';

  @override
  String get settingsAprsIsNoCallSign =>
      'APRS-IS सक्षम करने के लिए लाइसेंस टैब पर अपना कॉल साइन सेट करें।';

  @override
  String get settingsAprsIsEnable => 'APRS-IS सक्षम करें';

  @override
  String get settingsAprsIsPasscode => 'पासकोड';

  @override
  String settingsAprsIsPasscodeFor(String callSign) {
    return '$callSign के लिए पासकोड';
  }

  @override
  String get settingsAprsIsPasscodeHint => 'अपना APRS-IS पासकोड दर्ज करें';

  @override
  String get settingsAprsIsServer => 'सर्वर';

  @override
  String get settingsAprsIsServerRegion => 'सर्वर क्षेत्र';

  @override
  String get settingsAprsIsRegionWorldwide => 'विश्वव्यापी';

  @override
  String get settingsAprsIsRegionNorthAmerica => 'उत्तर अमेरिका';

  @override
  String get settingsAprsIsRegionSouthAmerica => 'दक्षिण अमेरिका';

  @override
  String get settingsAprsIsRegionEurope => 'यूरोप';

  @override
  String get settingsAprsIsRegionAsia => 'एशिया';

  @override
  String get settingsAprsIsRegionOceania => 'ओशिनिया';

  @override
  String get settingsAprsIsRegionCustom => 'कस्टम';

  @override
  String get settingsAprsIsRange => 'रेंज';

  @override
  String get settingsAprsIsRangeOff => 'केवल मुझे संदेश';

  @override
  String settingsAprsIsRangeMiles(int miles) {
    return '$miles मील';
  }

  @override
  String settingsAprsIsRangeKm(int km) {
    return '$km किमी';
  }

  @override
  String get settingsAprsIsCenter => 'केंद्र (अंतिम GPS)';

  @override
  String get settingsAprsIsNoPosition => 'अभी तक कोई GPS स्थिति नहीं';

  @override
  String get settingsAprsIsRangeHelp =>
      'रेडियो या सीरियल GPS से प्राप्त आपकी अंतिम पुष्टि की गई GPS स्थिति के इस रेंज के भीतर APRS ट्रैफ़िक प्राप्त करें।';

  @override
  String get settingsAprsIsGateToRf =>
      'इंटरनेट संदेशों को RF पर गेट करें (IGate)';

  @override
  String get settingsAprsIsGateToRfHelp =>
      'पिछले एक घंटे में स्थानीय रूप से सुने गए स्टेशनों के लिए इंटरनेट से संदेशों को RF पर प्रसारित करें। इसके लिए APRS चैनल वाले रेडियो की आवश्यकता होती है।';

  @override
  String get settingsAprsCloudNotifications =>
      'पुश सूचनाएं (aprs.meshcentral.com)';

  @override
  String get settingsAprsCloudNotificationsHelp =>
      'अपने स्टेशन को संबोधित APRS संदेशों को पुश सूचनाओं के रूप में प्राप्त करने के लिए aprs.meshcentral.com सर्वर पर पंजीकरण करें, तब भी जब ऐप बंद हो। इसके लिए एक वैध पासकोड के साथ APRS-IS सक्षम होना आवश्यक है।';

  @override
  String get settingsAprsFiTitle => 'APRS.fi बैकफ़िल';

  @override
  String get settingsAprsFiIntro =>
      'आपको संबोधित APRS संदेशों को प्राप्त करने के लिए अपनी व्यक्तिगत aprs.fi API कुंजी दर्ज करें, जो इस ऐप के ऑफ़लाइन रहने के दौरान प्राप्त हुए थे। संदेश आपके पास पहले से मौजूद संदेशों के साथ मर्ज कर दिए जाते हैं।';

  @override
  String get settingsAprsFiApiKey => 'aprs.fi API कुंजी';

  @override
  String get settingsAprsFiApiKeyHint => 'अपनी aprs.fi API कुंजी दर्ज करें';

  @override
  String get settingsAprsFiTestNoKey => 'पहले एक API कुंजी दर्ज करें।';

  @override
  String get settingsAprsFiTestNoCallSign => 'पहले अपना कॉल साइन सेट करें।';

  @override
  String get settingsAprsFiTestMessagesTitle => 'APRS.fi परीक्षण संदेश';

  @override
  String settingsAprsFiTestSuccess(int count) {
    return 'सफल, $count संदेश मिले।';
  }

  @override
  String get settingsEditRoute => 'रूट संपादित करें';

  @override
  String get settingsEditRouteProtected =>
      'अंतर्निहित रूट संपादित नहीं किया जा सकता';

  @override
  String get settingsDeleteRoute => 'रूट हटाएँ';

  @override
  String get settingsDeleteRouteProtected =>
      'अंतर्निहित रूट हटाया नहीं जा सकता';

  @override
  String get settingsMoveRouteUp => 'ऊपर ले जाएँ';

  @override
  String get settingsMoveRouteDown => 'नीचे ले जाएँ';

  @override
  String get settingsCommsIntro =>
      'वाक् पहचान और वाक् संश्लेषण सेटिंग्स कॉन्फ़िगर करें।';

  @override
  String get settingsSpeechToText => 'वाक् पहचान';

  @override
  String get settingsSpeechAdvanced => 'उन्नत';

  @override
  String get settingsSpeechToTextInfo =>
      'प्राप्त रेडियो ऑडियो को टेक्स्ट में लिखता है। इस डिवाइस पर पूरी तरह ऑफ़लाइन काम करता है।';

  @override
  String get settingsSpeechFuzzyCallsigns =>
      'अंतिम ट्रांसक्रिप्ट में ज्ञात कॉलसाइन सुझाएँ';

  @override
  String get settingsSpeechFuzzyCallsignsHelp =>
      'संभावित सुनने की गलती तभी सुधारें जब सिर्फ़ एक ज्ञात स्टेशन मेल खाए। मान्य कॉलसाइन नहीं बदलते।';

  @override
  String get settingsSpeechReplacements => 'ट्रांसक्रिप्ट में बदलाव';

  @override
  String get settingsSpeechReplacementsHelp =>
      'हर पंक्ति में एक वाक्यांश और उसका विकल्प लिखें, जैसे: cue ess ell => QSL।';

  @override
  String get settingsSpeechReplacementsInvalid =>
      'हर पंक्ति में अलग, गैर-खाली वाक्यांश लिखें, फिर => और उसका विकल्प दें।';

  @override
  String get settingsSpeechAlerts => 'वाक् अलर्ट';

  @override
  String get settingsSpeechAlertsHelp =>
      'HTCommander बैकग्राउंड में होने पर अंतिम ट्रांसक्रिप्ट में आपका कॉलसाइन या देखा गया शब्द मिलने पर सूचना दें।';

  @override
  String get settingsSpeechAlertTerms => 'देखे जाने वाले कॉलसाइन और कीवर्ड';

  @override
  String get settingsSpeechAlertTermsHelp =>
      'हर पंक्ति में एक कॉलसाइन या कीवर्ड लिखें। आपका कॉन्फ़िगर किया गया कॉलसाइन हमेशा शामिल होगा।';

  @override
  String get settingsSpeechAlertTermsInvalid =>
      'अधिकतम 64 शब्द दर्ज करें; हर शब्द 80 अक्षरों से अधिक न हो।';

  @override
  String get settingsModel => 'मॉडल';

  @override
  String get settingsRecognitionLanguage => 'पहचान भाषा';

  @override
  String get settingsRecognitionLanguageHelp =>
      'भाषा परिवर्तन इंजन के अगली बार शुरू होने पर प्रभावी होते हैं।';

  @override
  String get settingsStatus => 'स्थिति';

  @override
  String settingsModelInstalled(String suffix) {
    return 'मॉडल इंस्टॉल किया गया$suffix';
  }

  @override
  String settingsDownloadingModelPct(String percent) {
    return 'मॉडल डाउनलोड हो रहा है… $percent %';
  }

  @override
  String get settingsDownloadingModel => 'मॉडल डाउनलोड हो रहा है…';

  @override
  String settingsInstallingModelPct(String percent) {
    return 'मॉडल इंस्टॉल हो रहा है… $percent %';
  }

  @override
  String get settingsInstallingModel => 'मॉडल इंस्टॉल हो रहा है…';

  @override
  String get settingsModelInstallError => 'मॉडल इंस्टॉल नहीं किया जा सका।';

  @override
  String settingsModelNotDownloaded(String downloadLabel) {
    return 'मॉडल डाउनलोड नहीं किया गया। $downloadLabel केवल एक बार होता है और इस डिवाइस पर कैश किया जाता है।';
  }

  @override
  String settingsBytesOf(String received, String total) {
    return '$total में से $received';
  }

  @override
  String get settingsRemoveSttModelTitle => 'वाक् पहचान मॉडल हटाएँ?';

  @override
  String settingsRemoveSttModelBody(String name) {
    return 'डिस्क स्थान खाली करने के लिए डाउनलोड किया गया मॉडल \"$name\" हटा दिया जाएगा। अगली बार उपयोग करने पर इसे फिर से डाउनलोड किया जाएगा।';
  }

  @override
  String get settingsTextToSpeech => 'वाक् संश्लेषण';

  @override
  String get settingsTextToSpeechInfo =>
      'संचार टैब से \'आवाज़\' मोड में टेक्स्ट भेजते समय उपयोग किया जाता है।';

  @override
  String get settingsTtsUnavailableTitle => 'वाक् संश्लेषण उपलब्ध नहीं है';

  @override
  String get settingsVoice => 'आवाज़';

  @override
  String get settingsSpeechRate => 'वाक् गति';

  @override
  String get settingsPitch => 'पिच';

  @override
  String get settingsLoadingVoices => 'आवाज़ें लोड हो रही हैं…';

  @override
  String get settingsSystemDefault => 'सिस्टम डिफ़ॉल्ट';

  @override
  String get settingsLangAutoDetect => 'स्वतः पता लगाएँ';

  @override
  String get settingsLangChinese => 'चीनी';

  @override
  String get settingsLangJapanese => 'जापानी';

  @override
  String get settingsLangKorean => 'कोरियाई';

  @override
  String get settingsLangCantonese => 'कैंटोनीज़';

  @override
  String get settingsWinlinkIntro =>
      'रेडियो के माध्यम से ईमेल के लिए Winlink संदेश सेटिंग्स कॉन्फ़िगर करें।';

  @override
  String get settingsWinlinkAccount => 'Winlink खाता';

  @override
  String get settingsAccount => 'खाता';

  @override
  String get settingsWinlinkAccountHelp =>
      'लाइसेंस टैब में आपके कॉल साइन पर आधारित';

  @override
  String get settingsPassword => 'पासवर्ड';

  @override
  String settingsPasswordFor(String account) {
    return '$account के लिए पासवर्ड';
  }

  @override
  String get settingsUseStationIdWinlink =>
      'Winlink के लिए स्टेशन ID का उपयोग करें';

  @override
  String get settingsWinlinkGzipCompression =>
      'संगत स्टेशनों के साथ GZIP संपीड़न का उपयोग करें';

  @override
  String get settingsWinlinkGzipCompressionHelp =>
      'GZIP का उपयोग केवल तभी होता है जब दूसरा स्टेशन भी इसका समर्थन करता है। अन्य सभी स्टेशन मानक Winlink संपीड़न का उपयोग करते रहते हैं।';

  @override
  String get settingsEchoLinkIntro =>
      'इंटरनेट पर अन्य स्टेशनों से बात करने के लिए EchoLink कॉन्फ़िगर करें।';

  @override
  String get settingsEchoLinkAccount => 'EchoLink खाता';

  @override
  String get settingsEchoLinkAccountHelp =>
      'लाइसेंस टैब से आपके कॉल साइन पर आधारित';

  @override
  String get settingsEchoLinkPasswordKeepBlank =>
      'अपना वर्तमान पासवर्ड बनाए रखने के लिए खाली छोड़ें।';

  @override
  String get settingsEchoLinkLocation => 'स्थान';

  @override
  String get settingsEchoLinkLocationHelp =>
      'डायरेक्टरी में अन्य स्टेशनों को दिखाया जाता है, जैसे आपका शहर और राज्य।';

  @override
  String get settingsEchoLinkProxyTitle => 'नेटवर्क कनेक्शन';

  @override
  String get settingsEchoLinkProxyHelp =>
      'उन नेटवर्क से कनेक्ट करने के लिए EchoLink प्रॉक्सी का उपयोग करें जो सीधे EchoLink ट्रैफ़िक को अवरुद्ध करते हैं, जैसे कैरियर-ग्रेड NAT (CGNAT) के पीछे मोबाइल डेटा।';

  @override
  String get settingsEchoLinkProxyEnable =>
      'EchoLink प्रॉक्सी के माध्यम से कनेक्ट करें';

  @override
  String get settingsEchoLinkProxyAuto =>
      'स्वचालित रूप से एक सार्वजनिक प्रॉक्सी चुनें';

  @override
  String get settingsEchoLinkProxyAutoHelp =>
      'आपके लिए एक उपलब्ध सार्वजनिक प्रॉक्सी चुनता है और यदि कोई व्यस्त हो तो दूसरे से पुनः कनेक्ट करता है। नीचे कोई विशिष्ट प्रॉक्सी दर्ज करने के लिए इसे बंद करें।';

  @override
  String get settingsEchoLinkProxyHost => 'प्रॉक्सी होस्ट';

  @override
  String get settingsEchoLinkProxyPort => 'पोर्ट';

  @override
  String get settingsEchoLinkProxyPassword => 'प्रॉक्सी पासवर्ड';

  @override
  String get settingsEchoLinkProxyPasswordHelp =>
      'सार्वजनिक प्रॉक्सी का उपयोग करने के लिए PUBLIC दर्ज करें। उपलब्ध सार्वजनिक प्रॉक्सी के लिए www.echolink.org/proxylist.jsp देखें।';

  @override
  String get settingsEchoLinkNoCallSign =>
      'EchoLink सक्षम करने के लिए लाइसेंस टैब में अपना कॉल साइन दर्ज करें।';

  @override
  String get settingsEchoLinkTestSuccess => 'क्रेडेंशियल मान्य हैं।';

  @override
  String get settingsEchoLinkTestBadPassword => 'गलत पासवर्ड।';

  @override
  String get settingsEchoLinkTestValidation =>
      'आपके कॉल साइन को EchoLink द्वारा सत्यापित किया जा रहा है। इसमें एक दिन तक लग सकता है।';

  @override
  String get settingsEchoLinkTestUnreachable =>
      'EchoLink डायरेक्टरी सर्वर तक नहीं पहुंच सका।';

  @override
  String get settingsEchoLinkTestInconclusive =>
      'क्रेडेंशियल सत्यापित नहीं किए जा सके। सर्वर उत्तर के लिए डिबग लॉग देखें।';

  @override
  String get settingsEchoLinkCreateAccount => 'एक नया EchoLink खाता बनाएँ';

  @override
  String get settingsEchoLinkCreateAccountHelp =>
      'अभी तक कोई EchoLink खाता नहीं है? अपने कॉल साइन को ईमेल पते और एक नए पासवर्ड के साथ पंजीकृत करें।';

  @override
  String get settingsEchoLinkCreateAccountButton => 'खाता बनाएँ';

  @override
  String get settingsEchoLinkCreateAccountTitle => 'EchoLink खाता बनाएँ';

  @override
  String settingsEchoLinkCreateAccountIntro(String callsign) {
    return '$callsign को EchoLink के साथ पंजीकृत करें। आपका खाता बनने के बाद, कनेक्ट करने से पहले आपको लाइसेंस का प्रमाण देकर अपना कॉल साइन सत्यापित करना होगा।';
  }

  @override
  String get settingsEchoLinkEmail => 'ईमेल';

  @override
  String get settingsEchoLinkEmailInvalid => 'एक मान्य ईमेल पता दर्ज करें।';

  @override
  String get settingsEchoLinkNewPassword => 'नया पासवर्ड';

  @override
  String get settingsEchoLinkConfirmPassword => 'पासवर्ड की पुष्टि करें';

  @override
  String get settingsEchoLinkPasswordMismatch => 'पासवर्ड मेल नहीं खाते।';

  @override
  String get settingsEchoLinkCreating => 'खाता बनाया जा रहा है…';

  @override
  String get settingsEchoLinkAccountCreated =>
      'खाता बनाया गया। इसे सक्रिय करने के लिए अपना कॉल साइन सत्यापित करें।';

  @override
  String get settingsEchoLinkAccountAlreadyValid =>
      'यह कॉल साइन पहले से पंजीकृत है और उपयोग के लिए तैयार है।';

  @override
  String get settingsEchoLinkAccountExists =>
      'यह कॉल साइन पहले से एक अलग पासवर्ड के साथ पंजीकृत है। अपना मौजूदा पासवर्ड दर्ज करें, या इसे EchoLink वेबसाइट पर रीसेट करें।';

  @override
  String get settingsEchoLinkValidatePrompt =>
      'आपका खाता बना दिया गया है। अब आपको EchoLink वेबसाइट पर लाइसेंस का प्रमाण देकर अपना कॉल साइन सत्यापित करना होगा। इसे अभी खोलें?';

  @override
  String get settingsEchoLinkValidateNow => 'अभी सत्यापित करें';

  @override
  String get settingsServersIntro => 'स्थानीय सर्वर सेटिंग्स कॉन्फ़िगर करें।';

  @override
  String get settingsLocalServers => 'स्थानीय सर्वर';

  @override
  String get settingsEnableWebServer => 'वेब सर्वर सक्षम करें';

  @override
  String get settingsWebServerPassword => 'वेब एक्सेस पासवर्ड';

  @override
  String get settingsWebServerPasswordHint =>
      'मौजूदा पासवर्ड रखने के लिए खाली छोड़ें';

  @override
  String get settingsWebServerRequireAuth => 'प्रमाणीकरण ज़रूरी करें';

  @override
  String get settingsWebServerNoAuthWarning =>
      'सर्वर तक पहुँच रखने वाला कोई भी व्यक्ति बिना साइन इन किए HTCommander का इस्तेमाल कर सकता है।';

  @override
  String get settingsWebServerPasswordHelp =>
      'रिमोट एक्सेस के लिए HTTPS और कम से कम 12 अक्षरों का पासवर्ड इस्तेमाल करें।';

  @override
  String get settingsWebServerLocalOnly => 'केवल इस PC से उपलब्ध';

  @override
  String get settingsWebServerLocalOnlyHelp =>
      'इस PC पर चल रहे HTTPS गेटवे के साथ इसका उपयोग करें। LAN के अन्य डिवाइस सीधे कनेक्ट नहीं कर पाएँगे; स्थानीय गेटवे अनुरोध आगे भेज सकता है।';

  @override
  String get settingsWebServerPasswordRequired =>
      'प्रमाणीकरण चालू करने के लिए कम से कम 12 अक्षरों का पासवर्ड सेट करें।';

  @override
  String get settingsEnableAgentApi =>
      'परीक्षण एजेंटों को अनुमति दें (ऑटोमेशन API)';

  @override
  String agentControlActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count परीक्षण एजेंट इस स्टेशन को नियंत्रित कर रहे हैं',
      one: 'एक परीक्षण एजेंट इस स्टेशन को नियंत्रित कर रहा है',
    );
    return '$_temp0';
  }

  @override
  String agentControlActiveRadios(int count, String radios) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count परीक्षण एजेंट इस स्टेशन को नियंत्रित कर रहे हैं',
      one: 'एक परीक्षण एजेंट इस स्टेशन को नियंत्रित कर रहा है',
    );
    return '$_temp0 - रेडियो: $radios';
  }

  @override
  String get agentControlStop => 'रोकें और अक्षम करें';

  @override
  String get settingsAgentApiToken => 'टोकन:';

  @override
  String get settingsAgentApiCopyToken => 'टोकन कॉपी करें';

  @override
  String get settingsAgentApiNewToken => 'नया टोकन बनाएँ';

  @override
  String get settingsAgentApiTokenCopied =>
      'एजेंट टोकन क्लिपबोर्ड में कॉपी किया गया';

  @override
  String get settingsAgentApiWarning =>
      'इस टोकन वाले क्लाइंट इस स्टेशन के पैकेट कैप्चर और लॉग पढ़ सकते हैं, रेडियो लॉक कर सकते हैं, BBS चला सकते हैं और XARA कनेक्शन बना सकते हैं, जिनसे प्रसारण होता है। एजेंट के कनेक्ट रहने पर रोकने के बटन वाला बैनर दिखाई देता है। टोकन केवल भरोसेमंद टूल के साथ साझा करें और वेब सर्वर पोर्ट को कभी भी इंटरनेट पर सार्वजनिक न करें।';

  @override
  String get settingsPort => 'पोर्ट:';

  @override
  String get settingsEnableAgwpeServer => 'AGWPE सर्वर सक्षम करें';

  @override
  String get settingsEnableSmtpServer => 'स्थानीय SMTP सर्वर सक्षम करें';

  @override
  String get settingsEnablePop3Server => 'स्थानीय POP3 सर्वर सक्षम करें';

  @override
  String get settingsMailServerPassword => 'मेल ब्रिज पासवर्ड';

  @override
  String get settingsMailServerCopyPassword => 'मेल ब्रिज पासवर्ड कॉपी करें';

  @override
  String get settingsMailServerNewPassword => 'नया मेल ब्रिज पासवर्ड बनाएँ';

  @override
  String get settingsMailServerPasswordCopied =>
      'मेल ब्रिज पासवर्ड कॉपी किया गया';

  @override
  String settingsMailServerNote(String account) {
    return 'केवल डेस्कटॉप। सुरक्षा None रखकर 127.0.0.1 से जुड़ें। ईमेल और उपयोगकर्ता नाम के लिए $account@winlink.org तथा यह ब्रिज पासवर्ड इस्तेमाल करें, Winlink पासवर्ड नहीं। SMTP मेल को Winlink सिंक होने तक कतार में रखता है। POP3 इनबॉक्स दिखाता है; HTCommander में मेल रखने के लिए संदेश सर्वर पर छोड़ें। क्लाइंट से हटाए गए मेल ट्रैश में जाते हैं।';
  }

  @override
  String get settingsMailServerInvalidSettings =>
      'कॉलसाइन, कम से कम 12 प्रिंट करने योग्य ASCII वर्णों का ब्रिज पासवर्ड और 1 से 65535 के बीच पोर्ट सेट करें। सक्षम SMTP और POP3 सर्वर के पोर्ट अलग होने चाहिए।';

  @override
  String get settingsEnableBbsWebServer => 'HTTP BBS सर्वर सक्षम करें';

  @override
  String get settingsBbsWebServerNote =>
      'एक वेब टर्मिनल प्रदान करता है जिससे इस पोर्ट तक पहुँचने वाला कोई भी व्यक्ति मान्य कॉलसाइन दर्ज करके BBS से जुड़ सकता है। किसी पासवर्ड की आवश्यकता नहीं है।';

  @override
  String get settingsHomeAssistant => 'Home Assistant';

  @override
  String get settingsHomeAssistantDescription =>
      'कनेक्टेड रेडियो को MQTT के माध्यम से Home Assistant में उपलब्ध कराएं। BSS पैकेट और वैकल्पिक रूप से कच्चे पैकेट भी प्रकाशित होते हैं।';

  @override
  String get settingsEnableHomeAssistant => 'Home Assistant सक्षम करें';

  @override
  String get settingsHomeAssistantMqttUrl => 'MQTT URL';

  @override
  String get settingsHomeAssistantUsername => 'उपयोगकर्ता नाम';

  @override
  String get settingsHomeAssistantPassword => 'पासवर्ड';

  @override
  String get settingsHomeAssistantPublishPackets =>
      'कॉलसाइन और स्थानों सहित सभी पैकेट डेटा प्रकाशित करें';

  @override
  String get settingsHomeAssistantPublishTrackers =>
      'BSS स्टेशन स्थानों के लिए मैप ट्रैकर बनाएं';

  @override
  String get settingsHomeAssistantTestSuccess =>
      'सफलता: ब्रोकर से कनेक्ट हो गया।';

  @override
  String get settingsMapIntroGps =>
      'GPS और विमान ट्रैकिंग डेटा स्रोत कॉन्फ़िगर करें।';

  @override
  String get settingsMapIntroNoGps =>
      'विमान ट्रैकिंग डेटा स्रोत कॉन्फ़िगर करें।';

  @override
  String get settingsGpsSerialPort => 'GPS सीरियल पोर्ट';

  @override
  String get settingsSerialPort => 'सीरियल पोर्ट';

  @override
  String get settingsBaudRate => 'बॉड दर';

  @override
  String get settingsShareGpsLocation => 'सीरियल GPS स्थान साझा करें';

  @override
  String get settingsShareGpsLocationHelp =>
      'कनेक्टेड रेडियो को सीरियल GPS स्थान भेजता है ताकि वह आपकी वर्तमान स्थिति प्रसारित करे।';

  @override
  String get settingsAirplaneTracking => 'विमान ट्रैकिंग (dump1090)';

  @override
  String get settingsServerUrl => 'सर्वर URL';

  @override
  String get settingsTestConnection => 'कनेक्शन परीक्षण करें';

  @override
  String get settingsTest => 'परीक्षण';

  @override
  String get settingsTestTesting => 'परीक्षण हो रहा है...';

  @override
  String get settingsTestEmptyAddress => 'विफल: सर्वर पता खाली है';

  @override
  String settingsTestFailedHttp(int code) {
    return 'विफल: HTTP $code';
  }

  @override
  String settingsTestSuccess(int count) {
    return 'सफल, $count विमान मिले।';
  }

  @override
  String get settingsTestUnexpectedJson => 'विफल: अप्रत्याशित JSON प्रारूप';

  @override
  String get settingsTestTimedOut => 'विफल: समय समाप्त';

  @override
  String get settingsTestInvalidJson => 'विफल: अमान्य JSON प्रतिक्रिया';

  @override
  String get settingsTestFailed => 'विफल';

  @override
  String get settingsRepeaterBookTokenRequired =>
      'जाँचने के लिए RepeaterBook टोकन दर्ज करें।';

  @override
  String settingsRepeaterBookTokenSuccess(int count) {
    return 'RepeaterBook टोकन काम करता है। $count रिपीटर लौटाए गए।';
  }

  @override
  String settingsRepeaterBookTokenFailure(String details) {
    return 'RepeaterBook जाँच विफल: $details';
  }

  @override
  String get settingsTestConnectionFailedTitle => 'कनेक्शन परीक्षण विफल';

  @override
  String get settingsLimitsIntro =>
      'स्टार्टअप के बीच रखे जाने वाले इतिहास आइटम की संख्या सीमित करें। सब कुछ रखने के लिए \'असीमित\' पर सेट करें।';

  @override
  String get settingsHistoryLimits => 'इतिहास सीमाएँ';

  @override
  String get chatHistory => 'संग्रहीत इतिहास';

  @override
  String get chatShowMore => 'और दिखाएं';

  @override
  String get chatReadMore => 'और पढ़ें';

  @override
  String get settingsUnlimited => 'असीमित';

  @override
  String get settingsLimitAprsMessages => 'APRS संदेश';

  @override
  String get settingsLimitPackets => 'पैकेट';

  @override
  String get settingsLimitSstvImages => 'SSTV छवियाँ';

  @override
  String get settingsLimitCommEvents => 'संचार घटनाएँ';

  @override
  String get settingsLimitAudioRecordings => 'ऑडियो रिकॉर्डिंग';

  @override
  String settingsRecordingStorageUsed(String size) {
    return 'इस्तेमाल किया गया डिस्क स्थान: $size';
  }

  @override
  String get settingsRecordingLimitWarning =>
      'सबसे पुरानी रिकॉर्डिंग हटा दी जाएँगी';

  @override
  String settingsLimitCurrent(int count) {
    return 'वर्तमान: $count';
  }

  @override
  String settingsLimitItemsDeleted(int count) {
    return '$count आइटम हटा दिए जाएँगे';
  }

  @override
  String get settingsDeleteHistoryTitle => 'इतिहास आइटम हटाएँ?';

  @override
  String settingsDeleteHistoryBody(String items) {
    return 'ये सीमाएँ सबसे पुराने को स्थायी रूप से हटा देंगी:\n\n$items\n\nयह क्रिया पूर्ववत नहीं की जा सकती।';
  }

  @override
  String settingsDeleteAprsMessages(int count) {
    return '$count APRS संदेश';
  }

  @override
  String settingsDeletePackets(int count) {
    return '$count पैकेट';
  }

  @override
  String settingsDeleteSstvImages(int count) {
    return '$count SSTV छवियाँ';
  }

  @override
  String settingsDeleteCommEvents(int count) {
    return '$count संचार घटनाएँ';
  }

  @override
  String get settingsAddAprsRoute => 'APRS रूट जोड़ें';

  @override
  String get settingsEditAprsRoute => 'APRS रूट संपादित करें';

  @override
  String get settingsName => 'नाम';

  @override
  String get settingsNameHint => 'उदा. मानक';

  @override
  String get settingsDuplicateRoute => 'उस नाम का एक रूट पहले से मौजूद है।';

  @override
  String get settingsPath => 'पथ';

  @override
  String get commonError => 'त्रुटि';

  @override
  String get commonConnect => 'कनेक्ट करें';

  @override
  String get commonDisconnect => 'डिस्कनेक्ट करें';

  @override
  String get commonRename => 'नाम बदलें';

  @override
  String get commonRemove => 'हटाएँ';

  @override
  String connectScanError(String error) {
    return 'ब्लूटूथ डिवाइस खोजने में विफल: $error';
  }

  @override
  String get connectUnsupportedBluetoothRadio =>
      'चुना गया ब्लूटूथ डिवाइस संगत रेडियो नहीं है। कोई दूसरा डिवाइस चुनें।';

  @override
  String get connectNoRadiosTitle => 'कोई रेडियो नहीं मिला';

  @override
  String get connectNoRadiosBody =>
      'कोई संगत रेडियो डिवाइस नहीं मिला।\n\nसुनिश्चित करें कि आपका रेडियो चालू है और ब्लूटूथ सक्षम है।';

  @override
  String get connectAllConnectedTitle => 'सभी कनेक्ट हैं';

  @override
  String get connectAllConnectedBody =>
      'सभी पहचाने गए रेडियो डिवाइस पहले से कनेक्ट हैं।';

  @override
  String get connectBluetoothOffTitle => 'ब्लूटूथ उपलब्ध नहीं है';

  @override
  String get connectBluetoothOffBody =>
      'ब्लूटूथ उपलब्ध नहीं है या अक्षम है।\n\nकृपया अपने डिवाइस की सेटिंग्स में ब्लूटूथ सक्षम करें और पुनः प्रयास करें।';

  @override
  String get connectBluetoothUnauthorizedBody =>
      'HTCommander ?? ??????? ?? ????? ???? ?? ?????? ???? ???\n\n???????? ?????, HTCommander ????? ?? ??????? ?????? ?? ?????? ???, ??? ???? ?????? ?????';

  @override
  String get radioConnectionTitle => 'रेडियो कनेक्शन';

  @override
  String get radioConnectionEmpty =>
      'कोई संगत रेडियो नहीं मिला।\nसुनिश्चित करें कि आपका रेडियो चालू है और ब्लूटूथ सक्षम है।';

  @override
  String get radioConnectionInternet => 'इंटरनेट';

  @override
  String get radioRenameTitle => 'रेडियो का नाम बदलें';

  @override
  String get radioRenamePrompt => 'इस रेडियो के लिए एक कस्टम नाम दर्ज करें:';

  @override
  String get radioRenameHint => 'डिफ़ॉल्ट नाम उपयोग करने के लिए खाली छोड़ें';

  @override
  String get updateTitle => 'सॉफ़्टवेयर अपडेट';

  @override
  String get updateChecking => 'अपडेट के लिए जाँच रहा है...';

  @override
  String updateVersionAvailable(String version) {
    return 'संस्करण $version उपलब्ध है।';
  }

  @override
  String updateFreshDownload(String version) {
    return 'संस्करण $version के लिए नई डाउनलोड आवश्यक है।';
  }

  @override
  String updateUnsupported(String version) {
    return 'यह संस्करण अब समर्थित नहीं है। $version पर अपडेट करें।';
  }

  @override
  String get updateUpToDate => 'आप नवीनतम संस्करण का उपयोग कर रहे हैं।';

  @override
  String updateCheckFailed(String error) {
    return 'अपडेट की जाँच विफल: $error';
  }

  @override
  String get updateDownloading => 'अपडेट डाउनलोड हो रहा है...';

  @override
  String get updateDownloaded =>
      'अपडेट डाउनलोड किया गया। इंस्टॉल करने के लिए तैयार।';

  @override
  String updateDownloadFailed(String error) {
    return 'डाउनलोड विफल: $error';
  }

  @override
  String updateInstallFailed(String error) {
    return 'इंस्टॉल विफल: $error';
  }

  @override
  String updateDiagnosticsLog(String path) {
    return 'यदि अपडेट पूरा नहीं होता है, तो डायग्नोस्टिक लॉग देखें:\n$path';
  }

  @override
  String get updateInstallRestart => 'इंस्टॉल करें और पुनः आरंभ करें';

  @override
  String get updateCheckAgain => 'फिर से जाँचें';

  @override
  String get regionsTitle => 'क्षेत्रों का नाम बदलें';

  @override
  String regionsMaxChars(int count) {
    return 'क्षेत्र नाम अधिकतम $count अक्षरों तक हो सकते हैं।';
  }

  @override
  String regionLabel(int number) {
    return 'क्षेत्र $number';
  }

  @override
  String get gpsInfoTitle => 'GPS जानकारी';

  @override
  String get gpsSectionConnection => 'कनेक्शन';

  @override
  String get gpsSectionFix => 'GPS फ़िक्स';

  @override
  String get gpsSectionPosition => 'स्थिति';

  @override
  String get gpsSectionMotion => 'गति';

  @override
  String get gpsSectionTime => 'समय';

  @override
  String get gpsPortStatus => 'पोर्ट स्थिति';

  @override
  String get gpsNotConfigured => 'कॉन्फ़िगर नहीं किया गया';

  @override
  String get gpsOpenReceiving => 'खुला — डेटा प्राप्त हो रहा है';

  @override
  String get gpsPermDeniedLinux =>
      'अनुमति अस्वीकृत — अपने उपयोगकर्ता को \'dialout\' समूह में जोड़ें (sudo usermod -aG dialout \$USER), फिर लॉग आउट करें और फिर से लॉग इन करें।';

  @override
  String get gpsPermDenied =>
      'अनुमति अस्वीकृत — एप्लिकेशन इस पोर्ट तक पहुँच नहीं सकता।';

  @override
  String get gpsPortError => 'पोर्ट त्रुटि — सीरियल पोर्ट नहीं खोला जा सका।';

  @override
  String get gpsFix => 'फ़िक्स';

  @override
  String get gpsFixQuality => 'फ़िक्स गुणवत्ता';

  @override
  String get gpsSatellites => 'उपग्रह';

  @override
  String get gpsNoData => 'कोई डेटा नहीं';

  @override
  String get gpsActive => 'सक्रिय';

  @override
  String get gpsNoFix => 'कोई फ़िक्स नहीं';

  @override
  String get gpsQualGps => 'GPS फ़िक्स (1)';

  @override
  String get gpsQualDgps => 'DGPS फ़िक्स (2)';

  @override
  String get gpsQualInvalid => 'अमान्य (0)';

  @override
  String gpsQualUnknown(int quality) {
    return '$quality (अज्ञात)';
  }

  @override
  String get gpsLatitude => 'अक्षांश';

  @override
  String get gpsLatitudeDms => 'अक्षांश (DMS)';

  @override
  String get gpsLongitude => 'देशांतर';

  @override
  String get gpsLongitudeDms => 'देशांतर (DMS)';

  @override
  String get gpsAltitude => 'ऊँचाई';

  @override
  String get gpsSpeed => 'गति';

  @override
  String get gpsHeading => 'दिशा';

  @override
  String get gpsTimeUtc => 'GPS समय (UTC)';

  @override
  String get gpsDate => 'GPS तिथि';

  @override
  String get gpsLastUpdate => 'अंतिम अपडेट';

  @override
  String get trustedDevicesTitle => 'विश्वसनीय डिवाइस';

  @override
  String get trustedRemoveTitle => 'विश्वसनीय डिवाइस हटाएँ';

  @override
  String trustedRemoveMessage(String name) {
    return 'रेडियो की विश्वसनीय डिवाइस सूची से \"$name\" हटाएँ?';
  }

  @override
  String get trustedNoDevices => 'कोई विश्वसनीय डिवाइस नहीं मिला।';

  @override
  String get pfConfigTitle => 'बटन कॉन्फ़िगर करें';

  @override
  String get pfSaveToRadio => 'रेडियो में सहेजें';

  @override
  String get pfNoRadio => 'कोई रेडियो कनेक्ट नहीं है।';

  @override
  String get pfNoButtons =>
      'यह रेडियो किसी प्रोग्राम करने योग्य बटन की रिपोर्ट नहीं करता।';

  @override
  String get pfIntro =>
      'प्रत्येक प्रोग्राम करने योग्य बटन के लिए प्रत्येक प्रेस प्रकार की क्रिया चुनें। सहेजने पर परिवर्तन रेडियो में लिखे जाते हैं।';

  @override
  String pfButtonLabel(int number) {
    return 'बटन $number';
  }

  @override
  String get pfActionShort => 'छोटा प्रेस';

  @override
  String get pfActionLong => 'लंबा प्रेस';

  @override
  String get pfActionVeryLong => 'बहुत लंबा प्रेस';

  @override
  String get pfActionVeryVeryLong => 'बहुत बहुत लंबा प्रेस';

  @override
  String get pfActionDouble => 'डबल प्रेस';

  @override
  String get pfActionTriple => 'ट्रिपल प्रेस';

  @override
  String get pfActionRepeat => 'दोहराएँ';

  @override
  String get pfActionPressDown => 'दबाकर रखना';

  @override
  String get pfActionRelease => 'छोड़ना';

  @override
  String get pfActionLongRelease => 'लंबा छोड़ना';

  @override
  String get pfActionVeryLongRelease => 'बहुत लंबा छोड़ना';

  @override
  String get pfActionVeryVeryLongRelease => 'बहुत बहुत लंबा छोड़ना';

  @override
  String pfActionUnknown(int action) {
    return 'क्रिया $action';
  }

  @override
  String get pfEffectDisabled => 'अक्षम';

  @override
  String get pfEffectAlarm => 'अलार्म';

  @override
  String get pfEffectAlarmAndMute => 'अलार्म और म्यूट';

  @override
  String get pfEffectToggleOffline => 'ऑफ़लाइन टॉगल करें';

  @override
  String get pfEffectToggleRadioTx => 'रेडियो ट्रांसमिट टॉगल करें';

  @override
  String get pfEffectToggleTxPower => 'ट्रांसमिट पावर टॉगल करें';

  @override
  String get pfEffectToggleFm => 'FM रेडियो टॉगल करें';

  @override
  String get pfEffectPrevChannel => 'पिछला चैनल';

  @override
  String get pfEffectNextChannel => 'अगला चैनल';

  @override
  String get pfEffectTCall => 'T टोन (1750 Hz)';

  @override
  String get pfEffectPrevRegion => 'पिछला क्षेत्र';

  @override
  String get pfEffectNextRegion => 'अगला क्षेत्र';

  @override
  String get pfEffectToggleChScan => 'चैनल स्कैन टॉगल करें';

  @override
  String get pfEffectMainPtt => 'मुख्य PTT';

  @override
  String get pfEffectSubPtt => 'सब PTT';

  @override
  String get pfEffectToggleMonitor => 'मॉनिटर टॉगल करें';

  @override
  String get pfEffectBtPairing => 'ब्लूटूथ पेयरिंग';

  @override
  String get pfEffectToggleDoubleCh => 'डुअल चैनल टॉगल करें';

  @override
  String get pfEffectToggleAbCh => 'A/B चैनल टॉगल करें';

  @override
  String get pfEffectSendLocation => 'स्थान भेजें';

  @override
  String get pfEffectOneClickLink => 'वन-क्लिक लिंक';

  @override
  String get pfEffectVolDown => 'वॉल्यूम कम करें';

  @override
  String get pfEffectVolUp => 'वॉल्यूम बढ़ाएँ';

  @override
  String get pfEffectToggleMute => 'म्यूट टॉगल करें';

  @override
  String pfEffectUnknown(int effect) {
    return 'अज्ञात ($effect)';
  }

  @override
  String get importChannelsTitle => 'चैनल आयात करें';

  @override
  String importChannelsTitleWith(String name) {
    return 'चैनल आयात करें — $name';
  }

  @override
  String get importIntro =>
      'बाईं ओर से किसी चैनल को रेडियो के स्लॉट पर खींचें, या एक चैनल और एक स्लॉट चुनें और फिर तीर पर टैप करें। विवरण के लिए जानकारी आइकन पर टैप करें। चैनल केवल तभी रेडियो में लिखे जाते हैं जब आप ठीक है पर टैप करते हैं।';

  @override
  String importOkCount(int count) {
    return 'ठीक है ($count)';
  }

  @override
  String importImportedHeader(int count) {
    return 'आयातित ($count)';
  }

  @override
  String get importNoChannels => 'कोई आयातित चैनल नहीं।';

  @override
  String importRadioChannelsHeader(int count) {
    return 'रेडियो चैनल ($count)';
  }

  @override
  String get importNoRadioChannels => 'कोई रेडियो चैनल नहीं।';

  @override
  String get importMoveTooltip => 'चयनित चैनल को चयनित स्लॉट में ले जाएँ';

  @override
  String get importCopyAllTooltip =>
      'सभी आयातित चैनलों को रेडियो स्लॉट में 1:1 कॉपी करें';

  @override
  String importChannelShort(int number) {
    return 'चैनल $number';
  }

  @override
  String get importClearTooltip => 'लंबित असाइनमेंट साफ़ करें';

  @override
  String get importChannelDetails => 'चैनल विवरण';

  @override
  String get riTitle => 'रेडियो जानकारी';

  @override
  String get riNoRadioConnected => 'कोई रेडियो कनेक्ट नहीं है';

  @override
  String get riConnectPrompt =>
      'इसकी जानकारी देखने के लिए एक रेडियो कनेक्ट करें।';

  @override
  String riRadioFallback(int id) {
    return 'रेडियो $id';
  }

  @override
  String get riSectionRadio => 'रेडियो';

  @override
  String get riSectionDeviceInfo => 'डिवाइस जानकारी';

  @override
  String get riSectionDeviceStatus => 'डिवाइस स्थिति';

  @override
  String get riSectionDeviceSettings => 'डिवाइस सेटिंग्स';

  @override
  String get riSectionBss => 'BSS सेटिंग्स';

  @override
  String get riSectionPosition => 'स्थिति';

  @override
  String get riSectionFreqRanges => 'आवृत्ति रेंज';

  @override
  String get riName => 'नाम';

  @override
  String get riStatus => 'स्थिति';

  @override
  String get riSettingsLabel => 'सेटिंग्स';

  @override
  String get riNoData => 'कोई डेटा नहीं';

  @override
  String get riNoGpsData => 'कोई GPS डेटा नहीं';

  @override
  String get riNoGpsLock => 'कोई GPS फ़िक्स नहीं';

  @override
  String get riGpsLocked => 'GPS फ़िक्स प्राप्त हुआ';

  @override
  String get riTrue => 'हाँ';

  @override
  String get riFalse => 'नहीं';

  @override
  String get riPresent => 'मौजूद';

  @override
  String get riNotPresent => 'अनुपस्थित';

  @override
  String get riSupported => 'समर्थित';

  @override
  String get riNotSupported => 'असमर्थित';

  @override
  String get riCurrent => 'वर्तमान';

  @override
  String get riOff => 'बंद';

  @override
  String riChannelValue(int number) {
    return 'चैनल $number';
  }

  @override
  String riSeconds(int count) {
    return '$count सेकंड';
  }

  @override
  String riMeters(String value) {
    return '$value मीटर';
  }

  @override
  String riDegrees(String value) {
    return '$value डिग्री';
  }

  @override
  String get riProductId => 'उत्पाद ID';

  @override
  String get riVendorId => 'विक्रेता ID';

  @override
  String get riDmrSupport => 'DMR समर्थन';

  @override
  String get riGmrsSupport => 'GMRS समर्थन';

  @override
  String get riHardwareSpeaker => 'हार्डवेयर स्पीकर';

  @override
  String get riHardwareVersion => 'हार्डवेयर संस्करण';

  @override
  String get riSoftwareVersion => 'सॉफ़्टवेयर संस्करण';

  @override
  String get riRegionCount => 'क्षेत्रों की संख्या';

  @override
  String get riMediumPower => 'मध्यम पावर';

  @override
  String get riChannelCount => 'चैनलों की संख्या';

  @override
  String get riNoaa => 'NOAA';

  @override
  String get riWeather => 'मौसम';

  @override
  String riWeatherChannel(int number) {
    return 'मौसम $number';
  }

  @override
  String get riBroadcastFm => 'एफएम रेडियो';

  @override
  String get riRadioLabel => 'रेडियो';

  @override
  String get riVfo => 'VFO';

  @override
  String get riFreqRangeCount => 'आवृत्ति रेंज की संख्या';

  @override
  String get riPowerOn => 'चालू';

  @override
  String get riInTx => 'ट्रांसमिट में';

  @override
  String get riInRx => 'रिसीव में';

  @override
  String get riDoubleChannelLabel => 'डुअल चैनल';

  @override
  String get riScanning => 'स्कैन हो रहा है';

  @override
  String get riCurrentChannelId => 'वर्तमान चैनल ID';

  @override
  String get riGpsLockedLabel => 'GPS लॉक';

  @override
  String get riHfpConnected => 'HFP कनेक्ट किया गया';

  @override
  String get riAocConnected => 'AOC कनेक्ट किया गया';

  @override
  String get riRssi => 'RSSI';

  @override
  String get riCurrentRegion => 'वर्तमान क्षेत्र';

  @override
  String get riAccuracy => 'सटीकता';

  @override
  String get riReceivedTime => 'प्राप्ति समय';

  @override
  String get riGpsTimeLocal => 'GPS स्थानीय समय';

  @override
  String get riGpsTimeUtcLabel => 'GPS UTC समय';

  @override
  String get tabDetach => 'अलग करें...';

  @override
  String get tabShow => 'टैब दिखाएँ';

  @override
  String get tabCustomize => 'मनमुताबिक बनाएँ...';

  @override
  String get menuCustomizeTabs => 'टैब मनमुताबिक बनाएँ...';

  @override
  String get commonSave => 'सहेजें';

  @override
  String get radioReorder => 'क्रम बदलें...';

  @override
  String get radioReorderTitle => 'चैनलों का क्रम बदलें';

  @override
  String get radioReorderHint =>
      'चैनलों का क्रम बदलने के लिए हैंडल खींचें या तीरों का उपयोग करें।';

  @override
  String get radioReorderChanged =>
      'चैनलों की सूची बदल गई है। फिर से कोशिश करने के लिए इस डायलॉग को दोबारा खोलें।';

  @override
  String get tabCustomizeTitle => 'टैब मनमुताबिक बनाएँ';

  @override
  String get tabCustomizeHint =>
      'टैब दिखाने के लिए उन पर निशान लगाएँ और क्रम बदलने के लिए हैंडल खींचें। कुछ टैब तभी दिखते हैं जब उनकी सुविधा या लेआउट उपलब्ध हो।';

  @override
  String get tabCustomizeKeepOne => 'कम से कम एक उपलब्ध टैब दिखाई देना चाहिए।';

  @override
  String get tabRestoreDefaults => 'डिफ़ॉल्ट बहाल करें';

  @override
  String get tabClear => 'साफ़ करें';

  @override
  String get tabSaveToFile => 'फ़ाइल में सहेजें...';

  @override
  String get commonNoRadioConnected => 'कोई रेडियो कनेक्ट नहीं है।';

  @override
  String errorOpeningFileDialog(String error) {
    return 'फ़ाइल डायलॉग खोलने में त्रुटि: $error';
  }

  @override
  String errorSavingFile(String error) {
    return 'फ़ाइल सहेजने में त्रुटि: $error';
  }

  @override
  String get debugSaveTitle => 'डिबग लॉग सहेजें';

  @override
  String debugLogSavedTo(String path) {
    return 'डिबग लॉग $path में सहेजा गया';
  }

  @override
  String get debugShowBluetoothFrames => 'ब्लूटूथ फ़्रेम दिखाएँ';

  @override
  String get debugLoopbackMode => 'लूपबैक मोड';

  @override
  String get debugQueryDeviceNames => 'डिवाइस नाम पूछें';

  @override
  String get debugRawCommand => 'रॉ कमांड...';

  @override
  String get debugAutoScroll => 'स्वतः स्क्रॉल';

  @override
  String get debugFirmwareUpdate => 'फ़र्मवेयर अपडेट...';

  @override
  String get debugShowBuiltInMenus => 'अंतर्निहित मेनू दिखाएँ';

  @override
  String get packetsCopyHex => 'HEX पैकेट कॉपी करें';

  @override
  String get packetsHexCopied => 'HEX पैकेट क्लिपबोर्ड में कॉपी किया गया';

  @override
  String get packetsCopyPackets => 'पैकेट कॉपी करें';

  @override
  String packetsCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पैकेट क्लिपबोर्ड में कॉपी किए गए',
      one: '1 पैकेट क्लिपबोर्ड में कॉपी किया गया',
    );
    return '$_temp0';
  }

  @override
  String get packetsSaveTitle => 'पैकेट कैप्चर सहेजें';

  @override
  String get packetsSaved => 'पैकेट कैप्चर सहेजा गया';

  @override
  String packetsSavedTo(String path) {
    return 'पैकेट कैप्चर $path में सहेजा गया';
  }

  @override
  String get packetsShowDecode => 'पैकेट डिकोड दिखाएँ';

  @override
  String get packetsEmpty => 'कोई पैकेट कैप्चर नहीं किया गया';

  @override
  String get packetsColTime => 'समय';

  @override
  String get packetsColChannel => 'चैनल';

  @override
  String get packetsColRadio => 'रेडियो';

  @override
  String get packetsColData => 'डेटा';

  @override
  String get commonAdd => 'जोड़ें';

  @override
  String get commonEdit => 'संपादित करें';

  @override
  String get commonEditEllipsis => 'संपादित करें...';

  @override
  String get commonAddEllipsis => 'जोड़ें...';

  @override
  String get commonExportEllipsis => 'निर्यात करें...';

  @override
  String get commonImportEllipsis => 'आयात करें...';

  @override
  String get contactsTypeGeneric => 'सामान्य स्टेशन';

  @override
  String get contactsTypeAprs => 'APRS स्टेशन';

  @override
  String get contactsTypeTerminal => 'टर्मिनल स्टेशन';

  @override
  String get contactsTypeBbs => 'BBS स्टेशन';

  @override
  String get contactsTypeWinlink => 'Winlink स्टेशन';

  @override
  String get contactsTypeTorrent => 'टोरेंट स्टेशन';

  @override
  String get contactsTypeAgwpe => 'AGWPE स्टेशन';

  @override
  String get contactsTypeSms => 'SMS / फ़ोन संपर्क';

  @override
  String get contactsTypeEmail => 'ईमेल संपर्क';

  @override
  String get contactsTypeMeshCore => 'MeshCore उपयोगकर्ता';

  @override
  String get contactsExists =>
      'इस कॉल साइन और प्रकार वाला स्टेशन पहले से मौजूद है';

  @override
  String get contactsRemovePrompt => 'चयनित स्टेशन हटाएँ?';

  @override
  String get contactsNoExport => 'निर्यात करने के लिए कोई स्टेशन नहीं';

  @override
  String get contactsExportTitle => 'स्टेशन निर्यात करें';

  @override
  String get contactsImportTitle => 'स्टेशन आयात करें';

  @override
  String contactsExported(int count) {
    return '$count स्टेशन निर्यात किए गए';
  }

  @override
  String contactsImported(int count) {
    return '$count स्टेशन आयात किए गए';
  }

  @override
  String get contactsUnableOpen => 'पता पुस्तिका नहीं खोली जा सकी';

  @override
  String get contactsInvalid => 'अमान्य पता पुस्तिका';

  @override
  String get contactsColCallsign => 'कॉल साइन';

  @override
  String get contactsColId => 'आईडी';

  @override
  String get contactsColName => 'नाम';

  @override
  String get contactsColDescription => 'विवरण';

  @override
  String terminalHeaderWith(String callsign) {
    return 'टर्मिनल - $callsign';
  }

  @override
  String get terminalNoRadio => 'कनेक्शन के लिए कोई रेडियो उपलब्ध नहीं है।';

  @override
  String get terminalShowCallsign => 'कॉल साइन दिखाएँ';

  @override
  String get terminalWordWrap => 'शब्द रैप';

  @override
  String get terminalWaitForConnection => 'कनेक्शन की प्रतीक्षा करें...';

  @override
  String get terminalConnectLocalBbs => 'स्थानीय BBS से कनेक्ट करें';

  @override
  String get terminalWaitingForConnection =>
      'कनेक्शन की प्रतीक्षा हो रही है...';

  @override
  String terminalConnectedFrom(String callsign) {
    return '$callsign से कनेक्ट किया गया';
  }

  @override
  String get terminalSend => 'भेजें';

  @override
  String terminalConnectedTo(String callsign) {
    return '$callsign से कनेक्ट किया गया';
  }

  @override
  String terminalConnectingTo(String callsign) {
    return '$callsign से कनेक्ट हो रहा है...';
  }

  @override
  String get terminalInvalidCallsignDest => 'अमान्य कॉल साइन/गंतव्य';

  @override
  String get terminalInvalidCallsign => 'अमान्य कॉल साइन';

  @override
  String get terminalNotConnected => 'कनेक्ट नहीं है';

  @override
  String get terminalBusy => 'टर्मिनल पहले से उपयोग में है';

  @override
  String get terminalXaraRequiresAudio =>
      'XARA का उपयोग करने के लिए रेडियो ऑडियो सक्षम करें। XARA वेब या iOS पर उपलब्ध नहीं है।';

  @override
  String get terminalXaraNoAnswer =>
      'XARA कनेक्शन विफल हुआ या समय सीमा समाप्त हो गई।';

  @override
  String get terminalXaraLockTimeout =>
      'रेडियो को लॉक करके टर्मिनल चैनल पर ट्यून नहीं किया जा सका।';

  @override
  String get terminalXaraDisconnectTimeout =>
      'XARA को डिस्कनेक्ट करने की समय सीमा समाप्त हो गई; लिंक समाप्त कर दिया गया।';

  @override
  String get terminalXaraPathInvalid =>
      'अधिकतम दो मान्य डिजिपीटर कॉलसाइन दर्ज करें, जिन्हें अल्पविराम से अलग करें।';

  @override
  String terminalError(String error) {
    return 'त्रुटि: $error';
  }

  @override
  String get terminalBrotli => 'Brotli संपीड़ित पैकेट प्राप्त हुआ (असमर्थित)';

  @override
  String get terminalSendFile => 'फ़ाइल भेजें...';

  @override
  String get terminalSaveFileTitle => 'प्राप्त फ़ाइल सहेजें';

  @override
  String get terminalCancelTransfer => 'स्थानांतरण रद्द करें';

  @override
  String get terminalTransferInProgress =>
      'एक फ़ाइल स्थानांतरण पहले से ही जारी है';

  @override
  String terminalSendingFile(String filename) {
    return '$filename भेजा जा रहा है...';
  }

  @override
  String terminalReceivingFile(String filename) {
    return '$filename प्राप्त हो रहा है...';
  }

  @override
  String terminalFileSent(String filename) {
    return 'फ़ाइल भेजी गई: $filename';
  }

  @override
  String terminalFileReceived(String filename, int bytes) {
    return 'फ़ाइल प्राप्त हुई: $filename ($bytes बाइट्स)';
  }

  @override
  String terminalFileTransferError(String message) {
    return 'फ़ाइल स्थानांतरण त्रुटि: $message';
  }

  @override
  String get audioSectionDevices => 'डिवाइस';

  @override
  String get audioRefreshDevices => 'डिवाइस सूची रीफ़्रेश करें';

  @override
  String get audioOutput => 'आउटपुट';

  @override
  String get audioInput => 'इनपुट';

  @override
  String get audioVolume => 'वॉल्यूम';

  @override
  String get audioSquelch => 'स्क्वेल्च';

  @override
  String get audioSectionComputer => 'एप्लिकेशन';

  @override
  String get audioApplication => 'वॉल्यूम';

  @override
  String get audioMaster => 'मास्टर';

  @override
  String get audioMicGain => 'माइक गेन';

  @override
  String get audioMicNotAvailable =>
      'इस प्लेटफ़ॉर्म पर माइक्रोफ़ोन कैप्चर उपलब्ध नहीं है।';

  @override
  String get audioMicNotSupported => 'यहाँ माइक्रोफ़ोन कैप्चर समर्थित नहीं है।';

  @override
  String get audioSpectRadio => 'रेडियो स्पेक्ट्रोग्राफ';

  @override
  String get audioSpectMic => 'माइक्रोफ़ोन स्पेक्ट्रोग्राफ';

  @override
  String get audioSpectNone => 'स्पेक्ट्रोग्राफ';

  @override
  String get audioSpectMenuNone => 'कोई स्पेक्ट्रोग्राफ नहीं';

  @override
  String audioSignalQuality(String protocol) {
    return '$protocol रिसीव गुणवत्ता';
  }

  @override
  String audioSignalAnalysis(String protocol) {
    return '$protocol सिग्नल विश्लेषण';
  }

  @override
  String get audioDefault => 'डिफ़ॉल्ट';

  @override
  String get audioMute => 'म्यूट';

  @override
  String get audioUnmute => 'अनम्यूट';

  @override
  String get audioEnable => 'सक्षम करें';

  @override
  String get audioDisable => 'अक्षम करें';

  @override
  String get audioNa => 'लागू नहीं';

  @override
  String get bbsCustomize => 'अनुकूलित करें...';

  @override
  String get bbsCustomizeTitle => 'BBS अनुकूलित करें';

  @override
  String get bbsCustomizeGeneral => 'सामान्य';

  @override
  String get bbsCustomizeGames => 'खेल';

  @override
  String get bbsCustomizeAprs => 'APRS';

  @override
  String get bbsWelcomeMessage => 'स्वागत संदेश';

  @override
  String get bbsWelcomeMessageHelp =>
      'BBS मुख्य मेनू के शीर्ष पर दिखाया जाता है।';

  @override
  String get bbsAnnouncement => 'घोषणा';

  @override
  String get bbsAnnouncementEnable => 'घोषणा सक्षम करें';

  @override
  String get bbsAnnouncementText => 'घोषणा का पाठ';

  @override
  String get bbsAnnouncementHelp =>
      'BBS मेनू में एक [N]ews विकल्प जोड़ता है जो यह पाठ दिखाता है। कनेक्ट होने पर स्टेशनों को इसकी सूचना दी जाती है।';

  @override
  String get bbsCallsignLookup => 'कॉलसाइन खोज';

  @override
  String get bbsCallsignLookupEnable => 'कॉलसाइन खोज सक्षम करें';

  @override
  String get bbsCallsignLookupHelp =>
      'डेटाबेस इंस्टॉल होने पर स्टेशन C <कॉलसाइन> से ऑफ़लाइन कॉलसाइन डेटाबेस में लाइसेंस विवरण देख सकते हैं।';

  @override
  String get bbsUploads => 'अपलोड';

  @override
  String get bbsMaxUploadSize => 'अधिकतम अपलोड आकार (KB)';

  @override
  String bbsMaxUploadSizeInvalid(int max) {
    return '1 और $max KB के बीच का आकार दर्ज करें';
  }

  @override
  String get bbsUploadsHelp =>
      'स्टेशन AX.25 कनेक्शन पर YAPP से या वेब BBS से फ़ाइलें अपलोड करते हैं।';

  @override
  String get bbsDownloads => 'डाउनलोड';

  @override
  String get bbsDownloadsHelp =>
      'BBS फ़ाइल क्षेत्र की हर फ़ाइल डाउनलोड के लिए उपलब्ध है। क्या उपलब्ध हो, यह चुनने के लिए फ़ाइलें जोड़ें या हटाएँ।';

  @override
  String get bbsManageFiles => 'फ़ाइलें प्रबंधित करें...';

  @override
  String get bbsGamesEnable => 'खेल सक्षम करें';

  @override
  String get bbsGamesHelp =>
      'स्टेशन G से खेलों की सूची देखते हैं, G <संख्या> से खेल शुरू करते हैं और QUIT से बाहर निकलते हैं।';

  @override
  String get bbsGameGuess => 'संख्या अनुमान';

  @override
  String get bbsGameHangman => 'हैंगमैन';

  @override
  String get bbsGameMorse => 'मोर्स क्विज़';

  @override
  String get bbsGameTtt => 'टिक-टैक-टो';

  @override
  String get bbsAprsMessagesEnable => 'APRS संदेश सक्षम करें';

  @override
  String get bbsAprsMessagesHelp =>
      'स्टेशन A से सुने गए APRS संदेशों की सूची और AM से उन्हें भेजे गए संदेश देख सकते हैं।';

  @override
  String get bbsAprsLookupEnable => 'APRS स्टेशन खोज सक्षम करें';

  @override
  String get bbsAprsLookupHelp =>
      'स्टेशन AP <कॉलसाइन> से किसी APRS स्टेशन से अंतिम बार प्राप्त स्थिति, टिप्पणी और मौसम देख सकते हैं।';

  @override
  String get bbsAprsHeardEnable => 'सुने गए APRS स्टेशनों की सूची सक्षम करें';

  @override
  String get bbsAprsHeardHelp =>
      'स्टेशन AH से हाल ही में सुने गए APRS स्टेशनों की सूची देख सकते हैं।';

  @override
  String get bbsCustomizeWinlink => 'Winlink';

  @override
  String get bbsWinlinkGateway => 'Winlink गेटवे';

  @override
  String get bbsWinlinkGatewayEnable => 'Winlink गेटवे के रूप में कार्य करें';

  @override
  String get bbsWinlinkGatewayHelp =>
      'जुड़ने वाले Winlink स्टेशन अपने कॉलसाइन से इंटरनेट के माध्यम से Winlink CMS तक रिले किए जाते हैं। बंद होने पर, या CMS उपलब्ध न होने पर, मेल इस स्टेशन के स्थानीय मेलबॉक्स से बदली जाती है।';

  @override
  String get bbsCustomizeAccess => 'पहुँच';

  @override
  String get bbsAccessMode => 'स्टेशन पहुँच';

  @override
  String get bbsAccessOpen =>
      'अस्वीकृत सूची वालों को छोड़कर सभी स्टेशनों के लिए खुला';

  @override
  String get bbsAccessAllowListOnly => 'केवल अनुमति सूची के स्टेशन';

  @override
  String get bbsAccessHelp =>
      'SSID के बिना कॉलसाइन (N0CALL) उसके सभी SSID से मेल खाता है; SSID के साथ (N0CALL-7) केवल उसी से। रेडियो और वेब BBS कनेक्शन पर लागू। वेब कॉलसाइन सत्यापित नहीं होते।';

  @override
  String get bbsAllowList => 'अनुमति सूची';

  @override
  String get bbsDenyList => 'अस्वीकृत सूची';

  @override
  String get bbsAccessCallsign => 'कॉलसाइन';

  @override
  String get bbsAccessAdd => 'जोड़ें';

  @override
  String get bbsAccessRemove => 'हटाएँ';

  @override
  String get bbsAccessEmpty => 'कोई स्टेशन नहीं';

  @override
  String get bbsAccessInvalidCallsign => 'मान्य कॉलसाइन दर्ज करें';

  @override
  String get bbsHeaderActive => 'BBS - सक्रिय';

  @override
  String get bbsActivate => 'सक्रिय करें';

  @override
  String get bbsDeactivate => 'निष्क्रिय करें';

  @override
  String get bbsViewTraffic => 'ट्रैफ़िक देखें';

  @override
  String get bbsClearTraffic => 'ट्रैफ़िक साफ़ करें';

  @override
  String get bbsClearStats => 'आँकड़े साफ़ करें';

  @override
  String get bbsColCallSign => 'कॉल साइन';

  @override
  String get bbsColLastSeen => 'अंतिम बार देखा गया';

  @override
  String get bbsColStats => 'आँकड़े';

  @override
  String get bbsTraffic => 'ट्रैफ़िक';

  @override
  String get bbsJustNow => 'अभी-अभी';

  @override
  String get bbsFiles => 'फ़ाइलें';

  @override
  String get bbsFilesTitle => 'BBS फ़ाइलें';

  @override
  String get bbsFilesAdd => 'फ़ाइलें जोड़ें...';

  @override
  String get bbsFilesOpenFolder => 'फ़ोल्डर खोलें';

  @override
  String get bbsFilesEmpty =>
      'अभी कोई फ़ाइल नहीं है। यहाँ फ़ाइलें जोड़ें, उन्हें फ़ोल्डर में कॉपी करें, या स्टेशनों को उन्हें अपलोड करने दें।';

  @override
  String get bbsFilesAllowUploads =>
      'स्टेशनों को BBS पर फ़ाइलें अपलोड करने दें';

  @override
  String get bbsFilesColName => 'नाम';

  @override
  String get bbsFilesColSize => 'आकार';

  @override
  String get bbsFilesColUploader => 'अपलोडकर्ता';

  @override
  String get bbsFilesColDate => 'दिनांक';

  @override
  String get bbsFilesSysop => 'सिसॉप';

  @override
  String bbsFilesDeleteConfirm(String name) {
    return '$name हटाएँ?';
  }

  @override
  String bbsFilesAddFailed(String name) {
    return '$name नहीं जोड़ी जा सकी।';
  }

  @override
  String get bbsAllSessions => 'सभी सत्र';

  @override
  String bbsAllSessionsCount(int count) {
    return 'सभी सत्र ($count सक्रिय)';
  }

  @override
  String get bbsSessionEnded => 'समाप्त';

  @override
  String get bbsNoActiveSessions => 'कोई सक्रिय सत्र नहीं';

  @override
  String get bbsSessionPickerTooltip => 'अनुसरण करने के लिए सत्र चुनें';

  @override
  String get bbsShowSessionTraffic => 'सत्र ट्रैफ़िक दिखाएँ';

  @override
  String bbsMinAgo(int n) {
    return '$n मिनट पहले';
  }

  @override
  String bbsHoursAgo(int n) {
    return '$n घंटे पहले';
  }

  @override
  String bbsDaysAgo(int n) {
    return '$n दिन पहले';
  }

  @override
  String get commonDelete => 'हटाएँ';

  @override
  String get torrentAddFile => 'फ़ाइल जोड़ें';

  @override
  String get torrentShowDetails => 'विवरण दिखाएँ';

  @override
  String get torrentFileSaved => 'फ़ाइल सहेजी गई।';

  @override
  String get torrentFileDataUnavailable =>
      'सहेजने में त्रुटि: फ़ाइल डेटा उपलब्ध नहीं है';

  @override
  String get torrentUnknownError => 'अज्ञात त्रुटि';

  @override
  String get torrentSaveTitle => 'टोरेंट फ़ाइल सहेजें';

  @override
  String get torrentNoRadios =>
      'कोई रेडियो कनेक्ट नहीं है। पहले एक रेडियो कनेक्ट करें।';

  @override
  String get torrentMultiRadio =>
      'मल्टी-रेडियो टोरेंट मोड अभी समर्थित नहीं है।';

  @override
  String get torrentDropSingle => 'कृपया केवल एक फ़ाइल ड्रॉप करें।';

  @override
  String get torrentDeletePrompt => 'चयनित टोरेंट फ़ाइल हटाएँ?';

  @override
  String get torrentPause => 'रोकें';

  @override
  String get torrentShare => 'साझा करें';

  @override
  String get torrentRequest => 'अनुरोध करें';

  @override
  String get torrentSaveAs => 'इस रूप में सहेजें...';

  @override
  String get torrentDropToShare => 'साझा करने के लिए एक फ़ाइल ड्रॉप करें';

  @override
  String get torrentNoFiles =>
      'कोई टोरेंट फ़ाइल नहीं। साझा करने के लिए एक फ़ाइल जोड़ें या ड्रॉप करें।';

  @override
  String get torrentUnknownSource => 'अज्ञात';

  @override
  String get torrentColFile => 'फ़ाइल';

  @override
  String get torrentColMode => 'मोड';

  @override
  String get torrentDetailFileName => 'फ़ाइल नाम';

  @override
  String get torrentDetailSource => 'स्रोत';

  @override
  String get torrentDetailFileSize => 'फ़ाइल आकार';

  @override
  String torrentBytes(int count) {
    return '$count बाइट्स';
  }

  @override
  String get torrentDetailCompression => 'संपीड़न';

  @override
  String get torrentDetailBlocks => 'ब्लॉक';

  @override
  String get torrentDetailsTitle => 'टोरेंट विवरण';

  @override
  String get torrentSelectPrompt => 'विवरण देखने के लिए एक टोरेंट चुनें';

  @override
  String get torrentModePaused => 'रोका गया';

  @override
  String get torrentModeSharing => 'साझा हो रहा है';

  @override
  String get torrentModeRequesting => 'अनुरोध हो रहा है';

  @override
  String get torrentModeError => 'त्रुटि';

  @override
  String get torrentCompUnknown => 'अज्ञात';

  @override
  String get mailInbox => 'इनबॉक्स';

  @override
  String get mailOutbox => 'आउटबॉक्स';

  @override
  String get mailDraft => 'ड्राफ़्ट';

  @override
  String get mailSent => 'भेजे गए';

  @override
  String get mailArchive => 'संग्रह';

  @override
  String get mailTrash => 'कचरा';

  @override
  String get mailInternet => 'इंटरनेट';

  @override
  String get mailDeleteTitle => 'मेल हटाएँ';

  @override
  String get mailMoveToTrashTitle => 'कचरे में ले जाएँ';

  @override
  String get mailDeletePermanent =>
      'चयनित मेल स्थायी रूप से हटाएँ? यह क्रिया पूर्ववत नहीं की जा सकती।';

  @override
  String get mailMoveToTrashPrompt => 'चयनित मेल को कचरे में ले जाएँ?';

  @override
  String get mailMove => 'ले जाएँ';

  @override
  String get mailMoveToMenu => '???? ?? ????';

  @override
  String mailSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count संदेश चयनित',
      one: '1 संदेश चयनित',
    );
    return '$_temp0';
  }

  @override
  String mailMoveToTrashPromptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count चयनित संदेशों को कचरे में ले जाएँ?',
      one: 'चयनित मेल को कचरे में ले जाएँ?',
    );
    return '$_temp0';
  }

  @override
  String mailDeletePermanentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count चयनित संदेश स्थायी रूप से हटाएँ? यह क्रिया पूर्ववत नहीं की जा सकती।',
      one: 'चयनित मेल स्थायी रूप से हटाएँ? यह क्रिया पूर्ववत नहीं की जा सकती।',
    );
    return '$_temp0';
  }

  @override
  String mailMoveTo(String mailbox) {
    return '$mailbox में ले जाएँ';
  }

  @override
  String get mailOpen => 'खोलें';

  @override
  String get mailReply => 'उत्तर दें';

  @override
  String get mailReplyAll => 'सभी को उत्तर दें';

  @override
  String get mailForward => 'अग्रेषित करें';

  @override
  String get mailShowPreview => 'पूर्वावलोकन दिखाएँ';

  @override
  String get mailBackup => 'मेल का बैकअप लें...';

  @override
  String get mailRestore => 'मेल पुनर्स्थापित करें...';

  @override
  String get mailShowTraffic => 'ट्रैफ़िक दिखाएँ...';

  @override
  String mailBackupFailed(String error) {
    return 'बैकअप विफल: $error';
  }

  @override
  String get mailBackupTitle => 'मेल का बैकअप लें';

  @override
  String get mailBackupSuccess => 'बैकअप सफलतापूर्वक पूरा हुआ।';

  @override
  String get mailRestoreTitle => 'मेल पुनर्स्थापित करें';

  @override
  String get mailRestoreUnableOpen => 'बैकअप फ़ाइल नहीं खोली जा सकी';

  @override
  String mailRestoreFailed(String error) {
    return 'पुनर्स्थापना विफल: $error';
  }

  @override
  String get mailNew => 'नया';

  @override
  String get mailNewMail => 'नया मेल';

  @override
  String get mailColTime => 'समय';

  @override
  String get mailColTo => 'प्रति';

  @override
  String get mailColFrom => 'से';

  @override
  String get mailColSubject => 'विषय';

  @override
  String get mailSelectPreview => 'पूर्वावलोकन के लिए एक संदेश चुनें';

  @override
  String get commonUnknown => 'अज्ञात';

  @override
  String get mapOfflineMode => 'ऑफ़लाइन मोड';

  @override
  String get mapOfflineMap => 'ऑफ़लाइन मानचित्र';

  @override
  String get mapCacheArea => 'क्षेत्र कैश करें...';

  @override
  String get mapCenterGps => 'GPS पर केंद्रित करें';

  @override
  String get mapShowTracks => 'APRS ट्रैक दिखाएँ';

  @override
  String get mapShowAprsRf => 'APRS-RF दिखाएँ';

  @override
  String get mapShowMarkers => 'मार्कर दिखाएँ';

  @override
  String get mapShowAirplanes => 'विमान दिखाएँ';

  @override
  String get mapLargeMarkers => 'बड़े मार्कर';

  @override
  String get mapShowAprsSymbols => 'APRS प्रतीक दिखाएँ';

  @override
  String get mapShowWinlinkGateways => 'Winlink गेटवे दिखाएँ';

  @override
  String get mapShowMeshCore => 'MeshCore स्टेशन दिखाएँ';

  @override
  String get meshTypeCompanion => 'साथी रेडियो';

  @override
  String get meshTypeRepeater => 'रिपीटर';

  @override
  String get meshTypeRoom => 'रूम सर्वर';

  @override
  String get meshTypeSensor => 'सेंसर';

  @override
  String get winlinkGatewayFrequencies => 'आवृत्तियाँ';

  @override
  String get mapShowContactsOnly => 'केवल संपर्क दिखाएँ';

  @override
  String get mapFilterAll => 'सभी';

  @override
  String get mapFilterLast30 => 'पिछले 30 मिनट';

  @override
  String get mapFilterLastHour => 'पिछला एक घंटा';

  @override
  String get mapFilterLast6 => 'पिछले 6 घंटे';

  @override
  String get mapFilterLast12 => 'पिछले 12 घंटे';

  @override
  String get mapFilterLast24 => 'पिछले 24 घंटे';

  @override
  String get mapCacheTitle => 'मानचित्र क्षेत्र कैश करें';

  @override
  String mapCachePrompt(int count, int minZoom, int maxZoom) {
    return 'ज़ूम स्तर $minZoom–$maxZoom के लिए $count टाइलें डाउनलोड करें?\n\nयह चयनित क्षेत्र को ऑफ़लाइन उपयोग के लिए कैश कर देगा।';
  }

  @override
  String get mapDownloadingTitle => 'टाइलें डाउनलोड हो रही हैं';

  @override
  String mapTilesProgress(int done, int total) {
    return '$done / $total टाइलें';
  }

  @override
  String get mapDragToSelect => 'कैश करने के लिए क्षेत्र चुनने हेतु खींचें';

  @override
  String get mapMeasureTool => 'दूरी मापें';

  @override
  String get mapStationMessage => 'संदेश भेजें';

  @override
  String get mapStationCenter => 'स्टेशन पर ज़ूम करें';

  @override
  String get mapStationAddContact => 'संपर्क जोड़ें';

  @override
  String get mapStationAddWinlink => 'Winlink जोड़ें';

  @override
  String get mapStationsHere => 'यहाँ के स्टेशन';

  @override
  String get mapWinlinkSyncMail => '??? ???? ????';

  @override
  String get mapWinlinkSyncUnavailable =>
      '??? ???? ?????? ?? ????? ?? ???? ????? ????, ?? ??? ???? ???? ?? ?? ??? ??';

  @override
  String get mapWinlinkChooseFrequency => '??????? ?? ?????????';

  @override
  String get mapWinlinkChooseRadio => '??????';

  @override
  String get aprsNoChannel => 'APRS चैनल वाला कोई रेडियो उपलब्ध नहीं है';

  @override
  String get aprsNoLoadedChannels =>
      'लोड किए गए चैनलों वाला कोई रेडियो उपलब्ध नहीं है';

  @override
  String get aprsDetails => 'विवरण...';

  @override
  String get aprsShowLocation => 'स्थान दिखाएँ...';

  @override
  String get aprsSetReceiver => 'प्राप्तकर्ता के रूप में सेट करें';

  @override
  String get aprsCopyMessage => 'संदेश कॉपी करें';

  @override
  String get aprsCopyCallsign => 'कॉल साइन कॉपी करें';

  @override
  String get callsignLookup => 'खोजें...';

  @override
  String get aprsCopyChannel => 'चैनल कॉपी करें';

  @override
  String get aprsClearTitle => 'APRS संदेश साफ़ करें';

  @override
  String get aprsClearPrompt =>
      'सभी APRS संदेश साफ़ करें? यह मानचित्र से सभी APRS मार्कर भी हटा देता है। यह क्रिया पूर्ववत नहीं की जा सकती।';

  @override
  String get aprsClearContactPrompt =>
      'इस संपर्क के साथ सभी संदेश साफ़ करें? यह क्रिया पूर्ववत नहीं की जा सकती।';

  @override
  String get aprsShowAll => 'टेलीमेट्री दिखाएँ';

  @override
  String get aprsShowAprsIs => 'APRS-IS दिखाएँ';

  @override
  String get aprsMessengerMode => 'मैसेंजर मोड';

  @override
  String get aprsAllMessages => 'सभी APRS संदेश';

  @override
  String get aprsAddContact => 'संपर्क जोड़ें...';

  @override
  String get aprsNoConversations => 'अभी तक कोई बातचीत नहीं';

  @override
  String get aprsSelectConversation => 'बातचीत चुनें';

  @override
  String get aprsSendSms => 'SMS संदेश भेजें...';

  @override
  String get aprsWeatherReport => 'मौसम रिपोर्ट...';

  @override
  String get aprsBeaconSettingsMenu => 'बीकन सेटिंग्स...';

  @override
  String get aprsSoftwareBeaconMenu => 'सॉफ़्टवेयर बीकन...';

  @override
  String get softwareBeaconTitle => 'सॉफ़्टवेयर बीकन';

  @override
  String get softwareBeaconIntro =>
      'सॉफ़्टवेयर बीकन आपके कॉलसाइन का उपयोग करके \"APRS\" चैनल पर समय-समय पर आपकी APRS स्थिति या स्टेटस प्रसारित करता है। कॉन्फ़िगर होने पर इसे इंटरनेट (APRS-IS) के माध्यम से भेजा जाता है, और जब कोई रेडियो चुना जाता है तो चयनित रेडियो के माध्यम से भी।';

  @override
  String get softwareBeaconSymbol => 'APRS प्रतीक';

  @override
  String get softwareBeaconMessage => 'संदेश';

  @override
  String get softwareBeaconMessageHint => 'वैकल्पिक स्टेटस टेक्स्ट';

  @override
  String get softwareBeaconIncludeLocation => 'मेरा स्थान शामिल करें';

  @override
  String get softwareBeaconRadio => 'पसंदीदा रेडियो';

  @override
  String get softwareBeaconInternetOnly => 'केवल इंटरनेट';

  @override
  String get softwareBeaconNoCallsign =>
      'सॉफ़्टवेयर बीकन का उपयोग करने से पहले सेटिंग्स में अपना कॉलसाइन कॉन्फ़िगर करें।';

  @override
  String get softwareBeaconManual => 'मैन्युअल';

  @override
  String aprsSoftwareBeaconActive(String interval) {
    return 'सॉफ़्टवेयर बीकन सक्रिय है, अंतराल: $interval। विकल्पों के लिए क्लिक करें।';
  }

  @override
  String get aprsSoftwareBeaconManualMode =>
      'सॉफ़्टवेयर बीकन मैन्युअल मोड में है। विकल्पों के लिए क्लिक करें।';

  @override
  String get aprsSoftwareBeaconSendNow => 'अभी बीकन भेजें';

  @override
  String get aprsSoftwareBeaconSent => 'बीकन भेजा गया।';

  @override
  String get aprsSoftwareBeaconNotSent =>
      'बीकन नहीं भेजा गया। अपना कॉलसाइन सेट करें और अपना स्थान या संदेश शामिल करें।';

  @override
  String get aprsSoftwareBeaconNoLocation =>
      'बीकन नहीं भेजा गया। अभी तक कोई स्थान उपलब्ध नहीं है। एक स्थान स्रोत सेट करें (मैनुअल, डिवाइस, GPS या रेडियो GPS) या बीकन संदेश जोड़ें।';

  @override
  String get softwareBeaconSmartHint =>
      'जब आप काफी दूरी तय करते हैं या दिशा बदलते हैं, तो अंतराल बीकन के बीच एक अतिरिक्त बीकन भेजता है।';

  @override
  String get aprsDigipeaterMenu => 'डिजीपीटर...';

  @override
  String get digipeaterTitle => 'APRS डिजीपीटर';

  @override
  String get digipeaterIntro =>
      'डिजीपीटर APRS चैनल पर सुने गए योग्य APRS पैकेट को फिर से प्रसारित करता है। सक्षम होने पर, चयनित रेडियो APRS चैनल पर लॉक हो जाता है।';

  @override
  String get digipeaterEnable => 'डिजीपीटर सक्षम करें';

  @override
  String get digipeaterRadio => 'रेडियो';

  @override
  String get digipeaterHandleWideN => 'WIDEn-N पैकेट दोहराएं';

  @override
  String get digipeaterFillIn => 'केवल फिल-इन (WIDE1-1)';

  @override
  String get digipeaterSubstituteCall => 'मेरा कॉलसाइन पथ में जोड़ें';

  @override
  String get digipeaterMaxHops => 'अधिकतम हॉप';

  @override
  String get digipeaterDedupSeconds => 'डीडुप विंडो (से)';

  @override
  String get digipeaterAliases => 'कस्टम उपनाम';

  @override
  String get digipeaterAliasesHint => 'जैसे RELAY, WIDE1-1';

  @override
  String get digipeaterAliasesInvalid =>
      'एक या अधिक उपनाम मान्य कॉलसाइन नहीं हैं।';

  @override
  String get digipeaterNoCallsign =>
      'डिजीपीटर का उपयोग करने से पहले सेटिंग्स में अपना कॉलसाइन कॉन्फ़िगर करें।';

  @override
  String get digipeaterNoAprsChannel =>
      'चयनित रेडियो में कोई APRS चैनल नहीं है। डिजीपीटर सक्षम करने के लिए एक कॉन्फ़िगर करें।';

  @override
  String get aprsDropShare => 'इस चैनल को साझा करने के लिए ड्रॉप करें';

  @override
  String get aprsBeaconWarning =>
      'वर्तमान चैनल पर बीकन प्रसारण सक्षम है, जो अनुशंसित नहीं है।';

  @override
  String aprsBeaconActive(String interval) {
    return 'रेडियो बीकन सक्रिय है, अंतराल: $interval।';
  }

  @override
  String get aprsBeaconSettings => 'बीकन सेटिंग्स';

  @override
  String aprsIntervalSeconds(int count) {
    return '$count सेकंड';
  }

  @override
  String get aprsIntervalMinute => '1 मिनट';

  @override
  String aprsIntervalMinutes(int count) {
    return '$count मिनट';
  }

  @override
  String get aprsMissingChannel =>
      'कनेक्टेड रेडियो पर कोई \'APRS\' चैनल कॉन्फ़िगर नहीं है। APRS संदेश भेजने और प्राप्त करने के लिए एक APRS चैनल जोड़ें।';

  @override
  String aprsMissingRoute(String route) {
    return 'इस संपर्क के लिए APRS रूट \'$route\' अब मौजूद नहीं है। जब तक आप संपर्क अपडेट नहीं करते, संदेश डिजीपीटर पथ के बिना भेजे जाएंगे।';
  }

  @override
  String get aprsSetup => 'सेटअप';

  @override
  String get aprsTypeMessage => 'एक संदेश लिखें...';

  @override
  String get commonYes => 'हाँ';

  @override
  String get commonNo => 'नहीं';

  @override
  String get commonSend => 'भेजें';

  @override
  String commonSavedTo(String path) {
    return '$path में सहेजा गया';
  }

  @override
  String commsFailedLoadImage(String error) {
    return 'छवि लोड करने में विफल: $error';
  }

  @override
  String commsFailedSaveImage(String error) {
    return 'छवि सहेजने में विफल: $error';
  }

  @override
  String commsFailedEncodeSstv(String error) {
    return 'SSTV ऑडियो एन्कोड करने में विफल: $error';
  }

  @override
  String commsFailedLoadAudio(String error) {
    return 'ऑडियो लोड करने में विफल: $error';
  }

  @override
  String get commsUnsupportedWav => 'असमर्थित या खाली WAV फ़ाइल।';

  @override
  String get commsSstvWebUnavailable =>
      'वेब पर SSTV छवि रिकॉर्डिंग/ट्रांसमिशन उपलब्ध नहीं है।';

  @override
  String get commsNoRadioVoice =>
      'आवाज़ ट्रांसमिशन के लिए कोई रेडियो कनेक्ट नहीं है।';

  @override
  String get commsSelectImageTitle => 'SSTV के लिए एक छवि चुनें';

  @override
  String get commsSelectWavTitle => 'एक WAV ऑडियो फ़ाइल चुनें';

  @override
  String get commsRecordingWebUnavailable =>
      'वेब पर फ़ाइलों से रिकॉर्डिंग चलाना उपलब्ध नहीं है।';

  @override
  String get commsFileNoLongerExists => 'फ़ाइल अब मौजूद नहीं है।';

  @override
  String get commsSaveAsTitle => 'इस रूप में सहेजें';

  @override
  String get commsExportCsv => 'CSV के रूप में सहेजें...';

  @override
  String get commsExportTxt => 'TXT के रूप में सहेजें...';

  @override
  String get commsSearchHistory => '?????? ?????...';

  @override
  String get commsSearchTitle => '?????? ?????';

  @override
  String get commsSearchHint => '???????, ??????? ?? ???? ?????';

  @override
  String get commsSearchTypeAll => '??? ??????';

  @override
  String get commsSearchTypeSpeech => '????';

  @override
  String get commsSearchTypeMessages => '??????? ?????';

  @override
  String get commsSearchTypeMorse => '?????';

  @override
  String get commsSearchTypeRecordings => '??????????';

  @override
  String get commsSearchTypePictures => '?????';

  @override
  String get commsSearchTypeOther => '????';

  @override
  String get commsSearchDirectionAll => '??????? ?? ???? ??';

  @override
  String get commsSearchDirectionReceived => '???????';

  @override
  String get commsSearchDirectionSent => '???? ??';

  @override
  String get commsSearchAnyDate => '??? ?? ?????';

  @override
  String get commsSearchClearDates => '??????? ???? ????';

  @override
  String commsSearchMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ?????',
      one: '1 ?????',
    );
    return '$_temp0';
  }

  @override
  String commsSearchPageResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '?? ????? ?? $count ??????',
      one: '?? ????? ?? 1 ??????',
    );
    return '$_temp0';
  }

  @override
  String get commsSearchNoResults => '??? ??? ???? ??????? ????';

  @override
  String get commsSearchSaveResults => '?????? ??????';

  @override
  String commsSearchExportLimited(int count) {
    return '???? ?????? $count ??? ???? ??????? ????? ???';
  }

  @override
  String get commsNoMessagesToSave => 'सहेजने के लिए कोई संदेश नहीं है';

  @override
  String get commsTransmitDisabledAprs =>
      'जब VFO A APRS चैनल पर सेट होता है तो ट्रांसमिशन अक्षम रहता है।';

  @override
  String get commsAprsSatelliteUseAprsTab =>
      'APRS उपग्रह को ट्रैक किया जा रहा है। ट्रांसमिट करने के लिए APRS टैब का उपयोग करें।';

  @override
  String get commsWaitTransmission =>
      'कृपया वर्तमान ट्रांसमिशन पूरा होने की प्रतीक्षा करें।';

  @override
  String get commsConnectRadioChat =>
      'चैट संदेश भेजने से पहले एक रेडियो कनेक्ट करें।';

  @override
  String get commsEnableAudioMode =>
      'इस मोड में भेजने से पहले ऑडियो सक्षम करें (\'सक्षम करें\' बटन)।';

  @override
  String get commsMicNotSupported =>
      'इस प्लेटफ़ॉर्म पर माइक्रोफ़ोन कैप्चर समर्थित नहीं है।';

  @override
  String get commsConnectRadioPtt =>
      'पुश-टू-टॉक का उपयोग करने से पहले एक रेडियो कनेक्ट करें।';

  @override
  String get commsEnableAudioPtt =>
      'पुश-टू-टॉक का उपयोग करने से पहले ऑडियो सक्षम करें (\'सक्षम करें\' बटन)।';

  @override
  String get commsSwitchChatShare =>
      'चैनल साझा करने के लिए चैट मोड पर स्विच करें।';

  @override
  String get commsModePtt => 'PTT';

  @override
  String get commsModeChat => 'चैट';

  @override
  String get commsModeSpeak => 'बोलें';

  @override
  String get commsModeMorse => 'मोर्स';

  @override
  String get morseBeaconMenu => 'मोर्स बीकन…';

  @override
  String get morseBeaconTitle => 'मोर्स बीकन';

  @override
  String get morseBeaconInterval => 'अंतराल (मिनट)';

  @override
  String get morseBeaconClear => 'चैनल खाली रहने की न्यूनतम अवधि (सेकंड)';

  @override
  String morseBeaconSpeed(int wpm) {
    return 'गति: $wpm शब्द प्रति मिनट';
  }

  @override
  String get morseBeaconListen => 'सुनें';

  @override
  String get morseBeaconStart => 'बीकन चालू करें';

  @override
  String morseBeaconNext(String time) {
    return 'अगला प्रसारण $time में';
  }

  @override
  String get morseBeaconWaiting => 'चैनल खाली होने की प्रतीक्षा';

  @override
  String get morseBeaconSending => 'प्रसारण जारी है';

  @override
  String get morseBeaconSendNow => 'अभी भेजें';

  @override
  String get morseBeaconPreviewFailed => 'मोर्स का नमूना नहीं चल सका।';

  @override
  String get morseBeaconUnavailable =>
      'कनेक्ट किए गए रेडियो पर ऑडियो चालू करें और प्रसारण की अनुमति वाला FM चैनल चुनें।';

  @override
  String get morseBeaconFailed =>
      'प्रसारण रुक गया या विफल रहा। फिर से कोशिश करने के लिए बीकन चालू करें।';

  @override
  String get commsModeDtmf => 'DTMF';

  @override
  String get commsRecordAudio => 'ऑडियो रिकॉर्ड करें';

  @override
  String get commsSendImage => 'छवि भेजें...';

  @override
  String get commsSendAudio => 'ऑडियो भेजें...';

  @override
  String get commsPttReleaseSettings => 'PTT रिलीज़ सेटिंग्स...';

  @override
  String get commsClearHistory => 'इतिहास साफ़ करें';

  @override
  String get commsShowImage => 'छवि दिखाएँ...';

  @override
  String get commsPlayRecording => 'रिकॉर्डिंग चलाएँ...';

  @override
  String get commsSaveAsMenu => 'इस रूप में सहेजें...';

  @override
  String get commsShowLocation => 'स्थान दिखाएँ';

  @override
  String get commsClearHistoryPrompt =>
      'क्या आप वाकई आवाज़ इतिहास साफ़ करना चाहते हैं?';

  @override
  String get commsAudioMuted => 'ऑडियो म्यूट है।';

  @override
  String get commsUnmute => 'अनम्यूट';

  @override
  String get commsDeemphasisWarning =>
      'VFO A चैनल डी-एम्फेसिस चालू है और डेटा ट्रांसफर को खराब करेगा।';

  @override
  String get commsAudioRelay => 'ऑडियो रिले';

  @override
  String get commsAudioRelayWarning =>
      'प्राप्त आवाज़ को रिकॉर्ड करने और रिसेप्शन रुकते ही बफ़र की गई रिकॉर्डिंग भेजने के लिए ऑडियो रिले चालू करें, जिससे इको रिले फ़ंक्शन प्राप्त होता है। आमतौर पर ऊँचे स्थान से अग्रेषण या सीधे न जुड़े दो स्थानों के बीच तृतीय-पक्ष अग्रेषण के लिए उपयोग किया जाता है। यदि इसे सामान्य रिले स्टेशन पर चालू किया जाता है, तो इससे संचार में भ्रम पैदा होगा।';

  @override
  String get commsAudioRelayEnable => 'सक्षम करें';

  @override
  String get commsAudioRelayEnabledBanner =>
      'ऑडियो रिले सक्षम है। रेडियो जो कुछ भी प्राप्त करता है उसे फिर से प्रसारित करता है।';

  @override
  String get commsAudioRelayDisable => 'अक्षम करें';

  @override
  String get commsPttTransmitting => 'ट्रांसमिट हो रहा है';

  @override
  String get commsPttHold => 'PTT - ट्रांसमिट करने के लिए दबाए रखें';

  @override
  String get commsDtmfHint => 'DTMF अंक दर्ज करें (0-9, *, #)...';

  @override
  String get commsChannelInfo => 'चैनल जानकारी';

  @override
  String get commsAllStarNodeTitle => 'AllStarLink नोड';

  @override
  String get commsAllStarNodeStart => 'नोड शुरू करें';

  @override
  String get commsAllStarNodeNotConfigured =>
      'नोड होस्ट करने से पहले सेटिंग्स → AllStarLink में अपना AllStarLink नोड नंबर और पासवर्ड सेट करें।';

  @override
  String commsAllStarNodeControlOpNotice(String node) {
    return 'AllStarLink नोड $node होस्ट करें? यह रेडियो सभी नेटवर्क ऑडियो को RF पर रिले करेगा। आप नियंत्रण ऑपरेटर हैं और सभी प्रसारणों के लिए ज़िम्मेदार हैं।';
  }

  @override
  String commsAllStarNodeHosting(int count) {
    return 'AllStarLink नोड होस्ट किया जा रहा है ($count जुड़े हुए)';
  }

  @override
  String get mailComposeNewTitle => 'नया संदेश';

  @override
  String get mailComposeEditTitle => 'संदेश संपादित करें';

  @override
  String get mailDiscardChanges => 'इस संदेश के परिवर्तन खारिज करें?';

  @override
  String get mailDiscardMessage => 'इस संदेश को खारिज करें?';

  @override
  String get mailDiscard => 'खारिज करें';

  @override
  String get mailAddCc => 'Cc जोड़ें';

  @override
  String get mailCc => 'Cc';

  @override
  String get mailRemoveCc => 'Cc हटाएँ';

  @override
  String get mailAddContact => 'संपर्कों से जोड़ें';

  @override
  String get mailContactsTitle => 'संपर्क';

  @override
  String get mailNoContacts => 'कोई संपर्क नहीं मिला';

  @override
  String get mailAddToContacts => 'संपर्कों में जोड़ें';

  @override
  String get mailMessageLabel => 'संदेश';

  @override
  String get mailSaveDraft => 'ड्राफ़्ट सहेजें';

  @override
  String get mailAttachmentsLabel => 'अनुलग्नक';

  @override
  String get mailAddAttachment => 'अनुलग्नक जोड़ें';

  @override
  String get mailRemoveAttachment => 'अनुलग्नक हटाएँ';

  @override
  String get mailSaveAttachment => 'अनुलग्नक सहेजें';

  @override
  String get mailAttachmentDropHint =>
      'संलग्न करने के लिए फ़ाइलें यहाँ खींचें और छोड़ें';

  @override
  String mailAttachmentReadFailed(String name) {
    return 'फ़ाइल पढ़ने में विफल: $name';
  }

  @override
  String mailAttachmentSaved(String name) {
    return '\"$name\" सहेजा गया';
  }

  @override
  String mailAttachmentLargeWarning(String size) {
    return 'बड़े अनुलग्नक ($size) रेडियो पर भेजने में लंबा समय ले सकते हैं।';
  }

  @override
  String get smsTitle => 'APRS SMS';

  @override
  String get smsPhoneNumber => 'फ़ोन नंबर';

  @override
  String get smsAliasLabel => 'उपनाम';

  @override
  String get smsOperation => 'ऑपरेशन';

  @override
  String get smsOpSendPhone => 'किसी फ़ोन नंबर पर संदेश भेजें';

  @override
  String get smsOpSendAlias => 'किसी उपनाम पर संदेश भेजें';

  @override
  String get smsOpCreateAlias => 'उपनाम बनाएँ';

  @override
  String get smsOpRemoveAlias => 'उपनाम हटाएँ';

  @override
  String get smsOpCheckMissed => 'छूटे संदेश जाँचें';

  @override
  String get smsOpDeleteMissed => 'छूटे संदेश हटाएँ';

  @override
  String get smsHelpSendPhone =>
      'गंतव्य फ़ोन नंबर और अपना संदेश दर्ज करें। नंबर अमेरिका, कनाडा और प्यूर्टो रिको में 10 अंक, ऑस्ट्रेलिया में 11 और यूके में 12 अंक के होते हैं, बिना आरंभिक 1 के।';

  @override
  String get smsHelpSendAlias =>
      'पहले बनाया गया उपनाम और अपना संदेश दर्ज करें।';

  @override
  String get smsHelpCreateAlias =>
      'किसी फ़ोन नंबर के लिए एक छोटा उपनाम बनाएँ ताकि आपको हर बार नंबर टाइप न करना पड़े। बिना आरंभिक 1 के 10 अंकों का नंबर उपयोग करें (यूके: 12 अंक)।';

  @override
  String get smsHelpRemoveAlias =>
      'पहले बनाया गया उपनाम हटाएँ। फ़ोन नंबर उसी से मेल खाना चाहिए जिससे इसे बनाया गया था।';

  @override
  String get smsHelpCheckMissed =>
      'गेटवे से उन संदेशों को फिर से भेजने के लिए कहें जो आपसे छूट गए हों। किसी अन्य इनपुट की आवश्यकता नहीं है।';

  @override
  String get smsHelpDeleteMissed =>
      'अपने कॉलसाइन के लिए कतार में लगे सभी छूटे संदेश हटाएँ, सभी SSID सहित। इसे पूर्ववत नहीं किया जा सकता।';

  @override
  String get smsIntro =>
      'आप संयुक्त राज्य अमेरिका, प्यूर्टो रिको, कनाडा, ऑस्ट्रेलिया और यूनाइटेड किंगडम में फ़ोन पर SMS संदेश भेज सकते हैं, बशर्ते कि नंबर ने पहले ही सेवा स्वीकार कर ली हो। आप यहाँ पंजीकरण कर सकते हैं: ';

  @override
  String get locationTitle => 'स्थान';

  @override
  String get beaconIntro =>
      'रेडियो अपने बारे में जानकारी कैसे प्रसारित करता है, इसे संशोधित करें, जिसमें स्थान, वोल्टेज और एक कस्टम संदेश शामिल है। आस-पास के अन्य स्टेशन यह जानकारी देख सकेंगे।';

  @override
  String beaconRadio(String name) {
    return 'रेडियो: $name';
  }

  @override
  String get beaconSection => 'बीकन';

  @override
  String get beaconPacketFormat => 'पैकेट प्रारूप';

  @override
  String get beaconInterval => 'बीकन अंतराल';

  @override
  String get beaconAprsCallsign => 'APRS कॉल साइन';

  @override
  String get beaconCallsignHint => 'कॉल साइन - स्टेशन ID';

  @override
  String get beaconCallsignInvalid =>
      'एक मान्य कॉल साइन और स्टेशन ID दर्ज करें (उदा. W1AW-5)';

  @override
  String get beaconAprsMessage => 'APRS संदेश';

  @override
  String get beaconAprsPath => 'APRS रूट';

  @override
  String get beaconAprsPathInvalid =>
      'अल्पविराम से अलग की गई एक या दो मान्य स्टेशन दर्ज करें (उदा. WIDE1-1,WIDE2-1)';

  @override
  String get beaconShareLocation => 'स्थान साझा करें';

  @override
  String get beaconSendVoltage => 'वोल्टेज भेजें';

  @override
  String get beaconAllowPositionCheck => 'स्थिति जाँच की अनुमति दें';

  @override
  String get beaconSmartBeacon => 'स्मार्ट बीकनिंग';

  @override
  String get beaconChannelCurrent => 'वर्तमान (अनुशंसित नहीं)';

  @override
  String beaconEverySeconds(int n) {
    return 'हर $n सेकंड';
  }

  @override
  String beaconEveryMinutes(int n) {
    return 'हर $n मिनट';
  }

  @override
  String get xaraSettingsTitle => 'XARA सेटिंग्स';

  @override
  String get xaraSettingsKeyUp => 'प्रसारण से पहले का मौन (ms)';

  @override
  String get xaraSettingsKeyUpHelp =>
      'हर बर्स्ट से पहले मौन, ताकि रेडियो प्रसारण शुरू कर सके और दूरस्थ स्टेशन का स्क्वेल्च खुल सके।';

  @override
  String get xaraSettingsLatency => 'प्रसारण विलंब (ms)';

  @override
  String get xaraSettingsLatencyHelp =>
      'रेडियो को ऑडियो सौंपने से लेकर दूरस्थ स्टेशन पर उसके सुनाई देने तक का विलंब। प्रसारण से पहले का मौन इसमें शामिल न करें; XARA इसे अपने आप जोड़ता है। बहुत कम विलंब के कारण उत्तर छूट सकते हैं।';

  @override
  String xaraSettingsDefaultMs(int value) {
    return 'डिफ़ॉल्ट: $value ms। सीमा: 0-5000 ms।';
  }

  @override
  String get xaraSettingsTimingInvalid =>
      '0 से 5000 तक की पूर्ण संख्या दर्ज करें।';

  @override
  String get xaraSettingsLinkWarning =>
      'ये सेटिंग्स सभी XARA रेडियो पर लागू होती हैं। बदले हुए समय मान सहेजने से सभी सक्रिय XARA लिंक डिस्कनेक्ट हो जाते हैं।';

  @override
  String get xaraSettingsRestoreDefaults => 'डिफ़ॉल्ट बहाल करें';

  @override
  String get xaraSettingsSave => 'सहेजें';

  @override
  String get data2gSettingsTitle => 'Data2G FM सेटिंग्स';

  @override
  String get data2gSettingsLatencyHelp =>
      'रेडियो को ऑडियो सौंपने से लेकर दूरस्थ स्टेशन पर उसके सुनाई देने तक का विलंब। प्रसारण से पहले का मौन इसमें शामिल न करें; Data2G इसे अपने आप जोड़ता है। बहुत कम विलंब के कारण उत्तर छूट सकते हैं।';

  @override
  String get data2gSettingsApplyNote =>
      'ये सेटिंग्स सभी Data2G FM रेडियो पर लागू होती हैं और किसी सक्रिय लिंक को तोड़े बिना तुरंत प्रभावी होती हैं।';

  @override
  String get assConnectTerminal => 'टर्मिनल स्टेशन से कनेक्ट करें';

  @override
  String get assConnectBbs => 'BBS स्टेशन से कनेक्ट करें';

  @override
  String get assConnectWinlink => 'Winlink गेटवे से कनेक्ट करें';

  @override
  String get assConnectStation => 'स्टेशन से कनेक्ट करें';

  @override
  String get assNew => 'नया…';

  @override
  String get attSelectFile => 'साझा करने के लिए एक फ़ाइल चुनें';

  @override
  String get attCompressing => 'संपीड़न हो रहा है...';

  @override
  String get attTitle => 'टोरेंट फ़ाइल जोड़ें';

  @override
  String get attSelect => 'चुनें...';

  @override
  String get attDescriptionOptional => 'विवरण (वैकल्पिक)';

  @override
  String get stationTitleVoice => 'आवाज़ स्टेशन';

  @override
  String get stationTitleAprs => 'APRS स्टेशन';

  @override
  String get stationTitleTerminal => 'टर्मिनल स्टेशन';

  @override
  String get stationTitleWinlink => 'Winlink गेटवे';

  @override
  String get stationTitleGeneric => 'स्टेशन';

  @override
  String get stationTitleSms => 'SMS / फ़ोन संपर्क';

  @override
  String get stationTitleEmail => 'ईमेल संपर्क';

  @override
  String get stationPhoneNumber => 'फ़ोन नंबर';

  @override
  String get stationEmail => 'ईमेल पता';

  @override
  String get stationInvalidEmail => 'अमान्य ईमेल पता';

  @override
  String get contactAvatarCustomize => 'अवतार अनुकूलित करें';

  @override
  String get contactAvatarChooseLogo => 'लोगो चुनें...';

  @override
  String get contactAvatarChooseImage => 'छवि चुनें...';

  @override
  String get contactAvatarPaste => 'चिपकाएं';

  @override
  String get contactAvatarReset => 'डिफ़ॉल्ट पर रीसेट करें';

  @override
  String get contactAvatarCropTitle => 'छवि क्रॉप करें';

  @override
  String get contactAvatarImageError => 'छवि लोड नहीं हो सकी';

  @override
  String get stationTypeOptionVoice => 'आवाज़ / सामान्य स्टेशन';

  @override
  String get stationTypeLabel => 'स्टेशन प्रकार';

  @override
  String get stationAprsRoute => 'APRS रूट';

  @override
  String get stationUseAuth => 'संदेश प्रमाणीकरण का उपयोग करें';

  @override
  String get stationAuthPassword => 'प्रमाणीकरण पासवर्ड';

  @override
  String get stationPasswordRequired => 'पासवर्ड आवश्यक है';

  @override
  String get stationTerminalProtocol => 'टर्मिनल प्रोटोकॉल';

  @override
  String get stationAx25Destination => 'AX.25 गंतव्य (उदा. CALL-1)';

  @override
  String get stationAx25Invalid => 'अमान्य AX.25 पता';

  @override
  String get stationAx25Path => 'डिजीपीटर पथ (उदा. RELAY-1,WIDE1-1)';

  @override
  String get stationAx25PathInvalid => 'अमान्य डिजीपीटर पथ (अधिकतम 8 हॉप)';

  @override
  String get stationModem => 'मॉडेम';

  @override
  String get apdTitle => 'APRS पैकेट विवरण';

  @override
  String get apdCopyAll => 'सभी कॉपी करें';

  @override
  String get apdCopyValue => 'मान कॉपी करें';

  @override
  String get apdValueCopied => 'मान कॉपी किया गया';

  @override
  String get apdAllValuesCopied => 'सभी मान कॉपी किए गए';

  @override
  String get apdNoDetails => 'कोई विवरण उपलब्ध नहीं है।';

  @override
  String get apdShowLocation => 'स्थान दिखाएँ...';

  @override
  String get acfgTitle => 'APRS चैनल कॉन्फ़िगर करें';

  @override
  String get acfgIntro =>
      'APRS आवृत्ति दुनिया के क्षेत्र के अनुसार भिन्न होती है। APRS चैनल कॉन्फ़िगर करने के लिए उपयुक्त आवृत्ति खोजने हेतु इस साइट का उपयोग करें।';

  @override
  String get acfgConfiguration => 'APRS कॉन्फ़िगरेशन';

  @override
  String get acfgFrequency => 'आवृत्ति';

  @override
  String get acfgFrequencyHint => 'उत्तरी अमेरिका में 144.39\nयूरोप में 144.80';

  @override
  String get acfgChannelOverwritten => 'चयनित चैनल अधिलेखित हो जाएगा';

  @override
  String get sstvSendTitle => 'SSTV छवि भेजें';

  @override
  String sstvSendTitleNamed(String name) {
    return 'SSTV छवि भेजें - $name';
  }

  @override
  String get sstvMode => 'मोड:';

  @override
  String get sstvDragCrop => 'क्रॉप समायोजित करने के लिए फ़ोटो खींचें।';

  @override
  String get sstvDragText =>
      'टेक्स्ट चुनने के लिए उसे टैप करें या जगह बदलने के लिए खींचें।';

  @override
  String get sstvAddText => 'टेक्स्ट जोड़ें';

  @override
  String get sstvOverlayText => 'इमेज पर टेक्स्ट';

  @override
  String get sstvFont => 'फ़ॉन्ट';

  @override
  String get sstvFontSans => 'सैंस सेरिफ़';

  @override
  String get sstvFontSerif => 'सेरिफ़';

  @override
  String get sstvFontMono => 'मोनोस्पेस';

  @override
  String get sstvFontSize => 'फ़ॉन्ट का आकार';

  @override
  String get sstvTextColor => 'टेक्स्ट का रंग';

  @override
  String get sstvBackgroundColor => 'पृष्ठभूमि का रंग';

  @override
  String get sstvBackgroundOpacity => 'पृष्ठभूमि की अपारदर्शिता';

  @override
  String get sstvRenderFailed =>
      'इमेज तैयार नहीं हो सकी। कृपया फिर कोशिश करें।';

  @override
  String sstvTransmitTime(String time) {
    return 'ट्रांसमिट समय: ~$time';
  }

  @override
  String get msgdTitle => 'संदेश विवरण';

  @override
  String get msgdFieldType => 'प्रकार';

  @override
  String get msgdFieldDirection => 'दिशा';

  @override
  String get msgdFieldTime => 'समय';

  @override
  String get msgdFieldSource => 'स्रोत';

  @override
  String get msgdFieldReceiver => 'प्राप्तकर्ता';

  @override
  String get msgdFieldDuration => 'अवधि';

  @override
  String get msgdFieldLatitude => 'अक्षांश';

  @override
  String get msgdFieldLongitude => 'देशांतर';

  @override
  String get msgdFieldMessage => 'संदेश';

  @override
  String get msgdFieldFile => 'फ़ाइल';

  @override
  String get msgdDirReceived => 'प्राप्त';

  @override
  String get msgdDirSent => 'भेजा गया';

  @override
  String get msgdTypeVoice => 'आवाज़';

  @override
  String get msgdTypeVoiceClip => 'आवाज़ क्लिप';

  @override
  String get msgdTypeRecording => 'रिकॉर्डिंग';

  @override
  String get msgdTypeSstvPicture => 'SSTV छवि';

  @override
  String get msgdTypeIdentification => 'पहचान';

  @override
  String get msgdTypeChatMessage => 'चैट संदेश';

  @override
  String get msgdTypeAx25Packet => 'AX.25 पैकेट';

  @override
  String get rpbFailedToLoad => 'रिकॉर्डिंग लोड करने में विफल।';

  @override
  String get ivwFailedToLoad => 'छवि लोड करने में विफल।';

  @override
  String get rawTitle => 'रॉ रेडियो कमांड';

  @override
  String get rawCommand => 'कमांड';

  @override
  String get rawHexPayload => 'HEX पेलोड (वैकल्पिक)';

  @override
  String get rawResponse => 'प्रतिक्रिया';

  @override
  String get identTitle => 'PTT रिलीज़ सेटिंग्स';

  @override
  String get identDescription =>
      'यदि सक्षम है, तो हर बार जब आप उस चैनल पर PTT छोड़ते हैं जिस पर आप ट्रांसमिट कर रहे हैं, तो यह आपका कॉल साइन और/या स्थान जानकारी भेजता है।';

  @override
  String get identCallsignHint => 'कॉल साइन - स्टेशन ID दर्ज करें';

  @override
  String get identCallsignDisplayNote =>
      'यहाँ दर्ज किया गया कॉलसाइन रेडियो की स्क्रीन पर दिखाया जाता है।';

  @override
  String get identSendCallsign => 'कॉल साइन भेजें';

  @override
  String get identSendPosition => 'स्थिति भेजें';

  @override
  String get commonOn => 'चालू';

  @override
  String get commonOff => 'बंद';

  @override
  String get commonNone => 'कोई नहीं';

  @override
  String chChannelNumber(int n) {
    return 'चैनल $n';
  }

  @override
  String chChShort(int n) {
    return 'चैनल $n';
  }

  @override
  String get chMoreSettings => 'अधिक सेटिंग्स';

  @override
  String get chMore => 'अधिक';

  @override
  String get chChannelNameHint => 'चैनल नाम';

  @override
  String get chFrequencyMhz => 'आवृत्ति (MHz)';

  @override
  String get chReceiveMhz => 'रिसीव (MHz)';

  @override
  String get chTransmitMhz => 'ट्रांसमिट (MHz)';

  @override
  String get chMode => 'मोड';

  @override
  String get chPower => 'पावर';

  @override
  String get chBandwidth => 'बैंडविड्थ';

  @override
  String get chReceiveTone => 'रिसीव टोन (CTCSS / DCS)';

  @override
  String get chTransmitTone => 'ट्रांसमिट टोन (CTCSS / DCS)';

  @override
  String get chDisableTransmit => 'ट्रांसमिट अक्षम करें';

  @override
  String get chMute => 'म्यूट';

  @override
  String get chScan => 'स्कैन';

  @override
  String get chTalkAround => 'टॉक अराउंड';

  @override
  String get chDeemphasis => 'डीएम्फ़ेसिस';

  @override
  String get chPowerHigh => 'उच्च';

  @override
  String get chPowerMedium => 'मध्यम';

  @override
  String get chPowerLow => 'निम्न';

  @override
  String get chBandwidthWide => '25 KHz वाइड';

  @override
  String get chBandwidthNarrow => '12.5 KHz नैरो';

  @override
  String get channelImportFetching => 'वेब पेज से चैनल प्राप्त किया जा रहा है…';

  @override
  String get channelImportUnsupportedSite =>
      'यह वेबसाइट चैनल आयात के लिए समर्थित नहीं है।';

  @override
  String get channelImportFetchFailed => 'वेब पेज डाउनलोड नहीं किया जा सका।';

  @override
  String get channelImportParseFailed => 'उस पेज पर चैनल विवरण नहीं मिला।';

  @override
  String get chClearTitle => 'चैनल साफ़ करें';

  @override
  String chClearConfirm(int n) {
    return 'चैनल $n साफ़ करें?\n\nयह रेडियो पर इस स्लॉट की आवृत्ति, नाम और सेटिंग्स हटा देता है।';
  }

  @override
  String get cdRxFrequency => 'RX आवृत्ति';

  @override
  String get cdTxFrequency => 'TX आवृत्ति';

  @override
  String get cdRxModulation => 'RX मॉड्यूलेशन';

  @override
  String get cdTxModulation => 'TX मॉड्यूलेशन';

  @override
  String get cdRxTone => 'RX टोन';

  @override
  String get cdTxTone => 'TX टोन';

  @override
  String get cdTxDisabled => 'ट्रांसमिट अक्षम';

  @override
  String get cdTalkAround => 'टॉक अराउंड';

  @override
  String get cdEmpty => '(खाली)';

  @override
  String get cdBandwidthWide => '25 kHz (वाइड)';

  @override
  String get cdBandwidthNarrow => '12.5 kHz (नैरो)';

  @override
  String get gpsDetailsTitle => 'GPS विवरण';

  @override
  String get gpsDisabled => 'GPS अक्षम';

  @override
  String get gpsLock => 'GPS लॉक';

  @override
  String get gpsNoLock => 'कोई GPS लॉक नहीं';

  @override
  String get mdbgTitle => 'Winlink ट्रैफ़िक';

  @override
  String get mdbgNoTraffic => 'अभी कोई ट्रैफ़िक नहीं।';

  @override
  String get fwTitle => 'रेडियो फ़र्मवेयर अपडेट';

  @override
  String get fwPendingUpdatePrompt =>
      'इस रेडियो पर पहले से एक अलग फ़र्मवेयर इमेज लंबित है। क्या उस अपडेट को हटाकर चुनी गई इमेज भेजना चाहते हैं? अपडेट के दौरान रेडियो चालू रखें और आस-पास के फ़ोन का ब्लूटूथ बंद करें।';

  @override
  String get fwPendingKeep => 'लंबित अपडेट रखें';

  @override
  String get fwPendingReplace => 'हटाएँ और बदलें';

  @override
  String get fwPendingPreserved =>
      'लंबित फ़र्मवेयर अपडेट सुरक्षित रखा गया। कोई वैकल्पिक इमेज नहीं भेजी गई।';

  @override
  String get fwStatusInitial =>
      'ऑनलाइन फ़र्मवेयर अपडेट के लिए जाँचें, या डिस्क से एक फ़र्मवेयर फ़ाइल लोड करें।';

  @override
  String get fwErrNotConnected => 'रेडियो कनेक्ट नहीं है।';

  @override
  String get fwErrNoDeviceInfo => 'रेडियो डिवाइस जानकारी अभी उपलब्ध नहीं है।';

  @override
  String get fwStatusChecking => 'फ़र्मवेयर अपडेट की जाँच हो रही है…';

  @override
  String get fwErrNoServerInfo =>
      'विक्रेता सर्वर ने फ़र्मवेयर जानकारी नहीं लौटाई।';

  @override
  String fwUpdateAvailable(String version) {
    return 'एक फ़र्मवेयर अपडेट उपलब्ध है $version। नीचे रिलीज़ नोट्स देखें, फिर अपडेट करने के लिए डाउनलोड करें।';
  }

  @override
  String fwErrCheckFailed(String error) {
    return 'अपडेट की जाँच विफल: $error';
  }

  @override
  String get fwPickTitle => 'एक फ़र्मवेयर फ़ाइल चुनें';

  @override
  String fwLoaded(String name, String size, String md5) {
    return '$name लोड किया गया: $size (MD5 $md5…)।';
  }

  @override
  String fwErrLoadFailed(String error) {
    return 'फ़र्मवेयर फ़ाइल लोड नहीं की जा सकी: $error';
  }

  @override
  String get fwSaveTitle => 'फ़र्मवेयर फ़ाइल सहेजें';

  @override
  String fwSavedTo(String path) {
    return 'फ़र्मवेयर $path में सहेजा गया';
  }

  @override
  String fwErrSaveFailed(String error) {
    return 'फ़र्मवेयर फ़ाइल सहेजी नहीं जा सकी: $error';
  }

  @override
  String get fwStatusDownloading => 'फ़र्मवेयर डाउनलोड और असेंबल हो रहा है…';

  @override
  String get fwProgressStarting => 'आरंभ हो रहा है…';

  @override
  String fwReady(String size, String md5) {
    return 'फ़र्मवेयर तैयार: $size (MD5 $md5…)।';
  }

  @override
  String fwErrDownloadFailed(String error) {
    return 'डाउनलोड विफल: $error';
  }

  @override
  String get fwStatusWriting =>
      'फ़र्मवेयर रेडियो पर लिखा जा रहा है। इसे बंद न करें।';

  @override
  String get fwProgressTransferring => 'स्थानांतरित हो रहा है…';

  @override
  String fwErrTransferFailed(String error) {
    return 'फ़र्मवेयर स्थानांतरण विफल: $error';
  }

  @override
  String get fwStatusRebooting =>
      'रेडियो पुनः आरंभ हो रहा है। पुनः कनेक्ट हो रहा है…';

  @override
  String get fwProgressWaitingRestart =>
      'रेडियो के पुनः आरंभ होने की प्रतीक्षा हो रही है…';

  @override
  String fwErrReconnectFailed(String error) {
    return 'पुनः आरंभ के बाद पुनः कनेक्ट करने में विफल: $error';
  }

  @override
  String get fwErrReconnectNull =>
      'रेडियो के पुनः आरंभ होने के बाद उससे पुनः कनेक्ट नहीं किया जा सका। फ़र्मवेयर स्थानांतरित हो गया लेकिन पुष्टि नहीं हुई। मैन्युअल रूप से पुनः कनेक्ट करें और पुनः प्रयास करें।';

  @override
  String get fwStatusFinalising => 'अपडेट को अंतिम रूप दिया जा रहा है…';

  @override
  String get fwProgressConfirming => 'पुष्टि हो रही है…';

  @override
  String fwErrConfirmFailed(String error) {
    return 'अपडेट की पुष्टि विफल: $error';
  }

  @override
  String get fwStatusComplete =>
      'फ़र्मवेयर अपडेट पूरा हुआ! रेडियो अब नया फ़र्मवेयर चला रहा है।';

  @override
  String get fwProgressDownloadPatch => 'पैच डाउनलोड हो रहा है';

  @override
  String get fwProgressDownloadBase => 'बेस इमेज डाउनलोड हो रही है';

  @override
  String get fwProgressAssemble => 'फ़र्मवेयर असेंबल हो रहा है';

  @override
  String fwProgressBytes(String label, String done, String total) {
    return '$label ($done / $total)';
  }

  @override
  String fwProgressTransferringBytes(String done, String total) {
    return 'स्थानांतरित हो रहा है ($done / $total)';
  }

  @override
  String fwCurrentFirmware(String version) {
    return 'वर्तमान फ़र्मवेयर: $version';
  }

  @override
  String get fwErrGeneric => 'एक त्रुटि हुई।';

  @override
  String get fwIdleDisclosure =>
      'ऑनलाइन जाँच रेडियो विक्रेता के सर्वर (rpc.benshikj.com) से संपर्क करती है और केवल आपके रेडियो का उत्पाद पहचानकर्ता भेजती है। जब तक आप अपडेट के लिए जाँचें पर टैप नहीं करते, तब तक कुछ नहीं भेजा जाता।';

  @override
  String get fwWhatsNew => 'नया क्या है';

  @override
  String get fwConfirmWarning =>
      'चेतावनी: पूरी प्रक्रिया के दौरान रेडियो को चालू, चार्ज और ब्लूटूथ रेंज में रखें। रेडियो बीच में पुनः आरंभ होगा। अपडेट को बाधित करने पर मैन्युअल पुनर्प्राप्ति की आवश्यकता हो सकती है।';

  @override
  String get fwFromFile => 'फ़ाइल से…';

  @override
  String get fwCheckForUpdate => 'अपडेट के लिए जाँचें';

  @override
  String get fwDownload => 'डाउनलोड करें';

  @override
  String get fwSave => 'सहेजें…';

  @override
  String get fwFlashNow => 'अभी फ़्लैश करें';

  @override
  String get fwRetry => 'पुनः प्रयास करें';

  @override
  String get wxTitle => 'मौसम रिपोर्ट का अनुरोध करें';

  @override
  String get wxIntro => 'APRS के माध्यम से मौसम रिपोर्ट का अनुरोध करें। ';

  @override
  String get wxLocation => 'स्थान';

  @override
  String get wxLocationHelper =>
      'US शहर/राज्य या US ज़िप कोड, या निर्देशांक 41.123/-121.334';

  @override
  String get wxTime => 'समय';

  @override
  String get wxReport => 'रिपोर्ट';

  @override
  String get wxToday => 'आज';

  @override
  String get wxTonight => 'आज रात';

  @override
  String get wxTomorrow => 'कल';

  @override
  String get wxTomorrowNight => 'कल रात';

  @override
  String get wxMonday => 'सोमवार';

  @override
  String get wxMondayNight => 'सोमवार रात';

  @override
  String get wxTuesday => 'मंगलवार';

  @override
  String get wxTuesdayNight => 'मंगलवार रात';

  @override
  String get wxWednesday => 'बुधवार';

  @override
  String get wxWednesdayNight => 'बुधवार रात';

  @override
  String get wxThursday => 'गुरुवार';

  @override
  String get wxThursdayNight => 'गुरुवार रात';

  @override
  String get wxFriday => 'शुक्रवार';

  @override
  String get wxFridayNight => 'शुक्रवार रात';

  @override
  String get wxSaturday => 'शनिवार';

  @override
  String get wxSaturdayNight => 'शनिवार रात';

  @override
  String get wxSunday => 'रविवार';

  @override
  String get wxSundayNight => 'रविवार रात';

  @override
  String get wxReportBrief => 'संक्षिप्त, लघु पूर्वानुमान, केवल US';

  @override
  String get wxReportFull => 'पूर्ण, अधिक विस्तृत पूर्वानुमान, केवल US';

  @override
  String get wxReportCurrent => 'वर्तमान, निकटतम NWS स्टेशन, केवल US';

  @override
  String get wxReportMetar => 'METAR, ICAO स्टेशन METAR प्रारूप में';

  @override
  String get wxReportCwop => 'CWOP, निकटतम CWOP स्टेशन';

  @override
  String get cslViewCallsign => 'कॉलसाइन खोजें...';

  @override
  String get cslAddContact => 'संपर्क के रूप में जोड़ें';

  @override
  String get cslTitle => 'कॉलसाइन खोज';

  @override
  String cslLookingUp(String callsign) {
    return '$callsign खोजा जा रहा है...';
  }

  @override
  String cslNotFound(String callsign) {
    return '$callsign के लिए कोई रिकॉर्ड नहीं मिला।';
  }

  @override
  String get cslNoDatabase =>
      'कोई कॉलसाइन डेटाबेस स्थापित नहीं है। ऑफ़लाइन खोज सक्षम करने के लिए इसे सेटिंग्स में डाउनलोड करें।';

  @override
  String get cslUnsupported =>
      'इस प्लेटफ़ॉर्म पर ऑफ़लाइन कॉलसाइन खोज उपलब्ध नहीं है।';

  @override
  String get cslFieldCallsign => 'कॉलसाइन';

  @override
  String get cslFieldName => 'नाम';

  @override
  String get cslFieldClass => 'लाइसेंस श्रेणी';

  @override
  String get cslFieldStatus => 'स्थिति';

  @override
  String get cslFieldLocation => 'स्थान';

  @override
  String get cslFieldExpires => 'समाप्ति';

  @override
  String get cslFieldCountry => 'देश';

  @override
  String get cslFieldContinent => 'महाद्वीप';

  @override
  String get cslFieldQualifications => 'योग्यताएं';

  @override
  String get cslUsDetails => 'यूएस लाइसेंस विवरण';

  @override
  String get cslCaDetails => 'कनाडाई लाइसेंस विवरण';

  @override
  String get cslSourceUs => 'संयुक्त राज्य अमेरिका (FCC)';

  @override
  String get cslSourceCanada => 'कनाडा (ISED)';

  @override
  String get cslSectionTitle => 'कॉलसाइन डेटाबेस';

  @override
  String get cslButtonDatabases => 'डेटाबेस';

  @override
  String get cslButtonLookup => 'खोज';

  @override
  String get cslSectionIntro =>
      'FCC लाइसेंस डेटाबेस के डेटा का उपयोग करके अमेरिकी एमेच्योर रेडियो कॉलसाइन की ऑफ़लाइन खोज।';

  @override
  String get cslNotInstalled => 'स्थापित नहीं';

  @override
  String cslInstalledInfo(String version) {
    return '$version';
  }

  @override
  String get cslDownload => 'डाउनलोड करें';

  @override
  String get cslUpdate => 'अपडेट जांचें';

  @override
  String get cslDelete => 'हटाएं';

  @override
  String cslDownloading(String percent) {
    return '$percent% डाउनलोड हो रहा है';
  }

  @override
  String get cslInstalling => 'स्थापित हो रहा है...';

  @override
  String get cslUpToDate => 'कॉलसाइन डेटाबेस अद्यतित है।';

  @override
  String get cslUpToDateButton => 'अद्यतित';

  @override
  String cslDownloadFailed(String error) {
    return 'डाउनलोड विफल: $error';
  }

  @override
  String get cslDeleteTitle => 'कॉलसाइन डेटाबेस हटाएं';

  @override
  String get cslDeleteMessage =>
      'डाउनलोड किया गया कॉलसाइन डेटाबेस हटाएं? आप इसे बाद में फिर से डाउनलोड कर सकते हैं।';

  @override
  String get cslAutoUpdateWifi => 'वाई-फ़ाई पर स्वतः अपडेट';

  @override
  String get cslAutoUpdateWifiSubtitle =>
      'इंस्टॉल किए गए डेटाबेस को स्वचालित रूप से अद्यतित रखें, केवल वाई-फ़ाई या वायर्ड कनेक्शन पर, ताकि मोबाइल डेटा शुल्क से बचा जा सके।';

  @override
  String get settingsWinlinkGatewayDbTitle => 'ऑफ़लाइन गेटवे निर्देशिका';

  @override
  String get settingsWinlinkGatewayDbInfo =>
      'मानचित्र पर निकटवर्ती स्टेशन और उनकी आवृत्तियाँ खोजने के लिए Winlink पैकेट और XARA-FM गेटवे की एक छोटी ऑफ़लाइन सूची डाउनलोड करें।';

  @override
  String settingsWinlinkGatewayDbInstalled(String version, int count) {
    return 'इंस्टॉल किया गया: $version ($count गेटवे)';
  }

  @override
  String get settingsWinlinkGatewayDbNotInstalled => 'इंस्टॉल नहीं है';

  @override
  String get settingsWinlinkGatewayDbDownload => 'डाउनलोड करें';

  @override
  String get settingsWinlinkGatewayDbUpdated => 'गेटवे निर्देशिका अपडेट हो गई।';

  @override
  String get settingsWinlinkGatewayDbUpToDate => 'पहले से अद्यतित है।';

  @override
  String settingsWinlinkGatewayDbFailed(String error) {
    return 'डाउनलोड विफल: $error';
  }

  @override
  String get settingsWinlinkGatewayDbAuto => 'स्वचालित रूप से अपडेट रखें';

  @override
  String get settingsWinlinkGatewayDbAutoSubtitle =>
      'Wi-Fi या वायर्ड कनेक्शन पर पृष्ठभूमि में अपडेट करें।';

  @override
  String radioTransmitStalled(int seconds) {
    return 'डेटा पैकेट $seconds सेकंड के बाद भी प्रसारित नहीं हुआ है। चैनल व्यस्त हो सकता है। ऐसा अक्सर तब होता है जब स्क्वेल्च बहुत कम (उदाहरण के लिए 0) पर सेट होता है, जिससे रेडियो को कभी खाली चैनल नहीं मिलता। स्क्वेल्च स्तर बढ़ाकर देखें।';
  }

  @override
  String get tabMessaging => 'संदेश';

  @override
  String get meshAllMessages => 'सभी MeshCore संदेश';

  @override
  String get meshConnectionMenu => 'MeshCore कनेक्शन...';

  @override
  String get meshConnectionTitle => 'MeshCore कनेक्शन';

  @override
  String get meshUser => 'MeshCore उपयोगकर्ता';

  @override
  String get meshGroup => 'समूह';

  @override
  String get meshAddGroupTitle => 'MeshCore समूह जोड़ें';

  @override
  String get meshName => 'नाम';

  @override
  String get meshPublicKey => 'सार्वजनिक कुंजी';

  @override
  String get meshPublicKeyHint => '64 हेक्साडेसिमल अंक';

  @override
  String get meshKnownUsers => 'MeshCore रेडियो को ज्ञात उपयोगकर्ता';

  @override
  String get meshInvalidPublicKey =>
      '64 अंकों की हेक्साडेसिमल सार्वजनिक कुंजी दर्ज करें।';

  @override
  String get meshInvalidName => 'एक नाम दर्ज करें।';

  @override
  String get meshGroupType => 'समूह का प्रकार';

  @override
  String get meshGroupPublic => 'सार्वजनिक';

  @override
  String get meshGroupHashtag => 'हैशटैग';

  @override
  String get meshGroupPrivate => 'निजी';

  @override
  String get meshGroupPublicHelp =>
      'सर्वविदित सार्वजनिक चैनल। इसे कोई भी पढ़ सकता है।';

  @override
  String get meshGroupHashtagHelp =>
      'प्रसारण में एन्क्रिप्टेड, लेकिन जो भी नाम जानता है या अनुमान लगा लेता है, वह इसे पढ़ सकता है।';

  @override
  String get meshGroupPrivateHelp =>
      'केवल वे लोग इसे पढ़ सकते हैं जिनके पास गुप्त कुंजी है। कुंजी निजी रूप से साझा करें।';

  @override
  String get meshDefaultFloodScope => 'डिवाइस का डिफ़ॉल्ट फ़्लड स्कोप';

  @override
  String get meshDefaultFloodScopeHelp =>
      'रेडियो के विज्ञापनों और फ़्लड किए गए सीधे संदेशों के लिए डिफ़ॉल्ट फ़्लड क्षेत्र सेट करता है। बिना स्कोप भेजने के लिए खाली छोड़ें।';

  @override
  String get meshRegionNameHint => 'क्षेत्र का नाम, जैसे #pt-lisboa';

  @override
  String get meshRegionScope => 'फ़्लड स्कोप';

  @override
  String get meshScopeDefault => 'डिवाइस का डिफ़ॉल्ट उपयोग करें';

  @override
  String get meshScopeRegion => 'क्षेत्र';

  @override
  String get meshScopeUnscoped => 'बिना स्कोप';

  @override
  String get meshRegionScopeHelp =>
      'स्कोप वाला संदेश केवल उन्हीं रिपीटर और प्राप्तकर्ताओं तक पहुँचता है जो इस क्षेत्र को पहचानते हैं। अन्य प्रतिभागियों वाला ही क्षेत्र नाम उपयोग करें।';

  @override
  String get meshScopeNameRequired => 'क्षेत्र का नाम दर्ज करें।';

  @override
  String get meshSecret => 'गुप्त कुंजी';

  @override
  String get meshSecretHint => '32 हेक्साडेसिमल अंक';

  @override
  String get meshInvalidSecret =>
      '32 अंकों की हेक्साडेसिमल गुप्त कुंजी दर्ज करें।';

  @override
  String get meshGenerate => 'बनाएँ';

  @override
  String get meshScan => 'स्कैन करें';

  @override
  String get meshScanning => 'स्कैन किया जा रहा है...';

  @override
  String get meshNoDevices =>
      'कोई MeshCore डिवाइस नहीं मिला। सुनिश्चित करें कि साथी रेडियो चालू है और किसी अन्य फ़ोन या कंप्यूटर से कनेक्ट नहीं है।';

  @override
  String get meshPin => 'PIN';

  @override
  String get meshPinHint =>
      'डिवाइस की स्क्रीन पर दिखाया जाता है, या स्क्रीन न होने पर 123456';

  @override
  String get meshPinSystemPrompt =>
      'पहली बार कनेक्ट करने पर आपका सिस्टम MeshCore डिवाइस पर दिखाया गया PIN माँगेगा (स्क्रीन न होने पर 123456)।';

  @override
  String get meshBluetooth => 'ब्लूटूथ';

  @override
  String get meshUsb => 'USB';

  @override
  String get meshWifi => 'वाई-फ़ाई';

  @override
  String get meshSerialPort => 'सीरियल पोर्ट';

  @override
  String get meshNoSerialPorts =>
      'कोई सीरियल पोर्ट नहीं मिला। MeshCore डिवाइस को USB केबल से कनेक्ट करें।';

  @override
  String get meshUsbHelp => 'MeshCore USB साथी फ़र्मवेयर आवश्यक है।';

  @override
  String get meshHost => 'होस्ट नाम या IP पता';

  @override
  String get meshTcpPort => 'पोर्ट';

  @override
  String get meshInvalidHost => 'एक मान्य होस्ट नाम या IP पता दर्ज करें।';

  @override
  String get meshInvalidPort => '1 से 65535 के बीच का पोर्ट दर्ज करें।';

  @override
  String get meshWifiHelp =>
      'MeshCore वाई-फ़ाई साथी फ़र्मवेयर आवश्यक है। डिफ़ॉल्ट पोर्ट 5000 है।';

  @override
  String get meshForgetPairing => 'पेयरिंग हटाएँ';

  @override
  String get meshSendAdvert => 'घोषणा भेजें';

  @override
  String get meshRefresh => 'रीफ़्रेश करें';

  @override
  String get meshAutoConnect => 'स्टार्टअप पर अपने-आप फिर से कनेक्ट करें';

  @override
  String get meshStatusDisconnected => 'डिस्कनेक्ट';

  @override
  String get meshStatusPairing => 'पेयर किया जा रहा है...';

  @override
  String get meshStatusConnecting => 'कनेक्ट किया जा रहा है...';

  @override
  String get meshStatusSyncing => 'सिंक किया जा रहा है...';

  @override
  String get meshStatusConnected => 'कनेक्ट है';

  @override
  String get meshStatusError => 'कनेक्शन विफल';

  @override
  String get meshDevice => 'डिवाइस';

  @override
  String get meshFirmware => 'फ़र्मवेयर';

  @override
  String get meshRadio => 'रेडियो';

  @override
  String get meshBattery => 'बैटरी';

  @override
  String get meshCopyPublicKey => 'सार्वजनिक कुंजी कॉपी करें';

  @override
  String get meshNotConnected => 'MeshCore कनेक्ट नहीं है।';

  @override
  String get meshTypeMessage => 'एक MeshCore संदेश लिखें...';

  @override
  String get meshInsertEmoji => 'इमोजी डालें';

  @override
  String get meshEmojiSmileys => 'चेहरे';

  @override
  String get meshEmojiNature => 'प्रकृति';

  @override
  String get meshEmojiObjects => 'वस्तुएँ';

  @override
  String get meshEmojiSymbols => 'चिह्न';

  @override
  String meshBytesLeft(int count) {
    return '$count बाइट शेष';
  }

  @override
  String get meshResend => 'फिर से भेजें';

  @override
  String get meshRemoveGroup => 'रेडियो से समूह हटाएँ';

  @override
  String get meshDirect => 'सीधा';

  @override
  String meshHops(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count हॉप',
      one: '1 हॉप',
    );
    return '$_temp0';
  }

  @override
  String meshActionFailed(String error) {
    return 'MeshCore: $error';
  }

  @override
  String get meshErrorSelectedRadioChanged =>
      'चयनित रेडियो बदल गया है। फिर से प्रयास करें।';

  @override
  String get meshErrorInvalidChannelIndex => 'चैनल इंडेक्स अमान्य है।';

  @override
  String get meshErrorNotPaired => 'डिवाइस पेयर नहीं है।';

  @override
  String get meshErrorMessageNotRetryable =>
      'यह संदेश अभी दोबारा नहीं भेजा जा सकता।';

  @override
  String get meshErrorHostAcceptTimeout =>
      'होस्ट द्वारा संदेश स्वीकार किए जाने की प्रतीक्षा का समय समाप्त हो गया।';

  @override
  String get meshAdvertSent => 'घोषणा भेजी गई।';

  @override
  String get meshPairingForgotten =>
      'पेयरिंग हटा दी गई। अगली बार कनेक्ट करते समय PIN दर्ज करें।';

  @override
  String get meshClearPrompt =>
      'सभी MeshCore संदेश साफ़ करें? यह क्रिया पूर्ववत नहीं की जा सकती।';

  @override
  String meshRemoveGroupPrompt(String name) {
    return 'MeshCore रेडियो से समूह \"$name\" हटाएँ? इसका संदेश इतिहास रखा जाएगा।';
  }

  @override
  String get meshDetailsTitle => 'MeshCore संदेश विवरण';

  @override
  String get meshDetailType => 'प्रकार';

  @override
  String get meshDirectMessage => 'सीधा संदेश';

  @override
  String get meshGroupMessage => 'समूह संदेश';

  @override
  String get meshDetailConversation => 'बातचीत';

  @override
  String get meshDetailFrom => 'प्रेषक';

  @override
  String get meshDetailTo => 'प्राप्तकर्ता';

  @override
  String get meshDetailKeyPrefix => 'कुंजी उपसर्ग';

  @override
  String get meshDetailTime => 'समय';

  @override
  String get meshDetailSenderTime => 'प्रेषक का समय';

  @override
  String get meshDetailRoute => 'मार्ग';

  @override
  String get meshDetailRegionScope => 'क्षेत्र स्कोप';

  @override
  String get meshRegionScopeUnknown => 'अज्ञात (मिलता हुआ पैकेट नहीं मिला)';

  @override
  String get meshRegionUnscoped => 'बिना स्कोप';

  @override
  String meshRegionScopedUnknown(String code) {
    return 'स्कोप किया गया (क्षेत्र अज्ञात; टैग $code)';
  }

  @override
  String get meshDetailDelivery => 'डिलीवरी';

  @override
  String get meshDetailLength => 'लंबाई';

  @override
  String meshDetailBytes(int count) {
    return '$count बाइट';
  }

  @override
  String get meshDetailMessage => 'संदेश';

  @override
  String get meshUnverified => 'असत्यापित';

  @override
  String get meshDeliveryPending => 'लंबित';

  @override
  String get meshDeliverySent => 'भेजा गया';

  @override
  String get meshDeliveryDelivered => 'डिलीवर हुआ';

  @override
  String get meshDeliveryFailed => 'विफल';

  @override
  String get meshDeliveryReceived => 'प्राप्त';

  @override
  String get vfoDialogTitle => 'फ़्रीक्वेंसी मोड';

  @override
  String get vfoDialogChannelMode => 'चैनल मोड';

  @override
  String get vfoDialogFrequency => 'फ़्रीक्वेंसी (MHz)';

  @override
  String get vfoDialogModulation => 'मॉड्यूलेशन';

  @override
  String get vfoDialogBandwidth => 'बैंडविड्थ';

  @override
  String get vfoDialogStep => 'स्टेप';

  @override
  String vfoDialogAllowed(String ranges) {
    return 'अनुमत: $ranges';
  }

  @override
  String get vfoDialogOutOfRange => 'रेडियो की अनुमत सीमा से बाहर';

  @override
  String get vfoDialogTune => 'ट्यून करें';

  @override
  String get vfoDialogExit => 'फ़्रीक्वेंसी मोड से बाहर निकलें';

  @override
  String get vfoDialogStepDown => 'स्टेप नीचे';

  @override
  String get vfoDialogStepUp => 'स्टेप ऊपर';

  @override
  String get vfoDialogSavedHeader => 'सहेजी गई फ़्रीक्वेंसी';

  @override
  String get vfoDialogSaveTooltip => 'वर्तमान फ़्रीक्वेंसी सहेजें';

  @override
  String get vfoDialogNoSaved => 'कोई सहेजी गई फ़्रीक्वेंसी नहीं';

  @override
  String get vfoDialogNameTitle => 'फ़्रीक्वेंसी का नाम';

  @override
  String get rpbSearchProgress => 'RepeaterBook पर खोज जारी है…';

  @override
  String rpbSearchFailed(String details) {
    return 'RepeaterBook खोज विफल: $details';
  }

  @override
  String get rpbNoResults =>
      'इस खोज के लिए कोई खुला और सक्रिय रिपीटर नहीं मिला।';

  @override
  String get rpbSearchButton => 'खोजें';

  @override
  String get rpbChooseArea => 'क्षेत्र चुनने के लिए खोजें दबाएँ।';

  @override
  String get rpbSearchListHint => 'रिपीटर की सूची देखने के लिए खोजें।';

  @override
  String get rpbSearchMapHint => 'मानचित्र पर स्टेशन देखने के लिए खोजें।';

  @override
  String get rpbToggleMap => 'मानचित्र पर स्टेशन दिखाएँ';

  @override
  String get rpbToggleList => 'आयातित चैनल दिखाएँ';

  @override
  String get rpbCourtesy => 'डेटा RepeaterBook.com से';

  @override
  String rpbWriteCount(int count) {
    return 'रेडियो में लिखें ($count)';
  }

  @override
  String get rpbConnectRadioHelp =>
      'चैनल प्रोग्राम करने के लिए रेडियो कनेक्ट करें।';

  @override
  String rpbResultsHeader(int count) {
    return 'RepeaterBook ($count)';
  }

  @override
  String get rpbAssign => 'चुने गए रिपीटर को चुने गए स्लॉट में असाइन करें';

  @override
  String get rpbSearchTitle => 'RepeaterBook खोजें';

  @override
  String get rpbCountry => 'देश';

  @override
  String get rpbCountryName => 'देश का नाम';

  @override
  String get rpbCountryExample => 'उदा. स्विट्ज़रलैंड';

  @override
  String get rpbStateProvince => 'राज्य / प्रांत';

  @override
  String get rpbStateExample => 'उदा. Virginia या VA';

  @override
  String get rpbCityOptional => 'शहर (वैकल्पिक)';

  @override
  String get rpbEnterCountry => 'देश दर्ज करें।';

  @override
  String get rpbEnterStateOrCity => 'राज्य/प्रांत या शहर दर्ज करें।';

  @override
  String get rpbOtherCountry => 'अन्य';

  @override
  String get rpbRepeater => 'रिपीटर';

  @override
  String get rpbDragToRadioChannel =>
      'तैयार करने के लिए रिपीटर को रेडियो चैनल पर खींचें।';

  @override
  String get vfoDialogNameLabel => 'नाम';

  @override
  String get vfoDialogDeleteTitle => 'फ़्रीक्वेंसी हटाएँ';

  @override
  String vfoDialogDeleteMessage(String name) {
    return '\"$name\" को सहेजी गई फ़्रीक्वेंसी से हटाएँ?';
  }

  @override
  String get vfoDialogWide => 'वाइड';

  @override
  String get vfoDialogNarrow => 'नैरो';

  @override
  String get webBbsUpload => 'फ़ाइल अपलोड करें';

  @override
  String get webBbsFontSize => 'फ़ॉन्ट का आकार';

  @override
  String get webBbsFontSmall => 'छोटा';

  @override
  String get webBbsFontMedium => 'मध्यम';

  @override
  String get webBbsFontLarge => 'बड़ा';

  @override
  String get webBbsCommand => 'कमांड लिखें और Enter दबाएँ';

  @override
  String get webBbsLogin => 'BBS से कनेक्ट करें';

  @override
  String get webBbsUseLight => 'लाइट थीम पर जाएँ';

  @override
  String get webBbsUseDark => 'डार्क थीम पर जाएँ';

  @override
  String get webBbsInvalidCallsign =>
      'मान्य कॉलसाइन डालें, जैसे W1AW या VE2ABC-7';

  @override
  String webBbsConnected(String callsign) {
    return '$callsign के रूप में कनेक्ट हैं';
  }

  @override
  String webBbsBytes(String size) {
    return '$size बाइट';
  }

  @override
  String webBbsTooLarge(String file, String size, String limit) {
    return 'फ़ाइल $file बहुत बड़ी है ($size, सीमा $limit)';
  }

  @override
  String webBbsUploading(String file, String size) {
    return '$file अपलोड हो रही है ($size)...';
  }

  @override
  String webBbsUploadHttpError(String status) {
    return 'अपलोड विफल (HTTP $status)';
  }

  @override
  String get webBbsUploadFailed => 'अपलोड विफल';

  @override
  String get webBbsConfirmClear => 'टर्मिनल का सारा टेक्स्ट साफ़ करें?';

  @override
  String get webLoginTitle => 'HTCommander रिमोट एक्सेस';

  @override
  String get webLoginPrompt =>
      'सेटिंग्स में तय किया गया वेब एक्सेस पासवर्ड डालें।';

  @override
  String get webLoginSubmit => 'लॉग इन करें';

  @override
  String get webLoginHttpsOnly =>
      'लॉग इन करने के लिए HTTPS पते का उपयोग करें। यह कनेक्शन एन्क्रिप्टेड नहीं है।';

  @override
  String get webLoginBusy => 'लॉगिन सेवा व्यस्त है। बाद में फिर कोशिश करें।';

  @override
  String get webLoginRateLimited =>
      'लॉगिन के बहुत ज़्यादा प्रयास हुए। बाद में फिर कोशिश करें।';

  @override
  String get webLoginWrongPassword => 'गलत पासवर्ड। फिर कोशिश करें।';

  @override
  String get webLoginSessionsFull =>
      'रिमोट सेशन की सीमा पूरी हो गई है। बाद में फिर कोशिश करें।';

  @override
  String get rpbErrorMissingToken =>
      'सेटिंग्स में RepeaterBook API टोकन डालें।';

  @override
  String get rpbErrorTimeout =>
      'RepeaterBook अनुरोध का समय समाप्त हो गया। कनेक्शन जाँचें और फिर कोशिश करें।';

  @override
  String get rpbErrorTooLarge =>
      'RepeaterBook का जवाब बहुत बड़ा था। खोज का दायरा कम करें।';

  @override
  String get rpbErrorNetwork => 'RepeaterBook से कनेक्ट नहीं हो पाया।';

  @override
  String get rpbErrorRateLimited =>
      'RepeaterBook को बहुत ज़्यादा अनुरोध भेजे गए। बाद में फिर कोशिश करें।';

  @override
  String get rpbErrorTokenRejected =>
      'RepeaterBook ने API टोकन अस्वीकार कर दिया। सेटिंग्स जाँचें।';

  @override
  String rpbErrorHttp(int code) {
    return 'RepeaterBook ने HTTP $code लौटाया।';
  }

  @override
  String get rpbErrorInvalidResponse =>
      'RepeaterBook का जवाब पढ़ा नहीं जा सका।';

  @override
  String winlinkErrorMissingChannel(String channel) {
    return 'रेडियो पर Winlink चैनल \"$channel\" उपलब्ध नहीं है।';
  }

  @override
  String get winlinkErrorInvalidCallsign =>
      'इस AX.25 सत्र के लिए कॉलसाइन मान्य नहीं है।';

  @override
  String get winlinkErrorRadioDisconnected =>
      'रेडियो डिस्कनेक्ट हो गया। Winlink सत्र समाप्त हो गया है।';

  @override
  String winlinkErrorTcpSend(String details) {
    return 'TCP भेजने में विफल: $details';
  }

  @override
  String winlinkErrorTcpConnect(String details) {
    return 'TCP कनेक्शन विफल: $details';
  }

  @override
  String winlinkErrorTcpReceive(String details) {
    return 'TCP प्राप्त करने में विफल: $details';
  }

  @override
  String winlinkErrorSession(String details) {
    return 'Winlink सत्र त्रुटि: $details';
  }

  @override
  String get winlinkErrorServerClosed =>
      'Winlink सत्र शुरू होने से पहले सर्वर ने बार-बार कनेक्शन बंद कर दिया। बाद में फिर कोशिश करें।';

  @override
  String get winlinkErrorMailTooLarge =>
      'प्राप्त Winlink ईमेल आकार सीमा से बड़ा है।';

  @override
  String get winlinkErrorChecksum => 'Winlink ईमेल चेकसम सत्यापन विफल हुआ।';

  @override
  String get winlinkErrorMailDecode => 'Winlink ईमेल डिकोड नहीं हो सका।';

  @override
  String get meshErrorSaveConversation =>
      'बातचीत की डिस्प्ले स्थिति सेव नहीं हो सकी।';

  @override
  String get meshErrorRemoveGroup => 'रेडियो समूह को हटा नहीं सका।';

  @override
  String get meshErrorPathFirmware =>
      'मल्टी-बाइट पाथ के लिए फ़र्मवेयर संस्करण 10 या नया चाहिए।';

  @override
  String get meshErrorContactMissing =>
      'संपर्क मौजूद नहीं है या उसकी पहचान स्पष्ट नहीं है।';

  @override
  String meshErrorSaveMessage(String details) {
    return 'संदेश सेव नहीं हो सका: $details';
  }

  @override
  String get tabTimeline => 'टाइमलाइन';

  @override
  String get timelineRowConversations => 'वार्तालाप';

  @override
  String get timelineRowTelemetry => 'टेलीमेट्री';

  @override
  String get timelineRowDirectMessages => 'सीधे संदेश';

  @override
  String get timelineRowUnknownChannel => 'कोई चैनल नहीं';

  @override
  String get timelineZoomIn => 'ज़ूम इन';

  @override
  String get timelineZoomOut => 'ज़ूम आउट';

  @override
  String get timelineNow => 'अभी';

  @override
  String get timelineFitAll => 'पूरा इतिहास दिखाएँ';

  @override
  String get timelineRefresh => 'रीफ़्रेश करें';

  @override
  String get timelineExpandAll => 'सभी विस्तृत करें';

  @override
  String get timelineCollapseAll => 'सभी संक्षिप्त करें';

  @override
  String get timelineUnavailable =>
      'टाइमलाइन को गतिविधि डेटाबेस की आवश्यकता है, जो यहाँ उपलब्ध नहीं है।';

  @override
  String get timelineLoading =>
      'आपके गतिविधि इतिहास को अनुक्रमित किया जा रहा है…';

  @override
  String get timelineEmpty =>
      'अभी तक कोई गतिविधि दर्ज नहीं हुई। Comms, APRS और MeshCore ट्रैफ़िक प्राप्त होते ही यहाँ दिखाई देगा।';

  @override
  String get timelineNoTracks =>
      'सभी ट्रैक छिपे हुए हैं। कोई ट्रैक दिखाने के लिए मेनू का उपयोग करें।';

  @override
  String timelineEventCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count घटनाएँ',
      one: '1 घटना',
    );
    return '$_temp0';
  }

  @override
  String get timelinePlay => 'चलाएँ';

  @override
  String get timelinePause => 'रोकें';

  @override
  String get timelineRecordingMissing => 'रिकॉर्डिंग फ़ाइल अब उपलब्ध नहीं है।';

  @override
  String get timelineViewPicture => 'चित्र देखें';

  @override
  String get timelineSent => 'भेजा गया';

  @override
  String get timelineReceived => 'प्राप्त';

  @override
  String get timelineZoomToEvent => 'घटना पर ज़ूम करें';

  @override
  String get timelineFrom => 'से';

  @override
  String get timelineTo => 'को';

  @override
  String get timelineChannel => 'चैनल';

  @override
  String get timelineDuration => 'अवधि';

  @override
  String get timelineKindMessage => 'संदेश';

  @override
  String get timelineKindBulletin => 'बुलेटिन';

  @override
  String get timelineKindAnnouncement => 'घोषणा';

  @override
  String get timelineKindTelemetry => 'टेलीमेट्री';

  @override
  String get timelineKindGroup => 'चैनल संदेश';

  @override
  String get timelineKindDirect => 'सीधा संदेश';

  @override
  String timelineShowTrack(String track) {
    return 'सभी $track घटनाएँ दिखाएँ';
  }

  @override
  String timelineError(String details) {
    return 'टाइमलाइन लोड नहीं हो सकी: $details';
  }
}
