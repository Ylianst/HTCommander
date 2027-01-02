// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/dialogs/radio_channel_dialog.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/radio/radio_models.dart';
import 'package:htcommander/sdr/sdr_fm_channel.dart';
import 'package:htcommander/sdr/sdr_receiver.dart';
import 'package:htcommander/sdr/sdr_viewport.dart';
import 'package:htcommander/sdr/usb/sdr_usb_device.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/widgets/sdr_spectrum.dart';
import 'package:htcommander/widgets/sdr_tab.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Receiver extends SdrReceiver {
  SdrStatus _status = SdrStatus.disconnected;
  final targets = <SdrSource>[];
  int disconnects = 0;
  SdrSettings _settings = sdrDefaultSettings;
  final tuning = <SdrSettings>[];
  final waterfallRows = StreamController<Uint8List>.broadcast(sync: true);
  VoidCallback? onRequestRow;
  int _revision = 0;

  @override
  List<SdrFmChannel> fmChannels = const [];

  @override
  int? fmMonitorId;

  @override
  Future<void> saveFmChannels(List<SdrFmChannel> channels) async {
    fmChannels = channels;
    if (!channels.any(
      (channel) => channel.enabled && channel.id == fmMonitorId,
    )) {
      fmMonitorId = null;
    }
    notifyListeners();
  }

  @override
  void monitorFm(int? id) {
    fmMonitorId = id;
    notifyListeners();
  }

  @override
  Stream<Uint8List> get rows => waterfallRows.stream;

  @override
  int get revision => _revision;

  @override
  SdrStatus get status => _status;

  @override
  SdrSettings get settings => _settings;

  @override
  Future<void> connect(SdrSource source, SdrSettings settings) async {
    targets.add(source);
    _settings = settings;
    _status = SdrStatus.connected;
    notifyListeners();
  }

  @override
  void configure(SdrSettings settings) {
    if (_status == SdrStatus.connecting || settings == _settings) return;
    _settings = settings;
    if (_status == SdrStatus.connected) {
      tuning.add(settings);
      _revision++;
    }
    notifyListeners();
  }

  @override
  void disconnect() {
    disconnects++;
    _status = SdrStatus.disconnected;
    _revision++;
    notifyListeners();
  }

  @override
  void requestRow() => onRequestRow?.call();
}

const _dongle = SdrUsbDeviceInfo(
  path: '1-4',
  vendorId: 0x0bda,
  productId: 0x2838,
  status: 0,
  manufacturer: 'RTLSDRBlog',
  product: 'Blog V4',
  serial: '00000001',
);

