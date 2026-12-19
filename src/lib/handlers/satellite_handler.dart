/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:satellite_observer/satellite_observer.dart' as so;

import '../gps/gps_data.dart';
import '../models/radio_models.dart';
import '../satellite/satellite_models.dart';
import '../satellite/satellite_computation.dart';
import '../satellite/satellite_predictor.dart';
import '../satellite/tle_repository.dart';
import '../satellite/transponder_repository.dart';
import '../satellite/user_satellite_store.dart';
import '../services/data_broker.dart';
import '../services/data_broker_client.dart';

/// Data Broker handler that tracks amateur satellites.
///
/// It joins the cached TLEs with the FM transponder catalog to build the list
/// of satellites the radio can work, then every second computes each bird's
/// sub-point and look-angle from the observer and publishes them for the
/// satellite tab and map overlay. It also predicts upcoming passes for the
/// selected satellite.
///
/// Events published on device 0 (broadcast only):
///  - `SatelliteCatalog`      → `List<SatelliteInfo>` of workable FM birds.
///  - `SatellitePositions`    → `List<SatellitePosition>` (all catalog sats).
///  - `SatelliteNextPasses`   → `List<SatellitePass>`, next pass per sat (AOS-sorted).
///  - `SatellitePasses`       → `List<SatellitePass>` for the selected sat.
///  - `SatelliteGroundTrack`  → `List<List<double>>` of `[lat, lon]` for the selected sat.
///  - `SatelliteObserverKnown`→ `bool`, whether an observer location is set.
///
/// Events consumed on device 0:
///  - `SelectSatellite`   → NORAD id (`int`) of the sat to predict passes for.
///  - `SatelliteRefresh`  → any value; triggers a TLE + transponder refresh.
///  - `SatObserverLat` / `SatObserverLon` / `SatObserverAltM` → manual observer.
///  - `SatMinElevationDeg`→ minimum pass elevation (degrees).
class SatelliteHandler {
  SatelliteHandler({
    this.useNative = true,
    this.refreshOnEnable = true,
    this.mirrorHost = false,
  });

  /// Native on supported platforms; false explicitly selects Dart.
  final bool useNative;
  final bool refreshOnEnable;
  final bool mirrorHost;
  static const int _settingsDeviceId = 0;
  static const int _gpsDeviceId = 1;

  static const Duration _tickInterval = Duration(seconds: 1);

  final DataBrokerClient _broker = DataBrokerClient();
  final TleRepository _tleRepo = TleRepository();
  final TransponderRepository _transponderRepo = TransponderRepository();
  final UserSatelliteStore _userStore = UserSatelliteStore();

  /// Workable FM satellites, keyed by NORAD id.
  final Map<int, SatelliteInfo> _catalog = {};

  /// One reusable propagator/observer per satellite (rebuilt on location or
  /// catalog change; construction runs SGP4 init once, so it is cached).
  final Map<int, SatelliteObservation> _observers = {};
  SatellitePredictor? _predictor;
  int _predictionGeneration = 0;
  int _selectionGeneration = 0;
  int _trackGeneration = 0;
  bool _nextPassesPending = false;
  DateTime? _nextPassesComputedAt;
  DateTime? _selectedPassesComputedAt;
  bool _trackPredictionPending = false;
  bool _trackLosPending = false;
  DateTime? _trackPredictionCheckedAt;
  DateTime? _trackLosCheckedAt;
  bool? _trackAboveHorizon;

  Timer? _tick;
  bool _disposed = false;
  bool _enabled = false;
  bool _loaded = false;

  so.Observer? _observer;
  double? _lastObsLat;
  double? _lastObsLon;
  double? _lastObsAltM;
  double _minElevationDeg = 10;
  int? _selectedNoradId;

  // Active Satellite-mode tracking target: the radio locked in Satellite mode
  // and the bird/usage it is following. All null when not tracking.
  int? _trackRadioDeviceId;
  int? _trackNoradId;
  int _trackUsageIndex = 0;

  // Cached next-pass AOS for the tracked bird, so the "Next Pass" countdown does
  // not run an SGP4 pass search every tick. Recomputed once it elapses.
  DateTime? _trackNextAosUtc;

  // Cached end of the in-progress pass (LOS) for the tracked bird; cleared
  // once the bird drops below the horizon.
  DateTime? _trackLosUtc;

  // Latest valid GPS fix reported by each connected radio (device id > 0).
  final Map<int, RadioPosition> _radioFixes = {};

  // Last-published state, re-emitted on `SatelliteResync` so a tab opened after
  // startup (these events are broadcast-only) gets the current snapshot.
  List<SatelliteInfo> _lastCatalog = const [];
  List<SatelliteInfo>? _hostCatalog;
  bool _hasHostObserver = false;
  Map<String, double>? _hostObserver;
  DateTime? _hostUtc;
  final Stopwatch _sinceHostTick = Stopwatch();
  List<SatelliteInfo> get catalog => _lastCatalog;

