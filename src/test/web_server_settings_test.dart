import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/dialogs/app_settings.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(DataBroker.reset);
  tearDown(DataBroker.reset);

  test('keeps legacy password protection until explicitly turned off', () {
    expect(AppSettings.loadFromDataBroker().webServerAuthEnabled, isFalse);
    const password = 'legacy-access-password';
    DataBroker.dispatch(deviceId: 0, name: 'webServerPassword', data: password);
    final legacy = AppSettings.loadFromDataBroker();
    expect(legacy.webServerAuthEnabled, isTrue);

    legacy.copyWith(webServerAuthEnabled: false).saveToDataBroker();
    final updated = AppSettings.loadFromDataBroker();
    expect(updated.webServerAuthEnabled, isFalse);
    expect(updated.webServerPassword, password);
  });

  test('web server local-only binding setting persists and defaults off', () {
    final defaults = AppSettings.loadFromDataBroker();
    expect(defaults.webServerLocalOnly, isFalse);

    defaults.copyWith(webServerLocalOnly: true).saveToDataBroker();
    expect(AppSettings.loadFromDataBroker().webServerLocalOnly, isTrue);

    AppSettings.loadFromDataBroker()
        .copyWith(webServerLocalOnly: false)
        .saveToDataBroker();
    expect(AppSettings.loadFromDataBroker().webServerLocalOnly, isFalse);
  });

  test('disabling server stops listener before widening its bind address', () {
    DataBroker.dispatch(deviceId: 0, name: 'webServerEnabled', data: 1);
    DataBroker.dispatch(deviceId: 0, name: 'webServerLocalOnly', data: 1);
    final changes = <(String, Object?)>[];
    final client = DataBrokerClient();
    client.subscribeMultiple(
      deviceId: 0,
      names: ['webServerEnabled', 'webServerLocalOnly'],
      callback: (_, name, data) => changes.add((name, data)),
    );

    AppSettings.loadFromDataBroker()
        .copyWith(webServerEnabled: false, webServerLocalOnly: false)
        .saveToDataBroker();

    expect(changes.take(2), [
      ('webServerEnabled', 0),
      ('webServerLocalOnly', 0),
    ]);
    client.dispose();
  });

  test('listener restarts with the new bind address when settings change', () {
    DataBroker.dispatch(deviceId: 0, name: 'webServerEnabled', data: 1);
    DataBroker.dispatch(deviceId: 0, name: 'webServerLocalOnly', data: 1);
    final changes = <(String, Object?)>[];
    final client = DataBrokerClient();
    client.subscribeMultiple(
      deviceId: 0,
      names: ['webServerEnabled', 'webServerLocalOnly'],
      callback: (_, name, data) => changes.add((name, data)),
    );

    AppSettings.loadFromDataBroker()
        .copyWith(webServerEnabled: true, webServerLocalOnly: false)
        .saveToDataBroker();

    expect(changes, [
      ('webServerEnabled', 0),
      ('webServerLocalOnly', 0),
      ('webServerEnabled', 1),
    ]);
    client.dispose();
  });
}
