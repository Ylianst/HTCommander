/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/utils/channel_share.dart';
import 'package:htcommander/widgets/radio_panel.dart';

void main() {
  const deviceId = 9161;
  final tile = find.byKey(const ValueKey('radio-panel-vfo-tile'));

  testWidgets(
    'VFO menu shares and tunes the stored slot without programming it',
    (tester) async {
      final broker = DataBrokerClient();
      addTearDown(() {
        broker.dispose();
        DataBroker.clearDevice(deviceId);
        DataBroker.clearDevice(0);
      });
      final commands = <String>[];
      broker.subscribeMultiple(
        deviceId: deviceId,
        names: ['VfoEnter', 'ChannelChangeVfoA', 'ChannelChangeVfoB'],
        callback: (_, name, _) => commands.add(name),
      );
      broker.dispatch(deviceId: deviceId, name: 'State', data: 'Connected');
      broker.dispatch(
        deviceId: deviceId,
        name: 'Settings',
        data: {'channelA': 0, 'channelB': 1},
      );
      broker.dispatch(
        deviceId: deviceId,
        name: 'Channels',
        data: [
          {'channelId': 0, 'name': 'Repeater', 'rxFreq': 147000000},
          {'channelId': 1},
        ],
      );
      final sdrRequests = <int>[];
      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = call.arguments['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(0.5)),
            child: child!,
          ),
          home: Scaffold(
            body: RadioPanelControl(
              deviceId: deviceId,
              sdrTuner: () => sdrRequests.add,
            ),
          ),
        ),
      );

      Future<void> openMenu() async {
        await tester.tap(
          tile,
          buttons: kSecondaryMouseButton,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
      }

      bool enabled(String label) => tester
          .widget<PopupMenuItem<String>>(
            find.ancestor(
              of: find.text(label),
              matching: find.byType(PopupMenuItem<String>),
            ),
          )
          .enabled;

      Future<void> choose(String label) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await openMenu();
      expect(enabled('Show in SDR'), isFalse);
      expect(enabled('Set VFO B'), isFalse);
      expect(enabled('Paste'), isFalse);
      await choose('Set VFO A');
      expect(commands, ['VfoEnter']);

      broker.dispatch(
        deviceId: deviceId,
        name: 'VfoChannels',
        data: [
          {
            'channelId': 252,
            'name': 'Stored name',
            'rxFreq': 146520000,
            'txFreq': 147120000,
          },
        ],
      );
      await tester.pump();
      await openMenu();
      await choose('Show in SDR');
      expect(sdrRequests, [146520000]);

      await openMenu();
      await choose('Show All Channels');
      expect(find.text('Ch 2'), findsOneWidget);

      await tester.tap(
        find.text('Ch 2'),
        buttons: kSecondaryMouseButton,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(find.text('Edit...'), findsOneWidget);
      expect(find.text('Reorder...'), findsNothing);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      await openMenu();
      await choose('Edit...');
      expect(find.text('146.520'), findsOneWidget);
      expect(commands, ['VfoEnter']);
      await choose('Close');

      await openMenu();
      await choose('Copy');
      final shared = ChannelShare.findAll(copied!).single.channel;
      expect(shared.name, 'VFO');
      expect(shared.rxFreq, 146520000);
    },
  );
}
