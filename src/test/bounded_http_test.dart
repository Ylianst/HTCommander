import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:htcommander/services/bounded_http.dart';

void main() {
  group('sendBoundedRequest', () {
    late HttpServer server;
    late http.Client client;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      client = http.Client();
    });

    tearDown(() async {
      client.close();
      await server.close(force: true);
    });

    test('returns a response within the byte limit', () async {
      server.listen((request) {
        request.response
          ..headers.contentType = ContentType.json
          ..contentLength = 11
          ..write('{"ok":true}');
        unawaited(request.response.close());
      });

      final abort = Completer<void>();
      final progress = <String>[];
      final response = await sendBoundedRequest(
        client: client,
        request: http.AbortableRequest(
          'GET',
          Uri.parse('http://127.0.0.1:${server.port}/'),
          abortTrigger: abort.future,
        ),
        abort: abort,
        timeout: const Duration(seconds: 2),
        maxResponseBytes: 100,
        onProgress: (received, total) => progress.add('$received/$total'),
      );
      expect(response.statusCode, 200);
      expect(response.body, '{"ok":true}');
      expect(progress, isNotEmpty);
      expect(progress.last, '11/11');
    });

    test('works with an injected MockClient', () async {
      var requests = 0;
      final mock = MockClient((request) async {
        requests++;
        expect(request.url.path, '/metadata');
        return http.Response('{"ok":true}', 200);
      });
      addTearDown(mock.close);
      final abort = Completer<void>();
      final response = await sendBoundedRequest(
        client: mock,
        request: http.AbortableRequest(
          'GET',
          Uri.parse('https://example.test/metadata'),
          abortTrigger: abort.future,
        ),
        abort: abort,
        timeout: const Duration(seconds: 2),
        maxResponseBytes: 100,
      );
      expect(requests, 1);
      expect(response.body, '{"ok":true}');
    });

    test('rejects an oversized response from its declared length', () async {
      server.listen((request) {
        request.response
          ..contentLength = 128
          ..write('x' * 128);
        unawaited(request.response.close());
      });

      final abort = Completer<void>();
      await expectLater(
        sendBoundedRequest(
          client: client,
          request: http.AbortableRequest(
            'GET',
            Uri.parse('http://127.0.0.1:${server.port}/'),
            abortTrigger: abort.future,
          ),
          abort: abort,
          timeout: const Duration(seconds: 2),
          maxResponseBytes: 64,
        ),
        throwsA(isA<HttpResponseTooLargeException>()),
      );
      expect(abort.isCompleted, isTrue);
    });

    test('enforces the byte limit while streaming chunked bodies', () async {
      server.listen((request) {
        request.response
          ..headers.chunkedTransferEncoding = true
          ..write('x' * 128);
        unawaited(request.response.close());
      });

      final abort = Completer<void>();
      await expectLater(
        sendBoundedRequest(
          client: client,
          request: http.AbortableRequest(
            'GET',
            Uri.parse('http://127.0.0.1:${server.port}/'),
            abortTrigger: abort.future,
          ),
          abort: abort,
          timeout: const Duration(seconds: 2),
          maxResponseBytes: 64,
        ),
        throwsA(isA<HttpResponseTooLargeException>()),
      );
      expect(abort.isCompleted, isTrue);
    });

    test('times out and cancels a stalled response body', () async {
      final requestReceived = Completer<void>();
      server.listen((request) {
        request.response.write('x');
        unawaited(
          request.response.flush().then((_) {
            requestReceived.complete();
            // Keep the response open until the client cancels or the test closes it.
          }),
        );
      });

      final abort = Completer<void>();
      final stopwatch = Stopwatch()..start();
      await expectLater(
        sendBoundedRequest(
          client: client,
          request: http.AbortableRequest(
            'GET',
            Uri.parse('http://127.0.0.1:${server.port}/'),
            abortTrigger: abort.future,
          ),
          abort: abort,
          timeout: const Duration(milliseconds: 100),
          maxResponseBytes: 64,
        ),
        throwsA(isA<TimeoutException>()),
      );
      await requestReceived.future;
      expect(abort.isCompleted, isTrue);
      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 2)));
    });

    test(
      'uses a separate response timeout and cancels the pending request',
      () async {
        server.listen((request) {
          // Deliberately leave the headers unanswered.
        });

        final abort = Completer<void>();
        await expectLater(
          sendBoundedRequest(
            client: client,
            request: http.AbortableRequest(
              'GET',
              Uri.parse('http://127.0.0.1:${server.port}/'),
              abortTrigger: abort.future,
            ),
            abort: abort,
            timeout: const Duration(seconds: 2),
            responseTimeout: const Duration(milliseconds: 100),
            maxResponseBytes: 64,
          ),
          throwsA(isA<TimeoutException>()),
        );
        expect(abort.isCompleted, isTrue);
      },
    );

    test(
      'enforces a total deadline while the response keeps streaming',
      () async {
        Timer? drip;
        server.listen((request) {
          request.response.headers.chunkedTransferEncoding = true;
          drip = Timer.periodic(const Duration(milliseconds: 20), (_) {
            request.response.add(<int>[120]);
            unawaited(
              request.response.flush().catchError((Object _) {
                drip?.cancel();
              }),
            );
          });
        });
        addTearDown(() => drip?.cancel());

        final abort = Completer<void>();
        final stopwatch = Stopwatch()..start();
        await expectLater(
          sendBoundedRequest(
            client: client,
            request: http.AbortableRequest(
              'GET',
              Uri.parse('http://127.0.0.1:${server.port}/'),
              abortTrigger: abort.future,
            ),
            abort: abort,
            timeout: const Duration(milliseconds: 160),
            responseTimeout: const Duration(seconds: 1),
            idleTimeout: const Duration(milliseconds: 100),
            maxResponseBytes: 64,
          ),
          throwsA(isA<TimeoutException>()),
        );
        expect(abort.isCompleted, isTrue);
        expect(stopwatch.elapsed, lessThan(const Duration(seconds: 2)));
      },
    );
  });
}
