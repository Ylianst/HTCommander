import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/l10n/repeaterbook_messages.dart';
import 'package:htcommander/radio/repeaterbook_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('reports a missing RepeaterBook token', () async {
    final mockClient = MockClient((_) async => http.Response('{}', 200));
    final client = RepeaterBookClient(httpClient: mockClient);
    addTearDown(mockClient.close);

    await expectLater(
      client.search(RepeaterBookQuery(), '  '),
      throwsA(
        isA<RepeaterBookException>().having(
          (error) => error.failure,
          'failure',
          RepeaterBookFailure.missingToken,
        ),
      ),
    );
  });

  test('reports malformed RepeaterBook responses', () {
    expect(
      () => RepeaterBookClient.parse('not valid JSON'),
      throwsA(
        isA<RepeaterBookException>().having(
          (error) => error.failure,
          'failure',
          RepeaterBookFailure.invalidResponse,
        ),
      ),
    );
  });

  test('times out a stalled RepeaterBook request', () async {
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
          (error) => error.failure,
          'failure',
          RepeaterBookFailure.timeout,
        ),
      ),
    );
  });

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
          (error) => error.failure,
          'failure',
          RepeaterBookFailure.timeout,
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
              (error) => error.failure,
              'failure',
              RepeaterBookFailure.responseTooLarge,
            ),
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(aborted, isTrue);
      }
    },
  );

  test('localizes a rejected token but preserves the server message', () async {
    final mockClient = MockClient(
      (_) async => http.Response(
        '{"error_code":"auth_revoked","message":"Token revoked"}',
        403,
      ),
    );
    addTearDown(mockClient.close);
    final client = RepeaterBookClient(httpClient: mockClient);

    await expectLater(
      client.search(RepeaterBookQuery(), 'test-token'),
      throwsA(
        isA<RepeaterBookException>()
            .having(
              (error) => error.message,
              'diagnostic',
              contains('rejected'),
            )
            .having(
              (error) => repeaterBookErrorMessage(
                lookupAppLocalizations(const Locale('en')),
                error,
              ),
              'English',
              'RepeaterBook rejected the API token. Check Settings. (auth_revoked: Token revoked)',
            )
            .having(
              (error) => repeaterBookErrorMessage(
                lookupAppLocalizations(const Locale('zh')),
                error,
              ),
              'Chinese',
              'RepeaterBook 拒绝了 API 令牌，请检查设置。 (auth_revoked: Token revoked)',
            ),
      ),
    );
  });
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
