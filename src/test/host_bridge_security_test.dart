import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/services/host_bridge.dart';

void main() {
  test('web server access password is never synchronized to browsers', () {
    expect(HostBridge.isSecretSetting('webServerPassword'), isTrue);
    expect(HostBridge.isSyncedSetting('webServerPassword'), isFalse);
  });

  test('remote browsers cannot change the web server bind address', () {
    expect(HostBridge.hostOnlySettings, contains('webServerLocalOnly'));
    expect(HostBridge.isSyncedSetting('webServerLocalOnly'), isTrue);
  });
}
