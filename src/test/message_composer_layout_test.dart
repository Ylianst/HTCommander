import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/allstar/allstar_client.dart';
import 'package:htcommander/echolink/echolink_client.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/widgets/aprs_tab.dart';
import 'package:htcommander/widgets/chat_widget.dart';
import 'package:htcommander/widgets/comms_tab.dart';
import 'package:htcommander/widgets/meshcore_tab.dart';
import 'package:htcommander/widgets/tab_visibility.dart';
import 'package:htcommander/widgets/terminal_tab.dart';

void main() {
  setUp(DataBroker.reset);
  tearDown(DataBroker.reset);

  for (final (deviceId, availableKey) in [
    (echoLinkDeviceId, 'EchoLinkAvailable'),
    (allStarDeviceId, 'AllStarAvailable'),
  ]) {
    testWidgets('Comms Speak targets $availableKey on iOS', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      configureComposer('Comms');
      DataBroker.dispatch(deviceId: 1, name: availableKey, data: true);
      DataBroker.dispatch(
        deviceId: 1,
        name: 'SelectedRadioDeviceId',
        data: deviceId,
      );
      final bus = DataBrokerClient();
      addTearDown(bus.dispose);
      final spoken = <(int, Object?)>[];
      bus.subscribe(
        deviceId: -1,
        name: 'Speak',
        callback: (id, _, text) => spoken.add((id, text)),
      );
      final app = MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: CommsTab()),
        theme: ThemeData(
          popupMenuTheme: const PopupMenuThemeData(
            labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 10)),
          ),
        ),
      );
      final menu = find.image(const AssetImage('assets/images/MenuIcon.png'));
      final input = find.byType(TextField).last;
      final speak = find.widgetWithText(ElevatedButton, 'Speak');
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Speak'));
      await tester.pumpAndSettle();
      expect(tester.widget<ElevatedButton>(speak).onPressed, isNull);
      await tester.tap(speak);
      await tester.pumpAndSettle();
      expect(
        find.text('No radio is connected for voice transmission.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      DataBroker.dispatch(deviceId: deviceId, name: 'State', data: 'Connected');
      await tester.pumpAndSettle();
      await tester.enterText(input, 'Testing one two');
      await tester.tap(speak);
      await tester.pumpAndSettle();
      expect(spoken, [(deviceId, 'Testing one two')]);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      expect(tester.widget<ElevatedButton>(speak).onPressed, isNotNull);

      DataBroker.dispatch(
        deviceId: 1,
        name: 'SelectedRadioDeviceId',
        data: 100,
      );
      await tester.pumpAndSettle();
      expect(speak, findsNothing);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      expect(find.text('Speak'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final (name, tab) in [
    ('Comms', const CommsTab()),
    ('MeshCore', const MeshCoreTab()),
    ('Terminal', const TerminalTab()),
  ]) {
    if (name != 'Terminal') {
      testWidgets('$name feed click focuses the composer', (tester) async {
        await expectFeedClickTypes(tester, tab, name);
      });
    }

    for (final width in [390.0, 1000.0]) {
      testWidgets('$name composer fits scaled text at width $width', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 800);
        addTearDown(tester.view.reset);
        configureComposer(name);

        double? normalHeight;
        for (final textScale in [1.0, 2.0]) {
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(textScale)),
                child: child!,
              ),
              home: Scaffold(body: tab),
            ),
          );
          await tester.pumpAndSettle();
          final input = find.byType(TextField).last;
          expect(tester.widget<TextField>(input).enabled, isTrue);
          await tester.enterText(input, 'Testing gyp descenders');
          await tester.pump();
          final editable = find.descendant(
            of: input,
            matching: find.byType(EditableText),
          );
          final fieldRect = tester.getRect(input);
          final textRect = tester.getRect(editable);
          final renderEditable = tester
              .state<EditableTextState>(editable)
              .renderEditable;
          expect(
            textRect.height,
            greaterThanOrEqualTo(renderEditable.preferredLineHeight),
          );
          expect(textRect.top - fieldRect.top, greaterThanOrEqualTo(7));
          expect(fieldRect.bottom - textRect.bottom, greaterThanOrEqualTo(7));
          if (normalHeight == null) {
            normalHeight = fieldRect.height;
          } else {
            expect(fieldRect.height, greaterThan(normalHeight));
          }
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('APRS feed click focuses the composer', (tester) async {
    await expectFeedClickTypes(tester, const AprsTab(), 'APRS');
  });

  for (final (name, tab) in [
    ('Comms', const CommsTab()),
    ('MeshCore', const MeshCoreTab()),
    ('APRS', const AprsTab()),
  ]) {
    for (final platform in [
      TargetPlatform.windows,
      TargetPlatform.android,
      TargetPlatform.iOS,
    ]) {
      testWidgets('$name composer entry focus on ${platform.name}', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(1000, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        configureComposer(name, openMeshThread: false);
        final desktop = platform == TargetPlatform.windows;

        Future<void> show(bool visible) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(platform: platform),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: TabVisibility(visible: visible, child: tab),
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        await show(false);
        expect(tester.testTextInput.hasAnyClients, isFalse);
        await show(true);
        if (name != 'Comms') {
          expect(tester.testTextInput.hasAnyClients, isFalse);
          if (name == 'APRS') {
            await tester.tap(find.text('All APRS Messages').first);
            await tester.pumpAndSettle();
            expect(tester.testTextInput.hasAnyClients, desktop);
            DataBroker.dispatch(
              deviceId: 1,
              name: 'AprsOpenConversation',
              data: 'W1AW',
            );
          } else {
            await tester.tap(find.text('Public').first);
          }
          await tester.pumpAndSettle();
        }

        final input = tester.widget<TextField>(find.byType(TextField).last);
        expect(input.focusNode!.hasPrimaryFocus, desktop);
        expect(tester.testTextInput.hasAnyClients, desktop);
        if (desktop) {
          tester.testTextInput.enterText('Ready');
          await tester.pump();
          final draft = input.controller!;
          expect(draft.text, 'Ready');
          draft.selection = const TextSelection(baseOffset: 1, extentOffset: 3);
          input.focusNode!.unfocus();
          await show(false);
          expect(input.focusNode!.hasFocus, isFalse);
          await show(true);
          expect(input.focusNode!.hasPrimaryFocus, isTrue);
          expect(draft.selection, const TextSelection.collapsed(offset: 5));
          if (name == 'APRS') {
            draft.selection = const TextSelection(
              baseOffset: 1,
              extentOffset: 3,
            );
            await tester.tap(find.text('All APRS Messages').first);
            await tester.pumpAndSettle();
            expect(input.focusNode!.hasPrimaryFocus, isTrue);
            expect(draft.text, 'Ready');
            expect(draft.selection, const TextSelection.collapsed(offset: 5));
          }
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}

void configureComposer(String name, {bool openMeshThread = true}) {
  switch (name) {
    case 'Comms':
      DataBroker.dispatch(
        deviceId: 1,
        name: 'ConnectedRadios',
        data: [
          {'DeviceId': 100, 'MacAddress': 'A'},
        ],
      );
      DataBroker.dispatch(
        deviceId: 1,
        name: 'SelectedRadioDeviceId',
        data: 100,
      );
    case 'Terminal':
      DataBroker.dispatch(
        deviceId: 1,
        name: 'TerminalState',
        data: {'status': 'connected', 'canSend': true},
      );
    case 'MeshCore':
      DataBroker.dispatch(deviceId: 0, name: 'MeshCoreSupport', data: 1);
      DataBroker.dispatch(
        deviceId: 204,
        name: 'MeshCoreState',
        data: {'state': 'connected', 'radioKey': '01' * 32},
      );
      DataBroker.dispatch(
        deviceId: 204,
        name: 'MeshCoreChannels',
        data: [
          {'index': 0, 'key': 'public', 'name': 'Public', 'kind': 'public'},
        ],
      );
      if (openMeshThread) {
        DataBroker.dispatch(
          deviceId: 204,
          name: 'MeshCoreOpenConversation',
          data: 'group:public',
        );
      }
  }
}

Future<void> expectFeedClickTypes(
  WidgetTester tester,
  Widget tab,
  String name,
) async {
  tester.view.physicalSize = const Size(1000, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  configureComposer(name);
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(platform: TargetPlatform.windows),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: tab),
    ),
  );
  await tester.pumpAndSettle();
  if (name == 'APRS') {
    await tester.tap(find.text('All APRS Messages').first);
    await tester.pumpAndSettle();
  }

  final feed = find.byType(ChatWidget);
  final input = tester.widget<TextField>(find.byType(TextField).last);
  final draft = input.controller!;
  draft.value = const TextEditingValue(
    text: 'Draft',
    selection: TextSelection.collapsed(offset: 1),
  );
  input.focusNode!.unfocus();
  await tester.pump();
  expect(input.focusNode!.hasFocus, isFalse);
  await tester.tap(feed, kind: PointerDeviceKind.touch);
  await tester.pump();
  expect(input.focusNode!.hasFocus, isFalse);
  await tester.tap(
    feed,
    kind: PointerDeviceKind.mouse,
    buttons: kSecondaryMouseButton,
  );
  await tester.pump();
  expect(input.focusNode!.hasFocus, isFalse);
  await tester.tap(feed, kind: PointerDeviceKind.mouse);
  await tester.pump();
  expect(input.focusNode!.hasFocus, isTrue);
  expect(draft.selection, const TextSelection.collapsed(offset: 5));
  expect(tester.testTextInput.hasAnyClients, isTrue);
  tester.testTextInput.enterText('Hello');
  await tester.pump();
  expect(input.controller!.text, 'Hello');
  await tester.pumpWidget(const SizedBox());
}
