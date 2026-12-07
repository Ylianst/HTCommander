import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/data_broker_client.dart';
import '../services/data_broker.dart';
import '../meshcore/meshcore_manager.dart';
import 'dialog_utils.dart';
import 'meshcore_dialogs.dart';

Future<void> showMeshCoreToolsDialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const _RadioToolsDialog(),
);

Future<void> showMeshCoreRoutingDialog(BuildContext context, String key) =>
    showDialog<void>(
      context: context,
      builder: (_) => _RoutingDialog(contactKey: key),
    );

class _RadioToolsDialog extends StatefulWidget {
  const _RadioToolsDialog();
  @override
  State<_RadioToolsDialog> createState() => _RadioToolsDialogState();
}

class _RadioToolsDialogState extends State<_RadioToolsDialog> {
  final _broker = DataBrokerClient();
  final _fields = <String, TextEditingController>{};
  final _form = GlobalKey<FormState>();
  late String _radioKey;
  Map _info = {};
  Map _stats = {};
  List _readings = [];
  List _packets = [];
  bool _connected = false;
  bool _busy = false;
  bool _capturing = false;
  bool _ready = false;
  String? _error;
  int _telemetry = 0;
  int _locationPolicy = 0;
  int _hashMode = 0;
  int? _autoAdd;
  bool? _gps;

