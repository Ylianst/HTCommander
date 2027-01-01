import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'tab_visibility.dart';
import 'package:flutter/services.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:url_launcher/url_launcher.dart';
import 'chat_widget.dart';
import 'contact_avatar.dart';
import 'ota_message_body.dart';
import 'find_message_body.dart';
import '../aprs/find.dart';
import '../aprs/ota.dart';
import '../dialogs/aprs_configuration_dialog.dart';
import '../dialogs/aprs_outbox_dialog.dart';
import '../dialogs/aprs_observations_dialog.dart';
import '../aprs/aprs_outbox.dart';
import '../aprs/aprs_link_policy.dart';
import '../dialogs/aprs_details_dialog.dart';
import '../dialogs/aprs_bulletin_dialog.dart';
import '../dialogs/aprs_sms_dialog.dart';
import '../dialogs/aprs_weather_dialog.dart';
import '../dialogs/dialog_utils.dart';
import '../dialogs/aprs_location_dialog.dart';
import '../dialogs/edit_beacon_settings_dialog.dart';
import '../dialogs/software_beacon_dialog.dart';
import '../handlers/software_beacon_config.dart';
import '../handlers/software_beacon_handler.dart';
import '../dialogs/digipeater_dialog.dart';
import '../dialogs/meshcore_emoji_picker.dart';
import '../dialogs/add_station_dialog.dart';
import '../dialogs/callsign_lookup_dialog.dart';
import '../l10n/app_localizations.dart';
import '../services/window_service.dart';
import '../services/data_broker.dart';
import '../services/data_broker_client.dart';
import '../services/host_bridge.dart';
import '../winlink/winlink_utils.dart';
import '../aprs/aprs_conversation.dart';
import '../aprs/aprs_bulletin.dart';
import '../aprs/aprs_events.dart';
import '../aprs/aprs_packet.dart';
import '../aprs/aprs_symbols.dart';
import '../aprs/message_data.dart';
import '../aprs/packet_data_type.dart';
import '../models/radio_models.dart';
import '../models/station_info.dart';
import '../radio/radio_models.dart' as radio;
import '../radio/ax25_packet.dart';
import '../utils/channel_share.dart';
import '../utils/callsign_input_formatter.dart';
import '../utils/comms_export.dart';
import '../dialogs/message_details_dialog.dart' show CommsMessageDetails;

/// A configured APRS route (a display name plus a comma-separated path).
class _AprsRouteDef {
  final String name;
  final String path; // e.g. "APN000,WIDE1-1,WIDE2-2"
  const _AprsRouteDef(this.name, this.path);

  /// Route array in the form [name, dest, digi1, digi2, ...].
  List<String> toRouteArray() {
    final parts = path.split(',').where((p) => p.isNotEmpty).toList();
    return [name, ...parts];
  }
}

/// A single APRS chat entry. Holds the mutable display state that the C#
/// `ChatMessage` carried (image index, auth state, visibility) so we can update
/// delivery icons when ACK/REJ packets arrive.
class _AprsEntry {
  final int id;
  int? storedId;
  ChatMessage? message;
  final AprsPacket aprsPacket;
  final AX25Packet packet;
  String routingString;
  final String senderCallsign;
  final String messageText;
  final DateTime time;
  final bool sender;
  final String? messageId;
  final PacketDataType messageType;
  int imageIndex; // -1 none, 0 ack, 1 rej, 3 position
  final AuthState authState;
  double? latitude;
  double? longitude;
  bool visible;
  // Peer callsign for Messenger-mode conversation grouping: the addressee for
  // sent messages, or the sender for messages addressed to us. Null for
  // packets that don't belong to one of our direct conversations.
  final String? peerCallsign;

  _AprsEntry({
    required this.id,
    required this.aprsPacket,
    required this.packet,
    required this.routingString,
    required this.senderCallsign,
    required this.messageText,
    required this.time,
    required this.sender,
    required this.messageId,
    required this.messageType,
    required this.imageIndex,
    required this.authState,
    required this.visible,
    this.peerCallsign,
  });
}

/// A single Messenger-mode conversation: one peer callsign with its most recent
/// message preview. Contacts from the address book with no message history are
/// represented with an empty [lastMessage] and null [lastTime].
class _AprsConversation {
  final bool bulletin;
  final String callsign;
  final String? name;
  final String lastMessage;
  final DateTime? lastTime;
  final bool lastFromMe;

  const _AprsConversation({
    this.bulletin = false,
    required this.callsign,
    required this.name,
    required this.lastMessage,
    required this.lastTime,
    required this.lastFromMe,
  });
}

/// APRS tab - Automatic Packet Reporting System
class AprsTab extends StatefulWidget {
  const AprsTab({super.key});

  @override
  State<AprsTab> createState() => _AprsTabState();
}

