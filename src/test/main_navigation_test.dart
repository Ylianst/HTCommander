import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/main.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/widgets/compact_tab_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const windowChannel = MethodChannel('window_manager');
  late DataBrokerClient broker;

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(windowChannel, (_) async => null);
    DataBroker.reset();
    SharedPreferences.setMockInitialValues({});
    await DataBroker.initialize();
    broker = DataBrokerClient();
    broker.dispatch(deviceId: 0, name: 'TipsShowOnStart', data: false);
    broker.dispatch(deviceId: 0, name: 'CheckForUpdates', data: 0);
    broker.dispatch(deviceId: 0, name: 'SelectedTabName', data: 'Radio');
  });

  tearDown(() {
    broker.dispose();
    DataBroker.reset();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(windowChannel, null);
  });

  Future<void> pumpMain(WidgetTester tester) async {
    // Allow the initial desktop frame before compact mode is applied.
    tester.view.physicalSize = const Size(550, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MainForm(),
      ),
    );
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(390, 800);
    await tester.pumpAndSettle();
  }

  Future<void> openView(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(SubmenuButton, 'View'));
    await tester.pumpAndSettle();
  }

  testWidgets('compact View override persists and desktop stays on right', (
    tester,
  ) async {
    await pumpMain(tester);
    expect(find.byType(CompactTabBar), findsOneWidget);
    await openView(tester);
    await tester.tap(find.widgetWithText(MenuItemButton, 'Tabs on Right'));
    await tester.pumpAndSettle();
    expect(find.byType(CompactTabBar), findsNothing);
    expect(find.byType(Scrollbar), findsWidgets);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('databroker_CompactTabsOnRight'), 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await pumpMain(tester);
    expect(find.byType(CompactTabBar), findsNothing);
    await openView(tester);
    await tester.tap(find.widgetWithText(MenuItemButton, 'Tabs on Right'));
    await tester.pumpAndSettle();
    expect(find.byType(CompactTabBar), findsOneWidget);

    tester.view.physicalSize = const Size(800, 800);
    await tester.pumpAndSettle();
    expect(find.byType(CompactTabBar), findsNothing);
    await openView(tester);
    expect(find.text('Tabs on Right'), findsNothing);
    await tester.tap(find.widgetWithText(SubmenuButton, 'View'));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(799, 800);
    await tester.pumpAndSettle();
    expect(find.byType(CompactTabBar), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('main layout hides bottom tabs for keyboard and View toggle', (
    tester,
  ) async {
    await pumpMain(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(CompactTabBar),
        matching: find.byType(PopupMenuButton<int>),
      ),
      findsNothing,
    );
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(CompactTabBar),
        matching: find.byType(PopupMenuButton<int>),
      ),
      findsOneWidget,
    );
    await openView(tester);
    await tester.tap(find.widgetWithText(MenuItemButton, 'Tabs'));
    await tester.pumpAndSettle();
    expect(find.byType(CompactTabBar), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
