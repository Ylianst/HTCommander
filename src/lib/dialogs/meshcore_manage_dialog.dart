import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../l10n/app_localizations.dart';
import '../meshcore/meshcore_manager.dart';
import '../meshcore/meshcore_block_list.dart';
import '../meshcore/meshcore_message.dart';
import '../meshcore/meshcore_protocol.dart';
import '../services/data_broker_client.dart';
import 'dialog_utils.dart';
import 'meshcore_dialogs.dart';

Future<String?> showMeshCoreManageDialog(BuildContext context) =>
    showDialog<String>(context: context, builder: (_) => const _ManageDialog());

Future<Map<String, String>?> showMeshCoreChannelFloodScopeDialog(
  BuildContext context,
  Map channel, {
  required bool allowUnscoped,
}) => showDialog<Map<String, String>>(
  context: context,
  builder: (_) => _ChannelFloodScopeDialog(
    mode: channel['floodScopeMode']?.toString() ?? 'default',
    name: channel['floodScopeName']?.toString() ?? '',
    allowUnscoped: allowUnscoped,
  ),
);

Future<void> shareMeshCoreChannel(
  BuildContext context,
  Map details, {
  required bool showQr,
}) {
  final link = meshCoreChannelLink(
    details['name'] as String,
    details['secret'] as String,
  );
  if (!showQr) return Clipboard.setData(ClipboardData(text: link));
  return showMeshCoreLinkQr(
    context,
    link,
    warning: AppLocalizations.of(context).meshChannelQrWarning,
  );
}

/// Shows [link] (a `meshcore://` channel or contact link) as a QR code.
Future<void> showMeshCoreLinkQr(
  BuildContext context,
  String link, {
  String? warning,
}) {
  final l10n = AppLocalizations.of(context);
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.meshShowChannelQr),
      scrollable: true,
      content: SizedBox(
        width: 240,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 240,
              child: QrImageView(
                data: link,
                padding: const EdgeInsets.all(20),
                backgroundColor: Colors.white,
                semanticsLabel: l10n.meshShowChannelQr,
              ),
            ),
            if (warning != null) ...[const SizedBox(height: 12), Text(warning)],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonClose),
        ),
      ],
    ),
  );
}

class _ManageDialog extends StatefulWidget {
  const _ManageDialog();
  @override
  State<_ManageDialog> createState() => _ManageDialogState();
}

class _ManageDialogState extends State<_ManageDialog> {
  final _broker = DataBrokerClient();
  final _search = TextEditingController();
  String _radioKey = '';
  bool _connected = false;
  bool _scanning = false;
  bool _busy = false;
  int _firmwareVersionCode = 0;
  String? _defaultFloodScope;
  List<Map> _contacts = [];
  final Map<String, Map> _nearby = {};
  List<Map> _channels = [];
  MeshCoreBlockList _blocks = const MeshCoreBlockList();
  String? _error;

  @override
  void initState() {
    super.initState();
    _updateState(_broker.getValueDynamic(meshCoreDeviceId, 'MeshCoreState'));
    _updateInfo(_broker.getValueDynamic(meshCoreDeviceId, 'MeshCoreInfo'));
    _contacts = _maps(
      _broker.getValueDynamic(meshCoreDeviceId, 'MeshCoreContacts'),
    );
    _channels = _maps(
      _broker.getValueDynamic(meshCoreDeviceId, 'MeshCoreChannels'),
    );
    _updateBlocks(
      _broker.getValueDynamic(meshCoreDeviceId, 'MeshCoreBlockedStations'),
    );
    final discovery = _broker.getValueDynamic(
      meshCoreDeviceId,
      'MeshCoreDiscovery',
    );
    if (discovery is Map && discovery['radioKey'] == _radioKey) {
      _scanning = discovery['scanning'] == true;
      for (final node in _maps(discovery['nodes'])) {
        _nearby['${node['key']}'] = node;
      }
    }
    _search.addListener(() => setState(() {}));
    for (final name in [
      'MeshCoreState',
      'MeshCoreInfo',
      'MeshCoreContacts',
      'MeshCoreChannels',
      'MeshCoreDiscovery',
      'MeshCoreBlockedStations',
    ]) {
      _broker.subscribe(
        deviceId: meshCoreDeviceId,
        name: name,
        callback: (_, _, data) {
          if (!mounted) return;
          setState(() {
            switch (name) {
              case 'MeshCoreBlockedStations':
                _updateBlocks(data);
              case 'MeshCoreState':
                _updateState(data);
              case 'MeshCoreInfo':
                _updateInfo(data);
              case 'MeshCoreContacts':
                _contacts = _maps(data);
              case 'MeshCoreChannels':
                _channels = _maps(data);
              case 'MeshCoreDiscovery':
                if (data is Map && data['radioKey'] == _radioKey) {
                  _scanning = data['scanning'] == true;
                  _error = data['error']?.toString();
                  _nearby.clear();
                  for (final node in _maps(data['nodes'])) {
                    _nearby['${node['key']}'] = node;
                  }
                }
            }
          });
        },
      );
    }
  }

