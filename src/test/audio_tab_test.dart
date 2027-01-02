// Copyright 2027 Ylian Saint-Hilaire - Apache 2.0
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/sdr/sdr_radio_controller.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/widgets/audio_tab.dart';

void main() {
  testWidgets('SDR Audio controls follow the selected channel', (tester) async {
    DataBroker.reset();
    final broker = DataBrokerClient();
    addTearDown(() {
      broker.dispose();
      DataBroker.reset();
    });
    const bluetoothId = 50;
    broker.dispatch(
      deviceId: 1,
      name: 'ConnectedRadios',
      data: [
        {'DeviceId': bluetoothId},
      ],
    );
    broker.dispatch(
      deviceId: 1,
      name: 'SelectedRadioDeviceId',
      data: sdrRadioDeviceId,
    );
    void reportSelection(int? id) => broker.dispatch(
      deviceId: sdrRadioDeviceId,
      name: sdrRadioInfo,
      data: {
        'selectedId': id,
        'channels': [
          {'id': 10, 'squelch': 2},
          {'id': 20, 'squelch': 7},
        ],
      },
    );
    reportSelection(10);
    final commands = <Object?>[];
    broker.subscribe(
      deviceId: 1,
      name: sdrRadioCommand,
      callback: (_, _, data) => commands.add(data),
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: AudioTab()),
      ),
    );
    await tester.pumpAndSettle();

    final l10n = AppLocalizations.of(tester.element(find.byType(AudioTab)));
    final hardwareVolume = find.byWidgetPredicate(
      (widget) => widget is Slider && widget.max == 15,
    );
    final squelch = find.descendant(
      of: find
          .ancestor(
            of: find.text(l10n.audioSquelch),
            matching: find.byType(Row),
          )
          .first,
      matching: find.byType(Slider),
    );
    Slider slider() => tester.widget<Slider>(squelch);
    expect(hardwareVolume, findsNothing);
    expect(slider().value, 2);

    reportSelection(20);
    await tester.pump();
    expect(slider().value, 7);
    await tester.tapAt(tester.getCenter(squelch));
    await tester.pumpAndSettle();
    expect(commands, [
      {'action': 'setSquelch', 'id': 20, 'level': 5},
    ]);

    reportSelection(null);
    await tester.pump();
    expect(slider().onChanged, isNull);
    expect(hardwareVolume, findsNothing);

    broker.dispatch(
      deviceId: 1,
      name: 'SelectedRadioDeviceId',
      data: bluetoothId,
    );
    await tester.pump();
    expect(hardwareVolume, findsOneWidget);
    expect(slider().onChanged, isNotNull);
  });
}
