// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/sdr/rtl_tcp_receiver.dart';
import 'package:htcommander/widgets/sdr_tab.dart';

class _Receiver extends RtlTcpReceiver {
  SdrStatus _status = SdrStatus.disconnected;
  final targets = <({String host, int port})>[];
  int disconnects = 0;

  @override
  SdrStatus get status => _status;

  @override
  Future<void> connect(String host, int port, SdrSettings settings) async {
    targets.add((host: host, port: port));
    _status = SdrStatus.connected;
    notifyListeners();
  }

  @override
  void disconnect() {
    disconnects++;
    _status = SdrStatus.disconnected;
    notifyListeners();
  }

  @override
  void requestRow() {}
}

void main() {
  late _Receiver receiver;
  final tabMenu = find.image(const AssetImage('assets/images/MenuIcon.png'));

  setUp(() => receiver = _Receiver());
  tearDown(() => receiver.dispose());

  Future<void> pumpTab(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SdrTab(receiver: receiver)),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  testWidgets(
    'title bar connects through a validated TCP dialog and disconnects',
    (tester) async {
      await pumpTab(tester);
      final disconnectedTitle = find.text('SDR - Disconnect');
      expect(tester.getTopLeft(disconnectedTitle).dy, lessThan(40));
      expect(find.text('Disconnected'), findsNothing);
      expect(tabMenu, findsOneWidget);
      expect(field('rtl_tcp host'), findsNothing);
      expect(field('TCP port'), findsNothing);

      final button = find.widgetWithText(ElevatedButton, 'Connect');
      expect(tester.getTopLeft(button).dy, lessThan(40));
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      final host = field('rtl_tcp host');
      final port = field('TCP port');
      expect(tester.widget<TextFormField>(host).controller!.text, '127.0.0.1');
      expect(tester.widget<TextFormField>(port).controller!.text, '1234');
      final connect = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Connect'),
      );
      await tester.enterText(host, ' ');
      await tester.enterText(port, '65536');
      await tester.tap(connect);
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid value.'), findsNWidgets(2));
      expect(receiver.targets, isEmpty);

      await tester.enterText(host, ' 192.168.1.20 ');
      await tester.enterText(port, '2345');
      await tester.tap(connect);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(receiver.targets, [(host: '192.168.1.20', port: 2345)]);
      expect(tester.getTopLeft(find.text('SDR - Connected')).dy, lessThan(40));
      expect(find.text('Connected'), findsNothing);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Disconnect'));
      await tester.pumpAndSettle();
      expect(receiver.disconnects, 1);
      expect(disconnectedTitle, findsOneWidget);
      expect(button, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('title bar menu opens the dialog and cancel does not connect', (
    tester,
  ) async {
    await pumpTab(tester);
    await tester.tap(tabMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, 'Connect'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(receiver.targets, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
