/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/dialogs/software_beacon_dialog.dart';
import 'package:htcommander/handlers/software_beacon_config.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/services/data_broker.dart';

void main() {
  setUp(() {
    DataBroker.dispatch(deviceId: 0, name: 'CallSign', data: 'N0CALL');
    DataBroker.dispatch(
      deviceId: 1,
      name: 'ConnectedRadios',
      data: [
        {'DeviceId': 149, 'FriendlyName': 'Test radio'},
      ],
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'AprsRoutes',
      data: 'Local|APN000,WIDE1-1,WIDE2-1|None|APN000|ISS|ARISS,WIDE2-1',
    );
    DataBroker.dispatch(
      deviceId: 0,
      name: 'SoftwareBeaconConfig',
      data: jsonEncode(
        const SoftwareBeaconConfig(manual: true, radioDeviceId: 149).toJson(),
      ),
    );
  });

  Future<void> openDialog(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showSoftwareBeaconDialog(context),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  SoftwareBeaconConfig savedConfig() => SoftwareBeaconConfig.fromJson(
    jsonDecode(DataBroker.getValue<String>(0, 'SoftwareBeaconConfig', '')!)
        as Map<String, dynamic>,
  );

  for (final hasNone in [true, false]) {
    testWidgets(
      'uses ${hasNone ? 'the configured' : 'a fallback'} None route for the old APRS default',
      (tester) async {
        final nonePath = hasNone ? 'APTEST' : 'APN000';
        DataBroker.dispatch(
          deviceId: 0,
          name: 'AprsRoutes',
          data: hasNone
              ? 'Local|APN000,WIDE1-1|None|APTEST'
              : 'Local|APN000,WIDE1-1',
        );
        await openDialog(tester);
        final dropdown = find.byType(DropdownButtonFormField<String>);
        expect(
          tester.widget<DropdownButtonFormField<String>>(dropdown).initialValue,
          nonePath,
        );
        await tester.tap(dropdown);
        await tester.pumpAndSettle();
        final items = tester
            .widget<DropdownButton<String>>(find.byType(DropdownButton<String>))
            .items!;
        expect(items.where((item) => item.value == nonePath), hasLength(1));
        expect(items.where((item) => item.value == 'APRS'), isEmpty);
        expect(find.text('None ($nonePath)').last, findsOneWidget);
        await tester.tap(find.text('None ($nonePath)').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(savedConfig().route, nonePath);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets('saves an explicit route and restores it when reopened', (
    tester,
  ) async {
    await openDialog(tester);
    final dropdown = find.byType(DropdownButtonFormField<String>);
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Local (APN000,WIDE1-1,WIDE2-1)').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(savedConfig().route, 'APN000,WIDE1-1,WIDE2-1');

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<DropdownButtonFormField<String>>(dropdown).initialValue,
      'APN000,WIDE1-1,WIDE2-1',
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('keeps a saved path after its named route is removed', (
    tester,
  ) async {
    DataBroker.dispatch(
      deviceId: 0,
      name: 'SoftwareBeaconConfig',
      data: jsonEncode(
        const SoftwareBeaconConfig(
          manual: true,
          radioDeviceId: 149,
          route: 'APN000,RELAY-1',
        ).toJson(),
      ),
    );
    await openDialog(tester);
    expect(find.text('APN000,RELAY-1'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(savedConfig().route, 'APN000,RELAY-1');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final connected in [true, false]) {
    testWidgets(
      'can select all configured routes with ${connected ? 'Internet only' : 'no connected radio'}',
      (tester) async {
        DataBroker.dispatch(
          deviceId: 0,
          name: 'SoftwareBeaconConfig',
          data: jsonEncode(
            SoftwareBeaconConfig(
              manual: true,
              radioDeviceId: connected ? -1 : 149,
            ).toJson(),
          ),
        );
        if (!connected) {
          DataBroker.dispatch(
            deviceId: 1,
            name: 'ConnectedRadios',
            data: <Object?>[],
            allowEmpty: true,
          );
        }
        await openDialog(tester);
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();
        expect(find.text('Local (APN000,WIDE1-1,WIDE2-1)'), findsOneWidget);
        expect(find.text('None (APN000)').last, findsOneWidget);
        expect(find.text('ISS (ARISS,WIDE2-1)'), findsOneWidget);
        await tester.tap(find.text('ISS (ARISS,WIDE2-1)'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(savedConfig().route, 'ARISS,WIDE2-1');
        expect(savedConfig().radioDeviceId, -1);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets('refreshes configured routes while the dialog is open', (
    tester,
  ) async {
    DataBroker.dispatch(deviceId: 0, name: 'AprsRoutes', data: '');
    await openDialog(tester);
    DataBroker.dispatch(
      deviceId: 0,
      name: 'AprsRoutes',
      data: 'Local|APN000,WIDE1-1,WIDE2-1|None|APN000|ISS|ARISS,WIDE2-1',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text('Local (APN000,WIDE1-1,WIDE2-1)'), findsOneWidget);
    expect(find.text('None (APN000)').last, findsOneWidget);
    expect(find.text('ISS (ARISS,WIDE2-1)'), findsOneWidget);
    await tester.tap(find.text('Local (APN000,WIDE1-1,WIDE2-1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(savedConfig().route, 'APN000,WIDE1-1,WIDE2-1');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
