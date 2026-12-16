/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:async';
import 'dart:io' show FileSystemException;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'tab_visibility.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../aprs/aprs_events.dart';
import '../aprs/aprs_packet.dart';
import '../aprs/aprs_symbols.dart';
import '../aprs/packet_data_type.dart';
import '../callsign/callsign_record.dart';
import '../dialogs/add_station_dialog.dart';
import '../dialogs/callsign_lookup_dialog.dart';
import '../gps/gps_data.dart';
import '../l10n/app_localizations.dart';
import '../meshcore/meshcore_manager.dart' show meshCoreDeviceId;
import '../meshcore/meshcore_protocol.dart'
    show MeshCoreAdvType, meshCoreFingerprint, meshCorePeerForKey;
import '../models/aircraft.dart';
import '../models/radio_models.dart';
import '../radio/radio_models.dart' as radio;
import '../models/station_info.dart';
import '../satellite/satellite_models.dart';
import '../services/data_broker.dart';
import '../services/data_broker_client.dart';
import '../services/callsign_lookup_service.dart';
import '../services/host_bridge.dart';
import 'callsign_license_line.dart';
import 'contact_avatar.dart';
import '../services/window_service.dart';
import '../services/winlink_gateway_service.dart';
import '../winlink/winlink_gateway.dart';
import '../winlink/winlink_gateway_options.dart';
import '../utils/map_tile_downloader.dart';
import '../utils/map_tile_provider.dart';
import '../utils/map_tile_source.dart';
import '../utils/num_parsing.dart';
import 'radiosonde_marker.dart';
import 'sarsat_marker.dart';
import 'weather_radar_layer.dart';

/// A pickable map entity: an APRS/voice [_StationMarkerData], a
/// [WinlinkGateway] or a [_MeshStation]. Lets the overlap picker and
/// context-menu flow handle every kind uniformly.
class _MapEntity {
  final _StationMarkerData? station;
  final WinlinkGateway? gateway;
  final _MeshStation? mesh;

  const _MapEntity.station(_StationMarkerData this.station)
    : gateway = null,
      mesh = null;
  const _MapEntity.gateway(WinlinkGateway this.gateway)
    : station = null,
      mesh = null;
  const _MapEntity.mesh(_MeshStation this.mesh)
    : station = null,
      gateway = null;

  bool get isGateway => gateway != null;
  bool get isMesh => mesh != null;
  String get label => station?.callsign ?? gateway?.callsign ?? mesh!.name;
}

/// A MeshCore node with an advertised position (from the companion radio's
/// contact list, or the companion itself when [isSelf]).
class _MeshStation {
  final String key;
  final String name;
  final int type;
  final LatLng position;

  /// When the companion last updated this contact (null for the companion).
  final DateTime? lastHeard;
  final bool isSelf;

  const _MeshStation({
    required this.key,
    required this.name,
    required this.type,
    required this.position,
    required this.lastHeard,
    this.isSelf = false,
  });
}

/// Holds the latest known position, time and track points for a single
/// station rendered on the map (APRS red/blue markers or voice/BSS orange
/// markers). Mirrors the per-callsign marker + GMapRoute bookkeeping the C#
/// `MapTabUserControl` performed with `mapRoutes` and the markers overlay.
class _StationMarkerData {
  _StationMarkerData({
    required this.callsign,
    required this.position,
    required this.time,
    required this.isSelf,
    this.fromAprsIs = false,
    this.symbolTable = '',
    this.symbolCode = '',
    this.isTest = false,
    String lastMessage = '',
    DateTime? lastMessageTime,
  }) : lastMessage = lastMessage,
       lastMessageTime = lastMessage.isNotEmpty
           ? (lastMessageTime ?? time)
           : null,
       track = <LatLng>[position];

  final String callsign;
  LatLng position;
  DateTime time;
  final bool isSelf;
  final List<LatLng> track;

  /// The most recent human-readable text this station beaconed (position
  /// comment, status or weather summary). Empty when the station has only ever
  /// sent a bare position. Shown in the map's station info overlay.
  String lastMessage;
  DateTime? lastMessageTime;

  /// True when this marker is a SARSAT self-test beacon (drawn differently
  /// from a real distress beacon). Unused for non-SARSAT markers.
  bool isTest;

  /// APRS symbol table identifier (`/`, `\` or an overlay digit/letter) and
  /// symbol code for this station, used to draw the real APRS symbol instead
  /// of a generic pin. Empty when the station has no symbol information.
  String symbolTable;
  String symbolCode;

  /// True when the most recent position for this station came from APRS-IS
  /// (the internet) rather than from a radio. Used to filter internet traffic
  /// off the map.
  bool fromAprsIs;

  /// Appends a new point to the track when the position actually changed,
  /// matching the C# `AddMapMarker` route behaviour.
  void update(
    LatLng newPosition,
    DateTime newTime, {
    bool? fromAprsIs,
    String? symbolTable,
    String? symbolCode,
    bool? isTest,
    String? lastMessage,
  }) {
    if (lastMessage != null && lastMessage.isNotEmpty) {
      this.lastMessage = lastMessage;
      lastMessageTime = newTime;
    }
    final last = track.isNotEmpty ? track.last : null;
    if (last == null ||
        last.latitude != newPosition.latitude ||
        last.longitude != newPosition.longitude) {
      track.add(newPosition);
    }
    position = newPosition;
    time = newTime;
    if (isTest != null) this.isTest = isTest;
    // `fromAprsIs` is sticky-false: a station is only treated as internet-only
    // while every packet for it has come from APRS-IS. Once it is heard on RF
    // (fromAprsIs == false) it stays visible even after the internet echoes the
    // same packet back (e.g. when we ourselves gate it up), so the "Show
    // Internet Traffic" filter never hides an RF-heard station.
    if (fromAprsIs != null) this.fromAprsIs = this.fromAprsIs && fromAprsIs;
    if (symbolTable != null && symbolTable.isNotEmpty) {
      this.symbolTable = symbolTable;
    }
    if (symbolCode != null && symbolCode.isNotEmpty) {
      this.symbolCode = symbolCode;
    }
  }
}

/// Map tab - geographic map display with OpenStreetMap
class MapTab extends StatefulWidget {
  const MapTab({super.key});

  @override
  State<MapTab> createState() => _MapTabState();
}

/// Returns true when [lat]/[lng] are finite and within valid WGS-84 ranges.
///
/// Markers or track points with non-finite (NaN/Infinity) or out-of-range
/// coordinates make flutter_map's Web Mercator projection produce infinite
/// pixel values, which freezes the map ("Not responding", issue #19). Such
/// positions are rejected before a marker/track is ever created.
bool _isValidLatLng(double lat, double lng) =>
    lat.isFinite &&
    lng.isFinite &&
    lat >= -90.0 &&
    lat <= 90.0 &&
    lng >= -180.0 &&
    lng <= 180.0;

/// Luminance-inverting grayscale filter that turns the light OpenStreetMap
/// tiles into a dark-themed map. Colored markers and tracks are drawn above
/// the filtered tile layer so they keep their own colors.
const ColorFilter _darkMapTileFilter = ColorFilter.matrix(<double>[
  -0.2126, -0.7152, -0.0722, 0, 255, //
  -0.2126, -0.7152, -0.0722, 0, 255, //
  -0.2126, -0.7152, -0.0722, 0, 255, //
  0, 0, 0, 1, 0, //
]);

class _MapCollectionCache<T> {
  Object? _key;
  List<T> _items = const [];

  List<T> get(Object key, List<T> Function() build) {
    if (_key != key) {
      _items = build();
      _key = key;
    }
    return _items;
  }
}

