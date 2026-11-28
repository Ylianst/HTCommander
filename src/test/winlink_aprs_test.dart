import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/aprs/aprs_events.dart';
import 'package:htcommander/aprs/aprs_outbox.dart';
import 'package:htcommander/aprs/aprs_packet.dart';
import 'package:htcommander/aprsis/tnc2_codec.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/widgets/aprs_tab.dart';
import 'package:htcommander/winlink/winlink_utils.dart';

void main() {
  test('APRSLink only recognizes complete three-position login prompts', () {
    expect(WinlinkSecurity.aprsLoginChallenge('Login [734]:'), '734');
    expect(WinlinkSecurity.aprsLoginChallenge(' Login [123]: '), '123');
    for (final text in [
      'Login [034]:',
      'Login [73]:',
      'Login [7345]:',
      'Login [734]',
      'Please Login [734]:',
      'Login [734]: extra',
    ]) {
      expect(WinlinkSecurity.aprsLoginChallenge(text), isNull);
    }
  });

  test(
    'APRSLink replies preserve case, repeated positions and wire safety',
    () {
      for (final (challenge, password, required) in [
        ('734', 'AbC123x', 'xC1'),
        ('111', 'aBC1234', 'aaa'),
        ('123', '!:"1234', '!:"'),
      ]) {
        for (var i = 0; i < 30; i++) {
          final response = WinlinkSecurity.aprsLoginResponse(
            challenge,
            password,
          );
          expect(response.length, 6);
          final remaining = response.split('');
          for (final character in required.split('')) {
            expect(remaining.remove(character), isTrue);
          }
          expect(remaining, hasLength(3));
          expect(splitAprsMessage(response, 'WLNK'), [response]);
        }
      }
      for (final (challenge, password) in [
        ('734', 'short'),
        ('034', 'AbC123x'),
        ('1234', 'AbC123x'),
        ('111', '{bcdefg'),
        ('111', ' bcdefg'),
        ('111', 'ébcdefg'),
      ]) {
        expect(
          () => WinlinkSecurity.aprsLoginResponse(challenge, password),
          throwsFormatException,
        );
      }
    },
  );

  group('WLNK conversation', () {
    setUp(DataBroker.reset);
    tearDown(DataBroker.reset);

    void setting(String name, Object data, {int device = 0}) =>
        DataBroker.dispatch(deviceId: device, name: name, data: data);

    void packet(String sender, String text, {String addressee = 'N0CALL-7'}) {
      final ax = Tnc2Codec.decode(
        '$sender>APRS::${addressee.padRight(9)}:$text',
      )!;
      ax.time = DateTime.now();
      DataBroker.dispatch(
        deviceId: 1,
        name: 'AprsFrame',
        data: AprsFrameEventArgs(AprsPacket.parse(ax)!, ax, null),
        store: false,
      );
    }

    void open(String peer) => DataBroker.dispatch(
      deviceId: 1,
      name: 'AprsOpenConversation',
      data: peer,
      store: false,
    );

    Future<void> start(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      setting('CallSign', 'N0CALL');
      setting('StationId', 7);
      setting('AprsIsEnabled', 1);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: AprsTab()),
        ),
      );
    }

    testWidgets(
      'command menu prepares fixed commands and numbered reads without sending',
      (tester) async {
        final requests = <AprsSendMessageData>[];
        final bus = DataBrokerClient();
        addTearDown(bus.dispose);
        bus.subscribe(
          deviceId: 1,
          name: 'SendAprsMessage',
          callback: (_, _, data) {
            if (data is AprsSendMessageData) requests.add(data);
          },
        );
        await start(tester);
        tester.view.physicalSize = const Size(360, 760);
        open('WLNK-0');
        await tester.pumpAndSettle();
        final menu = find.byTooltip('APRSLink commands');
        expect(tester.getSize(menu), const Size(40, 40));
        final input = find.byType(TextField).last;
        for (final label in [
          'List pending mail (L)',
          'Find 3 nearby gateways (G3)',
          'List email aliases (AL)',
          'Help (H)',
          'Service information (I)',
          'Log out (BYE)',
        ]) {
          await tester.enterText(input, '');
          await tester.pump();
          await tester.tap(menu);
          await tester.pumpAndSettle();
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
          final command = label.substring(
            label.lastIndexOf('(') + 1,
            label.length - 1,
          );
          expect(tester.widget<TextField>(input).controller!.text, command);
          expect(find.byType(AlertDialog), findsNothing);
        }
        await tester.enterText(input, '');
        await tester.pump();
        await tester.tap(menu);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Read mail (R#)'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(DropdownButtonFormField<int>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('5').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(input).controller!.text, 'R5');
        await tester.tap(menu);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Log out (BYE)'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('replaces your current draft'),
          findsOneWidget,
        );
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(input).controller!.text, 'R5');
        await tester.tap(menu);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Log out (BYE)'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(input).controller!.text, 'BYE');
        expect(requests, isEmpty);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'command menu stays in WLNK-0 and respects transmit and pending compose state',
      (tester) async {
        final bus = DataBrokerClient();
        addTearDown(bus.dispose);
        AprsSendMessageData? request;
        bus.subscribe(
          deviceId: 1,
          name: 'SendAprsMessage',
          callback: (_, _, data) {
            if (data is AprsSendMessageData) request = data;
          },
        );
        await start(tester);
        for (final peer in ['WLNK-1', 'W1AW', 'OTA', 'WXBOT']) {
          open(peer);
          await tester.pump();
          expect(find.byTooltip('APRSLink commands'), findsNothing);
        }
        open('WLNK');
        await tester.pump();
        setting('AllowTransmit', 0);
        await tester.pump();
        await tester.tap(find.byTooltip('APRSLink commands'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widgetList<PopupMenuItem<String>>(
                find.byType(PopupMenuItem<String>),
              )
              .every((item) => !item.enabled),
          isTrue,
        );
        await tester.tapAt(const Offset(10, 700));
        await tester.pumpAndSettle();
        setting('AllowTransmit', 1);
        await tester.pump();
        await tester.enterText(find.byType(TextField).last, 'L');
        await tester.pump();
        await tester.tap(find.widgetWithIcon(ElevatedButton, Icons.send));
        await tester.pump();
        expect(request?.destination, 'WLNK');
        expect(request?.message, 'L');
        await tester.tap(find.byTooltip('APRSLink commands'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widgetList<PopupMenuItem<String>>(
                find.byType(PopupMenuItem<String>),
              )
              .every((item) => !item.enabled),
          isTrue,
        );
        await tester.tapAt(const Offset(10, 700));
        await tester.pumpAndSettle();
        bus.dispatch(
          deviceId: 1,
          name: 'AprsMessageQueued',
          data: request!.toJson(),
          store: false,
        );
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'only local incoming WLNK-0 prompts offer a draft, never auto-send',
      (tester) async {
        setting('WinlinkPassword', 'AbC123x');
        final requests = <AprsSendMessageData>[];
        final bus = DataBrokerClient();
        addTearDown(bus.dispose);
        bus.subscribe(
          deviceId: 1,
          name: 'SendAprsMessage',
          callback: (_, _, data) {
            if (data is AprsSendMessageData) requests.add(data);
          },
        );
        await start(tester);
        packet('WLNK-0', 'Login [734]:');
        packet('WLNK-0', 'Login [734]: extra');
        packet('WLNK-0', 'Login [734]:', addressee: 'W1AW');
        packet('N0CALL-7', 'Login [734]:', addressee: 'WLNK-0');
        packet('WLNK-1', 'Login [734]:');
        packet('W1AW', 'Login [734]:');
        open('WLNK-1');
        await tester.pump();
        expect(find.text('Prepare login response'), findsNothing);
        open('W1AW');
        await tester.pump();
        expect(find.text('Prepare login response'), findsNothing);
        open('WLNK-0');
        await tester.pump();
        expect(find.text('Prepare login response'), findsOneWidget);
        final input = find.byType(TextField).last;
        await tester.enterText(input, 'existing draft');
        await tester.pump();
        await tester.tap(find.text('Prepare login response'));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        final response = tester.widget<TextField>(input).controller!.text;
        expect(response.length, 6);
        for (final character in ['x', 'C', '1']) {
          expect(response, contains(character));
        }
        expect(requests, isEmpty);
        await tester.tap(find.widgetWithIcon(ElevatedButton, Icons.send));
        await tester.pump();
        expect(requests, hasLength(1));
        expect(requests.single.destination, 'WLNK');
        expect(requests.single.message, response);
        bus.dispatch(
          deviceId: 1,
          name: 'AprsMessageQueued',
          data: requests.single.toJson(),
          store: false,
        );
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'missing and too-short passwords report errors without replacing drafts',
      (tester) async {
        await start(tester);
        packet('WLNK-0', 'Login [734]:');
        open('WLNK');
        await tester.pump();
        final input = find.byType(TextField).last;
        await tester.enterText(input, 'keep this');
        await tester.pump();
        await tester.tap(find.text('Prepare login response'));
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          find.textContaining('Set your Winlink password'),
          findsOneWidget,
        );
        expect(tester.widget<TextField>(input).controller!.text, 'keep this');
        ScaffoldMessenger.of(tester.element(input)).removeCurrentSnackBar();
        await tester.pumpAndSettle();
        setting('WinlinkPassword', 'short');
        await tester.tap(find.text('Prepare login response'));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(
          find.textContaining('too short for this challenge'),
          findsOneWidget,
        );
        expect(tester.widget<TextField>(input).controller!.text, 'keep this');
        await tester.pumpWidget(const SizedBox());
      },
    );
  });
}
