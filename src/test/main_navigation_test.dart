import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/main.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/widgets/audio_tab.dart';
import 'package:htcommander/widgets/compact_tab_bar.dart';
import 'package:htcommander/widgets/meshcore_tab.dart';
import 'package:htcommander/widgets/radio_panel.dart';
import 'package:htcommander/widgets/tab_visibility.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const windowChannel = MethodChannel('window_manager');
  late DataBrokerClient broker;

  setUpAll(() => SharedPreferences.setMockInitialValues({}));

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(windowChannel, (_) async => null);
    DataBroker.reset();
    // The broker retains its preferences instance when its values are reset.
    await (await SharedPreferences.getInstance()).clear();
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

  Future<void> customizeFromView(WidgetTester tester) async {
    await openView(tester);
    await tester.tap(find.widgetWithText(MenuItemButton, 'Customize Tabs...'));
    await tester.pumpAndSettle();
  }

  testWidgets('custom tab order and visibility survive a broker restart', (
    tester,
  ) async {
    broker.dispatch(deviceId: 0, name: 'ShowRadio', data: 0);
    await pumpMain(tester);
    CompactTabBar tabBar() => tester.widget(find.byType(CompactTabBar));
    List<String> labels() => tabBar().destinations.map((t) => t.label).toList();
    bool? audioVisible() => tester
        .element(find.byType(AudioTab))
        .getInheritedWidgetOfExactType<TabVisibility>()
        ?.visible;
    final defaults = labels();
    final prefs = await SharedPreferences.getInstance();

    broker.dispatch(
      deviceId: 0,
      name: 'RequestSelectTab',
      data: 'Audio',
      store: false,
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(CompactTabBar),
        matching: find.text('Radio'),
      ),
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
    expect(find.text('Show Tab'), findsOneWidget);
    await tester.tap(find.text('Customize...'));
    await tester.pumpAndSettle();

    final hint = find.textContaining('Check tabs to show them');
    final audioTile = find.widgetWithText(CheckboxListTile, 'Audio');
    final audioCheckbox = find.descendant(
      of: audioTile,
      matching: find.byType(Checkbox),
    );
    expect(
      tester.getCenter(audioCheckbox).dx - Checkbox.width / 2,
      closeTo(tester.getTopLeft(hint).dx, 0.5),
    );
    expect(
      find.descendant(
        of: audioTile,
        matching: find.image(const AssetImage('assets/images/tabs/audio.png')),
      ),
      findsOneWidget,
    );

    Finder handle(String tab) => find.descendant(
      of: find.descendant(
        of: find.byType(ReorderableListView),
        matching: find.byKey(ValueKey(tab)),
      ),
      matching: find.byIcon(Icons.drag_handle),
    );
    final from = tester.getCenter(handle('Audio'));
    final to = tester.getCenter(handle('Radio'));
    final drag = await tester.startGesture(from);
    await drag.moveBy(const Offset(0, -24));
    await tester.pump();
    await drag.moveTo(to - const Offset(0, 24));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'OK'));
    await tester.pumpAndSettle();
    expect(labels(), [
      'Radio',
      'Audio',
      ...defaults.where((tab) => tab != 'Radio' && tab != 'Audio'),
    ]);
    expect(tabBar().selectedIndex, 1);
    expect(audioVisible(), isTrue);
    expect(
      prefs.getString('databroker_TabOrder'),
      startsWith('Radio,Audio,Comms,'),
    );

    await customizeFromView(tester);
    await tester.tap(find.widgetWithText(CheckboxListTile, 'APRS'));
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(labels(), contains('APRS'));

    await customizeFromView(tester);
    await tester.tap(find.widgetWithText(CheckboxListTile, 'APRS'));
    await tester.tap(find.widgetWithText(FilledButton, 'OK'));
    await tester.pumpAndSettle();
    final customized = labels();
    expect(customized, isNot(contains('APRS')));
    expect(prefs.getString('databroker_HiddenTabs'), 'APRS');

    Future<void> restart() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      broker.dispose();
      await prefs.reload();
      DataBroker.reset();
      await DataBroker.initialize();
      broker = DataBrokerClient();
      await pumpMain(tester);
    }

    await prefs.setInt('databroker_ShowAllTabs', 1);
    await restart();
    expect(labels(), customized);
    await openView(tester);
    expect(find.widgetWithText(MenuItemButton, 'Show All Tabs'), findsNothing);
    await tester.tap(find.widgetWithText(SubmenuButton, 'View'));
    await tester.pumpAndSettle();
    expect(tabBar().destinations[tabBar().selectedIndex].label, 'Audio');
    tester.view.physicalSize = const Size(1000, 800);
    await tester.pumpAndSettle();
    expect(audioVisible(), isTrue);
    tester.view.physicalSize = const Size(390, 800);
    await tester.pumpAndSettle();
    expect(labels(), customized);
    expect(tabBar().destinations[tabBar().selectedIndex].label, 'Audio');

    await customizeFromView(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Restore Defaults'));
    await tester.tap(find.widgetWithText(FilledButton, 'OK'));
    await tester.pumpAndSettle();
    expect(labels(), defaults);
    expect(prefs.getString('databroker_TabOrder'), '');
    await restart();
    expect(labels(), defaults);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('customize tabs requires one available tab to stay visible', (
    tester,
  ) async {
    broker.dispatch(
      deviceId: 0,
      name: 'HiddenTabs',
      data: 'Audio,APRS,Map,Contacts,Packets,Debug',
    );
    await pumpMain(tester);
    await customizeFromView(tester);
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Radio'));
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Comms'));
    await tester.pumpAndSettle();
    final ok = find.widgetWithText(FilledButton, 'OK');
    expect(tester.widget<FilledButton>(ok).onPressed, isNull);
    expect(
      find.text('Keep at least one available tab visible.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(TextButton, 'Restore Defaults'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(ok).onPressed, isNotNull);
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CompactTabBar>(find.byType(CompactTabBar))
          .destinations
          .map((tab) => tab.label),
      ['Radio', 'Comms'],
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'View Radio visibility persists through broker and app restarts',
    (tester) async {
      Future<void> desktop() async {
        await pumpMain(tester);
        tester.view.physicalSize = const Size(1000, 800);
        await tester.pumpAndSettle();
      }

      Future<void> restart() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        broker.dispose();
        DataBroker.reset();
        await DataBroker.initialize();
        broker = DataBrokerClient();
        await desktop();
      }

      await desktop();
      expect(find.byType(RadioPanelControl), findsOneWidget);
      await openView(tester);
      await tester.tap(find.widgetWithText(MenuItemButton, 'Radio'));
      await tester.pumpAndSettle();
      expect(find.byType(RadioPanelControl), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('databroker_ShowRadio'), 0);

      await restart();
      expect(find.byType(RadioPanelControl), findsNothing);
      await openView(tester);
      await tester.tap(find.widgetWithText(MenuItemButton, 'Radio'));
      await tester.pumpAndSettle();
      expect(find.byType(RadioPanelControl), findsOneWidget);
      expect(prefs.getInt('databroker_ShowRadio'), 1);

      await restart();
      expect(find.byType(RadioPanelControl), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('MeshCore is a separate opt-in tab with independent selection', (
    tester,
  ) async {
    await pumpMain(tester);
    List<String> labels() => tester
        .widget<CompactTabBar>(find.byType(CompactTabBar))
        .destinations
        .map((tab) => tab.label)
        .toList();
    expect(labels(), contains('APRS'));
    expect(labels(), isNot(contains('Messaging')));
    expect(labels(), isNot(contains('MeshCore')));

    broker.dispatch(deviceId: 0, name: 'MeshCoreSupport', data: 1);
    await tester.pumpAndSettle();
    expect(labels(), containsAllInOrder(['APRS', 'MeshCore']));
    broker.dispatch(
      deviceId: 0,
      name: 'RequestSelectTab',
      data: 'MeshCore',
      store: false,
    );
    await tester.pumpAndSettle();
    final tabs = tester.widget<CompactTabBar>(find.byType(CompactTabBar));
    expect(tabs.destinations[tabs.selectedIndex].label, 'MeshCore');
    expect(find.byType(MeshCoreTab), findsOneWidget);
    expect(find.text('All MeshCore Messages'), findsNothing);
    expect(find.text('All APRS Messages'), findsNothing);

    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(PopupMenuItem<int>),
        matching: find.byIcon(Icons.hub),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('MeshCore').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    broker.dispatch(deviceId: 0, name: 'MeshCoreSupport', data: 0);
    await tester.pumpAndSettle();
    expect(labels(), isNot(contains('MeshCore')));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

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
    broker.dispatch(deviceId: 0, name: 'MeshCoreSupport', data: 1);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.widgetWithText(InkWell, 'MeshCore'),
        matching: find.byIcon(Icons.hub),
      ),
      findsOneWidget,
    );
    broker.dispatch(deviceId: 0, name: 'MeshCoreSupport', data: 0);
    await tester.pumpAndSettle();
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
