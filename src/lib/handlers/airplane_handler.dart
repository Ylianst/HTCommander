/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0

Ported from the C# `HTCommander.Airplanes.AirplaneHandler` class.
*/

import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpException;

import 'package:http/http.dart' as http;

import '../models/aircraft.dart';
import '../services/bounded_http.dart';
import '../services/data_broker_client.dart';

/// Data Broker handler that polls a Dump1090 endpoint for airplane data.
///
/// Reads the `AirplaneServer` setting from device 0 and, when present and
/// `ShowAirplanesOnMap` is enabled, periodically fetches the `aircraft.json`
/// endpoint. Each successful poll dispatches an `Airplanes` event on device 0
/// with the parsed `List<Aircraft>` (broadcast only, not stored).
class AirplaneHandler {
  /// Device id that owns persisted application settings.
  static const int _settingsDeviceId = 0;
  static const Duration _requestTimeout = Duration(seconds: 10);
  static const int _maxResponseBytes = 2 * 1024 * 1024;
  static const int _maxAircraft = 10000;

  final DataBrokerClient _broker = DataBrokerClient();

  http.Client? _httpClient;
  String? _currentUrl;
  bool _showOnMap = false;
  bool _polling = false;
  bool _disposed = false;
  bool _aircraftCapWarned = false;
  Completer<void>? _activePollAbort;

  /// Initializes the handler: subscribes to broker events and applies the
  /// current settings. Safe to call once at startup.
  void init() {
    // Server URL changes on device 0.
    _broker.subscribe(
      deviceId: _settingsDeviceId,
      name: 'AirplaneServer',
      callback: _onAirplaneServerChanged,
    );

    // Show/hide toggle starts or stops polling.
    _broker.subscribe(
      deviceId: _settingsDeviceId,
      name: 'ShowAirplanesOnMap',
      callback: _onShowAirplanesOnMapChanged,
    );

    // Load initial state.
    _showOnMap =
        (_broker.getValue<int>(_settingsDeviceId, 'ShowAirplanesOnMap', 0) ??
            0) ==
        1;
    final server =
        _broker.getValue<String>(_settingsDeviceId, 'AirplaneServer', '') ?? '';
    _applyServerSetting(server);
  }

  void _onAirplaneServerChanged(int deviceId, String name, Object? data) {
    _applyServerSetting(data as String? ?? '');
  }

  void _onShowAirplanesOnMapChanged(int deviceId, String name, Object? data) {
    _showOnMap = (data as int?) == 1;
    final server =
        _broker.getValue<String>(_settingsDeviceId, 'AirplaneServer', '') ?? '';
    _applyServerSetting(server);
  }

  /// Applies a new server setting: stops any existing poll loop and, if the
  /// value is non-empty and [_showOnMap] is true, starts a new one.
  void _applyServerSetting(String server) {
    final url = _showOnMap ? _resolveUrl(server) : null;

    // If the resolved URL hasn't changed, nothing to do.
    if (url == _currentUrl) return;

    _stopPolling();
    _currentUrl = url;

    if (url != null && url.isNotEmpty) {
      _startPolling(url);
    }
  }

  /// Resolves the server setting to a full URL. If it already starts with
  /// `http://`/`https://` it is used as-is; otherwise the default Dump1090 URL
  /// is built.
  static String? _resolveUrl(String server) {
    final trimmed = server.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return trimmed;
    }
    return 'http://$trimmed/data/aircraft.json';
  }

  void _startPolling(String url) {
    _httpClient = http.Client();
    _polling = true;
    // Fire and forget; the loop exits when the URL changes or on dispose.
    unawaited(_pollLoop(url));
  }

  /// Continuously polls the endpoint, waiting one second after each completed
  /// request before issuing the next one.
  Future<void> _pollLoop(String url) async {
    final uri = Uri.parse(url);
    var failureDelay = const Duration(seconds: 2);

    while (_polling && !_disposed && _currentUrl == url) {
      final client = _httpClient;
      if (client == null) break;

      var pollSucceeded = false;
      final abort = Completer<void>();
      _activePollAbort = abort;
      try {
        final request = http.AbortableRequest(
          'GET',
          uri,
          abortTrigger: abort.future,
        );
        final response = await sendBoundedRequest(
          client: client,
          request: request,
          abort: abort,
          timeout: _requestTimeout,
          maxResponseBytes: _maxResponseBytes,
        );

        // Bail out if the settings changed while the request was in flight.
        if (!_polling || _disposed || _currentUrl != url) break;

        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw HttpException('HTTP ${response.statusCode}', uri: uri);
        }
        final decoded = jsonDecode(response.body);
        if (decoded is! Map || decoded['aircraft'] is! List) {
          throw const FormatException('Invalid aircraft data');
        }
        final rawAircraft = decoded['aircraft'] as List;
        final aircraft = rawAircraft
            .whereType<Map>()
            .take(_maxAircraft)
            .map((e) => Aircraft.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (rawAircraft.length > _maxAircraft) {
          if (!_aircraftCapWarned) {
            _broker.logError(
              '[Aircraft data] Response exceeded $_maxAircraft aircraft; kept only the first $_maxAircraft.',
            );
            _aircraftCapWarned = true;
          }
        } else {
          _aircraftCapWarned = false;
        }
        _broker.dispatch(
          deviceId: _settingsDeviceId,
          name: 'Airplanes',
          data: aircraft,
          store: false,
        );
        pollSucceeded = true;
        failureDelay = const Duration(seconds: 2);
      } catch (e) {
        if (_polling && !_disposed && _currentUrl == url) {
          _broker.logError(
            '[Aircraft data] ${_pollErrorMessage(e)}; will retry.',
          );
        }
      } finally {
        if (identical(_activePollAbort, abort)) _activePollAbort = null;
      }

      if (!_polling || _disposed || _currentUrl != url) break;
      final delay = pollSucceeded ? const Duration(seconds: 1) : failureDelay;
      if (!pollSucceeded) {
        failureDelay = Duration(
          seconds: (failureDelay.inSeconds * 2).clamp(2, 60),
        );
      }
      await Future.delayed(delay);
    }
  }

  String _pollErrorMessage(Object error) {
    if (error is TimeoutException) return 'Request timed out';
    if (error is HttpResponseTooLargeException) {
      return 'Server response exceeded 2 MiB';
    }
    if (error is HttpException) return error.message;
    if (error is FormatException) return 'Invalid data returned by the server';
    return 'Network connection failed (${error.runtimeType})';
  }

  void _stopPolling() {
    _polling = false;
    final abort = _activePollAbort;
    if (abort != null && !abort.isCompleted) abort.complete();
    _activePollAbort = null;
    _httpClient?.close();
    _httpClient = null;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _stopPolling();
    _broker.dispose();
  }
}
