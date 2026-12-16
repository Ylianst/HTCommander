import 'dart:async';

import 'package:http/http.dart' as http;

/// Adds a total deadline and response-size bound to the weather-radar tile
/// requests made by flutter_map's NetworkTileProvider.
///
/// The wrapper combines flutter_map's obsolete-tile cancellation signal with
/// its own timeout so changing zoom, hiding the map, or leaving the app still
/// aborts the underlying HTTP request.
class WeatherRadarTileClient extends http.BaseClient {
  WeatherRadarTileClient(
    this._inner, {
    this.requestTimeout = const Duration(seconds: 12),
    this.maxResponseBytes = 4 * 1024 * 1024,
  }) : assert(requestTimeout > Duration.zero),
       assert(maxResponseBytes > 0);

  final http.Client _inner;
  final Duration requestTimeout;
  final int maxResponseBytes;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.method != 'GET') {
      throw UnsupportedError('Weather radar tile requests must use GET');
    }

    final abort = Completer<void>();
    final stopwatch = Stopwatch()..start();
    var timedOut = false;
    void abortRequest() {
      if (!abort.isCompleted) abort.complete();
    }

    if (request is http.Abortable) {
      final abortTrigger = request.abortTrigger;
      if (abortTrigger != null) {
        unawaited(abortTrigger.then((_) => abortRequest()));
      }
    }
    final deadline = Timer(requestTimeout, () {
      timedOut = true;
      abortRequest();
    });

    try {
      final boundedRequest =
          http.AbortableRequest(
              request.method,
              request.url,
              abortTrigger: abort.future,
            )
            ..headers.addAll(request.headers)
            ..followRedirects = request.followRedirects
            ..maxRedirects = request.maxRedirects
            ..persistentConnection = request.persistentConnection;
      final response = await _inner
          .send(boundedRequest)
          .timeout(
            requestTimeout,
            onTimeout: () {
              timedOut = true;
              abortRequest();
              throw TimeoutException('Weather radar tile request timed out');
            },
          );

      final contentLength = response.contentLength;
      if (contentLength != null && contentLength > maxResponseBytes) {
        abortRequest();
        throw WeatherRadarTileTooLargeException(
          contentLength,
          maxResponseBytes,
        );
      }

      return http.StreamedResponse(
        _boundedBody(
          response.stream,
          request: request,
          stopwatch: stopwatch,
          deadline: deadline,
          abortRequest: abortRequest,
          isTimedOut: () => timedOut,
        ),
        response.statusCode,
        contentLength: response.contentLength,
        request: request,
        headers: response.headers,
        isRedirect: response.isRedirect,
        persistentConnection: response.persistentConnection,
        reasonPhrase: response.reasonPhrase,
      );
    } catch (_) {
      deadline.cancel();
      abortRequest();
      rethrow;
    }
  }

  Stream<List<int>> _boundedBody(
    Stream<List<int>> body, {
    required http.BaseRequest request,
    required Stopwatch stopwatch,
    required Timer deadline,
    required void Function() abortRequest,
    required bool Function() isTimedOut,
  }) async* {
    var received = 0;
    try {
      await for (final chunk in body.timeout(requestTimeout)) {
        if (isTimedOut() || stopwatch.elapsed >= requestTimeout) {
          throw TimeoutException('Weather radar tile request timed out');
        }
        received += chunk.length;
        if (received > maxResponseBytes) {
          throw WeatherRadarTileTooLargeException(received, maxResponseBytes);
        }
        yield chunk;
      }
    } catch (error, stackTrace) {
      abortRequest();
      if (isTimedOut() && error is! TimeoutException) {
        throw TimeoutException('Weather radar tile request timed out');
      }
      Error.throwWithStackTrace(error, stackTrace);
    } finally {
      deadline.cancel();
    }
  }

  @override
  void close() => _inner.close();
}

class WeatherRadarTileTooLargeException implements Exception {
  const WeatherRadarTileTooLargeException(this.actualBytes, this.maxBytes);

  final int actualBytes;
  final int maxBytes;

  @override
  String toString() =>
      'Radar tile response of $actualBytes bytes exceeded the $maxBytes-byte limit';
}
