import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:htcommander/aprsis/aprsfi_client.dart';

void main() {
  group('AprsFiClient', () {
    test('validates required fields', () async {
      final missingKey = await AprsFiClient.fetchMessages(
        apiKey: '',
        dstCallsign: 'K7VZT',
      );
      expect(missingKey.ok, isFalse);
      expect(missingKey.error, 'Missing APRS.fi API key');

      final missingDestination = await AprsFiClient.fetchMessages(
        apiKey: 'secret-token',
        dstCallsign: '',
      );
      expect(missingDestination.ok, isFalse);
      expect(missingDestination.error, 'Missing destination callsign');
    });

    test('uses the bounded request and parses a successful response', () async {
      final client = MockClient((request) async {
        expect(request.url.queryParameters['apikey'], 'secret-token');
        return http.Response(
          '{"result":"ok","entries":[{"messageid":"1",'
          '"time":"1790000000","srccall":"N0CALL",'
          '"dst":"K7VZT","message":"hello"}]}',
          200,
        );
      });
      addTearDown(client.close);

      final result = await AprsFiClient.fetchMessages(
        apiKey: 'secret-token',
        dstCallsign: 'K7VZT',
        client: client,
      );
      expect(result.ok, isTrue);
      expect(result.messages.single.message, 'hello');
    });

    test('reports malformed responses', () async {
      final client = MockClient((_) async => http.Response('not JSON', 200));
      addTearDown(client.close);

      final result = await AprsFiClient.fetchMessages(
        apiKey: 'secret-token',
        dstCallsign: 'K7VZT',
        client: client,
      );

      expect(result.ok, isFalse);
      expect(result.error, 'Invalid response');
    });

    test('rejects oversized responses without exposing the API key', () async {
      final client = MockClient(
        (_) async => http.Response('x' * (1024 * 1024 + 1), 200),
      );
      addTearDown(client.close);

      final result = await AprsFiClient.fetchMessages(
        apiKey: 'secret-token',
        dstCallsign: 'K7VZT',
        client: client,
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('exceeded 1 MiB'));
      expect(result.error, isNot(contains('secret-token')));
    });

    test(
      'sanitizes transport exceptions that include the request URL',
      () async {
        final client = MockClient((request) async {
          throw http.ClientException('connection failed', request.url);
        });
        addTearDown(client.close);

        final result = await AprsFiClient.fetchMessages(
          apiKey: 'secret-token',
          dstCallsign: 'K7VZT',
          client: client,
        );
        expect(result.ok, isFalse);
        expect(result.error, contains('APRS.fi request failed'));
        expect(result.error, isNot(contains('secret-token')));
      },
    );
  });
}
