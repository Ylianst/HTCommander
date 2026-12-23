import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/widgets/meshcore_gif_preview.dart';

void main() {
  test('parses only standalone MeshCore Open GIF references', () {
    expect(meshCoreGifId('g:a5viI92PAF89q'), 'a5viI92PAF89q');
    expect(meshCoreGifId('  g:Gif_ID-1  '), 'Gif_ID-1');
    expect(meshCoreGifId('g:'), isNull);
    expect(meshCoreGifId('hello g:a5viI92PAF89q'), isNull);
    expect(meshCoreGifId('https://giphy.com/gifs/a5viI92PAF89q'), isNull);
  });

  testWidgets('GIF is fetched only after the preview is tapped', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MeshCoreGifPreview(
            gifId: 'a5viI92PAF89q',
            previewLabel: 'Preview',
            retryLabel: 'Retry',
          ),
        ),
      ),
    );

    expect(find.byType(Image), findsNothing);
    await tester.tap(find.text('GIF'));
    await tester.pump();

    expect(find.byKey(const ValueKey(0)), findsOneWidget);
    expect(
      tester.widget<Image>(find.byKey(const ValueKey(0))).image,
      isA<NetworkImage>(),
    );
  });
}
