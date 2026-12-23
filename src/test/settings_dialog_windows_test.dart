/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/dialogs/settings_dialog.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/recording_storage.dart';

/// Regression coverage for issue #59: opening the settings dialog on desktop
/// (Windows) must build and lay out every tab without throwing or overflowing.
void main() {
  testWidgets('audio storage cap confirms deletion and persists on save', (
    tester,
  ) async {
    DataBroker.reset();
    addTearDown(DataBroker.reset);
    final support = Directory.systemTemp.createTempSync('recording_limit_ui_');
    addTearDown(() => support.deleteSync(recursive: true));
    final recordings = Directory(
      '${support.path}${Platform.pathSeparator}recordings',
    )..createSync();
    final file = File(
      '${recordings.path}${Platform.pathSeparator}'
      'Recording_2026-12-07_11-00-00_Test.wav',
    ).openSync(mode: FileMode.write);
    file.truncateSync(51 * RecordingStorage.bytesPerMiB);
    file.closeSync();
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => support.path);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    tester.view.physicalSize = const Size(1000, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const SettingsDialog(initialTabName: 'Limits'),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    final usage = find.text('Disk space used: 51.0 MiB');
    final warning = find.text('The oldest recordings will be deleted');
    final confirmation = find.widgetWithText(
      AlertDialog,
      'Delete History Items?',
    );
    final save = find.widgetWithText(ElevatedButton, 'OK');

    Future<void> tapAndWait(Finder button, Finder result) async {
      await tester.runAsync(() async {
        await tester.tap(button);
        final clock = Stopwatch()..start();
        while (result.evaluate().isEmpty &&
            clock.elapsed < const Duration(seconds: 5)) {
          await tester.pump(const Duration(milliseconds: 16));
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pumpAndSettle();
      expect(result, findsOneWidget);
    }

    await tapAndWait(find.text('Open'), usage);
    final row = find
        .ancestor(
          of: find.text('Audio recordings'),
          matching: find.byType(Column),
        )
        .first;
    final slider = find.descendant(of: row, matching: find.byType(Slider));
    expect(tester.widget<Slider>(slider).label, 'Unlimited');
    tester.widget<Slider>(slider).onChanged!(1);
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).label, '50 MiB');
    expect(warning, findsOneWidget);
    await tapAndWait(save, confirmation);
    await tapAndWait(
      find.descendant(
        of: confirmation,
        matching: find.widgetWithText(TextButton, 'Cancel'),
      ),
      save.hitTestable(),
    );
    expect(RecordingStorage.limitMiB, 0);

    await tapAndWait(save, confirmation);
    await tapAndWait(
      find.descendant(
        of: confirmation,
        matching: find.widgetWithText(TextButton, 'OK'),
      ),
      find.text('Open').hitTestable(),
    );
    expect(RecordingStorage.limitMiB, 50);
    await tapAndWait(find.text('Open'), usage);
    expect(tester.widget<Slider>(slider).label, '50 MiB');
  });

  testWidgets('advanced speech settings validate and reload after saving', (
    tester,
  ) async {
    DataBroker.reset();
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      DataBroker.reset();
    });
    tester.view.physicalSize = const Size(1000, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const SettingsDialog(initialTabName: 'Comms'),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    final toggle = find.widgetWithText(
      SwitchListTile,
      'Suggest known callsigns in final transcripts',
    );
    final rules = find.widgetWithText(TextField, 'Transcript replacements');
    final alerts = find.widgetWithText(SwitchListTile, 'Speech alerts');
    final alertTerms = find.widgetWithText(
      TextField,
      'Watched callsigns and keywords',
    );
    final advanced = find.widgetWithText(TextButton, 'Advanced');
    final close = find.widgetWithText(TextButton, 'Close');
    final save = find.text('OK');
    Future<void> renderDialog() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    await tester.tap(find.text('Open'));
    await renderDialog();
    expect(toggle, findsNothing);
    expect(rules, findsNothing);
    expect(alerts, findsNothing);
    expect(alertTerms, findsNothing);
    await tester.ensureVisible(advanced);
    await tester.tap(advanced);
    await renderDialog();
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    expect(tester.widget<SwitchListTile>(alerts).value, isFalse);
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.ensureVisible(rules);
    await tester.enterText(rules, 'missing replacement');
    await tester.tap(close);
    await renderDialog();
    expect(find.textContaining('Use a different nonempty phrase'), findsOneWidget);
    expect(DataBroker.hasValue(0, 'SpeechFuzzyCallsigns'), isFalse);
    await tester.enterText(rules, 'cue ess ell => QSL');
    await tester.ensureVisible(alertTerms);
    await tester.enterText(
      alertTerms,
      List.generate(65, (index) => 'term$index').join('\n'),
    );
    await tester.tap(close);
    await renderDialog();
    expect(find.textContaining('Use at most 64 terms'), findsOneWidget);
    expect(DataBroker.hasValue(0, 'SpeechAlertTerms'), isFalse);
    await tester.enterText(alertTerms, 'K6ABC\nnet control');
    await tester.ensureVisible(alerts);
    await tester.tap(alerts);
    await tester.tap(close);
    await renderDialog();
    expect(toggle, findsNothing);
    expect(DataBroker.hasValue(0, 'SpeechFuzzyCallsigns'), isFalse);
    expect(DataBroker.hasValue(0, 'SpeechAlertTerms'), isFalse);
    await tester.tap(save);
    await renderDialog();
    expect(find.byType(SettingsDialog), findsNothing);
    expect(DataBroker.getValue<bool>(0, 'SpeechAlertsEnabled', false), isTrue);
    expect(
      DataBroker.getValue<String>(0, 'SpeechAlertTerms', ''),
      'K6ABC\nnet control',
    );
    await tester.tap(find.text('Open'));
    await renderDialog();
    await tester.ensureVisible(advanced);
    await tester.tap(advanced);
    await renderDialog();
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    expect(tester.widget<SwitchListTile>(alerts).value, isTrue);
    expect(
      tester.widget<TextField>(rules).controller!.text,
      'cue ess ell => QSL',
    );
    expect(
      tester.widget<TextField>(alertTerms).controller!.text,
      'K6ABC\nnet control',
    );
  });

  testWidgets('APRS-IS bulletin subscription saves and reopens', (tester) async {
    DataBroker.reset();
    addTearDown(DataBroker.reset);
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    DataBroker.dispatch(deviceId: 0, name: 'CallSign', data: 'N0CALL');
    Future<void> open() async {
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(builder: (context) => Scaffold(body: TextButton(
          onPressed: () => showDialog<void>(context: context,
            builder: (_) => const SettingsDialog(initialTabName: 'APRS')),
          child: const Text('Open'),
        ))),
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    await open();
    final label = find.text('Receive bulletins and announcements');
    final row = find.ancestor(of: label, matching: find.byType(Row)).first;
    final toggle = find.descendant(of: row, matching: find.byType(Checkbox));
    final igateLabel = find.text('Gate internet messages to RF (IGate)');
    final igateRow = find.ancestor(of: igateLabel, matching: find.byType(Row)).first;
    final igateToggle = find.descendant(of: igateRow, matching: find.byType(Checkbox));
    await tester.ensureVisible(label);
    expect(tester.widget<Checkbox>(toggle).value, isFalse);
    expect(tester.getTopLeft(toggle).dx, tester.getTopLeft(igateToggle).dx);
    expect(tester.getTopLeft(label).dx, tester.getTopLeft(igateLabel).dx);
    TextStyle effectiveStyle(Finder finder) =>
        DefaultTextStyle.of(tester.element(finder)).style.merge(tester.widget<Text>(finder).style);
    expect(effectiveStyle(label), effectiveStyle(igateLabel));
    await tester.tap(toggle);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(DataBroker.getValue<int>(0, 'AprsIsBulletins', 0), 1);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(label);
    expect(tester.widget<Checkbox>(toggle).value, isTrue);
    await tester.tap(label);
    await tester.pump();
    expect(tester.widget<Checkbox>(toggle).value, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('local mail servers default off and save validated ports', (
    tester,
  ) async {
    DataBroker.reset();
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    tester.view.physicalSize = const Size(1400, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    DataBroker.dispatch(deviceId: 0, name: 'CallSign', data: 'N0CALL');
    try {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) =>
                      const SettingsDialog(initialTabName: 'Servers'),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final smtpPort = find.widgetWithText(TextField, '8025');
      final popPort = find.widgetWithText(TextField, '8110');
      expect(tester.widget<TextField>(smtpPort).enabled, isFalse);
      expect(tester.widget<TextField>(popPort).enabled, isFalse);
      await tester.ensureVisible(find.text('Enable local SMTP server'));
      await tester.tap(find.text('Enable local SMTP server'));
      await tester.pumpAndSettle();
      final password = find.widgetWithText(TextField, 'Mail bridge password');
      await tester.ensureVisible(password);
      expect(
        tester.widget<TextField>(password).controller!.text.length,
        greaterThanOrEqualTo(12),
      );
      await tester.ensureVisible(smtpPort);
      await tester.enterText(smtpPort, '0');
      await tester.ensureVisible(find.text('OK'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsDialog), findsOneWidget);
      expect(find.textContaining('ports between 1 and 65535'), findsOneWidget);
      expect(DataBroker.hasValue(0, 'smtpServerEnabled'), isFalse);
      final invalidPort = find.widgetWithText(TextField, '0');
      await tester.ensureVisible(invalidPort);
      await tester.enterText(invalidPort, '18025');
      await tester.ensureVisible(find.text('Enable local POP3 server'));
      await tester.tap(find.text('Enable local POP3 server'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(popPort);
      await tester.enterText(popPort, '18110');
      await tester.ensureVisible(find.text('OK'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsDialog), findsNothing);
      expect(DataBroker.getValue<int>(0, 'smtpServerEnabled', 0), 1);
      expect(DataBroker.getValue<int>(0, 'pop3ServerEnabled', 0), 1);
      expect(DataBroker.getValue<int>(0, 'smtpServerPort', 0), 18025);
      expect(DataBroker.getValue<int>(0, 'pop3ServerPort', 0), 18110);
      expect(tester.takeException(), isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
      DataBroker.reset();
    }
  });

  testWidgets('web server options save with or without authentication', (
    tester,
  ) async {
    DataBroker.reset();
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    tester.view.physicalSize = const Size(1400, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    try {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) =>
                      const SettingsDialog(initialTabName: 'Servers'),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      Future<void> open() async {
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
      }

      await open();
      const label = 'Listen on this PC only';
      final localOnlyLabel = find.text(label);
      final localOnlyRow = find.ancestor(
        of: localOnlyLabel,
        matching: find.byType(Row),
      ).first;
      final localOnlyCheckbox = find.descendant(
        of: localOnlyRow,
        matching: find.byType(Checkbox),
      );
      expect(tester.widget<Checkbox>(localOnlyCheckbox).value, isFalse);
      expect(tester.widget<Checkbox>(localOnlyCheckbox).onChanged, isNull);
      await tester.ensureVisible(find.text('Enable Web Server'));
      await tester.tap(find.text('Enable Web Server'));
      await tester.pumpAndSettle();
      expect(tester.widget<Checkbox>(localOnlyCheckbox).onChanged, isNotNull);
      final auth = find.text('Require authentication');
      final password = find.widgetWithText(TextField, 'Web access password');
      expect(password, findsNothing);
      await tester.ensureVisible(localOnlyLabel);
      await tester.tap(localOnlyLabel);
      await tester.ensureVisible(find.text('OK'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(DataBroker.getValue<int>(0, 'webServerLocalOnly', 0), 1);
      expect(DataBroker.getValue<int>(0, 'webServerEnabled', 0), 1);

      await open();
      await tester.ensureVisible(localOnlyLabel);
      expect(tester.widget<Checkbox>(localOnlyCheckbox).value, isTrue);
      expect(password, findsNothing);
      await tester.ensureVisible(auth);
      await tester.tap(auth);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Set a password of at least 12 characters to enable authentication.',
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(password);
      await tester.enterText(password, 'test-access-password-12');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsDialog), findsNothing);
      expect(DataBroker.getValue<int>(0, 'webServerAuthEnabled'), 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    } finally {
      debugDefaultTargetPlatformOverride = null;
      DataBroker.reset();
    }
  });

  testWidgets('Home Assistant packet options are opt-in and persist', (
    tester,
  ) async {
    DataBroker.reset();
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    tester.view.physicalSize = const Size(1400, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    try {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) =>
                      const SettingsDialog(initialTabName: 'Servers'),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      Future<void> open() async {
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
      }

      Finder checkboxFor(String label) {
        final row = find
            .ancestor(of: find.text(label), matching: find.byType(Row))
            .first;
        return find.descendant(of: row, matching: find.byType(Checkbox));
      }

      const packetsLabel =
          'Publish all packet data, including callsigns and locations';
      const trackersLabel = 'Create map trackers for BSS station locations';
      await open();
      final packetsCheckbox = checkboxFor(packetsLabel);
      final trackersCheckbox = checkboxFor(trackersLabel);
      expect(tester.widget<Checkbox>(packetsCheckbox).value, isFalse);
      expect(tester.widget<Checkbox>(trackersCheckbox).value, isFalse);

      await tester.ensureVisible(find.text(packetsLabel));
      await tester.tap(find.text(packetsLabel));
      await tester.ensureVisible(find.text(trackersLabel));
      await tester.tap(find.text(trackersLabel));
      await tester.ensureVisible(find.text('OK'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(DataBroker.getValue<int>(0, 'homeAssistantPublishPackets'), 1);
      expect(DataBroker.getValue<int>(0, 'homeAssistantPublishTrackers'), 1);

      await open();
      expect(tester.widget<Checkbox>(packetsCheckbox).value, isTrue);
      expect(tester.widget<Checkbox>(trackersCheckbox).value, isTrue);
      expect(tester.takeException(), isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
      DataBroker.reset();
    }
  });

  for (final platform in [TargetPlatform.windows, TargetPlatform.android]) {
    testWidgets('named settings links select Application on $platform', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      tester.view.physicalSize = const Size(1400, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      try {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(
              body: SettingsDialog(initialTabName: 'Application'),
            ),
          ),
        );
        await tester.pump();
        final tabBar = tester.widget<TabBar>(find.byType(TabBar));
        expect(
          (tabBar.tabs[tabBar.controller!.index] as Tab).text,
          'Application',
        );
        expect(tester.takeException(), isNull);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }

  testWidgets('settings dialog builds every tab on Windows without overflow', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    tester.view.physicalSize = const Size(1400, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // A valid 1x1 transparent PNG, base64-encoded, as a stored avatar image.
    const png =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+M8AAAMBAQDJ/pLvAAAAAElFTkSuQmCC';

    void set(String name, Object? data) =>
        DataBroker.dispatch(deviceId: 0, name: name, data: data, store: true);

    set('CallSign', 'KK7ABC');
    set('StationId', 7);
    set('AvatarImage', png);
    set('AprsIsEnabled', 1);
    set('AprsIsServer', 'my.custom.server.example.com');
    set('AprsIsPort', 12345);
    set('AprsIsPasscode', '12345');
    set('GpsSerialPort', 'COM5');
    set('EchoLinkProxyEnabled', 1);
    set('EchoLinkProxyAuto', 0);
    set('ManualLocationEnabled', 1);
    set('ManualLatitude', 47.6062);
    set('ManualLongitude', -122.3321);

    try {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: SettingsDialog()),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'initial build');

      final callsign = find.byWidgetPredicate(
        (widget) => widget is TextField && widget.controller?.text == 'KK7ABC',
      );
      await tester.enterText(callsign, 'KK7VZT7');
      await tester.pump();
      expect(find.text('KK7VZT-7'), findsOneWidget);
      final stationId = find.byWidgetPredicate(
        (widget) =>
            widget is DropdownButtonFormField<int> &&
            widget.key == const ValueKey(7),
      );
      expect(stationId, findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'KK7VZT-7'),
        'KK7VZT15',
      );
      await tester.pump();
      expect(find.text('KK7VZT-15'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is DropdownButtonFormField<int> &&
              widget.key == const ValueKey(15),
        ),
        findsOneWidget,
      );

      final tabs = find.byType(Tab);
      final count = tabs.evaluate().length;
      for (var i = 0; i < count; i++) {
        await tester.tap(tabs.at(i), warnIfMissed: false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: 'tab index $i');
      }
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
