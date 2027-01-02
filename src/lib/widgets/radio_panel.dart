import 'dart:convert';
import 'dart:math' as math;

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';
import '../services/bluetooth_service.dart';
import '../services/data_broker_client.dart';
import '../services/host_bridge.dart';
import '../models/radio_models.dart';
import '../radio/radio_models.dart' as radio;
import '../dialogs/radio_channel_dialog.dart';
import '../dialogs/gps_details_dialog.dart';
import '../dialogs/fm_radio_dialog.dart';
import '../dialogs/vfo_frequency_dialog.dart';
import '../dialogs/digipeater_dialog.dart';
import '../dialogs/echolink_channel_dialog.dart';
import '../dialogs/allstar_node_dialog.dart' show showAllStarNodeDialog;
import '../dialogs/reorder_channels_dialog.dart';
import '../utils/channel_colors.dart';
import '../utils/channel_share.dart';
import '../utils/web_channel_import/web_channel_import.dart';
import '../echolink/echolink_client.dart' show echoLinkDeviceId;
import '../echolink/echolink_station.dart';
import '../allstar/allstar_client.dart' show allStarDeviceId;
import '../allstar/allstar_node.dart';
import '../sdr/sdr_fm_channel.dart';
import '../sdr/sdr_radio_controller.dart';
import '../satellite/satellite_models.dart' show SatelliteTrackParams;
import 'sdr_fm_channels_dialog.dart';

const vfoLabelTextStyle = TextStyle(fontSize: 22, fontWeight: FontWeight.w400);

enum _SdrChannelAction { edit, delete, toggleEnabled, reorder, paste }

/// Radio panel control widget - displays radio image, VFO frequencies, and status
class RadioPanelControl extends StatefulWidget {
  /// The device ID to display. Set to -1 for disconnected state.
  final int deviceId;

  /// Callback when the connect button is pressed
  final VoidCallback? onConnectPressed;

  /// Resolves the SDR tuning action when the channel menu is opened.
  final ValueGetter<ValueChanged<int>?>? sdrTuner;

  const RadioPanelControl({
    super.key,
    this.deviceId = -1,
    this.onConnectPressed,
    this.sdrTuner,
  });

  @override
  State<RadioPanelControl> createState() => _RadioPanelControlState();
}

class _RadioPanelControlState extends State<RadioPanelControl> {
  // Channel tile drag in progress (any panel), used to detect same-radio drops.
  static ({int deviceId, radio.RadioChannelInfo data})? _activeChannelDrag;

  // DataBroker client for subscriptions
  final DataBrokerClient _broker = DataBrokerClient();

  // Per-channel tile keys, used to hit-test which slot a web page URL was
  // dropped onto so its channel can be imported into that slot.
  final Map<int, GlobalKey> _channelTileKeys = {};

  // Cached state from broker
  String? _currentState;
  RadioHtStatus? _currentHtStatus;
  RadioSettings? _currentSettings;
  RadioFmRadioStatus? _fmRadioStatus;
  // Preferred FM broadcast stations (freq in Hz + name), persisted on device 0
  // under 'FmRadioStations' by the FM Radio dialog. Used to label VFO B with the
  // station name when the tuned FM frequency matches a saved station.
  List<({int freqHz, String name})> _fmStations = const [];
  // Live tuned frequency (Hz) while in frequency mode, pushed by the radio via
  // the freqModeStatusChanged notification. 0 when unknown / not in freq mode.
  int _freqModeFreqHz = 0;
  // True while the radio is in frequency (VFO) mode, derived from the reliable
  // freqModeStatusChanged status flags (curr channel id is not reliable).
  bool _freqModeActive = false;
  List<RadioChannelInfo>? _currentChannels;
  // Keypad VFO ("any frequency" mode) memory slots keyed by channel id (e.g.
  // 252), selected as channel A/B in place of a regular channel.
  Map<int, RadioChannelInfo> _vfoChannels = {};
  // Full channel objects (with tones, de-emphasis, power, etc.) keyed by
  // channelId, used as the payload when a channel is dragged out to be shared.
  Map<int, radio.RadioChannelInfo> _fullChannels = {};
  String _friendlyName = '';
  bool _gpsEnabled = false;
  RadioPosition? _position;
  RadioLockState? _lockState;
  String _lockStatus = '';
  // Live satellite tracking data while the radio is locked in 'Satellite'
  // usage, pushed ~1s by the satellite handler. Used to label VFO A with the
  // bird name and its Doppler-corrected downlink frequency.
  String _satelliteName = '';
  int _satelliteRxFreqHz = 0;
  // Latest full track update, shown in place of the channel grid while in
  // satellite mode.
  SatelliteTrackParams? _satelliteTrack;

  // EchoLink (device 200) state, used when this panel displays EchoLink.
  // Whether EchoLink is currently online (connected as a radio). Tracked with an
  // always-on device-200 `State` subscription (regardless of which radio this
  // panel shows) so the radio switcher can list EchoLink only while connected,
  // like a Bluetooth radio.
  bool _echoLinkRadioConnected = false;
  String? _echoLinkState;
  List<StationData> _echoLinkStations = const [];
  StationData? _echoLinkConnected;
  // Station a connection attempt is currently in progress to. Used to light up
  // the target tile (as if connected) while connecting, so the user can tap it
  // again to cancel a pending/slow connection.
  StationData? _echoLinkPendingConnect;
  bool _echoLinkBusy = false;
  // Up to 30 favorite EchoLink stations shown as channel tiles below the radio.
  List<StationData> _echoLinkFavorites = const [];
  static const int _kMaxEchoLinkFavorites = 30;
  // Receive level (0..1) and transmit state for the EchoLink RSSI/TX bar,
  // mirroring the physical radio's signal / transmit indicator.
  double _echoLinkRxLevel = 0;
  bool _echoLinkTransmitting = false;

  // AllStarLink (device 202) mirror of the EchoLink switcher/panel state.
  bool _allStarRadioConnected = false;
  String? _allStarState;
  Map<String, Object?>? _allStarConnectedNode;
  List<Map<String, Object?>> _allStarNodes = const [];
  double _allStarRxLevel = 0;
  bool _allStarTransmitting = false;
  bool _sdrRadioConnected = false;
  Map<Object?, Object?> _sdrInfo = const {};
  List<SdrFmChannel> _sdrChannels = const [];

  // Receive level (0..1) and active flag for the audio-path RSSI bar, driven by
  // a paired radio-pipeline Audio Receive Device replaying this radio's audio.
  double _audioPathRxLevel = 0;
  bool _audioPathActive = false;

  // UI state
  bool _showAllChannels = false;
  // Whether channel tiles display the frequency under the name (View menu).
  // Disabled by default.
  bool _showChannelFrequency = false;
  int _vfo2LastChannelId = -1;

  // In compact mode (limited height), false shows the radio display while true
  // shows the channel list filling the whole area. Toggled via a small button.
  bool _compactShowChannels = false;

  // Local intended power state for the radio power toggle button. A connected
  // radio is powered on, so this starts true; tapping the button sends the
  // opposite SET_HT_ON_OFF command.
  bool _powerOn = true;

  // Display panel background color (same as C# app)
  static const Color _displayBgColor = Color(0xFF565658);
  static const Color _activeVfoColor = Color(0xFFDDD300); // Yellow when active
  static const Color _inactiveColor = Color(0xFFD3D3D3); // LightGray

  // --- Radio image geometry (Radio.png is 341x848). The LCD display sits at
  // (84, 215) with size (205, 189) in the original image. ---------------------
  static const double _kImageAspectRatio = 848 / 341;
  static const double _kDisplayLeft = 84 / 341;
  static const double _kDisplayTop = 215 / 848;
  static const double _kDisplayWidth = 205 / 341;
  static const double _kDisplayHeight = 189 / 848;
  static const double _kFriendlyNameTop = 106 / 848; // above the display
  static const double _kFixedImageWidth = 280.0; // fixed radio width
  // Row height of the satellite tracking panel (matches the channel tile cap).
  static const double _kSatelliteRowHeight = 50.0;
  static const double _kDisplayLeftOffset = -8.0; // fine-tuning
  static const double _kFriendlyNameTopOffset = 8.0; // fine-tuning

  // Below this available height the panel switches to compact mode (show the
  // radio OR the channels, toggled by a button).
  static const double _kCompactModeMaxHeight = 320.0;
  // At/above this available height the decorative top of the radio image (and
  // friendly name) is shown in full. Between this height and the fully-cropped
  // height the top is progressively cropped down to 6px above the VFO A label.
  static const double _kCropStartHeight = 560.0;

  @override
  void initState() {
    super.initState();
    _showAllChannels =
        (_broker.getValue<int>(0, 'ShowAllChannels', 0) ?? 0) == 1;
    _showChannelFrequency =
        (_broker.getValue<int>(0, 'ShowChannelFrequency', 0) ?? 0) == 1;
    _broker.subscribe(
      deviceId: 0,
      name: 'ShowAllChannels',
      callback: _onShowAllChannelsChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'ShowChannelFrequency',
      callback: _onShowChannelFrequencyChanged,
    );
    _loadFmStations();
    _broker.subscribe(
      deviceId: 0,
      name: 'FmRadioStations',
      callback: _onFmStationsChanged,
    );
    _loadEchoLinkFavorites();
    _broker.subscribe(
      deviceId: 0,
      name: 'EchoLinkFavorites',
      callback: _onEchoLinkFavoritesChanged,
    );
    // Rebuild when the set of connected radios changes so the radio-name
    // switcher affordance appears/disappears as radios connect/disconnect.
    _broker.subscribe(
      deviceId: 1,
      name: 'ConnectedRadios',
      callback: _onConnectedRadiosChanged,
    );
    // Hosted web build: the desktop host's radio list drives the switcher.
    _broker.subscribe(
      deviceId: 1,
      name: 'HostRadioList',
      callback: _onConnectedRadiosChanged,
    );
    // Track EchoLink's online state (device 200) regardless of which radio this
    // panel shows, so the switcher lists EchoLink only while it is connected.
    _echoLinkRadioConnected = _isEchoLinkOnlineState(
      _broker.getValue<String>(echoLinkDeviceId, 'State'),
    );
    _broker.subscribe(
      deviceId: echoLinkDeviceId,
      name: 'State',
      callback: _onEchoLinkSwitcherStateChanged,
    );
    _allStarRadioConnected = _isAllStarOnlineState(
      _broker.getValue<String>(allStarDeviceId, 'State'),
    );
    _broker.subscribe(
      deviceId: allStarDeviceId,
      name: 'State',
      callback: _onAllStarSwitcherStateChanged,
    );
    _sdrRadioConnected = _isAllStarOnlineState(
      _broker.getValue<String>(sdrRadioDeviceId, 'State'),
    );
    _broker.subscribe(
      deviceId: sdrRadioDeviceId,
      name: 'State',
      callback: _onSdrSwitcherStateChanged,
    );
    _subscribeToDevice();
  }

