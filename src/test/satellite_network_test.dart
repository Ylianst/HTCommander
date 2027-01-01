import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/satellite/tle_repository.dart';
import 'package:htcommander/satellite/transponder_repository.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'background satellite TLS failures identify the catalog in Debug',
    () async {
      final errors = <String>[];
      final broker = DataBrokerClient()
        ..subscribe(
          deviceId: 1,
          name: 'LogError',
          callback: (_, _, data) => errors.add(data! as String),
        );
      addTearDown(broker.dispose);
      http.Client failingClient() => MockClient((_) async {
        throw const HandshakeException('CERTIFICATE_VERIFY_FAILED');
      });

      expect(
        await TleRepository(clientFactory: failingClient).refresh(),
        isFalse,
      );
      expect(
        await TransponderRepository(clientFactory: failingClient).refresh(),
        isFalse,
      );
      expect(errors, [
        allOf(contains('CelesTrak'), contains('CERTIFICATE_VERIFY_FAILED')),
        allOf(contains('SatNOGS'), contains('CERTIFICATE_VERIFY_FAILED')),
      ]);
    },
  );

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
