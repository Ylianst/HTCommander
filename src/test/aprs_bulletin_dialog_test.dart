import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/aprs/aprs_link_policy.dart';
import 'package:htcommander/dialogs/aprs_bulletin_dialog.dart';
import 'package:htcommander/l10n/app_localizations.dart';

void main() {
  Future<void> openDialog(
    WidgetTester tester,
    AprsBulletinAction action,
    ValueChanged<AprsBulletinResult?> onResult,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              onResult(
                await showAprsBulletinDialog(
                  context,
                  action: action,
                  rfAvailable: false,
                  internetAvailable: true,
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('posting rejects empty and whitespace-only text', (tester) async {
    AprsBulletinResult? result;
    await openDialog(tester, AprsBulletinAction.post, (value) => result = value);
    final post = find.widgetWithText(ElevatedButton, 'Post');
    final text = find.byType(TextField);
    expect(tester.widget<ElevatedButton>(post).onPressed, isNull);

    await tester.enterText(text, '   ');
    await tester.pump();
    expect(tester.widget<ElevatedButton>(post).onPressed, isNull);

    await tester.enterText(text, 'Net tonight');
    await tester.pump();
    await tester.tap(post);
    await tester.pumpAndSettle();
    expect(result?.text, 'Net tonight');
  });

  testWidgets('clearing sends empty text to the selected line', (tester) async {
    AprsBulletinResult? result;
    await openDialog(tester, AprsBulletinAction.clear, (value) => result = value);
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Clear'));
    await tester.pumpAndSettle();

    expect(result?.address, 'BLN2');
    expect(result?.text, isEmpty);
    expect(result?.policy, AprsLinkPolicy.internetOnly);
  });
}
