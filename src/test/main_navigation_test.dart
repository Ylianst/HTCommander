import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/dialogs/tips_dialog.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/main.dart';
import 'package:htcommander/radio/radio_models.dart';
import 'package:htcommander/sdr/sdr_receiver.dart';
import 'package:htcommander/sdr/sdr_connection_preferences.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/services/host_bridge.dart';
import 'package:htcommander/utils/radio_backup_file.dart';
import 'package:htcommander/widgets/audio_tab.dart';
import 'package:htcommander/widgets/compact_tab_bar.dart';
import 'package:htcommander/widgets/meshcore_tab.dart';
import 'package:htcommander/widgets/radio_panel.dart';
import 'package:htcommander/widgets/sdr_tab.dart';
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
    DataBroker.setDevice0RemoteMode(false);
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

  testWidgets('radio panel Connect invokes its picker callback on the tap', (
    tester,
  ) async {
    var connects = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: RadioPanelControl(onConnectPressed: () => connects++),
        ),
      ),
    );
    expect(connects, 0);
    await tester.tap(find.text('Connect'));
    expect(connects, 1);
  });

  for (final showOnStart in [false, null]) {
    testWidgets(
      'hosted startup waits for settings (preference: $showOnStart)',
      (tester) async {
        DataBroker.removeValue(0, 'TipsShowOnStart');
        DataBroker.setDevice0RemoteMode(true);
        await pumpMain(tester);
        final tips = find.byType(TipsDialog);
        expect(tips, findsNothing);

        if (showOnStart != null) {
          DataBroker.applyHostDevice0('TipsShowOnStart', showOnStart);
        }
        void settingsReady() => broker.dispatch(
          deviceId: 1,
          name: HostBridge.hostSettingsReadyValue,
          data: true,
        );

        settingsReady();
        await tester.pumpAndSettle();
        if (showOnStart == false) {
          expect(tips, findsNothing);
          await tester.tap(find.widgetWithText(SubmenuButton, 'Help'));
          await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(MenuItemButton, 'Tips'));
          await tester.pumpAndSettle();
        }
        expect(tips, findsOneWidget);
        await tester.tap(find.widgetWithText(TextButton, 'Close'));
        await tester.pumpAndSettle();

        settingsReady();
        await tester.pumpAndSettle();
        expect(tips, findsNothing);
      },
    );
  }

  testWidgets('Help saves and restores a backup only to a compatible radio', (
    tester,
  ) async {
    const deviceId = 3;
    final settings = Uint8List.fromList(List.generate(27, (i) => i));
    final channel = RadioChannelInfo(
      channelId: 0,
      name: 'Calling',
      rxFreq: 146520000,
      txFreq: 146520000,
    );
    String? savedFile;
    late String file;
    const picker = MethodChannel('miguelruivo.flutter.plugins.filepicker');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(picker, (call) async {
      if (call.method == 'save') {
        expect(call.arguments['fileName'], 'radio_backup.json');
        savedFile = utf8.decode(call.arguments['bytes'] as Uint8List);
        return 'radio_backup.json';
      }
      expect(call.method, 'any');
      final bytes = Uint8List.fromList(utf8.encode(file));
      return [
        {'name': 'radio_backup.json', 'size': bytes.length, 'bytes': bytes},
      ];
    });
    addTearDown(() => messenger.setMockMethodCallHandler(picker, null));

    final writes = <(String, Object?)>[];
    for (final name in [
      'SetRegionName',
      'WriteChannel',
      'WriteSettings',
      'SetAprsPath',
      'SetProgFunctions',
    ]) {
      broker.subscribe(
        deviceId: deviceId,
        name: name,
        callback: (_, name, data) => writes.add((name, data)),
      );
    }
    await pumpMain(tester);
    for (final entry in <String, Object>{
      'Info': {
        'vendorId': 1,
        'productId': 2,
        'regionCount': 1,
        'channelCount': 1,
      },
      'AllChannelsLoaded': true,
      'SettingsRaw': base64Encode(settings),
      'HtStatus': {'currRegion': 0},
      'Channels': [channel.toJson()],
      'RegionNames': ['Club'],
      'AprsPath': 'WIDE1-1',
      'PfTable': [
        {'effectValue': 5},
      ],
    }.entries) {
      broker.dispatch(deviceId: deviceId, name: entry.key, data: entry.value);
    }
    broker.dispatch(
      deviceId: 1,
      name: 'ConnectedRadios',
      data: [
        {'DeviceId': deviceId, 'FriendlyName': 'Club radio'},
      ],
    );
    await tester.pumpAndSettle();

    Future<void> openHelp() async {
      await tester.tap(find.widgetWithText(SubmenuButton, 'Help'));
      await tester.pumpAndSettle();
    }

    await openHelp();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Radio Backup...'));
    await tester.pumpAndSettle();
    expect(savedFile, isNotNull);
    final backup = RadioBackupFile.tryParse(savedFile!)!;
    expect(backup.radioModel, 0x10002);
    expect(backup.regions.single.name, 'Club');
    expect(backup.regions.single.channels.single.rxFreq, 146520000);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    Future<void> openRestore() async {
      await openHelp();
      await tester.tap(find.widgetWithText(MenuItemButton, 'Radio Restore...'));
      await tester.pumpAndSettle();
    }

    final incompatible = jsonDecode(savedFile!) as Map<String, dynamic>;
    incompatible['radioModel'] = 0x10003;
    file = jsonEncode(incompatible);
    await openRestore();
    expect(
      find.textContaining('does not match the connected radio'),
      findsOneWidget,
    );
    expect(writes, isEmpty);

    file = savedFile!;
    await openRestore();
    expect(
      find.textContaining('Restore this backup to Club radio?'),
      findsOneWidget,
    );
    expect(writes, isEmpty);
    await tester.tap(find.widgetWithText(FilledButton, 'Restore Backup'));
    await tester.pumpAndSettle();
    expect(writes.map((entry) => entry.$1), [
      'SetRegionName',
      'WriteChannel',
      'WriteSettings',
      'SetAprsPath',
      'SetProgFunctions',
    ]);
    expect(
      writes[1].$2,
      isA<RadioChannelInfo>().having((c) => c.rxFreq, 'RX', 146520000),
    );
    expect(writes[2].$2, settings.sublist(5));
    expect(writes[3].$2, 'WIDE1-1');
    expect(writes[4].$2, [5]);
  });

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
      data: 'Audio,APRS,Map,Timeline,Contacts,Packets,Debug',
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

  testWidgets('desktop SDR is off by default and follows the feature setting', (
    tester,
  ) async {
    await pumpMain(tester);
    Iterable<String> labels() => tester
        .widget<CompactTabBar>(find.byType(CompactTabBar))
        .destinations
        .map((tab) => tab.label);
    expect(labels(), isNot(contains('SDR')));

    broker.dispatch(deviceId: 0, name: 'SdrSupport', data: 1);
    broker.dispatch(
      deviceId: 0,
      name: 'RequestSelectTab',
      data: 'SDR',
      store: false,
    );
    await tester.pumpAndSettle();
    expect(labels(), contains('SDR'));
    expect(find.byType(SdrTab), findsOneWidget);
    expect(
      find.text(
        'Connect an RTL-SDR dongle or an rtl_tcp server to start the waterfall.',
      ),
      findsOneWidget,
    );

    broker.dispatch(deviceId: 0, name: 'SdrSupport', data: 0);
    await tester.pumpAndSettle();
    expect(labels(), isNot(contains('SDR')));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('radio channels offer Show in SDR only on the active SDR tab', (
    tester,
  ) async {
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      pathProvider,
      (_) async =>
          '${Directory.systemTemp.path}${Platform.pathSeparator}htc-sdr-test-unused',
    );
    messenger.setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
    addTearDown(() {
      messenger.setMockMethodCallHandler(pathProvider, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    Socket? client;
    final server = (await tester.runAsync(() async {
      final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      socket.listen((accepted) {
        client = accepted;
        accepted.add([0x52, 0x54, 0x4c, 0x30, ...List.filled(8, 0)]);
        accepted.listen((_) {});
      });
      return socket;
    }))!;
    addTearDown(() async {
      client?.destroy();
      await server.close();
    });

    broker.dispatch(deviceId: 0, name: 'SdrSupport', data: 1);
    await pumpMain(tester);
    tester.view.physicalSize = const Size(1200, 800);
    broker.dispatch(
      deviceId: 1,
      name: 'ConnectedRadios',
      data: [
        {'DeviceId': 100, 'State': 'connected'},
      ],
    );
    broker.dispatch(deviceId: 100, name: 'State', data: 'Connected');
    broker.dispatch(
      deviceId: 100,
      name: 'Channels',
      data: [
        RadioChannelInfo(
          channelId: 0,
          name: 'Test Repeater',
          rxFreq: 146400000,
          txFreq: 147000000,
        ).toJson(),
        RadioChannelInfo(
          channelId: 1,
          name: 'Test Monitor',
          rxFreq: 144200000,
          txFreq: 145000000,
          txDisable: true,
        ).toJson(),
      ],
    );

    Future<void> selectTab(String tab) async {
      broker.dispatch(deviceId: 0, name: 'RequestSelectTab', data: tab, store: false);
      await tester.pumpAndSettle();
    }

    Future<void> openChannelMenu(String name) async {
      await tester.tap(
        find.descendant(of: find.byType(RadioPanelControl), matching: find.text(name)),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await tester.pumpAndSettle();
      expect(find.text('Edit...'), findsOneWidget);
    }

    await selectTab('SDR');
    final receiver = tester.widget<SdrTab>(find.byType(SdrTab)).receiver;
    final showInSdr = find.text('Show in SDR');
    expect(receiver.status, SdrStatus.disconnected);
    await openChannelMenu('Test Monitor');
    await tester.tap(showInSdr);
    await tester.pumpAndSettle();
    expect(receiver.settings.frequency, 144200000);
    expect(receiver.status, SdrStatus.disconnected);

    await tester.runAsync(() async {
      await receiver.connect(
        SdrTcpSource('127.0.0.1', server.port),
        sdrDefaultSettings,
      );
      for (var i = 0; i < 50 && receiver.status == SdrStatus.connecting; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pumpAndSettle();
    expect(receiver.status, SdrStatus.connected);
    await openChannelMenu('Test Repeater');
    await tester.tap(showInSdr);
    await tester.pumpAndSettle();
    expect(receiver.settings.frequency, 146700000);

    await openChannelMenu('Test Monitor');
    await tester.tap(showInSdr);
    await tester.pumpAndSettle();
    expect(receiver.settings.frequency, 144200000);

    await selectTab('Comms');
    await openChannelMenu('Test Repeater');
    expect(showInSdr, findsNothing);
    expect(receiver.status, SdrStatus.connected);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('SDR attempts startup connection from another tab only once', (
    tester,
  ) async {
    late Completer<void> accepted;
    var attempts = 0;
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      pathProvider,
      (_) async =>
          '${Directory.systemTemp.path}${Platform.pathSeparator}htc-sdr-test-unused',
    );
    addTearDown(() => messenger.setMockMethodCallHandler(pathProvider, null));
    final server = (await tester.runAsync(() async {
      accepted = Completer<void>();
      final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      socket.listen((client) {
        attempts++;
        client.destroy();
        if (!accepted.isCompleted) accepted.complete();
      });
      return socket;
    }))!;
    addTearDown(server.close);
    await SdrConnectionPreferences.save((
      host: '127.0.0.1',
      port: server.port,
      autoConnect: true,
      usb: null,
    ));
    broker.dispatch(deviceId: 0, name: 'SdrSupport', data: 1);
    await pumpMain(tester);
    await tester.runAsync(
      () => accepted.future.timeout(const Duration(seconds: 5)),
    );
    broker.dispatch(
      deviceId: 0,
      name: 'RequestSelectTab',
      data: 'SDR',
      store: false,
    );
    await tester.pumpAndSettle();
    expect(find.byType(SdrTab), findsOneWidget);
    final receiver = tester.widget<SdrTab>(find.byType(SdrTab)).receiver;
    for (var i = 0; i < 50 && receiver.error == null; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(receiver.error, isNotNull);
    await tester.pump(const Duration(seconds: 10));
    expect(attempts, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('tab names follow ShowTabNames updates after startup', (
    tester,
  ) async {
    await pumpMain(tester);
    bool showNames() =>
        tester.widget<CompactTabBar>(find.byType(CompactTabBar)).showNames;
    expect(showNames(), isTrue);

    broker.dispatch(deviceId: 0, name: 'ShowTabNames', data: 0);
    await tester.pumpAndSettle();
    expect(showNames(), isFalse);

    broker.dispatch(deviceId: 0, name: 'ShowTabNames', data: 1);
    await tester.pumpAndSettle();
    expect(showNames(), isTrue);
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
