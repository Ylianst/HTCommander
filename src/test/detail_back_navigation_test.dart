import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/satellite/satellite_models.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/widgets/aprs_tab.dart';
import 'package:htcommander/widgets/meshcore_tab.dart';
import 'package:htcommander/widgets/satellite_tab.dart';
import 'package:htcommander/widgets/tab_visibility.dart';

void main() {
  setUp(DataBroker.reset);
  tearDown(DataBroker.reset);

  for (final tab in <String, Widget>{
    'APRS': const AprsTab(),
    'MeshCore': const MeshCoreTab(),
    'Satellite': const SatelliteTab(),
  }.entries) {
    testWidgets('${tab.key} Back returns from detail to list', (tester) async {
      final narrowWidth = tab.key == 'Satellite' ? 700.0 : 390.0;
      tester.view.physicalSize = Size(narrowWidth, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      Future<void> pumpTab({bool visible = true}) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: TabVisibility(
              visible: visible,
              child: Scaffold(body: tab.value),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      DataBroker.dispatch(deviceId: 0, name: 'SatelliteShowGlobe', data: 0);
      if (tab.key == 'MeshCore') {
        DataBroker.dispatch(deviceId: 0, name: 'MeshCoreSupport', data: 1);
        DataBroker.dispatch(
          deviceId: 204,
          name: 'MeshCoreChannels',
          data: [
            {'index': 0, 'key': 'public', 'name': 'Public', 'kind': 'public'},
          ],
        );
      }
      await pumpTab();
      final context = tester.element(find.byWidget(tab.value));
      final navigator = Navigator.of(context);
      expect(await navigator.maybePop(), isFalse);

      switch (tab.key) {
        case 'APRS':
          DataBroker.dispatch(
            deviceId: 1,
            name: 'AprsOpenConversation',
            data: 'W1AW',
          );
        case 'MeshCore':
          DataBroker.dispatch(
            deviceId: 204,
            name: 'MeshCoreOpenConversation',
            data: 'group:public',
          );
        case 'Satellite':
          final tle = SatelliteTle.parseThreeLine(
            File('assets/satellites/amateur.tle').readAsStringSync(),
          ).first;
          DataBroker.dispatch(
            deviceId: 0,
            name: 'SatelliteCatalog',
            data: [SatelliteInfo(tle: tle)],
            store: false,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(tle.name).first);
      }
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);

      if (tab.key == 'Satellite') {
        await tester.tap(find.byTooltip('Full-tab globe'));
        await tester.pump();
        expect(find.byTooltip('Exit full-tab globe'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back), findsNothing);
        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(find.byTooltip('Full-tab globe'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      }

      final dialog = showDialog<void>(
        context: context,
        builder: (_) => const AlertDialog(content: Text('Detail dialog')),
      );
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await dialog;
      expect(find.text('Detail dialog'), findsNothing);
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);

      await pumpTab(visible: false);
      expect(await navigator.maybePop(), isFalse);
      await pumpTab();
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);

      tester.view.physicalSize = const Size(1400, 800);
      await tester.pumpAndSettle();
      expect(await navigator.maybePop(), isFalse);
      tester.view.physicalSize = Size(narrowWidth, 800);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_back), findsNothing);
      expect(await navigator.maybePop(), isFalse);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
