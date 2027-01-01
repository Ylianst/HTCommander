/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

//
// meshcore_manager.dart - Owns the MeshCore companion connection (Data Broker
// device 204) in the host window and bridges it to the UI.
//
// Published on device 204 (stored, so late-opening tabs can read them):
//   MeshCoreState        {state, error, deviceId, deviceName, transport, radioKey}
//   MeshCoreInfo         companion identity, firmware capabilities, radio/battery
//   MeshCoreContacts     [{key, prefix, name, type, lat, lon, lastAdvert, onDevice}]
//   MeshCoreChannels     [{index, name, key, kind}] (secrets are never published)
//   MeshCoreScanResults  {scanning, devices, error}
// Events (not stored):
//   MeshCoreMessage, MeshCoreMessageList, MeshCoreMessagesCleared, MeshCoreResult
//   MeshCoreRawFrame, MeshCoreChannelData
// Message lists: {radioKey, messages: [...]}, including empty histories.
// Requests (UI -> manager): MeshCoreConnect, MeshCoreDisconnect, MeshCoreScan,
//   MeshCoreForgetPairing, MeshCoreSendDirect, MeshCoreSendGroup, MeshCoreResend,
//   MeshCoreAddChannel, MeshCoreRemoveChannel,
//   MeshCoreSendAdvert, MeshCoreRefresh, RequestMeshCoreMessages,
//   MeshCoreClearMessages
//

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../models/station_info.dart' show StationType;
import '../services/data_broker_client.dart';
import '../services/data_broker.dart';
import '../services/db/app_database.dart';
import '../services/notification_service.dart';
import '../services/notification_router.dart';
import 'meshcore_ble_transport.dart';
import 'meshcore_client.dart';
import 'meshcore_message.dart';
import 'meshcore_reaction.dart';
import 'meshcore_block_list.dart';
import 'meshcore_protocol.dart';
import 'meshcore_tools.dart';
import 'meshcore_stream_transport.dart';

/// Data Broker device id for the MeshCore companion.
const int meshCoreDeviceId = 204;

/// How HTCommander reaches the companion radio.
abstract final class MeshCoreTransportKind {
  static const String ble = 'ble';
  static const String serial = 'serial';
  static const String tcp = 'tcp';
}

/// Connection states published in `MeshCoreState`.
abstract final class MeshCoreState {
  static const String disconnected = 'disconnected';
  static const String pairing = 'pairing';
  static const String connecting = 'connecting';
  static const String syncing = 'syncing';
  static const String connected = 'connected';
  static const String error = 'error';
}

/// Retry state for an outgoing direct message awaiting an acknowledgment.
class _PendingDirect {
  final MeshCoreMessage message;
  final int attempt;
  final Timer timer;

  _PendingDirect(this.message, this.attempt, this.timer);
}

class _PendingMeshCoreReaction {
  const _PendingMeshCoreReaction({
    required this.kind,
    required this.peer,
    required this.reaction,
    required this.sender,
    required this.senderTime,
  });

  final String kind;
  final String peer;
  final ParsedMeshCoreReaction reaction;
  final String sender;
  final int senderTime;
}

class MeshCoreManager {
  MeshCoreManager({this.transportFactory});

  final Future<MeshCoreTransport> Function(
    String transport,
    String id,
    String pin,
  )?
  transportFactory;
  static const int _maxDirectAttempts = 3;
  static const int _maxDirectInFlight = 4;
  static const Duration _minRetry = Duration(seconds: 5);
  static const Duration _maxRetry = Duration(minutes: 1);

  final DataBrokerClient _broker = DataBrokerClient();

  MeshCoreClient? _client;
  StreamSubscription<MeshCoreEvent>? _eventSub;
  String _state = MeshCoreState.disconnected;
  String? _error;
  String? _deviceId;
  String _deviceName = '';
  String _transport = MeshCoreTransportKind.ble;
  String? _defaultFloodScopeName;
  final Map<String, Map<String, String>> _channelFloodScopes = {};
  bool _initialized = false;
  bool _disposed = false;
  String _radioKey = '';
  int _historyEpoch = 0;

  /// Mirrors the 'MeshCoreSupport' feature setting.
  bool _enabled = false;

  /// Set when the user asked to disconnect, which suppresses reconnection.
  bool _userDisconnected = true;
  int _generation = 0;
  final _connectionDialogs = <String>{};
  void Function()? _resumeAutoConnect;
  Timer? _retryTimer;
  Timer? _batteryTimer;
  Duration _retryDelay = _minRetry;

  MeshCoreSelfInfo? _self;
  MeshCoreDeviceInfo? _device;
  MeshCoreBattery? _battery;

  /// Contacts keyed by full public-key hex.
  final Map<String, MeshCoreContact> _contacts = {};

  /// Keys of contacts stored on the companion (required for direct messages).
  final Set<String> _onDevice = {};
  List<MeshCoreChannel> _channels = const [];

  final List<MeshCoreMessage> _messages = [];
  final Set<String> _seen = {};
  final List<_PendingMeshCoreReaction> _pendingReactions = [];

  /// Every ACK tag sent for each in-flight direct message.
  final Map<int, MeshCoreMessage> _ackTags = {};

  /// Pending retry per message id.
  final Map<int, _PendingDirect> _retries = {};
  final List<MeshCoreMessage> _directQueue = [];
  final Set<MeshCoreMessage> _activeDirect = {};
  final Set<MeshCoreMessage> _activeGroups = {};
  final Map<String, Set<MeshCoreMessage>> _groupEchoes = {};
  final List<
    ({String peer, int senderTime, String text, bool scoped, String? code})
  >
  _receivedGroupPackets = [];
  final Set<MeshCoreMessage> _storing = {};
  final Map<int, Timer> _lateAckTimers = {};
  final Map<int, int> _earlyAcks = {};
  final List<MeshCoreIncomingMessage> _incomingPending = [];
  Map<String, dynamic>? _cachedInfo;
  final Map<String, Map<String, dynamic>> _snapshots = {};
  List<Map<String, dynamic>> _cachedChannels = [];
  final Set<String> _blockedBookKeys = {};
  final Set<String> _hiddenConversations = {};
  MeshCoreBlockList _blocks = const MeshCoreBlockList();
  Future<void> _blockWrites = Future<void>.value();
  String? _blockLoadError;
  Future<void> _snapshotLoading = Future<void>.value();
  final Map<String, int> _readThrough = {};
  final Map<String, MeshCoreRoute> _routeOverrides = {};
  final Map<String, MeshCoreRoute> _routeBaselines = {};
  final Map<String, List<Map<String, dynamic>>> _pathHistory = {};
  final List<Map<String, dynamic>> _packets = [];
  bool _capturePackets = false;
  bool _radioSettingsBusy = false;
  int _unreadEpoch = 0;
  int? _discoveryTag;
  Timer? _discoveryTimer;
  final Map<String, Map<String, dynamic>> _discoveryNodes = {};
  int _localId = 0;

  bool _scanning = false;

  /// MeshCore users from the address book: public-key hex -> name.
  Map<String, String> _book = const {};
  bool _syncingBook = false;

  void init() {
    if (_initialized || _disposed) return;
    _initialized = true;
    try {
      final saved = _broker.getValueDynamic(0, 'MeshCoreBlockedStations');
      if (saved != null) {
        if (saved is! String) {
          throw const FormatException('Invalid saved block list');
        }
        _blocks = MeshCoreBlockList.fromJson(jsonDecode(saved));
      }
    } on FormatException catch (e) {
      _blockLoadError = e.toString();
      _logError('Unable to load blocked stations: $e');
    }
    _publishBlocks();

    _broker.subscribeMultiple(
      deviceId: meshCoreDeviceId,
      names: const [
        'MeshCoreConnect',
        'MeshCoreDisconnect',
        'MeshCoreConnectionDialog',
        'MeshCoreScan',
        'MeshCoreForgetPairing',
        'MeshCoreSendDirect',
        'MeshCoreSendGroup',
        'MeshCoreResend',
        'MeshCoreAddChannel',
        'MeshCoreRemoveChannel',
        'MeshCoreSendAdvert',
        'MeshCoreRefresh',
        'RequestMeshCoreMessages',
        'MeshCoreClearMessages',
        'MeshCoreQueryMessages',
        'MeshCoreMarkRead',
        'MeshCoreSetConversationHidden',
        'MeshCoreSetStationBlocked',
        'MeshCoreSetDefaultFloodScope',
        'MeshCoreSetChannelFloodScope',
        'MeshCoreSaveContact',
        'MeshCoreRemoveContact',
        'MeshCoreShareContact',
        'MeshCoreImportContact',
        'MeshCoreDiscover',
        'MeshCoreChannelDetails',
        'MeshCoreUpdateChannel',
        'MeshCoreRadioTools',
        'MeshCoreUpdateRadio',
        'MeshCoreTelemetry',
        'MeshCoreRouting',
        'MeshCorePacketCapture',
        'MeshCoreSyncClock',
        'MeshCoreReboot',
      ],
      callback: _onRequest,
    );

    final last = _broker.getValueDynamic(0, 'MeshCoreLastDevice');
    if (last is Map) {
      _radioKey = normalizePublicKeyHex('${last['publicKey'] ?? ''}') ?? '';
    }
    _publishState();
    _publishScan(const []);
    unawaited(_loadHistory());
    _snapshotLoading = _loadSnapshot();

    _loadAddressBook(_broker.getValueDynamic(0, 'Stations', null));
    _broker.subscribe(
      deviceId: 0,
      name: 'Stations',
      callback: (_, _, data) {
        _loadAddressBook(data);
        unawaited(_syncAddressBook());
      },
    );

    // MeshCore is opt-in (Settings > Application > Features).
    _enabled = (_broker.getValue<int>(0, 'MeshCoreSupport', 0) ?? 0) == 1;
    _broker.subscribe(
      deviceId: 0,
      name: 'MeshCoreSupport',
      callback: (_, _, data) => _setEnabled(data == 1),
    );
    if (_enabled) _autoConnect();
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _userDisconnected = true;
    _generation++;
    _historyEpoch++;
    _clearReconnect();
    await _teardown();
    _broker.dispose();
  }

  void _autoConnect() {
    final last = _lastDevice();
    final auto = (_broker.getValue<int>(0, 'MeshCoreAutoConnect', 1) ?? 1) != 0;
    if (auto && last != null && _transportSupported(last.transport)) {
      if (_connectionDialogs.isNotEmpty) {
        _resumeAutoConnect = _autoConnect;
        return;
      }
      _userDisconnected = false;
      _retryDelay = _minRetry;
      unawaited(_connect(last.transport, last.id, last.name, ''));
    }
  }

  static bool _transportSupported(String transport) => switch (transport) {
    MeshCoreTransportKind.serial => meshCoreSerialSupported,
    MeshCoreTransportKind.tcp => meshCoreTcpSupported,
    _ =>
      MeshCoreBleTransport.isSupported &&
          MeshCoreBleTransport.supportsAutoConnect,
  };

