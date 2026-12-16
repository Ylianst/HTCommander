/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;

import '../services/data_broker.dart';
import 'map_tile_source.dart';

/// Web fallback: there is no local file system, so disk caching is not
/// possible. The browser handles HTTP caching itself, so offline mode simply
/// relies on whatever tiles the browser already cached.
TileProvider createMapTileProvider({
  required bool offline,
  MapTileSource source = const MapTileSource.openStreetMap(),
  Duration requestTimeout = const Duration(seconds: 12),
}) => source.isCustom
    ? _CustomWebTileProvider(source, requestTimeout)
    : NetworkTileProvider();

// Browser HTTP caching remains in charge. Avoid network image diagnostics that
// include the full custom URL, which may contain an API key.
class _CustomWebTileProvider extends TileProvider {
  _CustomWebTileProvider(this.source, this._requestTimeout);

  final MapTileSource source;
  final Duration _requestTimeout;
  final _client = http.Client();
  static const _maxTileBytes = 4 * 1024 * 1024;
  String? _lastStatus;
  bool _disposed = false;

  @override
  bool get supportsCancelLoading => true;

  @override
  ImageProvider getImageWithCancelLoadingSupport(
    TileCoordinates coordinates,
    TileLayer options,
    Future<void> cancelLoading,
  ) => _CustomWebTileImage(this, coordinates, cancelLoading);

  Future<Uint8List> fetch(TileCoordinates tile, Future<void> cancel) async {
    final abort = Completer<void>();
    var timedOut = false;
    void abortRequest() {
      if (!abort.isCompleted) abort.complete();
    }

    unawaited(cancel.then((_) => abortRequest()));
    final stopwatch = Stopwatch()..start();
    final timeout = Timer(_requestTimeout, () {
      timedOut = true;
      abortRequest();
    });
    try {
      final request = http.AbortableRequest(
        'GET',
        Uri.parse(source.tileUrl(tile.z, tile.x, tile.y)),
        abortTrigger: abort.future,
      );
      final response = await _client
          .send(request)
          .timeout(
            _requestTimeout,
            onTimeout: () {
              timedOut = true;
              abortRequest();
              throw TimeoutException('Map tile request timed out');
            },
          );
      if (response.statusCode != 200) {
        abortRequest();
        _report('HTTP ${response.statusCode} or empty response', isError: true);
        return TileProvider.transparentImage;
      }

      final remaining = _requestTimeout - stopwatch.elapsed;
      if (remaining <= Duration.zero) {
        abortRequest();
        throw TimeoutException('Map tile request timed out');
      }
      final builder = BytesBuilder(copy: false);
      var received = 0;
      await response.stream
          .forEach((chunk) {
            received += chunk.length;
            if (received > _maxTileBytes) {
              abortRequest();
              throw const FormatException(
                'Map tile response exceeded the size limit',
              );
            }
            builder.add(chunk);
          })
          .timeout(
            remaining,
            onTimeout: () {
              timedOut = true;
              abortRequest();
              throw TimeoutException('Map tile response timed out');
            },
          );
      final bytes = builder.takeBytes();
      if (bytes.isEmpty) {
        _report('Server returned an empty tile', isError: true);
        return TileProvider.transparentImage;
      }
      _report('tiles are loading normally', isError: false);
      return bytes;
    } on http.RequestAbortedException {
      if (timedOut) {
        _report(
          'Map tile request timed out (${_requestTimeout.inSeconds} seconds)',
          isError: true,
        );
      }
      return TileProvider.transparentImage;
    } on TimeoutException {
      _report(
        'Map tile request timed out (${_requestTimeout.inSeconds} seconds)',
        isError: true,
      );
      return TileProvider.transparentImage;
    } on FormatException {
      _report(
        'The server returned a map tile that exceeded the size limit',
        isError: true,
      );
      return TileProvider.transparentImage;
    } on http.ClientException {
      _report(
        'Network request failed; check the connection and CORS settings',
        isError: true,
      );
      return TileProvider.transparentImage;
    } finally {
      timeout.cancel();
    }
  }

  void _report(String status, {required bool isError}) {
    if (_disposed || status == _lastStatus) return;
    _lastStatus = status;
    DataBroker.dispatch(
      deviceId: 1,
      name: isError ? 'LogError' : 'LogInfo',
      data: 'Map: ${source.label}: $status.',
      store: false,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _client.close();
    super.dispose();
  }
}

@immutable
class _CustomWebTileImage extends ImageProvider<_CustomWebTileImage> {
  const _CustomWebTileImage(this.provider, this.tile, this.cancel);

  final _CustomWebTileProvider provider;
  final TileCoordinates tile;
  final Future<void> cancel;

  @override
  SynchronousFuture<_CustomWebTileImage> obtainKey(
    ImageConfiguration configuration,
  ) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _CustomWebTileImage key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(
    codec: _load(decode),
    scale: 1,
    debugLabel: '${provider.source.label} tile ${tile.z}/${tile.x}/${tile.y}',
  );

  Future<Codec> _load(ImageDecoderCallback decode) async {
    final bytes = await provider.fetch(tile, cancel);
    return decode(await ImmutableBuffer.fromUint8List(bytes));
  }

  @override
  bool operator ==(Object other) =>
      other is _CustomWebTileImage &&
      identical(other.provider, provider) &&
      other.tile == tile;

  @override
  int get hashCode => Object.hash(provider, tile);
}
