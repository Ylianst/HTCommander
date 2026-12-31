import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/dialogs/meshcore_dialogs.dart';
import 'package:htcommander/meshcore/meshcore_message.dart';
import 'package:htcommander/meshcore/meshcore_block_list.dart';
import 'package:htcommander/models/station_info.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/widgets/aprs_tab.dart';
import 'package:htcommander/widgets/chat_widget.dart';
import 'package:htcommander/widgets/meshcore_tab.dart';
import 'package:htcommander/widgets/tab_visibility.dart';
import 'package:htcommander/meshcore/meshcore_protocol.dart';
import 'package:htcommander/meshcore/meshcore_reaction.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  const radioKey =
      '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff';
  final tabMenu = find.image(const AssetImage('assets/images/MenuIcon.png'));
  setUp(DataBroker.reset);
  tearDown(DataBroker.reset);

  void dispatch(String name, Object? data, {int deviceId = 204}) {
    DataBroker.dispatch(deviceId: deviceId, name: name, data: data);
  }

  Future<void> pumpTab(WidgetTester tester, Widget tab, double width) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: tab),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openMessageMenu(WidgetTester tester, String text) async {
    await tester.tap(
      find.descendant(of: find.byType(ChatWidget), matching: find.text(text)),
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('MeshCore GIF messages load only when previewed', (tester) async {
    dispatch('MeshCoreSupport', 1, deviceId: 0);
    dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
    dispatch('MeshCoreOpenConversation', 'group:public');
    await pumpTab(tester, const MeshCoreTab(), 390);
    dispatch(
      'MeshCoreMessage',
      MeshCoreMessage(
        id: 1,
        radioKey: radioKey,
        time: DateTime.fromMillisecondsSinceEpoch(1000),
        senderTime: 1,
        kind: MeshCoreKind.group,
        peer: 'public',
        outgoing: false,
        sender: 'Alice',
        text: 'g:a5viI92PAF89q',
        state: MeshCoreDelivery.received,
      ).toJson(),
    );
    await tester.pumpAndSettle();

    final chat = find.byType(ChatWidget);
    expect(
      find.descendant(of: chat, matching: find.text('g:a5viI92PAF89q')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: chat, matching: find.text('GIF')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: chat, matching: find.byType(Image)),
      findsNothing,
    );

    await tester.tap(find.descendant(of: chat, matching: find.text('GIF')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.descendant(of: chat, matching: find.text('GIF')), findsNothing);
    expect(
      find.descendant(of: chat, matching: find.text('g:a5viI92PAF89q')),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('MeshCore menu sends quick and picker reactions', (tester) async {
    dispatch('MeshCoreSupport', 1, deviceId: 0);
    dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
    dispatch('MeshCoreChannels', [
      {'index': 0, 'key': 'public', 'name': 'Public', 'kind': 'public'},
    ]);
    dispatch('MeshCoreOpenConversation', 'group:public');
    final broker = DataBrokerClient();
    addTearDown(broker.dispose);
    final sent = <Map>[];
    broker.subscribe(
      deviceId: 204,
      name: 'MeshCoreSendGroup',
      callback: (_, _, data) => sent.add(data as Map),
    );
    final target = MeshCoreMessage(
      id: 1,
      radioKey: radioKey,
      time: DateTime.fromMillisecondsSinceEpoch(1000),
      senderTime: 1,
      kind: MeshCoreKind.group,
      peer: 'public',
      outgoing: false,
      sender: 'Alice',
      text: 'Hello',
      state: MeshCoreDelivery.received,
    );
    await pumpTab(tester, const MeshCoreTab(), 390);
    dispatch('MeshCoreMessage', target.toJson());
    await tester.pumpAndSettle();

    final picker = find.byType(DefaultTabController);
    final more = find.byWidgetPredicate(
      (widget) =>
          widget is IconButton &&
          widget.tooltip == 'React' &&
          widget.icon is Icon &&
          (widget.icon as Icon).icon == Icons.more_horiz,
    );
    for (final (emoji, usePicker) in [('👍', false), ('😀', true)]) {
      await openMessageMenu(tester, 'Hello');
      final details = find.widgetWithText(PopupMenuItem<String>, 'Details...');
      final moreCenter = tester.getCenter(more);
      expect(moreCenter.dy, lessThan(tester.getTopLeft(details).dy));
      var previousX = double.negativeInfinity;
      for (final quickEmoji in ['👍', '❤️', '😂']) {
        final center = tester.getCenter(find.text(quickEmoji));
        expect(center.dy, closeTo(moreCenter.dy, 1));
        expect(center.dx, greaterThan(previousX));
        expect(center.dx, lessThan(moreCenter.dx));
        previousX = center.dx;
      }

      if (usePicker) {
        await tester.tap(more);
        await tester.pumpAndSettle();
        expect(sent, isEmpty);
        expect(
          tester.getRect(picker).contains(tester.getCenter(find.text(emoji))),
          isTrue,
        );
      }
      await tester.tap(find.text(emoji));
      await tester.pumpAndSettle();
      expect(picker, findsNothing);
      expect(more, findsNothing);
      expect(sent, hasLength(1));
      final request = sent.removeLast();
      expect(request['isReaction'], isTrue);
      expect(request['peer'], 'public');
      expect(
        request['text'],
        '@[Alice]$emoji\n${MeshCoreReactionCodec.meshCoreOneHash('Hello', 1)}',
      );
      dispatch('MeshCoreReply:${request['requestId']}', {
        'op': 'sendGroup',
        'ok': true,
        'radioKey': radioKey,
      });
      await tester.pumpAndSettle();
    }

    target.addReaction('👍', 'Me');
    dispatch('MeshCoreMessage', target.toJson());
    await tester.pumpAndSettle();
    expect(find.text('👍 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final (width, group) in [(390.0, true), (1000.0, false)]) {
    testWidgets(
      'anchored emoji picker edits and sends a MeshCore draft at width $width',
      (tester) async {
        const peer = '020202020202';
        dispatch('MeshCoreSupport', 1, deviceId: 0);
        dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
        dispatch('MeshCoreChannels', [
          {'index': 0, 'key': 'public', 'name': 'Public', 'kind': 'public'},
        ]);
        dispatch(
          'MeshCoreOpenConversation',
          group ? 'group:public' : 'user:$peer',
        );
        final broker = DataBrokerClient();
        addTearDown(broker.dispose);
        final sent = <Map>[];
        broker.subscribe(
          deviceId: 204,
          name: group ? 'MeshCoreSendGroup' : 'MeshCoreSendDirect',
          callback: (_, _, data) => sent.add(data as Map),
        );
        await pumpTab(tester, const MeshCoreTab(), width);

        final composer = find.byType(TextField);
        final field = tester.widget<TextField>(composer);
        final controller = field.controller!;
        final picker = find.byTooltip('Insert emoji');
        final send = find.widgetWithIcon(ElevatedButton, Icons.send);

        void expectPickerAboveButton() {
          final buttonBounds = tester.getRect(
            find.widgetWithIcon(IconButton, Icons.emoji_emotions_outlined),
          );
          final pickerBounds = tester.getRect(
            find.byType(DefaultTabController),
          );
          expect(pickerBounds.right, closeTo(buttonBounds.right, 1));
          expect(buttonBounds.top - pickerBounds.bottom, closeTo(4, 1));
          expect(pickerBounds.left, lessThan(buttonBounds.left));
          expect(pickerBounds.left, greaterThanOrEqualTo(0));
          expect(pickerBounds.top, greaterThanOrEqualTo(0));
        }

        final limit = group
            ? maxChannelTextBytes('')
            : MeshCoreConst.maxDirectTextBytes;
        final suffix = 'x' * (limit - 4);
        final draft = 'A.$suffix';
        await tester.enterText(composer, draft);
        controller.selection = const TextSelection(
          baseOffset: 2,
          extentOffset: 1,
        );
        await tester.pump();

        await tester.tap(picker);
        await tester.pumpAndSettle();
        expectPickerAboveButton();
        tester.view.physicalSize = Size(group ? 370 : 700, 740);
        await tester.pumpAndSettle();
        expectPickerAboveButton();
        if (group) {
          tester.view.viewInsets = const FakeViewPadding(bottom: 240);
          await tester.pumpAndSettle();
          expectPickerAboveButton();
          tester.view.resetViewInsets();
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byType(CloseButton));
        await tester.pumpAndSettle();
        expect(controller.text, draft);

        controller.selection = const TextSelection(
          baseOffset: 2,
          extentOffset: 1,
        );
        await tester.tap(picker);
        await tester.pumpAndSettle();
        expect(find.text('😀'), findsOneWidget);
        await tester.tap(find.byTooltip('Symbols'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('❤️'));
        await tester.pumpAndSettle();

        final withEmoji = 'A❤️$suffix';
        expect(controller.text, withEmoji);
        expect(controller.selection, const TextSelection.collapsed(offset: 3));
        expect(field.focusNode!.hasFocus, isTrue);
        expect(sent, isEmpty);
        expect(find.text('-3 bytes left'), findsOneWidget);
        expect(tester.widget<ElevatedButton>(send).onPressed, isNull);

        final fits = withEmoji.substring(0, withEmoji.length - 3);
        await tester.enterText(composer, fits);
        await tester.pump();
        expect(find.text('0 bytes left'), findsOneWidget);
        await tester.tap(send);
        await tester.pump();
        expect(sent.single['text'], fits);
        expect(sent.single['peer'], group ? 'public' : peer);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets('MeshCore channel QR encodes the copied invite link', (
    tester,
  ) async {
    const channelName = 'Field & Team';
    const secret = '0123456789abcdef0123456789abcdef';
    dispatch('MeshCoreSupport', 1, deviceId: 0);
    dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
    dispatch('MeshCoreChannels', [
      {'index': 3, 'key': 'private', 'name': channelName, 'kind': 'private'},
    ]);
    final broker = DataBrokerClient();
    addTearDown(broker.dispose);
    broker.subscribe(
      deviceId: 204,
      name: 'MeshCoreChannelDetails',
      callback: (_, _, data) {
        final request = data as Map;
        expect(request['index'], 3);
        expect(request['radioKey'], radioKey);
        dispatch('MeshCoreReply:${request['requestId']}', {
          'op': 'channelDetails',
          'ok': true,
          'data': {'name': channelName, 'secret': secret},
        });
      },
    );
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await pumpTab(tester, const MeshCoreTab(), 390);
    await tester.tap(tabMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Contacts and channels'));
    await tester.pumpAndSettle();
    final groupTab = find.widgetWithText(Tab, 'Group');
    await tester.ensureVisible(groupTab);
    await tester.pumpAndSettle();
    await tester.tap(groupTab);
    await tester.pumpAndSettle();

    final menu = find.descendant(
      of: find.widgetWithText(ListTile, channelName),
      matching: find.byType(PopupMenuButton<String>),
    );
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy link'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(channelName));
    await tester.pumpAndSettle();
    final actions = find.byTooltip('Channel actions');
    expect(
      tester.getTopRight(find.byType(ChatWidget)) - tester.getTopRight(actions),
      const Offset(12, -12),
    );
    await tester.tap(actions);
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Copy link'), findsOneWidget);
    await tester.tap(find.text('Show QR code'));
    await tester.pumpAndSettle();

    final link = copied!;
    expect(parseMeshCoreChannelLink(link), (name: channelName, secret: secret));
    final qr = find.byType(QrImageView);
    final rendered =
        tester
                .widget<CustomPaint>(
                  find.descendant(of: qr, matching: find.byType(CustomPaint)),
                )
                .painter!
            as QrPainter;
    final expected = QrPainter(
      data: link,
      version: QrVersions.auto,
      gapless: true,
    );
    await tester.runAsync(() async {
      final actualImage = await rendered.toImageData(200);
      final expectedImage = await expected.toImageData(200);
      expect(
        actualImage!.buffer.asUint8List(),
        expectedImage!.buffer.asUint8List(),
      );
    });
    expect(
      find.text(
        'Anyone with this code can read and send messages on the channel.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(TextButton, 'Close'));
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsNothing);
  });

  testWidgets('MeshCore channel actions respect flood scope support', (
    tester,
  ) async {
    dispatch('MeshCoreSupport', 1, deviceId: 0);
    dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
    dispatch('MeshCoreChannels', [
      {
        'index': 3,
        'key': 'private',
        'name': 'Field Team',
        'kind': 'private',
        'floodScopeMode': 'region',
        'floodScopeName': 'field',
      },
    ]);
    dispatch('MeshCoreOpenConversation', 'group:private');
    final broker = DataBrokerClient();
    addTearDown(broker.dispose);
    final requests = <Map>[];
    broker.subscribe(
      deviceId: 204,
      name: 'MeshCoreSetChannelFloodScope',
      callback: (_, _, data) {
        final request = data as Map;
        requests.add(request);
        dispatch('MeshCoreReply:${request['requestId']}', {
          'op': 'setChannelFloodScope',
          'ok': true,
        });
      },
    );
    await pumpTab(tester, const MeshCoreTab(), 1000);
    final actions = find.byTooltip('Channel actions');
    expect(
      tester.getTopRight(find.byType(ChatWidget)) - tester.getTopRight(actions),
      const Offset(12, -12),
    );
    await tester.tap(actions);
    await tester.pumpAndSettle();
    expect(find.text('Flood scope'), findsNothing);
    await tester.tapAt(const Offset(10, 400));
    await tester.pumpAndSettle();

    dispatch('MeshCoreInfo', {
      'capabilities': {'firmwareVersionCode': 12},
    });
    await tester.pumpAndSettle();
    await tester.tap(actions);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flood scope'));
    await tester.pumpAndSettle();
    expect(find.text('field'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'new-region');
    await tester.tap(find.widgetWithText(FilledButton, 'OK'));
    await tester.pumpAndSettle();
    expect(requests, hasLength(1));
    expect(requests.single, containsPair('index', 3));
    expect(requests.single, containsPair('radioKey', radioKey));
    expect(requests.single, containsPair('mode', 'region'));
    expect(requests.single, containsPair('name', 'new-region'));
  });

  testWidgets('MeshCore contact actions share and broadcast the contact', (
    tester,
  ) async {
    final contact = MeshCoreContact(
      publicKey: hexToBytes('02' * 32),
      type: MeshCoreAdvType.chat,
      name: 'Alice',
    );
    dispatch('MeshCoreSupport', 1, deviceId: 0);
    dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
    dispatch('MeshCoreContacts', [
      {...contact.toJson(), 'onDevice': true},
    ]);
    dispatch('MeshCoreOpenConversation', 'user:${contact.prefixHex}');
    final broker = DataBrokerClient();
    addTearDown(broker.dispose);
    final requests = <Map>[];
    broker.subscribe(
      deviceId: 204,
      name: 'MeshCoreShareContact',
      callback: (_, _, data) {
        final request = data as Map;
        requests.add(request);
        dispatch('MeshCoreReply:${request['requestId']}', {
          'op': 'shareContact',
          'ok': true,
        });
      },
    );
    await pumpTab(tester, const MeshCoreTab(), 1000);
    expect(find.byTooltip('Channel actions'), findsNothing);
    final actions = find.byTooltip('Contact actions');
    expect(
      tester.getTopRight(find.byType(ChatWidget)) - tester.getTopRight(actions),
      const Offset(84, -20),
    );

    await tester.tap(actions);
    await tester.pumpAndSettle();
    expect(find.text('Save to radio'), findsNothing);
    await tester.tap(find.text('Show QR code'));
    await tester.pumpAndSettle();
    final rendered =
        tester
                .widget<CustomPaint>(
                  find.descendant(
                    of: find.byType(QrImageView),
                    matching: find.byType(CustomPaint),
                  ),
                )
                .painter!
            as QrPainter;
    await tester.runAsync(() async {
      final actualImage = await rendered.toImageData(200);
      final expectedImage = await QrPainter(
        data: contact.link,
        version: QrVersions.auto,
        gapless: true,
      ).toImageData(200);
      expect(
        actualImage!.buffer.asUint8List(),
        expectedImage!.buffer.asUint8List(),
      );
    });
    await tester.tap(find.widgetWithText(TextButton, 'Close'));
    await tester.pumpAndSettle();

    await tester.tap(actions);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Broadcast contact'));
    await tester.pumpAndSettle();
    expect(requests, hasLength(1));
    expect(requests.single, containsPair('key', contact.publicKeyHex));
    expect(requests.single, containsPair('radioKey', radioKey));
  });

  for (final width in [390.0, 1000.0]) {
    testWidgets(
      'message blocking and offline unblocking keep channel and direct identities separate at width $width',
      (tester) async {
        dispatch('MeshCoreSupport', 1, deviceId: 0);
        dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
        final contact = MeshCoreContact(
          publicKey: hexToBytes('02' * 32),
          type: MeshCoreAdvType.chat,
          name: 'Alice',
        );
        dispatch('MeshCoreContacts', [
          {...contact.toJson(), 'onDevice': true},
        ]);
        dispatch('MeshCoreChannels', [
          {'index': 0, 'key': 'public', 'name': 'Public', 'kind': 'public'},
        ]);
        dispatch('MeshCoreOpenConversation', 'group:public');
        final broker = DataBrokerClient();
        addTearDown(broker.dispose);
        final blocked = <MeshCoreBlockedStation>[];
        final requests = <Map>[];
        broker.subscribe(
          deviceId: 204,
          name: 'MeshCoreSetStationBlocked',
          callback: (_, _, data) {
            final request = data as Map;
            requests.add(request);
            final station = MeshCoreBlockedStation.fromJson(request);
            blocked.removeWhere(
              (entry) => entry.kind == station.kind && entry.id == station.id,
            );
            if (request['blocked'] == true) blocked.add(station);
            dispatch('MeshCoreBlockedStations', {
              'entries': MeshCoreBlockList(blocked).toJson(),
            });
            dispatch('MeshCoreReply:${request['requestId']}', {
              'op': 'setStationBlocked',
              'ok': true,
              'radioKey': radioKey,
            });
          },
        );
        await pumpTab(tester, const MeshCoreTab(), width);
        void message(
          int id,
          String sender,
          String text, {
          bool direct = false,
          bool outgoing = false,
        }) {
          dispatch(
            'MeshCoreMessage',
            MeshCoreMessage(
              id: id,
              radioKey: radioKey,
              time: DateTime.now(),
              senderTime: id,
              kind: direct ? MeshCoreKind.user : MeshCoreKind.group,
              peer: direct ? contact.prefixHex : 'public',
              outgoing: outgoing,
              sender: sender,
              text: text,
              state: outgoing
                  ? MeshCoreDelivery.sent
                  : MeshCoreDelivery.received,
            ).toJson(),
          );
        }

        Finder chatText(String text) => find.descendant(
          of: find.byType(ChatWidget),
          matching: find.text(text),
        );
        message(1, 'Alice', 'Incoming channel text');
        message(2, 'Alice', 'Incoming direct text', direct: true);
        message(3, 'Alice', 'Outgoing channel text', outgoing: true);
        message(4, 'Bob', 'Other sender text');
        await tester.pumpAndSettle();
        await openMessageMenu(tester, 'Outgoing channel text');
        expect(find.text('Block station'), findsNothing);
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        await openMessageMenu(tester, 'Incoming channel text');
        await tester.tap(find.text('Block station'));
        await tester.pumpAndSettle();
        expect(requests.last['kind'], MeshCoreKind.group);
        expect(requests.last['id'], 'Alice');
        expect(chatText('Incoming channel text'), findsNothing);
        expect(chatText('Outgoing channel text'), findsOneWidget);
        expect(chatText('Other sender text'), findsOneWidget);
        message(5, 'Alice', 'Blocked live text');
        await tester.pumpAndSettle();
        expect(chatText('Blocked live text'), findsNothing);
        dispatch('MeshCoreOpenConversation', 'user:${contact.prefixHex}');
        await tester.pumpAndSettle();
        expect(chatText('Incoming direct text'), findsOneWidget);
        await openMessageMenu(tester, 'Incoming direct text');
        await tester.tap(find.text('Block station'));
        await tester.pumpAndSettle();
        expect(requests.last['kind'], MeshCoreKind.user);
        expect(requests.last['id'], contact.prefixHex);
        expect(chatText('Incoming direct text'), findsNothing);
        dispatch('MeshCoreState', {
          'state': 'disconnected',
          'radioKey': radioKey,
        });
        await tester.pumpAndSettle();
        await tester.tap(tabMenu);
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(
            AppLocalizations.of(
              tester.element(find.byType(MeshCoreTab)),
            ).meshManage,
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Blocked'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Blocked'));
        await tester.pumpAndSettle();
        final dialog = find.byType(AlertDialog);
        final blockedTiles = find.ancestor(
          of: find.descendant(of: dialog, matching: find.byIcon(Icons.block)),
          matching: find.byType(ListTile),
        );
        final names = find.descendant(
          of: blockedTiles,
          matching: find.text('Alice'),
        );
        expect(names, findsNWidgets(2));
        final search = find.descendant(
          of: dialog,
          matching: find.byType(TextField),
        );
        await tester.enterText(search, contact.prefixHex);
        await tester.pumpAndSettle();
        expect(names, findsOneWidget);
        await tester.tap(find.byTooltip('Unblock station'));
        await tester.pumpAndSettle();
        expect(blocked.single.kind, MeshCoreKind.group);
        expect(requests.last['blocked'], isFalse);
        expect(requests.last.containsKey('radioKey'), isFalse);
        await tester.enterText(search, '');
        await tester.pumpAndSettle();
        expect(names, findsOneWidget);
        await tester.tap(find.byTooltip('Unblock station'));
        await tester.pumpAndSettle();
        expect(find.text('No blocked stations'), findsOneWidget);
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
        expect(chatText('Incoming direct text'), findsOneWidget);
        dispatch('MeshCoreOpenConversation', 'group:public');
        await tester.pumpAndSettle();
        expect(chatText('Incoming channel text'), findsOneWidget);
        expect(chatText('Blocked live text'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets('MeshCore type labels are concise at width $width', (
      tester,
    ) async {
      dispatch('MeshCoreSupport', 1, deviceId: 0);
      dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
      final contact = MeshCoreContact(
        publicKey: hexToBytes('02' * 32),
        type: MeshCoreAdvType.chat,
        name: 'Friend',
      );
      dispatch('MeshCoreContacts', [
        {...contact.toJson(), 'onDevice': true},
      ]);
      dispatch('MeshCoreChannels', [
        {'index': 0, 'key': 'public', 'name': 'Public', 'kind': 'public'},
      ]);
      await pumpTab(tester, const MeshCoreTab(), width);
      expect(
        find.descendant(
          of: find.widgetWithText(ListTile, 'Friend'),
          matching: find.text('User'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.widgetWithText(ListTile, 'Public'),
          matching: find.text('Group'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(PopupMenuButton<bool>, 'Add...'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(PopupMenuItem<bool>, 'User'), findsOneWidget);
      expect(find.widgetWithText(PopupMenuItem<bool>, 'Group'), findsOneWidget);
      expect(find.text('MeshCore User'), findsNothing);
      expect(find.text('MeshCore Group'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets(
      'Replay prepares channel drafts without sending at width $width',
      (tester) async {
        dispatch('MeshCoreSupport', 1, deviceId: 0);
        dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
        dispatch('MeshCoreChannels', [
          {'index': 0, 'key': 'public', 'name': 'Public', 'kind': 'public'},
        ]);
        dispatch('MeshCoreOpenConversation', 'group:public');
        final broker = DataBrokerClient();
        addTearDown(broker.dispose);
        final sent = <Map>[];
        broker.subscribe(
          deviceId: 204,
          name: 'MeshCoreSendGroup',
          callback: (_, _, data) => sent.add(data as Map),
        );
        await pumpTab(tester, const MeshCoreTab(), width);
        for (final (id, sender, outgoing) in [
          (1, 'Alice', false),
          (2, 'Bob station', false),
          (3, 'Me', true),
        ]) {
          dispatch(
            'MeshCoreMessage',
            MeshCoreMessage(
              id: id,
              radioKey: radioKey,
              time: DateTime.now(),
              senderTime: id,
              kind: MeshCoreKind.group,
              peer: 'public',
              outgoing: outgoing,
              sender: sender,
              text: 'Message from $sender',
              state: outgoing
                  ? MeshCoreDelivery.sent
                  : MeshCoreDelivery.received,
            ).toJson(),
          );
        }
        await tester.pumpAndSettle();
        await openMessageMenu(tester, 'Message from Me');
        expect(find.text('Replay'), findsNothing);
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        TextField composer() =>
            tester.widget<TextField>(find.byType(TextField));
        Future<void> replay(String sender) async {
          await openMessageMenu(tester, 'Message from $sender');
          await tester.tap(find.text('Replay'));
          await tester.pumpAndSettle();
        }

        await replay('Alice');
        expect(composer().controller!.text, '@[Alice] ');
        expect(
          composer().controller!.selection,
          const TextSelection.collapsed(offset: 9),
        );
        expect(tester.testTextInput.hasAnyClients, isTrue);
        tester.testTextInput.enterText('@[Alice] Ready to type');
        await tester.pump();
        expect(composer().controller!.text, '@[Alice] Ready to type');
        expect(sent, isEmpty);

        for (final (draft, expected) in [
          ('', '@[Alice] '),
          ('Draft body', '@[Alice] Draft body'),
          ('@[Old] Draft body', '@[Alice] Draft body'),
          ('@[Old]  Keep spacing', '@[Alice]  Keep spacing'),
          ('@[Old]Body', '@[Alice] Body'),
          ('Body @[Old]', '@[Alice] Body @[Old]'),
          ('@[] Literal prefix', '@[Alice] @[] Literal prefix'),
          ('x' * 200, '@[Alice] ${'x' * 200}'),
        ]) {
          await tester.enterText(find.byType(TextField), draft);
          await replay('Alice');
          expect(composer().controller!.text, expected);
          expect(
            composer().controller!.selection,
            TextSelection.collapsed(offset: expected.length),
          );
          expect(composer().focusNode!.hasFocus, isTrue);
          expect(sent, isEmpty);
        }
        expect(
          tester
              .widget<ElevatedButton>(
                find.widgetWithIcon(ElevatedButton, Icons.send),
              )
              .onPressed,
          isNull,
        );
        await tester.enterText(find.byType(TextField), '@[Alice] Draft body');
        await replay('Bob station');
        await replay('Bob station');
        expect(composer().controller!.text, '@[Bob station] Draft body');
        expect(sent, isEmpty);

        await tester.enterText(find.byType(TextField), 'Pending draft');
        await tester.pump();
        await tester.tap(find.byIcon(Icons.send));
        await tester.pump();
        expect(sent.single['text'], 'Pending draft');
        await replay('Alice');
        dispatch('MeshCoreResult', {
          'op': 'sendGroup',
          'ok': true,
          'radioKey': radioKey,
          'requestId': sent.single['requestId'],
        });
        await tester.pumpAndSettle();
        expect(composer().controller!.text, '@[Alice] Pending draft');
        expect(sent, hasLength(1));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'right-click hides an offline user chat without selecting it and reopening restores history at width $width',
      (tester) async {
        dispatch('MeshCoreSupport', 1, deviceId: 0);
        dispatch('MeshCoreState', {
          'state': 'disconnected',
          'radioKey': radioKey,
        });
        final friend = MeshCoreContact(
          publicKey: hexToBytes('02' * 32),
          type: MeshCoreAdvType.chat,
          name: 'Friend',
        );
        final other = MeshCoreContact(
          publicKey: hexToBytes('03' * 32),
          type: MeshCoreAdvType.chat,
          name: 'Other',
        );
        dispatch('MeshCoreContacts', [
          {...friend.toJson(), 'onDevice': true},
          {...other.toJson(), 'onDevice': true},
        ]);
        dispatch('MeshCoreMessageList', {
          'radioKey': radioKey,
          'messages': [
            MeshCoreMessage(
              id: 1,
              radioKey: radioKey,
              time: DateTime.now(),
              senderTime: 1,
              kind: 'user',
              peer: friend.prefixHex,
              outgoing: false,
              sender: 'Friend',
              text: 'Kept chat history',
              state: MeshCoreDelivery.received,
            ).toJson(),
          ],
        });
        dispatch('MeshCoreUnread', {
          'radioKey': radioKey,
          'counts': {'user:${friend.prefixHex}': 1},
        });
        final broker = DataBrokerClient();
        addTearDown(broker.dispose);
        final changes = <Map>[];
        final reads = <Map>[];
        broker.subscribe(
          deviceId: 204,
          name: 'MeshCoreMarkRead',
          callback: (_, _, data) => reads.add(data as Map),
        );
        broker.subscribe(
          deviceId: 204,
          name: 'MeshCoreSetConversationHidden',
          callback: (_, _, data) {
            final request = data as Map;
            changes.add(request);
            dispatch('MeshCoreHiddenConversations', {
              'radioKey': radioKey,
              'conversations': [
                if (request['hidden'] == true)
                  '${request['kind']}:${request['peer']}',
              ],
            });
            dispatch('MeshCoreReply:${request['requestId']}', {
              'op': 'setConversationHidden',
              'ok': true,
              'radioKey': radioKey,
            });
          },
        );
        await pumpTab(tester, const MeshCoreTab(), width);
        dispatch(
          'MeshCoreMessageList',
          DataBroker.getValueDynamic(204, 'MeshCoreMessageList'),
        );
        await tester.pumpAndSettle();
        if (width >= 720) {
          await tester.tap(find.widgetWithText(ListTile, 'Other'));
          await tester.pumpAndSettle();
        }
        await tester.tap(
          find.widgetWithText(ListTile, 'Friend'),
          buttons: kSecondaryMouseButton,
        );
        await tester.pumpAndSettle();
        expect(reads, isEmpty);
        await tester.tap(find.text('Hide chat'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ElevatedButton, 'Hide chat'));
        await tester.pumpAndSettle();
        expect(changes.single['kind'], 'user');
        expect(changes.single['peer'], friend.prefixHex);
        expect(changes.single['radioKey'], radioKey);
        expect(changes.single['hidden'], isTrue);
        expect(find.widgetWithText(ListTile, 'Friend'), findsNothing);
        expect(find.widgetWithText(ListTile, 'Other'), findsOneWidget);
        expect(reads, isEmpty);
        if (width >= 720) {
          expect(find.text('MeshCore - Other'), findsOneWidget);
        }
        dispatch('MeshCoreOpenConversation', 'user:${friend.prefixHex}');
        await tester.pumpAndSettle();
        expect(changes.last['hidden'], isFalse);
        expect(find.text('MeshCore - Friend'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(ChatWidget),
            matching: find.text('Kept chat history'),
          ),
          findsWidgets,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'sent and received MeshCore messages highlight all mentions at width $width',
      (tester) async {
        dispatch('MeshCoreSupport', 1, deviceId: 0);
        dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
        dispatch('MeshCoreOpenConversation', 'group:public');
        await pumpTab(tester, const MeshCoreTab(), width);
        const text = 'Hello @[Test station], also @[Other station].';
        for (final outgoing in [false, true]) {
          dispatch(
            'MeshCoreMessage',
            MeshCoreMessage(
              id: outgoing ? 2 : 1,
              radioKey: radioKey,
              time: DateTime.now(),
              senderTime: 7,
              kind: MeshCoreKind.group,
              peer: 'public',
              outgoing: outgoing,
              sender: outgoing ? 'Me' : 'Friend',
              text: text,
              state: outgoing
                  ? MeshCoreDelivery.sent
                  : MeshCoreDelivery.received,
            ).toJson(),
          );
        }
        await tester.pumpAndSettle();
        final messages = tester
            .widget<ChatWidget>(find.byType(ChatWidget))
            .messages;
        expect(messages, hasLength(2));
        for (final message in messages) {
          expect(message.message, text);
          final spans = message.bodySpans!.whereType<TextSpan>().toList();
          final mentions = spans.where(
            (span) => span.style?.backgroundColor != null,
          );
          expect(mentions.map((span) => span.text), [
            '@[Test station]',
            '@[Other station]',
          ]);
          expect(spans.map((span) => span.text).join(), text);
          expect(spans.last.style, isNull);
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'contact and channel unread badges update and hide at zero at width $width',
      (tester) async {
        dispatch('MeshCoreSupport', 1, deviceId: 0);
        dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
        final contact = MeshCoreContact(
          publicKey: hexToBytes('02' * 32),
          type: MeshCoreAdvType.chat,
          name: 'Friend',
        );
        dispatch('MeshCoreContacts', [
          {...contact.toJson(), 'onDevice': true},
        ]);
        dispatch('MeshCoreChannels', [
          {'index': 0, 'key': 'public', 'name': 'Public', 'kind': 'public'},
        ]);
        void unread(int direct, int group, {String radio = radioKey}) =>
            dispatch('MeshCoreUnread', {
              'radioKey': radio,
              'counts': {
                'user:${contact.prefixHex}': direct,
                'group:public': group,
              },
            });
        Finder badge(String title) => find.descendant(
          of: find.widgetWithText(ListTile, title),
          matching: find.byType(Badge),
        );
        Finder count(String title, String value) =>
            find.descendant(of: badge(title), matching: find.text(value));
        unread(3, 12);
        await pumpTab(tester, const MeshCoreTab(), width);
        expect(count('Friend', '3'), findsOneWidget);
        expect(count('Public', '12'), findsOneWidget);
        expect(
          tester.widget<Badge>(badge('Friend')).backgroundColor,
          Colors.red.shade700,
        );
        unread(42, 99, radio: 'another-radio');
        await tester.pumpAndSettle();
        expect(count('Friend', '3'), findsOneWidget);
        expect(count('Public', '12'), findsOneWidget);
        unread(0, 120);
        await tester.pumpAndSettle();
        expect(count('Friend', '3'), findsNothing);
        expect(count('Friend', '0'), findsNothing);
        expect(count('Public', '120'), findsOneWidget);
        unread(0, 0);
        await tester.pumpAndSettle();
        expect(count('Public', '120'), findsNothing);
        expect(count('Public', '0'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'outgoing retry and repeat counts update live and in history at width $width',
      (tester) async {
        dispatch('MeshCoreSupport', 1, deviceId: 0);
        dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
        final direct = MeshCoreMessage(
          id: 1,
          radioKey: radioKey,
          time: DateTime.now(),
          senderTime: 7,
          kind: MeshCoreKind.user,
          peer: '0123456789ab',
          outgoing: true,
          sender: 'Me',
          text: 'Direct test',
          state: MeshCoreDelivery.sent,
        );
        final group = MeshCoreMessage(
          id: 2,
          radioKey: radioKey,
          time: DateTime.now(),
          senderTime: 8,
          kind: MeshCoreKind.group,
          peer: 'test-channel',
          outgoing: true,
          sender: 'Me',
          text: 'Channel test',
          state: MeshCoreDelivery.sent,
        );
        final broker = DataBrokerClient();
        addTearDown(broker.dispose);
        broker.subscribe(
          deviceId: 204,
          name: 'MeshCoreQueryMessages',
          callback: (_, _, data) {
            final query = data as Map;
            expect(query['kind'], MeshCoreKind.group);
            expect(query['peer'], group.peer);
            dispatch('MeshCoreReply:${query['requestId']}', {
              'op': 'queryMessages',
              'ok': true,
              'radioKey': radioKey,
              'data': {
                'messages': [group.toJson()],
                'hasMore': false,
              },
            });
          },
        );
        await pumpTab(tester, const MeshCoreTab(), width);
        expect(find.text('All MeshCore Messages'), findsNothing);
        dispatch('MeshCoreMessage', direct.toJson());
        dispatch('MeshCoreMessage', group.toJson());
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, direct.peer));
        await tester.pumpAndSettle();
        expect(find.textContaining('Retries: 0'), findsOneWidget);
        expect(find.textContaining('Heard repeats: 0'), findsNothing);
        direct.retryCount = 2;
        group.repeatCount = 3;
        dispatch('MeshCoreMessage', direct.toJson());
        dispatch('MeshCoreMessage', group.toJson());
        await tester.pumpAndSettle();
        expect(find.textContaining('Retries: 2'), findsOneWidget);
        expect(find.textContaining('Heard repeats: 3'), findsNothing);
        dispatch('MeshCoreShowContactList', null);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, group.peer));
        await tester.pumpAndSettle();
        expect(find.textContaining('Heard repeats: 3'), findsOneWidget);
        expect(find.textContaining('Retries: 2'), findsNothing);
        dispatch('MeshCoreMessage', {
          ...group.toJson(),
          'id': 3,
          'text': 'Another channel test',
        });
        await tester.pumpAndSettle();
        expect(find.textContaining('Heard repeats: 3'), findsNWidgets(2));
        await tester.tap(tabMenu);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Search history'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Heard repeats: 3'), findsOneWidget);
        group.repeatCount = 4;
        dispatch('MeshCoreMessage', group.toJson());
        await tester.pumpAndSettle();
        expect(find.textContaining('Heard repeats: 4'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'offline radio tools disable mutations without overflowing at width $width',
      (tester) async {
        dispatch('MeshCoreSupport', 1, deviceId: 0);
        dispatch('MeshCoreState', {
          'state': 'disconnected',
          'radioKey': radioKey,
        });
        dispatch('MeshCoreInfo', {
          'name': 'Cached companion',
          'freqMhz': 915.25,
          'bwKhz': 125,
          'sf': 7,
          'cr': 5,
          'txPower': 22,
          'telemetryFlags': 0,
          'advertLocationPolicy': 0,
          'pathHashMode': 0,
          'capabilities': {},
        });
        await pumpTab(tester, const MeshCoreTab(), width);
        await tester.tap(tabMenu);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Radio tools'));
        await tester.pumpAndSettle();
        expect(find.text('Cached companion'), findsOneWidget);
        expect(
          tester
              .widget<TextButton>(
                find.widgetWithText(TextButton, 'Reboot radio'),
              )
              .onPressed,
          isNull,
        );
        expect(
          tester.widget<TextField>(find.byType(TextField).first).enabled,
          isFalse,
        );
        await tester.tap(find.text('Packets'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
          isNull,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  }

  testWidgets(
    'channel context removal targets the clicked row and preserves selection on cancel or failure',
    (tester) async {
      dispatch('MeshCoreSupport', 1, deviceId: 0);
      dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
      final channels = [
        {'index': 0, 'key': 'first', 'name': 'First', 'kind': 'public'},
        {'index': 1, 'key': 'second', 'name': 'Second', 'kind': 'private'},
      ];
      dispatch('MeshCoreChannels', channels);
      dispatch('MeshCoreOpenConversation', 'group:first');
      final broker = DataBrokerClient();
      addTearDown(broker.dispose);
      final removals = <Map>[];
      var accept = false;
      broker.subscribe(
        deviceId: 204,
        name: 'MeshCoreRemoveChannel',
        callback: (_, _, data) {
          final request = data as Map;
          removals.add(request);
          if (accept) {
            dispatch('MeshCoreChannels', [channels.first]);
            dispatch('MeshCoreHiddenConversations', {
              'radioKey': radioKey,
              'conversations': ['group:second'],
            });
          }
          dispatch('MeshCoreReply:${request['requestId']}', {
            'op': 'removeChannel',
            'radioKey': radioKey,
            'ok': accept,
            if (!accept) 'error': 'Radio refused removal',
          });
        },
      );
      await pumpTab(tester, const MeshCoreTab(), 1000);
      Future<void> openRemoval() async {
        await tester.tap(
          find.widgetWithText(ListTile, 'Second'),
          buttons: kSecondaryMouseButton,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove Group from Radio'));
        await tester.pumpAndSettle();
      }

      await openRemoval();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(removals, isEmpty);
      expect(find.text('MeshCore - First'), findsOneWidget);
      await openRemoval();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(removals.single['peer'], 'second');
      expect(find.widgetWithText(ListTile, 'Second'), findsOneWidget);
      expect(find.text('MeshCore - First'), findsOneWidget);
      expect(find.textContaining('Radio refused removal'), findsOneWidget);
      accept = true;
      await openRemoval();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(removals.last['peer'], 'second');
      expect(removals.last['radioKey'], radioKey);
      expect(find.widgetWithText(ListTile, 'Second'), findsNothing);
      expect(find.text('MeshCore - First'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'long-press menus disable offline channel removal and allow hiding',
    (tester) async {
      dispatch('MeshCoreSupport', 1, deviceId: 0);
      dispatch('MeshCoreState', {
        'state': 'disconnected',
        'radioKey': radioKey,
      });
      dispatch('MeshCoreChannels', [
        {'index': 0, 'key': 'public', 'name': 'Public', 'kind': 'public'},
      ]);
      await pumpTab(tester, const MeshCoreTab(), 390);
      await tester.longPress(find.widgetWithText(ListTile, 'Public'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<PopupMenuItem<String>>(
              find.widgetWithText(
                PopupMenuItem<String>,
                'Remove Group from Radio',
              ),
            )
            .enabled,
        isFalse,
      );
      expect(
        tester
            .widget<PopupMenuItem<String>>(
              find.widgetWithText(PopupMenuItem<String>, 'Hide chat'),
            )
            .enabled,
        isTrue,
      );
      await tester.tap(find.text('Hide chat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Public'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'switching radios during a channel confirmation cannot remove another radio channel',
    (tester) async {
      dispatch('MeshCoreSupport', 1, deviceId: 0);
      dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
      dispatch('MeshCoreChannels', [
        {'index': 0, 'key': 'public', 'name': 'Public', 'kind': 'public'},
      ]);
      final broker = DataBrokerClient();
      addTearDown(broker.dispose);
      final removals = <Object?>[];
      broker.subscribe(
        deviceId: 204,
        name: 'MeshCoreRemoveChannel',
        callback: (_, _, data) => removals.add(data),
      );
      await pumpTab(tester, const MeshCoreTab(), 1000);
      await tester.tap(
        find.widgetWithText(ListTile, 'Public'),
        buttons: kSecondaryMouseButton,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove Group from Radio'));
      await tester.pumpAndSettle();
      dispatch('MeshCoreState', {
        'state': 'connected',
        'radioKey': 'another-radio',
      });
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(removals, isEmpty);
      expect(find.textContaining('different companion radio'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'radio tool refresh shows stats and closing the dialog stops capture',
    (tester) async {
      dispatch('MeshCoreSupport', 1, deviceId: 0);
      dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
      final info = {
        'name': 'Test companion',
        'freqMhz': 915.25,
        'bwKhz': 125,
        'sf': 7,
        'cr': 5,
        'txPower': 22,
        'telemetryFlags': 0,
        'advertLocationPolicy': 0,
        'pathHashMode': 0,
        'capabilities': {'pathHashMode': true},
      };
      dispatch('MeshCoreInfo', info);
      final broker = DataBrokerClient();
      addTearDown(broker.dispose);
      final captures = <Map>[];
      broker.subscribe(
        deviceId: 204,
        name: 'MeshCoreRadioTools',
        callback: (_, _, data) {
          final request = data as Map;
          dispatch('MeshCoreReply:${request['requestId']}', {
            'op': 'radioTools',
            'ok': true,
            'radioKey': radioKey,
            'data': {
              'info': info,
              'gps': false,
              'autoAddFlags': 6,
              'radio': {'noiseDbm': -120, 'snrDb': -2.0},
              'core': {'batteryMv': 4000, 'uptimeSeconds': 123},
            },
          });
        },
      );
      broker.subscribe(
        deviceId: 204,
        name: 'MeshCorePacketCapture',
        callback: (_, _, data) {
          final request = data as Map;
          captures.add(request);
          dispatch('MeshCorePackets', {
            'radioKey': radioKey,
            'capturing': request['enabled'],
            'packets': [],
          });
          if (request['requestId'] != null) {
            dispatch('MeshCoreReply:${request['requestId']}', {
              'op': 'packetCapture',
              'ok': true,
              'radioKey': radioKey,
            });
          }
        },
      );
      await pumpTab(tester, const MeshCoreTab(), 390);
      await tester.tap(tabMenu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Radio tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Statistics'));
      await tester.pumpAndSettle();
      expect(find.text('-120'), findsOneWidget);
      await tester.tap(find.text('Packets'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(captures.single['enabled'], isTrue);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(captures.last['enabled'], isFalse);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('APRS does not expose MeshCore feeds or connection controls', (
    tester,
  ) async {
    dispatch('MeshCoreSupport', 1, deviceId: 0);
    dispatch('MeshCoreChannels', [
      {'key': 'abcd', 'name': 'Mesh group'},
    ]);
    await pumpTab(tester, const AprsTab(), 1000);
    expect(find.text('All APRS Messages'), findsOneWidget);
    expect(find.text('All MeshCore Messages'), findsNothing);
    expect(find.text('Mesh group'), findsNothing);
    expect(find.byIcon(Icons.hub), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final width in [390.0, 1000.0]) {
    testWidgets('MeshCore opens retained messages and sends at width $width', (
      tester,
    ) async {
      const peer = '0123456789ab';
      dispatch('MeshCoreSupport', 1, deviceId: 0);
      dispatch('Stations', [
        StationInfo(
          callsign: peer.padRight(64, '0'),
          name: 'Mesh friend',
          stationType: StationType.meshCore,
        ).toJson(),
        StationInfo(
          callsign: 'W1AW',
          name: 'APRS friend',
          stationType: StationType.aprs,
        ).toJson(),
      ], deviceId: 0);
      dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
      dispatch('MeshCoreOpenConversation', 'user:$peer');
      final broker = DataBrokerClient();
      addTearDown(broker.dispose);
      Object? sent;
      Object? cleared;
      broker.subscribe(
        deviceId: 204,
        name: 'MeshCoreSendDirect',
        callback: (_, _, data) => sent = data,
      );
      broker.subscribe(
        deviceId: 204,
        name: 'MeshCoreClearMessages',
        callback: (_, _, data) => cleared = data,
      );
      await pumpTab(tester, const MeshCoreTab(), width);
      dispatch(
        'MeshCoreMessage',
        MeshCoreMessage(
          radioKey: radioKey,
          id: 1,
          time: DateTime.now(),
          senderTime: 0,
          kind: MeshCoreKind.user,
          peer: peer,
          outgoing: false,
          sender: 'Mesh friend',
          text: 'Mesh hello',
          state: MeshCoreDelivery.received,
        ).toJson(),
      );
      await tester.pumpAndSettle();
      expect(find.text('MeshCore - Mesh friend'), findsOneWidget);
      expect(find.text('Mesh hello'), findsWidgets);
      expect(find.text('APRS friend'), findsNothing);
      expect(
        DataBroker.getValue<String>(204, 'MeshCoreOpenConversation', ''),
        '',
      );

      await tester.enterText(find.byType(TextField), 'Mesh reply');
      await tester.pump();
      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();
      final request = sent! as Map;
      expect(request['peer'], peer);
      expect(request['text'], 'Mesh reply');
      expect(request['radioKey'], radioKey);
      expect(request['requestId'], isNotEmpty);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Mesh reply',
      );
      dispatch('MeshCoreResult', {
        'op': 'sendDirect',
        'ok': true,
        'radioKey': radioKey,
        'requestId': request['requestId'],
      });
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );

      await tester.tap(tabMenu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      expect(find.text('All MeshCore Messages'), findsNothing);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Clear'));
      await tester.pumpAndSettle();
      expect(cleared, {
        'kind': MeshCoreKind.user,
        'peer': peer,
        'radioKey': radioKey,
      });
      dispatch('MeshCoreMessagesCleared', {
        'radioKey': radioKey,
        'kind': MeshCoreKind.user,
        'peer': peer,
      });
      await tester.pumpAndSettle();
      expect(find.text('Mesh hello'), findsNothing);

      dispatch('MeshCoreShowContactList', null);
      await tester.pumpAndSettle();
      expect(find.text('All MeshCore Messages'), findsNothing);
      expect(find.widgetWithText(ListTile, 'Mesh friend'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('Replay is unavailable for direct messages or invalid senders', (
    tester,
  ) async {
    dispatch('MeshCoreSupport', 1, deviceId: 0);
    dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
    dispatch('MeshCoreOpenConversation', 'group:public');
    await pumpTab(tester, const MeshCoreTab(), 1000);
    for (final (id, sender) in [(1, ''), (2, 'Bad]name')]) {
      final text = 'Invalid sender $id';
      dispatch(
        'MeshCoreMessage',
        MeshCoreMessage(
          id: id,
          radioKey: radioKey,
          time: DateTime.now(),
          senderTime: id,
          kind: MeshCoreKind.group,
          peer: 'public',
          outgoing: false,
          sender: sender,
          text: text,
          state: MeshCoreDelivery.received,
        ).toJson(),
      );
      await tester.pumpAndSettle();
      await openMessageMenu(tester, text);
      expect(
        tester
            .widget<PopupMenuItem<String>>(
              find.widgetWithText(PopupMenuItem<String>, 'Replay'),
            )
            .enabled,
        isFalse,
      );
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
    }
    dispatch('MeshCoreOpenConversation', 'user:0123456789ab');
    dispatch(
      'MeshCoreMessage',
      MeshCoreMessage(
        id: 3,
        radioKey: radioKey,
        time: DateTime.now(),
        senderTime: 3,
        kind: MeshCoreKind.user,
        peer: '0123456789ab',
        outgoing: false,
        sender: 'Friend',
        text: 'Direct message',
        state: MeshCoreDelivery.received,
      ).toJson(),
    );
    await tester.pumpAndSettle();
    await openMessageMenu(tester, 'Direct message');
    expect(find.text('Replay'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Replay cannot change a draft after switching chats or radios', (
    tester,
  ) async {
    dispatch('MeshCoreSupport', 1, deviceId: 0);
    dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
    dispatch('MeshCoreOpenConversation', 'group:public');
    await pumpTab(tester, const MeshCoreTab(), 1000);
    dispatch(
      'MeshCoreMessage',
      MeshCoreMessage(
        id: 1,
        radioKey: radioKey,
        time: DateTime.now(),
        senderTime: 1,
        kind: MeshCoreKind.group,
        peer: 'public',
        outgoing: false,
        sender: 'Alice',
        text: 'Original chat message',
        state: MeshCoreDelivery.received,
      ).toJson(),
    );
    await tester.pumpAndSettle();
    await openMessageMenu(tester, 'Original chat message');
    dispatch('MeshCoreOpenConversation', 'group:other');
    await tester.pump();
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    controller.text = 'New chat draft';
    await tester.tap(find.text('Replay'));
    await tester.pumpAndSettle();
    expect(controller.text, 'New chat draft');
    expect(find.textContaining('The chat changed.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    dispatch('MeshCoreOpenConversation', 'group:public');
    await tester.pumpAndSettle();
    await openMessageMenu(tester, 'Original chat message');
    dispatch('MeshCoreState', {
      'state': 'connected',
      'radioKey': 'another-radio',
    });
    await tester.pump();
    await tester.tap(find.text('Replay'));
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(tester.element(find.byType(MeshCoreTab)));
    expect(find.textContaining(l10n.meshWrongRadio), findsOneWidget);
    expect(controller.text, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'drafts survive rejection, timeout and edits while waiting for acceptance',
    (tester) async {
      const peer = '0123456789ab';
      dispatch('MeshCoreSupport', 1, deviceId: 0);
      dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
      dispatch('MeshCoreOpenConversation', 'user:$peer');
      final broker = DataBrokerClient();
      addTearDown(broker.dispose);
      Map? sent;
      broker.subscribe(
        deviceId: 204,
        name: 'MeshCoreSendDirect',
        callback: (_, _, data) => sent = data as Map,
      );
      await pumpTab(tester, const MeshCoreTab(), 1000);
      String draft() =>
          tester.widget<TextField>(find.byType(TextField)).controller!.text;
      await tester.enterText(find.byType(TextField), 'draft');
      await tester.pump();
      await tester.tap(find.byIcon(Icons.send));
      await tester.pump();
      dispatch('MeshCoreResult', {
        'op': 'sendDirect',
        'ok': true,
        'radioKey': 'another-radio',
        'requestId': sent!['requestId'],
      });
      await tester.pump();
      expect(draft(), 'draft');
      dispatch('MeshCoreResult', {
        'op': 'sendDirect',
        'ok': false,
        'error': 'rejected',
        'radioKey': radioKey,
        'requestId': sent!['requestId'],
      });
      await tester.pump();
      expect(draft(), 'draft');
      expect(find.textContaining('rejected'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.send));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'edited draft');
      dispatch('MeshCoreResult', {
        'op': 'sendDirect',
        'ok': true,
        'radioKey': radioKey,
        'requestId': sent!['requestId'],
      });
      await tester.pump();
      expect(draft(), 'edited draft');
      await tester.tap(find.byIcon(Icons.send));
      await tester.pump(const Duration(seconds: 30));
      expect(draft(), 'edited draft');
      expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithIcon(ElevatedButton, Icons.send),
            )
            .onPressed,
        isNotNull,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'radio switches discard old history and stale results, even when IDs collide',
    (tester) async {
      dispatch('MeshCoreSupport', 1, deviceId: 0);
      dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
      await pumpTab(tester, const MeshCoreTab(), 1000);
      Map<String, dynamic> message(String key, String text) => MeshCoreMessage(
        id: 1,
        radioKey: key,
        time: DateTime.now(),
        senderTime: 1,
        kind: MeshCoreKind.user,
        peer: '0123456789ab',
        outgoing: false,
        sender: 'Peer',
        text: text,
        state: MeshCoreDelivery.received,
      ).toJson();
      dispatch('MeshCoreMessage', message(radioKey, 'radio A'));
      await tester.pump();
      await tester.tap(find.widgetWithText(ListTile, 'Peer'));
      await tester.pumpAndSettle();
      expect(find.text('radio A'), findsWidgets);
      dispatch('MeshCoreState', {'state': 'connected', 'radioKey': 'radio-b'});
      dispatch('MeshCoreMessage', message(radioKey, 'stale A'));
      dispatch('MeshCoreMessage', message('radio-b', 'radio B'));
      dispatch('MeshCoreMessageList', {'radioKey': radioKey, 'messages': []});
      dispatch('MeshCoreMessagesCleared', {'radioKey': radioKey});
      await tester.pump();
      await tester.tap(find.widgetWithText(ListTile, 'Peer'));
      await tester.pumpAndSettle();
      expect(find.text('radio A'), findsNothing);
      expect(find.text('stale A'), findsNothing);
      expect(find.text('radio B'), findsWidgets);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'group-name validation counts UTF-8 bytes and the automatic hashtag',
    (tester) async {
      dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
      final broker = DataBrokerClient();
      addTearDown(broker.dispose);
      Map? request;
      broker.subscribe(
        deviceId: 204,
        name: 'MeshCoreAddChannel',
        callback: (_, _, data) {
          request = data as Map;
          dispatch('MeshCoreReply:${request!['requestId']}', {
            'op': 'addChannel',
            'ok': true,
            'radioKey': radioKey,
            'peer': 'group',
          });
        },
      );
      await pumpTab(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showMeshCoreAddGroupDialog(context),
            child: const Text('Open group dialog'),
          ),
        ),
        1000,
      );
      await tester.tap(find.text('Open group dialog'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'é' * 16);
      await tester.pump();
      expect(find.text('33/31 B'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await tester.pump();
      expect(request, isNull);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'é' * 16,
      );
      await tester.enterText(find.byType(TextField), 'é' * 15);
      await tester.pump();
      expect(find.text('31/31 B'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await tester.pumpAndSettle();
      expect(request!['name'], '#${'é' * 15}');
      expect(request!['radioKey'], radioKey);
      expect(find.byType(AlertDialog), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'unread messages are not marked read while hidden or backgrounded',
    (tester) async {
      const peer = '0123456789ab';
      dispatch('MeshCoreSupport', 1, deviceId: 0);
      dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
      dispatch('MeshCoreOpenConversation', 'user:$peer');
      dispatch('MeshCoreUnread', {
        'radioKey': radioKey,
        'counts': {'user:$peer': 1},
      });
      final broker = DataBrokerClient();
      addTearDown(broker.dispose);
      final reads = <Map>[];
      broker.subscribe(
        deviceId: 204,
        name: 'MeshCoreMarkRead',
        callback: (_, _, data) {
          reads.add(data as Map);
          dispatch('MeshCoreUnread', {
            'radioKey': radioKey,
            'counts': <String, int>{},
          });
        },
      );
      Map<String, dynamic> message(int id) => MeshCoreMessage(
        id: id,
        radioKey: radioKey,
        time: DateTime.now(),
        senderTime: id,
        kind: 'user',
        peer: peer,
        outgoing: false,
        sender: 'Friend',
        text: 'incoming $id',
        state: 'received',
      ).toJson();
      await pumpTab(
        tester,
        const TabVisibility(visible: false, child: MeshCoreTab()),
        1000,
      );
      dispatch('MeshCoreMessage', message(1));
      await tester.pumpAndSettle();
      expect(reads, isEmpty);
      await pumpTab(
        tester,
        const TabVisibility(visible: true, child: MeshCoreTab()),
        1000,
      );
      expect(reads.single['throughId'], 1);
      expect(reads.single['radioKey'], radioKey);
      dispatch('MeshCoreMessage', {
        ...message(3),
        'peer': 'abcdef012345',
        'sender': 'Other friend',
        'text': 'Unread in another conversation',
      });
      dispatch('MeshCoreUnread', {
        'radioKey': radioKey,
        'counts': {'user:abcdef012345': 1},
      });
      await tester.pumpAndSettle();
      expect(reads, hasLength(1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      dispatch('MeshCoreMessage', message(2));
      dispatch('MeshCoreUnread', {
        'radioKey': radioKey,
        'counts': {'user:$peer': 1},
      });
      await tester.pumpAndSettle();
      expect(reads, hasLength(1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(reads.last['throughId'], 2);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'history search loads older pages without replacing live conversation messages',
    (tester) async {
      const peer = '0123456789ab';
      dispatch('MeshCoreSupport', 1, deviceId: 0);
      dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
      dispatch('MeshCoreOpenConversation', 'user:$peer');
      final broker = DataBrokerClient();
      addTearDown(broker.dispose);
      final queries = <Map>[];
      Map<String, dynamic> message(int id, String text) => MeshCoreMessage(
        id: id,
        radioKey: radioKey,
        time: DateTime.fromMillisecondsSinceEpoch(id),
        senderTime: id,
        kind: 'user',
        peer: peer,
        outgoing: false,
        sender: 'Friend',
        text: text,
        state: 'received',
      ).toJson();
      broker.subscribe(
        deviceId: 204,
        name: 'MeshCoreQueryMessages',
        callback: (_, _, data) {
          final query = data as Map;
          queries.add(query);
          final searching = query['query'] == 'needle';
          final older = query['before'] != null;
          dispatch('MeshCoreReply:${query['requestId']}', {
            'op': 'queryMessages',
            'ok': true,
            'radioKey': radioKey,
            'data': {
              'messages': [
                searching
                    ? message(1, 'needle match')
                    : older
                    ? message(99, 'older page')
                    : message(100, 'new history'),
              ],
              'hasMore': !searching && !older,
              'before': {'time': older ? 99 : 100, 'id': older ? 99 : 100},
            },
          });
        },
      );
      await pumpTab(tester, const MeshCoreTab(), 1000);
      dispatch('MeshCoreMessage', message(101, 'live feed'));
      await tester.pumpAndSettle();
      await tester.tap(tabMenu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Search history'));
      await tester.pumpAndSettle();
      expect(find.text('new history'), findsWidgets);
      expect(
        find.descendant(
          of: find.byType(ChatWidget),
          matching: find.text('live feed'),
        ),
        findsNothing,
      );
      await tester.tap(find.text('Load older'));
      await tester.pumpAndSettle();
      expect(queries.last['before'], {'time': 100, 'id': 100});
      expect(find.text('older page'), findsWidgets);
      final search = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.hintText == 'Search message text or sender',
      );
      await tester.enterText(search, 'needle');
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'needle',
          selection: TextSelection.collapsed(offset: 3),
        ),
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(queries.last['query'], 'needle');
      expect(queries.last['kind'], 'user');
      expect(queries.last['peer'], peer);
      expect(find.text('needle match'), findsWidgets);
      expect(find.text('older page'), findsNothing);
      final input = tester.widget<EditableText>(
        find.descendant(of: search, matching: find.byType(EditableText)),
      );
      expect(input.focusNode.hasPrimaryFocus, isTrue);
      expect(
        input.controller.selection,
        const TextSelection.collapsed(offset: 6),
      );
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'needle again',
          selection: TextSelection.collapsed(offset: 12),
        ),
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(queries.last['query'], 'needle again');
      expect(input.focusNode.hasPrimaryFocus, isTrue);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(ChatWidget),
          matching: find.text('live feed'),
        ),
        findsWidgets,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('history replies from a previous radio are discarded', (
    tester,
  ) async {
    dispatch('MeshCoreSupport', 1, deviceId: 0);
    dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
    dispatch('MeshCoreOpenConversation', 'user:0123456789ab');
    final broker = DataBrokerClient();
    addTearDown(broker.dispose);
    Map? pending;
    broker.subscribe(
      deviceId: 204,
      name: 'MeshCoreQueryMessages',
      callback: (_, _, data) {
        pending = data as Map;
      },
    );
    await pumpTab(tester, const MeshCoreTab(), 1000);
    await tester.tap(tabMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search history'));
    await tester.pump();
    expect(pending, isNotNull);
    dispatch('MeshCoreState', {
      'state': 'connected',
      'radioKey': 'different-radio',
    });
    await tester.pumpAndSettle();
    dispatch('MeshCoreReply:${pending!['requestId']}', {
      'op': 'queryMessages',
      'ok': true,
      'radioKey': radioKey,
      'data': {
        'messages': [
          MeshCoreMessage(
            id: 1,
            radioKey: radioKey,
            time: DateTime.now(),
            senderTime: 1,
            kind: 'user',
            peer: '0123456789ab',
            outgoing: false,
            sender: 'Friend',
            text: 'stale history',
            state: 'received',
          ).toJson(),
        ],
        'hasMore': false,
        'before': null,
      },
    });
    await tester.pumpAndSettle();
    expect(find.text('stale history'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'a scoped notification cannot open a same-prefix conversation on another radio',
    (tester) async {
      dispatch('MeshCoreSupport', 1, deviceId: 0);
      dispatch('MeshCoreState', {'state': 'connected', 'radioKey': radioKey});
      await pumpTab(tester, const MeshCoreTab(), 1000);
      dispatch('MeshCoreOpenConversation', {
        'radioKey': 'different-radio',
        'conversation': 'user:0123456789ab',
      });
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(
        find.text('This message belongs to a different companion radio.'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final width in [390.0, 1000.0]) {
    testWidgets(
      'offline radio contacts can open a conversation at width $width',
      (tester) async {
        dispatch('MeshCoreSupport', 1, deviceId: 0);
        dispatch('MeshCoreState', {
          'state': 'disconnected',
          'radioKey': radioKey,
        });
        final contact = MeshCoreContact(
          publicKey: hexToBytes('02' * 32),
          type: MeshCoreAdvType.chat,
          name: 'Cached friend',
        );
        dispatch('MeshCoreContacts', [
          {...contact.toJson(), 'onDevice': true},
        ]);
        dispatch('MeshCoreChannels', [
          {'index': 0, 'key': 'public', 'name': 'Public', 'kind': 'public'},
        ]);
        await pumpTab(tester, const MeshCoreTab(), width);
        await tester.tap(tabMenu);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Contacts and channels'));
        await tester.pumpAndSettle();
        final tile = find.widgetWithText(ListTile, 'Cached friend');
        await tester.tap(
          find.descendant(
            of: tile,
            matching: find.byType(PopupMenuButton<String>),
          ),
        );
        await tester.pumpAndSettle();
        final edit = tester.widget<PopupMenuItem<String>>(
          find.widgetWithText(PopupMenuItem<String>, 'Edit'),
        );
        expect(edit.enabled, isFalse);
        await tester.tap(find.text('Type a MeshCore message...'));
        await tester.pumpAndSettle();
        expect(find.text('MeshCore - Cached friend'), findsOneWidget);
        expect(
          tester.widget<TextField>(find.byType(TextField)).enabled,
          isFalse,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
