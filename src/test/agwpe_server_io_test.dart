import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/services/agwpe/agwpe_server.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('binds the unauthenticated AGWPE server to loopback only', () async {
    final server = AgwpeServer(0);
    try {
      expect(await server.start(), isTrue);
      expect(server.boundAddress, '127.0.0.1');
      expect(server.boundPort, greaterThan(0));
    } finally {
      server.dispose();
    }
  });
}
