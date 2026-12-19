import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/aprs/aprs_events.dart';
import 'package:htcommander/aprs/aprs_outbox.dart';
import 'package:htcommander/aprs/aprs_link_policy.dart';
import 'package:htcommander/aprs/aprs_packet.dart';
import 'package:htcommander/aprsis/tnc2_codec.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/widgets/aprs_tab.dart';
import 'package:htcommander/widgets/chat_widget.dart';
import 'package:htcommander/widgets/comms_tab.dart';
import 'package:htcommander/dialogs/stored_history_dialog.dart';
import 'package:htcommander/services/data_broker_client.dart';

void main() {
  setUp(DataBroker.reset);
  tearDown(DataBroker.reset);

  Widget app(Widget child) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );

  void packet(int n, {required bool internet, DateTime? time}) {
    final ax = Tnc2Codec.decode('N0CALL>APRS:>status $n')!;
    ax.time = time ?? DateTime(2026, 1, 1).add(Duration(seconds: n));
    final aprs = AprsPacket.parse(ax)!..fromAprsIs = internet;
    DataBroker.dispatch(
      deviceId: 1,
      name: 'AprsFrame',
      data: AprsFrameEventArgs(aprs, ax, null),
      store: false,
    );
  }

  List<ChatMessage> messages(WidgetTester tester) =>
      tester.widget<ChatWidget>(find.byType(ChatWidget).first).messages;

  for (final width in [500.0, 1200.0]) {
    testWidgets('bulletin threads are grouped, read-only and clear only bulletins at $width',
        (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(const AprsTab()));
      void receive(String address, String text, int t) {
        final ax = Tnc2Codec.decode('W1AW>APRS::${address.padRight(9)}:$text')!
          ..time = DateTime(2026).add(Duration(seconds: t));
        final p = AprsPacket.parse(ax)!..fromAprsIs = true;
        DataBroker.dispatch(deviceId: 1, name: 'AprsFrame',
          data: AprsFrameEventArgs(p, ax, null), store: false);
      }
      receive('BLN1WX', 'A', 1);
      receive('BLN1WX', 'A', 2);
      receive('BLN1WX', 'B', 3);
      receive('BLN1WX', 'A', 4);
      receive('BLN2WX', 'Second line', 5);
      receive('BLNQ', 'Announcement', 6);
      await tester.pump();
      expect(find.text('Bulletins'), findsNothing);
      expect(find.text('W1AW - WX'), findsNothing);
      expect(find.text('W1AW - Bulletins'), findsNothing);
      DataBroker.dispatch(deviceId: 0, name: 'AprsIsBulletins', data: 1);
      await tester.pump();
      expect(find.text('Bulletins'), findsOneWidget);
      expect(find.text('W1AW - WX'), findsNothing);
      expect(find.text('W1AW - Bulletins'), findsNothing);
      void contacts(bool enabled) => DataBroker.dispatch(
        deviceId: 0, name: 'Stations',
        data: enabled
            ? [{'Callsign': 'w1aw-0', 'StationType': 'APRS'}]
            : <Map<String, dynamic>>[],
      );
      contacts(true);
      await tester.pump();
      expect(find.text('W1AW - WX'), findsOneWidget);
      expect(find.text('W1AW - Bulletins'), findsOneWidget);
      await tester.tap(find.text('W1AW - WX'));
      await tester.pump();
      expect(messages(tester).map((m) => m.message), ['A', 'B', 'A', 'Second line']);
      expect(find.text('W1AW-0 - BLN2WX'), findsNothing);
      expect(find.text('W1AW-0 → BLN2WX'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.widgetWithIcon(ElevatedButton, Icons.send), findsNothing);
      expect(find.text('Broadcast notices - read only'), findsNothing);
      contacts(false);
      await tester.pump();
      expect(find.text('W1AW - WX'), findsNothing);
      expect(find.text('W1AW - Bulletins'), findsNothing);
      expect(find.byType(ChatWidget), findsNothing);
      contacts(true);
      await tester.pump();
      await tester.tap(find.text('W1AW - WX'));
      await tester.pump();
      expect(messages(tester).map((m) => m.message), ['A', 'B', 'A', 'Second line']);
      DataBroker.dispatch(deviceId: 1, name: 'ClearAprsConversation',
          data: {'peer': 'BULLETIN:W1AW:WX'}, store: false);
      await tester.pump();
      expect(messages(tester), isEmpty);
      if (width < 900) {
        await tester.tap(find.byIcon(Icons.arrow_back).first);
        await tester.pump();
      }
      await tester.tap(find.text('Bulletins').first);
      await tester.pump();
      expect(find.text('APRS - Bulletins'), findsOneWidget);
      expect(find.text('Broadcast notices - read only'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('APRS - All Bulletins'), findsNothing);
      expect(messages(tester).map((m) => m.message), ['Announcement']);
      expect(find.text('W1AW-0 - BLNQ'), findsNothing);
      expect(find.text('W1AW-0 → BLNQ'), findsOneWidget);
      DataBroker.dispatch(deviceId: 0, name: 'AprsIsBulletins', data: 0);
      await tester.pump();
      expect(find.text('Bulletins'), findsNothing);
      expect(find.text('W1AW - Bulletins'), findsNothing);
      expect(find.byType(ChatWidget), findsNothing);
      DataBroker.dispatch(deviceId: 0, name: 'AprsIsBulletins', data: 1);
      await tester.pump();
      await tester.tap(find.text('Bulletins').first);
      await tester.pump();
      expect(messages(tester).map((m) => m.message), ['Announcement']);
      contacts(false);
      await tester.pump();
      expect(find.text('W1AW - Bulletins'), findsNothing);
      expect(messages(tester).map((m) => m.message), ['Announcement']);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final historical in [false, true]) {
    testWidgets('All APRS Messages excludes every bulletin kind (${historical ? 'history' : 'live'})',
        (tester) async {
      tester.view.physicalSize = const Size(500, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      DataBroker.dispatch(deviceId: 0, name: 'CallSign', data: 'N0CALL');
      DataBroker.dispatch(deviceId: 0, name: 'AprsIsBulletins', data: 1);
      DataBroker.dispatch(deviceId: 0, name: 'AprsShowTelemetry', data: 1);
      final lines = [
        ('W1AW>APRS::BLN1     :General bulletin', false),
        ('W1AW>APRS::BLN1WX   :Group bulletin', true),
        ('W1AW>APRS::BLNQ     :Announcement', true),
        ('W1AW>APRS::N0CALL   :Personal message', false),
        ('W1AW>APRS:>Nearby status', true),
      ];
      final packets = [
        for (var i = 0; i < lines.length; i++)
          AprsPacket.parse(Tnc2Codec.decode(lines[i].$1)!
            ..time = DateTime(2026).add(Duration(seconds: i)))!
              ..fromAprsIs = lines[i].$2,
      ];
      await tester.pumpWidget(app(const AprsTab()));
      await tester.tap(find.text('All APRS Messages').first);
      await tester.pump();
      if (historical) {
        DataBroker.dispatch(deviceId: 1, name: 'AprsPacketList',
            data: packets.where((p) => !p.fromAprsIs).toList(), store: false);
        DataBroker.dispatch(deviceId: 1, name: 'AprsIsPacketList',
            data: packets.where((p) => p.fromAprsIs).toList(), store: false);
      } else {
        for (final packet in packets) {
          DataBroker.dispatch(deviceId: 1, name: 'AprsFrame',
              data: AprsFrameEventArgs(packet, packet.packet!, null), store: false);
        }
      }
      await tester.pump();
      expect(messages(tester).map((m) => m.message), ['Personal message', 'Nearby status']);
      await tester.tap(find.byIcon(Icons.arrow_back).first);
      await tester.pump();
      expect(find.text('W1AW - Bulletins'), findsNothing);
      expect(find.text('W1AW - WX'), findsNothing);
      await tester.tap(find.text('Bulletins').first);
      await tester.pump();
      expect(messages(tester).map((m) => m.message),
          ['General bulletin', 'Group bulletin', 'Announcement']);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final historical in [false, true]) {
    testWidgets('APRS repeated sends keep distinct wire IDs (${historical ? 'history' : 'live'})',
        (tester) async {
      DataBroker.dispatch(deviceId: 0, name: 'CallSign', data: 'N0CALL');
      DataBroker.dispatch(deviceId: 0, name: 'StationId', data: 7);
      final start = DateTime(2026);
      AprsPacket sent(String id, int seconds, {bool internet = false}) {
        final ax = Tnc2Codec.decode('N0CALL-7>APRS::W1AW     :Hello{$id')!
          ..incoming = false
          ..time = start.add(Duration(seconds: seconds));
        return AprsPacket.parse(ax)!..fromAprsIs = internet;
      }
      final rf = [sent('1', 1), sent('2', 2), sent('2', 6), sent('3', 5)];
      final internet = [sent('1', 3, internet: true), sent('3', 4, internet: true)];
      await tester.pumpWidget(app(const AprsTab()));
      await tester.tap(find.text('All APRS Messages').first);
      await tester.pump();
      if (historical) {
        DataBroker.dispatch(deviceId: 1, name: 'AprsPacketList',
            data: rf, store: false);
        DataBroker.dispatch(deviceId: 1, name: 'AprsIsPacketList',
            data: internet, store: false);
      } else {
        for (final packet in [rf[0], rf[1], ...internet, rf[3], rf[2]]) {
          DataBroker.dispatch(deviceId: 1, name: 'AprsFrame',
              data: AprsFrameEventArgs(packet, packet.packet!, null), store: false);
        }
      }
      await tester.pump();
      expect(messages(tester).map((message) => message.message),
          ['Hello', 'Hello', 'Hello']);
      expect(messages(tester).every((message) => message.isSender), isTrue);
      expect(messages(tester).map((message) => message.time),
          [start.add(const Duration(seconds: 1)),
           start.add(const Duration(seconds: 2)),
           start.add(const Duration(seconds: 5))]);
      final ack = Tnc2Codec.decode('W1AW>APRS::N0CALL-7 :ack1')!;
      DataBroker.dispatch(deviceId: 1, name: 'AprsFrame',
          data: AprsFrameEventArgs(AprsPacket.parse(ack)!, ack, null), store: false);
      await tester.pump();
      expect(messages(tester).first.icon, Icons.check);
      expect(messages(tester).skip(1).every((message) => message.icon != Icons.check),
          isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final width in [500.0, 1200.0]) {
    testWidgets('APRS replies to an unsaved SMS thread via the SMS gateway at $width',
        (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final bus = DataBrokerClient();
      addTearDown(bus.dispose);
      bus.dispatch(deviceId: 0, name: 'CallSign', data: 'N0CALL');
      bus.dispatch(deviceId: 0, name: 'AprsIsEnabled', data: 1);
      final sent = <AprsSendMessageData>[];
      bus.subscribe(deviceId: 1, name: 'SendAprsMessage', callback: (_, _, data) {
        if (data is AprsSendMessageData) sent.add(data);
      });

      void frame(String line, int seconds, {bool outgoing = false}) {
        final ax = Tnc2Codec.decode(line)!
          ..incoming = !outgoing
          ..time = DateTime(2026).add(Duration(seconds: seconds));
        final aprs = AprsPacket.parse(ax)!..fromAprsIs = true;
        bus.dispatch(deviceId: 1, name: 'AprsFrame',
          data: AprsFrameEventArgs(aprs, ax, null), store: false);
      }

      const phone = '2025550198';
      await tester.pumpWidget(app(const AprsTab()));
      frame('N0CALL>APRS::SMS      :@$phone First message', 1, outgoing: true);
      frame('SMSGTE>APRS::N0CALL   :@$phone Incoming reply', 2);
      await tester.pump();
      await tester.tap(find.text(phone));
      await tester.pump();
      expect(messages(tester).map((m) => m.message), ['First message', 'Incoming reply']);

      final input = find.byType(TextField);
      await tester.enterText(input, ' Reply ');
      await tester.pump();
      await tester.tap(find.widgetWithIcon(ElevatedButton, Icons.send));
      await tester.pump();
      final request = sent.single;
      expect(request.destination, 'SMS');
      expect(request.message, '@$phone Reply');
      if (width > 600) {
        expect(tester.widget<TextField>(input).decoration!.suffixText, '17/67 B');
      }

      bus.dispatch(deviceId: 1, name: 'AprsMessageQueued', data: request.toJson(), store: false);
      frame('N0CALL>APRS::${request.destination.padRight(9)}:${request.message}',
          3, outgoing: true);
      await tester.pump();
      expect(messages(tester).map((m) => m.message), ['First message', 'Incoming reply', 'Reply']);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('APRS emoji picker inserts at the caret and sends UTF-8 text', (tester) async {
    final bus = DataBrokerClient();
    addTearDown(bus.dispose);
    for (final setting in <String, Object>{
      'CallSign': 'N0CALL', 'StationId': 7, 'AprsIsEnabled': 1, 'AprsDestination': 'W1AW',
    }.entries) {
      bus.dispatch(deviceId: 0, name: setting.key, data: setting.value);
    }
    final sent = <AprsSendMessageData>[];
    bus.subscribe(deviceId: 1, name: 'SendAprsMessage', callback: (_, _, data) {
      if (data is AprsSendMessageData) sent.add(data);
    });
    await tester.pumpWidget(app(const AprsTab()));
    await tester.tap(find.text('All APRS Messages').first);
    await tester.pump();
    final input = find.byType(TextField).last;
    await tester.enterText(input, 'Hi 73');
    final controller = tester.widget<TextField>(input).controller!;
    controller.selection = const TextSelection.collapsed(offset: 3);
    await tester.pump();
    await tester.tap(find.widgetWithIcon(IconButton, Icons.emoji_emotions_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('👍'));
    await tester.pumpAndSettle();
    expect(controller.text, 'Hi 👍73');
    expect(controller.selection, const TextSelection.collapsed(offset: 5));
    await tester.tap(find.widgetWithIcon(ElevatedButton, Icons.send));
    await tester.pump();
    expect(sent.single.message, 'Hi 👍73');
  });

  testWidgets('APRS draft waits for acceptance and preserves subsequent edits', (tester) async {
    final bus = DataBrokerClient();
    addTearDown(bus.dispose);
    for (final setting in <String, Object>{
      'CallSign': 'N0CALL', 'StationId': 7, 'AprsIsEnabled': 1, 'AprsDestination': 'W1AW',
    }.entries) {
      bus.dispatch(deviceId: 0, name: setting.key, data: setting.value);
    }
    final sent = <AprsSendMessageData>[];
    bus.subscribe(deviceId: 1, name: 'SendAprsMessage', callback: (_, _, data) {
      if (data is AprsSendMessageData) sent.add(data);
    });
    await tester.pumpWidget(app(const AprsTab()));
    await tester.tap(find.text('All APRS Messages').first);
    await tester.pump();
    final input = find.byType(TextField).last;
    await tester.enterText(input, 'Hello');
    await tester.pump();
    await tester.tap(find.widgetWithIcon(ElevatedButton, Icons.send));
    await tester.pump();
    expect(sent.single.message, 'Hello');
    expect(tester.widget<TextField>(input).controller!.text, 'Hello');
    await tester.enterText(input, 'new draft');
    bus.dispatch(deviceId: 1, name: 'AprsMessageQueued', data: sent.single.toJson(), store: false);
    await tester.pump();
    expect(tester.widget<TextField>(input).controller!.text, 'new draft');
    await tester.tap(find.widgetWithIcon(ElevatedButton, Icons.send));
    await tester.pump();
    bus.dispatch(deviceId: 1, name: 'AprsSendError',
      data: {'reason': 'control', 'detail': 'unsupported'}, store: false);
    await tester.pump();
    expect(tester.widget<TextField>(input).controller!.text, 'new draft');
    expect(find.text('APRS messages cannot contain control characters such as line breaks or tabs.'), findsOneWidget);
    await tester.tap(find.widgetWithIcon(ElevatedButton, Icons.send));
    await tester.pump();
    bus.dispatch(deviceId: 1, name: 'AprsMessageQueued', data: sent.last.toJson(), store: false);
    await tester.pump();
    expect(tester.widget<TextField>(input).controller!.text, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('narrow composer offers explicit internet-only without an RF radio', (tester) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final bus = DataBrokerClient();
    addTearDown(bus.dispose);
    bus.dispatch(deviceId: 0, name: 'CallSign', data: 'N0CALL');
    bus.dispatch(deviceId: 0, name: 'AprsDestination', data: 'W1AW');
    final sent = <AprsSendMessageData>[];
    bus.subscribe(deviceId: 1, name: 'SendAprsMessage', callback: (_, _, data) {
      if (data is AprsSendMessageData) sent.add(data);
    });
    await tester.pumpWidget(app(const AprsTab()));
    await tester.tap(find.text('All APRS Messages').first);
    await tester.pump();
    await tester.tap(find.byTooltip('Automatic'));
    await tester.pumpAndSettle();
    for (final label in ['RF only', 'Internet only', 'RF + internet']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.widgetWithText(CheckedPopupMenuItem<AprsLinkPolicy>, 'Internet only'));
    await tester.pumpAndSettle();
    final input = find.byType(TextField).last;
    await tester.enterText(input, 'Hello');
    await tester.pump();
    await tester.tap(find.widgetWithIcon(ElevatedButton, Icons.send));
    await tester.pump();
    expect(sent.single.policy, AprsLinkPolicy.internetOnly);
    expect(sent.single.radioDeviceId, -1);
    expect(tester.takeException(), isNull);
    bus.dispatch(deviceId: 1, name: 'AprsMessageQueued', data: sent.single.toJson(), store: false);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('unconfirmed APRS queue requests keep the draft and permit recovery', (tester) async {
    DataBroker.dispatch(deviceId: 0, name: 'CallSign', data: 'N0CALL');
    DataBroker.dispatch(deviceId: 0, name: 'AprsIsEnabled', data: 1);
    DataBroker.dispatch(deviceId: 0, name: 'AprsDestination', data: 'W1AW');
    await tester.pumpWidget(app(const AprsTab()));
    await tester.tap(find.text('All APRS Messages').first);
    await tester.pump();
    final input = find.byType(TextField).last;
    await tester.enterText(input, 'keep me');
    await tester.pump();
    final button = find.widgetWithIcon(ElevatedButton, Icons.send);
    await tester.tap(button);
    await tester.pump();
    expect(tester.widget<ElevatedButton>(button).onPressed, isNull);
    await tester.pump(const Duration(seconds: 31));
    expect(tester.widget<TextField>(input).controller!.text, 'keep me');
    expect(tester.widget<ElevatedButton>(button).onPressed, isNotNull);
    expect(find.text('No queue confirmation received. Your draft was kept; check the outbox before resending.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('outbox updates replace the cached delivery label and expose controls', (tester) async {
    DataBroker.dispatch(deviceId: 0, name: 'CallSign', data: 'N0CALL');
    DataBroker.dispatch(deviceId: 0, name: 'StationId', data: 7);
    final outgoing = AprsOutgoingMessage(id: 'tracked', source: 'N0CALL-7', destination: 'W1AW',
      text: 'Hello', created: DateTime(2026), radioDeviceId: -1, linkPolicy: AprsLinkPolicy.internetOnly, authenticated: false,
      parts: const [AprsOutboxPart(wireId: 1, text: 'Hello', state: AprsDelivery.sent, attempts: 1)]);
    DataBroker.dispatch(deviceId: 1, name: 'AprsOutbox', data: [outgoing.toJson()]);
    await tester.pumpWidget(app(const AprsTab()));
    await tester.tap(find.text('All APRS Messages').first);
    await tester.pump();
    final ax = Tnc2Codec.decode('N0CALL-7>APRS::W1AW     :Hello{1')!..incoming = false;
    DataBroker.dispatch(deviceId: 1, name: 'AprsFrame',
      data: AprsFrameEventArgs(AprsPacket.parse(ax)!, ax, null), store: false);
    await tester.pump();
    expect(messages(tester).single.route, contains('Submitted'));
    final answered = outgoing.withParts([outgoing.parts.single.update(state: AprsDelivery.delivered)]);
    DataBroker.dispatch(deviceId: 1, name: 'AprsOutbox', data: [answered.toJson()]);
    await tester.pump();
    expect(messages(tester).single.route, contains('Acknowledged'));
    expect(messages(tester).single.icon, Icons.done_all);
    final paused = outgoing.withParts([outgoing.parts.single.update(state: AprsDelivery.paused)]);
    DataBroker.dispatch(deviceId: 1, name: 'AprsOutbox', data: [paused.toJson()]);
    await tester.tap(find.byTooltip('APRS outbox'));
    await tester.pumpAndSettle();
    expect(find.text('Retry / resume'), findsOneWidget);
    expect(find.text('Stop retries'), findsOneWidget);
    expect(find.text('Retry defaults for new messages'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('APRS eviction retains existing message objects and stable IDs', (
    tester,
  ) async {
    DataBroker.dispatch(deviceId: 0, name: 'AprsShowTelemetry', data: 1);
    await tester.pumpWidget(app(const AprsTab()));
    await tester.tap(find.text('All APRS Messages').first);
    await tester.pump();
    for (var i = 0; i < 1000; i++) {
      packet(i, internet: true);
    }
    await tester.pump();
    final retained = messages(tester)[1];
    packet(1000, internet: true);
    await tester.pump();
    expect(messages(tester), hasLength(1000));
    expect(identical(messages(tester).first, retained), isTrue);
    expect(messages(tester).last.message, contains('status 1000'));
    packet(1001, internet: false);
    await tester.pump();
    expect(messages(tester), hasLength(1001));
    expect(identical(messages(tester).first, retained), isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('RF live history is bounded independently of internet history', (
    tester,
  ) async {
    DataBroker.dispatch(deviceId: 0, name: 'AprsShowTelemetry', data: 1);
    await tester.pumpWidget(app(const AprsTab()));
    await tester.tap(find.text('All APRS Messages').first);
    await tester.pump();
    packet(0, internet: true);
    for (var i = 1; i <= 1002; i++) {
      packet(i, internet: false);
    }
    await tester.pump();
    expect(messages(tester), hasLength(1001));
    expect(messages(tester).first.message, contains('status 0'));
    expect(messages(tester)[1].message, contains('status 3'));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Comms live presentation obeys the stored history window', (
    tester,
  ) async {
    await tester.pumpWidget(app(const CommsTab()));
    for (var i = 0; i < 1002; i++) {
      DataBroker.dispatch(
        deviceId: 2,
        name: 'TextReady',
        store: false,
        data: {
          'text': 'message $i',
          'completed': true,
          'encoding': 'Voice',
          'time': DateTime(2026, 1, 1).millisecondsSinceEpoch + i,
        },
      );
    }
    await tester.pump();
    expect(messages(tester), hasLength(1000));
    expect(messages(tester).first.message, 'message 2');
    expect(messages(tester).map((m) => m.id).toSet(), hasLength(1000));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('APRS restores and prepends merged history inline', (
    tester,
  ) async {
    final host = DataBrokerClient();
    addTearDown(host.dispose);
    host.dispatch(deviceId: 0, name: 'AprsShowTelemetry', data: 1);
    host.dispatch(deviceId: 1, name: 'StoredChatHistoryAvailable', data: true);
    final time = DateTime(2026);
    Map<String, dynamic> stored(int n, {bool internet = false}) {
      final ax = Tnc2Codec.decode('N0CALL>APRS:>status $n')!
        ..time = time.add(Duration(seconds: n));
      return (AprsPacket.parse(ax)!..fromAprsIs = internet).toJson()!;
    }

    final requests = <Map>[];
    host.subscribe(
      deviceId: 1,
      name: 'RequestStoredChatHistory',
      callback: (_, _, data) {
        final request = data as Map;
        requests.add(request);
        final internet = request['source'] == 'internet';
        final firstRf = requests.where((r) => r['source'] == 'rf').length == 1;
        host.dispatch(
          deviceId: 1,
          name: 'StoredChatHistoryPage',
          store: false,
          data: {
            'requestId': request['requestId'],
            'hasMore': !internet && firstRf,
            'before': [
              time
                  .add(
                    Duration(
                      seconds: internet
                          ? 3
                          : firstRf
                          ? 2
                          : 0,
                    ),
                  )
                  .microsecondsSinceEpoch,
              1,
            ],
            'entries': [
              if (internet)
                {'id': 1, 'data': stored(3, internet: true)}
              else if (firstRf) ...[
                {'id': 2, 'data': stored(2)},
                {'id': 4, 'data': stored(4)},
              ] else ...[
                {'id': 0, 'data': stored(0)},
                {'id': 1, 'data': stored(1)},
              ],
            ],
          },
        );
      },
    );
    await tester.pumpWidget(app(const AprsTab()));
    packet(4, internet: false, time: time.add(const Duration(seconds: 4)));
    await tester.tap(find.text('All APRS Messages').first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Stored History'), findsNothing);
    expect(find.byType(StoredHistoryDialog), findsNothing);
    expect(requests.map((r) => r['source']), ['rf', 'rf', 'internet']);
    expect(requests.first['before'], isNull);
    expect(messages(tester).map((m) => m.message), [
      'status 0',
      'status 1',
      'status 2',
      'status 3',
      'status 4',
    ]);
    expect(messages(tester).map((m) => m.id).toSet(), hasLength(5));
    expect(find.text('Read more'), findsNothing);
    packet(5, internet: false, time: time.add(const Duration(seconds: 5)));
    await tester.pump();
    expect(messages(tester).last.message, 'status 5');
    expect(messages(tester).first.message, 'status 0');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('APRS inline history obeys conversation filters', (tester) async {
    final host = DataBrokerClient();
    addTearDown(host.dispose);
    host.dispatch(deviceId: 0, name: 'CallSign', data: 'K7VZT');
    host.dispatch(deviceId: 1, name: 'StoredChatHistoryAvailable', data: true);
    host.subscribe(
      deviceId: 1,
      name: 'RequestStoredChatHistory',
      callback: (_, _, data) {
        final request = data as Map;
        host.dispatch(
          deviceId: 1,
          name: 'StoredChatHistoryPage',
          store: false,
          data: {
            'requestId': request['requestId'],
            'hasMore': false,
            'entries': [
              if (request['source'] == 'rf')
                for (final (id, line) in [
                  (1, 'W1AW>APRS::K7VZT    :hello from W1AW'),
                  (2, 'N0CALL>APRS::K7VZT    :another conversation'),
                  (3, 'W1AW>APRS:>hidden telemetry'),
                ])
                  {
                    'id': id,
                    'data': AprsPacket.parse(Tnc2Codec.decode(line)!)!.toJson(),
                  },
            ],
          },
        );
      },
    );
    await tester.pumpWidget(app(const AprsTab()));
    host.dispatch(
      deviceId: 1,
      name: 'AprsOpenConversation',
      data: 'W1AW',
      store: false,
    );
    await tester.pumpAndSettle();
    expect(messages(tester).map((m) => m.message), ['hello from W1AW']);
    expect(find.text('Read more'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  for (final count in [0, 499, 500, 501]) {
    testWidgets('APRS thread loads 500 with accurate lookahead ($count)', (
      tester,
    ) async {
      final host = DataBrokerClient();
      addTearDown(host.dispose);
      host.dispatch(deviceId: 0, name: 'CallSign', data: 'K7VZT');
      host.dispatch(
        deviceId: 1,
        name: 'StoredChatHistoryAvailable',
        data: true,
      );
      final time = DateTime(2026);
      final requests = <Map>[];
      host.subscribe(
        deviceId: 1,
        name: 'RequestStoredChatHistory',
        callback: (_, _, data) {
          final request = data as Map;
          requests.add(request);
          final before = request['before'] as List?;
          final end = request['source'] == 'rf'
              ? before == null
                    ? count
                    : before[1] as int
              : 0;
          final start = (end - 200).clamp(0, end);
          host.dispatch(
            deviceId: 1,
            name: 'StoredChatHistoryPage',
            store: false,
            data: {
              'requestId': request['requestId'],
              'hasMore': start > 0,
              'before': [
                time
                    .add(Duration(seconds: count == 501 ? 0 : start))
                    .microsecondsSinceEpoch,
                start,
              ],
              'entries': [
                for (var i = start; i < end; i++)
                  {
                    'id': i,
                    'data': AprsPacket.parse(
                      Tnc2Codec.decode(
                          'W1AW>APRS::K7VZT    :thread message $i',
                        )!
                        ..time = time.add(
                          Duration(seconds: count == 501 ? 0 : i),
                        ),
                    )!.toJson(),
                  },
              ],
            },
          );
        },
      );
      await tester.pumpWidget(app(const AprsTab()));
      host.dispatch(
        deviceId: 1,
        name: 'AprsOpenConversation',
        data: 'W1AW',
        store: false,
      );
      await tester.pumpAndSettle();
      expect(messages(tester), hasLength(count.clamp(0, 500)));
      if (count > 0) {
        expect(messages(tester).last.message, 'thread message ${count - 1}');
        expect(
          messages(tester).first.message,
          'thread message ${(count - 500).clamp(0, count)}',
        );
      }
      final chat = tester.widget<ChatWidget>(find.byType(ChatWidget));
      expect(chat.historyHeader == null, count <= 500);
      if (count > 500) {
        final retained = messages(tester).last;
        await tester.scrollUntilVisible(
          find.text('Read more'),
          1500,
          scrollable: find.descendant(
            of: find.byType(ChatWidget),
            matching: find.byType(Scrollable),
          ),
          maxScrolls: 100,
        );
        await tester.tap(find.text('Read more'));
        await tester.pumpAndSettle();
        expect(messages(tester), hasLength(count));
        expect(messages(tester).first.message, 'thread message 0');
        expect(identical(messages(tester).last, retained), isTrue);
        expect(
          tester.widget<ChatWidget>(find.byType(ChatWidget)).historyHeader,
          isNull,
        );
      }
      expect(requests, isNotEmpty);
      expect(requests.every((request) => request['peer'] == 'W1AW'), isTrue);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('APRS switches threads without sharing history availability', (
    tester,
  ) async {
    final host = DataBrokerClient();
    addTearDown(host.dispose);
    host.dispatch(deviceId: 0, name: 'CallSign', data: 'K7VZT');
    host.dispatch(deviceId: 1, name: 'StoredChatHistoryAvailable', data: true);
    final requests = <Map>[];
    host.subscribe(
      deviceId: 1,
      name: 'RequestStoredChatHistory',
      callback: (_, _, data) => requests.add(data as Map),
    );
    await tester.pumpWidget(app(const AprsTab()));
    void open(String peer) => host.dispatch(
      deviceId: 1,
      name: 'AprsOpenConversation',
      data: peer,
      store: false,
    );
    void respond(Map request, String sender) => host.dispatch(
      deviceId: 1,
      name: 'StoredChatHistoryPage',
      store: false,
      data: {
        'requestId': request['requestId'],
        'hasMore': false,
        'entries': [
          if (request['source'] == 'rf')
            {
              'id': 1,
              'data': AprsPacket.parse(
                Tnc2Codec.decode('$sender>APRS::K7VZT    :hello from $sender')!,
              )!.toJson(),
            },
        ],
      },
    );
    open('W1AW');
    await tester.pump();
    final stale = requests.last;
    open('N0CALL');
    await tester.pump();
    expect(requests.last['peer'], 'N0CALL');
    respond(stale, 'W1AW');
    await tester.pump();
    expect(messages(tester), isEmpty);
    respond(requests.last, 'N0CALL');
    await tester.pump();
    respond(requests.last, 'N0CALL');
    await tester.pumpAndSettle();
    expect(messages(tester).single.message, 'hello from N0CALL');
    expect(
      tester.widget<ChatWidget>(find.byType(ChatWidget)).historyHeader,
      isNull,
    );
    open('W1AW');
    await tester.pump();
    expect(requests.last['peer'], 'W1AW');
    expect(requests.last['before'], isNull);
    respond(requests.last, 'W1AW');
    await tester.pump();
    respond(requests.last, 'W1AW');
    await tester.pumpAndSettle();
    expect(messages(tester).single.message, 'hello from W1AW');
    expect(
      tester.widget<ChatWidget>(find.byType(ChatWidget)).historyHeader,
      isNull,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'APRS All Messages merges sources before selecting its last 500',
    (tester) async {
      final host = DataBrokerClient();
      addTearDown(host.dispose);
      host.dispatch(deviceId: 0, name: 'AprsShowTelemetry', data: 1);
      host.dispatch(
        deviceId: 1,
        name: 'StoredChatHistoryAvailable',
        data: true,
      );
      final time = DateTime(2026);
      final requests = <Map>[];
      host.subscribe(
        deviceId: 1,
        name: 'RequestStoredChatHistory',
        callback: (_, _, data) {
          final request = data as Map;
          requests.add(request);
          final internet = request['source'] == 'internet';
          final before = request['before'] as List?;
          final indices = [
            for (var i = 0; i < 602; i++)
              if (i.isOdd == internet &&
                  (before == null ||
                      time.add(Duration(seconds: i)).microsecondsSinceEpoch <
                          (before[0] as int)))
                i,
          ];
          final page = indices.reversed.take(200).toList().reversed.toList();
          host.dispatch(
            deviceId: 1,
            name: 'StoredChatHistoryPage',
            store: false,
            data: {
              'requestId': request['requestId'],
              'hasMore': indices.length > 200,
              'before': page.isEmpty
                  ? null
                  : [
                      time
                          .add(Duration(seconds: page.first))
                          .microsecondsSinceEpoch,
                      page.first,
                    ],
              'entries': [
                for (final i in page)
                  {
                    'id': i,
                    'data': (AprsPacket.parse(
                      Tnc2Codec.decode('N0CALL>APRS:>status $i')!
                        ..time = time.add(Duration(seconds: i)),
                    )!..fromAprsIs = internet).toJson(),
                  },
              ],
            },
          );
        },
      );
      await tester.pumpWidget(app(const AprsTab()));
      await tester.tap(find.text('All APRS Messages').first);
      await tester.pumpAndSettle();
      expect(messages(tester), hasLength(500));
      expect(messages(tester).first.message, 'status 102');
      expect(messages(tester).last.message, 'status 601');
      expect(messages(tester).map((m) => m.message), [
        for (var i = 102; i < 602; i++) 'status $i',
      ]);
      final chatScroll = find.descendant(
        of: find.byType(ChatWidget),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Read more'),
        1500,
        scrollable: chatScroll,
        maxScrolls: 100,
      );
      await tester.tap(find.text('Read more'));
      await tester.pumpAndSettle();
      expect(messages(tester), hasLength(602));
      expect(messages(tester).first.message, 'status 0');
      expect(
        tester.widget<ChatWidget>(find.byType(ChatWidget)).historyHeader,
        isNull,
      );
      host.dispatch(
        deviceId: 1,
        name: 'AprsShowContactList',
        data: null,
        store: false,
      );
      await tester.pump();
      await tester.tap(find.text('All APRS Messages').first);
      await tester.pumpAndSettle();
      expect(messages(tester), hasLength(500));
      expect(messages(tester).first.message, 'status 102');
      expect(requests.any((r) => r['source'] == 'internet'), isTrue);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('APRS ignores retransmission-only pages when checking for more', (
    tester,
  ) async {
    final host = DataBrokerClient();
    addTearDown(host.dispose);
    host.dispatch(deviceId: 0, name: 'CallSign', data: 'K7VZT');
    host.dispatch(deviceId: 1, name: 'StoredChatHistoryAvailable', data: true);
    final time = DateTime(2026);
    var rfPages = 0;
    host.subscribe(
      deviceId: 1,
      name: 'RequestStoredChatHistory',
      callback: (_, _, data) {
        final request = data as Map;
        final internet = request['source'] == 'internet';
        if (!internet) rfPages++;
        final end = (500 - (rfPages - 1) * 200).clamp(0, 500);
        final start = (end - 200).clamp(0, end);
        final indices = internet
            ? <int>[]
            : rfPages <= 3
            ? [for (var i = start; i < end; i++) i]
            : [0];
        host.dispatch(
          deviceId: 1,
          name: 'StoredChatHistoryPage',
          store: false,
          data: {
            'requestId': request['requestId'],
            'hasMore': !internet && rfPages < 4,
            'before': [
              time
                  .add(Duration(seconds: rfPages <= 3 ? start + 1 : 0))
                  .microsecondsSinceEpoch,
              1,
            ],
            'entries': [
              for (final i in indices)
                {
                  'id': i,
                  'data': AprsPacket.parse(
                    Tnc2Codec.decode('W1AW>APRS::K7VZT    :message $i')!
                      ..time = time.add(
                        Duration(seconds: rfPages <= 3 ? i + 1 : i),
                      ),
                  )!.toJson(),
                },
            ],
          },
        );
      },
    );
    await tester.pumpWidget(app(const AprsTab()));
    host.dispatch(
      deviceId: 1,
      name: 'AprsOpenConversation',
      data: 'W1AW',
      store: false,
    );
    await tester.pumpAndSettle();
    expect(rfPages, 4);
    expect(messages(tester), hasLength(500));
    expect(
      tester.widget<ChatWidget>(find.byType(ChatWidget)).historyHeader,
      isNull,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('APRS history retries errors and ignores stale cleared pages', (
    tester,
  ) async {
    final host = DataBrokerClient();
    addTearDown(host.dispose);
    final requests = <Map>[];
    host.dispatch(deviceId: 1, name: 'StoredChatHistoryAvailable', data: true);
    host.subscribe(
      deviceId: 1,
      name: 'RequestStoredChatHistory',
      callback: (_, _, data) => requests.add(data as Map),
    );
    await tester.pumpWidget(app(const AprsTab()));
    await tester.tap(find.text('All APRS Messages').first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 15));
    expect(
      find.textContaining('Stored history request timed out'),
      findsOneWidget,
    );
    await tester.tap(find.text('Retry'));
    await tester.pump();
    void respond(Map request, {String? error}) => host.dispatch(
      deviceId: 1,
      name: 'StoredChatHistoryPage',
      store: false,
      data: {
        'requestId': request['requestId'],
        'error': error,
        'hasMore': false,
        'entries': [
          {
            'id': 1,
            'data': AprsPacket.parse(
              Tnc2Codec.decode('W1AW>APRS::K7VZT    :older')!,
            )!.toJson(),
          },
        ],
      },
    );
    respond(requests.first);
    await tester.pump();
    expect(messages(tester), isEmpty);
    respond(requests.last, error: 'Archive unavailable');
    await tester.pump();
    expect(find.textContaining('Archive unavailable'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    host.dispatch(
      deviceId: 1,
      name: 'ClearAprsPackets',
      data: null,
      store: false,
    );
    respond(requests.last);
    await tester.pump();
    expect(messages(tester), isEmpty);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Comms prepends archive pages inline without boundary duplicates',
    (tester) async {
      final host = DataBrokerClient();
      addTearDown(host.dispose);
      final time = DateTime(2026).millisecondsSinceEpoch;
      Map<String, Object?> entry(String text, int timestamp) => {
        'text': text,
        'time': timestamp,
        'encoding': 'Voice',
        'completed': true,
      };
      DataBroker.dispatch(
        deviceId: 1,
        name: 'StoredChatHistoryAvailable',
        data: true,
      );
      DataBroker.dispatch(
        deviceId: 1,
        name: 'DecodedTextHistory',
        data: [entry('same', time), entry('same', time)],
      );
      final requests = <Map>[];
      host.subscribe(
        deviceId: 1,
        name: 'RequestStoredChatHistory',
        callback: (_, _, data) {
          final request = data as Map;
          requests.add(request);
          final firstPage = requests.length == 1;
          host.dispatch(
            deviceId: 1,
            name: 'StoredChatHistoryPage',
            store: false,
            data: {
              'requestId': request['requestId'],
              'before': firstPage ? [time, 2] : [time - 1, 0],
              'hasMore': firstPage,
              'entries': firstPage
                  ? [
                      {'id': 2, 'data': entry('same', time)},
                      {'id': 3, 'data': entry('same', time)},
                    ]
                  : [
                      {'id': 0, 'data': entry('older', time - 1)},
                      {'id': 1, 'data': entry('same', time)},
                    ],
            },
          );
        },
      );
      await tester.pumpWidget(app(const CommsTab()));
      expect(find.byTooltip('Stored History'), findsNothing);
      final retained = messages(tester).last;
      await tester.tap(find.text('Show more'));
      await tester.pumpAndSettle();
      expect(requests, hasLength(2));
      expect(requests.first['before'], [time + 1, 0]);
      expect(requests.last['before'], [time, 2]);
      expect(messages(tester).map((m) => m.message), [
        'older',
        'same',
        'same',
        'same',
      ]);
      expect(messages(tester).map((m) => m.id).toSet(), hasLength(4));
      expect(identical(messages(tester).last, retained), isTrue);
      expect(find.byType(StoredHistoryDialog), findsNothing);
      expect(find.text('Show more'), findsNothing);
      host.dispatch(
        deviceId: 2,
        name: 'TextReady',
        store: false,
        data: entry('live', time + 1),
      );
      await tester.pump();
      expect(messages(tester).last.message, 'live');
      expect(messages(tester).first.message, 'older');
      for (var i = 0; i < 1000; i++) {
        host.dispatch(
          deviceId: 2,
          name: 'TextReady',
          store: false,
          data: entry('live $i', time + 2 + i),
        );
      }
      await tester.pump();
      expect(messages(tester), hasLength(1005));
      expect(messages(tester).first.message, 'older');
      expect(messages(tester).last.message, 'live 999');
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Comms history retries timeouts and ignores stale or cleared pages',
    (tester) async {
      final host = DataBrokerClient();
      addTearDown(host.dispose);
      final requests = <Map>[];
      host.subscribe(
        deviceId: 1,
        name: 'RequestStoredChatHistory',
        callback: (_, _, data) => requests.add(data as Map),
      );
      host.dispatch(
        deviceId: 1,
        name: 'StoredChatHistoryAvailable',
        data: true,
      );
      await tester.pumpWidget(app(const CommsTab()));
      await tester.tap(find.text('Show more'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Show more'), findsNothing);
      await tester.pump(const Duration(seconds: 15));
      expect(
        find.textContaining('Stored history request timed out'),
        findsOneWidget,
      );
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(requests, hasLength(2));
      void respond(Map request, {String? error}) => host.dispatch(
        deviceId: 1,
        name: 'StoredChatHistoryPage',
        store: false,
        data: {
          'requestId': request['requestId'],
          'error': error,
          'hasMore': false,
          'entries': [
            {
              'id': 1,
              'data': {
                'text': 'older',
                'time': DateTime(2026).millisecondsSinceEpoch,
                'encoding': 'Voice',
              },
            },
          ],
        },
      );
      respond(requests.first);
      await tester.pump();
      expect(messages(tester), isEmpty);
      respond(requests.last, error: 'Archive unavailable');
      await tester.pump();
      expect(find.textContaining('Archive unavailable'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pump();
      host.dispatch(
        deviceId: 1,
        name: 'VoiceTextCleared',
        data: null,
        store: false,
      );
      respond(requests.last);
      await tester.pump();
      expect(messages(tester), isEmpty);
      expect(find.text('Show more'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('prepending history preserves the chat scroll position', (
    tester,
  ) async {
    final history = [
      for (var i = 20; i < 60; i++)
        ChatMessage(
          id: '$i',
          route: '',
          senderCallsign: '',
          message: 'message $i',
          time: DateTime(2026).add(Duration(minutes: i)),
          isSender: false,
        ),
    ];
    Widget chat() => app(
      ChatWidget(messages: history, historyHeader: const Text('Show more')),
    );
    await tester.pumpWidget(chat());
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    // Even near the live end, a history prepend must not trigger auto-scroll.
    position.jumpTo(40);
    await tester.pumpAndSettle();
    history.insert(
      0,
      ChatMessage(
        id: 'older',
        route: '',
        senderCallsign: '',
        message: 'older',
        time: DateTime(2026),
        isSender: false,
      ),
    );
    await tester.pumpWidget(chat());
    await tester.pumpAndSettle();
    expect(position.pixels, 40);

    await tester.scrollUntilVisible(
      find.text('Show more'),
      300,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();
    expect(find.text('Show more').hitTestable(), findsOneWidget);
    final anchor = tester.getTopLeft(find.text('older'));
    final offset = position.pixels;
    history.insert(
      0,
      ChatMessage(
        id: 'oldest',
        route: '',
        senderCallsign: '',
        message: 'oldest',
        time: DateTime(2025),
        isSender: false,
      ),
    );
    await tester.pumpWidget(chat());
    await tester.pumpAndSettle();
    expect(position.pixels, offset);
    expect(tester.getTopLeft(find.text('older')), anchor);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('archive navigation replaces pages and ignores stale responses', (
    tester,
  ) async {
    final host = DataBrokerClient();
    addTearDown(host.dispose);
    String? lastId;
    var pageIndex = 0;
    host.subscribe(
      deviceId: 1,
      name: 'RequestStoredChatHistory',
      callback: (_, _, data) {
        final request = data as Map;
        lastId = request['requestId'] as String;
        host.dispatch(
          deviceId: 1,
          name: 'StoredChatHistoryPage',
          store: false,
          data: {
            'requestId': lastId,
            'before': [1, pageIndex],
            'hasMore': true,
            'entries': [
              for (var i = 0; i < 200; i++)
                {
                  'id': i,
                  'data': {'text': 'page ${pageIndex}_$i'},
                },
            ],
          },
        );
        pageIndex++;
      },
    );
    await tester.pumpWidget(
      app(
        StoredHistoryDialog(
          sources: const {'comms': 'Comms'},
          messageBuilder: (data, id) => ChatMessage(
            id: '$id',
            route: '',
            senderCallsign: '',
            message: data['text'] as String,
            time: DateTime(2026),
            isSender: false,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(messages(tester), hasLength(200));
    final first = messages(tester).first;
    await tester.tap(find.byTooltip('Previous page'));
    await tester.pump();
    expect(messages(tester), hasLength(200));
    expect(messages(tester).first.message, 'page 1_0');
    expect(messages(tester).contains(first), isFalse);
    host.dispatch(
      deviceId: 1,
      name: 'StoredChatHistoryPage',
      store: false,
      data: {'requestId': 'stale', 'entries': []},
    );
    await tester.pump();
    expect(messages(tester), hasLength(200));
    await tester.pumpWidget(const SizedBox());
  });
}
