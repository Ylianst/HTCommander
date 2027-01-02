import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/allstar/allstar_client.dart';
import 'package:htcommander/allstar/allstar_node.dart';
import 'package:htcommander/echolink/echolink_client.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/sdr/sdr_radio_controller.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/widgets/radio_panel.dart';

void main() {
  late DataBrokerClient broker;
  final dialog = find.byType(AlertDialog);
  final save = find.widgetWithText(FilledButton, 'Save');

  setUp(() {
    DataBroker.reset();
    broker = DataBrokerClient();
  });
  tearDown(() {
    broker.dispose();
    DataBroker.reset();
  });

  Future<void> showRadio(WidgetTester tester, int deviceId) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: RadioPanelControl(deviceId: deviceId)),
      ),
    );
  }

  Future<void> openReorder(WidgetTester tester, String channel) async {
    await tester.tap(
      find.text(channel),
      buttons: kSecondaryMouseButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reorder...'));
    await tester.pumpAndSettle();
    expect(find.text('Reorder Channels'), findsOneWidget);
  }

  Future<void> moveFirstDown(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down).first);
    await tester.pumpAndSettle();
  }

  testWidgets('EchoLink saves reordered favorites only on Save', (tester) async {
    const first = {'callsign': 'K1AAA', 'description': 'First', 'id': 42};
    const second = {'callsign': 'K1BBB', 'description': 'Second', 'id': 43};
    String? saved() => broker.getValue<String>(0, 'EchoLinkFavorites');
    final original = jsonEncode([first, second]);
    broker.dispatch(deviceId: echoLinkDeviceId, name: 'State', data: 'Online');
    broker.dispatch(deviceId: 0, name: 'EchoLinkFavorites', data: original);
    await showRadio(tester, echoLinkDeviceId);

    await openReorder(tester, 'K1AAA');
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await moveFirstDown(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(saved(), original);

    await openReorder(tester, 'K1AAA');
    await moveFirstDown(tester);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(jsonDecode(saved()!), [second, first]);
    expect(
      tester.getTopLeft(find.text('K1BBB')).dx,
      lessThan(tester.getTopLeft(find.text('K1AAA')).dx),
    );
  });

  testWidgets('AllStarLink saves full node records and guards list changes', (
    tester,
  ) async {
    const first = {'Name': 'First Node', 'NodeNumber': '2000', 'Host': 'a.test'};
    const second = {'Name': 'Second Node', 'NodeNumber': '2001', 'Host': 'b.test'};
    void reportNodes(List<Map<String, Object?>> nodes) => broker.dispatch(
      deviceId: allStarDeviceId,
      name: 'NodeList',
      data: nodes,
    );
    broker.dispatch(deviceId: allStarDeviceId, name: 'State', data: 'Online');
    reportNodes([first, second]);
    await showRadio(tester, allStarDeviceId);

    await openReorder(tester, 'First Node');
    await moveFirstDown(tester);
    reportNodes([first]);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(broker.getValueDynamic(0, allStarNodesKey), isNull);
    expect(find.textContaining('The channel list changed.'), findsOneWidget);

    reportNodes([first, second]);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await openReorder(tester, 'First Node');
    await moveFirstDown(tester);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(broker.getValueDynamic(0, allStarNodesKey), [second, first]);
  });

  testWidgets('SDR drag handles save ordered IDs and current channel settings', (
    tester,
  ) async {
    const first = {
      'id': 42,
      'name': 'Simplex',
      'frequency': 146520000,
      'wide': true,
      'usage': 'voice',
      'squelch': 2,
      'enabled': true,
    };
    final second = {...first, 'id': 43, 'name': 'Local APRS', 'usage': 'aprs'};
    final commands = <Object?>[];
    broker.subscribe(
      deviceId: 1,
      name: sdrRadioCommand,
      callback: (_, _, data) => commands.add(data),
    );
    void reportChannels(List<Map<String, Object>> channels) => broker.dispatch(
      deviceId: sdrRadioDeviceId,
      name: sdrRadioInfo,
      data: {'status': 'Connected', 'channels': channels},
    );
    reportChannels([first, second]);
    await showRadio(tester, sdrRadioDeviceId);
    await openReorder(tester, 'Simplex');

    final handles = find.byIcon(Icons.drag_handle);
    final distance =
        tester.getCenter(handles.last).dy - tester.getCenter(handles.first).dy;
    final drag = await tester.startGesture(
      tester.getCenter(handles.first),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump(kPressTimeout);
    await drag.moveBy(Offset(0, distance * 0.65));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    Finder channelLabel(String name) =>
        find.descendant(of: dialog, matching: find.text(name));
    expect(
      tester.getCenter(channelLabel('Local APRS')).dy,
      lessThan(tester.getCenter(channelLabel('Simplex')).dy),
    );

    final updatedFirst = {...first, 'squelch': 5};
    reportChannels([updatedFirst, second]);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(commands, [
      {'action': 'saveChannels', 'channels': [second, updatedFirst]},
    ]);
  });
}
