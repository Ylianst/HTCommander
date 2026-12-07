import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/widgets/chat_widget.dart';

void main() {
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  final launchedUrls = <String>[];

  setUp(() {
    launchedUrls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method != 'launch') {
            throw StateError('Unexpected URL launcher method: ${call.method}');
          }
          launchedUrls.add((call.arguments as Map)['url'] as String);
          return true;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<List<TextSpan>> render(
    WidgetTester tester,
    String text, {
    bool highlightMentions = false,
  }) async {
    final message = ChatMessage(
      id: '1',
      route: 'APRS',
      senderCallsign: 'OTA',
      message: text,
      time: DateTime(2026),
      isSender: false,
      highlightMentions: highlightMentions,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ChatWidget(messages: [message])),
      ),
    );
    await tester.pumpAndSettle();
    return message.bodySpans!.whereType<TextSpan>().toList();
  }

  testWidgets(
    'multiple mentions are highlighted without changing text or links',
    (tester) async {
      const text = '@[Test station] Hello @[other] https://example.com/path.';
      final spans = await render(tester, text, highlightMentions: true);
      expect(spans.map((span) => span.text).join(), text);
      final mention = spans.first;
      expect(mention.text, '@[Test station]');
      expect(mention.style!.backgroundColor, isNotNull);
      expect(mention.style!.fontWeight, FontWeight.w600);
      final other = spans.singleWhere((span) => span.text == '@[other]');
      expect(other.style!.backgroundColor, mention.style!.backgroundColor);
      final plain = spans.singleWhere((span) => span.text == ' Hello ');
      expect(plain.style, isNull);
      final link = spans.singleWhere((span) => span.recognizer != null);
      expect(link.text, 'https://example.com/path');
      (link.recognizer! as TapGestureRecognizer).onTap!();
      await tester.pumpAndSettle();
      expect(launchedUrls, ['https://example.com/path']);
    },
  );

  testWidgets(
    'mentions anywhere retain Unicode, adjacent mentions, and complete clickable URLs',
    (tester) async {
      const text =
          'Hi @[Alice]@[Zo\u00eb], see https://example.com/@[Bob]/notes\n'
          '@[Alice] and @[www.example.com] and @[\u674e\u56db]';
      final spans = await render(tester, text, highlightMentions: true);
      expect(spans.map((span) => span.text).join(), text);
      final mentions = spans
          .where((span) => span.style?.backgroundColor != null)
          .toList();
      expect(mentions.map((span) => span.text), [
        '@[Alice]',
        '@[Zo\u00eb]',
        '@[Bob]',
        '@[Alice]',
        '@[www.example.com]',
        '@[\u674e\u56db]',
      ]);
      final linkMention = mentions.singleWhere((span) => span.text == '@[Bob]');
      expect(linkMention.style!.decoration, TextDecoration.underline);
      (linkMention.recognizer! as TapGestureRecognizer).onTap!();
      await tester.pumpAndSettle();
      expect(launchedUrls, ['https://example.com/@%5BBob%5D/notes']);
      expect(
        mentions
            .where((span) => span.text != '@[Bob]')
            .every((span) => span.recognizer == null),
        isTrue,
      );
    },
  );

  testWidgets(
    'channel chips coexist with mentions but do not replace mention text',
    (tester) async {
      const token = 'HTC:1:Calling:146.52:0:::G1*4A';
      for (final (text, chips) in [
        ('@[Alice] $token and @[Bob]', 1),
        ('Hi @[$token] and @[Bob]', 0),
      ]) {
        final spans = await render(tester, text, highlightMentions: true);
        final message = tester
            .widget<ChatWidget>(find.byType(ChatWidget))
            .messages
            .single;
        expect(message.message, text);
        expect(message.bodySpans!.whereType<WidgetSpan>(), hasLength(chips));
        expect(
          spans.where((span) => span.style?.backgroundColor != null),
          hasLength(2),
        );
      }
    },
  );

  testWidgets('mention-only messages retain their highlight in plain Text', (
    tester,
  ) async {
    const text = '@[Friend]';
    await render(tester, text, highlightMentions: true);
    final body = tester.widget<Text>(find.text(text));
    expect(body.style!.backgroundColor, isNotNull);
    expect(body.style!.fontWeight, FontWeight.w600);
  });

  testWidgets('disabled and malformed mentions stay plain', (tester) async {
    final disabled = await render(tester, 'Hello @[Friend] and @[Other]');
    expect(disabled.every((span) => span.style == null), isTrue);
    for (final text in [
      '@[] Hello',
      '@[   ] Hello',
      '@[unfinished',
      '@[two\nlines] Hello',
    ]) {
      final spans = await render(tester, text, highlightMentions: true);
      expect(spans.map((span) => span.text).join(), text);
      expect(spans.every((span) => span.style == null), isTrue);
    }
  });

  testWidgets('First PING address opens HTTPS without changing message text', (
    tester,
  ) async {
    const text = 'You earned First PING! aprsota.org/KK7VZT';
    final spans = await render(tester, text);
    expect(spans.map((span) => span.text).join(), text);
    final link = spans.singleWhere((span) => span.recognizer != null);
    expect(link.text, 'aprsota.org/KK7VZT');
    expect(link.style!.decoration, TextDecoration.underline);
    (link.recognizer! as TapGestureRecognizer).onTap!();
    await tester.pumpAndSettle();
    expect(launchedUrls, ['https://aprsota.org/KK7VZT']);
  });

  testWidgets('chasing reply opens the complete operation path using HTTPS', (
    tester,
  ) async {
    const text = 'Now chasing VK2JKB-7 QF44oo. aprsota.org/VK2JKB/ops/51';
    final spans = await render(tester, text);
    expect(spans.map((span) => span.text).join(), text);
    final link = spans.singleWhere((span) => span.recognizer != null);
    expect(link.text, 'aprsota.org/VK2JKB/ops/51');
    (link.recognizer! as TapGestureRecognizer).onTap!();
    await tester.pumpAndSettle();
    expect(launchedUrls, ['https://aprsota.org/VK2JKB/ops/51']);
  });

  testWidgets('OTA links trim punctuation and retain existing URL schemes', (
    tester,
  ) async {
    final spans = await render(
      tester,
      '(APRSOTA.ORG/KK7VZT). http://aprsota.org/KK7VZT '
      'https://example.com/path www.example.com',
    );
    final links = spans.where((span) => span.recognizer != null).toList();
    expect(links.map((span) => span.text), [
      'APRSOTA.ORG/KK7VZT',
      'http://aprsota.org/KK7VZT',
      'https://example.com/path',
      'www.example.com',
    ]);
    for (final link in links) {
      (link.recognizer! as TapGestureRecognizer).onTap!();
    }
    await tester.pumpAndSettle();
    expect(launchedUrls, [
      'https://aprsota.org/KK7VZT',
      'http://aprsota.org/KK7VZT',
      'https://example.com/path',
      'http://www.example.com',
    ]);
  });

  testWidgets('other bare domains and embedded OTA addresses stay plain', (
    tester,
  ) async {
    const text =
        'example.org/KK7VZT notaprsota.org/KK7VZT '
        'sub.aprsota.org/KK7VZT user@aprsota.org/KK7VZT '
        'aprsota.org.evil/KK7VZT';
    final spans = await render(tester, text);
    expect(spans.map((span) => span.text).join(), text);
    expect(spans.every((span) => span.recognizer == null), isTrue);
  });
}
