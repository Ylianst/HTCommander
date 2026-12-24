// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/radio/radio_models.dart';
import 'package:htcommander/sdr/rtl_tcp_receiver.dart';
import 'package:htcommander/sdr/sdr_viewport.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/widgets/sdr_spectrum.dart';
import 'package:htcommander/widgets/sdr_tab.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Receiver extends RtlTcpReceiver {
  SdrStatus _status = SdrStatus.disconnected;
  final targets = <({String host, int port})>[];
  int disconnects = 0;
  SdrSettings _settings = sdrDefaultSettings;
  final tuning = <SdrSettings>[];
  final waterfallRows = StreamController<Uint8List>.broadcast();
  int _revision = 0;

  @override
  Stream<Uint8List> get rows => waterfallRows.stream;

  @override
  int get revision => _revision;

  @override
  SdrStatus get status => _status;

  @override
  SdrSettings get settings => _settings;

  @override
  Future<void> connect(String host, int port, SdrSettings settings) async {
    targets.add((host: host, port: port));
    _settings = settings;
    _status = SdrStatus.connected;
    notifyListeners();
  }

  @override
  void configure(SdrSettings settings) {
    tuning.add(settings);
    _settings = settings;
    _revision++;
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
  void requestRow() {}
}

void main() {
  late _Receiver receiver;
  final tabMenu = find.image(const AssetImage('assets/images/MenuIcon.png'));

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    receiver = _Receiver();
  });
  tearDown(() => receiver.dispose());

  Future<void> pumpTab(
    WidgetTester tester, {
    Size size = const Size(390, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.windows),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SdrTab(receiver: receiver)),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);
  Finder overviewBand(int low, int high) =>
      find.byKey(ValueKey((low: low, high: high)));

  testWidgets('band overview compresses gaps and tunes to the clicked spot', (
    tester,
  ) async {
    await receiver.connect('localhost', 1234, sdrDefaultSettings);
    await pumpTab(tester, size: const Size(900, 420));
    final twoMeters = tester.getRect(overviewBand(144000000, 148000000));
    final weather = tester.getRect(overviewBand(162400000, 162550000));
    final seventyCm = tester.getRect(overviewBand(420000000, 450000000));
    expect(weather.left, closeTo(twoMeters.right, 0.001));
    expect(seventyCm.left, closeTo(weather.right, 0.001));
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
  });

  testWidgets(
    'all band blocks keep their minimum when the overview is narrow',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Center(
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
      );
      final first = overviewBand(144000000, 148000000);
      final last = overviewBand(420000000, 450000000);
      expect(tester.getSize(first).width, 20);
      expect(tester.getSize(overviewBand(162400000, 162550000)).width, 20);
      expect(tester.getSize(last).width, 20);
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
      expect(scroll.position.maxScrollExtent, 10);
    },
  );

  testWidgets('overview follows the selected Bluetooth radio and NOAA flag', (
    tester,
  ) async {
    addTearDown(() {
      for (final id in [1, 100, 101]) {
        DataBroker.clearDevice(id);
      }
    });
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
    expect(find.text('136–174 MHz'), findsOneWidget);
    expect(find.text('2 m'), findsNothing);
    expect(find.text('70 cm'), findsNothing);
    expect(find.text('Weather'), findsNothing);

    DataBroker.dispatch(
      deviceId: 100,
      name: 'Info',
      data: {'supportNoaa': true},
    );
    await tester.pump();
    expect(overviewBand(136000000, 174000000), findsOneWidget);
    expect(overviewBand(162400000, 162550000), findsOneWidget);
    expect(find.text('Weather'), findsOneWidget);

    DataBroker.dispatch(deviceId: 1, name: 'SelectedRadioDeviceId', data: 101);
    await tester.pump();
    expect(find.text('400–470 MHz'), findsOneWidget);
    expect(find.text('136–174 MHz'), findsNothing);
    expect(find.text('Weather'), findsNothing);

    DataBroker.dispatch(deviceId: 1, name: 'ConnectedRadios', data: []);
    await tester.pump();
    expect(find.text('2 m'), findsOneWidget);
    expect(find.text('70 cm'), findsOneWidget);
    expect(find.text('Weather'), findsOneWidget);
  });

  testWidgets('overlapping radio ranges show transmit bands on top', (
    tester,
  ) async {
    addTearDown(() {
      DataBroker.clearDevice(1);
      DataBroker.clearDevice(100);
    });
    await pumpTab(tester, size: const Size(900, 420));
    DataBroker.dispatch(
      deviceId: 100,
      name: 'FreqRanges',
      data: [
        {'lowHz': 100000000, 'highHz': 200000000, 'mod': 0},
        {'lowHz': 136000000, 'highHz': 174000000, 'mod': 2},
        {'lowHz': 150000000, 'highHz': 160000000, 'mod': 1},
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
    expect(overviewBand(150000000, 160000000), findsNothing);
    expect(overviewBand(100000000, 200000000), findsNothing);
    expect(find.text('100–200 MHz'), findsOneWidget);
    expect(find.text('136–174 MHz'), findsOneWidget);
    expect(find.text('150–160 MHz'), findsNothing);
  });

  testWidgets('plots fit a short desktop window without scrolling', (
    tester,
  ) async {
    await pumpTab(tester, size: const Size(900, 360));

    final spectrum = find.byType(SdrSpectrum);
    final waterfallHint = find.text(
      'Connect to an rtl_tcp server to start the waterfall.',
    );
    expect(tester.getSize(spectrum).height, lessThan(220));
    expect(
      tester.getTopLeft(waterfallHint).dy,
      greaterThan(tester.getBottomLeft(spectrum).dy),
    );
    expect(tester.getBottomLeft(waterfallHint).dy, lessThan(360));
    expect(
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .maxScrollExtent,
      0,
    );
    expect(find.byType(Scrollbar), findsNothing);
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

  testWidgets('drag pans locally and retunes only beyond the capture edge', (
    tester,
  ) async {
    await receiver.connect('localhost', 1234, sdrDefaultSettings);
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
    expect(pan(), closeTo(512000, 1));
    expect(receiver.tuning, isEmpty);
    await edge.up();
    await tester.pump();
    final tuned = sdrDefaultSettings.frequency + edgeStart.round();
    expect(receiver.tuning.single.frequency, tuned);
    expect(pan(), closeTo(512000, 1));

    await tester.tap(find.widgetWithIcon(IconButton, Icons.zoom_out));
    await tester.pump();
    expect(pan(), 0);
    final full = await tester.startGesture(
      tester.getCenter(spectrum),
      kind: PointerDeviceKind.mouse,
    );
    await full.moveBy(Offset(width / 8, 0));
    await full.up();
    await tester.pump();
    expect(receiver.tuning, hasLength(2));
    expect(receiver.settings.frequency, tuned - 256000);
    expect(pan(), 0);
  });

  testWidgets('SDR settings are available from the gear and tab menu', (
    tester,
  ) async {
    const tunedFrequency = 146520000;
    await receiver.connect('localhost', 1234, (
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

  testWidgets('retuning keeps waterfall history until disconnect', (
    tester,
  ) async {
    await receiver.connect('localhost', 1234, sdrDefaultSettings);
    await pumpTab(tester, size: const Size(900, 420));
    final hint = find.text(
      'Connect to an rtl_tcp server to start the waterfall.',
    );
    Future<void> addRow() async {
      await tester.runAsync(() async {
        receiver.waterfallRows.add(Uint8List(sdrFftSize)..fillRange(0, 8, 255));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();
    }

    await addRow();
    expect(hint, findsNothing);

    const settings = sdrDefaultSettings;
    receiver.configure((
      frequency: settings.frequency + 100000,
      sampleRate: settings.sampleRate,
      gain: settings.gain,
      ppm: settings.ppm,
      digitalAgc: settings.digitalAgc,
    ));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    expect(hint, findsNothing);
    await addRow();
    expect(hint, findsNothing);

    receiver.disconnect();
    await tester.pump();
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

    final plot = find.descendant(
      of: find.byType(SdrSpectrum),
      matching: find.byType(CustomPaint),
    );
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
      final plot = find.descendant(
        of: find.byType(SdrSpectrum),
        matching: find.byType(CustomPaint),
      );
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

  testWidgets('VFO A and B selections mark only their receive overlays', (
    tester,
  ) async {
    const rxA = 144650000;
    const txA = 145250000;
    const rxB = 145650000;
    final result = await showChannels(tester, [
      RadioChannelInfo(
        channelId: 1,
        name: 'Repeater',
        rxFreq: rxA,
        txFreq: txA,
      ),
      RadioChannelInfo(channelId: 2, name: 'Simplex', rxFreq: rxB, txFreq: rxB),
    ]);
    final plot = find.descendant(
      of: find.byType(SdrSpectrum),
      matching: find.byType(CustomPaint),
    );
    bool hasDownwardTriangle(int frequency) {
      final x = result.x(frequency);
      final canvas = TestRecordingCanvas();
      tester
          .widget<CustomPaint>(plot)
          .painter!
          .paint(canvas, tester.getSize(plot));
      return canvas.invocations.any((call) {
        final invocation = call.invocation;
        if (invocation.memberName != #drawPath) return false;
        final [Path path, Paint paint] = invocation.positionalArguments;
        return paint.color == Colors.white &&
            path.contains(Offset(x + 3, 1)) &&
            path.contains(Offset(x, 6)) &&
            !path.contains(Offset(x + 3, 6));
      });
    }

    void select(int a, int b) {
      DataBroker.dispatch(
        deviceId: 100,
        name: 'Settings',
        data: {'channelA': a, 'channelB': b},
      );
    }

    expect(hasDownwardTriangle(rxA), isFalse);
    select(1, 2);
    await tester.pump();
    expect(hasDownwardTriangle(rxA), isTrue);
    expect(hasDownwardTriangle(rxB), isTrue);
    expect(hasDownwardTriangle(txA), isFalse);

    select(1, 1);
    await tester.pump();
    expect(hasDownwardTriangle(rxA), isTrue);
    expect(hasDownwardTriangle(rxB), isFalse);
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
      expect(receiver.targets, [(host: '192.168.1.20', port: 2345)]);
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
    expect(receiver.targets, [(host: 'receiver.local', port: 2345)]);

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
    expect(receiver.targets, [(host: 'receiver.local', port: 2345)]);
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
}
