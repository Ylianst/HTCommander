import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/radio/repeaterbook_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('reports missing RepeaterBook token in Chinese', () async {
    final mockClient = MockClient((_) async => http.Response('{}', 200));
    final client = RepeaterBookClient(httpClient: mockClient);
    addTearDown(mockClient.close);

    await expectLater(
      client.search(RepeaterBookQuery(), '  '),
      throwsA(
        isA<RepeaterBookException>().having(
          (error) => error.message,
          'message',
          contains('缺少 RepeaterBook API 令牌'),
        ),
      ),
    );
  });

  test('reports malformed RepeaterBook responses in Chinese', () {
    expect(
      () => RepeaterBookClient.parse('not valid JSON'),
      throwsA(
        isA<RepeaterBookException>().having(
          (error) => error.message,
          'message',
          startsWith('无法解析 RepeaterBook 响应：'),
        ),
      ),
    );
  });

  test(
    'times out a stalled RepeaterBook request and reports Chinese guidance',
    () async {
      final never = Completer<void>();
      final http = MockClient((_) async {
        await never.future;
        throw StateError('unreachable');
      });
      final client = RepeaterBookClient(
        httpClient: http,
        requestTimeout: const Duration(milliseconds: 50),
      );
      addTearDown(http.close);

      await expectLater(
        client.search(RepeaterBookQuery(), 'test-token'),
        throwsA(
          isA<RepeaterBookException>().having(
            (error) => error.message,
            'message',
            contains('请求超时'),
          ),
        ),
      );
    },
  );

  test('aborts a RepeaterBook response whose body stops streaming', () async {
    final http = _StalledBodyClient();
    final client = RepeaterBookClient(
      httpClient: http,
      requestTimeout: const Duration(milliseconds: 50),
    );
    addTearDown(http.close);

    await expectLater(
      client.search(RepeaterBookQuery(), 'test-token'),
      throwsA(
        isA<RepeaterBookException>().having(
          (error) => error.message,
          'message',
          contains('超时'),
        ),
      ),
    );
  });

  test(
    'bounds RepeaterBook response bodies and cancels oversized downloads',
    () async {
      for (final streamedResponse in [
        http.StreamedResponse(const Stream.empty(), 200, contentLength: 9),
        http.StreamedResponse(Stream.value(List.filled(9, 1)), 200),
      ]) {
        var aborted = false;
        final mockClient = MockClient.streaming((request, _) async {
          final abortTrigger = (request as http.AbortableRequest).abortTrigger!;
          unawaited(abortTrigger.then((_) => aborted = true));
          return streamedResponse;
        });
        final client = RepeaterBookClient(
          httpClient: mockClient,
          maxResponseBytes: 8,
        );
        addTearDown(mockClient.close);

        await expectLater(
          client.search(RepeaterBookQuery(), 'test-token'),
          throwsA(
            isA<RepeaterBookException>().having(
              (error) => error.message,
              'message',
              contains('响应过大'),
            ),
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(aborted, isTrue);
      }
    },
  );
}

class _StalledBodyClient extends http.BaseClient {
  final StreamController<List<int>> _body = StreamController<List<int>>();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      http.StreamedResponse(_body.stream, 200);

  @override
  void close() {
    _body.close();
  }
}