  DateTime _nowUtc() =>
      _hostUtc?.add(_sinceHostTick.elapsed) ?? DateTime.now().toUtc();

  List<SatellitePass> _lastNextPasses = const [];
  List<SatellitePass> _lastSelectedPasses = const [];
  List<List<double>> _lastGroundTrack = const [];
  bool _lastObserverKnown = false;

  // Advances every tick; used to recompute the ground track periodically.
  int _tickCount = 0;

  /// Initializes the handler: loads cached/seed data, wires up broker
  /// subscriptions, starts the per-second tracking loop, and kicks off a
  /// background online refresh. Safe to call once at startup.
  Future<void> init() async {
    if (mirrorHost) {
      _broker.subscribe(
        deviceId: _settingsDeviceId,
        name: 'HostSatelliteCatalog',
        callback: (_, _, data) {
          if (data is! List<SatelliteInfo>) return;
          _hostCatalog = data;
          if (_enabled && _loaded) _applyUserChange();
        },
      );
      _broker.subscribe(
        deviceId: _settingsDeviceId,
        name: 'HostSatelliteUtc',
        callback: (_, _, data) {
          if (data is! DateTime) return;
          final clockChanged =
              data.difference(_nowUtc()).abs() >= const Duration(seconds: 3);
          _hostUtc = data;
          _sinceHostTick
            ..reset()
            ..start();
          if (_tick != null) {
            if (clockChanged) {
              _invalidatePredictions();
              _createPredictor();
              _recomputePasses();
            }
            _computeAndPublishPositions(data);
          }
        },
      );
      _broker.subscribe(
        deviceId: _settingsDeviceId,
        name: 'HostSatelliteObserver',
        callback: (_, _, data) {
          _hasHostObserver = true;
          _hostObserver = data is Map<String, double> ? data : null;
          if (_enabled && _loaded) _applyObserverIfChanged();
        },
      );
    }
    _broker.subscribe(
      deviceId: _settingsDeviceId,
      name: 'SelectSatellite',
      callback: _onSelectSatellite,
    );
    _broker.subscribe(
      deviceId: _settingsDeviceId,
      name: 'SatelliteRefresh',
      callback: _onRefreshRequested,
    );
    _broker.subscribe(
      deviceId: _settingsDeviceId,
      name: 'SatelliteResync',
      callback: _onResyncRequested,
    );
    _broker.subscribeMultiple(
      deviceId: _settingsDeviceId,
      names: const ['SatObserverLat', 'SatObserverLon', 'SatObserverAltM'],
      callback: _onObserverSettingChanged,
    );
    _broker.subscribe(
      deviceId: _settingsDeviceId,
      name: 'SatMinElevationDeg',
      callback: _onMinElevationChanged,
    );
    _broker.subscribe(
      deviceId: _gpsDeviceId,
      name: 'GpsData',
      callback: _onGpsDataChanged,
    );
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'Position',
      callback: _onRadioPositionChanged,
    );
    _broker.subscribe(
      deviceId: _settingsDeviceId,
      name: 'SatelliteSupport',
      callback: _onSupportChanged,
    );
    _broker.subscribe(
      deviceId: _settingsDeviceId,
      name: 'SatelliteTrackTarget',
      callback: _onTrackTargetChanged,
    );
    _broker.subscribe(
      deviceId: _settingsDeviceId,
      name: 'SatelliteUpsert',
      callback: _onSatelliteUpsert,
    );
    _broker.subscribe(
      deviceId: _settingsDeviceId,
      name: 'SatelliteDelete',
      callback: _onSatelliteDelete,
    );
    _broker.subscribe(
      deviceId: _settingsDeviceId,
      name: 'SatelliteRestore',
      callback: _onSatelliteRestore,
    );
    _broker.subscribe(
      deviceId: _settingsDeviceId,
      name: 'SatelliteImport',
      callback: _onSatelliteImport,
    );

    _minElevationDeg =
        (_broker.getValue<num>(_settingsDeviceId, 'SatMinElevationDeg', 10) ??
                10)
            .toDouble();
    _selectedNoradId = _broker.getValue<int>(
      _settingsDeviceId,
      'SelectedSatelliteId',
      null,
    );