class _MapTabState extends State<MapTab>
    with AutomaticKeepAliveClientMixin, TabVisibilityStateMixin {
  final MapController _mapController = MapController();
  final DataBrokerClient _broker = DataBrokerClient();

  // APRS device id used for broker messages (matches the C# reference).
  static const int _aprsDeviceId = 1;

  // Map settings (loaded from DataBroker)
  bool _isOfflineMode = false;
  bool _showTracks = true;
  bool _showWeatherRadar = false;
  bool _showAirplanes = false;
  bool _showContactsOnly = false;
  bool _largeMarkers = true;

  /// When true, tracked amateur satellites are drawn on the map.
  bool _showSatellites = false;

  /// Mirrors the app-level 'Satellite support' setting; when false the whole
  /// satellite overlay (and its menu item) is hidden.
  bool _satelliteSupport = false;
  List<SatellitePosition> _satellites = const [];
  List<List<double>> _satGroundTrack = const [];
  int? _selectedSatId;

  final _airplaneUpdates = ValueNotifier<int>(0);
  final _satelliteUpdates = ValueNotifier<int>(0);
  final _satelliteTrackUpdates = ValueNotifier<int>(0);
  final _stationMarkersCache = _MapCollectionCache<Marker>();
  final _meshMarkersCache = _MapCollectionCache<Marker>();
  final _gatewayMarkersCache = _MapCollectionCache<Marker>();
  final _orderedMarkersCache = _MapCollectionCache<Marker>();
  final _tracksCache = _MapCollectionCache<Polyline>();
  final _airplaneMarkersCache = _MapCollectionCache<Marker>();
  final _satelliteMarkersCache = _MapCollectionCache<Marker>();
  final _satelliteFootprintsCache = _MapCollectionCache<CircleMarker>();
  final _satelliteTrackCache = _MapCollectionCache<Polyline>();
  int _stationRevision = 0;
  int _gpsRevision = 0;
  int _contactsRevision = 0;
  int _filterRevision = 0;
  int _gatewayRevision = 0;

  /// Callsign of the station whose info overlay is currently shown at the
  /// bottom of the map (set by tapping a callsign marker), or null when no
  /// station is selected.
  String? _selectedStationCallsign;

  /// Callsign-stationid of the selected Winlink gateway shown in the bottom
  /// info bar, or null when none is selected.
  String? _selectedWinlinkCallsign;

  /// Offline callsign-database record for the currently selected station /
  /// gateway, plus the callsign it was fetched for (so a stale result from a
  /// previous selection is never shown while a new lookup is in flight).
  String? _licenseCallsign;
  CallsignRecord? _license;

  /// When true, stations are drawn using their real APRS symbols instead of
  /// generic location pins.
  bool _showAprsSymbols = true;

  /// When false, APRS-IS (internet) stations are hidden from the map.
  bool _showAprsIs = true;

  /// Mirrors the 'MeshCoreSupport' feature setting; the MeshCore layer and its
  /// menu item only exist while it is enabled.
  bool _meshCoreEnabled = false;

  /// When true (and MeshCore is enabled), MeshCore nodes are drawn.
  bool _showMeshCore = true;

  /// MeshCore nodes with a known position, rebuilt from device 204.
  List<_MeshStation> _meshStations = const [];

  /// Public key of the MeshCore node shown in the info bar, or null.
  String? _selectedMeshKey;

  /// When true, offline Winlink packet and VARA-FM gateways are drawn on the map
  /// (only once zoomed in enough to keep the marker count reasonable).
  bool _showWinlinkGateways = false;

  /// Whether a Winlink session is running (host `WinlinkBusy`). A new sync
  /// request is ignored meanwhile, so the gateway Sync mail button is disabled.
  bool _winlinkBusy = false;

  /// Tunable bands (MHz, with modulation 0=FM/1=AM/2=DMR) aggregated across all
  /// connected radios (READ_FREQ_RANGE). Used to grey out Winlink gateways the
  /// radio cannot tune. Empty falls back to the built-in FM VHF/UHF limits.
  List<({double lowMhz, double highMhz, int mod})> _radioBands = const [];

  /// When true the user is drawing a rectangle on the map to select a cache
  /// area. Interaction with markers/tracks is suppressed.
  bool _isSelectingCacheArea = false;
  LatLng? _cacheSelectionStart;
  LatLng? _cacheSelectionEnd;

  /// When true the distance measuring tool is active: two draggable markers
  /// and a line are drawn on the map and the distance between them is shown in
  /// the bottom-right corner.
  bool _isMeasuring = false;
  LatLng? _measureStart;
  LatLng? _measureEnd;

  /// Which measuring marker is currently being dragged (0 = start, 1 = end),
  /// or null when a pan gesture is moving the map instead of a marker.
  int? _draggingMeasureIndex;

  /// Tile provider for the map. Recreated only when source/offline mode changes so
  /// that normal rebuilds (marker/track updates) don't reset the tile cache or
  /// leak HTTP clients. In offline mode it serves only disk-cached tiles.
  TileProvider? _tileProvider;
  MapTileSource? _mapSource;
  bool _mapSourceUpdatePending = false;
  bool _invalidCustomMapSource = false;
  bool _invalidCustomMapSourceReported = false;

  MapTileSource? _readMapSource() {
    final enabled =
        (DataBroker.getValue<int>(0, customMapEnabledKey, 0) ?? 0) == 1;
    _invalidCustomMapSource = false;
    if (!enabled) return const MapTileSource.openStreetMap();
    final url = DataBroker.getValue<String>(0, customMapUrlKey, '') ?? '';
    if (!MapTileSource.isValidUrl(
      url,
      requireHttps: kIsWeb && Uri.base.scheme == 'https',
    )) {
      _invalidCustomMapSource = true;
      return null;
    }
    return MapTileSource.custom(
      url,
      attribution:
          DataBroker.getValue<String>(0, customMapAttributionKey, '') ?? '',
    );
  }

  void _reportInvalidCustomMapSource() {
    if (!_invalidCustomMapSource) {
      _invalidCustomMapSourceReported = false;
      return;
    }
    if (_invalidCustomMapSourceReported) return;
    _invalidCustomMapSourceReported = true;
    _broker.dispatch(
      deviceId: 1,
      name: 'LogError',
      data: AppLocalizations.of(context).settingsCustomMapInvalid,
      store: false,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reportInvalidCustomMapSource();
  }

  void _onMapSourceChanged(int deviceId, String name, Object? data) {
    if (_mapSourceUpdatePending) return;
    _mapSourceUpdatePending = true;
    // Settings saves dispatch the URL, attribution and enabled flag together.
    scheduleMicrotask(() {
      _mapSourceUpdatePending = false;
      if (!mounted) return;
      final source = _readMapSource();
      _reportInvalidCustomMapSource();
      setState(() {
        if (source?.urlTemplate != _mapSource?.urlTemplate ||
            source?.isCustom != _mapSource?.isCustom) {
          _tileProvider = source == null
              ? null
              : mapTileProvider(offline: _isOfflineMode, source: source);
        }
        _mapSource = source;
      });
    });
  }

  /// Current aircraft to display, received from the "Airplanes" broker event.
  List<Aircraft> _airplanes = [];

  /// Time filter in minutes (0 = show all). Markers/tracks older than this are
  /// hidden, mirroring the C# `MapTimeFilter` behaviour.
  int _markerTimeFilter = 0;

  /// Periodic timer that triggers a rebuild so markers that have aged past the
  /// time filter threshold are removed from the display.
  Timer? _filterRefreshTimer;

  /// Debounces persisting the map center/zoom so a zoom/pan gesture writes to
  /// SharedPreferences once when it settles instead of on every camera frame.
  Timer? _positionSaveTimer;

  /// APRS station markers keyed by callsign (red, or blue for "Self").
  final Map<String, _StationMarkerData> _aprsStations = {};

  /// Voice / BSS source-station markers keyed by source callsign (orange).
  final Map<String, _StationMarkerData> _voiceStations = {};

  /// SARSAT 406 distress-beacon markers keyed by 15-hex beacon ID (red SOS).
  final Map<String, _StationMarkerData> _sarsatBeacons = {};

  /// DFM radiosonde markers keyed by sonde ID (light-blue balloon).
  final Map<String, _StationMarkerData> _radiosondeBeacons = {};

  /// Guards against loading the historical APRS packet list more than once,
  /// mirroring the C# `_historicalPacketsLoaded` flag.
  bool _historicalPacketsLoaded = false;

  /// Guards against loading the persisted APRS-IS (internet) history more than
  /// once. Separate from [_historicalPacketsLoaded] because the RF history and
  /// the internet history are served by different handlers as two async
  /// batches.
  bool _historicalAprsIsLoaded = false;

  /// Latest fixed position from an external serial GPS receiver (device 1,
  /// `GpsData`). Null when there is no GPS or no valid fix. Mirrors the C#
  /// `MapTabUserControl` serial GPS marker (reserved key 0).
  GpsData? _serialGps;

  /// Latest GPS-locked positions reported by connected radios, keyed by device
  /// ID. Only contains radios that currently have a valid GPS lock. Mirrors the
  /// C# `MapTabUserControl.radioMarkers` (blue markers per device).
  final Map<int, RadioPosition> _radioPositions = {};

  /// Index for cycling through available GPS positions when repeatedly pressing
  /// "Center to GPS". Mirrors the C# `centerToGpsCycleIndex`.
  int _centerToGpsCycleIndex = 0;

  /// "Center to GPS" is available whenever at least one radio has a GPS lock or
  /// a serial GPS fix is present. Mirrors the C# `UpdateCenterToGpsButtonState`
  /// (`radioMarkers.Count > 0`, which includes the serial GPS marker).
  bool get _centerToGpsEnabled =>
      _radioPositions.isNotEmpty || _serialGps != null;

  /// Ordered list of GPS positions "Center to GPS" cycles through: one per
  /// connected radio with a lock (sorted by device id for a stable order),
  /// followed by the serial GPS fix. Mirrors the C# `radioMarkers` ordering
  /// (Bluetooth radios + serial GPS key 0).
  List<LatLng> get _centerToGpsTargets {
    final targets = <LatLng>[];
    final deviceIds = _radioPositions.keys.toList()..sort();
    for (final id in deviceIds) {
      final pos = _radioPositions[id]!;
      targets.add(LatLng(pos.latitude, pos.longitude));
    }
    final gps = _serialGps;
    if (gps != null) {
      targets.add(LatLng(gps.latitude, gps.longitude));
    }
    return targets;
  }

  /// Our own current position (first connected radio with a GPS lock, else the
  /// serial GPS fix), or null when no local position is known. Used to show a
  /// station's distance and bearing relative to us in the info overlay.
  LatLng? get _ownPosition {
    final targets = _centerToGpsTargets;
    return targets.isEmpty ? null : targets.first;
  }

  // Default map position (center of US)
  static const double _defaultLat = 39.8283;
  static const double _defaultLng = -98.5795;
  static const double _defaultZoom = 4.0;

  // Loaded map position
  late double _initialLat;
  late double _initialLng;
  late double _initialZoom;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _broker.subscribe(
      deviceId: 0,
      name: weatherRadarEnabledKey,
      callback: (_, _, data) {
        if (mounted) setState(() => _showWeatherRadar = data == 1);
      },
    );
    _broker.subscribeMultiple(
      deviceId: 0,
      names: [customMapEnabledKey, customMapUrlKey, customMapAttributionKey],
      callback: _onMapSourceChanged,
    );

    // Receive aircraft updates from the AirplaneHandler.
    _broker.subscribe(
      deviceId: 0,
      name: 'Airplanes',
      callback: _onAirplanesChanged,
    );

    // Keep airplane visibility in sync with the setting.
    _broker.subscribe(
      deviceId: 0,
      name: 'ShowAirplanesOnMap',
      callback: _onShowAirplanesChanged,
    );

    // Redraw when the offline Winlink gateway directory is (re)loaded.
    _broker.subscribe(
      deviceId: 0,
      name: WinlinkGatewayService.updatedEvent,
      callback: (_, _, _) {
        _gatewayRevision++;
        if (mounted && _showWinlinkGateways) setState(() {});
      },
    );
    // The gateway Sync mail button follows the Mail tab's requirements, the
    // running Winlink session and which radios are free.
    _winlinkBusy = _broker.getValue<bool>(1, 'WinlinkBusy', false) ?? false;
    _broker.subscribe(
      deviceId: 1,
      name: 'WinlinkBusy',
      callback: (_, _, data) {
        if (mounted) setState(() => _winlinkBusy = data == true);
      },
    );
    _broker.subscribeMultiple(
      deviceId: 0,
      names: const [
        'AllowTransmit',
        'WinlinkPassword',
        HostBridge.hostCredentialsValue,
      ],
      callback: (_, _, _) {
        if (mounted && _selectedWinlinkCallsign != null) setState(() {});
      },
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'LockState',
      callback: (_, _, _) {
        if (mounted && _selectedWinlinkCallsign != null) setState(() {});
      },
    );

    // Receive satellite tracking updates from the SatelliteHandler.
    _broker.subscribe(
      deviceId: 0,
      name: 'SatellitePositions',
      callback: _onSatellitePositions,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'SatelliteGroundTrack',
      callback: _onSatelliteGroundTrack,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'SelectedSatelliteId',
      callback: _onSelectedSatelliteChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'ShowSatellitesOnMap',
      callback: _onShowSatellitesChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'SatelliteSupport',
      callback: _onSatelliteSupportChanged,
    );
    _broker.subscribe(
      deviceId: 0,
      name: 'MeshCoreSupport',
      callback: (_, _, data) {
        if (!mounted) return;
        setState(() {
          _meshCoreEnabled = data == 1;
          if (!_meshCoreEnabled) _selectedMeshKey = null;
        });
      },
    );
    _broker.subscribeMultiple(
      deviceId: meshCoreDeviceId,
      names: const ['MeshCoreContacts', 'MeshCoreInfo'],
      callback: (_, _, _) {
        if (mounted) setState(_loadMeshStations);
      },
    );
    // Contact names and the "contacts only" filter follow the address book.
    _broker.subscribe(
      deviceId: 0,
      name: 'Stations',
      callback: (_, _, _) {
        _contactsRevision++;
        if (mounted) setState(() {});
      },
    );
    _loadMeshStations();
    // Ask the handler to re-emit its current snapshot (broadcast-only events).
    _broker.dispatch(
      deviceId: 0,
      name: 'SatelliteResync',
      data: null,
      store: false,
    );

    // Keep the APRS-IS visibility filter in sync with the APRS tab.
    _broker.subscribe(
      deviceId: 0,
      name: 'AprsShowAprsIs',
      callback: (_, _, data) {
        final show = (data is int ? data : 1) == 1;
        if (show == _showAprsIs) return;
        if (mounted) setState(() => _showAprsIs = show);
      },
    );

    // --- APRS markers (mirrors the C# APRS Marker Code region) ---
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'AprsFrame',
      callback: _onAprsFrame,
    );
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'AprsStoreReady',
      callback: _onAprsStoreReady,
    );
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'AprsPacketList',
      callback: _onAprsPacketList,
    );
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'AprsPacketsCleared',
      callback: _onAprsPacketsCleared,
    );

    // Persisted internet (APRS-IS) history, served by the APRS-IS manager.
    // Loaded so internet stations from previous sessions appear on the map and
    // are tagged `fromAprsIs` so the "Show Internet Traffic" filter hides them.
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'AprsIsStoreReady',
      callback: _onAprsIsStoreReady,
    );
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'AprsIsPacketList',
      callback: _onAprsIsPacketList,
    );

    // Request the current packet list from the AprsHandler on-demand.
    _broker.dispatch(
      deviceId: _aprsDeviceId,
      name: 'RequestAprsPackets',
      data: null,
      store: false,
    );

    // Request the persisted internet (APRS-IS) history on-demand.
    _broker.dispatch(
      deviceId: _aprsDeviceId,
      name: 'RequestAprsIsPackets',
      data: null,
      store: false,
    );

    // --- Voice / BSS source markers (orange) ---
    // Historical decoded-text entries (with location) and real-time updates.
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'DecodedTextHistory',
      callback: _onDecodedTextHistory,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'TextReady',
      callback: _onTextReady,
    );
    // The broker does not replay stored values to new subscribers, so load any
    // decoded-text history that already carries a location. Without this, a
    // voice/BSS/SARSAT marker decoded before the map tab was first built would
    // not appear until the next decode.
    _loadInitialDecodedTextHistory();

    // --- External serial GPS marker (mirrors the C# MapTabUserControl) ---
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'GpsData',
      callback: _onSerialGpsDataChanged,
    );
    // Load the initial serial GPS position if it is already communicating.
    final initialGps = _broker.getValue<GpsData>(
      _aprsDeviceId,
      'GpsData',
      null,
    );
    if (initialGps != null && initialGps.isFixed) {
      _serialGps = initialGps;
    }

    // --- Radio GPS position markers (mirrors the C# MapTabUserControl) ---
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Position',
      callback: _onRadioPositionChanged,
    );
    // Reload positions whenever the set of connected radios changes so a radio
    // that locks GPS (or connects) after the map tab was first built still gets
    // its marker, even if no further live Position event arrives.
    _broker.subscribe(
      deviceId: _aprsDeviceId,
      name: 'ConnectedRadios',
      callback: _onConnectedRadiosChanged,
    );
    // Track every radio's tunable frequency bands to grey out Winlink gateways
    // the radio cannot reach.
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'FreqRanges',
      callback: _onFreqRangesChanged,
    );
    _rebuildRadioBands();
    // Load initial positions for any already connected radios that have a fix.
    _loadInitialRadioPositions();
  }

  /// Whether a radio position should be shown on the map. Shows the marker when
  /// the radio reports a GPS lock or carries real (non-zero) coordinates, so a
  /// valid position is never hidden by a missing/late `locked` flag.
  static bool _positionHasFix(RadioPosition pos) =>
      pos.locked || pos.latitude != 0 || pos.longitude != 0;

  /// Re-reads the stored position for every connected radio when the connected
  /// radio list changes.
  void _onConnectedRadiosChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    setState(() {
      _loadInitialRadioPositions();
      _gpsRevision++;
      _rebuildRadioBands();
    });
  }

  void _onFreqRangesChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    setState(_rebuildRadioBands);
  }

  /// Rebuilds the aggregated tunable-band list from every connected radio's
  /// reported `FreqRanges`. A frequency is considered tunable when any radio
  /// supports it.
  void _rebuildRadioBands() {
    final radios = _broker.getValueDynamic(_aprsDeviceId, 'ConnectedRadios');
    final bands = <({double lowMhz, double highMhz, int mod})>[];
    if (radios is List) {
      for (final radio in radios) {
        if (radio is! Map) continue;
        final id = radio['DeviceId'] as int? ?? radio['deviceId'] as int?;
        if (id == null || id <= 0) continue;
        bands.addAll(_parseBands(_broker.getValueDynamic(id, 'FreqRanges')));
      }
    }
    _radioBands = bands;
  }

  /// Normalizes a broker `FreqRanges` value (a list of `{lowHz, highHz, mod}`
  /// maps) into MHz bands.
  List<({double lowMhz, double highMhz, int mod})> _parseBands(Object? data) {
    if (data is! List) return const [];
    final bands = <({double lowMhz, double highMhz, int mod})>[];
    for (final e in data) {
      if (e is Map) {
        final low = (e['lowHz'] as num?)?.toDouble();
        final high = (e['highHz'] as num?)?.toDouble();
        final mod = (e['mod'] as num?)?.toInt() ?? 0;
        if (low != null && high != null) {
          bands.add((lowMhz: low / 1000000, highMhz: high / 1000000, mod: mod));
        }
      }
    }
    return bands;
  }

  /// True when [hz] falls in an FM-capable band (FM or DMR, never AM airband).
  /// Falls back to the built-in VHF/UHF limits until a radio reports bands.
  bool _isFreqHzSupported(int hz) {
    final mhz = hz / 1000000;
    if (_radioBands.isNotEmpty) {
      for (final b in _radioBands) {
        if (b.mod == 1) continue; // AM airband — not usable for FM packet
        if (mhz >= b.lowMhz && mhz <= b.highMhz) return true;
      }
      return false;
    }
    if (mhz >= 136 && mhz <= 174) return true;
    if (mhz >= 300 && mhz <= 550) return true;
    return false;
  }

  /// True when the gateway has at least one radio-tunable frequency.
  bool _isGatewaySupported(WinlinkGateway gw) =>
      gw.frequenciesHz.any(_isFreqHzSupported);

  /// Loads the current position for every connected radio so the markers are
  /// present when switching to the Map tab. Mirrors the C#
  /// `LoadInitialRadioPositions`.
  void _loadInitialRadioPositions() {
    final radios = _broker.getValueDynamic(_aprsDeviceId, 'ConnectedRadios');
    if (radios is! List) return;
    final connectedIds = <int>{};
    for (final radio in radios) {
      if (radio is! Map) continue;
      final deviceId = radio['DeviceId'] as int? ?? radio['deviceId'] as int?;
      if (deviceId == null || deviceId <= 0) continue;
      connectedIds.add(deviceId);
      final posData = _broker.getValueDynamic(deviceId, 'Position');
      if (posData is Map) {
        final pos = RadioPosition.fromJson(Map<String, dynamic>.from(posData));
        if (_positionHasFix(pos)) {
          _radioPositions[deviceId] = pos;
        }
      }
    }
    // Drop positions for radios that are no longer connected.
    _radioPositions.removeWhere((id, _) => !connectedIds.contains(id));
  }

  /// Handles radio `Position` updates. Keeps a marker for every radio that has
  /// a valid GPS lock and removes it otherwise, matching the C#
  /// `OnPositionChanged`.
  void _onRadioPositionChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    if (deviceId <= 0) {
      return; // Ignore device 0 (app settings) and invalid ids.
    }
    RadioPosition? pos;
    if (data is RadioPosition) {
      pos = data;
    } else if (data is Map) {
      pos = RadioPosition.fromJson(Map<String, dynamic>.from(data));
    }
    setState(() {
      _gpsRevision++;
      if (pos != null && _positionHasFix(pos)) {
        _radioPositions[deviceId] = pos;
      } else {
        _radioPositions.remove(deviceId);
      }
    });
  }

  /// Handles serial GPS updates. Shows the marker when there is a valid fix and
  /// removes it otherwise, matching the C# `OnSerialGpsDataChanged`.
  void _onSerialGpsDataChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    GpsData? gps;
    if (data is GpsData) {
      gps = data;
    } else if (data is Map) {
      gps = GpsData.fromJson(Map<String, dynamic>.from(data));
    }
    setState(() {
      _gpsRevision++;
      _serialGps = (gps != null && gps.isFixed) ? gps : null;
    });
  }

  void _onAirplanesChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final List<Aircraft> airplanes;
    if (data is List<Aircraft>) {
      airplanes = data;
    } else if (data is List) {
      airplanes = data.whereType<Aircraft>().toList();
    } else {
      airplanes = const [];
    }
    _airplanes = airplanes;
    _airplaneUpdates.value++;
  }

  void _onShowAirplanesChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    setState(() {
      _showAirplanes = (data as int?) == 1;
      if (!_showAirplanes) _airplanes = const [];
    });
  }

  void _onSatellitePositions(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final list = data is List
        ? data.whereType<SatellitePosition>().toList()
        : const <SatellitePosition>[];
    _satellites = list;
    _satelliteUpdates.value++;
  }

  void _onSatelliteGroundTrack(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final track = <List<double>>[];
    if (data is List) {
      for (final e in data) {
        if (e is List && e.length >= 2 && e[0] is num && e[1] is num) {
          track.add([(e[0] as num).toDouble(), (e[1] as num).toDouble()]);
        }
      }
    }
    _satGroundTrack = track;
    _satelliteTrackUpdates.value++;
  }

  void _onSelectedSatelliteChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    final id = data is int ? data : (data is num ? data.toInt() : null);
    _selectedSatId = id;
    _satelliteUpdates.value++;
  }

  void _onShowSatellitesChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    setState(() {
      _showSatellites = (data as int?) == 1;
      if (!_showSatellites) {
        _satellites = const [];
        _satGroundTrack = const [];
      }
    });
  }

  void _onSatelliteSupportChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    setState(() {
      _satelliteSupport = (data as int?) == 1;
      if (!_satelliteSupport) {
        _satellites = const [];
        _satGroundTrack = const [];
      }
    });
  }

  // ---------------------------------------------------------------------------
  // APRS marker handlers
  // ---------------------------------------------------------------------------

  /// The APRS store is ready - request the packet list (once).
  void _onAprsStoreReady(int deviceId, String name, Object? data) {
    if (_historicalPacketsLoaded) return;
    _broker.dispatch(
      deviceId: _aprsDeviceId,
      name: 'RequestAprsPackets',
      data: null,
      store: false,
    );
  }

  /// Loads APRS packets from the on-demand request (history), once.
  void _onAprsPacketList(int deviceId, String name, Object? data) {
    if (_historicalPacketsLoaded) return;
    if (data is! List) return;
    _historicalPacketsLoaded = true;

    var changed = false;
    for (final item in data) {
      if (item is AprsPacket) {
        changed = _processAprsPacket(item) || changed;
      }
    }
    if (changed && mounted) setState(() {});
  }

  /// The APRS-IS (internet) history store is ready - request the persisted
  /// internet packet list (once).
  void _onAprsIsStoreReady(int deviceId, String name, Object? data) {
    if (_historicalAprsIsLoaded) return;
    _broker.dispatch(
      deviceId: _aprsDeviceId,
      name: 'RequestAprsIsPackets',
      data: null,
      store: false,
    );
  }

  /// Loads persisted APRS-IS (internet) packets from the on-demand request,
  /// once. These packets are already tagged `fromAprsIs` by the APRS-IS
  /// manager, so the "Show Internet Traffic" filter can hide them.
  void _onAprsIsPacketList(int deviceId, String name, Object? data) {
    if (_historicalAprsIsLoaded) return;
    if (data is! List) return;
    _historicalAprsIsLoaded = true;

    var changed = false;
    for (final item in data) {
      if (item is AprsPacket) {
        changed = _processAprsPacket(item) || changed;
      }
    }
    if (changed && mounted) setState(() {});
  }

  /// Handles a single incoming APRS frame from the broker.
  void _onAprsFrame(int deviceId, String name, Object? data) {
    if (data is! AprsFrameEventArgs) return;
    if (_processAprsPacket(data.aprsPacket) && mounted) {
      setState(() {});
    }
  }

  /// Handles the `AprsPacketsCleared` event - removes all APRS station markers
  /// and tracks from the map and redraws.
  void _onAprsPacketsCleared(int deviceId, String name, Object? data) {
    if (_aprsStations.isEmpty) {
      _historicalPacketsLoaded = false;
      _historicalAprsIsLoaded = false;
      return;
    }
    _aprsStations.clear();
    _stationRevision++;
    _historicalPacketsLoaded = false;
    _historicalAprsIsLoaded = false;
    if (mounted) setState(() {});
  }

  /// Extracts the callsign/position/time from an [AprsPacket] and updates the
  /// per-callsign marker + track. Returns true when the marker set changed.
  /// Mirrors the C# `ProcessAprsPacketForMap` + `AddMapMarker`.
  bool _processAprsPacket(AprsPacket aprsPacket) {
    final packet = aprsPacket.packet;
    if (packet == null) return false;
    if (!aprsPacket.position.isValid()) return false;

    final lat = aprsPacket.position.coordinateSet.latitude.value;
    final lng = aprsPacket.position.coordinateSet.longitude.value;
    if (lat == 0 && lng == 0) return false;
    if (!_isValidLatLng(lat, lng)) return false;

    // The sender callsign is the second AX.25 address (index 1).
    if (packet.addresses.length < 2) return false;
    final callsign = packet.addresses[1].callSignWithId;
    if (callsign.isEmpty) return false;

    final time = aprsPacket.timeStamp ?? packet.time;
    final point = LatLng(lat, lng);
    final lastMessage = _readableTextFor(aprsPacket);

    final existing = _aprsStations[callsign];
    if (existing != null) {
      existing.update(
        point,
        time,
        fromAprsIs: aprsPacket.fromAprsIs,
        symbolTable: aprsPacket.symbolTable,
        symbolCode: aprsPacket.symbol,
        lastMessage: lastMessage,
      );
    } else {
      _aprsStations[callsign] = _StationMarkerData(
        callsign: callsign,
        position: point,
        time: time,
        isSelf: callsign == 'Self',
        fromAprsIs: aprsPacket.fromAprsIs,
        symbolTable: aprsPacket.symbolTable,
        symbolCode: aprsPacket.symbol,
        lastMessage: lastMessage,
      );
    }
    _stationRevision++;
    return true;
  }

  /// Derives a short human-readable line for a position beacon: the weather
  /// summary when present, otherwise the packet comment (skipping Mic-E types
  /// whose "comment" is binary telemetry). Mirrors the APRS tab's text
  /// derivation. Returns an empty string when there is nothing to show.
  String _readableTextFor(AprsPacket aprsPacket) {
    final weather = aprsPacket.weather;
    if (weather != null && weather.hasData) {
      return weather.toReadableString().trim();
    }
    if (aprsPacket.comment.isNotEmpty &&
        aprsPacket.dataType != PacketDataType.micE &&
        aprsPacket.dataType != PacketDataType.micECurrent &&
        aprsPacket.dataType != PacketDataType.micEOld) {
      return aprsPacket.comment.trim();
    }
    return '';
  }

  // ---------------------------------------------------------------------------
  // Voice / BSS source marker handlers (orange)
  // ---------------------------------------------------------------------------

  /// Loads the currently-stored decoded-text history and processes any entries
  /// that carry a location. Used at init because broker subscriptions do not
  /// replay the last stored value.
  void _loadInitialDecodedTextHistory() {
    final data = _broker.getValueDynamic(
      _aprsDeviceId,
      'DecodedTextHistory',
      null,
    );
    if (data is! List) return;
    for (final entry in data) {
      if (entry is Map) {
        _processVoiceEntry(entry);
        _processSarsatEntry(entry);
        _processRadiosondeEntry(entry);
      }
    }
  }

  /// Handles the DecodedTextHistory event - loads historical voice/BSS entries
  /// that carry a location. Mirrors the C# `OnDecodedTextHistory`.
  void _onDecodedTextHistory(int deviceId, String name, Object? data) {
    if (data is! List) return;
    var changed = false;
    for (final entry in data) {
      if (entry is Map) {
        changed = _processVoiceEntry(entry) || changed;
        changed = _processSarsatEntry(entry) || changed;
        changed = _processRadiosondeEntry(entry) || changed;
      }
    }
    if (changed && mounted) setState(() {});
  }

  /// Handles the TextReady event - processes real-time voice/BSS entries that
  /// carry a location. Mirrors the C# `OnTextReady`.
  void _onTextReady(int deviceId, String name, Object? data) {
    if (data is! Map) return;
    // Only process completed entries (matches the C# guard).
    final completed = data['completed'];
    if (completed is bool && !completed) return;
    final voiceChanged = _processVoiceEntry(data);
    final sarsatChanged = _processSarsatEntry(data);
    final radiosondeChanged = _processRadiosondeEntry(data);
    if ((voiceChanged || sarsatChanged || radiosondeChanged) && mounted) {
      setState(() {});
    }
  }

  /// Adds or updates an orange marker for a voice/BSS source station from a
  /// decoded-text entry map. Returns true when the marker set changed.
  bool _processVoiceEntry(Map<dynamic, dynamic> entry) {
    final source = entry['source'];
    if (source is! String || source.isEmpty) return false;

    final lat = asDouble(entry['latitude']);
    final lng = asDouble(entry['longitude']);
    if (lat == 0 && lng == 0) return false;
    if (!_isValidLatLng(lat, lng)) return false;

    final time = _toDateTime(entry['time']);
    final point = LatLng(lat, lng);
    final text = entry['text'];
    final lastMessage = text is String ? text.trim() : '';

    final existing = _voiceStations[source];
    if (existing != null) {
      existing.update(point, time, lastMessage: lastMessage);
    } else {
      _voiceStations[source] = _StationMarkerData(
        callsign: source,
        position: point,
        time: time,
        isSelf: false,
        lastMessage: lastMessage,
      );
    }
    _stationRevision++;
    return true;
  }

  /// Adds or updates a red "SOS" marker for a decoded SARSAT 406 beacon that
  /// carries a position, keyed by its 15-hex beacon ID. Returns true when the
  /// marker set changed.
  bool _processSarsatEntry(Map<dynamic, dynamic> entry) {
    if (entry['encoding'] != 'Sarsat') return false;
    final lat = asDouble(entry['latitude']);
    final lng = asDouble(entry['longitude']);
    if (lat == 0 && lng == 0) return false;
    if (!_isValidLatLng(lat, lng)) return false;
    final s = entry['sarsat'];
    final hexId = (s is Map ? s['hexId'] as String? : null) ?? 'Beacon';
    final isTest = s is Map && s['isTest'] == true;
    final time = _toDateTime(entry['time']);
    final point = LatLng(lat, lng);
    final existing = _sarsatBeacons[hexId];
    if (existing != null) {
      existing.update(point, time, isTest: isTest);
    } else {
      _sarsatBeacons[hexId] = _StationMarkerData(
        callsign: hexId,
        position: point,
        time: time,
        isSelf: false,
        isTest: isTest,
      );
    }
    _stationRevision++;
    return true;
  }

  /// Adds or updates a light-blue marker for a decoded DFM radiosonde that
  /// carries a position, keyed by its sonde ID. Returns true when the marker
  /// set changed.
  bool _processRadiosondeEntry(Map<dynamic, dynamic> entry) {
    if (entry['encoding'] != 'Radiosonde') return false;
    final lat = asDouble(entry['latitude']);
    final lng = asDouble(entry['longitude']);
    if (lat == 0 && lng == 0) return false;
    if (!_isValidLatLng(lat, lng)) return false;
    final r = entry['radiosonde'];
    final id = (r is Map ? r['sondeId'] as String? : null);
    final key = (id != null && id.isNotEmpty) ? id : 'Radiosonde';
    final time = _toDateTime(entry['time']);
    final point = LatLng(lat, lng);
    final existing = _radiosondeBeacons[key];
    if (existing != null) {
      existing.update(point, time);
    } else {
      _radiosondeBeacons[key] = _StationMarkerData(
        callsign: key,
        position: point,
        time: time,
        isSelf: false,
      );
    }
    _stationRevision++;
    return true;
  }

  static DateTime _toDateTime(Object? v) {
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    if (v is String) return DateTime.tryParse(v) ?? DateTime.now();
    return DateTime.now();
  }

  /// Starts or stops the periodic refresh timer depending on whether a time
  /// filter is active. When a filter is set, the timer fires every 60 seconds
  /// to remove markers that have aged past the threshold.
  void _updateFilterRefreshTimer() {
    _filterRefreshTimer?.cancel();
    _filterRefreshTimer = null;
    if (_markerTimeFilter > 0 && isTabVisible) {
      _filterRefreshTimer = Timer.periodic(const Duration(seconds: 60), (_) {
        _filterRevision++;
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void onTabVisibilityChanged(bool visible) {
    // Only run the marker-ageing refresh timer while the Map tab is on-screen.
    _updateFilterRefreshTimer();
    if (visible) _filterRevision++;
  }

  /// True when [time] is within the active time filter window (or no filter).
  bool _passesTimeFilter(DateTime time) {
    if (_markerTimeFilter == 0) return true;
    final cutoff = time.add(Duration(minutes: _markerTimeFilter));
    return DateTime.now().compareTo(cutoff) <= 0;
  }

  @override
  void dispose() {
    _filterRefreshTimer?.cancel();
    _positionSaveTimer?.cancel();
    _broker.dispose();
    _airplaneUpdates.dispose();
    _satelliteUpdates.dispose();
    _satelliteTrackUpdates.dispose();
    super.dispose();
  }

  /// Load map settings from DataBroker (device 0 = persistent).
  void _loadSettings() {
    // Load position and zoom
    final latStr =
        DataBroker.getValue<String>(0, 'MapLatitude', _defaultLat.toString()) ??
        _defaultLat.toString();
    final lngStr =
        DataBroker.getValue<String>(
          0,
          'MapLongitude',
          _defaultLng.toString(),
        ) ??
        _defaultLng.toString();
    _initialLat = double.tryParse(latStr) ?? _defaultLat;
    _initialLng = double.tryParse(lngStr) ?? _defaultLng;
    // double.tryParse accepts "NaN"/"Infinity", so a previously poisoned
    // MapLatitude/MapLongitude would otherwise reload here and crash the map on
    // every launch (recoverable only by clearing app data). Reject any
    // non-finite / out-of-range value and fall back to the default view.
    if (!_isValidLatLng(_initialLat, _initialLng)) {
      _initialLat = _defaultLat;
      _initialLng = _defaultLng;
    }
    _initialZoom =
        (DataBroker.getValue<int>(0, 'MapZoom', _defaultZoom.toInt()) ??
                _defaultZoom.toInt())
            .toDouble();
    if (!_initialZoom.isFinite) _initialZoom = _defaultZoom;

    // Load settings
    _isOfflineMode =
        (DataBroker.getValue<int>(0, 'MapOfflineMode', 0) ?? 0) == 1;
    _mapSource = _readMapSource();
    final source = _mapSource;
    _tileProvider = source == null
        ? null
        : mapTileProvider(offline: _isOfflineMode, source: source);
    _showTracks = (DataBroker.getValue<int>(0, 'MapShowTracks', 1) ?? 1) == 1;
    _showWeatherRadar =
        (DataBroker.getValue<int>(0, weatherRadarEnabledKey, 0) ?? 0) == 1;
    _largeMarkers =
        (DataBroker.getValue<int>(0, 'MapLargeMarkers', 1) ?? 1) == 1;
    _showAprsSymbols =
        (DataBroker.getValue<int>(0, 'MapShowAprsSymbols', 1) ?? 1) == 1;
    _showAprsIs = (DataBroker.getValue<int>(0, 'AprsShowAprsIs', 1) ?? 1) == 1;
    _markerTimeFilter = DataBroker.getValue<int>(0, 'MapTimeFilter', 0) ?? 0;
    _updateFilterRefreshTimer();
    _showAirplanes =
        (DataBroker.getValue<int>(0, 'ShowAirplanesOnMap', 0) ?? 0) == 1;
    _showWinlinkGateways =
        (DataBroker.getValue<int>(0, 'MapShowWinlinkGateways', 0) ?? 0) == 1;
    _showContactsOnly =
        (DataBroker.getValue<int>(0, 'MapShowContactsOnly', 0) ?? 0) == 1;
    _showSatellites =
        (DataBroker.getValue<int>(0, 'ShowSatellitesOnMap', 0) ?? 0) == 1;
    _satelliteSupport =
        (DataBroker.getValue<int>(0, 'SatelliteSupport', 0) ?? 0) == 1;
    _meshCoreEnabled =
        (DataBroker.getValue<int>(0, 'MeshCoreSupport', 0) ?? 0) == 1;
    _showMeshCore =
        (DataBroker.getValue<int>(0, 'MapShowMeshCore', 1) ?? 1) == 1;
    _selectedSatId = DataBroker.getValue<int>(0, 'SelectedSatelliteId', null);
  }

  /// Called when the map position changes.
  void _onMapPositionChanged(MapCamera camera, bool hasGesture) {
    // During a zoom/pan gesture the layout can momentarily be zero-size (e.g.
    // while an APRS-beacon setState rebuilds the map), producing a non-finite
    // camera. Persisting that would write "NaN"/"Infinity" to storage (which
    // double.tryParse happily reloads on next launch) and camera.zoom.toInt()
    // throws on a non-finite value. Bail out so poison is never stored.
    final center = camera.center;
    if (!center.latitude.isFinite ||
        !center.longitude.isFinite ||
        !camera.zoom.isFinite) {
      return;
    }
    // Force the map to always stay north-up. Even though the rotate gesture is
    // disabled, other paths (keyboard/cursor rotation, restored state) can
    // leave the camera tilted with no UI to correct it (issue #30). Snap any
    // residual rotation back to zero after the current frame to avoid
    // re-entrancy with the in-progress position change.
    if (camera.rotation != 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_mapController.camera.rotation != 0) {
          _mapController.rotate(0);
        }
      });
    }
    // Debounce: a gesture fires this on every frame, so persist only once the
    // camera has settled to avoid a SharedPreferences write storm.
    _positionSaveTimer?.cancel();
    _positionSaveTimer = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      _broker.dispatch(
        deviceId: 0,
        name: 'MapLatitude',
        data: center.latitude.toString(),
      );
      _broker.dispatch(
        deviceId: 0,
        name: 'MapLongitude',
        data: center.longitude.toString(),
      );
      _broker.dispatch(deviceId: 0, name: 'MapZoom', data: camera.zoom.toInt());
    });
  }

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    if (currentZoom < 18) {
      _mapController.move(_mapController.camera.center, currentZoom + 1);
    }
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    if (currentZoom > 3) {
      _mapController.move(_mapController.camera.center, currentZoom - 1);
    }
  }

  /// Toggles the distance measuring tool. When turning it on, the two markers
  /// are seeded near the left/right thirds of the current view so the user can
  /// immediately drag them to the points of interest.
  void _toggleMeasuring() {
    setState(() {
      _isMeasuring = !_isMeasuring;
      _draggingMeasureIndex = null;
      if (_isMeasuring) {
        final bounds = _mapController.camera.visibleBounds;
        final lat = _mapController.camera.center.latitude;
        final span = bounds.east - bounds.west;
        _measureStart = LatLng(lat, bounds.west + span * 0.3);
        _measureEnd = LatLng(lat, bounds.east - span * 0.3);
      }
    });
  }

  /// Great-circle distance between the two measuring markers, in meters.
  /// Returns null when the tool is inactive or a marker is missing.
  double? get _measureDistanceMeters {
    final start = _measureStart;
    final end = _measureEnd;
    if (!_isMeasuring || start == null || end == null) return null;
    return const Distance().as(LengthUnit.Meter, start, end);
  }

  /// Centers the map on the next available GPS position, cycling through every
  /// connected radio's GPS lock and the serial GPS fix on repeated presses.
  /// Mirrors the C# `centerToGpsButton_Click`.
  void _centerToGps() {
    final targets = _centerToGpsTargets;
    if (targets.isEmpty) return;

    if (_centerToGpsCycleIndex >= targets.length) _centerToGpsCycleIndex = 0;
    final target = targets[_centerToGpsCycleIndex];
    _centerToGpsCycleIndex = (_centerToGpsCycleIndex + 1) % targets.length;

    _mapController.move(target, _mapController.camera.zoom);
  }

  void _showMenu(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final RenderBox button = context.findRenderObject() as RenderBox;
    final Offset offset = button.localToGlobal(Offset.zero);

    // Check if airplane server is configured
    final airplaneServer =
        DataBroker.getValue<String>(0, 'AirplaneServer', '') ?? '';
    final showAirplanesOption = airplaneServer.isNotEmpty;

    // Compact menu item style
    const menuItemPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 4);
    const menuItemHeight = 32.0;

    final position = RelativeRect.fromLTRB(
      offset.dx,
      offset.dy + button.size.height,
      offset.dx + button.size.width,
      offset.dy,
    );

    showMenu<String>(
      context: context,
      position: position,
      items: [
        PopupMenuItem<String>(
          value: 'offline',
          height: menuItemHeight,
          padding: menuItemPadding,
          child: Row(
            children: [
              SizedBox(
                width: 20,
                child: _isOfflineMode
                    ? const Text('✓', style: TextStyle(fontSize: 14))
                    : null,
              ),
              Text(l10n.mapOfflineMode),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'cache',
          height: menuItemHeight,
          padding: menuItemPadding,
          enabled: !_isOfflineMode,
          child: Row(
            children: [const SizedBox(width: 20), Text(l10n.mapCacheArea)],
          ),
        ),
        const PopupMenuDivider(height: 8),
        PopupMenuItem<String>(
          value: 'centerGps',
          height: menuItemHeight,
          padding: menuItemPadding,
          enabled: _centerToGpsEnabled,
          child: Row(
            children: [const SizedBox(width: 20), Text(l10n.mapCenterGps)],
          ),
        ),
        const PopupMenuDivider(height: 8),
        PopupMenuItem<String>(
          value: 'tracks',
          height: menuItemHeight,
          padding: menuItemPadding,
          child: Row(
            children: [
              SizedBox(
                width: 20,
                child: _showTracks
                    ? const Text('✓', style: TextStyle(fontSize: 14))
                    : null,
              ),
              Text(l10n.mapShowTracks),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'markers',
          height: menuItemHeight,
          padding: menuItemPadding,
          child: Row(
            children: [
              const SizedBox(width: 20),
              Text(l10n.mapShowMarkers),
              const Spacer(),
              Text(
                _markerFilterLabel(_markerTimeFilter),
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              const Icon(Icons.arrow_right, size: 18),
            ],
          ),
        ),
        if (showAirplanesOption)
          PopupMenuItem<String>(
            value: 'airplanes',
            height: menuItemHeight,
            padding: menuItemPadding,
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  child: _showAirplanes
                      ? const Text('✓', style: TextStyle(fontSize: 14))
                      : null,
                ),
                Text(AppLocalizations.of(context).mapShowAirplanes),
              ],
            ),
          ),
        PopupMenuItem<String>(
          value: 'weatherRadar',
          height: menuItemHeight,
          padding: menuItemPadding,
          child: Row(
            children: [
              SizedBox(
                width: 20,
                child: _showWeatherRadar
                    ? const Text('✓', style: TextStyle(fontSize: 14))
                    : null,
              ),
              Expanded(child: Text(l10n.mapWeatherRadar)),
            ],
          ),
        ),
        if (_satelliteSupport)
          PopupMenuItem<String>(
            value: 'satellites',
            height: menuItemHeight,
            padding: menuItemPadding,
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  child: _showSatellites
                      ? const Text('✓', style: TextStyle(fontSize: 14))
                      : null,
                ),
                const Text('Show Satellites'),
              ],
            ),
          ),
        PopupMenuItem<String>(
          value: 'largeMarkers',
          height: menuItemHeight,
          padding: menuItemPadding,
          child: Row(
            children: [
              SizedBox(
                width: 20,
                child: _largeMarkers
                    ? const Text('✓', style: TextStyle(fontSize: 14))
                    : null,
              ),
              Text(AppLocalizations.of(context).mapLargeMarkers),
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
              Text(AppLocalizations.of(context).aprsShowAprsIs),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'aprsSymbols',
          height: menuItemHeight,
          padding: menuItemPadding,
          child: Row(
            children: [
              SizedBox(
                width: 20,
                child: _showAprsSymbols
                    ? const Text('✓', style: TextStyle(fontSize: 14))
                    : null,
              ),
              Text(AppLocalizations.of(context).mapShowAprsSymbols),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'winlinkGateways',
          height: menuItemHeight,
          padding: menuItemPadding,
          child: Row(
            children: [
              SizedBox(
                width: 20,
                child: _showWinlinkGateways
                    ? const Text('✓', style: TextStyle(fontSize: 14))
                    : null,
              ),
              Text(AppLocalizations.of(context).mapShowWinlinkGateways),
            ],
          ),
        ),
        if (_meshCoreEnabled)
          PopupMenuItem<String>(
            value: 'meshCore',
            height: menuItemHeight,
            padding: menuItemPadding,
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  child: _showMeshCore
                      ? const Text('✓', style: TextStyle(fontSize: 14))
                      : null,
                ),
                Text(AppLocalizations.of(context).mapShowMeshCore),
              ],
            ),
          ),
        if (windowService.canDetach) ...[
          const PopupMenuDivider(height: 8),
          PopupMenuItem<String>(
            value: 'detach',
            height: menuItemHeight,
            padding: menuItemPadding,
            child: Row(
              children: [
                const SizedBox(width: 20),
                Text(AppLocalizations.of(context).tabDetach),
              ],
            ),
          ),
        ],
      ],
    ).then((value) {
      if (value == null) return;
      switch (value) {
        case 'offline':
          setState(() {
            _isOfflineMode = !_isOfflineMode;
            // Recreate the tile provider so it stops/starts hitting the
            // network. The keyed TileLayer (see build) disposes the old
            // provider's HTTP client and reloads tiles in the new mode.
            final source = _mapSource;
            _tileProvider = source == null
                ? null
                : mapTileProvider(offline: _isOfflineMode, source: source);
          });
          _broker.dispatch(
            deviceId: 0,
            name: 'MapOfflineMode',
            data: _isOfflineMode ? 1 : 0,
          );
          break;
        case 'tracks':
        case 'weatherRadar':
        case 'airplanes':
        case 'satellites':
        case 'largeMarkers':
        case 'showAprsIs':
        case 'aprsSymbols':
        case 'winlinkGateways':
        case 'meshCore':
          _toggleLayer(value);
          break;
        case 'markers':
          // Open the cascading time-filter submenu, anchored at the same
          // position as the main menu (mirrors the C# "Show Markers" submenu).
          if (context.mounted) _showMarkerFilterMenu(context, position);
          break;
        case 'centerGps':
          _centerToGps();
          break;
        case 'detach':
          windowService.createWindow('map');
          break;
        case 'cache':
          setState(() {
            _isSelectingCacheArea = true;
            _cacheSelectionStart = null;
            _cacheSelectionEnd = null;
          });
          break;
      }
    });
  }

  void _toggleLayer(String value) {
    switch (value) {
      case 'tracks':
        setState(() => _showTracks = !_showTracks);
        _broker.dispatch(
          deviceId: 0,
          name: 'MapShowTracks',
          data: _showTracks ? 1 : 0,
        );
        break;
      case 'weatherRadar':
        _broker.dispatch(
          deviceId: 0,
          name: weatherRadarEnabledKey,
          data: _showWeatherRadar ? 0 : 1,
        );
        break;
      case 'airplanes':
        setState(() => _showAirplanes = !_showAirplanes);
        _broker.dispatch(
          deviceId: 0,
          name: 'ShowAirplanesOnMap',
          data: _showAirplanes ? 1 : 0,
        );
        break;
      case 'satellites':
        setState(() => _showSatellites = !_showSatellites);
        _broker.dispatch(
          deviceId: 0,
          name: 'ShowSatellitesOnMap',
          data: _showSatellites ? 1 : 0,
        );
        break;
      case 'largeMarkers':
        setState(() => _largeMarkers = !_largeMarkers);
        _broker.dispatch(
          deviceId: 0,
          name: 'MapLargeMarkers',
          data: _largeMarkers ? 1 : 0,
        );
        break;
      case 'showAprsIs':
        setState(() => _showAprsIs = !_showAprsIs);
        _broker.dispatch(
          deviceId: 0,
          name: 'AprsShowAprsIs',
          data: _showAprsIs ? 1 : 0,
        );
        break;
      case 'aprsSymbols':
        setState(() => _showAprsSymbols = !_showAprsSymbols);
        _broker.dispatch(
          deviceId: 0,
          name: 'MapShowAprsSymbols',
          data: _showAprsSymbols ? 1 : 0,
        );
        break;
      case 'winlinkGateways':
        setState(() => _showWinlinkGateways = !_showWinlinkGateways);
        _broker.dispatch(
          deviceId: 0,
          name: 'MapShowWinlinkGateways',
          data: _showWinlinkGateways ? 1 : 0,
        );
        break;
      case 'meshCore':
        if (!_meshCoreEnabled) break;
        setState(() {
          _showMeshCore = !_showMeshCore;
          if (!_showMeshCore) _selectedMeshKey = null;
        });
        _broker.dispatch(
          deviceId: 0,
          name: 'MapShowMeshCore',
          data: _showMeshCore ? 1 : 0,
        );
        break;
    }
  }

  /// Time-filter options shown under "Show Markers", mirroring the C#
  /// `MapTabUserControl` submenu (label, minutes; 0 = show all).
  static const List<(String, int)> _markerFilterOptions = [
    ('All', 0),
    ('Last 30 Minutes', 30),
    ('Last Hour', 60),
    ('Last 6 Hours', 360),
    ('Last 12 Hours', 720),
    ('Last 24 Hours', 1440),
  ];

  /// Formats a [DateTime] for marker tooltips using OS locale (no seconds).
  String _formatTime(DateTime dt) {
    final local = dt.toLocal();
    return DateFormat.yMd().add_Hm().format(local);
  }

  /// Human-readable label for the active marker time filter (in minutes).
  String _markerFilterLabel(int minutes) {
    final l10n = AppLocalizations.of(context);
    switch (minutes) {
      case 0:
        return l10n.mapFilterAll;
      case 30:
        return l10n.mapFilterLast30;
      case 60:
        return l10n.mapFilterLastHour;
      case 360:
        return l10n.mapFilterLast6;
      case 720:
        return l10n.mapFilterLast12;
      case 1440:
        return l10n.mapFilterLast24;
    }
    return l10n.mapFilterAll;
  }

  /// Opens the cascading "Show Markers" time-filter submenu. Selecting an
  /// option updates `MapTimeFilter` so only recent markers/tracks are shown.
  void _showMarkerFilterMenu(BuildContext context, RelativeRect position) {
    const menuItemPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 4);
    const menuItemHeight = 32.0;

    showMenu<int>(
      context: context,
      position: position,
      items: [
        for (final (_, minutes) in _markerFilterOptions)
          PopupMenuItem<int>(
            value: minutes,
            height: menuItemHeight,
            padding: menuItemPadding,
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  child: _markerTimeFilter == minutes
                      ? const Text('✓', style: TextStyle(fontSize: 14))
                      : null,
                ),
                Text(_markerFilterLabel(minutes)),
              ],
            ),
          ),
        const PopupMenuDivider(height: 8),
        PopupMenuItem<int>(
          value: -1,
          height: menuItemHeight,
          padding: menuItemPadding,
          child: Row(
            children: [
              SizedBox(
                width: 20,
                child: _showContactsOnly
                    ? const Text('✓', style: TextStyle(fontSize: 14))
                    : null,
              ),
              Text(AppLocalizations.of(context).mapShowContactsOnly),
            ],
          ),
        ),
      ],
    ).then((value) {
      if (value == null) return;
      if (value == -1) {
        setState(() {
          _showContactsOnly = !_showContactsOnly;
        });
        _broker.dispatch(
          deviceId: 0,
          name: 'MapShowContactsOnly',
          data: _showContactsOnly ? 1 : 0,
        );
        return;
      }
      if (value == _markerTimeFilter) return;
      setState(() {
        _markerTimeFilter = value;
      });
      _updateFilterRefreshTimer();
      _broker.dispatch(deviceId: 0, name: 'MapTimeFilter', data: value);
    });
  }

  /// Builds the airplane markers for aircraft that have a known position.
  List<Marker> _buildAirplaneMarkers() {
    final markers = <Marker>[];
    for (final aircraft in _airplanes) {
      if (!aircraft.hasPosition) continue;
      if (!_isValidLatLng(aircraft.latitude!, aircraft.longitude!)) continue;
      markers.add(
        Marker(
          point: LatLng(aircraft.latitude!, aircraft.longitude!),
          width: 40,
          height: 40,
          child: _buildAirplaneMarker(aircraft),
        ),
      );
    }
    return markers;
  }

  Widget _buildAirplaneMarker(Aircraft aircraft) {
    final label = (aircraft.flight != null && aircraft.flight!.isNotEmpty)
        ? aircraft.flight!
        : (aircraft.hex ?? AppLocalizations.of(context).commonUnknown);
    // The Material "flight" glyph points straight up (north), so rotate it
    // directly by the reported track (0° = north, increasing clockwise).
    final angle = (aircraft.track ?? 0) * math.pi / 180;
    return Tooltip(
      message:
          'Flight: $label\n'
          'Altitude: ${aircraft.getAltitudeDisplay()} ft',
      child: Transform.rotate(
        angle: angle,
        child: const Icon(Icons.flight, color: Color(0xFF1565C0), size: 26),
      ),
    );
  }

  /// Orders [markers] by latitude, northernmost first, so that markers further
  /// south are drawn on top of those to their north. Ties keep their original
  /// order.
  List<Marker> _sortNorthToSouth(List<Marker> markers) {
    final indexed = markers.indexed.toList()
      ..sort((a, b) {
        final c = b.$2.point.latitude.compareTo(a.$2.point.latitude);
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });
    return [for (final e in indexed) e.$2];
  }

  /// Height of the small position spike drawn under Winlink gateway icons.
  static const double _winlinkSpikeHeight = 8;

  // ---------------------------------------------------------------------------
  // MeshCore nodes
  // ---------------------------------------------------------------------------

  static const Color _meshColor = Color(0xFF00897B);
  static const Color _meshSelfColor = Color(0xFF004D40);

  /// Rebuilds [_meshStations] from the companion's contacts and its own
  /// advertised position (device 204).
  void _loadMeshStations() {
    final stations = <_MeshStation>[];
    final info = _broker.getValueDynamic(meshCoreDeviceId, 'MeshCoreInfo');
    if (info is Map) {
      final lat = (info['lat'] as num?)?.toDouble();
      final lon = (info['lon'] as num?)?.toDouble();
      final key = info['publicKey']?.toString() ?? '';
      if (lat != null && lon != null && _isValidLatLng(lat, lon)) {
        stations.add(
          _MeshStation(
            key: key,
            name: info['name']?.toString() ?? '',
            type: MeshCoreAdvType.chat,
            position: LatLng(lat, lon),
            lastHeard: null,
            isSelf: true,
          ),
        );
      }
    }
    final contacts = _broker.getValueDynamic(
      meshCoreDeviceId,
      'MeshCoreContacts',
    );
    if (contacts is List) {
      for (final c in contacts.whereType<Map>()) {
        final lat = (c['lat'] as num?)?.toDouble();
        final lon = (c['lon'] as num?)?.toDouble();
        if (lat == null || lon == null || !_isValidLatLng(lat, lon)) continue;
        // lastmod is stamped by the companion's clock (synced to this
        // computer); the advert time is the remote node's clock.
        final secs =
            (c['lastMod'] as num?)?.toInt() ??
            (c['lastAdvert'] as num?)?.toInt() ??
            0;
        stations.add(
          _MeshStation(
            key: c['key']?.toString() ?? '',
            name: c['name']?.toString() ?? '',
            type: (c['type'] as num?)?.toInt() ?? MeshCoreAdvType.none,
            position: LatLng(lat, lon),
            lastHeard: secs > 0
                ? DateTime.fromMillisecondsSinceEpoch(secs * 1000)
                : null,
          ),
        );
      }
    }
    _meshStations = stations;
  }

  /// Address-book MeshCore users: public-key hex -> station.
  Map<String, StationInfo> _meshContacts() {
    final result = <String, StationInfo>{};
    final raw = _broker.getValueDynamic(0, 'Stations', null);
    if (raw is! List) return result;
    for (final item in raw) {
      if (item is! Map) continue;
      final s = StationInfo.fromJson(Map<String, dynamic>.from(item));
      if (s.stationType == StationType.meshCore) {
        result[s.callsign.toLowerCase()] = s;
      }
    }
    return result;
  }

  /// MeshCore nodes currently drawn: the feature and layer are enabled, the
  /// node passes the marker age filter and, with "Show Contacts Only", is a
  /// MeshCore user in the address book (the companion itself always shows).
  List<_MeshStation> _visibleMeshStations() {
    if (!_meshCoreEnabled || !_showMeshCore) return const [];
    final contacts = _showContactsOnly ? _meshContacts() : null;
    return [
      for (final s in _meshStations)
        if (s.isSelf ||
            ((s.lastHeard == null || _passesTimeFilter(s.lastHeard!)) &&
                (contacts == null || contacts.containsKey(s.key))))
          s,
    ];
  }

  _MeshStation? get _selectedMeshStation {
    final key = _selectedMeshKey;
    if (key == null) return null;
    return _visibleMeshStations().where((s) => s.key == key).firstOrNull;
  }

  IconData _meshTypeIcon(int type) => switch (type) {
    MeshCoreAdvType.repeater => Icons.settings_input_antenna,
    MeshCoreAdvType.room => Icons.forum,
    MeshCoreAdvType.sensor => Icons.sensors,
    _ => Icons.person,
  };

  String _meshTypeLabel(int type) {
    final l10n = AppLocalizations.of(context);
    return switch (type) {
      MeshCoreAdvType.repeater => l10n.meshTypeRepeater,
      MeshCoreAdvType.room => l10n.meshTypeRoom,
      MeshCoreAdvType.sensor => l10n.meshTypeSensor,
      _ => l10n.meshTypeCompanion,
    };
  }

  /// Display name: the address-book name when the node is a contact.
  String _meshDisplayName(_MeshStation s, Map<String, StationInfo> contacts) {
    final name = contacts[s.key]?.name ?? '';
    if (name.isNotEmpty) return name;
    return s.name.isNotEmpty ? s.name : meshCoreFingerprint(s.key);
  }

  List<Marker> _buildMeshCoreMarkers() {
    final contacts = _meshContacts();
    final double size = _largeMarkers ? 24 : 18;
    return [
      for (final s in _visibleMeshStations())
        Marker(
          point: s.position,
          width: size + 6,
          height: size + 6 + _winlinkSpikeHeight,
          alignment: Alignment.topCenter,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _onMeshTap(d.globalPosition, s),
            onSecondaryTapUp: (d) => _onMeshContextMenu(d.globalPosition, s),
            onLongPressStart: (d) => _onMeshContextMenu(d.globalPosition, s),
            child: Tooltip(
              message:
                  '${_meshDisplayName(s, contacts)}\n'
                  '${_meshTypeLabel(s.type)}'
                  '${s.lastHeard == null ? '' : '\n${_formatTime(s.lastHeard!)}'}',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: size + 6,
                    height: size + 6,
                    decoration: BoxDecoration(
                      color: s.isSelf ? _meshSelfColor : _meshColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Icon(
                      _meshTypeIcon(s.type),
                      color: Colors.white,
                      size: size * 0.7,
                    ),
                  ),
                  CustomPaint(
                    size: const Size(8, _winlinkSpikeHeight),
                    painter: _MarkerSpikePainter(
                      s.isSelf ? _meshSelfColor : _meshColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ];
  }

  void _onMeshTap(Offset globalPosition, _MeshStation s) {
    final near = _entitiesNear(s.position);
    if (near.length > 1) {
      _showEntityPicker(globalPosition, near, forContextMenu: false);
    } else {
      _selectMesh(s);
    }
  }

  void _onMeshContextMenu(Offset globalPosition, _MeshStation s) {
    final near = _entitiesNear(s.position);
    if (near.length > 1) {
      _showEntityPicker(globalPosition, near, forContextMenu: true);
    } else {
      _showMeshActionMenu(globalPosition, s);
    }
  }

  void _selectMesh(_MeshStation s) {
    setState(() {
      _selectedStationCallsign = null;
      _selectedWinlinkCallsign = null;
      _selectedMeshKey = s.key;
    });
    final cs = _meshCallsign(s, _meshContacts());
    if (cs != null) _lookupLicense(cs);
  }

  /// The callsign a MeshCore node's name starts with (e.g. "KK7VZT Base"),
  /// preferring the name the node advertises over the address-book name.
  String? _meshCallsign(_MeshStation s, Map<String, StationInfo> contacts) =>
      callsignFromName(s.name) ?? callsignFromName(contacts[s.key]?.name ?? '');

  /// Only other chat nodes take direct messages and can be contacts.
  bool _meshIsUser(_MeshStation s) =>
      !s.isSelf && s.type == MeshCoreAdvType.chat && s.key.isNotEmpty;

  Future<void> _showMeshActionMenu(
    Offset globalPosition,
    _MeshStation s,
  ) async {
    final l10n = AppLocalizations.of(context);
    final contacts = _meshContacts();
    final isContact = contacts.containsKey(s.key);
    Widget item(IconData icon, String text) => Row(
      children: [Icon(icon, size: 18), const SizedBox(width: 8), Text(text)],
    );
    final action = await showMenu<String>(
      context: context,
      position: _menuPositionAt(globalPosition),
      items: [
        PopupMenuItem<String>(
          enabled: false,
          height: 28,
          child: Text(
            _meshDisplayName(s, contacts),
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ),
        const PopupMenuDivider(height: 8),
        if (_meshIsUser(s)) ...[
          PopupMenuItem<String>(
            value: 'message',
            height: 40,
            child: item(Icons.chat_bubble_outline, l10n.mapStationMessage),
          ),
          PopupMenuItem<String>(
            value: 'contact',
            height: 40,
            child: isContact
                ? item(Icons.edit_outlined, l10n.commonEditEllipsis)
                : item(Icons.person_add_alt, l10n.mapStationAddContact),
          ),
        ],
        PopupMenuItem<String>(
          value: 'center',
          height: 40,
          child: item(Icons.my_location, l10n.mapStationCenter),
        ),
        if (s.key.isNotEmpty)
          PopupMenuItem<String>(
            value: 'copy',
            height: 40,
            child: item(Icons.copy, l10n.meshCopyPublicKey),
          ),
        if (_meshCallsign(s, contacts) != null)
          PopupMenuItem<String>(
            value: 'lookup',
            height: 40,
            child: item(Icons.badge_outlined, l10n.callsignLookup),
          ),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case 'message':
        _messageMesh(s);
      case 'contact':
        _editMeshContact(s, contacts[s.key]);
      case 'center':
        _mapController.move(
          s.position,
          math.max(_mapController.camera.zoom, 16.0),
        );
      case 'copy':
        await Clipboard.setData(ClipboardData(text: s.key));
      case 'lookup':
        CallsignLookupDialog.show(
          context,
          initialCallsign: _meshCallsign(s, contacts),
        );
    }
  }

  /// Switches to the MeshCore tab and opens the conversation with [s].
  void _messageMesh(_MeshStation s) {
    _broker.dispatch(
      deviceId: 0,
      name: 'RequestSelectTab',
      data: 'MeshCore',
      store: false,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _broker.dispatch(
        deviceId: meshCoreDeviceId,
        name: 'MeshCoreOpenConversation',
        data: 'user:${meshCorePeerForKey(s.key)}',
        store: true,
      );
    });
  }

  Future<void> _editMeshContact(_MeshStation s, StationInfo? existing) =>
      _addContactFrom(
        existing ??
            StationInfo(
              callsign: s.key,
              name: s.name,
              stationType: StationType.meshCore,
            ),
      );

  Widget _buildMeshInfoCard(_MeshStation s) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final contacts = _meshContacts();
    final contact = contacts[s.key];
    final own = _ownPosition;
    String? relative;
    if (own != null && !s.isSelf) {
      final meters = const Distance().as(LengthUnit.Meter, own, s.position);
      final compass = _compass8(_bearingBetween(own, s.position));
      relative = '$compass  •  ${_formatDistanceShort(meters)}';
    }
    final small = TextStyle(fontSize: 12, color: scheme.onSurfaceVariant);
    final callsign = _meshCallsign(s, contacts);
    final grade = callsign == null ? null : _licenseGradeText(callsign);
    final license = callsign == null ? null : _buildLicenseLine(callsign);
    return Positioned(
      left: 8,
      right: 8,
      bottom: 8,
      child: Card(
        margin: EdgeInsets.zero,
        color: scheme.surface.withValues(alpha: 0.95),
        child: _buildInfoCardLayout(
          leading: ContactAvatar(
            callsign: s.key,
            avatarIcon: contact?.avatarIcon,
            avatarImage: contact?.avatarImage,
            initials: nameInitials(_meshDisplayName(s, contacts)),
            radius: 20,
          ),
          details: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(_meshTypeIcon(s.type), size: 14, color: _meshColor),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      _meshDisplayName(s, contacts),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      [_meshTypeLabel(s.type), ?grade].join('  •  '),
                      style: small,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              ?license,
              if (relative != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    children: [
                      Icon(
                        Icons.near_me,
                        size: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          relative,
                          style: small,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  [
                    meshCoreFingerprint(s.key),
                    if (s.lastHeard != null) _formatTime(s.lastHeard!),
                  ].join('  •  '),
                  style: small,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          actions: [
            if (_meshIsUser(s)) ...[
              IconButton(
                tooltip: l10n.mapStationMessage,
                icon: const Icon(Icons.chat_bubble_outline, size: 20),
                onPressed: () => _messageMesh(s),
              ),
              if (contact == null)
                IconButton(
                  tooltip: l10n.mapStationAddContact,
                  icon: const Icon(Icons.person_add_alt, size: 20),
                  onPressed: () => _editMeshContact(s, null),
                ),
            ],
            IconButton(
              tooltip: l10n.mapStationCenter,
              icon: const Icon(Icons.center_focus_strong, size: 20),
              onPressed: () => _mapController.move(
                s.position,
                math.max(_mapController.camera.zoom, 16.0),
              ),
            ),
            IconButton(
              tooltip: l10n.commonClose,
              icon: const Icon(Icons.close, size: 20),
              onPressed: () => setState(() => _selectedMeshKey = null),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds a marker for each offline Winlink gateway visible in the current
  /// viewport. Gated on zoom and capped so a dense region can't flood the map
  /// with thousands of pins.
  List<Marker> _buildWinlinkGatewayMarkers() {
    final service = WinlinkGatewayService.instance;
    if (!service.isAvailable) return const [];
    final LatLngBounds bounds;
    final double zoom;
    try {
      bounds = _mapController.camera.visibleBounds;
      zoom = _mapController.camera.zoom;
    } catch (_) {
      return const []; // Camera not laid out yet.
    }
    if (zoom < 6) return const [];
    final gateways = _gatewaysWithin(bounds);
    final markers = <Marker>[];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    for (final gw in gateways.take(400)) {
      if (!_isValidLatLng(gw.latitude, gw.longitude)) continue;
      // Grey the pin when the radio cannot tune any of the gateway's channels.
      // A small spike under the icon marks the exact position (its tip sits on
      // the gateway's coordinates).
      final supported = _isGatewaySupported(gw);
      final color = supported
          ? (isDark ? Colors.purple.shade200 : const Color(0xFF6A1B9A))
          : (isDark ? Colors.grey.shade400 : Colors.grey);
      markers.add(
        Marker(
          point: LatLng(gw.latitude, gw.longitude),
          width: 30,
          height: 22 + _winlinkSpikeHeight,
          alignment: Alignment.topCenter,
          child: _wrapWinlinkMenu(
            gw,
            Tooltip(
              message:
                  '${gw.callsign}\n'
                  '${gw.channels.map((channel) => '${(channel.frequencyHz / 1e6).toStringAsFixed(3)} MHz (${channel.modeLabel})').join('\n')}',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.cell_tower, color: color, size: 22),
                  CustomPaint(
                    size: const Size(8, _winlinkSpikeHeight),
                    painter: _MarkerSpikePainter(color),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return markers;
  }

  /// Wraps a Winlink gateway marker so a tap opens its info bar and a
  /// right-click / long-press opens its context menu.
  Widget _wrapWinlinkMenu(WinlinkGateway gw, Widget child) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) => _selectWinlinkFromTap(d.globalPosition, gw),
      onSecondaryTapUp: (d) => _showWinlinkContextMenu(d.globalPosition, gw),
      onLongPressStart: (d) => _showWinlinkContextMenu(d.globalPosition, gw),
      child: child,
    );
  }

  void _selectWinlinkFromTap(Offset globalPosition, WinlinkGateway gw) {
    final near = _entitiesNear(LatLng(gw.latitude, gw.longitude));
    if (near.length > 1) {
      _showEntityPicker(globalPosition, near, forContextMenu: false);
    } else {
      _selectWinlink(gw);
    }
  }

  void _selectWinlink(WinlinkGateway gw) {
    setState(() {
      _selectedStationCallsign = null;
      _selectedMeshKey = null;
      _selectedWinlinkCallsign = gw.callsign;
    });
    _lookupLicense(gw.callsign);
  }

  /// Looks [callsign] up in the offline callsign database (when installed) and
  /// stores the record so the bottom info bar can show a compact summary. The
  /// service strips any `-SSID` internally.
  Future<void> _lookupLicense(String callsign) async {
    setState(() {
      _licenseCallsign = callsign;
      _license = null;
    });
    final service = CallsignLookupService.instance;
    if (!service.isAvailable) return;
    try {
      final result = await service.lookup(callsign);
      if (!mounted || _licenseCallsign != callsign) return;
      setState(() => _license = result?.record);
    } catch (_) {}
  }

  /// Just the license class/grade (e.g. "Technician", "General") from the
  /// offline callsign database for [callsign], or null when unknown. Shown
  /// inline next to the callsign in the info bar.
  String? _licenseGradeText(String callsign) {
    if (_licenseCallsign != callsign) return null;
    return licenseGradeText(_license);
  }

  /// The "name • location" summary as its own info-bar row (icon + text). The
  /// license class/grade is shown inline next to the callsign instead.
  Widget? _buildLicenseLine(String callsign) {
    if (_licenseCallsign != callsign) return null;
    return buildLicenseLine(context, _license);
  }

  /// Opens the Winlink gateway context menu, showing the overlap picker first
  /// when several stations/gateways sit under the tapped point.
  void _showWinlinkContextMenu(Offset globalPosition, WinlinkGateway gw) {
    final near = _entitiesNear(LatLng(gw.latitude, gw.longitude));
    if (near.length > 1) {
      _showEntityPicker(globalPosition, near, forContextMenu: true);
    } else {
      _showWinlinkActionMenu(globalPosition, gw);
    }
  }

  /// Per-gateway actions: add as a Winlink contact, zoom to it, or look up the
  /// callsign.
  Future<void> _showWinlinkActionMenu(
    Offset globalPosition,
    WinlinkGateway gw,
  ) async {
    final l10n = AppLocalizations.of(context);
    final action = await showMenu<String>(
      context: context,
      position: _menuPositionAt(globalPosition),
      items: [
        PopupMenuItem<String>(
          enabled: false,
          height: 28,
          child: Text(
            gw.callsign,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ),
        const PopupMenuDivider(height: 8),
        if (!_hasContactOfType(gw.callsign, StationType.winlink))
          PopupMenuItem<String>(
            value: 'addWinlink',
            height: 40,
            child: Row(
              children: [
                const Icon(Icons.person_add_alt, size: 18),
                const SizedBox(width: 8),
                Text(l10n.mapStationAddWinlink),
              ],
            ),
          ),
        if (_canSyncMail)
          PopupMenuItem<String>(
            value: 'syncMail',
            height: 40,
            enabled: _canSyncMailWith(gw),
            child: Row(
              children: [
                const Icon(Icons.sync, size: 18),
                const SizedBox(width: 8),
                Text(l10n.mapWinlinkSyncMail),
              ],
            ),
          ),
        PopupMenuItem<String>(
          value: 'center',
          height: 40,
          child: Row(
            children: [
              const Icon(Icons.my_location, size: 18),
              const SizedBox(width: 8),
              Text(l10n.mapStationCenter),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'lookup',
          height: 40,
          child: Row(
            children: [
              const Icon(Icons.badge_outlined, size: 18),
              const SizedBox(width: 8),
              Text(l10n.callsignLookup),
            ],
          ),
        ),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case 'addWinlink':
        _addWinlinkContact(gw, _menuPositionAt(globalPosition));
        break;
      case 'syncMail':
        _syncMailWith(gw, _menuPositionAt(globalPosition));
        break;
      case 'center':
        _mapController.move(
          LatLng(gw.latitude, gw.longitude),
          math.max(_mapController.camera.zoom, 16.0),
        );
        break;
      case 'lookup':
        CallsignLookupDialog.show(context, initialCallsign: gw.callsign);
        break;
    }
  }

  /// The selected Winlink gateway shown in the bottom info bar, looked up live
  /// from the loaded directory. Null when nothing is selected.
  WinlinkGateway? get _selectedWinlinkGateway {
    final cs = _selectedWinlinkCallsign;
    if (cs == null) return null;
    final db = WinlinkGatewayService.instance.database;
    if (db == null) return null;
    for (final g in db.gateways) {
      if (g.callsign == cs) return _usableGateway(g);
    }
    return null;
  }

  /// [gw] as shown on this platform: XARA frequencies are dropped where the
  /// XARA modem can't run (web, iOS). Null when nothing usable is left.
  WinlinkGateway? _usableGateway(WinlinkGateway gw) =>
      usableWinlinkGateway(gw, xaraAvailable: winlinkXaraSupported);

  /// Usable gateways (see [_usableGateway]) inside [b].
  List<WinlinkGateway> _gatewaysWithin(LatLngBounds b) => [
    for (final g in WinlinkGatewayService.instance.withinBounds(
      b.south,
      b.west,
      b.north,
      b.east,
    ))
      ?_usableGateway(g),
  ];

  /// The frequency / protocol combinations [gw] can be reached on here.
  List<WinlinkGatewayOption> _gatewayOptions(WinlinkGateway gw) =>
      winlinkGatewayOptions(gw, xaraAvailable: winlinkXaraSupported);

  /// Lets the user pick one of [options] in a menu at [position], or returns
  /// the only usable one without asking. Options failing [enabled] are listed
  /// greyed out.
  Future<WinlinkGatewayOption?> _pickGatewayOption(
    RelativeRect position,
    List<WinlinkGatewayOption> options, {
    bool Function(WinlinkGatewayOption option)? enabled,
  }) async {
    final usable = enabled == null ? options : options.where(enabled).toList();
    if (usable.length <= 1) return usable.isEmpty ? null : usable.first;
    final l10n = AppLocalizations.of(context);
    return showMenu<WinlinkGatewayOption>(
      context: context,
      position: position,
      items: [
        PopupMenuItem<WinlinkGatewayOption>(
          enabled: false,
          height: 28,
          child: Text(
            l10n.mapWinlinkChooseFrequency,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ),
        const PopupMenuDivider(height: 8),
        for (final option in options)
          PopupMenuItem<WinlinkGatewayOption>(
            value: option,
            height: 40,
            enabled: usable.contains(option),
            child: Text(option.label),
          ),
      ],
    );
  }

  /// Menu position over the widget of [anchor] (e.g. an info-card button).
  RelativeRect _menuPositionOver(BuildContext anchor) {
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final box = anchor.findRenderObject() as RenderBox;
    return RelativeRect.fromRect(
      box.localToGlobal(Offset.zero, ancestor: overlay) & box.size,
      Offset.zero & overlay.size,
    );
  }

  /// Global XARA bandwidth used for new XARA Winlink stations.
  bool get _xaraWide =>
      DataBroker.getValue<bool>(0, 'XaraWide', false) ?? false;

  /// Adds [gw] as a Winlink contact on the frequency and protocol the user
  /// picks (asked only when the gateway offers more than one).
  Future<void> _addWinlinkContact(
    WinlinkGateway gw,
    RelativeRect position,
  ) async {
    final option = await _pickGatewayOption(position, _gatewayOptions(gw));
    if (option == null || !mounted) return;
    await _addContactFrom(option.toStation(gw.callsign, xaraWide: _xaraWide));
  }

  /// Mail sync needs the same as the Mail tab: transmit allowed and a Winlink
  /// password set.
  bool get _canSyncMail =>
      (DataBroker.getValue<int>(0, 'AllowTransmit', 0) ?? 0) == 1 &&
      HostBridge.isCredentialSet('WinlinkPassword');

  /// Connected radios that are not locked and can tune [hz] (FM), by id with
  /// their display name.
  List<({int id, String name})> _freeRadiosFor(int hz) {
    final radios = _broker.getValueDynamic(_aprsDeviceId, 'ConnectedRadios');
    if (radios is! List) return const [];
    final result = <({int id, String name})>[];
    for (final r in radios) {
      if (r is! Map) continue;
      final id = r['DeviceId'] as int? ?? r['deviceId'] as int?;
      if (id == null || id <= 0) continue;
      final lock = _broker.getValueDynamic(id, 'LockState');
      if (lock is Map &&
          ((lock['isLocked'] ?? lock['IsLocked']) as bool? ?? false)) {
        continue;
      }
      final bands = radio.parseFreqBands(
        _broker.getValueDynamic(id, 'FreqRanges'),
      );
      if (!radio.isFreqAllowed(bands, hz, radio.RadioModulationType.fm)) {
        continue;
      }
      final name = r['FriendlyName'] as String?;
      result.add((
        id: id,
        name: name?.isNotEmpty == true ? name! : 'Radio $id',
      ));
    }
    return result;
  }

  /// Whether a mail sync with [gw] can start now: no Winlink session running
  /// and a free radio can tune one of its frequencies.
  bool _canSyncMailWith(WinlinkGateway gw) =>
      !_winlinkBusy &&
      _gatewayOptions(gw).any((o) => _freeRadiosFor(o.frequencyHz).isNotEmpty);

  /// Syncs Winlink mail with [gw] without adding it to the contacts: asks for
  /// the frequency / protocol and the radio when there is a choice, starts the
  /// sync and brings the Mail tab forward to show its progress.
  Future<void> _syncMailWith(WinlinkGateway gw, RelativeRect position) async {
    final option = await _pickGatewayOption(
      position,
      _gatewayOptions(gw),
      enabled: (o) => _freeRadiosFor(o.frequencyHz).isNotEmpty,
    );
    if (option == null || !mounted) return;
    final radios = _freeRadiosFor(option.frequencyHz);
    if (radios.isEmpty) return;
    var radioId = radios.first.id;
    if (radios.length > 1) {
      final l10n = AppLocalizations.of(context);
      final picked = await showMenu<int>(
        context: context,
        position: position,
        items: [
          PopupMenuItem<int>(
            enabled: false,
            height: 28,
            child: Text(
              l10n.mapWinlinkChooseRadio,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
          const PopupMenuDivider(height: 8),
          for (final r in radios)
            PopupMenuItem<int>(value: r.id, height: 40, child: Text(r.name)),
        ],
      );
      if (picked == null || !mounted) return;
      radioId = picked;
    }
    if (_winlinkBusy) return;
    _broker.dispatch(
      deviceId: 1,
      name: 'WinlinkSync',
      data: {
        'RadioId': radioId,
        'Station': option.toStation(gw.callsign, xaraWide: _xaraWide),
      },
      store: false,
    );
    _broker.dispatch(
      deviceId: 0,
      name: 'RequestSelectTab',
      data: 'Mail',
      store: false,
    );
  }

  /// Card widths below this use the stacked compact info-card layout.
  static const double _infoCardCompactWidth = 480;

  /// Lays out a bottom info card. Wide: [leading], [details], then [actions]
  /// in one row. Compact (narrow card): [leading] and [actions] share the top
  /// row so [details] gets the full card width underneath.
  Widget _buildInfoCardLayout({
    required Widget leading,
    required Widget details,
    required List<Widget> actions,
    EdgeInsets padding = const EdgeInsets.fromLTRB(8, 8, 4, 8),
    double leadingGap = 8,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= _infoCardCompactWidth) {
          return Padding(
            padding: padding,
            child: Row(
              children: [
                leading,
                SizedBox(width: leadingGap),
                Expanded(child: details),
                ...actions,
              ],
            ),
          );
        }
        return Padding(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: leading,
                    ),
                  ),
                  ...actions,
                ],
              ),
              const SizedBox(height: 6),
              Padding(padding: const EdgeInsets.only(right: 4), child: details),
            ],
          ),
        );
      },
    );
  }

  /// Bottom overlay for a selected Winlink gateway: callsign, distance and
  /// frequencies, with add-contact and sync-mail actions. Mirrors the APRS
  /// station info bar.
  Widget _buildWinlinkInfoCard(WinlinkGateway gw) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final own = _ownPosition;
    final pos = LatLng(gw.latitude, gw.longitude);
    String? relative;
    if (own != null) {
      final meters = const Distance().as(LengthUnit.Meter, own, pos);
      final compass = _compass8(_bearingBetween(own, pos));
      relative = '$compass  •  ${_formatDistanceShort(meters)}';
    }
    final license = _buildLicenseLine(gw.callsign);
    final gradeText = _licenseGradeText(gw.callsign);
    return Positioned(
      left: 8,
      right: 8,
      bottom: 8,
      child: Card(
        margin: EdgeInsets.zero,
        color: scheme.surface.withValues(alpha: 0.95),
        child: _buildInfoCardLayout(
          leading: Icon(
            Icons.cell_tower,
            size: 32,
            color: _isGatewaySupported(gw)
                ? const Color(0xFF6A1B9A)
                : Colors.grey,
          ),
          details: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      gw.callsign,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (gradeText != null) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        gradeText,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
              if (relative != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    children: [
                      Icon(
                        Icons.near_me,
                        size: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          relative,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ?license,
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  '${l10n.winlinkGatewayFrequencies}: '
                  '${gw.channels.map((channel) => '${(channel.frequencyHz / 1e6).toStringAsFixed(3)} MHz (${channel.modeLabel})').join(', ')}',
                  style: TextStyle(fontSize: 12, color: scheme.onSurface),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          actions: [
            if (!_hasContactOfType(gw.callsign, StationType.winlink))
              Builder(
                builder: (button) => IconButton(
                  tooltip: l10n.mapStationAddWinlink,
                  icon: const Icon(Icons.person_add_alt, size: 20),
                  onPressed: () =>
                      _addWinlinkContact(gw, _menuPositionOver(button)),
                ),
              ),
            if (_canSyncMail)
              Builder(
                builder: (button) {
                  final canSync = _canSyncMailWith(gw);
                  return IconButton(
                    tooltip: canSync
                        ? l10n.mapWinlinkSyncMail
                        : l10n.mapWinlinkSyncUnavailable,
                    icon: const Icon(Icons.sync, size: 20),
                    onPressed: canSync
                        ? () => _syncMailWith(gw, _menuPositionOver(button))
                        : null,
                  );
                },
              ),
            IconButton(
              tooltip: 'Center on map',
              icon: const Icon(Icons.center_focus_strong, size: 20),
              onPressed: () => _mapController.move(
                pos,
                math.max(_mapController.camera.zoom, 16.0),
              ),
            ),
            IconButton(
              tooltip: 'Close',
              icon: const Icon(Icons.close, size: 20),
              onPressed: () => setState(() => _selectedWinlinkCallsign = null),
            ),
          ],
        ),
      ),
    );
  }

  /// Mean Earth radius in kilometres, used for the satellite footprint circle.
  static const double _earthRadiusKm = 6371.0;

  /// Builds a marker at each tracked satellite's sub-point. The selected bird
  /// is amber, others green when above the horizon and grey when below.
  List<Marker> _buildSatelliteMarkers() {
    final markers = <Marker>[];
    for (final sat in _satellites) {
      final selected = sat.noradId == _selectedSatId;
      final color = selected
          ? Colors.amber
          : (sat.isVisible ? Colors.green : Colors.grey);
      markers.add(
        Marker(
          point: LatLng(sat.latitudeDeg, sat.longitudeDeg),
          width: 120,
          height: 44,
          child: Tooltip(
            message:
                '${sat.name}\n'
                'az ${sat.azimuthDeg.round()}\u00b0 el ${sat.elevationDeg.round()}\u00b0\n'
                'alt ${sat.altitudeKm.round()} km',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.satellite_alt, color: color, size: 24),
                Text(
                  sat.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: color,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return markers;
  }

  /// Builds the radio-horizon footprint circle for each tracked satellite.
  List<CircleMarker> _buildSatelliteFootprints() {
    final circles = <CircleMarker>[];
    for (final sat in _satellites) {
      final selected = sat.noradId == _selectedSatId;
      // Ground radius of the visibility circle for a satellite at altitude h:
      // R * acos(R / (R + h)).
      final radiusKm =
          _earthRadiusKm *
          math.acos(_earthRadiusKm / (_earthRadiusKm + sat.altitudeKm));
      final color = selected ? Colors.amber : Colors.green;
      circles.add(
        CircleMarker(
          point: LatLng(sat.latitudeDeg, sat.longitudeDeg),
          radius: radiusKm * 1000,
          useRadiusInMeter: true,
          color: color.withValues(alpha: 0.08),
          borderColor: color.withValues(alpha: 0.5),
          borderStrokeWidth: selected ? 2 : 1,
        ),
      );
    }
    return circles;
  }

  /// Builds the selected satellite's ground track, split into separate
  /// polylines wherever the path crosses the \u00b1180\u00b0 antimeridian.
  List<Polyline> _buildSatelliteTrack() {
    final polylines = <Polyline>[];
    var segment = <LatLng>[];
    LatLng? prev;
    for (final p in _satGroundTrack) {
      final point = LatLng(p[0], p[1]);
      if (prev != null && (point.longitude - prev.longitude).abs() > 180) {
        if (segment.length > 1) {
          polylines.add(_trackPolyline(segment));
        }
        segment = <LatLng>[];
      }
      segment.add(point);
      prev = point;
    }
    if (segment.length > 1) polylines.add(_trackPolyline(segment));
    return polylines;
  }

  Polyline _trackPolyline(List<LatLng> points) => Polyline(
    points: points,
    color: Colors.amber.withValues(alpha: 0.7),
    strokeWidth: 2,
  );

  /// Returns the set of contact callsigns (upper-cased) from the Stations list.
  Set<String> _getContactCallsigns() {
    final raw = _broker.getValueDynamic(0, 'Stations', null);
    final callsigns = <String>{};
    if (raw is List) {
      for (final item in raw) {
        final map = item is Map<String, dynamic>
            ? item
            : (item is Map ? Map<String, dynamic>.from(item) : null);
        if (map != null) {
          final cs = map['Callsign'] as String?;
          if (cs != null && cs.isNotEmpty) callsigns.add(cs.toUpperCase());
        }
      }
    }
    return callsigns;
  }

  /// Builds the station markers (APRS red/blue + voice/BSS orange) that pass
  /// the active time filter.
  List<Marker> _buildStationMarkers() {
    final markers = <Marker>[];
    final double size = _largeMarkers ? 30 : 20;
    final contactCallsigns = _showContactsOnly ? _getContactCallsigns() : null;

    // Theme-aware colours for the APRS symbol chips. The symbol itself is drawn
    // in a neutral high-contrast colour (dark on light themes, light on dark
    // themes) so it stays legible over the map tiles; the category colour
    // (blue/red/orange) is carried by the chip border and the spike instead.
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color symbolChipBg = isDark ? const Color(0xFF262626) : Colors.white;
    final Color symbolFg = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final double spikeHeight = size * 0.55;

    void addStation(_StationMarkerData s, Color color) {
      if (!_passesTimeFilter(s.time)) return;
      // When "Show Contacts Only" is active, skip non-self stations that are
      // not in the contact list.
      if (contactCallsigns != null &&
          !s.isSelf &&
          !contactCallsigns.contains(s.callsign.toUpperCase())) {
        return;
      }
      // When the "Show APRS Symbols" option is enabled and this station has a
      // renderable symbol, draw the real APRS symbol inside a theme-aware chip
      // sitting on top of a small coloured spike whose tip marks the exact
      // position. Otherwise fall back to a generic pin whose tip marks it.
      final aprsSymbol = _showAprsSymbols && s.symbolCode.isNotEmpty
          ? aprsSymbolFor(s.symbolTable, s.symbolCode)
          : null;
      if (aprsSymbol != null && aprsSymbol.hasVisual) {
        markers.add(
          Marker(
            point: s.position,
            width: size,
            height: size + spikeHeight,
            alignment: Alignment.topCenter,
            child: _wrapStationMenu(
              s,
              Tooltip(
                message: '${s.callsign}\n${_formatTime(s.time)}',
                child: _buildAprsSymbolMarker(
                  table: s.symbolTable,
                  code: s.symbolCode,
                  size: size,
                  spikeHeight: spikeHeight,
                  spikeColor: color,
                  chipBg: symbolChipBg,
                  symbolColor: symbolFg,
                ),
              ),
            ),
          ),
        );
      } else {
        markers.add(
          Marker(
            point: s.position,
            width: size,
            height: size,
            alignment: Alignment.topCenter,
            child: _wrapStationMenu(
              s,
              Tooltip(
                message: '${s.callsign}\n${_formatTime(s.time)}',
                child: Icon(Icons.location_pin, color: color, size: size),
              ),
            ),
          ),
        );
      }
    }

    // APRS markers: blue for "Self", red otherwise. Internet (APRS-IS) stations
    // are hidden when the APRS-IS filter is off.
    for (final station in _aprsStations.values) {
      if (station.fromAprsIs && !_showAprsIs) continue;
      addStation(station, station.isSelf ? Colors.blue : Colors.red);
    }

    // Voice / BSS source markers: orange.
    for (final station in _voiceStations.values) {
      addStation(station, Colors.orange);
    }

    // SARSAT 406 distress beacons: a red "SOS" badge for a real distress signal,
    // an orange "TEST" badge for a self-test. Always shown (a distress signal
    // should stay visible regardless of the time filter).
    for (final beacon in _sarsatBeacons.values) {
      markers.add(
        Marker(
          point: beacon.position,
          width: size,
          height: size + spikeHeight,
          alignment: Alignment.topCenter,
          child: Tooltip(
            message:
                'SARSAT ${beacon.callsign}'
                '${beacon.isTest ? ' (self-test)' : ''}'
                '\n${_formatTime(beacon.time)}',
            child: SarsatMarker(
              size: size,
              spikeHeight: spikeHeight,
              isTest: beacon.isTest,
            ),
          ),
        ),
      );
    }

    // Radiosonde markers: a light-blue "X" badge on a spike. Always shown.
    for (final beacon in _radiosondeBeacons.values) {
      markers.add(
        Marker(
          point: beacon.position,
          width: size,
          height: size + spikeHeight,
          alignment: Alignment.topCenter,
          child: Tooltip(
            message: '${beacon.callsign}\n${_formatTime(beacon.time)}',
            child: RadiosondeMarker(size: size, spikeHeight: spikeHeight),
          ),
        ),
      );
    }

    // External serial GPS marker (blue), shown whenever there is a valid fix.
    final gps = _serialGps;
    if (gps != null && _isValidLatLng(gps.latitude, gps.longitude)) {
      markers.add(
        Marker(
          point: LatLng(gps.latitude, gps.longitude),
          width: size,
          height: size,
          child: Tooltip(
            message:
                'Serial GPS\n'
                '${gps.latitude.toStringAsFixed(5)}\u00B0, '
                '${gps.longitude.toStringAsFixed(5)}\u00B0',
            child: Icon(Icons.my_location, color: Colors.blue, size: size),
          ),
        ),
      );
    }

    // Connected radio GPS markers (blue), one per radio with a valid GPS lock.
    _radioPositions.forEach((deviceId, pos) {
      if (!_isValidLatLng(pos.latitude, pos.longitude)) return;
      final friendlyName =
          _broker.getValue<String>(deviceId, 'FriendlyName') ??
          'Radio $deviceId';
      markers.add(
        Marker(
          point: LatLng(pos.latitude, pos.longitude),
          width: size,
          height: size,
          alignment: Alignment.topCenter,
          child: Tooltip(
            message:
                '$friendlyName\n'
                '${pos.latitude.toStringAsFixed(5)}\u00B0, '
                '${pos.longitude.toStringAsFixed(5)}\u00B0',
            child: Icon(
              Icons.location_pin,
              color: Colors.blue.shade900,
              size: size,
            ),
          ),
        ),
      );
    });

    // Paint markers north-to-south so that stations further south (lower
    // latitude) are drawn last and therefore appear on top. flutter_map renders
    // markers in list order, so the southernmost marker ends up overlapping the
    // symbols/spikes of the ones to its north.
    markers.sort((a, b) => b.point.latitude.compareTo(a.point.latitude));

    return markers;
  }

  /// Wraps a callsign station marker so a right-click (desktop) or long-press
  /// (touch) opens a context menu offering to message the station, center the
  /// map on it, or — when several stations overlap at the same spot — pick one
  /// from the list first.
  Widget _wrapStationMenu(_StationMarkerData station, Widget child) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) => _selectStationFromTap(d.globalPosition, station),
      onSecondaryTapUp: (d) =>
          _showStationContextMenu(d.globalPosition, station),
      onLongPressStart: (d) =>
          _showStationContextMenu(d.globalPosition, station),
      child: child,
    );
  }

  /// Selects the tapped station for the info overlay. When several
  /// stations/gateways overlap at the same spot, a picker is shown first.
  void _selectStationFromTap(
    Offset globalPosition,
    _StationMarkerData station,
  ) {
    final near = _entitiesNear(station.position);
    if (near.length > 1) {
      _showEntityPicker(globalPosition, near, forContextMenu: false);
    } else {
      _selectStation(station);
    }
  }

  void _selectStation(_StationMarkerData station) {
    setState(() {
      _selectedWinlinkCallsign = null;
      _selectedMeshKey = null;
      _selectedStationCallsign = station.callsign;
    });
    _lookupLicense(station.callsign);
  }

  /// Returns every currently-visible map entity (APRS/voice station or Winlink
  /// gateway) whose on-screen position is within a few pixels of [anchor], so
  /// overlapping markers can be disambiguated.
  List<_MapEntity> _entitiesNear(LatLng anchor) {
    final camera = _mapController.camera;
    final Offset anchorPx = camera.latLngToScreenOffset(anchor);
    const double thresholdPx = 22;
    final contactCallsigns = _showContactsOnly ? _getContactCallsigns() : null;
    final result = <_MapEntity>[];

    bool hidden(_StationMarkerData s) =>
        contactCallsigns != null &&
        !s.isSelf &&
        !contactCallsigns.contains(s.callsign.toUpperCase());

    void considerStation(_StationMarkerData s) {
      if (!_passesTimeFilter(s.time) || hidden(s)) return;
      final Offset o = camera.latLngToScreenOffset(s.position);
      if ((o - anchorPx).distance <= thresholdPx) {
        result.add(_MapEntity.station(s));
      }
    }

    for (final s in _aprsStations.values) {
      if (s.fromAprsIs && !_showAprsIs) continue;
      considerStation(s);
    }
    for (final s in _voiceStations.values) {
      considerStation(s);
    }

    for (final m in _visibleMeshStations()) {
      final Offset o = camera.latLngToScreenOffset(m.position);
      if ((o - anchorPx).distance <= thresholdPx) {
        result.add(_MapEntity.mesh(m));
      }
    }

    // Winlink gateways are only drawn (and so only pickable) at zoom >= 6.
    if (_showWinlinkGateways && camera.zoom >= 6) {
      if (WinlinkGatewayService.instance.isAvailable) {
        for (final g in _gatewaysWithin(camera.visibleBounds)) {
          final Offset o = camera.latLngToScreenOffset(
            LatLng(g.latitude, g.longitude),
          );
          if ((o - anchorPx).distance <= thresholdPx) {
            result.add(_MapEntity.gateway(g));
          }
        }
      }
    }
    return result;
  }

  /// Opens the station context menu, showing the overlap picker first when
  /// several stations/gateways sit under the tapped one.
  void _showStationContextMenu(
    Offset globalPosition,
    _StationMarkerData station,
  ) {
    final near = _entitiesNear(station.position);
    if (near.length > 1) {
      _showEntityPicker(globalPosition, near, forContextMenu: true);
    } else {
      _showStationActionMenu(globalPosition, station);
    }
  }

  RelativeRect _menuPositionAt(Offset globalPosition) {
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    return RelativeRect.fromRect(
      Rect.fromLTWH(globalPosition.dx, globalPosition.dy, 0, 0),
      Offset.zero & overlay.size,
    );
  }

  /// Lists the overlapping stations/gateways at the tapped spot. Picking one
  /// either shows its info bar ([forContextMenu] false) or opens its action
  /// menu ([forContextMenu] true).
  Future<void> _showEntityPicker(
    Offset globalPosition,
    List<_MapEntity> entities, {
    required bool forContextMenu,
  }) async {
    final l10n = AppLocalizations.of(context);
    final selected = await showMenu<_MapEntity>(
      context: context,
      position: _menuPositionAt(globalPosition),
      items: [
        PopupMenuItem<_MapEntity>(
          enabled: false,
          height: 28,
          child: Text(
            l10n.mapStationsHere,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ),
        const PopupMenuDivider(height: 8),
        for (final e in entities)
          PopupMenuItem<_MapEntity>(
            value: e,
            height: 36,
            child: Row(
              children: [
                if (e.isGateway) ...[
                  const Icon(
                    Icons.cell_tower,
                    size: 14,
                    color: Color(0xFF6A1B9A),
                  ),
                  const SizedBox(width: 6),
                ],
                if (e.isMesh) ...[
                  Icon(
                    _meshTypeIcon(e.mesh!.type),
                    size: 14,
                    color: _meshColor,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  e.isMesh
                      ? _meshDisplayName(e.mesh!, _meshContacts())
                      : e.label,
                ),
              ],
            ),
          ),
      ],
    );
    if (selected == null || !mounted) return;
    if (forContextMenu) {
      if (selected.isMesh) {
        _showMeshActionMenu(globalPosition, selected.mesh!);
      } else if (selected.isGateway) {
        _showWinlinkActionMenu(globalPosition, selected.gateway!);
      } else {
        _showStationActionMenu(globalPosition, selected.station!);
      }
    } else {
      if (selected.isMesh) {
        _selectMesh(selected.mesh!);
      } else if (selected.isGateway) {
        _selectWinlink(selected.gateway!);
      } else {
        _selectStation(selected.station!);
      }
    }
  }

  /// Shows the per-station actions: message the station or center the map on
  /// it (zooming in to separate overlapping markers).
  Future<void> _showStationActionMenu(
    Offset globalPosition,
    _StationMarkerData station,
  ) async {
    final l10n = AppLocalizations.of(context);
    final bool isContact = _hasAprsContact(station.callsign);
    final action = await showMenu<String>(
      context: context,
      position: _menuPositionAt(globalPosition),
      items: [
        PopupMenuItem<String>(
          enabled: false,
          height: 28,
          child: Text(
            station.callsign,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ),
        const PopupMenuDivider(height: 8),
        PopupMenuItem<String>(
          value: 'message',
          height: 40,
          child: Row(
            children: [
              const Icon(Icons.chat_bubble_outline, size: 18),
              const SizedBox(width: 8),
              Text(l10n.mapStationMessage),
            ],
          ),
        ),
        if (!isContact)
          PopupMenuItem<String>(
            value: 'addContact',
            height: 40,
            child: Row(
              children: [
                const Icon(Icons.person_add_alt, size: 18),
                const SizedBox(width: 8),
                Text(l10n.mapStationAddContact),
              ],
            ),
          ),
        PopupMenuItem<String>(
          value: 'center',
          height: 40,
          child: Row(
            children: [
              const Icon(Icons.my_location, size: 18),
              const SizedBox(width: 8),
              Text(l10n.mapStationCenter),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'lookup',
          height: 40,
          child: Row(
            children: [
              const Icon(Icons.badge_outlined, size: 18),
              const SizedBox(width: 8),
              Text(l10n.callsignLookup),
            ],
          ),
        ),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case 'message':
        _messageStation(station);
        break;
      case 'addContact':
        _addStationContact(station);
        break;
      case 'center':
        _centerOnStation(station);
        break;
      case 'lookup':
        CallsignLookupDialog.show(context, initialCallsign: station.callsign);
        break;
    }
  }

  /// Whether an APRS-type contact already exists for [callsign] in the address
  /// book (device 0 `Stations`).
  bool _hasAprsContact(String callsign) =>
      _hasContactOfType(callsign, StationType.aprs);

  /// Whether a contact of [type] already exists for [callsign] in the address
  /// book (device 0 `Stations`).
  bool _hasContactOfType(String callsign, StationType type) {
    final target = callsign.toUpperCase();
    final raw = _broker.getValueDynamic(0, 'Stations', null);
    if (raw is! List) return false;
    for (final item in raw) {
      final map = item is Map<String, dynamic>
          ? item
          : (item is Map ? Map<String, dynamic>.from(item) : null);
      if (map == null) continue;
      final cs = (map['Callsign'] ?? map['callsign'] ?? '')
          .toString()
          .toUpperCase();
      if (cs != target) continue;
      final typeRaw = map['StationType'] ?? map['stationType'];
      final typeStr = '$typeRaw'.toLowerCase();
      final typeIndex = typeRaw is int ? typeRaw : int.tryParse(typeStr);
      if (typeIndex == type.index || typeStr == type.name) return true;
    }
    return false;
  }

  /// Opens the add-contact dialog pre-filled with [station]'s callsign as a new
  /// APRS contact and persists it to the address book (device 0 `Stations`).
  Future<void> _addStationContact(_StationMarkerData station) =>
      _addContactFrom(
        StationInfo(callsign: station.callsign, stationType: StationType.aprs),
      );

  /// Opens the add-contact dialog seeded with [seed] and persists the result to
  /// the address book (device 0 `Stations`), replacing any existing entry with
  /// the same callsign + type.
  Future<void> _addContactFrom(StationInfo seed) async {
    // Pre-fill the name and location from the offline callsign database when it
    // is installed and the seed doesn't already carry them.
    final service = CallsignLookupService.instance;
    if (seed.stationType != StationType.meshCore &&
        service.isAvailable &&
        (seed.name.isEmpty || seed.description.isEmpty)) {
      try {
        final rec = (await service.lookup(seed.callsign))?.record;
        if (rec != null) {
          if (seed.name.isEmpty && rec.name.isNotEmpty) seed.name = rec.name;
          if (seed.description.isEmpty && rec.location.isNotEmpty) {
            seed.description = rec.location;
          }
        }
      } catch (_) {}
    }
    if (!mounted) return;
    final result = await showStationDialog(context, existing: seed);
    if (result == null || !mounted) return;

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

  /// Switches to the APRS tab and asks it to start a message to [station]. The
  /// APRS tab opens a Messenger conversation (if in Messenger mode) or pre-fills
  /// the destination in the classic feed. The message request is dispatched
  /// after a frame so the APRS tab is built and subscribed when it arrives.
  void _messageStation(_StationMarkerData station) {
    final callsign = station.callsign;
    _broker.dispatch(
      deviceId: 0,
      name: 'RequestSelectTab',
      data: 'APRS',
      store: false,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _broker.dispatch(
        deviceId: 0,
        name: 'AprsMessageStation',
        data: callsign,
        store: false,
      );
    });
  }

  /// Centers the map on [station], zooming in enough to separate stations that
  /// were overlapping at the previous zoom level.
  void _centerOnStation(_StationMarkerData station) {
    final currentZoom = _mapController.camera.zoom;
    final targetZoom = math.max(currentZoom, 16.0);
    _mapController.move(station.position, targetZoom);
  }

  /// The station whose info overlay is currently shown, looked up live from the
  /// APRS and voice/BSS marker sets so a removed or renamed station simply
  /// stops being displayed. Null when nothing is selected.
  _StationMarkerData? get _selectedStation {
    final callsign = _selectedStationCallsign;
    if (callsign == null) return null;
    return _aprsStations[callsign] ?? _voiceStations[callsign];
  }

  /// Great-circle initial bearing from [from] to [to], normalised to 0..360°.
  double _bearingBetween(LatLng from, LatLng to) {
    final lat1 = from.latitudeInRad;
    final lat2 = to.latitudeInRad;
    final dLon = (to.longitude - from.longitude) * math.pi / 180.0;
    final y = math.sin(dLon) * math.cos(lat2);
    final x =
        math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
    return (math.atan2(y, x) * 180.0 / math.pi + 360.0) % 360.0;
  }

  /// Maps a compass bearing in degrees to an 8-point direction label.
  String _compass8(double degrees) {
    const dirs = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    return dirs[(((degrees + 22.5) ~/ 45)) % 8];
  }

  /// Formats a distance in metres as both kilometres and miles.
  String _formatDistanceShort(double meters) {
    final km = meters / 1000.0;
    final miles = meters / 1609.344;
    final kmText = km < 10
        ? '${km.toStringAsFixed(2)} km'
        : '${km.toStringAsFixed(1)} km';
    final miText = miles < 10
        ? '${miles.toStringAsFixed(2)} mi'
        : '${miles.toStringAsFixed(1)} mi';
    return '$kmText  •  $miText';
  }

  /// Category colour for a callsign station: blue for our own station, orange
  /// for voice/BSS sources, red for everything else. Matches the map markers.
  Color _stationColor(_StationMarkerData station) {
    if (identical(_voiceStations[station.callsign], station)) {
      return Colors.orange;
    }
    return station.isSelf ? Colors.blue : Colors.red;
  }

  /// Small thumbnail for the info card: the station's APRS symbol inside a
  /// theme-aware chip when it has a renderable symbol, otherwise a coloured
  /// location pin.
  Widget _buildStationThumbnail(_StationMarkerData station, Color color) {
    const double size = 34;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color chipBg = isDark ? const Color(0xFF262626) : Colors.white;
    final Color symbolFg = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final symbol = station.symbolCode.isNotEmpty
        ? aprsSymbolFor(station.symbolTable, station.symbolCode)
        : null;
    if (symbol != null && symbol.hasVisual) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: chipBg,
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 1.5),
        ),
        child: Center(
          child: aprsSymbolWidgetFor(
            station.symbolTable,
            station.symbolCode,
            size: size * 0.66,
            color: symbolFg,
            haloColor: chipBg,
          ),
        ),
      );
    }
    return Icon(Icons.location_pin, color: color, size: size);
  }

  /// Bottom overlay describing the tapped station: its callsign, position
  /// relative to us (distance + compass bearing when our own location is
  /// known), the last comment/status text it beaconed, and when it was last
  /// heard. Mirrors the RepeaterBook map's info card.
  Widget _buildStationInfoCard(_StationMarkerData station) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final own = _ownPosition;
    String? relative;
    if (own != null && !station.isSelf) {
      final meters = const Distance().as(
        LengthUnit.Meter,
        own,
        station.position,
      );
      final compass = _compass8(_bearingBetween(own, station.position));
      relative = '$compass  •  ${_formatDistanceShort(meters)}';
    }
    final lastMessage = station.lastMessage.trim();
    final license = _buildLicenseLine(station.callsign);
    final gradeText = _licenseGradeText(station.callsign);
    return Positioned(
      left: 8,
      right: 8,
      bottom: 8,
      child: Card(
        margin: EdgeInsets.zero,
        color: scheme.surface.withValues(alpha: 0.95),
        child: _buildInfoCardLayout(
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
          leadingGap: 10,
          leading: _buildStationThumbnail(station, _stationColor(station)),
          details: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    station.callsign,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (gradeText != null) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        gradeText,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
              if (relative != null)
                Row(
                  children: [
                    Icon(
                      Icons.near_me,
                      size: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        relative,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ?license,
              if (lastMessage.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    lastMessage,
                    style: TextStyle(fontSize: 12, color: scheme.onSurface),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  _formatTime(station.time),
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          actions: [
            if (!station.isSelf && !_hasAprsContact(station.callsign))
              IconButton(
                tooltip: l10n.mapStationAddContact,
                icon: const Icon(Icons.person_add_alt, size: 20),
                onPressed: () => _addStationContact(station),
              ),
            if (!station.isSelf)
              IconButton(
                tooltip: 'Message',
                icon: const Icon(Icons.chat_bubble_outline, size: 20),
                onPressed: () => _messageStation(station),
              ),
            IconButton(
              tooltip: 'Center on map',
              icon: const Icon(Icons.center_focus_strong, size: 20),
              onPressed: () => _centerOnStation(station),
            ),
            IconButton(
              tooltip: 'Close',
              icon: const Icon(Icons.close, size: 20),
              onPressed: () => setState(() => _selectedStationCallsign = null),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds an APRS symbol marker: the station's symbol drawn inside a small
  /// rounded chip (theme-aware background) sitting on top of a coloured spike
  /// whose pointed tip marks the exact position. The [spikeColor] carries the
  /// station category (blue = self, red = others, orange = voice/BSS).
  Widget _buildAprsSymbolMarker({
    required String table,
    required String code,
    required double size,
    required double spikeHeight,
    required Color spikeColor,
    required Color chipBg,
    required Color symbolColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: chipBg,
            shape: BoxShape.circle,
            border: Border.all(color: spikeColor, width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 2,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Center(
            child: aprsSymbolWidgetFor(
              table,
              code,
              size: size * 0.66,
              color: symbolColor,
              haloColor: chipBg,
            ),
          ),
        ),
        CustomPaint(
          size: Size(size * 0.5, spikeHeight),
          painter: _MarkerSpikePainter(spikeColor),
        ),
      ],
    );
  }

  /// Builds the track polylines for stations when "Show Tracks" is enabled.
  List<Polyline> _buildTracks() {
    final polylines = <Polyline>[];
    final contactCallsigns = _showContactsOnly ? _getContactCallsigns() : null;

    void addTrack(_StationMarkerData s, Color color) {
      if (s.track.length < 2) return;
      if (!_passesTimeFilter(s.time)) return;
      if (contactCallsigns != null &&
          !s.isSelf &&
          !contactCallsigns.contains(s.callsign.toUpperCase())) {
        return;
      }
      polylines.add(
        Polyline(
          points: List<LatLng>.from(s.track),
          color: color,
          strokeWidth: 2,
        ),
      );
    }

    for (final station in _aprsStations.values) {
      if (station.fromAprsIs && !_showAprsIs) continue;
      addTrack(station, station.isSelf ? Colors.blue : Colors.red);
    }
    for (final station in _voiceStations.values) {
      addTrack(station, Colors.orange);
    }

    return polylines;
  }

  // ---------------------------------------------------------------------------
  // Cache Area selection & download
  // ---------------------------------------------------------------------------

  /// Finishes the rectangle selection and shows a confirmation dialog before
  /// downloading tiles for the selected region.
  void _finishCacheAreaSelection() {
    final source = _mapSource;
    if (source == null) {
      setState(() => _isSelectingCacheArea = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).settingsCustomMapInvalid),
        ),
      );
      return;
    }
    final start = _cacheSelectionStart;
    final end = _cacheSelectionEnd;
    if (start == null || end == null) {
      setState(() => _isSelectingCacheArea = false);
      return;
    }

    final sw = LatLng(
      math.min(start.latitude, end.latitude),
      math.min(start.longitude, end.longitude),
    );
    final ne = LatLng(
      math.max(start.latitude, end.latitude),
      math.max(start.longitude, end.longitude),
    );

    final currentZoom = _mapController.camera.zoom.floor();
    final maxZoom = (currentZoom + 2).clamp(0, 18);
    final tileCount = countTilesInBounds(sw, ne, currentZoom, maxZoom);

    setState(() => _isSelectingCacheArea = false);

    showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(ctx).mapCacheTitle),
        content: Text(
          AppLocalizations.of(
            ctx,
          ).mapCachePrompt(tileCount, currentZoom, maxZoom),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppLocalizations.of(ctx).commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(AppLocalizations.of(ctx).settingsDownload),
          ),
        ],
      ),
    ).then((confirmed) {
      if (confirmed == true && mounted) {
        _downloadCacheArea(sw, ne, currentZoom, maxZoom, source);
      }
    });
  }

  /// Shows a progress dialog while downloading tiles for the selected region.
  Future<void> _downloadCacheArea(
    LatLng sw,
    LatLng ne,
    int minZoom,
    int maxZoom,
    MapTileSource source,
  ) async {
    final progressNotifier = ValueNotifier<(int, int)>((0, 0));
    final cancelNotifier = ValueNotifier<bool>(false);

    BuildContext? progressContext;
    final dialog = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        progressContext = ctx;
        return PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(AppLocalizations.of(ctx).mapDownloadingTitle),
            content: ValueListenableBuilder<(int, int)>(
              valueListenable: progressNotifier,
              builder: (_, value, child) {
                final (done, total) = value;
                final pct = total > 0 ? done / total : 0.0;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LinearProgressIndicator(value: pct),
                    const SizedBox(height: 12),
                    Text(
                      AppLocalizations.of(ctx).mapTilesProgress(done, total),
                    ),
                  ],
                );
              },
            ),
            actions: [
              TextButton(
                onPressed: () {
                  cancelNotifier.value = true;
                  Navigator.of(ctx).pop();
                },
                child: Text(AppLocalizations.of(ctx).commonCancel),
              ),
            ],
          ),
        );
      },
    );
    await WidgetsBinding.instance.endOfFrame;
    try {
      await downloadTilesInBounds(
        sw: sw,
        ne: ne,
        minZoom: minZoom,
        maxZoom: maxZoom,
        onProgress: (done, total) => progressNotifier.value = (done, total),
        cancel: cancelNotifier,
        source: source,
      );
    } on FileSystemException {
      DataBroker.dispatch(
        deviceId: 1,
        name: 'LogError',
        data: 'Map: Area download failed; some tiles may not be cached.',
        store: false,
      );
      if (mounted && !cancelNotifier.value) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).mapDownloadFailed),
          ),
        );
      }
    } finally {
      final ctx = progressContext;
      if (!cancelNotifier.value && ctx != null && ctx.mounted) {
        Navigator.of(ctx).pop();
      }
      await dialog;
      progressNotifier.dispose();
      cancelNotifier.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin
    final scheme = Theme.of(context).colorScheme;
    final source = _mapSource;
    final filterKey = (
      _markerTimeFilter,
      _filterRevision,
      _showContactsOnly,
      _contactsRevision,
    );
    final locale = Localizations.localeOf(context);
    final tracks = _showTracks
        ? _tracksCache.get((
            _stationRevision,
            filterKey,
            _showAprsIs,
          ), _buildTracks)
        : const <Polyline>[];
    final stationMarkers = _stationMarkersCache.get((
      _stationRevision,
      _gpsRevision,
      filterKey,
      _showAprsIs,
      _largeMarkers,
      _showAprsSymbols,
      Theme.of(context).brightness,
      locale,
    ), _buildStationMarkers);
    final meshMarkers = _meshMarkersCache.get((
      _meshStations,
      filterKey,
      _meshCoreEnabled,
      _showMeshCore,
      _largeMarkers,
      locale,
    ), _buildMeshCoreMarkers);
    final selectedMesh = _selectedMeshStation;
    final handlesBack =
        isTabVisible &&
        (_isSelectingCacheArea ||
            _isMeasuring ||
            _selectedStation != null ||
            _selectedWinlinkGateway != null ||
            selectedMesh != null);
    final content = Column(
      children: [
        // Header bar matching C# UI
        _buildHeader(),
        // Map fills remaining space
        Expanded(
          child: Stack(
            children: [
              // OpenStreetMap
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: LatLng(_initialLat, _initialLng),
                  initialZoom: _initialZoom,
                  minZoom: 3,
                  maxZoom: 18,
                  // In offline mode no tiles are fetched from the internet, so
                  // render a neutral background behind the markers/tracks.
                  backgroundColor: _isOfflineMode
                      ? scheme.surfaceContainerHighest
                      : scheme.secondaryContainer,
                  // Keep the map permanently north-up: allow all touch gestures
                  // except rotation (e.g. two-finger twist on a touch screen).
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                  onPositionChanged: _onMapPositionChanged,
                  onTap: (_, _) {
                    if (_selectedStationCallsign != null ||
                        _selectedWinlinkCallsign != null ||
                        _selectedMeshKey != null) {
                      setState(() {
                        _selectedStationCallsign = null;
                        _selectedWinlinkCallsign = null;
                        _selectedMeshKey = null;
                      });
                    }
                  },
                ),
                children: [
                  // Map tiles. Online: fetched from the selected source and cached to
                  // disk. Offline: only previously-cached tiles are shown (no
                  // network access). Keyed by source/offline state so toggling fully
                  // resets the layer and disposes the old provider. In dark
                  // mode the built-in tiles use an inverting filter so
                  // the map matches the theme.
                  if (source != null)
                    Builder(
                      builder: (context) {
                        final Widget tiles = TileLayer(
                          key: ValueKey((
                            _isOfflineMode,
                            source.cacheKey,
                            source.isCustom,
                          )),
                          urlTemplate: source.urlTemplate,
                          userAgentPackageName: 'com.htcommander.app',
                          tileProvider: _tileProvider,
                        );
                        if (!source.isCustom &&
                            Theme.of(context).brightness == Brightness.dark) {
                          return ColorFiltered(
                            colorFilter: _darkMapTileFilter,
                            child: tiles,
                          );
                        }
                        return tiles;
                      },
                    ),
                  if (source == null)
                    Align(
                      alignment: Alignment.topCenter,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(
                            AppLocalizations.of(
                              context,
                            ).settingsCustomMapInvalid,
                          ),
                        ),
                      ),
                    ),
                  WeatherRadarLayer(
                    enabled: _showWeatherRadar,
                    offline: _isOfflineMode,
                    foregroundLayers: [
                      if (tracks.isNotEmpty)
                        PolylineLayer(
                          key: const ValueKey('mapStationTracks'),
                          polylines: tracks,
                        ),
                      // Winlink gateways and station markers share one layer,
                      // ordered north to south so southern markers draw on top.
                      if (_showWinlinkGateways ||
                          stationMarkers.isNotEmpty ||
                          meshMarkers.isNotEmpty)
                        Builder(
                          builder: (context) {
                            final gateways = _showWinlinkGateways
                                ? _gatewayMarkersCache.get((
                                    MapCamera.of(context),
                                    _gatewayRevision,
                                    _radioBands,
                                    Theme.of(context).brightness,
                                  ), _buildWinlinkGatewayMarkers)
                                : const <Marker>[];
                            return MarkerLayer(
                              key: const ValueKey('mapStationMarkers'),
                              markers: _orderedMarkersCache.get(
                                (gateways, stationMarkers, meshMarkers),
                                () => _sortNorthToSouth([
                                  ...gateways,
                                  ...stationMarkers,
                                  ...meshMarkers,
                                ]),
                              ),
                            );
                          },
                        ),
                      if (_showAirplanes && isTabVisible)
                        ValueListenableBuilder<int>(
                          valueListenable: _airplaneUpdates,
                          builder: (context, revision, child) => MarkerLayer(
                            key: const ValueKey('mapAirplaneMarkers'),
                            markers: _airplaneMarkersCache.get((
                              revision,
                              _airplanes,
                              locale,
                            ), _buildAirplaneMarkers),
                          ),
                        ),
                      if (_showSatellites &&
                          _satelliteSupport &&
                          isTabVisible) ...[
                        ValueListenableBuilder<int>(
                          valueListenable: _satelliteUpdates,
                          builder: (context, revision, child) => CircleLayer(
                            key: const ValueKey('mapSatelliteFootprints'),
                            circles: _satelliteFootprintsCache.get((
                              _satellites,
                              _selectedSatId,
                            ), _buildSatelliteFootprints),
                          ),
                        ),
                        ValueListenableBuilder<int>(
                          valueListenable: _satelliteTrackUpdates,
                          builder: (context, revision, child) => PolylineLayer(
                            key: const ValueKey('mapSatelliteTrack'),
                            polylines: _satelliteTrackCache.get((
                              _satGroundTrack,
                            ), _buildSatelliteTrack),
                          ),
                        ),
                        ValueListenableBuilder<int>(
                          valueListenable: _satelliteUpdates,
                          builder: (context, revision, child) => MarkerLayer(
                            key: const ValueKey('mapSatelliteMarkers'),
                            markers: _satelliteMarkersCache.get((
                              _satellites,
                              _selectedSatId,
                            ), _buildSatelliteMarkers),
                          ),
                        ),
                      ],
                      // Distance measuring overlay: a dashed line and two draggable
                      // markers. Drawn above the station markers so it stays visible.
                      if (_isMeasuring &&
                          _measureStart != null &&
                          _measureEnd != null) ...[
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: [_measureStart!, _measureEnd!],
                              color: Colors.orangeAccent,
                              strokeWidth: 3,
                              borderColor: Colors.black54,
                              borderStrokeWidth: 1,
                            ),
                          ],
                        ),
                        MarkerLayer(markers: _buildMeasureMarkers()),
                      ],
                      // Keep source attribution visible, with OSM's copyright link
                      // only for the built-in map.
                      if (source != null)
                        Align(
                          alignment: Alignment.bottomRight,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: MouseRegion(
                              cursor: source.isCustom
                                  ? MouseCursor.defer
                                  : SystemMouseCursors.click,
                              child: GestureDetector(
                                onTap: source.isCustom
                                    ? null
                                    : () => launchUrl(
                                        Uri.parse(
                                          'https://www.openstreetmap.org/copyright',
                                        ),
                                        mode: LaunchMode.externalApplication,
                                      ),
                                child: Builder(
                                  builder: (context) {
                                    final dark =
                                        Theme.of(context).brightness ==
                                        Brightness.dark;
                                    return Text(
                                      source.attributionText,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: dark
                                            ? Colors.white
                                            : Colors.black87,
                                        shadows: [
                                          Shadow(
                                            blurRadius: 2,
                                            color: dark
                                                ? Colors.black
                                                : Colors.white,
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              // Measuring tool gesture layer. Placed above the map but below
              // the zoom/measure buttons so those stay clickable. Drags that
              // begin on a marker move that marker; drags that begin elsewhere
              // pan the map manually (flutter_map's own drag is covered here).
              if (_isMeasuring && _measureStart != null && _measureEnd != null)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (details) {
                      final camera = _mapController.camera;
                      final p = details.localPosition;
                      final startOff = camera.latLngToScreenOffset(
                        _measureStart!,
                      );
                      final endOff = camera.latLngToScreenOffset(_measureEnd!);
                      const hitRadius = 30.0;
                      if ((p - startOff).distance <= hitRadius) {
                        _draggingMeasureIndex = 0;
                      } else if ((p - endOff).distance <= hitRadius) {
                        _draggingMeasureIndex = 1;
                      } else {
                        _draggingMeasureIndex = null;
                      }
                    },
                    onPanUpdate: (details) {
                      final camera = _mapController.camera;
                      final idx = _draggingMeasureIndex;
                      if (idx == null) {
                        // No marker grabbed: pan the map with the drag.
                        final centerOff = camera.latLngToScreenOffset(
                          camera.center,
                        );
                        final newCenter = camera.screenOffsetToLatLng(
                          centerOff - details.delta,
                        );
                        _mapController.move(newCenter, camera.zoom);
                        return;
                      }
                      final current = idx == 0 ? _measureStart! : _measureEnd!;
                      final newOff =
                          camera.latLngToScreenOffset(current) + details.delta;
                      final newLatLng = camera.screenOffsetToLatLng(newOff);
                      setState(() {
                        if (idx == 0) {
                          _measureStart = newLatLng;
                        } else {
                          _measureEnd = newLatLng;
                        }
                      });
                    },
                    onPanEnd: (_) => _draggingMeasureIndex = null,
                    onPanCancel: () => _draggingMeasureIndex = null,
                    child: const SizedBox.expand(),
                  ),
                ),
              // Zoom buttons overlay (top-left, below header)
              Positioned(
                left: 10,
                top: 10,
                child: Column(
                  children: [
                    _buildZoomButton('+', _zoomIn),
                    const SizedBox(height: 4),
                    _buildZoomButton('−', _zoomOut),
                    const SizedBox(height: 8),
                    _buildMeasureButton(),
                    const SizedBox(height: 8),
                    _buildLayersButton(),
                  ],
                ),
              ),
              // Distance readout (bottom-right, above the OSM attribution).
              if (_measureDistanceMeters != null)
                Positioned(
                  right: 8,
                  bottom: 26,
                  child: _buildMeasureReadout(_measureDistanceMeters!),
                ),
              // Rectangle selection overlay for cache area
              if (_isSelectingCacheArea) ...[
                // Draw the selection rectangle on the map
                if (_cacheSelectionStart != null && _cacheSelectionEnd != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _RectSelectionPainter(
                          start: _mapController.camera.latLngToScreenOffset(
                            _cacheSelectionStart!,
                          ),
                          end: _mapController.camera.latLngToScreenOffset(
                            _cacheSelectionEnd!,
                          ),
                        ),
                      ),
                    ),
                  ),
                // Gesture layer to capture drag
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (details) {
                      final latlng = _mapController.camera.screenOffsetToLatLng(
                        details.localPosition,
                      );
                      setState(() {
                        _cacheSelectionStart = latlng;
                        _cacheSelectionEnd = latlng;
                      });
                    },
                    onPanUpdate: (details) {
                      final latlng = _mapController.camera.screenOffsetToLatLng(
                        details.localPosition,
                      );
                      setState(() => _cacheSelectionEnd = latlng);
                    },
                    onPanEnd: (_) => _finishCacheAreaSelection(),
                    child: Container(color: Colors.transparent),
                  ),
                ),
                // Instruction banner
                Positioned(
                  top: 10,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            AppLocalizations.of(context).mapDragToSelect,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: () =>
                                setState(() => _isSelectingCacheArea = false),
                            child: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              // Selected-station info overlay (bottom), showing the station's
              // relative position and last beaconed text.
              if (_selectedStation != null)
                _buildStationInfoCard(_selectedStation!)
              else if (_selectedWinlinkGateway != null)
                _buildWinlinkInfoCard(_selectedWinlinkGateway!)
              else if (selectedMesh != null)
                _buildMeshInfoCard(selectedMesh),
            ],
          ),
        ),
      ],
    );
    return PopScope(
      canPop: !handlesBack,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || !handlesBack) return;
        if (_isSelectingCacheArea) {
          setState(() => _isSelectingCacheArea = false);
        } else if (_isMeasuring) {
          _toggleMeasuring();
        } else {
          setState(() {
            _selectedStationCallsign = null;
            _selectedWinlinkCallsign = null;
            _selectedMeshKey = null;
          });
        }
      },
      child: content,
    );
  }

  Widget _buildHeader() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 40,
      decoration: BoxDecoration(color: scheme.surfaceContainerHigh),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      clipBehavior: Clip.hardEdge,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showButton = constraints.maxWidth > 220;
          return Row(
            children: [
              // Map label
              Text(
                _isOfflineMode
                    ? AppLocalizations.of(context).mapOfflineMap
                    : AppLocalizations.of(context).tabMap,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              // Center to GPS button
              if (showButton) ...[
                SizedBox(
                  height: 28,
                  child: ElevatedButton(
                    onPressed: _centerToGpsEnabled ? _centerToGps : null,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                    child: Text(AppLocalizations.of(context).mapCenterGps),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              // Menu icon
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

  Widget _buildZoomButton(String label, VoidCallback onPressed) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 32,
      height: 32,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: scheme.surface,
          foregroundColor: scheme.onSurface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  /// Toggle button for the distance measuring tool, drawn under the zoom
  /// buttons. Highlights (filled) while the tool is active.
  Widget _buildMeasureButton() {
    final scheme = Theme.of(context).colorScheme;
    final active = _isMeasuring;
    return SizedBox(
      width: 32,
      height: 32,
      child: Tooltip(
        message: AppLocalizations.of(context).mapMeasureTool,
        child: ElevatedButton(
          onPressed: _toggleMeasuring,
          style: ElevatedButton.styleFrom(
            padding: EdgeInsets.zero,
            backgroundColor: active ? scheme.primary : scheme.surface,
            foregroundColor: active ? scheme.onPrimary : scheme.onSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          child: const Icon(Icons.straighten, size: 18),
        ),
      ),
    );
  }

  Widget _buildLayersButton() {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final airplaneServer =
        DataBroker.getValue<String>(0, 'AirplaneServer', '') ?? '';

    Widget layer(String value, String label, bool enabled) =>
        CheckboxMenuButton(
          value: enabled,
          closeOnActivate: false,
          onChanged: (_) => _toggleLayer(value),
          child: Text(label),
        );

    return MenuAnchor(
      alignmentOffset: const Offset(40, -32),
      style: const MenuStyle(
        maximumSize: WidgetStatePropertyAll(Size(320, 400)),
      ),
      menuChildren: [
        layer('tracks', l10n.mapLayerTracks, _showTracks),
        layer('weatherRadar', l10n.mapWeatherRadar, _showWeatherRadar),
        if (airplaneServer.isNotEmpty)
          layer('airplanes', l10n.mapLayerAirplanes, _showAirplanes),
        if (_satelliteSupport)
          layer('satellites', l10n.mapLayerSatellites, _showSatellites),
        layer('showAprsIs', l10n.mapLayerInternetTraffic, _showAprsIs),
        layer('aprsSymbols', l10n.mapLayerAprsSymbols, _showAprsSymbols),
        layer(
          'winlinkGateways',
          l10n.mapLayerWinlinkGateways,
          _showWinlinkGateways,
        ),
        if (_meshCoreEnabled)
          layer('meshCore', l10n.mapLayerMeshCore, _showMeshCore),
      ],
      builder: (context, controller, child) => SizedBox(
        width: 32,
        height: 32,
        child: Tooltip(
          message: l10n.mapLayers,
          child: ElevatedButton(
            onPressed: () {
              if (controller.isOpen) {
                controller.close();
              } else {
                controller.open();
              }
            },
            style: ElevatedButton.styleFrom(
              padding: EdgeInsets.zero,
              backgroundColor: scheme.surface,
              foregroundColor: scheme.onSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            child: const Icon(Icons.layers_outlined, size: 18),
          ),
        ),
      ),
    );
  }

  /// Builds the two draggable measuring markers (start = green, end = red).
  /// Actual dragging is handled by the full-screen gesture layer in [build];
  /// these are purely visual centered dots.
  List<Marker> _buildMeasureMarkers() {
    Marker dot(LatLng point, Color color) => Marker(
      point: point,
      width: 22,
      height: 22,
      alignment: Alignment.center,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 3)],
        ),
      ),
    );
    return [dot(_measureStart!, Colors.green), dot(_measureEnd!, Colors.red)];
  }

  /// Bottom-right pill showing the distance between the two markers in both
  /// kilometers and miles.
  Widget _buildMeasureReadout(double meters) {
    final km = meters / 1000.0;
    final miles = meters / 1609.344;
    final kmText = km < 10
        ? '${km.toStringAsFixed(2)} km'
        : '${km.toStringAsFixed(1)} km';
    final miText = miles < 10
        ? '${miles.toStringAsFixed(2)} mi'
        : '${miles.toStringAsFixed(1)} mi';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.straighten, color: Colors.white, size: 16),
          const SizedBox(width: 6),
          Text(
            '$kmText  •  $miText',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints a semi-transparent blue rectangle between two screen points to
/// visualise the cache-area selection.
class _RectSelectionPainter extends CustomPainter {
  _RectSelectionPainter({required this.start, required this.end});

  final Offset start;
  final Offset end;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromPoints(start, end);
    canvas.drawRect(
      rect,
      Paint()
        ..color = Colors.blue.withValues(alpha: 0.2)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRect(
      rect,
      Paint()
        ..color = Colors.blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_RectSelectionPainter oldDelegate) =>
      start != oldDelegate.start || end != oldDelegate.end;
}

/// Draws the small downward-pointing spike beneath an APRS symbol chip. The
/// tip sits at the bottom-center of the paint box, which is aligned to the
/// station's exact position on the map.
class _MarkerSpikePainter extends CustomPainter {
  _MarkerSpikePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;

    final h = size.height;
    final topHalf = w * 0.30;
    final path = ui.Path()
      ..moveTo(w / 2 - topHalf, 0)
      ..lineTo(w / 2 + topHalf, 0)
      ..lineTo(w / 2, h)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Color.lerp(color, Colors.black, 0.35)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_MarkerSpikePainter oldDelegate) =>
      color != oldDelegate.color;
}
