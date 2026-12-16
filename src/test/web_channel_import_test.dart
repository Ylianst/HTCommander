import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:htcommander/utils/web_channel_import/web_channel_import.dart';

void main() {
  group('WebChannelImport network bounds', () {
    test('sends the browser user agent and reports an unparseable page', () async {
      var userAgent = '';
      final client = MockClient((request) async {
        userAgent = request.headers['user-agent'] ?? '';
        return http.Response('<html>no radio channel data</html>', 200);
      });

      final result = await WebChannelImport.fetchFromUrl(
        'https://example.org/repeaters/details.php?id=1',
        client: client,
      );

      expect(userAgent, contains('HTCommander'));
      expect(result.status, WebChannelImportStatus.parseFailed);
      client.close();
    });

    test('rejects an oversized page body', () async {
      final client = MockClient(
        (_) async => http.Response('x' * (2 * 1024 * 1024 + 1), 200),
      );

      final result = await WebChannelImport.fetchFromUrl(
        'https://example.org/repeaters/details.php?id=1',
        client: client,
      );

      expect(result.status, WebChannelImportStatus.fetchFailed);
      client.close();
    });
  });
}