  void _setEnabled(bool enabled) {
    if (enabled == _enabled) return;
    _enabled = enabled;
    if (enabled) {
      _autoConnect();
    } else {
      _userDisconnected = true;
      _clearReconnect();
      final gen = ++_generation;
      unawaited(
        _teardown().then((_) {
          if (gen == _generation) _setState(MeshCoreState.disconnected);
        }),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Requests
  // ---------------------------------------------------------------------------

  Future<void> _loadSnapshot() async {
    final radio = _radioKey;
    final gen = _generation;
    final dao = AppDatabase.instance?.meshcore;
    if (radio.isEmpty) return;
    try {
      final Map<String, dynamic>? snapshot = dao == null
          ? _snapshots[radio]
          : await dao.snapshot(radio);
      if (snapshot == null ||
          _disposed ||
          gen != _generation ||
          radio != _radioKey) {
        return;
      }
      _cachedInfo = snapshot['info'] == null
          ? null
          : Map<String, dynamic>.from(snapshot['info'] as Map);
      _cachedChannels = (snapshot['channels'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      _channelFloodScopes
        ..clear()
        ..addEntries(
          (snapshot['channelFloodScopes'] as Map? ?? {}).entries.map(
            (entry) => MapEntry(
              '${entry.key}',
              Map<String, String>.from(
                (entry.value as Map).map(
                  (key, value) => MapEntry('$key', '$value'),
                ),
              ),
            ),
          ),
        );
      _blockedBookKeys
        ..clear()
        ..addAll(List<String>.from(snapshot['blockedBookKeys'] as List));
      _hiddenConversations
        ..clear()
        ..addAll(
          List<String>.from(snapshot['hiddenConversations'] as List? ?? []),
        );
      _publishHiddenConversations();
      _routeOverrides.clear();
      _routeBaselines.clear();
      for (final entry in (snapshot['routes'] as Map? ?? {}).entries) {
        final raw = entry.value as Map;
        _routeOverrides['${entry.key}'] = MeshCoreRoute.fromJson(raw);
        if (raw['baseline'] is Map) {
          _routeBaselines['${entry.key}'] = MeshCoreRoute.fromJson(
            raw['baseline'] as Map,
          );
        }
      }
      _pathHistory.clear();
      for (final entry in (snapshot['paths'] as Map? ?? {}).entries) {
        _pathHistory['${entry.key}'] = (entry.value as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
      _discoveryNodes.clear();
      for (final node in (snapshot['nodes'] as List?) ?? []) {
        _discoveryNodes['${node['key']}'] = Map<String, dynamic>.from(
          node as Map,
        );
      }
      _publishDiscovery();
      for (final raw in snapshot['contacts'] as List) {
        final contact = MeshCoreContact.fromJson(raw as Map);
        _contacts[contact.publicKeyHex] = contact;
        if (raw['onDevice'] == true) _onDevice.add(contact.publicKeyHex);
      }
      _publishInfo();
      _publishContacts();
      _broker.dispatch(
        deviceId: meshCoreDeviceId,
        name: 'MeshCoreChannels',
        data: _cachedChannels,
        allowEmpty: true,
      );
    } catch (e) {
      _logError('Unable to restore radio snapshot: $e');
    }
  }

  Future<bool> _saveSnapshot({String? radioKey}) async {
    final dao = AppDatabase.instance?.meshcore;
    final radio = radioKey ?? _radioKey;
    if (radio.isEmpty || radio != _radioKey) return false;
    final info = _broker.getValueDynamic(meshCoreDeviceId, 'MeshCoreInfo');
    final channels = _client == null ? _cachedChannels : _channelSnapshot();
    _cachedChannels = channels;
    final snapshot = <String, dynamic>{
      'info': info,
      'channels': channels,
      'channelFloodScopes': {
        for (final entry in _channelFloodScopes.entries) entry.key: entry.value,
      },
      'blockedBookKeys': _blockedBookKeys.toList(),
      'hiddenConversations': _hiddenConversations.toList(),
      'routes': {
        for (final entry in _routeOverrides.entries)
          entry.key: {
            ...entry.value.toJson(),
            'baseline': _routeBaselines[entry.key]?.toJson(),
          },
      },
      'paths': {
        for (final entry in _pathHistory.entries)
          entry.key: List.of(entry.value),
      },
      'contacts': [
        for (final c in _contacts.values)
          {...c.toJson(), 'onDevice': _onDevice.contains(c.publicKeyHex)},
      ],
      'nodes': _discoveryNodes.values.toList(),
    };
    if (dao == null) {
      _snapshots[radio] = snapshot;
      return true;
    }
    try {
      await dao.saveSnapshot(radio, snapshot);
      _snapshots[radio] = snapshot;
      return true;
    } catch (e) {
      _logError('Unable to save radio snapshot: $e');
      return false;
    }
  }

  Future<void> _setChatHidden(String key, bool hidden) async {
    final radio = _radioKey;
    await _snapshotLoading;
    if (_disposed || radio != _radioKey) {
      throw const MeshCoreException('The selected radio changed');
    }
    if (_hiddenConversations.contains(key) == hidden) return;
    if (hidden) {
      _hiddenConversations.add(key);
    } else {
      _hiddenConversations.remove(key);
      _publishHiddenConversations();
    }
    final saved = await _saveSnapshot();
    if (_disposed || radio != _radioKey) {
      throw const MeshCoreException('The selected radio changed');
    }
    if (!saved) {
      if (hidden) _hiddenConversations.remove(key);
      _publishHiddenConversations();
      throw const MeshCoreException('Unable to save chat visibility');
    }
    _publishHiddenConversations();
  }

  Future<void> _setConversationVisibility(Map<dynamic, dynamic> map) async {
    final requestId = map['requestId']?.toString();
    final radio = _radioKey;
    try {
      final kind = map['kind'];
      final peer = map['peer'];
      final hidden = map['hidden'];
      if (radio.isEmpty ||
          ![MeshCoreKind.user, MeshCoreKind.group].contains(kind) ||
          peer is! String ||
          peer.isEmpty ||
          hidden is! bool) {
        throw const MeshCoreException(
          'Invalid conversation visibility request',
        );
      }
      await _setChatHidden('$kind:$peer', hidden);
      if (_disposed || radio != _radioKey) return;
      _result('setConversationHidden', true, null, requestId: requestId);
    } catch (e) {
      if (_disposed || radio != _radioKey) return;
      _result(
        'setConversationHidden',
        false,
        e.toString(),
        requestId: requestId,
      );
    }
  }

  Future<void> _publishUnread() async {
    final epoch = ++_unreadEpoch;
    final radio = _radioKey;
    final dao = AppDatabase.instance?.meshcore;
    try {
      final Map<String, int> counts;
      if (dao != null) {
        counts = await dao.unread(radio, blocks: _blocks);
      } else {
        counts = {};
        for (final m in _messages) {
          if (!m.outgoing &&
              !_blocks.blocks(m) &&
              m.id.abs() > (_readThrough[m.conversationKey] ?? 0)) {
            counts.update(m.conversationKey, (n) => n + 1, ifAbsent: () => 1);
          }
        }
      }
      if (_disposed || radio != _radioKey || epoch != _unreadEpoch) return;
      _broker.dispatch(
        deviceId: meshCoreDeviceId,
        name: 'MeshCoreUnread',
        data: {'radioKey': radio, 'counts': counts},
      );
    } catch (e) {
      _logError('Unable to read unread counts: $e');
    }
  }

  Future<void> _markRead(Map map) async {
    final requestId = map['requestId']?.toString();
    final radio = _radioKey;
    final kind = map['kind']?.toString() ?? '';
    final peer = map['peer']?.toString() ?? '';
    final id = map['throughId'];
    if (id is! int ||
        peer.isEmpty ||
        ![MeshCoreKind.user, MeshCoreKind.group].contains(kind)) {
      _result(
        'markRead',
        false,
        'Invalid conversation read marker',
        requestId: requestId,
      );
      return;
    }
    try {
      final dao = AppDatabase.instance?.meshcore;
      final valid = dao != null
          ? await dao.markRead(radio, kind, peer, id)
          : _messages.any(
              (m) => m.id == id && m.kind == kind && m.peer == peer,
            );
      if (!valid) {
        throw const MeshCoreException(
          'Read marker does not belong to this conversation',
        );
      }
      if (radio != _radioKey || _disposed) return;
      _readThrough['$kind:$peer'] = math.max(
        id.abs(),
        _readThrough['$kind:$peer'] ?? 0,
      );
      await _publishUnread();
      _result('markRead', true, null, requestId: requestId);
    } catch (e) {
      _result('markRead', false, e.toString(), requestId: requestId);
    }
  }

  Future<void> _queryMessages(Map map) async {
    final requestId = map['requestId']?.toString();
    final radio = _radioKey;
    final blocks = _blocks;
    try {
      final limit = map['limit'] ?? 100;
      final kind = map['kind']?.toString();
      final peer = map['peer']?.toString();
      final text = map['query']?.toString().trim() ?? '';
      final cursor = map['before'];
      if (radio.isEmpty ||
          limit is! int ||
          limit < 1 ||
          limit > 200 ||
          (kind == null) != (peer == null) ||
          (kind != null &&
              ![MeshCoreKind.user, MeshCoreKind.group].contains(kind)) ||
          (cursor != null &&
              (cursor is! Map ||
                  cursor['time'] is! int ||
                  cursor['id'] is! int))) {
        throw const MeshCoreException('Invalid history query');
      }
      final beforeTime = cursor is Map ? cursor['time'] as int : null;
      final beforeId = cursor is Map ? cursor['id'] as int : null;
      final dao = AppDatabase.instance?.meshcore;
      final List<MeshCoreMessage> rows;
      if (dao != null) {
        rows = await dao.query(
          radioKey: radio,
          kind: kind,
          peer: peer,
          text: text,
          beforeTime: beforeTime,
          beforeId: beforeId,
          limit: limit + 1,
          blocks: blocks,
        );
      } else {
        rows =
            _messages
                .where(
                  (m) =>
                      !blocks.blocks(m) &&
                      (kind == null || m.kind == kind && m.peer == peer) &&
                      (text.isEmpty ||
                          m.text.toLowerCase().contains(text.toLowerCase()) ||
                          m.sender.toLowerCase().contains(
                            text.toLowerCase(),
                          )) &&
                      (beforeTime == null ||
                          m.time.millisecondsSinceEpoch < beforeTime ||
                          m.time.millisecondsSinceEpoch == beforeTime &&
                              m.id.abs() < beforeId!.abs()),
                )
                .toList()
              ..sort((a, b) {
                final time = a.time.compareTo(b.time);
                return time != 0 ? time : a.id.abs().compareTo(b.id.abs());
              });
      }
      if (_disposed || radio != _radioKey) return;
      if (!identical(blocks, _blocks)) {
        unawaited(_queryMessages(map));
        return;
      }
      final hasMore = rows.length > limit;
      final page = rows.skip(math.max(0, rows.length - limit)).toList();
      _result(
        'queryMessages',
        true,
        null,
        requestId: requestId,
        details: {
          'messages': [for (final m in page) m.toJson()],
          'hasMore': hasMore,
          'before': page.isEmpty
              ? null
              : {
                  'time': page.first.time.millisecondsSinceEpoch,
                  'id': page.first.id,
                },
        },
      );
    } catch (e) {
      _result('queryMessages', false, e.toString(), requestId: requestId);
    }
  }

  Future<void> _contactAction(String op, Map map) async {
    final client = _client;
    final requestId = map['requestId']?.toString();
    String? removingKey;
    var previouslyBlocked = false;
    if (client == null || _state != MeshCoreState.connected) {
      _result(
        op,
        false,
        'MeshCore radio is not connected',
        requestId: requestId,
      );
      return;
    }
    try {
      if (op == 'importContact') {
        final link = map['link']?.toString().trim() ?? '';
        if (link.startsWith('meshcore://contact/add')) {
          final contact = MeshCoreContact.fromLink(link);
          await client.addOrUpdateContact(contact);
          if (_client != client) return;
          _contacts[contact.publicKeyHex] = contact;
          _onDevice.add(contact.publicKeyHex);
          _blockedBookKeys.remove(contact.publicKeyHex);
        } else {
          if (!link.startsWith('meshcore://')) {
            throw const FormatException('Invalid MeshCore advert link');
          }
          await client.importContact(
            hexToBytes(link.substring('meshcore://'.length)),
          );
          await _syncContacts(client);
          if (_client != client) return;
        }
      } else {
        final key = normalizePublicKeyHex(map['key']?.toString() ?? '');
        if (key == null) throw const FormatException('Invalid public key');
        final contact = _contacts[key];
        if (op == 'removeContact') {
          if (contact == null || !_onDevice.contains(key)) {
            throw const MeshCoreException('Unknown radio contact');
          }
          removingKey = key;
          previouslyBlocked = _blockedBookKeys.contains(key);
          _blockedBookKeys.add(key);
          try {
            await client.removeContact(contact.publicKey);
          } on MeshCoreException catch (e) {
            if (e.errorCode != MeshCoreErr.notFound) rethrow;
          }
          if (_client != client) return;
          _blockedBookKeys.add(key);
          _onDevice.remove(key);
          final cancelled = {
            ..._directQueue,
            ..._activeDirect,
          }.where((m) => m.peer == contact.prefixHex).toList();
          _directQueue.removeWhere((m) => m.peer == contact.prefixHex);
          for (final m in cancelled) {
            _failDirect(m, 'Contact was removed from this radio');
          }
        } else if (op == 'shareContact') {
          if (contact == null || !_onDevice.contains(key)) {
            throw const MeshCoreException('Unknown radio contact');
          }
          await client.shareContact(contact.publicKey);
        } else {
          final name = (map['name']?.toString() ?? contact?.name ?? '').trim();
          final type = map['type'] ?? contact?.type ?? MeshCoreAdvType.chat;
          if (name.isEmpty ||
              utf8Length(name) > 31 ||
              type is! int ||
              type < 1 ||
              type > 4) {
            throw const FormatException('Invalid contact name or type');
          }
          final updated = MeshCoreContact.fromJson({
            if (contact != null) ...contact.toJson(),
            'key': key,
            'name': name,
            'type': type,
          });
          await client.addOrUpdateContact(updated);
          if (_client != client) return;
          _contacts[key] = updated;
          _onDevice.add(key);
          _blockedBookKeys.remove(key);
        }
      }
      if (_client != client) return;
      _publishContacts();
      _result(op, true, null, requestId: requestId);
    } catch (e) {
      if (_client != client) return;
      if (removingKey != null && !previouslyBlocked) {
        _blockedBookKeys.remove(removingKey);
      }
      _result(op, false, e.toString(), requestId: requestId);
    }
  }

  void _publishDiscovery({String? error}) => _broker.dispatch(
    deviceId: meshCoreDeviceId,
    name: 'MeshCoreDiscovery',
    data: {
      'radioKey': _radioKey,
      'scanning': _discoveryTag != null,
      'nodes': _discoveryNodes.values.toList(),
      'error': error,
    },
  );

  Future<void> _discover(String? requestId) async {
    final client = _client;
    if (client == null ||
        _state != MeshCoreState.connected ||
        !MeshCoreCapabilities(
          _device?.firmwareVersionCode ?? 0,
        ).nodeDiscovery) {
      _result(
        'discover',
        false,
        'Nearby discovery requires a connected, supported radio',
        requestId: requestId,
      );
      return;
    }
    if (_discoveryTag != null) {
      _result(
        'discover',
        false,
        'Discovery is already running',
        requestId: requestId,
      );
      return;
    }
    final tag = _discoveryTag = math.Random.secure().nextInt(0xFFFFFFFF) + 1;
    _discoveryNodes.clear();
    _publishDiscovery();
    try {
      await client.discover(tag);
      if (_client != client || _discoveryTag != tag) return;
      _discoveryTimer = Timer(const Duration(seconds: 12), () {
        _discoveryTag = null;
        _publishDiscovery();
      });
      _result('discover', true, null, requestId: requestId);
    } catch (e) {
      if (_client != client) return;
      _discoveryTag = null;
      _publishDiscovery(error: e.toString());
      _result('discover', false, e.toString(), requestId: requestId);
    }
  }

  bool get _transmitting =>
      _activeDirect.isNotEmpty ||
      _directQueue.isNotEmpty ||
      _activeGroups.isNotEmpty;

  void _publishPackets() => _broker.dispatch(
    deviceId: meshCoreDeviceId,
    name: 'MeshCorePackets',
    data: {
      'radioKey': _radioKey,
      'capturing': _capturePackets,
      'packets': List.of(_packets),
    },
  );

  MeshCoreRoute _contactRoute(MeshCoreContact contact) =>
      MeshCoreRoute.fromJson({
        'mode': contact.outPathLen == 0xff
            ? 'flood'
            : contact.pathHopCount == 0
            ? 'direct'
            : 'manual',
        'width': contact.pathHashWidth ?? 1,
        'path': bytesToHex(contact.pathBytes ?? []),
      });

  void _recordPath(
    MeshCoreContact contact, {
    String source = 'learned',
    int? rtt,
  }) {
    try {
      final route = _contactRoute(contact);
      final history = _pathHistory.putIfAbsent(contact.publicKeyHex, () => []);
      if (source == 'learned' &&
          history.isNotEmpty &&
          history.last['path'] == route.toJson()['path'] &&
          history.last['mode'] == route.mode &&
          history.last['width'] == route.width) {
        return;
      }
      history.add({
        ...route.toJson(),
        'time': DateTime.now().millisecondsSinceEpoch,
        'source': source,
        'rttMs': rtt,
      });
      if (history.length > 20) history.removeAt(0);
    } on FormatException catch (e) {
      _logError('Invalid contact route: $e');
    }
  }

  Future<void> _radioToolRequest(String name, Map map) async {
    final suffix = name.substring('MeshCore'.length);
    final op = '${suffix[0].toLowerCase()}${suffix.substring(1)}';
    final requestId = map['requestId']?.toString();
    final client = _client;
    final gen = _generation;
    if (map['radioKey'] != _radioKey || _radioKey.isEmpty) {
      _result(op, false, 'The selected radio changed', requestId: requestId);
      return;
    }
    try {
      if (name == 'MeshCorePacketCapture') {
        if (map['enabled'] is! bool ||
            (map['clear'] != null && map['clear'] is! bool)) {
          throw const FormatException('Invalid packet capture request');
        }
        if (map['enabled'] == true &&
            (client == null ||
                _state != MeshCoreState.connected ||
                !_enabled)) {
          throw const MeshCoreException('MeshCore radio is not connected');
        }
        _capturePackets = map['enabled'] == true;
        if (map['clear'] == true) _packets.clear();
        _publishPackets();
        _result(op, true, null, requestId: requestId);
        return;
      }
      final key = normalizePublicKeyHex('${map['key'] ?? ''}');
      if (name == 'MeshCoreRouting' && map['mode'] == null) {
        if (key == null || !_contacts.containsKey(key)) {
          throw const MeshCoreException('Unknown contact');
        }
        _result(
          op,
          true,
          null,
          requestId: requestId,
          details: {
            'route':
                _routeOverrides[key]?.toJson() ??
                {'mode': 'auto', 'width': 1, 'path': ''},
            'current': _contactRoute(_contacts[key]!).toJson(),
            'history': _pathHistory[key] ?? [],
          },
        );
        return;
      }
      if (client == null || _state != MeshCoreState.connected || !_enabled) {
        throw const MeshCoreException('MeshCore radio is not connected');
      }
      final capabilities = MeshCoreCapabilities(
        _device?.firmwareVersionCode ?? 0,
      );
      if (name == 'MeshCoreRadioTools') {
        final self = await client.appStart();
        final device = await client.queryDevice();
        final gps = await client.getGpsEnabled();
        final autoAdd = capabilities.autoAddConfig
            ? await client.getAutoAdd()
            : null;
        final battery = await client.getBattery();
        if (battery == null) {
          throw const MeshCoreException('Invalid battery response');
        }
        final core = capabilities.radioStats ? await client.getStats(0) : null;
        final radio = capabilities.radioStats ? await client.getStats(1) : null;
        final packets = capabilities.radioStats
            ? await client.getStats(2)
            : null;
        if (gen != _generation || _client != client) return;
        if (self.publicKeyHex != _radioKey) {
          throw const MeshCoreException('Radio identity changed');
        }
        _self = self;
        _device = device;
        _battery = battery;
        _publishInfo();
        _result(
          op,
          true,
          null,
          requestId: requestId,
          details: {
            'info': _broker.getValueDynamic(meshCoreDeviceId, 'MeshCoreInfo'),
            'autoAddFlags': autoAdd == null
                ? null
                : (self.manualAddContacts ? autoAdd : autoAdd | 30),
            'gps': gps,
            'core': core,
            'radio': radio,
            'packets': packets,
            'storageUsedKb': battery.usedKb,
            'storageTotalKb': battery.totalKb,
          },
        );
      } else if (name == 'MeshCoreTelemetry') {
        final readings = await client.selfTelemetry();
        if (gen != _generation || _client != client) return;
        _result(
          op,
          true,
          null,
          requestId: requestId,
          details: {'readings': readings},
        );
      } else {
        if (_radioSettingsBusy || _transmitting) {
          throw const MeshCoreException(
            'Wait for pending transmissions or radio settings',
          );
        }
        _radioSettingsBusy = true;
        try {
          if (name == 'MeshCoreRouting') {
            if (key == null || !_onDevice.contains(key)) {
              throw const MeshCoreException('Unknown radio contact');
            }
            final route = MeshCoreRoute.fromJson(map);
            if (route.width > 1 && !capabilities.pathHashMode) {
              throw const MeshCoreException(
                'Multi-byte paths require firmware code 10+',
              );
            }
            final contact = _contacts[key]!;
            if (route.mode == 'auto' &&
                _routeOverrides.containsKey(key) &&
                !_routeBaselines.containsKey(key)) {
              throw const MeshCoreException(
                'Saved learned route is unavailable',
              );
            }
            final baseline = _routeBaselines[key] ?? _contactRoute(contact);
            final effective = route.mode == 'auto'
                ? _routeBaselines[key]
                : route;
            if (effective != null) {
              final updated = effective.apply(contact);
              await client.addOrUpdateContact(updated);
              final stored = await client.getContact(contact.publicKey);
              if (gen != _generation || _client != client) return;
              if (stored == null ||
                  stored.outPathLen != updated.outPathLen ||
                  bytesToHex(stored.pathBytes ?? []) !=
                      bytesToHex(updated.pathBytes ?? [])) {
                throw const MeshCoreException(
                  'The radio did not store the route',
                );
              }
              _contacts[key] = stored;
            }
            if (route.mode == 'auto') {
              _routeOverrides.remove(key);
              _routeBaselines.remove(key);
            } else {
              _routeBaselines.putIfAbsent(key, () => baseline);
              _routeOverrides[key] = route;
            }
            _recordPath(_contacts[key]!, source: route.mode);
            _publishContacts();
          } else if (name == 'MeshCoreUpdateRadio') {
            await _updateRadio(client, map, capabilities, gen);
          } else if (name == 'MeshCoreSyncClock') {
            await client.syncTime();
          } else if (name == 'MeshCoreReboot') {
            await client.reboot();
            if (!_disposed && _radioKey == map['radioKey']) {
              _result(op, true, null, requestId: requestId);
            }
            return;
          }
          if (gen != _generation || _client != client) return;
          _result(op, true, null, requestId: requestId);
        } finally {
          if (gen == _generation) _radioSettingsBusy = false;
        }
      }
    } catch (e) {
      if (gen != _generation || _client != client) return;
      _result(op, false, e.toString(), requestId: requestId);
    }
  }

  Future<void> _updateRadio(
    MeshCoreClient client,
    Map map,
    MeshCoreCapabilities caps,
    int gen,
  ) async {
    final self = _self!;
    final name = '${map['name'] ?? ''}'.trim();
    final freq = map['freqMhz'];
    final bw = map['bwKhz'];
    final sf = map['sf'];
    final cr = map['cr'];
    final power = map['txPower'];
    final lat = map['lat'];
    final lon = map['lon'];
    final telemetry = map['telemetryFlags'] ?? self.telemetryFlags;
    final location = map['advertLocationPolicy'] ?? self.advertLocationPolicy;
    final mode = map['pathHashMode'];
    final autoAdd = map['autoAddFlags'];
    final gps = map['gps'];
    if (freq is! num ||
        bw is! num ||
        sf is! int ||
        cr is! int ||
        power is! int ||
        power < -9 ||
        power > self.maxTxPowerDbm ||
        lat is! num ||
        lon is! num ||
        telemetry is! int ||
        location is! int) {
      throw const FormatException('Invalid radio settings');
    }
    MeshCoreCommands.setName(name);
    MeshCoreCommands.radioParams(freq.toDouble(), bw.toDouble(), sf, cr);
    MeshCoreCommands.setLocation(lat.toDouble(), lon.toDouble());
    MeshCoreCommands.otherParams(telemetry, location, self.multiAcks);
    if (mode != null) {
      if (mode is! int || !caps.pathHashMode) {
        throw const FormatException('Unsupported path hash mode');
      }
      MeshCoreCommands.pathHashMode(mode);
    }
    if (autoAdd != null) {
      if (autoAdd is! int || !caps.autoAddConfig) {
        throw const FormatException('Unsupported auto-add configuration');
      }
      MeshCoreCommands.autoAdd(autoAdd);
    }
    if (gps != null && (gps is! bool || await client.getGpsEnabled() == null)) {
      throw const FormatException('GPS is not supported by this radio');
    }
    Future<void> step(Future<void> Function() action) async {
      if (gen != _generation || _client != client) {
        throw const MeshCoreException('The selected radio changed');
      }
      await action();
    }

    try {
      await step(
        () => client.setOtherParams(
          telemetry,
          location,
          self.multiAcks,
          manualAddContacts: autoAdd != null || self.manualAddContacts,
        ),
      );
      await step(() => client.setName(name));
      await step(
        () => client.setRadioParams(freq.toDouble(), bw.toDouble(), sf, cr),
      );
      await step(() => client.setTxPower(power));
      if (gps is bool) await step(() => client.setGpsEnabled(gps));
      if (gps != true) {
        await step(() => client.setLocation(lat.toDouble(), lon.toDouble()));
      }
      if (mode is int) await step(() => client.setPathHashMode(mode));
      if (autoAdd is int) await step(() => client.setAutoAdd(autoAdd));
      final readBack = await client.appStart();
      final device = await client.queryDevice();
      final readFlags = autoAdd == null ? null : await client.getAutoAdd();
      final readGps = gps == null ? null : await client.getGpsEnabled();
      if (gen != _generation || _client != client) return;
      if (readBack.publicKeyHex != _radioKey) {
        throw const MeshCoreException('Radio identity changed');
      }
      _self = readBack;
      _device = device;
      _publishInfo();
      unawaited(_saveSnapshot());
      if (readBack.name != name ||
          (readBack.radioFreqMhz - freq).abs() > 0.0005 ||
          (readBack.radioBandwidthKhz - bw).abs() > 0.0005 ||
          readBack.spreadingFactor != sf ||
          readBack.codingRate != cr ||
          readBack.txPowerDbm != power ||
          (gps != true && ((readBack.latitude ?? 0) - lat).abs() > 0.000001) ||
          (gps != true && ((readBack.longitude ?? 0) - lon).abs() > 0.000001) ||
          readBack.telemetryFlags != telemetry ||
          readBack.advertLocationPolicy != location ||
          readBack.multiAcks != self.multiAcks ||
          readBack.manualAddContacts !=
              (autoAdd != null || self.manualAddContacts) ||
          (mode != null && device.pathHashMode != mode) ||
          (gps != null && readGps != gps) ||
          (autoAdd != null && readFlags != autoAdd)) {
        throw const MeshCoreException(
          'Radio settings readback did not match; refresh before retrying',
        );
      }
    } catch (e) {
      if (gen == _generation && _client == client) {
        try {
          final current = await client.appStart();
          if (gen == _generation && _client == client) {
            if (current.publicKeyHex != _radioKey) {
              throw const MeshCoreException('Radio identity changed');
            }
            _self = current;
            _publishInfo();
          }
        } catch (readError) {
          _logError(
            'Unable to refresh partially applied radio settings: $readError',
          );
        }
      }
      rethrow;
    }
  }

  void _onRequest(int deviceId, String name, Object? data) {
    final map = data is Map ? data : const {};
    if (name == 'RequestMeshCoreMessages') {
      _publishMessageList();
      return;
    }
    final requestId = map['requestId']?.toString();
    if ([
      'MeshCoreRadioTools',
      'MeshCoreUpdateRadio',
      'MeshCoreTelemetry',
      'MeshCoreRouting',
      'MeshCorePacketCapture',
      'MeshCoreSyncClock',
      'MeshCoreReboot',
    ].contains(name)) {
      unawaited(_radioToolRequest(name, map));
      return;
    }
    final op = switch (name) {
      'MeshCoreQueryMessages' => 'queryMessages',
      'MeshCoreMarkRead' => 'markRead',
      'MeshCoreSetConversationHidden' => 'setConversationHidden',
      'MeshCoreSetStationBlocked' => 'setStationBlocked',
      'MeshCoreSetDefaultFloodScope' => 'setDefaultFloodScope',
      'MeshCoreSetChannelFloodScope' => 'setChannelFloodScope',
      'MeshCoreSaveContact' => 'saveContact',
      'MeshCoreRemoveContact' => 'removeContact',
      'MeshCoreShareContact' => 'shareContact',
      'MeshCoreImportContact' => 'importContact',
      'MeshCoreDiscover' => 'discover',
      'MeshCoreChannelDetails' => 'channelDetails',
      'MeshCoreUpdateChannel' => 'updateChannel',
      'MeshCoreAddChannel' => 'addChannel',
      'MeshCoreRemoveChannel' => 'removeChannel',
      'MeshCoreClearMessages' => 'clearMessages',
      'MeshCoreResend' => 'resend',
      'MeshCoreSendDirect' => 'sendDirect',
      'MeshCoreSendGroup' => 'sendGroup',
      _ => name,
    };
    if (map['radioKey'] != null && map['radioKey'] != _radioKey) {
      _result(op, false, 'The selected radio changed', requestId: requestId);
      return;
    }
    if (name == 'MeshCoreSetStationBlocked') {
      _blockWrites = _blockWrites.then((_) => _setStationBlocked(map));
      unawaited(_blockWrites);
      return;
    }
    if (name == 'MeshCoreQueryMessages') {
      unawaited(_queryMessages(map));
      return;
    }
    if (name == 'MeshCoreMarkRead') {
      unawaited(_markRead(map));
      return;
    }
    if (!_enabled) {
      if (requestId != null) {
        _result(
          op,
          false,
          'MeshCore support is disabled',
          requestId: requestId,
        );
        return;
      }
      if (name == 'MeshCoreSendDirect' || name == 'MeshCoreSendGroup') {
        _result(
          name == 'MeshCoreSendDirect' ? 'sendDirect' : 'sendGroup',
          false,
          'MeshCore support is disabled',
          requestId: map['requestId']?.toString(),
        );
      }
      return;
    }
    final requestedRadio = map['radioKey']?.toString();
    if (requestedRadio != null && requestedRadio != _radioKey) {
      final op = switch (name) {
        'MeshCoreSendDirect' => 'sendDirect',
        'MeshCoreSendGroup' => 'sendGroup',
        'MeshCoreResend' => 'resend',
        'MeshCoreClearMessages' => 'clearMessages',
        'MeshCoreRemoveChannel' => 'removeChannel',
        'MeshCoreAddChannel' => 'addChannel',
        _ => name,
      };
      _result(
        op,
        false,
        'The selected radio changed',
        requestId: map['requestId']?.toString(),
      );
      return;
    }
    switch (name) {
      case 'MeshCoreSetConversationHidden':
        unawaited(_setConversationVisibility(map));
      case 'MeshCoreSaveContact':
      case 'MeshCoreRemoveContact':
      case 'MeshCoreShareContact':
      case 'MeshCoreImportContact':
        unawaited(_contactAction(op, map));
      case 'MeshCoreDiscover':
        unawaited(_discover(requestId));
      case 'MeshCoreSetDefaultFloodScope':
        unawaited(_setDefaultFloodScope(map, requestId));
      case 'MeshCoreSetChannelFloodScope':
        unawaited(_setChannelFloodScope(map, requestId));
      case 'MeshCoreChannelDetails':
        final index = map['index'];
        if (index is! int || index < 0 || index > 255) {
          _result(op, false, 'Invalid channel index', requestId: requestId);
          return;
        }
        final channel = _channels
            .where((c) => c.index == index && !c.isEmpty)
            .firstOrNull;
        if (_client == null ||
            _state != MeshCoreState.connected ||
            channel == null) {
          _result(
            op,
            false,
            'Not connected or unknown channel',
            requestId: requestId,
          );
        } else {
          _result(
            op,
            true,
            null,
            requestId: requestId,
            details: {
              'index': channel.index,
              'name': channel.name,
              'kind': channel.kind.name,
              'secret': bytesToHex(channel.secret),
            },
          );
        }
      case 'MeshCoreUpdateChannel':
        final index = map['index'];
        if (index is! int || index < 0 || index > 255) {
          _result(op, false, 'Invalid channel index', requestId: requestId);
          return;
        }
        unawaited(
          _addChannel(
            map['name']?.toString() ?? '',
            map['secret']?.toString() ?? '',
            requestId: requestId,
            index: index,
          ),
        );
      case 'MeshCoreConnect':
        final id = map['id']?.toString() ?? '';
        if (id.isEmpty) return;
        _userDisconnected = false;
        _retryDelay = _minRetry;
        unawaited(
          _connect(
            map['transport']?.toString() ?? MeshCoreTransportKind.ble,
            id,
            map['name']?.toString() ?? id,
            map['pin']?.toString() ?? '',
          ),
        );
      case 'MeshCoreDisconnect':
        _userDisconnected = true;
        _clearReconnect();
        final gen = ++_generation;
        unawaited(
          _teardown().then((_) {
            if (gen == _generation) _setState(MeshCoreState.disconnected);
          }),
        );
      case 'MeshCoreConnectionDialog':
        final id = map['id'];
        final open = map['open'];
        if (id is! String || id.isEmpty || open is! bool) {
          _logError('Invalid MeshCore connection dialog state');
          return;
        }
        _setConnectionDialogOpen(id, open);
      case 'MeshCoreScan':
        unawaited(_scan());
      case 'MeshCoreForgetPairing':
        final id = map['id']?.toString() ?? _deviceId ?? '';
        if (id.isNotEmpty) {
          unawaited(
            MeshCoreBleTransport.forgetPairing(id).then(
              (ok) => _result('forgetPairing', ok, ok ? null : 'Not paired'),
            ),
          );
        }
      case 'MeshCoreSendDirect':
        unawaited(
          _sendDirect(
            map['peer']?.toString() ?? '',
            map['text']?.toString() ?? '',
            radioKey: map['radioKey']?.toString(),
            requestId: map['requestId']?.toString(),
            isReaction: map['isReaction'] == true,
          ),
        );
      case 'MeshCoreSendGroup':
        unawaited(
          _sendGroup(
            map['peer']?.toString() ?? '',
            map['text']?.toString() ?? '',
            radioKey: map['radioKey']?.toString(),
            requestId: map['requestId']?.toString(),
            isReaction: map['isReaction'] == true,
          ),
        );
      case 'MeshCoreResend':
        unawaited(_resend((map['id'] as num?)?.toInt() ?? 0));
      case 'MeshCoreAddChannel':
        unawaited(
          _addChannel(
            map['name']?.toString() ?? '',
            map['secret']?.toString() ?? '',
            requestId: requestId,
          ),
        );
      case 'MeshCoreRemoveChannel':
        unawaited(
          _removeChannel(map['peer']?.toString() ?? '', requestId: requestId),
        );
      case 'MeshCoreSendAdvert':
        unawaited(_sendAdvert());
      case 'MeshCoreRefresh':
        unawaited(_refresh());
      case 'RequestMeshCoreMessages':
        _publishMessageList();
      case 'MeshCoreClearMessages':
        unawaited(
          _clearMessages(map['kind']?.toString(), map['peer']?.toString()),
        );
    }
  }

  // ---------------------------------------------------------------------------
  // Connection
  // ---------------------------------------------------------------------------

  void _setConnectionDialogOpen(String id, bool open) {
    if (open) {
      _connectionDialogs.add(id);
      if (_retryTimer?.isActive ?? false) {
        _retryTimer?.cancel();
        _resumeAutoConnect = _scheduleReconnect;
      }
    } else if (_connectionDialogs.remove(id) && _connectionDialogs.isEmpty) {
      // Starting a connection can publish widget updates; wait for disposal.
      scheduleMicrotask(() {
        if (_disposed || _connectionDialogs.isNotEmpty) return;
        final resume = _resumeAutoConnect;
        _resumeAutoConnect = null;
        resume?.call();
      });
    }
  }

  void _clearReconnect() {
    _retryTimer?.cancel();
    _resumeAutoConnect = null;
  }

  ({String transport, String id, String name})? _lastDevice() {
    final raw = _broker.getValueDynamic(0, 'MeshCoreLastDevice', null);
    if (raw is! Map) return null;
    final id = raw['id']?.toString() ?? '';
    if (id.isEmpty) return null;
    return (
      // Saved before USB/Wi-Fi support existed means Bluetooth.
      transport: raw['transport']?.toString() ?? MeshCoreTransportKind.ble,
      id: id,
      name: raw['name']?.toString() ?? id,
    );
  }

  /// Opens the link. [id] is the Bluetooth device id, the serial port name, or
  /// "host:port" for TCP.
  Future<MeshCoreTransport> _openTransport(
    String transport,
    String id,
    String pin,
    int gen,
  ) async {
    final factory = transportFactory;
    if (factory != null) return factory(transport, id, pin);
    switch (transport) {
      case MeshCoreTransportKind.serial:
        return MeshCoreSerialTransport.open(id);
      case MeshCoreTransportKind.tcp:
        final target = parseMeshCoreTcpTarget(id);
        if (target == null) {
          throw MeshCoreException('Invalid address "$id"');
        }
        return MeshCoreTcpTransport.connect(target.host, target.port);
      default:
        return MeshCoreBleTransport.connect(
          id,
          pin: pin,
          isCancelled: () => gen != _generation,
          onStatus: (s) {
            if (gen == _generation) {
              _setState(
                s == 'pairing'
                    ? MeshCoreState.pairing
                    : MeshCoreState.connecting,
              );
            }
          },
        );
    }
  }

  /// Device query with retries for wired links: opening a USB port can reset
  /// an ESP32 board, which then needs a few seconds to boot.
  Future<MeshCoreDeviceInfo> _queryDevice(
    MeshCoreClient client,
    String transport,
  ) async {
    final attempts = transport == MeshCoreTransportKind.ble ? 1 : 3;
    for (var i = 1; ; i++) {
      try {
        return await client.queryDevice();
      } on MeshCoreException {
        if (i >= attempts || client.isClosed) rethrow;
      }
    }
  }

  Future<void> _connect(
    String transport,
    String id,
    String name,
    String pin,
  ) async {
    _clearReconnect();
    final gen = ++_generation;
    _setState(MeshCoreState.connecting);
    await _teardown();
    if (gen != _generation || _disposed) return;
    _transport = transport;
    _deviceId = id;
    _deviceName = name;
    _setState(MeshCoreState.connecting);
    _log('Connecting to $name ($transport $id)');

    MeshCoreClient? client;
    try {
      final link = await _openTransport(transport, id, pin, gen);
      if (gen != _generation) {
        await link.close();
        return;
      }
      client = MeshCoreClient(link);
      _client = client;
      _eventSub = client.events.listen(_onEvent);
      _setState(MeshCoreState.syncing);

      final device = await _queryDevice(client, transport);
      if (gen != _generation) return;
      final self = await client.appStart();
      if (gen != _generation) return;
      _device = device;
      _self = self;
      final radioKey = normalizePublicKeyHex(_self!.publicKeyHex);
      if (radioKey == null) {
        throw const MeshCoreException('Invalid radio identity');
      }
      if (radioKey != _radioKey) {
        _radioKey = radioKey;
        _historyEpoch++;
        _messages.clear();
        _seen.clear();
        _pendingReactions.clear();
        _contacts.clear();
        _onDevice.clear();
        _channels = const [];
        _channelFloodScopes.clear();
        _defaultFloodScopeName = null;
        _battery = null;
        _cachedInfo = null;
        _cachedChannels = [];
        _blockedBookKeys.clear();
        _hiddenConversations.clear();
        _readThrough.clear();
        _routeOverrides.clear();
        _routeBaselines.clear();
        _pathHistory.clear();
        _packets.clear();
        _publishPackets();
        _discoveryNodes.clear();
        _publishState();
        _publishDiscovery();
        unawaited(_publishUnread());
        _publishMessageList();
        _publishContacts();
        _publishChannels();
      }
      _snapshotLoading = _loadSnapshot();
      await _snapshotLoading;
      if (gen != _generation) return;
      try {
        await client.syncTime();
      } catch (e) {
        _log('Clock sync failed: $e');
      }
      await _syncContacts(client);
      final channels = await client.getChannels();
      final defaultFloodScope =
          MeshCoreCapabilities(device.firmwareVersionCode).defaultFloodScope
          ? await client.getDefaultFloodScope()
          : null;
      final battery = await _readBattery(client);
      if (gen != _generation) return;
      _channels = channels;
      _defaultFloodScopeName = defaultFloodScope?.name;
      _battery = battery;
      final dao = AppDatabase.instance?.meshcore;
      if (dao != null) {
        final int claimed = await dao.claimLegacyHistory(radioKey);
        if (claimed > 0) {
          _log('Assigned $claimed legacy message(s) to $radioKey');
        }
      }
      if (gen != _generation) return;
      await _loadHistory();
      if (gen != _generation) return;

      // Preserve a previously saved Wi-Fi endpoint before replacing the
      // last-device setting with a Bluetooth or USB connection.
      final previous = _lastDevice();
      final tcpTarget = transport == MeshCoreTransportKind.tcp
          ? id
          : previous?.transport == MeshCoreTransportKind.tcp
          ? previous?.id
          : null;
      if (tcpTarget != null &&
          tcpTarget != _broker.getValue<String>(0, 'MeshCoreLastTcpTarget')) {
        _broker.dispatch(
          deviceId: 0,
          name: 'MeshCoreLastTcpTarget',
          data: tcpTarget,
        );
      }
      _broker.dispatch(
        deviceId: 0,
        name: 'MeshCoreLastDevice',
        data: {
          'transport': transport,
          'id': id,
          'name': name,
          'publicKey': radioKey,
        },
      );
      _retryDelay = _minRetry;
      _setState(MeshCoreState.connected);
      _publishInfo();
      _publishContacts();
      _publishChannels();
      for (final message in _incomingPending.toList()) {
        if (gen != _generation) return;
        await _onIncoming(message);
      }
      _incomingPending.clear();
      await _syncAddressBook();
      if (gen != _generation) return;
      _log(
        'Connected to ${_self!.name} (${_device!.model} ${_device!.version}), '
        '${_contacts.length} contact(s), '
        '${_channels.where((c) => !c.isEmpty).length} channel(s)',
      );
      _batteryTimer = Timer.periodic(const Duration(minutes: 5), (_) async {
        final c = _client;
        if (c == null) return;
        final battery = await _readBattery(c);
        if (_client != c) return;
        _battery = battery;
        _publishInfo();
      });
      await client.drainMessages();
    } catch (e) {
      if (gen != _generation) return;
      _logError('Connection failed: $e');
      await _teardown();
      if (gen != _generation) return;
      _setState(MeshCoreState.error, error: e.toString());
      if (e is! MeshCorePairingException) _scheduleReconnect();
    }
  }

  Future<MeshCoreBattery?> _readBattery(MeshCoreClient client) async {
    try {
      return await client.getBattery();
    } catch (_) {
      return _battery;
    }
  }

  void _scheduleReconnect() {
    if (_userDisconnected || _deviceId == null) return;
    if (_connectionDialogs.isNotEmpty) {
      _resumeAutoConnect = _scheduleReconnect;
      return;
    }
    _retryTimer?.cancel();
    final delay = _retryDelay;
    _retryTimer = Timer(delay, () {
      if (_userDisconnected || _deviceId == null) return;
      _retryDelay = Duration(
        milliseconds: math.min(
          delay.inMilliseconds * 2,
          _maxRetry.inMilliseconds,
        ),
      );
      unawaited(_connect(_transport, _deviceId!, _deviceName, ''));
    });
  }

  Future<void> _teardown() async {
    _radioSettingsBusy = false;
    _capturePackets = false;
    _publishPackets();
    final client = _client;
    final eventSub = _eventSub;
    _client = null;
    _eventSub = null;
    _batteryTimer?.cancel();
    _batteryTimer = null;
    _discoveryTimer?.cancel();
    _discoveryTimer = null;
    _discoveryTag = null;
    _publishDiscovery();
    final pending = {..._activeDirect, ..._directQueue, ..._activeGroups};
    _activeDirect.clear();
    _activeGroups.clear();
    _directQueue.clear();
    for (final p in _retries.values) {
      p.timer.cancel();
    }
    _retries.clear();
    for (final message in pending) {
      message.error = 'Connection closed before delivery';
      _updateState(message, MeshCoreDelivery.failed);
    }
    for (final timer in _lateAckTimers.values) {
      timer.cancel();
    }
    _lateAckTimers.clear();
    _ackTags.clear();
    _earlyAcks.clear();
    _incomingPending.clear();
    _groupEchoes.clear();
    _receivedGroupPackets.clear();
    await eventSub?.cancel();
    if (client != null) {
      try {
        await client.close();
      } catch (e) {
        _logError('Unable to close connection: $e');
      }
    }
  }

  void _onEvent(MeshCoreEvent e) {
    switch (e) {
      case MeshCoreDiscoveryEvent(:final response):
        if (response.tag != _discoveryTag || response.publicKey.length != 32) {
          return;
        }
        final key = bytesToHex(response.publicKey);
        if (key == _radioKey) return;
        final contact =
            _contacts[key] ??
            MeshCoreContact(
              publicKey: response.publicKey,
              type: response.type,
              name: key.substring(0, 8),
              outPathLen: 0,
            );
        _contacts[key] = contact;
        _discoveryNodes[key] = {
          ...contact.toJson(),
          'snr': response.snr,
          'rssi': response.rssi,
          'remoteSnr': response.remoteSnr,
        };
        _publishDiscovery();
        _publishContacts();
      case MeshCoreMessageEvent(:final message):
        if (_state == MeshCoreState.connected) {
          unawaited(_onIncoming(message));
        } else {
          _incomingPending.add(message);
        }
      case MeshCoreContactEvent(:final contact, :final isNew):
        _contacts[contact.publicKeyHex] = contact;
        _recordPath(contact);
        // A "new advert" push means the radio did NOT store the contact
        // (auto-add off, hop limit or full table); stored ones arrive as
        // plain adverts.
        if (!isNew) _onDevice.add(contact.publicKeyHex);
        _publishContacts();
      case MeshCoreContactDeletedEvent(:final publicKey):
        final key = bytesToHex(publicKey);
        _contacts.remove(key);
        _onDevice.remove(key);
        _publishContacts();
      case MeshCoreContactsFullEvent():
        _logError('The MeshCore contact table is full');
      case MeshCoreFrameEvent(:final frame):
        if (frame[0] == MeshCorePush.logRxData) {
          try {
            final packet = MeshCorePacket.parse(frame);
            _recordGroupEcho(packet);
            _recordReceivedGroupPacket(packet);
            if (_capturePackets) {
              _packets.add({
                ...packet.toJson(),
                'time': DateTime.now().millisecondsSinceEpoch,
              });
            }
          } on FormatException catch (e) {
            if (_capturePackets || _groupEchoes.isNotEmpty) {
              _logError('Invalid received MeshCore packet: $e');
            }
            if (_capturePackets) {
              _packets.add({
                'raw': bytesToHex(frame),
                'error': '$e',
                'time': DateTime.now().millisecondsSinceEpoch,
              });
            }
          }
          if (_capturePackets) {
            if (_packets.length > 100) _packets.removeAt(0);
            _publishPackets();
          }
        }
        _broker.dispatch(
          deviceId: meshCoreDeviceId,
          name: frame[0] == MeshCoreResp.channelDataRecv
              ? 'MeshCoreChannelData'
              : 'MeshCoreRawFrame',
          data: {'radioKey': _radioKey, 'frame': frame.toList()},
          store: false,
        );
      case MeshCoreErrorEvent(:final error):
        _result('syncMessages', false, error);
      case MeshCoreSendConfirmedEvent(:final confirmation):
        _onDelivered(confirmation.ackTag, confirmation.roundTripMs);
      case MeshCoreDisconnectedEvent():
        _logError('Connection to $_deviceName lost');
        final gen = ++_generation;
        unawaited(
          _teardown().then((_) {
            if (gen != _generation) return;
            _setState(MeshCoreState.disconnected, error: 'Connection lost');
            _scheduleReconnect();
          }),
        );
    }
  }

  Future<void> _syncContacts(MeshCoreClient client) async {
    final contacts = await client.getContacts();
    if (_client != client) return;
    _onDevice.clear();
    for (final c in contacts) {
      _contacts[c.publicKeyHex] = c;
      _recordPath(c);
      _onDevice.add(c.publicKeyHex);
    }
  }

  Future<void> _refresh() async {
    final client = _client;
    if (client == null) return;
    try {
      await _syncContacts(client);
      final channels = await client.getChannels();
      final battery = await _readBattery(client);
      if (_client != client) return;
      _channels = channels;
      _battery = battery;
      _publishInfo();
      _publishContacts();
      _publishChannels();
      await _syncAddressBook();
      await client.drainMessages();
    } catch (e) {
      _logError('Refresh failed: $e');
    }
  }

  Future<void> _scan() async {
    if (_scanning) return;
    _scanning = true;
    var devices = <MeshCoreBleDevice>[];
    _publishScan(devices);
    try {
      await MeshCoreBleTransport.scan(
        onUpdate: (d) {
          devices = d;
          _publishScan(devices);
        },
      );
      _scanning = false;
      _publishScan(devices);
    } catch (e) {
      _scanning = false;
      _publishScan(devices, error: e.toString());
    }
  }

  Future<void> _sendAdvert() async {
    final client = _client;
    if (client == null) return;
    try {
      await client.sendAdvert(flood: true);
      _result('advert', true, null);
    } catch (e) {
      _result('advert', false, e.toString());
    }
  }

  // ---------------------------------------------------------------------------
  // Messages
  // ---------------------------------------------------------------------------

  Future<void> _loadHistory() async {
    final radioKey = _radioKey;
    final epoch = ++_historyEpoch;
    if (radioKey.isEmpty) return;
    final dao = AppDatabase.instance?.meshcore;
    if (dao == null) return;
    try {
      final List<MeshCoreMessage> history = await dao.recent(
        meshCoreRecentMessageLimit,
        radioKey: radioKey,
      );
      if (_disposed || epoch != _historyEpoch || radioKey != _radioKey) return;
      final live = {for (final m in _messages) m.id: m};
      // Anything still in flight when the app closed can no longer be
      // acknowledged.
      for (final m in history) {
        if (live.containsKey(m.id)) continue;
        if (m.outgoing &&
            (m.state == MeshCoreDelivery.pending ||
                (m.kind == MeshCoreKind.user &&
                    m.state == MeshCoreDelivery.sent))) {
          m.state = MeshCoreDelivery.failed;
          m.error = 'Delivery was not confirmed before the connection closed';
          unawaited(_safeUpdate(dao, m));
        }
        if (!m.outgoing) {
          _seen.add(_dedupeKey(m.kind, m.peer, m.senderTime, m.text, m.sender));
        }
      }
      _messages
        ..clear()
        ..addAll(history.map((m) => live.remove(m.id) ?? m))
        ..addAll(live.values);
      for (final msg in _messages) {
        _applyPendingReactions(msg);
      }
      _publishMessageList();
      unawaited(_publishUnread());
    } catch (e) {
      _logError('Unable to load message history: $e');
    }
  }

  static String _dedupeKey(
    String kind,
    String peer,
    int ts,
    String text,
    String sender,
  ) => jsonEncode([
    kind,
    peer,
    ts,
    if (kind == MeshCoreKind.group) sender,
    text,
  ]);

  Future<void> _onIncoming(MeshCoreIncomingMessage m) async {
    if (m.txtType == MeshCoreTxtType.cliData) return;
    final String kind;
    final String peer;
    final String sender;
    final String text;
    if (m.isChannel) {
      kind = MeshCoreKind.group;
      final ch = _channelByIndex(m.channelIndex);
      peer = ch?.key ?? 'slot${m.channelIndex}';
      final split = splitChannelText(m.text);
      sender = split.sender ?? '';
      text = split.text;
    } else {
      kind = MeshCoreKind.user;
      peer = m.senderPrefixHex ?? '';
      sender = _contactByPrefix(peer)?.name ?? peer;
      text = m.text;
    }
    final reaction = MeshCoreReactionCodec.parse(text);
    if (reaction != null) {
      final pending = _PendingMeshCoreReaction(
        kind: kind,
        peer: peer,
        reaction: reaction,
        sender: kind == MeshCoreKind.group ? sender : peer,
        senderTime: m.senderTimestamp,
      );
      if (!_applyReaction(pending)) {
        if (_pendingReactions.length >= 100) _pendingReactions.removeAt(0);
        _pendingReactions.add(pending);
      }
      return;
    }
    final dedupeKey = _dedupeKey(kind, peer, m.senderTimestamp, text, sender);
    if (!_seen.add(dedupeKey)) return;

    final msg = MeshCoreMessage(
      radioKey: _radioKey,
      time: DateTime.now(),
      senderTime: m.senderTimestamp,
      kind: kind,
      peer: peer,
      outgoing: false,
      sender: sender,
      text: text,
      pathLen: m.pathLen,
      snr: m.snr,
      state: MeshCoreDelivery.received,
    );
    try {
      if (!await _store(msg)) return;
    } catch (e) {
      if (msg.radioKey == _radioKey) _seen.remove(dedupeKey);
      _logError('Unable to store incoming message: $e');
      return;
    }
    if (msg.radioKey != _radioKey || !_messages.contains(msg)) return;
    if (m.isChannel) _matchReceivedGroupPacket(msg);
    _publishMessage(msg);
    _applyPendingReactions(msg);
    unawaited(_publishUnread());
    _notifyIfDirect(msg);
  }

  bool _applyReaction(_PendingMeshCoreReaction pending) {
    MeshCoreMessage? target;
    for (final message in _messages.reversed) {
      if (message.isReaction ||
          message.kind != pending.kind ||
          message.peer != pending.peer) {
        continue;
      }
      final reaction = pending.reaction;
      if (reaction.targetSender != null &&
          message.sender != reaction.targetSender) {
        continue;
      }
      final hash = switch (reaction.format) {
        MeshCoreReactionFormat.meshCoreOne =>
          MeshCoreReactionCodec.meshCoreOneHash(
            message.text,
            message.senderTime,
          ),
        MeshCoreReactionFormat.meshCoreOpen =>
          MeshCoreReactionCodec.meshCoreOpenHash(
            message.text,
            message.senderTime,
            sender: pending.kind == MeshCoreKind.group ? message.sender : null,
          ),
      };
      if (hash == reaction.hash) {
        target = message;
        break;
      }
    }
    if (target == null) return false;
    if (!target.addReaction(pending.reaction.emoji, pending.sender)) {
      return true;
    }

    final dao = AppDatabase.instance?.meshcore;
    if (dao != null && target.id > 0) {
      unawaited(_safeUpdate(dao, target));
    }
    _publishMessage(target);
    return true;
  }

  void _applyPendingReactions(MeshCoreMessage message) {
    for (final reaction in List<_PendingMeshCoreReaction>.of(
      _pendingReactions,
    )) {
      if (reaction.kind != message.kind || reaction.peer != message.peer) {
        continue;
      }
      if (_applyReaction(reaction)) _pendingReactions.remove(reaction);
    }
  }

  void _applyOutgoingReaction(MeshCoreMessage message) {
    final reaction = MeshCoreReactionCodec.parse(message.text);
    if (reaction == null) return;
    _applyReaction(
      _PendingMeshCoreReaction(
        kind: message.kind,
        peer: message.peer,
        reaction: reaction,
        sender: message.kind == MeshCoreKind.group
            ? (_self?.name ?? '')
            : _radioKey.substring(0, math.min(12, _radioKey.length)),
        senderTime: message.senderTime,
      ),
    );
  }

  /// Raises a system notification for an incoming direct message (one
  /// addressed to this companion). Group/channel traffic never notifies.
  /// [NotificationService] suppresses it while the app is in the foreground
  /// and honours the "Message Notifications" setting.
  void _notifyIfDirect(MeshCoreMessage msg) {
    if (!isDirectMessageToUs(msg) ||
        _blocks.blocks(msg) ||
        msg.text.trim().isEmpty) {
      return;
    }
    final bookName = _bookNameForPeer(msg.peer);
    final from = (bookName != null && bookName.isNotEmpty)
        ? bookName
        : msg.sender;
    unawaited(
      NotificationService.instance.showMessage(
        title: from.isNotEmpty
            ? 'MeshCore message from $from'
            : 'MeshCore message',
        body: msg.text,
        payload: meshCoreNotificationPayload(
          msg.conversationKey,
          radioKey: msg.radioKey,
        ),
      ),
    );
  }

  /// Address-book name for a direct-message peer (key prefix), if unique.
  String? _bookNameForPeer(String peer) {
    final matches = _book.entries.where(
      (e) => meshCorePeerForKey(e.key) == peer,
    );
    return matches.length == 1 ? matches.first.value : null;
  }

  Future<void> _sendDirect(
    String peer,
    String text, {
    String? radioKey,
    String? requestId,
    bool isReaction = false,
  }) async {
    text = text.trim();
    if (isReaction && MeshCoreReactionCodec.parse(text) == null) {
      _result(
        'sendDirect',
        false,
        'Invalid reaction message',
        requestId: requestId,
      );
      return;
    }
    final error = _sendError(
      peer,
      text,
      radioKey,
      MeshCoreConst.maxDirectTextBytes,
    );
    if (error != null) {
      _result('sendDirect', false, error, requestId: requestId);
      return;
    }
    if (_contactForSend(peer) == null) {
      _result(
        'sendDirect',
        false,
        'Unknown or ambiguous contact',
        requestId: requestId,
      );
      return;
    }
    final gen = _generation;
    final msg = MeshCoreMessage(
      radioKey: _radioKey,
      time: DateTime.now(),
      senderTime: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      kind: MeshCoreKind.user,
      peer: peer,
      outgoing: true,
      sender: _self?.name ?? '',
      text: text,
      state: MeshCoreDelivery.pending,
      isReaction: isReaction,
      reactionRequestId: isReaction ? requestId : null,
    );
    final bool stored;
    try {
      stored = await _store(msg);
    } catch (e) {
      _result(
        'sendDirect',
        false,
        'Unable to store message: $e',
        requestId: requestId,
      );
      return;
    }
    if (gen != _generation || _disposed) {
      msg.error = 'Connection changed before sending';
      _updateState(msg, MeshCoreDelivery.failed);
      _result('sendDirect', false, msg.error, requestId: requestId);
      return;
    }
    if (!stored || (!isReaction && !_messages.contains(msg))) {
      _result(
        'sendDirect',
        false,
        'Conversation was cleared before sending',
        requestId: requestId,
      );
      return;
    }
    _publishMessage(msg);
    _directQueue.add(msg);
    _result('sendDirect', true, null, requestId: requestId);
    _pumpDirectQueue();
  }

  String? _sendError(String peer, String text, String? radioKey, int maxBytes) {
    if (_radioSettingsBusy) return 'Wait for radio settings to finish';
    if (_state != MeshCoreState.connected ||
        _client == null ||
        _radioKey.isEmpty) {
      return 'MeshCore radio is not connected';
    }
    if (radioKey != null && radioKey != _radioKey) {
      return 'The selected radio changed';
    }
    if (peer.isEmpty || text.isEmpty) {
      return 'Contact and message must not be empty';
    }
    if (utf8Length(text) > maxBytes) {
      return 'Message exceeds $maxBytes UTF-8 bytes';
    }
    return null;
  }

  void _pumpDirectQueue() {
    if (_disposed || _state != MeshCoreState.connected || _client == null) {
      return;
    }
    while (_activeDirect.length < _maxDirectInFlight) {
      final index = _directQueue.indexWhere(
        (m) => !_activeDirect.any((active) => active.peer == m.peer),
      );
      if (index < 0) break;
      final message = _directQueue.removeAt(index);
      _activeDirect.add(message);
      unawaited(_attemptDirect(message, 0));
    }
  }

  Future<void> _attemptDirect(MeshCoreMessage msg, int attempt) async {
    final client = _client;
    final gen = _generation;
    final contact = _contactForSend(msg.peer);
    if (client == null ||
        msg.radioKey != _radioKey ||
        !_activeDirect.contains(msg)) {
      _failDirect(msg, 'Connection changed before delivery');
      return;
    }
    if (contact == null) {
      _failDirect(msg, 'Contact is no longer available or is ambiguous');
      return;
    }
    try {
      final key = contact.publicKey;
      if (!_onDevice.contains(contact.publicKeyHex)) {
        await client.addOrUpdateContact(contact);
        if (gen != _generation || !_activeDirect.contains(msg)) return;
        _onDevice.add(contact.publicKeyHex);
      }
      final override = _routeOverrides[contact.publicKeyHex];
      final flood =
          override?.mode == 'flood' ||
          (override == null && attempt == _maxDirectAttempts - 1);
      final routed = override == null ? contact : override.apply(contact);
      if (override != null && !flood) {
        await client.addOrUpdateContact(routed);
        if (gen != _generation || !_activeDirect.contains(msg)) return;
      }
      if (flood) {
        try {
          await client.resetPath(contact.publicKey);
        } catch (e) {
          _logError('Unable to reset route before flood: $e');
          rethrow;
        }
      }
      if (gen != _generation || !_activeDirect.contains(msg)) return;
      msg.retryCount = attempt;
      msg.error = null;
      msg.pathBytes = flood ? null : routed.pathBytes;
      msg.pathHashWidth = flood ? null : routed.pathHashWidth;
      _updateState(msg, msg.state);
      final info = await client.sendText(
        key,
        msg.text,
        timestamp: msg.senderTime,
        attempt: attempt,
      );
      if (gen != _generation || !_activeDirect.contains(msg)) return;
      msg.ackTag = info.ackTag;
      _recordPath(
        flood ? MeshCoreRoute('flood', 1, Uint8List(0)).apply(contact) : routed,
        source: 'attempt',
      );
      unawaited(_saveSnapshot());
      // Each attempt has its own ACK tag. Keep all of them mapped to the
      // message so a late ACK for an earlier attempt still counts.
      _ackTags[info.ackTag] = msg;
      final earlyAck = _earlyAcks.remove(info.ackTag);
      if (earlyAck != null) {
        _onDelivered(info.ackTag, earlyAck);
        return;
      }
      if (msg.state != MeshCoreDelivery.delivered) {
        _updateState(msg, MeshCoreDelivery.sent);
        final wait = Duration(
          milliseconds: (info.timeoutMs * 1.5).round().clamp(8000, 60000),
        );
        _retries[msg.id]?.timer.cancel();
        _retries[msg.id] = _PendingDirect(
          msg,
          attempt,
          Timer(wait, () => _onAckTimeout(msg.id)),
        );
      }
    } catch (e) {
      if (gen != _generation || !_activeDirect.contains(msg)) return;
      _logError('Direct message failed: $e');
      _failDirect(msg, e.toString());
    }
  }

  void _onAckTimeout(int messageId) {
    final pending = _retries.remove(messageId);
    if (pending == null) return;
    if (pending.attempt + 1 < _maxDirectAttempts && _client != null) {
      unawaited(_attemptDirect(pending.message, pending.attempt + 1));
    } else {
      _failDirect(
        pending.message,
        'No acknowledgment after $_maxDirectAttempts attempts',
      );
    }
  }

  void _failDirect(MeshCoreMessage msg, String error) {
    if (msg.state == MeshCoreDelivery.delivered) return;
    msg.error = error;
    _updateState(msg, MeshCoreDelivery.failed);
    if (msg.isReaction) {
      _result('sendReaction', false, error, requestId: msg.reactionRequestId);
    }
    _retries.remove(msg.id)?.timer.cancel();
    _activeDirect.remove(msg);
    if (_ackTags.values.any((m) => identical(m, msg))) {
      _lateAckTimers.remove(msg.id)?.cancel();
      _lateAckTimers[msg.id] = Timer(const Duration(seconds: 30), () {
        _ackTags.removeWhere((_, m) => identical(m, msg));
        _lateAckTimers.remove(msg.id);
      });
    }
    _pumpDirectQueue();
  }

  void _onDelivered(int ackTag, int roundTripMs) {
    final msg = _ackTags[ackTag];
    if (msg == null) {
      if (_activeDirect.isNotEmpty) {
        if (_earlyAcks.length >= 8) _earlyAcks.remove(_earlyAcks.keys.first);
        _earlyAcks[ackTag] = roundTripMs;
      }
      return;
    }
    _ackTags.removeWhere((_, m) => identical(m, msg));
    _retries.remove(msg.id)?.timer.cancel();
    _lateAckTimers.remove(msg.id)?.cancel();
    _activeDirect.remove(msg);
    msg.roundTripMs = roundTripMs;
    msg.error = null;
    if (msg.state != MeshCoreDelivery.delivered) {
      _updateState(msg, MeshCoreDelivery.delivered);
    }
    if (msg.isReaction) _applyOutgoingReaction(msg);
    _pumpDirectQueue();
  }

  Future<void> _sendGroup(
    String peer,
    String text, {
    String? radioKey,
    String? requestId,
    bool isReaction = false,
  }) async {
    text = text.trim();
    if (isReaction && MeshCoreReactionCodec.parse(text) == null) {
      _result(
        'sendGroup',
        false,
        'Invalid reaction message',
        requestId: requestId,
      );
      return;
    }
    final ch = _channelByKey(peer);
    final selfName = _self?.name ?? '';
    final error = _sendError(
      peer,
      text,
      radioKey,
      maxChannelTextBytes(selfName),
    );
    if (error != null || ch == null) {
      _result(
        'sendGroup',
        false,
        error ?? 'Unknown channel',
        requestId: requestId,
      );
      return;
    }
    final gen = _generation;
    final msg = MeshCoreMessage(
      radioKey: _radioKey,
      time: DateTime.now(),
      senderTime: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      kind: MeshCoreKind.group,
      peer: peer,
      outgoing: true,
      sender: selfName,
      text: text,
      state: MeshCoreDelivery.pending,
      isReaction: isReaction,
      reactionRequestId: isReaction ? requestId : null,
    );
    final bool stored;
    try {
      stored = await _store(msg);
    } catch (e) {
      _result(
        'sendGroup',
        false,
        'Unable to store message: $e',
        requestId: requestId,
      );
      return;
    }
    if (gen != _generation || _disposed) {
      msg.error = 'Connection changed before sending';
      _updateState(msg, MeshCoreDelivery.failed);
      _result('sendGroup', false, msg.error, requestId: requestId);
      return;
    }
    if (!stored || (!isReaction && !_messages.contains(msg))) {
      _result(
        'sendGroup',
        false,
        'Conversation was cleared before sending',
        requestId: requestId,
      );
      return;
    }
    _publishMessage(msg);
    _result('sendGroup', true, null, requestId: requestId);
    await _attemptGroup(msg, ch);
  }

  Future<void> _attemptGroup(MeshCoreMessage msg, MeshCoreChannel ch) async {
    final client = _client;
    final gen = _generation;
    if (client == null) {
      msg.error = 'Connection closed before sending';
      _markFailed(msg);
      if (msg.isReaction) {
        _result(
          'sendReaction',
          false,
          msg.error,
          requestId: msg.reactionRequestId,
        );
      }
      return;
    }
    _activeGroups.add(msg);
    try {
      final payload = meshCoreGroupPayload(
        ch.secret,
        _self?.name ?? '',
        msg.text,
        msg.senderTime,
      );
      final fingerprint = MeshCorePacket.payloadFingerprint(5, payload);
      if (!msg.isReaction) {
        _groupEchoes.putIfAbsent(fingerprint, () => {}).add(msg);
        if (_groupEchoes.length > meshCoreRecentMessageLimit) {
          _groupEchoes.remove(_groupEchoes.keys.first);
        }
      }
      final scope = _channelFloodScopes[ch.key];
      final scopeMode = scope?['mode'] ?? 'default';
      await client.sendChannelText(
        ch.index,
        msg.text,
        timestamp: msg.senderTime,
        floodScopeKey: scopeMode == 'region'
            ? meshCoreRegionKey(scope?['name'] ?? '')
            : null,
        unscoped: scopeMode == 'unscoped',
      );
      if (gen != _generation || !_activeGroups.contains(msg)) return;
      _updateState(msg, MeshCoreDelivery.sent);
      if (msg.isReaction) _applyOutgoingReaction(msg);
    } catch (e) {
      if (gen != _generation || !_activeGroups.contains(msg)) return;
      _logError('Group message failed: $e');
      msg.error = e.toString();
      _markFailed(msg);
      if (msg.isReaction) {
        _result(
          'sendReaction',
          false,
          msg.error,
          requestId: msg.reactionRequestId,
        );
      }
    } finally {
      _activeGroups.remove(msg);
    }
  }

  void _recordGroupEcho(MeshCorePacket packet) {
    if (!packet.isFlood ||
        packet.payloadType != 5 ||
        packet.version != 0 ||
        packet.hops == 0) {
      return;
    }
    final matches = _groupEchoes[packet.fingerprint];
    if (matches == null) return;
    if (matches.length != 1) {
      _logError('Ambiguous outgoing channel packet; repeat was not counted');
      return;
    }
    final message = matches.single;
    if (message.radioKey != _radioKey || !_messages.contains(message)) return;
    message.repeatCount++;
    _updateState(message, message.state);
  }

  void _recordReceivedGroupPacket(MeshCorePacket packet) {
    if (!packet.isFlood || packet.payloadType != 5 || packet.version != 0) {
      return;
    }
    for (final channel in _channels.where((channel) => !channel.isEmpty)) {
      final decoded = decodeMeshCoreGroupPayload(
        channel.secret,
        packet.payload,
      );
      if (decoded == null) continue;
      final fullText = decoded.text;
      final entry = (
        peer: channel.key,
        senderTime: decoded.timestamp,
        text: fullText,
        scoped: packet.isScoped,
        code: packet.transportCode?.toRadixString(16).padLeft(4, '0'),
      );
      _receivedGroupPackets.add(entry);
      if (_receivedGroupPackets.length > 100) {
        _receivedGroupPackets.removeAt(0);
      }
      final matches = _messages
          .where((message) => _matchesReceivedGroupPacket(message, entry))
          .toList();
      if (matches.length == 1) {
        _applyReceivedGroupPacket(matches.single, entry);
        _receivedGroupPackets.remove(entry);
      }
      return;
    }
  }

  void _matchReceivedGroupPacket(MeshCoreMessage message) {
    final matches = _receivedGroupPackets
        .where((entry) => _matchesReceivedGroupPacket(message, entry))
        .toList();
    if (matches.isEmpty) return;
    final classifications = matches
        .map((entry) => (entry.scoped, entry.code))
        .toSet();
    if (classifications.length != 1) return;
    _applyReceivedGroupPacket(message, matches.first);
    _receivedGroupPackets.removeWhere(
      (entry) => _matchesReceivedGroupPacket(message, entry),
    );
  }

  bool _matchesReceivedGroupPacket(
    MeshCoreMessage message,
    ({String peer, int senderTime, String text, bool scoped, String? code})
    entry,
  ) {
    final fullText = message.sender.isEmpty
        ? message.text
        : '${message.sender}: ${message.text}';
    return !message.outgoing &&
        message.kind == MeshCoreKind.group &&
        message.peer == entry.peer &&
        message.senderTime == entry.senderTime &&
        fullText == entry.text;
  }

  void _applyReceivedGroupPacket(
    MeshCoreMessage message,
    ({String peer, int senderTime, String text, bool scoped, String? code})
    entry,
  ) {
    if (message.regionScoped != null) return;
    message.regionScoped = entry.scoped;
    message.regionScopeCode = entry.code;
    _updateState(message, message.state);
  }

  void _forgetGroupEchoes(Set<MeshCoreMessage> messages) {
    _groupEchoes.removeWhere((_, matches) {
      matches.removeAll(messages);
      return matches.isEmpty;
    });
  }

  Future<void> _resend(int id) async {
    final msg = _messages.where((m) => m.id == id).firstOrNull;
    if (msg == null || !msg.outgoing || msg.state != MeshCoreDelivery.failed) {
      _result('resend', false, 'Message is not available for retry');
      return;
    }
    final error = _sendError(
      msg.peer,
      msg.text,
      msg.radioKey,
      msg.kind == MeshCoreKind.user
          ? MeshCoreConst.maxDirectTextBytes
          : maxChannelTextBytes(_self?.name ?? ''),
    );
    if (error != null) {
      _result('resend', false, error);
      return;
    }
    msg.error = null;
    msg.retryCount = msg.kind == MeshCoreKind.group ? msg.retryCount + 1 : 0;
    msg.roundTripMs = null;
    msg.ackTag = null;
    msg.pathBytes = null;
    msg.pathHashWidth = null;
    _ackTags.removeWhere((_, m) => identical(m, msg));
    _lateAckTimers.remove(msg.id)?.cancel();
    // A fresh timestamp makes the packet differ from earlier attempts, which
    // repeaters and the recipient would otherwise drop as already seen.
    msg.senderTime = math.max(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      msg.senderTime + 1,
    );
    _updateState(msg, MeshCoreDelivery.pending);
    if (msg.kind == MeshCoreKind.user) {
      _directQueue.add(msg);
      _pumpDirectQueue();
    } else {
      final ch = _channelByKey(msg.peer);
      if (ch == null) {
        msg.error = 'Channel is no longer available';
        _markFailed(msg);
      } else {
        await _attemptGroup(msg, ch);
      }
    }
  }

  Future<bool> _store(MeshCoreMessage msg) async {
    if (msg.isReaction) {
      msg.id = --_localId;
      return true;
    }
    _storing.add(msg);
    try {
      final dao = AppDatabase.instance?.meshcore;
      if (dao != null) {
        msg.id = await dao.insert(msg);
      }
      if (msg.id == 0) msg.id = --_localId;
      if (!_storing.contains(msg) || msg.radioKey != _radioKey || _disposed) {
        return false;
      }
      _messages.add(msg);
      if (!msg.outgoing &&
          !_blocks.blocks(msg) &&
          _hiddenConversations.contains(msg.conversationKey)) {
        try {
          await _setChatHidden(msg.conversationKey, false);
        } on MeshCoreException catch (e) {
          if (msg.radioKey == _radioKey && !_disposed) {
            _result('setConversationHidden', false, e.toString());
          }
        }
        if (!_storing.contains(msg) || msg.radioKey != _radioKey || _disposed) {
          return false;
        }
      }
      final excess = _messages.length - meshCoreRecentMessageLimit;
      if (excess > 0) {
        _forgetGroupEchoes(_messages.take(excess).toSet());
        _messages.removeRange(0, excess);
      }
      return true;
    } finally {
      _storing.remove(msg);
    }
  }

  void _markFailed(MeshCoreMessage msg) =>
      _updateState(msg, MeshCoreDelivery.failed);

  void _updateState(MeshCoreMessage msg, String state) {
    msg.state = state;
    final dao = AppDatabase.instance?.meshcore;
    if (!msg.isReaction && dao != null && msg.id > 0) {
      unawaited(_safeUpdate(dao, msg));
    }
    _publishMessage(msg);
  }

  Future<void> _safeUpdate(dynamic dao, MeshCoreMessage msg) async {
    try {
      await dao.updateMessage(msg);
    } catch (e) {
      _logError('Unable to update message: $e');
    }
  }

  Future<void> _clearMessages(String? kind, String? peer) async {
    final radioKey = _radioKey;
    final dao = AppDatabase.instance?.meshcore;
    if (dao != null) {
      try {
        await dao.clear(radioKey: radioKey, kind: kind, peer: peer);
      } catch (e) {
        _logError('Unable to clear messages: $e');
        _result('clearMessages', false, e.toString());
        return;
      }
    }
    if (radioKey != _radioKey || _disposed) return;
    _historyEpoch++;
    bool matches(MeshCoreMessage m) =>
        m.radioKey == radioKey &&
        (kind == null || peer == null || (m.kind == kind && m.peer == peer));
    final removed = _messages.where(matches).toSet();
    _forgetGroupEchoes(removed);
    _messages.removeWhere(matches);
    _storing.removeWhere(matches);
    _directQueue.removeWhere(removed.contains);
    _activeDirect.removeWhere(removed.contains);
    _activeGroups.removeWhere(removed.contains);
    for (final message in removed) {
      _retries.remove(message.id)?.timer.cancel();
      _lateAckTimers.remove(message.id)?.cancel();
    }
    _ackTags.removeWhere((_, message) => removed.contains(message));
    _broker.dispatch(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreMessagesCleared',
      data: {'kind': kind, 'peer': peer, 'radioKey': radioKey},
      store: false,
    );
    _pumpDirectQueue();
    _result('clearMessages', true, null);
    unawaited(_publishUnread());
  }

  // ---------------------------------------------------------------------------
  // Contacts and channels
  // ---------------------------------------------------------------------------

  MeshCoreContact? _contactByPrefix(String prefix) {
    MeshCoreContact? match;
    for (final c in _contacts.values) {
      if (c.prefixHex == prefix) {
        // An ambiguous prefix must not be attributed to either contact.
        if (match != null) return null;
        match = c;
      }
    }
    return match;
  }

  MeshCoreContact? _contactForSend(String prefix) {
    final keys = {
      for (final c in _contacts.values)
        if (c.prefixHex == prefix) c.publicKeyHex,
      for (final key in _book.keys)
        if (meshCorePeerForKey(key) == prefix) key,
    };
    if (keys.length != 1) return null;
    if (_blockedBookKeys.contains(keys.single) &&
        !_onDevice.contains(keys.single)) {
      return null;
    }
    return _contacts[keys.single] ?? _bookContactByPrefix(prefix);
  }

  MeshCoreChannel? _channelByIndex(int? index) =>
      _channels.where((c) => c.index == index && !c.isEmpty).firstOrNull;

  /// An address-book user matching [prefix] that is not yet on the radio,
  /// as a contact record that can be added before sending.
  MeshCoreContact? _bookContactByPrefix(String prefix) {
    final matches = _book.keys.where((k) => meshCorePeerForKey(k) == prefix);
    if (matches.length != 1) return null;
    return MeshCoreContact(
      publicKey: hexToBytes(matches.first),
      type: MeshCoreAdvType.chat,
      name: _book[matches.first]!,
    );
  }

  MeshCoreChannel? _channelByKey(String key) =>
      _channels.where((c) => !c.isEmpty && c.key == key).firstOrNull;

  /// Adds address-book MeshCore users that are missing from the companion's
  /// contact table, so direct messages to them can be sent. Contacts already
  /// on the radio are left alone: their names come from the node's own adverts.
  Future<void> _syncAddressBook() async {
    final client = _client;
    if (client == null || _state != MeshCoreState.connected || _syncingBook) {
      return;
    }
    _syncingBook = true;
    var changed = false;
    try {
      for (final entry in _book.entries) {
        if (_client != client) return;
        final key = entry.key;
        if (_onDevice.contains(key) ||
            _blockedBookKeys.contains(key) ||
            key == _self?.publicKeyHex) {
          continue;
        }
        try {
          final contact = MeshCoreContact(
            publicKey: hexToBytes(key),
            type: MeshCoreAdvType.chat,
            name: entry.value,
          );
          await client.addOrUpdateContact(contact);
          final stored = await client.getContact(contact.publicKey) ?? contact;
          if (_client != client) return;
          if (_blockedBookKeys.contains(key)) continue;
          _contacts[key] = stored;
          _onDevice.add(key);
          changed = true;
        } on MeshCoreException catch (e) {
          _logError('Unable to add ${entry.value} to the radio: $e');
          if (e.errorCode == MeshCoreErr.tableFull) break;
        }
      }
    } finally {
      _syncingBook = false;
      if (changed && _client == client) _publishContacts();
    }
  }

  /// Reads MeshCore users (public key -> name) from the address book.
  void _loadAddressBook(Object? raw) {
    final book = <String, String>{};
    if (raw is List) {
      for (final item in raw) {
        if (item is! Map) continue;
        final type = item['StationType'] ?? item['stationType'];
        if (type != StationType.meshCore.index &&
            '$type'.toLowerCase() != StationType.meshCore.name.toLowerCase()) {
          continue;
        }
        final key = normalizePublicKeyHex(
          (item['Callsign'] ?? item['callsign'] ?? '').toString(),
        );
        if (key == null) continue;
        book[key] = (item['Name'] ?? item['name'] ?? '').toString().trim();
      }
    }
    _book = book;
  }

  Future<void> _addChannel(
    String name,
    String secretHex, {
    String? requestId,
    int? index,
  }) async {
    final op = index == null ? 'addChannel' : 'updateChannel';
    final client = _client;
    final secret = normalizeChannelSecretHex(secretHex);
    name = name.trim();
    if (client == null ||
        secret == null ||
        name.isEmpty ||
        utf8Length(name) > 31) {
      _result(
        op,
        false,
        'Not connected or invalid group',
        requestId: requestId,
      );
      return;
    }
    try {
      final channels = await client.getChannels();
      if (_client != client) return;
      _channels = channels;
      final key = channelKeyForSecret(hexToBytes(secret));
      if (index != null &&
          _channels.any(
            (c) => !c.isEmpty && c.key == key && c.index != index,
          )) {
        _result(
          op,
          false,
          'This channel already exists in another slot',
          requestId: requestId,
        );
        return;
      }
      if (index == null && _channelByKey(key) != null) {
        await _setChatHidden('${MeshCoreKind.group}:$key', false);
        if (_client != client) return;
        _publishChannels();
        _result(op, true, null, peer: key, requestId: requestId);
        return;
      }
      final free = _channels
          .where(
            (c) => index == null ? c.isEmpty : c.index == index && !c.isEmpty,
          )
          .firstOrNull;
      if (free == null) {
        _result(
          op,
          false,
          'No matching group slot on the radio',
          requestId: requestId,
        );
        return;
      }
      await client.setChannel(free.index, name, hexToBytes(secret));
      final readBack = await client.getChannel(free.index);
      if (_client != client) return;
      if (readBack == null || readBack.key != key || readBack.name != name) {
        throw const MeshCoreException('The radio did not store the group');
      }
      _channels = [
        for (final c in _channels) c.index == free.index ? readBack : c,
      ];
      _publishChannels();
      await _setChatHidden('${MeshCoreKind.group}:$key', false);
      if (_client != client) return;
      _result(op, true, null, peer: key, requestId: requestId);
    } catch (e) {
      if (_client != client) return;
      _result(op, false, e.toString(), requestId: requestId);
    }
  }

  Future<void> _setDefaultFloodScope(
    Map<dynamic, dynamic> map,
    String? requestId,
  ) async {
    final client = _client;
    final radio = _radioKey;
    final gen = _generation;
    try {
      if (client == null ||
          _state != MeshCoreState.connected ||
          !MeshCoreCapabilities(
            _device?.firmwareVersionCode ?? 0,
          ).defaultFloodScope) {
        throw const MeshCoreException(
          'Default flood scopes require firmware code 11+',
        );
      }
      final rawName = map['name']?.toString();
      final name = rawName == null || rawName.trim().isEmpty
          ? null
          : normalizeMeshCoreRegionName(rawName);
      await client.setDefaultFloodScope(name);
      final scope = await client.getDefaultFloodScope();
      if (_disposed || gen != _generation || radio != _radioKey) return;
      if (scope?.name != name ||
          (scope != null &&
              bytesToHex(scope.key) != bytesToHex(meshCoreRegionKey(name!)))) {
        throw const MeshCoreException(
          'The radio did not store the default flood scope',
        );
      }
      _defaultFloodScopeName = scope?.name;
      _publishState();
      _result('setDefaultFloodScope', true, null, requestId: requestId);
    } catch (e) {
      if (_disposed || gen != _generation || radio != _radioKey) return;
      _result(
        'setDefaultFloodScope',
        false,
        e.toString(),
        requestId: requestId,
      );
    }
  }

  Future<void> _setChannelFloodScope(
    Map<dynamic, dynamic> map,
    String? requestId,
  ) async {
    final client = _client;
    final radio = _radioKey;
    final gen = _generation;
    final index = map['index'];
    final mode = map['mode']?.toString();
    try {
      final capabilities = MeshCoreCapabilities(
        _device?.firmwareVersionCode ?? 0,
      );
      if (client == null ||
          _state != MeshCoreState.connected ||
          !capabilities.floodScopeOverride) {
        throw const MeshCoreException(
          'Per-message flood scopes require firmware code 8+',
        );
      }
      if (index is! int || index < 0 || index > 255) {
        throw const FormatException('Invalid channel index');
      }
      if (mode != 'default' && mode != 'region' && mode != 'unscoped') {
        throw const FormatException('Invalid channel flood scope');
      }
      if (mode == 'unscoped' && !capabilities.explicitUnscopedFlood) {
        throw const MeshCoreException(
          'Explicit unscoped sends require firmware code 12+',
        );
      }
      final channel = _channels
          .where((c) => c.index == index && !c.isEmpty)
          .firstOrNull;
      if (channel == null) {
        throw const MeshCoreException('Unknown channel');
      }
      final scope = <String, String>{'mode': mode!};
      if (mode == 'region') {
        scope['name'] = normalizeMeshCoreRegionName(
          map['name']?.toString() ?? '',
        );
      }
      final oldScope = _channelFloodScopes[channel.key];
      if (mode == 'default') {
        _channelFloodScopes.remove(channel.key);
      } else {
        _channelFloodScopes[channel.key] = scope;
      }
      final saved = await _saveSnapshot(radioKey: radio);
      if (_disposed || gen != _generation || radio != _radioKey) return;
      if (!saved) {
        if (oldScope == null) {
          _channelFloodScopes.remove(channel.key);
        } else {
          _channelFloodScopes[channel.key] = oldScope;
        }
        _cachedChannels = _channelSnapshot();
        throw StateError('Unable to persist channel flood scope');
      }
      _publishChannels();
      _result('setChannelFloodScope', true, null, requestId: requestId);
    } catch (e) {
      if (_disposed || gen != _generation || radio != _radioKey) return;
      _result(
        'setChannelFloodScope',
        false,
        e.toString(),
        requestId: requestId,
      );
    }
  }

  Future<void> _removeChannel(String key, {String? requestId}) async {
    final client = _client;
    final ch = _channelByKey(key);
    if (client == null || ch == null) {
      _result(
        'removeChannel',
        false,
        'Not connected or unknown group',
        requestId: requestId,
      );
      return;
    }
    try {
      await client.setChannel(ch.index, '', Uint8List(16));
      final channels = await client.getChannels();
      if (_client != client) return;
      if (channels.any((c) => c.index == ch.index && !c.isEmpty)) {
        throw const MeshCoreException('The radio did not remove the group');
      }
      _channels = channels;
      _publishChannels();
      await _setChatHidden('${MeshCoreKind.group}:$key', true);
      if (_client != client) return;
      _result('removeChannel', true, null, requestId: requestId);
    } catch (e) {
      if (_client != client) return;
      _result('removeChannel', false, e.toString(), requestId: requestId);
    }
  }

  // ---------------------------------------------------------------------------
  // Publishing
  // ---------------------------------------------------------------------------

  void _setState(String state, {String? error}) {
    _state = state;
    _error = error;
    _publishState();
  }

  void _publishState() {
    _broker.dispatch(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreState',
      data: {
        'state': _state,
        'error': _error,
        'deviceId': _deviceId,
        'deviceName': _deviceName,
        'transport': _transport,
        'radioKey': _radioKey,
        'defaultFloodScope': _defaultFloodScopeName,
      },
    );
    _publishHiddenConversations();
  }

  void _publishHiddenConversations() {
    _broker.dispatch(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreHiddenConversations',
      data: {
        'radioKey': _radioKey,
        'conversations': _hiddenConversations.toList(),
      },
    );
  }

  void _publishBlocks() {
    _broker.dispatch(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreBlockedStations',
      data: {'entries': _blocks.toJson(), 'error': _blockLoadError},
    );
  }

  Future<void> _setStationBlocked(Map map) async {
    final requestId = map['requestId']?.toString();
    try {
      if (_disposed) return;
      if (_blockLoadError != null) throw StateError(_blockLoadError!);
      if (map['radioKey'] != null && map['radioKey'] != _radioKey) {
        throw const MeshCoreException('The selected radio changed');
      }
      if (map['blocked'] is! bool) {
        throw const FormatException('Invalid blocking request');
      }
      final station = MeshCoreBlockedStation.fromJson({
        'kind': map['kind'],
        'id': map['id'],
        'name': map['name'] ?? map['id'],
      });
      final next = MeshCoreBlockList(
        List.unmodifiable([
          for (final entry in _blocks.entries)
            if (entry.kind != station.kind || entry.id != station.id) entry,
          if (map['blocked'] == true) station,
        ]),
      );
      await DataBroker.persistStringSetting(
        'MeshCoreBlockedStations',
        jsonEncode(next.toJson()),
      );
      if (_disposed) return;
      _blocks = next;
      _publishBlocks();
      _publishMessageList();
      await _publishUnread();
      _result('setStationBlocked', true, null, requestId: requestId);
    } catch (e) {
      _result('setStationBlocked', false, e.toString(), requestId: requestId);
    }
  }

  void _publishInfo() {
    final self = _self;
    final dev = _device;
    _broker.dispatch(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreInfo',
      data: self == null
          ? _cachedInfo
          : {
              'name': self.name,
              'publicKey': self.publicKeyHex,
              'lat': self.latitude,
              'lon': self.longitude,
              'freqMhz': self.radioFreqMhz,
              'bwKhz': self.radioBandwidthKhz,
              'sf': self.spreadingFactor,
              'cr': self.codingRate,
              'txPower': self.txPowerDbm,
              'maxTxPower': self.maxTxPowerDbm,
              'telemetryFlags': self.telemetryFlags,
              'advertLocationPolicy': self.advertLocationPolicy,
              'multiAcks': self.multiAcks,
              'pathHashMode': dev?.pathHashMode,
              'model': dev?.model,
              'version': dev?.version,
              'buildDate': dev?.buildDate,
              'maxContacts': dev?.maxContacts,
              'maxChannels': dev?.maxChannels,
              'batteryMv': _battery?.millivolts,
              'capabilities': MeshCoreCapabilities(
                dev?.firmwareVersionCode ?? 0,
              ).toJson(),
            },
    );
  }

  void _publishContacts() {
    final list = [
      for (final c in _contacts.values)
        {
          ...c.toJson(),
          'key': c.publicKeyHex,
          'prefix': c.prefixHex,
          'name': c.name,
          'type': c.type,
          'lat': c.latitude,
          'lon': c.longitude,
          'lastAdvert': c.lastAdvert,
          'lastMod': c.lastModified,
          'onDevice': _onDevice.contains(c.publicKeyHex),
          'pathHopCount': c.pathHopCount,
          'pathHashWidth': c.pathHashWidth,
          'pathBytes': c.pathBytes,
        },
    ];
    _broker.dispatch(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreContacts',
      data: list,
      allowEmpty: true,
    );
    if (_state == MeshCoreState.connected) unawaited(_saveSnapshot());
  }

  List<Map<String, dynamic>> _channelSnapshot() => [
    for (final c in _channels)
      if (!c.isEmpty)
        {
          'index': c.index,
          'name': c.name,
          'key': c.key,
          'kind': c.kind.name,
          'floodScopeMode': _channelFloodScopes[c.key]?['mode'] ?? 'default',
          'floodScopeName': _channelFloodScopes[c.key]?['name'],
        },
  ];

  void _publishChannels() {
    final list = _channelSnapshot();
    if (_client != null) _cachedChannels = list;
    _broker.dispatch(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreChannels',
      data: _client == null && list.isEmpty ? _cachedChannels : list,
      allowEmpty: true,
    );
    if (_state == MeshCoreState.connected) unawaited(_saveSnapshot());
  }

  void _publishScan(List<MeshCoreBleDevice> devices, {String? error}) {
    _broker.dispatch(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreScanResults',
      data: {
        'scanning': _scanning,
        'devices': [for (final d in devices) d.toJson()],
        'error': error,
      },
    );
  }

  void _publishMessage(MeshCoreMessage msg) {
    if (msg.isReaction ||
        msg.radioKey != _radioKey ||
        _disposed ||
        _blocks.blocks(msg)) {
      return;
    }
    _broker.dispatch(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreMessage',
      data: msg.toJson(),
      store: false,
    );
  }

  void _publishMessageList() {
    _broker.dispatch(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreMessageList',
      data: {
        'radioKey': _radioKey,
        'messages': [
          for (final m in _messages)
            if (!_blocks.blocks(m)) m.toJson(),
        ],
      },
      store: false,
    );
  }

  void _result(
    String op,
    bool ok,
    String? error, {
    String? peer,
    String? requestId,
    Map<String, dynamic>? details,
  }) {
    if (!ok && error != null) _logError('$op: $error');
    _broker.dispatch(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreResult',
      data: {
        'op': op,
        'ok': ok,
        'error': error,
        'peer': peer,
        'requestId': requestId,
        'radioKey': _radioKey,
      },
      store: false,
    );
    if (requestId != null) {
      _broker.dispatch(
        deviceId: meshCoreDeviceId,
        name: 'MeshCoreReply:$requestId',
        data: {
          'op': op,
          'ok': ok,
          'error': error,
          'peer': peer,
          'requestId': requestId,
          'radioKey': _radioKey,
          'data': ?details,
        },
        store: false,
      );
    }
  }

  void _log(String msg) => _broker.logInfo('[MeshCore] $msg');

  void _logError(String msg) => _broker.logError('[MeshCore] $msg');
}

/// Truncates [text] to at most [maxBytes] UTF-8 bytes on a character boundary,
/// matching exactly what the radio will transmit.
String utf8DecodeTruncated(String text, int maxBytes) =>
    utf8.decode(utf8Truncate(text, maxBytes));