void main() {
  late _Receiver receiver;
  var usbDevices = <SdrUsbDeviceInfo>[_dongle];
  final tabMenu = find.image(const AssetImage('assets/images/MenuIcon.png'));

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    usbDevices = [_dongle];
    receiver = _Receiver();
  });
  tearDown(() => receiver.dispose());

  Future<void> pumpTab(
    WidgetTester tester, {
    Size size = const Size(390, 800),
    int? adjacentRadioDeviceId,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.windows),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SdrTab(
            receiver: receiver,
            adjacentRadioDeviceId: adjacentRadioDeviceId,
            usbDevices: () async => usbDevices,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);
  Finder overviewBand(int low, int high) =>
      find.byKey(ValueKey((low: low, high: high)));

  Future<void> openFmChannels(WidgetTester tester) async {
    await tester.tap(tabMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('FM Channels'));
    await tester.pumpAndSettle();
  }

  testWidgets('FM editor seeds the view frequency and validates Comms names', (
    tester,
  ) async {
    await pumpTab(tester);
    tester
        .state<SdrTabState>(find.byType(SdrTab))
        .showFrequency(145123456, minSpanHz: 70000);
    await tester.pumpAndSettle();
    await openFmChannels(tester);
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('145.123456'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a channel name.'), findsOneWidget);

    await tester.enterText(field('Channel name'), ' aprs ');
    await tester.tap(find.text('Voice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comms (AFSK 1200)').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('APRS is reserved'), findsOneWidget);
    expect(receiver.fmChannels, isEmpty);

    await tester.enterText(field('Channel name'), ' APRS packet ');
    await tester.enterText(field('Frequency (MHz)'), '145,123457');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = receiver.fmChannels.single;
    expect(saved.name, 'APRS packet');
    expect(saved.frequency, 145123457);
    expect(saved.usage, SdrFmUsage.afsk1200);
    expect(saved.wide, isTrue);
    expect(saved.squelch, 2);
    expect(receiver.settings.frequency, sdrDefaultSettings.frequency);
    expect(find.textContaining('Disconnected'), findsOneWidget);
  });

  testWidgets('FM channel controls align on the right across channel types', (
    tester,
  ) async {
    receiver.fmChannels = [
      for (final (index, usage) in [SdrFmUsage.voice, SdrFmUsage.aprs].indexed)
        SdrFmChannel(
          id: index + 1,
          frequency: 145500000,
          name: 'Local ${usage.name} channel',
          wide: false,
          usage: usage,
          squelch: 0,
          enabled: true,
        ),
    ];
    await pumpTab(tester);
    await openFmChannels(tester);

    final switches = <Offset>[];
    final menus = <Offset>[];
    for (final channel in receiver.fmChannels) {
      final row = find.byKey(ValueKey(channel.id));
      Finder inRow(Finder matching) =>
          find.descendant(of: row, matching: matching);
      final title = tester.getRect(inRow(find.text(channel.name)));
      final toggle = tester.getRect(inRow(find.byType(Switch)));
      final menu = tester.getCenter(inRow(find.byIcon(Icons.more_vert)));

      expect(toggle.left, greaterThan(title.right));
      expect(menu.dx, greaterThan(toggle.right));
      expect(menu.dy, closeTo(toggle.center.dy, 1));
      expect(menu.dy, inInclusiveRange(title.top, tester.getRect(row).bottom));
      switches.add(toggle.center);
      menus.add(menu);
    }
    expect(switches.first.dx, closeTo(switches.last.dx, 1));
    expect(menus.first.dx, closeTo(menus.last.dx, 1));
  });

  testWidgets('FM controls switch voice monitors and edit saved channels', (
    tester,
  ) async {
    SdrFmChannel channel(int id, String name) => SdrFmChannel(
      id: id,
      frequency: 145500000,
      name: name,
      wide: false,
      usage: SdrFmUsage.voice,
      squelch: 0,
      enabled: true,
    );
    receiver.fmChannels = [channel(1, 'Repeater'), channel(2, 'Club net')];

    await pumpTab(tester);
    await openFmChannels(tester);
    await tester.tap(find.byTooltip('Monitor voice').first);
    await tester.pumpAndSettle();
    expect(receiver.fmMonitorId, 1);
    await tester.tap(find.byTooltip('Monitor voice'));
    await tester.pumpAndSettle();
    expect(receiver.fmMonitorId, 2);
    expect(find.byTooltip('Stop monitoring voice'), findsOneWidget);

    await tester.tap(find.byType(Switch).last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Disabled'), findsOneWidget);
    expect(receiver.fmMonitorId, isNull);

    final channelMenus = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byIcon(Icons.more_vert),
    );
    await tester.tap(channelMenus.first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Channel name'), 'Repeater output');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(receiver.fmChannels.first.id, 1);
    expect(receiver.fmChannels.first.wide, isFalse);
    expect(receiver.fmChannels.first.squelch, 0);
    expect(find.text('Repeater output'), findsOneWidget);

    await tester.tap(channelMenus.last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Club net'), findsNothing);
    expect(receiver.fmChannels, hasLength(1));
  });

  testWidgets('spectrum rows repaint only the trace layer', (tester) async {
    await receiver.connect(
      const SdrTcpSource('localhost', 1234),
      sdrDefaultSettings,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 250,
            child: SdrSpectrum(
              receiver: receiver,
              viewport: const SdrViewport(zoom: 1, offsetHz: 0),
            ),
          ),
        ),
      ),
    );

    final plot = find.descendant(
      of: find.byType(SdrSpectrum),
      matching: find.byType(CustomPaint),
    );
    final before = tester.widgetList<CustomPaint>(plot).toList();
    expect(before, hasLength(3));
    receiver.waterfallRows.add(
      Uint8List(sdrFftSize)..fillRange(0, sdrFftSize, 128),
    );
    await tester.pump();

    final after = tester.widgetList<CustomPaint>(plot).toList();
    expect(after[0].painter!.shouldRepaint(before[0].painter!), isFalse);
    expect(after[1].painter!.shouldRepaint(before[1].painter!), isTrue);
    expect(after[2].painter!.shouldRepaint(before[2].painter!), isFalse);
  });

  testWidgets('spectrum band strip labels channels and skips gaps', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final dividers = <double>[];
    final bandEdges = <double>[];
    final bandFills = <Color>[];
    Future<Map<String, Rect>> showBand(int center, int zoom) async {
      receiver.configure((
        frequency: center,
        sampleRate: sdrDefaultSettings.sampleRate,
        gain: null,
        ppm: 0,
        digitalAgc: false,
      ));
      await tester.pumpWidget(
        MaterialApp(
          home: SdrSpectrum(
            receiver: receiver,
            viewport: SdrViewport(zoom: zoom, offsetHz: 0),
          ),
        ),
      );
      final plot = find
          .descendant(
            of: find.byType(SdrSpectrum),
            matching: find.byType(CustomPaint),
          )
          .first;
      final painter = tester.widget<CustomPaint>(plot).painter!;
      final canvas = TestRecordingCanvas();
      painter.paint(canvas, tester.getSize(plot));
      dividers.clear();
      bandEdges.clear();
      bandFills.clear();
      Rect? strip;
      for (final call in canvas.invocations) {
        if (call.invocation.memberName == #drawRect) {
          final [Rect rect, Paint paint] = call.invocation.positionalArguments;
          if (paint.color.toARGB32() == 0xFF1C2B2E) {
            strip = rect;
          } else if (rect.top == strip?.top && rect.bottom == strip?.bottom) {
            bandFills.add(paint.color);
          }
        }
        if (call.invocation.memberName != #drawLine) continue;
        final [Offset start, Offset end, Paint paint] =
            call.invocation.positionalArguments;
        if (start.dx != end.dx) continue;
        if (paint.color.toARGB32() == 0x66FFFFFF) {
          dividers.add(start.dx);
        } else if (paint.color.toARGB32() == 0xFFE53935) {
          bandEdges.add(start.dx);
        }
      }
      return {
        for (final label in painter.semanticsBuilder!(tester.getSize(plot)))
          label.properties.label!: label.rect,
      };
    }

    expect(await showBand(162475000, 1), isEmpty);
    expect(dividers, isEmpty);
    final weather = await showBand(162475000, 4);
    expect(
      weather.keys,
      unorderedEquals([for (var i = 1; i <= 7; i++) 'WX$i']),
    );
    final slots = weather.values.toList()
      ..sort((a, b) => a.left.compareTo(b.left));
    dividers.sort();
    expect(dividers, hasLength(6));
    for (var i = 0; i < dividers.length; i++) {
      expect(dividers[i], closeTo(slots[i].right, 0.01));
    }
    expect(weather['WX2']!.center.dx, lessThan(weather['WX4']!.center.dx));
    expect(weather['WX1']!.center.dx, greaterThan(weather['WX7']!.center.dx));

    expect(await showBand(462637500, 1), isEmpty);
    expect(dividers, isEmpty);
    final shared = await showBand(462637500, 8);
    final frsColor = bandFills.single;
    expect(
      shared.keys,
      unorderedEquals([
        for (var i = 1; i <= 7; i++) '$i',
        for (var i = 15; i <= 22; i++) '$i',
      ]),
    );
    expect(shared['1']!.center.dx, greaterThan(shared['15']!.center.dx));
    expect(shared['1']!.center.dx, lessThan(shared['16']!.center.dx));
    expect(dividers, contains(closeTo(shared['1']!.right, 0.01)));
    expect(bandEdges, contains(closeTo(shared['22']!.right, 0.01)));

    final upper = await showBand(467637500, 8);
    expect(bandFills, [frsColor]);
    expect(dividers, contains(closeTo(upper['15R']!.right, 0.01)));
    expect(
      upper.keys,
      unorderedEquals([
        for (var i = 8; i <= 14; i++) '$i',
        for (var i = 15; i <= 22; i++) '${i}R',
      ]),
    );
    expect(upper['8']!.center.dx, greaterThan(upper['15R']!.center.dx));
    expect(upper['8']!.center.dx, lessThan(upper['16R']!.center.dx));

    tester.view.physicalSize = const Size(300, 420);
    final narrow = await showBand(467637500, 16);
    expect(narrow, contains('19'));
    expect(narrow, isNot(contains('19R')));
    expect(dividers, contains(closeTo(narrow['19']!.right, 0.01)));

    tester.view.physicalSize = const Size(900, 420);
    expect(await showBand(156800000, 1), isEmpty);
    final ship = await showBand(156800000, 16);
    final marineColor = bandFills.single;
    expect(ship.keys, unorderedEquals(['15', '75', '16', '76', '17']));
    expect(ship['16']!.center.dx, greaterThan(ship['75']!.center.dx));
    expect(dividers, contains(closeTo(ship['16']!.right, 0.01)));
    final coast = await showBand(162000000, 16);
    expect(coast.keys, unorderedEquals(['27', 'AIS1', '28', 'AIS2']));
    expect(bandFills, [marineColor]);

    for (final gap in [159000000, 465000000]) {
      await showBand(gap, 1);
      expect(bandFills, isEmpty, reason: 'Band strip at $gap Hz');
    }
  });

  testWidgets('dragging the band overview tunes only on release', (
    tester,
  ) async {
    await receiver.connect(
      const SdrTcpSource('localhost', 1234),
      sdrDefaultSettings,
    );
    await pumpTab(tester, size: const Size(900, 420));
    final seventyCm = tester.getRect(overviewBand(420000000, 450000000));
    final marker = find.byKey(const ValueKey('sdr-band-window'));
    final gesture = await tester.startGesture(
      Offset(seventyCm.left + 10, seventyCm.center.dy),
      kind: PointerDeviceKind.mouse,
    );
    final target = seventyCm.left + seventyCm.width / 2;
    await gesture.moveTo(Offset(target - 20, seventyCm.center.dy));
    await gesture.moveTo(Offset(target, seventyCm.center.dy));
    await tester.pump();
    expect(receiver.tuning, isEmpty);
    expect(tester.getCenter(marker).dx, closeTo(target, 0.5));

    await gesture.up();
    await tester.pump();
    expect(receiver.tuning.single.frequency, closeTo(435000000, 1000));
    expect(tester.getCenter(marker).dx, closeTo(target, 0.5));
  });

  testWidgets('band overview compresses gaps and tunes to the clicked spot', (
    tester,
  ) async {
    await receiver.connect(
      const SdrTcpSource('localhost', 1234),
      sdrDefaultSettings,
    );
    await pumpTab(tester, size: const Size(900, 420));
    final twoMeters = tester.getRect(overviewBand(144000000, 148000000));
    final ship = tester.getRect(overviewBand(156025000, 157425000));
    final coast = tester.getRect(overviewBand(160625000, 162025000));
    final weather = tester.getRect(overviewBand(162400000, 162550000));
    final seventyCm = tester.getRect(overviewBand(420000000, 450000000));
    final frs462 = tester.getRect(overviewBand(462550000, 462725000));
    final frs467 = tester.getRect(overviewBand(467550000, 467725000));
    expect(ship.left, closeTo(twoMeters.right, 0.001));
    expect(coast.left, closeTo(ship.right, 0.001));
    expect(weather.left, closeTo(coast.right, 0.001));
    expect(seventyCm.left, closeTo(weather.right, 0.001));
    expect(frs462.left, closeTo(seventyCm.right, 0.001));
    expect(frs467.left, closeTo(frs462.right, 0.001));
    expect(seventyCm.width / twoMeters.width, closeTo(30 / 4, 0.001));
    expect(weather.width, closeTo(20, 0.001));
    final highlight = find.byKey(const ValueKey('sdr-band-window'));
    expect(tester.getRect(highlight).left, closeTo(twoMeters.left, 0.001));

    await tester.tapAt(
      Offset(seventyCm.left + seventyCm.width / 4, seventyCm.center.dy),
    );
    await tester.pump();
    expect(receiver.tuning.single.frequency, 427500000);
    expect(
      tester.getCenter(highlight).dx,
      closeTo(seventyCm.left + seventyCm.width / 4, 0.001),
    );

    final fullWidth = tester.getSize(highlight).width;
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pump();
    expect(tester.getSize(highlight).width, closeTo(fullWidth / 2, 0.001));
    final nearbyX = seventyCm.left + seventyCm.width * 7.8 / 30;
    await tester.tapAt(Offset(nearbyX, seventyCm.center.dy));
    await tester.pump();
    expect(receiver.tuning, hasLength(1));
    expect(tester.getCenter(highlight).dx, closeTo(nearbyX, 0.001));

    await tester.tapAt(
      Offset(weather.left + weather.width * 0.75, weather.center.dy),
    );
    await tester.pump();
    expect(receiver.tuning.last.frequency, 162512500);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pump();
    }
    expect(
      tester.getRect(highlight).left,
      closeTo(weather.left + weather.width * 48500 / 150000, 0.001),
    );
    expect(tester.getRect(highlight).right, closeTo(weather.right, 0.001));

    await tester.tapAt(frs462.center);
    await tester.pump();
    expect(receiver.tuning.last.frequency, 462637500);
    await tester.tapAt(frs467.center);
    await tester.pump();
    expect(receiver.tuning.last.frequency, 467637500);
  });

  testWidgets(
    'all band blocks keep their minimum when the overview is narrow',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Center(
                child: SizedBox(
                  width: 50,
                  child: SdrBandOverview(
                    settings: sdrDefaultSettings,
                    viewport: SdrViewport(zoom: 1, offsetHz: 0),
                    onTune: null,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final first = overviewBand(108000000, 137000000);
      final last = overviewBand(467550000, 467725000);
      expect(tester.getSize(first).width, 20);
      expect(tester.getSize(overviewBand(162400000, 162550000)).width, 20);
      expect(tester.getSize(last).width, 20);
      final scroll = tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(SdrBandOverview),
          matching: find.byType(Scrollable),
        ),
      );
      expect(scroll.position.maxScrollExtent, 110);
    },
  );

  testWidgets('overview overlays only bands covered by the selected radio', (
    tester,
  ) async {
    addTearDown(() {
      for (final id in [1, 100, 101]) {
        DataBroker.clearDevice(id);
      }
    });
    await receiver.connect(
      const SdrTcpSource('localhost', 1234),
      sdrDefaultSettings,
    );
    await pumpTab(tester, size: const Size(900, 420));
    DataBroker.dispatch(
      deviceId: 1,
      name: 'ConnectedRadios',
      data: [
        {'DeviceId': 100, 'State': 'connected'},
        {'DeviceId': 101, 'State': 'connected'},
      ],
    );
    DataBroker.dispatch(
      deviceId: 100,
      name: 'FreqRanges',
      data: [
        {'lowHz': 136000000, 'highHz': 174000000, 'mod': 2},
      ],
    );
    DataBroker.dispatch(
      deviceId: 101,
      name: 'FreqRanges',
      data: [
        {'lowHz': 400000000, 'highHz': 470000000, 'mod': 2},
      ],
    );
    await tester.pump();
    final marineLegend = find.text('Marine');
    final frsLegend = find.text('FRS/GMRS');
    expect(find.text('136–174 MHz'), findsNothing);
    expect(find.text('2 m'), findsOneWidget);
    expect(marineLegend, findsOneWidget);
    expect(
      find.byTooltip('156.025–157.425 MHz\n160.625–162.025 MHz'),
      findsOneWidget,
    );
    expect(find.text('70 cm'), findsNothing);
    expect(find.text('Weather'), findsOneWidget);
    expect(overviewBand(162400000, 162550000), findsNothing);
    final base = tester.getRect(overviewBand(136000000, 174000000));
    Finder overlay(int low, int high) =>
        find.byKey(ValueKey(('sdr-band-overlay', (low: low, high: high))));
    Color overlayColor(int low, int high) => tester
        .widget<ColoredBox>(
          find.descendant(
            of: overlay(low, high),
            matching: find.byType(ColoredBox),
          ),
        )
        .color;
    void expectLegendSquare(Finder label, Color color) {
      final button = find.ancestor(
        of: label,
        matching: find.byWidgetPredicate((widget) => widget is TextButton),
      );
      final squares = tester.widgetList<Icon>(
        find.descendant(of: button, matching: find.byIcon(Icons.square)),
      );
      expect(squares.map((square) => square.color), [color]);
    }

    final weather = tester.getRect(overlay(162400000, 162550000));
    expect(
      weather.center.dx,
      closeTo(base.left + base.width * 26.475 / 38, 0.001),
    );
    expect(weather.top, base.top);
    expect(weather.height, lessThan(base.height));
    expect(
      tester.getRect(overlay(156025000, 157425000)).right,
      lessThan(tester.getRect(overlay(160625000, 162025000)).left),
    );
    final marineColor = overlayColor(156025000, 157425000);
    expect(overlayColor(160625000, 162025000), marineColor);
    expectLegendSquare(marineLegend, marineColor);
    expect(overlay(420000000, 450000000), findsNothing);
    expect(overlay(136000000, 137000000), findsOneWidget);

    final overviewColor = overlayColor(144000000, 148000000);
    final plot = find
        .descendant(
          of: find.byType(SdrSpectrum),
          matching: find.byType(CustomPaint),
        )
        .first;
    final size = tester.getSize(plot);
    final canvas = TestRecordingCanvas();
    tester.widget<CustomPaint>(plot).painter!.paint(canvas, size);
    final stripColors = [
      for (final call in canvas.invocations)
        if (call.invocation.memberName == #drawRect)
          if (call.invocation.positionalArguments case [
            final Rect rect,
            final Paint paint,
          ] when rect.width > size.width / 2 && rect.height == 18)
            paint.color,
    ];
    expect(
      stripColors,
      contains(isSameColorAs(Color.lerp(Colors.black, overviewColor, 0.5)!)),
    );

    await tester.tap(find.text('Airband'));
    await tester.pump();
    expect(receiver.tuning.last.frequency, 136500000);
    final tuneCount = receiver.tuning.length;
    await tester.tap(find.text('Airband'));
    await tester.pump();
    expect(receiver.tuning, hasLength(tuneCount));

    await tester.tap(marineLegend);
    await tester.pump();
    expect(receiver.tuning.last.frequency, 156800000);
    expect(
      tester.widget<SdrSpectrum>(find.byType(SdrSpectrum)).viewport.zoom,
      1,
    );
    await tester.tap(marineLegend);
    await tester.pump();
    expect(receiver.tuning.last.frequency, 161325000);
    await tester.tap(marineLegend);
    await tester.pump();
    expect(receiver.tuning.last.frequency, 156800000);

    await tester.tap(find.text('Weather'));
    await tester.pump();
    expect(receiver.tuning.last.frequency, 162475000);
    expect(
      tester.widget<SdrSpectrum>(find.byType(SdrSpectrum)).viewport.zoom,
      8,
    );
    expect(
      tester
          .widget<CustomPaint>(plot)
          .painter!
          .semanticsBuilder!(tester.getSize(plot))
          .map((slot) => slot.properties.label),
      unorderedEquals([for (var i = 1; i <= 7; i++) 'WX$i']),
    );

    DataBroker.dispatch(deviceId: 1, name: 'SelectedRadioDeviceId', data: 101);
    await tester.pump();
    expect(overviewBand(400000000, 470000000), findsOneWidget);
    expect(find.text('400–470 MHz'), findsNothing);
    expect(find.text('70 cm'), findsOneWidget);
    expect(find.text('Airband'), findsNothing);
    expect(find.text('Weather'), findsNothing);
    expect(frsLegend, findsOneWidget);
    expect(
      find.byTooltip('462.55–462.725 MHz\n467.55–467.725 MHz'),
      findsOneWidget,
    );
    expect(
      tester.getRect(overlay(462550000, 462725000)).right,
      lessThan(tester.getRect(overlay(467550000, 467725000)).left),
    );
    final frsColor = overlayColor(462550000, 462725000);
    expect(overlayColor(467550000, 467725000), frsColor);
    expectLegendSquare(frsLegend, frsColor);

    final uhfBase = tester.getRect(overviewBand(400000000, 470000000));
    await tester.tapAt(
      Offset(uhfBase.left + uhfBase.width * 62.5 / 70, uhfBase.center.dy),
    );
    await tester.pump();
    expect(receiver.tuning.last.frequency, 462500000);
    await tester.tap(frsLegend);
    await tester.pump();
    const channel4 = 462637500;
    final spectrum = find.byType(SdrSpectrum);
    SdrViewport viewport() => tester.widget<SdrSpectrum>(spectrum).viewport;
    expect(receiver.settings.frequency, 462500000);
    expect(receiver.settings.frequency + viewport().offsetHz, channel4);
    expect(viewport().zoom, 8);
    final channels = tester
        .widget<CustomPaint>(plot)
        .painter!
        .semanticsBuilder!(tester.getSize(plot));
    expect(
      channels.map((slot) => slot.properties.label),
      unorderedEquals([
        for (var i = 1; i <= 7; i++) '$i',
        for (var i = 15; i <= 22; i++) '$i',
      ]),
    );

    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pump();
    expect(viewport().zoom, 16);
    await tester.tap(frsLegend);
    await tester.pump();
    expect(receiver.tuning.last.frequency, 467637500);
    expect(viewport().zoom, 8);
    await tester.tap(frsLegend);
    await tester.pump();
    expect(receiver.tuning.last.frequency, channel4);

    DataBroker.dispatch(
      deviceId: 101,
      name: 'FreqRanges',
      data: [
        {'lowHz': 467550000, 'highHz': 467725000, 'mod': 2},
      ],
    );
    await tester.pump();
    expect(frsLegend, findsOneWidget);
    expect(find.byTooltip('467.55–467.725 MHz'), findsOneWidget);
    await tester.tap(frsLegend);
    await tester.pump();
    expect(receiver.tuning.last.frequency, 467637500);
    expect(viewport().zoom, 8);
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pump();
    final tuningCount = receiver.tuning.length;
    await tester.tap(frsLegend);
    await tester.pump();
    expect(viewport().zoom, 8);
    expect(receiver.tuning, hasLength(tuningCount));

    DataBroker.dispatch(
      deviceId: 101,
      name: 'FreqRanges',
      data: [
        {'lowHz': 463000000, 'highHz': 467000000, 'mod': 2},
      ],
    );
    await tester.pump();
    expect(frsLegend, findsNothing);

    DataBroker.dispatch(deviceId: 1, name: 'ConnectedRadios', data: []);
    await tester.pump();
    expect(find.text('Airband'), findsOneWidget);
    expect(find.text('2 m'), findsOneWidget);
    expect(marineLegend, findsOneWidget);
    expect(find.text('70 cm'), findsOneWidget);
    expect(find.text('Weather'), findsOneWidget);
    expect(frsLegend, findsOneWidget);
  });

  testWidgets('overview base colors follow radio mode with transmit priority', (
    tester,
  ) async {
    addTearDown(() {
      DataBroker.clearDevice(1);
      DataBroker.clearDevice(100);
    });
    await pumpTab(tester, size: const Size(900, 420));
    Color background(int low, int high) => tester
        .widget<ColoredBox>(
          find
              .descendant(
                of: overviewBand(low, high),
                matching: find.byType(ColoredBox),
              )
              .first,
        )
        .color;
    final disconnectedColors = [
      background(144000000, 148000000),
      background(162400000, 162550000),
      background(420000000, 450000000),
    ];

    DataBroker.dispatch(
      deviceId: 100,
      name: 'FreqRanges',
      data: [
        {'lowHz': 100000000, 'highHz': 200000000, 'mod': 0},
        {'lowHz': 136000000, 'highHz': 174000000, 'mod': 2},
        {'lowHz': 150000000, 'highHz': 160000000, 'mod': 1},
        {'lowHz': 220000000, 'highHz': 230000000, 'mod': 1},
      ],
    );
    DataBroker.dispatch(
      deviceId: 1,
      name: 'ConnectedRadios',
      data: [
        {'DeviceId': 100, 'State': 'connected'},
      ],
    );
    await tester.pump();

    final lowRx = tester.getRect(overviewBand(100000000, 136000000));
    final tx = tester.getRect(overviewBand(136000000, 174000000));
    final highRx = tester.getRect(overviewBand(174000000, 200000000));
    expect(tx.left, closeTo(lowRx.right, 0.001));
    expect(highRx.left, closeTo(tx.right, 0.001));
    expect(tx.width / lowRx.width, closeTo(38 / 36, 0.001));
    final fmRx = background(100000000, 136000000);
    final fmRxTx = background(136000000, 174000000);
    final amRx = background(220000000, 230000000);
    expect({amRx, fmRx, fmRxTx}, hasLength(3));
    expect(background(174000000, 200000000), fmRx);
    expect(disconnectedColors, everyElement(fmRx));
    expect(overviewBand(150000000, 160000000), findsNothing);
    expect(overviewBand(100000000, 200000000), findsNothing);
    expect(find.text('100–200 MHz'), findsNothing);
    expect(find.text('136–174 MHz'), findsNothing);
    expect(find.text('150–160 MHz'), findsNothing);
  });

  testWidgets('plots fit a short desktop window without scrolling', (
    tester,
  ) async {
    await pumpTab(tester, size: const Size(900, 360));

    final spectrum = find.byType(SdrSpectrum);
    final waterfallHint = find.text(
      'Connect an RTL-SDR dongle or an rtl_tcp server to start the waterfall.',
    );
    expect(tester.getSize(spectrum).height, lessThan(220));
    expect(
      tester.getTopLeft(waterfallHint).dy,
      greaterThan(tester.getBottomLeft(spectrum).dy),
    );
    expect(tester.getBottomLeft(waterfallHint).dy, lessThan(360));
    final connect = find.widgetWithText(OutlinedButton, 'Connect');
    expect(
      tester.getTopLeft(connect).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(waterfallHint).dy + 16),
    );
    expect(tester.getBottomLeft(connect).dy, lessThan(360));
    expect(
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .maxScrollExtent,
      0,
    );
    expect(find.byType(Scrollbar), findsNothing);
  });

  testWidgets(
    'browse Bluetooth channels offline and connect from the waterfall',
    (tester) async {
      await pumpTab(tester, size: const Size(900, 420));
      const radio = 100;
      addTearDown(() {
        DataBroker.clearDevice(radio);
        DataBroker.clearDevice(1);
      });
      DataBroker.dispatch(
        deviceId: radio,
        name: 'FreqRanges',
        data: [
          {'lowHz': 136000000, 'highHz': 174000000, 'mod': 2},
        ],
      );
      DataBroker.dispatch(
        deviceId: radio,
        name: 'Channels',
        data: [
          RadioChannelInfo(
            channelId: 1,
            name: 'Weather Radio',
            rxFreq: 162475000,
            txDisable: true,
          ).toJson(),
        ],
      );
      DataBroker.dispatch(
        deviceId: 1,
        name: 'ConnectedRadios',
        data: [
          {'DeviceId': radio},
        ],
      );
      await tester.pump();
      await tester.tap(find.text('Weather'));
      await tester.pump();
      expect(receiver.settings.frequency, 162475000);
      final spectrum = find.byType(SdrSpectrum);
      expect(tester.widget<SdrSpectrum>(spectrum).viewport.zoom, 8);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byTooltip('Zoom out'));
        await tester.pump();
      }
      expect(tester.widget<SdrSpectrum>(spectrum).viewport.zoom, 1);
      final plot = find
          .descendant(of: spectrum, matching: find.byType(CustomPaint))
          .first;
      final painter = tester.widget<CustomPaint>(plot).painter!;
      expect(
        painter.semanticsBuilder!(tester.getSize(plot)).map(
          (label) => label.properties.label,
        ),
        contains('Weather Radio'),
      );
      await tester.drag(spectrum, const Offset(-96, 0));
      await tester.pump();
      final offlineFrequency = receiver.settings.frequency;
      expect(offlineFrequency, greaterThan(162475000));
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pump();
      await tester.drag(spectrum, const Offset(96, 0));
      await tester.pump();
      final offlineViewport = tester.widget<SdrSpectrum>(spectrum).viewport;
      expect(offlineViewport.zoom, 2);
      expect(offlineViewport.offsetHz, lessThan(0));
      expect(receiver.settings.frequency, offlineFrequency);
      expect(receiver.status, SdrStatus.disconnected);
      expect(receiver.targets, isEmpty);

      final connect = find.widgetWithText(OutlinedButton, 'Connect');
      await tester.tap(connect);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Connect'));
      await tester.pumpAndSettle();
      expect(receiver.status, SdrStatus.connected);
      expect(receiver.settings.frequency, offlineFrequency);
      final connectedViewport = tester.widget<SdrSpectrum>(spectrum).viewport;
      expect(connectedViewport.zoom, offlineViewport.zoom);
      expect(connectedViewport.offsetHz, offlineViewport.offsetHz);
      expect(connect, findsNothing);
    },
  );

  testWidgets('settings stay bottom-left and zoom controls stay bottom-right', (
    tester,
  ) async {
    await pumpTab(tester);
    final tab = tester.getRect(find.byType(SdrTab));
    Rect buttonRect(IconData icon) =>
        tester.getRect(find.widgetWithIcon(IconButton, icon));
    final settings = buttonRect(Icons.settings);
    final zoomOut = buttonRect(Icons.zoom_out);
    final zoomIn = buttonRect(Icons.zoom_in);

    expect(settings.left, tab.left + 18);
    expect(zoomIn.right, tab.right - 18);
    expect(zoomOut.right, lessThan(zoomIn.left));
    for (final button in [settings, zoomOut, zoomIn]) {
      expect(button.bottom, tab.bottom - 18);
    }
  });

  testWidgets('buttons and mouse wheel share bounded frequency zoom', (
    tester,
  ) async {
    await pumpTab(tester, size: const Size(900, 420));
    final zoomIn = find.widgetWithIcon(IconButton, Icons.zoom_in);
    final zoomOut = find.widgetWithIcon(IconButton, Icons.zoom_out);
    final spectrum = find.byType(SdrSpectrum);
    int zoom() => tester.widget<SdrSpectrum>(spectrum).viewport.zoom;
    Future<void> wheel(double dy, Finder target) async {
      tester.binding.handlePointerEvent(
        PointerScrollEvent(
          position: tester.getCenter(target),
          scrollDelta: Offset(0, dy),
        ),
      );
      await tester.pump();
    }

    expect(tester.widget<IconButton>(zoomOut).onPressed, isNull);
    await tester.tap(zoomIn);
    await tester.pump();
    expect(zoom(), 2);

    await wheel(-120, spectrum);
    expect(zoom(), 4);
    final header = find.text('SDR - Disconnect');
    await wheel(-120, header);
    expect(zoom(), 8);
    await wheel(-120, spectrum);
    await wheel(-120, spectrum);
    expect(zoom(), 16);
    expect(tester.widget<IconButton>(zoomIn).onPressed, isNull);

    await tester.tap(zoomOut);
    await tester.pump();
    expect(zoom(), 8);
    for (var i = 0; i < 4; i++) {
      await wheel(120, spectrum);
    }
    expect(zoom(), 1);
    expect(tester.widget<IconButton>(zoomOut).onPressed, isNull);
  });

  testWidgets(
    'wheel zoom keeps the cursor frequency in view without retuning',
    (tester) async {
      await receiver.connect(
        const SdrTcpSource('localhost', 1234),
        sdrDefaultSettings,
      );
      await pumpTab(tester, size: const Size(900, 420));
      final spectrum = find.byType(SdrSpectrum);
      final plot = tester.getRect(spectrum);
      final settings = receiver.settings;
      SdrViewport viewport() => tester.widget<SdrSpectrum>(spectrum).viewport;
      double frequencyAt(double fraction) =>
          settings.frequency +
          viewport().offsetHz +
          (fraction - 0.5) * settings.sampleRate / viewport().zoom;

      Future<void> wheel(double dy, double fraction, double y) async {
        tester.binding.handlePointerEvent(
          PointerScrollEvent(
            position: Offset(plot.left + plot.width * fraction, y),
            scrollDelta: Offset(0, dy),
          ),
        );
        await tester.pump();
      }

      const right = 0.875;
      const left = 0.125;
      final waterfallY = plot.bottom + 24;
      final rightFrequency = frequencyAt(right);
      await wheel(-120, right, plot.center.dy);
      expect(viewport().zoom, 2);
      expect(frequencyAt(right), closeTo(rightFrequency, 0.01));

      final leftFrequency = frequencyAt(left);
      await wheel(-120, left, waterfallY);
      expect(viewport().zoom, 4);
      expect(frequencyAt(left), closeTo(leftFrequency, 0.01));
      await wheel(120, left, waterfallY);
      expect(viewport().zoom, 2);
      expect(frequencyAt(left), closeTo(leftFrequency, 0.01));

      await wheel(-120, right, plot.center.dy);
      await wheel(120, left, waterfallY);
      expect(viewport().zoom, 2);
      expect(viewport().offsetHz, settings.sampleRate / 4);
      expect(receiver.settings, settings);
      expect(receiver.tuning, isEmpty);
    },
  );

  testWidgets('drag pans locally and retunes only beyond the capture edge', (
    tester,
  ) async {
    await receiver.connect(
      const SdrTcpSource('localhost', 1234),
      sdrDefaultSettings,
    );
    await pumpTab(tester, size: const Size(1200, 620));
    final spectrum = find.byType(SdrSpectrum);
    final width = tester.getSize(spectrum).width;
    double pan() => tester.widget<SdrSpectrum>(spectrum).viewport.offsetHz;
    Future<TestGesture> startDrag() async {
      final gesture = await tester.startGesture(
        tester.getCenter(spectrum),
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveBy(const Offset(-24, 0));
      await tester.pump();
      return gesture;
    }

    await tester.tap(find.widgetWithIcon(IconButton, Icons.zoom_in));
    await tester.pump();
    final local = await startDrag();
    final initialPan = pan();
    await local.moveBy(Offset(-width / 4, 0));
    await local.up();
    await tester.pump();
    final localPan = initialPan + 256000;
    expect(pan(), closeTo(localPan, 1));
    expect(receiver.tuning, isEmpty);

    final cancelled = await startDrag();
    await cancelled.moveBy(Offset(-width / 2, 0));
    await cancelled.cancel();
    await tester.pump();
    expect(pan(), closeTo(localPan, 1));
    expect(receiver.tuning, isEmpty);

    final edge = await startDrag();
    final edgeStart = pan();
    await edge.moveBy(Offset(-width / 2, 0));
    await tester.pump();
    expect(pan(), closeTo(edgeStart + 512000, 1));
    expect(receiver.tuning, isEmpty);
    await edge.up();
    await tester.pump();
    final tuned = sdrDefaultSettings.frequency + edgeStart.round();
    expect(receiver.tuning.single.frequency, tuned);
    expect(pan(), closeTo(512000, 1));

    await tester.tap(find.widgetWithIcon(IconButton, Icons.zoom_out));
    await tester.pump();
    expect(pan(), 0);

    final trace = find
        .descendant(of: spectrum, matching: find.byType(CustomPaint))
        .at(1);
    Path? traceFill() {
      final canvas = TestRecordingCanvas();
      tester
          .widget<CustomPaint>(trace)
          .painter!
          .paint(canvas, tester.getSize(trace));
      final paths = canvas.invocations.where(
        (call) => call.invocation.memberName == #drawPath,
      );
      return paths.isEmpty
          ? null
          : paths.first.invocation.positionalArguments.first as Path;
    }

    receiver.waterfallRows.add(Uint8List(sdrFftSize)..[sdrFftSize ~/ 2] = 255);
    await tester.pump();
    final peak = Offset(width * (0.5 + 0.5 / sdrFftSize), 10);
    expect(traceFill()!.contains(peak), isTrue);

    final full = await tester.startGesture(
      tester.getCenter(spectrum),
      kind: PointerDeviceKind.mouse,
    );
    await full.moveBy(Offset(width / 8, 0));
    await tester.pump();
    expect(traceFill()!.contains(peak + Offset(width / 8, 0)), isTrue);
    expect(traceFill()!.contains(peak), isFalse);
    expect(receiver.tuning, hasLength(1));

    await full.moveBy(Offset(width, 0));
    await tester.pump();
    expect(traceFill(), isNull);
    expect(receiver.tuning, hasLength(1));

    await full.moveBy(Offset(-width, 0));
    await full.up();
    await tester.pump();
    expect(receiver.tuning, hasLength(2));
    expect(receiver.settings.frequency, tuned - 256000);
    expect(pan(), 0);
  });

  testWidgets('spectrum pan skips radio range gaps and stops at both ends', (
    tester,
  ) async {
    const low = 144800000;
    const lowerEnd = 145100000;
    const upperStart = 146000000;
    const high = 146400000;
    addTearDown(() {
      DataBroker.clearDevice(1);
      DataBroker.clearDevice(100);
    });
    DataBroker.dispatch(
      deviceId: 1,
      name: 'ConnectedRadios',
      data: [
        {'DeviceId': 100, 'State': 'connected'},
      ],
    );
    DataBroker.dispatch(
      deviceId: 100,
      name: 'FreqRanges',
      data: [
        {'lowHz': upperStart, 'highHz': high, 'mod': 2},
        {'lowHz': low, 'highHz': lowerEnd, 'mod': 0},
      ],
    );
    await receiver.connect(
      const SdrTcpSource('localhost', 1234),
      sdrDefaultSettings,
    );
    await pumpTab(tester, size: const Size(1200, 620));
    await tester.tap(find.widgetWithIcon(IconButton, Icons.zoom_in));
    await tester.pump();

    final spectrum = find.byType(SdrSpectrum);
    final width = tester.getSize(spectrum).width;
    double centerFrequency() =>
        receiver.settings.frequency +
        tester.widget<SdrSpectrum>(spectrum).viewport.offsetHz;
    Future<TestGesture> startDrag() async {
      final gesture = await tester.startGesture(
        tester.getCenter(spectrum),
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveBy(const Offset(-24, 0));
      return gesture;
    }

    final drag = await startDrag();
    await drag.moveBy(Offset(-width / 4, 0));
    await tester.pump();
    expect(centerFrequency(), upperStart);
    await drag.moveBy(Offset(-width / 2, 0));
    await tester.pump();
    expect(centerFrequency(), high);
    await drag.moveBy(Offset(width / 2, 0));
    await tester.pump();
    expect(centerFrequency(), lowerEnd);
    await drag.moveBy(Offset(width / 2, 0));
    await tester.pump();
    expect(centerFrequency(), low);
    expect(receiver.tuning, isEmpty);
    await drag.cancel();
    await tester.pump();
    expect(centerFrequency(), sdrDefaultSettings.frequency);
    expect(receiver.tuning, isEmpty);

    final jump = await startDrag();
    await jump.moveBy(Offset(-width / 4, 0));
    await tester.pump();
    expect(centerFrequency(), upperStart);
    expect(receiver.tuning, isEmpty);
    await jump.up();
    await tester.pump();
    expect(receiver.tuning.single.frequency, upperStart);
    expect(centerFrequency(), upperStart);
  });

  testWidgets('SDR settings are available from the gear and tab menu', (
    tester,
  ) async {
    const tunedFrequency = 146520000;
    await receiver.connect(const SdrTcpSource('localhost', 1234), (
      frequency: tunedFrequency,
      sampleRate: sdrDefaultSettings.sampleRate,
      gain: sdrDefaultSettings.gain,
      ppm: sdrDefaultSettings.ppm,
      digitalAgc: sdrDefaultSettings.digitalAgc,
    ));
    await pumpTab(tester, size: const Size(900, 420));
    expect(find.byType(TextFormField), findsNothing);
    expect(find.byType(DropdownButtonFormField<int>), findsNothing);

    await tester.tap(find.byTooltip('SDR Settings'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AlertDialog, 'SDR Settings'), findsOneWidget);
    expect(field('Center frequency (MHz)'), findsNothing);
    expect(find.byType(DropdownButtonFormField<int>), findsOneWidget);
    final correction = field('Correction (PPM)');
    await tester.enterText(correction, '1001');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid value.'), findsOneWidget);
    expect(receiver.tuning, isEmpty);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(receiver.tuning, isEmpty);

    await tester.tap(tabMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('SDR Settings'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(correction).controller!.text, '0');
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1.024 MS/s').last);
    await tester.pumpAndSettle();
    await tester.enterText(correction, '-25');
    await tester.tap(find.text('Manual tuner gain'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Gain (dB)'), '12.5');
    final digitalAgc = find.text('Digital AGC');
    await tester.ensureVisible(digitalAgc);
    await tester.pumpAndSettle();
    await tester.tap(digitalAgc);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(receiver.tuning.single, (
      frequency: tunedFrequency,
      sampleRate: 1024000,
      gain: 125,
      ppm: -25,
      digitalAgc: true,
    ));
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(TextFormField), findsNothing);
  });

  testWidgets('settings applied offline are used for the next connection', (
    tester,
  ) async {
    await pumpTab(tester, size: const Size(900, 420));
    await tester.tap(find.byTooltip('SDR Settings'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Correction (PPM)'), '15');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(receiver.tuning, isEmpty);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Connect'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Connect'));
    await tester.pumpAndSettle();
    expect(receiver.status, SdrStatus.connected);
    expect(receiver.settings.ppm, 15);
    expect(receiver.settings.frequency, sdrDefaultSettings.frequency);
  });

  final waterfall = find.byKey(const ValueKey('sdr-waterfall'));

  Future<void> updateWaterfall(WidgetTester tester, VoidCallback update) async {
    var ready = false;
    receiver.onRequestRow = () => ready = true;
    update();
    for (var i = 0; !ready && i < 100; i++) {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }
    receiver.onRequestRow = null;
    expect(ready, isTrue, reason: 'the waterfall should request another row');
    await tester.pump();
  }

  List<({ui.Image image, Rect source, Rect destination})> waterfallSlices(
    WidgetTester tester,
  ) {
    final painter = tester.widget<CustomPaint>(waterfall).painter!;
    final canvas = TestRecordingCanvas();
    painter.paint(canvas, tester.getSize(waterfall));
    return [
      for (final call in canvas.invocations)
        if (call.invocation.memberName == #drawImageRect)
          (
            image: call.invocation.positionalArguments[0] as ui.Image,
            source: call.invocation.positionalArguments[1] as Rect,
            destination: call.invocation.positionalArguments[2] as Rect,
          ),
    ];
  }

  testWidgets(
    'waterfall updates one image and scrolls across tile boundaries',
    (tester) async {
      await receiver.connect(
        const SdrTcpSource('localhost', 1234),
        sdrDefaultSettings,
      );
      await pumpTab(tester, size: const Size(900, 420));
      Future<void> addRows(int count) => updateWaterfall(tester, () {
        for (var i = 0; i < count; i++) {
          receiver.waterfallRows.add(Uint8List(sdrFftSize));
        }
      });

      await addRows(32);
      final firstTile = waterfallSlices(tester).single.image;
      await addRows(1);
      final atBoundary = waterfallSlices(tester);
      final rowHeight = tester.getSize(waterfall).height / 256;
      expect(atBoundary.first.image.height, 32);
      expect(atBoundary.first.source.top, 31);
      expect(atBoundary.first.destination.bottom, closeTo(rowHeight, 0.001));
      expect(atBoundary.last.image, same(firstTile));

      await addRows(1);
      final updated = waterfallSlices(tester);
      expect(updated.first.image, isNot(same(atBoundary.first.image)));
      expect(updated.last.image, same(firstTile));
      expect(updated.last.destination.top, closeTo(2 * rowHeight, 0.001));

      await addRows(223); // Wrap the 256-row ring and replace the oldest row.
      final wrapped = waterfallSlices(tester);
      expect(wrapped.first.source.top, 31);
      expect(wrapped.first.image, same(wrapped.last.image));
      expect(wrapped.last.source.bottom, 31);
      expect(wrapped.last.destination.bottom, tester.getSize(waterfall).height);
      for (var i = 1; i < wrapped.length; i++) {
        expect(wrapped[i - 1].destination.bottom, wrapped[i].destination.top);
      }
    },
  );

  testWidgets('retuning keeps waterfall history until disconnect', (
    tester,
  ) async {
    await receiver.connect(
      const SdrTcpSource('localhost', 1234),
      sdrDefaultSettings,
    );
    await pumpTab(tester, size: const Size(900, 420));
    final hint = find.text(
      'Connect an RTL-SDR dongle or an rtl_tcp server to start the waterfall.',
    );
    await updateWaterfall(tester, () {
      for (var i = 0; i < 33; i++) {
        receiver.waterfallRows.add(Uint8List(sdrFftSize)..fillRange(0, 8, 255));
      }
    });
    final before = waterfallSlices(tester);
    expect(before, hasLength(2));

    const settings = sdrDefaultSettings;
    await updateWaterfall(tester, () {
      receiver.configure((
        frequency: settings.frequency - 100000,
        sampleRate: settings.sampleRate,
        gain: settings.gain,
        ppm: settings.ppm,
        digitalAgc: settings.digitalAgc,
      ));
    });
    final after = waterfallSlices(tester);
    expect(after, hasLength(before.length));
    for (var i = 0; i < before.length; i++) {
      expect(after[i].image, isNot(same(before[i].image)));
      expect(after[i].destination, before[i].destination);
    }

    receiver.disconnect();
    await tester.pump();
    expect(waterfall, findsNothing);
    expect(hint, findsOneWidget);
  });

  /// Shows [channels] for a connected radio and returns each channel label's
  /// reported rect plus a frequency-to-x mapping matching the painter.
  Future<({Map<String, Rect> labels, double Function(num) x})> showChannels(
    WidgetTester tester,
    List<RadioChannelInfo> channels,
  ) async {
    const radio = 100;
    addTearDown(() {
      DataBroker.clearDevice(radio);
      DataBroker.clearDevice(1);
    });
    await pumpTab(tester, size: const Size(900, 420));
    DataBroker.dispatch(
      deviceId: radio,
      name: 'Channels',
      data: [for (final channel in channels) channel.toJson()],
    );
    DataBroker.dispatch(
      deviceId: 1,
      name: 'ConnectedRadios',
      data: [
        {'DeviceId': radio},
      ],
    );
    await tester.pumpAndSettle();

    final plot = find
        .descendant(
          of: find.byType(SdrSpectrum),
          matching: find.byType(CustomPaint),
        )
        .first;
    final size = tester.getSize(plot);
    final painter = tester.widget<CustomPaint>(plot).painter!;
    const settings = sdrDefaultSettings;
    final low = settings.frequency - settings.sampleRate / 2;
    return (
      labels: {
        for (final label in painter.semanticsBuilder!(size))
          label.properties.label!: label.rect,
      },
      x: (num hz) =>
          ((hz - low) / settings.sampleRate + 0.5 / sdrFftSize) * size.width,
    );
  }

  testWidgets(
    'spectrum channel strip stays visible without in-range channels',
    (tester) async {
      final result = await showChannels(tester, [
        RadioChannelInfo(
          channelId: 1,
          name: 'Edge',
          rxFreq: 144250000,
          txFreq: 144250000,
        ),
      ]);
      final plot = find
          .descendant(
            of: find.byType(SdrSpectrum),
            matching: find.byType(CustomPaint),
          )
          .first;
      final size = tester.getSize(plot);
      final lane = result.labels['Edge']!;
      final strip = Rect.fromLTRB(0, lane.top, size.width, lane.bottom);
      CustomPainter painter() => tester.widget<CustomPaint>(plot).painter!;
      void expectStrip() {
        final canvas = TestRecordingCanvas();
        painter().paint(canvas, size);
        final fills = [
          for (final call in canvas.invocations)
            if (call.invocation.memberName == #drawRect)
              if (call.invocation.positionalArguments case [
                final Rect rect,
                final Paint paint,
              ] when rect == strip)
                paint.color,
        ];
        expect(fills, contains(isSameColorAs(const Color(0xFF171D1E))));
      }

      expectStrip();

      await tester.tap(find.widgetWithIcon(IconButton, Icons.zoom_in));
      await tester.pump();

      expect(painter().semanticsBuilder!(size), isEmpty);
      expectStrip();
    },
  );

  testWidgets(
    'Bluetooth channel labels sit beside their markers with TX/RX names',
    (tester) async {
      final result = await showChannels(tester, [
        RadioChannelInfo(
          channelId: 1,
          name: 'Repeater',
          rxFreq: 145250000,
          txFreq: 144650000,
        ),
        RadioChannelInfo(
          channelId: 2,
          name: 'Simplex',
          rxFreq: 145650000,
          txFreq: 145650000,
        ),
        RadioChannelInfo(
          channelId: 3,
          name: 'Monitor',
          rxFreq: 144250000,
          txFreq: 144500000,
          txDisable: true,
        ),
      ]);
      final labels = result.labels;
      expect(
        labels.keys,
        unorderedEquals(['Repeater TX', 'Repeater RX', 'Simplex', 'Monitor']),
      );
      // Each label (text + triangle) ends just left of its marker.
      for (final (name, hz) in [
        ('Repeater TX', 144650000),
        ('Repeater RX', 145250000),
        ('Simplex', 145650000),
        ('Monitor', 144250000),
      ]) {
        expect(labels[name]!.right, closeTo(result.x(hz - 6250) - 2, 0.01));
        expect(labels[name]!.width, greaterThan(20));
      }

      await tester.tap(find.widgetWithIcon(IconButton, Icons.zoom_in));
      await tester.pump();
      final plot = find
          .descendant(
            of: find.byType(SdrSpectrum),
            matching: find.byType(CustomPaint),
          )
          .first;
      final size = tester.getSize(plot);
      final painter = tester.widget<CustomPaint>(plot).painter!;
      final zoomedLabels = {
        for (final label in painter.semanticsBuilder!(size))
          label.properties.label!: label.rect,
      };
      expect(
        zoomedLabels.keys,
        unorderedEquals(['Repeater TX', 'Repeater RX']),
      );
      expect(
        zoomedLabels['Repeater RX']!.right - zoomedLabels['Repeater TX']!.right,
        closeTo(
          size.width * 600000 / (sdrDefaultSettings.sampleRate / 2),
          0.01,
        ),
      );
    },
  );

  testWidgets(
    'saved SDR FM channels have named receive-only spectrum markers',
    (tester) async {
      const frequency = 145350000;
      final result = await showChannels(tester, [
        RadioChannelInfo(
          channelId: 1,
          name: 'Bluetooth',
          rxFreq: 144650000,
          txFreq: 144650000,
        ),
      ]);
      final plots = find.descendant(
        of: find.byType(SdrSpectrum),
        matching: find.byType(CustomPaint),
      );
      final previous = tester.widget<CustomPaint>(plots.first).painter!;

      SdrFmChannel channel(
        int id,
        int hz,
        String name, {
        bool enabled = true,
      }) => SdrFmChannel(
        id: id,
        frequency: hz,
        name: name,
        wide: true,
        usage: SdrFmUsage.aprs,
        squelch: 0,
        enabled: enabled,
      );
      await receiver.saveFmChannels([
        channel(1, frequency, 'Local APRS'),
        channel(2, 433900000, 'Outside view'),
      ]);
      await tester.pump();

      final painter = tester.widget<CustomPaint>(plots.first).painter!;
      expect(painter.shouldRepaint(previous), isTrue);
      final labels = {
        for (final label in painter.semanticsBuilder!(
          tester.getSize(plots.first),
        ))
          label.properties.label: label,
      };
      expect(labels.keys, unorderedEquals(['Bluetooth', 'Local APRS']));
      final label = labels['Local APRS']!;
      expect(label.rect.right, closeTo(result.x(frequency - 12500) - 2, 0.01));
      expect(label.properties.onTap, isNull);
      expect(labels['Bluetooth']!.properties.onTap, isNotNull);

      final canvas = TestRecordingCanvas();
      tester
          .widget<CustomPaint>(plots.last)
          .painter!
          .paint(canvas, tester.getSize(plots.last));
      final triangle = canvas.invocations
          .map((call) => call.invocation)
          .where((call) => call.memberName == #drawPath)
          .map((call) => call.positionalArguments.first as Path)
          .single;
      expect(triangle.contains(Offset(result.x(frequency), 6)), isTrue);
      expect(
        triangle.getBounds().left,
        closeTo(result.x(frequency - 12500), 0.01),
      );
      expect(
        triangle.getBounds().right,
        closeTo(result.x(frequency + 12500), 0.01),
      );

      await receiver.saveFmChannels([
        channel(1, frequency, 'Local APRS', enabled: false),
      ]);
      await tester.pump();

      final disabledOverlay = TestRecordingCanvas();
      tester
          .widget<CustomPaint>(plots.last)
          .painter!
          .paint(disabledOverlay, tester.getSize(plots.last));
      expect(
        disabledOverlay.invocations.where(
          (call) => call.invocation.memberName == #drawPath,
        ),
        isEmpty,
      );
      final disabledPainter = tester.widget<CustomPaint>(plots.first).painter!;
      expect(
        disabledPainter.semanticsBuilder!(tester.getSize(plots.first)).map(
          (label) => label.properties.label,
        ),
        contains('Local APRS'),
      );
    },
  );

  testWidgets('VFO selections mark RX in white and split TX in light gray', (
    tester,
  ) async {
    const rxA = 144650000;
    const txA = 145250000;
    const rxB = 145650000;
    const rxOnly = 144250000;
    const disabledTx = 144500000;
    final result = await showChannels(tester, [
      RadioChannelInfo(
        channelId: 1,
        name: 'Repeater',
        rxFreq: rxA,
        txFreq: txA,
      ),
      RadioChannelInfo(
        channelId: 2,
        name: 'Simplex',
        rxFreq: rxB,
        txFreq: rxB,
        bandwidth: RadioBandwidthType.wide,
      ),
      RadioChannelInfo(
        channelId: 3,
        name: 'Monitor',
        rxFreq: rxOnly,
        txFreq: disabledTx,
        txDisable: true,
      ),
    ]);
    final plot = find
        .descendant(
          of: find.byType(SdrSpectrum),
          matching: find.byType(CustomPaint),
        )
        .last;
    ({Rect bounds, Color color})? triangleAt(int frequency) {
      final x = result.x(frequency);
      final canvas = TestRecordingCanvas();
      tester
          .widget<CustomPaint>(plot)
          .painter!
          .paint(canvas, tester.getSize(plot));
      for (final call in canvas.invocations) {
        final invocation = call.invocation;
        if (invocation.memberName != #drawPath) continue;
        final [Path path, Paint paint] = invocation.positionalArguments;
        if (path.contains(Offset(x, 6))) {
          return (bounds: path.getBounds(), color: paint.color);
        }
      }
      return null;
    }

    void select(int a, int b) {
      DataBroker.dispatch(
        deviceId: 100,
        name: 'Settings',
        data: {'channelA': a, 'channelB': b},
      );
    }

    expect(triangleAt(rxA), isNull);
    expect(triangleAt(txA), isNull);
    select(1, 2);
    await tester.pump();
    for (final (frequency, halfWidth, color) in [
      (rxA, 6250, Colors.white),
      (txA, 6250, const Color(0xFFD3D3D3)),
      (rxB, 12500, Colors.white),
    ]) {
      final triangle = triangleAt(frequency)!;
      final bounds = triangle.bounds;
      expect(triangle.color, isSameColorAs(color));
      expect(bounds.left, closeTo(result.x(frequency - halfWidth), 0.01));
      expect(bounds.right, closeTo(result.x(frequency + halfWidth), 0.01));
    }

    select(2, 3);
    await tester.pump();
    expect(triangleAt(rxA), isNull);
    expect(triangleAt(txA), isNull);
    expect(triangleAt(rxOnly)?.color, isSameColorAs(Colors.white));
    expect(triangleAt(disabledTx), isNull);
  });

  testWidgets('crowded channel labels move right or hide without overlap', (
    tester,
  ) async {
    final result = await showChannels(tester, [
      for (final (id, name, hz) in [
        (1, 'Alpha', 145000000),
        (2, 'Bravo', 145012500),
        (3, 'Charlie', 145025000),
      ])
        RadioChannelInfo(channelId: id, name: name, rxFreq: hz, txFreq: hz),
    ]);
    final labels = result.labels;
    final x = result.x;
    expect(labels['Alpha']!.right, closeTo(x(145000000 - 6250) - 2, 0.01));
    expect(labels['Charlie']!.left, closeTo(x(145025000 + 6250) + 2, 0.01));
    // No room on either side: only the marker remains, keeping its name for
    // accessibility.
    expect(labels['Bravo']!.left, closeTo(x(145012500 - 6250), 0.01));
    expect(labels['Bravo']!.right, closeTo(x(145012500 + 6250), 0.01));
    expect(labels['Alpha']!.overlaps(labels['Charlie']!), isFalse);
  });

  testWidgets('frequency mode toggles the selected radio and tracks its slot', (
    tester,
  ) async {
    const selected = 101;
    const presetHz = 144300000;
    final result = await showChannels(tester, [
      RadioChannelInfo(channelId: 0, rxFreq: 145000000),
    ]);
    addTearDown(() => DataBroker.clearDevice(selected));
    void publish(String name, Object? data, {int deviceId = selected}) {
      DataBroker.dispatch(deviceId: deviceId, name: name, data: data);
    }

    publish('ConnectedRadios', [
      {'DeviceId': 100},
      {'DeviceId': selected},
    ], deviceId: 1);
    publish('SelectedRadioDeviceId', selected, deviceId: 1);
    publish('Channels', [
      RadioChannelInfo(
        channelId: 0,
        rxFreq: presetHz,
        txFreq: 144900000,
        bandwidth: RadioBandwidthType.wide,
      ).toJson(),
    ]);
    publish('Settings', {'channelA': 0});
    final requests = <(int, String, Object?)>[];
    final client = DataBrokerClient();
    addTearDown(client.dispose);
    client.subscribeMultiple(
      deviceId: DataBroker.allDevices,
      names: ['VfoTune', 'VfoExit'],
      callback: (id, name, data) => requests.add((id, name, data)),
    );
    await tester.pumpAndSettle();

    final enter = find.byTooltip('Frequency Mode');
    expect(
      tester.getCenter(enter).dx,
      greaterThan(
        tester.getCenter(find.widgetWithIcon(IconButton, Icons.settings)).dx,
      ),
    );
    await tester.tap(enter);
    final (deviceId, command, payload) = requests.single;
    expect((deviceId, command), (selected, 'VfoTune'));
    expect(payload, {'freqHz': presetHz, 'am': false, 'wide': true});

    final plot = find
        .descendant(
          of: find.byType(SdrSpectrum),
          matching: find.byType(CustomPaint),
        )
        .first;
    Rect? vfoLabel() => tester
        .widget<CustomPaint>(plot)
        .painter!
        .semanticsBuilder!(tester.getSize(plot))
        .where((entry) => entry.properties.label == 'VFO')
        .firstOrNull
        ?.rect;
    void reportFrequency(int hz) {
      publish('VfoChannels', [
        RadioChannelInfo(channelId: 252, rxFreq: hz, txFreq: hz).toJson(),
      ]);
    }

    reportFrequency(145200000);
    await tester.pump();
    expect(vfoLabel(), isNull); // A saved slot is not an active VFO.
    publish('Settings', {'channelA': 252});
    await tester.pumpAndSettle();
    final initialLabel = vfoLabel()!;
    reportFrequency(145500000);
    await tester.pump();
    expect(
      vfoLabel()!.center.dx - initialLabel.center.dx,
      closeTo(result.x(145500000) - result.x(145200000), 0.01),
    );

    await tester.tap(find.byTooltip('Exit Frequency Mode'));
    expect(requests.last, (selected, 'VfoExit', null));
    publish('Settings', {'channelA': 0});
    await tester.pump();
    expect(vfoLabel(), isNull);
    expect(enter, findsOneWidget);
  });

  testWidgets('VFO tracks the SDR center on release and switches modulation', (
    tester,
  ) async {
    const id = 100;
    const slot = 252;
    const fm = 146000000;
    const am = 145000000;
    addTearDown(() {
      DataBroker.clearDevice(id);
      DataBroker.clearDevice(1);
    });
    void report(String name, Object? data) =>
        DataBroker.dispatch(deviceId: id, name: name, data: data);
    void reportVfo(int frequency, RadioModulationType modulation) =>
        report('VfoChannels', [
          RadioChannelInfo(
            channelId: slot,
            rxFreq: frequency,
            rxMod: modulation,
            bandwidth: RadioBandwidthType.wide,
          ).toJson(),
        ]);
    DataBroker.dispatch(
      deviceId: 1,
      name: 'ConnectedRadios',
      data: [
        {'DeviceId': id},
      ],
    );
    report('Info', {'channelCount': 16});
    report('FreqRanges', [
      {'lowHz': 144000000, 'highHz': am, 'mod': 1},
      {'lowHz': fm, 'highHz': 147000000, 'mod': 2},
    ]);
    report('Settings', {'channelA': 0});
    reportVfo(fm, RadioModulationType.fm);
    final requests = <Object?>[];
    final client = DataBrokerClient();
    addTearDown(client.dispose);
    client.subscribe(
      deviceId: id,
      name: 'VfoTune',
      callback: (_, _, payload) => requests.add(payload),
    );
    await receiver.connect(
      const SdrTcpSource('localhost', 1234),
      sdrDefaultSettings,
    );
    await pumpTab(tester, size: const Size(1200, 620));
    final button = find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == 'Track SDR Center',
    );
    final spectrum = find.byType(SdrSpectrum);
    expect(button, findsNothing);
    report('Settings', {'channelA': slot});
    await tester.pump();
    expect(
      tester.getCenter(button).dx,
      greaterThan(tester.getCenter(find.byTooltip('Exit Frequency Mode')).dx),
    );
    await tester.tap(button);
    await tester.pump();
    expect(tester.widget<IconButton>(button).isSelected, isTrue);
    expect(receiver.settings.frequency, fm);
    expect(requests, isEmpty);
    final fmReadout = find.text('146.000 MHz');
    final amReadout = find.text('145.000 MHz');
    final readoutStyle = tester.widget<Text>(fmReadout).style!;
    expect(readoutStyle.fontSize, 22);
    expect(readoutStyle.fontWeight, FontWeight.w400);
    final spectrumRect = tester.getRect(spectrum);
    expect(
      tester.getTopRight(fmReadout).dx,
      greaterThan(spectrumRect.center.dx),
    );
    expect(
      tester.getTopRight(fmReadout).dy,
      closeTo(spectrumRect.bottom + 8, 1),
    );

    final width = tester.getSize(spectrum).width;
    Future<TestGesture> drag(double dx) async {
      final gesture = await tester.startGesture(
        tester.getCenter(spectrum),
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveBy(Offset(dx, 0));
      await tester.pump();
      return gesture;
    }

    final toAm = await drag(width / 8);
    expect(receiver.settings.frequency, fm);
    expect(requests, isEmpty);
    expect(amReadout, findsOneWidget);
    expect(fmReadout, findsNothing);
    await toAm.up();
    await tester.pump();
    expect(receiver.settings.frequency, am);
    expect(requests.single, {
      'freqHz': am,
      'am': true,
      'wide': true,
      'activeSlot': slot,
    });
    reportVfo(am, RadioModulationType.am);
    await tester.pump();
    expect(amReadout, findsOneWidget);

    await pumpTab(
      tester,
      size: const Size(1200, 620),
      adjacentRadioDeviceId: id,
    );
    expect(amReadout, findsNothing);

    final toFm = await drag(-width / 8);
    expect(fmReadout, findsOneWidget);
    await toFm.up();
    await tester.pump();
    expect(receiver.settings.frequency, fm);
    expect(requests.last, {
      'freqHz': fm,
      'am': false,
      'wide': true,
      'activeSlot': slot,
    });
    expect(requests, hasLength(2));
    reportVfo(fm, RadioModulationType.fm);
    await tester.pump();
    expect(fmReadout, findsNothing);

    await tester.tap(button);
    await tester.pump();
    expect(tester.widget<IconButton>(button).isSelected, isFalse);
    final untracked = await drag(width / 8);
    await untracked.up();
    await tester.pump();
    expect(receiver.settings.frequency, am);
    expect(requests, hasLength(2));

    await tester.tap(button);
    await tester.pump();
    expect(receiver.settings.frequency, fm);
    report('Settings', {'channelA': 0});
    await tester.pump();
    expect(button, findsNothing);
    report('Settings', {'channelA': slot});
    await tester.pump();
    expect(tester.widget<IconButton>(button).isSelected, isFalse);
  });

  testWidgets('channel tap selects; right-click also works above a marker', (
    tester,
  ) async {
    final result = await showChannels(tester, [
      for (final (id, name, hz) in [
        (4, 'Alpha', 145000000),
        (7, 'Charlie', 145500000),
      ])
        RadioChannelInfo(channelId: id, name: name, rxFreq: hz, txFreq: hz),
    ]);
    final requests = <(int, String, Object?)>[];
    final client = DataBrokerClient();
    addTearDown(client.dispose);
    for (final name in ['ChannelChangeVfoA', 'ChannelChangeVfoB']) {
      client.subscribe(
        deviceId: DataBroker.allDevices,
        name: name,
        callback: (deviceId, name, data) =>
            requests.add((deviceId, name, data)),
      );
    }
    final origin = tester.getTopLeft(find.byType(SdrSpectrum));
    final alphaLabel =
        origin + result.labels['Alpha']!.centerLeft.translate(2, 0);
    final charlieBlock =
        origin +
        Offset(result.x(145500000), result.labels['Charlie']!.center.dy);
    final aboveCharlie = origin + Offset(result.x(145500000), 20);

    await tester.tapAt(alphaLabel);
    await tester.tapAt(charlieBlock);
    // Above the channel lane: no selection.
    await tester.tapAt(origin + Offset(result.x(145000000), 20));
    await tester.pump(kDoubleTapTimeout);

    expect(requests, [
      (100, 'ChannelChangeVfoA', 4),
      (100, 'ChannelChangeVfoA', 7),
    ]);
    requests.clear();

    // Right-click offers both VFOs.
    await tester.tapAt(
      alphaLabel,
      buttons: kSecondaryButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(requests, isEmpty);
    await tester.tap(find.text('Set VFO B'));
    await tester.pumpAndSettle();
    await tester.tapAt(
      aboveCharlie,
      buttons: kSecondaryButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set VFO A'));
    await tester.pumpAndSettle();
    // The label alone doesn't extend upwards into the graph.
    await tester.tapAt(
      Offset(alphaLabel.dx, aboveCharlie.dy),
      buttons: kSecondaryButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(find.text('Set VFO A'), findsNothing);

    expect(requests, [
      (100, 'ChannelChangeVfoB', 4),
      (100, 'ChannelChangeVfoA', 7),
    ]);
  });

  testWidgets('touch hold opens a channel menu without selecting or panning', (
    tester,
  ) async {
    const frequency = 145000000;
    final result = await showChannels(tester, [
      RadioChannelInfo(
        channelId: 4,
        name: 'Alpha',
        rxFreq: frequency,
        txFreq: frequency,
      ),
    ]);
    final requests = <Object?>[];
    final client = DataBrokerClient();
    addTearDown(client.dispose);
    client.subscribe(
      deviceId: 100,
      name: 'ChannelChangeVfoA',
      callback: (_, _, data) => requests.add(data),
    );
    final spectrum = find.byType(SdrSpectrum);
    final origin = tester.getTopLeft(spectrum);
    final marker =
        origin + Offset(result.x(frequency), result.labels['Alpha']!.center.dy);
    final above = Offset(marker.dx, origin.dy + 20);
    final menuItem = find.text('Set VFO A');

    final heldMarker = await tester.startGesture(marker);
    await tester.pump(kLongPressTimeout - const Duration(milliseconds: 1));
    expect(menuItem, findsNothing);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(menuItem, findsOneWidget);
    await heldMarker.moveBy(const Offset(80, 0));
    await heldMarker.up();
    await tester.pumpAndSettle();
    expect(menuItem, findsOneWidget);
    expect(receiver.settings, sdrDefaultSettings);
    expect(requests, isEmpty);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    final heldPlot = await tester.startGesture(above);
    await tester.pump(kLongPressTimeout);
    await heldPlot.up();
    await tester.pumpAndSettle();
    expect(requests, isEmpty);
    await tester.tap(menuItem);
    await tester.pumpAndSettle();
    expect(requests, [4]);

    final drag = await tester.startGesture(above);
    await drag.moveBy(const Offset(-40, 0));
    await drag.moveBy(const Offset(-80, 0));
    await tester.pump(kLongPressTimeout);
    expect(menuItem, findsNothing);
    expect(
      tester.widget<SdrSpectrum>(spectrum).viewport.offsetHz,
      greaterThan(0),
    );
    await drag.up();
    await tester.pumpAndSettle();
    expect(requests, [4]);
  });

  testWidgets('double-click or right-click Edit opens the channel editor', (
    tester,
  ) async {
    const fm = 145350000;
    final result = await showChannels(tester, [
      RadioChannelInfo(
        channelId: 4,
        name: 'Alpha',
        rxFreq: 145000000,
        txFreq: 145000000,
      ),
    ]);
    await receiver.saveFmChannels([
      SdrFmChannel(
        id: 9,
        frequency: fm,
        name: 'Local APRS',
        wide: false,
        usage: SdrFmUsage.aprs,
        squelch: 0,
        enabled: false,
      ),
    ]);
    await tester.pump();
    final requests = <String>[];
    final client = DataBrokerClient();
    addTearDown(client.dispose);
    client.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'ChannelChangeVfoA',
      callback: (_, name, _) => requests.add(name),
    );
    final origin = tester.getTopLeft(find.byType(SdrSpectrum));
    final lane = result.labels['Alpha']!.center.dy;
    final alpha = origin + Offset(result.x(145000000), lane);
    final local = origin + Offset(result.x(fm), lane);

    // Single clicks on different channels are not a double-click.
    await tester.tapAt(alpha);
    await tester.tapAt(local);
    await tester.pump(kDoubleTapTimeout);
    expect(find.byType(RadioChannelDialog), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(requests, ['ChannelChangeVfoA']);

    await tester.tapAt(alpha);
    await tester.tapAt(alpha);
    await tester.pumpAndSettle();
    final radioDialog = find.byType(RadioChannelDialog);
    expect(radioDialog, findsOneWidget);
    expect(tester.widget<RadioChannelDialog>(radioDialog).channelId, 4);
    Navigator.of(tester.element(radioDialog)).pop();
    await tester.pumpAndSettle();

    await tester.tapAt(alpha, buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit...'));
    await tester.pumpAndSettle();
    expect(radioDialog, findsOneWidget);
    Navigator.of(tester.element(radioDialog)).pop();
    await tester.pumpAndSettle();

    // The graph above a packet channel offers Enable and Edit, but no monitor.
    await tester.tapAt(
      Offset(local.dx, origin.dy + 20),
      buttons: kSecondaryButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(find.text('Set VFO A'), findsNothing);
    expect(find.text('Enable channel'), findsOneWidget);
    expect(find.text('Monitor voice'), findsNothing);
    await tester.tap(find.text('Edit...'));
    await tester.pumpAndSettle();
    expect(find.text('145.350'), findsOneWidget);
    await tester.enterText(field('Channel name'), 'Edited');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(receiver.fmChannels.single.name, 'Edited');
    expect(receiver.fmChannels.single.enabled, isFalse);

    await tester.tapAt(local);
    await tester.tapAt(local);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextFormField>(field('Channel name')).controller!.text,
      'Edited',
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(requests, hasLength(2));
  });

  testWidgets('FM context menu toggles enablement and voice monitoring', (
    tester,
  ) async {
    const frequency = 145350000;
    await receiver.saveFmChannels([
      const SdrFmChannel(
        id: 9,
        frequency: frequency,
        name: 'Local voice',
        wide: true,
        usage: SdrFmUsage.voice,
        squelch: 3,
        enabled: false,
      ),
    ]);
    final result = await showChannels(tester, []);
    final origin = tester.getTopLeft(find.byType(SdrSpectrum));
    final point = origin + Offset(result.x(frequency), 20);
    final enable = find.byWidgetPredicate(
      (widget) => widget is CheckedPopupMenuItem,
    );
    final monitor = find.ancestor(
      of: find.text('Monitor voice'),
      matching: find.byWidgetPredicate((widget) => widget is PopupMenuItem),
    );
    Future<void> openMenu() async {
      await tester.tapAt(
        point,
        buttons: kSecondaryButton,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
    }

    await openMenu();
    expect(tester.widget<CheckedPopupMenuItem>(enable).checked, isFalse);
    expect(tester.widget<PopupMenuItem>(monitor).enabled, isFalse);
    await tester.tap(enable);
    await tester.pumpAndSettle();
    expect(receiver.fmChannels.single.enabled, isTrue);

    await openMenu();
    expect(tester.widget<CheckedPopupMenuItem>(enable).checked, isTrue);
    await tester.tap(monitor);
    await tester.pumpAndSettle();
    expect(receiver.fmMonitorId, 9);

    await openMenu();
    await tester.tap(find.text('Stop monitoring voice'));
    await tester.pumpAndSettle();
    expect(receiver.fmMonitorId, isNull);

    await openMenu();
    await tester.tap(monitor);
    await tester.pumpAndSettle();
    await openMenu();
    await tester.tap(enable);
    await tester.pumpAndSettle();
    expect(receiver.fmChannels.single.enabled, isFalse);
    expect(receiver.fmMonitorId, isNull);
  });

  testWidgets(
    'title bar connects through a validated TCP dialog and disconnects',
    (tester) async {
      await pumpTab(tester);
      final disconnectedTitle = find.text('SDR - Disconnect');
      expect(tester.getTopLeft(disconnectedTitle).dy, lessThan(40));
      expect(find.text('Disconnected'), findsNothing);
      expect(tabMenu, findsOneWidget);
      expect(field('rtl_tcp host'), findsNothing);
      expect(field('TCP port'), findsNothing);

      final button = find.widgetWithText(ElevatedButton, 'Connect');
      expect(tester.getTopLeft(button).dy, lessThan(40));
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('rtl_tcp server'));
      await tester.pumpAndSettle();
      final host = field('rtl_tcp host');
      final port = field('TCP port');
      expect(tester.widget<TextFormField>(host).controller!.text, '127.0.0.1');
      expect(tester.widget<TextFormField>(port).controller!.text, '1234');
      final connect = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Connect'),
      );
      await tester.enterText(host, ' ');
      await tester.enterText(port, '65536');
      await tester.tap(connect);
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid value.'), findsNWidgets(2));
      expect(receiver.targets, isEmpty);

      await tester.enterText(host, ' 192.168.1.20 ');
      await tester.enterText(port, '2345');
      await tester.tap(connect);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(receiver.targets, [const SdrTcpSource('192.168.1.20', 2345)]);
      expect(tester.getTopLeft(find.text('SDR - Connected')).dy, lessThan(40));
      expect(find.text('Connected'), findsNothing);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Disconnect'));
      await tester.pumpAndSettle();
      expect(receiver.disconnects, 1);
      expect(disconnectedTitle, findsOneWidget);
      expect(button, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('remembers the last submitted host and port after restart', (
    tester,
  ) async {
    final connectButton = find.widgetWithText(ElevatedButton, 'Connect');
    final submit = find.widgetWithText(FilledButton, 'Connect');
    final host = field('rtl_tcp host');
    final port = field('TCP port');
    await pumpTab(tester);
    await tester.tap(connectButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('rtl_tcp server'));
    await tester.pumpAndSettle();
    await tester.enterText(host, ' receiver.local ');
    await tester.enterText(port, '2345');
    final autoConnect = find.widgetWithText(
      CheckboxListTile,
      'Reconnect on startup',
    );
    expect(tester.widget<CheckboxListTile>(autoConnect).value, isFalse);
    await tester.ensureVisible(autoConnect);
    await tester.tap(autoConnect);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(receiver.targets, [const SdrTcpSource('receiver.local', 2345)]);

    await tester.pumpWidget(const SizedBox.shrink());
    receiver.dispose();
    receiver = _Receiver();
    SharedPreferences.resetStatic();
    await pumpTab(tester);
    expect(receiver.targets, isEmpty);

    await tester.tap(connectButton);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextFormField>(host).controller!.text,
      'receiver.local',
    );
    expect(tester.widget<TextFormField>(port).controller!.text, '2345');
    expect(tester.widget<CheckboxListTile>(autoConnect).value, isTrue);

    await tester.enterText(host, 'other.local');
    await tester.enterText(port, '3456');
    await tester.ensureVisible(autoConnect);
    await tester.tap(autoConnect);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(receiver.targets, isEmpty);

    await tester.tap(connectButton);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(autoConnect).value, isTrue);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(receiver.targets, [const SdrTcpSource('receiver.local', 2345)]);
  });

  testWidgets('title bar menu opens the dialog and cancel does not connect', (
    tester,
  ) async {
    await pumpTab(tester);
    await tester.tap(tabMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, 'Connect'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(receiver.targets, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('connects to a USB dongle and remembers it', (tester) async {
    const other = SdrUsbDeviceInfo(
      path: '2-1',
      vendorId: 0x0bda,
      productId: 0x2838,
      status: 0,
      serial: '00000002',
    );
    usbDevices = [_dongle, other];
    final connectButton = find.widgetWithText(ElevatedButton, 'Connect');
    final submit = find.widgetWithText(FilledButton, 'Connect');
    await pumpTab(tester);
    await tester.tap(connectButton);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'rtl_tcp is not authenticated or encrypted. Use '
        'localhost or a trusted LAN.',
      ),
      findsNothing,
    );
    expect(field('rtl_tcp host'), findsNothing);
    await tester.tap(find.text('RTLSDRBlog Blog V4 · SN 00000001'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(other.displayName).last);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(receiver.targets, [
      const SdrUsbSource(path: '2-1', serial: '00000002'),
    ]);

    // After a restart the dongle is found by serial on another port, and the
    // rtl_tcp address is still the default.
    await tester.pumpWidget(const SizedBox.shrink());
    receiver.dispose();
    receiver = _Receiver();
    SharedPreferences.resetStatic();
    usbDevices = [
      _dongle,
      const SdrUsbDeviceInfo(
        path: '3-2',
        vendorId: 0x0bda,
        productId: 0x2838,
        status: 0,
        serial: '00000002',
      ),
    ];
    await pumpTab(tester);
    await tester.tap(connectButton);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(receiver.targets, [
      const SdrUsbSource(path: '3-2', serial: '00000002'),
    ]);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Disconnect'));
    await tester.pumpAndSettle();
    await tester.tap(connectButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('rtl_tcp server'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextFormField>(field('rtl_tcp host')).controller!.text,
      '127.0.0.1',
    );
  });

  testWidgets('explains missing and unusable USB dongles', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    usbDevices = [];
    await pumpTab(tester);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Connect'));
    await tester.pumpAndSettle();
    expect(
      find.text('No RTL-SDR dongle found. Plug it in, then select Refresh.'),
      findsOneWidget,
    );
    final submit = find.widgetWithText(FilledButton, 'Connect');
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    expect(find.text('Download Zadig'), findsNothing);

    usbDevices = [
      const SdrUsbDeviceInfo(
        path: '1-4',
        vendorId: 0x0bda,
        productId: 0x2838,
        status: sdrUsbErrorNotSupported,
      ),
    ];
    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();
    expect(find.textContaining('WinUSB driver'), findsOneWidget);
    expect(find.text('Download Zadig'), findsOneWidget);
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride = null;
  });
}
