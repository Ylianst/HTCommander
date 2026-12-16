/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Sends an abortable request and bounds both its total duration and body size.
/// The body stream also has an idle timeout so a peer cannot hold a connection
/// open indefinitely without making progress.
Future<http.Response> sendBoundedRequest({
  required http.Client client,
  required http.BaseRequest request,
  required Completer<void> abort,
  required Duration timeout,
  Duration? responseTimeout,
  Duration? idleTimeout,
  required int maxResponseBytes,
  void Function(int receivedBytes, int totalBytes)? onProgress,
}) async {
  void abortRequest() {
    if (!abort.isCompleted) abort.complete();
  }

  final stopwatch = Stopwatch()..start();
  try {
    final streamed = await client
        .send(request)
        .timeout(
          responseTimeout ?? timeout,
          onTimeout: () {
            abortRequest();
            throw TimeoutException(
              'HTTP response timed out',
              responseTimeout ?? timeout,
            );
          },
        );
    final length = streamed.contentLength;
    if (length != null && length > maxResponseBytes) {
      abortRequest();
      throw HttpResponseTooLargeException(length, maxResponseBytes);
    }

    final remaining = timeout - stopwatch.elapsed;
    if (remaining <= Duration.zero) {
      abortRequest();
      throw TimeoutException('HTTP response timed out', timeout);
    }

    final builder = BytesBuilder(copy: false);
    var received = 0;
    Future<void> readBody() async {
      await for (final chunk in streamed.stream.timeout(
        idleTimeout ?? timeout,
        onTimeout: (sink) {
          sink.addError(
            TimeoutException(
              'HTTP response body read timed out',
              idleTimeout ?? timeout,
            ),
          );
          sink.close();
        },
      )) {
        received += chunk.length;
        if (received > maxResponseBytes) {
          abortRequest();
          throw HttpResponseTooLargeException(received, maxResponseBytes);
        }
        builder.add(chunk);
        onProgress?.call(received, length ?? 0);
      }
    }

    try {
      await readBody().timeout(
        remaining,
        onTimeout: () {
          abortRequest();
          throw TimeoutException('HTTP response body read timed out', timeout);
        },
      );
    } catch (_) {
      abortRequest();
      rethrow;
    }

    return http.Response.bytes(
      builder.takeBytes(),
      streamed.statusCode,
      headers: streamed.headers,
      request: request,
      isRedirect: streamed.isRedirect,
      persistentConnection: streamed.persistentConnection,
      reasonPhrase: streamed.reasonPhrase,
    );
  } catch (_) {
    abortRequest();
    rethrow;
  }
}

class HttpResponseTooLargeException implements Exception {
  const HttpResponseTooLargeException(this.actualBytes, this.maxBytes);

  final int actualBytes;
  final int maxBytes;

  @override
  String toString() =>
      'HTTP response body is $actualBytes bytes, exceeding the $maxBytes-byte limit';
}
