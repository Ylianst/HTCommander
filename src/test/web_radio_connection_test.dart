@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_blue_plus_web/flutter_blue_plus_web.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:htcommander/services/bluetooth_service.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:web/web.dart' as web;

const _radioService = '00001100-d102-11e1-9b23-00025b00a5a5';

@JS('Object.defineProperty')
external void _defineProperty(JSObject target, JSString key, JSObject property);

@JS('Promise.reject')
external JSPromise<JSArray<JSObject>> _rejectDiscovery(web.DOMException error);

class _BluetoothBrowser {
  final List<String> operations = [];

  void install({int lostConnections = 0, bool hasRadioService = true}) {
    final service = JSObject()
      ..setProperty('uuid'.toJS, _radioService.toJS)
      ..setProperty(
        'getCharacteristics'.toJS,
        (() => Future.value(
          [
            _characteristic('00001101', write: true),
            _characteristic('00001102', indicate: true),
          ].toJS,
        ).toJS).toJS,
      );
    final gatt = JSObject();
    gatt
      ..setProperty(
        'connect'.toJS,
        (() {
          operations.add('connect');
          return Future.value(gatt).toJS;
        }).toJS,
      )
      ..setProperty(
        'disconnect'.toJS,
        (() {
          operations.add('disconnect');
        }).toJS,
      )
      ..setProperty(
        'getPrimaryServices'.toJS,
        (() {
          operations.add('discover');
          if (lostConnections-- > 0) {
            return _rejectDiscovery(
              web.DOMException(
                'GATT Server is disconnected. Cannot retrieve services.',
                'NetworkError',
              ),
            );
          }
          return Future.value(
            <JSObject>[if (hasRadioService) service].toJS,
          ).toJS;
        }).toJS,
      );
    final device = JSObject()
      ..setProperty('id'.toJS, 'test-web-radio'.toJS)
      ..setProperty('name'.toJS, 'UV-PRO'.toJS)
      ..setProperty('gatt'.toJS, gatt);
    final bluetooth = JSObject()
      ..setProperty(
        'requestDevice'.toJS,
        ((JSObject options) {
          operations.add('pick');
          expect(
            options.getProperty<JSBoolean>('acceptAllDevices'.toJS).toDart,
            isTrue,
          );
          final services = options.getProperty<JSArray<JSString>>(
            'optionalServices'.toJS,
          );
          expect(
            services.toDart.map((value) => value.toDart),
            contains(_radioService),
          );
          return Future.value(device).toJS;
        }).toJS,
      );
    final navigator = web.window.navigator;
    _defineProperty(
      navigator,
      'bluetooth'.toJS,
      JSObject()
        ..setProperty('value'.toJS, bluetooth)
        ..setProperty('configurable'.toJS, true.toJS),
    );
    addTearDown(() => navigator.delete('bluetooth'.toJS));
  }

  JSObject _characteristic(
    String id, {
    bool write = false,
    bool indicate = false,
  }) {
    final properties = JSObject();
    for (final entry in {
      'broadcast': false,
      'read': false,
      'writeWithoutResponse': false,
      'write': write,
      'notify': false,
      'indicate': indicate,
      'authenticatedSignedWrites': false,
    }.entries) {
      properties.setProperty(entry.key.toJS, entry.value.toJS);
    }

    final characteristic = JSObject()
      ..setProperty('uuid'.toJS, '$id-d102-11e1-9b23-00025b00a5a5'.toJS)
      ..setProperty('properties'.toJS, properties)
      ..setProperty(
        'getDescriptors'.toJS,
        (() => Future.value(<JSObject>[].toJS).toJS).toJS,
      )
      ..setProperty(
        'addEventListener'.toJS,
        ((JSString _, JSFunction _) {}).toJS,
      );
    characteristic.setProperty(
      'startNotifications'.toJS,
      (() {
        operations.add('subscribe');
        return Future.value(characteristic).toJS;
      }).toJS,
    );
    return characteristic;
  }
}

void main() {
  FlutterBluePlusWeb.registerWith(webPluginRegistrar);
  final bluetooth = BluetoothService();

  setUp(() {
    addTearDown(() => bluetooth.disconnectRadioByMac('test-web-radio'));
  });

  for (final lostConnections in [0, 1]) {
    test(
      'picker connects the radio with $lostConnections discovery drops',
      () async {
        final browser = _BluetoothBrowser()
          ..install(lostConnections: lostConnections);
        final selected = await bluetooth.pickAndConnectWebRadio(
          friendlyNameFor: (_) => 'My radio',
        );

        expect(selected.name, 'UV-PRO');
        expect(browser.operations, [
          'pick',
          'connect',
          'discover',
          if (lostConnections == 1) ...['disconnect', 'connect', 'discover'],
          'subscribe',
        ]);
        expect(
          DataBroker.getValue<List<dynamic>>(1, 'ConnectedRadios'),
          contains(containsPair('FriendlyName', 'My radio')),
        );
      },
    );
  }

  test('non-radio is disconnected without subscribing or retrying', () async {
    final browser = _BluetoothBrowser()..install(hasRadioService: false);
    await expectLater(
      bluetooth.pickAndConnectWebRadio(
        friendlyNameFor: (device) => device.name,
      ),
      throwsA(isA<UnsupportedBluetoothRadioException>()),
    );
    expect(browser.operations, ['pick', 'connect', 'discover', 'disconnect']);
    expect(DataBroker.getValue<List<dynamic>>(1, 'ConnectedRadios'), isEmpty);
  });

  test(
    'a second GATT discovery drop is reported without a third attempt',
    () async {
      final browser = _BluetoothBrowser()..install(lostConnections: 2);
      await expectLater(
        bluetooth.pickAndConnectWebRadio(
          friendlyNameFor: (device) => device.name,
        ),
        throwsA(
          predicate(
            (error) => error.toString().contains('GATT Server is disconnected'),
          ),
        ),
      );
      expect(browser.operations, [
        'pick',
        'connect',
        'discover',
        'disconnect',
        'connect',
        'discover',
        'disconnect',
      ]);
      expect(DataBroker.getValue<List<dynamic>>(1, 'ConnectedRadios'), isEmpty);
    },
  );
}