  List<Map> _maps(Object? data) =>
      data is List ? data.whereType<Map>().toList() : [];

  void _updateBlocks(Object? data) {
    if (data is! Map) return;
    _blocks = MeshCoreBlockList.fromJson(data['entries']);
    if (data['error'] != null) _error = data['error'].toString();
  }

  Future<void> _setBlocked(MeshCoreBlockedStation station, bool blocked) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await requestMeshCore(
      'setStationBlocked',
      'MeshCoreSetStationBlocked',
      {...station.toJson(), 'blocked': blocked},
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (result['ok'] != true) {
        _error = AppLocalizations.of(
          context,
        ).meshActionFailed('${result['error']}');
      }
    });
  }

  Widget _blockedList() {
    final l10n = AppLocalizations.of(context);
    final query = _search.text.toLowerCase();
    final stations =
        _blocks.entries
            .where(
              (station) =>
                  '${station.name} ${station.id}'.toLowerCase().contains(query),
            )
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));
    if (_blocks.entries.isEmpty) {
      return Center(child: Text(l10n.meshNoBlockedStations));
    }
    return ListView(
      children: [
        for (final station in stations)
          ListTile(
            leading: const Icon(Icons.block),
            title: Text(station.name),
            subtitle: Text(
              station.kind == MeshCoreKind.group
                  ? l10n.meshGroup
                  : '${l10n.meshUserShort} - ${station.id}',
            ),
            trailing: IconButton(
              tooltip: l10n.meshUnblockStation,
              onPressed: _busy ? null : () => _setBlocked(station, false),
              icon: const Icon(Icons.undo),
            ),
          ),
      ],
    );
  }

  void _updateState(Object? data) {
    if (data is! Map) return;
    final key = data['radioKey']?.toString() ?? '';
    if (key != _radioKey) {
      _contacts = [];
      _channels = [];
      _defaultFloodScope = null;
      _firmwareVersionCode = 0;
      _radioKey = key;
      _scanning = false;
      _nearby.clear();
    }
    _connected = data['state'] == MeshCoreState.connected;
    _defaultFloodScope = data['defaultFloodScope']?.toString();
  }

  void _updateInfo(Object? data) {
    if (data is! Map) return;
    final capabilities = data['capabilities'];
    if (capabilities is Map) {
      _firmwareVersionCode =
          (capabilities['firmwareVersionCode'] as num?)?.toInt() ?? 0;
    }
  }

  @override
  void dispose() {
    _broker.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<Map?> _action(
    String op,
    String name,
    Map<String, dynamic> data,
  ) async {
    final radio = _radioKey;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await requestMeshCore(op, name, {
      ...data,
      'radioKey': radio,
    });
    if (!mounted) return null;
    setState(() {
      _busy = false;
      if (result['ok'] != true) {
        _error = AppLocalizations.of(
          context,
        ).meshActionFailed('${result['error']}');
      }
    });
    return radio == _radioKey && result['ok'] == true ? result : null;
  }

  Future<String?> _text(String title, {String initial = '', String? label}) =>
      showDialog<String>(
        context: context,
        builder: (_) =>
            _TextPrompt(title: title, initial: initial, label: label),
      );

  Future<void> _edit(Map? contact) async {
    final radio = _radioKey;
    final l10n = AppLocalizations.of(context);
    final key =
        contact?['key']?.toString() ??
        await _text(l10n.meshPublicKey, label: l10n.meshPublicKeyHint);
    if (!mounted || key == null || radio != _radioKey) return;
    final name = await _text(
      l10n.meshName,
      initial: contact?['name']?.toString() ?? '',
    );
    if (!mounted || name == null || radio != _radioKey) return;
    await _action('saveContact', 'MeshCoreSaveContact', {
      'key': key,
      'name': name,
      'type': contact?['type'] ?? MeshCoreAdvType.chat,
    });
  }

  Future<void> _import() async {
    final radio = _radioKey;
    final link = await _text(AppLocalizations.of(context).meshImportLink);
    if (!mounted || link == null || radio != _radioKey) return;
    if (link.trim().startsWith('meshcore://channel/')) {
      try {
        await showMeshCoreImportGroupDialog(context, link);
      } on FormatException catch (e) {
        if (mounted) setState(() => _error = e.message);
      }
    } else {
      await _action('importContact', 'MeshCoreImportContact', {'link': link});
    }
  }

  Future<void> _contactAction(String action, Map contact) async {
    final l10n = AppLocalizations.of(context);
    final radio = _radioKey;
    switch (action) {
      case 'block':
      case 'unblock':
        await _setBlocked(
          MeshCoreBlockedStation.fromJson({
            'kind': MeshCoreKind.user,
            'id': contact['prefix'],
            'name': contact['name'],
          }),
          action == 'block',
        );
      case 'message':
        Navigator.pop(context, 'user:${contact['prefix']}');
      case 'copy':
        await Clipboard.setData(
          ClipboardData(text: MeshCoreContact.fromJson(contact).link),
        );
      case 'qr':
        await showMeshCoreLinkQr(
          context,
          MeshCoreContact.fromJson(contact).link,
        );
      case 'edit':
        await _edit(contact);
      case 'save':
        await _action('saveContact', 'MeshCoreSaveContact', {
          'key': contact['key'],
        });
      case 'broadcast':
        await _action('shareContact', 'MeshCoreShareContact', {
          'key': contact['key'],
        });
      case 'remove':
        final confirmed = await DialogHelper.showConfirmDialog(
          context,
          title: l10n.commonRemove,
          message: l10n.meshRemoveRadioContactPrompt,
          okText: l10n.commonRemove,
        );
        if (!mounted || !confirmed || radio != _radioKey) return;
        await _action('removeContact', 'MeshCoreRemoveContact', {
          'key': contact['key'],
        });
    }
  }

  Widget _contactList(bool saved) {
    final l10n = AppLocalizations.of(context);
    final query = _search.text.toLowerCase();
    final contacts =
        _contacts
            .where(
              (c) =>
                  (c['onDevice'] == true) == saved &&
                  '${c['name']} ${c['key']}'.toLowerCase().contains(query),
            )
            .toList()
          ..sort((a, b) => '${a['name']}'.compareTo('${b['name']}'));
    return ListView.builder(
      itemCount: contacts.length,
      itemBuilder: (_, i) {
        final c = contacts[i];
        final type = switch (c['type']) {
          2 => l10n.meshTypeRepeater,
          3 => l10n.meshTypeRoom,
          4 => l10n.meshTypeSensor,
          _ => l10n.meshTypeCompanion,
        };
        return ListTile(
          title: Text('${c['name']}'),
          subtitle: Text(
            '$type - ${c['prefix']}'
            '${_nearby[c['key']] == null ? '' : ' - SNR ${_nearby[c['key']]!['snr']} dB, RSSI ${_nearby[c['key']]!['rssi']} dBm'}',
          ),
          trailing: PopupMenuButton<String>(
            onSelected: (value) => _contactAction(value, c),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _blocks.contains(MeshCoreKind.user, '${c['prefix']}')
                    ? 'unblock'
                    : 'block',
                enabled:
                    !_busy &&
                    MeshCoreBlockedStation.isValidIdentity(
                      MeshCoreKind.user,
                      '${c['prefix']}',
                    ),
                child: Text(
                  _blocks.contains(MeshCoreKind.user, '${c['prefix']}')
                      ? l10n.meshUnblockStation
                      : l10n.meshBlockStation,
                ),
              ),
              if (saved && c['type'] == MeshCoreAdvType.chat)
                PopupMenuItem(
                  value: 'message',
                  child: Text(l10n.meshTypeMessage),
                ),
              PopupMenuItem(value: 'copy', child: Text(l10n.meshCopyLink)),
              PopupMenuItem(value: 'qr', child: Text(l10n.meshShowChannelQr)),
              PopupMenuItem(
                value: 'edit',
                enabled: _connected && !_busy,
                child: Text(l10n.commonEdit),
              ),
              if (!saved)
                PopupMenuItem(
                  value: 'save',
                  enabled: _connected && !_busy,
                  child: Text(l10n.meshSaveToRadio),
                ),
              if (saved)
                PopupMenuItem(
                  value: 'broadcast',
                  enabled: _connected && !_busy,
                  child: Text(l10n.meshBroadcastContact),
                ),
              if (saved)
                PopupMenuItem(
                  value: 'remove',
                  enabled: _connected && !_busy,
                  child: Text(l10n.commonRemove),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _channelAction(String action, Map channel) async {
    final radio = _radioKey;
    if (action == 'message') {
      Navigator.pop(context, 'group:${channel['key']}');
    } else if (action == 'scope') {
      final result = await showMeshCoreChannelFloodScopeDialog(
        context,
        channel,
        allowUnscoped: _firmwareVersionCode >= 12,
      );
      if (!mounted || result == null || radio != _radioKey) return;
      await _action('setChannelFloodScope', 'MeshCoreSetChannelFloodScope', {
        'index': channel['index'],
        ...result,
      });
    } else if (action == 'edit') {
      await showMeshCoreEditGroupDialog(
        context,
        channel['index'] as int,
        radio,
      );
    } else if (action == 'copy' || action == 'qr') {
      final result = await _action('channelDetails', 'MeshCoreChannelDetails', {
        'index': channel['index'],
      });
      if (!mounted || result == null) return;
      await shareMeshCoreChannel(
        context,
        result['data'] as Map,
        showQr: action == 'qr',
      );
    } else {
      final l10n = AppLocalizations.of(context);
      final confirmed = await DialogHelper.showConfirmDialog(
        context,
        title: l10n.meshRemoveGroup,
        message: l10n.meshRemoveGroupPrompt('${channel['name']}'),
        okText: l10n.commonRemove,
      );
      if (!mounted || !confirmed || radio != _radioKey) return;
      await _action('removeChannel', 'MeshCoreRemoveChannel', {
        'peer': channel['key'],
      });
    }
  }

  Future<void> _editDefaultFloodScope() async {
    final l10n = AppLocalizations.of(context);
    final radio = _radioKey;
    final name = await _text(
      l10n.meshDefaultFloodScope,
      initial: _defaultFloodScope ?? '',
      label: l10n.meshRegionNameHint,
    );
    if (!mounted || name == null || radio != _radioKey) return;
    await _action('setDefaultFloodScope', 'MeshCoreSetDefaultFloodScope', {
      'name': name.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 4,
      child: AlertDialog(
        title: Text(l10n.meshManage),
        content: SizedBox(
          width: 640,
          height: 440,
          child: Column(
            children: [
              if (!_connected) Text(l10n.meshNotConnected),
              if (_firmwareVersionCode >= 11)
                ListTile(
                  dense: true,
                  leading: Tooltip(
                    message: l10n.meshDefaultFloodScopeHelp,
                    child: const Icon(Icons.info_outline),
                  ),
                  title: Text(l10n.meshDefaultFloodScope),
                  subtitle: Text(_defaultFloodScope ?? l10n.meshScopeUnscoped),
                  trailing: IconButton(
                    tooltip: l10n.commonEdit,
                    onPressed: _connected && !_busy
                        ? _editDefaultFloodScope
                        : null,
                    icon: const Icon(Icons.edit),
                  ),
                ),
              TextField(
                controller: _search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l10n.meshName,
                ),
              ),
              TabBar(
                isScrollable: true,
                tabs: [
                  Tab(text: l10n.meshSavedContacts),
                  Tab(text: l10n.meshDiscovery),
                  Tab(text: l10n.meshGroup),
                  Tab(text: l10n.meshBlocked),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _contactList(true),
                    _contactList(false),
                    ListView(
                      children: [
                        for (final c in _channels)
                          ListTile(
                            title: Text('${c['name']}'),
                            subtitle: Text(
                              switch (c['kind']) {
                                    'public' => l10n.meshGroupPublic,
                                    'hashtag' => l10n.meshGroupHashtag,
                                    _ => l10n.meshGroupPrivate,
                                  } +
                                  (c['floodScopeMode'] == 'region'
                                      ? ' · ${c['floodScopeName']}'
                                      : c['floodScopeMode'] == 'unscoped'
                                      ? ' · ${l10n.meshScopeUnscoped}'
                                      : ''),
                            ),
                            trailing: PopupMenuButton<String>(
                              onSelected: (value) => _channelAction(value, c),
                              itemBuilder: (_) => [
                                PopupMenuItem(
                                  value: 'message',
                                  child: Text(l10n.meshTypeMessage),
                                ),
                                if (_firmwareVersionCode >= 8)
                                  PopupMenuItem(
                                    value: 'scope',
                                    enabled: _connected && !_busy,
                                    child: Text(l10n.meshRegionScope),
                                  ),
                                PopupMenuItem(
                                  value: 'copy',
                                  enabled: _connected && !_busy,
                                  child: Text(l10n.meshCopyLink),
                                ),
                                PopupMenuItem(
                                  value: 'qr',
                                  enabled: _connected && !_busy,
                                  child: Text(l10n.meshShowChannelQr),
                                ),
                                PopupMenuItem(
                                  value: 'edit',
                                  enabled: _connected && !_busy,
                                  child: Text(l10n.commonEdit),
                                ),
                                PopupMenuItem(
                                  value: 'remove',
                                  enabled: _connected && !_busy,
                                  child: Text(l10n.commonRemove),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    _blockedList(),
                  ],
                ),
              ),
              if (_busy || _scanning) const LinearProgressIndicator(),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _connected && !_busy ? () => _edit(null) : null,
            child: Text(l10n.commonAdd),
          ),
          TextButton(
            onPressed: _connected && !_busy ? _import : null,
            child: Text(l10n.meshImportLink),
          ),
          TextButton(
            onPressed: _connected && !_busy && !_scanning
                ? () => _action('discover', 'MeshCoreDiscover', {})
                : null,
            child: Text(l10n.meshScanNearby),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.commonClose),
          ),
        ],
      ),
    );
  }
}

class _TextPrompt extends StatefulWidget {
  const _TextPrompt({required this.title, required this.initial, this.label});
  final String title;
  final String initial;
  final String? label;
  @override
  State<_TextPrompt> createState() => _TextPromptState();
}

class _TextPromptState extends State<_TextPrompt> {
  late final _controller = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(labelText: widget.label),
        onSubmitted: (value) => Navigator.pop(context, value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(l10n.commonOk),
        ),
      ],
    );
  }
}

class _ChannelFloodScopeDialog extends StatefulWidget {
  const _ChannelFloodScopeDialog({
    required this.mode,
    required this.name,
    required this.allowUnscoped,
  });

  final String mode;
  final String name;
  final bool allowUnscoped;

  @override
  State<_ChannelFloodScopeDialog> createState() =>
      _ChannelFloodScopeDialogState();
}

class _ChannelFloodScopeDialogState extends State<_ChannelFloodScopeDialog> {
  late final _name = TextEditingController(text: widget.name);
  late String _mode =
      widget.mode == 'region' ||
          (widget.mode == 'unscoped' && widget.allowUnscoped)
      ? widget.mode
      : 'default';
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final l10n = AppLocalizations.of(context);
    if (_mode == 'region' && _name.text.trim().isEmpty) {
      setState(() => _error = l10n.meshScopeNameRequired);
      return;
    }
    Navigator.pop(context, {'mode': _mode, 'name': _name.text.trim()});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.meshRegionScope),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _mode,
              decoration: InputDecoration(labelText: l10n.meshGroupType),
              items: [
                DropdownMenuItem(
                  value: 'default',
                  child: Text(l10n.meshScopeDefault),
                ),
                DropdownMenuItem(
                  value: 'region',
                  child: Text(l10n.meshScopeRegion),
                ),
                if (widget.allowUnscoped)
                  DropdownMenuItem(
                    value: 'unscoped',
                    child: Text(l10n.meshScopeUnscoped),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _mode = value;
                    _error = null;
                  });
                }
              },
            ),
            if (_mode == 'region') ...[
              const SizedBox(height: 12),
              TextField(
                controller: _name,
                autofocus: true,
                decoration: InputDecoration(labelText: l10n.meshRegionNameHint),
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 8),
              Text(l10n.meshRegionScopeHelp),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.commonOk)),
      ],
    );
  }
}