    // Satellite tracking is opt-in; do no work (and no network fetch) until the
    // user enables it in the Application settings.
    if ((_broker.getValue<int>(_settingsDeviceId, 'SatelliteSupport', 0) ??
            0) ==
        1) {
      await _enable();
    }
  }

  /// Loads data (once), builds the catalog, starts the per-second tracking loop
  /// and kicks off a background refresh. Called on startup when enabled and
  /// whenever the user turns satellite support on.
  Future<void> _enable() async {
    if (_enabled) return;
    _enabled = true;
    if (!_loaded) {
      await _tleRepo.load();
      await _transponderRepo.load();
      await _userStore.load();
      _loaded = true;
    }
    if (_disposed || !_enabled) return;
    _rebuildCatalog();
    _resolveObserver();
    _rebuildObservers();
    _publishCatalog();
    _recomputeAllNextPasses();
    _recomputePasses();
    _startTicking();

    // Refresh from the network in the background; repositories self-gate to
    // respect the upstream rate limits, so this is cheap when data is fresh.
    if (refreshOnEnable) unawaited(_refresh());
  }

  /// Stops tracking and clears all published state so any open UI empties.
  void _disable() {
    _enabled = false;
    _tick?.cancel();
    _tick = null;
    _catalog.clear();
    _clearObservers();
    _invalidatePredictions();
    _publishCatalog();
    _recomputeAllNextPasses();
    _recomputePasses();
    _broker.dispatch(
      deviceId: _settingsDeviceId,
      name: 'SatellitePositions',
      data: const <SatellitePosition>[],
      store: false,
    );
  }

  void _onSupportChanged(int deviceId, String name, Object? data) {
    final on = (data is num ? data.toInt() : 0) == 1;
    if (on == _enabled) return;
    if (on) {
      unawaited(_enable());
    } else {
      _disable();
    }
  }

  /// Starts or stops driving a radio's native Satellite mode. The tab sends a
  /// `{radioDeviceId, noradId, usageIndex}` map to start and `null` to stop.
  /// While active, each tick pushes a [SatelliteTrackUpdate] to the radio.
  void _onTrackTargetChanged(int deviceId, String name, Object? data) {
    _resetTrackPrediction();
    if (data is Map) {
      final radioId = (data['radioDeviceId'] as num?)?.toInt();
      final norad = (data['noradId'] as num?)?.toInt();
      if (radioId == null || norad == null) return;
      _trackRadioDeviceId = radioId;
      _trackNoradId = norad;
      _trackUsageIndex = (data['usageIndex'] as num?)?.toInt() ?? 0;
      _sendTrackUpdate(); // push immediately so the radio tunes without delay
    } else {
      _trackRadioDeviceId = null;
      _trackNoradId = null;
      _trackUsageIndex = 0;
    }
  }

  // --- Broker event handlers ------------------------------------------------

  void _onSelectSatellite(int deviceId, String name, Object? data) {
    final id = data is int ? data : (data is num ? data.toInt() : null);
    if (id == _selectedNoradId) return;
    _selectedNoradId = id;
    _selectionGeneration++;
    _selectedPassesComputedAt = null;
    _broker.dispatch(
      deviceId: _settingsDeviceId,
      name: 'SelectedSatelliteId',
      data: id,
      store: true,
    );
    _recomputePasses();
  }

  void _onRefreshRequested(int deviceId, String name, Object? data) {
    unawaited(_refresh());
  }

  void _onSatelliteUpsert(int deviceId, String name, Object? data) {
    SatelliteInfo? info;
    var pinOrbit = false;
    if (data is SatelliteInfo) {
      info = data;
    } else if (data is Map) {
      final s = data['satellite'];
      if (s is SatelliteInfo) {
        info = s;
      } else if (s is Map) {
        info = SatelliteInfo.fromJson(Map<String, dynamic>.from(s));
      }
      pinOrbit = data['pinOrbit'] == true;
    }
    if (info == null || info.noradId == 0) return;
    final target = info;
    unawaited(() async {
      await _userStore.upsert(target, pinOrbit: pinOrbit);
      _applyUserChange();
    }());
  }

  void _onSatelliteDelete(int deviceId, String name, Object? data) {
    final id = data is num ? data.toInt() : int.tryParse('$data');
    if (id == null) return;
    unawaited(() async {
      await _userStore.delete(id);
      _applyUserChange();
    }());
  }

  void _onSatelliteRestore(int deviceId, String name, Object? data) {
    final id = data is num ? data.toInt() : int.tryParse('$data');
    if (id == null) return;
    unawaited(() async {
      await _userStore.restore(id);
      _applyUserChange();
    }());
  }

  void _onSatelliteImport(int deviceId, String name, Object? data) {
    unawaited(() async {
      await _userStore.importJson(data);
      _applyUserChange();
    }());
  }

  /// Re-applies user overrides and republishes the catalog after an edit,
  /// deletion, restore or import.
  void _applyUserChange() {
    if (_disposed) return;
    _rebuildCatalog();
    _rebuildObservers();
    _publishCatalog();
    _recomputeAllNextPasses();
    _recomputePasses();
  }

  void _onResyncRequested(int deviceId, String name, Object? data) {
    // Re-emit the cached snapshot for a UI that subscribed after startup.
    _broker.dispatch(
      deviceId: _settingsDeviceId,
      name: 'SatelliteCatalog',
      data: _lastCatalog,
      store: false,
    );
    _broker.dispatch(
      deviceId: _settingsDeviceId,
      name: 'SatelliteNextPasses',
      data: _lastNextPasses,
      store: false,
    );
    _broker.dispatch(
      deviceId: _settingsDeviceId,
      name: 'SatellitePasses',
      data: _lastSelectedPasses,
      store: false,
    );
    _broker.dispatch(
      deviceId: _settingsDeviceId,
      name: 'SatelliteGroundTrack',
      data: _lastGroundTrack,
      store: false,
    );
    _broker.dispatch(
      deviceId: _settingsDeviceId,
      name: 'SatelliteObserverKnown',
      data: _lastObserverKnown,
      store: false,
    );
    _broker.dispatch(
      deviceId: _settingsDeviceId,
      name: 'SatelliteObserverLocation',
      data: observerLocation,
      store: false,
    );
  }

  void _onObserverSettingChanged(int deviceId, String name, Object? data) {
    _applyObserverIfChanged();
  }

  void _onMinElevationChanged(int deviceId, String name, Object? data) {
    final v = data is num ? data.toDouble() : null;
    if (v == null || v == _minElevationDeg) return;
    _minElevationDeg = v;
    _invalidatePredictions();
    _createPredictor();
    _recomputeAllNextPasses();
    _recomputePasses();
  }

  void _onGpsDataChanged(int deviceId, String name, Object? data) {
    // A manual observer location, if set, always wins over the live GPS fix.
    if (_hasManualObserver()) return;
    _applyObserverIfChanged();
  }

  void _onRadioPositionChanged(int deviceId, String name, Object? data) {
    if (deviceId <= 0) return; // Ignore device 0 (settings) and invalid ids.
    RadioPosition? pos;
    if (data is RadioPosition) {
      pos = data;
    } else if (data is Map) {
      pos = RadioPosition.fromJson(Map<String, dynamic>.from(data));
    }
    if (pos != null &&
        (pos.locked || pos.latitude != 0 || pos.longitude != 0)) {
      _radioFixes[deviceId] = pos;
    } else {
      _radioFixes.remove(deviceId);
    }
    // Priority (manual > serial GPS > radio GPS) is resolved in
    // _resolveObserver; the throttle there absorbs the ~1 Hz updates.
    if (_enabled) _applyObserverIfChanged();
  }

  // --- Data building --------------------------------------------------------

  void _rebuildCatalog() {
    _catalog.clear();
    final hostCatalog = _hostCatalog;
    if (hostCatalog != null) {
      _catalog.addEntries(hostCatalog.map((sat) => MapEntry(sat.noradId, sat)));
    }
    final transponders = _transponderRepo.byNorad;
    final overrides = _userStore.overrides;
    final hidden = _userStore.hidden;

    // Live orbital elements keyed by NORAD for quick lookup, so a user override
    // that does not pin its orbit can keep tracking the auto-updating TLE.
    final liveTles = <int, SatelliteTle>{
      if (hostCatalog == null)
        for (final tle in _tleRepo.tles) tle.noradId: tle
      else
        for (final sat in hostCatalog) sat.noradId: sat.tle,
    };

    // Build from every NORAD known to either the online catalog or the user's
    // overrides, minus anything the user deleted.
    final noradIds = <int>{...liveTles.keys, ...overrides.keys}
      ..removeAll(hidden);
    _catalog.removeWhere((id, _) => hidden.contains(id));

    for (final noradId in noradIds) {
      final override = overrides[noradId];
      final liveTle = liveTles[noradId];

      if (override != null) {
        // A user override always appears, even receive-only birds, and its
        // usages replace the online/seed data. The orbit comes from the stored
        // TLE when pinned or when the bird isn't in the online catalog;
        // otherwise the live TLE keeps its elements up to date.
        final tle =
            (override.isStatic ||
                _userStore.isOrbitPinned(noradId) ||
                liveTle == null)
            ? override.tle
            : liveTle;
        final usages = _orderUsages(override.transponders);
        _catalog[noradId] = SatelliteInfo(
          tle: tle,
          transponders: usages,
          isStatic: override.isStatic,
        );
        continue;
      }

      if (hostCatalog != null || liveTle == null) continue;
      final usages = transponders[noradId];
      if (usages == null || !usages.any((t) => t.isWorkableFm)) continue;
      _catalog[noradId] = SatelliteInfo(
        tle: liveTle,
        transponders: _orderUsages(usages),
      );
    }
  }

  /// Orders usages so the primary workable FM repeater is first (used by
  /// [SatelliteInfo.transponder] and list sorting); the rest follow in order.
  static List<SatelliteTransponder> _orderUsages(
    List<SatelliteTransponder> usages,
  ) => [
    ...usages.where((t) => t.isWorkableFm),
    ...usages.where((t) => !t.isWorkableFm),
  ];

  void _rebuildObservers() {
    _invalidatePredictions();
    _clearObservers();
    final observer = _observer;
    if (observer == null) return;
    for (final info in _catalog.values) {
      if (info.isStatic) continue;
      try {
        final elements = so.GpElements.fromTle(
          info.tle.line1,
          info.tle.line2,
          name: info.tle.name,
        );
        _observers[info.noradId] = SatelliteObservation(
          elements: elements,
          observer: observer,
          useNative: useNative,
        );
      } catch (e) {
        debugPrint('SatelliteHandler: bad elements for ${info.name}: $e');
      }
    }
    _createPredictor();
  }

  void _createPredictor() {
    final observer = _observer;
    if (!_enabled || observer == null || _observers.isEmpty) return;
    _predictor = SatellitePredictor(
      observer: observer,
      satellites: [for (final id in _observers.keys) _catalog[id]!],
      useNative: useNative,
    );
  }

  void _clearObservers() {
    for (final observer in _observers.values) {
      observer.dispose();
    }
    _observers.clear();
  }

  void _resetTrackPrediction() {
    _trackGeneration++;
    _trackPredictionPending = false;
    _trackLosPending = false;
    _trackPredictionCheckedAt = null;
    _trackLosCheckedAt = null;
    _trackNextAosUtc = null;
    _trackLosUtc = null;
    _trackAboveHorizon = null;
  }

  void _invalidatePredictions() {
    _predictionGeneration++;
    _selectionGeneration++;
    _predictor?.dispose();
    _predictor = null;
    _nextPassesPending = false;
    _nextPassesComputedAt = null;
    _selectedPassesComputedAt = null;
    _lastNextPasses = const [];
    _lastSelectedPasses = const [];
    _resetTrackPrediction();
  }

  bool _hasManualObserver() {
    final lat = _broker.getValue<num>(
      _settingsDeviceId,
      'SatObserverLat',
      null,
    );
    final lon = _broker.getValue<num>(
      _settingsDeviceId,
      'SatObserverLon',
      null,
    );
    return lat != null && lon != null && (lat != 0 || lon != 0);
  }

  /// Recomputes the observer and, only when it moved meaningfully (or appeared
  /// or disappeared), rebuilds propagators and pass predictions.
  void _applyObserverIfChanged() {
    if (!_resolveObserver()) return;
    _rebuildObservers();
    _recomputeAllNextPasses();
    _recomputePasses();
  }

  /// Resolves the observer from a manual setting or the latest GPS fix. Returns
  /// true when the effective observer changed enough to warrant recomputation
  /// (sub-kilometre GPS jitter is ignored).
  bool _resolveObserver() {
    double? lat;
    double? lon;
    double altM = 0;
    final mLat = _broker.getValue<num>(
      _settingsDeviceId,
      'SatObserverLat',
      null,
    );
    final mLon = _broker.getValue<num>(
      _settingsDeviceId,
      'SatObserverLon',
      null,
    );
    if (_hasHostObserver) {
      lat = _hostObserver?['lat'];
      lon = _hostObserver?['lon'];
      altM = _hostObserver?['altM'] ?? 0;
    } else if (mLat != null && mLon != null && (mLat != 0 || mLon != 0)) {
      lat = mLat.toDouble();
      lon = mLon.toDouble();
      altM =
          (_broker.getValue<num>(_settingsDeviceId, 'SatObserverAltM', 0) ?? 0)
              .toDouble();
    } else {
      final gps = _broker.getValue<GpsData>(_gpsDeviceId, 'GpsData', null);
      if (gps != null &&
          gps.isFixed &&
          (gps.latitude != 0 || gps.longitude != 0)) {
        lat = gps.latitude;
        lon = gps.longitude;
        altM = gps.altitude;
      } else {
        // Last automatic fallback: any radio reporting a GPS fix.
        for (final pos in _radioFixes.values) {
          if (pos.locked || pos.latitude != 0 || pos.longitude != 0) {
            lat = pos.latitude;
            lon = pos.longitude;
            altM = pos.altitude;
            break;
          }
        }
      }
    }

    if (lat == null || lon == null) {
      final had = _observer != null;
      _observer = null;
      _lastObsLat = null;
      _lastObsLon = null;
      _lastObsAltM = null;
      if (had) _publishObserverKnown(false);
      return had;
    }

    if (_hasHostObserver
        ? _observer != null &&
              lat == _lastObsLat &&
              lon == _lastObsLon &&
              altM == _lastObsAltM
        : _observer != null &&
              _lastObsLat != null &&
              _lastObsLon != null &&
              (lat - _lastObsLat!).abs() < 0.01 &&
              (lon - _lastObsLon!).abs() < 0.01 &&
              (_hasManualObserver()
                  ? altM == _lastObsAltM
                  : (altM - _lastObsAltM!).abs() < 100)) {
      return false;
    }

    final obs = _makeObserver(lat, lon, altM);
    if (obs == null) return false;
    _observer = obs;
    _lastObsLat = lat;
    _lastObsLon = lon;
    _lastObsAltM = altM;
    _publishObserverKnown(true);
    return true;
  }

  so.Observer? _makeObserver(double lat, double lon, double altM) {
    try {
      return so.Observer(
        latitudeDeg: lat,
        longitudeDeg: lon,
        altitudeMeters: altM,
      );
    } catch (e) {
      debugPrint('SatelliteHandler: invalid observer $lat,$lon: $e');
      return null;
    }
  }

  // --- Tracking loop --------------------------------------------------------

  void _startTicking() {
    _tick?.cancel();
    _tick = Timer.periodic(_tickInterval, (_) {
      if (!_sinceHostTick.isRunning ||
          _sinceHostTick.elapsed >= _tickInterval * 3) {
        _computeAndPublishPositions();
      }
    });
    _computeAndPublishPositions();
  }

  void _computeAndPublishPositions([DateTime? sampledUtc]) {
    if (_disposed) return;
    final now = sampledUtc ?? _nowUtc();
    final positions = <SatellitePosition>[
      for (final info in _catalog.values)
        if (info.isStatic) info.staticPosition(now),
    ];
    for (final entry in _observers.entries) {
      final info = _catalog[entry.key];
      if (info == null) continue;
      try {
        final sub = entry.value.subPointAt(now);
        final look = entry.value.lookAngleAt(now);
        positions.add(
          SatellitePosition(
            noradId: info.noradId,
            name: info.name,
            latitudeDeg: sub.latitudeDeg,
            longitudeDeg: sub.longitudeDeg,
            altitudeKm: sub.altitudeKm,
            azimuthDeg: look.azimuthDeg,
            elevationDeg: look.elevationDeg,
            rangeKm: look.rangeKm,
            rangeRateKmS: look.rangeRateKmS,
            utc: now,
          ),
        );
      } catch (e) {
        // Skip a satellite whose propagation fails this tick.
      }
    }
    _broker.dispatch(
      deviceId: _settingsDeviceId,
      name: 'SatelliteUtc',
      data: now,
      store: false,
    );
    _broker.dispatch(
      deviceId: _settingsDeviceId,
      name: 'SatellitePositions',
      data: positions,
      store: false,
    );

    // Steer a radio locked in Satellite mode toward the tracked bird.
    _sendTrackUpdate(
      position: positions.where((p) => p.noradId == _trackNoradId).firstOrNull,
      now: now,
      reuseTick: true,
    );

    if (_nextPassesComputedAt == null ||
        now.difference(_nextPassesComputedAt!) >= const Duration(minutes: 5) ||
        _lastNextPasses.any((p) => !now.isBefore(p.aos))) {
      _recomputeAllNextPasses();
    }
    if (_selectedPassesComputedAt != null &&
        now.difference(_selectedPassesComputedAt!) >=
            const Duration(minutes: 5)) {
      _recomputePasses();
    }

    // Refresh the selected satellite's ground track roughly twice a minute.
    if (_tickCount++ % 30 == 0) _recomputeGroundTrack();
  }

  /// Computes the Doppler-corrected frequencies and look-angle for the tracked
  /// satellite/usage and pushes them to the locked radio. No-op when not
  /// tracking or when the bird has no computable position/observer yet.
  void _sendTrackUpdate({
    SatellitePosition? position,
    DateTime? now,
    bool reuseTick = false,
  }) {
    final radioId = _trackRadioDeviceId;
    final norad = _trackNoradId;
    if (radioId == null || norad == null) return;
    final observer = _observers[norad];
    final info = _catalog[norad];
    if (info == null || (!info.isStatic && observer == null)) return;
    if (_trackUsageIndex < 0 || _trackUsageIndex >= info.transponders.length) {
      return;
    }
    final usage = info.transponders[_trackUsageIndex];

    now ??= _nowUtc();
    if (info.isStatic) {
      final rx = usage.downlinkHz;
      if (rx == null) return;
      position ??= info.staticPosition(now);
      _broker.dispatch(
        deviceId: radioId,
        name: 'SatelliteTrackUpdate',
        data: SatelliteTrackParams(
          noradId: norad,
          usageIndex: _trackUsageIndex,
          name: info.name,
          rxFreqHz: rx,
          txFreqHz: usage.uplinkHz ?? 0,
          txCtcssHz: usage.ctcssHz,
          azimuthDeg: position.azimuthDeg,
          elevationDeg: position.elevationDeg,
          rangeKm: position.rangeKm,
          altitudeKm: position.altitudeKm,
          secondsToNextPass: 0,
        ),
        store: false,
      );
      return;
    }
    if (observer == null) return;
    if (position == null) {
      if (reuseTick) return;
      try {
        final look = observer.lookAngleAt(now);
        final sub = observer.subPointAt(now);
        position = SatellitePosition(
          noradId: norad,
          name: info.name,
          latitudeDeg: sub.latitudeDeg,
          longitudeDeg: sub.longitudeDeg,
          altitudeKm: sub.altitudeKm,
          azimuthDeg: look.azimuthDeg,
          elevationDeg: look.elevationDeg,
          rangeKm: look.rangeKm,
          rangeRateKmS: look.rangeRateKmS,
          utc: now,
        );
      } catch (error) {
        debugPrint('SatelliteHandler: tracking position failed: $error');
        return;
      }
    }

    final rate = position.rangeRateKmS;
    final rx = usage.correctedDownlinkHz(rate) ?? usage.downlinkHz;
    // Receive-only usages have no uplink; send 0 as the TX frequency to test
    // whether the radio accepts it (rather than parking TX on the RX freq).
    final tx = usage.correctedUplinkHz(rate) ?? 0;
    if (rx == null) return;

    // Seconds until the next pass (AOS) for the radio's "Next Pass" countdown.
    // While the bird is above the horizon (a pass is in progress) the original
    // app sends 0, so match that; otherwise count down to the next AOS. The AOS
    // instant is cached and only re-searched once it has elapsed.
    int secondsToNextPass;
    var secondsToLos = 0;
    final aboveHorizon = position.elevationDeg > 0;
    if (_trackAboveHorizon != aboveHorizon) {
      _resetTrackPrediction();
      _trackAboveHorizon = aboveHorizon;
    }
    if (aboveHorizon) {
      secondsToNextPass = 0;
      _trackNextAosUtc = null; // recompute after the pass ends
      if (!_trackLosPending &&
          (_trackLosUtc == null || !now.isBefore(_trackLosUtc!)) &&
          (_trackLosCheckedAt == null ||
              now.difference(_trackLosCheckedAt!) >=
                  const Duration(minutes: 1))) {
        _requestTrackPrediction(norad, now, los: true);
      }
      final los = _trackLosUtc;
      secondsToLos = los == null
          ? 0
          : los.difference(now).inSeconds.clamp(0, 0xFFFF);
    } else {
      _trackLosUtc = null;
      _trackLosCheckedAt = null;
      if (!_trackPredictionPending &&
          (_trackNextAosUtc == null || !now.isBefore(_trackNextAosUtc!)) &&
          (_trackPredictionCheckedAt == null ||
              now.difference(_trackPredictionCheckedAt!) >=
                  const Duration(minutes: 1))) {
        _requestTrackPrediction(norad, now);
      }
      final aos = _trackNextAosUtc;
      secondsToNextPass = aos == null
          ? 0
          : aos.difference(now).inSeconds.clamp(0, 0xFFFF);
    }

    _broker.dispatch(
      deviceId: radioId,
      name: 'SatelliteTrackUpdate',
      data: SatelliteTrackParams(
        noradId: norad,
        usageIndex: _trackUsageIndex,
        name: info.name,
        rxFreqHz: rx,
        txFreqHz: tx,
        txCtcssHz: usage.ctcssHz,
        azimuthDeg: position.azimuthDeg,
        elevationDeg: position.elevationDeg,
        rangeKm: position.rangeKm,
        altitudeKm: position.altitudeKm,
        secondsToNextPass: secondsToNextPass,
        secondsToLos: secondsToLos,
      ),
      store: false,
    );
  }

  Future<void> _requestTrackPrediction(
    int norad,
    DateTime now, {
    bool los = false,
  }) async {
    final predictor = _predictor;
    if (predictor == null) return;
    final generation = _trackGeneration;
    if (los) {
      _trackLosPending = true;
      _trackLosCheckedAt = now;
    } else {
      _trackPredictionPending = true;
      _trackPredictionCheckedAt = now;
    }
    try {
      if (los) {
        final result = await predictor.los(norad, now);
        if (generation == _trackGeneration) _trackLosUtc = result;
      } else {
        final passes = await predictor.passes(norad, now, _minElevationDeg);
        if (generation == _trackGeneration) {
          final current = _nowUtc();
          _trackNextAosUtc = passes
              .where((p) => p.aos.isAfter(current))
              .firstOrNull
              ?.aos;
        }
      }
    } catch (error) {
      if (generation == _trackGeneration) {
        debugPrint('SatelliteHandler: tracking prediction failed: $error');
      }
    } finally {
      if (generation == _trackGeneration) {
        if (los) {
          _trackLosPending = false;
        } else {
          _trackPredictionPending = false;
        }
      }
    }
  }

  Future<void> _recomputePasses() async {
    final generation = ++_selectionGeneration;
    final id = _selectedNoradId;
    final predictor = _predictor;
    final info = id == null ? null : _catalog[id];
    _lastSelectedPasses = const [];
    _selectedPassesComputedAt = null;
    _recomputeGroundTrack();
    _broker.dispatch(
      deviceId: _settingsDeviceId,
      name: 'SatellitePasses',
      data: const <SatellitePass>[],
      store: false,
    );
    if (id == null || predictor == null || info == null || info.isStatic) {
      return;
    }

    final now = _nowUtc();
    List<SatellitePass> passes;
    try {
      final found = await predictor.passes(id, now, _minElevationDeg);
      final current = _nowUtc();
      passes = found.where((p) => !p.aos.isBefore(current)).toList();
    } catch (e) {
      if (_disposed || generation != _selectionGeneration) return;
      debugPrint(
        'SatelliteHandler: pass prediction failed for ${info.name}: $e',
      );
      _selectedPassesComputedAt = now;
      return;
    }
    if (_disposed || generation != _selectionGeneration) return;
    _selectedPassesComputedAt = now;
    _lastSelectedPasses = passes;
    _broker.dispatch(
      deviceId: _settingsDeviceId,
      name: 'SatellitePasses',
      data: passes,
      store: false,
    );
  }

  /// Samples the selected satellite's sub-point over roughly one orbit centred
  /// on now and publishes it as a list of `[lat, lon]` for the map ground
  /// track. Empty when nothing is selected or no observer is set.
  void _recomputeGroundTrack() {
    final id = _selectedNoradId;
    final observer = _observers[id];
    if (id == null || observer == null) {
      _lastGroundTrack = const [];
      _broker.dispatch(
        deviceId: _settingsDeviceId,
        name: 'SatelliteGroundTrack',
        data: const <List<double>>[],
        store: false,
      );
      return;
    }

    final now = _nowUtc();
    final track = <List<double>>[];
    // Prefetch only on the native backend. Failed samples remain individually
    // skippable just as in the original loop.
    if (observer.isNative) {
      observer.engine.prefetch([
        for (var m = -50; m <= 50; m++) now.add(Duration(minutes: m)),
      ]);
    }
    for (var m = -50; m <= 50; m++) {
      final t = now.add(Duration(minutes: m));
      try {
        final sub = observer.subPointAt(t);
        track.add([sub.latitudeDeg, sub.longitudeDeg]);
      } catch (_) {
        // Skip a sample whose propagation fails.
      }
      observer.engine.clearPrefetch();
    }

    _lastGroundTrack = track;
    _broker.dispatch(
      deviceId: _settingsDeviceId,
      name: 'SatelliteGroundTrack',
      data: track,
      store: false,
    );
  }

  /// Computes the single next pass for every catalog satellite and publishes
  /// them AOS-sorted for the satellite list. Runs only on observer / catalog /
  /// min-elevation changes, on cache expiry, or when the next AOS elapses.
  Future<void> _recomputeAllNextPasses() async {
    if (_nextPassesPending) return;
    final generation = _predictionGeneration;
    final predictor = _predictor;
    _nextPassesPending = true;
    final now = _nowUtc();
    final result = <SatellitePass>[];
    // Request all birds before awaiting so a selected/tracked bird shares the
    // same in-flight search rather than scheduling another 48-hour scan.
    final requests = predictor == null
        ? <Future<void>>[]
        : [
            for (final id in _observers.keys)
              () async {
                try {
                  final passes = await predictor.passes(
                    id,
                    now,
                    _minElevationDeg,
                  );
                  final current = _nowUtc();
                  final p = passes
                      .where((p) => !p.aos.isBefore(current))
                      .firstOrNull;
                  if (p == null) return;
                  result.add(p);
                } catch (e) {
                  if (!_disposed && generation == _predictionGeneration) {
                    debugPrint(
                      'SatelliteHandler: pass prediction failed for $id: $e',
                    );
                  }
                }
              }(),
          ];
    await Future.wait(requests);
    if (_disposed || generation != _predictionGeneration) return;
    _nextPassesPending = false;
    _nextPassesComputedAt = now;
    result.sort((a, b) => a.aos.compareTo(b.aos));
    _lastNextPasses = result;
    _broker.dispatch(
      deviceId: _settingsDeviceId,
      name: 'SatelliteNextPasses',
      data: result,
      store: false,
    );
  }

  void _publishCatalog() {
    final list = _catalog.values.toList(growable: false);
    _lastCatalog = list;
    _broker.dispatch(
      deviceId: _settingsDeviceId,
      name: 'SatelliteCatalog',
      data: list,
      store: false,
    );
  }

  void _publishObserverKnown(bool known) {
    _lastObserverKnown = known;
    _broker.dispatch(
      deviceId: _settingsDeviceId,
      name: 'SatelliteObserverKnown',
      data: known,
      store: false,
    );
    _broker.dispatch(
      deviceId: _settingsDeviceId,
      name: 'SatelliteObserverLocation',
      data: observerLocation,
      store: false,
    );
  }

  /// Latest resolved observer position, or null when unknown.
  Map<String, double>? get observerLocation {
    if (!_lastObserverKnown || _lastObsLat == null || _lastObsLon == null) {
      return null;
    }
    return {'lat': _lastObsLat!, 'lon': _lastObsLon!, 'altM': _lastObsAltM!};
  }

  Future<void> _refresh() async {
    if (!_enabled) return;
    final tleChanged = await _tleRepo.refresh();
    final transpondersChanged = await _transponderRepo.refresh();
    if (_disposed || !_enabled) return;
    if (!tleChanged && !transpondersChanged) return;
    _rebuildCatalog();
    _rebuildObservers();
    _publishCatalog();
    _recomputeAllNextPasses();
    _recomputePasses();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _invalidatePredictions();
    _clearObservers();
    _tick?.cancel();
    _tick = null;
    _broker.dispose();
  }
}
