import 'dart:async';
import 'dart:ui' show ViewFocusEvent, ViewFocusState;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tab_menu_icon.dart';
import 'tab_visibility.dart';
import 'chat_widget.dart';
import 'contact_avatar.dart';
import 'callsign_license_line.dart';
import '../dialogs/add_station_dialog.dart';
import '../dialogs/aprs_details_dialog.dart';
import '../dialogs/callsign_lookup_dialog.dart';
import '../dialogs/dialog_utils.dart';
import '../dialogs/meshcore_dialogs.dart';
import '../dialogs/meshcore_emoji_picker.dart';
import '../dialogs/meshcore_tools_dialog.dart';
import '../dialogs/meshcore_manage_dialog.dart';
import '../dialogs/message_details_dialog.dart' show CommsMessageDetails;
import '../l10n/app_localizations.dart';
import '../l10n/meshcore_messages.dart';
import '../meshcore/meshcore_manager.dart' show meshCoreDeviceId, MeshCoreState;
import '../meshcore/meshcore_message.dart';
import '../meshcore/meshcore_reaction.dart';
import '../meshcore/meshcore_block_list.dart';
import '../meshcore/meshcore_protocol.dart'
    show
        MeshCoreConst,
        hopsFromPathLen,
        maxChannelTextBytes,
        MeshCoreAdvType,
        MeshCoreContact,
        meshCorePeerForKey,
        bytesToHex,
        utf8Length;
import '../models/station_info.dart';
import '../services/data_broker_client.dart';
import '../services/host_bridge.dart';
import '../services/window_service.dart';
import '../utils/comms_export.dart';
import 'meshcore_gif_preview.dart';

/// A MeshCore conversation: a direct-message user (peer = key prefix) or a
/// group channel (peer = channel key).
class _MeshConversation {
  final String kind;
  final String peer;
  final String title;
  final String lastMessage;
  final DateTime? lastTime;
  final bool lastFromMe;

  const _MeshConversation({
    required this.kind,
    required this.peer,
    required this.title,
    required this.lastMessage,
    required this.lastTime,
    required this.lastFromMe,
  });

  String get key => '$kind:$peer';
}

class _MeshReactionMenuEntry extends PopupMenuEntry<String> {
  const _MeshReactionMenuEntry();

  static const emojis = ['👍', '❤️', '😂'];
  static const more = 'moreReactions';

  @override
  double get height => kMinInteractiveDimension;

  @override
  bool represents(String? value) => false;

  @override
  State<_MeshReactionMenuEntry> createState() => _MeshReactionMenuEntryState();
}

class _MeshReactionMenuEntryState extends State<_MeshReactionMenuEntry> {
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SizedBox(
        width: kMinInteractiveDimension * 4,
        child: Row(
          children: [
            for (final emoji in _MeshReactionMenuEntry.emojis)
              Expanded(
                child: IconButton(
                  tooltip: emoji,
                  onPressed: () => Navigator.pop(context, emoji),
                  icon: Text(emoji, style: const TextStyle(fontSize: 22)),
                ),
              ),
            Expanded(
              child: IconButton(
                tooltip: AppLocalizations.of(context).meshReact,
                onPressed: () =>
                    Navigator.pop(context, _MeshReactionMenuEntry.more),
                icon: const Icon(Icons.more_horiz),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MeshCoreTab extends StatefulWidget {
  const MeshCoreTab({super.key});

  @override
  State<MeshCoreTab> createState() => _MeshCoreTabState();
}

enum _ChannelAction { qr, copyLink, edit, floodScope, remove }

enum _ContactAction {
  qr,
  copyLink,
  edit,
  routing,
  save,
  broadcast,
  block,
  remove,
}

class _MeshCoreTabState extends State<MeshCoreTab>
    with
        AutomaticKeepAliveClientMixin,
        TabVisibilityStateMixin,
        WidgetsBindingObserver {
  final DataBrokerClient _broker = DataBrokerClient();
  // The selected MeshCore conversation ("kind:peer"), or the contact list.
  String? _selectedMesh;
  final List<MeshCoreMessage> _meshMessages = [];
  List<Map<dynamic, dynamic>> _meshContacts = const [];
  List<Map<dynamic, dynamic>> _meshChannels = const [];
  String _meshState = MeshCoreState.disconnected;
  String _meshSelfName = '';
  int _firmwareVersionCode = 0;
  String _radioKey = '';
  String? _pendingSendId;
  String? _pendingSendText;
  String? _pendingSendConversation;
  Timer? _sendTimer;
  int _sendSerial = 0;
  Map<String, int> _unread = {};
  final Set<String> _hiddenConversations = {};
  final Map<String, int> _requestedRead = {};
  bool _readScheduled = false;
  bool _foreground = true;
  bool _viewFocused = true;
  bool _historyMode = false;
  bool _historyLoading = false;
  bool _historyMore = false;
  int _queryEpoch = 0;
  Map? _historyBefore;
  String _historyQuery = '';
  final _historySearch = TextEditingController();
  final List<MeshCoreMessage> _historyMessages = [];

  /// Mirrors the 'MeshCoreSupport' feature setting; when false every MeshCore
  /// entry point in this tab is hidden.
  bool _meshEnabled = false;

  /// Address-book MeshCore users keyed by conversation peer (key prefix).
  Map<String, StationInfo> _meshBook = {};
  final TextEditingController _meshController = TextEditingController();
  final FocusNode _meshFocusNode = FocusNode();
  final GlobalKey _meshEmojiButtonKey = GlobalKey();
  MeshCoreBlockList _blocks = const MeshCoreBlockList();

  bool get _hasContent => _inMeshView;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _loadContacts();
    _initMeshCore();
    _broker.subscribe(
      deviceId: 0,
      name: 'Stations',
      callback: (_, _, _) {
        if (mounted) setState(_loadContacts);
      },
    );
    _broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreShowContactList',
      callback: (_, _, _) {
        if (mounted && _hasContent) _closeConversation();
      },
    );
  }

  void _loadContacts() {
    final raw = _broker.getValueDynamic(0, 'Stations', null);
    _meshBook = {};
    if (raw is! List) return;
    for (final item in raw.whereType<Map>()) {
      final station = StationInfo.fromJson(Map<String, dynamic>.from(item));
      if (station.stationType == StationType.meshCore &&
          station.callsign.isNotEmpty) {
        _meshBook[meshCorePeerForKey(station.callsign)] = station;
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _historySearch.dispose();
    _sendTimer?.cancel();
    _broker.dispose();
    _meshController.dispose();
    _meshFocusNode.dispose();
    super.dispose();
  }

  @override
  void onTabVisibilityChanged(bool visible) {
    if (visible) _scheduleRead();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) _scheduleRead();
  }

  @override
  void didChangeViewFocus(ViewFocusEvent event) {
    _viewFocused = event.state == ViewFocusState.focused;
    if (_viewFocused) _scheduleRead();
  }

  void _scheduleRead() {
    if (HostBridge.isHosted) return;
    if (_readScheduled) return;
    _readScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _readScheduled = false;
      if (!mounted ||
          !isTabVisible ||
          !_foreground ||
          !_viewFocused ||
          !_inMeshView ||
          _historyMode) {
        return;
      }
      final selected = _selectedMesh;
      final latest = <String, MeshCoreMessage>{};
      for (final m in _meshMessages) {
        if (m.outgoing ||
            _blocks.blocks(m) ||
            (_unread[m.conversationKey] ?? 0) == 0 ||
            m.conversationKey != selected) {
          continue;
        }
        if (m.id.abs() > (latest[m.conversationKey]?.id.abs() ?? 0)) {
          latest[m.conversationKey] = m;
        }
      }
      for (final m in latest.values) {
        if (m.id.abs() <= (_requestedRead[m.conversationKey] ?? 0)) continue;
        _requestedRead[m.conversationKey] = m.id.abs();
        _broker.dispatch(
          deviceId: meshCoreDeviceId,
          name: 'MeshCoreMarkRead',
          data: {
            'radioKey': _radioKey,
            'kind': m.kind,
            'peer': m.peer,
            'throughId': m.id,
          },
          store: false,
        );
      }
    });
  }

  void _resetHistory() {
    _queryEpoch++;
    _historyMode = false;
    _historyLoading = false;
    _historyMore = false;
    _historyBefore = null;
    _historyMessages.clear();
    _historySearch.clear();
  }

  Future<void> _queryHistory({bool more = false}) async {
    final radio = _radioKey;
    final selected = _selectedMesh;
    final sel = _selectedMeshParts;
    final epoch = ++_queryEpoch;
    if (!more) _historyQuery = _historySearch.text.trim();
    setState(() {
      _historyLoading = true;
      if (!more) _historyMessages.clear();
    });
    final result =
        await requestMeshCore('queryMessages', 'MeshCoreQueryMessages', {
          'radioKey': radio,
          'query': _historyQuery,
          'limit': 100,
          if (sel != null) 'kind': sel.kind,
          if (sel != null) 'peer': sel.peer,
          if (more && _historyBefore != null) 'before': _historyBefore,
        });
    if (!mounted ||
        epoch != _queryEpoch ||
        radio != _radioKey ||
        selected != _selectedMesh) {
      return;
    }
    setState(() {
      _historyLoading = false;
      if (result['ok'] == true) {
        final data = result['data'] as Map;
        final page = (data['messages'] as List)
            .whereType<Map>()
            .map(MeshCoreMessage.fromJson)
            .where((m) => m.radioKey == _radioKey)
            .toList();
        final ids = _historyMessages.map((m) => m.id).toSet();
        _historyMessages.insertAll(0, page.where((m) => !ids.contains(m.id)));
        _historyMore = data['hasMore'] == true;
        _historyBefore = data['before'] as Map?;
      }
    });
    if (result['ok'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).meshActionFailed('${result['error']}'),
          ),
        ),
      );
    }
  }