  @override
  void initState() {
    super.initState();
    final state =
        _broker.getValueDynamic(meshCoreDeviceId, 'MeshCoreState') as Map? ??
        {};
    _radioKey = '${state['radioKey'] ?? ''}';
    _connected = state['state'] == MeshCoreState.connected;
    _loadInfo(
      _broker.getValueDynamic(meshCoreDeviceId, 'MeshCoreInfo') as Map? ?? {},
    );
    _applyPackets(_broker.getValueDynamic(meshCoreDeviceId, 'MeshCorePackets'));
    _broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreState',
      callback: (_, _, data) {
        if (!mounted || data is! Map) return;
        setState(() {
          _connected =
              data['radioKey'] == _radioKey &&
              data['state'] == MeshCoreState.connected;
          if (data['radioKey'] != _radioKey) {
            _ready = false;
            _stats = {};
            _readings = [];
            _packets = [];
            _capturing = false;
            _error = AppLocalizations.of(context).meshWrongRadio;
          }
        });
      },
    );
    _broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCorePackets',
      callback: (_, _, data) {
        if (mounted) setState(() => _applyPackets(data));
      },
    );
    if (_connected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refresh();
      });
    }
  }

  void _applyPackets(Object? data) {
    if (data is! Map || data['radioKey'] != _radioKey) return;
    _capturing = data['capturing'] == true;
    _packets = data['packets'] as List;
  }

  void _loadInfo(Map info) {
    _info = info;
    for (final key in [
      'name',
      'freqMhz',
      'bwKhz',
      'sf',
      'cr',
      'txPower',
      'lat',
      'lon',
    ]) {
      final controller = _fields.putIfAbsent(key, TextEditingController.new);
      controller.text =
          '${info[key] ?? (key == 'lat' || key == 'lon' ? 0 : '')}';
    }
    _telemetry = (info['telemetryFlags'] as int?) ?? 0;
    _locationPolicy = (info['advertLocationPolicy'] as int?) ?? 0;
    _hashMode = (info['pathHashMode'] as int?) ?? 0;
  }

  Future<Map?> _request(
    String op,
    String name, [
    Map<String, dynamic> data = const {},
  ]) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await requestMeshCore(op, name, {
      ...data,
      'radioKey': _radioKey,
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
    return result['ok'] == true ? result['data'] as Map? ?? {} : null;
  }

  Future<void> _refresh() async {
    final data = await _request('radioTools', 'MeshCoreRadioTools');
    if (data == null || !mounted || !_connected) return;
    setState(() {
      _loadInfo(data['info'] as Map);
      _autoAdd = data['autoAddFlags'] as int?;
      _gps = data['gps'] as bool?;
      _stats = {
        ...?data['core'] as Map?,
        ...?data['radio'] as Map?,
        ...?data['packets'] as Map?,
        'storageUsedKb': data['storageUsedKb'],
        'storageTotalKb': data['storageTotalKb'],
      };
      _ready = true;
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    if (!await DialogHelper.showConfirmDialog(
          context,
          title: l10n.meshRadioTools,
          message: l10n.meshRadioChangeWarning,
          okText: l10n.xaraSettingsSave,
        ) ||
        !mounted) {
      return;
    }
    final settings = <String, dynamic>{'name': _fields['name']!.text.trim()};
    for (final key in ['freqMhz', 'bwKhz', 'lat', 'lon']) {
      settings[key] = double.parse(_fields[key]!.text);
    }
    for (final key in ['sf', 'cr', 'txPower']) {
      settings[key] = int.parse(_fields[key]!.text);
    }
    settings.addAll({
      'telemetryFlags': _telemetry,
      'advertLocationPolicy': _locationPolicy,
      if ((_info['capabilities'] as Map?)?['pathHashMode'] == true)
        'pathHashMode': _hashMode,
      if (_autoAdd != null) 'autoAddFlags': _autoAdd,
      if (_gps != null) 'gps': _gps,
    });
    if (await _request('updateRadio', 'MeshCoreUpdateRadio', settings) !=
            null &&
        mounted) {
      await _refresh();
    }
  }

  Widget _field(String key, String label, {bool integer = false}) =>
      TextFormField(
        controller: _fields[key],
        enabled:
            _connected &&
            !_busy &&
            ((key != 'lat' && key != 'lon') || _gps != true),
        decoration: InputDecoration(labelText: label),
        keyboardType: key == 'name'
            ? TextInputType.text
            : const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
        validator: (text) {
          if (key == 'name') {
            return text == null || text.trim().isEmpty
                ? AppLocalizations.of(context).meshInvalidValue
                : null;
          }
          final value = integer
              ? int.tryParse(text ?? '')
              : double.tryParse(text ?? '');
          return value == null || !value.isFinite
              ? AppLocalizations.of(context).meshInvalidName
              : null;
        },
      );

  Widget _permission(String label, int shift) {
    final l10n = AppLocalizations.of(context);
    return DropdownButtonFormField<int>(
      key: ValueKey('privacy-$shift-$_telemetry'),
      initialValue: (_telemetry >> shift) & 3,
      decoration: InputDecoration(labelText: label),
      items: [
        DropdownMenuItem(value: 0, child: Text(l10n.meshAllowNone)),
        DropdownMenuItem(value: 1, child: Text(l10n.meshAllowContacts)),
        DropdownMenuItem(value: 2, child: Text(l10n.meshAllowAll)),
      ],
      onChanged: _connected && !_busy
          ? (value) => setState(() {
              _telemetry = (_telemetry & ~(3 << shift)) | (value! << shift);
            })
          : null,
    );
  }

  @override
  void dispose() {
    _broker.dispose();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => DataBroker.dispatch(
        deviceId: meshCoreDeviceId,
        name: 'MeshCorePacketCapture',
        data: {'radioKey': _radioKey, 'enabled': false},
        store: false,
      ),
    );
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final active = _connected && !_busy;
    return DefaultTabController(
      length: 3,
      child: AlertDialog(
        title: Text(l10n.meshRadioTools),
        content: SizedBox(
          width: 650,
          height: 470,
          child: Column(
            children: [
              if (!_connected) Text(l10n.meshNotConnected),
              TabBar(
                isScrollable: false,
                tabs: [
                  Tab(text: l10n.riSettingsLabel),
                  Tab(text: l10n.meshStats),
                  Tab(text: l10n.meshPackets),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    Form(
                      key: _form,
                      child: ListView(
                        children: [
                          _field('name', l10n.meshName),
                          _field('freqMhz', l10n.vfoDialogFrequency),
                          _field('bwKhz', '${l10n.chBandwidth} (kHz)'),
                          _field('sf', 'SF', integer: true),
                          _field('cr', 'CR', integer: true),
                          _field('txPower', 'TX (dBm)', integer: true),
                          _field('lat', l10n.settingsLocationLatitude),
                          _field('lon', l10n.settingsLocationLongitude),
                          if (_gps != null)
                            CheckboxListTile(
                              title: const Text('GPS'),
                              value: _gps,
                              onChanged: active
                                  ? (v) => setState(() => _gps = v)
                                  : null,
                            ),
                          if ((_info['capabilities']
                                  as Map?)?['pathHashMode'] ==
                              true)
                            DropdownButtonFormField<int>(
                              key: ValueKey('hash-$_hashMode'),
                              initialValue: _hashMode,
                              decoration: InputDecoration(
                                labelText: l10n.meshHashWidth,
                              ),
                              items: [
                                for (var i = 0; i < 3; i++)
                                  DropdownMenuItem(
                                    value: i,
                                    child: Text('${i + 1}'),
                                  ),
                              ],
                              onChanged: active
                                  ? (v) => setState(() => _hashMode = v!)
                                  : null,
                            ),
                          _permission(
                            '${l10n.meshTelemetry}: ${l10n.meshBase}',
                            0,
                          ),
                          _permission(
                            '${l10n.meshTelemetry}: ${l10n.settingsLocation}',
                            2,
                          ),
                          _permission(
                            '${l10n.meshTelemetry}: ${l10n.meshEnvironment}',
                            4,
                          ),
                          CheckboxListTile(
                            title: Text(l10n.meshLocationAdvert),
                            value: _locationPolicy == 1,
                            onChanged: active
                                ? (v) => setState(
                                    () => _locationPolicy = v! ? 1 : 0,
                                  )
                                : null,
                          ),
                          if (_autoAdd != null) ...[
                            Text(l10n.meshAutoAdd),
                            for (final item in [
                              (0, l10n.meshOverwrite),
                              (1, l10n.meshUserShort),
                              (2, l10n.meshTypeRepeater),
                              (3, l10n.meshTypeRoom),
                              (4, l10n.meshTypeSensor),
                            ])
                              CheckboxListTile(
                                title: Text(item.$2),
                                value: _autoAdd! & (1 << item.$1) != 0,
                                onChanged: active
                                    ? (v) => setState(() {
                                        _autoAdd = v!
                                            ? _autoAdd! | (1 << item.$1)
                                            : _autoAdd! & ~(1 << item.$1);
                                      })
                                    : null,
                              ),
                          ],
                          FilledButton(
                            onPressed: active && _ready ? _save : null,
                            child: Text(l10n.xaraSettingsSave),
                          ),
                        ],
                      ),
                    ),
                    ListView(
                      children: [
                        for (final item in [
                          ('batteryMv', '${l10n.meshBattery} (mV)'),
                          ('uptimeSeconds', l10n.meshUptime),
                          ('noiseDbm', l10n.meshNoiseFloor),
                          ('rssiDbm', 'RSSI (dBm)'),
                          ('snrDb', 'SNR (dB)'),
                          ('txAirSeconds', l10n.meshTxAirtime),
                          ('rxAirSeconds', l10n.meshRxAirtime),
                          ('packetsTx', '${l10n.meshPackets} TX'),
                          ('packetsRx', '${l10n.meshPackets} RX'),
                          ('rxErrors', 'RX ERR'),
                        ])
                          ListTile(
                            title: Text(item.$2),
                            trailing: Text('${_stats[item.$1] ?? '-'}'),
                          ),
                        ListTile(
                          title: Text('${l10n.meshStorage} (kB)'),
                          trailing: Text(
                            '${_stats['storageUsedKb'] ?? '-'} / ${_stats['storageTotalKb'] ?? '-'}',
                          ),
                        ),
                        TextButton(
                          onPressed: active
                              ? () async {
                                  final data = await _request(
                                    'telemetry',
                                    'MeshCoreTelemetry',
                                  );
                                  if (data != null && mounted) {
                                    setState(
                                      () =>
                                          _readings = data['readings'] as List,
                                    );
                                  }
                                }
                              : null,
                          child: Text(l10n.meshTelemetry),
                        ),
                        for (final item in _readings)
                          ListTile(
                            title: Text(
                              'CH ${item['channel']} / ${item['type']}',
                            ),
                            subtitle: Text('${item['value']} ${item['unit']}'),
                          ),
                      ],
                    ),
                    ListView(
                      children: [
                        Text(l10n.meshPacketCaptureHelp),
                        SwitchListTile(
                          title: Text(l10n.meshPacketCapture),
                          value: _capturing,
                          onChanged: active
                              ? (v) => _request(
                                  'packetCapture',
                                  'MeshCorePacketCapture',
                                  {'enabled': v},
                                )
                              : null,
                        ),
                        TextButton(
                          onPressed: !_busy && _packets.isNotEmpty
                              ? () => _request(
                                  'packetCapture',
                                  'MeshCorePacketCapture',
                                  {'enabled': _capturing, 'clear': true},
                                )
                              : null,
                          child: Text(l10n.tabClear),
                        ),
                        for (final packet in _packets.reversed)
                          ExpansionTile(
                            title: Text(
                              packet['error'] != null
                                  ? '${packet['error']}'
                                  : 'RSSI ${packet['rssiDbm']} / SNR ${packet['snrDb']}',
                            ),
                            subtitle: Text(
                              '${packet['hops'] ?? '-'} / ${packet['path'] ?? ''}',
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(8),
                                child: SelectableText(
                                  packet.entries
                                      .map((e) => '${e.key}: ${e.value}')
                                      .join('\n'),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (_busy) const LinearProgressIndicator(),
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
            onPressed: active ? _refresh : null,
            child: Text(l10n.meshRefresh),
          ),
          TextButton(
            onPressed: active
                ? () => _request('syncClock', 'MeshCoreSyncClock')
                : null,
            child: Text(l10n.meshSyncClock),
          ),
          TextButton(
            onPressed: active
                ? () async {
                    if (await DialogHelper.showConfirmDialog(
                          context,
                          title: l10n.meshRadioReboot,
                          message: l10n.meshRadioChangeWarning,
                        ) &&
                        mounted) {
                      await _request('reboot', 'MeshCoreReboot');
                    }
                  }
                : null,
            child: Text(l10n.meshRadioReboot),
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

class _RoutingDialog extends StatefulWidget {
  final String contactKey;
  const _RoutingDialog({required this.contactKey});
  @override
  State<_RoutingDialog> createState() => _RoutingDialogState();
}

class _RoutingDialogState extends State<_RoutingDialog> {
  final _broker = DataBrokerClient();
  final _path = TextEditingController();
  late final String _radioKey;
  String _mode = 'auto';
  int _width = 1;
  List _history = [];
  bool _connected = false;
  bool _busy = false;
  bool _ready = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final state =
        _broker.getValueDynamic(meshCoreDeviceId, 'MeshCoreState') as Map? ??
        {};
    _radioKey = '${state['radioKey'] ?? ''}';
    _connected = state['state'] == MeshCoreState.connected;
    _broker.subscribe(
      deviceId: meshCoreDeviceId,
      name: 'MeshCoreState',
      callback: (_, _, data) {
        if (mounted && data is Map) {
          setState(() {
            _connected =
                data['radioKey'] == _radioKey &&
                data['state'] == MeshCoreState.connected;
            if (data['radioKey'] != _radioKey) {
              _ready = false;
              _history = [];
            }
          });
        }
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _request(false);
    });
  }

  Future<void> _request(bool save) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await requestMeshCore('routing', 'MeshCoreRouting', {
      'radioKey': _radioKey,
      'key': widget.contactKey,
      if (save) ...{
        'mode': _mode,
        'width': _width,
        'path': _mode == 'manual' ? _path.text : '',
      },
    });
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (result['ok'] != true) {
        _error = '${result['error']}';
      } else if (!save) {
        final data = result['data'] as Map;
        _mode = data['route']['mode'] as String;
        _width = data['route']['width'] as int;
        _path.text = data['route']['path'] as String;
        _history = data['history'] as List;
        _ready = true;
      }
    });
    if (save && result['ok'] == true) Navigator.pop(context);
  }

  @override
  void dispose() {
    _broker.dispose();
    _path.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.meshRouting),
      content: SizedBox(
        width: 500,
        height: 380,
        child: ListView(
          children: [
            Text(l10n.meshPathToolsHelp),
            DropdownButtonFormField<String>(
              key: ValueKey(_mode),
              initialValue: _mode,
              items: [
                for (final item in [
                  ('auto', l10n.meshAutoRoute),
                  ('flood', l10n.meshFloodRoute),
                  ('direct', l10n.meshDirectRoute),
                  ('manual', l10n.meshManualRoute),
                ])
                  DropdownMenuItem(value: item.$1, child: Text(item.$2)),
              ],
              onChanged: _connected && !_busy
                  ? (v) => setState(() => _mode = v!)
                  : null,
            ),
            if (_mode == 'manual') ...[
              DropdownButtonFormField<int>(
                key: ValueKey(_width),
                initialValue: _width,
                decoration: InputDecoration(labelText: l10n.meshHashWidth),
                items: [
                  for (var i = 1; i <= 3; i++)
                    DropdownMenuItem(value: i, child: Text('$i')),
                ],
                onChanged: _connected && !_busy
                    ? (v) => setState(() => _width = v!)
                    : null,
              ),
              TextField(
                controller: _path,
                enabled: _connected && !_busy,
                decoration: InputDecoration(labelText: l10n.meshPathHex),
              ),
            ],
            Text(l10n.meshRouteHistory),
            for (final path in _history.reversed)
              ListTile(
                title: Text('${path['mode']}: ${path['path']}'),
                subtitle: Text(
                  '${DateTime.fromMillisecondsSinceEpoch(path['time'] as int)} / ${path['width']}',
                ),
              ),
            if (_busy) const LinearProgressIndicator(),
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
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonClose),
        ),
        FilledButton(
          onPressed: _connected && !_busy && _ready
              ? () => _request(true)
              : null,
          child: Text(l10n.xaraSettingsSave),
        ),
      ],
    );
  }
}
