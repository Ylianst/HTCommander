// Copyright 2027 Ylian Saint-Hilaire - Apache 2.0
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/allstar/allstar_client.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/dialogs/radio_connection_dialog.dart';
import 'package:htcommander/radio/radio_models.dart'
    show RadioChannelInfo, RadioModulationType;
import 'package:htcommander/sdr/sdr_fm_channel.dart';
import 'package:htcommander/sdr/sdr_radio_controller.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/utils/channel_colors.dart';
import 'package:htcommander/utils/channel_share.dart';
import 'package:htcommander/widgets/chat_widget.dart';
import 'package:htcommander/widgets/radio_panel.dart';

void main() {
  testWidgets('SDR appears in the radio connection dialog', (tester) async {
    DataBroker.reset();
    final broker = DataBrokerClient();
    addTearDown(() {
      broker.dispose();
      DataBroker.reset();
    });
    final commands = <Map>[];
    broker.subscribe(
      deviceId: 1,
      name: sdrRadioCommand,
      callback: (_, _, data) {
        if (data is Map) commands.add(data);
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: RadioConnectionDialog(
            devices: [CompatibleDevice(name: 'SDR', mac: 'SDR', isSdr: true)],
            scanOnOpen: false,
          ),
        ),
      ),
    );
    expect(find.text('SDR'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.settings_input_antenna));
    await tester.pump();

    expect(commands, [
      {'action': 'connect'},
    ]);
  });

  testWidgets('SDR uses the shared radio image, VFO A and channel tiles', (
    tester,
  ) async {
    DataBroker.reset();
    final broker = DataBrokerClient();
    addTearDown(() {
      broker.dispose();
      DataBroker.reset();
    });
    final commands = <Map>[];
    broker.subscribe(
      deviceId: 1,
      name: sdrRadioCommand,
      callback: (_, _, data) {
        if (data is Map) commands.add(data);
      },
    );
    const channel = SdrFmChannel(
      id: 42,
      frequency: 146520000,
      name: 'Simplex',
      wide: true,
      usage: SdrFmUsage.voice,
      squelch: 2,
      enabled: true,
    );
    void reportSelection(int? id) => broker.dispatch(
      deviceId: sdrRadioDeviceId,
      name: sdrRadioInfo,
      data: {
        'status': 'Connected',
        'frequency': 145000000,
        'sampleRate': 2048000,
        'selectedId': id,
        'channels': [
          {...channel.toJson(), 'state': 'listening'},
        ],
      },
    );
    reportSelection(null);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: RadioPanelControl(deviceId: sdrRadioDeviceId),
        ),
      ),
    );
    expect(find.text('SDR'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/images/Radio.png')),
      findsOneWidget,
    );
    expect(find.text('Simplex'), findsOneWidget);
    expect(find.text('146.520 MHz'), findsNothing);

    await tester.tap(find.text('Simplex'));
    await tester.pump(const Duration(milliseconds: 350));

    expect(commands, hasLength(1));
    expect(commands.single, {'action': 'select', 'id': channel.id});

    reportSelection(channel.id);
    await tester.pump();
    final names = find.text('Simplex');
    expect(names, findsNWidgets(2));
    expect(
      tester.getCenter(names.first).dy,
      lessThan(tester.getCenter(names.last).dy),
    );
    expect(find.text('146.520 MHz'), findsOneWidget);
    expect(
      find.ancestor(
        of: names.last,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color ==
                  ChannelPalette.light.selected,
        ),
      ),
      findsOneWidget,
    );

    broker.dispatch(deviceId: 0, name: 'ShowChannelFrequency', data: 1);
    await tester.pump();
    expect(find.text('146.520 MHz'), findsNWidgets(2));

    await tester.longPress(names.last);
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    await tester.tap(
      find.byWidgetPredicate((widget) => widget is CheckedPopupMenuItem),
    );
    await tester.pumpAndSettle();
    expect(commands.last, {
      'action': 'setEnabled',
      'id': channel.id,
      'enabled': false,
    });
  });

  testWidgets('SDR highlights enabled in-range channels like VFO B', (
    tester,
  ) async {
    DataBroker.reset();
    final broker = DataBrokerClient();
    addTearDown(() {
      broker.dispose();
      DataBroker.reset();
    });
    const channel = SdrFmChannel(
      id: 42,
      frequency: 145000000,
      name: 'Simplex',
      wide: true,
      usage: SdrFmUsage.voice,
      squelch: 2,
      enabled: true,
    );
    void reportState(SdrFmState state) => broker.dispatch(
      deviceId: sdrRadioDeviceId,
      name: sdrRadioInfo,
      data: {
        'status': state == SdrFmState.disconnected
            ? 'Disconnected'
            : 'Connected',
        'channels': [
          {
            ...channel.copyWith(enabled: state != SdrFmState.disabled).toJson(),
            'state': state.name,
          },
        ],
      },
    );

    reportState(SdrFmState.squelched);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: RadioPanelControl(deviceId: sdrRadioDeviceId),
        ),
      ),
    );

    const palette = ChannelPalette.light;
    for (final (state, color) in [
      (SdrFmState.squelched, palette.channelB),
      (SdrFmState.listening, palette.channelB),
      (SdrFmState.capacity, palette.channelB),
      (SdrFmState.outOfRange, palette.base),
      (SdrFmState.disabled, palette.base),
      (SdrFmState.disconnected, palette.base),
    ]) {
      reportState(state);
      await tester.pump();
      expect(
        find.ancestor(
          of: find.text(channel.name),
          matching: find.byWidgetPredicate(
            (widget) => switch (widget) {
              Container(decoration: BoxDecoration(color: final background)) =>
                background == color,
              _ => false,
            },
          ),
        ),
        findsOneWidget,
        reason: state.name,
      );
    }
  });

  testWidgets('shared selector switches to and from SDR in a short panel', (
    tester,
  ) async {
    DataBroker.reset();
    final broker = DataBrokerClient();
    addTearDown(() {
      broker.dispose();
      DataBroker.reset();
    });
    broker.dispatch(deviceId: allStarDeviceId, name: 'State', data: 'Online');
    broker.dispatch(
      deviceId: sdrRadioDeviceId,
      name: 'State',
      data: 'Connected',
    );
    broker.dispatch(
      deviceId: sdrRadioDeviceId,
      name: sdrRadioInfo,
      data: {'status': 'Connected', 'channels': []},
    );
    int shown = allStarDeviceId;
    late StateSetter updatePanel;
    broker.subscribe(
      deviceId: 1,
      name: 'SetPreferredRadio',
      callback: (_, _, data) {
        if (data is int) updatePanel(() => shown = data);
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: StatefulBuilder(
              builder: (_, setState) {
                updatePanel = setState;
                return SizedBox(
                  height: shown == sdrRadioDeviceId ? 300 : 600,
                  child: RadioPanelControl(deviceId: shown),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.arrow_drop_down));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SDR'));
    await tester.pumpAndSettle();
    expect(shown, sdrRadioDeviceId);

    await tester.tap(find.byIcon(Icons.list));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_drop_down));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AllStarLink'));
    await tester.pumpAndSettle();
    expect(shown, allStarDeviceId);
  });

  for (final paste in [true, false]) {
    testWidgets(
      'SDR imports RX settings from ${paste ? 'paste' : 'chat drop'}',
      (tester) async {
        DataBroker.reset();
        final broker = DataBrokerClient();
        addTearDown(() {
          broker.dispose();
          DataBroker.reset();
        });
        final commands = <Object?>[];
        broker.subscribe(
          deviceId: 1,
          name: sdrRadioCommand,
          callback: (_, _, data) => commands.add(data),
        );
        final shared = RadioChannelInfo(
          channelId: 6,
          name: paste ? 'Repeater' : 'APRS',
          rxFreq: 146940000,
          txFreq: 146340000,
          txMod: RadioModulationType.am,
          txSubAudio: 8850,
        );
        final token = ChannelShare.encode(shared);
        const existing = SdrFmChannel(
          id: 8,
          frequency: 146520000,
          name: 'Existing',
          wide: true,
          usage: SdrFmUsage.voice,
          squelch: 5,
          enabled: false,
        );
        broker.dispatch(
          deviceId: sdrRadioDeviceId,
          name: sdrRadioInfo,
          data: {
            'status': 'Connected',
            'channels': [if (!paste) existing.toJson()],
          },
        );
        if (paste) {
          final messenger = tester.binding.defaultBinaryMessenger;
          messenger.setMockMethodCallHandler(SystemChannels.platform, (
            call,
          ) async {
            return call.method == 'Clipboard.getData' ? {'text': token} : null;
          });
          addTearDown(
            () => messenger.setMockMethodCallHandler(
              SystemChannels.platform,
              null,
            ),
          );
        }

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Row(
                children: [
                  const Expanded(
                    child: RadioPanelControl(deviceId: sdrRadioDeviceId),
                  ),
                  if (!paste)
                    Expanded(
                      child: ChatWidget(
                        messages: [
                          ChatMessage(
                            id: '1',
                            route: '',
                            senderCallsign: 'N0CALL',
                            message: token,
                            time: DateTime(2027),
                            isSender: false,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
        if (paste) {
          await tester.tap(
            find.byTooltip('Add'),
            buttons: kSecondaryMouseButton,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Paste'));
        } else {
          final source = tester.getCenter(find.text(shared.name));
          final target = tester.getCenter(find.text(existing.name));
          await tester.dragFrom(source, target - source);
        }
        await tester.pumpAndSettle();

        expect(find.text('Add FM Channel'), findsOneWidget);
        expect(find.text('146.940'), findsOneWidget);
        expect(find.text('Voice'), findsOneWidget);
        expect(commands, isEmpty);
        if (!paste) {
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();
          expect(find.textContaining('APRS is reserved'), findsOneWidget);
          expect(commands, isEmpty);
          await tester.enterText(
            find.widgetWithText(TextFormField, 'Channel name'),
            'APRS Voice',
          );
        }
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        expect(commands.single, {
          'action': 'saveChannels',
          'channels': [
            if (!paste) existing.toJson(),
            {
              'id': allOf(isPositive, isNot(existing.id)),
              'frequency': shared.rxFreq,
              'name': paste ? shared.name : 'APRS Voice',
              'wide': false,
              'usage': SdrFmUsage.voice.name,
              'squelch': 2,
              'enabled': true,
            },
          ],
        });
      },
    );
  }

  testWidgets('FM channel editor is available from the SDR radio panel', (
    tester,
  ) async {
    DataBroker.reset();
    final broker = DataBrokerClient();
    addTearDown(() {
      broker.dispose();
      DataBroker.reset();
    });
    final commands = <Map>[];
    broker.subscribe(
      deviceId: 1,
      name: sdrRadioCommand,
      callback: (_, _, data) {
        if (data is Map) commands.add(data);
      },
    );
    broker.dispatch(
      deviceId: sdrRadioDeviceId,
      name: sdrRadioInfo,
      data: {
        'status': 'Connected',
        'frequency': 145123456,
        'sampleRate': 2048000,
        'selectedId': null,
        'channels': <Map<String, Object>>[],
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: RadioPanelControl(deviceId: sdrRadioDeviceId),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Add'));
    await tester.pumpAndSettle();

    Finder field(String label) => find.widgetWithText(TextFormField, label);
    expect(find.text('145.123456'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a channel name.'), findsOneWidget);

    await tester.enterText(field('Channel name'), ' aprs ');
    await tester.tap(find.text('Voice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comms (AFSK 1200)').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('APRS is reserved'), findsOneWidget);
    expect(commands, isEmpty);

    await tester.enterText(field('Channel name'), ' APRS packet ');
    await tester.enterText(field('Frequency (MHz)'), '145,123457');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(commands, hasLength(1));
    expect(commands.single['action'], 'saveChannels');
    final saved = (commands.single['channels'] as List).single as Map;
    expect(saved['name'], 'APRS packet');
    expect(saved['frequency'], 145123457);
    expect(saved['usage'], SdrFmUsage.afsk1200.name);
    expect(saved['wide'], isTrue);
    expect(saved['squelch'], 2);
  });
}
