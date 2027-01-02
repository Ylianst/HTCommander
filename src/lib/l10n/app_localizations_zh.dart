// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get sdrFeature => 'SDR（RTL-SDR）';

  @override
  String get sdrHost => 'rtl_tcp 主机';

  @override
  String get sdrPort => 'TCP 端口';

  @override
  String get sdrTrustedNetwork => 'rtl_tcp 不提供身份验证或加密。请使用 localhost 或可信的局域网。';

  @override
  String sdrConnectionError(String details) {
    return 'SDR 连接错误：$details';
  }

  @override
  String get sdrZoomIn => '放大';

  @override
  String get sdrZoomOut => '缩小';

  @override
  String get sdrReconnectOnStartup => '启动时重新连接';

  @override
  String get sdrInvalidValue => '请输入有效值。';

  @override
  String get sdrSettings => 'SDR 设置';

  @override
  String get sdrVfoTracking => '跟随 SDR 中心频率';

  @override
  String get sdrShowChannel => '在 SDR 中显示';

  @override
  String get sdrFrequencyCorrection => '频率校正（PPM）';

  @override
  String get sdrManualGain => '手动调节调谐器增益';

  @override
  String get sdrGain => '增益（dB）';

  @override
  String get sdrDigitalAgc => '数字自动增益';

  @override
  String get sdrApply => '应用';

  @override
  String get sdrWaitingForIq => '正在等待 IQ 样本...';

  @override
  String get sdrSetVfoA => '设为 VFO A';

  @override
  String get sdrSetVfoB => '设为 VFO B';

  @override
  String get sdrWaterfallHint => '?? RTL-SDR ???? rtl_tcp ??????????';

  @override
  String get sdrSourceUsb => 'USB ???';

  @override
  String get sdrSourceNetwork => 'rtl_tcp ???';

  @override
  String get sdrUsbDevice => '???';

  @override
  String get sdrUsbRefresh => '??';

  @override
  String get sdrUsbNoDevices => '??? RTL-SDR ???????????????';

  @override
  String get sdrUsbNeedsDriverWindows =>
      'Windows ????????? WinUSB ??????? Zadig,?? \"Bulk-In, Interface (Interface 0)\",?? WinUSB,???? Replace Driver?';

  @override
  String get sdrUsbDownloadZadig => '?? Zadig';

  @override
  String get sdrUsbNeedsPermission =>
      '?????????????? HTCommander ? deb ? rpm ???(?? USB ID 0bda:2838 ?? udev ??),??????????';

  @override
  String get sdrUsbBusy => '??????????????';

  @override
  String get sdrUsbDisconnected => '?????????';

  @override
  String get sdrOpenInSeparateWindow => 'SDR ???????????';

  @override
  String get sdrFmChannels => 'FM 频道';

  @override
  String get sdrFmNoChannels => '没有已保存的 FM 频道。';

  @override
  String get sdrFmAdd => '添加 FM 频道';

  @override
  String get sdrFmEdit => '编辑 FM 频道';

  @override
  String get sdrFmSave => '保存';

  @override
  String get sdrFmSaveError => '无法保存 FM 频道。';

  @override
  String get sdrFmEnabled => '启用频道';

  @override
  String get sdrFmMonitor => '监听语音';

  @override
  String get sdrFmStopMonitor => '停止监听语音';

  @override
  String get sdrFmNameRequired => '请输入频道名称。';

  @override
  String get sdrFmReservedName => 'APRS 是保留名称，不能用作 Comms 频道名称。';

  @override
  String get sdrFmUsage => '用途';

  @override
  String get sdrFmNarrow => '窄带 FM';

  @override
  String get sdrFmWide => '宽带 FM';

  @override
  String get sdrFmAfsk1200 => 'Comms (AFSK 1200)';

  @override
  String get sdrFmPsk2400 => 'Comms (PSK 2400)';

  @override
  String get sdrFmOutOfRange => '超出接收范围';

  @override
  String get sdrFmCapacity => '已达活动频道数上限';

  @override
  String get sdrFmSquelched => '静噪中';

  @override
  String get sdrFmListening => '接收中';

  @override
  String get meshBlocked => '已屏蔽';

  @override
  String get meshBlockStation => '屏蔽电台';

  @override
  String get meshUnblockStation => '取消屏蔽电台';

  @override
  String get meshNoBlockedStations => '没有已屏蔽的电台';

  @override
  String get meshUserShort => '用户';

  @override
  String get meshReply => '回复';

  @override
  String get meshReact => '回应';

  @override
  String get meshReplyConversationChanged => '聊天已切换。请在当前聊天中打开消息菜单以回复。';

  @override
  String get meshHideChat => '隐藏聊天';

  @override
  String get meshHideChatPrompt => '从列表中隐藏此聊天？联系人和消息历史将保留。收到新消息时会再次显示。';

  @override
  String get meshRetries => '重试次数';

  @override
  String get meshHeardRepeats => '收到的转发次数';

  @override
  String get meshInvalidValue => '请输入有效值。';

  @override
  String get meshRadioTools => '电台工具';

  @override
  String get meshRouting => '路由';

  @override
  String get meshAutoRoute => '自动（已学习路由，然后泛洪）';

  @override
  String get meshFloodRoute => '泛洪';

  @override
  String get meshDirectRoute => '直连（零跳）';

  @override
  String get meshManualRoute => '手动路径';

  @override
  String get meshPathHex => '跳点哈希（十六进制）';

  @override
  String get meshHashWidth => '每跳字节数';

  @override
  String get meshRouteHistory => '最近路径';

  @override
  String get meshStats => '统计';

  @override
  String get meshTelemetry => '遥测';

  @override
  String get meshPackets => '数据包';

  @override
  String get meshPacketCapture => '捕获接收数据包';

  @override
  String get meshPacketCaptureHelp =>
      '此对话框打开时最多保留100个接收数据包。数据可能包含名称或位置，不会保存到磁盘或被解密。';

  @override
  String get meshRadioChangeWarning =>
      '更改立即生效，可能使其他节点断开连接。请使用当地允许的频率和发射功率。如果某个命令失败，之前的更改可能已经生效；重试前请刷新。';

  @override
  String get meshRadioReboot => '重启电台';

  @override
  String get meshSyncClock => '同步时钟';

  @override
  String get meshAllowNone => '无人';

  @override
  String get meshAllowContacts => '按联系人权限';

  @override
  String get meshAllowAll => '所有人';

  @override
  String get meshLocationAdvert => '在广播公告中包含位置';

  @override
  String get meshAutoAdd => '自动添加发现的节点';

  @override
  String get meshOverwrite => '已满时覆盖最旧节点';

  @override
  String get meshPathToolsHelp =>
      '自动模式保留已学习的路由和最后一次泛洪重试。明确指定的模式适用于每次重试。手动路径每跳使用完整的1–3字节哈希；有歧义的前缀并非已验证的节点身份。';

  @override
  String get meshNoiseFloor => '本底噪声（dBm）';

  @override
  String get meshTxAirtime => '发射空中时间（s）';

  @override
  String get meshRxAirtime => '接收空中时间（s）';

  @override
  String get meshUptime => '运行时间（s）';

  @override
  String get meshBase => '基础';

  @override
  String get meshEnvironment => '环境';

  @override
  String get meshStorage => '存储';

  @override
  String get meshManage => '联系人和频道';

  @override
  String get meshDiscovery => '发现';

  @override
  String get meshScanNearby => '扫描附近节点';

  @override
  String get meshSavedContacts => '电台联系人';

  @override
  String get meshSaveToRadio => '保存到电台';

  @override
  String get meshCopyLink => '复制链接';

  @override
  String get meshShowChannelQr => '显示二维码';

  @override
  String get meshChannelActions => '频道操作';

  @override
  String get meshContactActions => '?????';

  @override
  String get meshChannelQrWarning => '任何获得此二维码的人都可以在该频道中读取和发送消息。';

  @override
  String get meshBroadcastContact => '广播联系人';

  @override
  String get meshImportLink => '导入链接';

  @override
  String get meshLink => 'MeshCore 链接';

  @override
  String get meshHistorySearch => '搜索历史记录';

  @override
  String get meshLoadOlder => '加载更早的消息';

  @override
  String get meshSearchHint => '搜索消息内容或发送者';

  @override
  String get meshNoResults => '没有匹配的消息';

  @override
  String get meshWrongRadio => '此消息属于另一台伴随电台。';

  @override
  String get meshRemoveRadioContactPrompt =>
      '从当前电台删除此联系人？共享通讯录和消息历史将保留。此电台不会自动重新添加该联系人。';

  @override
  String meshUnreadCount(int count) {
    return '$count 条未读';
  }

  @override
  String get sstvReportTitle => 'SSTV 信号报告';

  @override
  String get sstvReportCompletion => '已解码行数';

  @override
  String get sstvReportComplete => '完整';

  @override
  String get sstvReportPartial => '部分';

  @override
  String get sstvReportAudioDuration => '测量音频';

  @override
  String get sstvReportSampleRate => '采样率';

  @override
  String get sstvReportRms => 'RMS 音频电平';

  @override
  String get sstvReportPeak => '峰值音频电平';

  @override
  String get sstvReportClipping => '满量程采样';

  @override
  String get sstvReportSyncCount => '已接受的同步脉冲';

  @override
  String get sstvReportOffset => '平均同步频率偏移';

  @override
  String get sstvReportTiming => 'RMS 同步时序误差';

  @override
  String get sstvReportSilence => '静音 (-inf dBFS)';

  @override
  String get settingsAprsIsBulletins => '接收公告和通知';

  @override
  String get aprsAllBulletins => '所有公告';

  @override
  String get aprsBulletins => '公告';

  @override
  String get aprsBulletinCleared => '公告已清除';

  @override
  String get aprsBulletinReadOnly => '广播通知 - 只读';

  @override
  String get aprsPostBulletinMenu => '发布公告...';

  @override
  String get aprsPostBulletinTitle => '发布 APRS 公告';

  @override
  String get aprsPostBulletin => '发布';

  @override
  String get aprsBulletinType => '类型';

  @override
  String get aprsBulletinTypeGeneral => '普通公告';

  @override
  String get aprsBulletinTypeGroup => '群组公告';

  @override
  String get aprsBulletinTypeAnnouncement => '通告';

  @override
  String get aprsBulletinLine => '行';

  @override
  String get aprsBulletinGroup => '群组';

  @override
  String get aprsBulletinText => '文本';

  @override
  String get aprsClearBulletinMenu => '清除公告...';

  @override
  String get aprsClearBulletinTitle => '清除 APRS 公告';

  @override
  String get aprsClearBulletinHelp => '发送一条空公告，以清除接收台上的选定行。';

  @override
  String aprsBulletinBytes(int count) {
    return '$count/67 字节';
  }

  @override
  String get aprsBulletinSendVia => '发送方式';

  @override
  String aprsBulletinAddress(String address) {
    return '以您的呼号发送到 $address';
  }

  @override
  String get aprsBulletinHelp => '公告只广播一次且不会被确认。再次发布同一行会替换它。';

  @override
  String get aprsBulletinTooLong => '公告文本不能超过 67 字节。';

  @override
  String get otaSendBeacon => '发送信标';

  @override
  String get aprsWinlinkCommands => 'APRSLink命令';

  @override
  String get aprsJokeCommands => 'JOKE命令';

  @override
  String get aprsWinlinkListMail => '列出待收邮件';

  @override
  String get aprsWinlinkReadMail => '阅读邮件';

  @override
  String get aprsWinlinkGateways => '查找附近的3个网关';

  @override
  String get aprsWinlinkAliases => '列出邮箱别名';

  @override
  String get aprsWinlinkHelp => '帮助';

  @override
  String get aprsWinlinkInfo => '服务信息';

  @override
  String get aprsWinlinkLogoff => '退出登录';

  @override
  String get aprsWinlinkMessageNumber => '最新L列表中的邮件编号';

  @override
  String get aprsWinlinkReplaceDraft => '这将替换当前草稿。请检查命令后再按发送；不会自动发送任何内容。';

  @override
  String get aprsWinlinkPrepareResponse => '准备登录响应';

  @override
  String get aprsWinlinkPasswordRequired =>
      '请先在设置中配置Winlink密码。在托管浏览器中，请改用主机应用准备响应；主机密码永远不会与浏览器共享。';

  @override
  String get aprsWinlinkInvalidPassword =>
      '已保存的Winlink密码对于此挑战过短，或指定的字符无法通过APRS发送。请在设置中检查密码。';

  @override
  String get otaCommands => 'OTA命令';

  @override
  String otaGridCenterTitle(String grid) {
    return '$grid - 网格中心（近似位置）';
  }

  @override
  String otaInfoQsos(int count) {
    return '已确认的QSO：$count';
  }

  @override
  String otaInfoWaiting(int count) {
    return '等待QSL：$count';
  }

  @override
  String otaInfoPoints(int count) {
    return '积分：$count';
  }

  @override
  String get otaStartPosition => '操作开始时的位置（非实时）';

  @override
  String get otaNoPosition => '未报告位置';

  @override
  String get otaTitle => 'APRS OTA';

  @override
  String get otaCollapse => '收起OTA工具';

  @override
  String get otaExpand => '展开OTA工具';

  @override
  String get otaCheckSetup => '检查设置';

  @override
  String get otaFindOps => '查找活动';

  @override
  String get otaHost => '发起活动';

  @override
  String get otaChase => '追逐通联';

  @override
  String get otaDetails => '详情';

  @override
  String get otaBeaconSettings => '信标设置';

  @override
  String get otaHandbook => '手册';

  @override
  String get otaMyActivity => '我的活动';

  @override
  String get otaEndOp => '结束活动';

  @override
  String get otaViewOp => '查看活动';

  @override
  String get otaOnAir => '通过无线电报告的活动';

  @override
  String get otaGuide =>
      '命令保留在此OTA会话中。CHASE需要位置报告；发起者的QSL完成通联。APRS ACK仅确认送达，并不确认QSO。查询需手动发起，并共享机器人的速率限制。';

  @override
  String get otaPositionHelp =>
      '请在5分钟内使用相同呼号和SSID发送原生APRS位置报告。手动输入的网格定位无效。发起活动时，命令和信标都必须通过射频到达OTA。请单独检查信标路径；您的位置将公开。';

  @override
  String otaWaitingPosition(String station) {
    return '等待$station的位置（有效窗口为5分钟；送达可能延迟）';
  }

  @override
  String otaWaitingQsl(String station) {
    return '正在追逐$station：等待发起者的QSL';
  }

  @override
  String otaPendingQsl(String station) {
    return '从$station转发：等待您的QSL';
  }

  @override
  String otaConfirmed(String station) {
    return '$station已确认QSO';
  }

  @override
  String otaHosting(String station) {
    return '活动发起者：$station';
  }

  @override
  String otaNotHosting(String station) {
    return '$station没有正在进行的活动';
  }

  @override
  String otaMinutes(int minutes) {
    return '大约剩余$minutes分钟';
  }

  @override
  String otaTimer(int minutes, int cap) {
    return 'OTA报告剩余$minutes分钟，距离2小时上限还有$cap分钟';
  }

  @override
  String otaStats(int qsos, int waiting, int points) {
    return '$qsos次QSO，$waiting次等待QSL，$points分';
  }

  @override
  String otaPages(int received, int pages, int shown, int total) {
    return '已收到$received/$pages页；显示$shown/$total个电台';
  }

  @override
  String get otaNoneReported => '此回复中没有报告任何电台';

  @override
  String get otaUncertain => '回复页面内容冲突。使用此列表前请刷新。';

  @override
  String get otaStale => '状态可能已过时；请请求更新';

  @override
  String get otaOpenFailed => '无法打开APRS OTA网站。';

  @override
  String get otaPrepareCommand => '准备OTA命令';

  @override
  String get otaCommand => '发给OTA的消息';

  @override
  String get otaCommandHelp => '编辑命令或添加问候语。点击“使用命令”将其放入消息编辑框；准备好后点击“发送”。';

  @override
  String get otaUseCommand => '使用命令';

  @override
  String get otaReplaceDraft => '使用此命令将替换当前草稿。';

  @override
  String get otaBlastWarning => 'BLAST会在共享射频信道上发送大量消息。请添加文本并谨慎使用。';

  @override
  String get otaDoneWarning =>
      '发起活动期间，每个DONE都会结束您自己的活动，即使添加了其他发起者的呼号。结束语只会保存，不会发送给追逐者。';

  @override
  String get otaRfRequired =>
      'HOST和发起者的QSL仅使用射频。需要已连接且可用的APRS无线电；不会回退到互联网。信标路由相互独立。';

  @override
  String get otaUnavailable => 'OTA发送不可用。请检查呼号、无线电、发送权限和所选链路。';

  @override
  String get otaSingleMessage => 'OTA命令必须容纳在一条APRS消息中。请缩短文本；命令不能拆分。';

  @override
  String otaCooldown(int seconds) {
    return 'OTA查询/命令冷却时间：请等待约$seconds秒。其他客户端也可能使用您的机器人配额。';
  }

  @override
  String get mapWeatherRadar => '天气雷达（美国）';

  @override
  String get mapLayers => '图层';

  @override
  String get mapLayerTracks => 'APRS 轨迹';

  @override
  String get mapLayerAirplanes => '飞机';

  @override
  String get mapLayerAprsIs => 'APRS-IS';

  @override
  String get mapLayerAprsRf => 'APRS-RF';

  @override
  String get mapLayerWinlinkGateways => 'Winlink 网关';

  @override
  String get mapLayerMeshCore => 'MeshCore 站点';

  @override
  String get mapWeatherRadarLoading => '正在加载雷达...';

  @override
  String get mapWeatherRadarOffline => '离线模式下隐藏雷达';

  @override
  String get mapWeatherRadarPaused => '雷达已暂停';

  @override
  String get mapWeatherRadarUnavailable => '雷达不可用；每5分钟重试';

  @override
  String get mapWeatherRadarStale => '雷达数据已超过15分钟；已隐藏';

  @override
  String get mapWeatherRadarTilesUnavailable => '部分雷达图块不可用';

  @override
  String get mapWeatherRadarRefreshFailed => '刷新失败；显示上次雷达数据';

  @override
  String mapWeatherRadarTime(String time) {
    return '观测时间：$time UTC';
  }

  @override
  String get mapWeatherRadarOpacity => '不透明度';

  @override
  String get mapWeatherRadarLegend => 'NEXRAD基本反射率图例（dBZ）';

  @override
  String get commsTransferFile => '传输文件...';

  @override
  String get fileTransferChoose => '选择文件';

  @override
  String get fileTransferCallsign => '目标呼号（含SSID）';

  @override
  String get fileTransferTransmit => '发射';

  @override
  String get fileTransferAccept => '接受';

  @override
  String get fileTransferReject => '拒绝';

  @override
  String get fileTransferResume => '继续';

  @override
  String get fileTransferSave => '保存文件...';

  @override
  String get fileTransferWarning =>
      '使用AX.25上的PACSAT协议。请先与对方电台约定专用的分组通信频率。不要在共享APRS信道上传输文件。最大文件大小：64 KiB。';

  @override
  String get fileTransferQueued => '已排队';

  @override
  String get fileTransferOutgoingOffer => '等待接受';

  @override
  String get fileTransferIncomingOffer => '文件传输邀请';

  @override
  String get fileTransferReceiving => '正在接收';

  @override
  String get fileTransferSending => '正在发射';

  @override
  String get fileTransferVerifying => '正在验证并保存';

  @override
  String get fileTransferCompleted => '已完成';

  @override
  String get fileTransferRejected => '已拒绝';

  @override
  String get fileTransferCanceled => '已取消';

  @override
  String get fileTransferCancelNote => '已经提交给无线电的数据包仍可能发射。';

  @override
  String get fileTransferNoResponse => '无响应';

  @override
  String get fileTransferPaused => '已暂停';

  @override
  String get fileTransferExpired => '邀请已过期';

  @override
  String get fileTransferFailed => '失败';

  @override
  String fileTransferSize(int original, int sent) {
    return '原始$original字节 / 无线电发送$sent字节';
  }

  @override
  String fileTransferProgress(int done, int total) {
    return '已确认$done / $total字节';
  }

  @override
  String fileTransferError(String detail) {
    return '文件传输：$detail';
  }

  @override
  String get fileTransferTooLarge => '文件超过64 KiB';

  @override
  String get fileTransferUnconfirmed => '未收到队列确认。再次发射前请检查聊天记录。';

  @override
  String fileTransferSelectedFile(String name, int size) {
    return '$name（$size字节）';
  }

  @override
  String get aprsOutbox => 'APRS发件箱';

  @override
  String get aprsLinkAutomatic => '自动';

  @override
  String get aprsLinkRfOnly => '仅RF';

  @override
  String get aprsLinkInternetOnly => '仅互联网';

  @override
  String get aprsLinkBoth => 'RF + 互联网';

  @override
  String get aprsObservations => '接收观测';

  @override
  String get aprsObservationsHelp => '最近1,000条解码器观测。历史记录不能证明当前RF可达性。';

  @override
  String get aprsObservationDirect => '直接RF接收';

  @override
  String get aprsObservationDigipeated => '经数字中继';

  @override
  String get aprsObservationThirdParty => '第三方数据包';

  @override
  String get aprsObservationLoopback => '环回';

  @override
  String get aprsObservationInvalid => '无效APRS';

  @override
  String get aprsObservationLive => '实时';

  @override
  String get aprsObservationHistory => '历史';

  @override
  String get aprsObservationPending => '尚未存档';

  @override
  String get aprsObservationSameDecoder => '此链路重复解码';

  @override
  String get aprsObservationOtherDecoder => '此链路的其他解码器';

  @override
  String aprsObservationStorageError(String detail) {
    return '观测存档错误：$detail';
  }

  @override
  String get aprsQueueUnconfirmed => '未收到排队确认。草稿已保留；再次发送前请检查发件箱。';

  @override
  String get aprsOutboxEmpty => '没有待发送的APRS消息';

  @override
  String get aprsDeliveryQueued => '排队中';

  @override
  String get aprsDeliverySent => '已提交发送';

  @override
  String get aprsDeliveryDigipeated => '经数字中继收到';

  @override
  String get aprsDeliveryDelivered => '已收到确认';

  @override
  String get aprsDeliveryRejected => '已拒绝';

  @override
  String get aprsDeliveryFailed => '未收到确认';

  @override
  String get aprsDeliveryPaused => '已暂停';

  @override
  String get aprsDeliveryStopped => '已停止';

  @override
  String get aprsRetryResume => '重试 / 恢复';

  @override
  String get aprsStopRetries => '停止重试';

  @override
  String get aprsStopNote => '已提交不代表已送达。停止会阻止重试，但已提交的副本仍可能被发送。';

  @override
  String get aprsRetrySettings => '新消息的默认重试设置';

  @override
  String get aprsRetryAttempts => '总尝试次数';

  @override
  String get aprsRetrySeconds => '基本等待时间（秒）';

  @override
  String get aprsEmptyMessage => '请输入APRS消息。';

  @override
  String get aprsControlChars => 'APRS消息不能包含换行符或制表符等控制字符。';

  @override
  String get aprsReservedText => 'APRS消息不能包含大括号、竖线或波浪号。';

  @override
  String get aprsTooLong => 'APRS消息超过20段限制。';

  @override
  String get aprsInvalidAddress => 'APRS呼号、目标或路径无效。';

  @override
  String aprsSendFailed(String detail) {
    return 'APRS请求失败：$detail';
  }

  @override
  String get tipsTitle => '使用提示';

  @override
  String get tipsShowOnStart => '启动时显示';

  @override
  String get tipsPrevious => '上一条';

  @override
  String get tipsNext => '下一条';

  @override
  String get tipsDone => '已完成';

  @override
  String get tipsTodo => '待完成';

  @override
  String tipsOpenSettings(String tab) {
    return '打开设置 / $tab';
  }

  @override
  String tipsOpenFeature(String feature) {
    return '打开$feature';
  }

  @override
  String tipsPosition(int current) {
    return '提示 #$current';
  }

  @override
  String get tipsLicenseTitle => '启用 HTCommander 的发射功能';

  @override
  String get tipsLicenseBody =>
      '如果您持有业余无线电执照，请在设置 / 许可中输入呼号，并选择 0 到 15 之间的电台 ID。勾选“允许此应用程序发射”并保存，即可启用消息、Winlink 邮件、终端、BBS 等发射功能。只有在执照允许的情况下才应启用发射。';

  @override
  String get tipsWinlinkTitle => '设置 Winlink 邮件';

  @override
  String get tipsWinlinkBody =>
      '使用您的呼号在 Winlink.org 上创建账号，然后在设置 / Winlink 中输入 Winlink 账号密码并保存。配置好呼号和发射许可后，即可启用邮件标签页。Winlink 密码与 APRS-IS 验证码不同。';

  @override
  String get tipsAprsIsTitle => '通过互联网连接 APRS';

  @override
  String get tipsAprsIsBody =>
      '在设置 / APRS 中启用 APRS-IS，选择服务器区域，并输入执照所对应呼号的 APRS-IS 验证码。选择接收范围并保存。借助 APRS-IS，您无需本地无线电网关，也能通过互联网查看附近电台并交换 APRS 消息。';

  @override
  String get tipsPushTitle => '接收 APRS 推送通知';

  @override
  String get tipsPushBody =>
      '在 Android 或 iOS 上，先使用有效的验证码启用 APRS-IS。然后在设置 / APRS 中启用 APRS 云通知，并在系统提示时允许通知。这样，即使应用在后台运行，发给您电台的消息也能触发通知。桌面版和网页版不提供此选项。';

  @override
  String get tipsSatelliteTitle => '探索卫星模式';

  @override
  String get tipsSatelliteBody =>
      '在设置 / 应用程序中启用卫星支持，即可显示卫星标签页。在设置 / 许可中设置位置或使用 GPS，让卫星过境预测与您的电台位置相符。打开卫星标签页，查看即将到来的过境以及支持的电台跟踪功能。';

  @override
  String get tipsFccTitle => '离线查询美国业余无线电呼号';

  @override
  String get tipsFccBody =>
      '从帮助菜单打开呼号查询，并下载 FCC 呼号数据库。此后，即使没有互联网连接，您也能查询美国业余无线电操作员的信息。请保持数据库更新，以反映最新的执照变更。离线数据库可在原生应用中下载，网页浏览器不支持。';

  @override
  String get tipsGatewaysTitle => '离线查找 Winlink 网关';

  @override
  String get tipsGatewaysBody =>
      '前往没有互联网的地区之前，请在设置 / Winlink 中下载离线 Winlink 网关目录。在地图中启用“显示 Winlink 网关”，即可查找附近网关及其频率。选择兼容的网关来同步邮件。下载需要互联网连接，网页版不支持。';

  @override
  String get tipsSpeechTitle => '将接收的语音转换为文字';

  @override
  String get tipsSpeechBody =>
      '在支持音频的平台上，打开设置 / 通信来配置语音识别。在桌面版中，选择并下载识别模型，然后选择语言。Android 使用设备本地的语音识别。在通信标签页中启用语音识别并接收无线电音频，即可查看转写文字。是否可用取决于您的设备；网页版和 iOS 不支持此功能。';

  @override
  String get tipsFirstMailTitle => '发送您的第一封 Winlink 邮件';

  @override
  String get tipsFirstMailBody =>
      '设置好 Winlink 账号后，打开邮件并编写一封简短的测试邮件。将其加入待发送队列，然后通过兼容的 Winlink 网关同步。您也可以在地图上选择网关并启动邮件同步。尽量减小消息和附件的大小，以加快无线电传输。';

  @override
  String get tipsWeatherTitle => '通过 APRS 获取天气报告';

  @override
  String get tipsWeatherBody =>
      '配置好呼号和发射许可后，打开 APRS 标签页的菜单并选择“请求天气报告”。选择位置、时间和报告类型，然后向 WxBot 发送请求。您需要通过 APRS-IS 或无线电网关建立通往该服务的 APRS 路径；回复会显示为 APRS 消息。';

  @override
  String get tipsSmsTitle => '通过 APRS 发送短信';

  @override
  String get tipsSmsBody =>
      '打开 APRS 标签页的菜单并选择 APRS SMS。输入受支持的电话号码和简短消息。收件人必须先通过短信对话框中的链接选择加入网关服务。需要有通往该服务的 APRS 路径。支持的国家及号码格式会在对话框中说明。';

  @override
  String get tipsLocationTitle => '设置您的电台位置';

  @override
  String get tipsLocationBody =>
      '在设置 / 许可中手动选择位置，或选择可用的 GPS 来源。正确的位置有助于使用 APRS 地图、搜索附近网关以及预测卫星过境。移动后请更新手动设置的位置。';

  @override
  String get tipsContactsTitle => '将常用电台保存到联系人';

  @override
  String get tipsContactsBody =>
      '使用联系人保存经常发送消息或连接的电台。添加常用的 APRS 电台、Winlink 网关和分组无线电电台，以便快速找到它们，无需重新输入呼号。';

  @override
  String get tipsPacketsTitle => '查看无线电通信活动';

  @override
  String get tipsPacketsBody =>
      '打开数据包，查看接收到的分组通信流量和解码数据。这有助于学习 APRS 或排查无线电连接问题。仅接收和监听无需启用发射。';

  @override
  String get commsOriginalSpeech => '原始语音识别结果';

  @override
  String commsSpeechDiagnostics(int queueMs, int decodeMs) {
    return '语音转文字：排队音频 $queueMs ms；上次解码 $decodeMs ms';
  }

  @override
  String get settingsCustomMapEnabled => '使用自定义地图源';

  @override
  String get settingsCustomMapUrl => '地图瓦片 URL';

  @override
  String get settingsCustomMapAttribution => '署名信息（可选）';

  @override
  String get settingsCustomMapHelp =>
      '使用 Web Mercator 投影的栅格 XYZ 瓦片 URL（PNG、JPEG 或 WebP）。请遵守提供商的署名要求和使用条款，仅在允许时下载离线地图。在网页端，服务器必须允许 CORS，HTTPS 页面需要 HTTPS 瓦片。自定义瓦片在深色模式下保持原始颜色。';

  @override
  String get settingsCustomMapInvalid =>
      '请输入有效的 HTTP/HTTPS 栅格 XYZ URL，包含示例中的全部三个坐标占位符。HTTPS 页面需要 HTTPS 瓦片。';

  @override
  String get mapDownloadFailed => '地图下载失败。部分瓦片可能未缓存；请查看调试选项卡并重试。';

  @override
  String get appTitle => 'Handi-Talkie Commander';

  @override
  String get menuFile => '文件';

  @override
  String get menuConnect => '连接...';

  @override
  String get menuDisconnect => '断开连接';

  @override
  String get menuSettings => '设置...';

  @override
  String get menuExit => '退出';

  @override
  String get menuRadios => '电台';

  @override
  String get menuDualWatch => '双频监听';

  @override
  String get menuScan => '扫描';

  @override
  String get menuRegions => '分区';

  @override
  String get menuFmRadio => '调频广播...';

  @override
  String get menuExportChannels => '导出信道...';

  @override
  String get menuImportChannels => '导入信道...';

  @override
  String get menuMacRadio => '电台';

  @override
  String get menuMacDisplay => '显示';

  @override
  String get fmRadioTitle => '调频广播';

  @override
  String fmRadioMhz(String value) {
    return '${value}MHz';
  }

  @override
  String get fmRadioOff => '关闭';

  @override
  String get fmRadioPowerTooltip => '开启或关闭调频广播';

  @override
  String get radioPowerTooltip => '开启或关闭电台';

  @override
  String get radioPoweredOff => '电台已关闭';

  @override
  String get fmRadioSeekDownTooltip => '向下搜台';

  @override
  String get fmRadioStepDownTooltip => '向下微调';

  @override
  String get fmRadioStopTooltip => '关闭';

  @override
  String get fmRadioStepUpTooltip => '向上微调';

  @override
  String get fmRadioSeekUpTooltip => '向上搜台';

  @override
  String get fmRadioStationsHeader => '收藏电台';

  @override
  String get fmRadioAddStationTooltip => '添加当前频率';

  @override
  String get fmRadioNoStations => '暂无收藏电台';

  @override
  String get fmRadioStationNameLabel => '电台名称';

  @override
  String get fmRadioRenameTitle => '电台名称';

  @override
  String get fmRadioDeleteTitle => '删除电台';

  @override
  String fmRadioDeleteMessage(String name) {
    return '要将“$name”从收藏电台中移除吗？';
  }

  @override
  String get commonClose => '关闭';

  @override
  String get commonCancel => '取消';

  @override
  String get commonOk => '确定';

  @override
  String get stationConnectErrorTitle => '无法连接';

  @override
  String get stationConnectErrorEdit => '编辑联系人';

  @override
  String stationConnectErrorRegion(String region) {
    return '在电台上找不到为此联系人配置的分区“$region”。要编辑该联系人吗？';
  }

  @override
  String stationConnectErrorChannel(String channel) {
    return '在电台上找不到为此联系人配置的信道“$channel”。要编辑该联系人吗？';
  }

  @override
  String get stationConnectErrorNoChannel => '尚未为此联系人配置信道。要编辑该联系人吗？';

  @override
  String get aboutCheckForUpdates => '检查更新';

  @override
  String aboutVersionAuthor(String version) {
    return '版本 $version\nYlian Saint-Hilaire, KK7VZT\n开源，Apache 2.0 许可证';
  }

  @override
  String get settingsLanguage => '语言';

  @override
  String get settingsLanguageHint => '选择应用程序使用的语言。“系统默认”将跟随设备语言。';

  @override
  String get settingsThemeMode => '主题';

  @override
  String get settingsThemeModeHint => '选择浅色或深色外观。“系统默认”将跟随您的设备设置。';

  @override
  String get settingsThemeModeSystem => '系统默认';

  @override
  String get settingsThemeModeLight => '浅色';

  @override
  String get settingsThemeModeDark => '深色';

  @override
  String get languageSystem => '系统默认';

  @override
  String get languageEnglish => '英语';

  @override
  String get languageFrench => '法语';

  @override
  String get languageSpanish => '西班牙语';

  @override
  String get languageChinese => '中文';

  @override
  String get languageJapanese => '日语';

  @override
  String get languageHindi => '印地语';

  @override
  String get languageGerman => '德语';

  @override
  String get languagePolish => '波兰语';

  @override
  String get languageItalian => '意大利语';

  @override
  String get menuAudio => '音频';

  @override
  String get menuAudioEnabled => '已启用音频';

  @override
  String get menuSoftwareModem => '软件调制解调器';

  @override
  String get menuModemDisabled => '已禁用';

  @override
  String get menuAprsModem => 'APRS 调制解调器';

  @override
  String get menuView => '视图';

  @override
  String get menuRadio => '电台';

  @override
  String get menuTabs => '标签页';

  @override
  String get menuTabNames => '标签页名称';

  @override
  String get menuTabsOnRight => '在右侧显示标签页';

  @override
  String get menuAllChannels => '所有信道';

  @override
  String get menuChannelFrequency => '信道频率';

  @override
  String get menuStatusBar => '状态栏';

  @override
  String get menuHelp => '帮助';

  @override
  String get menuRadioInformation => '电台信息...';

  @override
  String get menuRadioBackup => '备份电台...';

  @override
  String get menuRadioRestore => '还原电台...';

  @override
  String get radioBackupUnavailable => '请先连接已解锁且频道已加载的电台，再进行备份或还原。';

  @override
  String get radioBackupIncomplete => '备份缺少频道或电台设置。';

  @override
  String get radioBackupInvalid => '所选文件不是有效的 HTCommander 电台备份。';

  @override
  String get radioBackupIncompatible => '此备份与已连接电台的型号或其频道／设置布局不匹配。';

  @override
  String get radioBackupSaved => '电台备份已保存。';

  @override
  String get radioBackupDownloadStarted => '电台备份已开始下载。';

  @override
  String get radioBackupSaveFailed => '无法保存电台备份。';

  @override
  String get radioBackupOpenFailed => '无法打开电台备份文件。';

  @override
  String radioRestoreConfirm(String radioName) {
    return '要将此备份还原到 $radioName 吗？这将覆盖所有频道及备份中包含的电台设置，且无法撤销。蓝牙配对不会更改。';
  }

  @override
  String get radioRestoreAction => '还原备份';

  @override
  String get radioRestoreInterrupted => '电台还原未完成。部分频道可能已经更改。';

  @override
  String get radioRestoreSent => '已发送还原命令。使用前请检查电台的频道和设置。';

  @override
  String get radioRegionTransferFailed => '等待电台加载频道超时。';

  @override
  String get menuGpsInformation => 'GPS 信息...';

  @override
  String get menuCheckForUpdatesEllipsis => '检查更新...';

  @override
  String get menuCheckForUpdates => '检查更新';

  @override
  String get menuAbout => '关于...';

  @override
  String get tabComms => '通信';

  @override
  String get tabAudio => '音频';

  @override
  String get tabAprs => 'APRS';

  @override
  String get tabMap => '地图';

  @override
  String get tabMail => '邮件';

  @override
  String get tabTerminal => '终端';

  @override
  String get tabContacts => '联系人';

  @override
  String get tabBbs => 'BBS';

  @override
  String get tabTorrent => '种子';

  @override
  String get tabPackets => '数据包';

  @override
  String get tabDebug => '调试';

  @override
  String get tabRadio => '电台';

  @override
  String get stateDisconnected => '已断开';

  @override
  String get stateConnecting => '正在连接...';

  @override
  String get stateConnected => '已连接';

  @override
  String get stateUnableToConnect => '无法连接';

  @override
  String get radioCannotConnectTitle => '无法连接到电台';

  @override
  String get radioCannotConnectBody =>
      '请将电台移近后重试。同时，请确保电台尚未连接到其他设备或应用程序。如果已连接，请先在那里断开连接，然后再在 HTCommander 中重新连接。';

  @override
  String get radioCannotConnectImageDescription => '制造商应用程序中的电台已连接图标和断开连接按钮';

  @override
  String get stateAccessDenied => '访问被拒绝';

  @override
  String get stateSelectRadio => '选择电台';

  @override
  String statusBattery(int percent) {
    return '电量：$percent %';
  }

  @override
  String get statusCheckingBluetooth => '正在检查蓝牙...';

  @override
  String get statusBluetoothNotAvailable => '蓝牙不可用';

  @override
  String get statusBluetoothNotAuthorized => '???????';

  @override
  String get statusScanningForRadios => '正在搜索电台...';

  @override
  String get statusErrorScanning => '搜索电台时出错';

  @override
  String get statusNoCompatibleRadios => '未找到兼容的电台';

  @override
  String get statusAllRadiosConnected => '所有电台均已连接';

  @override
  String statusConnectingTo(String name) {
    return '正在连接到 $name...';
  }

  @override
  String statusConnectedTo(String name) {
    return '已连接到 $name';
  }

  @override
  String statusFailedToConnect(String name) {
    return '连接 $name 失败';
  }

  @override
  String get statusDisconnecting => '正在断开连接...';

  @override
  String get settingsTabLicense => '许可';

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
  String get settingsAllStarIntro => '使用 IAX2 通过互联网连接到 AllStarLink 节点。';

  @override
  String get settingsAllStarNodes => '已保存的节点';

  @override
  String get settingsAllStarNoNodes => '尚未配置任何节点。请添加一个节点以进行连接。';

  @override
  String get settingsAllStarAddNode => '添加节点';

  @override
  String get settingsAllStarEditNode => '编辑节点';

  @override
  String get settingsAllStarNodeName => '名称';

  @override
  String get settingsAllStarNodeNameHint => '例如：我的中继台';

  @override
  String get settingsAllStarNodeHost => '主机';

  @override
  String get settingsAllStarNodePort => '端口';

  @override
  String get settingsAllStarNodeUser => 'IAX 用户名';

  @override
  String get settingsAllStarNodeSecret => 'IAX 密钥';

  @override
  String get settingsAllStarNodeNumber => '节点号';

  @override
  String get settingsAllStarNodeHelp =>
      '主机、IAX 用户名和密钥来自节点的 iax.conf；节点号是您要连接的 AllStarLink 节点。';

  @override
  String get settingsAllStarDeleteNode => '删除节点';

  @override
  String settingsAllStarDeleteNodeConfirm(String name) {
    return '要从已保存的节点中移除“$name”吗？';
  }

  @override
  String get settingsAllStarAccount => 'AllStarLink 账户';

  @override
  String get settingsAllStarAccountIntro =>
      '使用您的 AllStarLink 门户账户连接到公共 (WT) 节点，无需为每个节点提供凭据。';

  @override
  String get settingsAllStarAccountForCallsign => '输入您呼号的 AllStarLink 门户账户密码。';

  @override
  String get settingsAllStarAccountPassword => '账户密码';

  @override
  String get settingsAllStarAuthenticate => '验证';

  @override
  String get settingsAllStarReauthenticate => '重新验证';

  @override
  String settingsAllStarAccountAuthorized(String callsign) {
    return '已授权为 $callsign';
  }

  @override
  String get settingsAllStarAccountNotAuthorized => '未授权';

  @override
  String get settingsAllStarAuthSuccess => '验证成功。';

  @override
  String settingsAllStarAuthFailed(String message) {
    return '验证失败：$message';
  }

  @override
  String get settingsAllStarNoCallsign => '请在验证之前在呼号设置中设置您的呼号。';

  @override
  String get settingsAllStarAuthMode => '验证';

  @override
  String get settingsAllStarAuthModeAccount => '账户 (WT)';

  @override
  String get settingsAllStarAuthModeNode => '节点凭据';

  @override
  String get settingsAllStarHostTitle => '托管节点';

  @override
  String get settingsAllStarHostIntro =>
      '在无线电和 AllStarLink 网络之间中继音频。请在 allstarlink.org 获取节点号和密码，然后在 Comms 选项卡中将无线电锁定到 AllStarLink。';

  @override
  String get settingsAllStarHostPassword => '节点密码';

  @override
  String get settingsAllStarHostPort => 'IAX 端口';

  @override
  String get settingsAllStarHostRegistration => '注册';

  @override
  String get settingsAllStarHostRegIax => 'AllStarLink (IAX)';

  @override
  String get settingsAllStarHostRegHttp => 'AllStarLink (HTTP)';

  @override
  String get settingsAllStarHostRegNone => '无（私有）';

  @override
  String get settingsAllStarHostAllowWt => '允许 Web Transceiver 连接';

  @override
  String get settingsAllStarHostAllowWtHint =>
      '允许使用 AllStarLink 公共 Web Transceiver 客户端的用户连接到您的节点。每个呼叫者的门户令牌都会通过 AllStarLink 进行验证。';

  @override
  String settingsAllStarHostNote(int port) {
    return '托管需要将 UDP $port 转发到此计算机。作为控制操作员，您需对所有中继到射频 (RF) 的音频负责。';
  }

  @override
  String get settingsTabServers => '服务器';

  @override
  String get settingsTabMap => '地图';

  @override
  String get settingsTabLimits => '限制';

  @override
  String get settingsTabApplication => '应用程序';

  @override
  String get settingsAdd => '添加';

  @override
  String get settingsRemove => '移除';

  @override
  String get settingsDownload => '下载';

  @override
  String get settingsRetry => '重试';

  @override
  String get settingsPreview => '预览';

  @override
  String get settingsNone => '无';

  @override
  String get settingsLicenseInfo => '在美国，发射需要业余无线电执照。有关获取执照的更多信息，请访问 ARRL 网站。';

  @override
  String get settingsCallSignStationId => '呼号和台站 ID';

  @override
  String get settingsCallSign => '呼号';

  @override
  String get settingsCallSignHint => '例如 W1AW';

  @override
  String get settingsStationId => '台站 ID';

  @override
  String get settingsAllowTransmit => '允许此应用程序发射';

  @override
  String get settingsCallSignHelp => '输入有效的呼号（至少 3 个字符）以启用发射';

  @override
  String get settingsLocation => '位置';

  @override
  String get settingsLocationInfo => '选择当前位置的来源。它会发送到电台，并用于 APRS-IS 和卫星跟踪。';

  @override
  String get settingsLocationSourceGps => '来自 GPS（电台或串行 GPS）';

  @override
  String get settingsLocationSourceManual => '手动设置';

  @override
  String get settingsLocationSourcePhone => '使用本设备的位置';

  @override
  String get settingsLocationPhoneDenied =>
      '位置访问被拒绝或不可用。HTCommander 无法使用本设备的位置。';

  @override
  String get settingsLocationPhoneOpenSettings => '打开设置';

  @override
  String get settingsLocationLatitude => '纬度';

  @override
  String get settingsLocationLongitude => '经度';

  @override
  String get settingsLocationSelectOnMap => '在地图上选择…';

  @override
  String get settingsLocationNotSet => '未设置位置。请在地图上选择一个位置。';

  @override
  String get locationPickerTitle => '选择位置';

  @override
  String get locationPickerHint => '平移并缩放地图，使标记位于您的位置上，然后按“确定”。';

  @override
  String get settingsAprsIntro => '配置用于数据包发送的 APRS 路由路径。';

  @override
  String get settingsAprsRoutes => 'APRS 路由';

  @override
  String get settingsAprsIsTitle => '互联网网关';

  @override
  String get settingsAprsIsIntro =>
      '连接到 APRS-IS 网络，通过互联网发送和接收 APRS 数据包，并在互联网与射频之间转发数据包。';

  @override
  String get settingsAprsIsNoCallSign => '在许可证选项卡上设置您的呼号以启用 APRS-IS。';

  @override
  String get settingsAprsIsEnable => '启用 APRS-IS';

  @override
  String get settingsAprsIsPasscode => '密码';

  @override
  String settingsAprsIsPasscodeFor(String callSign) {
    return '$callSign 的密码';
  }

  @override
  String get settingsAprsIsPasscodeHint => '输入您的 APRS-IS 密码';

  @override
  String get settingsAprsIsServer => '服务器';

  @override
  String get settingsAprsIsServerRegion => '服务器区域';

  @override
  String get settingsAprsIsRegionWorldwide => '全球';

  @override
  String get settingsAprsIsRegionNorthAmerica => '北美洲';

  @override
  String get settingsAprsIsRegionSouthAmerica => '南美洲';

  @override
  String get settingsAprsIsRegionEurope => '欧洲';

  @override
  String get settingsAprsIsRegionAsia => '亚洲';

  @override
  String get settingsAprsIsRegionOceania => '大洋洲';

  @override
  String get settingsAprsIsRegionCustom => '自定义';

  @override
  String get settingsAprsIsRange => '范围';

  @override
  String get settingsAprsIsRangeOff => '仅发给我的消息';

  @override
  String settingsAprsIsRangeMiles(int miles) {
    return '$miles 英里';
  }

  @override
  String settingsAprsIsRangeKm(int km) {
    return '$km 公里';
  }

  @override
  String get settingsAprsIsCenter => '中心（最后的 GPS）';

  @override
  String get settingsAprsIsNoPosition => '尚无 GPS 位置';

  @override
  String get settingsAprsIsRangeHelp =>
      '接收距离您最后确认的 GPS 位置（从无线电或串行 GPS 获取）此范围内的 APRS 流量。';

  @override
  String get settingsAprsIsGateToRf => '将互联网消息转发到射频 (IGate)';

  @override
  String get settingsAprsIsGateToRfHelp =>
      '为过去一小时内本地收听到的电台，将来自互联网的消息通过射频发送。需要具有 APRS 频道的无线电。';

  @override
  String get settingsAprsCloudNotifications => '推送通知 (aprs.meshcentral.com)';

  @override
  String get settingsAprsCloudNotificationsHelp =>
      '在 aprs.meshcentral.com 服务器上注册，即可将发送到您电台的 APRS 消息作为推送通知接收，即使应用已关闭。需要启用 APRS-IS 并提供有效的通行码。';

  @override
  String get settingsAprsFiTitle => 'APRS.fi 回填';

  @override
  String get settingsAprsFiIntro =>
      '提供您的个人 aprs.fi API 密钥，以拉取在本应用离线期间收到的、发送给您的 APRS 消息。消息将与您已有的消息合并。';

  @override
  String get settingsAprsFiApiKey => 'aprs.fi API 密钥';

  @override
  String get settingsAprsFiApiKeyHint => '输入您的 aprs.fi API 密钥';

  @override
  String get settingsAprsFiTestNoKey => '请先输入 API 密钥。';

  @override
  String get settingsAprsFiTestNoCallSign => '请先设置您的呼号。';

  @override
  String get settingsAprsFiTestMessagesTitle => 'APRS.fi 测试消息';

  @override
  String settingsAprsFiTestSuccess(int count) {
    return '成功，找到 $count 条消息。';
  }

  @override
  String get settingsEditRoute => '编辑路由';

  @override
  String get settingsEditRouteProtected => '内置路由无法编辑';

  @override
  String get settingsDeleteRoute => '删除路由';

  @override
  String get settingsDeleteRouteProtected => '内置路由无法删除';

  @override
  String get settingsMoveRouteUp => '上移';

  @override
  String get settingsMoveRouteDown => '下移';

  @override
  String get settingsCommsIntro => '配置语音识别和语音合成设置。';

  @override
  String get settingsSpeechToText => '语音识别';

  @override
  String get settingsSpeechAdvanced => '高级';

  @override
  String get settingsSpeechToTextInfo => '将接收到的电台音频转录为文本。完全在本设备上离线运行。';

  @override
  String get settingsSpeechFuzzyCallsigns => '在最终转录中建议已知呼号';

  @override
  String get settingsSpeechFuzzyCallsignsHelp =>
      '只有唯一一个已知电台匹配时才纠正可能的识别错误。有效呼号保持不变。';

  @override
  String get settingsSpeechReplacements => '转录词语替换';

  @override
  String get settingsSpeechReplacementsHelp =>
      '每行输入一组原词语和替换词语，例如：cue ess ell => QSL。';

  @override
  String get settingsSpeechReplacementsInvalid => '每行使用不同的非空词语，后接 => 和替换词语。';

  @override
  String get settingsSpeechAlerts => '语音提醒';

  @override
  String get settingsSpeechAlertsHelp =>
      'HTCommander 在后台运行时，如果最终转录中出现您的呼号或监视词语，则发送通知。';

  @override
  String get settingsSpeechAlertTerms => '监视的呼号和关键词';

  @override
  String get settingsSpeechAlertTermsHelp => '每行输入一个呼号或关键词。始终包含您已配置的呼号。';

  @override
  String get settingsSpeechAlertTermsInvalid => '最多输入 64 个词语，每个词语不超过 80 个字符。';

  @override
  String get settingsModel => '模型';

  @override
  String get settingsRecognitionLanguage => '识别语言';

  @override
  String get settingsRecognitionLanguageHelp => '语言更改将在下次启动引擎时生效。';

  @override
  String get settingsStatus => '状态';

  @override
  String settingsModelInstalled(String suffix) {
    return '模型已安装$suffix';
  }

  @override
  String settingsDownloadingModelPct(String percent) {
    return '正在下载模型… $percent %';
  }

  @override
  String get settingsDownloadingModel => '正在下载模型…';

  @override
  String settingsInstallingModelPct(String percent) {
    return '正在安装模型… $percent %';
  }

  @override
  String get settingsInstallingModel => '正在安装模型…';

  @override
  String get settingsModelInstallError => '无法安装模型。';

  @override
  String settingsModelNotDownloaded(String downloadLabel) {
    return '模型未下载。$downloadLabel仅进行一次，并缓存在本设备上。';
  }

  @override
  String settingsBytesOf(String received, String total) {
    return '$received / $total';
  }

  @override
  String get settingsRemoveSttModelTitle => '移除语音识别模型？';

  @override
  String settingsRemoveSttModelBody(String name) {
    return '将删除已下载的模型“$name”以释放磁盘空间。下次使用时将重新下载。';
  }

  @override
  String get settingsTextToSpeech => '语音合成';

  @override
  String get settingsTextToSpeechInfo => '在“通信”标签页中以“语音”模式发送文本时使用。';

  @override
  String get settingsTtsUnavailableTitle => '语音合成不可用';

  @override
  String get settingsVoice => '语音';

  @override
  String get settingsSpeechRate => '语速';

  @override
  String get settingsPitch => '音调';

  @override
  String get settingsLoadingVoices => '正在加载语音…';

  @override
  String get settingsSystemDefault => '系统默认';

  @override
  String get settingsLangAutoDetect => '自动检测';

  @override
  String get settingsLangChinese => '中文';

  @override
  String get settingsLangJapanese => '日语';

  @override
  String get settingsLangKorean => '韩语';

  @override
  String get settingsLangCantonese => '粤语';

  @override
  String get settingsWinlinkIntro => '配置用于无线电邮件的 Winlink 消息设置。';

  @override
  String get settingsWinlinkAccount => 'Winlink 账户';

  @override
  String get settingsAccount => '账户';

  @override
  String get settingsWinlinkAccountHelp => '基于“许可”标签页中的呼号';

  @override
  String get settingsPassword => '密码';

  @override
  String settingsPasswordFor(String account) {
    return '$account 的密码';
  }

  @override
  String get settingsUseStationIdWinlink => '为 Winlink 使用台站 ID';

  @override
  String get settingsWinlinkGzipCompression => '与兼容的台站使用 GZIP 压缩';

  @override
  String get settingsWinlinkGzipCompressionHelp =>
      '仅当对方台站也支持时才使用 GZIP。其他台站继续使用标准 Winlink 压缩。';

  @override
  String get settingsEchoLinkIntro => '配置 EchoLink 以通过互联网与其他台站通话。';

  @override
  String get settingsEchoLinkAccount => 'EchoLink 账户';

  @override
  String get settingsEchoLinkAccountHelp => '基于许可证选项卡中的呼号';

  @override
  String get settingsEchoLinkPasswordKeepBlank => '留空以保留当前密码。';

  @override
  String get settingsEchoLinkLocation => '位置';

  @override
  String get settingsEchoLinkLocationHelp => '在目录中向其他台站显示，例如您的城市和省份。';

  @override
  String get settingsEchoLinkProxyTitle => '网络连接';

  @override
  String get settingsEchoLinkProxyHelp =>
      '使用 EchoLink 代理从阻止 EchoLink 直连流量的网络（例如运营商级 NAT（CGNAT）后的移动数据网络）进行连接。';

  @override
  String get settingsEchoLinkProxyEnable => '通过 EchoLink 代理连接';

  @override
  String get settingsEchoLinkProxyAuto => '自动选择公共代理';

  @override
  String get settingsEchoLinkProxyAutoHelp =>
      '为您选择一个可用的公共代理，如果某个代理繁忙则重新连接到另一个。关闭此项可在下方输入特定代理。';

  @override
  String get settingsEchoLinkProxyHost => '代理主机';

  @override
  String get settingsEchoLinkProxyPort => '端口';

  @override
  String get settingsEchoLinkProxyPassword => '代理密码';

  @override
  String get settingsEchoLinkProxyPasswordHelp =>
      '输入 PUBLIC 以使用公共代理。可用的公共代理请参见 www.echolink.org/proxylist.jsp。';

  @override
  String get settingsEchoLinkNoCallSign => '在许可证选项卡中输入您的呼号以启用 EchoLink。';

  @override
  String get settingsEchoLinkTestSuccess => '凭据有效。';

  @override
  String get settingsEchoLinkTestBadPassword => '密码错误。';

  @override
  String get settingsEchoLinkTestValidation =>
      '您的呼号正在由 EchoLink 验证。这可能需要长达一天的时间。';

  @override
  String get settingsEchoLinkTestUnreachable => '无法连接到 EchoLink 目录服务器。';

  @override
  String get settingsEchoLinkTestInconclusive => '无法验证凭据。请查看调试日志以获取服务器回复。';

  @override
  String get settingsEchoLinkCreateAccount => '创建新的 EchoLink 账户';

  @override
  String get settingsEchoLinkCreateAccountHelp =>
      '还没有 EchoLink 账户？使用电子邮件地址和新密码注册您的呼号。';

  @override
  String get settingsEchoLinkCreateAccountButton => '创建账户';

  @override
  String get settingsEchoLinkCreateAccountTitle => '创建 EchoLink 账户';

  @override
  String settingsEchoLinkCreateAccountIntro(String callsign) {
    return '在 EchoLink 中注册 $callsign。创建账户后，您必须提供执照证明以验证您的呼号，然后才能连接。';
  }

  @override
  String get settingsEchoLinkEmail => '电子邮件';

  @override
  String get settingsEchoLinkEmailInvalid => '请输入有效的电子邮件地址。';

  @override
  String get settingsEchoLinkNewPassword => '新密码';

  @override
  String get settingsEchoLinkConfirmPassword => '确认密码';

  @override
  String get settingsEchoLinkPasswordMismatch => '密码不匹配。';

  @override
  String get settingsEchoLinkCreating => '正在创建账户…';

  @override
  String get settingsEchoLinkAccountCreated => '账户已创建。请验证您的呼号以激活它。';

  @override
  String get settingsEchoLinkAccountAlreadyValid => '此呼号已注册并可以使用。';

  @override
  String get settingsEchoLinkAccountExists =>
      '此呼号已使用其他密码注册。请输入您现有的密码，或在 EchoLink 网站上重置密码。';

  @override
  String get settingsEchoLinkValidatePrompt =>
      '您的账户已创建。现在您需要在 EchoLink 网站上提供执照证明以验证您的呼号。立即打开？';

  @override
  String get settingsEchoLinkValidateNow => '立即验证';

  @override
  String get settingsServersIntro => '配置本地服务器设置。';

  @override
  String get settingsLocalServers => '本地服务器';

  @override
  String get settingsEnableWebServer => '启用 Web 服务器';

  @override
  String get settingsWebServerPassword => '网页访问密码';

  @override
  String get settingsWebServerPasswordHint => '留空则保留当前密码';

  @override
  String get settingsWebServerRequireAuth => '要求身份验证';

  @override
  String get settingsWebServerNoAuthWarning =>
      '任何能连接到此服务器的人都可以直接访问 HTCommander，无需登录。';

  @override
  String get settingsWebServerPasswordHelp => '请使用 HTTPS 进行远程访问，并设置至少 12 位密码。';

  @override
  String get settingsWebServerLocalOnly => '仅允许本机访问';

  @override
  String get settingsWebServerLocalOnlyHelp =>
      '适用于运行在本机的 HTTPS 网关。其他局域网设备将无法直连，但本机网关仍可转发请求。';

  @override
  String get settingsWebServerPasswordRequired => '请设置至少 12 位密码以启用身份验证。';

  @override
  String get settingsEnableAgentApi => '允许测试代理（自动化 API）';

  @override
  String agentControlActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个测试代理正在控制此台站',
    );
    return '$_temp0';
  }

  @override
  String agentControlActiveRadios(int count, String radios) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个测试代理正在控制此台站',
    );
    return '$_temp0 - 电台：$radios';
  }

  @override
  String get agentControlStop => '停止并禁用';

  @override
  String get settingsAgentApiToken => '令牌：';

  @override
  String get settingsAgentApiCopyToken => '复制令牌';

  @override
  String get settingsAgentApiNewToken => '生成新令牌';

  @override
  String get settingsAgentApiTokenCopied => '代理令牌已复制到剪贴板';

  @override
  String get settingsAgentApiWarning =>
      '持有此令牌的客户端可以读取此台站的抓包数据和日志、锁定电台、运行 BBS，以及建立会进行发射的 XARA 连接。代理连接期间会显示带有停止按钮的横幅。请仅与您信任的工具共享令牌，切勿将 Web 服务器端口暴露到互联网。';

  @override
  String get settingsPort => '端口：';

  @override
  String get settingsEnableAgwpeServer => '启用仅本机访问的 AGWPE 服务器';

  @override
  String get settingsEnableSmtpServer => '启用本地 SMTP 服务器';

  @override
  String get settingsEnablePop3Server => '启用本地 POP3 服务器';

  @override
  String get settingsMailServerPassword => '邮件桥接密码';

  @override
  String get settingsMailServerCopyPassword => '复制邮件桥接密码';

  @override
  String get settingsMailServerNewPassword => '生成新的邮件桥接密码';

  @override
  String get settingsMailServerPasswordCopied => '已复制邮件桥接密码';

  @override
  String settingsMailServerNote(String account) {
    return '仅限桌面平台。连接 127.0.0.1，安全设置选择“无”。邮箱地址和用户名使用 $account@winlink.org，并使用此桥接密码（不是 Winlink 密码）。SMTP 将邮件排队，直到同步 Winlink。POP3 提供收件箱；要在 HTCommander 中保留邮件，请选择在服务器上保留邮件。客户端删除操作会将邮件移至垃圾箱。';
  }

  @override
  String get settingsMailServerInvalidSettings =>
      '请设置呼号、至少包含 12 个可打印 ASCII 字符的桥接密码，以及 1 至 65535 的端口。启用的 SMTP 和 POP3 服务器必须使用不同端口。';

  @override
  String get settingsEnableBbsWebServer => '启用 HTTP BBS 服务器';

  @override
  String get settingsBbsWebServerNote =>
      '提供一个网页终端，任何能访问此端口的人只需输入有效呼号即可连接到 BBS，无需密码。';

  @override
  String get settingsHomeAssistant => 'Home Assistant';

  @override
  String get settingsHomeAssistantDescription =>
      '通过 MQTT 将已连接的无线电接入 Home Assistant。也会发布 BSS 数据包，并可选择发布原始数据包。';

  @override
  String get settingsEnableHomeAssistant => '启用 Home Assistant';

  @override
  String get settingsHomeAssistantMqttUrl => 'MQTT URL';

  @override
  String get settingsHomeAssistantUsername => '用户名';

  @override
  String get settingsHomeAssistantPassword => '密码';

  @override
  String get settingsHomeAssistantPublishPackets => '发布所有数据包数据，包括呼号和位置';

  @override
  String get settingsHomeAssistantPublishTrackers => '为 BSS 电台位置创建地图追踪器';

  @override
  String get settingsHomeAssistantTestSuccess => '成功：已连接到代理。';

  @override
  String get settingsMapIntroGps => '配置 GPS 和飞机跟踪数据源。';

  @override
  String get settingsMapIntroNoGps => '配置飞机跟踪数据源。';

  @override
  String get settingsGpsSerialPort => 'GPS 串行端口';

  @override
  String get settingsSerialPort => '串行端口';

  @override
  String get settingsBaudRate => '波特率';

  @override
  String get settingsShareGpsLocation => '共享串行 GPS 位置';

  @override
  String get settingsShareGpsLocationHelp => '将串行 GPS 位置发送到已连接的电台，以便广播您的当前位置。';

  @override
  String get settingsAirplaneTracking => '飞机跟踪（dump1090）';

  @override
  String get settingsServerUrl => '服务器 URL';

  @override
  String get settingsTestConnection => '测试连接';

  @override
  String get settingsTest => '测试';

  @override
  String get settingsTestTesting => '正在测试...';

  @override
  String get settingsTestEmptyAddress => '失败：服务器地址为空';

  @override
  String settingsTestFailedHttp(int code) {
    return '失败：HTTP $code';
  }

  @override
  String settingsTestSuccess(int count) {
    return '成功，找到 $count 架飞机。';
  }

  @override
  String get settingsTestUnexpectedJson => '失败：意外的 JSON 格式';

  @override
  String get settingsTestTimedOut => '失败：超时';

  @override
  String get settingsTestInvalidJson => '失败：无效的 JSON 响应';

  @override
  String get settingsTestFailed => '失败';

  @override
  String get settingsRepeaterBookTokenRequired => '请输入 RepeaterBook 令牌后再测试。';

  @override
  String settingsRepeaterBookTokenSuccess(int count) {
    return 'RepeaterBook 令牌有效，返回了 $count 个中继台。';
  }

  @override
  String settingsRepeaterBookTokenFailure(String details) {
    return 'RepeaterBook 测试失败：$details';
  }

  @override
  String get settingsTestConnectionFailedTitle => '连接测试失败';

  @override
  String get settingsLimitsIntro => '限制在每次启动之间保留的历史记录条目数量。设置为“无限制”可保留全部。';

  @override
  String get settingsHistoryLimits => '历史记录限制';

  @override
  String get chatHistory => '已保存的历史记录';

  @override
  String get chatShowMore => '显示更多';

  @override
  String get chatReadMore => '阅读更多';

  @override
  String get settingsUnlimited => '无限制';

  @override
  String get settingsLimitAprsMessages => 'APRS 消息';

  @override
  String get settingsLimitPackets => '数据包';

  @override
  String get settingsLimitSstvImages => 'SSTV 图像';

  @override
  String get settingsLimitCommEvents => '通信事件';

  @override
  String get settingsLimitAudioRecordings => '音频录音';

  @override
  String settingsRecordingStorageUsed(String size) {
    return '已用磁盘空间：$size';
  }

  @override
  String get settingsRecordingLimitWarning => '最早的录音将被删除';

  @override
  String settingsLimitCurrent(int count) {
    return '当前：$count';
  }

  @override
  String settingsLimitItemsDeleted(int count) {
    return '将删除 $count 个条目';
  }

  @override
  String get settingsDeleteHistoryTitle => '删除历史记录条目？';

  @override
  String settingsDeleteHistoryBody(String items) {
    return '这些限制将永久删除最旧的条目：\n\n$items\n\n此操作无法撤消。';
  }

  @override
  String settingsDeleteAprsMessages(int count) {
    return '$count 条 APRS 消息';
  }

  @override
  String settingsDeletePackets(int count) {
    return '$count 个数据包';
  }

  @override
  String settingsDeleteSstvImages(int count) {
    return '$count 张 SSTV 图像';
  }

  @override
  String settingsDeleteCommEvents(int count) {
    return '$count 个通信事件';
  }

  @override
  String get settingsAddAprsRoute => '添加 APRS 路由';

  @override
  String get settingsEditAprsRoute => '编辑 APRS 路由';

  @override
  String get settingsName => '名称';

  @override
  String get settingsNameHint => '例如 标准';

  @override
  String get settingsDuplicateRoute => '已存在同名的路由。';

  @override
  String get settingsPath => '路径';

  @override
  String get commonError => '错误';

  @override
  String get commonConnect => '连接';

  @override
  String get commonDisconnect => '断开连接';

  @override
  String get commonRename => '重命名';

  @override
  String get commonRemove => '移除';

  @override
  String connectScanError(String error) {
    return '搜索蓝牙设备失败：$error';
  }

  @override
  String get connectUnsupportedBluetoothRadio => '所选蓝牙设备不是兼容的电台。请选择其他设备。';

  @override
  String get connectNoRadiosTitle => '未找到电台';

  @override
  String get connectNoRadiosBody => '未找到兼容的电台设备。\n\n请确保您的电台已开机且蓝牙已启用。';

  @override
  String get connectAllConnectedTitle => '全部已连接';

  @override
  String get connectAllConnectedBody => '所有检测到的电台设备均已连接。';

  @override
  String get connectBluetoothOffTitle => '蓝牙不可用';

  @override
  String get connectBluetoothOffBody => '蓝牙不可用或已禁用。\n\n请在设备设置中启用蓝牙后重试。';

  @override
  String get connectBluetoothUnauthorizedBody =>
      'HTCommander ??????????\n\n???????? HTCommander ?????????????';

  @override
  String get radioConnectionTitle => '电台连接';

  @override
  String get radioConnectionEmpty => '未找到兼容的电台。\n请确保您的电台已开机且蓝牙已启用。';

  @override
  String get radioConnectionInternet => '互联网';

  @override
  String get radioRenameTitle => '重命名电台';

  @override
  String get radioRenamePrompt => '为此电台输入自定义名称：';

  @override
  String get radioRenameHint => '留空以使用默认名称';

  @override
  String get updateTitle => '软件更新';

  @override
  String get updateChecking => '正在检查更新...';

  @override
  String updateVersionAvailable(String version) {
    return '版本 $version 可用。';
  }

  @override
  String updateFreshDownload(String version) {
    return '版本 $version 需要重新下载。';
  }

  @override
  String updateUnsupported(String version) {
    return '此版本不再受支持。请更新到 $version。';
  }

  @override
  String get updateUpToDate => '您正在使用最新版本。';

  @override
  String updateCheckFailed(String error) {
    return '检查更新失败：$error';
  }

  @override
  String get updateDownloading => '正在下载更新...';

  @override
  String get updateDownloaded => '更新已下载。准备安装。';

  @override
  String updateDownloadFailed(String error) {
    return '下载失败：$error';
  }

  @override
  String updateInstallFailed(String error) {
    return '安装失败：$error';
  }

  @override
  String updateDiagnosticsLog(String path) {
    return '如果更新未完成，请查看诊断日志：\n$path';
  }

  @override
  String get updateInstallRestart => '安装并重启';

  @override
  String get updateCheckAgain => '再次检查';

  @override
  String get regionsTitle => '重命名分区';

  @override
  String regionsMaxChars(int count) {
    return '分区名称最多可包含 $count 个字符。';
  }

  @override
  String regionLabel(int number) {
    return '分区 $number';
  }

  @override
  String get gpsInfoTitle => 'GPS 信息';

  @override
  String get gpsSectionConnection => '连接';

  @override
  String get gpsSectionFix => 'GPS 定位';

  @override
  String get gpsSectionPosition => '位置';

  @override
  String get gpsSectionMotion => '运动';

  @override
  String get gpsSectionTime => '时间';

  @override
  String get gpsPortStatus => '端口状态';

  @override
  String get gpsNotConfigured => '未配置';

  @override
  String get gpsOpenReceiving => '已打开 — 正在接收数据';

  @override
  String get gpsPermDeniedLinux =>
      '权限被拒绝 — 请将您的用户添加到“dialout”组（sudo usermod -aG dialout \$USER），然后注销并重新登录。';

  @override
  String get gpsPermDenied => '权限被拒绝 — 应用程序无法访问此端口。';

  @override
  String get gpsPortError => '端口错误 — 无法打开串行端口。';

  @override
  String get gpsFix => '定位';

  @override
  String get gpsFixQuality => '定位质量';

  @override
  String get gpsSatellites => '卫星';

  @override
  String get gpsNoData => '无数据';

  @override
  String get gpsActive => '活动';

  @override
  String get gpsNoFix => '无定位';

  @override
  String get gpsQualGps => 'GPS 定位 (1)';

  @override
  String get gpsQualDgps => 'DGPS 定位 (2)';

  @override
  String get gpsQualInvalid => '无效 (0)';

  @override
  String gpsQualUnknown(int quality) {
    return '$quality（未知）';
  }

  @override
  String get gpsLatitude => '纬度';

  @override
  String get gpsLatitudeDms => '纬度 (DMS)';

  @override
  String get gpsLongitude => '经度';

  @override
  String get gpsLongitudeDms => '经度 (DMS)';

  @override
  String get gpsAltitude => '海拔';

  @override
  String get gpsSpeed => '速度';

  @override
  String get gpsHeading => '航向';

  @override
  String get gpsTimeUtc => 'GPS 时间 (UTC)';

  @override
  String get gpsDate => 'GPS 日期';

  @override
  String get gpsLastUpdate => '上次更新';

  @override
  String get trustedDevicesTitle => '受信任的设备';

  @override
  String get trustedRemoveTitle => '移除受信任的设备';

  @override
  String trustedRemoveMessage(String name) {
    return '将“$name”从电台的受信任设备列表中移除？';
  }

  @override
  String get trustedNoDevices => '未找到受信任的设备。';

  @override
  String get pfConfigTitle => '配置按键';

  @override
  String get pfSaveToRadio => '保存到电台';

  @override
  String get pfNoRadio => '未连接电台。';

  @override
  String get pfNoButtons => '此电台未报告任何可编程按键。';

  @override
  String get pfIntro => '为每个可编程按键选择每种按压类型的操作。保存时更改将写入电台。';

  @override
  String pfButtonLabel(int number) {
    return '按键 $number';
  }

  @override
  String get pfActionShort => '短按';

  @override
  String get pfActionLong => '长按';

  @override
  String get pfActionVeryLong => '超长按';

  @override
  String get pfActionVeryVeryLong => '超超长按';

  @override
  String get pfActionDouble => '双击';

  @override
  String get pfActionTriple => '三击';

  @override
  String get pfActionRepeat => '重复';

  @override
  String get pfActionPressDown => '按下';

  @override
  String get pfActionRelease => '释放';

  @override
  String get pfActionLongRelease => '长释放';

  @override
  String get pfActionVeryLongRelease => '超长释放';

  @override
  String get pfActionVeryVeryLongRelease => '超超长释放';

  @override
  String pfActionUnknown(int action) {
    return '操作 $action';
  }

  @override
  String get pfEffectDisabled => '已禁用';

  @override
  String get pfEffectAlarm => '警报';

  @override
  String get pfEffectAlarmAndMute => '警报并静音';

  @override
  String get pfEffectToggleOffline => '切换离线';

  @override
  String get pfEffectToggleRadioTx => '切换电台发射';

  @override
  String get pfEffectToggleTxPower => '切换发射功率';

  @override
  String get pfEffectToggleFm => '切换 FM 收音机';

  @override
  String get pfEffectPrevChannel => '上一个信道';

  @override
  String get pfEffectNextChannel => '下一个信道';

  @override
  String get pfEffectTCall => 'T 音（1750 Hz）';

  @override
  String get pfEffectPrevRegion => '上一个分区';

  @override
  String get pfEffectNextRegion => '下一个分区';

  @override
  String get pfEffectToggleChScan => '切换信道扫描';

  @override
  String get pfEffectMainPtt => '主 PTT';

  @override
  String get pfEffectSubPtt => '副 PTT';

  @override
  String get pfEffectToggleMonitor => '切换监听';

  @override
  String get pfEffectBtPairing => '蓝牙配对';

  @override
  String get pfEffectToggleDoubleCh => '切换双信道';

  @override
  String get pfEffectToggleAbCh => '切换 A/B 信道';

  @override
  String get pfEffectSendLocation => '发送位置';

  @override
  String get pfEffectOneClickLink => '一键链接';

  @override
  String get pfEffectVolDown => '降低音量';

  @override
  String get pfEffectVolUp => '提高音量';

  @override
  String get pfEffectToggleMute => '切换静音';

  @override
  String pfEffectUnknown(int effect) {
    return '未知（$effect）';
  }

  @override
  String get importChannelsTitle => '导入信道';

  @override
  String importChannelsTitleWith(String name) {
    return '导入信道 — $name';
  }

  @override
  String get importIntro =>
      '将信道从左侧拖动到电台的某个位置，或选择一个信道和一个位置，然后点击箭头。点击信息图标查看详情。仅当您点击“确定”时，信道才会写入电台。';

  @override
  String importOkCount(int count) {
    return '确定（$count）';
  }

  @override
  String importImportedHeader(int count) {
    return '已导入（$count）';
  }

  @override
  String get importNoChannels => '没有已导入的信道。';

  @override
  String importRadioChannelsHeader(int count) {
    return '电台信道（$count）';
  }

  @override
  String get importNoRadioChannels => '没有电台信道。';

  @override
  String get importMoveTooltip => '将所选信道移动到所选位置';

  @override
  String get importCopyAllTooltip => '将所有已导入的信道 1:1 复制到电台位置';

  @override
  String importChannelShort(int number) {
    return '信道 $number';
  }

  @override
  String get importClearTooltip => '清除待处理的分配';

  @override
  String get importChannelDetails => '信道详情';

  @override
  String get riTitle => '电台信息';

  @override
  String get riNoRadioConnected => '未连接电台';

  @override
  String get riConnectPrompt => '连接电台以查看其信息。';

  @override
  String riRadioFallback(int id) {
    return '电台 $id';
  }

  @override
  String get riSectionRadio => '电台';

  @override
  String get riSectionDeviceInfo => '设备信息';

  @override
  String get riSectionDeviceStatus => '设备状态';

  @override
  String get riSectionDeviceSettings => '设备设置';

  @override
  String get riSectionBss => 'BSS 设置';

  @override
  String get riSectionPosition => '位置';

  @override
  String get riSectionFreqRanges => '频率范围';

  @override
  String get riName => '名称';

  @override
  String get riStatus => '状态';

  @override
  String get riSettingsLabel => '设置';

  @override
  String get riNoData => '无数据';

  @override
  String get riNoGpsData => '无 GPS 数据';

  @override
  String get riNoGpsLock => '无 GPS 定位';

  @override
  String get riGpsLocked => '已获取 GPS 定位';

  @override
  String get riTrue => '是';

  @override
  String get riFalse => '否';

  @override
  String get riPresent => '存在';

  @override
  String get riNotPresent => '不存在';

  @override
  String get riSupported => '支持';

  @override
  String get riNotSupported => '不支持';

  @override
  String get riCurrent => '当前';

  @override
  String get riOff => '关闭';

  @override
  String riChannelValue(int number) {
    return '信道 $number';
  }

  @override
  String riSeconds(int count) {
    return '$count 秒';
  }

  @override
  String riMeters(String value) {
    return '$value 米';
  }

  @override
  String riDegrees(String value) {
    return '$value 度';
  }

  @override
  String get riProductId => '产品 ID';

  @override
  String get riVendorId => '厂商 ID';

  @override
  String get riDmrSupport => 'DMR 支持';

  @override
  String get riGmrsSupport => 'GMRS 支持';

  @override
  String get riHardwareSpeaker => '硬件扬声器';

  @override
  String get riHardwareVersion => '硬件版本';

  @override
  String get riSoftwareVersion => '软件版本';

  @override
  String get riRegionCount => '分区数量';

  @override
  String get riMediumPower => '中等功率';

  @override
  String get riChannelCount => '信道数量';

  @override
  String get riNoaa => 'NOAA';

  @override
  String get riWeather => '天气';

  @override
  String riWeatherChannel(int number) {
    return '天气 $number';
  }

  @override
  String get riBroadcastFm => '调频广播';

  @override
  String get riRadioLabel => '电台';

  @override
  String get riVfo => 'VFO';

  @override
  String get riFreqRangeCount => '频率范围数量';

  @override
  String get riPowerOn => '已开机';

  @override
  String get riInTx => '发射中';

  @override
  String get riInRx => '接收中';

  @override
  String get riDoubleChannelLabel => '双信道';

  @override
  String get riScanning => '扫描中';

  @override
  String get riCurrentChannelId => '当前信道 ID';

  @override
  String get riGpsLockedLabel => 'GPS 已锁定';

  @override
  String get riHfpConnected => 'HFP 已连接';

  @override
  String get riAocConnected => 'AOC 已连接';

  @override
  String get riRssi => 'RSSI';

  @override
  String get riCurrentRegion => '当前分区';

  @override
  String get riAccuracy => '精度';

  @override
  String get riReceivedTime => '接收时间';

  @override
  String get riGpsTimeLocal => 'GPS 本地时间';

  @override
  String get riGpsTimeUtcLabel => 'GPS UTC 时间';

  @override
  String get tabDetach => '分离...';

  @override
  String get tabShow => '显示标签页';

  @override
  String get tabCustomize => '自定义...';

  @override
  String get menuCustomizeTabs => '自定义标签页...';

  @override
  String get commonSave => '保存';

  @override
  String get radioReorder => '重新排序...';

  @override
  String get radioReorderTitle => '重新排列频道';

  @override
  String get radioReorderHint => '拖动手柄或使用箭头按钮更改频道顺序。';

  @override
  String get radioReorderChanged => '频道列表已更改。请重新打开排序对话框后重试。';

  @override
  String get tabCustomizeTitle => '自定义标签页';

  @override
  String get tabCustomizeHint => '勾选要显示的标签页，拖动手柄可调整顺序。部分标签页仅在相应功能或布局可用时显示。';

  @override
  String get tabCustomizeKeepOne => '请至少显示一个可用的标签页。';

  @override
  String get tabRestoreDefaults => '恢复默认值';

  @override
  String get tabClear => '清除';

  @override
  String get tabSaveToFile => '保存到文件...';

  @override
  String get commonNoRadioConnected => '未连接电台。';

  @override
  String errorOpeningFileDialog(String error) {
    return '打开文件对话框时出错：$error';
  }

  @override
  String errorSavingFile(String error) {
    return '保存文件时出错：$error';
  }

  @override
  String get debugSaveTitle => '保存调试日志';

  @override
  String debugLogSavedTo(String path) {
    return '调试日志已保存到 $path';
  }

  @override
  String get debugShowBluetoothFrames => '显示蓝牙帧';

  @override
  String get debugLoopbackMode => '环回模式';

  @override
  String get debugQueryDeviceNames => '查询设备名称';

  @override
  String get debugRawCommand => '原始命令...';

  @override
  String get debugAutoScroll => '自动滚动';

  @override
  String get debugFirmwareUpdate => '固件更新...';

  @override
  String get debugShowBuiltInMenus => '显示内置菜单';

  @override
  String get packetsCopyHex => '复制 HEX 数据包';

  @override
  String get packetsHexCopied => 'HEX 数据包已复制到剪贴板';

  @override
  String get packetsCopyPackets => '复制数据包';

  @override
  String packetsCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 个数据包复制到剪贴板',
      one: '已将 1 个数据包复制到剪贴板',
    );
    return '$_temp0';
  }

  @override
  String get packetsSaveTitle => '保存数据包捕获';

  @override
  String get packetsSaved => '数据包捕获已保存';

  @override
  String packetsSavedTo(String path) {
    return '数据包捕获已保存到 $path';
  }

  @override
  String get packetsShowDecode => '显示数据包解码';

  @override
  String get packetsEmpty => '未捕获数据包';

  @override
  String get packetsColTime => '时间';

  @override
  String get packetsColChannel => '信道';

  @override
  String get packetsColRadio => '电台';

  @override
  String get packetsColData => '数据';

  @override
  String get commonAdd => '添加';

  @override
  String get commonEdit => '编辑';

  @override
  String get commonEditEllipsis => '编辑...';

  @override
  String get commonAddEllipsis => '添加...';

  @override
  String get commonExportEllipsis => '导出...';

  @override
  String get commonImportEllipsis => '导入...';

  @override
  String get contactsTypeGeneric => '通用台站';

  @override
  String get contactsTypeAprs => 'APRS 台站';

  @override
  String get contactsTypeTerminal => '终端台站';

  @override
  String get contactsTypeBbs => 'BBS 台站';

  @override
  String get contactsTypeWinlink => 'Winlink 台站';

  @override
  String get contactsTypeTorrent => '种子台站';

  @override
  String get contactsTypeAgwpe => 'AGWPE 台站';

  @override
  String get contactsTypeSms => '短信 / 电话联系人';

  @override
  String get contactsTypeEmail => '电子邮件联系人';

  @override
  String get contactsTypeMeshCore => 'MeshCore 用户';

  @override
  String get contactsExists => '已存在具有此呼号和类型的台站';

  @override
  String get contactsRemovePrompt => '移除所选台站？';

  @override
  String get contactsNoExport => '没有可导出的台站';

  @override
  String get contactsExportTitle => '导出台站';

  @override
  String get contactsImportTitle => '导入台站';

  @override
  String contactsExported(int count) {
    return '已导出 $count 个台站';
  }

  @override
  String contactsImported(int count) {
    return '已导入 $count 个台站';
  }

  @override
  String get contactsUnableOpen => '无法打开通讯录';

  @override
  String get contactsInvalid => '通讯录无效';

  @override
  String get contactsColCallsign => '呼号';

  @override
  String get contactsColId => 'ID';

  @override
  String get contactsColName => '名称';

  @override
  String get contactsColDescription => '描述';

  @override
  String terminalHeaderWith(String callsign) {
    return '终端 - $callsign';
  }

  @override
  String get terminalNoRadio => '没有可用于连接的电台。';

  @override
  String get terminalShowCallsign => '显示呼号';

  @override
  String get terminalWordWrap => '自动换行';

  @override
  String get terminalWaitForConnection => '等待连接...';

  @override
  String get terminalConnectLocalBbs => '连接到本地 BBS';

  @override
  String get terminalWaitingForConnection => '正在等待连接...';

  @override
  String terminalConnectedFrom(String callsign) {
    return '来自 $callsign 的连接';
  }

  @override
  String get terminalSend => '发送';

  @override
  String terminalConnectedTo(String callsign) {
    return '已连接到 $callsign';
  }

  @override
  String terminalConnectingTo(String callsign) {
    return '正在连接到 $callsign...';
  }

  @override
  String get terminalInvalidCallsignDest => '呼号/目标无效';

  @override
  String get terminalInvalidCallsign => '呼号无效';

  @override
  String get terminalNotConnected => '未连接';

  @override
  String get terminalBusy => '终端已在使用中';

  @override
  String get terminalXaraRequiresAudio => '请启用电台音频以使用 XARA。XARA 不支持网页版或 iOS。';

  @override
  String get terminalXaraNoAnswer => 'XARA 连接失败或超时。';

  @override
  String get terminalXaraLockTimeout => '无法锁定电台并将其调谐到终端信道。';

  @override
  String get terminalXaraDisconnectTimeout => 'XARA 断开连接超时；链路已中止。';

  @override
  String get terminalXaraPathInvalid => '请输入最多两个有效的数字中继呼号，以逗号分隔。';

  @override
  String terminalError(String error) {
    return '错误：$error';
  }

  @override
  String get terminalBrotli => '收到 Brotli 压缩数据包（不支持）';

  @override
  String get terminalSendFile => '发送文件...';

  @override
  String get terminalSaveFileTitle => '保存接收的文件';

  @override
  String get terminalCancelTransfer => '取消传输';

  @override
  String get terminalTransferInProgress => '文件传输已在进行中';

  @override
  String terminalSendingFile(String filename) {
    return '正在发送 $filename...';
  }

  @override
  String terminalReceivingFile(String filename) {
    return '正在接收 $filename...';
  }

  @override
  String terminalFileSent(String filename) {
    return '文件已发送：$filename';
  }

  @override
  String terminalFileReceived(String filename, int bytes) {
    return '文件已接收：$filename（$bytes 字节）';
  }

  @override
  String terminalFileTransferError(String message) {
    return '文件传输错误：$message';
  }

  @override
  String get audioSectionDevices => '设备';

  @override
  String get audioRefreshDevices => '刷新设备列表';

  @override
  String get audioOutput => '输出';

  @override
  String get audioInput => '输入';

  @override
  String get audioVolume => '音量';

  @override
  String get audioSquelch => '静噪';

  @override
  String get audioSectionComputer => '应用程序';

  @override
  String get audioApplication => '音量';

  @override
  String get audioMaster => '主音量';

  @override
  String get audioMicGain => '麦克风增益';

  @override
  String get audioMicNotAvailable => '此平台上麦克风捕获不可用。';

  @override
  String get audioMicNotSupported => '此处不支持麦克风捕获。';

  @override
  String get audioSpectRadio => '电台频谱图';

  @override
  String get audioSpectMic => '麦克风频谱图';

  @override
  String get audioSpectNone => '频谱图';

  @override
  String get audioSpectMenuNone => '无频谱图';

  @override
  String audioSignalQuality(String protocol) {
    return '$protocol 接收质量';
  }

  @override
  String audioSignalAnalysis(String protocol) {
    return '$protocol 信号分析';
  }

  @override
  String get audioDefault => '默认';

  @override
  String get audioMute => '静音';

  @override
  String get audioUnmute => '取消静音';

  @override
  String get audioEnable => '启用';

  @override
  String get audioDisable => '禁用';

  @override
  String get audioNa => '不适用';

  @override
  String get bbsCustomize => '自定义...';

  @override
  String get bbsCustomizeTitle => '自定义 BBS';

  @override
  String get bbsCustomizeGeneral => '常规';

  @override
  String get bbsCustomizeGames => '游戏';

  @override
  String get bbsCustomizeAprs => 'APRS';

  @override
  String get bbsWelcomeMessage => '欢迎消息';

  @override
  String get bbsWelcomeMessageHelp => '显示在 BBS 主菜单顶部。';

  @override
  String get bbsAnnouncement => '公告';

  @override
  String get bbsAnnouncementEnable => '启用公告';

  @override
  String get bbsAnnouncementText => '公告内容';

  @override
  String get bbsAnnouncementHelp => '在 BBS 菜单中添加 [N]ews 选项以显示此文本。电台连接时会收到提示。';

  @override
  String get bbsCallsignLookup => '呼号查询';

  @override
  String get bbsCallsignLookupEnable => '启用呼号查询';

  @override
  String get bbsCallsignLookupHelp => '安装数据库后，电台可以使用 C <呼号> 在离线呼号数据库中查询执照信息。';

  @override
  String get bbsUploads => '上传';

  @override
  String get bbsMaxUploadSize => '最大上传大小（KB）';

  @override
  String bbsMaxUploadSizeInvalid(int max) {
    return '请输入 1 到 $max KB 之间的大小';
  }

  @override
  String get bbsUploadsHelp => '电台通过 AX.25 连接上的 YAPP 或网页 BBS 上传文件。';

  @override
  String get bbsDownloads => '下载';

  @override
  String get bbsDownloadsHelp => 'BBS 文件区中的每个文件都可供下载。添加或删除文件以选择提供的内容。';

  @override
  String get bbsManageFiles => '管理文件...';

  @override
  String get bbsGamesEnable => '启用游戏';

  @override
  String get bbsGamesHelp => '电台使用 G 列出游戏，使用 G <编号> 开始游戏，使用 QUIT 退出。';

  @override
  String get bbsGameGuess => '猜数字';

  @override
  String get bbsGameHangman => '猜单词';

  @override
  String get bbsGameMorse => '摩尔斯电码测验';

  @override
  String get bbsGameTtt => '井字棋';

  @override
  String get bbsAprsMessagesEnable => '启用 APRS 消息';

  @override
  String get bbsAprsMessagesHelp => '电台可以使用 A 列出收到的 APRS 消息，使用 AM 列出发给自己的消息。';

  @override
  String get bbsAprsLookupEnable => '启用 APRS 电台查询';

  @override
  String get bbsAprsLookupHelp => '电台可以使用 AP <呼号> 查看从 APRS 电台最后收到的位置、注释和天气。';

  @override
  String get bbsAprsHeardEnable => '启用已收听 APRS 电台列表';

  @override
  String get bbsAprsHeardHelp => '电台可以使用 AH 列出最近收听到的 APRS 电台。';

  @override
  String get bbsCustomizeWinlink => 'Winlink';

  @override
  String get bbsWinlinkGateway => 'Winlink 网关';

  @override
  String get bbsWinlinkGatewayEnable => '作为 Winlink 网关';

  @override
  String get bbsWinlinkGatewayHelp =>
      '连接的 Winlink 电台将使用其自己的呼号通过互联网中继到 Winlink CMS。关闭时或无法连接 CMS 时，将与本站的本地邮箱交换邮件。';

  @override
  String get bbsCustomizeAccess => '访问';

  @override
  String get bbsAccessMode => '电台访问';

  @override
  String get bbsAccessOpen => '向所有电台开放，拒绝列表中的除外';

  @override
  String get bbsAccessAllowListOnly => '仅允许列表中的电台';

  @override
  String get bbsAccessHelp =>
      '不带 SSID 的呼号 (N0CALL) 匹配其所有 SSID；带 SSID (N0CALL-7) 仅匹配该 SSID。适用于无线电和网页 BBS 连接。网页呼号未经验证。';

  @override
  String get bbsAllowList => '允许列表';

  @override
  String get bbsDenyList => '拒绝列表';

  @override
  String get bbsAccessCallsign => '呼号';

  @override
  String get bbsAccessAdd => '添加';

  @override
  String get bbsAccessRemove => '移除';

  @override
  String get bbsAccessEmpty => '没有电台';

  @override
  String get bbsAccessInvalidCallsign => '请输入有效的呼号';

  @override
  String get bbsHeaderActive => 'BBS - 活动';

  @override
  String get bbsActivate => '激活';

  @override
  String get bbsDeactivate => '停用';

  @override
  String get bbsViewTraffic => '查看流量';

  @override
  String get bbsClearTraffic => '清除流量';

  @override
  String get bbsClearStats => '清除统计信息';

  @override
  String get bbsColCallSign => '呼号';

  @override
  String get bbsColLastSeen => '最后活动';

  @override
  String get bbsColStats => '统计信息';

  @override
  String get bbsTraffic => '流量';

  @override
  String get bbsJustNow => '刚刚';

  @override
  String get bbsFiles => '文件';

  @override
  String get bbsFilesTitle => 'BBS 文件';

  @override
  String get bbsFilesAdd => '添加文件...';

  @override
  String get bbsFilesOpenFolder => '打开文件夹';

  @override
  String get bbsFilesEmpty => '暂无文件。可在此添加文件、将文件复制到文件夹中，或让电台上传。';

  @override
  String get bbsFilesAllowUploads => '允许电台向 BBS 上传文件';

  @override
  String get bbsFilesColName => '名称';

  @override
  String get bbsFilesColSize => '大小';

  @override
  String get bbsFilesColUploader => '上传者';

  @override
  String get bbsFilesColDate => '日期';

  @override
  String get bbsFilesSysop => '系统管理员';

  @override
  String bbsFilesDeleteConfirm(String name) {
    return '删除 $name？';
  }

  @override
  String bbsFilesAddFailed(String name) {
    return '无法添加 $name。';
  }

  @override
  String get bbsAllSessions => '所有会话';

  @override
  String bbsAllSessionsCount(int count) {
    return '所有会话（$count 个活动）';
  }

  @override
  String get bbsSessionEnded => '已结束';

  @override
  String get bbsNoActiveSessions => '没有活动会话';

  @override
  String get bbsSessionPickerTooltip => '选择要跟踪的会话';

  @override
  String get bbsShowSessionTraffic => '显示会话流量';

  @override
  String bbsMinAgo(int n) {
    return '$n 分钟前';
  }

  @override
  String bbsHoursAgo(int n) {
    return '$n 小时前';
  }

  @override
  String bbsDaysAgo(int n) {
    return '$n 天前';
  }

  @override
  String get commonDelete => '删除';

  @override
  String get torrentAddFile => '添加文件';

  @override
  String get torrentShowDetails => '显示详情';

  @override
  String get torrentFileSaved => '文件已保存。';

  @override
  String get torrentFileDataUnavailable => '保存时出错：文件数据不可用';

  @override
  String get torrentUnknownError => '未知错误';

  @override
  String get torrentSaveTitle => '保存种子文件';

  @override
  String get torrentNoRadios => '未连接电台。请先连接电台。';

  @override
  String get torrentMultiRadio => '尚不支持多电台种子模式。';

  @override
  String get torrentDropSingle => '请仅拖放一个文件。';

  @override
  String get torrentDeletePrompt => '删除所选种子文件？';

  @override
  String get torrentPause => '暂停';

  @override
  String get torrentShare => '共享';

  @override
  String get torrentRequest => '请求';

  @override
  String get torrentSaveAs => '另存为...';

  @override
  String get torrentDropToShare => '拖放文件以共享';

  @override
  String get torrentNoFiles => '没有种子文件。添加或拖放文件以共享。';

  @override
  String get torrentUnknownSource => '未知';

  @override
  String get torrentColFile => '文件';

  @override
  String get torrentColMode => '模式';

  @override
  String get torrentDetailFileName => '文件名';

  @override
  String get torrentDetailSource => '来源';

  @override
  String get torrentDetailFileSize => '文件大小';

  @override
  String torrentBytes(int count) {
    return '$count 字节';
  }

  @override
  String get torrentDetailCompression => '压缩';

  @override
  String get torrentDetailBlocks => '块';

  @override
  String get torrentDetailsTitle => '种子详情';

  @override
  String get torrentSelectPrompt => '选择一个种子以查看详情';

  @override
  String get torrentModePaused => '已暂停';

  @override
  String get torrentModeSharing => '共享中';

  @override
  String get torrentModeRequesting => '请求中';

  @override
  String get torrentModeError => '错误';

  @override
  String get torrentCompUnknown => '未知';

  @override
  String get mailInbox => '收件箱';

  @override
  String get mailOutbox => '发件箱';

  @override
  String get mailDraft => '草稿';

  @override
  String get mailSent => '已发送';

  @override
  String get mailArchive => '归档';

  @override
  String get mailTrash => '回收站';

  @override
  String get mailInternet => '互联网';

  @override
  String get mailDeleteTitle => '删除邮件';

  @override
  String get mailMoveToTrashTitle => '移至回收站';

  @override
  String get mailDeletePermanent => '永久删除所选邮件？此操作无法撤消。';

  @override
  String get mailMoveToTrashPrompt => '将所选邮件移至回收站？';

  @override
  String get mailMove => '移动';

  @override
  String get mailMoveToMenu => '??';

  @override
  String mailSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已选择 $count 封邮件',
      one: '已选择 1 封邮件',
    );
    return '$_temp0';
  }

  @override
  String mailMoveToTrashPromptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '将所选的 $count 封邮件移至回收站？',
      one: '将所选邮件移至回收站？',
    );
    return '$_temp0';
  }

  @override
  String mailDeletePermanentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '永久删除所选的 $count 封邮件？此操作无法撤消。',
      one: '永久删除所选邮件？此操作无法撤消。',
    );
    return '$_temp0';
  }

  @override
  String mailMoveTo(String mailbox) {
    return '移至$mailbox';
  }

  @override
  String get mailOpen => '打开';

  @override
  String get mailReply => '回复';

  @override
  String get mailReplyAll => '全部回复';

  @override
  String get mailForward => '转发';

  @override
  String get mailShowPreview => '显示预览';

  @override
  String get mailBackup => '备份邮件...';

  @override
  String get mailRestore => '恢复邮件...';

  @override
  String get mailShowTraffic => '显示流量...';

  @override
  String mailBackupFailed(String error) {
    return '备份失败：$error';
  }

  @override
  String get mailBackupTitle => '备份邮件';

  @override
  String get mailBackupSuccess => '备份成功完成。';

  @override
  String get mailRestoreTitle => '恢复邮件';

  @override
  String get mailRestoreUnableOpen => '无法打开备份文件';

  @override
  String mailRestoreFailed(String error) {
    return '恢复失败：$error';
  }

  @override
  String get mailNew => '新建';

  @override
  String get mailNewMail => '新邮件';

  @override
  String get mailColTime => '时间';

  @override
  String get mailColTo => '收件人';

  @override
  String get mailColFrom => '发件人';

  @override
  String get mailColSubject => '主题';

  @override
  String get mailSelectPreview => '选择一封邮件以预览';

  @override
  String get commonUnknown => '未知';

  @override
  String get mapOfflineMode => '离线模式';

  @override
  String get mapOfflineMap => '离线地图';

  @override
  String get mapCacheArea => '缓存区域...';

  @override
  String get mapCenterGps => '以 GPS 为中心';

  @override
  String get mapShowTracks => '显示 APRS 轨迹';

  @override
  String get mapShowAprsRf => '显示 APRS-RF';

  @override
  String get mapShowMarkers => '显示标记';

  @override
  String get mapShowAirplanes => '显示飞机';

  @override
  String get mapLargeMarkers => '大标记';

  @override
  String get mapShowAprsSymbols => '显示 APRS 符号';

  @override
  String get mapShowWinlinkGateways => '显示 Winlink 网关';

  @override
  String get mapShowMeshCore => '显示 MeshCore 站点';

  @override
  String get meshTypeCompanion => '配套设备';

  @override
  String get meshTypeRepeater => '中继器';

  @override
  String get meshTypeRoom => '房间服务器';

  @override
  String get meshTypeSensor => '传感器';

  @override
  String get winlinkGatewayFrequencies => '频率';

  @override
  String get mapShowContactsOnly => '仅显示联系人';

  @override
  String get mapFilterAll => '全部';

  @override
  String get mapFilterLast30 => '最近 30 分钟';

  @override
  String get mapFilterLastHour => '最近一小时';

  @override
  String get mapFilterLast6 => '最近 6 小时';

  @override
  String get mapFilterLast12 => '最近 12 小时';

  @override
  String get mapFilterLast24 => '最近 24 小时';

  @override
  String get mapCacheTitle => '缓存地图区域';

  @override
  String mapCachePrompt(int count, int minZoom, int maxZoom) {
    return '下载缩放级别 $minZoom–$maxZoom 的 $count 个瓦片？\n\n这将缓存所选区域以供离线使用。';
  }

  @override
  String get mapDownloadingTitle => '正在下载瓦片';

  @override
  String mapTilesProgress(int done, int total) {
    return '$done / $total 个瓦片';
  }

  @override
  String get mapDragToSelect => '拖动以选择要缓存的区域';

  @override
  String get mapMeasureTool => '测量距离';

  @override
  String get mapStationMessage => '发送消息';

  @override
  String get mapStationCenter => '缩放到该台站';

  @override
  String get mapStationAddContact => '添加联系人';

  @override
  String get mapStationAddWinlink => '添加 Winlink';

  @override
  String get mapStationsHere => '此处的台站';

  @override
  String get mapWinlinkSyncMail => '????';

  @override
  String get mapWinlinkSyncUnavailable => '??????????????????????';

  @override
  String get mapWinlinkChooseFrequency => '?????';

  @override
  String get mapWinlinkChooseRadio => '??';

  @override
  String get aprsNoChannel => '没有带 APRS 信道的电台可用';

  @override
  String get aprsNoLoadedChannels => '没有已加载信道的电台可用';

  @override
  String get aprsDetails => '详情...';

  @override
  String get aprsShowLocation => '显示位置...';

  @override
  String get aprsSetReceiver => '设为接收方';

  @override
  String get aprsCopyMessage => '复制消息';

  @override
  String get aprsCopyCallsign => '复制呼号';

  @override
  String get callsignLookup => '查询...';

  @override
  String get aprsCopyChannel => '复制信道';

  @override
  String get aprsClearTitle => '清除 APRS 消息';

  @override
  String get aprsClearPrompt => '清除所有 APRS 消息？这还将从地图中删除所有 APRS 标记。此操作无法撤消。';

  @override
  String get aprsClearContactPrompt => '清除与此联系人的所有消息？此操作无法撤消。';

  @override
  String get aprsShowAll => '显示遥测';

  @override
  String get aprsShowAprsIs => '显示 APRS-IS';

  @override
  String get aprsMessengerMode => '信使模式';

  @override
  String get aprsAllMessages => '所有 APRS 消息';

  @override
  String get aprsAddContact => '添加联系人...';

  @override
  String get aprsNoConversations => '暂无会话';

  @override
  String get aprsSelectConversation => '选择会话';

  @override
  String get aprsSendSms => '发送 SMS 消息...';

  @override
  String get aprsWeatherReport => '天气报告...';

  @override
  String get aprsBeaconSettingsMenu => '信标设置...';

  @override
  String get aprsSoftwareBeaconMenu => '软件信标...';

  @override
  String get softwareBeaconTitle => '软件信标';

  @override
  String get softwareBeaconIntro =>
      '软件信标使用您的呼号定期在\"APRS\"频道上发送您的APRS位置或状态。在已配置时它通过互联网（APRS-IS）发送，并在选择了无线电设备时也通过所选设备发送。';

  @override
  String get softwareBeaconSymbol => 'APRS符号';

  @override
  String get softwareBeaconMessage => '消息';

  @override
  String get softwareBeaconMessageHint => '可选状态文本';

  @override
  String get softwareBeaconIncludeLocation => '包含我的位置';

  @override
  String get softwareBeaconRadio => '首选无线电';

  @override
  String get softwareBeaconInternetOnly => '仅互联网';

  @override
  String get softwareBeaconNoCallsign => '在使用软件信标之前，请在设置中配置您的呼号。';

  @override
  String get softwareBeaconManual => '手动';

  @override
  String aprsSoftwareBeaconActive(String interval) {
    return '软件信标处于活动状态，间隔：$interval。点击查看选项。';
  }

  @override
  String get aprsSoftwareBeaconManualMode => '软件信标处于手动模式。点击查看选项。';

  @override
  String get aprsSoftwareBeaconSendNow => '立即发送信标';

  @override
  String get aprsSoftwareBeaconSent => '信标已发送。';

  @override
  String get aprsSoftwareBeaconNotSent => '信标未发送。请设置您的呼号，并包含您的位置或消息。';

  @override
  String get aprsSoftwareBeaconNoLocation =>
      '信标未发送。尚未获取到位置。请设置位置来源（手动、设备、GPS 或电台 GPS），或添加信标消息。';

  @override
  String get softwareBeaconSmartHint => '在间隔信标之间，当您移动较远距离或改变方向时发送额外的信标。';

  @override
  String get aprsDigipeaterMenu => '数字中继器...';

  @override
  String get digipeaterTitle => 'APRS 数字中继器';

  @override
  String get digipeaterIntro =>
      '数字中继器会转发它在 APRS 频道上收到的符合条件的 APRS 数据包。启用后，所选电台将锁定到 APRS 频道。';

  @override
  String get digipeaterEnable => '启用数字中继器';

  @override
  String get digipeaterRadio => '电台';

  @override
  String get digipeaterHandleWideN => '转发 WIDEn-N 数据包';

  @override
  String get digipeaterFillIn => '仅填充 (WIDE1-1)';

  @override
  String get digipeaterSubstituteCall => '将我的呼号插入路径';

  @override
  String get digipeaterMaxHops => '最大跳数';

  @override
  String get digipeaterDedupSeconds => '去重窗口（秒）';

  @override
  String get digipeaterAliases => '自定义别名';

  @override
  String get digipeaterAliasesHint => '例如 RELAY、WIDE1-1';

  @override
  String get digipeaterAliasesInvalid => '一个或多个别名不是有效的呼号。';

  @override
  String get digipeaterNoCallsign => '使用数字中继器前，请在设置中配置您的呼号。';

  @override
  String get digipeaterNoAprsChannel => '所选电台没有 APRS 频道。请配置一个以启用数字中继器。';

  @override
  String get aprsDropShare => '拖放以共享此信道';

  @override
  String get aprsBeaconWarning => '当前信道上已启用信标广播，不建议这样做。';

  @override
  String aprsBeaconActive(String interval) {
    return '电台信标处于活动状态，间隔：$interval。';
  }

  @override
  String get aprsBeaconSettings => '信标设置';

  @override
  String aprsIntervalSeconds(int count) {
    return '$count 秒';
  }

  @override
  String get aprsIntervalMinute => '1 分钟';

  @override
  String aprsIntervalMinutes(int count) {
    return '$count 分钟';
  }

  @override
  String get aprsMissingChannel =>
      '已连接的电台上未配置“APRS”信道。请添加 APRS 信道以发送和接收 APRS 消息。';

  @override
  String aprsMissingRoute(String route) {
    return '此联系人的 APRS 路由“$route”已不存在。在您更新该联系人之前，消息将不带数字中继路径发送。';
  }

  @override
  String get aprsSetup => '设置';

  @override
  String get aprsTypeMessage => '输入消息...';

  @override
  String get commonYes => '是';

  @override
  String get commonNo => '否';

  @override
  String get commonSend => '发送';

  @override
  String commonSavedTo(String path) {
    return '已保存到 $path';
  }

  @override
  String commsFailedLoadImage(String error) {
    return '加载图像失败：$error';
  }

  @override
  String commsFailedSaveImage(String error) {
    return '保存图像失败：$error';
  }

  @override
  String commsFailedEncodeSstv(String error) {
    return '编码 SSTV 音频失败：$error';
  }

  @override
  String commsFailedLoadAudio(String error) {
    return '加载音频失败：$error';
  }

  @override
  String get commsUnsupportedWav => '不支持的 WAV 文件或文件为空。';

  @override
  String get commsSstvWebUnavailable => 'Web 上不支持 SSTV 图像录制/发送。';

  @override
  String get commsNoRadioVoice => '未连接电台以进行语音发送。';

  @override
  String get commsSelectImageTitle => '选择用于 SSTV 的图像';

  @override
  String get commsSelectWavTitle => '选择 WAV 音频文件';

  @override
  String get commsRecordingWebUnavailable => 'Web 上不支持从文件播放录音。';

  @override
  String get commsFileNoLongerExists => '文件不再存在。';

  @override
  String get commsSaveAsTitle => '另存为';

  @override
  String get commsExportCsv => '另存为CSV...';

  @override
  String get commsExportTxt => '另存为TXT...';

  @override
  String get commsSearchHistory => '??????...';

  @override
  String get commsSearchTitle => '??????';

  @override
  String get commsSearchHint => '??????????';

  @override
  String get commsSearchTypeAll => '????';

  @override
  String get commsSearchTypeSpeech => '??';

  @override
  String get commsSearchTypeMessages => '????';

  @override
  String get commsSearchTypeMorse => '???';

  @override
  String get commsSearchTypeRecordings => '??';

  @override
  String get commsSearchTypePictures => '??';

  @override
  String get commsSearchTypeOther => '??';

  @override
  String get commsSearchDirectionAll => '?????';

  @override
  String get commsSearchDirectionReceived => '??';

  @override
  String get commsSearchDirectionSent => '??';

  @override
  String get commsSearchAnyDate => '????';

  @override
  String get commsSearchClearDates => '????';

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
      other: '?? $count ???',
    );
    return '$_temp0';
  }

  @override
  String get commsSearchNoResults => '???????';

  @override
  String get commsSearchSaveResults => '????';

  @override
  String commsSearchExportLimited(int count) {
    return '??????? $count ??????';
  }

  @override
  String get commsNoMessagesToSave => '没有可保存的消息';

  @override
  String get commsTransmitDisabledAprs => '当 VFO A 设置为 APRS 信道时，发射被禁用。';

  @override
  String get commsAprsSatelliteUseAprsTab => '正在跟踪 APRS 卫星。请使用 APRS 选项卡进行发射。';

  @override
  String get commsWaitTransmission => '请等待当前发送完成。';

  @override
  String get commsConnectRadioChat => '发送聊天消息前请连接电台。';

  @override
  String get commsEnableAudioMode => '在此模式下发送前请启用音频（“启用”按钮）。';

  @override
  String get commsMicNotSupported => '此平台不支持麦克风捕获。';

  @override
  String get commsConnectRadioPtt => '使用一键通功能前请连接电台。';

  @override
  String get commsEnableAudioPtt => '使用一键通功能前请启用音频（“启用”按钮）。';

  @override
  String get commsSwitchChatShare => '切换到聊天模式以共享信道。';

  @override
  String get commsModePtt => 'PTT';

  @override
  String get commsModeChat => '聊天';

  @override
  String get commsModeSpeak => '朗读';

  @override
  String get commsModeMorse => '摩尔斯';

  @override
  String get morseBeaconMenu => '摩尔斯信标…';

  @override
  String get morseBeaconTitle => '摩尔斯信标';

  @override
  String get morseBeaconInterval => '发送间隔（分钟）';

  @override
  String get morseBeaconClear => '信道须连续空闲（秒）';

  @override
  String morseBeaconSpeed(int wpm) {
    return '速度：$wpm WPM';
  }

  @override
  String get morseBeaconListen => '试听';

  @override
  String get morseBeaconStart => '启动信标';

  @override
  String morseBeaconNext(String time) {
    return '距下次发送 $time';
  }

  @override
  String get morseBeaconWaiting => '正在等待信道空闲';

  @override
  String get morseBeaconSending => '正在发送';

  @override
  String get morseBeaconSendNow => '立即发送';

  @override
  String get morseBeaconPreviewFailed => '无法播放摩尔斯码试听。';

  @override
  String get morseBeaconUnavailable => '请在已连接且启用音频的电台上选择允许发射的 FM 信道。';

  @override
  String get morseBeaconFailed => '发送已停止或失败。请重新启动信标重试。';

  @override
  String get commsModeDtmf => 'DTMF';

  @override
  String get commsRecordAudio => '录制音频';

  @override
  String get commsSendImage => '发送图像...';

  @override
  String get commsSendAudio => '发送音频...';

  @override
  String get commsPttReleaseSettings => 'PTT 释放设置...';

  @override
  String get commsClearHistory => '清除历史记录';

  @override
  String get commsShowImage => '显示图像...';

  @override
  String get commsPlayRecording => '播放录音...';

  @override
  String get commsSaveAsMenu => '另存为...';

  @override
  String get commsShowLocation => '显示位置';

  @override
  String get commsClearHistoryPrompt => '确定要清除语音历史记录吗？';

  @override
  String get commsAudioMuted => '音频已静音。';

  @override
  String get commsUnmute => '取消静音';

  @override
  String get commsDeemphasisWarning => 'VFO A 通道的去加重已开启，会降低数据传输质量。';

  @override
  String get commsAudioRelay => '音频中继';

  @override
  String get commsAudioRelayWarning =>
      '开启音频中继后，将录制接收到的语音，并在接收停止后立即发送缓存的录音，以实现回声中继功能。一般用于高点转发或两地无法直接连通时的第三方转发。如果在一般中继站开启，会造成通信混乱。';

  @override
  String get commsAudioRelayEnable => '启用';

  @override
  String get commsAudioRelayEnabledBanner => '音频中继已启用。电台会重新发射接收到的所有内容。';

  @override
  String get commsAudioRelayDisable => '禁用';

  @override
  String get commsPttTransmitting => '正在发送';

  @override
  String get commsPttHold => 'PTT - 按住以发送';

  @override
  String get commsDtmfHint => '输入 DTMF 数字（0-9、*、#）...';

  @override
  String get commsChannelInfo => '频道信息';

  @override
  String get commsAllStarNodeTitle => 'AllStarLink 节点';

  @override
  String get commsAllStarNodeStart => '启动节点';

  @override
  String get commsAllStarNodeNotConfigured =>
      '在托管节点之前，请在 设置 → AllStarLink 中设置您的 AllStarLink 节点号和密码。';

  @override
  String commsAllStarNodeControlOpNotice(String node) {
    return '托管 AllStarLink 节点 $node？此无线电将把所有网络音频中继到射频 (RF)。您是控制操作员，需对所有发射负责。';
  }

  @override
  String commsAllStarNodeHosting(int count) {
    return '正在托管 AllStarLink 节点（已连接 $count 个）';
  }

  @override
  String get mailComposeNewTitle => '新消息';

  @override
  String get mailComposeEditTitle => '编辑消息';

  @override
  String get mailDiscardChanges => '放弃对此消息的更改？';

  @override
  String get mailDiscardMessage => '放弃此消息？';

  @override
  String get mailDiscard => '放弃';

  @override
  String get mailAddCc => '添加抄送';

  @override
  String get mailCc => '抄送';

  @override
  String get mailRemoveCc => '移除抄送';

  @override
  String get mailAddContact => '从联系人添加';

  @override
  String get mailContactsTitle => '联系人';

  @override
  String get mailNoContacts => '未找到联系人';

  @override
  String get mailAddToContacts => '添加到联系人';

  @override
  String get mailMessageLabel => '消息';

  @override
  String get mailSaveDraft => '保存草稿';

  @override
  String get mailAttachmentsLabel => '附件';

  @override
  String get mailAddAttachment => '添加附件';

  @override
  String get mailRemoveAttachment => '移除附件';

  @override
  String get mailSaveAttachment => '保存附件';

  @override
  String get mailAttachmentDropHint => '将文件拖放到此处以添加附件';

  @override
  String mailAttachmentReadFailed(String name) {
    return '无法读取文件：$name';
  }

  @override
  String mailAttachmentSaved(String name) {
    return '已保存“$name”';
  }

  @override
  String mailAttachmentLargeWarning(String size) {
    return '较大的附件（$size）通过无线电发送可能需要很长时间。';
  }

  @override
  String get smsTitle => 'APRS SMS';

  @override
  String get smsPhoneNumber => '电话号码';

  @override
  String get smsAliasLabel => '别名';

  @override
  String get smsOperation => '操作';

  @override
  String get smsOpSendPhone => '向电话号码发送消息';

  @override
  String get smsOpSendAlias => '向别名发送消息';

  @override
  String get smsOpCreateAlias => '创建别名';

  @override
  String get smsOpRemoveAlias => '删除别名';

  @override
  String get smsOpCheckMissed => '检查未收到的消息';

  @override
  String get smsOpDeleteMissed => '删除未收到的消息';

  @override
  String get smsHelpSendPhone =>
      '输入目标电话号码和您的消息。号码在美国、加拿大和波多黎各为 10 位，在澳大利亚为 11 位，在英国为 12 位，且不要加前导 1。';

  @override
  String get smsHelpSendAlias => '输入您之前创建的别名和您的消息。';

  @override
  String get smsHelpCreateAlias =>
      '为电话号码创建一个简短的别名，这样就不必每次都输入号码。使用不带前导 1 的 10 位号码（英国：12 位）。';

  @override
  String get smsHelpRemoveAlias => '删除您之前创建的别名。电话号码必须与创建时使用的号码一致。';

  @override
  String get smsHelpCheckMissed => '请求网关重新发送您可能未收到的消息。无需其他输入。';

  @override
  String get smsHelpDeleteMissed => '删除为您的呼号排队的所有未收到的消息，包括所有 SSID。此操作无法撤消。';

  @override
  String get smsIntro =>
      '您可以向美国、波多黎各、加拿大、澳大利亚和英国的电话发送 SMS 消息，前提是该号码已接受该服务。您可以在此注册：';

  @override
  String get locationTitle => '位置';

  @override
  String get beaconIntro => '修改电台广播其自身信息的方式，包括位置、电压和自定义消息。附近的其他台站将能够看到此信息。';

  @override
  String beaconRadio(String name) {
    return '电台：$name';
  }

  @override
  String get beaconSection => '信标';

  @override
  String get beaconPacketFormat => '数据包格式';

  @override
  String get beaconInterval => '信标间隔';

  @override
  String get beaconAprsCallsign => 'APRS 呼号';

  @override
  String get beaconCallsignHint => '呼号 - 台站 ID';

  @override
  String get beaconCallsignInvalid => '输入有效的呼号和台站 ID（例如 W1AW-5）';

  @override
  String get beaconAprsMessage => 'APRS 消息';

  @override
  String get beaconAprsPath => 'APRS 路由';

  @override
  String get beaconAprsPathInvalid => '输入一个或两个有效的台站，用逗号分隔（例如 WIDE1-1,WIDE2-1）';

  @override
  String get beaconShareLocation => '共享位置';

  @override
  String get beaconSendVoltage => '发送电压';

  @override
  String get beaconAllowPositionCheck => '允许位置检查';

  @override
  String get beaconSmartBeacon => '智能信标';

  @override
  String get beaconChannelCurrent => '当前（不推荐）';

  @override
  String beaconEverySeconds(int n) {
    return '每 $n 秒';
  }

  @override
  String beaconEveryMinutes(int n) {
    return '每 $n 分钟';
  }

  @override
  String get xaraSettingsTitle => 'XARA 设置';

  @override
  String get xaraSettingsKeyUp => '发射前静音时长 (ms)';

  @override
  String get xaraSettingsKeyUpHelp => '每次突发传输前的静音，让电台有时间开始发射，并让远端台站的静噪打开。';

  @override
  String get xaraSettingsLatency => '发射延迟 (ms)';

  @override
  String get xaraSettingsLatencyHelp =>
      '从将音频交给电台到远端台站听到音频的延迟。不要包含发射前的静音时长；XARA 会自动将其加上。延迟过短可能导致错过回复。';

  @override
  String xaraSettingsDefaultMs(int value) {
    return '默认值：$value ms。范围：0-5000 ms。';
  }

  @override
  String get xaraSettingsTimingInvalid => '请输入 0 到 5000 之间的整数。';

  @override
  String get xaraSettingsLinkWarning =>
      '这些设置适用于所有 XARA 电台。保存更改后的时间参数会断开所有活动的 XARA 链路。';

  @override
  String get xaraSettingsRestoreDefaults => '恢复默认值';

  @override
  String get xaraSettingsSave => '保存';

  @override
  String get data2gSettingsTitle => 'Data2G FM 设置';

  @override
  String get data2gSettingsLatencyHelp =>
      '从将音频交给电台到远端台站听到音频的延迟。不要包含发射前的静音时长；Data2G 会自动将其加上。延迟过短可能导致错过回复。';

  @override
  String get data2gSettingsApplyNote =>
      '这些设置适用于所有 Data2G FM 电台，并立即生效，不会中断活动链路。';

  @override
  String get assConnectTerminal => '连接到终端台站';

  @override
  String get assConnectBbs => '连接到 BBS 台站';

  @override
  String get assConnectWinlink => '连接到 Winlink 网关';

  @override
  String get assConnectStation => '连接到台站';

  @override
  String get assNew => '新建…';

  @override
  String get attSelectFile => '选择要共享的文件';

  @override
  String get attCompressing => '正在压缩...';

  @override
  String get attTitle => '添加种子文件';

  @override
  String get attSelect => '选择...';

  @override
  String get attDescriptionOptional => '描述（可选）';

  @override
  String get stationTitleVoice => '语音台站';

  @override
  String get stationTitleAprs => 'APRS 台站';

  @override
  String get stationTitleTerminal => '终端台站';

  @override
  String get stationTitleWinlink => 'Winlink 网关';

  @override
  String get stationTitleGeneric => '台站';

  @override
  String get stationTitleSms => '短信 / 电话联系人';

  @override
  String get stationTitleEmail => '电子邮件联系人';

  @override
  String get stationPhoneNumber => '电话号码';

  @override
  String get stationEmail => '电子邮件地址';

  @override
  String get stationInvalidEmail => '电子邮件地址无效';

  @override
  String get contactAvatarCustomize => '自定义头像';

  @override
  String get contactAvatarChooseLogo => '选择图标...';

  @override
  String get contactAvatarChooseImage => '选择图片...';

  @override
  String get contactAvatarPaste => '粘贴';

  @override
  String get contactAvatarReset => '重置为默认';

  @override
  String get contactAvatarCropTitle => '裁剪图片';

  @override
  String get contactAvatarImageError => '无法加载图片';

  @override
  String get stationTypeOptionVoice => '语音 / 通用台站';

  @override
  String get stationTypeLabel => '台站类型';

  @override
  String get stationAprsRoute => 'APRS 路由';

  @override
  String get stationUseAuth => '使用消息认证';

  @override
  String get stationAuthPassword => '认证密码';

  @override
  String get stationPasswordRequired => '需要密码';

  @override
  String get stationTerminalProtocol => '终端协议';

  @override
  String get stationAx25Destination => 'AX.25 目标（例如 CALL-1）';

  @override
  String get stationAx25Invalid => 'AX.25 地址无效';

  @override
  String get stationAx25Path => '数字中继器路径（例如 RELAY-1,WIDE1-1）';

  @override
  String get stationAx25PathInvalid => '数字中继器路径无效（最多 8 跳）';

  @override
  String get stationModem => '调制解调器';

  @override
  String get apdTitle => 'APRS 数据包详情';

  @override
  String get apdCopyAll => '全部复制';

  @override
  String get apdCopyValue => '复制值';

  @override
  String get apdValueCopied => '值已复制';

  @override
  String get apdAllValuesCopied => '所有值已复制';

  @override
  String get apdNoDetails => '没有可用的详情。';

  @override
  String get apdShowLocation => '显示位置...';

  @override
  String get acfgTitle => '配置 APRS 信道';

  @override
  String get acfgIntro => 'APRS 频率因世界地区而异。使用此网站查找合适的频率以配置 APRS 信道。';

  @override
  String get acfgConfiguration => 'APRS 配置';

  @override
  String get acfgFrequency => '频率';

  @override
  String get acfgFrequencyHint => '北美 144.39\n欧洲 144.80';

  @override
  String get acfgChannelOverwritten => '所选信道将被覆盖';

  @override
  String get sstvSendTitle => '发送 SSTV 图像';

  @override
  String sstvSendTitleNamed(String name) {
    return '发送 SSTV 图像 - $name';
  }

  @override
  String get sstvMode => '模式：';

  @override
  String get sstvDragCrop => '拖动照片以调整裁剪范围。';

  @override
  String get sstvDragText => '点按文字可选中，拖动可移动。';

  @override
  String get sstvAddText => '添加文字';

  @override
  String get sstvOverlayText => '叠加文字';

  @override
  String get sstvFont => '字体';

  @override
  String get sstvFontSans => '无衬线';

  @override
  String get sstvFontSerif => '衬线';

  @override
  String get sstvFontMono => '等宽';

  @override
  String get sstvFontSize => '字号';

  @override
  String get sstvTextColor => '文字颜色';

  @override
  String get sstvBackgroundColor => '背景颜色';

  @override
  String get sstvBackgroundOpacity => '背景不透明度';

  @override
  String get sstvRenderFailed => '无法准备图像。请重试。';

  @override
  String sstvTransmitTime(String time) {
    return '发送时间：~$time';
  }

  @override
  String get msgdTitle => '消息详情';

  @override
  String get msgdFieldType => '类型';

  @override
  String get msgdFieldDirection => '方向';

  @override
  String get msgdFieldTime => '时间';

  @override
  String get msgdFieldSource => '来源';

  @override
  String get msgdFieldReceiver => '接收方';

  @override
  String get msgdFieldDuration => '时长';

  @override
  String get msgdFieldLatitude => '纬度';

  @override
  String get msgdFieldLongitude => '经度';

  @override
  String get msgdFieldMessage => '消息';

  @override
  String get msgdFieldFile => '文件';

  @override
  String get msgdDirReceived => '已接收';

  @override
  String get msgdDirSent => '已发送';

  @override
  String get msgdTypeVoice => '语音';

  @override
  String get msgdTypeVoiceClip => '语音片段';

  @override
  String get msgdTypeRecording => '录音';

  @override
  String get msgdTypeSstvPicture => 'SSTV 图像';

  @override
  String get msgdTypeIdentification => '识别';

  @override
  String get msgdTypeChatMessage => '聊天消息';

  @override
  String get msgdTypeAx25Packet => 'AX.25 数据包';

  @override
  String get rpbFailedToLoad => '加载录音失败。';

  @override
  String get ivwFailedToLoad => '加载图像失败。';

  @override
  String get rawTitle => '原始电台命令';

  @override
  String get rawCommand => '命令';

  @override
  String get rawHexPayload => 'HEX 负载（可选）';

  @override
  String get rawResponse => '响应';

  @override
  String get identTitle => 'PTT 释放设置';

  @override
  String get identDescription => '如果启用，每当您在发送所在的信道上释放 PTT 时，都会发送您的呼号和/或位置信息。';

  @override
  String get identCallsignHint => '输入呼号 - 台站 ID';

  @override
  String get identCallsignDisplayNote => '此处输入的呼号将显示在电台的屏幕上。';

  @override
  String get identSendCallsign => '发送呼号';

  @override
  String get identSendPosition => '发送位置';

  @override
  String get commonOn => '开启';

  @override
  String get commonOff => '关闭';

  @override
  String get commonNone => '无';

  @override
  String chChannelNumber(int n) {
    return '信道 $n';
  }

  @override
  String chChShort(int n) {
    return '信道 $n';
  }

  @override
  String get chMoreSettings => '更多设置';

  @override
  String get chMore => '更多';

  @override
  String get chChannelNameHint => '信道名称';

  @override
  String get chFrequencyMhz => '频率 (MHz)';

  @override
  String get chReceiveMhz => '接收 (MHz)';

  @override
  String get chTransmitMhz => '发射 (MHz)';

  @override
  String get chMode => '模式';

  @override
  String get chPower => '功率';

  @override
  String get chBandwidth => '带宽';

  @override
  String get chReceiveTone => '接收音（CTCSS / DCS）';

  @override
  String get chTransmitTone => '发射音（CTCSS / DCS）';

  @override
  String get chDisableTransmit => '禁用发射';

  @override
  String get chMute => '静音';

  @override
  String get chScan => '扫描';

  @override
  String get chTalkAround => '直通模式';

  @override
  String get chDeemphasis => '去加重';

  @override
  String get chPowerHigh => '高';

  @override
  String get chPowerMedium => '中';

  @override
  String get chPowerLow => '低';

  @override
  String get chBandwidthWide => '25 KHz 宽';

  @override
  String get chBandwidthNarrow => '12.5 KHz 窄';

  @override
  String get channelImportFetching => '正在从网页获取频道…';

  @override
  String get channelImportUnsupportedSite => '此网站不支持频道导入。';

  @override
  String get channelImportFetchFailed => '无法下载该网页。';

  @override
  String get channelImportParseFailed => '在该页面上找不到频道详细信息。';

  @override
  String get chClearTitle => '清除信道';

  @override
  String chClearConfirm(int n) {
    return '清除信道 $n？\n\n这将删除电台上此位置的频率、名称和设置。';
  }

  @override
  String get cdRxFrequency => 'RX 频率';

  @override
  String get cdTxFrequency => 'TX 频率';

  @override
  String get cdRxModulation => 'RX 调制';

  @override
  String get cdTxModulation => 'TX 调制';

  @override
  String get cdRxTone => 'RX 音';

  @override
  String get cdTxTone => 'TX 音';

  @override
  String get cdTxDisabled => '发射已禁用';

  @override
  String get cdTalkAround => '直通模式';

  @override
  String get cdEmpty => '（空）';

  @override
  String get cdBandwidthWide => '25 kHz（宽）';

  @override
  String get cdBandwidthNarrow => '12.5 kHz（窄）';

  @override
  String get gpsDetailsTitle => 'GPS 详情';

  @override
  String get gpsDisabled => 'GPS 已禁用';

  @override
  String get gpsLock => 'GPS 锁定';

  @override
  String get gpsNoLock => '无 GPS 锁定';

  @override
  String get mdbgTitle => 'Winlink 流量';

  @override
  String get mdbgNoTraffic => '暂无流量。';

  @override
  String get fwTitle => '电台固件更新';

  @override
  String get fwPendingUpdatePrompt =>
      '此电台已有另一个固件映像等待更新。是否放弃该更新并传输所选映像？更新期间请保持电台开机，并关闭附近手机的蓝牙。';

  @override
  String get fwPendingKeep => '保留待完成的更新';

  @override
  String get fwPendingReplace => '放弃并替换';

  @override
  String get fwPendingPreserved => '已保留待完成的固件更新。未传输替换映像。';

  @override
  String get fwStatusInitial => '在线检查固件更新，或从磁盘加载固件文件。';

  @override
  String get fwErrNotConnected => '电台未连接。';

  @override
  String get fwErrNoDeviceInfo => '电台设备信息尚不可用。';

  @override
  String get fwStatusChecking => '正在检查固件更新…';

  @override
  String get fwErrNoServerInfo => '厂商服务器未返回固件信息。';

  @override
  String fwUpdateAvailable(String version) {
    return '有可用的固件更新 $version。请查看下方的发行说明，然后下载以更新。';
  }

  @override
  String fwErrCheckFailed(String error) {
    return '检查更新失败：$error';
  }

  @override
  String get fwPickTitle => '选择固件文件';

  @override
  String fwLoaded(String name, String size, String md5) {
    return '已加载 $name：$size（MD5 $md5…）。';
  }

  @override
  String fwErrLoadFailed(String error) {
    return '无法加载固件文件：$error';
  }

  @override
  String get fwSaveTitle => '保存固件文件';

  @override
  String fwSavedTo(String path) {
    return '固件已保存到 $path';
  }

  @override
  String fwErrSaveFailed(String error) {
    return '无法保存固件文件：$error';
  }

  @override
  String get fwStatusDownloading => '正在下载并组装固件…';

  @override
  String get fwProgressStarting => '正在启动…';

  @override
  String fwReady(String size, String md5) {
    return '固件就绪：$size（MD5 $md5…）。';
  }

  @override
  String fwErrDownloadFailed(String error) {
    return '下载失败：$error';
  }

  @override
  String get fwStatusWriting => '正在将固件写入电台。请勿关机。';

  @override
  String get fwProgressTransferring => '正在传输…';

  @override
  String fwErrTransferFailed(String error) {
    return '固件传输失败：$error';
  }

  @override
  String get fwStatusRebooting => '电台正在重启。正在重新连接…';

  @override
  String get fwProgressWaitingRestart => '正在等待电台重启…';

  @override
  String fwErrReconnectFailed(String error) {
    return '重启后重新连接失败：$error';
  }

  @override
  String get fwErrReconnectNull => '电台重启后无法重新连接。固件已传输但未确认。请手动重新连接并重试。';

  @override
  String get fwStatusFinalising => '正在完成更新…';

  @override
  String get fwProgressConfirming => '正在确认…';

  @override
  String fwErrConfirmFailed(String error) {
    return '确认更新失败：$error';
  }

  @override
  String get fwStatusComplete => '固件更新完成！电台现在运行新固件。';

  @override
  String get fwProgressDownloadPatch => '正在下载补丁';

  @override
  String get fwProgressDownloadBase => '正在下载基础镜像';

  @override
  String get fwProgressAssemble => '正在组装固件';

  @override
  String fwProgressBytes(String label, String done, String total) {
    return '$label（$done / $total）';
  }

  @override
  String fwProgressTransferringBytes(String done, String total) {
    return '正在传输（$done / $total）';
  }

  @override
  String fwCurrentFirmware(String version) {
    return '当前固件：$version';
  }

  @override
  String get fwErrGeneric => '发生了错误。';

  @override
  String get fwIdleDisclosure =>
      '在线检查会联系电台厂商的服务器（rpc.benshikj.com），并且仅发送您电台的产品标识符。在您点击“检查更新”之前，不会发送任何内容。';

  @override
  String get fwWhatsNew => '新增内容';

  @override
  String get fwConfirmWarning =>
      '警告：在整个过程中请保持电台开机、充电并处于蓝牙范围内。电台将在中途重启。中断更新可能需要手动恢复。';

  @override
  String get fwFromFile => '从文件…';

  @override
  String get fwCheckForUpdate => '检查更新';

  @override
  String get fwDownload => '下载';

  @override
  String get fwSave => '保存…';

  @override
  String get fwFlashNow => '立即刷写';

  @override
  String get fwRetry => '重试';

  @override
  String get wxTitle => '请求天气报告';

  @override
  String get wxIntro => '通过 APRS 请求天气报告。';

  @override
  String get wxLocation => '位置';

  @override
  String get wxLocationHelper => '美国城市/州或美国邮编，或坐标 41.123/-121.334';

  @override
  String get wxTime => '时间';

  @override
  String get wxReport => '报告';

  @override
  String get wxToday => '今天';

  @override
  String get wxTonight => '今晚';

  @override
  String get wxTomorrow => '明天';

  @override
  String get wxTomorrowNight => '明晚';

  @override
  String get wxMonday => '星期一';

  @override
  String get wxMondayNight => '星期一晚上';

  @override
  String get wxTuesday => '星期二';

  @override
  String get wxTuesdayNight => '星期二晚上';

  @override
  String get wxWednesday => '星期三';

  @override
  String get wxWednesdayNight => '星期三晚上';

  @override
  String get wxThursday => '星期四';

  @override
  String get wxThursdayNight => '星期四晚上';

  @override
  String get wxFriday => '星期五';

  @override
  String get wxFridayNight => '星期五晚上';

  @override
  String get wxSaturday => '星期六';

  @override
  String get wxSaturdayNight => '星期六晚上';

  @override
  String get wxSunday => '星期日';

  @override
  String get wxSundayNight => '星期日晚上';

  @override
  String get wxReportBrief => '简要，短期预报，仅限美国';

  @override
  String get wxReportFull => '完整，更详细的预报，仅限美国';

  @override
  String get wxReportCurrent => '当前，最近的 NWS 站，仅限美国';

  @override
  String get wxReportMetar => 'METAR，ICAO 站 METAR 格式';

  @override
  String get wxReportCwop => 'CWOP，最近的 CWOP 站';

  @override
  String get cslViewCallsign => '查询呼号...';

  @override
  String get cslAddContact => '添加为联系人';

  @override
  String get cslTitle => '呼号查询';

  @override
  String cslLookingUp(String callsign) {
    return '正在查询 $callsign...';
  }

  @override
  String cslNotFound(String callsign) {
    return '未找到 $callsign 的记录。';
  }

  @override
  String get cslNoDatabase => '未安装呼号数据库。请在设置中下载以启用离线查询。';

  @override
  String get cslUnsupported => '此平台不支持离线呼号查询。';

  @override
  String get cslFieldCallsign => '呼号';

  @override
  String get cslFieldName => '姓名';

  @override
  String get cslFieldClass => '执照等级';

  @override
  String get cslFieldStatus => '状态';

  @override
  String get cslFieldLocation => '位置';

  @override
  String get cslFieldExpires => '到期';

  @override
  String get cslFieldCountry => '国家';

  @override
  String get cslFieldContinent => '大洲';

  @override
  String get cslFieldQualifications => '资格';

  @override
  String get cslUsDetails => '美国执照详情';

  @override
  String get cslCaDetails => '加拿大执照详情';

  @override
  String get cslSourceUs => '美国 (FCC)';

  @override
  String get cslSourceCanada => '加拿大 (ISED)';

  @override
  String get cslSectionTitle => '呼号数据库';

  @override
  String get cslButtonDatabases => '数据库';

  @override
  String get cslButtonLookup => '查询';

  @override
  String get cslSectionIntro => '使用 FCC 执照数据库的数据离线查询美国业余无线电呼号。';

  @override
  String get cslNotInstalled => '未安装';

  @override
  String cslInstalledInfo(String version) {
    return '$version';
  }

  @override
  String get cslDownload => '下载';

  @override
  String get cslUpdate => '检查更新';

  @override
  String get cslDelete => '删除';

  @override
  String cslDownloading(String percent) {
    return '正在下载 $percent%';
  }

  @override
  String get cslInstalling => '正在安装...';

  @override
  String get cslUpToDate => '呼号数据库已是最新。';

  @override
  String get cslUpToDateButton => '已是最新';

  @override
  String cslDownloadFailed(String error) {
    return '下载失败：$error';
  }

  @override
  String get cslDeleteTitle => '删除呼号数据库';

  @override
  String get cslDeleteMessage => '删除已下载的呼号数据库？您可以稍后重新下载。';

  @override
  String get cslAutoUpdateWifi => '通过 Wi-Fi 自动更新';

  @override
  String get cslAutoUpdateWifiSubtitle =>
      '自动保持已安装的数据库为最新，仅通过 Wi-Fi 或有线连接进行，以避免产生移动数据费用。';

  @override
  String get settingsWinlinkGatewayDbTitle => '离线网关目录';

  @override
  String get settingsWinlinkGatewayDbInfo =>
      '下载 Winlink 分组和 XARA-FM 网关的小型离线列表，以便在地图上查找附近的台站及其频率。';

  @override
  String settingsWinlinkGatewayDbInstalled(String version, int count) {
    return '已安装：$version（$count 个网关）';
  }

  @override
  String get settingsWinlinkGatewayDbNotInstalled => '未安装';

  @override
  String get settingsWinlinkGatewayDbDownload => '下载';

  @override
  String get settingsWinlinkGatewayDbUpdated => '网关目录已更新。';

  @override
  String get settingsWinlinkGatewayDbUpToDate => '已是最新。';

  @override
  String settingsWinlinkGatewayDbFailed(String error) {
    return '下载失败：$error';
  }

  @override
  String get settingsWinlinkGatewayDbAuto => '自动保持更新';

  @override
  String get settingsWinlinkGatewayDbAutoSubtitle => '通过 Wi-Fi 或有线连接在后台刷新。';

  @override
  String radioTransmitStalled(int seconds) {
    return '数据包在 $seconds 秒后仍未发送。信道可能正忙。静噪设置过低（例如 0）时经常出现这种情况，因为电台始终检测不到空闲信道。请尝试提高静噪级别。';
  }

  @override
  String get tabMessaging => '消息';

  @override
  String get meshAllMessages => '所有 MeshCore 消息';

  @override
  String get meshConnectionMenu => 'MeshCore 连接...';

  @override
  String get meshConnectionTitle => 'MeshCore 连接';

  @override
  String get meshUser => 'MeshCore 用户';

  @override
  String get meshGroup => '群组';

  @override
  String get meshAddGroupTitle => '添加 MeshCore 群组';

  @override
  String get meshName => '名称';

  @override
  String get meshPublicKey => '公钥';

  @override
  String get meshPublicKeyHint => '64 位十六进制数字';

  @override
  String get meshKnownUsers => 'MeshCore 电台已知的用户';

  @override
  String get meshInvalidPublicKey => '请输入 64 位十六进制公钥。';

  @override
  String get meshInvalidName => '请输入名称。';

  @override
  String get meshGroupType => '群组类型';

  @override
  String get meshGroupPublic => '公开';

  @override
  String get meshGroupHashtag => '话题标签';

  @override
  String get meshGroupPrivate => '私有';

  @override
  String get meshGroupPublicHelp => '众所周知的公共频道，任何人都可以读取。';

  @override
  String get meshGroupHashtagHelp => '空中传输时已加密，但任何知道或猜到名称的人都可以读取。';

  @override
  String get meshGroupPrivateHelp => '只有拥有密钥的人才能读取。请私下分享密钥。';

  @override
  String get meshDefaultFloodScope => '设备默认泛洪范围';

  @override
  String get meshDefaultFloodScopeHelp => '设置电台用于广播和泛洪直连消息的默认泛洪区域。留空则不限制范围。';

  @override
  String get meshRegionNameHint => '区域名称，例如 #pt-lisboa';

  @override
  String get meshRegionScope => '泛洪范围';

  @override
  String get meshScopeDefault => '使用设备默认范围';

  @override
  String get meshScopeRegion => '区域';

  @override
  String get meshScopeUnscoped => '不限制范围';

  @override
  String get meshRegionScopeHelp => '带范围的消息只会送达识别该区域的中继器和接收者。请使用与其他参与者相同的区域名称。';

  @override
  String get meshScopeNameRequired => '请输入区域名称。';

  @override
  String get meshSecret => '密钥';

  @override
  String get meshSecretHint => '32 位十六进制数字';

  @override
  String get meshInvalidSecret => '请输入 32 位十六进制密钥。';

  @override
  String get meshGenerate => '生成';

  @override
  String get meshScan => '扫描';

  @override
  String get meshScanning => '正在扫描...';

  @override
  String get meshNoDevices => '未找到 MeshCore 设备。请确认配套电台已开机，且未连接到其他手机或电脑。';

  @override
  String get meshPin => 'PIN';

  @override
  String get meshPinHint => '显示在设备屏幕上；如果设备没有屏幕，则为 123456';

  @override
  String get meshPinSystemPrompt =>
      '首次连接时，系统会要求输入 MeshCore 设备上显示的 PIN（如果设备没有屏幕，则为 123456）。';

  @override
  String get meshBluetooth => '蓝牙';

  @override
  String get meshUsb => 'USB';

  @override
  String get meshWifi => 'Wi-Fi';

  @override
  String get meshSerialPort => '串口';

  @override
  String get meshNoSerialPorts => '未找到串口。请使用 USB 数据线连接 MeshCore 设备。';

  @override
  String get meshUsbHelp => '需要 MeshCore USB 配套固件。';

  @override
  String get meshHost => '主机名或 IP 地址';

  @override
  String get meshTcpPort => '端口';

  @override
  String get meshInvalidHost => '请输入有效的主机名或 IP 地址。';

  @override
  String get meshInvalidPort => '请输入 1 到 65535 之间的端口。';

  @override
  String get meshWifiHelp => '需要 MeshCore Wi-Fi 配套固件。默认端口为 5000。';

  @override
  String get meshForgetPairing => '取消配对';

  @override
  String get meshSendAdvert => '发送广播';

  @override
  String get meshRefresh => '刷新';

  @override
  String get meshAutoConnect => '启动时自动重新连接';

  @override
  String get meshStatusDisconnected => '已断开';

  @override
  String get meshStatusPairing => '正在配对...';

  @override
  String get meshStatusConnecting => '正在连接...';

  @override
  String get meshStatusSyncing => '正在同步...';

  @override
  String get meshStatusConnected => '已连接';

  @override
  String get meshStatusError => '连接失败';

  @override
  String get meshDevice => '设备';

  @override
  String get meshFirmware => '固件';

  @override
  String get meshRadio => '电台';

  @override
  String get meshBattery => '电池';

  @override
  String get meshCopyPublicKey => '复制公钥';

  @override
  String get meshNotConnected => 'MeshCore 未连接。';

  @override
  String get meshTypeMessage => '输入 MeshCore 消息...';

  @override
  String get meshInsertEmoji => '插入表情符号';

  @override
  String get meshEmojiSmileys => '笑脸';

  @override
  String get meshEmojiNature => '自然';

  @override
  String get meshEmojiObjects => '物品';

  @override
  String get meshEmojiSymbols => '符号';

  @override
  String meshBytesLeft(int count) {
    return '剩余 $count 字节';
  }

  @override
  String get meshResend => '重新发送';

  @override
  String get meshRemoveGroup => '从电台移除群组';

  @override
  String get meshDirect => '直连';

  @override
  String meshHops(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 跳',
    );
    return '$_temp0';
  }

  @override
  String meshActionFailed(String error) {
    return 'MeshCore：$error';
  }

  @override
  String get meshErrorSelectedRadioChanged => '所选电台已更改，请重试。';

  @override
  String get meshErrorInvalidChannelIndex => '信道索引无效。';

  @override
  String get meshErrorNotPaired => '设备尚未配对。';

  @override
  String get meshErrorMessageNotRetryable => '该消息当前无法重发。';

  @override
  String get meshErrorHostAcceptTimeout => '等待主机接受消息超时。';

  @override
  String get meshAdvertSent => '广播已发送。';

  @override
  String get meshPairingForgotten => '已取消配对。下次连接时请输入 PIN。';

  @override
  String get meshClearPrompt => '清除所有 MeshCore 消息？此操作无法撤消。';

  @override
  String meshRemoveGroupPrompt(String name) {
    return '要从 MeshCore 电台移除群组“$name”吗？其消息记录将会保留。';
  }

  @override
  String get meshDetailsTitle => 'MeshCore 消息详情';

  @override
  String get meshDetailType => '类型';

  @override
  String get meshDirectMessage => '私信';

  @override
  String get meshGroupMessage => '群组消息';

  @override
  String get meshDetailConversation => '会话';

  @override
  String get meshDetailFrom => '发件人';

  @override
  String get meshDetailTo => '收件人';

  @override
  String get meshDetailKeyPrefix => '密钥前缀';

  @override
  String get meshDetailTime => '时间';

  @override
  String get meshDetailSenderTime => '发送方时间';

  @override
  String get meshDetailRoute => '路由';

  @override
  String get meshDetailRegionScope => '区域范围';

  @override
  String get meshRegionScopeUnknown => '未知（未收到匹配的数据包）';

  @override
  String get meshRegionUnscoped => '未限定范围';

  @override
  String meshRegionScopedUnknown(String code) {
    return '已限定范围（区域未知；标签 $code）';
  }

  @override
  String get meshDetailDelivery => '投递';

  @override
  String get meshDetailLength => '长度';

  @override
  String meshDetailBytes(int count) {
    return '$count 字节';
  }

  @override
  String get meshDetailMessage => '消息';

  @override
  String get meshUnverified => '未验证';

  @override
  String get meshDeliveryPending => '待发送';

  @override
  String get meshDeliverySent => '已发送';

  @override
  String get meshDeliveryDelivered => '已送达';

  @override
  String get meshDeliveryFailed => '失败';

  @override
  String get meshDeliveryReceived => '已接收';

  @override
  String get vfoDialogTitle => '频率模式';

  @override
  String get vfoDialogChannelMode => '信道模式';

  @override
  String get vfoDialogFrequency => '频率 (MHz)';

  @override
  String get vfoDialogModulation => '调制';

  @override
  String get vfoDialogBandwidth => '带宽';

  @override
  String get vfoDialogStep => '步进';

  @override
  String vfoDialogAllowed(String ranges) {
    return '允许范围：$ranges';
  }

  @override
  String get vfoDialogOutOfRange => '超出电台允许的范围';

  @override
  String get vfoDialogTune => '调谐';

  @override
  String get vfoDialogExit => '退出频率模式';

  @override
  String get vfoDialogStepDown => '向下步进';

  @override
  String get vfoDialogStepUp => '向上步进';

  @override
  String get vfoDialogSavedHeader => '已保存的频率';

  @override
  String get vfoDialogSaveTooltip => '保存当前频率';

  @override
  String get vfoDialogNoSaved => '没有已保存的频率';

  @override
  String get vfoDialogNameTitle => '频率名称';

  @override
  String get rpbSearchProgress => '正在搜索 RepeaterBook…';

  @override
  String rpbSearchFailed(String details) {
    return 'RepeaterBook 搜索失败：$details';
  }

  @override
  String get rpbNoResults => '没有找到开放且在用的中继台。';

  @override
  String get rpbSearchButton => '搜索';

  @override
  String get rpbChooseArea => '点击“搜索”选择区域。';

  @override
  String get rpbSearchListHint => '搜索以列出中继台。';

  @override
  String get rpbSearchMapHint => '搜索以在地图上查看台站。';

  @override
  String get rpbToggleMap => '在地图上显示台站';

  @override
  String get rpbToggleList => '显示信道导入列表';

  @override
  String get rpbCourtesy => '数据来源：RepeaterBook.com';

  @override
  String rpbWriteCount(int count) {
    return '写入电台（$count）';
  }

  @override
  String get rpbConnectRadioHelp => '连接电台后即可写入信道。';

  @override
  String rpbResultsHeader(int count) {
    return 'RepeaterBook（$count）';
  }

  @override
  String get rpbAssign => '将所选中继台分配到所选信道';

  @override
  String get rpbSearchTitle => '搜索 RepeaterBook';

  @override
  String get rpbCountry => '国家/地区';

  @override
  String get rpbCountryName => '国家/地区名称';

  @override
  String get rpbCountryExample => '例如：Switzerland';

  @override
  String get rpbStateProvince => '州/省';

  @override
  String get rpbStateExample => '例如：Virginia 或 VA';

  @override
  String get rpbCityOptional => '城市（可选）';

  @override
  String get rpbEnterCountry => '请输入国家/地区。';

  @override
  String get rpbEnterStateOrCity => '请输入州/省或城市。';

  @override
  String get rpbOtherCountry => '其他';

  @override
  String get rpbRepeater => '中继台';

  @override
  String get rpbDragToRadioChannel => '将中继台拖到电台信道上以暂存。';

  @override
  String get vfoDialogNameLabel => '名称';

  @override
  String get vfoDialogDeleteTitle => '删除频率';

  @override
  String vfoDialogDeleteMessage(String name) {
    return '从已保存的频率中删除“$name”？';
  }

  @override
  String get vfoDialogWide => '宽带';

  @override
  String get vfoDialogNarrow => '窄带';

  @override
  String get webBbsUpload => '上传文件';

  @override
  String get webBbsFontSize => '字号';

  @override
  String get webBbsFontSmall => '小';

  @override
  String get webBbsFontMedium => '中';

  @override
  String get webBbsFontLarge => '大';

  @override
  String get webBbsCommand => '输入命令并按回车';

  @override
  String get webBbsLogin => '连接到 BBS';

  @override
  String get webBbsUseLight => '切换到浅色主题';

  @override
  String get webBbsUseDark => '切换到深色主题';

  @override
  String get webBbsInvalidCallsign => '请输入有效呼号，例如 W1AW 或 VE2ABC-7';

  @override
  String webBbsConnected(String callsign) {
    return '已连接，呼号：$callsign';
  }

  @override
  String webBbsBytes(String size) {
    return '$size 字节';
  }

  @override
  String webBbsTooLarge(String file, String size, String limit) {
    return '文件 $file 太大（$size，上限 $limit）';
  }

  @override
  String webBbsUploading(String file, String size) {
    return '正在上传 $file（$size）…';
  }

  @override
  String webBbsUploadHttpError(String status) {
    return '上传失败（HTTP $status）';
  }

  @override
  String get webBbsUploadFailed => '上传失败';

  @override
  String get webBbsConfirmClear => '确定清空终端中的所有文字吗？';

  @override
  String get webLoginTitle => 'HTCommander 远程访问';

  @override
  String get webLoginPrompt => '请输入设置中配置的网页访问密码。';

  @override
  String get webLoginSubmit => '登录';

  @override
  String get webLoginHttpsOnly => '请通过 HTTPS 地址登录。此连接未加密。';

  @override
  String get webLoginBusy => '登录服务繁忙，请稍后再试。';

  @override
  String get webLoginRateLimited => '登录尝试过多，请稍后再试。';

  @override
  String get webLoginWrongPassword => '密码不正确，请重试。';

  @override
  String get webLoginSessionsFull => '远程会话已达上限，请稍后重试。';

  @override
  String get rpbErrorMissingToken => '请在设置中填写 RepeaterBook API 令牌。';

  @override
  String get rpbErrorTimeout => 'RepeaterBook 请求超时，请检查网络后重试。';

  @override
  String get rpbErrorTooLarge => 'RepeaterBook 响应过大，请缩小搜索范围后重试。';

  @override
  String get rpbErrorNetwork => '无法连接 RepeaterBook。';

  @override
  String get rpbErrorRateLimited => 'RepeaterBook 请求过于频繁，请稍后重试。';

  @override
  String get rpbErrorTokenRejected => 'RepeaterBook 拒绝了 API 令牌，请检查设置。';

  @override
  String rpbErrorHttp(int code) {
    return 'RepeaterBook 返回 HTTP $code。';
  }

  @override
  String get rpbErrorInvalidResponse => '无法读取 RepeaterBook 响应。';

  @override
  String winlinkErrorMissingChannel(String channel) {
    return '电台上找不到 Winlink 信道“$channel”。';
  }

  @override
  String get winlinkErrorInvalidCallsign => '此 AX.25 会话的呼号无效。';

  @override
  String get winlinkErrorRadioDisconnected => '电台已断开，Winlink 会话结束。';

  @override
  String winlinkErrorTcpSend(String details) {
    return 'TCP 发送失败：$details';
  }

  @override
  String winlinkErrorTcpConnect(String details) {
    return 'TCP 连接失败：$details';
  }

  @override
  String winlinkErrorTcpReceive(String details) {
    return 'TCP 接收错误：$details';
  }

  @override
  String winlinkErrorSession(String details) {
    return 'Winlink 会话错误：$details';
  }

  @override
  String get winlinkErrorServerClosed => '服务器在 Winlink 会话开始前连续关闭连接，请稍后重试。';

  @override
  String get winlinkErrorMailTooLarge => '收到的 Winlink 邮件超过大小限制。';

  @override
  String get winlinkErrorChecksum => 'Winlink 邮件校验和验证失败。';

  @override
  String get winlinkErrorMailDecode => '无法解码 Winlink 邮件。';

  @override
  String get meshErrorSaveConversation => '无法保存会话显示状态。';

  @override
  String get meshErrorRemoveGroup => '电台未能移除该群组。';

  @override
  String get meshErrorPathFirmware => '多字节路径需要固件代码 10 或更高版本。';

  @override
  String get meshErrorContactMissing => '联系人不存在或无法唯一识别。';

  @override
  String meshErrorSaveMessage(String details) {
    return '无法保存消息：$details';
  }

  @override
  String get tabTimeline => '时间线';

  @override
  String get timelineRowConversations => '对话';

  @override
  String get timelineRowTelemetry => '遥测';

  @override
  String get timelineRowDirectMessages => '私信';

  @override
  String get timelineRowUnknownChannel => '无频道';

  @override
  String get timelineZoomIn => '放大';

  @override
  String get timelineZoomOut => '缩小';

  @override
  String get timelineNow => '现在';

  @override
  String get timelineFitAll => '显示全部历史';

  @override
  String get timelineRefresh => '刷新';

  @override
  String get timelineExpandAll => '全部展开';

  @override
  String get timelineCollapseAll => '全部折叠';

  @override
  String get timelineUnavailable => '时间线需要活动数据库，但此处不可用。';

  @override
  String get timelineLoading => '正在为活动历史建立索引…';

  @override
  String get timelineEmpty => '尚未记录任何活动。收到的 Comms、APRS 和 MeshCore 通信将显示在这里。';

  @override
  String get timelineNoTracks => '所有轨道均已隐藏。请使用菜单显示轨道。';

  @override
  String timelineEventCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个事件',
      one: '1 个事件',
    );
    return '$_temp0';
  }

  @override
  String get timelinePlay => '播放';

  @override
  String get timelinePause => '暂停';

  @override
  String get timelineRecordingMissing => '录音文件已不可用。';

  @override
  String get timelineViewPicture => '查看图片';

  @override
  String get timelineSent => '已发送';

  @override
  String get timelineReceived => '已接收';

  @override
  String get timelineZoomToEvent => '缩放到事件';

  @override
  String get timelineFrom => '发件人';

  @override
  String get timelineTo => '收件人';

  @override
  String get timelineChannel => '频道';

  @override
  String get timelineDuration => '时长';

  @override
  String get timelineKindMessage => '消息';

  @override
  String get timelineKindBulletin => '公告';

  @override
  String get timelineKindAnnouncement => '通知';

  @override
  String get timelineKindTelemetry => '遥测';

  @override
  String get timelineKindGroup => '频道消息';

  @override
  String get timelineKindDirect => '私信';

  @override
  String timelineShowTrack(String track) {
    return '显示所有 $track 事件';
  }

  @override
  String timelineError(String details) {
    return '无法加载时间线：$details';
  }
}
