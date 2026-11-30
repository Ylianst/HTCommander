// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/dialogs/message_details_dialog.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/sstv/signal_report.dart';

void main() {
  testWidgets('receive reports appear only after opening Details', (
    tester,
  ) async {
    final measurements = SstvSignalMeasurements(8000)
      ..addSample(0.5)
      ..addSync(12, 8);
    final report = measurements.snapshot(120, 240);
    Future<void> pumpDetails({
      required bool received,
      SstvSignalReport? signal,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => MessageDetailsDialog.show(
                  context,
                  details: CommsMessageDetails(
                    encoding: 'Picture',
                    time: DateTime(2026),
                    channel: 'SSTV',
                    isReceived: received,
                    sstvSignalReport: signal,
                  ),
                ),
                child: const Text('Details...'),
              ),
            ),
          ),
        ),
      );
      expect(find.text('SSTV signal report'), findsNothing);
      await tester.tap(find.text('Details...'));
      await tester.pumpAndSettle();
    }

    await pumpDetails(received: true, signal: report);
    expect(find.text('SSTV signal report'), findsOneWidget);
    expect(find.text('120/240 (Partial)'), findsOneWidget);
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('RMS audio level'),
      150,
      scrollable: list,
    );
    expect(find.text('-6.0 dBFS'), findsNWidgets(2));
    await tester.scrollUntilVisible(
      find.text('RMS sync timing error'),
      150,
      scrollable: list,
    );
    expect(find.text('12.0 Hz'), findsOneWidget);
    expect(find.text('1.00 ms'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await pumpDetails(received: true);
    expect(find.text('SSTV signal report'), findsNothing);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await pumpDetails(received: false, signal: report);
    expect(find.text('SSTV signal report'), findsNothing);
  });
}
