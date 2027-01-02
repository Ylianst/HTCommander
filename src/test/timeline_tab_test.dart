import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/timeline/timeline_event.dart';
import 'package:htcommander/timeline/timeline_index.dart';
import 'package:htcommander/timeline/timeline_service.dart';
import 'package:htcommander/widgets/tab_visibility.dart';
import 'package:htcommander/widgets/timeline_recording_player.dart';
import 'package:htcommander/widgets/timeline_tab.dart';

Widget _stack(BuildContext context, Widget playButton, Widget seekBar) =>
    Column(children: [playButton, seekBar]);

void main() {
  late DataBrokerClient responder;
  late TimelineIndex index;
  final requests = <Map>[];
  late int now;

  setUp(() {
    DataBroker.reset();
    requests.clear();
    now = DateTime.now().millisecondsSinceEpoch;
    index = TimelineIndex()
      ..defineRow(
        const TimelineRow(
          key: 'comms/Ch1',
          track: TimelineTrack.comms,
          label: 'Ch1',
        ),
      )
      ..replaceSource('comms', [
        TimelineEvent(
          id: 'c:1',
          track: TimelineTrack.comms,
          row: 'comms/Ch1',
          start: now - 3600000,
          end: now - 3600000 + 20000,
          kind: 'Recording',
          title: 'W1AW recording',
          channel: 'Ch1',
          file: 'rec.wav',
        ),
        TimelineEvent(
          id: 'c:2',
          track: TimelineTrack.comms,
          row: 'comms/Ch1',
          start: now - 7200000,
          kind: 'Voice',
          title: 'W1AW: hello',
        ),
      ]);
    index.replaceSource('aprs', [
      for (final (i, days) in [20, 10].indexed)
        TimelineEvent(
          id: 'a:$i',
          track: TimelineTrack.aprs,
          row: 'aprs/conversations',
          start: now - days * 86400000,
          kind: 'message',
          title: 'W1AW: hi $i',
        ),
    ]);
    // Stands in for TimelineService, answering asynchronously like it does.
    responder = DataBrokerClient()
      ..subscribe(
        deviceId: 1,
        name: timelineRequestEvent,
        callback: (_, _, data) {
          final request = data as Map;
          requests.add(request);
          Future.microtask(() {
            if (request['type'] == 'detail' ||
                request['type'] == 'nextRecording') {
              final id = request['id'] as String;
              final event = request['type'] == 'detail'
                  ? index.event(id)
                  : index.nextRecording(id, request['end'] as int);
              responder.dispatch(
                deviceId: 1,
                name: timelineResponseEvent,
                data: {
                  'requestId': request['requestId'],
                  'available': true,
                  'event': event?.toJson(),
                },
                store: false,
              );
              return;
            }
            final response = <String, Object?>{
              'requestId': request['requestId'],
              'available': true,
              ...index.view(
                edges: (request['edges'] as List).cast<int>(),
                maxMarks: request['maxMarks'] as int,
                tracks: {
                  for (final name in request['tracks'] as List)
                    TimelineTrack.values.byName(name as String),
                },
                overviewBuckets: request['overviewBuckets'] as int,
                now: DateTime.now().millisecondsSinceEpoch,
              ),
            };
            responder.dispatch(
              deviceId: 1,
              name: timelineResponseEvent,
              data: response,
              store: false,
            );
          });
        },
      );
  });

  tearDown(() {
    responder.dispose();
    DataBroker.reset();
  });

  Widget app() => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: const Scaffold(
      body: TabVisibility(visible: true, child: TimelineTab()),
    ),
  );

  testWidgets('shows channel rows and toggles tracks from the menu', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(app());
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    expect(requests, isNotEmpty);
    expect(find.text('Ch1'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckedPopupMenuItem<String>).first);
    await tester.pumpAndSettle();

    expect(find.text('Ch1'), findsNothing);
    expect(
      DataBrokerClient().getValue<String>(0, 'TimelineTracks', null),
      isNot(contains('comms')),
    );
    expect(requests.last['tracks'], isNot(contains('comms')));

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact layout hides event counts and narrows the gutter', (
    tester,
  ) async {
    Future<void> pumpAt(Size size) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      await tester.pumpWidget(app());
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();
    }

    addTearDown(tester.view.reset);
    final legend = find.byKey(const ValueKey('timeline-legend-aprs'));
    final label = find.descendant(of: legend, matching: find.byType(Text));

    await pumpAt(const Size(1200, 700));
    expect(tester.widget<Text>(label).data, contains('·'));
    final wideGutter = tester
        .getSize(find.byKey(const ValueKey('timeline-track-aprs')))
        .width;

    await pumpAt(const Size(400, 700));
    expect(tester.widget<Text>(label).data, 'APRS');
    expect(
      tester.getSize(find.byKey(const ValueKey('timeline-track-aprs'))).width,
      lessThan(wideGutter),
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('horizontal touch drag pans the timeline, not the tab pager', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = TabController(length: 2, vsync: const TestVSync());
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TabBarView(
            controller: controller,
            children: const [
              TabVisibility(visible: true, child: TimelineTab()),
              Text('next tab'),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    String range() =>
        tester.widget<Text>(find.textContaining(' – ').first).data!;
    final before = range();
    await tester.dragFrom(const Offset(300, 300), const Offset(-150, 0));
    await tester.pumpAndSettle();

    expect(controller.index, 0);
    expect(range(), isNot(before));

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('clicking a legend entry frames all of that track', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(app());
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('timeline-legend-aprs')));
    await tester.pumpAndSettle();

    // APRS runs from 20 to 10 days ago, framed with 3% padding.
    const day = 86400000;
    final first = now - 20 * day;
    final last = now - 10 * day;
    final pad = (last - first) * 0.03;
    String date(num t) => DateFormat.yMMMd(
      'en',
    ).format(DateTime.fromMillisecondsSinceEpoch(t.round()));
    expect(
      find.text('${date(first - pad)} – ${date(last + pad)}'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('clicking a legend entry scrolls its section into view', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    // Extra channels make the Comms section taller than the viewport.
    for (var i = 2; i <= 6; i++) {
      index.defineRow(
        TimelineRow(
          key: 'comms/Ch$i',
          track: TimelineTrack.comms,
          label: 'Ch$i',
        ),
      );
    }
    index.replaceSource('comms-extra', [
      for (var i = 2; i <= 6; i++)
        TimelineEvent(
          id: 'x:$i',
          track: TimelineTrack.comms,
          row: 'comms/Ch$i',
          start: now - 5400000,
          kind: 'Voice',
          title: 'Ch$i voice',
        ),
    ]);
    await tester.pumpWidget(app());
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    final lanes = tester.getRect(find.byKey(const ValueKey('timeline-lanes')));
    bool visible(String label) {
      final found = find.text(label);
      if (found.evaluate().isEmpty) return false;
      final rect = tester.getRect(found.first);
      return rect.top >= lanes.top && rect.bottom <= lanes.bottom;
    }

    expect(visible('Comms'), isTrue);
    expect(visible('Telemetry'), isFalse);

    await tester.tap(find.byKey(const ValueKey('timeline-legend-aprs')));
    await tester.pumpAndSettle();
    expect(visible('Telemetry'), isTrue);
    expect(visible('Ch1'), isFalse);

    await tester.tap(find.byKey(const ValueKey('timeline-legend-comms')));
    await tester.pumpAndSettle();
    expect(visible('Ch1'), isTrue);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('right-clicking an SSTV event offers media actions and details', (
    tester,
  ) async {
    index.appendSource('comms', [
      TimelineEvent(
        id: 'c:picture',
        track: TimelineTrack.comms,
        row: 'comms/Ch1',
        start: now - 5400000,
        kind: 'Picture',
        title: 'Robot 36 image',
        channel: 'Ch1',
        file: 'robot.png',
      ),
    ]);
    await tester.binding.setSurfaceSize(const Size(1200, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(app());
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('timeline-legend-comms')));
    await tester.pumpAndSettle();

    final y = tester.getCenter(find.text('Ch1')).dy;
    final lanes = tester.getRect(find.byKey(const ValueKey('timeline-lanes')));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset(lanes.left + 1, y));
    Offset? target;
    for (var x = lanes.left + 200; x < lanes.right && target == null; x += 2) {
      await mouse.moveTo(Offset(x, y));
      await tester.pump();
      if (find.text('Robot 36 image').evaluate().isNotEmpty) {
        target = Offset(x, y);
      }
    }
    expect(target, isNotNull);
    await tester.tapAt(
      target!,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
    expect(find.text('View picture...'), findsOneWidget);
    expect(find.text('Save as...'), findsOneWidget);
    expect(find.text('Play Recording...'), findsNothing);
    await tester.tap(find.text('Details...'));
    await tester.pumpAndSettle();
    expect(find.text('Message Details'), findsOneWidget);
    expect(find.text('robot.png'), findsOneWidget);

    // Touch users open the same menu with a long press.
    Navigator.of(tester.element(find.text('Message Details'))).pop();
    await tester.pumpAndSettle();
    await tester.longPressAt(target);
    await tester.pumpAndSettle();
    expect(find.text('Details...'), findsOneWidget);
    expect(find.text('View picture...'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets(
    'double-click playback continues to the next archived recording',
    (tester) async {
      const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
      const audioChannel = MethodChannel('xyz.luan/audioplayers');
      const globalAudioChannel = MethodChannel('xyz.luan/audioplayers.global');
      const globalEvents = MethodChannel('xyz.luan/audioplayers.global/events');
      final messenger = tester.binding.defaultBinaryMessenger;
      final dir = Directory.systemTemp.createTempSync('timeline_dbl');
      final separator = Platform.pathSeparator;
      for (final name in ['rec.wav', 'next.wav']) {
        File(
          '${dir.path}${separator}recordings$separator$name',
        ).createSync(recursive: true);
      }
      final commands = <String>[];
      final eventsChannels = <MethodChannel>[];
      Completer<void>? commandReceived;
      MethodChannel? playerEvents;
      addTearDown(() {
        messenger.setMockMethodCallHandler(pathChannel, null);
        messenger.setMockMethodCallHandler(audioChannel, null);
        messenger.setMockMethodCallHandler(globalAudioChannel, null);
        messenger.setMockMethodCallHandler(globalEvents, null);
        for (final channel in eventsChannels) {
          messenger.setMockMethodCallHandler(channel, null);
        }
        dir.deleteSync(recursive: true);
      });
      messenger.setMockMethodCallHandler(pathChannel, (call) async {
        if (call.method == 'getApplicationSupportDirectory') return dir.path;
        throw MissingPluginException();
      });
      messenger.setMockMethodCallHandler(globalAudioChannel, (_) async => null);
      messenger.setMockMethodCallHandler(globalEvents, (_) async => null);
      messenger.setMockMethodCallHandler(audioChannel, (call) async {
        switch (call.method) {
          case 'create':
            final channel = MethodChannel(
              'xyz.luan/audioplayers/events/${call.arguments['playerId']}',
            );
            playerEvents = channel;
            eventsChannels.add(channel);
            messenger.setMockMethodCallHandler(channel, (_) async => null);
          case 'setSourceUrl':
            ui.channelBuffers.push(
              playerEvents!.name,
              const StandardMethodCodec().encodeSuccessEnvelope({
                'event': 'audio.onPrepared',
                'value': true,
              }),
              (_) {},
            );
          case 'resume':
          case 'pause':
            commands.add(call.method);
            commandReceived?.complete();
            commandReceived = null;
          case 'getCurrentPosition':
          case 'setReleaseMode':
          case 'stop':
          case 'release':
            break;
          case 'dispose':
            break;
          default:
            fail('Unexpected audio call: ${call.method}');
        }
        return null;
      });
      await tester.binding.setSurfaceSize(const Size(1200, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(app());
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('timeline-legend-comms')));
      await tester.pumpAndSettle();

      // Find the recording bar by hovering along its row.
      final y = tester.getCenter(find.text('Ch1')).dy;
      final lanes = tester.getRect(
        find.byKey(const ValueKey('timeline-lanes')),
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset(lanes.left + 1, y));
      Offset? target;
      for (
        var x = lanes.left + 200;
        x < lanes.right && target == null;
        x += 2
      ) {
        await mouse.moveTo(Offset(x, y));
        await tester.pump();
        if (find.text('W1AW recording').evaluate().isNotEmpty) {
          target = Offset(x, y);
        }
      }
      expect(target, isNotNull);
      final at = target!;

      // A single click only selects it.
      await tester.tapAt(at);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Play'), findsOneWidget);
      expect(playerEvents, isNull);

      // Wait out the first click so the next two form a fresh double click.
      await tester.runAsync(() => Future<void>.delayed(kDoubleTapTimeout));

      Future<void> doubleClick() async {
        await tester.runAsync(() async {
          final received = commandReceived = Completer<void>();
          await tester.tapAt(at, kind: PointerDeviceKind.mouse);
          await tester.pump();
          await tester.tapAt(at, kind: PointerDeviceKind.mouse);
          await tester.pump();
          await received.future.timeout(const Duration(seconds: 2));
          await Future<void>.delayed(Duration.zero);
        });
        await tester.pump();
      }

      await doubleClick();
      expect(commands, ['resume']);
      expect(find.byTooltip('Pause'), findsOneWidget);

      await doubleClick();
      expect(commands, ['resume', 'pause']);
      expect(find.byTooltip('Play'), findsOneWidget);

      await doubleClick();
      expect(commands, ['resume', 'pause', 'resume']);
      expect(find.byTooltip('Pause'), findsOneWidget);

      // The archive gained a clip after the visible marks were loaded.
      final first = index.event('c:1')!;
      index.appendSource('comms', [
        TimelineEvent(
          id: 'c:next',
          track: TimelineTrack.comms,
          row: first.row,
          start: first.start + 50499,
          end: first.start + 70499,
          kind: 'Recording',
          title: 'Next recording',
          channel: first.channel,
          file: 'next.wav',
        ),
      ]);
      void audioEvent(String event, [Object? value]) {
        ui.channelBuffers.push(
          playerEvents!.name,
          const StandardMethodCodec().encodeSuccessEnvelope({
            'event': event,
            'value': value,
          }),
          (_) {},
        );
      }

      await tester.runAsync(() async {
        final resumed = commandReceived = Completer<void>();
        audioEvent('audio.onDuration', 20500);
        audioEvent('audio.onComplete');
        await Future<void>.delayed(Duration.zero);
        await tester.pump();
        await resumed.future.timeout(const Duration(seconds: 2));
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pump();
      expect(requests.last['end'], first.start + 20500);
      expect(find.text('Next recording'), findsOneWidget);
      expect(commands, ['resume', 'pause', 'resume', 'resume']);
      await tester.runAsync(() async {
        await tester.pumpWidget(const SizedBox());
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pump();
    },
  );

  testWidgets('recording player works inline and reports a missing file', (
    tester,
  ) async {
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger = tester.binding.defaultBinaryMessenger;
    final dir = Directory.systemTemp.createTempSync('timeline_player');
    addTearDown(() {
      messenger.setMockMethodCallHandler(pathChannel, null);
      dir.deleteSync(recursive: true);
    });
    messenger.setMockMethodCallHandler(pathChannel, (call) async {
      if (call.method == 'getApplicationSupportDirectory') return dir.path;
      throw MissingPluginException();
    });
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: TimelineRecordingPlayer(
            fileName: 'gone.wav',
            length: Duration(seconds: 59),
            color: Colors.blue,
            builder: _stack,
          ),
        ),
      ),
    );

    // The archived length is shown before anything is loaded, and seeking
    // works without a native player.
    expect(find.text('00:59'), findsOneWidget);
    final seek = find.byKey(const ValueKey('timeline-seek'));
    await tester.drag(seek, Offset(tester.getSize(seek).width / 2, 0));
    await tester.pump();
    expect(find.text('00:00'), findsNothing);

    await tester.runAsync(() async {
      await tester.tap(find.byKey(const ValueKey('timeline-play')));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();
    expect(
      find.text('The recording file is no longer available.'),
      findsOneWidget,
    );
    expect(find.byType(Dialog), findsNothing);
  });
}
