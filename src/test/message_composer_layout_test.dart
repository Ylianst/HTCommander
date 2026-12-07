import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/widgets/comms_tab.dart';
import 'package:htcommander/widgets/meshcore_tab.dart';
import 'package:htcommander/widgets/terminal_tab.dart';

void main() {
  setUp(DataBroker.reset);
  tearDown(DataBroker.reset);

  for (final (name, tab) in [
    ('Comms', const CommsTab()),
    ('MeshCore', const MeshCoreTab()),
    ('Terminal', const TerminalTab()),
  ]) {
    for (final width in [390.0, 1000.0]) {
      testWidgets('$name composer fits scaled text at width $width', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 800);
        addTearDown(tester.view.reset);
        if (name == 'Comms') {
          DataBroker.dispatch(
            deviceId: 1,
            name: 'ConnectedRadios',
            data: [
              {'DeviceId': 100, 'MacAddress': 'A'},
            ],
          );
          DataBroker.dispatch(
            deviceId: 1,
            name: 'SelectedRadioDeviceId',
            data: 100,
          );
        } else if (name == 'Terminal') {
          DataBroker.dispatch(
            deviceId: 1,
            name: 'TerminalState',
            data: {'status': 'connected', 'canSend': true},
          );
        } else {
          DataBroker.dispatch(deviceId: 0, name: 'MeshCoreSupport', data: 1);
          DataBroker.dispatch(
            deviceId: 204,
            name: 'MeshCoreState',
            data: {'state': 'connected', 'radioKey': '01' * 32},
          );
          DataBroker.dispatch(
            deviceId: 204,
            name: 'MeshCoreChannels',
            data: [
              {'index': 0, 'key': 'public', 'name': 'Public', 'kind': 'public'},
            ],
          );
          DataBroker.dispatch(
            deviceId: 204,
            name: 'MeshCoreOpenConversation',
            data: 'group:public',
          );
        }

        double? normalHeight;
        for (final textScale in [1.0, 2.0]) {
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(textScale)),
                child: child!,
              ),
              home: Scaffold(body: tab),
            ),
          );
          await tester.pumpAndSettle();
          final input = find.byType(TextField).last;
          expect(tester.widget<TextField>(input).enabled, isTrue);
          await tester.enterText(input, 'Testing gyp descenders');
          await tester.pump();
          final editable = find.descendant(
            of: input,
            matching: find.byType(EditableText),
          );
          final fieldRect = tester.getRect(input);
          final textRect = tester.getRect(editable);
          final renderEditable = tester
              .state<EditableTextState>(editable)
              .renderEditable;
          expect(
            textRect.height,
            greaterThanOrEqualTo(renderEditable.preferredLineHeight),
          );
          expect(textRect.top - fieldRect.top, greaterThanOrEqualTo(7));
          expect(fieldRect.bottom - textRect.bottom, greaterThanOrEqualTo(7));
          if (normalHeight == null) {
            normalHeight = fieldRect.height;
          } else {
            expect(fieldRect.height, greaterThan(normalHeight));
          }
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
