import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/dialogs/comms_history_search_dialog.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/widgets/chat_widget.dart';

void main() {
  setUp(DataBroker.reset);
  tearDown(DataBroker.reset);

  testWidgets('sends filters and pages newer and older results', (
    tester,
  ) async {
    final host = DataBrokerClient();
    addTearDown(host.dispose);
    final requests = <Map>[];
    host.subscribe(
      deviceId: 1,
      name: 'RequestStoredChatHistory',
      callback: (_, _, data) {
        final request = data as Map;
        requests.add(request);
        final older = request['before'] != null;
        host.dispatch(
          deviceId: 1,
          name: 'StoredChatHistoryPage',
          store: false,
          data: {
            'requestId': request['requestId'],
            'before': older ? null : [5, 5],
            'hasMore': !older,
            if (!older && (request['search'] as Map).isNotEmpty) 'total': 3,
            'entries': [
              {
                'id': older ? 1 : 2,
                'data': {'text': older ? 'older' : 'newer'},
              },
            ],
          },
        );
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: CommsHistorySearchDialog(
            messageBuilder: (data, id) => ChatMessage(
              id: '$id',
              route: '',
              senderCallsign: '',
              message: data['text'] as String,
              time: DateTime(2026),
              isSender: false,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    List<String> shown() => tester
        .widget<ChatWidget>(find.byType(ChatWidget))
        .messages
        .map((m) => m.message)
        .toList();
    expect(requests.single['search'], isEmpty);
    expect(shown(), ['newer']);

    await tester.enterText(find.byType(TextField), ' k7vzt ');
    await tester.pump(const Duration(milliseconds: 500));
    expect(requests.last['search'], {'text': 'k7vzt'});
    expect(requests.last['source'], 'comms');
    expect(find.text('3 matches'), findsOneWidget);

    await tester.tap(find.byTooltip('Next page'));
    await tester.pump();
    expect(requests.last['before'], [5, 5]);
    expect(requests.last['search'], {'text': 'k7vzt'});
    expect(shown(), ['older']);
    expect(find.text('3 matches'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous page'));
    await tester.pump();
    expect(requests.last['before'], isNull);
    expect(shown(), ['newer']);
    await tester.pumpWidget(const SizedBox());
  });
}
