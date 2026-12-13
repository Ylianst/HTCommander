import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/satellite/tle_repository.dart';
import 'package:htcommander/satellite/transponder_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'TLE refresh keeps cached data when response exceeds its limit',
    () async {
      final client = MockClient(
        (request) async => http.Response('x' * (2 * 1024 * 1024 + 1), 200),
      );
      final repository = TleRepository(clientFactory: () => client);

      expect(await repository.refresh(), isFalse);
    },
  );

  test(
    'SatNOGS refresh keeps cached data when response exceeds its limit',
    () async {
      final client = MockClient(
        (request) async => http.Response('x' * (8 * 1024 * 1024 + 1), 200),
      );
      final repository = TransponderRepository(clientFactory: () => client);

      expect(await repository.refresh(), isFalse);
    },
  );
}
