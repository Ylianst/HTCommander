// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get sdrFeature => 'SDR (RTL-SDR)';

  @override
  String get sdrHost => 'rtl_tcp ホスト';

  @override
  String get sdrPort => 'TCP ポート';

  @override
  String get sdrTrustedNetwork =>
      'rtl_tcp は認証や暗号化を行いません。localhost または信頼できる LAN を使用してください。';

  @override
  String sdrConnectionError(String details) {
    return 'SDR 接続エラー: $details';
  }

  @override
  String get sdrZoomIn => '拡大';

  @override
  String get sdrZoomOut => '縮小';

  @override
  String get sdrReconnectOnStartup => '起動時に再接続';

  @override
  String get sdrInvalidValue => '有効な値を入力してください。';

  @override
  String get sdrSettings => 'SDR 設定';

  @override
  String get sdrVfoTracking => 'SDR の中心周波数に追従';

  @override
  String get sdrShowChannel => 'SDR に表示';

  @override
  String get sdrFrequencyCorrection => '周波数補正 (PPM)';

  @override
  String get sdrManualGain => 'チューナーゲイン手動調整';

  @override
  String get sdrGain => 'ゲイン (dB)';

  @override
  String get sdrDigitalAgc => 'デジタル AGC';

  @override
  String get sdrApply => '適用';

  @override
  String get sdrWaitingForIq => 'IQ サンプルを待機中...';

  @override
  String get sdrSetVfoA => 'VFO A に設定';

  @override
  String get sdrSetVfoB => 'VFO B に設定';

  @override
  String get sdrWaterfallHint =>
      '???????????????? RTL-SDR ??????? rtl_tcp ??????????????';

  @override
  String get sdrSourceUsb => 'USB ????';

  @override
  String get sdrSourceNetwork => 'rtl_tcp ????';

  @override
  String get sdrUsbDevice => '????';

  @override
  String get sdrUsbRefresh => '??';

  @override
  String get sdrUsbNoDevices => 'RTL-SDR ?????????????????????????????????';

  @override
  String get sdrUsbNeedsDriverWindows =>
      '???????? Windows ? WinUSB ???????????Zadig ???????\"Bulk-In, Interface (Interface 0)\" ????? WinUSB ????Replace Driver ??????????';

  @override
  String get sdrUsbDownloadZadig => 'Zadig ???????';

  @override
  String get sdrUsbNeedsPermission =>
      '????????????????HTCommander ? deb ??? rpm ????????????(??? USB ID 0bda:2838 ? udev ??????)?????????????????????';

  @override
  String get sdrUsbBusy => '??????????????????????';

  @override
  String get sdrUsbDisconnected => '?????????????';

  @override
  String get sdrOpenInSeparateWindow => 'SDR ????????????????';

  @override
  String get sdrFmChannels => 'FM チャンネル';

  @override
  String get sdrFmNoChannels => '保存済みの FM チャンネルはありません。';

  @override
  String get sdrFmAdd => 'FM チャンネルを追加';

  @override
  String get sdrFmEdit => 'FM チャンネルを編集';

  @override
  String get sdrFmSave => '保存';

  @override
  String get sdrFmSaveError => 'FM チャンネルを保存できませんでした。';

  @override
  String get sdrFmEnabled => 'チャンネルを有効にする';

  @override
  String get sdrFmMonitor => '音声をモニター';

  @override
  String get sdrFmStopMonitor => '音声モニターを停止';

  @override
  String get sdrFmNameRequired => 'チャンネル名を入力してください。';

  @override
  String get sdrFmReservedName => 'APRS は予約されているため Comms チャンネル名には使用できません。';

  @override
  String get sdrFmUsage => '用途';

  @override
  String get sdrFmNarrow => '狭帯域 FM';

  @override
  String get sdrFmWide => '広帯域 FM';

  @override
  String get sdrFmAfsk1200 => 'Comms (AFSK 1200)';

  @override
  String get sdrFmPsk2400 => 'Comms (PSK 2400)';

  @override
  String get sdrFmOutOfRange => '受信範囲外';

  @override
  String get sdrFmCapacity => 'アクティブチャンネル数が上限に達しました';

  @override
  String get sdrFmSquelched => 'スケルチでミュート中';

  @override
  String get sdrFmListening => '受信中';

  @override
  String get meshBlocked => 'ブロック済み';

  @override
  String get meshBlockStation => '局をブロック';

  @override
  String get meshUnblockStation => '局のブロックを解除';

  @override
  String get meshNoBlockedStations => 'ブロックした局はありません';

  @override
  String get meshUserShort => 'ユーザー';

  @override
  String get meshReply => '返信';

  @override
  String get meshReact => 'リアクション';

  @override
  String get meshReplyConversationChanged =>
      'チャットが変更されました。返信するには、現在のチャットでメッセージのメニューを開いてください。';

  @override
  String get meshHideChat => 'チャットを非表示';

  @override
  String get meshHideChatPrompt =>
      'このチャットを一覧から非表示にしますか？連絡先とメッセージ履歴は保持されます。新しいメッセージを受信すると再表示されます。';

  @override
  String get meshRetries => '再試行';

  @override
  String get meshHeardRepeats => '受信した再送';

  @override
  String get meshInvalidValue => '有効な値を入力してください。';

  @override
  String get meshRadioTools => '無線機ツール';

  @override
  String get meshRouting => 'ルーティング';

  @override
  String get meshAutoRoute => '自動（学習した経路、その後フラッド）';

  @override
  String get meshFloodRoute => 'フラッド';

  @override
  String get meshDirectRoute => '直接（ホップなし）';

  @override
  String get meshManualRoute => '手動経路';

  @override
  String get meshPathHex => 'ホップのハッシュ（16進数）';

  @override
  String get meshHashWidth => 'ホップごとのバイト数';

  @override
  String get meshRouteHistory => '最近の経路';

  @override
  String get meshStats => '統計';

  @override
  String get meshTelemetry => 'テレメトリー';

  @override
  String get meshPackets => 'パケット';

  @override
  String get meshPacketCapture => '受信パケットを記録';

  @override
  String get meshPacketCaptureHelp =>
      'このダイアログが開いている間、受信パケットを最大100件保持します。データには名前や位置が含まれる場合があります。ディスクへの保存や復号は行いません。';

  @override
  String get meshRadioChangeWarning =>
      '変更はすぐに適用され、他のノードとの接続が切れる場合があります。地域で許可された周波数と送信出力を使用してください。コマンドが失敗しても以前の変更は適用済みの場合があります。再試行前に更新してください。';

  @override
  String get meshRadioReboot => '無線機を再起動';

  @override
  String get meshSyncClock => '時刻を同期';

  @override
  String get meshAllowNone => '誰にも許可しない';

  @override
  String get meshAllowContacts => '連絡先ごとの権限';

  @override
  String get meshAllowAll => '全員';

  @override
  String get meshLocationAdvert => '広告に位置を含める';

  @override
  String get meshAutoAdd => '検出したノードを自動追加';

  @override
  String get meshOverwrite => '満杯のとき最古の項目を上書き';

  @override
  String get meshPathToolsHelp =>
      '自動は学習した経路と最後のフラッド再試行を維持します。明示的な設定はすべての再試行に適用されます。手動経路はホップごとに完全な1～3バイトのハッシュを使用します。曖昧な接頭辞はノードの確認済み識別情報ではありません。';

  @override
  String get meshNoiseFloor => 'ノイズフロア（dBm）';

  @override
  String get meshTxAirtime => '送信時間（s）';

  @override
  String get meshRxAirtime => '受信時間（s）';

  @override
  String get meshUptime => '稼働時間（s）';

  @override
  String get meshBase => '基本';

  @override
  String get meshEnvironment => '環境';

  @override
  String get meshStorage => 'ストレージ';

  @override
  String get meshManage => '連絡先とチャンネル';

  @override
  String get meshDiscovery => '検出';

  @override
  String get meshScanNearby => '周辺をスキャン';

  @override
  String get meshSavedContacts => '無線機の連絡先';

  @override
  String get meshSaveToRadio => '無線機に保存';

  @override
  String get meshCopyLink => 'リンクをコピー';

  @override
  String get meshShowChannelQr => 'QRコードを表示';

  @override
  String get meshChannelActions => 'チャンネル操作';

  @override
  String get meshContactActions => '??????';

  @override
  String get meshChannelQrWarning =>
      'このコードを持っている人は誰でも、チャンネルのメッセージを読んだり送信したりできます。';

  @override
  String get meshBroadcastContact => '連絡先をブロードキャスト';

  @override
  String get meshImportLink => 'リンクをインポート';

  @override
  String get meshLink => 'MeshCoreリンク';

  @override
  String get meshHistorySearch => '履歴を検索';

  @override
  String get meshLoadOlder => '以前のメッセージを読み込む';

  @override
  String get meshSearchHint => 'メッセージ本文または送信者を検索';

  @override
  String get meshNoResults => '一致するメッセージはありません';

  @override
  String get meshWrongRadio => 'このメッセージは別のコンパニオン無線機のものです。';

  @override
  String get meshRemoveRadioContactPrompt =>
      'この連絡先を現在の無線機から削除しますか？共有アドレス帳とメッセージ履歴は保持されます。この無線機は連絡先を自動的に再追加しません。';

  @override
  String meshUnreadCount(int count) {
    return '未読 $count 件';
  }

  @override
  String get sstvReportTitle => 'SSTV信号レポート';

  @override
  String get sstvReportCompletion => 'デコード済み行数';

  @override
  String get sstvReportComplete => '完了';

  @override
  String get sstvReportPartial => '部分受信';

  @override
  String get sstvReportAudioDuration => '測定した音声';

  @override
  String get sstvReportSampleRate => 'サンプルレート';

  @override
  String get sstvReportRms => 'RMS音声レベル';

  @override
  String get sstvReportPeak => 'ピーク音声レベル';

  @override
  String get sstvReportClipping => 'フルスケールサンプル';

  @override
  String get sstvReportSyncCount => '受理した同期パルス';

  @override
  String get sstvReportOffset => '平均同期周波数オフセット';

  @override
  String get sstvReportTiming => 'RMS同期タイミング誤差';

  @override
  String get sstvReportSilence => '無音 (-inf dBFS)';

  @override
  String get settingsAprsIsBulletins => '掲示とアナウンスを受信';

  @override
  String get aprsAllBulletins => 'すべての掲示';

  @override
  String get aprsBulletins => '掲示';

  @override
  String get aprsBulletinCleared => '掲示を消去';

  @override
  String get aprsBulletinReadOnly => '放送通知 - 読み取り専用';

  @override
  String get aprsPostBulletinMenu => '掲示を投稿...';

  @override
  String get aprsPostBulletinTitle => 'APRS 掲示を投稿';

  @override
  String get aprsPostBulletin => '投稿';

  @override
  String get aprsBulletinType => '種類';

  @override
  String get aprsBulletinTypeGeneral => '一般掲示';

  @override
  String get aprsBulletinTypeGroup => 'グループ掲示';

  @override
  String get aprsBulletinTypeAnnouncement => '告知';

  @override
  String get aprsBulletinLine => '行';

  @override
  String get aprsBulletinGroup => 'グループ';

  @override
  String get aprsBulletinText => '本文';

  @override
  String get aprsClearBulletinMenu => '掲示を消去...';

  @override
  String get aprsClearBulletinTitle => 'APRS 掲示を消去';

  @override
  String get aprsClearBulletinHelp => '空の掲示を送信し、受信局で選択した行を消去します。';

  @override
  String aprsBulletinBytes(int count) {
    return '$count/67 バイト';
  }

  @override
  String get aprsBulletinSendVia => '送信経路';

  @override
  String aprsBulletinAddress(String address) {
    return '自局のコールサインから $address 宛に送信';
  }

  @override
  String get aprsBulletinHelp => '掲示は 1 回だけ送信され、応答確認はありません。同じ行を再投稿すると置き換えられます。';

  @override
  String get aprsBulletinTooLong => '掲示の本文は 67 バイト以内にしてください。';

  @override
  String get otaSendBeacon => 'ビーコンを送信';

  @override
  String get aprsWinlinkCommands => 'APRSLinkコマンド';

  @override
  String get aprsJokeCommands => 'JOKEコマンド';

  @override
  String get aprsWinlinkListMail => '未読メール一覧';

  @override
  String get aprsWinlinkReadMail => 'メールを読む';

  @override
  String get aprsWinlinkGateways => '近くのゲートウェイを3件検索';

  @override
  String get aprsWinlinkAliases => 'メール別名一覧';

  @override
  String get aprsWinlinkHelp => 'ヘルプ';

  @override
  String get aprsWinlinkInfo => 'サービス情報';

  @override
  String get aprsWinlinkLogoff => 'ログアウト';

  @override
  String get aprsWinlinkMessageNumber => '最新のL一覧のメッセージ番号';

  @override
  String get aprsWinlinkReplaceDraft =>
      '現在の下書きが置き換わります。コマンドを確認してから送信を押してください。自動送信はしません。';

  @override
  String get aprsWinlinkPrepareResponse => 'ログイン応答を準備';

  @override
  String get aprsWinlinkPasswordRequired =>
      'まず設定でWinlinkパスワードを設定してください。ホスト型ブラウザーではホストアプリで応答を準備してください。ホストのパスワードはブラウザーには共有されません。';

  @override
  String get aprsWinlinkInvalidPassword =>
      '保存済みのWinlinkパスワードがこの要求には短すぎるか、指定された文字をAPRSで送信できません。設定でパスワードを確認してください。';

  @override
  String get otaCommands => 'OTAコマンド';

  @override
  String otaGridCenterTitle(String grid) {
    return '$grid - グリッドの中心（概算）';
  }

  @override
  String otaInfoQsos(int count) {
    return '確認済みQSO: $count';
  }

  @override
  String otaInfoWaiting(int count) {
    return 'QSL待ち: $count';
  }

  @override
  String otaInfoPoints(int count) {
    return 'ポイント: $count';
  }

  @override
  String get otaStartPosition => '運用開始時の位置（現在地ではありません）';

  @override
  String get otaNoPosition => '位置の報告なし';

  @override
  String get otaTitle => 'APRS OTA';

  @override
  String get otaCollapse => 'OTAツールを折りたたむ';

  @override
  String get otaExpand => 'OTAツールを展開';

  @override
  String get otaCheckSetup => '設定を確認';

  @override
  String get otaFindOps => '運用を検索';

  @override
  String get otaHost => '運用を開始';

  @override
  String get otaChase => '交信を試みる';

  @override
  String get otaDetails => '詳細';

  @override
  String get otaBeaconSettings => 'ビーコン設定';

  @override
  String get otaHandbook => 'ハンドブック';

  @override
  String get otaMyActivity => '自分の活動';

  @override
  String get otaEndOp => '運用を終了';

  @override
  String get otaViewOp => '運用を表示';

  @override
  String get otaOnAir => '無線で報告された運用';

  @override
  String get otaGuide =>
      'コマンドはこのOTAスレッド内に留まります。CHASEには位置レポートが必要です。運用局のQSLで交信が完了します。APRS ACKは配信の確認であり、QSOの確認ではありません。問い合わせは手動で行い、ボットのレート制限を共有します。';

  @override
  String get otaPositionHelp =>
      '同じコールサインとSSIDから5分以内にネイティブのAPRS位置レポートを送信してください。手入力のグリッドは無効です。運用するにはコマンドとビーコンの両方がRF経由でOTAに届く必要があります。ビーコンのパスを別途確認してください。位置情報は公開されます。';

  @override
  String otaWaitingPosition(String station) {
    return '$stationの位置を待機中（受付時間は5分間、配信が遅れる場合があります）';
  }

  @override
  String otaWaitingQsl(String station) {
    return '$stationとの交信を試行中：運用局のQSLを待機中';
  }

  @override
  String otaPendingQsl(String station) {
    return '$stationから中継：あなたのQSLを待機中';
  }

  @override
  String otaConfirmed(String station) {
    return '$stationがQSOを確認';
  }

  @override
  String otaHosting(String station) {
    return '運用中：$station';
  }

  @override
  String otaNotHosting(String station) {
    return '$stationは現在運用していません';
  }

  @override
  String otaMinutes(int minutes) {
    return '残り約$minutes分';
  }

  @override
  String otaTimer(int minutes, int cap) {
    return 'OTAによる残り時間は$minutes分、2時間の上限まで$cap分';
  }

  @override
  String otaStats(int qsos, int waiting, int points) {
    return '$qsos QSO、QSL待ち$waiting件、$pointsポイント';
  }

  @override
  String otaPages(int received, int pages, int shown, int total) {
    return '$received/$pagesページ受信、$shown/$total局を表示';
  }

  @override
  String get otaNoneReported => 'この応答には局の報告がありません';

  @override
  String get otaUncertain => '応答ページに矛盾があります。この一覧を使用する前に更新してください。';

  @override
  String get otaStale => '状態が古い可能性があります。更新を要求してください';

  @override
  String get otaOpenFailed => 'APRS OTAのウェブサイトを開けませんでした。';

  @override
  String get otaPrepareCommand => 'OTAコマンドを準備';

  @override
  String get otaCommand => 'OTAへのメッセージ';

  @override
  String get otaCommandHelp =>
      'コマンドを編集するか挨拶を追加してください。「コマンドを使用」で入力欄に挿入し、準備ができたら「送信」を押してください。';

  @override
  String get otaUseCommand => 'コマンドを使用';

  @override
  String get otaReplaceDraft => 'このコマンドを使用すると現在の下書きが置き換わります。';

  @override
  String get otaBlastWarning =>
      'BLASTは共有RFチャネルで多数のメッセージを送信します。本文を追加し、必要最小限の使用に留めてください。';

  @override
  String get otaDoneWarning =>
      '運用中は、別の運用局のコールサインを追加しても、DONEは常に自局の運用を終了します。終了の挨拶は保存され、交信を試みている局には送信されません。';

  @override
  String get otaRfRequired =>
      'HOSTと運用局のQSLはRFのみを使用します。接続済みで利用可能なAPRS無線機が必要です。インターネットへの切り替えはありません。ビーコンの経路は独立しています。';

  @override
  String get otaUnavailable =>
      'OTA送信は利用できません。コールサイン、無線機、送信許可、選択したリンクを確認してください。';

  @override
  String get otaSingleMessage =>
      'OTAコマンドは1つのAPRSメッセージに収める必要があります。本文を短くしてください。コマンドは分割できません。';

  @override
  String otaCooldown(int seconds) {
    return 'OTA問い合わせ・コマンドの待機時間：約$seconds秒お待ちください。他のクライアントもボットの利用枠を消費する場合があります。';
  }

  @override
  String get mapWeatherRadar => '気象レーダー（米国）';

  @override
  String get mapLayers => 'レイヤー';

  @override
  String get mapLayerTracks => 'APRS軌跡';

  @override
  String get mapLayerAirplanes => '航空機';

  @override
  String get mapLayerAprsIs => 'APRS-IS';

  @override
  String get mapLayerAprsRf => 'APRS-RF';

  @override
  String get mapLayerWinlinkGateways => 'Winlink ゲートウェイ';

  @override
  String get mapLayerMeshCore => 'MeshCore 局';

  @override
  String get mapWeatherRadarLoading => 'レーダーを読み込み中...';

  @override
  String get mapWeatherRadarOffline => 'オフラインモードではレーダーを非表示';

  @override
  String get mapWeatherRadarPaused => 'レーダーは一時停止中';

  @override
  String get mapWeatherRadarUnavailable => 'レーダーを取得できません。5分ごとに再試行';

  @override
  String get mapWeatherRadarStale => '15分以上前のレーダーのため非表示';

  @override
  String get mapWeatherRadarTilesUnavailable => '一部のレーダータイルを取得できません';

  @override
  String get mapWeatherRadarRefreshFailed => '更新失敗。前回のレーダーを表示中';

  @override
  String mapWeatherRadarTime(String time) {
    return '観測：$time UTC';
  }

  @override
  String get mapWeatherRadarOpacity => '不透明度';

  @override
  String get mapWeatherRadarLegend => 'NEXRAD基本反射強度の凡例（dBZ）';

  @override
  String get commsTransferFile => 'ファイルを転送...';

  @override
  String get fileTransferChoose => 'ファイルを選択';

  @override
  String get fileTransferCallsign => '宛先コールサイン（SSIDを含む）';

  @override
  String get fileTransferTransmit => '送信';

  @override
  String get fileTransferAccept => '承諾';

  @override
  String get fileTransferReject => '拒否';

  @override
  String get fileTransferResume => '再開';

  @override
  String get fileTransferSave => 'ファイルを保存...';

  @override
  String get fileTransferWarning =>
      'AX.25上のPACSATを使用します。まず相手局と専用のパケット周波数を取り決めてください。共有APRSチャネルでファイルを転送しないでください。ファイルサイズの上限：64 KiB。';

  @override
  String get fileTransferQueued => '送信待ち';

  @override
  String get fileTransferOutgoingOffer => '承諾を待機中';

  @override
  String get fileTransferIncomingOffer => 'ファイル転送の申し出';

  @override
  String get fileTransferReceiving => '受信中';

  @override
  String get fileTransferSending => '送信中';

  @override
  String get fileTransferVerifying => '検証・保存中';

  @override
  String get fileTransferCompleted => '完了';

  @override
  String get fileTransferRejected => '拒否されました';

  @override
  String get fileTransferCanceled => 'キャンセル済み';

  @override
  String get fileTransferCancelNote => 'すでに無線機に渡されたパケットは送信される場合があります。';

  @override
  String get fileTransferNoResponse => '応答なし';

  @override
  String get fileTransferPaused => '一時停止中';

  @override
  String get fileTransferExpired => '申し出の期限切れ';

  @override
  String get fileTransferFailed => '失敗';

  @override
  String fileTransferSize(int original, int sent) {
    return '元のサイズ$originalバイト / 無線送信$sentバイト';
  }

  @override
  String fileTransferProgress(int done, int total) {
    return '$done / $totalバイト確認済み';
  }

  @override
  String fileTransferError(String detail) {
    return 'ファイル転送：$detail';
  }

  @override
  String get fileTransferTooLarge => 'ファイルが64 KiBを超えています';

  @override
  String get fileTransferUnconfirmed => 'キュー登録の確認がありません。再送信する前にチャットを確認してください。';

  @override
  String fileTransferSelectedFile(String name, int size) {
    return '$name（$sizeバイト）';
  }

  @override
  String get aprsOutbox => 'APRS送信トレイ';

  @override
  String get aprsLinkAutomatic => '自動';

  @override
  String get aprsLinkRfOnly => 'RFのみ';

  @override
  String get aprsLinkInternetOnly => 'インターネットのみ';

  @override
  String get aprsLinkBoth => 'RF + インターネット';

  @override
  String get aprsObservations => '受信観測';

  @override
  String get aprsObservationsHelp => '最新1,000件のデコーダー観測。履歴は現在のRF到達性の根拠にはなりません。';

  @override
  String get aprsObservationDirect => '直接RF受信';

  @override
  String get aprsObservationDigipeated => 'デジピーター経由';

  @override
  String get aprsObservationThirdParty => '第三者パケット';

  @override
  String get aprsObservationLoopback => 'ループバック';

  @override
  String get aprsObservationInvalid => '無効なAPRS';

  @override
  String get aprsObservationLive => 'リアルタイム';

  @override
  String get aprsObservationHistory => '履歴';

  @override
  String get aprsObservationPending => '未保存';

  @override
  String get aprsObservationSameDecoder => '同一リンクでの再デコード';

  @override
  String get aprsObservationOtherDecoder => '同一リンクの別デコーダー';

  @override
  String aprsObservationStorageError(String detail) {
    return '観測アーカイブエラー: $detail';
  }

  @override
  String get aprsQueueUnconfirmed =>
      '登録確認を受信できませんでした。下書きは保存されています。再送前に送信トレイを確認してください。';

  @override
  String get aprsOutboxEmpty => '送信APRSメッセージはありません';

  @override
  String get aprsDeliveryQueued => '待機中';

  @override
  String get aprsDeliverySent => '送信処理に渡しました';

  @override
  String get aprsDeliveryDigipeated => 'デジピーター経由で受信';

  @override
  String get aprsDeliveryDelivered => '受信確認済み';

  @override
  String get aprsDeliveryRejected => '拒否されました';

  @override
  String get aprsDeliveryFailed => '受信確認なし';

  @override
  String get aprsDeliveryPaused => '一時停止中';

  @override
  String get aprsDeliveryStopped => '停止';

  @override
  String get aprsRetryResume => '再試行 / 再開';

  @override
  String get aprsStopRetries => '再試行を停止';

  @override
  String get aprsStopNote =>
      '送信処理への引き渡しは配信の証明ではありません。停止すると再試行を防ぎますが、引き渡し済みのコピーは送信される場合があります。';

  @override
  String get aprsRetrySettings => '新しいメッセージの再試行設定';

  @override
  String get aprsRetryAttempts => '合計試行回数';

  @override
  String get aprsRetrySeconds => '基本待機時間（秒）';

  @override
  String get aprsEmptyMessage => 'APRSメッセージを入力してください。';

  @override
  String get aprsControlChars => 'APRSメッセージには改行やタブなどの制御文字を含められません。';

  @override
  String get aprsReservedText => 'APRSの本文に波括弧、縦棒、チルダは使えません。';

  @override
  String get aprsTooLong => 'APRSメッセージは20分割までです。';

  @override
  String get aprsInvalidAddress => 'APRSのコールサイン、宛先、経路が無効です。';

  @override
  String aprsSendFailed(String detail) {
    return 'APRS要求に失敗しました: $detail';
  }

  @override
  String get tipsTitle => 'ヒント';

  @override
  String get tipsShowOnStart => '起動時に表示';

  @override
  String get tipsPrevious => '前へ';

  @override
  String get tipsNext => '次へ';

  @override
  String get tipsDone => '完了';

  @override
  String get tipsTodo => '未完了';

  @override
  String tipsOpenSettings(String tab) {
    return '設定 / $tabを開く';
  }

  @override
  String tipsOpenFeature(String feature) {
    return '$featureを開く';
  }

  @override
  String tipsPosition(int current) {
    return 'ヒント #$current';
  }

  @override
  String get tipsLicenseTitle => 'HTCommanderの送信機能を有効にする';

  @override
  String get tipsLicenseBody =>
      'アマチュア無線の免許をお持ちの場合は、設定 / ライセンスでコールサインを入力し、0～15の局IDを選択してください。「このアプリケーションによる送信を許可」を選択して保存すると、メッセージ、Winlinkメール、ターミナル、BBSなどの送信機能が使えるようになります。免許で許可されている場合にのみ送信を有効にしてください。';

  @override
  String get tipsWinlinkTitle => 'Winlinkメールを設定する';

  @override
  String get tipsWinlinkBody =>
      '自分のコールサインでWinlink.orgのアカウントを作成し、設定 / WinlinkにWinlinkアカウントのパスワードを入力して保存してください。コールサインと送信許可が設定されていると、メールタブが有効になります。WinlinkのパスワードはAPRS-ISのパスコードとは異なります。';

  @override
  String get tipsAprsIsTitle => 'インターネット経由でAPRSに接続する';

  @override
  String get tipsAprsIsBody =>
      '設定 / APRSでAPRS-ISを有効にし、サーバーの地域を選択して、免許を受けたコールサインのAPRS-ISパスコードを入力してください。受信範囲を選択して保存します。APRS-ISを使えば、近くに無線ゲートウェイがなくても、インターネット経由で周辺の局を確認したり、APRSメッセージをやり取りしたりできます。';

  @override
  String get tipsPushTitle => 'APRSのプッシュ通知を受け取る';

  @override
  String get tipsPushBody =>
      'AndroidまたはiOSでは、まず有効なパスコードでAPRS-ISを有効にしてください。次に設定 / APRSでAPRSクラウド通知を有効にし、通知の許可を求められたら許可します。アプリがバックグラウンドにあるときも、自局宛てのメッセージを通知で受け取れるようになります。この機能はデスクトップ版とWeb版では利用できません。';

  @override
  String get tipsSatelliteTitle => '衛星モードを試す';

  @override
  String get tipsSatelliteBody =>
      '設定 / アプリケーションで衛星のサポートを有効にすると、衛星タブが表示されます。設定 / ライセンスで位置を設定するかGPSを使用すると、自局に合わせた衛星通過予測が得られます。衛星タブを開いて、今後の通過や対応する無線機の追尾機能を確認してください。';

  @override
  String get tipsFccTitle => '米国のアマチュア無線コールサインをオフラインで検索する';

  @override
  String get tipsFccBody =>
      'ヘルプメニューからコールサイン検索を開き、FCCのコールサインデータベースをダウンロードしてください。インターネットに接続していなくても、米国のアマチュア無線局を検索できます。最近の免許変更を反映するため、データベースを最新の状態に保ってください。オフラインデータベースのダウンロードはネイティブアプリで利用でき、Webブラウザーでは利用できません。';

  @override
  String get tipsGatewaysTitle => 'Winlinkゲートウェイをオフラインで探す';

  @override
  String get tipsGatewaysBody =>
      'インターネットが使えない場所へ出かける前に、設定 / WinlinkでWinlinkゲートウェイのオフライン一覧をダウンロードしてください。地図で「Winlink ゲートウェイを表示」を有効にすると、近くのゲートウェイと周波数を確認できます。対応するゲートウェイを選択してメールを同期してください。ダウンロードにはインターネット接続が必要で、Web版では利用できません。';

  @override
  String get tipsSpeechTitle => '受信した音声を文字にする';

  @override
  String get tipsSpeechBody =>
      '音声に対応するプラットフォームでは、設定 / 通信を開いて音声認識を設定してください。デスクトップでは認識モデルを選択してダウンロードし、言語を選びます。Androidは端末内の音声認識を使用します。通信タブで音声認識を有効にして無線音声を受信すると、文字起こしを確認できます。利用可否は端末によって異なり、Web版とiOSでは対応していません。';

  @override
  String get tipsFirstMailTitle => '最初のWinlinkメールを送信する';

  @override
  String get tipsFirstMailBody =>
      'Winlinkアカウントの設定後、メールを開いて短いテストメールを作成してください。送信待ちにしてから、対応するWinlinkゲートウェイで同期します。地図でゲートウェイを選択してメールの同期を開始することもできます。無線での転送を速くするため、メッセージや添付ファイルは小さくしてください。';

  @override
  String get tipsWeatherTitle => 'APRSで気象レポートを取得する';

  @override
  String get tipsWeatherBody =>
      'コールサインと送信許可を設定したら、APRSタブのメニューで「気象レポートを要求」を選択してください。位置、時刻、レポートの種類を選び、WxBotにリクエストを送信します。APRS-ISまたは無線ゲートウェイを通じてサービスに届くAPRS経路が必要です。返信はAPRSメッセージとして表示されます。';

  @override
  String get tipsSmsTitle => 'APRSでSMSを送信する';

  @override
  String get tipsSmsBody =>
      'APRSタブのメニューでAPRS SMSを選択してください。対応する電話番号と短いメッセージを入力します。受信者はSMSダイアログ内のリンクから、事前にゲートウェイサービスの利用に同意する必要があります。サービスに届くAPRS経路が必要です。対応国や電話番号の形式はダイアログに説明されています。';

  @override
  String get tipsLocationTitle => '自局の位置を設定する';

  @override
  String get tipsLocationBody =>
      '設定 / ライセンスで位置を手動指定するか、利用可能なGPSソースを選択してください。正しい位置を設定すると、APRS地図、近くのゲートウェイの検索、衛星通過予測をより便利に使えます。移動したときは手動設定の位置を更新してください。';

  @override
  String get tipsContactsTitle => '便利な局を連絡先に保存する';

  @override
  String get tipsContactsBody =>
      'よくメッセージを送ったり接続したりする局を連絡先に保存してください。便利なAPRS局、Winlinkゲートウェイ、パケット無線局を登録すれば、コールサインを入力し直さずにすぐ見つけられます。';

  @override
  String get tipsPacketsTitle => '無線で何が起きているか確認する';

  @override
  String get tipsPacketsBody =>
      'パケットを開いて、受信したパケット通信やデコードされたデータを確認してください。APRSの学習や無線接続のトラブルシューティングに役立ちます。受信のみで聞く場合は、送信を有効にする必要はありません。';

  @override
  String get commsOriginalSpeech => '元の音声認識結果';

  @override
  String commsSpeechDiagnostics(int queueMs, int decodeMs) {
    return '音声文字起こし: 待機中の音声 $queueMs ms、最後のデコード $decodeMs ms';
  }

  @override
  String get settingsCustomMapEnabled => 'カスタム地図ソースを使用';

  @override
  String get settingsCustomMapUrl => '地図タイルのURL';

  @override
  String get settingsCustomMapAttribution => '出典表記（任意）';

  @override
  String get settingsCustomMapHelp =>
      'Web MercatorのラスターXYZタイルURL（PNG、JPEG、WebP）を使用してください。提供元の出典表記と利用規約に従い、許可されている場合のみオフライン地図をダウンロードしてください。WebではサーバーがCORSを許可する必要があり、HTTPSページにはHTTPSタイルが必要です。カスタムタイルはダークモードでも元の色を保持します。';

  @override
  String get settingsCustomMapInvalid =>
      '例に示す3つの座標プレースホルダーをすべて含む有効なHTTP/HTTPSラスターXYZ URLを入力してください。HTTPSページにはHTTPSタイルが必要です。';

  @override
  String get mapDownloadFailed =>
      '地図のダウンロードに失敗しました。一部のタイルがキャッシュされていない可能性があります。デバッグタブを確認して再試行してください。';

  @override
  String get appTitle => 'Handi-Talkie Commander';

  @override
  String get menuFile => 'ファイル';

  @override
  String get menuConnect => '接続...';

  @override
  String get menuDisconnect => '切断';

  @override
  String get menuSettings => '設定...';

  @override
  String get menuExit => '終了';

  @override
  String get menuRadios => '無線機';

  @override
  String get menuDualWatch => 'デュアルワッチ';

  @override
  String get menuScan => 'スキャン';

  @override
  String get menuRegions => 'リージョン';

  @override
  String get menuFmRadio => 'FMラジオ...';

  @override
  String get menuExportChannels => 'チャンネルをエクスポート...';

  @override
  String get menuImportChannels => 'チャンネルをインポート...';

  @override
  String get menuMacRadio => '無線機';

  @override
  String get menuMacDisplay => '表示';

  @override
  String get fmRadioTitle => 'FMラジオ';

  @override
  String fmRadioMhz(String value) {
    return '${value}MHz';
  }

  @override
  String get fmRadioOff => 'オフ';

  @override
  String get fmRadioPowerTooltip => 'FMラジオのオン/オフ';

  @override
  String get radioPowerTooltip => '無線機のオン/オフ';

  @override
  String get radioPoweredOff => '無線機はオフです';

  @override
  String get fmRadioSeekDownTooltip => '下方向にシーク';

  @override
  String get fmRadioStepDownTooltip => '周波数を下げる';

  @override
  String get fmRadioStopTooltip => 'オフにする';

  @override
  String get fmRadioStepUpTooltip => '周波数を上げる';

  @override
  String get fmRadioSeekUpTooltip => '上方向にシーク';

  @override
  String get fmRadioStationsHeader => 'お気に入りの放送局';

  @override
  String get fmRadioAddStationTooltip => '現在の周波数を追加';

  @override
  String get fmRadioNoStations => 'お気に入りの放送局がありません';

  @override
  String get fmRadioStationNameLabel => '放送局名';

  @override
  String get fmRadioRenameTitle => '放送局名';

  @override
  String get fmRadioDeleteTitle => '放送局を削除';

  @override
  String fmRadioDeleteMessage(String name) {
    return '「$name」をお気に入りの放送局から削除しますか？';
  }

  @override
  String get commonClose => '閉じる';

  @override
  String get commonCancel => 'キャンセル';

  @override
  String get commonOk => 'OK';

  @override
  String get stationConnectErrorTitle => '接続できません';

  @override
  String get stationConnectErrorEdit => '連絡先を編集';

  @override
  String stationConnectErrorRegion(String region) {
    return 'この連絡先に設定されたリージョン「$region」が無線機で見つかりませんでした。連絡先を編集しますか？';
  }

  @override
  String stationConnectErrorChannel(String channel) {
    return 'この連絡先に設定されたチャンネル「$channel」が無線機で見つかりませんでした。連絡先を編集しますか？';
  }

  @override
  String get stationConnectErrorNoChannel =>
      'この連絡先にはチャンネルが設定されていません。連絡先を編集しますか？';

  @override
  String get aboutCheckForUpdates => '更新を確認';

  @override
  String aboutVersionAuthor(String version) {
    return 'バージョン $version\nYlian Saint-Hilaire, KK7VZT\nオープンソース、Apache 2.0 ライセンス';
  }

  @override
  String get settingsLanguage => '言語';

  @override
  String get settingsLanguageHint =>
      'アプリケーションで使用する言語を選択します。「システムのデフォルト」はデバイスの言語に従います。';

  @override
  String get settingsThemeMode => 'テーマ';

  @override
  String get settingsThemeModeHint =>
      'ライトまたはダークの外観を選択します。「システムのデフォルト」はデバイスの設定に従います。';

  @override
  String get settingsThemeModeSystem => 'システムのデフォルト';

  @override
  String get settingsThemeModeLight => 'ライト';

  @override
  String get settingsThemeModeDark => 'ダーク';

  @override
  String get languageSystem => 'システムのデフォルト';

  @override
  String get languageEnglish => '英語';

  @override
  String get languageFrench => 'フランス語';

  @override
  String get languageSpanish => 'スペイン語';

  @override
  String get languageChinese => '中国語';

  @override
  String get languageJapanese => '日本語';

  @override
  String get languageHindi => 'ヒンディー語';

  @override
  String get languageGerman => 'ドイツ語';

  @override
  String get languagePolish => 'ポーランド語';

  @override
  String get languageItalian => 'イタリア語';

  @override
  String get menuAudio => 'オーディオ';

  @override
  String get menuAudioEnabled => 'オーディオを有効化';

  @override
  String get menuSoftwareModem => 'ソフトウェアモデム';

  @override
  String get menuModemDisabled => '無効';

  @override
  String get menuAprsModem => 'APRS モデム';

  @override
  String get menuView => '表示';

  @override
  String get menuRadio => '無線機';

  @override
  String get menuTabs => 'タブ';

  @override
  String get menuTabNames => 'タブ名';

  @override
  String get menuTabsOnRight => 'タブを右側に表示';

  @override
  String get menuAllChannels => 'すべてのチャンネル';

  @override
  String get menuChannelFrequency => 'チャンネル周波数';

  @override
  String get menuStatusBar => 'ステータスバー';

  @override
  String get menuHelp => 'ヘルプ';

  @override
  String get menuRadioInformation => '無線機の情報...';

  @override
  String get menuRadioBackup => '無線機をバックアップ...';

  @override
  String get menuRadioRestore => '無線機を復元...';

  @override
  String get radioBackupUnavailable =>
      'バックアップまたは復元の前に、ロック解除済みでチャンネルの読み込みが完了した無線機を接続してください。';

  @override
  String get radioBackupIncomplete => 'バックアップにチャンネルまたは無線機の設定が含まれていません。';

  @override
  String get radioBackupInvalid => '選択したファイルは有効な HTCommander 無線機バックアップではありません。';

  @override
  String get radioBackupIncompatible =>
      'このバックアップは、接続中の無線機のモデルまたはチャンネル／設定の構成と一致しません。';

  @override
  String get radioBackupSaved => '無線機のバックアップを保存しました。';

  @override
  String get radioBackupDownloadStarted => '無線機バックアップのダウンロードを開始しました。';

  @override
  String get radioBackupSaveFailed => '無線機のバックアップを保存できませんでした。';

  @override
  String get radioBackupOpenFailed => '無線機バックアップファイルを開けませんでした。';

  @override
  String radioRestoreConfirm(String radioName) {
    return '$radioName にこのバックアップを復元しますか？すべてのチャンネルとバックアップに含まれる無線機設定が上書きされ、元に戻せません。Bluetooth のペアリングは変更されません。';
  }

  @override
  String get radioRestoreAction => 'バックアップを復元';

  @override
  String get radioRestoreInterrupted =>
      '無線機の復元が完了しませんでした。一部のチャンネルはすでに変更されている可能性があります。';

  @override
  String get radioRestoreSent => '復元コマンドを送信しました。使用前に無線機のチャンネルと設定を確認してください。';

  @override
  String get radioRegionTransferFailed => '無線機のチャンネル読み込みがタイムアウトしました。';

  @override
  String get menuGpsInformation => 'GPS 情報...';

  @override
  String get menuCheckForUpdatesEllipsis => '更新を確認...';

  @override
  String get menuCheckForUpdates => 'アップデートを確認';

  @override
  String get menuAbout => 'このアプリについて...';

  @override
  String get tabComms => '通信';

  @override
  String get tabAudio => 'オーディオ';

  @override
  String get tabAprs => 'APRS';

  @override
  String get tabMap => '地図';

  @override
  String get tabMail => 'メール';

  @override
  String get tabTerminal => 'ターミナル';

  @override
  String get tabContacts => '連絡先';

  @override
  String get tabBbs => 'BBS';

  @override
  String get tabTorrent => 'トレント';

  @override
  String get tabPackets => 'パケット';

  @override
  String get tabDebug => 'デバッグ';

  @override
  String get tabRadio => '無線機';

  @override
  String get stateDisconnected => '切断済み';

  @override
  String get stateConnecting => '接続中...';

  @override
  String get stateConnected => '接続済み';

  @override
  String get stateUnableToConnect => '接続できません';

  @override
  String get radioCannotConnectTitle => '無線機に接続できません';

  @override
  String get radioCannotConnectBody =>
      '無線機を近づけて、もう一度お試しください。また、無線機が別のデバイスやアプリケーションに接続されていないことを確認してください。接続されている場合は、HTCommander で再接続する前に、そちらで接続を解除してください。';

  @override
  String get radioCannotConnectImageDescription =>
      'メーカーのアプリにある無線機の接続済みアイコンと切断ボタン';

  @override
  String get stateAccessDenied => 'アクセスが拒否されました';

  @override
  String get stateSelectRadio => '無線機を選択';

  @override
  String statusBattery(int percent) {
    return 'バッテリー: $percent %';
  }

  @override
  String get statusCheckingBluetooth => 'Bluetooth を確認中...';

  @override
  String get statusBluetoothNotAvailable => 'Bluetooth を利用できません';

  @override
  String get statusBluetoothNotAuthorized => 'Bluetooth ?????????';

  @override
  String get statusScanningForRadios => '無線機を検索中...';

  @override
  String get statusErrorScanning => '無線機の検索中にエラーが発生しました';

  @override
  String get statusNoCompatibleRadios => '対応する無線機が見つかりません';

  @override
  String get statusAllRadiosConnected => 'すべての無線機が既に接続されています';

  @override
  String statusConnectingTo(String name) {
    return '$name に接続中...';
  }

  @override
  String statusConnectedTo(String name) {
    return '$name に接続しました';
  }

  @override
  String statusFailedToConnect(String name) {
    return '$name への接続に失敗しました';
  }

  @override
  String get statusDisconnecting => '切断中...';

  @override
  String get settingsTabLicense => 'ライセンス';

  @override
  String get settingsTabAprs => 'APRS';

  @override
  String get settingsTabComms => '通信';

  @override
  String get settingsTabWinlink => 'Winlink';

  @override
  String get settingsTabEchoLink => 'EchoLink';

  @override
  String get settingsTabAllStar => 'AllStarLink';

  @override
  String get settingsAllStarIntro =>
      'IAX2 を使ってインターネット経由で AllStarLink ノードに接続します。';

  @override
  String get settingsAllStarNodes => '保存済みノード';

  @override
  String get settingsAllStarNoNodes => 'まだノードが設定されていません。接続するノードを追加してください。';

  @override
  String get settingsAllStarAddNode => 'ノードを追加';

  @override
  String get settingsAllStarEditNode => 'ノードを編集';

  @override
  String get settingsAllStarNodeName => '名前';

  @override
  String get settingsAllStarNodeNameHint => '例: マイ リピーター';

  @override
  String get settingsAllStarNodeHost => 'ホスト';

  @override
  String get settingsAllStarNodePort => 'ポート';

  @override
  String get settingsAllStarNodeUser => 'IAX ユーザー名';

  @override
  String get settingsAllStarNodeSecret => 'IAX シークレット';

  @override
  String get settingsAllStarNodeNumber => 'ノード番号';

  @override
  String get settingsAllStarNodeHelp =>
      'ホスト、IAX ユーザー名、シークレットはノードの iax.conf に由来します。ノード番号は接続したい AllStarLink ノードです。';

  @override
  String get settingsAllStarDeleteNode => 'ノードを削除';

  @override
  String settingsAllStarDeleteNodeConfirm(String name) {
    return '「$name」を保存済みノードから削除しますか？';
  }

  @override
  String get settingsAllStarAccount => 'AllStarLink アカウント';

  @override
  String get settingsAllStarAccountIntro =>
      'ノードごとの認証情報なしでパブリック (WT) ノードに接続するには、AllStarLink ポータルアカウントを使用します。';

  @override
  String get settingsAllStarAccountForCallsign =>
      'あなたのコールサインの AllStarLink ポータルアカウントのパスワードを入力してください。';

  @override
  String get settingsAllStarAccountPassword => 'アカウントのパスワード';

  @override
  String get settingsAllStarAuthenticate => '認証';

  @override
  String get settingsAllStarReauthenticate => '再認証';

  @override
  String settingsAllStarAccountAuthorized(String callsign) {
    return '$callsign として認証済み';
  }

  @override
  String get settingsAllStarAccountNotAuthorized => '未認証';

  @override
  String get settingsAllStarAuthSuccess => '認証に成功しました。';

  @override
  String settingsAllStarAuthFailed(String message) {
    return '認証に失敗しました: $message';
  }

  @override
  String get settingsAllStarNoCallsign => '認証する前に、コールサイン設定でコールサインを設定してください。';

  @override
  String get settingsAllStarAuthMode => '認証';

  @override
  String get settingsAllStarAuthModeAccount => 'アカウント (WT)';

  @override
  String get settingsAllStarAuthModeNode => 'ノード認証情報';

  @override
  String get settingsAllStarHostTitle => 'ノードをホスト';

  @override
  String get settingsAllStarHostIntro =>
      '無線機と AllStarLink ネットワークの間で音声を中継します。allstarlink.org でノード番号とパスワードを取得し、Comms タブで無線機を AllStarLink にロックします。';

  @override
  String get settingsAllStarHostPassword => 'ノードパスワード';

  @override
  String get settingsAllStarHostPort => 'IAX ポート';

  @override
  String get settingsAllStarHostRegistration => '登録';

  @override
  String get settingsAllStarHostRegIax => 'AllStarLink (IAX)';

  @override
  String get settingsAllStarHostRegHttp => 'AllStarLink (HTTP)';

  @override
  String get settingsAllStarHostRegNone => 'なし（プライベート）';

  @override
  String get settingsAllStarHostAllowWt => 'Web Transceiver 接続を許可';

  @override
  String get settingsAllStarHostAllowWtHint =>
      'AllStarLink の公開 Web Transceiver クライアントを使用するユーザーがあなたのノードに接続できるようにします。各発信者のポータルトークンは AllStarLink で検証されます。';

  @override
  String settingsAllStarHostNote(int port) {
    return 'ホストするには、このコンピューターに UDP $port を転送する必要があります。制御操作者として、RF に中継されるすべての音声について責任を負います。';
  }

  @override
  String get settingsTabServers => 'サーバー';

  @override
  String get settingsTabMap => '地図';

  @override
  String get settingsTabLimits => '制限';

  @override
  String get settingsTabApplication => 'アプリケーション';

  @override
  String get settingsAdd => '追加';

  @override
  String get settingsRemove => '削除';

  @override
  String get settingsDownload => 'ダウンロード';

  @override
  String get settingsRetry => '再試行';

  @override
  String get settingsPreview => 'プレビュー';

  @override
  String get settingsNone => 'なし';

  @override
  String get settingsLicenseInfo =>
      '米国では、送信にはアマチュア無線免許が必要です。免許の取得について詳しくは ARRL のウェブサイトをご覧ください。';

  @override
  String get settingsCallSignStationId => 'コールサインと局 ID';

  @override
  String get settingsCallSign => 'コールサイン';

  @override
  String get settingsCallSignHint => '例: W1AW';

  @override
  String get settingsStationId => '局 ID';

  @override
  String get settingsAllowTransmit => 'このアプリケーションによる送信を許可';

  @override
  String get settingsCallSignHelp => '送信を有効にするには有効なコールサイン（3 文字以上）を入力してください';

  @override
  String get settingsLocation => '位置';

  @override
  String get settingsLocationInfo =>
      '現在の位置の取得元を選択します。無線機に送信され、APRS-IS と衛星追跡に使用されます。';

  @override
  String get settingsLocationSourceGps => 'GPS から（無線機またはシリアル GPS）';

  @override
  String get settingsLocationSourceManual => '手動で設定';

  @override
  String get settingsLocationSourcePhone => 'このデバイスの位置情報を使用';

  @override
  String get settingsLocationPhoneDenied =>
      '位置情報へのアクセスが拒否されたか、利用できません。HTCommanderはこのデバイスの位置情報を使用できません。';

  @override
  String get settingsLocationPhoneOpenSettings => '設定を開く';

  @override
  String get settingsLocationLatitude => '緯度';

  @override
  String get settingsLocationLongitude => '経度';

  @override
  String get settingsLocationSelectOnMap => '地図上で選択…';

  @override
  String get settingsLocationNotSet => '位置が設定されていません。地図上で位置を選択してください。';

  @override
  String get locationPickerTitle => '位置を選択';

  @override
  String get locationPickerHint => 'マーカーが現在地に来るように地図をパン・ズームしてから OK を押してください。';

  @override
  String get settingsAprsIntro => 'パケット送信用の APRS ルーティングパスを設定します。';

  @override
  String get settingsAprsRoutes => 'APRS ルート';

  @override
  String get settingsAprsIsTitle => 'インターネットゲートウェイ';

  @override
  String get settingsAprsIsIntro =>
      'APRS-ISネットワークに接続して、インターネット経由でAPRSパケットを送受信し、インターネットとRFの間でパケットをゲートします。';

  @override
  String get settingsAprsIsNoCallSign =>
      'APRS-ISを有効にするには、ライセンスタブでコールサインを設定してください。';

  @override
  String get settingsAprsIsEnable => 'APRS-ISを有効にする';

  @override
  String get settingsAprsIsPasscode => 'パスコード';

  @override
  String settingsAprsIsPasscodeFor(String callSign) {
    return '$callSign のパスコード';
  }

  @override
  String get settingsAprsIsPasscodeHint => 'APRS-ISパスコードを入力してください';

  @override
  String get settingsAprsIsServer => 'サーバー';

  @override
  String get settingsAprsIsServerRegion => 'サーバー地域';

  @override
  String get settingsAprsIsRegionWorldwide => '全世界';

  @override
  String get settingsAprsIsRegionNorthAmerica => '北アメリカ';

  @override
  String get settingsAprsIsRegionSouthAmerica => '南アメリカ';

  @override
  String get settingsAprsIsRegionEurope => 'ヨーロッパ';

  @override
  String get settingsAprsIsRegionAsia => 'アジア';

  @override
  String get settingsAprsIsRegionOceania => 'オセアニア';

  @override
  String get settingsAprsIsRegionCustom => 'カスタム';

  @override
  String get settingsAprsIsRange => '範囲';

  @override
  String get settingsAprsIsRangeOff => '自分宛てのメッセージのみ';

  @override
  String settingsAprsIsRangeMiles(int miles) {
    return '$milesマイル';
  }

  @override
  String settingsAprsIsRangeKm(int km) {
    return '${km}km';
  }

  @override
  String get settingsAprsIsCenter => '中心（最後のGPS）';

  @override
  String get settingsAprsIsNoPosition => 'GPS位置情報はまだありません';

  @override
  String get settingsAprsIsRangeHelp =>
      '無線機またはシリアルGPSから取得した、最後に確認されたGPS位置のこの範囲内のAPRSトラフィックを受信します。';

  @override
  String get settingsAprsIsGateToRf => 'インターネットメッセージをRFにゲートする（IGate）';

  @override
  String get settingsAprsIsGateToRfHelp =>
      '過去1時間以内にローカルで受信した局に対して、インターネットからのメッセージをRFで送信します。APRSチャンネルを備えた無線機が必要です。';

  @override
  String get settingsAprsCloudNotifications => 'プッシュ通知 (aprs.meshcentral.com)';

  @override
  String get settingsAprsCloudNotificationsHelp =>
      'aprs.meshcentral.com サーバーに登録すると、アプリを閉じている場合でも、あなたの局宛てのAPRSメッセージをプッシュ通知として受信できます。有効なパスコードでAPRS-ISが有効になっている必要があります。';

  @override
  String get settingsAprsFiTitle => 'APRS.fi バックフィル';

  @override
  String get settingsAprsFiIntro =>
      '個人の aprs.fi API キーを入力すると、このアプリがオフラインの間に受信した、あなた宛ての APRS メッセージを取得できます。メッセージは既存のものと統合されます。';

  @override
  String get settingsAprsFiApiKey => 'aprs.fi API キー';

  @override
  String get settingsAprsFiApiKeyHint => 'aprs.fi API キーを入力';

  @override
  String get settingsAprsFiTestNoKey => '先に API キーを入力してください。';

  @override
  String get settingsAprsFiTestNoCallSign => '先にコールサインを設定してください。';

  @override
  String get settingsAprsFiTestMessagesTitle => 'APRS.fi テストメッセージ';

  @override
  String settingsAprsFiTestSuccess(int count) {
    return '成功、$count 件のメッセージが見つかりました。';
  }

  @override
  String get settingsEditRoute => 'ルートを編集';

  @override
  String get settingsEditRouteProtected => '組み込みルートは編集できません';

  @override
  String get settingsDeleteRoute => 'ルートを削除';

  @override
  String get settingsDeleteRouteProtected => '組み込みルートは削除できません';

  @override
  String get settingsMoveRouteUp => '上へ移動';

  @override
  String get settingsMoveRouteDown => '下へ移動';

  @override
  String get settingsCommsIntro => '音声認識と音声合成の設定を行います。';

  @override
  String get settingsSpeechToText => '音声認識';

  @override
  String get settingsSpeechAdvanced => '詳細設定';

  @override
  String get settingsSpeechToTextInfo =>
      '受信した無線オーディオをテキストに変換します。このデバイス上で完全にオフラインで動作します。';

  @override
  String get settingsSpeechFuzzyCallsigns => '確定した文字起こしで既知のコールサインを提案';

  @override
  String get settingsSpeechFuzzyCallsignsHelp =>
      '一致する既知の局が1つだけの場合に聞き間違いを補正します。有効なコールサインは変更しません。';

  @override
  String get settingsSpeechReplacements => '文字起こしの置換';

  @override
  String get settingsSpeechReplacementsHelp =>
      '1行に1組ずつ、置換前と置換後の語句を入力します。例: cue ess ell => QSL';

  @override
  String get settingsSpeechReplacementsInvalid =>
      '各行に重複しない空欄でない語句を入力し、=> に続けて置換後の語句を入力してください。';

  @override
  String get settingsSpeechAlerts => '音声アラート';

  @override
  String get settingsSpeechAlertsHelp =>
      'HTCommander がバックグラウンドのとき、確定した文字起こしに自局のコールサインまたは監視語句が含まれると通知します。';

  @override
  String get settingsSpeechAlertTerms => '監視するコールサインとキーワード';

  @override
  String get settingsSpeechAlertTermsHelp =>
      'コールサインまたはキーワードを1行に1つ入力します。設定済みの自局コールサインは常に対象です。';

  @override
  String get settingsSpeechAlertTermsInvalid => '語句は最大64件、各80文字以内で入力してください。';

  @override
  String get settingsModel => 'モデル';

  @override
  String get settingsRecognitionLanguage => '認識言語';

  @override
  String get settingsRecognitionLanguageHelp => '言語の変更は次回エンジン起動時に有効になります。';

  @override
  String get settingsStatus => '状態';

  @override
  String settingsModelInstalled(String suffix) {
    return 'モデルがインストールされました$suffix';
  }

  @override
  String settingsDownloadingModelPct(String percent) {
    return 'モデルをダウンロード中… $percent %';
  }

  @override
  String get settingsDownloadingModel => 'モデルをダウンロード中…';

  @override
  String settingsInstallingModelPct(String percent) {
    return 'モデルをインストール中… $percent %';
  }

  @override
  String get settingsInstallingModel => 'モデルをインストール中…';

  @override
  String get settingsModelInstallError => 'モデルをインストールできませんでした。';

  @override
  String settingsModelNotDownloaded(String downloadLabel) {
    return 'モデルがダウンロードされていません。$downloadLabelは一度だけ行われ、このデバイスにキャッシュされます。';
  }

  @override
  String settingsBytesOf(String received, String total) {
    return '$received / $total';
  }

  @override
  String get settingsRemoveSttModelTitle => '音声認識モデルを削除しますか？';

  @override
  String settingsRemoveSttModelBody(String name) {
    return 'ディスク容量を解放するため、ダウンロード済みのモデル「$name」を削除します。次回使用時に再度ダウンロードされます。';
  }

  @override
  String get settingsTextToSpeech => '音声合成';

  @override
  String get settingsTextToSpeechInfo => '「通信」タブで「音声」モードでテキストを送信するときに使用されます。';

  @override
  String get settingsTtsUnavailableTitle => '音声合成を利用できません';

  @override
  String get settingsVoice => '音声';

  @override
  String get settingsSpeechRate => '話速';

  @override
  String get settingsPitch => 'ピッチ';

  @override
  String get settingsLoadingVoices => '音声を読み込み中…';

  @override
  String get settingsSystemDefault => 'システムのデフォルト';

  @override
  String get settingsLangAutoDetect => '自動検出';

  @override
  String get settingsLangChinese => '中国語';

  @override
  String get settingsLangJapanese => '日本語';

  @override
  String get settingsLangKorean => '韓国語';

  @override
  String get settingsLangCantonese => '広東語';

  @override
  String get settingsWinlinkIntro => '無線経由のメール用に Winlink メッセージ設定を行います。';

  @override
  String get settingsWinlinkAccount => 'Winlink アカウント';

  @override
  String get settingsAccount => 'アカウント';

  @override
  String get settingsWinlinkAccountHelp => '「ライセンス」タブのコールサインに基づきます';

  @override
  String get settingsPassword => 'パスワード';

  @override
  String settingsPasswordFor(String account) {
    return '$account のパスワード';
  }

  @override
  String get settingsUseStationIdWinlink => 'Winlink に局 ID を使用';

  @override
  String get settingsWinlinkGzipCompression => '対応局とは GZIP 圧縮を使用';

  @override
  String get settingsWinlinkGzipCompressionHelp =>
      'GZIP は相手局も対応している場合にのみ使用されます。その他の局とは標準の Winlink 圧縮を使い続けます。';

  @override
  String get settingsEchoLinkIntro => 'インターネット経由で他の局と通信するために EchoLink を設定します。';

  @override
  String get settingsEchoLinkAccount => 'EchoLink アカウント';

  @override
  String get settingsEchoLinkAccountHelp => 'ライセンスタブのコールサインに基づきます';

  @override
  String get settingsEchoLinkPasswordKeepBlank => '現在のパスワードを維持するには空欄のままにします。';

  @override
  String get settingsEchoLinkLocation => '場所';

  @override
  String get settingsEchoLinkLocationHelp => '市区町村や都道府県など、ディレクトリ内で他の局に表示されます。';

  @override
  String get settingsEchoLinkProxyTitle => 'ネットワーク接続';

  @override
  String get settingsEchoLinkProxyHelp =>
      'キャリアグレードNAT（CGNAT）背後のモバイルデータなど、直接のEchoLink通信をブロックするネットワークから接続するには、EchoLinkプロキシを使用します。';

  @override
  String get settingsEchoLinkProxyEnable => 'EchoLinkプロキシ経由で接続';

  @override
  String get settingsEchoLinkProxyAuto => 'パブリックプロキシを自動的に選択';

  @override
  String get settingsEchoLinkProxyAutoHelp =>
      '利用可能なパブリックプロキシを自動的に選び、使用中の場合は別のプロキシに再接続します。特定のプロキシを下に入力するにはオフにします。';

  @override
  String get settingsEchoLinkProxyHost => 'プロキシホスト';

  @override
  String get settingsEchoLinkProxyPort => 'ポート';

  @override
  String get settingsEchoLinkProxyPassword => 'プロキシパスワード';

  @override
  String get settingsEchoLinkProxyPasswordHelp =>
      'パブリックプロキシを使用するには PUBLIC と入力します。利用可能なパブリックプロキシは www.echolink.org/proxylist.jsp を参照してください。';

  @override
  String get settingsEchoLinkNoCallSign =>
      'EchoLink を有効にするには、ライセンスタブにコールサインを入力してください。';

  @override
  String get settingsEchoLinkTestSuccess => '認証情報は有効です。';

  @override
  String get settingsEchoLinkTestBadPassword => 'パスワードが正しくありません。';

  @override
  String get settingsEchoLinkTestValidation =>
      'コールサインは EchoLink によって検証中です。最大 1 日かかる場合があります。';

  @override
  String get settingsEchoLinkTestUnreachable =>
      'EchoLink ディレクトリサーバーに接続できませんでした。';

  @override
  String get settingsEchoLinkTestInconclusive =>
      '認証情報を確認できませんでした。サーバーの応答についてはデバッグログを参照してください。';

  @override
  String get settingsEchoLinkCreateAccount => '新しい EchoLink アカウントを作成';

  @override
  String get settingsEchoLinkCreateAccountHelp =>
      'EchoLink アカウントをまだお持ちではありませんか？メールアドレスと新しいパスワードでコールサインを登録してください。';

  @override
  String get settingsEchoLinkCreateAccountButton => 'アカウントを作成';

  @override
  String get settingsEchoLinkCreateAccountTitle => 'EchoLink アカウントの作成';

  @override
  String settingsEchoLinkCreateAccountIntro(String callsign) {
    return '$callsign を EchoLink に登録します。アカウント作成後、接続する前にライセンスの証明を提出してコールサインを検証する必要があります。';
  }

  @override
  String get settingsEchoLinkEmail => 'メール';

  @override
  String get settingsEchoLinkEmailInvalid => '有効なメールアドレスを入力してください。';

  @override
  String get settingsEchoLinkNewPassword => '新しいパスワード';

  @override
  String get settingsEchoLinkConfirmPassword => 'パスワードの確認';

  @override
  String get settingsEchoLinkPasswordMismatch => 'パスワードが一致しません。';

  @override
  String get settingsEchoLinkCreating => 'アカウントを作成しています…';

  @override
  String get settingsEchoLinkAccountCreated =>
      'アカウントが作成されました。有効化するにはコールサインを検証してください。';

  @override
  String get settingsEchoLinkAccountAlreadyValid =>
      'このコールサインはすでに登録されており、使用できます。';

  @override
  String get settingsEchoLinkAccountExists =>
      'このコールサインは別のパスワードですでに登録されています。既存のパスワードを入力するか、EchoLink のウェブサイトでリセットしてください。';

  @override
  String get settingsEchoLinkValidatePrompt =>
      'アカウントが作成されました。次に、EchoLink のウェブサイトでライセンスの証明を提出してコールサインを検証する必要があります。今すぐ開きますか？';

  @override
  String get settingsEchoLinkValidateNow => '今すぐ検証';

  @override
  String get settingsServersIntro => 'ローカルサーバーの設定を行います。';

  @override
  String get settingsLocalServers => 'ローカルサーバー';

  @override
  String get settingsEnableWebServer => 'Web サーバーを有効化';

  @override
  String get settingsWebServerPassword => 'Web アクセスパスワード';

  @override
  String get settingsWebServerPasswordHint => '現在のパスワードを維持するには空欄にします';

  @override
  String get settingsWebServerRequireAuth => '認証を必須にする';

  @override
  String get settingsWebServerNoAuthWarning =>
      'サーバーに接続できる人は誰でも、サインインせずに HTCommander を利用できます。';

  @override
  String get settingsWebServerPasswordHelp =>
      'リモートアクセスには HTTPS を使用し、12 文字以上のパスワードを設定してください。';

  @override
  String get settingsWebServerLocalOnly => 'この PC からのみ接続可能';

  @override
  String get settingsWebServerLocalOnlyHelp =>
      'この PC で動作する HTTPS ゲートウェイと併用します。LAN 内の他の端末から直接接続できなくなりますが、ローカルゲートウェイ経由の転送は引き続き利用できます。';

  @override
  String get settingsWebServerPasswordRequired =>
      '認証を有効にするには、12 文字以上のパスワードを設定してください。';

  @override
  String get settingsEnableAgentApi => 'テストエージェントを許可（自動化 API）';

  @override
  String agentControlActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のテストエージェントがこの局を制御しています',
    );
    return '$_temp0';
  }

  @override
  String agentControlActiveRadios(int count, String radios) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のテストエージェントがこの局を制御しています',
    );
    return '$_temp0 - 無線機: $radios';
  }

  @override
  String get agentControlStop => '停止して無効化';

  @override
  String get settingsAgentApiToken => 'トークン:';

  @override
  String get settingsAgentApiCopyToken => 'トークンをコピー';

  @override
  String get settingsAgentApiNewToken => '新しいトークンを生成';

  @override
  String get settingsAgentApiTokenCopied => 'エージェントのトークンをクリップボードにコピーしました';

  @override
  String get settingsAgentApiWarning =>
      'このトークンを持つクライアントは、この局のパケットキャプチャやログを読み取り、無線機をロックし、BBS を実行し、送信を伴う XARA 接続を確立できます。エージェントの接続中は、停止ボタン付きのバナーが表示されます。トークンは信頼できるツールとのみ共有し、Web サーバーのポートをインターネットに公開しないでください。';

  @override
  String get settingsPort => 'ポート:';

  @override
  String get settingsEnableAgwpeServer => 'AGWPE サーバーを有効化';

  @override
  String get settingsEnableSmtpServer => 'ローカル SMTP サーバーを有効化';

  @override
  String get settingsEnablePop3Server => 'ローカル POP3 サーバーを有効化';

  @override
  String get settingsMailServerPassword => 'メールブリッジのパスワード';

  @override
  String get settingsMailServerCopyPassword => 'メールブリッジのパスワードをコピー';

  @override
  String get settingsMailServerNewPassword => '新しいメールブリッジのパスワードを生成';

  @override
  String get settingsMailServerPasswordCopied => 'メールブリッジのパスワードをコピーしました';

  @override
  String settingsMailServerNote(String account) {
    return 'デスクトップ専用。接続先は 127.0.0.1、セキュリティは「なし」です。メールアドレスとユーザー名に $account@winlink.org、このブリッジのパスワードを使用します（Winlink のパスワードではありません）。SMTP は Winlink 同期までメールを待機させます。POP3 は受信トレイを公開します。HTCommander に残すにはメッセージをサーバーに残してください。クライアントで削除したメールはゴミ箱に移動します。';
  }

  @override
  String get settingsMailServerInvalidSettings =>
      'コールサイン、12 文字以上の印字可能 ASCII 文字のブリッジパスワード、1〜65535 のポートを設定してください。有効な SMTP と POP3 は異なるポートを使用する必要があります。';

  @override
  String get settingsEnableBbsWebServer => 'HTTP BBS サーバーを有効化';

  @override
  String get settingsBbsWebServerNote =>
      'このポートにアクセスできる誰もが、有効なコールサインを入力するだけで BBS に接続できる Web ターミナルを提供します。パスワードは不要です。';

  @override
  String get settingsHomeAssistant => 'Home Assistant';

  @override
  String get settingsHomeAssistantDescription =>
      '接続された無線機を MQTT 経由で Home Assistant に公開します。BSS パケットと、任意で生パケットも送信されます。';

  @override
  String get settingsEnableHomeAssistant => 'Home Assistant を有効にする';

  @override
  String get settingsHomeAssistantMqttUrl => 'MQTT URL';

  @override
  String get settingsHomeAssistantUsername => 'ユーザー名';

  @override
  String get settingsHomeAssistantPassword => 'パスワード';

  @override
  String get settingsHomeAssistantPublishPackets =>
      'コールサインや位置情報を含むすべてのパケットデータを公開する';

  @override
  String get settingsHomeAssistantPublishTrackers => 'BSS 局の位置情報用に地図トラッカーを作成する';

  @override
  String get settingsHomeAssistantTestSuccess => '成功: ブローカーに接続しました。';

  @override
  String get settingsMapIntroGps => 'GPS と航空機追跡のデータソースを設定します。';

  @override
  String get settingsMapIntroNoGps => '航空機追跡のデータソースを設定します。';

  @override
  String get settingsGpsSerialPort => 'GPS シリアルポート';

  @override
  String get settingsSerialPort => 'シリアルポート';

  @override
  String get settingsBaudRate => 'ボーレート';

  @override
  String get settingsShareGpsLocation => 'シリアル GPS 位置情報を共有';

  @override
  String get settingsShareGpsLocationHelp =>
      '接続中の無線機にシリアル GPS 位置情報を送信し、現在位置をブロードキャストさせます。';

  @override
  String get settingsAirplaneTracking => '航空機追跡（dump1090）';

  @override
  String get settingsServerUrl => 'サーバー URL';

  @override
  String get settingsTestConnection => '接続をテスト';

  @override
  String get settingsTest => 'テスト';

  @override
  String get settingsTestTesting => 'テスト中...';

  @override
  String get settingsTestEmptyAddress => '失敗: サーバーアドレスが空です';

  @override
  String settingsTestFailedHttp(int code) {
    return '失敗: HTTP $code';
  }

  @override
  String settingsTestSuccess(int count) {
    return '成功、$count 機の航空機が見つかりました。';
  }

  @override
  String get settingsTestUnexpectedJson => '失敗: 予期しない JSON 形式';

  @override
  String get settingsTestTimedOut => '失敗: タイムアウト';

  @override
  String get settingsTestInvalidJson => '失敗: 無効な JSON 応答';

  @override
  String get settingsTestFailed => '失敗';

  @override
  String get settingsRepeaterBookTokenRequired =>
      'テストする RepeaterBook トークンを入力してください。';

  @override
  String settingsRepeaterBookTokenSuccess(int count) {
    return 'RepeaterBook トークンは有効です。中継局が $count 件返されました。';
  }

  @override
  String settingsRepeaterBookTokenFailure(String details) {
    return 'RepeaterBook のテストに失敗しました: $details';
  }

  @override
  String get settingsTestConnectionFailedTitle => '接続テストに失敗しました';

  @override
  String get settingsLimitsIntro => '起動間で保持する履歴項目の数を制限します。「無制限」に設定するとすべて保持します。';

  @override
  String get settingsHistoryLimits => '履歴の制限';

  @override
  String get chatHistory => '保存された履歴';

  @override
  String get chatShowMore => 'さらに表示';

  @override
  String get chatReadMore => '続きを読む';

  @override
  String get settingsUnlimited => '無制限';

  @override
  String get settingsLimitAprsMessages => 'APRS メッセージ';

  @override
  String get settingsLimitPackets => 'パケット';

  @override
  String get settingsLimitSstvImages => 'SSTV 画像';

  @override
  String get settingsLimitCommEvents => '通信イベント';

  @override
  String get settingsLimitAudioRecordings => '音声録音';

  @override
  String settingsRecordingStorageUsed(String size) {
    return '使用中のディスク容量: $size';
  }

  @override
  String get settingsRecordingLimitWarning => '最も古い録音から削除されます';

  @override
  String settingsLimitCurrent(int count) {
    return '現在: $count';
  }

  @override
  String settingsLimitItemsDeleted(int count) {
    return '$count 個の項目が削除されます';
  }

  @override
  String get settingsDeleteHistoryTitle => '履歴項目を削除しますか？';

  @override
  String settingsDeleteHistoryBody(String items) {
    return 'これらの制限により、最も古い項目が完全に削除されます:\n\n$items\n\nこの操作は元に戻せません。';
  }

  @override
  String settingsDeleteAprsMessages(int count) {
    return '$count 件の APRS メッセージ';
  }

  @override
  String settingsDeletePackets(int count) {
    return '$count 個のパケット';
  }

  @override
  String settingsDeleteSstvImages(int count) {
    return '$count 枚の SSTV 画像';
  }

  @override
  String settingsDeleteCommEvents(int count) {
    return '$count 件の通信イベント';
  }

  @override
  String get settingsAddAprsRoute => 'APRS ルートを追加';

  @override
  String get settingsEditAprsRoute => 'APRS ルートを編集';

  @override
  String get settingsName => '名前';

  @override
  String get settingsNameHint => '例: 標準';

  @override
  String get settingsDuplicateRoute => 'その名前のルートは既に存在します。';

  @override
  String get settingsPath => 'パス';

  @override
  String get commonError => 'エラー';

  @override
  String get commonConnect => '接続';

  @override
  String get commonDisconnect => '切断';

  @override
  String get commonRename => '名前を変更';

  @override
  String get commonRemove => '削除';

  @override
  String connectScanError(String error) {
    return 'Bluetooth デバイスの検索に失敗しました: $error';
  }

  @override
  String get connectUnsupportedBluetoothRadio =>
      '選択した Bluetooth デバイスは対応する無線機ではありません。別のデバイスを選択してください。';

  @override
  String get connectNoRadiosTitle => '無線機が見つかりません';

  @override
  String get connectNoRadiosBody =>
      '対応する無線機デバイスが見つかりませんでした。\n\n無線機の電源が入っていて、Bluetooth が有効になっていることを確認してください。';

  @override
  String get connectAllConnectedTitle => 'すべて接続済み';

  @override
  String get connectAllConnectedBody => '検出されたすべての無線機デバイスは既に接続されています。';

  @override
  String get connectBluetoothOffTitle => 'Bluetooth を利用できません';

  @override
  String get connectBluetoothOffBody =>
      'Bluetooth を利用できないか、無効になっています。\n\nデバイスの設定で Bluetooth を有効にしてから再試行してください。';

  @override
  String get connectBluetoothUnauthorizedBody =>
      'HTCommander ?? Bluetooth ??????????????\n\n??????HTCommander ????? Bluetooth ???????????????????????';

  @override
  String get radioConnectionTitle => '無線機の接続';

  @override
  String get radioConnectionEmpty =>
      '対応する無線機が見つかりません。\n無線機の電源が入っていて、Bluetooth が有効になっていることを確認してください。';

  @override
  String get radioConnectionInternet => 'インターネット';

  @override
  String get radioRenameTitle => '無線機の名前を変更';

  @override
  String get radioRenamePrompt => 'この無線機のカスタム名を入力してください:';

  @override
  String get radioRenameHint => '空欄のままにするとデフォルト名を使用します';

  @override
  String get updateTitle => 'ソフトウェアの更新';

  @override
  String get updateChecking => '更新を確認中...';

  @override
  String updateVersionAvailable(String version) {
    return 'バージョン $version が利用可能です。';
  }

  @override
  String updateFreshDownload(String version) {
    return 'バージョン $version は新規ダウンロードが必要です。';
  }

  @override
  String updateUnsupported(String version) {
    return 'このバージョンはサポートされなくなりました。$version に更新してください。';
  }

  @override
  String get updateUpToDate => '最新バージョンを使用しています。';

  @override
  String updateCheckFailed(String error) {
    return '更新の確認に失敗しました: $error';
  }

  @override
  String get updateDownloading => '更新をダウンロード中...';

  @override
  String get updateDownloaded => '更新をダウンロードしました。インストールの準備ができました。';

  @override
  String updateDownloadFailed(String error) {
    return 'ダウンロードに失敗しました: $error';
  }

  @override
  String updateInstallFailed(String error) {
    return 'インストールに失敗しました: $error';
  }

  @override
  String updateDiagnosticsLog(String path) {
    return '更新が完了しない場合は、診断ログを確認してください:\n$path';
  }

  @override
  String get updateInstallRestart => 'インストールして再起動';

  @override
  String get updateCheckAgain => '再確認';

  @override
  String get regionsTitle => 'リージョンの名前を変更';

  @override
  String regionsMaxChars(int count) {
    return 'リージョン名は最大 $count 文字まで使用できます。';
  }

  @override
  String regionLabel(int number) {
    return 'リージョン $number';
  }

  @override
  String get gpsInfoTitle => 'GPS 情報';

  @override
  String get gpsSectionConnection => '接続';

  @override
  String get gpsSectionFix => 'GPS 測位';

  @override
  String get gpsSectionPosition => '位置';

  @override
  String get gpsSectionMotion => '動き';

  @override
  String get gpsSectionTime => '時刻';

  @override
  String get gpsPortStatus => 'ポートの状態';

  @override
  String get gpsNotConfigured => '未設定';

  @override
  String get gpsOpenReceiving => 'オープン — データ受信中';

  @override
  String get gpsPermDeniedLinux =>
      '権限が拒否されました — ユーザーを「dialout」グループに追加し（sudo usermod -aG dialout \$USER）、ログアウトして再度ログインしてください。';

  @override
  String get gpsPermDenied => '権限が拒否されました — アプリケーションはこのポートにアクセスできません。';

  @override
  String get gpsPortError => 'ポートエラー — シリアルポートを開けません。';

  @override
  String get gpsFix => '測位';

  @override
  String get gpsFixQuality => '測位品質';

  @override
  String get gpsSatellites => '衛星';

  @override
  String get gpsNoData => 'データなし';

  @override
  String get gpsActive => 'アクティブ';

  @override
  String get gpsNoFix => '測位なし';

  @override
  String get gpsQualGps => 'GPS 測位 (1)';

  @override
  String get gpsQualDgps => 'DGPS 測位 (2)';

  @override
  String get gpsQualInvalid => '無効 (0)';

  @override
  String gpsQualUnknown(int quality) {
    return '$quality（不明）';
  }

  @override
  String get gpsLatitude => '緯度';

  @override
  String get gpsLatitudeDms => '緯度 (DMS)';

  @override
  String get gpsLongitude => '経度';

  @override
  String get gpsLongitudeDms => '経度 (DMS)';

  @override
  String get gpsAltitude => '高度';

  @override
  String get gpsSpeed => '速度';

  @override
  String get gpsHeading => '進行方向';

  @override
  String get gpsTimeUtc => 'GPS 時刻 (UTC)';

  @override
  String get gpsDate => 'GPS 日付';

  @override
  String get gpsLastUpdate => '最終更新';

  @override
  String get trustedDevicesTitle => '信頼できるデバイス';

  @override
  String get trustedRemoveTitle => '信頼できるデバイスを削除';

  @override
  String trustedRemoveMessage(String name) {
    return '無線機の信頼できるデバイスリストから「$name」を削除しますか？';
  }

  @override
  String get trustedNoDevices => '信頼できるデバイスが見つかりません。';

  @override
  String get pfConfigTitle => 'ボタンを設定';

  @override
  String get pfSaveToRadio => '無線機に保存';

  @override
  String get pfNoRadio => '無線機が接続されていません。';

  @override
  String get pfNoButtons => 'この無線機はプログラム可能なボタンを報告していません。';

  @override
  String get pfIntro => '各プログラム可能ボタンについて、押下タイプごとの動作を選択します。保存すると変更が無線機に書き込まれます。';

  @override
  String pfButtonLabel(int number) {
    return 'ボタン $number';
  }

  @override
  String get pfActionShort => '短押し';

  @override
  String get pfActionLong => '長押し';

  @override
  String get pfActionVeryLong => '超長押し';

  @override
  String get pfActionVeryVeryLong => '超々長押し';

  @override
  String get pfActionDouble => 'ダブル押し';

  @override
  String get pfActionTriple => 'トリプル押し';

  @override
  String get pfActionRepeat => 'リピート';

  @override
  String get pfActionPressDown => '押し下げ';

  @override
  String get pfActionRelease => 'リリース';

  @override
  String get pfActionLongRelease => '長リリース';

  @override
  String get pfActionVeryLongRelease => '超長リリース';

  @override
  String get pfActionVeryVeryLongRelease => '超々長リリース';

  @override
  String pfActionUnknown(int action) {
    return '動作 $action';
  }

  @override
  String get pfEffectDisabled => '無効';

  @override
  String get pfEffectAlarm => 'アラーム';

  @override
  String get pfEffectAlarmAndMute => 'アラームとミュート';

  @override
  String get pfEffectToggleOffline => 'オフラインを切り替え';

  @override
  String get pfEffectToggleRadioTx => '無線送信を切り替え';

  @override
  String get pfEffectToggleTxPower => '送信出力を切り替え';

  @override
  String get pfEffectToggleFm => 'FM ラジオを切り替え';

  @override
  String get pfEffectPrevChannel => '前のチャンネル';

  @override
  String get pfEffectNextChannel => '次のチャンネル';

  @override
  String get pfEffectTCall => 'T トーン（1750 Hz）';

  @override
  String get pfEffectPrevRegion => '前のリージョン';

  @override
  String get pfEffectNextRegion => '次のリージョン';

  @override
  String get pfEffectToggleChScan => 'チャンネルスキャンを切り替え';

  @override
  String get pfEffectMainPtt => 'メイン PTT';

  @override
  String get pfEffectSubPtt => 'サブ PTT';

  @override
  String get pfEffectToggleMonitor => 'モニターを切り替え';

  @override
  String get pfEffectBtPairing => 'Bluetooth ペアリング';

  @override
  String get pfEffectToggleDoubleCh => 'デュアルチャンネルを切り替え';

  @override
  String get pfEffectToggleAbCh => 'A/B チャンネルを切り替え';

  @override
  String get pfEffectSendLocation => '位置情報を送信';

  @override
  String get pfEffectOneClickLink => 'ワンクリックリンク';

  @override
  String get pfEffectVolDown => '音量を下げる';

  @override
  String get pfEffectVolUp => '音量を上げる';

  @override
  String get pfEffectToggleMute => 'ミュートを切り替え';

  @override
  String pfEffectUnknown(int effect) {
    return '不明（$effect）';
  }

  @override
  String get importChannelsTitle => 'チャンネルをインポート';

  @override
  String importChannelsTitleWith(String name) {
    return 'チャンネルをインポート — $name';
  }

  @override
  String get importIntro =>
      '左側からチャンネルを無線機の位置へドラッグするか、チャンネルと位置を選択して矢印をタップします。情報アイコンをタップすると詳細が表示されます。チャンネルは OK をタップしたときにのみ無線機に書き込まれます。';

  @override
  String importOkCount(int count) {
    return 'OK（$count）';
  }

  @override
  String importImportedHeader(int count) {
    return 'インポート済み（$count）';
  }

  @override
  String get importNoChannels => 'インポートされたチャンネルはありません。';

  @override
  String importRadioChannelsHeader(int count) {
    return '無線機のチャンネル（$count）';
  }

  @override
  String get importNoRadioChannels => '無線機のチャンネルはありません。';

  @override
  String get importMoveTooltip => '選択したチャンネルを選択した位置に移動';

  @override
  String get importCopyAllTooltip => 'インポートしたすべてのチャンネルを無線機の位置に 1:1 でコピー';

  @override
  String importChannelShort(int number) {
    return 'チャンネル $number';
  }

  @override
  String get importClearTooltip => '保留中の割り当てをクリア';

  @override
  String get importChannelDetails => 'チャンネルの詳細';

  @override
  String get riTitle => '無線機の情報';

  @override
  String get riNoRadioConnected => '無線機が接続されていません';

  @override
  String get riConnectPrompt => '無線機を接続すると情報が表示されます。';

  @override
  String riRadioFallback(int id) {
    return '無線機 $id';
  }

  @override
  String get riSectionRadio => '無線機';

  @override
  String get riSectionDeviceInfo => 'デバイス情報';

  @override
  String get riSectionDeviceStatus => 'デバイスの状態';

  @override
  String get riSectionDeviceSettings => 'デバイス設定';

  @override
  String get riSectionBss => 'BSS 設定';

  @override
  String get riSectionPosition => '位置';

  @override
  String get riSectionFreqRanges => '周波数範囲';

  @override
  String get riName => '名前';

  @override
  String get riStatus => '状態';

  @override
  String get riSettingsLabel => '設定';

  @override
  String get riNoData => 'データなし';

  @override
  String get riNoGpsData => 'GPS データなし';

  @override
  String get riNoGpsLock => 'GPS 測位なし';

  @override
  String get riGpsLocked => 'GPS 測位を取得しました';

  @override
  String get riTrue => 'はい';

  @override
  String get riFalse => 'いいえ';

  @override
  String get riPresent => 'あり';

  @override
  String get riNotPresent => 'なし';

  @override
  String get riSupported => '対応';

  @override
  String get riNotSupported => '非対応';

  @override
  String get riCurrent => '現在';

  @override
  String get riOff => 'オフ';

  @override
  String riChannelValue(int number) {
    return 'チャンネル $number';
  }

  @override
  String riSeconds(int count) {
    return '$count 秒';
  }

  @override
  String riMeters(String value) {
    return '$value メートル';
  }

  @override
  String riDegrees(String value) {
    return '$value 度';
  }

  @override
  String get riProductId => '製品 ID';

  @override
  String get riVendorId => 'ベンダー ID';

  @override
  String get riDmrSupport => 'DMR 対応';

  @override
  String get riGmrsSupport => 'GMRS 対応';

  @override
  String get riHardwareSpeaker => 'ハードウェアスピーカー';

  @override
  String get riHardwareVersion => 'ハードウェアバージョン';

  @override
  String get riSoftwareVersion => 'ソフトウェアバージョン';

  @override
  String get riRegionCount => 'リージョン数';

  @override
  String get riMediumPower => '中出力';

  @override
  String get riChannelCount => 'チャンネル数';

  @override
  String get riNoaa => 'NOAA';

  @override
  String get riWeather => '気象';

  @override
  String riWeatherChannel(int number) {
    return '気象 $number';
  }

  @override
  String get riBroadcastFm => 'FMラジオ';

  @override
  String get riRadioLabel => '無線機';

  @override
  String get riVfo => 'VFO';

  @override
  String get riFreqRangeCount => '周波数範囲数';

  @override
  String get riPowerOn => '電源オン';

  @override
  String get riInTx => '送信中';

  @override
  String get riInRx => '受信中';

  @override
  String get riDoubleChannelLabel => 'デュアルチャンネル';

  @override
  String get riScanning => 'スキャン中';

  @override
  String get riCurrentChannelId => '現在のチャンネル ID';

  @override
  String get riGpsLockedLabel => 'GPS ロック';

  @override
  String get riHfpConnected => 'HFP 接続済み';

  @override
  String get riAocConnected => 'AOC 接続済み';

  @override
  String get riRssi => 'RSSI';

  @override
  String get riCurrentRegion => '現在のリージョン';

  @override
  String get riAccuracy => '精度';

  @override
  String get riReceivedTime => '受信時刻';

  @override
  String get riGpsTimeLocal => 'GPS ローカル時刻';

  @override
  String get riGpsTimeUtcLabel => 'GPS UTC 時刻';

  @override
  String get tabDetach => '切り離し...';

  @override
  String get tabShow => 'タブを表示';

  @override
  String get tabCustomize => 'カスタマイズ...';

  @override
  String get menuCustomizeTabs => 'タブをカスタマイズ...';

  @override
  String get commonSave => '保存';

  @override
  String get radioReorder => '並べ替え...';

  @override
  String get radioReorderTitle => 'チャンネルの並べ替え';

  @override
  String get radioReorderHint => 'ハンドルをドラッグするか、矢印ボタンでチャンネルの順序を変更できます。';

  @override
  String get radioReorderChanged => 'チャンネル一覧が変更されました。並べ替え画面を開き直してください。';

  @override
  String get tabCustomizeTitle => 'タブをカスタマイズ';

  @override
  String get tabCustomizeHint =>
      '表示するタブにチェックを入れ、ハンドルをドラッグして並べ替えます。対応する機能やレイアウトが利用可能な場合にのみ表示されるタブもあります。';

  @override
  String get tabCustomizeKeepOne => '利用可能なタブを少なくとも1つ表示してください。';

  @override
  String get tabRestoreDefaults => '既定値に戻す';

  @override
  String get tabClear => 'クリア';

  @override
  String get tabSaveToFile => 'ファイルに保存...';

  @override
  String get commonNoRadioConnected => '無線機が接続されていません。';

  @override
  String errorOpeningFileDialog(String error) {
    return 'ファイルダイアログを開く際にエラーが発生しました: $error';
  }

  @override
  String errorSavingFile(String error) {
    return 'ファイルの保存中にエラーが発生しました: $error';
  }

  @override
  String get debugSaveTitle => 'デバッグログを保存';

  @override
  String debugLogSavedTo(String path) {
    return 'デバッグログを $path に保存しました';
  }

  @override
  String get debugShowBluetoothFrames => 'Bluetooth フレームを表示';

  @override
  String get debugLoopbackMode => 'ループバックモード';

  @override
  String get debugQueryDeviceNames => 'デバイス名を照会';

  @override
  String get debugRawCommand => '生コマンド...';

  @override
  String get debugAutoScroll => '自動スクロール';

  @override
  String get debugFirmwareUpdate => 'ファームウェア更新...';

  @override
  String get debugShowBuiltInMenus => '組み込みメニューを表示';

  @override
  String get packetsCopyHex => 'HEX パケットをコピー';

  @override
  String get packetsHexCopied => 'HEX パケットをクリップボードにコピーしました';

  @override
  String get packetsCopyPackets => 'パケットをコピー';

  @override
  String packetsCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count パケットをクリップボードにコピーしました',
      one: '1 パケットをクリップボードにコピーしました',
    );
    return '$_temp0';
  }

  @override
  String get packetsSaveTitle => 'パケットキャプチャを保存';

  @override
  String get packetsSaved => 'パケットキャプチャを保存しました';

  @override
  String packetsSavedTo(String path) {
    return 'パケットキャプチャを $path に保存しました';
  }

  @override
  String get packetsShowDecode => 'パケットのデコードを表示';

  @override
  String get packetsEmpty => 'キャプチャされたパケットはありません';

  @override
  String get packetsColTime => '時刻';

  @override
  String get packetsColChannel => 'チャンネル';

  @override
  String get packetsColRadio => '無線機';

  @override
  String get packetsColData => 'データ';

  @override
  String get commonAdd => '追加';

  @override
  String get commonEdit => '編集';

  @override
  String get commonEditEllipsis => '編集...';

  @override
  String get commonAddEllipsis => '追加...';

  @override
  String get commonExportEllipsis => 'エクスポート...';

  @override
  String get commonImportEllipsis => 'インポート...';

  @override
  String get contactsTypeGeneric => '汎用局';

  @override
  String get contactsTypeAprs => 'APRS 局';

  @override
  String get contactsTypeTerminal => 'ターミナル局';

  @override
  String get contactsTypeBbs => 'BBS 局';

  @override
  String get contactsTypeWinlink => 'Winlink 局';

  @override
  String get contactsTypeTorrent => 'トレント局';

  @override
  String get contactsTypeAgwpe => 'AGWPE 局';

  @override
  String get contactsTypeSms => 'SMS / 電話の連絡先';

  @override
  String get contactsTypeEmail => 'メールの連絡先';

  @override
  String get contactsTypeMeshCore => 'MeshCore ユーザー';

  @override
  String get contactsExists => 'このコールサインとタイプの局は既に存在します';

  @override
  String get contactsRemovePrompt => '選択した局を削除しますか？';

  @override
  String get contactsNoExport => 'エクスポートする局がありません';

  @override
  String get contactsExportTitle => '局をエクスポート';

  @override
  String get contactsImportTitle => '局をインポート';

  @override
  String contactsExported(int count) {
    return '$count 局をエクスポートしました';
  }

  @override
  String contactsImported(int count) {
    return '$count 局をインポートしました';
  }

  @override
  String get contactsUnableOpen => 'アドレス帳を開けません';

  @override
  String get contactsInvalid => 'アドレス帳が無効です';

  @override
  String get contactsColCallsign => 'コールサイン';

  @override
  String get contactsColId => 'ID';

  @override
  String get contactsColName => '名前';

  @override
  String get contactsColDescription => '説明';

  @override
  String terminalHeaderWith(String callsign) {
    return 'ターミナル - $callsign';
  }

  @override
  String get terminalNoRadio => '接続に使用できる無線機がありません。';

  @override
  String get terminalShowCallsign => 'コールサインを表示';

  @override
  String get terminalWordWrap => '折り返し';

  @override
  String get terminalWaitForConnection => '接続を待機...';

  @override
  String get terminalConnectLocalBbs => 'ローカルBBSに接続';

  @override
  String get terminalWaitingForConnection => '接続を待機しています...';

  @override
  String terminalConnectedFrom(String callsign) {
    return '$callsign から接続されました';
  }

  @override
  String get terminalSend => '送信';

  @override
  String terminalConnectedTo(String callsign) {
    return '$callsign に接続しました';
  }

  @override
  String terminalConnectingTo(String callsign) {
    return '$callsign に接続中...';
  }

  @override
  String get terminalInvalidCallsignDest => 'コールサイン/宛先が無効です';

  @override
  String get terminalInvalidCallsign => 'コールサインが無効です';

  @override
  String get terminalNotConnected => '未接続';

  @override
  String get terminalBusy => 'ターミナルはすでに使用中です';

  @override
  String get terminalXaraRequiresAudio =>
      'XARA を使用するには無線機の音声を有効にしてください。XARA は Web および iOS では利用できません。';

  @override
  String get terminalXaraNoAnswer => 'XARA 接続に失敗したか、タイムアウトしました。';

  @override
  String get terminalXaraLockTimeout => '無線機をロックしてターミナルのチャンネルに合わせることができませんでした。';

  @override
  String get terminalXaraDisconnectTimeout =>
      'XARA の切断がタイムアウトしたため、リンクを強制終了しました。';

  @override
  String get terminalXaraPathInvalid =>
      '有効なデジピーターのコールサインを最大 2 つ、カンマで区切って入力してください。';

  @override
  String terminalError(String error) {
    return 'エラー: $error';
  }

  @override
  String get terminalBrotli => 'Brotli 圧縮パケットを受信しました（非対応）';

  @override
  String get terminalSendFile => 'ファイルを送信...';

  @override
  String get terminalSaveFileTitle => '受信したファイルを保存';

  @override
  String get terminalCancelTransfer => '転送をキャンセル';

  @override
  String get terminalTransferInProgress => 'ファイル転送が既に進行中です';

  @override
  String terminalSendingFile(String filename) {
    return '$filename を送信中...';
  }

  @override
  String terminalReceivingFile(String filename) {
    return '$filename を受信中...';
  }

  @override
  String terminalFileSent(String filename) {
    return 'ファイルを送信しました: $filename';
  }

  @override
  String terminalFileReceived(String filename, int bytes) {
    return 'ファイルを受信しました: $filename（$bytes バイト）';
  }

  @override
  String terminalFileTransferError(String message) {
    return 'ファイル転送エラー: $message';
  }

  @override
  String get audioSectionDevices => 'デバイス';

  @override
  String get audioRefreshDevices => 'デバイスリストを更新';

  @override
  String get audioOutput => '出力';

  @override
  String get audioInput => '入力';

  @override
  String get audioVolume => '音量';

  @override
  String get audioSquelch => 'スケルチ';

  @override
  String get audioSectionComputer => 'アプリケーション';

  @override
  String get audioApplication => '音量';

  @override
  String get audioMaster => 'マスター';

  @override
  String get audioMicGain => 'マイクゲイン';

  @override
  String get audioMicNotAvailable => 'このプラットフォームではマイクのキャプチャを利用できません。';

  @override
  String get audioMicNotSupported => 'ここではマイクのキャプチャに対応していません。';

  @override
  String get audioSpectRadio => '無線スペクトログラフ';

  @override
  String get audioSpectMic => 'マイクスペクトログラフ';

  @override
  String get audioSpectNone => 'スペクトログラフ';

  @override
  String get audioSpectMenuNone => 'スペクトログラフなし';

  @override
  String audioSignalQuality(String protocol) {
    return '$protocol 受信品質';
  }

  @override
  String audioSignalAnalysis(String protocol) {
    return '$protocol 信号解析';
  }

  @override
  String get audioDefault => 'デフォルト';

  @override
  String get audioMute => 'ミュート';

  @override
  String get audioUnmute => 'ミュート解除';

  @override
  String get audioEnable => '有効化';

  @override
  String get audioDisable => '無効化';

  @override
  String get audioNa => '該当なし';

  @override
  String get bbsCustomize => 'カスタマイズ...';

  @override
  String get bbsCustomizeTitle => 'BBSのカスタマイズ';

  @override
  String get bbsCustomizeGeneral => '一般';

  @override
  String get bbsCustomizeGames => 'ゲーム';

  @override
  String get bbsCustomizeAprs => 'APRS';

  @override
  String get bbsWelcomeMessage => 'ウェルカムメッセージ';

  @override
  String get bbsWelcomeMessageHelp => 'BBSメインメニューの上部に表示されます。';

  @override
  String get bbsAnnouncement => 'お知らせ';

  @override
  String get bbsAnnouncementEnable => 'お知らせを有効にする';

  @override
  String get bbsAnnouncementText => 'お知らせの本文';

  @override
  String get bbsAnnouncementHelp =>
      'このテキストを表示する [N]ews オプションをBBSメニューに追加します。接続時に局へ通知されます。';

  @override
  String get bbsCallsignLookup => 'コールサイン検索';

  @override
  String get bbsCallsignLookupEnable => 'コールサイン検索を有効にする';

  @override
  String get bbsCallsignLookupHelp =>
      'データベースがインストールされていれば、局は C <コールサイン> でオフラインのコールサインデータベースから免許情報を検索できます。';

  @override
  String get bbsUploads => 'アップロード';

  @override
  String get bbsMaxUploadSize => '最大アップロードサイズ（KB）';

  @override
  String bbsMaxUploadSizeInvalid(int max) {
    return '1～$max KBのサイズを入力してください';
  }

  @override
  String get bbsUploadsHelp => '局はAX.25接続上のYAPPまたはWeb BBSからファイルをアップロードします。';

  @override
  String get bbsDownloads => 'ダウンロード';

  @override
  String get bbsDownloadsHelp =>
      'BBSファイルエリアのすべてのファイルがダウンロード用に提供されます。ファイルを追加または削除して提供内容を選びます。';

  @override
  String get bbsManageFiles => 'ファイルを管理...';

  @override
  String get bbsGamesEnable => 'ゲームを有効にする';

  @override
  String get bbsGamesHelp => '局は G でゲームを一覧表示し、G <番号> で開始し、QUIT で終了します。';

  @override
  String get bbsGameGuess => '数当て';

  @override
  String get bbsGameHangman => 'ハングマン';

  @override
  String get bbsGameMorse => 'モールスクイズ';

  @override
  String get bbsGameTtt => '三目並べ';

  @override
  String get bbsAprsMessagesEnable => 'APRSメッセージを有効にする';

  @override
  String get bbsAprsMessagesHelp =>
      '局は A で受信したAPRSメッセージを、AM で自局宛のメッセージを一覧表示できます。';

  @override
  String get bbsAprsLookupEnable => 'APRS局の検索を有効にする';

  @override
  String get bbsAprsLookupHelp =>
      '局は AP <コールサイン> でAPRS局から最後に受信した位置、コメント、気象情報を確認できます。';

  @override
  String get bbsAprsHeardEnable => '受信したAPRS局の一覧を有効にする';

  @override
  String get bbsAprsHeardHelp => '局は AH で最近受信したAPRS局を一覧表示できます。';

  @override
  String get bbsCustomizeWinlink => 'Winlink';

  @override
  String get bbsWinlinkGateway => 'Winlinkゲートウェイ';

  @override
  String get bbsWinlinkGatewayEnable => 'Winlinkゲートウェイとして動作する';

  @override
  String get bbsWinlinkGatewayHelp =>
      '接続したWinlink局は、自局のコールサインでインターネット経由でWinlink CMSに中継されます。オフの場合やCMSに接続できない場合は、この局のローカルメールボックスとメールを交換します。';

  @override
  String get bbsCustomizeAccess => 'アクセス';

  @override
  String get bbsAccessMode => '局のアクセス';

  @override
  String get bbsAccessOpen => '拒否リストの局を除き、すべての局に公開';

  @override
  String get bbsAccessAllowListOnly => '許可リストの局のみ';

  @override
  String get bbsAccessHelp =>
      'SSIDなしのコールサイン(N0CALL)はすべてのSSIDに一致し、SSID付き(N0CALL-7)はそのSSIDのみに一致します。無線とWebのBBS接続に適用されます。Webのコールサインは検証されません。';

  @override
  String get bbsAllowList => '許可リスト';

  @override
  String get bbsDenyList => '拒否リスト';

  @override
  String get bbsAccessCallsign => 'コールサイン';

  @override
  String get bbsAccessAdd => '追加';

  @override
  String get bbsAccessRemove => '削除';

  @override
  String get bbsAccessEmpty => '局がありません';

  @override
  String get bbsAccessInvalidCallsign => '有効なコールサインを入力してください';

  @override
  String get bbsHeaderActive => 'BBS - アクティブ';

  @override
  String get bbsActivate => '有効化';

  @override
  String get bbsDeactivate => '無効化';

  @override
  String get bbsViewTraffic => 'トラフィックを表示';

  @override
  String get bbsClearTraffic => 'トラフィックをクリア';

  @override
  String get bbsClearStats => '統計をクリア';

  @override
  String get bbsColCallSign => 'コールサイン';

  @override
  String get bbsColLastSeen => '最終確認';

  @override
  String get bbsColStats => '統計';

  @override
  String get bbsTraffic => 'トラフィック';

  @override
  String get bbsJustNow => 'たった今';

  @override
  String get bbsFiles => 'ファイル';

  @override
  String get bbsFilesTitle => 'BBS ファイル';

  @override
  String get bbsFilesAdd => 'ファイルを追加...';

  @override
  String get bbsFilesOpenFolder => 'フォルダーを開く';

  @override
  String get bbsFilesEmpty =>
      'ファイルはまだありません。ここでファイルを追加するか、フォルダーにコピーするか、局にアップロードしてもらってください。';

  @override
  String get bbsFilesAllowUploads => '局が BBS にファイルをアップロードすることを許可する';

  @override
  String get bbsFilesColName => '名前';

  @override
  String get bbsFilesColSize => 'サイズ';

  @override
  String get bbsFilesColUploader => 'アップロード者';

  @override
  String get bbsFilesColDate => '日付';

  @override
  String get bbsFilesSysop => 'シスオペ';

  @override
  String bbsFilesDeleteConfirm(String name) {
    return '$name を削除しますか?';
  }

  @override
  String bbsFilesAddFailed(String name) {
    return '$name を追加できませんでした。';
  }

  @override
  String get bbsAllSessions => 'すべてのセッション';

  @override
  String bbsAllSessionsCount(int count) {
    return 'すべてのセッション ($count 件アクティブ)';
  }

  @override
  String get bbsSessionEnded => '終了';

  @override
  String get bbsNoActiveSessions => 'アクティブなセッションはありません';

  @override
  String get bbsSessionPickerTooltip => '表示するセッションを選択';

  @override
  String get bbsShowSessionTraffic => 'セッションの通信を表示';

  @override
  String bbsMinAgo(int n) {
    return '$n 分前';
  }

  @override
  String bbsHoursAgo(int n) {
    return '$n 時間前';
  }

  @override
  String bbsDaysAgo(int n) {
    return '$n 日前';
  }

  @override
  String get commonDelete => '削除';

  @override
  String get torrentAddFile => 'ファイルを追加';

  @override
  String get torrentShowDetails => '詳細を表示';

  @override
  String get torrentFileSaved => 'ファイルを保存しました。';

  @override
  String get torrentFileDataUnavailable => '保存エラー: ファイルデータを利用できません';

  @override
  String get torrentUnknownError => '不明なエラー';

  @override
  String get torrentSaveTitle => 'トレントファイルを保存';

  @override
  String get torrentNoRadios => '無線機が接続されていません。先に無線機を接続してください。';

  @override
  String get torrentMultiRadio => '複数無線機のトレントモードはまだ対応していません。';

  @override
  String get torrentDropSingle => 'ファイルは 1 つだけドロップしてください。';

  @override
  String get torrentDeletePrompt => '選択したトレントファイルを削除しますか？';

  @override
  String get torrentPause => '一時停止';

  @override
  String get torrentShare => '共有';

  @override
  String get torrentRequest => 'リクエスト';

  @override
  String get torrentSaveAs => '名前を付けて保存...';

  @override
  String get torrentDropToShare => '共有するファイルをドロップ';

  @override
  String get torrentNoFiles => 'トレントファイルがありません。共有するファイルを追加またはドロップしてください。';

  @override
  String get torrentUnknownSource => '不明';

  @override
  String get torrentColFile => 'ファイル';

  @override
  String get torrentColMode => 'モード';

  @override
  String get torrentDetailFileName => 'ファイル名';

  @override
  String get torrentDetailSource => 'ソース';

  @override
  String get torrentDetailFileSize => 'ファイルサイズ';

  @override
  String torrentBytes(int count) {
    return '$count バイト';
  }

  @override
  String get torrentDetailCompression => '圧縮';

  @override
  String get torrentDetailBlocks => 'ブロック';

  @override
  String get torrentDetailsTitle => 'トレントの詳細';

  @override
  String get torrentSelectPrompt => '詳細を表示するトレントを選択してください';

  @override
  String get torrentModePaused => '一時停止中';

  @override
  String get torrentModeSharing => '共有中';

  @override
  String get torrentModeRequesting => 'リクエスト中';

  @override
  String get torrentModeError => 'エラー';

  @override
  String get torrentCompUnknown => '不明';

  @override
  String get mailInbox => '受信トレイ';

  @override
  String get mailOutbox => '送信トレイ';

  @override
  String get mailDraft => '下書き';

  @override
  String get mailSent => '送信済み';

  @override
  String get mailArchive => 'アーカイブ';

  @override
  String get mailTrash => 'ゴミ箱';

  @override
  String get mailInternet => 'インターネット';

  @override
  String get mailDeleteTitle => 'メールを削除';

  @override
  String get mailMoveToTrashTitle => 'ゴミ箱に移動';

  @override
  String get mailDeletePermanent => '選択したメールを完全に削除しますか？この操作は元に戻せません。';

  @override
  String get mailMoveToTrashPrompt => '選択したメールをゴミ箱に移動しますか？';

  @override
  String get mailMove => '移動';

  @override
  String get mailMoveToMenu => '???';

  @override
  String mailSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のメッセージを選択中',
      one: '1 件のメッセージを選択中',
    );
    return '$_temp0';
  }

  @override
  String mailMoveToTrashPromptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '選択した $count 件のメッセージをゴミ箱に移動しますか？',
      one: '選択したメールをゴミ箱に移動しますか？',
    );
    return '$_temp0';
  }

  @override
  String mailDeletePermanentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '選択した $count 件のメッセージを完全に削除しますか？この操作は元に戻せません。',
      one: '選択したメールを完全に削除しますか？この操作は元に戻せません。',
    );
    return '$_temp0';
  }

  @override
  String mailMoveTo(String mailbox) {
    return '$mailbox に移動';
  }

  @override
  String get mailOpen => '開く';

  @override
  String get mailReply => '返信';

  @override
  String get mailReplyAll => '全員に返信';

  @override
  String get mailForward => '転送';

  @override
  String get mailShowPreview => 'プレビューを表示';

  @override
  String get mailBackup => 'メールをバックアップ...';

  @override
  String get mailRestore => 'メールを復元...';

  @override
  String get mailShowTraffic => 'トラフィックを表示...';

  @override
  String mailBackupFailed(String error) {
    return 'バックアップに失敗しました: $error';
  }

  @override
  String get mailBackupTitle => 'メールをバックアップ';

  @override
  String get mailBackupSuccess => 'バックアップが正常に完了しました。';

  @override
  String get mailRestoreTitle => 'メールを復元';

  @override
  String get mailRestoreUnableOpen => 'バックアップファイルを開けません';

  @override
  String mailRestoreFailed(String error) {
    return '復元に失敗しました: $error';
  }

  @override
  String get mailNew => '新規';

  @override
  String get mailNewMail => '新規メール';

  @override
  String get mailColTime => '時刻';

  @override
  String get mailColTo => '宛先';

  @override
  String get mailColFrom => '差出人';

  @override
  String get mailColSubject => '件名';

  @override
  String get mailSelectPreview => 'プレビューするメッセージを選択してください';

  @override
  String get commonUnknown => '不明';

  @override
  String get mapOfflineMode => 'オフラインモード';

  @override
  String get mapOfflineMap => 'オフライン地図';

  @override
  String get mapCacheArea => 'エリアをキャッシュ...';

  @override
  String get mapCenterGps => 'GPS を中心に表示';

  @override
  String get mapShowTracks => 'APRS軌跡を表示';

  @override
  String get mapShowAprsRf => 'APRS-RFを表示';

  @override
  String get mapShowMarkers => 'マーカーを表示';

  @override
  String get mapShowAirplanes => '航空機を表示';

  @override
  String get mapLargeMarkers => '大きなマーカー';

  @override
  String get mapShowAprsSymbols => 'APRSシンボルを表示';

  @override
  String get mapShowWinlinkGateways => 'Winlink ゲートウェイを表示';

  @override
  String get mapShowMeshCore => 'MeshCore 局を表示';

  @override
  String get meshTypeCompanion => 'コンパニオン';

  @override
  String get meshTypeRepeater => 'リピーター';

  @override
  String get meshTypeRoom => 'ルームサーバー';

  @override
  String get meshTypeSensor => 'センサー';

  @override
  String get winlinkGatewayFrequencies => '周波数';

  @override
  String get mapShowContactsOnly => '連絡先のみ表示';

  @override
  String get mapFilterAll => 'すべて';

  @override
  String get mapFilterLast30 => '過去 30 分';

  @override
  String get mapFilterLastHour => '過去 1 時間';

  @override
  String get mapFilterLast6 => '過去 6 時間';

  @override
  String get mapFilterLast12 => '過去 12 時間';

  @override
  String get mapFilterLast24 => '過去 24 時間';

  @override
  String get mapCacheTitle => '地図エリアをキャッシュ';

  @override
  String mapCachePrompt(int count, int minZoom, int maxZoom) {
    return 'ズームレベル $minZoom〜$maxZoom の $count 個のタイルをダウンロードしますか？\n\n選択したエリアがオフライン使用のためにキャッシュされます。';
  }

  @override
  String get mapDownloadingTitle => 'タイルをダウンロード中';

  @override
  String mapTilesProgress(int done, int total) {
    return '$done / $total タイル';
  }

  @override
  String get mapDragToSelect => 'キャッシュするエリアをドラッグして選択してください';

  @override
  String get mapMeasureTool => '距離を測定';

  @override
  String get mapStationMessage => 'メッセージを送信';

  @override
  String get mapStationCenter => '局にズーム';

  @override
  String get mapStationAddContact => '連絡先を追加';

  @override
  String get mapStationAddWinlink => 'Winlink を追加';

  @override
  String get mapStationsHere => 'ここの局';

  @override
  String get mapWinlinkSyncMail => '??????';

  @override
  String get mapWinlinkSyncUnavailable => '??????????????????????????????????';

  @override
  String get mapWinlinkChooseFrequency => '?????????';

  @override
  String get mapWinlinkChooseRadio => '???';

  @override
  String get aprsNoChannel => 'APRS チャンネルを持つ無線機がありません';

  @override
  String get aprsNoLoadedChannels => 'チャンネルが読み込まれた無線機がありません';

  @override
  String get aprsDetails => '詳細...';

  @override
  String get aprsShowLocation => '位置を表示...';

  @override
  String get aprsSetReceiver => '受信者に設定';

  @override
  String get aprsCopyMessage => 'メッセージをコピー';

  @override
  String get aprsCopyCallsign => 'コールサインをコピー';

  @override
  String get callsignLookup => '検索...';

  @override
  String get aprsCopyChannel => 'チャンネルをコピー';

  @override
  String get aprsClearTitle => 'APRS メッセージをクリア';

  @override
  String get aprsClearPrompt =>
      'すべての APRS メッセージをクリアしますか？これにより地図上のすべての APRS マーカーも削除されます。この操作は元に戻せません。';

  @override
  String get aprsClearContactPrompt => 'この連絡先とのすべてのメッセージをクリアしますか？この操作は元に戻せません。';

  @override
  String get aprsShowAll => 'テレメトリを表示';

  @override
  String get aprsShowAprsIs => 'APRS-ISを表示';

  @override
  String get aprsMessengerMode => 'メッセンジャーモード';

  @override
  String get aprsAllMessages => 'すべての APRS メッセージ';

  @override
  String get aprsAddContact => '連絡先を追加...';

  @override
  String get aprsNoConversations => '会話はまだありません';

  @override
  String get aprsSelectConversation => '会話を選択';

  @override
  String get aprsSendSms => 'SMS メッセージを送信...';

  @override
  String get aprsWeatherReport => '気象レポート...';

  @override
  String get aprsBeaconSettingsMenu => 'ビーコン設定...';

  @override
  String get aprsSoftwareBeaconMenu => 'ソフトウェアビーコン...';

  @override
  String get softwareBeaconTitle => 'ソフトウェアビーコン';

  @override
  String get softwareBeaconIntro =>
      'ソフトウェアビーコンは、あなたのコールサインを使用して「APRS」チャンネルでAPRSの位置またはステータスを定期的に送信します。設定されている場合はインターネット（APRS-IS）経由で送信され、無線機が選択されている場合は選択した無線機経由でも送信されます。';

  @override
  String get softwareBeaconSymbol => 'APRSシンボル';

  @override
  String get softwareBeaconMessage => 'メッセージ';

  @override
  String get softwareBeaconMessageHint => '任意のステータステキスト';

  @override
  String get softwareBeaconIncludeLocation => '自分の位置情報を含める';

  @override
  String get softwareBeaconRadio => '優先する無線機';

  @override
  String get softwareBeaconInternetOnly => 'インターネットのみ';

  @override
  String get softwareBeaconNoCallsign =>
      'ソフトウェアビーコンを使用する前に、設定でコールサインを設定してください。';

  @override
  String get softwareBeaconManual => '手動';

  @override
  String aprsSoftwareBeaconActive(String interval) {
    return 'ソフトウェアビーコンがアクティブです。間隔: $interval。クリックでオプションを表示します。';
  }

  @override
  String get aprsSoftwareBeaconManualMode =>
      'ソフトウェアビーコンは手動モードです。クリックでオプションを表示します。';

  @override
  String get aprsSoftwareBeaconSendNow => '今すぐビーコンを送信';

  @override
  String get aprsSoftwareBeaconSent => 'ビーコンを送信しました。';

  @override
  String get aprsSoftwareBeaconNotSent =>
      'ビーコンを送信できませんでした。コールサインを設定し、位置情報またはメッセージを含めてください。';

  @override
  String get aprsSoftwareBeaconNoLocation =>
      'ビーコンを送信できませんでした。位置情報がまだ取得できていません。位置情報ソース（手動、デバイス、GPS、または無線機のGPS）を設定するか、ビーコンメッセージを追加してください。';

  @override
  String get softwareBeaconSmartHint =>
      '一定の距離を移動したり方向を変えたりすると、インターバルビーコンの間に追加のビーコンを送信します。';

  @override
  String get aprsDigipeaterMenu => 'デジピーター...';

  @override
  String get digipeaterTitle => 'APRS デジピーター';

  @override
  String get digipeaterIntro =>
      'デジピーターは、APRS チャンネルで受信した対象の APRS パケットを再送信します。有効な場合、選択した無線機は APRS チャンネルにロックされます。';

  @override
  String get digipeaterEnable => 'デジピーターを有効にする';

  @override
  String get digipeaterRadio => '無線機';

  @override
  String get digipeaterHandleWideN => 'WIDEn-N パケットを中継する';

  @override
  String get digipeaterFillIn => 'フィルインのみ (WIDE1-1)';

  @override
  String get digipeaterSubstituteCall => '自分のコールサインを経路に挿入する';

  @override
  String get digipeaterMaxHops => '最大ホップ数';

  @override
  String get digipeaterDedupSeconds => '重複除外ウィンドウ (秒)';

  @override
  String get digipeaterAliases => 'カスタムエイリアス';

  @override
  String get digipeaterAliasesHint => '例: RELAY, WIDE1-1';

  @override
  String get digipeaterAliasesInvalid => '1つ以上のエイリアスが有効なコールサインではありません。';

  @override
  String get digipeaterNoCallsign => 'デジピーターを使用する前に、設定でコールサインを構成してください。';

  @override
  String get digipeaterNoAprsChannel =>
      '選択した無線機に APRS チャンネルがありません。デジピーターを有効にするには構成してください。';

  @override
  String get aprsDropShare => 'このチャンネルを共有するにはドロップ';

  @override
  String get aprsBeaconWarning =>
      '現在のチャンネルでビーコンのブロードキャストが有効になっていますが、これは推奨されません。';

  @override
  String aprsBeaconActive(String interval) {
    return '無線ビーコンがアクティブです。間隔: $interval。';
  }

  @override
  String get aprsBeaconSettings => 'ビーコン設定';

  @override
  String aprsIntervalSeconds(int count) {
    return '$count 秒';
  }

  @override
  String get aprsIntervalMinute => '1 分';

  @override
  String aprsIntervalMinutes(int count) {
    return '$count 分';
  }

  @override
  String get aprsMissingChannel =>
      '接続中の無線機に「APRS」チャンネルが設定されていません。APRS メッセージを送受信するには APRS チャンネルを追加してください。';

  @override
  String aprsMissingRoute(String route) {
    return 'この連絡先の APRS ルート「$route」は存在しません。連絡先を更新するまで、メッセージはデジピーター経路なしで送信されます。';
  }

  @override
  String get aprsSetup => '設定';

  @override
  String get aprsTypeMessage => 'メッセージを入力...';

  @override
  String get commonYes => 'はい';

  @override
  String get commonNo => 'いいえ';

  @override
  String get commonSend => '送信';

  @override
  String commonSavedTo(String path) {
    return '$path に保存しました';
  }

  @override
  String commsFailedLoadImage(String error) {
    return '画像の読み込みに失敗しました: $error';
  }

  @override
  String commsFailedSaveImage(String error) {
    return '画像の保存に失敗しました: $error';
  }

  @override
  String commsFailedEncodeSstv(String error) {
    return 'SSTV オーディオのエンコードに失敗しました: $error';
  }

  @override
  String commsFailedLoadAudio(String error) {
    return 'オーディオの読み込みに失敗しました: $error';
  }

  @override
  String get commsUnsupportedWav => '非対応または空の WAV ファイルです。';

  @override
  String get commsSstvWebUnavailable => 'Web では SSTV 画像の録画/送信を利用できません。';

  @override
  String get commsNoRadioVoice => '音声送信用の無線機が接続されていません。';

  @override
  String get commsSelectImageTitle => 'SSTV 用の画像を選択';

  @override
  String get commsSelectWavTitle => 'WAV オーディオファイルを選択';

  @override
  String get commsRecordingWebUnavailable => 'Web ではファイルからの録音再生を利用できません。';

  @override
  String get commsFileNoLongerExists => 'ファイルはもう存在しません。';

  @override
  String get commsSaveAsTitle => '名前を付けて保存';

  @override
  String get commsExportCsv => 'CSV形式で保存...';

  @override
  String get commsExportTxt => 'TXT形式で保存...';

  @override
  String get commsSearchHistory => '?????...';

  @override
  String get commsSearchTitle => '?????';

  @override
  String get commsSearchHint => '????????????????????';

  @override
  String get commsSearchTypeAll => '??????';

  @override
  String get commsSearchTypeSpeech => '??';

  @override
  String get commsSearchTypeMessages => '?????????';

  @override
  String get commsSearchTypeMorse => '????';

  @override
  String get commsSearchTypeRecordings => '??';

  @override
  String get commsSearchTypePictures => '??';

  @override
  String get commsSearchTypeOther => '???';

  @override
  String get commsSearchDirectionAll => '?????';

  @override
  String get commsSearchDirectionReceived => '??';

  @override
  String get commsSearchDirectionSent => '??';

  @override
  String get commsSearchAnyDate => '??????';

  @override
  String get commsSearchClearDates => '??????';

  @override
  String commsSearchMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ???',
    );
    return '$_temp0';
  }

  @override
  String commsSearchPageResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '?????? $count ?',
    );
    return '$_temp0';
  }

  @override
  String get commsSearchNoResults => '????????????';

  @override
  String get commsSearchSaveResults => '?????';

  @override
  String commsSearchExportLimited(int count) {
    return '???????????? $count ??????????';
  }

  @override
  String get commsNoMessagesToSave => '保存するメッセージがありません';

  @override
  String get commsTransmitDisabledAprs =>
      'VFO A が APRS チャンネルに設定されている場合、送信は無効になります。';

  @override
  String get commsAprsSatelliteUseAprsTab =>
      'APRS 衛星を追跡中です。送信には APRS タブを使用してください。';

  @override
  String get commsWaitTransmission => '現在の送信が完了するまでお待ちください。';

  @override
  String get commsConnectRadioChat => 'チャットメッセージを送信する前に無線機を接続してください。';

  @override
  String get commsEnableAudioMode => 'このモードで送信する前にオーディオ（「有効化」ボタン）を有効にしてください。';

  @override
  String get commsMicNotSupported => 'このプラットフォームではマイクのキャプチャに対応していません。';

  @override
  String get commsConnectRadioPtt => 'プッシュトゥトークを使用する前に無線機を接続してください。';

  @override
  String get commsEnableAudioPtt =>
      'プッシュトゥトークを使用する前にオーディオ（「有効化」ボタン）を有効にしてください。';

  @override
  String get commsSwitchChatShare => 'チャンネルを共有するにはチャットモードに切り替えてください。';

  @override
  String get commsModePtt => 'PTT';

  @override
  String get commsModeChat => 'チャット';

  @override
  String get commsModeSpeak => '読み上げ';

  @override
  String get commsModeMorse => 'モールス';

  @override
  String get morseBeaconMenu => 'モールスビーコン…';

  @override
  String get morseBeaconTitle => 'モールスビーコン';

  @override
  String get morseBeaconInterval => '送信間隔（分）';

  @override
  String get morseBeaconClear => '送信に必要な空き時間（秒）';

  @override
  String morseBeaconSpeed(int wpm) {
    return '速度：$wpm WPM';
  }

  @override
  String get morseBeaconListen => '試聴';

  @override
  String get morseBeaconStart => 'ビーコンを開始';

  @override
  String morseBeaconNext(String time) {
    return '次の送信まで $time';
  }

  @override
  String get morseBeaconWaiting => 'チャンネルが空くまで待機中';

  @override
  String get morseBeaconSending => '送信中';

  @override
  String get morseBeaconSendNow => '今すぐ送信';

  @override
  String get morseBeaconPreviewFailed => 'モールス信号を試聴できませんでした。';

  @override
  String get morseBeaconUnavailable =>
      '音声が有効な接続済みの無線機で、送信可能な FM チャンネルを選択してください。';

  @override
  String get morseBeaconFailed => '送信が停止したか失敗しました。再試行するにはビーコンを開始してください。';

  @override
  String get commsModeDtmf => 'DTMF';

  @override
  String get commsRecordAudio => 'オーディオを録音';

  @override
  String get commsSendImage => '画像を送信...';

  @override
  String get commsSendAudio => 'オーディオを送信...';

  @override
  String get commsPttReleaseSettings => 'PTT リリース設定...';

  @override
  String get commsClearHistory => '履歴をクリア';

  @override
  String get commsShowImage => '画像を表示...';

  @override
  String get commsPlayRecording => '録音を再生...';

  @override
  String get commsSaveAsMenu => '名前を付けて保存...';

  @override
  String get commsShowLocation => '位置を表示';

  @override
  String get commsClearHistoryPrompt => '音声履歴を本当にクリアしますか？';

  @override
  String get commsAudioMuted => 'オーディオはミュートされています。';

  @override
  String get commsUnmute => 'ミュート解除';

  @override
  String get commsDeemphasisWarning =>
      'VFO A チャンネルのディエンファシスがオンになっており、データ転送を劣化させます。';

  @override
  String get commsAudioRelay => 'オーディオリレー';

  @override
  String get commsAudioRelayWarning =>
      'オーディオリレーをオンにすると、受信した音声を録音し、受信終了直後にバッファした録音を送信してエコーリレー機能を実現します。一般的に高所からの中継や、直接接続されていない2地点間の第三者中継に使用されます。一般的な中継局でオンにすると、通信の混乱を招きます。';

  @override
  String get commsAudioRelayEnable => '有効にする';

  @override
  String get commsAudioRelayEnabledBanner =>
      'オーディオリレーが有効です。無線機は受信したすべてを再送信します。';

  @override
  String get commsAudioRelayDisable => '無効にする';

  @override
  String get commsPttTransmitting => '送信中';

  @override
  String get commsPttHold => 'PTT - 押している間送信';

  @override
  String get commsDtmfHint => 'DTMF 数字を入力（0-9、*、#）...';

  @override
  String get commsChannelInfo => 'チャンネル情報';

  @override
  String get commsAllStarNodeTitle => 'AllStarLink ノード';

  @override
  String get commsAllStarNodeStart => 'ノードを開始';

  @override
  String get commsAllStarNodeNotConfigured =>
      'ノードをホストする前に、設定 → AllStarLink で AllStarLink のノード番号とパスワードを設定してください。';

  @override
  String commsAllStarNodeControlOpNotice(String node) {
    return 'AllStarLink ノード $node をホストしますか？この無線機はすべてのネットワーク音声を RF に中継します。あなたは制御操作者であり、すべての送信に責任を負います。';
  }

  @override
  String commsAllStarNodeHosting(int count) {
    return 'AllStarLink ノードをホスト中（$count 接続）';
  }

  @override
  String get mailComposeNewTitle => '新規メッセージ';

  @override
  String get mailComposeEditTitle => 'メッセージを編集';

  @override
  String get mailDiscardChanges => 'このメッセージの変更を破棄しますか？';

  @override
  String get mailDiscardMessage => 'このメッセージを破棄しますか？';

  @override
  String get mailDiscard => '破棄';

  @override
  String get mailAddCc => 'Cc を追加';

  @override
  String get mailCc => 'Cc';

  @override
  String get mailRemoveCc => 'Cc を削除';

  @override
  String get mailAddContact => '連絡先から追加';

  @override
  String get mailContactsTitle => '連絡先';

  @override
  String get mailNoContacts => '連絡先が見つかりません';

  @override
  String get mailAddToContacts => '連絡先に追加';

  @override
  String get mailMessageLabel => 'メッセージ';

  @override
  String get mailSaveDraft => '下書きを保存';

  @override
  String get mailAttachmentsLabel => '添付ファイル';

  @override
  String get mailAddAttachment => '添付ファイルを追加';

  @override
  String get mailRemoveAttachment => '添付ファイルを削除';

  @override
  String get mailSaveAttachment => '添付ファイルを保存';

  @override
  String get mailAttachmentDropHint => 'ここにファイルをドラッグ＆ドロップして添付';

  @override
  String mailAttachmentReadFailed(String name) {
    return 'ファイルを読み込めませんでした: $name';
  }

  @override
  String mailAttachmentSaved(String name) {
    return '「$name」を保存しました';
  }

  @override
  String mailAttachmentLargeWarning(String size) {
    return '大きな添付ファイル（$size）は無線での送信に時間がかかることがあります。';
  }

  @override
  String get smsTitle => 'APRS SMS';

  @override
  String get smsPhoneNumber => '電話番号';

  @override
  String get smsAliasLabel => 'エイリアス';

  @override
  String get smsOperation => '操作';

  @override
  String get smsOpSendPhone => '電話番号にメッセージを送信';

  @override
  String get smsOpSendAlias => 'エイリアスにメッセージを送信';

  @override
  String get smsOpCreateAlias => 'エイリアスを作成';

  @override
  String get smsOpRemoveAlias => 'エイリアスを削除';

  @override
  String get smsOpCheckMissed => '見逃したメッセージを確認';

  @override
  String get smsOpDeleteMissed => '見逃したメッセージを削除';

  @override
  String get smsHelpSendPhone =>
      '宛先の電話番号とメッセージを入力します。番号は米国・カナダ・プエルトリコで 10 桁、オーストラリアで 11 桁、英国で 12 桁で、先頭の 1 は付けません。';

  @override
  String get smsHelpSendAlias => '以前に作成したエイリアスとメッセージを入力します。';

  @override
  String get smsHelpCreateAlias =>
      '電話番号に短いエイリアスを作成すると、毎回番号を入力する必要がなくなります。先頭の 1 を付けない 10 桁の番号を使用します（英国: 12 桁）。';

  @override
  String get smsHelpRemoveAlias =>
      '以前に作成したエイリアスを削除します。電話番号は作成時に使用したものと一致する必要があります。';

  @override
  String get smsHelpCheckMissed =>
      '見逃した可能性のあるメッセージの再送信をゲートウェイに依頼します。他の入力は不要です。';

  @override
  String get smsHelpDeleteMissed =>
      'すべての SSID を含め、あなたのコールサイン宛てにキューされている見逃したメッセージをすべて削除します。元に戻せません。';

  @override
  String get smsIntro =>
      '米国、プエルトリコ、カナダ、オーストラリア、英国の電話に SMS メッセージを送信できます。ただし、その番号が既にサービスを承認している必要があります。次の場所で登録できます: ';

  @override
  String get locationTitle => '位置';

  @override
  String get beaconIntro =>
      '位置、電圧、カスタムメッセージなど、無線機が自身の情報をブロードキャストする方法を変更します。近くの他の局はこの情報を見ることができます。';

  @override
  String beaconRadio(String name) {
    return '無線機: $name';
  }

  @override
  String get beaconSection => 'ビーコン';

  @override
  String get beaconPacketFormat => 'パケット形式';

  @override
  String get beaconInterval => 'ビーコン間隔';

  @override
  String get beaconAprsCallsign => 'APRS コールサイン';

  @override
  String get beaconCallsignHint => 'コールサイン - 局 ID';

  @override
  String get beaconCallsignInvalid => '有効なコールサインと局 ID を入力してください（例: W1AW-5）';

  @override
  String get beaconAprsMessage => 'APRS メッセージ';

  @override
  String get beaconAprsPath => 'APRS ルート';

  @override
  String get beaconAprsPathInvalid =>
      'カンマで区切って1つまたは2つの有効な局を入力してください（例: WIDE1-1,WIDE2-1）';

  @override
  String get beaconShareLocation => '位置を共有';

  @override
  String get beaconSendVoltage => '電圧を送信';

  @override
  String get beaconAllowPositionCheck => '位置チェックを許可';

  @override
  String get beaconSmartBeacon => 'スマートビーコン';

  @override
  String get beaconChannelCurrent => '現在（非推奨）';

  @override
  String beaconEverySeconds(int n) {
    return '$n 秒ごと';
  }

  @override
  String beaconEveryMinutes(int n) {
    return '$n 分ごと';
  }

  @override
  String get xaraSettingsTitle => 'XARA 設定';

  @override
  String get xaraSettingsKeyUp => '送信前の無音時間 (ms)';

  @override
  String get xaraSettingsKeyUpHelp =>
      '各バーストの前に無音時間を設け、無線機が送信を開始し、相手局のスケルチが開くのを待ちます。';

  @override
  String get xaraSettingsLatency => '送信遅延 (ms)';

  @override
  String get xaraSettingsLatencyHelp =>
      '音声を無線機に渡してから相手局に聞こえるまでの遅延です。送信前の無音時間は含めないでください。XARA が自動的に加算します。遅延が短すぎると応答を受信できない場合があります。';

  @override
  String xaraSettingsDefaultMs(int value) {
    return '既定値: $value ms。範囲: 0-5000 ms。';
  }

  @override
  String get xaraSettingsTimingInvalid => '0 から 5000 までの整数を入力してください。';

  @override
  String get xaraSettingsLinkWarning =>
      'これらの設定はすべての XARA 無線機に適用されます。変更した時間設定を保存すると、アクティブな XARA リンクがすべて切断されます。';

  @override
  String get xaraSettingsRestoreDefaults => '既定値に戻す';

  @override
  String get xaraSettingsSave => '保存';

  @override
  String get data2gSettingsTitle => 'Data2G FM 設定';

  @override
  String get data2gSettingsLatencyHelp =>
      '音声を無線機に渡してから相手局に聞こえるまでの遅延です。送信前の無音時間は含めないでください。Data2G が自動的に加算します。遅延が短すぎると応答を受信できない場合があります。';

  @override
  String get data2gSettingsApplyNote =>
      'これらの設定はすべての Data2G FM 無線機に適用され、アクティブなリンクを切断せずに即座に反映されます。';

  @override
  String get assConnectTerminal => 'ターミナル局に接続';

  @override
  String get assConnectBbs => 'BBS 局に接続';

  @override
  String get assConnectWinlink => 'Winlink ゲートウェイに接続';

  @override
  String get assConnectStation => '局に接続';

  @override
  String get assNew => '新規…';

  @override
  String get attSelectFile => '共有するファイルを選択';

  @override
  String get attCompressing => '圧縮中...';

  @override
  String get attTitle => 'トレントファイルを追加';

  @override
  String get attSelect => '選択...';

  @override
  String get attDescriptionOptional => '説明（任意）';

  @override
  String get stationTitleVoice => '音声局';

  @override
  String get stationTitleAprs => 'APRS 局';

  @override
  String get stationTitleTerminal => 'ターミナル局';

  @override
  String get stationTitleWinlink => 'Winlink ゲートウェイ';

  @override
  String get stationTitleGeneric => '局';

  @override
  String get stationTitleSms => 'SMS / 電話の連絡先';

  @override
  String get stationTitleEmail => 'メールの連絡先';

  @override
  String get stationPhoneNumber => '電話番号';

  @override
  String get stationEmail => 'メールアドレス';

  @override
  String get stationInvalidEmail => '無効なメールアドレス';

  @override
  String get contactAvatarCustomize => 'アバターをカスタマイズ';

  @override
  String get contactAvatarChooseLogo => 'ロゴを選択...';

  @override
  String get contactAvatarChooseImage => '画像を選択...';

  @override
  String get contactAvatarPaste => '貼り付け';

  @override
  String get contactAvatarReset => 'デフォルトにリセット';

  @override
  String get contactAvatarCropTitle => '画像をトリミング';

  @override
  String get contactAvatarImageError => '画像を読み込めません';

  @override
  String get stationTypeOptionVoice => '音声 / 汎用局';

  @override
  String get stationTypeLabel => '局のタイプ';

  @override
  String get stationAprsRoute => 'APRS ルート';

  @override
  String get stationUseAuth => 'メッセージ認証を使用';

  @override
  String get stationAuthPassword => '認証パスワード';

  @override
  String get stationPasswordRequired => 'パスワードが必要です';

  @override
  String get stationTerminalProtocol => 'ターミナルプロトコル';

  @override
  String get stationAx25Destination => 'AX.25 宛先（例: CALL-1）';

  @override
  String get stationAx25Invalid => 'AX.25 アドレスが無効です';

  @override
  String get stationAx25Path => 'デジピーターパス（例: RELAY-1,WIDE1-1）';

  @override
  String get stationAx25PathInvalid => 'デジピーターパスが無効です（最大8ホップ）';

  @override
  String get stationModem => 'モデム';

  @override
  String get apdTitle => 'APRS パケットの詳細';

  @override
  String get apdCopyAll => 'すべてコピー';

  @override
  String get apdCopyValue => '値をコピー';

  @override
  String get apdValueCopied => '値をコピーしました';

  @override
  String get apdAllValuesCopied => 'すべての値をコピーしました';

  @override
  String get apdNoDetails => '利用可能な詳細はありません。';

  @override
  String get apdShowLocation => '位置を表示...';

  @override
  String get acfgTitle => 'APRS チャンネルを設定';

  @override
  String get acfgIntro =>
      'APRS 周波数は世界の地域によって異なります。このサイトを使用して適切な周波数を見つけ、APRS チャンネルを設定してください。';

  @override
  String get acfgConfiguration => 'APRS 設定';

  @override
  String get acfgFrequency => '周波数';

  @override
  String get acfgFrequencyHint => '北米 144.39\nヨーロッパ 144.80';

  @override
  String get acfgChannelOverwritten => '選択したチャンネルは上書きされます';

  @override
  String get sstvSendTitle => 'SSTV 画像を送信';

  @override
  String sstvSendTitleNamed(String name) {
    return 'SSTV 画像を送信 - $name';
  }

  @override
  String get sstvMode => 'モード:';

  @override
  String get sstvDragCrop => '写真をドラッグして切り抜き位置を調整できます。';

  @override
  String get sstvDragText => '文字をタップして選択、ドラッグして移動できます。';

  @override
  String get sstvAddText => '文字を追加';

  @override
  String get sstvOverlayText => '重ねる文字';

  @override
  String get sstvFont => 'フォント';

  @override
  String get sstvFontSans => 'サンセリフ';

  @override
  String get sstvFontSerif => 'セリフ';

  @override
  String get sstvFontMono => '等幅';

  @override
  String get sstvFontSize => '文字サイズ';

  @override
  String get sstvTextColor => '文字色';

  @override
  String get sstvBackgroundColor => '背景色';

  @override
  String get sstvBackgroundOpacity => '背景の不透明度';

  @override
  String get sstvRenderFailed => '画像を準備できませんでした。もう一度お試しください。';

  @override
  String sstvTransmitTime(String time) {
    return '送信時間: 約 $time';
  }

  @override
  String get msgdTitle => 'メッセージの詳細';

  @override
  String get msgdFieldType => 'タイプ';

  @override
  String get msgdFieldDirection => '方向';

  @override
  String get msgdFieldTime => '時刻';

  @override
  String get msgdFieldSource => 'ソース';

  @override
  String get msgdFieldReceiver => '受信者';

  @override
  String get msgdFieldDuration => '長さ';

  @override
  String get msgdFieldLatitude => '緯度';

  @override
  String get msgdFieldLongitude => '経度';

  @override
  String get msgdFieldMessage => 'メッセージ';

  @override
  String get msgdFieldFile => 'ファイル';

  @override
  String get msgdDirReceived => '受信';

  @override
  String get msgdDirSent => '送信';

  @override
  String get msgdTypeVoice => '音声';

  @override
  String get msgdTypeVoiceClip => '音声クリップ';

  @override
  String get msgdTypeRecording => '録音';

  @override
  String get msgdTypeSstvPicture => 'SSTV 画像';

  @override
  String get msgdTypeIdentification => '識別';

  @override
  String get msgdTypeChatMessage => 'チャットメッセージ';

  @override
  String get msgdTypeAx25Packet => 'AX.25 パケット';

  @override
  String get rpbFailedToLoad => '録音の読み込みに失敗しました。';

  @override
  String get ivwFailedToLoad => '画像の読み込みに失敗しました。';

  @override
  String get rawTitle => '生の無線コマンド';

  @override
  String get rawCommand => 'コマンド';

  @override
  String get rawHexPayload => 'HEX ペイロード（任意）';

  @override
  String get rawResponse => '応答';

  @override
  String get identTitle => 'PTT リリース設定';

  @override
  String get identDescription =>
      '有効にすると、送信中のチャンネルで PTT を離すたびに、コールサインや位置情報を送信します。';

  @override
  String get identCallsignHint => 'コールサイン - 局 ID を入力';

  @override
  String get identCallsignDisplayNote => 'ここで入力したコールサインは無線機のディスプレイに表示されます。';

  @override
  String get identSendCallsign => 'コールサインを送信';

  @override
  String get identSendPosition => '位置を送信';

  @override
  String get commonOn => 'オン';

  @override
  String get commonOff => 'オフ';

  @override
  String get commonNone => 'なし';

  @override
  String chChannelNumber(int n) {
    return 'チャンネル $n';
  }

  @override
  String chChShort(int n) {
    return 'チャンネル $n';
  }

  @override
  String get chMoreSettings => '詳細設定';

  @override
  String get chMore => '詳細';

  @override
  String get chChannelNameHint => 'チャンネル名';

  @override
  String get chFrequencyMhz => '周波数 (MHz)';

  @override
  String get chReceiveMhz => '受信 (MHz)';

  @override
  String get chTransmitMhz => '送信 (MHz)';

  @override
  String get chMode => 'モード';

  @override
  String get chPower => '出力';

  @override
  String get chBandwidth => '帯域幅';

  @override
  String get chReceiveTone => '受信トーン（CTCSS / DCS）';

  @override
  String get chTransmitTone => '送信トーン（CTCSS / DCS）';

  @override
  String get chDisableTransmit => '送信を無効化';

  @override
  String get chMute => 'ミュート';

  @override
  String get chScan => 'スキャン';

  @override
  String get chTalkAround => 'トークアラウンド';

  @override
  String get chDeemphasis => 'ディエンファシス';

  @override
  String get chPowerHigh => '高';

  @override
  String get chPowerMedium => '中';

  @override
  String get chPowerLow => '低';

  @override
  String get chBandwidthWide => '25 KHz ワイド';

  @override
  String get chBandwidthNarrow => '12.5 KHz ナロー';

  @override
  String get channelImportFetching => 'ウェブページからチャンネルを取得しています…';

  @override
  String get channelImportUnsupportedSite => 'このウェブサイトはチャンネルのインポートに対応していません。';

  @override
  String get channelImportFetchFailed => 'ウェブページをダウンロードできませんでした。';

  @override
  String get channelImportParseFailed => 'そのページにチャンネル情報が見つかりませんでした。';

  @override
  String get chClearTitle => 'チャンネルをクリア';

  @override
  String chClearConfirm(int n) {
    return 'チャンネル $n をクリアしますか？\n\nこれにより、無線機のこの位置の周波数、名前、設定が削除されます。';
  }

  @override
  String get cdRxFrequency => 'RX 周波数';

  @override
  String get cdTxFrequency => 'TX 周波数';

  @override
  String get cdRxModulation => 'RX 変調';

  @override
  String get cdTxModulation => 'TX 変調';

  @override
  String get cdRxTone => 'RX トーン';

  @override
  String get cdTxTone => 'TX トーン';

  @override
  String get cdTxDisabled => '送信が無効';

  @override
  String get cdTalkAround => 'トークアラウンド';

  @override
  String get cdEmpty => '（空）';

  @override
  String get cdBandwidthWide => '25 kHz（ワイド）';

  @override
  String get cdBandwidthNarrow => '12.5 kHz（ナロー）';

  @override
  String get gpsDetailsTitle => 'GPS の詳細';

  @override
  String get gpsDisabled => 'GPS 無効';

  @override
  String get gpsLock => 'GPS ロック';

  @override
  String get gpsNoLock => 'GPS ロックなし';

  @override
  String get mdbgTitle => 'Winlink トラフィック';

  @override
  String get mdbgNoTraffic => '現在トラフィックはありません。';

  @override
  String get fwTitle => '無線機のファームウェア更新';

  @override
  String get fwPendingUpdatePrompt =>
      'この無線機には別のファームウェアイメージの更新が保留されています。その更新を破棄して、選択したイメージを転送しますか？更新中は無線機の電源を入れたままにし、近くのスマートフォンのBluetoothをオフにしてください。';

  @override
  String get fwPendingKeep => '保留中の更新を保持';

  @override
  String get fwPendingReplace => '破棄して置き換える';

  @override
  String get fwPendingPreserved => '保留中のファームウェア更新を保持しました。置き換え用のイメージは転送されていません。';

  @override
  String get fwStatusInitial =>
      'オンラインでファームウェア更新を確認するか、ディスクからファームウェアファイルを読み込みます。';

  @override
  String get fwErrNotConnected => '無線機が接続されていません。';

  @override
  String get fwErrNoDeviceInfo => '無線機のデバイス情報がまだ利用できません。';

  @override
  String get fwStatusChecking => 'ファームウェア更新を確認中…';

  @override
  String get fwErrNoServerInfo => 'ベンダーサーバーがファームウェア情報を返しませんでした。';

  @override
  String fwUpdateAvailable(String version) {
    return 'ファームウェア更新 $version が利用可能です。以下のリリースノートを確認してから、ダウンロードして更新してください。';
  }

  @override
  String fwErrCheckFailed(String error) {
    return '更新の確認に失敗しました: $error';
  }

  @override
  String get fwPickTitle => 'ファームウェアファイルを選択';

  @override
  String fwLoaded(String name, String size, String md5) {
    return '$name を読み込みました: $size（MD5 $md5…）。';
  }

  @override
  String fwErrLoadFailed(String error) {
    return 'ファームウェアファイルを読み込めません: $error';
  }

  @override
  String get fwSaveTitle => 'ファームウェアファイルを保存';

  @override
  String fwSavedTo(String path) {
    return 'ファームウェアを $path に保存しました';
  }

  @override
  String fwErrSaveFailed(String error) {
    return 'ファームウェアファイルを保存できません: $error';
  }

  @override
  String get fwStatusDownloading => 'ファームウェアをダウンロードして組み立て中…';

  @override
  String get fwProgressStarting => '開始中…';

  @override
  String fwReady(String size, String md5) {
    return 'ファームウェアの準備ができました: $size（MD5 $md5…）。';
  }

  @override
  String fwErrDownloadFailed(String error) {
    return 'ダウンロードに失敗しました: $error';
  }

  @override
  String get fwStatusWriting => 'ファームウェアを無線機に書き込み中です。電源を切らないでください。';

  @override
  String get fwProgressTransferring => '転送中…';

  @override
  String fwErrTransferFailed(String error) {
    return 'ファームウェアの転送に失敗しました: $error';
  }

  @override
  String get fwStatusRebooting => '無線機を再起動しています。再接続中…';

  @override
  String get fwProgressWaitingRestart => '無線機の再起動を待機中…';

  @override
  String fwErrReconnectFailed(String error) {
    return '再起動後の再接続に失敗しました: $error';
  }

  @override
  String get fwErrReconnectNull =>
      '再起動後に無線機に再接続できません。ファームウェアは転送されましたが確認されていません。手動で再接続して再試行してください。';

  @override
  String get fwStatusFinalising => '更新を完了中…';

  @override
  String get fwProgressConfirming => '確認中…';

  @override
  String fwErrConfirmFailed(String error) {
    return '更新の確認に失敗しました: $error';
  }

  @override
  String get fwStatusComplete => 'ファームウェアの更新が完了しました！無線機は新しいファームウェアで動作しています。';

  @override
  String get fwProgressDownloadPatch => 'パッチをダウンロード中';

  @override
  String get fwProgressDownloadBase => 'ベースイメージをダウンロード中';

  @override
  String get fwProgressAssemble => 'ファームウェアを組み立て中';

  @override
  String fwProgressBytes(String label, String done, String total) {
    return '$label（$done / $total）';
  }

  @override
  String fwProgressTransferringBytes(String done, String total) {
    return '転送中（$done / $total）';
  }

  @override
  String fwCurrentFirmware(String version) {
    return '現在のファームウェア: $version';
  }

  @override
  String get fwErrGeneric => 'エラーが発生しました。';

  @override
  String get fwIdleDisclosure =>
      'オンライン確認では無線機ベンダーのサーバー（rpc.benshikj.com）に接続し、無線機の製品識別子のみを送信します。「更新を確認」をタップするまで何も送信されません。';

  @override
  String get fwWhatsNew => '新機能';

  @override
  String get fwConfirmWarning =>
      '警告: プロセス全体を通して無線機の電源を入れ、充電し、Bluetooth の範囲内に保ってください。無線機は途中で再起動します。更新を中断すると手動での復旧が必要になる場合があります。';

  @override
  String get fwFromFile => 'ファイルから…';

  @override
  String get fwCheckForUpdate => '更新を確認';

  @override
  String get fwDownload => 'ダウンロード';

  @override
  String get fwSave => '保存…';

  @override
  String get fwFlashNow => '今すぐ書き込む';

  @override
  String get fwRetry => '再試行';

  @override
  String get wxTitle => '気象レポートを要求';

  @override
  String get wxIntro => 'APRS 経由で気象レポートを要求します。';

  @override
  String get wxLocation => '場所';

  @override
  String get wxLocationHelper => '米国の都市/州または米国の郵便番号、または座標 41.123/-121.334';

  @override
  String get wxTime => '時間帯';

  @override
  String get wxReport => 'レポート';

  @override
  String get wxToday => '今日';

  @override
  String get wxTonight => '今夜';

  @override
  String get wxTomorrow => '明日';

  @override
  String get wxTomorrowNight => '明日の夜';

  @override
  String get wxMonday => '月曜日';

  @override
  String get wxMondayNight => '月曜日の夜';

  @override
  String get wxTuesday => '火曜日';

  @override
  String get wxTuesdayNight => '火曜日の夜';

  @override
  String get wxWednesday => '水曜日';

  @override
  String get wxWednesdayNight => '水曜日の夜';

  @override
  String get wxThursday => '木曜日';

  @override
  String get wxThursdayNight => '木曜日の夜';

  @override
  String get wxFriday => '金曜日';

  @override
  String get wxFridayNight => '金曜日の夜';

  @override
  String get wxSaturday => '土曜日';

  @override
  String get wxSaturdayNight => '土曜日の夜';

  @override
  String get wxSunday => '日曜日';

  @override
  String get wxSundayNight => '日曜日の夜';

  @override
  String get wxReportBrief => '簡易、短期予報、米国のみ';

  @override
  String get wxReportFull => '完全、より詳細な予報、米国のみ';

  @override
  String get wxReportCurrent => '現在、最寄りの NWS 局、米国のみ';

  @override
  String get wxReportMetar => 'METAR、ICAO 局の METAR 形式';

  @override
  String get wxReportCwop => 'CWOP、最寄りの CWOP 局';

  @override
  String get cslViewCallsign => 'コールサインを検索...';

  @override
  String get cslAddContact => '連絡先として追加';

  @override
  String get cslTitle => 'コールサイン検索';

  @override
  String cslLookingUp(String callsign) {
    return '$callsign を検索しています...';
  }

  @override
  String cslNotFound(String callsign) {
    return '$callsign のレコードが見つかりませんでした。';
  }

  @override
  String get cslNoDatabase =>
      'コールサインデータベースがインストールされていません。オフライン検索を有効にするには、設定でダウンロードしてください。';

  @override
  String get cslUnsupported => 'オフラインのコールサイン検索は、このプラットフォームでは利用できません。';

  @override
  String get cslFieldCallsign => 'コールサイン';

  @override
  String get cslFieldName => '名前';

  @override
  String get cslFieldClass => '免許クラス';

  @override
  String get cslFieldStatus => '状態';

  @override
  String get cslFieldLocation => '所在地';

  @override
  String get cslFieldExpires => '有効期限';

  @override
  String get cslFieldCountry => '国';

  @override
  String get cslFieldContinent => '大陸';

  @override
  String get cslFieldQualifications => '資格';

  @override
  String get cslUsDetails => '米国ライセンス詳細';

  @override
  String get cslCaDetails => 'カナダライセンス詳細';

  @override
  String get cslSourceUs => 'アメリカ合衆国 (FCC)';

  @override
  String get cslSourceCanada => 'カナダ (ISED)';

  @override
  String get cslSectionTitle => 'コールサインデータベース';

  @override
  String get cslButtonDatabases => 'データベース';

  @override
  String get cslButtonLookup => '検索';

  @override
  String get cslSectionIntro =>
      'FCC 免許データベースのデータを使用した、米国アマチュア無線コールサインのオフライン検索。';

  @override
  String get cslNotInstalled => '未インストール';

  @override
  String cslInstalledInfo(String version) {
    return '$version';
  }

  @override
  String get cslDownload => 'ダウンロード';

  @override
  String get cslUpdate => '更新を確認';

  @override
  String get cslDelete => '削除';

  @override
  String cslDownloading(String percent) {
    return 'ダウンロード中 $percent%';
  }

  @override
  String get cslInstalling => 'インストール中...';

  @override
  String get cslUpToDate => 'コールサインデータベースは最新です。';

  @override
  String get cslUpToDateButton => '最新です';

  @override
  String cslDownloadFailed(String error) {
    return 'ダウンロードに失敗しました: $error';
  }

  @override
  String get cslDeleteTitle => 'コールサインデータベースを削除';

  @override
  String get cslDeleteMessage => 'ダウンロードしたコールサインデータベースを削除しますか？後で再度ダウンロードできます。';

  @override
  String get cslAutoUpdateWifi => 'Wi-Fi で自動更新';

  @override
  String get cslAutoUpdateWifiSubtitle =>
      'インストール済みのデータベースを自動的に最新の状態に保ちます。モバイルデータ通信料を避けるため、Wi-Fi または有線接続の場合のみ更新します。';

  @override
  String get settingsWinlinkGatewayDbTitle => 'オフライン ゲートウェイ一覧';

  @override
  String get settingsWinlinkGatewayDbInfo =>
      'Winlink パケットおよび XARA-FM ゲートウェイの小さなオフライン一覧をダウンロードし、近くの局とその周波数を地図で確認できます。';

  @override
  String settingsWinlinkGatewayDbInstalled(String version, int count) {
    return 'インストール済み: $version（$count 局）';
  }

  @override
  String get settingsWinlinkGatewayDbNotInstalled => '未インストール';

  @override
  String get settingsWinlinkGatewayDbDownload => 'ダウンロード';

  @override
  String get settingsWinlinkGatewayDbUpdated => 'ゲートウェイ一覧を更新しました。';

  @override
  String get settingsWinlinkGatewayDbUpToDate => 'すでに最新です。';

  @override
  String settingsWinlinkGatewayDbFailed(String error) {
    return 'ダウンロードに失敗しました: $error';
  }

  @override
  String get settingsWinlinkGatewayDbAuto => '自動的に最新の状態に保つ';

  @override
  String get settingsWinlinkGatewayDbAutoSubtitle =>
      'Wi-Fi または有線接続でバックグラウンド更新します。';

  @override
  String radioTransmitStalled(int seconds) {
    return '$seconds 秒経ってもデータパケットが送信されていません。チャンネルが混雑している可能性があります。スケルチが低すぎる（例: 0）と、無線機が空きチャンネルを検出できないため、この状態がよく発生します。スケルチレベルを上げてみてください。';
  }

  @override
  String get tabMessaging => 'メッセージ';

  @override
  String get meshAllMessages => 'すべての MeshCore メッセージ';

  @override
  String get meshConnectionMenu => 'MeshCore 接続...';

  @override
  String get meshConnectionTitle => 'MeshCore 接続';

  @override
  String get meshUser => 'MeshCore ユーザー';

  @override
  String get meshGroup => 'グループ';

  @override
  String get meshAddGroupTitle => 'MeshCore グループを追加';

  @override
  String get meshName => '名前';

  @override
  String get meshPublicKey => '公開鍵';

  @override
  String get meshPublicKeyHint => '16 進数 64 桁';

  @override
  String get meshKnownUsers => 'MeshCore 無線機が認識しているユーザー';

  @override
  String get meshInvalidPublicKey => '16 進数 64 桁の公開鍵を入力してください。';

  @override
  String get meshInvalidName => '名前を入力してください。';

  @override
  String get meshGroupType => 'グループの種類';

  @override
  String get meshGroupPublic => '公開';

  @override
  String get meshGroupHashtag => 'ハッシュタグ';

  @override
  String get meshGroupPrivate => '非公開';

  @override
  String get meshGroupPublicHelp => 'よく知られた公開チャンネルです。誰でも読むことができます。';

  @override
  String get meshGroupHashtagHelp =>
      '電波上では暗号化されますが、名前を知っているか推測できる人は誰でも読むことができます。';

  @override
  String get meshGroupPrivateHelp => '秘密鍵を持つ人だけが読むことができます。鍵は個別に共有してください。';

  @override
  String get meshDefaultFloodScope => 'デバイスの既定フラッドスコープ';

  @override
  String get meshDefaultFloodScopeHelp =>
      'アドバタイズとフラッド送信のダイレクトメッセージに使う、無線機の既定リージョンを設定します。スコープなしで送信する場合は空欄にします。';

  @override
  String get meshRegionNameHint => 'リージョン名（例: #pt-lisboa）';

  @override
  String get meshRegionScope => 'フラッドスコープ';

  @override
  String get meshScopeDefault => 'デバイスの既定値を使用';

  @override
  String get meshScopeRegion => 'リージョン';

  @override
  String get meshScopeUnscoped => 'スコープなし';

  @override
  String get meshRegionScopeHelp =>
      'スコープ付きメッセージは、そのリージョンを認識するリピーターと受信者にのみ届きます。他の参加者と同じリージョン名を使用してください。';

  @override
  String get meshScopeNameRequired => 'リージョン名を入力してください。';

  @override
  String get meshSecret => '秘密鍵';

  @override
  String get meshSecretHint => '16 進数 32 桁';

  @override
  String get meshInvalidSecret => '16 進数 32 桁の秘密鍵を入力してください。';

  @override
  String get meshGenerate => '生成';

  @override
  String get meshScan => 'スキャン';

  @override
  String get meshScanning => 'スキャン中...';

  @override
  String get meshNoDevices =>
      'MeshCore デバイスが見つかりません。コンパニオン無線機の電源が入っていて、他のスマートフォンやコンピューターに接続されていないことを確認してください。';

  @override
  String get meshPin => 'PIN';

  @override
  String get meshPinHint => 'デバイスの画面に表示されます（画面がない場合は 123456）';

  @override
  String get meshPinSystemPrompt =>
      '初回接続時に、MeshCore デバイスに表示される PIN の入力をシステムが求めます（画面がない場合は 123456）。';

  @override
  String get meshBluetooth => 'Bluetooth';

  @override
  String get meshUsb => 'USB';

  @override
  String get meshWifi => 'Wi-Fi';

  @override
  String get meshSerialPort => 'シリアルポート';

  @override
  String get meshNoSerialPorts =>
      'シリアルポートが見つかりません。MeshCore デバイスを USB ケーブルで接続してください。';

  @override
  String get meshUsbHelp => 'MeshCore の USB コンパニオンファームウェアが必要です。';

  @override
  String get meshHost => 'ホスト名または IP アドレス';

  @override
  String get meshTcpPort => 'ポート';

  @override
  String get meshInvalidHost => '有効なホスト名または IP アドレスを入力してください。';

  @override
  String get meshInvalidPort => '1～65535 のポートを入力してください。';

  @override
  String get meshWifiHelp =>
      'MeshCore の Wi-Fi コンパニオンファームウェアが必要です。既定のポートは 5000 です。';

  @override
  String get meshForgetPairing => 'ペアリングを解除';

  @override
  String get meshSendAdvert => 'アドバートを送信';

  @override
  String get meshRefresh => '更新';

  @override
  String get meshAutoConnect => '起動時に自動的に再接続';

  @override
  String get meshStatusDisconnected => '切断';

  @override
  String get meshStatusPairing => 'ペアリング中...';

  @override
  String get meshStatusConnecting => '接続中...';

  @override
  String get meshStatusSyncing => '同期中...';

  @override
  String get meshStatusConnected => '接続済み';

  @override
  String get meshStatusError => '接続に失敗しました';

  @override
  String get meshDevice => 'デバイス';

  @override
  String get meshFirmware => 'ファームウェア';

  @override
  String get meshRadio => '無線';

  @override
  String get meshBattery => 'バッテリー';

  @override
  String get meshCopyPublicKey => '公開鍵をコピー';

  @override
  String get meshNotConnected => 'MeshCore は接続されていません。';

  @override
  String get meshTypeMessage => 'MeshCore メッセージを入力...';

  @override
  String get meshInsertEmoji => '絵文字を挿入';

  @override
  String get meshEmojiSmileys => '顔文字';

  @override
  String get meshEmojiNature => '自然';

  @override
  String get meshEmojiObjects => '物';

  @override
  String get meshEmojiSymbols => '記号';

  @override
  String meshBytesLeft(int count) {
    return '残り $count バイト';
  }

  @override
  String get meshResend => '再送信';

  @override
  String get meshRemoveGroup => '無線機からグループを削除';

  @override
  String get meshDirect => '直接';

  @override
  String meshHops(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ホップ',
    );
    return '$_temp0';
  }

  @override
  String meshActionFailed(String error) {
    return 'MeshCore: $error';
  }

  @override
  String get meshErrorSelectedRadioChanged => '選択した無線機が変更されました。もう一度お試しください。';

  @override
  String get meshErrorInvalidChannelIndex => 'チャンネルインデックスが無効です。';

  @override
  String get meshErrorNotPaired => 'デバイスがペアリングされていません。';

  @override
  String get meshErrorMessageNotRetryable => 'このメッセージは現在再送信できません。';

  @override
  String get meshErrorHostAcceptTimeout => 'ホストがメッセージを受け付けるまでの待ち時間が超過しました。';

  @override
  String get meshAdvertSent => 'アドバートを送信しました。';

  @override
  String get meshPairingForgotten => 'ペアリングを解除しました。次回の接続時に PIN を入力してください。';

  @override
  String get meshClearPrompt => 'すべての MeshCore メッセージをクリアしますか？この操作は元に戻せません。';

  @override
  String meshRemoveGroupPrompt(String name) {
    return 'グループ「$name」を MeshCore 無線機から削除しますか？メッセージ履歴は保持されます。';
  }

  @override
  String get meshDetailsTitle => 'MeshCore メッセージの詳細';

  @override
  String get meshDetailType => '種類';

  @override
  String get meshDirectMessage => 'ダイレクトメッセージ';

  @override
  String get meshGroupMessage => 'グループメッセージ';

  @override
  String get meshDetailConversation => '会話';

  @override
  String get meshDetailFrom => '送信者';

  @override
  String get meshDetailTo => '宛先';

  @override
  String get meshDetailKeyPrefix => '鍵のプレフィックス';

  @override
  String get meshDetailTime => '時刻';

  @override
  String get meshDetailSenderTime => '送信者の時刻';

  @override
  String get meshDetailRoute => '経路';

  @override
  String get meshDetailRegionScope => '地域スコープ';

  @override
  String get meshRegionScopeUnknown => '不明（一致するパケット未受信）';

  @override
  String get meshRegionUnscoped => 'スコープなし';

  @override
  String meshRegionScopedUnknown(String code) {
    return 'スコープあり（地域不明、タグ $code）';
  }

  @override
  String get meshDetailDelivery => '配信';

  @override
  String get meshDetailLength => '長さ';

  @override
  String meshDetailBytes(int count) {
    return '$count バイト';
  }

  @override
  String get meshDetailMessage => 'メッセージ';

  @override
  String get meshUnverified => '未確認';

  @override
  String get meshDeliveryPending => '保留中';

  @override
  String get meshDeliverySent => '送信済み';

  @override
  String get meshDeliveryDelivered => '配信済み';

  @override
  String get meshDeliveryFailed => '失敗';

  @override
  String get meshDeliveryReceived => '受信';

  @override
  String get vfoDialogTitle => '周波数モード';

  @override
  String get vfoDialogChannelMode => 'チャンネルモード';

  @override
  String get vfoDialogFrequency => '周波数 (MHz)';

  @override
  String get vfoDialogModulation => '変調';

  @override
  String get vfoDialogBandwidth => '帯域幅';

  @override
  String get vfoDialogStep => 'ステップ';

  @override
  String vfoDialogAllowed(String ranges) {
    return '許可範囲: $ranges';
  }

  @override
  String get vfoDialogOutOfRange => '無線機の許可範囲外です';

  @override
  String get vfoDialogTune => '同調';

  @override
  String get vfoDialogExit => '周波数モードを終了';

  @override
  String get vfoDialogStepDown => 'ステップダウン';

  @override
  String get vfoDialogStepUp => 'ステップアップ';

  @override
  String get vfoDialogSavedHeader => '保存済み周波数';

  @override
  String get vfoDialogSaveTooltip => '現在の周波数を保存';

  @override
  String get vfoDialogNoSaved => '保存済みの周波数はありません';

  @override
  String get vfoDialogNameTitle => '周波数名';

  @override
  String get rpbSearchProgress => 'RepeaterBook を検索中…';

  @override
  String rpbSearchFailed(String details) {
    return 'RepeaterBook の検索に失敗しました：$details';
  }

  @override
  String get rpbNoResults => '検索条件に一致する運用中の公開中継局はありません。';

  @override
  String get rpbSearchButton => '検索';

  @override
  String get rpbChooseArea => '検索をタップして地域を選択してください。';

  @override
  String get rpbSearchListHint => '検索すると中継局が一覧表示されます。';

  @override
  String get rpbSearchMapHint => '検索すると地図上に局が表示されます。';

  @override
  String get rpbToggleMap => '地図に局を表示';

  @override
  String get rpbToggleList => 'インポートしたチャンネルを表示';

  @override
  String get rpbCourtesy => 'データ提供：RepeaterBook.com';

  @override
  String rpbWriteCount(int count) {
    return '無線機に書き込む（$count）';
  }

  @override
  String get rpbConnectRadioHelp => 'チャンネルを設定するには無線機を接続してください。';

  @override
  String rpbResultsHeader(int count) {
    return 'RepeaterBook（$count）';
  }

  @override
  String get rpbAssign => '選択した中継局を選択スロットに割り当てる';

  @override
  String get rpbSearchTitle => 'RepeaterBook を検索';

  @override
  String get rpbCountry => '国';

  @override
  String get rpbCountryName => '国名';

  @override
  String get rpbCountryExample => '例：スイス';

  @override
  String get rpbStateProvince => '州／県';

  @override
  String get rpbStateExample => '例：Virginia または VA';

  @override
  String get rpbCityOptional => '都市（任意）';

  @override
  String get rpbEnterCountry => '国を入力してください。';

  @override
  String get rpbEnterStateOrCity => '州／県または都市を入力してください。';

  @override
  String get rpbOtherCountry => 'その他';

  @override
  String get rpbRepeater => '中継局';

  @override
  String get rpbDragToRadioChannel => 'リピーターを無線チャンネルにドラッグして登録します。';

  @override
  String get vfoDialogNameLabel => '名前';

  @override
  String get vfoDialogDeleteTitle => '周波数を削除';

  @override
  String vfoDialogDeleteMessage(String name) {
    return '「$name」を保存済み周波数から削除しますか？';
  }

  @override
  String get vfoDialogWide => 'ワイド';

  @override
  String get vfoDialogNarrow => 'ナロー';

  @override
  String get webBbsUpload => 'ファイルをアップロード';

  @override
  String get webBbsFontSize => '文字サイズ';

  @override
  String get webBbsFontSmall => '小';

  @override
  String get webBbsFontMedium => '中';

  @override
  String get webBbsFontLarge => '大';

  @override
  String get webBbsCommand => 'コマンドを入力して Enter キーを押してください';

  @override
  String get webBbsLogin => 'BBS に接続';

  @override
  String get webBbsUseLight => 'ライトテーマに切り替える';

  @override
  String get webBbsUseDark => 'ダークテーマに切り替える';

  @override
  String get webBbsInvalidCallsign => '有効なコールサインを入力してください（例：W1AW、VE2ABC-7）';

  @override
  String webBbsConnected(String callsign) {
    return '$callsign として接続しました';
  }

  @override
  String webBbsBytes(String size) {
    return '$size バイト';
  }

  @override
  String webBbsTooLarge(String file, String size, String limit) {
    return 'ファイル $file が大きすぎます（$size、上限 $limit）';
  }

  @override
  String webBbsUploading(String file, String size) {
    return '$file をアップロード中（$size）…';
  }

  @override
  String webBbsUploadHttpError(String status) {
    return 'アップロードに失敗しました（HTTP $status）';
  }

  @override
  String get webBbsUploadFailed => 'アップロードに失敗しました';

  @override
  String get webBbsConfirmClear => '端末内のテキストをすべて消去しますか？';

  @override
  String get webLoginTitle => 'HTCommander リモートアクセス';

  @override
  String get webLoginPrompt => '設定で指定した Web アクセスパスワードを入力してください。';

  @override
  String get webLoginSubmit => 'ログイン';

  @override
  String get webLoginHttpsOnly => 'HTTPS のアドレスからログインしてください。この接続は暗号化されていません。';

  @override
  String get webLoginBusy => 'ログインサービスは混み合っています。しばらくしてからお試しください。';

  @override
  String get webLoginRateLimited => 'ログイン試行回数が多すぎます。しばらくしてからお試しください。';

  @override
  String get webLoginWrongPassword => 'パスワードが正しくありません。もう一度お試しください。';

  @override
  String get webLoginSessionsFull => 'リモートセッション数が上限に達しました。しばらくしてからお試しください。';

  @override
  String get rpbErrorMissingToken => '設定で RepeaterBook API トークンを入力してください。';

  @override
  String get rpbErrorTimeout =>
      'RepeaterBook へのリクエストがタイムアウトしました。接続を確認して再試行してください。';

  @override
  String get rpbErrorTooLarge => 'RepeaterBook の応答が大きすぎます。検索条件を絞ってください。';

  @override
  String get rpbErrorNetwork => 'RepeaterBook に接続できませんでした。';

  @override
  String get rpbErrorRateLimited =>
      'RepeaterBook へのリクエストが多すぎます。しばらくしてからお試しください。';

  @override
  String get rpbErrorTokenRejected =>
      'RepeaterBook が API トークンを拒否しました。設定を確認してください。';

  @override
  String rpbErrorHttp(int code) {
    return 'RepeaterBook が HTTP $code を返しました。';
  }

  @override
  String get rpbErrorInvalidResponse => 'RepeaterBook の応答を読み取れませんでした。';

  @override
  String winlinkErrorMissingChannel(String channel) {
    return '無線機で Winlink チャンネル「$channel」を利用できません。';
  }

  @override
  String get winlinkErrorInvalidCallsign => 'この AX.25 セッションでは無効なコールサインです。';

  @override
  String get winlinkErrorRadioDisconnected =>
      '無線機が切断されました。Winlink セッションは終了しました。';

  @override
  String winlinkErrorTcpSend(String details) {
    return 'TCP 送信に失敗しました: $details';
  }

  @override
  String winlinkErrorTcpConnect(String details) {
    return 'TCP 接続に失敗しました: $details';
  }

  @override
  String winlinkErrorTcpReceive(String details) {
    return 'TCP 受信に失敗しました: $details';
  }

  @override
  String winlinkErrorSession(String details) {
    return 'Winlink セッションエラー: $details';
  }

  @override
  String get winlinkErrorServerClosed =>
      'Winlink セッション開始前にサーバーが接続を繰り返し切断しました。後でもう一度お試しください。';

  @override
  String get winlinkErrorMailTooLarge => '受信した Winlink メールがサイズ上限を超えています。';

  @override
  String get winlinkErrorChecksum => 'Winlink メールのチェックサム検証に失敗しました。';

  @override
  String get winlinkErrorMailDecode => 'Winlink メールをデコードできませんでした。';

  @override
  String get meshErrorSaveConversation => '会話の表示状態を保存できませんでした。';

  @override
  String get meshErrorRemoveGroup => '無線機からグループを削除できませんでした。';

  @override
  String get meshErrorPathFirmware => '複数バイトのパスにはファームウェアバージョン 10 以降が必要です。';

  @override
  String get meshErrorContactMissing => '連絡先が存在しないか、一意に識別できません。';

  @override
  String meshErrorSaveMessage(String details) {
    return 'メッセージを保存できませんでした: $details';
  }

  @override
  String get tabTimeline => 'タイムライン';

  @override
  String get timelineRowConversations => '会話';

  @override
  String get timelineRowTelemetry => 'テレメトリ';

  @override
  String get timelineRowDirectMessages => 'ダイレクトメッセージ';

  @override
  String get timelineRowUnknownChannel => 'チャンネルなし';

  @override
  String get timelineZoomIn => '拡大';

  @override
  String get timelineZoomOut => '縮小';

  @override
  String get timelineNow => '現在';

  @override
  String get timelineFitAll => '全履歴を表示';

  @override
  String get timelineRefresh => '更新';

  @override
  String get timelineExpandAll => 'すべて展開';

  @override
  String get timelineCollapseAll => 'すべて折りたたむ';

  @override
  String get timelineUnavailable => 'タイムラインにはアクティビティデータベースが必要ですが、ここでは利用できません。';

  @override
  String get timelineLoading => 'アクティビティ履歴をインデックス中…';

  @override
  String get timelineEmpty =>
      'まだアクティビティが記録されていません。Comms、APRS、MeshCore の通信は受信するとここに表示されます。';

  @override
  String get timelineNoTracks => 'すべてのトラックが非表示です。メニューからトラックを表示してください。';

  @override
  String timelineEventCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のイベント',
      one: '1 件のイベント',
    );
    return '$_temp0';
  }

  @override
  String get timelinePlay => '再生';

  @override
  String get timelinePause => '一時停止';

  @override
  String get timelineRecordingMissing => '録音ファイルは利用できなくなりました。';

  @override
  String get timelineViewPicture => '画像を表示';

  @override
  String get timelineSent => '送信';

  @override
  String get timelineReceived => '受信';

  @override
  String get timelineZoomToEvent => 'イベントにズーム';

  @override
  String get timelineFrom => '送信元';

  @override
  String get timelineTo => '宛先';

  @override
  String get timelineChannel => 'チャンネル';

  @override
  String get timelineDuration => '長さ';

  @override
  String get timelineKindMessage => 'メッセージ';

  @override
  String get timelineKindBulletin => '掲示';

  @override
  String get timelineKindAnnouncement => 'お知らせ';

  @override
  String get timelineKindTelemetry => 'テレメトリ';

  @override
  String get timelineKindGroup => 'チャンネルメッセージ';

  @override
  String get timelineKindDirect => 'ダイレクトメッセージ';

  @override
  String timelineShowTrack(String track) {
    return 'すべての $track イベントを表示';
  }

  @override
  String timelineError(String details) {
    return 'タイムラインを読み込めませんでした: $details';
  }
}