  void _closeConversation() {
    setState(() {
      _resetHistory();
      _selectedMesh = null;
    });
  }

  void _applyHiddenConversations(Object? data) {
    if (data is! Map ||
        data['radioKey'] != _radioKey ||
        data['conversations'] is! List) {
      return;
    }
    _hiddenConversations
      ..clear()
      ..addAll(List<String>.from(data['conversations'] as List));
    if (_hiddenConversations.contains(_selectedMesh)) {
      _selectedMesh = null;
      _meshController.clear();
      _resetHistory();
    }
  }

  void _initMeshCore() {
    final blocked = _broker.getValueDynamic(
      meshCoreDeviceId,
      'MeshCoreBlockedStations',
    );
    if (blocked is Map) {
      _blocks = MeshCoreBlockList.fromJson(blocked['entries']);
    }
    _broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreBlockedStations',
      callback: (_, _, data) {
        if (!mounted || data is! Map) return;
        setState(() => _blocks = MeshCoreBlockList.fromJson(data['entries']));
        if (_historyMode) unawaited(_queryHistory());
      },
    );
    _applyMeshState(_broker.getValueDynamic(meshCoreDeviceId, 'MeshCoreState'));
    _applyMeshInfo(_broker.getValueDynamic(meshCoreDeviceId, 'MeshCoreInfo'));
    _meshContacts = _mapList(
      _broker.getValueDynamic(meshCoreDeviceId, 'MeshCoreContacts'),
    );
    _meshChannels = _mapList(
      _broker.getValueDynamic(meshCoreDeviceId, 'MeshCoreChannels'),
    );
    _applyHiddenConversations(
      _broker.getValueDynamic(meshCoreDeviceId, 'MeshCoreHiddenConversations'),
    );
    _broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreHiddenConversations',
      callback: (_, _, data) {
        if (mounted) setState(() => _applyHiddenConversations(data));
      },
    );
    final unread = _broker.getValueDynamic(meshCoreDeviceId, 'MeshCoreUnread');
    if (unread is Map && unread['radioKey'] == _radioKey) {
      _unread = Map<String, int>.from(unread['counts'] as Map);
    }
    _broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreUnread',
      callback: (_, _, data) {
        if (!mounted || data is! Map || data['radioKey'] != _radioKey) return;
        setState(() => _unread = Map<String, int>.from(data['counts'] as Map));
        _scheduleRead();
      },
    );
    _meshEnabled = _broker.getValue<int>(0, 'MeshCoreSupport', 0) == 1;
    _broker.subscribe(
      deviceId: 0,
      name: 'MeshCoreSupport',
      callback: (_, _, data) {
        if (!mounted) return;
        final enabled = data == 1;
        if (enabled == _meshEnabled) return;
        setState(() => _meshEnabled = enabled);
        if (!enabled && _inMeshView) _closeConversation();
      },
    );
    _meshController.addListener(() {
      if (mounted) setState(() {});
    });

    _broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreState',
      callback: (_, _, data) {
        if (!mounted) return;
        setState(() {
          _applyMeshState(data);
        });
        _scheduleRead();
      },
    );
    _broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreInfo',
      callback: (_, _, data) {
        if (mounted) setState(() => _applyMeshInfo(data));
      },
    );
    _broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreContacts',
      callback: (_, _, data) {
        if (mounted) setState(() => _meshContacts = _mapList(data));
      },
    );
    _broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreChannels',
      callback: (_, _, data) {
        if (mounted) setState(() => _meshChannels = _mapList(data));
      },
    );
    _broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreResult',
      callback: (_, _, data) => _onResult(data),
    );
    _broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreMessageList',
      callback: (_, _, data) {
        if (!mounted || data is! Map || data['radioKey'] != _radioKey) return;
        final messages = data['messages'];
        if (messages is! List) return;
        setState(() {
          _meshMessages
            ..clear()
            ..addAll(
              messages
                  .whereType<Map>()
                  .map(MeshCoreMessage.fromJson)
                  .where((message) => message.radioKey == _radioKey),
            );
        });
        _scheduleRead();
      },
    );
    _broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreMessage',
      callback: (_, _, data) {
        if (!mounted || data is! Map) return;
        final msg = MeshCoreMessage.fromJson(data);
        if (msg.radioKey != _radioKey) return;
        setState(() {
          final i = _meshMessages.indexWhere((m) => m.id == msg.id);
          if (i >= 0) {
            _meshMessages[i] = msg;
          } else {
            _meshMessages.add(msg);
          }
          final historyIndex = _historyMessages.indexWhere(
            (m) => m.id == msg.id,
          );
          if (historyIndex >= 0) _historyMessages[historyIndex] = msg;
        });
        _scheduleRead();
      },
    );
    _broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreMessagesCleared',
      callback: (_, _, data) {
        if (!mounted || data is! Map) return;
        if (data['radioKey'] != _radioKey) return;
        final kind = data['kind'];
        final peer = data['peer'];
        setState(() {
          _queryEpoch++;
          _historyLoading = false;
          _historyMore = false;
          _historyMessages.removeWhere(
            (m) =>
                kind == null ||
                peer == null ||
                m.kind == kind && m.peer == peer,
          );
          if (kind == null || peer == null) {
            _meshMessages.clear();
          } else {
            _meshMessages.removeWhere((m) => m.kind == kind && m.peer == peer);
          }
        });
      },
    );
    // "Message" from a MeshCore node on the Map tab ("kind:peer").
    _broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreOpenConversation',
      callback: (_, _, data) => _onMeshOpenRequested(data),
    );
    // A request made before this tab existed (notification tap or Map "Message"
    // that also switched to this tab) is retained on the broker.
    final pendingMesh = _broker.getValueDynamic(
      meshCoreDeviceId,
      'MeshCoreOpenConversation',
    );
    if (pendingMesh is Map || pendingMesh is String && pendingMesh.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _onMeshOpenRequested(pendingMesh),
      );
    }
    _broker.dispatch(
      deviceId: meshCoreDeviceId,
      name: 'RequestMeshCoreMessages',
      data: null,
      store: false,
    );
  }

  static List<Map<dynamic, dynamic>> _mapList(Object? data) =>
      data is List ? data.whereType<Map>().toList() : const [];

  /// Opens the MeshCore conversation ("kind:peer") requested by a notification
  /// tap or the Map tab, then clears the retained request.
  void _onMeshOpenRequested(Object? data) {
    if (!mounted) return;
    final key = data is Map
        ? data['conversation']?.toString()
        : data?.toString();
    if (key == null || key.isEmpty) return;
    _broker.dispatch(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreOpenConversation',
      data: '',
      store: true,
    );
    if (data is Map && data['radioKey'] != _radioKey) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).meshWrongRadio)),
      );
      return;
    }
    final sep = key.indexOf(':');
    if (!_meshEnabled ||
        sep <= 0 ||
        sep == key.length - 1 ||
        ![
          MeshCoreKind.user,
          MeshCoreKind.group,
        ].contains(key.substring(0, sep))) {
      return;
    }
    _openMeshConversation(key);
  }

  void _applyMeshState(Object? data) {
    if (HostBridge.isHosted && data == null) data = const <String, Object?>{};
    if (data is Map) {
      final radioKey = data['radioKey']?.toString() ?? '';
      if (radioKey != _radioKey) {
        _radioKey = radioKey;
        _firmwareVersionCode = 0;
        _meshMessages.clear();
        _meshContacts = const [];
        _meshChannels = const [];
        _selectedMesh = null;
        _hiddenConversations.clear();
        _meshController.clear();
        _resetHistory();
        _unread = {};
        _requestedRead.clear();
        _pendingSendId = null;
        _pendingSendText = null;
        _pendingSendConversation = null;
        _sendTimer?.cancel();
      }
      _meshState = data['state']?.toString() ?? MeshCoreState.disconnected;
    }
  }

  void _applyMeshInfo(Object? data) {
    _meshSelfName = data is Map ? (data['name']?.toString() ?? '') : '';
    final capabilities = data is Map ? data['capabilities'] : null;
    _firmwareVersionCode = capabilities is Map
        ? (capabilities['firmwareVersionCode'] as num?)?.toInt() ?? 0
        : 0;
  }

  bool get _meshConnected => _meshState == MeshCoreState.connected;

  bool get _inMeshView => _selectedMesh != null;

  Map<dynamic, dynamic>? _meshContactByPrefix(String prefix) =>
      _meshContacts.where((c) => c['prefix'] == prefix).firstOrNull;

  Map<dynamic, dynamic>? _meshChannelByKey(String key) =>
      _meshChannels.where((c) => c['key'] == key).firstOrNull;

  String _meshTitle(String kind, String peer) {
    if (kind == MeshCoreKind.group) {
      final name = _meshChannelByKey(peer)?['name']?.toString();
      return (name == null || name.isEmpty) ? peer : name;
    }
    // The address-book name wins over the name the node advertises.
    final bookName = _meshBook[peer]?.name;
    if (bookName != null && bookName.isNotEmpty) return bookName;
    final name = _meshContactByPrefix(peer)?['name']?.toString();
    if (name != null && name.isNotEmpty) return name;
    // Fall back to the name stored with an incoming message.
    final msg = _meshMessages
        .where((m) => m.peer == peer && !m.outgoing && m.sender.isNotEmpty)
        .lastOrNull;
    return msg?.sender ?? peer;
  }

  /// Avatar for a MeshCore direct-message peer, using the address-book logo or
  /// image when the user is a contact.
  Widget _meshUserAvatar(String peer, {double radius = 20}) {
    final book = _meshBook[peer];
    final key =
        book?.callsign ??
        _meshContactByPrefix(peer)?['key']?.toString() ??
        peer;
    return ContactAvatar(
      callsign: key,
      avatarIcon: book?.avatarIcon,
      avatarImage: book?.avatarImage,
      initials: nameInitials(_meshTitle(MeshCoreKind.user, peer)),
      radius: radius,
    );
  }

  /// Opens the contact dialog for a MeshCore user: edits the address-book
  /// entry, or creates one prefilled from the radio's contact for [peer].
  Future<void> _editMeshContact(String peer) async {
    final existing = _meshBook[peer];
    final radio = _meshContactByPrefix(peer);
    final result = await showStationDialog(
      context,
      existing: existing,
      fixedType: StationType.meshCore,
      initialCallsign: radio?['key']?.toString(),
      initialName: existing == null
          ? _meshTitle(MeshCoreKind.user, peer)
          : null,
    );
    if (result == null || !mounted) return;
    _saveStation(result);
    final newPeer = meshCorePeerForKey(result.callsign);
    if (newPeer != peer) _openMeshConversation('${MeshCoreKind.user}:$newPeer');
  }

  /// Adds or replaces [station] (matched by ID and type) in the address book.
  void _saveStation(StationInfo station) {
    final raw = _broker.getValueDynamic(0, 'Stations', null);
    final stations = <StationInfo>[
      if (raw is List)
        for (final item in raw)
          if (item is Map)
            StationInfo.fromJson(Map<String, dynamic>.from(item)),
    ];
    stations.removeWhere(
      (s) =>
          s.callsign == station.callsign &&
          s.stationType == station.stationType,
    );
    stations.add(station);
    _broker.dispatch(
      deviceId: 0,
      name: 'Stations',
      data: stations.map((s) => s.toJson()).toList(),
    );
  }

  /// MeshCore conversations from contacts, radio channels, and message history.
  List<_MeshConversation> _buildMeshConversations() {
    final radioPeers = _meshContacts
        .where(
          (c) => c['onDevice'] == true && c['type'] == MeshCoreAdvType.chat,
        )
        .map((c) => c['prefix']?.toString() ?? '')
        .toSet();
    final latest = <String, MeshCoreMessage>{};
    for (final m in _meshMessages) {
      if (_blocks.blocks(m)) continue;
      final existing = latest[m.conversationKey];
      if (existing == null || !m.time.isBefore(existing.time)) {
        latest[m.conversationKey] = m;
      }
    }
    final result = <_MeshConversation>[
      for (final m in latest.values)
        _MeshConversation(
          kind: m.kind,
          peer: m.peer,
          title: _meshTitle(m.kind, m.peer),
          lastMessage: m.kind == MeshCoreKind.group && !m.outgoing
              ? '${m.sender}: ${m.text}'
              : m.text,
          lastTime: m.time,
          lastFromMe: m.outgoing,
        ),
    ];
    void addIdle(String kind, String peer) {
      if (peer.isEmpty || latest.containsKey('$kind:$peer')) return;
      result.add(
        _MeshConversation(
          kind: kind,
          peer: peer,
          title: _meshTitle(kind, peer),
          lastMessage: '',
          lastTime: null,
          lastFromMe: false,
        ),
      );
    }

    for (final ch in _meshChannels) {
      addIdle(MeshCoreKind.group, ch['key']?.toString() ?? '');
    }
    for (final peer in _meshBook.keys) {
      addIdle(MeshCoreKind.user, peer);
    }
    for (final peer in radioPeers) {
      addIdle(MeshCoreKind.user, peer);
    }
    return result.where((c) => !_hiddenConversations.contains(c.key)).toList();
  }

  void _openMeshConversation(String key) {
    setState(() {
      _resetHistory();
      _selectedMesh = key;
      _meshController.clear();
    });
    _scheduleRead();
    if (!HostBridge.isHosted && _hiddenConversations.contains(key)) {
      unawaited(_changeChatVisibility(key, false, _radioKey));
    }
  }

  ({String kind, String peer})? get _selectedMeshParts {
    final key = _selectedMesh;
    if (key == null) return null;
    final i = key.indexOf(':');
    return (kind: key.substring(0, i), peer: key.substring(i + 1));
  }

  /// UTF-8 bytes the composer may still use in the selected conversation.
  int get _meshBytesLeft {
    final sel = _selectedMeshParts;
    if (sel == null) return 0;
    final max = sel.kind == MeshCoreKind.group
        ? maxChannelTextBytes(_meshSelfName)
        : MeshCoreConst.maxDirectTextBytes;
    return max - utf8Length(_meshController.text.trim());
  }

  bool get _canSendMesh {
    final sel = _selectedMeshParts;
    if (sel == null || !_meshConnected || _pendingSendId != null) return false;
    if (_meshController.text.trim().isEmpty || _meshBytesLeft < 0) {
      return false;
    }
    if (sel.kind == MeshCoreKind.group) {
      return _meshChannelByKey(sel.peer) != null;
    }
    return true;
  }

  void _sendMesh() {
    final sel = _selectedMeshParts;
    if (sel == null || !_canSendMesh) return;
    final requestId = '${identityHashCode(this)}-${++_sendSerial}';
    setState(() {
      _pendingSendId = requestId;
      _pendingSendText = _meshController.text.trim();
      _pendingSendConversation = _selectedMesh;
    });
    _sendTimer?.cancel();
    _sendTimer = Timer(const Duration(seconds: 30), () {
      _onResult({
        'requestId': requestId,
        'radioKey': _radioKey,
        'ok': false,
        'error': 'Timed out waiting for the host to accept the message',
      });
    });
    _broker.dispatch(
      deviceId: meshCoreDeviceId,
      name: sel.kind == MeshCoreKind.group
          ? 'MeshCoreSendGroup'
          : 'MeshCoreSendDirect',
      data: {
        'peer': sel.peer,
        'text': _pendingSendText,
        'radioKey': _radioKey,
        'requestId': requestId,
      },
      store: false,
    );
  }

  void _onResult(Object? data) {
    if (!mounted || data is! Map) return;
    if (data['radioKey'] != _radioKey) return;
    if (data['requestId'] != null && data['requestId'] == _pendingSendId) {
      _sendTimer?.cancel();
      if (data['ok'] == true &&
          _selectedMesh == _pendingSendConversation &&
          _meshController.text.trim() == _pendingSendText) {
        _meshController.clear();
      }
      setState(() {
        _pendingSendId = null;
        _pendingSendText = null;
        _pendingSendConversation = null;
      });
    } else if ((data['requestId'] != null && data['op'] != 'sendReaction') ||
        data['radioKey'] != _radioKey ||
        !const {
              'clearMessages',
              'resend',
              'removeChannel',
              'setConversationHidden',
            }.contains(data['op']) &&
            data['op'] != 'sendReaction') {
      return;
    }
    if (data['ok'] != true) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.meshActionFailed(localizedMeshCoreError(l10n, data['error'])),
          ),
        ),
      );
    }
  }

  Future<void> _addMeshConversation(bool group) async {
    if (!group) {
      // Users are address-book contacts; the manager adds them to the radio.
      final station = await showStationDialog(
        context,
        fixedType: StationType.meshCore,
      );
      if (station == null || !mounted) return;
      _saveStation(station);
      _openMeshConversation(
        '${MeshCoreKind.user}:${meshCorePeerForKey(station.callsign)}',
      );
      return;
    }
    if (!_meshConnected) {
      await showMeshCoreConnectionDialog(context);
      if (!mounted || !_meshConnected) return;
    }
    final peer = await showMeshCoreAddGroupDialog(context);
    if (peer == null || !mounted) return;
    _openMeshConversation('${MeshCoreKind.group}:$peer');
  }

  ChatMessage _meshToChat(MeshCoreMessage m, AppLocalizations l10n) {
    final parts = <String>[];
    final counts = <String>[];
    if (m.outgoing) {
      parts.add(_meshSelfName.isEmpty ? m.sender : _meshSelfName);
      if (m.kind == MeshCoreKind.user || m.retryCount > 0) {
        counts.add('${l10n.meshRetries}: ${m.retryCount}');
      }
      if (m.kind == MeshCoreKind.group) {
        counts.add('${l10n.meshHeardRepeats}: ${m.repeatCount}');
      }
    } else {
      if (m.kind == MeshCoreKind.group && m.sender.isNotEmpty) {
        parts.add(m.sender);
      }
      final hops = m.pathLen == null ? null : hopsFromPathLen(m.pathLen!);
      parts.add(hops == null ? l10n.meshDirect : l10n.meshHops(hops));
      if (m.snr != null) parts.add('SNR ${m.snr!.toStringAsFixed(1)} dB');
    }
    final (IconData? icon, Color? color) = switch (m.state) {
      MeshCoreDelivery.pending => (Icons.schedule, null),
      MeshCoreDelivery.sent => (Icons.done, null),
      MeshCoreDelivery.delivered => (Icons.done_all, Colors.green),
      MeshCoreDelivery.failed => (Icons.error_outline, Colors.red),
      _ => (null, null),
    };
    final gifId = meshCoreGifId(m.text);
    final bubbleContent = <Widget>[
      if (gifId != null)
        MeshCoreGifPreview(
          gifId: gifId,
          previewLabel: l10n.settingsPreview,
          retryLabel: l10n.settingsRetry,
        ),
      if (counts.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 2,
            children: [
              for (final count in counts)
                Text(
                  count,
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                ),
            ],
          ),
        ),
    ];
    return ChatMessage(
      id: 'mc-${m.radioKey}-${m.id}',
      route: parts.where((p) => p.isNotEmpty).join(' · '),
      senderCallsign: m.sender,
      message: m.text.isEmpty ? ' ' : m.text,
      highlightMentions: true,
      time: m.time,
      isSender: m.outgoing,
      icon: icon,
      iconColor: color,
      bubbleContent: bubbleContent.isEmpty
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: bubbleContent,
            ),
      bubbleFooter: m.reactions.isEmpty
          ? null
          : Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final entry in _meshReactionCounts(m).entries)
                  Tooltip(
                    message: entry.value.map((r) => r.sender).join(', '),
                    child: Chip(
                      label: Text('${entry.key} ${entry.value.length}'),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
              ],
            ),
      tag: m,
    );
  }

  Map<String, List<MeshCoreReaction>> _meshReactionCounts(
    MeshCoreMessage message,
  ) {
    final counts = <String, List<MeshCoreReaction>>{};
    for (final reaction in message.reactions) {
      counts.putIfAbsent(reaction.emoji, () => []).add(reaction);
    }
    return counts;
  }

  /// The direct-message peer (key prefix) who sent [m], or null when unknown.
  /// Group messages carry only the sender's display name, so the sender is
  /// resolved only when exactly one companion user the radio knows has that
  /// name.
  String? _meshSenderPeer(MeshCoreMessage m) {
    if (m.outgoing) return null;
    if (m.kind == MeshCoreKind.user) return m.peer;
    if (m.sender.isEmpty || m.sender == _meshSelfName) return null;
    final matches = _meshContacts
        .where((c) => c['type'] == 1 && c['name']?.toString() == m.sender)
        .toList();
    return matches.length == 1 ? matches.first['prefix']?.toString() : null;
  }

  /// Full public key for a direct-message peer, when the address book or the
  /// radio knows it.
  String? _meshKeyForPeer(String peer) =>
      _meshBook[peer]?.callsign ??
      _meshContactByPrefix(peer)?['key']?.toString();

  /// The callsign the sender's name starts with (e.g. "KK7VZT-Base"). The
  /// name the node advertises is tried before the address-book name.
  String? _meshCallsignFor(MeshCoreMessage m) {
    if (m.outgoing) return null;
    final names = <String>[
      m.sender,
      if (m.kind == MeshCoreKind.user) ...[
        _meshContactByPrefix(m.peer)?['name']?.toString() ?? '',
        _meshBook[m.peer]?.name ?? '',
      ],
    ];
    for (final n in names) {
      final cs = callsignFromName(n);
      if (cs != null) return cs;
    }
    return null;
  }

  Future<void> _showMeshDetails(MeshCoreMessage m) async {
    final callsign = _meshCallsignFor(m);
    final license = callsign == null
        ? null
        : await lookupCallsignRecord(callsign);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final group = m.kind == MeshCoreKind.group;
    final senderPeer = _meshSenderPeer(m);
    final senderKey = senderPeer == null ? null : _meshKeyForPeer(senderPeer);
    String fmt(DateTime t) =>
        '${t.year}-${t.month.toString().padLeft(2, '0')}-'
        '${t.day.toString().padLeft(2, '0')} '
        '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}:'
        '${t.second.toString().padLeft(2, '0')}';
    final hops = m.pathLen == null ? null : hopsFromPathLen(m.pathLen!);
    final state = switch (m.state) {
      MeshCoreDelivery.pending => l10n.meshDeliveryPending,
      MeshCoreDelivery.sent => l10n.meshDeliverySent,
      MeshCoreDelivery.delivered => l10n.meshDeliveryDelivered,
      MeshCoreDelivery.failed => l10n.meshDeliveryFailed,
      _ => l10n.meshDeliveryReceived,
    };
    final self = _meshSelfName.isEmpty ? m.sender : _meshSelfName;
    final from = m.outgoing
        ? self
        : group
        ? '${m.sender.isEmpty ? '?' : m.sender} (${l10n.meshUnverified})'
        : _meshTitle(MeshCoreKind.user, m.peer);
    AprsDetailsDialog.show(
      context,
      title: l10n.meshDetailsTitle,
      items: [
        AprsDetailItem(
          l10n.meshDetailType,
          group ? l10n.meshGroupMessage : l10n.meshDirectMessage,
        ),
        AprsDetailItem(l10n.meshDetailConversation, _meshTitle(m.kind, m.peer)),
        AprsDetailItem(l10n.meshDetailFrom, from),
        if (callsign != null) ...[
          AprsDetailItem(l10n.cslFieldCallsign, callsign),
          if (licenseGradeText(license) != null)
            AprsDetailItem(l10n.cslFieldClass, licenseGradeText(license)!),
          if (license != null && license.name.isNotEmpty)
            AprsDetailItem(l10n.cslFieldName, license.name),
          if (license != null && license.location.isNotEmpty)
            AprsDetailItem(l10n.cslFieldLocation, license.location),
        ],
        if (m.outgoing && !group)
          AprsDetailItem(
            l10n.meshDetailTo,
            _meshTitle(MeshCoreKind.user, m.peer),
          ),
        if (senderKey != null)
          AprsDetailItem(l10n.meshPublicKey, senderKey)
        else if (!m.outgoing && !group)
          AprsDetailItem(l10n.meshDetailKeyPrefix, m.peer),
        AprsDetailItem(l10n.meshDetailTime, fmt(m.time)),
        if (m.senderTime > 0)
          AprsDetailItem(
            l10n.meshDetailSenderTime,
            fmt(DateTime.fromMillisecondsSinceEpoch(m.senderTime * 1000)),
          ),
        if (!m.outgoing)
          AprsDetailItem(
            l10n.meshDetailRoute,
            hops == null ? l10n.meshDirect : l10n.meshHops(hops),
          ),
        if (!m.outgoing && group)
          AprsDetailItem(
            l10n.meshDetailRegionScope,
            m.regionScoped == null
                ? l10n.meshRegionScopeUnknown
                : m.regionScoped!
                ? l10n.meshRegionScopedUnknown(
                    '0x${m.regionScopeCode ?? '????'}',
                  )
                : l10n.meshRegionUnscoped,
          ),
        if (m.snr != null)
          AprsDetailItem('SNR', '${m.snr!.toStringAsFixed(2)} dB'),
        AprsDetailItem(l10n.meshDetailDelivery, state),
        if (m.outgoing) AprsDetailItem(l10n.meshRetries, '${m.retryCount}'),
        if (m.outgoing && m.kind == MeshCoreKind.group)
          AprsDetailItem(l10n.meshHeardRepeats, '${m.repeatCount}'),
        if (m.roundTripMs != null) AprsDetailItem('RTT', '${m.roundTripMs} ms'),
        if (m.pathBytes != null)
          AprsDetailItem(l10n.meshDetailRoute, bytesToHex(m.pathBytes!)),
        if (m.error != null) AprsDetailItem(l10n.meshStatusError, m.error!),
        AprsDetailItem(
          l10n.meshDetailLength,
          l10n.meshDetailBytes(utf8Length(m.text)),
        ),
        AprsDetailItem(l10n.meshDetailMessage, m.text),
      ],
    );
  }

  Future<void> _onMeshContextMenu(ChatMessage message, Offset position) async {
    final m = message.tag;
    if (m is! MeshCoreMessage) return;
    final l10n = AppLocalizations.of(context);
    final replyName = m.sender.trim();
    final canReply =
        ChatMessage.leadingMention('@[$replyName] ')?.name == replyName;
    final blockId = m.kind == MeshCoreKind.group ? m.sender : m.peer;
    final canBlock =
        !m.outgoing &&
        MeshCoreBlockedStation.isValidIdentity(m.kind, blockId) &&
        !_blocks.contains(m.kind, blockId);
    final canResend =
        m.outgoing && m.state == MeshCoreDelivery.failed && _meshConnected;
    final canReact =
        !m.outgoing &&
        !m.isReaction &&
        _meshConnected &&
        (m.kind != MeshCoreKind.group ||
            (m.sender.isNotEmpty &&
                !m.sender.contains(']') &&
                !m.sender.contains('\n') &&
                !m.sender.contains('\r') &&
                !m.sender.contains('@[')));
    // Offer to add the sender only when they are not a contact yet and their
    // key can be found (always for direct messages).
    final senderPeer = _meshSenderPeer(m);
    final canAddContact =
        senderPeer != null &&
        !_meshBook.containsKey(senderPeer) &&
        (m.kind == MeshCoreKind.user || _meshKeyForPeer(senderPeer) != null);
    final value = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy,
        position.dx,
        position.dy,
      ),
      items: [
        if (!HostBridge.isHosted && canReact) const _MeshReactionMenuEntry(),
        PopupMenuItem(value: 'details', child: Text(l10n.aprsDetails)),
        PopupMenuItem(value: 'copy', child: Text(l10n.aprsCopyMessage)),
        if (!HostBridge.isHosted && canBlock)
          PopupMenuItem(value: 'block', child: Text(l10n.meshBlockStation)),
        if (!HostBridge.isHosted && m.kind == MeshCoreKind.group && !m.outgoing)
          PopupMenuItem(
            value: 'reply',
            enabled: canReply,
            child: Text(l10n.meshReply),
          ),
        if (!HostBridge.isHosted && canResend)
          PopupMenuItem(value: 'resend', child: Text(l10n.meshResend)),
        if (!HostBridge.isHosted && canAddContact)
          PopupMenuItem(value: 'addContact', child: Text(l10n.aprsAddContact)),
        if (_meshCallsignFor(m) != null)
          PopupMenuItem(value: 'lookup', child: Text(l10n.callsignLookup)),
      ],
    );
    if (!mounted) return;
    switch (value) {
      case 'details':
        _showMeshDetails(m);
      case 'lookup':
        CallsignLookupDialog.show(
          context,
          initialCallsign: _meshCallsignFor(m),
        );
      case 'copy':
        await Clipboard.setData(ClipboardData(text: m.text));
      case 'reply':
        _prepareMeshReply(m, replyName);
      case _MeshReactionMenuEntry.more:
        await _reactToMeshMessage(m);
      case final String emoji
          when _MeshReactionMenuEntry.emojis.contains(emoji):
        await _reactToMeshMessage(m, emoji: emoji);
      case 'block':
        if (m.radioKey != _radioKey) {
          _showMeshActionFailure(l10n.meshWrongRadio);
          return;
        }
        final result = await requestMeshCore(
          'setStationBlocked',
          'MeshCoreSetStationBlocked',
          {
            'radioKey': m.radioKey,
            'kind': m.kind,
            'id': blockId,
            'name': m.sender.trim().isEmpty ? blockId : m.sender.trim(),
            'blocked': true,
          },
        );
        if (result['ok'] != true) {
          _showMeshActionFailure(
            result['error'] ?? 'Unexpected MeshCore reply',
          );
        }
      case 'resend':
        _broker.dispatch(
          deviceId: meshCoreDeviceId,
          name: 'MeshCoreResend',
          data: {'id': m.id, 'radioKey': m.radioKey},
          store: false,
        );
      case 'addContact':
        await _editMeshContact(senderPeer!);
    }
  }

  Future<void> _reactToMeshMessage(
    MeshCoreMessage message, {
    String? emoji,
  }) async {
    if (!_meshConnected ||
        message.radioKey != _radioKey ||
        message.peer.isEmpty ||
        (emoji == null && _meshEmojiButtonKey.currentContext == null)) {
      _showMeshActionFailure(AppLocalizations.of(context).meshWrongRadio);
      return;
    }
    final selectedEmoji =
        emoji ??
        await showMeshCoreEmojiPicker(context, anchorKey: _meshEmojiButtonKey);
    if (selectedEmoji == null || !mounted) return;
    if (!_meshConnected || message.radioKey != _radioKey) {
      _showMeshActionFailure(AppLocalizations.of(context).meshWrongRadio);
      return;
    }
    final result = await requestMeshCore(
      message.kind == MeshCoreKind.group ? 'sendGroup' : 'sendDirect',
      message.kind == MeshCoreKind.group
          ? 'MeshCoreSendGroup'
          : 'MeshCoreSendDirect',
      {
        'peer': message.peer,
        'text': MeshCoreReactionCodec.build(message, selectedEmoji),
        'radioKey': message.radioKey,
        'isReaction': true,
      },
    );
    if (!mounted || result['ok'] == true) return;
    _showMeshActionFailure(
      result['error']?.toString() ?? 'Unexpected MeshCore reply',
    );
  }

  void _prepareMeshReply(MeshCoreMessage message, String sender) {
    final l10n = AppLocalizations.of(context);
    if (message.radioKey != _radioKey) {
      _showMeshActionFailure(l10n.meshWrongRadio);
      return;
    }
    if (_selectedMesh != message.conversationKey) {
      _showMeshActionFailure(l10n.meshReplyConversationChanged);
      return;
    }
    final draft = _meshController.text;
    final mention = ChatMessage.leadingMention(draft);
    var body = mention == null ? draft : draft.substring(mention.end);
    if (mention != null && body.startsWith(' ')) body = body.substring(1);
    final text = '@[$sender] $body';
    _meshController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    final radio = _radioKey;
    final conversation = _selectedMesh;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !_meshConnected ||
          radio != _radioKey ||
          conversation != _selectedMesh) {
        return;
      }
      _meshFocusNode.requestFocus();
      _meshController.selection = TextSelection.collapsed(
        offset: _meshController.text.length,
      );
    });
  }

  Widget _buildMeshContent(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sel = _selectedMeshParts;
    final messages = [
      for (final m in _historyMode ? _historyMessages : _meshMessages)
        if (sel != null &&
            m.kind == sel.kind &&
            m.peer == sel.peer &&
            !_blocks.blocks(m))
          _meshToChat(m, l10n),
    ];
    return Column(
      children: [
        if (_historyMode)
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _historySearch,
                  decoration: InputDecoration(
                    hintText: l10n.meshSearchHint,
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onEditingComplete: () {
                    _historySearch.value = _historySearch.value.copyWith(
                      selection: TextSelection.collapsed(
                        offset: _historySearch.text.length,
                      ),
                      composing: TextRange.empty,
                    );
                  },
                  onSubmitted: (_) => _queryHistory(),
                ),
              ),
              IconButton(
                onPressed: () => _queryHistory(),
                icon: const Icon(Icons.search),
              ),
              IconButton(
                onPressed: () {
                  setState(_resetHistory);
                  _scheduleRead();
                },
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        if (_historyMode && _historyLoading) const LinearProgressIndicator(),
        if (_historyMode && !_historyLoading && _historyMessages.isEmpty)
          Text(l10n.meshNoResults),
        if (_historyMode && _historyMore)
          TextButton(
            onPressed: _historyLoading ? null : () => _queryHistory(more: true),
            child: Text(l10n.meshLoadOlder),
          ),
        if (!HostBridge.isHosted && !_meshConnected)
          MaterialBanner(
            content: Text(l10n.meshNotConnected),
            actions: [
              TextButton(
                onPressed: () => showMeshCoreConnectionDialog(context),
                child: Text(l10n.meshConnectionMenu),
              ),
            ],
          ),
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: ChatWidget(
                  messages: messages,
                  composer: sel != null && _meshConnected
                      ? (focusNode: _meshFocusNode, controller: _meshController)
                      : null,
                  composerAutofocusTarget: _selectedMesh,
                  onMessageContextMenu: _onMeshContextMenu,
                  onMessageDoubleTap: (msg) {
                    final m = msg.tag;
                    if (m is! MeshCoreMessage) return;
                    _showMeshDetails(m);
                  },
                ),
              ),
              if (sel != null && sel.kind == MeshCoreKind.user)
                _buildMeshAvatarOverlay(sel.peer),
              if (!HostBridge.isHosted &&
                  sel?.kind == MeshCoreKind.group &&
                  _meshChannelByKey(sel!.peer) != null)
                Positioned(
                  top: 12,
                  right: 12,
                  width: 40,
                  height: 40,
                  child: _buildChannelActionsMenu(sel.peer, _radioKey),
                ),
            ],
          ),
        ),
        if (sel != null) _buildMeshInputPanel(l10n),
      ],
    );
  }

  /// Corner avatar for a MeshCore user conversation (same look as the APRS
  /// one). Tapping it edits the contact, or adds it to the address book.
  Widget _buildMeshAvatarOverlay(String peer) {
    final scheme = Theme.of(context).colorScheme;
    const double corner = 104;
    final hasActions =
        !HostBridge.isHosted && _meshContactByPrefix(peer) != null;
    return Positioned(
      top: 0,
      right: 0,
      child: SizedBox(
        width: hasActions ? 152 : corner,
        height: corner,
        child: Stack(
          children: [
            Positioned(
              top: 0,
              right: 0,
              width: corner,
              height: corner,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: ContactCornerTrianglePainter(
                    scheme.surfaceContainerHigh,
                  ),
                ),
              ),
            ),
            if (hasActions)
              Positioned(
                top: 20,
                right: 84,
                width: 40,
                height: 40,
                child: _buildContactActionsMenu(peer, _radioKey),
              ),
            Positioned(
              top: 8,
              right: 8,
              child: Tooltip(
                message: _meshTitle(MeshCoreKind.user, peer),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: HostBridge.isHosted
                      ? null
                      : () => _editMeshContact(peer),
                  child: _meshUserAvatar(peer, radius: 32),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _insertMeshEmoji() async {
    final conversation = _selectedMesh;
    final radio = _radioKey;
    final beforePicker = _meshController.value;
    final emoji = await showMeshCoreEmojiPicker(
      context,
      anchorKey: _meshEmojiButtonKey,
    );
    if (emoji == null ||
        !mounted ||
        !_meshConnected ||
        conversation != _selectedMesh ||
        radio != _radioKey) {
      return;
    }

    final draft = _meshController.value;
    final selection = draft.text == beforePicker.text
        ? beforePicker.selection
        : draft.selection;
    final hasSelection =
        selection.isValid && selection.end <= draft.text.length;
    final start = hasSelection ? selection.start : draft.text.length;
    final end = hasSelection ? selection.end : start;
    _meshController.value = TextEditingValue(
      text: draft.text.replaceRange(start, end, emoji),
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
    _meshFocusNode.requestFocus();
  }

  Widget _buildMeshInputPanel(AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    final left = _meshBytesLeft;
    return Container(
      constraints: const BoxConstraints(minHeight: 50),
      decoration: BoxDecoration(color: scheme.surfaceContainerHigh),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 34),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                border: Border.all(color: scheme.onSurfaceVariant),
                borderRadius: BorderRadius.circular(4),
              ),
              child: TextField(
                controller: _meshController,
                focusNode: _meshFocusNode,
                selectAllOnFocus: false,
                enabled: _meshConnected,
                style: const TextStyle(fontSize: 14),
                textAlignVertical: TextAlignVertical.center,
                decoration: InputDecoration(
                  hintText: _meshConnected
                      ? l10n.meshTypeMessage
                      : l10n.meshNotConnected,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                ),
                onSubmitted: (_) => _sendMesh(),
              ),
            ),
          ),
          IconButton(
            key: _meshEmojiButtonKey,
            onPressed: _meshConnected ? _insertMeshEmoji : null,
            tooltip: l10n.meshInsertEmoji,
            icon: const Icon(Icons.emoji_emotions_outlined),
          ),
          if (left < 40) ...[
            const SizedBox(width: 8),
            Text(
              l10n.meshBytesLeft(left),
              style: TextStyle(
                fontSize: 12,
                color: left < 0 ? scheme.error : scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(width: 8),
          SizedBox(
            height: 34,
            child: ElevatedButton(
              onPressed: _canSendMesh ? _sendMesh : null,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              child: const Icon(Icons.send, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMeshStatusIcon() {
    final l10n = AppLocalizations.of(context);
    final (Color color, String tip) = switch (_meshState) {
      MeshCoreState.connected => (Colors.green, l10n.meshStatusConnected),
      MeshCoreState.error => (Colors.red, l10n.meshStatusError),
      MeshCoreState.disconnected => (
        Theme.of(context).colorScheme.outline,
        l10n.meshStatusDisconnected,
      ),
      _ => (Colors.orange, l10n.meshStatusConnecting),
    };
    return Tooltip(
      message: 'MeshCore: $tip',
      child: InkWell(
        onTap: HostBridge.isHosted
            ? null
            : () => showMeshCoreConnectionDialog(context),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(Icons.hub, size: 20, color: color),
        ),
      ),
    );
  }

  Widget _buildMeshConversationTile(_MeshConversation c) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final group = c.kind == MeshCoreKind.group;
    final unread = _unread[c.key] ?? 0;
    final preview = c.lastMessage.isEmpty
        ? ''
        : (c.lastFromMe ? '→ ${c.lastMessage}' : c.lastMessage);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onSecondaryTapUp: HostBridge.isHosted
          ? null
          : (details) => _onConversationContextMenu(c, details.globalPosition),
      onLongPressStart: HostBridge.isHosted
          ? null
          : (details) => _onConversationContextMenu(c, details.globalPosition),
      child: ListTile(
        selected: _selectedMesh == c.key,
        selectedTileColor: scheme.primaryContainer.withValues(alpha: 0.4),
        leading: Badge(
          isLabelVisible: unread > 0,
          backgroundColor: Colors.red.shade700,
          textColor: Colors.white,
          label: Semantics(
            label: l10n.meshUnreadCount(unread),
            excludeSemantics: true,
            child: Text('$unread'),
          ),
          child: group
              ? CircleAvatar(
                  backgroundColor: scheme.tertiaryContainer,
                  child: Icon(Icons.groups, color: scheme.onTertiaryContainer),
                )
              : _meshUserAvatar(c.peer),
        ),
        title: Text(
          c.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: preview.isEmpty
            ? null
            : Text(preview, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (c.lastTime != null)
              Text(
                conversationRelativeTimeShort(c.lastTime!),
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            Text(
              group ? l10n.meshGroup : l10n.meshUserShort,
              style: TextStyle(fontSize: 10, color: scheme.tertiary),
            ),
          ],
        ),
        onTap: () => _openMeshConversation(c.key),
      ),
    );
  }

  void _showMeshActionFailure(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).meshActionFailed('$error')),
      ),
    );
  }

  Future<void> _changeChatVisibility(
    String key,
    bool hidden,
    String radio,
  ) async {
    if (radio != _radioKey) {
      _showMeshActionFailure(AppLocalizations.of(context).meshWrongRadio);
      return;
    }
    final separator = key.indexOf(':');
    final result = await requestMeshCore(
      'setConversationHidden',
      'MeshCoreSetConversationHidden',
      {
        'radioKey': radio,
        'kind': key.substring(0, separator),
        'peer': key.substring(separator + 1),
        'hidden': hidden,
      },
    );
    if (result['ok'] != true) {
      _showMeshActionFailure(result['error'] ?? 'Unexpected MeshCore reply');
    }
  }

  Future<void> _onConversationContextMenu(
    _MeshConversation conversation,
    Offset position,
  ) async {
    final l10n = AppLocalizations.of(context);
    final radio = _radioKey;
    final action = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy,
        position.dx,
        position.dy,
      ),
      items: [
        PopupMenuItem(
          value: 'hide',
          enabled: radio.isNotEmpty,
          child: Text(l10n.meshHideChat),
        ),
        if (conversation.kind == MeshCoreKind.group)
          PopupMenuItem(
            value: 'remove',
            enabled:
                _meshConnected && _meshChannelByKey(conversation.peer) != null,
            child: Text(l10n.meshRemoveGroup),
          ),
      ],
    );
    if (!mounted || action == null) return;
    if (radio != _radioKey) {
      _showMeshActionFailure(l10n.meshWrongRadio);
      return;
    }
    if (action == 'remove') {
      await _removeMeshGroup(peer: conversation.peer);
    } else {
      final confirmed = await DialogHelper.showConfirmDialog(
        context,
        title: l10n.meshHideChat,
        message: l10n.meshHideChatPrompt,
        okText: l10n.meshHideChat,
      );
      if (!mounted || !confirmed) return;
      await _changeChatVisibility(conversation.key, true, radio);
    }
  }

  ChatMessage _meshExportMessage(MeshCoreMessage m) {
    final title = _meshTitle(m.kind, m.peer);
    final group = m.kind == MeshCoreKind.group;
    final self = _meshSelfName.isEmpty ? null : _meshSelfName;
    return _withDetails(
      _meshToChat(m, AppLocalizations.of(context)),
      CommsMessageDetails(
        encoding: 'MeshCore',
        time: m.time,
        channel: group ? title : 'Direct',
        isReceived: !m.outgoing,
        source: m.outgoing ? (self ?? m.sender) : (group ? m.sender : title),
        destination: m.outgoing ? title : (group ? title : self),
        text: m.text,
      ),
    );
  }

  ChatMessage _withDetails(ChatMessage m, CommsMessageDetails details) =>
      ChatMessage(
        id: m.id,
        route: m.route,
        senderCallsign: m.senderCallsign,
        message: m.message,
        time: m.time,
        isSender: m.isSender,
        authState: m.authState,
        latitude: m.latitude,
        longitude: m.longitude,
        tag: details,
      );

  Future<void> _removeMeshGroup({required String peer}) async {
    final radioKey = _radioKey;
    final l10n = AppLocalizations.of(context);
    final confirmed = await DialogHelper.showConfirmDialog(
      context,
      title: l10n.meshRemoveGroup,
      message: l10n.meshRemoveGroupPrompt(_meshTitle(MeshCoreKind.group, peer)),
      okText: l10n.commonRemove,
    );
    if (!confirmed || !mounted) return;
    if (radioKey != _radioKey) {
      _showMeshActionFailure(l10n.meshWrongRadio);
      return;
    }
    final result = await requestMeshCore(
      'removeChannel',
      'MeshCoreRemoveChannel',
      {'peer': peer, 'radioKey': radioKey},
    );
    if (!mounted) return;
    if (result['ok'] != true) {
      _showMeshActionFailure(result['error'] ?? 'Unexpected MeshCore reply');
    } else if (radioKey == _radioKey &&
        _selectedMesh == '${MeshCoreKind.group}:$peer') {
      _closeConversation();
    }
  }

  Future<void> _manageRadio() async {
    final radio = _radioKey;
    final conversation = await showMeshCoreManageDialog(context);
    if (mounted && conversation != null && radio == _radioKey) {
      _openMeshConversation(conversation);
    }
  }

  Future<void> _runChannelAction(
    _ChannelAction action,
    String peer,
    String radio,
  ) async {
    final l10n = AppLocalizations.of(context);
    if (radio != _radioKey) {
      _showMeshActionFailure(l10n.meshWrongRadio);
      return;
    }
    if (!_meshConnected) {
      _showMeshActionFailure(l10n.meshNotConnected);
      return;
    }
    final channel = _meshChannelByKey(peer);
    final index = channel?['index'];
    if (channel == null || index is! int) {
      _showMeshActionFailure(l10n.meshErrorInvalidChannelIndex);
      return;
    }
    final request = {'index': index, 'radioKey': radio};
    switch (action) {
      case _ChannelAction.edit:
        final edited = await showMeshCoreEditGroupDialog(context, index, radio);
        if (mounted &&
            edited != null &&
            radio == _radioKey &&
            _selectedMesh == 'group:$peer') {
          _openMeshConversation('group:$edited');
        }
      case _ChannelAction.remove:
        await _removeMeshGroup(peer: peer);
      case _ChannelAction.floodScope:
        final scope = await showMeshCoreChannelFloodScopeDialog(
          context,
          channel,
          allowUnscoped: _firmwareVersionCode >= 12,
        );
        if (!mounted || scope == null) return;
        if (radio != _radioKey) {
          _showMeshActionFailure(l10n.meshWrongRadio);
          return;
        }
        if (_meshChannelByKey(peer)?['index'] != index) {
          _showMeshActionFailure(l10n.meshErrorInvalidChannelIndex);
          return;
        }
        final result = await requestMeshCore(
          'setChannelFloodScope',
          'MeshCoreSetChannelFloodScope',
          {...request, ...scope},
        );
        if (mounted && result['ok'] != true) {
          _showMeshActionFailure(
            result['error'] ?? 'Unexpected MeshCore reply',
          );
        }
      case _ChannelAction.copyLink:
      case _ChannelAction.qr:
        final result = await requestMeshCore(
          'channelDetails',
          'MeshCoreChannelDetails',
          request,
        );
        if (!mounted) return;
        if (result['ok'] != true) {
          _showMeshActionFailure(
            result['error'] ?? 'Unexpected MeshCore reply',
          );
          return;
        }
        if (radio != _radioKey) {
          _showMeshActionFailure(l10n.meshWrongRadio);
          return;
        }
        await shareMeshCoreChannel(
          context,
          result['data'] as Map,
          showQr: action == _ChannelAction.qr,
        );
    }
  }

  Widget _buildChannelActionsMenu(String peer, String radio) {
    final l10n = AppLocalizations.of(context);
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      child: PopupMenuButton<_ChannelAction>(
        tooltip: l10n.meshChannelActions,
        icon: const Icon(Icons.more_horiz, size: 22),
        onSelected: (action) => _runChannelAction(action, peer, radio),
        itemBuilder: (_) => [
          for (final (action, label, icon) in [
            (_ChannelAction.qr, l10n.meshShowChannelQr, Icons.qr_code),
            (_ChannelAction.copyLink, l10n.meshCopyLink, Icons.link),
            (_ChannelAction.edit, l10n.commonEdit, Icons.edit_outlined),
            if (_firmwareVersionCode >= 8)
              (_ChannelAction.floodScope, l10n.meshRegionScope, Icons.public),
            (_ChannelAction.remove, l10n.meshRemoveGroup, Icons.delete_outline),
          ])
            PopupMenuItem(
              value: action,
              enabled: _meshConnected,
              child: Row(
                children: [
                  Icon(icon, size: 18),
                  const SizedBox(width: 12),
                  Flexible(child: Text(label)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _runContactAction(
    _ContactAction action,
    String peer,
    String radio,
  ) async {
    final l10n = AppLocalizations.of(context);
    if (radio != _radioKey) {
      _showMeshActionFailure(l10n.meshWrongRadio);
      return;
    }
    final contact = _meshContactByPrefix(peer);
    if (contact == null) {
      _showMeshActionFailure(l10n.meshWrongRadio);
      return;
    }
    final key = '${contact['key']}';
    Future<void> request(String op, String name) async {
      if (!_meshConnected) {
        _showMeshActionFailure(l10n.meshNotConnected);
        return;
      }
      final result = await requestMeshCore(op, name, {
        'key': key,
        'radioKey': radio,
      });
      if (mounted && result['ok'] != true) {
        _showMeshActionFailure(result['error'] ?? 'Unexpected MeshCore reply');
      }
    }

    switch (action) {
      case _ContactAction.qr:
        await showMeshCoreLinkQr(
          context,
          MeshCoreContact.fromJson(contact).link,
        );
      case _ContactAction.copyLink:
        await Clipboard.setData(
          ClipboardData(text: MeshCoreContact.fromJson(contact).link),
        );
      case _ContactAction.edit:
        await _editMeshContact(peer);
      case _ContactAction.routing:
        await showMeshCoreRoutingDialog(context, key);
      case _ContactAction.save:
        await request('saveContact', 'MeshCoreSaveContact');
      case _ContactAction.broadcast:
        await request('shareContact', 'MeshCoreShareContact');
      case _ContactAction.block:
        final blocked = _blocks.contains(MeshCoreKind.user, peer);
        final result = await requestMeshCore(
          'setStationBlocked',
          'MeshCoreSetStationBlocked',
          {
            'radioKey': radio,
            'kind': MeshCoreKind.user,
            'id': peer,
            'name': _meshTitle(MeshCoreKind.user, peer),
            'blocked': !blocked,
          },
        );
        if (mounted && result['ok'] != true) {
          _showMeshActionFailure(
            result['error'] ?? 'Unexpected MeshCore reply',
          );
        }
      case _ContactAction.remove:
        final confirmed = await DialogHelper.showConfirmDialog(
          context,
          title: l10n.commonRemove,
          message: l10n.meshRemoveRadioContactPrompt,
          okText: l10n.commonRemove,
        );
        if (!mounted || !confirmed) return;
        if (radio != _radioKey) {
          _showMeshActionFailure(l10n.meshWrongRadio);
          return;
        }
        await request('removeContact', 'MeshCoreRemoveContact');
    }
  }

  Widget _buildContactActionsMenu(String peer, String radio) {
    final l10n = AppLocalizations.of(context);
    final contact = _meshContactByPrefix(peer);
    final onDevice = contact?['onDevice'] == true;
    final blocked = _blocks.contains(MeshCoreKind.user, peer);
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      child: PopupMenuButton<_ContactAction>(
        tooltip: l10n.meshContactActions,
        icon: const Icon(Icons.more_horiz, size: 22),
        onSelected: (action) => _runContactAction(action, peer, radio),
        itemBuilder: (_) => [
          for (final (action, label, icon, enabled) in [
            (_ContactAction.qr, l10n.meshShowChannelQr, Icons.qr_code, true),
            (_ContactAction.copyLink, l10n.meshCopyLink, Icons.link, true),
            (_ContactAction.edit, l10n.commonEdit, Icons.edit_outlined, true),
            (_ContactAction.routing, l10n.meshRouting, Icons.alt_route, true),
            if (onDevice)
              (
                _ContactAction.broadcast,
                l10n.meshBroadcastContact,
                Icons.campaign_outlined,
                _meshConnected,
              )
            else
              (
                _ContactAction.save,
                l10n.meshSaveToRadio,
                Icons.save_outlined,
                _meshConnected,
              ),
            (
              _ContactAction.block,
              blocked ? l10n.meshUnblockStation : l10n.meshBlockStation,
              blocked ? Icons.undo : Icons.block,
              MeshCoreBlockedStation.isValidIdentity(MeshCoreKind.user, peer),
            ),
            if (onDevice)
              (
                _ContactAction.remove,
                l10n.commonRemove,
                Icons.delete_outline,
                _meshConnected,
              ),
          ])
            PopupMenuItem(
              value: action,
              enabled: enabled,
              child: Row(
                children: [
                  Icon(icon, size: 18),
                  const SizedBox(width: 12),
                  Flexible(child: Text(label)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _clearMessages() async {
    final l10n = AppLocalizations.of(context);
    final sel = _selectedMeshParts;
    final radioKey = _radioKey;
    final confirmed = await DialogHelper.showConfirmDialog(
      context,
      title: l10n.tabClear,
      message: sel != null ? l10n.aprsClearContactPrompt : l10n.meshClearPrompt,
      okText: l10n.tabClear,
    );
    if (!confirmed || !mounted) return;
    _broker.dispatch(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreClearMessages',
      data: {'kind': sel?.kind, 'peer': sel?.peer, 'radioKey': radioKey},
      store: false,
    );
  }

  Future<void> _exportVisibleMessages(CommsExportFormat format) async {
    if (!_hasContent) return;
    final sel = _selectedMeshParts;
    final messages = [
      for (final m in _meshMessages)
        if (sel != null && m.kind == sel.kind && m.peer == sel.peer)
          _meshExportMessage(m),
    ];
    if (messages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).commsNoMessagesToSave),
        ),
      );
      return;
    }
    await saveMessagesToFile(context, messages, format, 'meshcore');
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 720;
        final scheme = Theme.of(context).colorScheme;
        final handlesBack = isTabVisible && !wide && _hasContent;
        final content = Column(
          children: [
            _buildHeader(wide: wide),
            Expanded(
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(width: 320, child: _buildMessengerList()),
                        const VerticalDivider(width: 1),
                        Expanded(
                          child: _hasContent
                              ? _buildMeshContent(context)
                              : Center(
                                  child: Text(
                                    AppLocalizations.of(
                                      context,
                                    ).aprsSelectConversation,
                                    style: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    )
                  : _hasContent
                  ? _buildMeshContent(context)
                  : _buildMessengerList(),
            ),
          ],
        );
        return PopScope(
          canPop: !handlesBack,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop && handlesBack) _closeConversation();
          },
          child: content,
        );
      },
    );
  }

  Widget _buildHeader({required bool wide}) {
    final l10n = AppLocalizations.of(context);
    final sel = _selectedMeshParts;
    final title = sel == null
        ? 'MeshCore'
        : 'MeshCore - ${_meshTitle(sel.kind, sel.peer)}';
    return Container(
      height: 40,
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: !wide && _hasContent ? _closeConversation : null,
              child: Row(
                children: [
                  if (!wide && _hasContent) ...[
                    const Icon(Icons.arrow_back, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _buildMeshStatusIcon(),
          PopupMenuButton<String>(
            child: const TabMenuIcon(),
            itemBuilder: (_) => [
              if (!HostBridge.isHosted) ...[
                PopupMenuItem(
                  value: 'connection',
                  child: Text(l10n.meshConnectionMenu),
                ),
                PopupMenuItem(value: 'manage', child: Text(l10n.meshManage)),
                PopupMenuItem(value: 'tools', child: Text(l10n.meshRadioTools)),
                PopupMenuItem(
                  value: 'search',
                  enabled: _hasContent,
                  child: Text(l10n.meshHistorySearch),
                ),
                const PopupMenuDivider(),
              ],
              PopupMenuItem(
                value: 'csv',
                enabled: _hasContent,
                child: Text(l10n.commsExportCsv),
              ),
              PopupMenuItem(
                value: 'txt',
                enabled: _hasContent,
                child: Text(l10n.commsExportTxt),
              ),
              if (!HostBridge.isHosted)
                PopupMenuItem(
                  value: 'clear',
                  enabled: _hasContent,
                  child: Text(l10n.tabClear),
                ),
              if (windowService.canDetach)
                PopupMenuItem(value: 'detach', child: Text(l10n.tabDetach)),
            ],
            onSelected: (value) {
              switch (value) {
                case 'connection':
                  showMeshCoreConnectionDialog(context);
                case 'manage':
                  _manageRadio();
                case 'search':
                  setState(() => _historyMode = true);
                  _queryHistory();
                case 'tools':
                  showMeshCoreToolsDialog(context);
                case 'csv':
                  _exportVisibleMessages(CommsExportFormat.csv);
                case 'txt':
                  _exportVisibleMessages(CommsExportFormat.txt);
                case 'clear':
                  _clearMessages();
                case 'detach':
                  windowService.createWindow('meshcore');
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMessengerList() {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final conversations = _buildMeshConversations()
      ..sort((a, b) {
        if (a.lastTime != null && b.lastTime != null) {
          return b.lastTime!.compareTo(a.lastTime!);
        }
        if (a.lastTime != null) return -1;
        if (b.lastTime != null) return 1;
        return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      });
    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            itemCount: conversations.length,
            separatorBuilder: (_, _) =>
                Divider(height: 1, color: scheme.outlineVariant),
            itemBuilder: (_, index) =>
                _buildMeshConversationTile(conversations[index]),
          ),
        ),
        if (!HostBridge.isHosted) ...[
          Divider(height: 1, color: scheme.outlineVariant),
          Container(
            height: 50,
            color: scheme.surfaceContainerHigh,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            alignment: Alignment.centerLeft,
            child: PopupMenuButton<bool>(
              tooltip: '',
              onSelected: _addMeshConversation,
              itemBuilder: (_) => [
                PopupMenuItem(value: false, child: Text(l10n.meshUserShort)),
                PopupMenuItem(value: true, child: Text(l10n.meshGroup)),
              ],
              child: ElevatedButton(
                onPressed: null,
                style: ElevatedButton.styleFrom(
                  disabledBackgroundColor: scheme.primary,
                  disabledForegroundColor: scheme.onPrimary,
                ),
                child: Text(l10n.commonAddEllipsis),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