  @override
  void didUpdateWidget(RadioPanelControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.deviceId != widget.deviceId) {
      // Device ID changed - resubscribe
      _broker.unsubscribeAll();
      _broker.subscribe(
        deviceId: 0,
        name: 'ShowAllChannels',
        callback: _onShowAllChannelsChanged,
      );
      _broker.subscribe(
        deviceId: 0,
        name: 'ShowChannelFrequency',
        callback: _onShowChannelFrequencyChanged,
      );
      _broker.subscribe(
        deviceId: 0,
        name: 'FmRadioStations',
        callback: _onFmStationsChanged,
      );
      _broker.subscribe(
        deviceId: 0,
        name: 'EchoLinkFavorites',
        callback: _onEchoLinkFavoritesChanged,
      );
      _broker.subscribe(
        deviceId: 1,
        name: 'ConnectedRadios',
        callback: _onConnectedRadiosChanged,
      );
      _broker.subscribe(
        deviceId: 1,
        name: 'HostRadioList',
        callback: _onConnectedRadiosChanged,
      );
      _broker.subscribe(
        deviceId: echoLinkDeviceId,
        name: 'State',
        callback: _onEchoLinkSwitcherStateChanged,
      );
      _broker.subscribe(
        deviceId: allStarDeviceId,
        name: 'State',
        callback: _onAllStarSwitcherStateChanged,
      );
      _broker.subscribe(
        deviceId: sdrRadioDeviceId,
        name: 'State',
        callback: _onSdrSwitcherStateChanged,
      );
      _clearCachedState();
      _subscribeToDevice();
    }
  }

  @override
  void dispose() {
    _broker.dispose();
    super.dispose();
  }

  /// Handle ShowAllChannels changes broadcast on device 0 (e.g. from the main
  /// menu "All Channels" item).
  void _onShowAllChannelsChanged(int deviceId, String name, Object? data) {
    final newValue = (data as int?) == 1;
    if (newValue == _showAllChannels) return;
    setState(() {
      _showAllChannels = newValue;
    });
  }

  /// Handle ShowChannelFrequency changes broadcast on device 0 (from the main
  /// menu "Channel Frequency" item).
  void _onShowChannelFrequencyChanged(int deviceId, String name, Object? data) {
    final newValue = (data as int?) == 1;
    if (newValue == _showChannelFrequency) return;
    setState(() {
      _showChannelFrequency = newValue;
    });
  }

  /// Handle preferred FM station changes broadcast on device 0 (from the FM
  /// Radio dialog adding/renaming/removing stations).
  void _onFmStationsChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    setState(_loadFmStations);
  }

  /// Rebuilds when the set of connected radios changes (device 1's
  /// `ConnectedRadios`) so the radio-name switcher affordance stays in sync.
  void _onConnectedRadiosChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    setState(() {});
  }

  /// Returns true when the EchoLink device-200 `State` means it is online, i.e.
  /// connected as a radio (logged into the directory, possibly in a QSO).
  bool _isEchoLinkOnlineState(String? state) {
    return state == 'Online' || state == 'Connecting' || state == 'Connected';
  }

  /// Tracks EchoLink's online state for the radio switcher (always subscribed,
  /// regardless of which radio this panel currently shows).
  void _onEchoLinkSwitcherStateChanged(
    int deviceId,
    String name,
    Object? data,
  ) {
    if (!mounted) return;
    final bool online = _isEchoLinkOnlineState(data is String ? data : null);
    if (online == _echoLinkRadioConnected) return;
    setState(() => _echoLinkRadioConnected = online);
  }

  bool _isAllStarOnlineState(String? state) =>
      state == 'Online' || state == 'Connecting' || state == 'Connected';

  void _onSdrSwitcherStateChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final connected = _isAllStarOnlineState(data is String ? data : null);
    if (connected == _sdrRadioConnected) return;
    setState(() => _sdrRadioConnected = connected);
  }

  /// Tracks AllStarLink's online state for the radio switcher (always on).
  void _onAllStarSwitcherStateChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final bool online = _isAllStarOnlineState(data is String ? data : null);
    if (online == _allStarRadioConnected) return;
    setState(() => _allStarRadioConnected = online);
  }

  /// Handles AllStarLink status events (device 202) when this panel shows it.
  void _onAllStarEvent(int deviceId, String name, Object? data) {
    if (!mounted) return;
    setState(() {
      switch (name) {
        case 'State':
          _allStarState = data as String?;
          break;
        case 'ConnectedNode':
          _allStarConnectedNode = data is Map
              ? Map<String, Object?>.from(data)
              : null;
          break;
        case 'NodeList':
          _allStarNodes = <Map<String, Object?>>[
            if (data is List)
              for (final Object? e in data)
                if (e is Map) Map<String, Object?>.from(e),
          ];
          break;
      }
    });
  }

  void _loadAllStarState() {
    _allStarState = _broker.getValue<String>(allStarDeviceId, 'State');
    final Object? node = _broker.getValueDynamic(
      allStarDeviceId,
      'ConnectedNode',
    );
    _allStarConnectedNode = node is Map
        ? Map<String, Object?>.from(node)
        : null;
    final Object? list = _broker.getValueDynamic(allStarDeviceId, 'NodeList');
    _allStarNodes = <Map<String, Object?>>[
      if (list is List)
        for (final Object? e in list)
          if (e is Map) Map<String, Object?>.from(e),
    ];
  }

  /// Handles the AllStarLink receive-level meter (device 202 'RxLevel', 0..1),
  /// quantized so the RSSI-style bar rebuilds only in coarse steps.
  void _onAllStarRxLevel(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final double raw = (data is num) ? data.toDouble() : 0.0;
    double level = (raw.clamp(0.0, 1.0) * 15).round() / 15.0;
    // Any detected audio shows at least a 1/8 bar so it is clearly visible.
    if (raw > 0 && level < 0.125) level = 0.125;
    if (level == _allStarRxLevel) return;
    setState(() => _allStarRxLevel = level);
  }

  /// Handles the AllStarLink transmit indicator (device 202 'TxActive').
  void _onAllStarTxActive(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final bool active = data == true;
    if (active == _allStarTransmitting) return;
    setState(() => _allStarTransmitting = active);
  }

  /// Handles the audio-path receive-level meter: a paired radio-pipeline Audio
  /// Receive Device publishes 'RxLevel' (0..1) on this radio while it replays
  /// the radio's audio. Quantized like the radio's 0..15 RSSI to limit rebuilds.
  void _onRadioRxLevel(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final double raw = (data is num) ? data.toDouble() : 0.0;
    double level = (raw.clamp(0.0, 1.0) * 15).round() / 15.0;
    // Any detected audio shows at least a 1/8 bar so it is clearly visible.
    if (raw > 0 && level < 0.125) level = 0.125;
    if (level == _audioPathRxLevel) return;
    setState(() => _audioPathRxLevel = level);
  }

  /// Handles the audio-path active flag ('AudioPathActive'): while true, the
  /// RSSI bar is driven by the replayed audio amplitude instead of the radio's
  /// own RSSI.
  void _onAudioPathActive(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final bool active = data == true;
    if (active == _audioPathActive) return;
    setState(() {
      _audioPathActive = active;
      if (!active) _audioPathRxLevel = 0;
    });
  }

  /// Handles EchoLink status events (device 200) when this panel displays
  /// EchoLink.
  void _onEchoLinkEvent(int deviceId, String name, Object? data) {
    if (!mounted) return;
    setState(() {
      switch (name) {
        case 'State':
          _echoLinkState = data as String?;
          // The pending-connect target only applies while a connection attempt
          // is in progress. Clear it once the state settles (connected, back
          // online, or offline) so the tile stops showing the connecting look.
          if (_echoLinkState != 'Connecting') {
            _echoLinkPendingConnect = null;
          }
          break;
        case 'ConnectedStation':
          _echoLinkConnected = _stationFromMap(data);
          break;
        case 'StationList':
          _echoLinkStations = _stationsFromList(data);
          break;
      }
      // Any command we issued has now been reflected in the state.
      _echoLinkBusy = false;
    });
  }

  /// Handles the EchoLink receive-level meter (device 200 'RxLevel', 0..1).
  /// Quantized so the RSSI-style bar rebuilds at most in coarse steps.
  void _onEchoLinkRxLevel(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final double raw = (data is num) ? data.toDouble() : 0.0;
    // Quantize to ~15 steps (like the radio's 0..15 RSSI) to limit rebuilds.
    final double level = (raw.clamp(0.0, 1.0) * 15).round() / 15.0;
    if (level == _echoLinkRxLevel) return;
    setState(() => _echoLinkRxLevel = level);
  }

  /// Handles the EchoLink transmit indicator (device 200 'TxActive').
  void _onEchoLinkTxActive(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final bool active = data == true;
    if (active == _echoLinkTransmitting) return;
    setState(() => _echoLinkTransmitting = active);
  }

  void _loadEchoLinkState() {
    _echoLinkState = _broker.getValue<String>(echoLinkDeviceId, 'State');
    _echoLinkConnected = _stationFromMap(
      _broker.getValueDynamic(echoLinkDeviceId, 'ConnectedStation'),
    );
    _echoLinkStations = _stationsFromList(
      _broker.getValueDynamic(echoLinkDeviceId, 'StationList'),
    );
  }

  static StationData? _stationFromMap(Object? data) {
    if (data is! Map) return null;
    StationStatus status = StationStatus.unknown;
    final Object? s = data['Status'] ?? data['status'];
    if (s is String) {
      status = StationStatus.values.firstWhere(
        (v) => v.name == s,
        orElse: () => StationStatus.unknown,
      );
    }
    return StationData(
      callsign: (data['Callsign'] ?? data['callsign'] ?? '') as String,
      description: (data['Description'] ?? data['description'] ?? '') as String,
      status: status,
      time: (data['Time'] ?? data['time'] ?? '') as String,
      id: (data['Id'] ?? data['id'] ?? 0) as int,
      ip: (data['Ip'] ?? data['ip'] ?? '') as String,
    );
  }

  static List<StationData> _stationsFromList(Object? data) {
    if (data is! List) return const [];
    final out = <StationData>[];
    for (final item in data) {
      final station = _stationFromMap(item);
      if (station != null && station.callsign.isNotEmpty) out.add(station);
    }
    return out;
  }

  // --- EchoLink favorites (persisted on device 0) --------------------------

  void _onEchoLinkFavoritesChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    setState(_loadEchoLinkFavorites);
  }

  void _loadEchoLinkFavorites() {
    final raw = _broker.getValue<String>(0, 'EchoLinkFavorites');
    final list = <StationData>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              final callsign =
                  (item['callsign'] ?? item['Callsign']) as String?;
              if (callsign == null || callsign.isEmpty) continue;
              list.add(
                StationData(
                  callsign: callsign,
                  description:
                      (item['description'] ?? item['Description'] ?? '')
                          as String,
                  id: (item['id'] ?? item['Id'] ?? 0) as int,
                ),
              );
            }
          }
        }
      } catch (_) {
        // Ignore malformed stored data.
      }
    }
    _echoLinkFavorites = list.take(_kMaxEchoLinkFavorites).toList();
  }

  void _saveEchoLinkFavorites(List<StationData> favorites) {
    final json = jsonEncode(
      favorites
          .map(
            (s) => <String, Object?>{
              'callsign': s.callsign,
              'description': s.description,
              'id': s.id,
            },
          )
          .toList(),
    );
    _broker.dispatch(deviceId: 0, name: 'EchoLinkFavorites', data: json);
  }

  void _addEchoLinkFavorite(StationData station) {
    if (_echoLinkFavorites.length >= _kMaxEchoLinkFavorites) return;
    if (_echoLinkFavorites.any(
      (f) => f.callsign.toUpperCase() == station.callsign.toUpperCase(),
    )) {
      return;
    }
    final updated = [..._echoLinkFavorites, station];
    _saveEchoLinkFavorites(updated);
  }

  void _removeEchoLinkFavorite(StationData station) {
    final updated = _echoLinkFavorites
        .where(
          (f) => f.callsign.toUpperCase() != station.callsign.toUpperCase(),
        )
        .toList();
    _saveEchoLinkFavorites(updated);
  }

  /// Returns the live directory entry for [callsign] (with IP + status), or null
  /// if the callsign is not currently in the directory listing.
  StationData? _findEchoLinkStation(String callsign) {
    final upper = callsign.toUpperCase();
    for (final s in _echoLinkStations) {
      if (s.callsign.toUpperCase() == upper) return s;
    }
    return null;
  }

  /// Loads and parses the persisted preferred FM stations from device 0.
  void _loadFmStations() {
    final raw = _broker.getValue<String>(0, 'FmRadioStations');
    final list = <({int freqHz, String name})>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              final freq = (item['freqHz'] as num?)?.toInt();
              if (freq != null) {
                list.add((freqHz: freq, name: item['name'] as String? ?? ''));
              }
            }
          }
        }
      } catch (_) {
        // Ignore malformed stored data.
      }
    }
    _fmStations = list;
  }

  /// Returns the saved name of the preferred FM station matching [freqHz], or
  /// null if the current frequency is not one of the user's preferred stations.
  String? _fmStationName(int freqHz) {
    for (final s in _fmStations) {
      if ((s.freqHz - freqHz).abs() < 1000 && s.name.isNotEmpty) {
        return s.name;
      }
    }
    return null;
  }

  void _clearCachedState() {
    _currentState = null;
    _currentHtStatus = null;
    _currentSettings = null;
    _fmRadioStatus = null;
    _freqModeFreqHz = 0;
    _freqModeActive = false;
    _currentChannels = null;
    _vfoChannels = {};
    _fullChannels = {};
    _friendlyName = '';
    _sdrInfo = const {};
    _sdrChannels = const [];
    _gpsEnabled = false;
    _position = null;
    _lockState = null;
    _lockStatus = '';
    _satelliteName = '';
    _satelliteRxFreqHz = 0;
    _satelliteTrack = null;
    _echoLinkState = null;
    _echoLinkStations = const [];
    _echoLinkConnected = null;
    _echoLinkPendingConnect = null;
    _echoLinkBusy = false;
    _echoLinkRxLevel = 0;
    _echoLinkTransmitting = false;
    _allStarState = null;
    _allStarConnectedNode = null;
    _allStarNodes = const [];
    _allStarRxLevel = 0;
    _allStarTransmitting = false;
    _audioPathRxLevel = 0;
    _audioPathActive = false;
  }

  void _subscribeToDevice() {
    if (widget.deviceId <= 0) return;

    if (_isSdr) {
      _loadSdrInfo(_broker.getValueDynamic(sdrRadioDeviceId, sdrRadioInfo));
      _broker.subscribe(
        deviceId: sdrRadioDeviceId,
        name: sdrRadioInfo,
        callback: (_, _, data) {
          if (mounted) setState(() => _loadSdrInfo(data));
        },
      );
      return;
    }

    if (widget.deviceId == allStarDeviceId) {
      _loadAllStarState();
      _broker.subscribeMultiple(
        deviceId: allStarDeviceId,
        names: ['State', 'ConnectedNode', 'NodeList'],
        callback: _onAllStarEvent,
      );
      _broker.subscribe(
        deviceId: allStarDeviceId,
        name: 'RxLevel',
        callback: _onAllStarRxLevel,
      );
      _broker.subscribe(
        deviceId: allStarDeviceId,
        name: 'TxActive',
        callback: _onAllStarTxActive,
      );
      return;
    }

    if (widget.deviceId == echoLinkDeviceId) {
      _broker.subscribeMultiple(
        deviceId: echoLinkDeviceId,
        names: ['State', 'ConnectedStation', 'StationList'],
        callback: _onEchoLinkEvent,
      );
      _broker.subscribe(
        deviceId: echoLinkDeviceId,
        name: 'RxLevel',
        callback: _onEchoLinkRxLevel,
      );
      _broker.subscribe(
        deviceId: echoLinkDeviceId,
        name: 'TxActive',
        callback: _onEchoLinkTxActive,
      );
      _loadEchoLinkState();
      return;
    }

    // Subscribe to device events
    _broker.subscribeMultiple(
      deviceId: widget.deviceId,
      names: [
        'State',
        'HtStatus',
        'Settings',
        'FmRadioStatus',
        'FreqModeFreq',
        'FreqModeActive',
        'Channels',
        'VfoChannels',
        'FriendlyName',
        'GpsEnabled',
        'Position',
        'LockState',
        'LockStatus',
        'SatelliteTrackUpdate',
      ],
      callback: _onBrokerEvent,
    );

    // When a paired radio-pipeline Audio Receive Device replays this radio's
    // audio, it publishes a 0..1 receive level and an active flag so the RSSI
    // bar can rise with the audio amplitude (like EchoLink / AllStarLink).
    _broker.subscribe(
      deviceId: widget.deviceId,
      name: 'RxLevel',
      callback: _onRadioRxLevel,
    );
    _broker.subscribe(
      deviceId: widget.deviceId,
      name: 'AudioPathActive',
      callback: _onAudioPathActive,
    );

    // Load initial state from broker
    _loadInitialState();
  }

  void _loadInitialState() {
    if (widget.deviceId <= 0) return;

    _currentState = _broker.getValue<String>(widget.deviceId, 'State');
    _currentHtStatus = _broker.getJsonValue<RadioHtStatus>(
      widget.deviceId,
      'HtStatus',
      (json) => RadioHtStatus.fromJson(json),
    );
    _powerOn = _currentHtStatus?.isPowerOn ?? true;
    _currentSettings = _broker.getJsonValue<RadioSettings>(
      widget.deviceId,
      'Settings',
      (json) => RadioSettings.fromJson(json),
    );
    _fmRadioStatus = _broker.getJsonValue<RadioFmRadioStatus>(
      widget.deviceId,
      'FmRadioStatus',
      (json) => RadioFmRadioStatus.fromJson(json),
    );
    _freqModeFreqHz =
        _broker.getValue<int>(widget.deviceId, 'FreqModeFreq') ?? 0;
    _freqModeActive =
        _broker.getValue<bool>(widget.deviceId, 'FreqModeActive') ?? false;
    _currentChannels = _broker.getJsonListValue<RadioChannelInfo>(
      widget.deviceId,
      'Channels',
      (json) => RadioChannelInfo.fromJson(json),
    );
    _vfoChannels = parseVfoChannels(
      _broker.getValueDynamic(widget.deviceId, 'VfoChannels'),
    );
    final fullList = _broker.getJsonListValue<radio.RadioChannelInfo>(
      widget.deviceId,
      'Channels',
      (json) => radio.RadioChannelInfo.fromJson(json),
    );
    _fullChannels = {
      for (final c in fullList ?? const <radio.RadioChannelInfo>[])
        c.channelId: c,
    };
    _friendlyName =
        _broker.getValue<String>(widget.deviceId, 'FriendlyName') ?? '';
    _gpsEnabled =
        _broker.getValue<bool>(widget.deviceId, 'GpsEnabled') ?? false;
    _position = _broker.getJsonValue<RadioPosition>(
      widget.deviceId,
      'Position',
      (json) => RadioPosition.fromJson(json),
    );
    _lockState = _broker.getJsonValue<RadioLockState>(
      widget.deviceId,
      'LockState',
      (json) => RadioLockState.fromJson(json),
    );
    _lockStatus = _broker.getValue<String>(widget.deviceId, 'LockStatus') ?? '';

    _audioPathActive =
        _broker.getValue<bool>(widget.deviceId, 'AudioPathActive') ?? false;
    final audioRx = _broker.getValue<num>(widget.deviceId, 'RxLevel');
    _audioPathRxLevel = _audioPathActive && audioRx != null
        ? (audioRx.toDouble().clamp(0.0, 1.0) * 15).round() / 15.0
        : 0;

    // Try to get FriendlyName from ConnectedRadios if not set
    if (_friendlyName.isEmpty) {
      _friendlyName = _getFriendlyNameFromConnectedRadios(widget.deviceId);
    }

    if (mounted) setState(() {});
  }

  String _getFriendlyNameFromConnectedRadios(int deviceId) {
    final connectedRadios = _broker.getJsonListValue<ConnectedRadioInfo>(
      1,
      'ConnectedRadios',
      (json) => ConnectedRadioInfo.fromJson(json),
    );
    if (connectedRadios == null) return '';

    for (final radio in connectedRadios) {
      if (radio.deviceId == deviceId) {
        return radio.friendlyName;
      }
    }
    return '';
  }

  /// Returns the de-duplicated list of currently connected radios (device 1's
  /// `ConnectedRadios`), preserving order.
  List<ConnectedRadioInfo> _connectedRadios() {
    // On the hosted web build the switcher offers the desktop host's radios
    // (only the host can switch which one it shares), not the single bridged one.
    if (HostBridge.isHosted) return _hostSwitchableRadios();
    final radios = _broker.getJsonListValue<ConnectedRadioInfo>(
      1,
      'ConnectedRadios',
      (json) => ConnectedRadioInfo.fromJson(json),
    );
    final seen = <int>{};
    final unique = <ConnectedRadioInfo>[];
    for (final r in radios ?? const <ConnectedRadioInfo>[]) {
      if (seen.add(r.deviceId)) unique.add(r);
    }
    // EchoLink is not part of `ConnectedRadios`, but is offered in the switcher
    // as a connected radio while it is online (connected as a radio).
    if (_echoLinkRadioConnected && seen.add(echoLinkDeviceId)) {
      unique.add(
        ConnectedRadioInfo(
          deviceId: echoLinkDeviceId,
          friendlyName: 'EchoLink',
        ),
      );
    }
    // AllStarLink is likewise offered in the switcher while it is online.
    if (_allStarRadioConnected && seen.add(allStarDeviceId)) {
      unique.add(
        ConnectedRadioInfo(
          deviceId: allStarDeviceId,
          friendlyName: 'AllStarLink',
        ),
      );
    }
    if (_sdrRadioConnected && seen.add(sdrRadioDeviceId)) {
      unique.add(
        ConnectedRadioInfo(deviceId: sdrRadioDeviceId, friendlyName: 'SDR'),
      );
    }
    return unique;
  }

  /// Hosted web build: the desktop host's radios (device 1 `HostRadioList`).
  List<ConnectedRadioInfo> _hostSwitchableRadios() {
    final data = _broker.getValueDynamic(1, 'HostRadioList', null);
    final out = <ConnectedRadioInfo>[];
    if (data is Map && data['radios'] is List) {
      for (final r in (data['radios'] as List)) {
        if (r is Map && r['deviceId'] is int) {
          final name = r['name'];
          out.add(
            ConnectedRadioInfo(
              deviceId: r['deviceId'] as int,
              friendlyName: (name is String && name.isNotEmpty)
                  ? name
                  : 'Radio ${r['deviceId']}',
            ),
          );
        }
      }
    }
    return out;
  }

  /// The device id currently marked as selected in the switcher. On the hosted
  /// web build this is the host's selected radio; otherwise the panel's radio.
  int _switcherSelectedId() {
    if (HostBridge.isHosted) {
      final data = _broker.getValueDynamic(1, 'HostRadioList', null);
      if (data is Map && data['selected'] is int) {
        return data['selected'] as int;
      }
      return -1;
    }
    return widget.deviceId;
  }

  /// Switches the active radio. On the hosted web build this asks the desktop
  /// host to change its shared radio; otherwise it sets the local preferred one.
  void _selectSwitchableRadio(int id) {
    if (HostBridge.isHosted) {
      BluetoothService().selectHostRadio(id);
    } else {
      _broker.dispatch(deviceId: 1, name: 'SetPreferredRadio', data: id);
    }
  }

  /// Shows a context menu listing all connected radios (with a checkmark next to
  /// the currently displayed / preferred one) and switches to the chosen radio
  /// by dispatching `SetPreferredRadio` to the main form. Does nothing unless at
  /// least two radios are connected.
  Future<void> _showRadioSelectionMenu(
    BuildContext context,
    Offset globalPosition,
  ) async {
    final radios = _connectedRadios();
    if (radios.length < 2) return;
    final currentId = _switcherSelectedId();

    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final selected = await showMenu<int>(
      context: context,
      position: RelativeRect.fromRect(
        globalPosition & const Size(40, 40),
        Offset.zero & overlay.size,
      ),
      items: [
        for (final r in radios)
          PopupMenuItem<int>(
            value: r.deviceId,
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: r.deviceId == currentId
                      ? const Icon(Icons.check, size: 18)
                      : null,
                ),
                Text(
                  r.friendlyName.isNotEmpty
                      ? r.friendlyName
                      : 'Radio ${r.deviceId}',
                ),
              ],
            ),
          ),
      ],
    );

    if (selected != null && selected != currentId) {
      _selectSwitchableRadio(selected);
    }
  }

  void _onBrokerEvent(int deviceId, String name, Object? data) {
    if (deviceId != widget.deviceId) return;
    if (!mounted) return;

    setState(() {
      switch (name) {
        case 'State':
          _currentState = data as String?;
          break;
        case 'HtStatus':
          if (data is Map<String, dynamic>) {
            _currentHtStatus = RadioHtStatus.fromJson(data);
            _powerOn = _currentHtStatus?.isPowerOn ?? _powerOn;
          }
          break;
        case 'Settings':
          if (data is Map<String, dynamic>) {
            _currentSettings = RadioSettings.fromJson(data);
          }
          break;
        case 'FmRadioStatus':
          if (data is Map<String, dynamic>) {
            _fmRadioStatus = RadioFmRadioStatus.fromJson(data);
          }
          break;
        case 'FreqModeFreq':
          _freqModeFreqHz = data as int? ?? 0;
          break;
        case 'FreqModeActive':
          _freqModeActive = data as bool? ?? false;
          break;
        case 'Channels':
          if (data is List) {
            _currentChannels = data
                .whereType<Map<String, dynamic>>()
                .map((e) => RadioChannelInfo.fromJson(e))
                .toList();
            _fullChannels = {
              for (final e in data.whereType<Map<String, dynamic>>())
                (e['channelId'] as int? ?? e['channel_id'] as int? ?? 0):
                    radio.RadioChannelInfo.fromJson(e),
            };
          }
          break;
        case 'VfoChannels':
          _vfoChannels = parseVfoChannels(data);
          break;
        case 'FriendlyName':
          _friendlyName = data as String? ?? '';
          break;
        case 'GpsEnabled':
          _gpsEnabled = data as bool? ?? false;
          break;
        case 'Position':
          if (data is Map<String, dynamic>) {
            _position = RadioPosition.fromJson(data);
          }
          break;
        case 'LockState':
          _lockState = data is Map<String, dynamic>
              ? RadioLockState.fromJson(data)
              : null;
          if (!_isSatelliteMode) _satelliteTrack = null;
          break;
        case 'LockStatus':
          _lockStatus = data as String? ?? '';
          break;
        case 'SatelliteTrackUpdate':
          if (data is SatelliteTrackParams) {
            _satelliteName = data.name;
            _satelliteRxFreqHz = data.rxFreqHz;
            _satelliteTrack = data;
          }
          break;
      }
    });
  }

  void _onConnect() {
    if (widget.onConnectPressed != null) {
      widget.onConnectPressed!();
      return;
    }

    // Dispatch connect request to main form via DataBroker
    // MainForm subscribes to this event and handles the connection flow
    _broker.dispatch(
      deviceId: 1,
      name: 'RadioConnect',
      data: true,
      store: false,
    );
  }

  void _onChannelTap(int channelId) {
    if (widget.deviceId <= 0) {
      return;
    }
    // Tapping a channel retargets the currently selected VFO, so in
    // dual-channel mode with VFO B selected the tap changes channel B.
    if (_isDualChannel && _selectedVfo == 2) {
      _setChannelB(channelId);
      return;
    }
    _broker.dispatch(
      deviceId: widget.deviceId,
      name: 'ChannelChangeVfoA',
      data: channelId,
      store: false,
    );
  }

  void _setChannelA(int channelId) {
    if (widget.deviceId <= 0) return;
    _broker.dispatch(
      deviceId: widget.deviceId,
      name: 'ChannelChangeVfoA',
      data: channelId,
      store: false,
    );
  }

  void _setChannelB(int channelId) {
    if (widget.deviceId <= 0) return;
    _broker.dispatch(
      deviceId: widget.deviceId,
      name: 'ChannelChangeVfoB',
      data: channelId,
      store: false,
    );
  }

  /// Requests the radio switch its selected VFO to [vfoIndex] (1 = A, 2 = B)
  /// while in dual-channel mode. Sends the target VFO so the radio's
  /// `doubleChannel` value is set to exactly that VFO (no blind toggle); a no-op
  /// when that VFO is already selected.
  void _switchToVfo(int vfoIndex) {
    if (widget.deviceId <= 0) return;
    if (!_isDualChannel) return;
    if (_selectedVfo == vfoIndex) return;
    _broker.dispatch(
      deviceId: widget.deviceId,
      name: 'SwitchVfo',
      data: vfoIndex,
      store: false,
    );
  }

  // Computed properties based on broker state
  bool get _isConnected => _currentState == 'Connected';
  bool get _isConnecting => _currentState == 'Connecting';
  bool get _isSdr => widget.deviceId == sdrRadioDeviceId;

  // True when connected but the radio reports it is powered off (its control
  // channel stays up so we can turn it back on).
  bool get _isPoweredOff =>
      _isConnected && _currentHtStatus?.isPowerOn == false;

  String get _connectionState {
    final l10n = AppLocalizations.of(context);
    if (widget.deviceId <= 0 || _currentState == null) {
      return l10n.stateDisconnected;
    }
    switch (_currentState) {
      case 'Disconnected':
      case 'NotRadioFound':
      case 'BluetoothNotAvailable':
        return l10n.stateDisconnected;
      case 'Connecting':
        return l10n.stateConnecting;
      case 'Connected':
        return l10n.stateConnected;
      case 'UnableToConnect':
        return l10n.stateUnableToConnect;
      case 'AccessDenied':
        return l10n.stateAccessDenied;
      case 'MultiRadioSelect':
        return l10n.stateSelectRadio;
      default:
        return _currentState ?? l10n.stateDisconnected;
    }
  }

  // VFO display computed properties
  RadioChannelInfo? get _channelA {
    if (_currentChannels == null || _currentSettings == null) return null;
    final idx = _currentSettings!.channelA;
    if (idx < 0 || idx >= _currentChannels!.length) return null;
    return _currentChannels![idx];
  }

  RadioChannelInfo? get _channelB {
    if (_currentChannels == null || _currentSettings == null) return null;
    final idx = _currentSettings!.channelB;
    if (idx < 0 || idx >= _currentChannels!.length) return null;
    return _currentChannels![idx];
  }

  /// True when channel id [idx] is a keypad VFO ("any frequency") slot.
  bool _isVfoSlot(int idx) =>
      _vfoChannels.containsKey(idx) ||
      radio.isVfoChannelId(idx, _currentChannels?.length ?? 0);

  /// Large label for a keypad VFO slot: its typed frequency, or "VFO" until
  /// the slot has been read.
  String _vfoSlotLabel(int idx) {
    final ch = _vfoChannels[idx];
    if (ch != null && ch.rxFreq > 0) return '${ch.frequencyDisplay} MHz';
    return AppLocalizations.of(context).riVfo;
  }

  /// Small caption for a keypad VFO slot (modulation and bandwidth).
  String _vfoSlotCaption(int idx) {
    final ch = _vfoChannels[idx];
    if (ch == null || ch.rxFreq <= 0) return '';
    return ch.vfoCaption(AppLocalizations.of(context).riVfo);
  }

  /// True while the radio is in frequency (VFO) mode. Driven by the reliable
  /// freqModeStatusChanged status flags; NOAA weather (settings-based) is also
  /// treated as frequency mode so its live frequency is shown.
  bool get _isFrequencyMode => _freqModeActive || _isWeatherMode;

  /// True when the built-in FM broadcast receiver is on. FM broadcast is shown
  /// on VFO B, so this keeps VFO A on its normal channel.
  bool get _isFmBroadcast => _fmRadioStatus?.isOn ?? false;

  /// True when the radio is currently tuned to a NOAA weather channel. This is
  /// driven by the live HT status channel id (NOAA channels report ids >= 254),
  /// not the persisted `wxMode` setting: `wxMode` is a stored preference that
  /// stays non-zero even while the radio is on a normal channel, so using it
  /// here would wrongly force VFO A into the weather/frequency display.
  bool get _isWeatherMode => (_currentHtStatus?.currChId ?? 0) >= 254;

  /// True when VFO A should show a live frequency instead of a channel name.
  /// FM broadcast (shown on VFO B) can be active at the same time as frequency
  /// mode, so it does not suppress the VFO A frequency display.
  bool get _showFrequencyMode => _isFrequencyMode;

  /// The current VFO / NOAA tuned frequency in Hz (0 when unknown).
  int get _vfoFreqHz {
    if (_freqModeFreqHz > 0) return _freqModeFreqHz;
    final s = _currentSettings;
    if (s != null) {
      final hz = s.vfoX == 2 ? s.vfo2FreqHz : s.vfo1FreqHz;
      if (hz > 0) return hz;
    }
    return 0;
  }

  /// The live VFO/NOAA frequency (MHz string, no unit) shown on VFO A while in
  /// frequency mode.
  String get _frequencyModeFreq {
    final hz = _vfoFreqHz;
    return hz > 0 ? (hz / 1000000).toStringAsFixed(3) : '';
  }

  /// The small-box caption shown under the VFO A frequency while in frequency
  /// mode: the numbered weather channel when the frequency matches a NOAA
  /// channel, otherwise a generic Weather label.
  String get _frequencyModeCaption {
    final l10n = AppLocalizations.of(context);
    final wx = radio.noaaWeatherChannels[_vfoFreqHz];
    if (wx != null) return l10n.riWeatherChannel(wx);
    if (_isWeatherMode) return l10n.riWeather;
    return '';
  }

  // Settings `doubleChannel` is not a simple 0/1: the radio encodes the active
  // VFO in it (0 = off, 1 = dual/VFO A, 2 = dual/VFO B), so any non-zero value
  // means dual-channel is on.
  bool get _isDualChannel => (_currentSettings?.doubleChannel ?? 0) != 0;
  bool get _isScanning => _currentSettings?.scan ?? false;

  /// True while the radio is locked in a satellite tracking mode (Satellite or
  /// APRSSat), where VFO A shows the tracked bird name over its
  /// Doppler-corrected frequency.
  bool get _isSatelliteMode =>
      (_lockState?.isLocked ?? false) &&
      radio.kSatelliteLockUsages.contains(_lockState!.usage);

  /// The Doppler-corrected downlink frequency (Hz) shown on VFO A while in
  /// satellite mode. Prefers the live freq-mode value and falls back to the
  /// last value pushed with the satellite track update.
  int get _satelliteFreqHz =>
      _freqModeFreqHz > 0 ? _freqModeFreqHz : _satelliteRxFreqHz;

  String get _vfo1Label {
    if (_isSdr) return _selectedSdrChannel?.name ?? '';
    // In satellite mode the large top box shows the tracked bird name and the
    // frequency drops to the small box below.
    if (_isSatelliteMode) {
      return _satelliteName.isNotEmpty ? _satelliteName : 'Satellite';
    }
    // In frequency mode the large top box shows the live frequency (with unit)
    // instead of a channel name; the mode caption drops to the small box below.
    if (_showFrequencyMode) {
      final freq = _frequencyModeFreq;
      if (freq.isNotEmpty) return '$freq MHz';
      final caption = _frequencyModeCaption;
      if (caption.isNotEmpty) return caption;
      return '';
    }
    final idxA = _currentSettings?.channelA ?? -1;
    if (_isVfoSlot(idxA)) return _vfoSlotLabel(idxA);
    final ch = _channelA;
    if (ch == null) return '';
    if (ch.name.isNotEmpty) return ch.name;
    if (ch.rxFreq > 0) return (ch.rxFreq / 1000000).toStringAsFixed(3);
    return 'Empty';
  }

  String get _vfo1Freq {
    if (_isSdr) {
      final frequency = _selectedSdrChannel?.frequency ?? _sdrCenterFrequency;
      return frequency == null ? '' : _formatSdrFrequency(frequency);
    }
    // In satellite mode the small box shows the Doppler-corrected downlink
    // frequency beneath the bird name.
    if (_isSatelliteMode) {
      final hz = _satelliteFreqHz;
      return hz > 0 ? '${(hz / 1000000).toStringAsFixed(3)} MHz' : '';
    }
    // In frequency mode the small box shows the mode caption (Weather / Broadcast
    // FM) beneath the large frequency; empty for a plain VFO free-tune or until a
    // frequency is available.
    if (_showFrequencyMode) {
      return _frequencyModeFreq.isNotEmpty ? _frequencyModeCaption : '';
    }
    final idxA = _currentSettings?.channelA ?? -1;
    if (_isVfoSlot(idxA)) return _vfoSlotCaption(idxA);
    final ch = _channelA;
    if (ch == null) return '';
    if (ch.name.isNotEmpty) {
      return ch.rxFreq > 0 ? '${ch.frequencyDisplay} MHz' : '';
    }
    if (ch.rxFreq > 0) return ' MHz';
    return '';
  }

  String get _vfo1Status {
    if (_lockState != null && _lockState!.isLocked) {
      return _lockState!.usage;
    }
    return '';
  }

  String get _vfo2Label {
    // FM broadcast uses VFO B: show the FM station frequency in the large text.
    if (_isFmBroadcast) {
      final fm = _fmRadioStatus;
      if (fm != null && fm.freqHz > 0) return '${fm.frequencyDisplay} MHz';
      return 'FM';
    }
    // In frequency mode VFO B is not active; keep it blank.
    if (_showFrequencyMode) return '';
    if (_isScanning) {
      // Scanning mode
      if (_currentHtStatus != null && _currentChannels != null) {
        final currChId = _currentHtStatus!.currChId;
        if (currChId < _currentChannels!.length) {
          final scanCh = _currentChannels![currChId];
          if (_channelA != null && scanCh.channelId == _channelA!.channelId) {
            // Current channel is same as VFO A - show last scanned
            if (_vfo2LastChannelId >= 0 &&
                _vfo2LastChannelId < _currentChannels!.length) {
              return _currentChannels![_vfo2LastChannelId].name;
            }
            return 'Scanning...';
          }
          _vfo2LastChannelId = currChId;
          return scanCh.name;
        }
      }
      return 'Scanning...';
    }

    if (!_isDualChannel) return '';

    final idxB = _currentSettings?.channelB ?? -1;
    if (_isVfoSlot(idxB)) return _vfoSlotLabel(idxB);
    final ch = _channelB;
    if (ch == null) return '';
    if (ch.name.isNotEmpty) return ch.name;
    if (ch.rxFreq > 0) return (ch.rxFreq / 1000000).toStringAsFixed(3);
    return 'Empty';
  }

  String get _vfo2Freq {
    // FM broadcast uses VFO B: show the preferred station name in the small text
    // under the frequency when the tuned frequency matches a saved station,
    // otherwise fall back to "FM".
    if (_isFmBroadcast) {
      final fm = _fmRadioStatus;
      if (fm != null && fm.freqHz > 0) {
        final name = _fmStationName(fm.freqHz);
        if (name != null) return name;
      }
      return 'FM';
    }
    // In frequency mode VFO B is not active; keep it blank.
    if (_showFrequencyMode) return '';
    if (_isScanning) {
      if (_currentHtStatus != null && _currentChannels != null) {
        final currChId = _currentHtStatus!.currChId;
        if (currChId < _currentChannels!.length) {
          final scanCh = _currentChannels![currChId];
          if (_channelA != null && scanCh.channelId == _channelA!.channelId) {
            if (_vfo2LastChannelId >= 0 &&
                _vfo2LastChannelId < _currentChannels!.length) {
              final ch = _currentChannels![_vfo2LastChannelId];
              return ch.rxFreq > 0 ? '${ch.frequencyDisplay} MHz' : '';
            }
            return '';
          }
          return scanCh.rxFreq > 0 ? '${scanCh.frequencyDisplay} MHz' : '';
        }
      }
      return '';
    }

    if (!_isDualChannel) return '';

    final idxB = _currentSettings?.channelB ?? -1;
    if (_isVfoSlot(idxB)) return _vfoSlotCaption(idxB);
    final ch = _channelB;
    if (ch == null) return '';
    if (ch.name.isNotEmpty) {
      return ch.rxFreq > 0 ? '${ch.frequencyDisplay} MHz' : '';
    }
    if (ch.rxFreq > 0) return ' MHz';
    return '';
  }

  String get _vfo2Status {
    // FM broadcast uses VFO B; no extra status text.
    if (_isFmBroadcast) return '';
    // In frequency mode VFO B is not active; keep it blank.
    if (_showFrequencyMode) return '';
    if (_isScanning) {
      // Only show "Scanning..." as the status when a channel name is shown in
      // the label. When the label itself shows "Scanning..." (no valid channel),
      // the status stays empty to avoid displaying "Scanning..." twice.
      if (_currentHtStatus != null && _currentChannels != null) {
        final currChId = _currentHtStatus!.currChId;
        if (currChId < _currentChannels!.length) {
          final scanCh = _currentChannels![currChId];
          if (_channelA != null && scanCh.channelId == _channelA!.channelId) {
            // Current channel is same as VFO A - status only if last channel is valid
            return (_vfo2LastChannelId >= 0 &&
                    _vfo2LastChannelId < _currentChannels!.length)
                ? 'Scanning...'
                : '';
          }
          return 'Scanning...';
        }
      }
      return '';
    }
    return '';
  }

  String get _gpsStatus {
    if (!_isConnected) return '';
    if (!_gpsEnabled) return '';
    if (_position == null) return 'No GPS Lock';
    return _position!.locked ? 'GPS Lock' : 'No GPS Lock';
  }

  int get _rssi => _currentHtStatus?.rssi ?? 0;
  bool get _isTransmitting => _currentHtStatus?.isInTx ?? false;

  /// The VFO the radio reports as currently selected, taken from the live HT
  /// status `doubleChannel` field: 0 = off (not dual-channel), 1 = VFO A,
  /// 2 = VFO B, 3 = VFO C. The index round-trips the raw wire value regardless
  /// of enum naming.
  int get _selectedVfo => _currentHtStatus?.doubleChannel.index ?? 0;

  int get _displayedVfo =>
      _currentHtStatus?.displayedVfo(_currentSettings) ?? 0;

  /// True when VFO B is selected in dual watch or has audible reception.
  bool get _isVfo2Active {
    final status = _currentHtStatus;
    if (!_isConnected || status == null) return false;
    if (_isScanning && !_isFmBroadcast) {
      final channels = _currentChannels;
      final id = status.currChId;
      return status.isReceivingAudio &&
          id != _currentSettings?.channelA &&
          channels != null &&
          id >= 0 &&
          id < channels.length &&
          channels[id].name.isNotEmpty;
    }
    return _isDualChannel && _channelB != null && _displayedVfo == 2;
  }

  Color get _vfo1Color {
    if (!_isConnected) return _inactiveColor;
    // In frequency mode only VFO A is active.
    if (_showFrequencyMode) return _activeVfoColor;
    // When VFO B is highlighted, VFO A goes gray (inactive).
    if (_isVfo2Active) return _inactiveColor;
    return _activeVfoColor;
  }

  Color get _vfo2Color {
    if (!_isConnected || _vfo2Label.isEmpty) return _inactiveColor;
    // In frequency mode VFO B is inactive.
    if (_showFrequencyMode) return _inactiveColor;
    // VFO B turns yellow while selected or receiving.
    if (_isVfo2Active) return _activeVfoColor;
    return _inactiveColor;
  }

  void _showChannelDetails(int channelId) {
    if (widget.deviceId <= 0) return;
    showRadioChannelDialog(
      context,
      deviceId: widget.deviceId,
      channelId: channelId,
      radioName: _friendlyName,
    );
  }

  Future<void> _showChannelContextMenu(
    Offset position,
    radio.RadioChannelInfo channel, {
    bool isVfo = false,
  }) async {
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;

    final selectedChannelA = _channelA?.channelId ?? -1;
    final selectedChannelB = _channelB?.channelId ?? -1;

    // Read the clipboard up front so we can enable "Paste" only when it holds a
    // shared channel token (HTC:...) or a supported web page URL. The menu
    // items must be built synchronously, so this has to be resolved before
    // showMenu is called.
    radio.RadioChannelInfo? clipboardChannel;
    String? clipboardUrl;
    if (!isVfo) {
      try {
        final data = await Clipboard.getData(Clipboard.kTextPlain);
        final text = data?.text;
        if (text != null) {
          final matches = ChannelShare.findAll(text);
          if (matches.isNotEmpty) {
            clipboardChannel = matches.first.channel;
          } else if (WebChannelImport.isSupportedUrl(text.trim())) {
            // A supported URL is imported just like a dropped URL.
            clipboardUrl = text.trim();
          }
        }
      } catch (_) {
        // Clipboard may be unavailable on some platforms; just omit "Paste".
      }
    }
    if (!mounted) return;

    // Enable "Paste" when the clipboard holds a supported URL, or a shared
    // channel token whose content differs from what is already stored in this
    // slot. The channel-share token does not carry the slot id, so compare by
    // re-encoding both channels: an identical channel produces an identical
    // token.
    bool pasteEnabled =
        widget.deviceId > 0 &&
        (clipboardChannel != null || clipboardUrl != null);
    if (pasteEnabled && clipboardChannel != null) {
      if (ChannelShare.encode(clipboardChannel) ==
          ChannelShare.encode(channel)) {
        pasteEnabled = false;
      }
    }

    final value = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        position & const Size(40, 40),
        Offset.zero & overlay.size,
      ),
      items: [
        const PopupMenuItem<String>(value: 'show', child: Text('Edit...')),
        PopupMenuItem<String>(
          value: 'setA',
          enabled: isVfo
              ? !_isKeypadVfoActive && _canOpenVfoDialog
              : channel.channelId != selectedChannelA,
          child: const Text('Set VFO A'),
        ),
        PopupMenuItem<String>(
          value: 'setB',
          enabled: !isVfo && channel.channelId != selectedChannelB,
          child: const Text('Set VFO B'),
        ),
        if (_isConnected &&
            (isVfo || channel.rxFreq > 0) &&
            widget.sdrTuner?.call() != null)
          PopupMenuItem<String>(
            value: 'showInSdr',
            enabled: channel.rxFreq > 0,
            child: Text(AppLocalizations.of(context).sdrShowChannel),
          ),
        const PopupMenuDivider(),
        // Copying an empty (unprogrammed) channel makes no sense.
        PopupMenuItem<String>(
          value: 'copy',
          enabled: channel.rxFreq > 0,
          child: const Text('Copy'),
        ),
        PopupMenuItem<String>(
          value: 'paste',
          enabled: pasteEnabled,
          child: const Text('Paste'),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<String>(
          value: 'showAll',
          child: Row(
            children: [
              if (_showAllChannels)
                const Icon(Icons.check, size: 18)
              else
                const SizedBox(width: 18),
              const SizedBox(width: 8),
              const Flexible(child: Text('Show All Channels')),
            ],
          ),
        ),
      ],
    );

    if (value == null || !mounted) return;
    switch (value) {
      case 'show':
        if (isVfo) {
          showVfoFrequencyDialog(
            context,
            deviceId: widget.deviceId,
            preferVfoSlot: true,
          );
        } else {
          _showChannelDetails(channel.channelId);
        }
        break;
      case 'setA':
        if (isVfo) {
          _enterKeypadVfo();
        } else {
          _setChannelA(channel.channelId);
        }
        break;
      case 'setB':
        _setChannelB(channel.channelId);
        break;
      case 'showInSdr':
        final frequency = !isVfo && !channel.txDisable && channel.txFreq > 0
            ? (channel.rxFreq + channel.txFreq) ~/ 2
            : channel.rxFreq;
        if (_isConnected) widget.sdrTuner?.call()?.call(frequency);
        break;
      case 'copy':
        _copyChannel(channel);
        break;
      case 'paste':
        if (!pasteEnabled) break;
        if (clipboardChannel != null) {
          _onChannelDroppedOnSlot(clipboardChannel, channel.channelId);
        } else if (clipboardUrl != null) {
          _importChannelFromUrl(clipboardUrl, channel.channelId);
        }
        break;
      case 'showAll':
        // Toggle the shared ShowAllChannels state via the DataBroker so the
        // main menu "All Channels" item stays in sync.
        final newValue = !_showAllChannels;
        _broker.dispatch(
          deviceId: 0,
          name: 'ShowAllChannels',
          data: newValue ? 1 : 0,
        );
        break;
    }
  }

  /// Encodes [channel] as a channel-share token and copies it to the clipboard
  /// so it can be pasted into another radio slot or into a chat message.
  void _copyChannel(radio.RadioChannelInfo channel) {
    final token = ChannelShare.encode(channel);
    Clipboard.setData(ClipboardData(text: token));
    if (!mounted) return;
    final name = channel.name.isNotEmpty
        ? channel.name
        : 'Channel ${channel.channelId + 1}';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied "$name" to the clipboard'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.deviceId == echoLinkDeviceId) {
      return Container(
        color: const Color(0xFF808080), // 50% gray
        child: _buildEchoLinkPanel(),
      );
    }
    if (widget.deviceId == allStarDeviceId) {
      return Container(
        color: const Color(0xFF808080), // 50% gray
        child: _buildAllStarPanel(),
      );
    }
    return Container(
      color: const Color(0xFF808080), // 50% gray
      child: _buildRadioDisplayWithChannels(),
    );
  }

  void _loadSdrInfo(Object? data) {
    if (data is! Map<Object?, Object?>) return;
    _sdrInfo = data;
    _currentState = switch (data['status']) {
      final String status => status,
      _ => null,
    };
    _sdrChannels = SdrFmChannel.decode(data['channels']) ?? const [];
  }

  int? get _sdrCenterFrequency => switch (_sdrInfo['frequency']) {
    final int frequency => frequency,
    _ => null,
  };

  String? get _sdrError => switch (_sdrInfo['error']) {
    final String error when error.isNotEmpty => error,
    _ => null,
  };

  SdrFmChannel? get _selectedSdrChannel => _sdrChannels
      .where((channel) => channel.id == _sdrInfo['selectedId'])
      .firstOrNull;

  String _formatSdrFrequency(int hz) {
    final format = NumberFormat(
      '0.000###',
      Localizations.localeOf(context).toString(),
    );
    return '${format.format(hz / 1000000)} MHz';
  }

  void _sdrCommand(String action, [Map<String, Object?> values = const {}]) {
    _broker.dispatch(
      deviceId: 1,
      name: sdrRadioCommand,
      data: {'action': action, ...values},
      store: false,
    );
  }

  void _saveSdrChannels(Iterable<SdrFmChannel> channels) =>
      _sdrCommand('saveChannels', {
        'channels': [for (final channel in channels) channel.toJson()],
      });

  Future<void> _reorderChannels<T>({
    required List<T> Function() readChannels,
    required Object Function(T) channelKey,
    required ({String title, String subtitle}) Function(T) describe,
    required void Function(List<T>) save,
  }) async {
    final deviceId = widget.deviceId;
    final channels = readChannels();
    final keys = channels.map(channelKey).toList();
    final labels = channels.map(describe).toList();
    final order = await showDialog<List<int>>(
      context: context,
      builder: (context) => ReorderChannelsDialog(channels: labels),
    );
    if (!mounted || order == null || widget.deviceId != deviceId) return;
    // Apply the order to the live records so edits made while open are kept.
    final current = readChannels();
    if (!listEquals(keys, current.map(channelKey).toList())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).radioReorderChanged)),
      );
      return;
    }
    save([for (final index in order) current[index]]);
  }

  Future<void> _editSdrChannel({
    SdrFmChannel? channel,
    SdrFmChannel? draft,
  }) async {
    final edited = await showSdrFmChannelEditorDialog(
      context,
      channel: channel ?? draft,
      seedFrequency: _sdrCenterFrequency ?? 145000000,
    );
    if (!mounted || edited == null || !_isSdr) return;
    if (channel != null) {
      _saveSdrChannels(
        _sdrChannels.map(
          (existing) => existing.id == channel.id ? edited : existing,
        ),
      );
      return;
    }
    var id = DateTime.now().millisecondsSinceEpoch;
    while (_sdrChannels.any((existing) => existing.id == id)) {
      id++;
    }
    _saveSdrChannels([
      ..._sdrChannels,
      SdrFmChannel(
        id: id,
        frequency: edited.frequency,
        name: edited.name,
        wide: edited.wide,
        usage: edited.usage,
        squelch: edited.squelch,
        enabled: edited.enabled,
      ),
    ]);
  }

  bool _canImportSdrChannel(radio.RadioChannelInfo channel) =>
      channel.rxMod == radio.RadioModulationType.fm &&
      channel.rxFreq > 0 &&
      channel.rxFreq <= 0xffffffff;

  void _reportSdrImportError(String reason) {
    _broker.logError('SDR radio: $reason');
    if (!mounted || !_isSdr) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).sdrInvalidValue)),
    );
  }

  Future<void> _importSdrChannel(radio.RadioChannelInfo channel) async {
    if (!_isSdr) return;
    if (!_canImportSdrChannel(channel)) {
      _reportSdrImportError('Shared channel has invalid FM RX settings.');
      return;
    }
    await _editSdrChannel(
      draft: SdrFmChannel(
        id: 0,
        frequency: channel.rxFreq,
        name: channel.name.trim(),
        wide: channel.bandwidth == radio.RadioBandwidthType.wide,
        usage: SdrFmUsage.voice,
        squelch: 2,
        enabled: true,
      ),
    );
  }

  Future<void> _pasteSdrChannel() async {
    final ClipboardData? data;
    try {
      data = await Clipboard.getData(Clipboard.kTextPlain);
    } on PlatformException catch (error) {
      _reportSdrImportError('Could not read the clipboard: $error');
      return;
    }
    if (!mounted || !_isSdr) return;
    final matches = ChannelShare.findAll(data?.text ?? '');
    final channel = matches
        .map((match) => match.channel)
        .where(_canImportSdrChannel)
        .firstOrNull;
    if (channel == null) {
      _reportSdrImportError('Clipboard does not contain a shared FM channel.');
      return;
    }
    await _importSdrChannel(channel);
  }

  Future<void> _showSdrChannelMenu(
    Offset position, [
    SdrFmChannel? channel,
  ]) async {
    final l10n = AppLocalizations.of(context);
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final selected = await showMenu<_SdrChannelAction>(
      context: context,
      position: RelativeRect.fromRect(
        position & const Size(40, 40),
        Offset.zero & overlay.size,
      ),
      items: [
        if (channel != null) ...[
          CheckedPopupMenuItem(
            value: _SdrChannelAction.toggleEnabled,
            checked: channel.enabled,
            child: Text(l10n.sdrFmEnabled),
          ),
          PopupMenuItem(
            value: _SdrChannelAction.edit,
            child: Text(l10n.commonEdit),
          ),
          PopupMenuItem(
            value: _SdrChannelAction.reorder,
            child: Text(l10n.radioReorder),
          ),
          PopupMenuItem(
            value: _SdrChannelAction.delete,
            child: Text(l10n.commonDelete),
          ),
        ],
        PopupMenuItem(
          value: _SdrChannelAction.paste,
          child: Text(MaterialLocalizations.of(context).pasteButtonLabel),
        ),
      ],
    );
    if (!mounted || !_isSdr) return;
    switch ((selected, channel)) {
      case (_SdrChannelAction.paste, _):
        await _pasteSdrChannel();
      case (_SdrChannelAction.edit, final SdrFmChannel channel):
        await _editSdrChannel(channel: channel);
      case (_SdrChannelAction.delete, final SdrFmChannel channel):
        _saveSdrChannels(
          _sdrChannels.where((existing) => existing.id != channel.id),
        );
      case (_SdrChannelAction.toggleEnabled, final SdrFmChannel channel):
        _sdrCommand('setEnabled', {
          'id': channel.id,
          'enabled': !channel.enabled,
        });
      case (_SdrChannelAction.reorder, SdrFmChannel()):
        await _reorderChannels<SdrFmChannel>(
          readChannels: () => _sdrChannels,
          channelKey: (channel) => channel.id,
          describe: (channel) => (
            title: channel.name,
            subtitle: _formatSdrFrequency(channel.frequency),
          ),
          save: _saveSdrChannels,
        );
      default:
        break;
    }
  }

  Widget _buildSdrChannelsPanel(double maxHeight, {bool fill = false}) {
    if (maxHeight <= 0) return const SizedBox.shrink();
    final palette = ChannelPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final channels = _sdrChannels;
    final entries = _sdrInfo['channels'];
    final selectedId = _sdrInfo['selectedId'];
    final rowCount = (channels.length + 3) ~/ 3;
    final tileHeight = fill ? 44.0 : (maxHeight / rowCount).clamp(40.0, 50.0);
    final grid = SizedBox(
      height: fill ? maxHeight : math.min(maxHeight, tileHeight * rowCount),
      child: ColoredBox(
        color: palette.base,
        child: GridView.builder(
          padding: EdgeInsets.zero,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisExtent: tileHeight,
          ),
          itemCount: channels.length + 1,
          itemBuilder: (context, index) {
            if (index == channels.length) {
              return _buildAddChannelTile(
                _editSdrChannel,
                tooltip: l10n.commonAdd,
                onContextMenu: _showSdrChannelMenu,
              );
            }
            final channel = channels[index];
            final entry = entries is List ? entries[index] : null;
            final stateName = switch (entry) {
              {'state': final String name} => name,
              _ => null,
            };
            final state = SdrFmState.values
                .where((state) => state.name == stateName)
                .firstOrNull;
            final inRange = switch (state) {
              SdrFmState.capacity ||
              SdrFmState.squelched ||
              SdrFmState.listening => true,
              _ => false,
            };
            final tile = GestureDetector(
              onTap: () => _sdrCommand('select', {'id': channel.id}),
              onDoubleTap: () => _editSdrChannel(channel: channel),
              onSecondaryTapDown: (d) =>
                  _showSdrChannelMenu(d.globalPosition, channel),
              onLongPressStart: (d) =>
                  _showSdrChannelMenu(d.globalPosition, channel),
              child: _buildChannelTileFace(
                label: channel.name,
                frequency: _formatSdrFrequency(channel.frequency),
                background: channel.id == selectedId
                    ? palette.selected
                    : channel.enabled && inRange
                    ? palette.channelB
                    : palette.base,
              ),
            );
            if (state == null) return tile;
            return Tooltip(
              message: sdrFmStateLabel(l10n, state),
              triggerMode: TooltipTriggerMode.manual,
              child: tile,
            );
          },
        ),
      ),
    );
    return DragTarget<radio.RadioChannelInfo>(
      onAcceptWithDetails: (details) => _importSdrChannel(details.data),
      builder: (context, candidates, _) => Container(
        foregroundDecoration: candidates.isEmpty
            ? null
            : BoxDecoration(
                border: Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 2,
                ),
              ),
        child: grid,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // EchoLink panel
  // ---------------------------------------------------------------------------

  bool get _echoLinkOnline =>
      _echoLinkState == 'Online' ||
      _echoLinkState == 'Connecting' ||
      _echoLinkState == 'Connected';

  bool get _echoLinkInQso => _echoLinkState == 'Connected';

  void _echoLinkDispatch(String name, {Object? data}) {
    _broker.dispatch(
      deviceId: echoLinkDeviceId,
      name: name,
      data: data,
      store: false,
    );
  }

  void _toggleEchoLinkOnline() {
    setState(() => _echoLinkBusy = true);
    _echoLinkDispatch(
      _echoLinkOnline ? 'EchoLinkGoOffline' : 'EchoLinkGoOnline',
    );
  }

  void _connectEchoLinkStation(StationData station) {
    // Dispatch the connect command FIRST. DataBroker delivery is synchronous
    // and re-entrant: when switching from another station that is still
    // connecting (or in a QSO), the manager tears that down first, which
    // briefly republishes State='Online'. That transient would clear a
    // pending-connect target set beforehand (see _onEchoLinkEvent), leaving the
    // tile un-highlighted. Setting the pending target AFTER the dispatch — once
    // the state has settled on 'Connecting' — makes the highlight reliable.
    _echoLinkDispatch(
      'EchoLinkConnect',
      data: <String, Object?>{
        'Callsign': station.callsign,
        'Description': station.description,
        'Status': station.status.name,
        'Time': station.time,
        'Id': station.id,
        'Ip': station.ip,
      },
    );
    if (!mounted) return;
    setState(() => _echoLinkPendingConnect = station);
  }

  // ---------------------------------------------------------------------------
  // AllStarLink panel (device 202)
  // ---------------------------------------------------------------------------

  bool get _allStarInCall => _allStarState == 'Connected';
  bool get _allStarConnecting => _allStarState == 'Connecting';

  bool get _allStarOnline =>
      _allStarState == 'Online' ||
      _allStarState == 'Connecting' ||
      _allStarState == 'Connected';

  void _allStarDispatch(String name, {Object? data}) {
    _broker.dispatch(
      deviceId: allStarDeviceId,
      name: name,
      data: data,
      store: false,
    );
  }

  bool _isSameAllStarNode(Map<String, Object?>? a, Map<String, Object?>? b) {
    if (a == null || b == null) return false;
    return (a['NodeNumber']?.toString() ?? '') ==
            (b['NodeNumber']?.toString() ?? '') &&
        (a['Host']?.toString() ?? '') == (b['Host']?.toString() ?? '');
  }

  void _connectAllStarNode(Map<String, Object?> node) {
    if (_isSameAllStarNode(node, _allStarConnectedNode) &&
        (_allStarInCall || _allStarConnecting)) {
      _allStarDispatch('AllStarDisconnect');
      return;
    }
    _allStarDispatch('AllStarConnect', data: node);
  }

  Widget _buildAllStarPanel() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxHeight = constraints.maxHeight;
        const double imageWidth = _kFixedImageWidth;
        final double leftMargin = (constraints.maxWidth - imageWidth) / 2;
        final double scaledImageHeight = imageWidth * _kImageAspectRatio;
        final double displayPanelTop = scaledImageHeight * _kDisplayTop;

        final double maxTopCrop = (displayPanelTop - 18 - 6).clamp(
          0.0,
          double.infinity,
        );
        final double topCrop = (_kCropStartHeight - maxHeight).clamp(
          0.0,
          maxTopCrop,
        );

        final double rssiTop =
            scaledImageHeight * (_kDisplayTop + _kDisplayHeight) +
            2 -
            50 -
            topCrop;
        final double maxPanelTop = rssiTop + 6 + 24;
        final double maxPanelHeight = maxHeight - maxPanelTop;

        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // Radio background image (same artwork as a physical radio).
            Positioned(
              top: -topCrop,
              left: leftMargin,
              width: _kFixedImageWidth,
              height: scaledImageHeight,
              child: Image.asset(
                'assets/images/Radio.png',
                fit: BoxFit.fitWidth,
                alignment: Alignment.topCenter,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: Colors.grey.shade800,
                  child: const Center(
                    child: Icon(Icons.radio, size: 100, color: Colors.white54),
                  ),
                ),
              ),
            ),
            // LCD display.
            Positioned(
              left:
                  leftMargin +
                  (_kFixedImageWidth * _kDisplayLeft) +
                  _kDisplayLeftOffset,
              top: scaledImageHeight * _kDisplayTop - topCrop,
              width: _kFixedImageWidth * _kDisplayWidth,
              child: _buildAllStarDisplayPanel(),
            ),
            // "AllStarLink" name with dropdown to switch radios.
            Positioned(
              left: leftMargin + 4,
              width: _kFixedImageWidth,
              top:
                  scaledImageHeight * _kFriendlyNameTop +
                  _kFriendlyNameTopOffset -
                  topCrop,
              child: Center(child: _buildRadioNameSwitcher('AllStarLink')),
            ),
            // RSSI / Transmit bar: red while transmitting, green (rising with
            // the received audio level) while receiving. Same look as a radio.
            if (_allStarInCall && (_allStarTransmitting || _allStarRxLevel > 0))
              Positioned(
                left:
                    leftMargin +
                    (_kFixedImageWidth * _kDisplayLeft) +
                    _kDisplayLeftOffset,
                top: rssiTop,
                width: _kFixedImageWidth * _kDisplayWidth,
                height: 6,
                child: _allStarTransmitting
                    ? Container(color: Colors.red)
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(1),
                        child: LinearProgressIndicator(
                          value: _allStarRxLevel,
                          backgroundColor: _displayBgColor,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Colors.green,
                          ),
                        ),
                      ),
              ),
            // Bottom panel: Connect button when offline, channels otherwise.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _allStarOnline
                  ? _buildAllStarChannelsPanel(
                      constraints.maxWidth,
                      maxPanelHeight,
                    )
                  : _buildAllStarConnectPanel(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRadioNameSwitcher(String name) {
    final text = Text(
      name,
      style: TextStyle(
        color: Colors.grey.shade500,
        fontSize: 14,
        fontWeight: FontWeight.w400,
      ),
    );
    if (_connectedRadios().length < 2) return text;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => _showRadioSelectionMenu(context, d.globalPosition),
        onSecondaryTapDown: (d) =>
            _showRadioSelectionMenu(context, d.globalPosition),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            text,
            Icon(Icons.arrow_drop_down, size: 18, color: Colors.grey.shade500),
          ],
        ),
      ),
    );
  }

  /// LCD panel styled like the radio display: VFO A shows the connected node,
  /// VFO B is blank, and the bottom-right shows the "Internet" mode label. When
  /// not in a call it shows a centered "Disconnected"/"Connecting" message.
  Widget _buildAllStarDisplayPanel() {
    if (!_allStarInCall) {
      final l10n = AppLocalizations.of(context);
      final String centerText = _allStarConnecting
          ? l10n.stateConnecting
          : l10n.stateDisconnected;
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _displayBgColor,
          borderRadius: BorderRadius.circular(2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              centerText,
              style: const TextStyle(
                color: Color(0xFFD3D3D3),
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final Color aColor = _activeVfoColor;
    final AllStarNode node = AllStarNode.fromMap(
      _allStarConnectedNode ?? const {},
    );
    final String aLabel = node.name.isNotEmpty ? node.name : node.nodeNumber;
    final String aSub = node.effectiveHost;
    final int? nodeNumber = int.tryParse(node.nodeNumber);

    Widget vfoBlock(String label, String sub, Color color) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 32,
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: vfoLabelTextStyle.copyWith(color: color),
                ),
              ),
            ),
          ),
          Text(sub, style: TextStyle(color: color, fontSize: 10)),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: _displayBgColor,
        borderRadius: BorderRadius.circular(2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Transform.translate(
            offset: const Offset(0, -20),
            child: vfoBlock(aLabel, aSub, aColor),
          ),
          Transform.translate(
            offset: const Offset(0, -14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: Container(height: 1, color: const Color(0xFF999999)),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -14),
            child: vfoBlock('', '', aColor),
          ),
          Transform.translate(
            offset: const Offset(0, -12),
            child: _buildAllStarBottomRow(nodeNumber),
          ),
        ],
      ),
    );
  }

  /// Bottom row of the AllStarLink LCD: the connected node number on the left
  /// (gray) and the "Internet" mode label on the right.
  Widget _buildAllStarBottomRow(int? nodeNumber) {
    final style = TextStyle(color: Colors.grey.shade500, fontSize: 10);
    return Row(
      children: [
        if (nodeNumber != null) Text('#$nodeNumber', style: style),
        const Spacer(),
        Text('Internet', style: style, textAlign: TextAlign.right),
      ],
    );
  }

  /// The "Connect" button shown (in place of the channels) while AllStarLink is
  /// offline, mirroring the radio's Connect button.
  Widget _buildAllStarConnectPanel() {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(8),
      child: SizedBox(
        width: double.infinity,
        height: 44,
        child: ElevatedButton(
          onPressed: () => _allStarDispatch('AllStarGoOnline'),
          style: ElevatedButton.styleFrom(
            backgroundColor: scheme.surface,
            foregroundColor: scheme.onSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          child: Text(
            _allStarConnecting ? l10n.stateConnecting : l10n.commonConnect,
          ),
        ),
      ),
    );
  }

  /// Channel grid shown below the radio, styled like the EchoLink favorites.
  /// Shows the saved AllStarLink nodes plus a trailing "add" tile.
  Widget _buildAllStarChannelsPanel(double panelWidth, double maxHeight) {
    final nodes = _allStarNodes;
    final int itemCount = nodes.length + 1; // trailing add tile

    final int rowCount = ((itemCount + 2) ~/ 3);
    double blockHeight = maxHeight / rowCount;
    if (blockHeight > 50) blockHeight = 50;
    if (blockHeight <= 0) blockHeight = 44;
    final double panelHeight = blockHeight * rowCount;

    double childAspectRatio = (panelWidth / 3) / blockHeight;
    if (!childAspectRatio.isFinite || childAspectRatio <= 0) {
      childAspectRatio = 1.0;
    }

    return Container(
      width: panelWidth,
      height: panelHeight,
      color: ChannelPalette.of(context).base,
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: childAspectRatio,
          crossAxisSpacing: 0,
          mainAxisSpacing: 0,
        ),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          if (index < nodes.length) {
            return _buildAllStarNodeTile(nodes[index]);
          }
          return _buildAddChannelTile(_addAllStarNodeViaDialog);
        },
      ),
    );
  }

  Widget _buildAddChannelTile(
    VoidCallback onTap, {
    String? tooltip,
    ValueChanged<Offset>? onContextMenu,
  }) {
    final palette = ChannelPalette.of(context);
    final tile = GestureDetector(
      onTap: onTap,
      onSecondaryTapDown: onContextMenu == null
          ? null
          : (details) => onContextMenu(details.globalPosition),
      onLongPressStart: onContextMenu == null
          ? null
          : (details) => onContextMenu(details.globalPosition),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: palette.base,
          borderRadius: BorderRadius.circular(2),
          border: Border.all(color: palette.border, width: 0.5),
        ),
        child: Center(
          child: Icon(Icons.add, size: 20, color: palette.onChannelSecondary),
        ),
      ),
    );
    return tooltip == null ? tile : Tooltip(message: tooltip, child: tile);
  }

  Widget _buildAllStarNodeTile(Map<String, Object?> node) {
    final palette = ChannelPalette.of(context);
    final bool isConnected =
        _isSameAllStarNode(node, _allStarConnectedNode) && _allStarInCall;
    final bool isConnecting =
        _isSameAllStarNode(node, _allStarConnectedNode) && _allStarConnecting;
    final bool highlighted = isConnected || isConnecting;

    final Color dotColor = highlighted
        ? Colors.lightBlueAccent
        : palette.border;
    final Color bgColor = highlighted ? palette.selected : palette.base;

    final String name = _allStarNodeLabel(node);
    final String number = node['NodeNumber']?.toString() ?? '';

    return GestureDetector(
      onTap: () => _connectAllStarNode(node),
      onSecondaryTapDown: (d) => _showAllStarNodeMenu(d.globalPosition, node),
      onLongPressStart: (d) => _showAllStarNodeMenu(d.globalPosition, node),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(2),
          border: Border.all(color: palette.border, width: 0.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: Text(
                    name,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: palette.onChannel,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (number.isNotEmpty)
              Text(
                '#$number',
                style: TextStyle(
                  fontSize: 9,
                  color: palette.onChannelSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    );
  }

  // --- AllStarLink channel management (persisted on device 0) --------------

  String _allStarNodeLabel(Map<String, Object?> node) =>
      node['Name']?.toString().isNotEmpty == true
      ? node['Name'].toString()
      : (node['NodeNumber']?.toString() ?? '?');

  Future<void> _addAllStarNodeViaDialog() async {
    final AllStarNode? node = await showAllStarNodeDialog(context);
    if (node == null || !mounted) return;
    final next = <Map<String, Object?>>[..._allStarNodes, node.toMap()];
    _persistAllStarNodes(next);
  }

  Future<void> _editAllStarNode(Map<String, Object?> node) async {
    final AllStarNode? edited = await showAllStarNodeDialog(
      context,
      existing: AllStarNode.fromMap(node),
    );
    if (edited == null || !mounted) return;
    final next = _allStarNodes
        .map((n) => _isSameAllStarNode(n, node) ? edited.toMap() : n)
        .toList();
    _persistAllStarNodes(next);
  }

  void _removeAllStarNode(Map<String, Object?> node) {
    final next = _allStarNodes
        .where((n) => !_isSameAllStarNode(n, node))
        .toList();
    _persistAllStarNodes(next);
  }

  /// Writes the channel list to device 0 (persisted). The AllStarManager watches
  /// this key and republishes it as the device-202 `NodeList` the panel shows.
  void _persistAllStarNodes(List<Map<String, Object?>> nodes) {
    _broker.dispatch(
      deviceId: 0,
      name: allStarNodesKey,
      data: nodes,
      store: true,
    );
  }

  Future<void> _showAllStarNodeMenu(
    Offset globalPosition,
    Map<String, Object?> node,
  ) async {
    final l10n = AppLocalizations.of(context);
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        globalPosition & const Size(40, 40),
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem<String>(
          value: 'edit',
          child: Text(l10n.settingsAllStarEditNode),
        ),
        PopupMenuItem<String>(
          value: 'reorder',
          child: Text(l10n.radioReorder),
        ),
        PopupMenuItem<String>(
          value: 'remove',
          child: Text(l10n.settingsAllStarDeleteNode),
        ),
      ],
    );
    if (!mounted || widget.deviceId != allStarDeviceId) return;
    if (selected == 'reorder') {
      await _reorderChannels<Map<String, Object?>>(
        readChannels: () => _allStarNodes,
        channelKey: (node) => (node['NodeNumber'], node['Host']),
        describe: (node) => (
          title: _allStarNodeLabel(node),
          subtitle: switch (node['NodeNumber']?.toString() ?? '') {
            '' => '',
            final number => '#$number',
          },
        ),
        save: _persistAllStarNodes,
      );
    } else if (selected == 'edit') {
      _editAllStarNode(node);
    } else if (selected == 'remove') {
      _removeAllStarNode(node);
    }
  }

  Widget _buildEchoLinkPanel() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxHeight = constraints.maxHeight;
        const double imageWidth = _kFixedImageWidth;
        final double leftMargin = (constraints.maxWidth - imageWidth) / 2;
        final double scaledImageHeight = imageWidth * _kImageAspectRatio;
        final double displayPanelTop = scaledImageHeight * _kDisplayTop;

        final double maxTopCrop = (displayPanelTop - 18 - 6).clamp(
          0.0,
          double.infinity,
        );
        final double topCrop = (_kCropStartHeight - maxHeight).clamp(
          0.0,
          maxTopCrop,
        );

        final double rssiTop =
            scaledImageHeight * (_kDisplayTop + _kDisplayHeight) +
            2 -
            50 -
            topCrop;
        final double maxPanelTop = rssiTop + 6 + 24;
        final double maxPanelHeight = maxHeight - maxPanelTop;

        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // Radio background image (same artwork as a physical radio).
            Positioned(
              top: -topCrop,
              left: leftMargin,
              width: _kFixedImageWidth,
              height: scaledImageHeight,
              child: Image.asset(
                'assets/images/Radio.png',
                fit: BoxFit.fitWidth,
                alignment: Alignment.topCenter,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: Colors.grey.shade800,
                  child: const Center(
                    child: Icon(Icons.radio, size: 100, color: Colors.white54),
                  ),
                ),
              ),
            ),
            // LCD display.
            Positioned(
              left:
                  leftMargin +
                  (_kFixedImageWidth * _kDisplayLeft) +
                  _kDisplayLeftOffset,
              top: scaledImageHeight * _kDisplayTop - topCrop,
              width: _kFixedImageWidth * _kDisplayWidth,
              child: _buildEchoLinkDisplayPanel(),
            ),
            // "EchoLink" name with dropdown to switch radios.
            Positioned(
              left: leftMargin + 4,
              width: _kFixedImageWidth,
              top:
                  scaledImageHeight * _kFriendlyNameTop +
                  _kFriendlyNameTopOffset -
                  topCrop,
              child: Center(child: _buildRadioNameSwitcher('EchoLink')),
            ),
            // RSSI / Transmit bar: red while transmitting, green (rising with
            // the received audio level) while receiving. Same look as a radio.
            if (_echoLinkInQso &&
                (_echoLinkTransmitting || _echoLinkRxLevel > 0))
              Positioned(
                left:
                    leftMargin +
                    (_kFixedImageWidth * _kDisplayLeft) +
                    _kDisplayLeftOffset,
                top: rssiTop,
                width: _kFixedImageWidth * _kDisplayWidth,
                height: 6,
                child: _echoLinkTransmitting
                    ? Container(color: Colors.red)
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(1),
                        child: LinearProgressIndicator(
                          value: _echoLinkRxLevel,
                          backgroundColor: _displayBgColor,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Colors.green,
                          ),
                        ),
                      ),
              ),
            // Bottom panel: Go Online button when offline, favorites otherwise.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _echoLinkOnline
                  ? _buildEchoLinkFavoritesPanel(
                      constraints.maxWidth,
                      maxPanelHeight,
                    )
                  : _buildEchoLinkOnlinePanel(),
            ),
          ],
        );
      },
    );
  }

  /// LCD panel styled like the radio display: VFO A shows "EchoLink" + online
  /// state, VFO B shows the station currently in QSO, and the bottom-right shows
  /// the "Internet" mode label.
  Widget _buildEchoLinkDisplayPanel() {
    final bool inQso = _echoLinkInQso;

    // When not connected to a station, mirror the physical radio's LCD which
    // shows a centered "Disconnected" (or "Connecting...") message instead of
    // the VFO layout. The node number and "Internet" label are only shown once
    // connected, so nothing but the status text appears here.
    if (!inQso) {
      final l10n = AppLocalizations.of(context);
      final bool connecting = _echoLinkState == 'Connecting';
      final String centerText = connecting
          ? l10n.stateConnecting
          : l10n.stateDisconnected;
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _displayBgColor,
          borderRadius: BorderRadius.circular(2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              centerText,
              style: const TextStyle(
                color: Color(0xFFD3D3D3),
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    // Connected to a station: VFO A shows the station info in yellow and VFO B
    // is left blank.
    final Color aColor = _activeVfoColor;
    final StationData? station = _echoLinkConnected;
    final String aLabel = station?.callsign ?? '';
    final String aSub = station?.description ?? '';
    final int? nodeNumber = (station != null && station.id > 0)
        ? station.id
        : null;

    Widget vfoBlock(String label, String sub, Color color) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 32,
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: vfoLabelTextStyle.copyWith(color: color),
                ),
              ),
            ),
          ),
          Text(sub, style: TextStyle(color: color, fontSize: 10)),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: _displayBgColor,
        borderRadius: BorderRadius.circular(2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Transform.translate(
            offset: const Offset(0, -20),
            child: vfoBlock(aLabel, aSub, aColor),
          ),
          Transform.translate(
            offset: const Offset(0, -14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: Container(height: 1, color: const Color(0xFF999999)),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -14),
            child: vfoBlock('', '', aColor),
          ),
          Transform.translate(
            offset: const Offset(0, -12),
            child: _buildEchoLinkBottomRow(nodeNumber),
          ),
        ],
      ),
    );
  }

  /// Bottom row of the EchoLink LCD: the connected/connecting channel's node
  /// number on the left (gray) and the "Internet" mode label on the right,
  /// mirroring the physical radio's display.
  Widget _buildEchoLinkBottomRow(int? nodeNumber) {
    final style = TextStyle(color: Colors.grey.shade500, fontSize: 10);
    return Row(
      children: [
        if (nodeNumber != null) Text('#$nodeNumber', style: style),
        const Spacer(),
        Text('Internet', style: style, textAlign: TextAlign.right),
      ],
    );
  }

  /// The "Connect" button shown (in place of the favorites) while EchoLink is
  /// offline, mirroring the radio's Connect button.
  Widget _buildEchoLinkOnlinePanel() {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(8),
      child: SizedBox(
        width: double.infinity,
        height: 44,
        child: ElevatedButton(
          onPressed: _echoLinkBusy ? null : _toggleEchoLinkOnline,
          style: ElevatedButton.styleFrom(
            backgroundColor: scheme.surface,
            foregroundColor: scheme.onSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          child: Text(
            _echoLinkState == 'Connecting'
                ? l10n.stateConnecting
                : l10n.commonConnect,
          ),
        ),
      ),
    );
  }

  /// Favorites grid shown below the radio, styled like the channel tiles. Shows
  /// the saved favorite stations plus a trailing "add" tile.
  Widget _buildEchoLinkFavoritesPanel(double panelWidth, double maxHeight) {
    final favorites = _echoLinkFavorites;
    final bool canAdd = favorites.length < _kMaxEchoLinkFavorites;
    final int itemCount = favorites.length + (canAdd ? 1 : 0);
    if (itemCount == 0) return const SizedBox.shrink();

    final int rowCount = ((itemCount + 2) ~/ 3);
    double blockHeight = maxHeight / rowCount;
    if (blockHeight > 50) blockHeight = 50;
    if (blockHeight <= 0) blockHeight = 44;
    final double panelHeight = blockHeight * rowCount;

    double childAspectRatio = (panelWidth / 3) / blockHeight;
    if (!childAspectRatio.isFinite || childAspectRatio <= 0) {
      childAspectRatio = 1.0;
    }

    return Container(
      width: panelWidth,
      height: panelHeight,
      color: ChannelPalette.of(context).base,
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: childAspectRatio,
          crossAxisSpacing: 0,
          mainAxisSpacing: 0,
        ),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          if (index < favorites.length) {
            return _buildEchoLinkFavoriteTile(favorites[index]);
          }
          return _buildEchoLinkAddTile();
        },
      ),
    );
  }

  Widget _buildEchoLinkFavoriteTile(StationData favorite) {
    final palette = ChannelPalette.of(context);
    final live = _findEchoLinkStation(favorite.callsign);
    final StationStatus status = live?.status ?? StationStatus.unknown;
    final bool online = status == StationStatus.online;
    final bool busy = status == StationStatus.busy;
    final bool isConnected =
        _echoLinkConnected != null &&
        _echoLinkConnected!.callsign.toUpperCase() ==
            favorite.callsign.toUpperCase();
    // A connection attempt is in progress to this station: light it up as if
    // connected so the user knows a tap will cancel the pending connection.
    final bool isConnecting =
        _echoLinkPendingConnect != null &&
        _echoLinkPendingConnect!.callsign.toUpperCase() ==
            favorite.callsign.toUpperCase();
    final bool highlighted = isConnected || isConnecting;

    final Color dotColor = highlighted
        ? Colors.lightBlueAccent
        : busy
        ? Colors.orange
        : online
        ? Colors.green
        : palette.border;

    final Color bgColor = highlighted ? palette.selected : palette.base;
    final String description = favorite.description.isNotEmpty
        ? favorite.description
        : (live?.description ?? '');

    void onTap() {
      if (isConnected || isConnecting) {
        // Disconnect an active QSO, or cancel a connection still in progress.
        _echoLinkDispatch('EchoLinkDisconnect');
        setState(() => _echoLinkPendingConnect = null);
      } else if ((online || busy) && live != null) {
        _connectEchoLinkStation(live);
      } else {
        _echoLinkDispatch('EchoLinkRefreshStations');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${favorite.callsign} is not online.'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }

    return GestureDetector(
      onTap: onTap,
      onSecondaryTapDown: (d) =>
          _showEchoLinkFavoriteMenu(d.globalPosition, favorite, live),
      onLongPressStart: (d) =>
          _showEchoLinkFavoriteMenu(d.globalPosition, favorite, live),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(2),
          border: Border.all(color: palette.border, width: 0.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: Text(
                    favorite.callsign,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: palette.onChannel,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (description.isNotEmpty)
              Text(
                description,
                style: TextStyle(
                  fontSize: 9,
                  color: palette.onChannelSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEchoLinkAddTile() {
    final palette = ChannelPalette.of(context);
    return GestureDetector(
      onTap: _addEchoLinkFavoriteViaDialog,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: palette.base,
          borderRadius: BorderRadius.circular(2),
          border: Border.all(color: palette.border, width: 0.5),
        ),
        child: Center(
          child: Icon(Icons.add, size: 20, color: palette.onChannelSecondary),
        ),
      ),
    );
  }

  Future<void> _showEchoLinkFavoriteMenu(
    Offset globalPosition,
    StationData favorite,
    StationData? live,
  ) async {
    final l10n = AppLocalizations.of(context);
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final bool isConnected =
        _echoLinkConnected != null &&
        _echoLinkConnected!.callsign.toUpperCase() ==
            favorite.callsign.toUpperCase();
    final bool isConnecting =
        _echoLinkPendingConnect != null &&
        _echoLinkPendingConnect!.callsign.toUpperCase() ==
            favorite.callsign.toUpperCase();
    final bool canConnect =
        live != null &&
        (live.status == StationStatus.online ||
            live.status == StationStatus.busy);

    final selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        globalPosition & const Size(40, 40),
        Offset.zero & overlay.size,
      ),
      items: [
        if (isConnected || isConnecting)
          PopupMenuItem<String>(
            value: 'disconnect',
            child: Text(isConnecting ? 'Cancel connection' : 'Disconnect'),
          )
        else
          PopupMenuItem<String>(
            value: 'connect',
            enabled: canConnect,
            child: const Text('Connect'),
          ),
        PopupMenuItem<String>(
          value: 'reorder',
          child: Text(l10n.radioReorder),
        ),
        const PopupMenuItem<String>(
          value: 'remove',
          child: Text('Remove from favorites'),
        ),
      ],
    );

    if (!mounted || widget.deviceId != echoLinkDeviceId) return;
    if (selected == 'reorder') {
      await _reorderChannels<StationData>(
        readChannels: () => _echoLinkFavorites,
        channelKey: (station) => station.callsign.toUpperCase(),
        describe: (station) =>
            (title: station.callsign, subtitle: station.description),
        save: _saveEchoLinkFavorites,
      );
    } else if (selected == 'disconnect') {
      _echoLinkDispatch('EchoLinkDisconnect');
      setState(() => _echoLinkPendingConnect = null);
    } else if (selected == 'connect' && live != null) {
      _connectEchoLinkStation(live);
    } else if (selected == 'remove') {
      _removeEchoLinkFavorite(favorite);
    }
  }

  Future<void> _addEchoLinkFavoriteViaDialog() async {
    final station = await showEchoLinkChannelDialog(
      context,
      existingCallsigns: _echoLinkFavorites
          .map((f) => f.callsign.toUpperCase())
          .toSet(),
    );
    if (station != null) {
      _addEchoLinkFavorite(
        StationData(
          callsign: station.callsign,
          description: station.description,
          id: station.id,
        ),
      );
    }
  }

  Widget _buildRadioDisplayWithChannels() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxHeight = constraints.maxHeight;
        // Use fixed image width, centered in container.
        const double imageWidth = _kFixedImageWidth;
        final double leftMargin = (constraints.maxWidth - imageWidth) / 2;
        final double scaledImageHeight = imageWidth * _kImageAspectRatio;
        final double displayPanelTop = scaledImageHeight * _kDisplayTop;

        // Maximum amount we can crop off the top: bring the top edge to 6px
        // above the VFO A label. The VFO A label sits ~18px above the display
        // panel top (Transform.translate -20 + 2px container padding).
        final double maxTopCrop =
            (_isSdr
                    ? scaledImageHeight * _kFriendlyNameTop +
                          _kFriendlyNameTopOffset -
                          4
                    : displayPanelTop - 18 - 6)
                .clamp(0.0, double.infinity);

        // Decide compact mode (very limited height).
        final bool compact = maxHeight < _kCompactModeMaxHeight;

        // Progressive top crop based on available height.
        final double topCrop = compact
            ? maxTopCrop
            : (_kCropStartHeight - maxHeight).clamp(0.0, maxTopCrop);

        // RSSI bar position: just below GPS text (shifted up by the crop).
        final double rssiTop =
            scaledImageHeight * (_kDisplayTop + _kDisplayHeight) +
            2 -
            50 -
            topCrop;

        if (compact) {
          return _buildCompactLayout(
            constraints: constraints,
            leftMargin: leftMargin,
            scaledImageHeight: scaledImageHeight,
            topCrop: topCrop,
            rssiTop: rssiTop,
          );
        }

        // Maximum channels panel height (24 pixels below RSSI bar).
        final double maxChannelsPanelTop = rssiTop + 6 + 24;
        final double maxChannelsPanelHeight = maxHeight - maxChannelsPanelTop;

        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            ..._buildRadioLayers(
              leftMargin: leftMargin,
              scaledImageHeight: scaledImageHeight,
              topCrop: topCrop,
              rssiTop: rssiTop,
            ),
            // Bottom panel - connect button or channels panel (full width,
            // overlapping the radio image).
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildBottomPanel(
                constraints.maxWidth,
                maxChannelsPanelHeight,
              ),
            ),
            // Power toggle button in the upper-right corner.
            if (_isConnected)
              Positioned(top: 4, right: 4, child: _buildPowerToggleButton()),
          ],
        );
      },
    );
  }

  /// Builds the radio image, LCD display panel, friendly name and RSSI bar as
  /// a list of positioned layers. Everything is shifted up by [topCrop] so the
  /// decorative top of the radio (and the friendly name) is cropped away.
  List<Widget> _buildRadioLayers({
    required double leftMargin,
    required double scaledImageHeight,
    required double topCrop,
    required double rssiTop,
  }) {
    return [
      // Radio background image - fixed width, centered, cropped at the top.
      Positioned(
        top: -topCrop,
        left: leftMargin,
        width: _kFixedImageWidth,
        height: scaledImageHeight,
        child: Image.asset(
          'assets/images/Radio.png',
          fit: BoxFit.fitWidth,
          alignment: Alignment.topCenter,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              color: Colors.grey.shade800,
              child: const Center(
                child: Icon(Icons.radio, size: 100, color: Colors.white54),
              ),
            );
          },
        ),
      ),

      // Overlay the display panel on top of the radio LCD area.
      Positioned(
        left:
            leftMargin +
            (_kFixedImageWidth * _kDisplayLeft) +
            _kDisplayLeftOffset,
        // Raise the connected panel's top by 20px so the LCD rows sit within
        // the radio image's LCD cutout. The panel content (see
        // _buildDisplayPanel) uses plain layout with paint == layout, so every
        // row stays inside the panel's hit-test bounds and remains tappable.
        top:
            scaledImageHeight * _kDisplayTop -
            topCrop -
            (_isConnected ? 20 : 0),
        width: _kFixedImageWidth * _kDisplayWidth,
        child: _buildDisplayPanel(),
      ),

      // Friendly name overlay (above the display). Cropped away first when the
      // available height shrinks. When more than one radio is connected, tapping
      // or right-clicking the name opens a menu to switch the active radio.
      if (_isSdr || _friendlyName.isNotEmpty)
        Positioned(
          left: leftMargin + 4,
          width: _kFixedImageWidth,
          top:
              scaledImageHeight * _kFriendlyNameTop +
              _kFriendlyNameTopOffset -
              topCrop,
          child: Center(
            child: _buildRadioNameSwitcher(_isSdr ? 'SDR' : _friendlyName),
          ),
        ),

      // RSSI / Transmit bar.
      if (_isConnected &&
          (_rssi > 0 ||
              _isTransmitting ||
              (_audioPathActive && _audioPathRxLevel > 0)))
        Positioned(
          left:
              leftMargin +
              (_kFixedImageWidth * _kDisplayLeft) +
              _kDisplayLeftOffset,
          top: rssiTop,
          width: _kFixedImageWidth * _kDisplayWidth,
          height: 6,
          child: _isTransmitting
              ? Container(color: Colors.red)
              : ClipRRect(
                  borderRadius: BorderRadius.circular(1),
                  child: LinearProgressIndicator(
                    value: _audioPathActive ? _audioPathRxLevel : _rssi / 15,
                    backgroundColor: _displayBgColor,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.green,
                    ),
                  ),
                ),
        ),
    ];
  }

  /// Compact layout used when the available height is very small. Shows either
  /// the radio display or the channel list (filling the whole area), toggled
  /// via a small button in the top-right corner.
  Widget _buildCompactLayout({
    required BoxConstraints constraints,
    required double leftMargin,
    required double scaledImageHeight,
    required double topCrop,
    required double rssiTop,
  }) {
    final bool satellitePanel = _isConnected && _isSatelliteMode;
    final bool hasChannels =
        _isSdr || satellitePanel || (_isConnected && _hasVisibleChannels);
    final bool showChannels = hasChannels && _compactShowChannels;

    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        if (showChannels && _isSdr) ...[
          Positioned(
            top: 4,
            left: 0,
            right: 0,
            child: Center(child: _buildRadioNameSwitcher('SDR')),
          ),
          Positioned.fill(
            top: 36,
            child: _buildSdrChannelsPanel(
              constraints.maxHeight - 36,
              fill: true,
            ),
          ),
        ] else if (showChannels)
          Positioned.fill(
            child: satellitePanel
                ? _buildSatellitePanel(
                    constraints.maxWidth,
                    constraints.maxHeight,
                  )
                : _buildChannelsGridFull(
                    constraints.maxWidth,
                    constraints.maxHeight,
                  ),
          )
        else ...[
          ..._buildRadioLayers(
            leftMargin: leftMargin,
            scaledImageHeight: scaledImageHeight,
            topCrop: topCrop,
            rssiTop: rssiTop,
          ),
          // Connect button when disconnected (no channels to show).
          if (!_isConnected)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildConnectPanel(),
            ),
        ],
        // Toggle between the radio and the channels (only when channels exist).
        if (hasChannels)
          Positioned(top: 4, right: 4, child: _buildCompactToggleButton()),
        // Power toggle button, shifted left when the channels toggle is present.
        if (_isConnected)
          Positioned(
            top: 4,
            right: hasChannels ? 40 : 4,
            child: _buildPowerToggleButton(),
          ),
      ],
    );
  }

  /// Small circular button shown in the upper-right corner to power the radio
  /// on or off (sends SET_HT_ON_OFF via the broker).
  Widget _buildPowerToggleButton() {
    final l10n = AppLocalizations.of(context);
    return Tooltip(
      message: _isSdr ? l10n.commonDisconnect : l10n.radioPowerTooltip,
      child: Material(
        color: Colors.black54,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            if (_isSdr) {
              _sdrCommand('disconnect');
              return;
            }
            final next = !_powerOn;
            _broker.dispatch(
              deviceId: widget.deviceId,
              name: 'SetRadioPower',
              data: next,
              store: false,
            );
            setState(() => _powerOn = next);
          },
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(
              Icons.power_settings_new,
              size: 18,
              color: _powerOn ? Colors.white : Colors.redAccent,
            ),
          ),
        ),
      ),
    );
  }

  /// Small circular button shown in compact mode to switch between the radio
  /// display and the channel list.
  Widget _buildCompactToggleButton() {
    return Material(
      color: Colors.black54,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () =>
            setState(() => _compactShowChannels = !_compactShowChannels),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            _compactShowChannels
                ? Icons.radio
                : (_isSatelliteMode ? Icons.satellite_alt : Icons.list),
            size: 18,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildDisplayPanel() {
    if (!_isConnected) {
      // Show connection state when not connected
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _displayBgColor,
          borderRadius: BorderRadius.circular(2),
        ),
        child: Center(
          child: Text(
            _sdrError ?? _connectionState,
            style: const TextStyle(
              color: Color(0xFFD3D3D3),
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (_isPoweredOff) {
      // Connected but the radio is powered off. The 20px extra top padding
      // matches the connected panel (its Positioned top is raised 20px).
      final l10n = AppLocalizations.of(context);
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 36, 16, 16),
        decoration: BoxDecoration(
          color: _displayBgColor,
          borderRadius: BorderRadius.circular(2),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.power_settings_new,
                color: Color(0xFFD3D3D3),
                size: 28,
              ),
              const SizedBox(height: 6),
              Text(
                l10n.radioPoweredOff,
                style: const TextStyle(
                  color: Color(0xFFD3D3D3),
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    // Connected panel with VFO info.
    //
    // The rows are laid out with a plain Column and explicit gap spacers rather
    // than Transform.translate. Transform.translate desynchronises a widget's
    // paint position from its layout box: a row painted above its layout box
    // (and, for VFO 1, sitting under the container's top padding) cannot be hit
    // tested at the pixels where it is drawn, creating an invisible dead zone
    // over the top of the tappable VFO labels. The gap values below reproduce
    // the exact spacing the old translate offsets (-20/-14/-14/-12) produced
    // (consecutive gaps are the differences of those offsets), while keeping
    // paint == layout so the whole VFO A / VFO B labels are clickable.
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 2),
      decoration: BoxDecoration(
        color: _displayBgColor,
        borderRadius: BorderRadius.circular(2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 2),
          _buildVfo1Row(),
          const SizedBox(height: 6),
          // Divider line.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: Container(height: 1, color: const Color(0xFF999999)),
          ),
          _buildVfo2Row(),
          const SizedBox(height: 2),
          // Bottom row: Voice indicator and GPS status.
          _buildStatusRow(),
        ],
      ),
    );
  }

  /// The large VFO channel-name label. In dual watch or scan mode, a fixed
  /// leading slot keeps both labels aligned and holds the red triangle for
  /// the highlighted VFO ([vfoIndex]: 1 = A, 2 = B).
  Widget _buildVfoLabel(int vfoIndex, String label, Color color) {
    final scanning = _isScanning && !_isFmBroadcast;
    final reserveMarkerSlot =
        (_isDualChannel || scanning) && !_showFrequencyMode;
    final markerVfo = scanning ? (_isVfo2Active ? 2 : 1) : _displayedVfo;
    final showMarker = markerVfo == vfoIndex && label.isNotEmpty;
    return SizedBox(
      height: 32,
      child: Row(
        children: [
          if (reserveMarkerSlot)
            SizedBox(
              width: 7,
              child: showMarker
                  ? const Center(
                      child: CustomPaint(
                        size: Size(3, 7),
                        painter: _RightTrianglePainter(Colors.red),
                      ),
                    )
                  : null,
            ),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: vfoLabelTextStyle.copyWith(color: color),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVfo1Row() {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // VFO1 main label (channel name) - large font
        _buildVfoLabel(1, _vfo1Label, _vfo1Color), // Frequency and status row
        Row(
          children: [
            Expanded(
              child: Text(
                _vfo1Freq,
                style: TextStyle(color: _vfo1Color, fontSize: 10),
              ),
            ),
            _buildVfo1Status(),
          ],
        ),
      ],
    );

    // In dual-channel mode, tapping VFO A selects it (switches away from B);
    // tapping the already-selected VFO A opens the frequency mode dialog.
    final dual = _isDualChannel && !_showFrequencyMode;
    if (dual || _canOpenVfoDialog) {
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (dual && (_selectedVfo == 2 || _displayedVfo != 1)) {
              _switchToVfo(1);
            } else if (_canOpenVfoDialog) {
              showVfoFrequencyDialog(context, deviceId: widget.deviceId);
            }
          },
          child: content,
        ),
      );
    }
    return content;
  }

  /// True when VFO A can be tuned in the radio's keypad frequency mode: not
  /// locked (e.g. satellite / BBS) and not in satellite or NOAA weather mode.
  bool get _canOpenVfoDialog =>
      widget.deviceId > 0 &&
      _isConnected &&
      _currentSettings != null &&
      !(_lockState?.isLocked ?? false) &&
      !_showFrequencyMode;

  /// Builds the VFO1 status text (lock usage). When the radio is locked for the
  /// "Digipeater" usage, the text becomes a tappable link that opens the
  /// digipeater configuration dialog.
  Widget _buildVfo1Status() {
    final status = _vfo1Status;
    final style = TextStyle(color: _vfo1Color, fontSize: 10);
    if (status == 'Digipeater') {
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () => showDigipeaterDialog(context),
          child: Text(
            status,
            style: style.copyWith(decoration: TextDecoration.underline),
            textAlign: TextAlign.right,
          ),
        ),
      );
    }
    return Text(status, style: style, textAlign: TextAlign.right);
  }

  Widget _buildVfo2Row() {
    if (_lockState?.isLocked ?? false) {
      return SizedBox(
        key: const ValueKey('radioLockStatus'),
        height: 46,
        width: double.infinity,
        child: Tooltip(
          message: _lockStatus,
          child: Align(
            alignment: Alignment.topLeft,
            child: Text(
              _lockStatus,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _inactiveColor,
                fontSize: 12,
                height: 1.2,
              ),
            ),
          ),
        ),
      );
    }
    if (_vfo2Label.isEmpty && _vfo2Freq.isEmpty) {
      // Reserve the same vertical space VFO 2 occupies when populated (the
      // 32px label SizedBox plus the ~14px frequency/status row) so the GPS
      // status row below stays at a fixed location even when VFO B is empty.
      return const SizedBox(height: 46);
    }

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // VFO2 main label (channel name) - large font
        _buildVfoLabel(2, _vfo2Label, _vfo2Color),
        // Frequency and status row
        Row(
          children: [
            Expanded(
              child: Text(
                _vfo2Freq,
                style: TextStyle(color: _vfo2Color, fontSize: 10),
              ),
            ),
            Text(
              _vfo2Status,
              style: TextStyle(color: _vfo2Color, fontSize: 10),
              textAlign: TextAlign.right,
            ),
          ],
        ),
      ],
    );

    // While the FM broadcast receiver is active, VFO B shows the FM station.
    // Tapping it opens the FM Radio dialog so the user can quickly change the
    // station.
    if (_isFmBroadcast) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showFmRadioDialog(context, deviceId: widget.deviceId),
        child: content,
      );
    }
    // In dual-channel mode, tapping VFO B selects it (switches away from A).
    if (_isDualChannel && !_showFrequencyMode) {
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _switchToVfo(2),
          child: content,
        ),
      );
    }
    return content;
  }

  Widget _buildStatusRow() {
    if (_sdrError case final String error when _isSdr) {
      return Tooltip(
        message: error,
        child: Text(
          error,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _inactiveColor, fontSize: 10),
        ),
      );
    }
    final gpsText = Text(
      _gpsStatus,
      style: TextStyle(color: Colors.grey.shade500, fontSize: 10),
      textAlign: TextAlign.right,
    );
    return Row(
      children: [
        const Spacer(),
        // GPS status - tap to open the GPS details dialog when GPS is enabled.
        if (_gpsStatus.isEmpty)
          gpsText
        else
          InkWell(
            onTap: () =>
                showGpsDetailsDialog(context, deviceId: widget.deviceId),
            child: gpsText,
          ),
      ],
    );
  }

  Widget _buildBottomPanel(double panelWidth, double maxHeight) {
    if (_isSdr) {
      if (_isConnected) return _buildSdrChannelsPanel(maxHeight);
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSdrChannelsPanel(maxHeight - 60),
          _buildConnectPanel(),
        ],
      );
    }
    if (_isConnected) {
      // While tracking a satellite the channel grid is replaced by the live
      // pass countdown and look-angle.
      if (_isSatelliteMode) {
        // One full-width row per item when there is room for six, otherwise
        // two rows of three.
        final sixRows = maxHeight >= _kSatelliteRowHeight * 6;
        return _buildSatellitePanel(
          panelWidth,
          sixRows
              ? _kSatelliteRowHeight * 6
              : math.min(maxHeight, _kSatelliteRowHeight * 2),
        );
      }
      // Show channels panel when connected
      return _buildChannelsPanel(panelWidth, maxHeight);
    } else {
      // Show connect button when disconnected
      return _buildConnectPanel();
    }
  }

  Widget _buildConnectPanel() {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(8),
      child: SizedBox(
        width: double.infinity,
        height: 44,
        child: ElevatedButton(
          onPressed: _isSdr
              ? (_isConnecting ? null : () => _sdrCommand('connect'))
              : _onConnect,
          style: ElevatedButton.styleFrom(
            backgroundColor: scheme.surface,
            foregroundColor: scheme.onSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          child: Text(
            _isConnecting
                ? (_isSdr ? l10n.stateConnecting : l10n.commonDisconnect)
                : l10n.commonConnect,
          ),
        ),
      ),
    );
  }

  /// Live satellite tracking info shown instead of the channel grid while the
  /// radio is in satellite mode: pass countdown, azimuth, elevation, range,
  /// altitude and uplink, as six full-width rows when [height] allows or two
  /// rows of three otherwise. Uses the channel palette.
  Widget _buildSatellitePanel(double panelWidth, double height) {
    final palette = ChannelPalette.of(context);
    final t = _satelliteTrack;

    final String countdownLabel;
    final String countdownValue;
    if (t == null) {
      countdownLabel = 'Next pass';
      countdownValue = '—';
    } else if (t.elevationDeg > 0) {
      countdownLabel = 'In view · sets in';
      countdownValue = t.secondsToLos > 0
          ? _formatCountdown(t.secondsToLos)
          : 'Now';
    } else {
      countdownLabel = 'Next pass in';
      countdownValue = t.secondsToNextPass > 0
          ? _formatCountdown(t.secondsToNextPass)
          : '—';
    }

    String uplinkLabel = 'Uplink';
    String uplinkValue = '—';
    if (t != null) {
      if (t.txFreqHz > 0) {
        uplinkValue = '${(t.txFreqHz / 1000000).toStringAsFixed(3)} MHz';
        final tone = t.txCtcssHz;
        if (tone != null && tone > 0) {
          uplinkLabel = 'Uplink · ${tone.toStringAsFixed(1)} Hz';
        }
      } else {
        uplinkValue = 'RX only';
      }
    }

    Widget row(List<Widget> tiles) => Expanded(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final tile in tiles) Expanded(child: tile)],
      ),
    );

    final tiles = [
      _buildSatelliteTile(countdownLabel, countdownValue, palette.selected),
      _buildSatelliteTile(
        'Azimuth',
        t == null
            ? '—'
            : '${t.azimuthDeg.round() % 360}° ${_compassPoint(t.azimuthDeg)}',
        palette.channelB,
      ),
      _buildSatelliteTile(
        'Elevation',
        t == null ? '—' : '${t.elevationDeg.toStringAsFixed(1)}°',
        palette.channelB,
      ),
      _buildSatelliteTile(
        'Range',
        t == null ? '—' : '${t.rangeKm.round()} km',
        palette.base,
      ),
      _buildSatelliteTile(
        'Altitude',
        t == null ? '—' : '${t.altitudeKm.round()} km',
        palette.base,
      ),
      _buildSatelliteTile(uplinkLabel, uplinkValue, palette.base),
    ];

    // Six full-width rows when tall enough, otherwise two rows of three.
    final singleColumn = height >= _kSatelliteRowHeight * 6;

    return Container(
      key: const ValueKey('radioSatellitePanel'),
      width: panelWidth,
      height: height,
      color: palette.base,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: singleColumn
            ? [
                for (final tile in tiles) row([tile]),
              ]
            : [row(tiles.sublist(0, 3)), row(tiles.sublist(3))],
      ),
    );
  }

  Widget _buildSatelliteTile(String label, String value, Color bgColor) {
    final palette = ChannelPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: palette.border, width: 0.5),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final valueSize = (constraints.maxHeight * 0.42).clamp(10.0, 28.0);
          final showLabel = constraints.maxHeight >= 28;
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (showLabel)
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: palette.onChannelSecondary,
                  ),
                ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: valueSize,
                      fontWeight: FontWeight.bold,
                      color: palette.onChannel,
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

  static String _formatCountdown(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    final ss = s.toString().padLeft(2, '0');
    if (h > 0) return '$h:${m.toString().padLeft(2, '0')}:$ss';
    return '$m:$ss';
  }

  static String _compassPoint(double azimuthDeg) {
    const points = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    final i = (((azimuthDeg % 360) + 22.5) ~/ 45) % 8;
    return points[i];
  }

  /// Channels visible given the current `_showAllChannels` setting.
  List<RadioChannelInfo> get _visibleChannels {
    final channels = _currentChannels;
    if (channels == null || channels.isEmpty) return const [];
    if (_showAllChannels) return channels;
    return channels.where((ch) => ch.name.isNotEmpty || ch.rxFreq > 0).toList();
  }

  /// Whether there are any channels to display.
  bool get _hasVisibleChannels => _visibleChannels.isNotEmpty;

  /// Whether the extra "VFO" tile (enters frequency mode) ends the channel grid.
  bool get _showVfoTile => widget.deviceId > 0 && _isConnected;

  /// Number of tiles in the channel grid, including the trailing VFO tile.
  int _channelTileCount(List<RadioChannelInfo> visibleChannels) =>
      visibleChannels.length + (_showVfoTile ? 1 : 0);

  /// True while channel A is the keypad VFO slot (frequency mode).
  bool get _isKeypadVfoActive =>
      _currentSettings != null && _isVfoSlot(_currentSettings!.channelA);

  Widget _buildChannelGridItem(
    List<RadioChannelInfo> visibleChannels,
    int index,
    int selectedChannelA,
    int selectedChannelB,
  ) {
    if (index >= visibleChannels.length) return _buildVfoTile();
    return _buildChannelTile(
      visibleChannels[index],
      selectedChannelA,
      selectedChannelB,
    );
  }

  void _onVfoTileTap() {
    if (widget.deviceId <= 0) return;
    if (_freqModeActive || _isKeypadVfoActive) {
      if (!(_lockState?.isLocked ?? false)) {
        showVfoFrequencyDialog(context, deviceId: widget.deviceId);
      }
      return;
    }
    _enterKeypadVfo();
  }

  void _enterKeypadVfo() {
    _broker.dispatch(
      deviceId: widget.deviceId,
      name: 'VfoEnter',
      data: null,
      store: false,
    );
  }

  void _showVfoContextMenu(Offset position) {
    final slotId = _isKeypadVfoActive
        ? _currentSettings!.channelA
        : radio.kKeypadVfoChannelId;
    final slots = _broker.getJsonListValue<radio.RadioChannelInfo>(
      widget.deviceId,
      'VfoChannels',
      radio.RadioChannelInfo.fromJson,
    );
    final slot = slots
        ?.where((channel) => channel.channelId == slotId)
        .firstOrNull;
    _showChannelContextMenu(
      position,
      (slot ?? radio.RadioChannelInfo(channelId: slotId)).copyWith(
        name: AppLocalizations.of(context).riVfo,
      ),
      isVfo: true,
    );
  }

  /// The trailing channel tile that puts the radio into frequency (VFO) mode.
  /// Always labelled "VFO", whatever name the radio stores for the slot.
  Widget _buildVfoTile() {
    final palette = ChannelPalette.of(context);
    final active = _freqModeActive || _isKeypadVfoActive;
    final slot = _isKeypadVfoActive
        ? _vfoChannels[_currentSettings!.channelA]
        : null;
    final label = AppLocalizations.of(context).riVfo;
    return GestureDetector(
      key: const ValueKey('radio-panel-vfo-tile'),
      onTap: _onVfoTileTap,
      onSecondaryTapDown: (details) =>
          _showVfoContextMenu(details.globalPosition),
      onLongPressStart: (details) =>
          _showVfoContextMenu(details.globalPosition),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: active ? palette.selected : palette.base,
          borderRadius: BorderRadius.circular(2),
          border: Border.all(color: palette.border, width: 0.5),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool showFrequency =
                _showChannelFrequency &&
                slot != null &&
                slot.rxFreq > 0 &&
                constraints.maxHeight >= 28;
            if (!showFrequency) {
              return Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: palette.onChannel,
                    ),
                  ),
                ),
              );
            }
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: palette.onChannel,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${slot.frequencyDisplay} MHz',
                  style: TextStyle(
                    fontSize: 9,
                    color: palette.onChannelSecondary,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildChannelsPanel(double panelWidth, double maxHeight) {
    final visibleChannels = _visibleChannels;
    if (visibleChannels.isEmpty) {
      return const SizedBox.shrink();
    }

    final selectedChannelA = _channelA?.channelId ?? -1;
    final selectedChannelB = _channelB?.channelId ?? -1;
    final tileCount = _channelTileCount(visibleChannels);

    // Calculate panel height based on number of visible channels (3 per row)
    // Similar to C# implementation
    final int rowCount = ((tileCount + 2) ~/ 3); // Integer division rounds down

    // Calculate block height, cap at 50
    double blockHeight = maxHeight / rowCount;
    if (blockHeight > 50) blockHeight = 50;

    // Total panel height
    final double panelHeight = blockHeight * rowCount;

    // Guard against zero/negative dimensions during layout, which would make
    // childAspectRatio non-positive and trigger a SliverGrid assertion failure.
    double childAspectRatio = (panelWidth / 3) / blockHeight;
    if (!childAspectRatio.isFinite || childAspectRatio <= 0) {
      childAspectRatio = 1.0;
    }

    return Container(
      width: panelWidth,
      height: panelHeight,
      color: ChannelPalette.of(context).base,
      child: DropTarget(
        onDragDone: _onUrlDroppedOnChannels,
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            childAspectRatio: childAspectRatio,
            crossAxisSpacing: 0,
            mainAxisSpacing: 0,
          ),
          itemCount: _channelTileCount(visibleChannels),
          itemBuilder: (context, index) => _buildChannelGridItem(
            visibleChannels,
            index,
            selectedChannelA,
            selectedChannelB,
          ),
        ),
      ),
    );
  }

  /// Channels grid that fills the whole area and scrolls if needed. Used in
  /// compact mode to overlay the channels over the entire radio.
  Widget _buildChannelsGridFull(double panelWidth, double maxHeight) {
    final visibleChannels = _visibleChannels;
    if (visibleChannels.isEmpty) {
      return const SizedBox.shrink();
    }

    final selectedChannelA = _channelA?.channelId ?? -1;
    final selectedChannelB = _channelB?.channelId ?? -1;

    return Container(
      color: ChannelPalette.of(context).base,
      child: DropTarget(
        onDragDone: _onUrlDroppedOnChannels,
        child: GridView.builder(
          padding: EdgeInsets.zero,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisExtent: 44,
            crossAxisSpacing: 0,
            mainAxisSpacing: 0,
          ),
          itemCount: _channelTileCount(visibleChannels),
          itemBuilder: (context, index) => _buildChannelGridItem(
            visibleChannels,
            index,
            selectedChannelA,
            selectedChannelB,
          ),
        ),
      ),
    );
  }

  /// Builds a single channel tile shared by the normal and compact grids.
  Widget _buildChannelTile(
    RadioChannelInfo channel,
    int selectedChannelA,
    int selectedChannelB,
  ) {
    final isChannelA = channel.channelId == selectedChannelA;
    // While FM broadcast is active VFO B shows the FM station rather than a
    // memory channel, so don't highlight VFO B's channel in the grid.
    final isChannelB =
        _isDualChannel &&
        !_isFmBroadcast &&
        channel.channelId == selectedChannelB;
    final palette = ChannelPalette.of(context);

    Color bgColor;
    if (_isFrequencyMode) {
      // Frequency mode active - no channel highlighting
      bgColor = palette.base;
    } else if (isChannelA) {
      bgColor = palette.selected;
    } else if (isChannelB) {
      bgColor = palette.channelB;
    } else {
      bgColor = palette.base;
    }

    final full = _fullChannels[channel.channelId] ?? _asFullChannel(channel);
    final tile = GestureDetector(
      onTap: () => _onChannelTap(channel.channelId),
      onDoubleTap: () => _showChannelDetails(channel.channelId),
      onSecondaryTapDown: (details) {
        _showChannelContextMenu(details.globalPosition, full);
      },
      onLongPressStart: (details) {
        _showChannelContextMenu(details.globalPosition, full);
      },
      child: _buildChannelTileFace(
        label: channel.rxFreq > 0 && channel.name.isNotEmpty
            ? channel.name
            : 'Ch ${channel.channelId + 1}',
        frequency: channel.rxFreq > 0
            ? '${channel.frequencyDisplay} MHz'
            : null,
        background: bgColor,
      ),
    );
    return _wrapDraggableChannel(tile, channel, full);
  }

  Widget _buildChannelTileFace({
    required String label,
    required String? frequency,
    required Color background,
  }) {
    final palette = ChannelPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: palette.border, width: 0.5),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Only show frequency if there's enough vertical space (need ~28px for both)
          final bool showFrequency =
              _showChannelFrequency &&
              frequency != null &&
              constraints.maxHeight >= 28;
          // When the frequency isn't shown, size the name to the biggest
          // step that fits on one line, shrinking further on narrow screens
          // before finally ellipsizing very wide names (e.g. long Chinese).
          double nameFontSize = 11;
          if (!showFrequency &&
              constraints.hasBoundedWidth &&
              constraints.hasBoundedHeight) {
            final td = Directionality.of(context);
            // Reserve a little vertical breathing room so the glyphs don't
            // fill the whole tile in short (all-channels) rows; this makes
            // the font shrink with height, not just width.
            final double availWidth = constraints.maxWidth;
            final double availHeight = constraints.maxHeight - 4;
            const candidates = [
              20.0,
              17.0,
              14.0,
              12.0,
              11.0,
              10.0,
              9.0,
              8.0,
              7.0,
              6.0,
            ];
            nameFontSize = candidates.last;
            for (final candidate in candidates) {
              final painter = TextPainter(
                text: TextSpan(
                  text: label,
                  style: TextStyle(
                    fontSize: candidate,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                maxLines: 1,
                textDirection: td,
              )..layout();
              if (painter.width <= availWidth &&
                  painter.height <= availHeight) {
                nameFontSize = candidate;
                break;
              }
            }
          }
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: showFrequency
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: nameFontSize,
                  fontWeight: FontWeight.bold,
                  color: palette.onChannel,
                ),
                textAlign: showFrequency ? TextAlign.start : TextAlign.center,
                overflow: TextOverflow.ellipsis,
              ),
              if (showFrequency)
                Text(
                  frequency,
                  style: TextStyle(
                    fontSize: 9,
                    color: palette.onChannelSecondary,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _wrapDraggableChannel(
    Widget tile,
    RadioChannelInfo channel,
    radio.RadioChannelInfo full,
  ) {
    // Make the channel draggable so it can be dropped into the Comms/APRS tabs
    // to be shared with another operator. The payload is the full channel
    // (tones, de-emphasis, power, ...) so nothing is lost when it is encoded.
    final draggable = Draggable<radio.RadioChannelInfo>(
      data: full,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      onDragStarted: () =>
          _activeChannelDrag = (deviceId: widget.deviceId, data: full),
      onDragEnd: (_) => _activeChannelDrag = null,
      feedback: _buildChannelDragFeedback(channel),
      childWhenDragging: Opacity(opacity: 0.4, child: tile),
      child: tile,
    );

    // Also accept a dropped channel (e.g. a "yellow block" shared in chat, or
    // another slot) to program this slot on the radio.
    return DragTarget<radio.RadioChannelInfo>(
      key: _channelTileKey(channel.channelId),
      onWillAcceptWithDetails: (details) =>
          widget.deviceId > 0 && details.data.channelId != channel.channelId,
      onAcceptWithDetails: (details) =>
          _onChannelDroppedOnSlot(details.data, channel.channelId),
      builder: (context, candidate, rejected) {
        final hovering = candidate.isNotEmpty;
        return Stack(
          children: [
            Positioned.fill(child: draggable),
            if (hovering)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.blue, width: 2),
                      color: Colors.blue.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// Programs [slotId] on the radio with a dropped [channel] after asking the
  /// operator to confirm, since this overwrites the channel on the device.
  Future<void> _onChannelDroppedOnSlot(
    radio.RadioChannelInfo channel,
    int slotId,
  ) async {
    if (widget.deviceId <= 0) return;
    final drag = _activeChannelDrag;
    final destination = _fullChannels[slotId];
    if (drag != null &&
        drag.deviceId == widget.deviceId &&
        identical(drag.data, channel) &&
        channel.rxFreq > 0 &&
        destination != null &&
        destination.rxFreq > 0) {
      await _swapChannels(channel, destination);
      return;
    }
    final name = channel.name.isNotEmpty ? channel.name : 'Channel';
    final freq = channel.rxFreq > 0 ? ' (${channel.frequencyDisplay} MHz)' : '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Program channel'),
        content: Text(
          'Program slot ${slotId + 1} with "$name"$freq?\n\n'
          'This overwrites the channel currently stored on the radio.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Program'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    _broker.dispatch(
      deviceId: widget.deviceId,
      name: 'WriteChannel',
      data: channel.copyWith(channelId: slotId),
      store: false,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Programming slot ${slotId + 1} with "$name"...'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Swaps two non-empty channels on the same radio after confirmation.
  Future<void> _swapChannels(
    radio.RadioChannelInfo source,
    radio.RadioChannelInfo destination,
  ) async {
    final srcSlot = source.channelId;
    final dstSlot = destination.channelId;
    String label(radio.RadioChannelInfo c) =>
        '"${c.name.isNotEmpty ? c.name : 'Channel'}" (${c.frequencyDisplay} MHz)';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Swap channels'),
        content: Text(
          'Swap slot ${srcSlot + 1} ${label(source)} with '
          'slot ${dstSlot + 1} ${label(destination)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Swap'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    _broker.dispatch(
      deviceId: widget.deviceId,
      name: 'WriteChannel',
      data: source.copyWith(channelId: dstSlot),
      store: false,
    );
    _broker.dispatch(
      deviceId: widget.deviceId,
      name: 'WriteChannel',
      data: destination.copyWith(channelId: srcSlot),
      store: false,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Swapping slots ${srcSlot + 1} and ${dstSlot + 1}...'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Returns the stable [GlobalKey] for the tile of [channelId], creating one on
  /// first use. Used to hit-test which slot a dropped URL landed on.
  GlobalKey _channelTileKey(int channelId) =>
      _channelTileKeys.putIfAbsent(channelId, () => GlobalKey());

  /// Returns the channel id of the tile currently under [globalPosition], or
  /// null when the drop did not land on a tile.
  int? _channelIdAt(Offset globalPosition) {
    for (final entry in _channelTileKeys.entries) {
      final ctx = entry.value.currentContext;
      final box = ctx?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) continue;
      final topLeft = box.localToGlobal(Offset.zero);
      final rect = topLeft & box.size;
      if (rect.contains(globalPosition)) return entry.key;
    }
    return null;
  }

  /// Handles a web page URL dropped onto the channels grid. When the URL is a
  /// supported site, its page is fetched and parsed into a
  /// proposed channel, and the channel editor opens pre-filled for the slot the
  /// URL was dropped onto so the operator can confirm before programming.
  Future<void> _onUrlDroppedOnChannels(DropDoneDetails details) async {
    if (widget.deviceId <= 0 || details.files.isEmpty) return;

    // A dragged browser link arrives as a single item whose path is the URL.
    final url = details.files.first.path.trim();
    final uri = Uri.tryParse(url);
    final isHttpUrl =
        uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
    if (!isHttpUrl) return; // Ignore dropped files/other content silently.

    if (!WebChannelImport.isSupportedUrl(url)) {
      _showChannelImportSnack(
        AppLocalizations.of(context).channelImportUnsupportedSite,
      );
      return;
    }

    final channelId = _channelIdAt(details.globalPosition);
    if (channelId == null) return;

    await _importChannelFromUrl(url, channelId);
  }

  /// Fetches and parses [url] into a proposed channel, then opens the channel
  /// editor pre-filled for [channelId] so the operator can confirm. Shared by
  /// the URL drag-and-drop and the right-click "Paste" flows.
  Future<void> _importChannelFromUrl(String url, int channelId) async {
    final l10n = AppLocalizations.of(context);
    _showChannelImportSnack(l10n.channelImportFetching);
    final result = await WebChannelImport.fetchFromUrl(url);
    if (!mounted) return;

    switch (result.status) {
      case WebChannelImportStatus.ok:
        await showRadioChannelDialog(
          context,
          deviceId: widget.deviceId,
          channelId: channelId,
          radioName: _friendlyName,
          proposedChannel: result.channel,
        );
        break;
      case WebChannelImportStatus.fetchFailed:
        _showChannelImportSnack(l10n.channelImportFetchFailed);
        break;
      case WebChannelImportStatus.parseFailed:
        _showChannelImportSnack(l10n.channelImportParseFailed);
        break;
      case WebChannelImportStatus.unsupportedSite:
        _showChannelImportSnack(l10n.channelImportUnsupportedSite);
        break;
    }
  }

  void _showChannelImportSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }

  /// Small floating tile shown under the pointer while a channel is dragged.
  Widget _buildChannelDragFeedback(RadioChannelInfo channel) {
    final palette = ChannelPalette.of(context);
    return Material(
      color: Colors.transparent,
      child: Opacity(
        opacity: 0.9,
        child: Container(
          width: 120,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: palette.selected,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: palette.border, width: 1),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                channel.rxFreq > 0 && channel.name.isNotEmpty
                    ? channel.name
                    : 'Ch ${channel.channelId + 1}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: palette.onChannel,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              if (channel.rxFreq > 0)
                Text(
                  '${channel.frequencyDisplay} MHz',
                  style: TextStyle(
                    fontSize: 9,
                    color: palette.onChannelSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Converts the lightweight panel channel model into the full channel model
  /// used for sharing. Used only as a fallback when the full channel (with
  /// tones/de-emphasis/power) isn't available in [_fullChannels].
  radio.RadioChannelInfo _asFullChannel(RadioChannelInfo c) {
    return radio.RadioChannelInfo(
      channelId: c.channelId,
      name: c.name,
      rxFreq: c.rxFreq,
      txFreq: c.txFreq,
      scan: c.scan,
      txDisable: c.txDisable,
      mute: c.mute,
      txMod: radio.RadioModulationType.values[c.txMod.index],
      rxMod: radio.RadioModulationType.values[c.rxMod.index],
      bandwidth: c.bandwidth == RadioBandwidthType.wide
          ? radio.RadioBandwidthType.wide
          : radio.RadioBandwidthType.narrow,
    );
  }
}

/// Paints a small solid right-pointing triangle that fills the given size. Used
/// as the "selected VFO" marker next to the active VFO in dual-channel mode.
class _RightTrianglePainter extends CustomPainter {
  final Color color;
  const _RightTrianglePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_RightTrianglePainter oldDelegate) =>
      oldDelegate.color != color;
}