class _AprsTabState extends State<AprsTab>
    with AutomaticKeepAliveClientMixin, TabVisibilityStateMixin {
  static const int _aprsDeviceId = 1;

  /// Bubble tint for packets gated in from the APRS-IS internet service. A
  /// softer periwinkle that stays in the blue family (visually related to RF
  /// traffic) while remaining easy to tell apart from RF messages at a glance.
  static const Color _internetColor = Color(0xFFAEB6E0);

  final DataBrokerClient _broker = DataBrokerClient();

  final List<_AprsEntry> _entries = [];
  List<ChatMessage> _messages = [];
  int _nextEntryId = 0;
  int _internetEntryCount = 0;
  int _rfEntryCount = 0;

  final TextEditingController _messageController = TextEditingController();
  final GlobalKey _emojiButtonKey = GlobalKey();
  List<AprsOutgoingMessage> _outbox = [];
  AprsSendMessageData? _pendingCompose;
  String? _pendingDraft;
  Timer? _pendingComposeTimer;
  AppLocalizations? _deliveryL10n;
  AprsLinkPolicy _messageLinkPolicy = AprsLinkPolicy.automatic;
  final TextEditingController _destinationController = TextEditingController(
    text: 'APRS',
  );
  final FocusNode _messageFocusNode = FocusNode();
  String _selectedDestination = 'APRS';
  bool _showAllMessages = false;
  bool _showAprsIs = true;
  bool _allowTransmit = true;
  bool _aprsIsEnabled = false;
  bool _aprsIsBulletins = false;
  bool _historicalLoaded = false;
  bool _aprsIsHistoricalLoaded = false;
  // A literal bound, not `1 << 32`: on the web, shifts wrap at 32 bits, so
  // `1 << 32` is 0 there and `nextInt(0)` throws a RangeError.
  final String _historyClientId =
      '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(0xFFFFFFFF)}';
  int _historySerial = 0;
  String? _historyRequestId;
  final Map<String, List<int>?> _historyBefore = {};
  final Set<String> _historyHasMore = {'rf', 'internet'};
  final List<String> _historyPending = [];
  bool _historyStarted = false;
  static const int _historyPageSize = 500;
  int _historyLimit = _historyPageSize;
  bool _historyLoading = false;
  String? _historyError;
  Timer? _historyTimeout;

  // The APRS tab shows a Signal-style conversation list by default. Selecting
  // "All Messages" opens the combined APRS feed ([_viewAllMessages]); selecting
  // a contact opens a per-contact conversation ([_selectedContact]). When both
  // are unset the conversation list is shown.
  bool _viewAllMessages = false;
  // Selected conversation peer (uppercased callsign). Null shows the list.
  String? _selectedContact;
  String? _selectedBulletin;
  Set<AprsPacket>? _bulletinUpdateCache;

  bool get _inBulletinView => _selectedBulletin != null;

  Set<AprsPacket> get _bulletinUpdates => _bulletinUpdateCache ??=
      aprsBulletinUpdates(_entries.map((e) => e.aprsPacket)).toSet();

  String _bulletinTitle(String key) {
    final parts = key.split(':');
    return '${parts[1]} - ${parts[2].isEmpty ? AppLocalizations.of(context).aprsBulletins : parts[2]}';
  }
  // Display names for APRS stations from the address book, keyed by callsign.
  Map<String, String> _contactNames = {};
  // Avatar overrides (chosen logo / custom image) keyed by uppercased callsign.
  Map<String, ({String? icon, String? image})> _contactAvatars = {};
  // Configured APRS route name for each contact, keyed by contact id. Empty or
  // missing means the contact has no route preference.
  Map<String, String> _contactRoutes = {};
  // Uppercased ids of SMS/phone contacts; messages to these route via the SMS
  // gateway instead of being addressed to the id directly.
  Set<String> _smsContacts = {};
  // Uppercased ids of all messenger-eligible address-book contacts (APRS + SMS),
  // shown in the conversation list even without message history.
  List<String> _addressBookIds = [];

  // Local station identity (from device 0).
  String _callsign = '';
  String _stationId = '';

  // Destinations shown in the combo box.
  List<String> _destinations = ['ALL', 'QST', 'CQ'];

  // APRS routes for digipeater paths.
  List<_AprsRouteDef> _aprsRoutes = [];
  int _selectedRouteIndex = 0;

  // Channel availability state for the missing-channel banner.
  bool _hasAprsChannel = false;
  bool _showMissingChannel = false;

  /// Latest lock state reported for each radio device id. While the radio the
  /// APRS tab would transmit on is locked to another usage (BBS, Terminal,
  /// Winlink, Torrent, ...) no APRS data may be sent.
  final Map<int, RadioLockState> _lockStates = {};

  // Beacon banner state.
  int _beaconInterval = 0; // seconds; 0 = off
  bool _beaconOnCurrentChannel = false;

  // Software beacon indicator state.
  SoftwareBeaconConfig _softwareBeacon = const SoftwareBeaconConfig();
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _broker.subscribe(
      deviceId: 1,
      name: 'StoredChatHistoryAvailable',
      callback: (_, _, _) {
        if (!mounted) return;
        setState(() {});
        _startHistory();
      },
    );
    _broker.subscribe(
      deviceId: 1,
      name: 'StoredChatHistoryPage',
      callback: _onStoredHistoryPage,
    );

    // Load persisted settings from device 0.
    _callsign = _broker.getValue<String>(0, 'CallSign', '') ?? '';
    final stationIdInt = _broker.getValue<int>(0, 'StationId', 0) ?? 0;
    _stationId = stationIdInt > 0 ? stationIdInt.toString() : '';
    _allowTransmit = (_broker.getValue<int>(0, 'AllowTransmit', 1) ?? 1) != 0;
    _aprsIsEnabled = (_broker.getValue<int>(0, 'AprsIsEnabled', 0) ?? 0) != 0;
    _aprsIsBulletins = (_broker.getValue<int>(0, 'AprsIsBulletins', 0) ?? 0) != 0;
    _showAllMessages =
        (_broker.getValue<int>(0, 'AprsShowTelemetry', 0) ?? 0) != 0;
    _showAprsIs = (_broker.getValue<int>(0, 'AprsShowAprsIs', 1) ?? 1) != 0;
    _selectedRouteIndex = _broker.getValue<int>(0, 'SelectedAprsRoute', 0) ?? 0;
    _parseAndSetRoutes(_broker.getValue<String>(0, 'AprsRoutes', '') ?? '');
    final savedDest = _broker.getValue<String>(0, 'AprsDestination', '') ?? '';
    if (savedDest.isNotEmpty) {
      _selectedDestination = savedDest;
      _destinationController.text = savedDest;
    }
    _loadStationDestinations();

    // Re-evaluate the send button enabled state as the user edits the fields.
    _destinationController.addListener(_onInputChanged);
    _messageController.addListener(_onInputChanged);
    _outbox = aprsOutboxSnapshot(_broker.getValueDynamic(1, 'AprsOutbox', []));
    _broker.subscribe(deviceId: 1, name: 'AprsOutbox', callback: (_, _, data) {
      if (!mounted) return;
      setState(() {
        _outbox = aprsOutboxSnapshot(data);
        for (final entry in _entries) {
          entry.message = null;
        }
        _rebuildMessages();
      });
    });
    _broker.subscribe(deviceId: 1, name: 'AprsMessageQueued', callback: (_, _, data) {
      if (!mounted || data is! Map || _pendingCompose == null) return;
      if (data['message'] == _pendingCompose!.message && data['destination'] == _pendingCompose!.destination &&
          data['policy'] == _pendingCompose!.policy.name) {
        _pendingComposeTimer?.cancel();
        if (_messageController.text == _pendingDraft) _messageController.clear();
        setState(() {
          _pendingCompose = null;
          _pendingDraft = null;
        });
      }
    });
    _broker.subscribe(deviceId: 1, name: 'AprsSendError', callback: _onAprsSendError);
    final lastError = _broker.getValueDynamic(1, 'AprsSendError');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _onAprsSendError(1, 'AprsSendError', lastError);
    });
    _broker.subscribe(deviceId: 1, name: 'AprsAuthenticatedDestinations',
      callback: (_, _, _) { if (mounted) setState(() {}); });

    // Subscribe to live APRS events.
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'AprsFrame',
      callback: _onAprsFrame,
    );
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'AprsPacketList',
      callback: _onAprsPacketList,
    );
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'AprsStoreReady',
      callback: _onAprsStoreReady,
    );

    // Clears made here or in another window (detached window, or the hosted
    // web page forwarding its clears to this desktop host).
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'ClearAprsPackets',
      callback: _onClearAprsPackets,
    );
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: clearAprsConversationEvent,
      callback: _onClearAprsConversation,
    );

    // Persisted internet (APRS-IS) history, served by the APRS-IS manager.
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'AprsIsPacketList',
      callback: _onAprsIsPacketList,
    );
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'AprsIsStoreReady',
      callback: _onAprsIsStoreReady,
    );

    // Keep the APRS-IS visibility filter in sync with the Map tab.
    _broker.subscribe(
      deviceId: 0,
      name: 'AprsShowAprsIs',
      callback: (_, _, data) {
        final show = (data is int ? data : 1) == 1;
        if (show == _showAprsIs || !mounted) return;
        setState(() {
          _showAprsIs = show;
          for (final e in _entries) {
            e.visible = _computeVisible(
              e.messageType,
              e.aprsPacket.fromAprsIs,
              e.sender,
            );
          }
        });
        _restartHistory();
      },
    );

    // Handle "Message this station" requests dispatched from the Map tab's
    // station context menu (device 0, key 'AprsMessageStation', data =
    // callsign). Opens a conversation in Messenger mode or pre-fills the
    // destination in the classic feed.
    _broker.subscribe(
      deviceId: 0,
      name: 'AprsMessageStation',
      callback: _onMessageStationRequested,
    );

    // Cloud push (HTCloudServer) asks us to open a sender's conversation when a
    // notification is tapped. The request may arrive before this tab is built
    // (the tap also switches to this tab), so it is sent as a retained signal:
    // handled live here for an already-open tab, and read once in initState
    // below for a freshly-built tab.
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'AprsOpenConversation',
      callback: _onOpenConversationRequested,
    );

    // Re-tapping the APRS tab icon while it is already active returns the view
    // to the conversation list.
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'AprsShowContactList',
      callback: (_, _, _) {
        if (!mounted) return;
        if (!_hasContent) return;
        _closeConversation();
      },
    );

    // Subscribe to settings changes from device 0.
    _broker.subscribeMultiple(
      deviceId: 0,
      names: const [
        'CallSign',
        'StationId',
        'AprsRoutes',
        'AllowTransmit',
        'AprsIsEnabled',
        'AprsIsBulletins',
        'Stations',
        'AprsCloudAvatars',
      ],
      callback: _onSettingsChanged,
    );

    // Subscribe to radio/channel changes for the missing-channel banner.
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'ConnectedRadios',
      callback: _onChannelStateChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Channels',
      callback: _onChannelStateChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'AllChannelsLoaded',
      callback: _onChannelStateChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'LockState',
      callback: _onLockStateChanged,
    );

    // Subscribe to beacon-related settings changes.
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'BssSettings',
      callback: _onBeaconStateChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Settings',
      callback: _onBeaconStateChanged,
    );

    _broker.subscribe(
      deviceId: 0,
      name: 'SoftwareBeaconConfig',
      callback: _onSoftwareBeaconConfigChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'SoftwareBeaconSent',
      callback: _onSoftwareBeaconSent,
    );

    _recomputeChannelState();
    _recomputeBeaconState();
    _loadSoftwareBeaconConfig();
    _seedLockStates();

    // Request the historical APRS packet list.
    _broker.dispatch(
      deviceId: _aprsDeviceId,
      name: 'RequestAprsPackets',
      data: null,
      store: false,
    );

    // Request the persisted internet (APRS-IS) history.
    _broker.dispatch(
      deviceId: _aprsDeviceId,
      name: 'RequestAprsIsPackets',
      data: null,
      store: false,
    );

    // If a cloud-push notification tap requested opening a conversation before
    // this tab existed, the request was retained on the broker. Consume it now.
    final pendingOpen =
        (_broker.getValue<String>(_aprsDeviceId, 'AprsOpenConversation', '') ??
                '')
            .trim();
    if (pendingOpen.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _onOpenConversationRequested(
          _aprsDeviceId,
          'AprsOpenConversation',
          pendingOpen,
        );
      });
    }
  }

  @override
  void dispose() {
    _historyTimeout?.cancel();
    _pendingComposeTimer?.cancel();
    _broker.dispose();
    _messageController.dispose();
    _destinationController.dispose();
    _messageFocusNode.dispose();
    super.dispose();
  }

  bool get _hasContent =>
      _viewAllMessages || _selectedContact != null || _inBulletinView;

  // ---------------------------------------------------------------------------
  // Settings / routes / destinations
  // ---------------------------------------------------------------------------

  void _parseAndSetRoutes(String routesStr) {
    final routes = <_AprsRouteDef>[];
    if (routesStr.isNotEmpty) {
      final parts = routesStr.split('|');
      // Stored as "Name|Path|Name|Path...".
      for (var i = 0; i + 1 < parts.length; i += 2) {
        if (parts[i].isNotEmpty) {
          routes.add(_AprsRouteDef(parts[i], parts[i + 1]));
        }
      }
    }
    _aprsRoutes = routes;
    if (_selectedRouteIndex >= _aprsRoutes.length) _selectedRouteIndex = 0;
  }

  void _loadStationDestinations() {
    final dests = <String>['ALL', 'QST', 'CQ'];
    final names = <String, String>{};
    final avatars = <String, ({String? icon, String? image})>{};
    final routes = <String, String>{};
    final smsContacts = <String>{};
    final addressBookIds = <String>[];
    final raw = _broker.getValueDynamic(0, 'Stations', null);
    if (raw is List) {
      for (final item in raw) {
        if (item is! Map<String, dynamic>) continue;
        final id = (item['Callsign'] ?? item['callsign'] ?? '')
            .toString()
            .trim();
        if (id.isEmpty) continue;
        final typeRaw = item['StationType'] ?? item['stationType'];
        final typeStr = '$typeRaw'.toLowerCase();
        final typeIndex = typeRaw is int ? typeRaw : int.tryParse(typeStr);
        final isAprs = typeIndex == 1 || typeStr == 'aprs';
        final isSms = typeIndex == 7 || typeStr == 'sms';

        if (isAprs && !dests.contains(id)) dests.add(id);
        // Only APRS and SMS contacts take part in Messenger conversations.
        if (!isAprs && !isSms) continue;

        // SMS contacts are keyed by their digits-only phone number so gateway
        // messages ("@<phone> ...") thread into the matching contact.
        final key = isSms ? _digitsOnly(id) : _peerKey(id);
        if (key.isEmpty) continue;
        if (!addressBookIds.contains(key)) addressBookIds.add(key);
        if (isSms) smsContacts.add(key);

        final name = (item['Name'] ?? item['name'])?.toString().trim() ?? '';
        if (name.isNotEmpty) names[key] = name;

        final route =
            (item['APRSRoute'] ?? item['aprsRoute'])?.toString().trim() ?? '';
        if (route.isNotEmpty) routes[key] = route;

        final icon = (item['AvatarIcon'] ?? item['avatarIcon'])?.toString();
        final image = (item['AvatarImage'] ?? item['avatarImage'])?.toString();
        if ((icon != null && icon.isNotEmpty) ||
            (image != null && image.isNotEmpty)) {
          avatars[key] = (
            icon: (icon != null && icon.isNotEmpty) ? icon : null,
            image: (image != null && image.isNotEmpty) ? image : null,
          );
        }
      }
    }
    _destinations = dests;
    _contactNames = names;
    _contactAvatars = avatars;
    _contactRoutes = routes;
    _smsContacts = smsContacts;
    _addressBookIds = addressBookIds;
    _mergeCloudAvatars();
  }

  /// Merges avatars learned from cloud-push notifications into [_contactAvatars]
  /// as a fallback, so a sender's avatar shows even when they are not in the
  /// address book. Address-book entries always win, so a user's own overrides
  /// are never replaced.
  void _mergeCloudAvatars() {
    final raw = _broker.getValueDynamic(0, 'AprsCloudAvatars', null);
    if (raw is! Map) return;
    raw.forEach((k, v) {
      final key = '$k'.toUpperCase();
      if (key.isEmpty || _contactAvatars.containsKey(key) || v is! Map) return;
      final icon = v['icon']?.toString();
      final image = v['image']?.toString();
      final hasIcon = icon != null && icon.isNotEmpty;
      final hasImage = image != null && image.isNotEmpty;
      if (!hasIcon && !hasImage) return;
      _contactAvatars[key] = (
        icon: hasIcon ? icon : null,
        image: hasImage ? image : null,
      );
    });
  }

  void _onSettingsChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    setState(() {
      switch (name) {
        case 'CallSign':
          _callsign = data as String? ?? '';
          break;
        case 'StationId':
          final id = data is int ? data : int.tryParse('$data') ?? 0;
          _stationId = id > 0 ? id.toString() : '';
          break;
        case 'AprsRoutes':
          _parseAndSetRoutes(data as String? ?? '');
          break;
        case 'AllowTransmit':
          final v = data is int ? data : int.tryParse('$data') ?? 0;
          _allowTransmit = v != 0;
          break;
        case 'AprsIsEnabled':
          final v = data is int ? data : int.tryParse('$data') ?? 0;
          _aprsIsEnabled = v != 0;
          break;
        case 'AprsIsBulletins':
          final v = data is int ? data : int.tryParse('$data') ?? 0;
          _aprsIsBulletins = v != 0;
          break;
        case 'Stations':
          _loadStationDestinations();
          break;
        case 'AprsCloudAvatars':
          _loadStationDestinations();
          break;
      }
    });
    if (!_aprsIsBulletins && _inBulletinView) _closeConversation();
    if (name == 'Stations' && _selectedBulletin != null &&
        _selectedBulletin != AprsBulletinAddress.allThreadKey &&
        !_hasBulletinContact(_selectedBulletin!.split(':')[1])) {
      _closeConversation();
    }
  }

  // ---------------------------------------------------------------------------
  // Channel availability
  // ---------------------------------------------------------------------------

  void _onChannelStateChanged(int deviceId, String name, Object? data) {
    _recomputeChannelState();
  }

  void _onLockStateChanged(int deviceId, String name, Object? data) {
    if (data is! Map) return;
    setState(() {
      _lockStates[deviceId] = RadioLockState.fromJson(
        Map<String, dynamic>.from(data),
      );
    });
    // APRSSat mode allows transmit without an APRS channel, so re-evaluate the
    // "missing APRS channel" warning as the lock is taken or released.
    _recomputeChannelState();
  }

  /// Seeds the current lock state for every connected radio from the broker, so
  /// a radio that is already locked when the tab is built disables transmit
  /// without waiting for the next LockState broadcast.
  void _seedLockStates() {
    for (final id in _connectedRadioDeviceIds()) {
      final data = _broker.getValueDynamic(id, 'LockState', null);
      if (data is Map) {
        _lockStates[id] = RadioLockState.fromJson(
          Map<String, dynamic>.from(data),
        );
      }
    }
  }

  /// Device id of a connected radio locked in APRSSat mode (tracking an APRS
  /// satellite via VFO A), or -1. In this mode all of the radio's traffic is
  /// APRS, so the tab may transmit even without a dedicated "APRS" channel.
  int get _aprsSatRadioDeviceId {
    for (final id in _connectedRadioDeviceIds()) {
      final ls = _lockStates[id];
      if (ls != null && ls.isLocked && ls.usage == 'APRSSat') return id;
    }
    return -1;
  }

  /// True when a connected radio is currently in APRSSat mode.
  bool get _isAprsSatActive => _aprsSatRadioDeviceId >= 0;

  /// Whether the radio the APRS tab would transmit on is locked to a usage
  /// that blocks APRS activity (BBS, Terminal, Winlink, Torrent, ...).
  ///
  /// The digipeater usage is intentionally excluded: while the digipeater holds
  /// the lock the radio stays on the APRS channel, so the user is still allowed
  /// to send APRS messages and to open the digipeater dialog.
  bool get _isRadioLockedForOtherUsage {
    final id = _getPreferredAprsRadioDeviceId();
    if (id <= 0) return false;
    final ls = _lockStates[id];
    return ls != null && ls.isLocked && ls.usage != 'Digipeater';
  }

  void _onBeaconStateChanged(int deviceId, String name, Object? data) {
    _recomputeBeaconState();
  }

  void _onSoftwareBeaconConfigChanged(int deviceId, String name, Object? data) {
    _loadSoftwareBeaconConfig();
  }

  void _loadSoftwareBeaconConfig() {
    var config = const SoftwareBeaconConfig();
    final raw = _broker.getValueDynamic(0, 'SoftwareBeaconConfig', null);
    try {
      if (raw is String && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          config = SoftwareBeaconConfig.fromJson(decoded);
        }
      } else if (raw is Map<String, dynamic>) {
        config = SoftwareBeaconConfig.fromJson(raw);
      }
    } catch (_) {
      // Malformed configuration: treat the software beacon as off.
    }
    if (!mounted) {
      _softwareBeacon = config;
      return;
    }
    setState(() => _softwareBeacon = config);
  }

  void _onSoftwareBeaconSent(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          data == true
              ? l10n.aprsSoftwareBeaconSent
              : data == SoftwareBeaconHandler.failNoLocation
              ? l10n.aprsSoftwareBeaconNoLocation
              : l10n.aprsSoftwareBeaconNotSent,
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _recomputeBeaconState() {
    int interval = 0;
    bool onCurrent = false;
    for (final id in _connectedRadioDeviceIds()) {
      final bss = _broker.getJsonValue<RadioBssSettings>(
        id,
        'BssSettings',
        (json) => RadioBssSettings.fromJson(json),
      );
      final settings = _broker.getJsonValue<RadioSettings>(
        id,
        'Settings',
        (json) => RadioSettings.fromJson(json),
      );
      if (bss != null &&
          bss.shouldShareLocation &&
          bss.locationShareInterval > 0) {
        interval = bss.locationShareInterval;
        onCurrent = (settings?.autoShareLocCh ?? 0) == 0;
        break;
      }
    }
    if (interval != _beaconInterval || onCurrent != _beaconOnCurrentChannel) {
      if (!mounted) {
        _beaconInterval = interval;
        _beaconOnCurrentChannel = onCurrent;
        return;
      }
      setState(() {
        _beaconInterval = interval;
        _beaconOnCurrentChannel = onCurrent;
      });
    }
  }

  List<int> _connectedRadioDeviceIds() {
    final ids = <int>[];
    final raw = _broker.getValueDynamic(_aprsDeviceId, 'ConnectedRadios', null);
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          final id = item['DeviceId'];
          if (id is int) ids.add(id);
        }
      }
    }
    return ids;
  }

  /// True when at least one radio is fully connected (not merely connecting).
  /// The beacon/digipeater dialogs need a live radio to talk to, so their menu
  /// items must stay disabled while a connection is still in progress.
  bool _hasFullyConnectedRadio() {
    for (final id in _connectedRadioDeviceIds()) {
      final state = _broker.getValue<String>(id, 'State');
      if (state == 'Connected') return true;
    }
    return false;
  }

  bool _radioHasAprsChannel(int deviceId) {
    final channels = _broker.getJsonListValue<RadioChannelInfo>(
      deviceId,
      'Channels',
      (json) => RadioChannelInfo.fromJson(json),
    );
    if (channels == null) return false;
    for (final channel in channels) {
      // The APRS channel name must be all-caps "APRS" to match the routing used
      // throughout the app (radio, modem, decoder, handlers all compare
      // case-sensitively). A channel named e.g. "aprs" is a misconfiguration:
      // it will not route any APRS traffic, so it must trigger the warning.
      if (channel.name == 'APRS') return true;
    }
    return false;
  }

  void _recomputeChannelState() {
    final ids = _connectedRadioDeviceIds();
    bool hasLoaded = false;
    bool hasAprs = false;
    for (final id in ids) {
      final allLoaded =
          _broker.getValue<bool>(id, 'AllChannelsLoaded', false) ?? false;
      if (!allLoaded) continue;
      hasLoaded = true;
      if (_radioHasAprsChannel(id)) {
        hasAprs = true;
        break;
      }
    }
    // In APRSSat mode the radio transmits APRS via VFO A without an APRS
    // channel, so the missing-channel warning would be misleading: suppress it.
    final showMissing = hasLoaded && !hasAprs && !_isAprsSatActive;
    if (!mounted) {
      _hasAprsChannel = hasAprs;
      _showMissingChannel = showMissing;
      return;
    }
    if (hasAprs != _hasAprsChannel || showMissing != _showMissingChannel) {
      setState(() {
        _hasAprsChannel = hasAprs;
        _showMissingChannel = showMissing;
      });
    }
  }

  /// Returns the preferred radio device id with an APRS channel, or -1.
  int _getPreferredAprsRadioDeviceId() {
    // A radio in APRSSat mode is the preferred APRS target: it is tuned to an
    // APRS satellite via VFO A and transmits APRS even without an APRS channel.
    final satId = _aprsSatRadioDeviceId;
    if (satId >= 0) return satId;
    for (final id in _connectedRadioDeviceIds()) {
      final allLoaded =
          _broker.getValue<bool>(id, 'AllChannelsLoaded', false) ?? false;
      if (!allLoaded) continue;
      if (_radioHasAprsChannel(id)) return id;
    }
    return -1;
  }

  /// True when messages can be sent to the APRS-IS internet service even
  /// without a radio: APRS-IS is enabled, transmit is allowed, and a callsign
  /// is set (which yields a verified passcode).
  bool get _aprsIsTransmitAvailable =>
      _aprsIsEnabled && _allowTransmit && _callsign.trim().isNotEmpty;

  bool get _inOtaConversation => isOtaPeer(_selectedContact);

  bool get _inWinlinkConversation =>
      _selectedContact == 'WLNK';

  bool get _inWeatherConversation =>
      _selectedContact != null &&
      aprsPeerKey(_selectedContact!) == 'WXBOT';

  bool get _inJokeConversation =>
      _selectedContact == 'JOKE';

  AprsLinkPolicy get _effectiveMessageLinkPolicy =>
      _inOtaConversation && otaCommandRequiresRf(_messageController.text)
          ? AprsLinkPolicy.rfOnly : _messageLinkPolicy;

  /// True when a message can be transmitted: either an APRS channel is
  /// available on a connected radio or APRS-IS can carry the message, and both
  /// the destination and message fields are non-empty. In APRSSat mode transmit
  /// is allowed even without an APRS channel (the radio's APRS-satellite lock).
  bool get _canSend =>
      _pendingCompose == null &&
      _allowTransmit &&
      (_effectiveMessageLinkPolicy == AprsLinkPolicy.internetOnly
        ? _callsign.trim().isNotEmpty
        : ((_hasAprsChannel || _isAprsSatActive ||
            (_effectiveMessageLinkPolicy == AprsLinkPolicy.automatic && _aprsIsTransmitAvailable)) &&
          (!_isRadioLockedForOtherUsage || _isAprsSatActive))) &&
      ((_selectedContact != null) ||
          _destinationController.text.trim().isNotEmpty) &&
      _messageController.text.trim().isNotEmpty;

  /// Rebuilds when the destination/message fields change so the send button
  /// enabled state stays in sync.
  void _onInputChanged() {
    if (mounted) setState(() {});
  }

  // ---------------------------------------------------------------------------
  // Incoming APRS packets
  // ---------------------------------------------------------------------------

  void _onAprsStoreReady(int deviceId, String name, Object? data) {
    if (_historicalLoaded) return;
    _broker.dispatch(
      deviceId: _aprsDeviceId,
      name: 'RequestAprsPackets',
      data: null,
      store: false,
    );
  }

  void _onAprsPacketList(int deviceId, String name, Object? data) {
    if (_historicalLoaded) return;
    if (data is! List) return;
    _historicalLoaded = true;
    for (final item in data) {
      if (item is AprsPacket && item.packet != null) {
        _addAprsPacket(item, !item.packet!.incoming, rebuild: false);
      }
    }
    _sortEntriesByTime();
    _rebuildMessages();
  }

  void _onAprsIsStoreReady(int deviceId, String name, Object? data) {
    if (_aprsIsHistoricalLoaded) return;
    _broker.dispatch(
      deviceId: _aprsDeviceId,
      name: 'RequestAprsIsPackets',
      data: null,
      store: false,
    );
  }

  void _onAprsIsPacketList(int deviceId, String name, Object? data) {
    if (_aprsIsHistoricalLoaded) return;
    if (data is! List) return;
    _aprsIsHistoricalLoaded = true;
    for (final item in data) {
      if (item is AprsPacket && item.packet != null) {
        // Internet packets are usually received; messages we sent (recovered
        // from aprs.fi) carry incoming=false and are shown as outgoing.
        _addAprsPacket(item, !item.packet!.incoming, rebuild: false);
      }
    }
    _sortEntriesByTime();
    _rebuildMessages();
  }

  /// Keeps the message list chronological after a bulk historical load, so RF
  /// and internet history (which arrive as separate async batches) interleave
  /// by time instead of appearing as two blocks.
  void _sortEntriesByTime() {
    _entries.sort(_compareEntries);
  }

  int _compareEntries(_AprsEntry a, _AprsEntry b) {
    final time = a.time.compareTo(b.time);
    if (time != 0) return time;
    if (a.aprsPacket.fromAprsIs != b.aprsPacket.fromAprsIs) {
      return a.aprsPacket.fromAprsIs ? 1 : -1;
    }
    final aStored = a.storedId;
    final bStored = b.storedId;
    if (aStored != null && bStored != null) return aStored.compareTo(bStored);
    if (aStored != null) return -1;
    if (bStored != null) return 1;
    return a.id.compareTo(b.id);
  }

  void _onAprsSendError(int deviceId, String name, Object? data) {
    if (!mounted || data is! Map) return;
    _pendingComposeTimer?.cancel();
    setState(() {
      _pendingCompose = null;
      _pendingDraft = null;
    });
    final l10n = AppLocalizations.of(context);
    final reason = AprsComposeError.values.where((e) => e.name == data['reason']).firstOrNull;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
      reason == null ? l10n.aprsSendFailed('${data['detail'] ?? ''}') : aprsComposeErrorLabel(l10n, reason),
    )));
  }

  void _onAprsFrame(int deviceId, String name, Object? data) {
    if (data is! AprsFrameEventArgs) return;
    final args = data;
    final isSender = !args.ax25Packet.incoming;
    _addAprsPacket(args.aprsPacket, isSender);
  }

  ChatAuthState _mapAuth(AuthState s) {
    switch (s) {
      case AuthState.success:
        return ChatAuthState.success;
      case AuthState.failed:
        return ChatAuthState.failed;
      case AuthState.none:
        return ChatAuthState.none;
      case AuthState.unknown:
        return ChatAuthState.unknown;
    }
  }

  IconData? _iconFor(_AprsEntry e) {
    final tracked = _trackedPart(e);
    if (tracked != null) {
      return switch (tracked.part.state) {
        AprsDelivery.delivered => Icons.done_all,
        AprsDelivery.digipeated => Icons.cell_tower,
        AprsDelivery.sent => Icons.check,
        AprsDelivery.paused => Icons.pause,
        AprsDelivery.failed || AprsDelivery.rejected => Icons.error_outline,
        AprsDelivery.stopped => Icons.stop_circle_outlined,
        AprsDelivery.queued => Icons.schedule,
      };
    }
    if (e.sender) {
      if (e.imageIndex == 0) return Icons.check;
      if (e.imageIndex == 1) return Icons.close;
      return Icons.schedule;
    }
    if (e.imageIndex == 3) return Icons.location_on;
    return null;
  }

  ChatMessage _entryToMessage(_AprsEntry e) {
    final cached = e.message;
    if (cached != null) return cached;
    final trimmed = e.messageText.trim();
    final tracked = _trackedPart(e);
    final delivery = tracked == null || _deliveryL10n == null ? '' : ' - ${aprsDeliveryLabel(_deliveryL10n!, tracked.part.state)}'
      ' (${tracked.part.attempts}/${tracked.message.maxAttempts})';
    return e.message = ChatMessage(
      id: '${e.id}',
      route: '${e.routingString}$delivery',
      senderCallsign: e.senderCallsign,
      // Symbol-only packets carry no comment; render a single space so the
      // chat bubble (with its symbol) still draws instead of collapsing.
      message: trimmed.isEmpty ? ' ' : trimmed,
      time: e.time,
      isSender: e.sender,
      authState: _mapAuth(e.authState),
      latitude: e.latitude,
      longitude: e.longitude,
      icon: _iconFor(e),
      bubbleSymbol: _bubbleSymbolFor(e),
      // Tint packets gated in from the APRS-IS internet service so they stand
      // apart from RF traffic; RF messages keep the default bubble colour.
      bubbleColorOverride: e.aprsPacket.fromAprsIs ? _internetColor : null,
      tag: e,
    );
  }

  /// Builds the mapped APRS symbol widget for a message bubble, or null when
  /// the packet has no symbol or no mapped icon for it. Overlay combo symbols
  /// blend their letter halo with the bubble colour so the symbol sits on a
  /// transparent background (no chip) while staying readable.
  ///
  /// Uses fixed colours rather than [Theme.of] because this runs while the
  /// message list is (re)built from DataBroker callbacks, which can happen
  /// before the widget's inherited dependencies are ready.
  Widget? _bubbleSymbolFor(_AprsEntry e) {
    final table = e.aprsPacket.symbolTable;
    final code = e.aprsPacket.symbol;
    if (table.isEmpty || code.isEmpty) return null;
    final symbol = aprsSymbolFor(table, code);
    if (symbol == null || !symbol.hasVisual) return null;
    return aprsSymbolWidgetFor(
      table,
      code,
      size: 18,
      color: Colors.black87,
      haloColor: _bubbleColorFor(e),
    );
  }

  /// Returns the bubble background colour used for [e], mirroring
  /// [ChatWidget]'s defaults, so overlay symbol halos can blend into it.
  Color _bubbleColorFor(_AprsEntry e) {
    const senderColor = Color(0xFFBEE1A5);
    const authColor = Color(0xFF6ECD6E);
    const failedColor = Color(0xFFEB96A2);
    const normalColor = Color(0xFF8AC0DB);
    if (e.sender) return senderColor;
    switch (e.authState) {
      case AuthState.success:
        return authColor;
      case AuthState.failed:
        return failedColor;
      default:
        return e.aprsPacket.fromAprsIs ? _internetColor : normalColor;
    }
  }

  void _rebuildMessages() {
    final list = <ChatMessage>[];
    for (var i = _entries.length - 1; i >= 0; i--) {
      final e = _entries[i];
      if (!_entryInCurrentView(e)) continue;
      list.add(_entryToMessage(e));
      if (list.length == _historyLimit) break;
    }
    final messages = list.reversed.toList();
    if (mounted) {
      setState(() => _messages = messages);
    } else {
      _messages = messages;
    }
  }

  /// Whether [e] should appear in the chat view given the current filters and,
  /// in Messenger mode with a selected contact, the conversation peer.
  bool _entryInCurrentView(_AprsEntry e) {
    if (e.aprsPacket.messageData.bulletin != null) {
      return _selectedBulletin != null &&
          aprsConversationMatches(e.peerCallsign, _selectedBulletin!) &&
          _bulletinUpdates.contains(e.aprsPacket);
    }
    if (_selectedBulletin != null) return false;
    if (_selectedContact != null) {
      // In a focused conversation, show every message to/from the peer,
      // ignoring the telemetry / internet-traffic toggles (those govern the
      // combined feed). peerCallsign is only set for message packets, so
      // telemetry never leaks in here.
      return e.peerCallsign != null &&
          e.peerCallsign!.toUpperCase() == _selectedContact;
    }
    if (!e.visible) return false;
    return true;
  }

  /// Appends a single newly added entry to the display list without rebuilding
  /// the entire message list. A full rebuild re-created a [ChatMessage] for
  /// every entry (O(n) allocations) and ran on every incoming packet, so cost
  /// grew with history size. Appending keeps the per-packet cost constant.
  void _appendMessage(_AprsEntry e) {
    if (!_entryInCurrentView(e)) return;
    if (_messages.length >= _historyLimit) _historyLimit++;
    final msg = _entryToMessage(e);
    if (mounted) {
      setState(() => _messages.add(msg));
    } else {
      _messages.add(msg);
    }
  }

  /// Ports the C# `AddAprsPacket` display logic.
  _AprsEntry? _parseAprsPacket(
    AprsPacket aprsPacket,
    bool sender, {
    bool rebuild = true,
    bool updateDelivery = true,
  }) {
    final packet = aprsPacket.packet;
    if (packet == null) return null;
    if (packet.addresses.isEmpty) return null;

    String? messageId;
    String? messageText;
    PacketDataType messageType = aprsPacket.dataType;
    int imageIndex = -1;
    String? peerCallsign;

    final senderAddr = packet.addresses.length > 1
        ? packet.addresses[1]
        : packet.addresses[0];
    String routingString = senderAddr.toString();
    String senderCallsign = senderAddr.callSignWithId;

    // Traffic relayed inside a third-party header (e.g. an IGate gating an
    // internet message onto RF) carries the IGate as the AX.25 source. Use the
    // original sender parsed from that header so the "from" field is correct.
    final thirdPartySource =
        aprsPacket.thirdPartySourceCallsign?.stationCallsign;
    if (thirdPartySource != null && thirdPartySource.isNotEmpty) {
      senderCallsign = thirdPartySource;
      routingString = thirdPartySource;
    }

    final pos = aprsPacket.position;
    if (pos.coordinateSet.latitude.value != 0 &&
        pos.coordinateSet.longitude.value != 0) {
      imageIndex = 3;
    }

    if (aprsPacket.dataType == PacketDataType.message) {
      final localCallsignWithId = _stationId.isEmpty
          ? _callsign
          : '$_callsign-$_stationId';
      final addressee = aprsPacket.messageData.addressee;
      final forSelf =
          addressee == _callsign || addressee == localCallsignWithId;

      // ACK / REJ update prior sent messages and return.
      if (aprsPacket.messageData.msgType == MessageType.mtAck) {
        if (forSelf && updateDelivery) {
          _updateDeliveryIcon(aprsPacket, packet, 0, rebuild);
        }
        return null;
      }
      if (aprsPacket.messageData.msgType == MessageType.mtRej) {
        if (forSelf && updateDelivery) {
          _updateDeliveryIcon(aprsPacket, packet, 1, rebuild);
        }
        return null;
      }

      if (sender) {
        routingString = '→ $addressee';
      } else if (senderAddr.address == addressee ||
          senderAddr.callSignWithId == addressee) {
        routingString = addressee;
      } else {
        routingString = '$senderCallsign → $addressee';
      }
      // Shared threading rules, so clearing a conversation deletes exactly
      // these messages from the stores.
      peerCallsign = aprsPacketConversationPeer(
        aprsPacket,
        outgoing: sender,
        local: AprsLocalStation(_callsign, localCallsignWithId),
      );
      if (packet.authState == AuthState.success) routingString += ' ✓';
      if (packet.authState == AuthState.failed) routingString += ' ❌';

      messageId = aprsPacket.messageData.seqId.isEmpty
          ? null
          : aprsPacket.messageData.seqId;
      messageText = aprsPacket.messageData.msgText;

      // APRS SMS gateway traffic uses "@<phone> <text>". Thread it into the SMS
      // contact matching the phone number (digits only), for both outbound
      // messages (addressee "SMS") and inbound gateway replies (from SMS/SMSGTE).
      final msgText = aprsPacket.messageData.msgText;
      final fromSmsGateway = !sender && _senderIsSmsGateway(senderCallsign);
      if ((addressee == 'SMS' || fromSmsGateway) && msgText.startsWith('@')) {
        final sp = msgText.indexOf(' ');
        if (sp > 1) {
          final phone = _digitsOnly(msgText.substring(1, sp));
          if (phone.isNotEmpty) {
            messageText = msgText.substring(sp + 1);
            routingString = sender ? '→ SMS: $phone' : 'SMS: $phone';
          }
        }
      }
    } else {
      // Non-message packets (status, telemetry, etc.).
      if (aprsPacket.weather != null && aprsPacket.weather!.hasData) {
        messageText = aprsPacket.weather!.toReadableString();
      } else if (aprsPacket.comment.isNotEmpty &&
          aprsPacket.dataType != PacketDataType.micE &&
          aprsPacket.dataType != PacketDataType.micECurrent &&
          aprsPacket.dataType != PacketDataType.micEOld) {
        messageText = aprsPacket.comment;
      } else if (aprsPacket.dataType == PacketDataType.status &&
          aprsPacket.informationField.isNotEmpty) {
        // Status reports keep their text in the information field, not the
        // comment, so a status-only beacon would otherwise show nothing.
        messageText = aprsPacket.informationField;
      }
    }

    // Single-address packets.
    if (packet.addresses.length == 1) {
      routingString = senderCallsign = packet.addresses[0].toString();
      messageText = packet.dataStr;
    }

    if (messageText == null || messageText.trim().isEmpty) {
      // Position beacons and similar packets may carry no comment/message
      // text but still decode as valid APRS with a symbol. Display these
      // (governed by the "Show all" toggle like other non-message packets)
      // instead of dropping them entirely.
      final hasSymbol =
          aprsPacket.symbolTable.isNotEmpty && aprsPacket.symbol.isNotEmpty;
      if (!hasSymbol && aprsPacket.messageData.bulletin == null) return null;
      messageText = '';
    }

    final entry = _AprsEntry(
      id: _nextEntryId++,
      aprsPacket: aprsPacket,
      packet: packet,
      routingString: routingString,
      senderCallsign: senderCallsign,
      messageText: messageText,
      time: packet.time,
      sender: sender,
      messageId: messageId,
      messageType: messageType,
      imageIndex: imageIndex,
      authState: packet.authState,
      visible: _computeVisible(messageType, aprsPacket.fromAprsIs, sender),
      peerCallsign: peerCallsign,
    );
    if (entry.imageIndex == 3) {
      entry.latitude = pos.coordinateSet.latitude.value;
      entry.longitude = pos.coordinateSet.longitude.value;
    }
    return entry;
  }

  void _addAprsPacket(
    AprsPacket aprsPacket,
    bool sender, {
    bool rebuild = true,
    bool updateDelivery = true,
    int? storedId,
  }) {
    final entry = _parseAprsPacket(
      aprsPacket,
      sender,
      rebuild: rebuild,
      updateDelivery: updateDelivery,
    );
    if (entry == null) return;
    entry.storedId = storedId;
    final packet = entry.packet;
    for (final n in _entries) {
      if (n.aprsPacket.fromAprsIs == aprsPacket.fromAprsIs &&
          n.time.millisecondsSinceEpoch == entry.time.millisecondsSinceEpoch &&
          n.sender == entry.sender &&
          n.packet.toString() == packet.toString()) {
        if (storedId != null) {
          n.storedId = n.storedId == null
              ? storedId
              : min(n.storedId!, storedId);
        }
        return;
      }
    }

    var removedLaterDuplicate = false;
    if (aprsPacket.dataType == PacketDataType.message &&
        aprsPacket.messageData.bulletin == null) {
      final duplicatesToRemove = <_AprsEntry>[];
      for (final n in _entries) {
        if (n.aprsPacket.dataType != PacketDataType.message ||
            n.messageId != entry.messageId ||
            n.senderCallsign != entry.senderCallsign ||
            n.aprsPacket.messageData.addressee.toUpperCase() !=
                entry.aprsPacket.messageData.addressee.toUpperCase() ||
            n.aprsPacket.messageData.msgText !=
                entry.aprsPacket.messageData.msgText) {
          continue;
        }
        final incomingFromIs = entry.aprsPacket.fromAprsIs;
        final existingFromIs = n.aprsPacket.fromAprsIs;
        if (incomingFromIs != existingFromIs) {
          // One copy is a locally-recorded RF message, the other an
          // internet-recovered echo (e.g. from the aprs.fi backfill) of the
          // same message. Always keep the RF copy: it is the authoritative
          // local record and must never be dropped just because aprs.fi echoed
          // it back with a slightly different timestamp.
          if (incomingFromIs) return; // existing RF copy wins; ignore the echo.
          duplicatesToRemove.add(n); // incoming RF replaces the internet copy.
          continue;
        }
        // Same origin: collapse retransmissions, keeping the oldest copy.
        if (!n.time.isAfter(entry.time)) return;
        duplicatesToRemove.add(n);
      }
      if (duplicatesToRemove.isNotEmpty) {
        _removeEntries(duplicatesToRemove.toSet());
        removedLaterDuplicate = true;
      }
    } else if (aprsPacket.messageData.bulletin == null) {
      // Keep the short duplicate window for beacons and other non-message
      // packets, where identical content can be a legitimate later update.
      // Our own transmissions are exempt so every manual beacon shows.
      for (final n in _entries) {
        if (sender && !aprsPacket.fromAprsIs) break;
        if (entry.messageId == n.messageId &&
            entry.messageText == n.messageText &&
            entry.senderCallsign == n.senderCallsign &&
            n.time.difference(packet.time).abs() < const Duration(minutes: 5) &&
            entry.time != n.time) {
          return;
        }
      }
    }

    if (!rebuild) {
      // Bulk historical load: append now; the caller sorts afterwards.
      _entries.add(entry);
      _bulletinUpdateCache = null;
      _countEntry(entry);
      _pruneHistory();
      return;
    }

    // Live path: keep _entries in chronological order. Real-time traffic
    // arrives newest-last (a cheap append), but backfilled aprs.fi messages
    // carry older timestamps and must slot into their correct position so the
    // bubbles stay sorted by time.
    var insertIndex = _entries.length;
    while (insertIndex > 0 &&
        _compareEntries(_entries[insertIndex - 1], entry) > 0) {
      insertIndex--;
    }
    _entries.insert(insertIndex, entry);
    _bulletinUpdateCache = null;
    _countEntry(entry);
    final appendedAtEnd = insertIndex == _entries.length - 1;
    _pruneHistory();
    if (removedLaterDuplicate || !appendedAtEnd || aprsPacket.messageData.bulletin != null) {
      _rebuildMessages();
    } else {
      _appendMessage(entry);
    }
  }

  static const int _maxEntriesPerSource = 1000;

  void _countEntry(_AprsEntry entry) {
    if (entry.aprsPacket.fromAprsIs) {
      _internetEntryCount++;
    } else {
      _rfEntryCount++;
    }
  }

  void _removeEntries(Set<_AprsEntry> removed) {
    if (removed.isEmpty) return;
    _entries.removeWhere(removed.contains);
    _bulletinUpdateCache = null;
    for (final entry in removed) {
      if (entry.aprsPacket.fromAprsIs) {
        _internetEntryCount--;
      } else {
        _rfEntryCount--;
      }
    }
    _messages.removeWhere((message) => removed.contains(message.tag));
  }

  void _pruneHistory() {
    if (_historyStarted) return;
    var internet = _internetEntryCount - _maxEntriesPerSource;
    var rf = _rfEntryCount - _maxEntriesPerSource;
    if (internet <= 0 && rf <= 0) return;
    final removed = <_AprsEntry>{};
    for (final entry in _entries) {
      if (entry.aprsPacket.fromAprsIs ? internet > 0 : rf > 0) {
        removed.add(entry);
        if (entry.aprsPacket.fromAprsIs) {
          internet--;
        } else {
          rf--;
        }
      }
      if (internet <= 0 && rf <= 0) break;
    }
    _removeEntries(removed);
  }

  void _updateDeliveryIcon(
    AprsPacket aprsPacket,
    AX25Packet packet,
    int imageIndex,
    bool rebuild,
  ) {
    bool updated = false;
    for (final n in _entries) {
      if (_trackedPart(n) != null) continue;
      if (n.sender && n.messageId == aprsPacket.messageData.seqId &&
          aprsPeerKey(n.senderCallsign) == aprsPeerKey(aprsPacket.messageData.addressee) &&
          aprsPeerKey(n.aprsPacket.messageData.addressee) == aprsPeerKey(aprsPacket.sourceCallsignWithId)) {
        if (n.authState == AuthState.unknown ||
            (n.authState == AuthState.success &&
                packet.authState == AuthState.success) ||
            (n.authState == AuthState.none &&
                packet.authState == AuthState.none)) {
          n.imageIndex = imageIndex;
          n.message = null;
          updated = true;
        }
      }
    }
    if (updated && rebuild) _rebuildMessages();
  }

  // ---------------------------------------------------------------------------
  // Sending
  // ---------------------------------------------------------------------------

  List<String>? _getSelectedRoute() {
    if (_aprsRoutes.isEmpty) return null;
    if (_selectedRouteIndex >= _aprsRoutes.length) _selectedRouteIndex = 0;
    return _aprsRoutes[_selectedRouteIndex].toRouteArray();
  }

  /// Configured route name for a contact, or the empty string when none is set.
  String _contactRouteName(String callsign) =>
      _contactRoutes[callsign.toUpperCase()] ?? '';

  /// Route array for a named route, or null when no route with that name exists.
  List<String>? _routeArrayForName(String name) {
    for (final r in _aprsRoutes) {
      if (r.name == name) return r.toRouteArray();
    }
    return null;
  }

  /// True when a per-contact conversation is open, the contact has a route
  /// preference, but that route no longer exists in the configured routes.
  bool get _selectedContactRouteMissing {
    if (_selectedContact == null) return false;
    final name = _contactRouteName(_selectedContact!);
    if (name.isEmpty) return false;
    return _routeArrayForName(name) == null;
  }

  /// Route to use when sending: a contact's own route while in a conversation,
  /// otherwise the route chosen in the header dropdown for the "All Messages"
  /// feed. Falls back to the selected route when the contact has no preference.
  List<String>? _routeForSending() {
    if (_selectedContact != null) {
      final name = _contactRouteName(_selectedContact!);
      if (name.isNotEmpty) return _routeArrayForName(name);
    }
    return _getSelectedRoute();
  }

  /// Semi-transparent overlay shown over the message list while a radio channel
  /// is being dragged onto the tab, hinting that dropping will share it.
  Widget _buildChannelDropOverlay() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.amber.shade700, width: 2),
        color: Colors.amber.withValues(alpha: 0.12),
      ),
      alignment: Alignment.center,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.amber.shade700,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          AppLocalizations.of(context).aprsDropShare,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  /// Called when a radio channel is dropped onto the tab. Encodes it as a
  /// channel-share token and inserts it into the message box so it can be sent
  /// as an APRS message.
  void _onChannelDropped(radio.RadioChannelInfo channel) {
    _insertIntoMessage(ChannelShare.encode(channel));
  }

  /// Inserts [snippet] into the message box at the caret, adding surrounding
  /// spaces so it stays a self-contained token, then refocuses the input.
  void _insertIntoMessage(String snippet) {
    final text = _messageController.text;
    final sel = _messageController.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    final before = text.substring(0, start);
    final after = text.substring(end);
    final spaceBefore = before.isNotEmpty && !before.endsWith(' ') ? ' ' : '';
    final spaceAfter = after.isNotEmpty && !after.startsWith(' ') ? ' ' : '';
    final insert = '$spaceBefore$snippet$spaceAfter';
    final caret = before.length + insert.length;
    _messageController.value = TextEditingValue(
      text: before + insert + after,
      selection: TextSelection.collapsed(offset: caret),
    );
    _messageFocusNode.requestFocus();
  }

  Future<void> _insertEmoji() async {
    final contact = _selectedContact;
    final beforePicker = _messageController.value;
    final emoji = await showMeshCoreEmojiPicker(
      context,
      anchorKey: _emojiButtonKey,
    );
    if (emoji == null || !mounted || contact != _selectedContact) return;

    final draft = _messageController.value;
    final selection = draft.text == beforePicker.text
        ? beforePicker.selection
        : draft.selection;
    final hasSelection =
        selection.isValid && selection.end <= draft.text.length;
    final start = hasSelection ? selection.start : draft.text.length;
    final end = hasSelection ? selection.end : start;
    _messageController.value = TextEditingValue(
      text: draft.text.replaceRange(start, end, emoji),
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
    _messageFocusNode.requestFocus();
  }

  int? _radioForMessage({AprsLinkPolicy? policy}) {
    final selectedPolicy = policy ?? _messageLinkPolicy;
    if (selectedPolicy == AprsLinkPolicy.internetOnly) return -1;
    final id = _getPreferredAprsRadioDeviceId();
    if (id > 0 || (selectedPolicy == AprsLinkPolicy.automatic && _aprsIsTransmitAvailable)) return id;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(AppLocalizations.of(context).aprsNoChannel),
      duration: const Duration(seconds: 2)));
    return null;
  }

  ({String destination, String message}) _composePayload(String text) {
    final peer = _selectedContact;
    if (peer != null && _isSmsPeer(peer)) {
      return (destination: 'SMS', message: '@${_digitsOnly(peer)} ${text.trim()}');
    }
    return (
      destination: peer ?? _destinationController.text.trim().toUpperCase(),
      message: text,
    );
  }

  void _sendMessage() {
    if (_pendingCompose != null) return;
    final text = _messageController.text;
    if (text.trim().isEmpty) return;

    final (destination: destination, message: outgoing) = _composePayload(text);
    if (destination.isEmpty) return;

    if (_inOtaConversation) {
      final l10n = AppLocalizations.of(context);
      final destinations = _broker.getValueDynamic(1, 'AprsAuthenticatedDestinations', []);
      try {
        validateOtaCommand(outgoing,
            authenticated: destinations is List && destinations.contains('OTA'));
      } on AprsComposeException catch (error) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
          error.reason == AprsComposeError.tooLong
              ? l10n.otaSingleMessage : aprsComposeErrorLabel(l10n, error.reason),
        )));
        return;
      }
      if (!_canSend) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(otaCommandRequiresRf(outgoing) ? l10n.otaRfRequired : l10n.otaUnavailable),
        ));
        return;
      }
      final cooldown = otaCommandCooldown(outgoing, _outbox, _callsign, DateTime.now());
      if (cooldown > Duration.zero) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(l10n.otaCooldown(cooldown.inSeconds)),
        ));
        return;
      }
    }

    final radioDeviceId = _radioForMessage(policy: _effectiveMessageLinkPolicy);
    if (radioDeviceId == null) return;

    final request = AprsSendMessageData(destination: destination, message: outgoing,
      radioDeviceId: radioDeviceId, route: _routeForSending(), policy: _effectiveMessageLinkPolicy);
    setState(() {
      _pendingCompose = request;
      _pendingDraft = text;
    });
    _pendingComposeTimer = Timer(const Duration(seconds: 30), () {
      if (!mounted || _pendingCompose == null) return;
      setState(() {
        _pendingCompose = null;
        _pendingDraft = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).aprsQueueUnconfirmed)));
    });
    _broker.dispatch(
      deviceId: _aprsDeviceId,
      name: 'SendAprsMessage',
      data: request,
      store: false,
    );
    // Return focus to the input so the user can keep typing.
    _messageFocusNode.requestFocus();
  }

  /// Opens the SMS dialog and, on confirmation, sends a specially crafted APRS
  /// message to the "SMS" gateway (mirrors the C# `aprsSmsButton_Click`).
  Future<void> _sendSmsMessage() async {
    final result = await showAprsSmsDialog(context);
    if (result == null || !mounted) return;

    final radioDeviceId = _radioForMessage();
    if (radioDeviceId == null) return;

    _broker.dispatch(
      deviceId: _aprsDeviceId,
      name: 'SendAprsMessage',
      data: AprsSendMessageData(
        destination: 'SMS',
        message: result.gatewayMessage,
        radioDeviceId: radioDeviceId,
        route: _getSelectedRoute(),
        policy: _messageLinkPolicy,
      ),
      store: false,
    );
  }

  bool get _bulletinRfAvailable =>
      (_hasAprsChannel || _isAprsSatActive) &&
      (!_isRadioLockedForOtherUsage || _isAprsSatActive);

  bool get _canSendBulletin =>
      _allowTransmit &&
      _aprsIsBulletins &&
      (_bulletinRfAvailable || _aprsIsTransmitAvailable);

  Future<void> _sendBulletin(AprsBulletinAction action) async {
    if (!_canSendBulletin) return;
    final result = await showAprsBulletinDialog(
      context,
      action: action,
      rfAvailable: _bulletinRfAvailable,
      internetAvailable: _aprsIsTransmitAvailable,
    );
    if (result == null || !mounted) return;
    var radioDeviceId = -1;
    if (result.policy.permitsRf) {
      radioDeviceId = _getPreferredAprsRadioDeviceId();
      if (radioDeviceId <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).aprsNoChannel)),
        );
        return;
      }
    }
    _broker.dispatch(
      deviceId: _aprsDeviceId,
      name: 'SendAprsBulletin',
      data: AprsSendBulletinData(
        address: result.address,
        text: result.text,
        radioDeviceId: radioDeviceId,
        route: _getSelectedRoute(),
        policy: result.policy,
      ),
      store: false,
    );
  }

  /// Opens the weather dialog and, on confirmation, sends a weather request to
  /// the "WXBOT" APRS gateway (mirrors the C# `weatherReportToolStripMenuItem_Click`).
  Future<void> _sendWeatherReport() async {
    final weatherMessage = await showAprsWeatherDialog(context);
    if (weatherMessage == null || !mounted) return;

    final radioDeviceId = _radioForMessage();
    if (radioDeviceId == null) return;

    _broker.dispatch(
      deviceId: _aprsDeviceId,
      name: 'SendAprsMessage',
      data: AprsSendMessageData(
        destination: 'WXBOT',
        message: weatherMessage,
        radioDeviceId: radioDeviceId,
        route: _getSelectedRoute(),
        policy: _messageLinkPolicy,
      ),
      store: false,
    );
  }

  /// Shows the APRS packet details dialog for a double-tapped message.
  void _onMessageDoubleTap(ChatMessage message) {
    final tag = message.tag;
    if (tag is! _AprsEntry) return;
    AprsDetailsDialog.show(
      context,
      items: _buildDetailItems(tag),
      latitude: message.latitude,
      longitude: message.longitude,
      locationTitle: message.senderCallsign,
      symbolTable: tag.aprsPacket.symbolTable,
      symbolCode: tag.aprsPacket.symbol,
    );
  }

  /// Builds the name/value detail rows for an APRS entry, mirroring the C#
  /// `AprsDetailsForm.SetMessage` logic.
  List<AprsDetailItem> _buildDetailItems(_AprsEntry e) {
    final items = <AprsDetailItem>[];
    items.add(AprsDetailItem('Time', e.time.toString()));

    var i = 1;
    for (final addr in e.packet.addresses) {
      items.add(AprsDetailItem('AX.25 Addr $i', addr.callSignWithId));
      i++;
    }

    final aprs = e.aprsPacket;
    items.add(AprsDetailItem('Type', _dataTypeLabel(aprs.dataType)));
    if (aprs.comment.isNotEmpty) {
      items.add(AprsDetailItem('Comment', aprs.comment));
    }
    final dest = aprs.destCallsign?.stationCallsign ?? '';
    if (dest.isNotEmpty) {
      items.add(AprsDetailItem('DestCallsign', dest));
    }
    final thirdParty = aprs.thirdPartyHeader ?? '';
    if (thirdParty.isNotEmpty) {
      items.add(AprsDetailItem('ThirdParty Header', thirdParty));
    }

    final md = aprs.messageData;
    if (md.addressee.isNotEmpty || md.msgText.isNotEmpty) {
      items.add(AprsDetailItem('MsgType', md.msgType.name));
      if (md.addressee.isNotEmpty) {
        items.add(AprsDetailItem('Addressee', md.addressee));
      }
      if (md.seqId.isNotEmpty) {
        items.add(AprsDetailItem('SeqId', md.seqId));
      }
      if (md.msgText.isNotEmpty) {
        items.add(AprsDetailItem('MsgText', md.msgText));
      }
    }

    final pos = aprs.position;
    if (pos.course != 0) {
      items.add(AprsDetailItem('Course', pos.course.toString()));
    }
    if (pos.speed != 0) {
      items.add(AprsDetailItem('Speed', pos.speed.toString()));
    }
    if (pos.altitude != 0) {
      items.add(AprsDetailItem('Altitude', pos.altitude.toString()));
    }
    if (pos.ambiguity != 0) {
      items.add(AprsDetailItem('Ambiguity', pos.ambiguity.toString()));
    }
    if (pos.gridsquare.isNotEmpty) {
      items.add(AprsDetailItem('Gridsquare', pos.gridsquare));
    }
    final lat = pos.coordinateSet.latitude.value;
    final lon = pos.coordinateSet.longitude.value;
    if (lat != 0) {
      items.add(AprsDetailItem('Latitude', lat.toString()));
    }
    if (lon != 0) {
      items.add(AprsDetailItem('Longitude', lon.toString()));
    }

    final auth = aprs.authCode ?? '';
    if (auth.isNotEmpty) {
      items.add(AprsDetailItem('Authentication', auth));
    }

    final wx = aprs.weather;
    if (wx != null && wx.hasData) {
      if (wx.windDirection != null) {
        items.add(AprsDetailItem('Wind Direction', '${wx.windDirection}°'));
      }
      if (wx.windSpeed != null) {
        items.add(AprsDetailItem('Wind Speed', '${wx.windSpeed} mph'));
      }
      if (wx.windGust != null) {
        items.add(AprsDetailItem('Wind Gust', '${wx.windGust} mph'));
      }
      if (wx.temperature != null) {
        items.add(AprsDetailItem('Temperature', '${wx.temperature}°F'));
      }
      if (wx.humidity != null) {
        items.add(AprsDetailItem('Humidity', '${wx.humidity}%'));
      }
      if (wx.barometricPressure != null) {
        items.add(
          AprsDetailItem(
            'Pressure',
            '${wx.barometricPressure!.toStringAsFixed(1)} mb',
          ),
        );
      }
      if (wx.rainLastHour != null) {
        items.add(
          AprsDetailItem(
            'Rain (1h)',
            '${(wx.rainLastHour! / 100).toStringAsFixed(2)} in',
          ),
        );
      }
      if (wx.rainLast24Hours != null) {
        items.add(
          AprsDetailItem(
            'Rain (24h)',
            '${(wx.rainLast24Hours! / 100).toStringAsFixed(2)} in',
          ),
        );
      }
      if (wx.rainSinceMidnight != null) {
        items.add(
          AprsDetailItem(
            'Rain (since midnight)',
            '${(wx.rainSinceMidnight! / 100).toStringAsFixed(2)} in',
          ),
        );
      }
      if (wx.snowLast24Hours != null) {
        items.add(AprsDetailItem('Snow (24h)', '${wx.snowLast24Hours} in'));
      }
      if (wx.luminosity != null) {
        items.add(AprsDetailItem('Luminosity', '${wx.luminosity} W/m²'));
      }
    }

    final tlm = aprs.telemetry;
    if (tlm != null && tlm.hasData) {
      items.add(AprsDetailItem('Telemetry Seq', tlm.sequence.toString()));
      for (var c = 0; c < tlm.analog.length; c++) {
        items.add(
          AprsDetailItem('Telemetry Ch${c + 1}', tlm.analog[c].toString()),
        );
      }
      if (tlm.binaryBits != null) {
        items.add(
          AprsDetailItem(
            'Telemetry Binary',
            tlm.binary.map((b) => b ? '1' : '0').join(),
          ),
        );
      }
    }

    return items;
  }

  /// Returns a human-readable label for an APRS [PacketDataType].
  String _dataTypeLabel(PacketDataType type) {
    final name = type.name;
    final buffer = StringBuffer();
    for (var c = 0; c < name.length; c++) {
      final ch = name[c];
      if (c == 0) {
        buffer.write(ch.toUpperCase());
      } else if (ch == ch.toUpperCase() && ch != ch.toLowerCase()) {
        buffer.write(' ');
        buffer.write(ch);
      } else {
        buffer.write(ch);
      }
    }
    return buffer.toString();
  }

  /// Opens the "Show Location" map when a message's position marker is tapped.
  void _onMessageIconTap(ChatMessage message) {
    final lat = message.latitude;
    final lon = message.longitude;
    if (lat == null || lon == null) return;
    if (lat == 0 && lon == 0) return;
    showAprsLocationDialog(
      context,
      latitude: lat,
      longitude: lon,
      title: message.senderCallsign,
    );
  }

  void _onMessageContextMenu(ChatMessage message, Offset globalPosition) async {
    final entry = message.tag;
    final tracked = entry is _AprsEntry ? _trackedPart(entry) : null;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final hasLocation =
        message.latitude != null &&
        message.longitude != null &&
        (message.latitude != 0 || message.longitude != 0);
    final hasChannel = ChannelShare.findAll(message.message).isNotEmpty;

    final selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        globalPosition & const Size(1, 1),
        Offset.zero & overlay.size,
      ),
      items: [
        if (tracked != null)
          PopupMenuItem<String>(value: 'outbox', child: Text(AppLocalizations.of(context).aprsOutbox)),
        PopupMenuItem<String>(
          value: 'details',
          child: Text(AppLocalizations.of(context).aprsDetails),
        ),
        if (hasLocation)
          PopupMenuItem<String>(
            value: 'location',
            child: Text(AppLocalizations.of(context).aprsShowLocation),
          ),
        if (_viewAllMessages && !message.isSender &&
            (entry is! _AprsEntry || entry.aprsPacket.messageData.bulletin == null))
          PopupMenuItem<String>(
            value: 'setReceiver',
            child: Text(AppLocalizations.of(context).aprsSetReceiver),
          ),
        PopupMenuItem<String>(
          value: 'copyMessage',
          child: Text(AppLocalizations.of(context).aprsCopyMessage),
        ),
        if (hasChannel)
          PopupMenuItem<String>(
            value: 'copyChannel',
            child: Text(AppLocalizations.of(context).aprsCopyChannel),
          ),
        PopupMenuItem<String>(
          value: 'copyCallsign',
          child: Text(AppLocalizations.of(context).aprsCopyCallsign),
        ),
        PopupMenuItem<String>(
          value: 'lookup',
          child: Text(AppLocalizations.of(context).callsignLookup),
        ),
      ],
    );

    if (selected == null || !mounted) return;
    switch (selected) {
      case 'outbox':
        await showAprsOutboxDialog(context);
        break;
      case 'details':
        _onMessageDoubleTap(message);
        break;
      case 'location':
        showAprsLocationDialog(
          context,
          latitude: message.latitude!,
          longitude: message.longitude!,
          title: message.senderCallsign,
        );
        break;
      case 'copyMessage':
        _copyMessage(message);
        break;
      case 'copyChannel':
        _copyChannel(message);
        break;
      case 'setReceiver':
        _setReceiver(message.senderCallsign);
        break;
      case 'copyCallsign':
        Clipboard.setData(ClipboardData(text: message.senderCallsign));
        break;
      case 'lookup':
        CallsignLookupDialog.show(
          context,
          initialCallsign: message.senderCallsign,
        );
        break;
    }
  }

  /// Handles a "Message this station" request from the Map tab. When the
  /// station is a known APRS contact it opens that conversation; otherwise it
  /// opens the combined "All Messages" feed and pre-fills the destination.
  void _onMessageStationRequested(int deviceId, String name, dynamic data) {
    if (data is! String || data.trim().isEmpty || !mounted) return;
    final callsign = data.trim().toUpperCase();
    if (_isAprsContact(callsign)) {
      _openConversation(callsign);
    } else {
      // No contact for this station: open the combined feed and pre-fill the
      // destination so the user can message them.
      _openAllMessages();
      _setReceiver(callsign);
    }
  }

  /// Opens the conversation requested by a cloud-push notification tap, then
  /// clears the retained request so a later rebuild of this tab does not
  /// reopen it.
  void _onOpenConversationRequested(int deviceId, String name, dynamic data) {
    if (data is! String || data.trim().isEmpty || !mounted) return;
    _broker.dispatch(
      deviceId: _aprsDeviceId,
      name: 'AprsOpenConversation',
      data: '',
      store: true,
    );
    // A notification tap always corresponds to a message received from this
    // peer, so open that peer's conversation directly — even when the sender
    // is not a saved address-book contact but only has a message thread, and
    // even when that thread has not finished loading yet on a cold start.
    _openConversation(data.trim().toUpperCase());
  }

  /// Whether [callsign] (upper-cased) is a known APRS contact in the address
  /// book. SMS contacts (keyed by phone digits) are excluded.
  bool _isAprsContact(String callsign) {
    final target = _peerKey(callsign);
    return _addressBookIds.contains(target) && !_smsContacts.contains(target);
  }

  /// Sets the APRS receiver (destination) to [callsign], updating the input
  /// field and persisting the choice via the data broker.
  void _setReceiver(String callsign) {
    final dest = callsign.toUpperCase();
    setState(() {
      _selectedDestination = dest;
      _destinationController.text = dest;
    });
    _broker.dispatch(deviceId: 0, name: 'AprsDestination', data: dest);
  }

  /// Copies the message body to the clipboard. When the message carries an
  /// inline image, the image bytes are placed on the clipboard instead.
  Future<void> _copyMessage(ChatMessage message) async {
    final imagePath = message.imagePath;
    if (imagePath != null) {
      final file = File(imagePath);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        await Pasteboard.writeImage(bytes);
        return;
      }
    }
    await Clipboard.setData(ClipboardData(text: message.message));
  }

  /// Copies the first shared-channel token found in [message] to the clipboard
  /// so it can be pasted onto a radio channel slot.
  void _copyChannel(ChatMessage message) {
    final matches = ChannelShare.findAll(message.message);
    if (matches.isEmpty) return;
    final token = message.message.substring(
      matches.first.start,
      matches.first.end,
    );
    Clipboard.setData(ClipboardData(text: token));
  }

  void _toggleShowAll() {
    setState(() {
      _showAllMessages = !_showAllMessages;
      for (final e in _entries) {
        e.visible = _computeVisible(
          e.messageType,
          e.aprsPacket.fromAprsIs,
          e.sender,
        );
      }
    });
    _broker.dispatch(
      deviceId: 0,
      name: 'AprsShowTelemetry',
      data: _showAllMessages ? 1 : 0,
    );
    _restartHistory();
  }

  /// Computes whether an entry should be shown given the current filters. APRS-IS
  /// (internet) traffic is hidden entirely when [_showAprsIs] is off; otherwise
  /// the usual telemetry/message rule applies. Packets we transmitted ourselves
  /// (e.g. software beacons) are always shown.
  bool _computeVisible(PacketDataType type, bool fromAprsIs, bool sender) {
    if (fromAprsIs && !_showAprsIs) return false;
    if (sender && !fromAprsIs) return true;
    return _showAllMessages || type == PacketDataType.message;
  }

  void _toggleShowAprsIs() {
    setState(() {
      _showAprsIs = !_showAprsIs;
      for (final e in _entries) {
        e.visible = _computeVisible(
          e.messageType,
          e.aprsPacket.fromAprsIs,
          e.sender,
        );
      }
    });
    _broker.dispatch(
      deviceId: 0,
      name: 'AprsShowAprsIs',
      data: _showAprsIs ? 1 : 0,
    );
    _restartHistory();
  }

  void _openAllMessages() {
    _resetHistory();
    setState(() {
      _selectedBulletin = null;
      _viewAllMessages = true;
      _selectedContact = null;
    });
    _rebuildMessages();
    _startHistory();
  }

  /// Opens a conversation for [callsign] in Messenger mode, filtering the chat
  /// to that peer.
  void _openConversation(String callsign) {
    _resetHistory();
    setState(() {
      _selectedBulletin = null;
      _viewAllMessages = false;
      _selectedContact = _peerKey(callsign);
    });
    _rebuildMessages();
    _startHistory();
  }

  /// Returns to the Messenger conversation list.
  void _closeConversation() {
    _resetHistory();
    setState(() {
      _selectedBulletin = null;
      _selectedContact = null;
      _viewAllMessages = false;
    });
    _rebuildMessages();
  }

  Future<void> _clearMessages() async {
    final l10n = AppLocalizations.of(context);
    final inConversation = _selectedContact != null || _inBulletinView;
    final confirmed = await DialogHelper.showConfirmDialog(
      context,
      title: l10n.aprsClearTitle,
      message: inConversation
          ? l10n.aprsClearContactPrompt
          : l10n.aprsClearPrompt,
      okText: l10n.tabClear,
    );
    if (!confirmed || !mounted) return;

    // In a conversation, clear only that contact's messages; leave the rest.
    // The tab (and every other window, including the desktop host when this is
    // the hosted web page) updates in the event handlers below, while the
    // stores delete the messages so they do not reload on the next launch.
    if (inConversation) {
      _broker.dispatch(
        deviceId: _aprsDeviceId,
        name: clearAprsConversationEvent,
        data: <String, Object?>{'peer': _selectedBulletin ?? _selectedContact!},
        store: false,
      );
      return;
    }

    _broker.dispatch(
      deviceId: _aprsDeviceId,
      name: 'ClearAprsPackets',
      data: null,
      store: false,
    );
  }

  /// Removes every APRS message from the list (all APRS messages were cleared,
  /// here or in another window).
  void _onClearAprsPackets(int deviceId, String name, Object? data) {
    if (!mounted) return;
    _resetHistory();
    setState(() {
      _entries.clear();
      _bulletinUpdateCache = null;
      _internetEntryCount = 0;
      _rfEntryCount = 0;
      _messages = [];
    });
  }

  /// Removes the messages of the cleared conversation `data['peer']`.
  void _onClearAprsConversation(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final peer = data is Map ? data['peer']?.toString() : null;
    if (peer == null || peer.isEmpty) return;
    _resetHistory();
    setState(() {
      _removeEntries(
        _entries
            .where(
              (e) =>
                  e.peerCallsign != null &&
                  aprsConversationMatches(e.peerCallsign, peer),
            )
            .toSet(),
      );
    });
    _rebuildMessages();
  }

  void _resetHistory() {
    _historyTimeout?.cancel();
    _historyRequestId = null;
    _historyPending.clear();
    _historyBefore.clear();
    _historyHasMore
      ..clear()
      ..addAll(['rf', 'internet']);
    _historyStarted = false;
    _historyLimit = _historyPageSize;
    _historyLoading = false;
    _historyError = null;
  }

  bool get _historyAvailable =>
      _broker.getValue<bool>(1, 'StoredChatHistoryAvailable', false) == true;

  void _restartHistory() {
    _resetHistory();
    _rebuildMessages();
    _startHistory();
  }

  void _startHistory() {
    if (!_historyStarted && _hasContent && _historyAvailable) {
      _historyStarted = true;
      _continueHistory();
    }
  }

  void _loadOlderHistory() {
    if (_historyLoading) return;
    if (_historyError == null) {
      _historyLimit += _historyPageSize;
    }
    _historyStarted = true;
    _historyError = null;
    _continueHistory();
  }

  bool get _hasOlderMessages =>
      _entries.where(_entryInCurrentView).length > _historyLimit;

  void _continueHistory() {
    final matching = _entries.where(_entryInCurrentView).toList();
    // Scan both sources past one extra displayed message. Raw pages may
    // contain only telemetry, retransmissions, or echoes from the other source.
    final cutoff = matching.length > _historyLimit
        ? matching[matching.length - _historyLimit - 1]
                  .time
                  .millisecondsSinceEpoch *
              1000
        : null;
    final sources = _historyHasMore.where((source) {
      if (source == 'internet' && _selectedContact == null && !_inBulletinView && !_showAprsIs) {
        return false;
      }
      final before = _historyBefore[source];
      return cutoff == null || before == null || before[0] >= cutoff;
    });
    if (_historyAvailable && sources.isNotEmpty) {
      _historyPending
        ..clear()
        ..add(sources.first);
      // Defer the next page so synchronous broker responders cannot recurse
      // through an entire sparse archive on the same stack.
      _historyLoading = true;
      scheduleMicrotask(() {
        if (mounted && _historyLoading && _historyRequestId == null) {
          _requestHistoryPage();
        }
      });
    } else {
      _historyLoading = false;
    }
    _rebuildMessages();
  }

  void _requestHistoryPage() {
    setState(() {
      _historyLoading = true;
      _historyError = null;
      _historyRequestId = '$_historyClientId-${_historySerial++}';
    });
    _historyTimeout?.cancel();
    _historyTimeout = Timer(const Duration(seconds: 15), () {
      _failHistory(TimeoutException('Stored history request timed out'));
    });
    _broker.dispatch(
      deviceId: 1,
      name: 'RequestStoredChatHistory',
      store: false,
      data: {
        'requestId': _historyRequestId,
        'source': _historyPending.first,
        'before': _historyBefore[_historyPending.first],
        if (_selectedContact != null) 'peer': _selectedContact,
        if (_selectedBulletin != null) 'peer': _selectedBulletin,
      },
    );
  }

  void _onStoredHistoryPage(int deviceId, String name, Object? data) {
    if (!mounted ||
        _historyRequestId == null ||
        data is! Map ||
        data['requestId'] != _historyRequestId) {
      return;
    }
    _historyTimeout?.cancel();
    if (data['error'] != null) {
      _failHistory(StateError(data['error'].toString()));
      return;
    }
    try {
      final source = _historyPending.first;
      final previous = _historyBefore[source];
      final before = (data['before'] as List?)?.cast<int>();
      final hasMore = data['hasMore'] == true;
      if ((before != null && before.length != 2) ||
          (hasMore &&
              (before == null ||
                  (previous != null &&
                      (before[0] > previous[0] ||
                          (before[0] == previous[0] &&
                              before[1] >= previous[1])))))) {
        throw StateError('Stored history cursor did not advance');
      }
      final packets = <(AprsPacket, int)>[];
      for (final raw in data['entries'] as List) {
        final row = raw as Map;
        final json = Map<String, dynamic>.from(row['data'] as Map);
        if (json['invalid'] == true) continue;
        final aprs = AprsPacket.fromJson(json);
        final packet = aprs.packet;
        if (packet == null) continue;
        if (aprs.fromAprsIs && packet.addresses.length > 1) {
          final self = _stationId.isEmpty
              ? _callsign
              : '$_callsign-$_stationId';
          if (self.isNotEmpty &&
              packet.addresses[1].callSignWithId.toUpperCase() ==
                  self.toUpperCase()) {
            packet.incoming = false;
          }
        }
        packets.add((aprs, row['id'] as int));
      }
      for (final (aprs, id) in packets) {
        _addAprsPacket(
          aprs,
          !aprs.packet!.incoming,
          rebuild: false,
          updateDelivery: false,
          storedId: id,
        );
      }
      _historyBefore[source] = before;
      if (!hasMore) _historyHasMore.remove(source);
      _historyPending.removeAt(0);
      _historyRequestId = null;
      _historyLoading = false;
      _sortEntriesByTime();
      _continueHistory();
    } catch (error) {
      _failHistory(error);
    }
  }

  void _failHistory(Object error) {
    _broker.logError('APRS stored history: $error');
    if (!mounted) return;
    setState(() {
      _historyLoading = false;
      _historyRequestId = null;
      _historyPending.clear();
      _historyError = '$error';
    });
  }

  Widget? _buildHistoryHeader() {
    if (!_historyLoading && _historyError == null && !_hasOlderMessages) {
      return null;
    }
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        if (_historyError != null)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text('${l10n.commonError}: $_historyError'),
          ),
        if (_historyLoading)
          const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        else
          TextButton(
            onPressed: _loadOlderHistory,
            child: Text(
              _historyError == null ? l10n.chatReadMore : l10n.settingsRetry,
            ),
          ),
      ],
    );
  }

  void _showMenu(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final RenderBox button = context.findRenderObject() as RenderBox;
    final Offset offset = button.localToGlobal(Offset.zero);

    const menuItemPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 4);
    const menuItemHeight = 32.0;

    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        offset.dx,
        offset.dy + button.size.height,
        offset.dx + button.size.width,
        offset.dy,
      ),
      items: [
        PopupMenuItem<String>(value: 'observations', height: menuItemHeight,
          padding: menuItemPadding, child: Row(children: [
            const SizedBox(width: 20), Expanded(child: Text(l10n.aprsObservations)),
          ])),
        PopupMenuItem<String>(
          value: 'showAll',
          height: menuItemHeight,
          padding: menuItemPadding,
          child: Row(
            children: [
              SizedBox(
                width: 20,
                child: _showAllMessages
                    ? const Text('✓', style: TextStyle(fontSize: 14))
                    : null,
              ),
              Text(l10n.aprsShowAll),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'showAprsIs',
          height: menuItemHeight,
          padding: menuItemPadding,
          child: Row(
            children: [
              SizedBox(
                width: 20,
                child: _showAprsIs
                    ? const Text('✓', style: TextStyle(fontSize: 14))
                    : null,
              ),
              Text(l10n.aprsShowAprsIs),
            ],
          ),
        ),
        const PopupMenuDivider(height: 8),
        PopupMenuItem<String>(
          value: 'sendSms',
          height: menuItemHeight,
          padding: menuItemPadding,
          enabled:
              _allowTransmit &&
              (_hasAprsChannel ||
                  _aprsIsTransmitAvailable ||
                  _isAprsSatActive) &&
              (!_isRadioLockedForOtherUsage || _isAprsSatActive),
          child: Row(
            children: [const SizedBox(width: 20), Text(l10n.aprsSendSms)],
          ),
        ),
        PopupMenuItem<String>(
          value: 'weatherReport',
          height: menuItemHeight,
          padding: menuItemPadding,
          enabled:
              _allowTransmit &&
              (_hasAprsChannel ||
                  _aprsIsTransmitAvailable ||
                  _isAprsSatActive) &&
              (!_isRadioLockedForOtherUsage || _isAprsSatActive),
          child: Row(
            children: [const SizedBox(width: 20), Text(l10n.aprsWeatherReport)],
          ),
        ),
        const PopupMenuDivider(height: 8),
        PopupMenuItem<String>(
          value: 'beaconSettings',
          height: menuItemHeight,
          padding: menuItemPadding,
          enabled: _hasFullyConnectedRadio(),
          child: Row(
            children: [
              const SizedBox(width: 20),
              Text(l10n.aprsBeaconSettingsMenu),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'softwareBeacon',
          height: menuItemHeight,
          padding: menuItemPadding,
          child: Row(
            children: [
              const SizedBox(width: 20),
              Text(l10n.aprsSoftwareBeaconMenu),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'digipeater',
          height: menuItemHeight,
          padding: menuItemPadding,
          enabled: _hasFullyConnectedRadio() && !_isRadioLockedForOtherUsage,
          child: Row(
            children: [
              const SizedBox(width: 20),
              Text(l10n.aprsDigipeaterMenu),
            ],
          ),
        ),
        const PopupMenuDivider(height: 8),
        PopupMenuItem<String>(
          value: 'exportCsv',
          height: menuItemHeight,
          padding: menuItemPadding,
          enabled: _hasContent,
          child: Row(
            children: [const SizedBox(width: 20), Text(l10n.commsExportCsv)],
          ),
        ),
        PopupMenuItem<String>(
          value: 'exportTxt',
          height: menuItemHeight,
          padding: menuItemPadding,
          enabled: _hasContent,
          child: Row(
            children: [const SizedBox(width: 20), Text(l10n.commsExportTxt)],
          ),
        ),
        PopupMenuItem<String>(
          value: 'clear',
          height: menuItemHeight,
          padding: menuItemPadding,
          // Nothing to clear while viewing the conversation list.
          enabled: _hasContent,
          child: Row(
            children: [const SizedBox(width: 20), Text(l10n.tabClear)],
          ),
        ),
        if (windowService.canDetach) ...[
          const PopupMenuDivider(height: 8),
          PopupMenuItem<String>(
            value: 'detach',
            height: menuItemHeight,
            padding: menuItemPadding,
            child: Row(
              children: [const SizedBox(width: 20), Text(l10n.tabDetach)],
            ),
          ),
        ],
      ],
    ).then((value) {
      if (value == null || !mounted) return;
      switch (value) {
        case 'observations':
          if (context.mounted) showAprsObservationsDialog(context);
          break;
        case 'showAll':
          _toggleShowAll();
          break;
        case 'showAprsIs':
          _toggleShowAprsIs();
          break;
        case 'sendSms':
          _sendSmsMessage();
          break;
        case 'weatherReport':
          _sendWeatherReport();
          break;
        case 'beaconSettings':
          if (context.mounted) showEditBeaconSettingsDialog(context);
          break;
        case 'softwareBeacon':
          if (context.mounted) showSoftwareBeaconDialog(context);
          break;
        case 'digipeater':
          if (context.mounted) showDigipeaterDialog(context);
          break;
        case 'exportCsv':
          _exportVisibleMessages(CommsExportFormat.csv);
          break;
        case 'exportTxt':
          _exportVisibleMessages(CommsExportFormat.txt);
          break;
        case 'clear':
          _clearMessages();
          break;
        case 'detach':
          _detachWindow();
          break;
      }
    });
  }

  Future<void> _detachWindow() async {
    await windowService.createWindow('aprs');
  }

  /// Saves the messages currently shown in the open APRS view.
  Future<void> _exportVisibleMessages(CommsExportFormat format) async {
    if (!_hasContent) return;
    final messages = [for (final m in _messages) _aprsExportMessage(m)];
    if (messages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).commsNoMessagesToSave),
        ),
      );
      return;
    }
    await saveMessagesToFile(context, messages, format, 'aprs');
  }

  ChatMessage _aprsExportMessage(ChatMessage m) {
    final e = m.tag;
    if (e is! _AprsEntry) return m;
    final addressee = e.aprsPacket.messageData.addressee.trim();
    final fromAprsIs = e.aprsPacket.fromAprsIs;
    return _withDetails(
      m,
      CommsMessageDetails(
        encoding: fromAprsIs ? 'APRS-IS' : 'APRS',
        time: e.time,
        channel: fromAprsIs ? 'APRS-IS' : e.packet.channelName,
        isReceived: !e.sender,
        source: e.senderCallsign,
        destination: addressee.isNotEmpty ? addressee : e.peerCallsign,
        latitude: e.latitude,
        longitude: e.longitude,
        text: e.messageText.trim(),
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

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Match the Satellite tab: side-by-side (list + content) when very
        // wide, single-view switch otherwise, using the same 720px trigger.
        final wide = constraints.maxWidth >= 720;
        final handlesBack = isTabVisible && !wide && _hasContent;
        return PopScope(
          canPop: !handlesBack,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop && handlesBack) _closeConversation();
          },
          child: wide ? _buildWideLayout(context) : _buildNarrowLayout(context),
        );
      },
    );
  }

  /// Narrow (single-column) layout: the conversation list OR the selected
  /// content (all messages / a conversation) takes over the whole tab.
  Widget _buildNarrowLayout(BuildContext context) {
    // Conversation list view: header + list, no input panel.
    if (!_hasContent) {
      return Column(
        children: [
          _buildHeader(),
          if (_showMissingChannel) _buildMissingChannelBanner(),
          Expanded(child: _buildMessengerList()),
        ],
      );
    }
    return Column(
      children: [
        _buildHeader(),
        if (_showMissingChannel) _buildMissingChannelBanner(),
        Expanded(child: _buildConversationContent(context)),
      ],
    );
  }

  /// Wide layout: the conversation list is pinned on the left and the selected
  /// content (all messages / a conversation) is shown on the right.
  Widget _buildWideLayout(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasContent = _hasContent;
    return Column(
      children: [
        _buildHeader(wide: true),
        if (_showMissingChannel) _buildMissingChannelBanner(),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 320, child: _buildMessengerList()),
              const VerticalDivider(width: 1),
              Expanded(
                child: hasContent
                    ? _buildConversationContent(context)
                    : Center(
                        child: Text(
                          AppLocalizations.of(context).aprsSelectConversation,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The selected content (all messages / a conversation): the chat feed with
  /// its optional missing-route banner, avatar overlay and input panel.
  Widget _buildConversationContent(BuildContext context) {
    final showComposer = _allowTransmit && !_inBulletinView;
    return Column(
      children: [
        if (_selectedContactRouteMissing) _buildMissingRouteBanner(),
        Expanded(
          child: DragTarget<radio.RadioChannelInfo>(
            onWillAcceptWithDetails: (_) => !_inBulletinView,
            onAcceptWithDetails: (details) => _onChannelDropped(details.data),
            builder: (context, candidate, rejected) {
              final channelHover = candidate.isNotEmpty;
              return Stack(
                children: [
                  Positioned.fill(
                    child: ChatWidget(
                      key: ValueKey(_selectedBulletin ?? _selectedContact),
                      messages: _messages,
                      composer: showComposer
                          ? (
                              focusNode: _messageFocusNode,
                              controller: _messageController,
                            )
                          : null,
                      composerAutofocusTarget: (
                        _viewAllMessages,
                        _selectedContact,
                      ),
                      messageBodyBuilder: _inOtaConversation ? _buildOtaMessageBody :
                          _inWinlinkConversation ? _buildWinlinkMessageBody :
                          isFindPeer(_selectedContact) ? _buildFindMessageBody : _buildBulletinBody,
                      messagePrefixBuilder: _inOtaConversation ? _buildOtaMessagePrefix : null,
                      historyHeader: _buildHistoryHeader(),
                      onMessageDoubleTap: _onMessageDoubleTap,
                      onMessageContextMenu: _onMessageContextMenu,
                      onMessageIconTap: _onMessageIconTap,
                    ),
                  ),
                  if (_selectedContact != null)
                    _buildConversationAvatarOverlay(),
                  if (_selectedBulletin == AprsBulletinAddress.allThreadKey &&
                      _aprsIsBulletins)
                    Positioned(
                      top: 12, right: 12, width: 40, height: 40,
                      child: _buildBulletinCommandsMenu(),
                    ),
                  if (channelHover)
                    Positioned.fill(
                      child: IgnorePointer(child: _buildChannelDropOverlay()),
                    ),
                ],
              );
            },
          ),
        ),
        if (showComposer) _buildInputPanel(),
      ],
    );
  }

  Widget? _buildBulletinBody(BuildContext context, ChatMessage message) {
    final entry = message.tag;
    if (entry is! _AprsEntry || entry.aprsPacket.messageData.bulletin == null ||
        entry.messageText.trim().isNotEmpty) {
      return null;
    }
    return Text(AppLocalizations.of(context).aprsBulletinCleared);
  }

  void _openBulletins(String key) {
    _resetHistory();
    setState(() {
      _selectedBulletin = key;
      _selectedContact = null;
      _viewAllMessages = false;
    });
    _rebuildMessages();
    _startHistory();
  }

  Widget? _buildWinlinkMessageBody(BuildContext context, ChatMessage message) {
    final entry = message.tag;
    if (entry is! _AprsEntry || message.isSender ||
        aprsPeerKey(message.senderCallsign) != 'WLNK' ||
        entry.peerCallsign != 'WLNK' ||
        message.authState == ChatAuthState.failed) {
      return null;
    }
    final recipient = aprsPeerKey(entry.aprsPacket.messageData.addressee);
    final local = _stationId.isEmpty ? _callsign : '$_callsign-$_stationId';
    if (recipient != aprsPeerKey(_callsign) && recipient != aprsPeerKey(local)) {
      return null;
    }
    final challenge = WinlinkSecurity.aprsLoginChallenge(message.message);
    if (challenge == null) return null;
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message.message, style: const TextStyle(fontSize: 14, color: Colors.black)),
        TextButton(
          onPressed: _allowTransmit && _pendingCompose == null
              ? () => _prepareWinlinkResponse(challenge) : null,
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: const Color(0xFF0B57D0),
            textStyle: const TextStyle(fontSize: 14, decoration: TextDecoration.underline),
          ),
          child: Text(l10n.aprsWinlinkPrepareResponse),
        ),
      ],
    );
  }

  void _prepareWinlinkResponse(String challenge) {
    if (!_inWinlinkConversation || !_allowTransmit || _pendingCompose != null) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final password = _broker.getValue<String>(0, 'WinlinkPassword', '') ?? '';
    if (HostBridge.isHosted || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.aprsWinlinkPasswordRequired)),
      );
      return;
    }
    try {
      final response = WinlinkSecurity.aprsLoginResponse(challenge, password);
      _messageController.text = response;
      _messageController.selection = TextSelection.collapsed(offset: response.length);
      _messageFocusNode.requestFocus();
    } on FormatException {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.aprsWinlinkInvalidPassword)),
      );
    }
  }

  Future<void> _prepareOtaCommand(String command) async {
    final l10n = AppLocalizations.of(context);
    var edited = command;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.otaPrepareCommand),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(l10n.otaCommandHelp),
            if (otaCommandRequiresRf(command)) Text(l10n.otaRfRequired),
            if (otaCommandFamily(command) == 'HOST') Text(l10n.otaPositionHelp),
            if (otaCommandFamily(command) == 'BLAST') Text(l10n.otaBlastWarning),
            if (otaCommandFamily(command) == 'DONE') Text(l10n.otaDoneWarning),
            if (_messageController.text.isNotEmpty) Text(l10n.otaReplaceDraft),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: command,
              onChanged: (value) => edited = value,
              autofocus: true,
              decoration: InputDecoration(labelText: l10n.otaCommand),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.commonCancel)),
          TextButton(onPressed: () => Navigator.pop(dialogContext, edited),
              child: Text(l10n.otaUseCommand)),
        ],
      ),
    );
    if (!mounted || !_inOtaConversation || result == null) return;
    _fillOtaDraft(result);
  }

  bool _isLocalOtaReply(ChatMessage message) {
    final entry = message.tag;
    if (entry is! _AprsEntry || message.isSender ||
        !isOtaPeer(message.senderCallsign)) {
      return false;
    }
    final recipient = aprsPeerKey(entry.aprsPacket.messageData.addressee);
    final local = _stationId.isEmpty ? _callsign : '$_callsign-$_stationId';
    return recipient == aprsPeerKey(_callsign) || recipient == aprsPeerKey(local);
  }

  Widget? _buildFindMessageBody(BuildContext context, ChatMessage message) {
    final entry = message.tag;
    if (message.isSender ||
        message.authState == ChatAuthState.failed ||
        !isFindPeer(message.senderCallsign) ||
        entry is! _AprsEntry ||
        entry.aprsPacket.dataType != PacketDataType.message) {
      return null;
    }
    final recipient = aprsPeerKey(entry.aprsPacket.messageData.addressee);
    final local = _stationId.isEmpty ? _callsign : '$_callsign-$_stationId';
    if (recipient != aprsPeerKey(_callsign) && recipient != aprsPeerKey(local)) {
      return null;
    }
    final reply = decodeFindReply(message.message);
    return reply == null ? null : FindMessageBody(reply: reply);
  }

  Widget? _buildOtaMessagePrefix(BuildContext context, ChatMessage message) {
    if (_isLocalOtaReply(message) &&
        message.authState != ChatAuthState.failed &&
        message.message.trimLeft().startsWith('You earned')) {
      return const Icon(Icons.celebration, size: 20, color: Colors.black);
    }
    return null;
  }

  Widget? _buildOtaMessageBody(BuildContext context, ChatMessage message) {
    if (!_isLocalOtaReply(message) || message.authState == ChatAuthState.failed) {
      return null;
    }
    final reply = decodeOtaReply(message.message);
    if (reply == null) return null;
    final ValueChanged<String>? onChase = _allowTransmit && _pendingCompose == null
        ? (station) => _fillOtaDraft('CHASE $station') : null;
    if (message.message.trim().startsWith('CQ!') &&
        reply.kind == OtaReplyKind.ops && reply.ops.isNotEmpty) {
      return OtaCqMessageBody(
        reply: reply, onChase: onChase,
        onInfo: _allowTransmit && _pendingCompose == null
            ? (station) => _fillOtaDraft('INFO! $station') : null,
      );
    }
    if (message.message.trim().startsWith('INFO!') &&
        const {OtaReplyKind.info, OtaReplyKind.description, OtaReplyKind.missing}
            .contains(reply.kind)) {
      return OtaInfoMessageBody(reply: reply, onChase: onChase);
    }
    if (const {
      OtaReplyKind.beaconHost, OtaReplyKind.beaconChase, OtaReplyKind.chasing,
      OtaReplyKind.pendingQsl, OtaReplyKind.confirmed, OtaReplyKind.hosting,
      OtaReplyKind.complete, OtaReplyKind.time, OtaReplyKind.chasers,
    }.contains(reply.kind)) {
      return OtaActivityMessageBody(
        reply: reply,
        localStation: _stationId.isEmpty ? _callsign : '$_callsign-$_stationId',
        onCommand: _allowTransmit && _pendingCompose == null ? _fillOtaDraft : null,
        onBeaconSettings: () => showEditBeaconSettingsDialog(context),
        onSendBeacon: _softwareBeacon.isActive ? _sendSoftwareBeaconNow : null,
        onOpenLink: _openOtaWebsite,
      );
    }
    return null;
  }

  bool get _otaHosting {
    DateTime? started;
    final local = aprsPeerKey(_stationId.isEmpty ? _callsign : '$_callsign-$_stationId');
    for (final message in _messages.where(_isLocalOtaReply)) {
      if (message.authState == ChatAuthState.failed) continue;
      final reply = decodeOtaReply(message.message);
      if (reply?.kind == OtaReplyKind.hosting &&
          aprsPeerKey(reply!.station!) == local) {
        started = message.time;
      }
      if (reply?.kind == OtaReplyKind.complete) started = null;
    }
    final age = started == null ? null : DateTime.now().difference(started);
    return age != null && age >= Duration.zero && age < const Duration(hours: 2);
  }

  Future<void> _openOtaWebsite(Uri uri) async {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).otaOpenFailed),
      ));
    }
  }

  Future<void> _selectOtaCommand(String command) async {
    if (!_inOtaConversation) return;
    switch (command) {
      case 'beacon':
        await showEditBeaconSettingsDialog(context);
      case 'handbook':
        await _openOtaWebsite(Uri.https('aprsota.org', '/handbook'));
      case 'activity':
        await _openOtaWebsite(Uri.https('aprsota.org', '/${_callsign.toUpperCase()}'));
      default:
        if (!_allowTransmit || _pendingCompose != null) return;
        if (_messageController.text.isNotEmpty ||
            const {'HOST', 'CHASE', 'QSL', 'BLAST', 'DONE'}
                .contains(otaCommandFamily(command))) {
          await _prepareOtaCommand(command);
        } else {
          _fillOtaDraft(command);
        }
    }
  }

  Widget _buildOtaCommandsMenu() {
    final l10n = AppLocalizations.of(context);
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      child: PopupMenuButton<String>(
        tooltip: l10n.otaCommands,
        icon: const Icon(Icons.more_horiz, size: 22),
        onSelected: _selectOtaCommand,
        itemBuilder: (_) {
          final hosting = _otaHosting;
          final commands = <(String, String, IconData)>[
            (l10n.otaCheckSetup, 'PING', Icons.network_check),
            (l10n.otaFindOps, 'CQ!', Icons.search),
            (l10n.otaHost, 'HOST', Icons.cell_tower),
            (l10n.otaDetails, hosting ? 'INFO!' : 'INFO! ', Icons.info_outline),
            (l10n.otaChase, 'CHASE ', Icons.flag_outlined),
            if (hosting) ...[
              ('TIME', 'TIME!', Icons.timer_outlined),
              ('CHASERS', 'CHASERS!', Icons.people_outline),
              ('QSL', 'QSL ', Icons.reply),
              ('STAY', 'STAY', Icons.more_time),
              ('BLAST', 'BLAST ', Icons.campaign_outlined),
              (l10n.otaEndOp, 'DONE', Icons.stop_circle_outlined),
            ],
          ];
          return [
            for (final (label, command, icon) in commands)
              PopupMenuItem(
                value: command, enabled: _allowTransmit && _pendingCompose == null,
                child: Row(children: [
                  Icon(icon, size: 18), const SizedBox(width: 12), Text(label),
                ]),
              ),
            const PopupMenuDivider(),
            for (final (label, command, icon) in [
              (l10n.otaBeaconSettings, 'beacon', Icons.location_on_outlined),
              (l10n.otaHandbook, 'handbook', Icons.help_outline),
              (l10n.otaMyActivity, 'activity', Icons.open_in_new),
            ])
              PopupMenuItem(value: command, child: Row(children: [
                Icon(icon, size: 18), const SizedBox(width: 12), Text(label),
              ])),
          ];
        },
      ),
    );
  }

  void _fillOtaDraft(String command) {
    if (!_inOtaConversation) return;
    _messageController.value = TextEditingValue(
      text: command, selection: TextSelection.collapsed(offset: command.length),
    );
    _messageFocusNode.requestFocus();
  }

  Future<void> _prepareWeatherForecast(AprsWeatherForecast forecast) async {
    if (!_inWeatherConversation || !_allowTransmit || _pendingCompose != null) {
      return;
    }
    final message = await showAprsWeatherDialog(
      context,
      forecast: forecast,
      replaceDraft: _messageController.text.isNotEmpty,
    );
    if (!mounted || !_inWeatherConversation || !_allowTransmit ||
        _pendingCompose != null || message == null) {
      return;
    }
    _messageController.value = TextEditingValue(
      text: message,
      selection: TextSelection.collapsed(offset: message.length),
    );
    _messageFocusNode.requestFocus();
  }

  Widget _buildWeatherCommandsMenu() {
    final l10n = AppLocalizations.of(context);
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      child: PopupMenuButton<AprsWeatherForecast>(
        tooltip: l10n.wxTitle,
        icon: const Icon(Icons.more_horiz, size: 22),
        onSelected: _prepareWeatherForecast,
        itemBuilder: (_) => [
          for (final (label, forecast, icon) in [
            (l10n.wxToday, AprsWeatherForecast.today, Icons.wb_sunny_outlined),
            (l10n.wxTonight, AprsWeatherForecast.tonight, Icons.nightlight_outlined),
            (l10n.wxTomorrow, AprsWeatherForecast.tomorrow, Icons.event_outlined),
            (l10n.wxReportFull, AprsWeatherForecast.full, Icons.article_outlined),
          ])
            PopupMenuItem(
              value: forecast,
              enabled: _allowTransmit && _pendingCompose == null,
              child: Row(children: [
                Icon(icon, size: 18),
                const SizedBox(width: 12),
                Flexible(child: Text(label)),
              ]),
            ),
        ],
      ),
    );
  }

  Future<void> _selectJokeCommand(String command) async {
    if (!_inJokeConversation || !_allowTransmit || _pendingCompose != null) {
      return;
    }
    if (_messageController.text.isNotEmpty) {
      final l10n = AppLocalizations.of(context);
      final confirmed = await DialogHelper.showConfirmDialog(
        context,
        title: l10n.aprsJokeCommands,
        message: '$command\n\n${l10n.aprsWinlinkReplaceDraft}',
        okText: l10n.commonOk,
        cancelText: l10n.commonCancel,
      );
      if (!confirmed) return;
    }
    if (!mounted || !_inJokeConversation || !_allowTransmit ||
        _pendingCompose != null) {
      return;
    }
    _messageController.value = TextEditingValue(
      text: command,
      selection: TextSelection.collapsed(offset: command.length),
    );
    _messageFocusNode.requestFocus();
  }

  Widget _buildBulletinCommandsMenu() {
    final l10n = AppLocalizations.of(context);
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      child: PopupMenuButton<AprsBulletinAction>(
        tooltip: l10n.aprsBulletins,
        icon: const Icon(Icons.more_horiz, size: 22),
        onSelected: _sendBulletin,
        itemBuilder: (_) => [
          for (final (action, label, icon) in [
            (
              AprsBulletinAction.post,
              l10n.aprsPostBulletinMenu,
              Icons.campaign_outlined,
            ),
            (AprsBulletinAction.clear, l10n.aprsClearBulletinMenu, Icons.clear),
          ])
            PopupMenuItem(
              value: action,
              enabled: _canSendBulletin,
              child: Row(children: [
                Icon(icon, size: 18),
                const SizedBox(width: 12),
                Text(label),
              ]),
            ),
        ],
      ),
    );
  }

  Widget _buildJokeCommandsMenu() {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      child: PopupMenuButton<String>(
        tooltip: AppLocalizations.of(context).aprsJokeCommands,
        icon: const Icon(Icons.more_horiz, size: 22),
        onSelected: _selectJokeCommand,
        itemBuilder: (_) => [
          for (final (command, icon) in [
            ('borat', Icons.face_outlined),
            ('dadjoke', Icons.sentiment_satisfied_outlined),
            ('fortune', Icons.auto_awesome_outlined),
            ('joke', Icons.sentiment_very_satisfied_outlined),
            ('ping', Icons.network_ping),
            ('version', Icons.info_outline),
          ])
            PopupMenuItem(
              value: command,
              enabled: _allowTransmit && _pendingCompose == null,
              child: Row(children: [
                Icon(icon, size: 18),
                const SizedBox(width: 12),
                Text(command),
              ]),
            ),
        ],
      ),
    );
  }

  Future<void> _selectWinlinkCommand(String command) async {
    if (!_inWinlinkConversation || !_allowTransmit || _pendingCompose != null) {
      return;
    }
    var draft = command;
    if (command == 'R' || _messageController.text.isNotEmpty) {
      final l10n = AppLocalizations.of(context);
      var number = 1;
      final result = await showDialog<String>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(l10n.aprsWinlinkCommands),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (command == 'R')
                  DropdownButtonFormField<int>(
                    initialValue: number,
                    decoration: InputDecoration(
                      labelText: l10n.aprsWinlinkMessageNumber,
                    ),
                    items: [
                      for (var i = 1; i <= 5; i++)
                        DropdownMenuItem(value: i, child: Text('$i')),
                    ],
                    onChanged: (value) {
                      if (value != null) setDialogState(() => number = value);
                    },
                  )
                else
                  Text(command),
                if (_messageController.text.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(l10n.aprsWinlinkReplaceDraft),
                ],
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext),
                  child: Text(l10n.commonCancel)),
              TextButton(
                onPressed: () => Navigator.pop(
                    dialogContext, command == 'R' ? 'R$number' : command),
                child: Text(l10n.commonOk),
              ),
            ],
          ),
        ),
      );
      if (result == null) return;
      draft = result;
    }
    if (!mounted || !_inWinlinkConversation || !_allowTransmit ||
        _pendingCompose != null) {
      return;
    }
    _messageController.value = TextEditingValue(
      text: draft, selection: TextSelection.collapsed(offset: draft.length),
    );
    _messageFocusNode.requestFocus();
  }

  Widget _buildWinlinkCommandsMenu() {
    final l10n = AppLocalizations.of(context);
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      child: PopupMenuButton<String>(
        tooltip: l10n.aprsWinlinkCommands,
        icon: const Icon(Icons.more_horiz, size: 22),
        onSelected: _selectWinlinkCommand,
        itemBuilder: (_) => [
          for (final (label, command, icon) in [
            (l10n.aprsWinlinkListMail, 'L', Icons.mail_outline),
            (l10n.aprsWinlinkReadMail, 'R', Icons.mark_email_read_outlined),
            (l10n.aprsWinlinkGateways, 'G3', Icons.cell_tower),
            (l10n.aprsWinlinkAliases, 'AL', Icons.contacts_outlined),
            (l10n.aprsWinlinkHelp, 'H', Icons.help_outline),
            (l10n.aprsWinlinkInfo, 'I', Icons.info_outline),
            (l10n.aprsWinlinkLogoff, 'BYE', Icons.logout),
          ])
            PopupMenuItem(
              value: command,
              enabled: _allowTransmit && _pendingCompose == null,
              child: Row(children: [
                Icon(icon, size: 18),
                const SizedBox(width: 12),
                Flexible(child: Text('$label ($command${command == 'R' ? '#' : ''})')),
              ]),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Messenger mode
  // ---------------------------------------------------------------------------

  /// Corner overlay shown in a conversation: a filled top-right triangle (so
  /// scrolling messages don't peek around the avatar) with the contact avatar
  /// on top. Tapping it opens the contact edit dialog.
  Widget _buildConversationAvatarOverlay() {
    final callsign = _selectedContact!;
    final scheme = Theme.of(context).colorScheme;
    final avatar = _avatarDataFor(callsign);
    final hasCommands = _inOtaConversation || _inWeatherConversation ||
        _inWinlinkConversation || _inJokeConversation;
    const double corner = 104;
    return Positioned(
      top: 0,
      right: 0,
      child: SizedBox(
        width: hasCommands ? 152 : corner,
        height: corner,
        child: Stack(
          children: [
            Positioned(
              top: 0, right: 0, width: corner, height: corner,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: ContactCornerTrianglePainter(scheme.surfaceContainerHigh),
                ),
              ),
            ),
            if (hasCommands)
              Positioned(
                top: 20, right: 84, width: 40, height: 40,
                child: _inOtaConversation
                    ? _buildOtaCommandsMenu()
                    : _inWeatherConversation
                        ? _buildWeatherCommandsMenu()
                        : _inWinlinkConversation
                            ? _buildWinlinkCommandsMenu()
                            : _buildJokeCommandsMenu(),
              ),
            Positioned(
              top: 8,
              right: 8,
              child: Tooltip(
                message: _contactDisplayName(callsign),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _editSelectedContact,
                  child: ContactAvatar(
                    callsign: callsign,
                    avatarIcon: avatar.icon,
                    avatarImage: avatar.image,
                    radius: 32,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Opens the contact edit dialog for the selected conversation peer, creating
  /// an APRS contact if one does not exist yet, and persists the result.
  Future<void> _editSelectedContact() async {
    final callsign = _selectedContact;
    if (callsign == null) return;

    final stations = <StationInfo>[];
    final raw = _broker.getValueDynamic(0, 'Stations', null);
    if (raw is List) {
      for (final item in raw) {
        if (item is Map<String, dynamic>) {
          stations.add(StationInfo.fromJson(item));
        } else if (item is Map) {
          stations.add(StationInfo.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    // Prefer an existing contact matching this peer. SMS peers are the phone
    // number's digits, so match SMS contacts by their digits-only id. A peer
    // that is all digits is an SMS phone number even when not yet saved as a
    // contact, so a new one opens as an SMS (not APRS) contact.
    final isSms = _isSmsPeer(callsign);
    StationInfo? existing;
    for (final s in stations) {
      final sid = isSms ? _digitsOnly(s.callsign) : s.callsign.toUpperCase();
      if (sid != callsign) continue;
      existing = s;
      final preferred = isSms ? StationType.sms : StationType.aprs;
      if (s.stationType == preferred) break;
    }

    final result = await showStationDialog(
      context,
      existing:
          existing ??
          StationInfo(
            callsign: callsign,
            stationType: isSms ? StationType.sms : StationType.aprs,
          ),
    );
    if (result == null || !mounted) return;

    stations.removeWhere(
      (s) =>
          s.callsign == result.callsign && s.stationType == result.stationType,
    );
    stations.add(result);
    _broker.dispatch(
      deviceId: 0,
      name: 'Stations',
      data: stations.map((s) => s.toJson()).toList(),
    );
  }

  /// Display name for a conversation peer: the address-book name if known,
  /// otherwise the callsign.
  String _contactDisplayName(String callsign) {
    return _contactNames[callsign.toUpperCase()] ?? callsign;
  }

  /// Digits-only form of a phone number, used as the SMS conversation key.
  String _digitsOnly(String s) => aprsDigitsOnly(s);

  /// Conversation key for a callsign: uppercased, with a "-0" SSID dropped so
  /// "SMS" and "SMS-0" share one thread.
  static String _peerKey(String callsign) => aprsPeerKey(callsign);

  /// SMS threads use the phone number's digits as the peer key, even when the
  /// number isn't saved in the address book.
  bool _isSmsPeer(String peer) =>
      _smsContacts.contains(peer) || RegExp(r'^[0-9]+$').hasMatch(peer);

  /// Whether [callsign] is the APRS SMS gateway (SMS / SMSGTE, any SSID).
  bool _senderIsSmsGateway(String callsign) => isAprsSmsGateway(callsign);


  bool _hasBulletinContact(String publisher) {
    final key = aprsPeerKey(publisher);
    return _addressBookIds.contains(key) && !_smsContacts.contains(key);
  }

  /// Builds the ordered list of Messenger conversations from message history and
  /// the APRS address book. Peers with recent messages come first (most recent
  /// on top); address-book contacts with no messages follow, sorted by name.
  List<_AprsConversation> _buildConversations() {
    final byPeer = <String, _AprsEntry>{};
    for (final e in _entries) {
      final peer = e.peerCallsign;
      if (peer == null || peer.isEmpty) continue;
      if (e.aprsPacket.messageData.bulletin != null &&
          (!_aprsIsBulletins ||
              !_hasBulletinContact(e.senderCallsign) ||
              !_bulletinUpdates.contains(e.aprsPacket))) {
        continue;
      }
      final key = peer.toUpperCase();
      final existing = byPeer[key];
      if (existing == null || e.time.isAfter(existing.time)) {
        byPeer[key] = e;
      }
    }

    final conversations = <_AprsConversation>[];
    for (final entry in byPeer.entries) {
      final e = entry.value;
      conversations.add(
        _AprsConversation(
          bulletin: e.aprsPacket.messageData.bulletin != null,
          callsign: entry.key,
          name: _contactNames[entry.key],
          lastMessage: e.messageText.trim(),
          lastTime: e.time,
          lastFromMe: e.sender,
        ),
      );
    }
    conversations.sort((a, b) => b.lastTime!.compareTo(a.lastTime!));

    // Append address-book contacts (APRS + SMS) that have no message history.
    final existingKeys = byPeer.keys.toSet();
    final extras = <_AprsConversation>[];
    for (final id in _addressBookIds) {
      if (existingKeys.contains(id)) continue;
      extras.add(
        _AprsConversation(
          callsign: id,
          name: _contactNames[id],
          lastMessage: '',
          lastTime: null,
          lastFromMe: false,
        ),
      );
    }
    extras.sort(
      (a, b) => _contactDisplayName(
        a.callsign,
      ).toLowerCase().compareTo(_contactDisplayName(b.callsign).toLowerCase()),
    );

    return [...conversations, ...extras];
  }

  /// Avatar data (custom logo / image) for a conversation peer, or none.
  ({String? icon, String? image}) _avatarDataFor(String callsign) {
    final a = _contactAvatars[callsign.toUpperCase()];
    return (icon: a?.icon, image: a?.image);
  }

  Widget _buildMessengerList() {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final conversations = _buildConversations();
    final feeds = <Widget>[
      _buildAllMessagesTile(),
      if (_aprsIsBulletins) _buildBulletinTile(),
    ];

    return Column(
      children: [
        Expanded(
          // The "All ... Messages" feeds are always shown first, followed by
          // the per-contact conversations.
          child: ListView.separated(
            itemCount: conversations.length + feeds.length,
            separatorBuilder: (_, _) =>
                Divider(height: 1, color: scheme.outlineVariant),
            itemBuilder: (context, index) {
              if (index < feeds.length) return feeds[index];
              return _buildConversationTile(conversations[index - feeds.length]);
            },
          ),
        ),
        Divider(height: 1, color: scheme.outlineVariant),
        // Add-contact action, styled like the Contacts tab bottom bar.
        Container(
          height: 50,
          decoration: BoxDecoration(color: scheme.surfaceContainerHigh),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          clipBehavior: Clip.hardEdge,
          child: Row(
            children: [
              SizedBox(
                height: 34,
                child: PopupMenuButton<String>(
                  onSelected: (value) {
                    switch (value) {
                      case 'aprs':
                        _openAddContact(StationType.aprs);
                      case 'sms':
                        _openAddContact(StationType.sms);
                    }
                  },
                  tooltip: '',
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'aprs',
                      child: Text(l10n.stationTitleAprs),
                    ),
                    PopupMenuItem(
                      value: 'sms',
                      child: Text(l10n.stationTitleSms),
                    ),
                  ],
                  child: ElevatedButton(
                    onPressed: null,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      disabledBackgroundColor: Theme.of(
                        context,
                      ).colorScheme.primary,
                      disabledForegroundColor: Theme.of(
                        context,
                      ).colorScheme.onPrimary,
                    ),
                    child: Text(l10n.aprsAddContact),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The list entry that opens the combined APRS feed (all messages). Shown at
  /// the top of the conversation list with a generic icon instead of an avatar.
  Widget _buildAllMessagesTile() {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    return ListTile(
      selected: _viewAllMessages,
      selectedTileColor: scheme.primaryContainer.withValues(alpha: 0.4),
      leading: CircleAvatar(
        backgroundColor: scheme.primaryContainer,
        child: Icon(Icons.forum, color: scheme.onPrimaryContainer),
      ),
      title: Text(
        l10n.aprsAllMessages,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      onTap: _openAllMessages,
    );
  }

  Widget _buildBulletinTile([_AprsConversation? conversation]) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final key = conversation?.callsign ?? AprsBulletinAddress.allThreadKey;
    return ListTile(
      selected: _selectedBulletin == key,
      selectedTileColor: scheme.primaryContainer.withValues(alpha: 0.4),
      leading: CircleAvatar(
        backgroundColor: scheme.primaryContainer,
        child: Icon(Icons.campaign, color: scheme.onPrimaryContainer),
      ),
      title: Text(conversation == null ? l10n.aprsBulletins : _bulletinTitle(key),
          maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: conversation == null ? null : Text(conversation.lastMessage,
          maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: conversation?.lastTime == null ? null : Text(
        conversationRelativeTimeShort(conversation!.lastTime!),
        style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
      ),
      onTap: () => _openBulletins(key),
    );
  }

  Widget _buildConversationTile(_AprsConversation c) {
    if (c.bulletin) return _buildBulletinTile(c);
    final scheme = Theme.of(context).colorScheme;
    final title = _contactDisplayName(c.callsign);
    final preview = c.lastMessage.isEmpty
        ? ''
        : (c.lastFromMe ? '→ ${c.lastMessage}' : c.lastMessage);
    final avatar = _avatarDataFor(c.callsign);
    return ListTile(
      selected:
          !_viewAllMessages && _selectedContact == c.callsign,
      selectedTileColor: scheme.primaryContainer.withValues(alpha: 0.4),
      leading: ContactAvatar(
        callsign: c.callsign,
        avatarIcon: avatar.icon,
        avatarImage: avatar.image,
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: preview.isEmpty
          ? null
          : Text(preview, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: c.lastTime == null
          ? null
          : Text(
              conversationRelativeTimeShort(c.lastTime!),
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
      onTap: () => _openConversation(c.callsign),
    );
  }

  /// Opens the add-station dialog (locked to [type]) and persists the new
  /// contact to the address book.
  Future<void> _openAddContact(StationType type) async {
    final station = await showStationDialog(context, fixedType: type);
    if (station == null || !mounted) return;
    final raw = _broker.getValueDynamic(0, 'Stations', null);
    final stations = <StationInfo>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map<String, dynamic>) {
          stations.add(StationInfo.fromJson(item));
        } else if (item is Map) {
          stations.add(StationInfo.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    final exists = stations.any(
      (s) =>
          s.callsign == station.callsign &&
          s.stationType == station.stationType,
    );
    if (!exists) {
      stations.add(station);
      _broker.dispatch(
        deviceId: 0,
        name: 'Stations',
        data: stations.map((s) => s.toJson()).toList(),
      );
    }
    // Open the conversation with the new contact. SMS conversations are keyed
    // by the digits-only phone number to match gateway message threading.
    final peerKey = station.stationType == StationType.sms
        ? _digitsOnly(station.callsign)
        : station.callsign;
    if (peerKey.isNotEmpty) {
      _openConversation(peerKey);
    }
  }

  Widget _buildBeaconIcon() {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final bool isWarning = _beaconOnCurrentChannel;
    final Color color = isWarning ? scheme.error : scheme.tertiary;
    final String tooltip = isWarning
        ? l10n.aprsBeaconWarning
        : l10n.aprsBeaconActive(_formatBeaconInterval(_beaconInterval));

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: () => showEditBeaconSettingsDialog(context),
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(Icons.wifi_tethering, color: color, size: 24),
        ),
      ),
    );
  }

  Widget _buildSoftwareBeaconIcon() {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final tooltip = _softwareBeacon.manual
        ? l10n.aprsSoftwareBeaconManualMode
        : l10n.aprsSoftwareBeaconActive(
            _formatBeaconInterval(_softwareBeacon.intervalSeconds),
          );

    return Builder(
      builder: (iconContext) => Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: () => _showSoftwareBeaconMenu(iconContext),
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Icon(Icons.cell_tower, color: scheme.tertiary, size: 24),
          ),
        ),
      ),
    );
  }

  void _sendSoftwareBeaconNow() {
    _broker.dispatch(
      deviceId: 0,
      name: 'SendSoftwareBeacon',
      data: true,
      store: false,
    );
  }

  /// Offers a one-time beacon or the software beacon settings.
  Future<void> _showSoftwareBeaconMenu(BuildContext anchorContext) async {
    final l10n = AppLocalizations.of(context);
    final box = anchorContext.findRenderObject() as RenderBox;
    final overlay =
        Overlay.of(anchorContext).context.findRenderObject() as RenderBox;
    final topLeft = box.localToGlobal(Offset.zero, ancestor: overlay);
    final position = RelativeRect.fromRect(
      Rect.fromLTWH(
        topLeft.dx,
        topLeft.dy + box.size.height,
        box.size.width,
        0,
      ),
      Offset.zero & overlay.size,
    );

    final value = await showMenu<String>(
      context: context,
      position: position,
      items: [
        PopupMenuItem<String>(
          value: 'sendNow',
          child: Text(l10n.aprsSoftwareBeaconSendNow),
        ),
        PopupMenuItem<String>(
          value: 'settings',
          child: Text(l10n.aprsSoftwareBeaconMenu),
        ),
      ],
    );
    if (value == null || !mounted) return;
    switch (value) {
      case 'sendNow':
        _sendSoftwareBeaconNow();
        break;
      case 'settings':
        showSoftwareBeaconDialog(context);
        break;
    }
  }

  String _formatBeaconInterval(int seconds) {
    final l10n = AppLocalizations.of(context);
    if (seconds < 60) return l10n.aprsIntervalSeconds(seconds);
    final minutes = seconds ~/ 60;
    return minutes == 1
        ? l10n.aprsIntervalMinute
        : l10n.aprsIntervalMinutes(minutes);
  }

  Widget _buildMissingChannelBanner() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: scheme.secondaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Icon(
            Icons.warning_amber,
            color: scheme.onSecondaryContainer,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              AppLocalizations.of(context).aprsMissingChannel,
              style: TextStyle(
                color: scheme.onSecondaryContainer,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: _setupAprsChannel,
            style: ElevatedButton.styleFrom(
              backgroundColor: scheme.secondary,
              foregroundColor: scheme.onSecondary,
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            child: Text(AppLocalizations.of(context).aprsSetup),
          ),
        ],
      ),
    );
  }

  /// Warning shown when the selected contact references an APRS route that no
  /// longer exists. Matches the style of [_buildMissingChannelBanner].
  Widget _buildMissingRouteBanner() {
    final scheme = Theme.of(context).colorScheme;
    final routeName = _selectedContact != null
        ? _contactRouteName(_selectedContact!)
        : '';
    return Container(
      width: double.infinity,
      color: scheme.secondaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Icon(
            Icons.warning_amber,
            color: scheme.onSecondaryContainer,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              AppLocalizations.of(context).aprsMissingRoute(routeName),
              style: TextStyle(
                color: scheme.onSecondaryContainer,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Opens the APRS channel setup dialog and, on confirmation, writes a new
  /// "APRS" channel to the radio by overwriting the selected channel slot.
  /// Mirrors the C# `aprsSetupButton_Click`.
  Future<void> _setupAprsChannel() async {
    final messenger = ScaffoldMessenger.of(context);

    // Find a connected radio with all channels loaded.
    int radioDeviceId = -1;
    List<radio.RadioChannelInfo>? channels;
    for (final id in _connectedRadioDeviceIds()) {
      final allLoaded =
          _broker.getValue<bool>(id, 'AllChannelsLoaded', false) ?? false;
      if (!allLoaded) continue;
      final list = _broker.getJsonListValue<radio.RadioChannelInfo>(
        id,
        'Channels',
        (json) => radio.RadioChannelInfo.fromJson(json),
      );
      if (list != null && list.isNotEmpty) {
        radioDeviceId = id;
        channels = list;
        break;
      }
    }

    if (radioDeviceId == -1 || channels == null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).aprsNoLoadedChannels),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    final result = await showAprsConfigurationDialog(
      context,
      channels: channels,
    );
    if (result == null || !mounted) return;

    radio.RadioChannelInfo? selected;
    for (final c in channels) {
      if (c.channelId == result.channelId) {
        selected = c;
        break;
      }
    }
    if (selected == null) return;

    final freqHz = (result.frequencyMhz * 1000000).round();
    final aprsChannel = selected.copyWith(
      name: 'APRS',
      rxFreq: freqHz,
      txFreq: freqHz,
      rxMod: radio.RadioModulationType.fm,
      txMod: radio.RadioModulationType.fm,
      bandwidth: radio.RadioBandwidthType.wide,
      mute: true,
      preDeEmphBypass: true,
      scan: false,
      talkAround: false,
      txAtMaxPower: true,
      txAtMedPower: false,
      txSubAudio: 0,
      rxSubAudio: 0,
      txDisable: false,
    );

    _broker.dispatch(
      deviceId: radioDeviceId,
      name: 'WriteChannel',
      data: aprsChannel,
      store: false,
    );
  }

  Widget _buildHeader({bool wide = false}) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 40,
      decoration: BoxDecoration(color: scheme.surfaceContainerHigh),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      clipBehavior: Clip.hardEdge,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showDropdown =
              _viewAllMessages &&
              constraints.maxWidth > 250 &&
              _aprsRoutes.length > 1;
          final inConversation = _selectedContact != null;
          // A back arrow is shown for the feeds and for a conversation so the
          // user can return to the list. In the wide layout the list stays
          // visible, so no back button is needed.
          final inContent = !wide && _hasContent;
          final l10n = AppLocalizations.of(context);
          final String? subtitle = _inBulletinView
              ? _selectedBulletin == AprsBulletinAddress.allThreadKey
                  ? l10n.aprsBulletins : _bulletinTitle(_selectedBulletin!)
              : inConversation
              ? _contactDisplayName(_selectedContact!)
              : null;
          final title = subtitle == null ? l10n.tabAprs : '${l10n.tabAprs} - $subtitle';
          return Row(
            children: [
              // The back arrow and the title share one wide hit box on the left
              // so the whole left side of the title bar returns to the list.
              if (inContent)
                Expanded(
                  child: InkWell(
                    onTap: _closeConversation,
                    borderRadius: BorderRadius.circular(4),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.arrow_back, size: 20),
                          ),
                          const SizedBox(width: 4),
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
                )
              else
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
              const SizedBox(width: 8),
              // Beacon active indicator - opens beacon settings on tap.
              IconButton(tooltip: l10n.aprsOutbox, icon: const Icon(Icons.outbox_outlined, size: 20),
                onPressed: () => showAprsOutboxDialog(context)),
              if (_beaconInterval > 0) _buildBeaconIcon(),
              if (_beaconInterval > 0) const SizedBox(width: 4),
              // Software beacon indicator (periodic or manual) - tap for
              // send-now / settings.
              if (_softwareBeacon.isActive) _buildSoftwareBeaconIcon(),
              if (_softwareBeacon.isActive) const SizedBox(width: 4),
              // APRS Route dropdown - hide when too narrow or only one route.
              if (showDropdown)
                Container(
                  height: 28,
                  width: 140,
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    border: Border.all(color: scheme.onSurfaceVariant),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: _selectedRouteIndex < _aprsRoutes.length
                          ? _selectedRouteIndex
                          : 0,
                      isDense: true,
                      isExpanded: true,
                      style: TextStyle(fontSize: 14, color: scheme.onSurface),
                      items: [
                        for (var i = 0; i < _aprsRoutes.length; i++)
                          DropdownMenuItem(
                            value: i,
                            child: Text(
                              _aprsRoutes[i].name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedRouteIndex = value);
                          _broker.dispatch(
                            deviceId: 0,
                            name: 'SelectedAprsRoute',
                            data: value,
                          );
                        }
                      },
                    ),
                  ),
                ),
              Builder(
                builder: (context) => InkWell(
                  onTap: () => _showMenu(context),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Image.asset(
                      'assets/images/MenuIcon.png',
                      width: 24,
                      height: 24,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      colorBlendMode: BlendMode.srcIn,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(Icons.menu, size: 24);
                      },
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInputPanel() {
    final scheme = Theme.of(context).colorScheme;
    final compact = MediaQuery.sizeOf(context).width < 600;
    // In a Messenger conversation the destination is fixed to the selected
    // contact, so the destination combo box is hidden.
    final inConversation = _selectedContact != null;
    return Container(
      constraints: const BoxConstraints(minHeight: 50),
      decoration: BoxDecoration(color: scheme.surfaceContainerHigh),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 36,
            height: 34,
            child: PopupMenuButton<AprsLinkPolicy>(
              tooltip: aprsLinkPolicyLabel(
                AppLocalizations.of(context),
                _effectiveMessageLinkPolicy,
              ),
              icon: Icon(switch (_effectiveMessageLinkPolicy) {
                AprsLinkPolicy.automatic => Icons.route,
                AprsLinkPolicy.rfOnly => Icons.cell_tower,
                AprsLinkPolicy.internetOnly => Icons.cloud_outlined,
                AprsLinkPolicy.both => Icons.compare_arrows,
              }, size: 18),
              onSelected: (policy) =>
                  setState(() => _messageLinkPolicy = policy),
              itemBuilder: (_) => [
                for (final policy in AprsLinkPolicy.values)
                  CheckedPopupMenuItem(
                    value: policy,
                    checked: policy == _messageLinkPolicy,
                    child: Text(
                      aprsLinkPolicyLabel(AppLocalizations.of(context), policy),
                    ),
                  ),
              ],
            ),
          ),
          // Destination combo box (text input with dropdown)
          if (!inConversation) ...[
            Container(
              width: 120,
              constraints: const BoxConstraints(minHeight: 34),
              child: Container(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  border: Border.all(color: scheme.onSurfaceVariant),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _destinationController,
                        inputFormatters: const [CallsignInputFormatter()],
                        style: const TextStyle(fontSize: 14),
                        textAlignVertical: TextAlignVertical.center,
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                        onChanged: (value) {
                          _selectedDestination = value.toUpperCase();
                          _broker.dispatch(
                            deviceId: 0,
                            name: 'AprsDestination',
                            data: _selectedDestination,
                          );
                        },
                        textCapitalization: TextCapitalization.characters,
                      ),
                    ),
                    SizedBox(
                      width: 24,
                      height: 32,
                      child: PopupMenuButton<String>(
                        icon: const Icon(Icons.arrow_drop_down, size: 20),
                        padding: EdgeInsets.zero,
                        onSelected: (value) {
                          setState(() {
                            _selectedDestination = value;
                            _destinationController.text = value;
                          });
                          _broker.dispatch(
                            deviceId: 0,
                            name: 'AprsDestination',
                            data: value,
                          );
                        },
                        itemBuilder: (context) => _destinations.map((dest) {
                          return PopupMenuItem<String>(
                            value: dest,
                            height: 36,
                            child: Text(
                              dest,
                              style: const TextStyle(fontSize: 14),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          // Text input
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 34),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                border: Border.all(color: scheme.onSurfaceVariant),
                borderRadius: BorderRadius.circular(4),
              ),
              child: TextField(
                controller: _messageController,
                focusNode: _messageFocusNode,
                selectAllOnFocus: false,
                style: const TextStyle(fontSize: 14),
                textAlignVertical: TextAlignVertical.center,
                decoration: InputDecoration(
                  hintText: AppLocalizations.of(context).aprsTypeMessage,
                  suffixText: compact ? null : _composeCounter(),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          IconButton(
            key: _emojiButtonKey,
            onPressed: _insertEmoji,
            tooltip: AppLocalizations.of(context).meshInsertEmoji,
            icon: const Icon(Icons.emoji_emotions_outlined),
          ),
          const SizedBox(width: 8),
          // Send button
          SizedBox(
            height: 34,
            child: ElevatedButton(
              onPressed: _canSend ? _sendMessage : null,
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

  ({AprsOutgoingMessage message, AprsOutboxPart part})? _trackedPart(_AprsEntry entry) {
    if (!entry.sender || entry.messageId == null) return null;
    for (final message in _outbox) {
      if (message.source != aprsPeerKey(entry.senderCallsign) ||
          message.destination != aprsPeerKey(entry.aprsPacket.messageData.addressee)) {
        continue;
      }
      for (final part in message.parts) {
        if ('${part.wireId}' == entry.messageId) return (message: message, part: part);
      }
    }
    return null;
  }

  String _composeCounter() {
    final (destination: destination, message: text) =
        _composePayload(_messageController.text);
    final destinations = _broker.getValueDynamic(1, 'AprsAuthenticatedDestinations', []);
    final authenticated = destinations is List && destinations.contains(aprsPeerKey(destination));
    final bytes = aprsTextBytes(text);
    try {
      final parts = splitAprsMessage(text, destination, authenticated: authenticated);
      return '$bytes/${authenticated ? 60 : 67} B${parts.length > 1 ? ' (${parts.length})' : ''}';
    } on AprsComposeException {
      return '$bytes/${authenticated ? 60 : 67} B';
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _deliveryL10n = AppLocalizations.of(context);
    for (final entry in _entries) {
      entry.message = null;
    }
    _rebuildMessages();
  }
}
