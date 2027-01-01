import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/dialogs/sstv_send_dialog.dart';
import 'package:htcommander/l10n/app_localizations.dart';

final _preview = find.byKey(const ValueKey('sstv-preview'));

void main() {
  for (final wide in [true, false]) {
    testWidgets('drag adjusts the ${wide ? 'horizontal' : 'vertical'} crop', (
      tester,
    ) async {
      if (wide) {
        await tester.binding.setSurfaceSize(const Size(1280, 900));
      } else {
        await tester.binding.setSurfaceSize(const Size(360, 320));
      }
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final source = _image(wide ? 300 : 100, wide ? 100 : 300, (canvas, rect) {
        canvas.drawRect(rect, Paint()..color = const Color(0xffff0000));
        canvas.drawRect(
          wide
              ? Rect.fromLTRB(150, 0, rect.right, rect.bottom)
              : Rect.fromLTRB(0, 150, rect.right, rect.bottom),
          Paint()..color = const Color(0xff0000ff),
        );
      });
      addTearDown(source.dispose);
      final dialog = await _open(tester, source);
      final size = tester.getSize(_preview);
      if (wide) {
        expect(size.width, greaterThan(720));
        expect(size.height, greaterThan(540));
      }

      // Drag past the available crop range. The exported frame should contain
      // only the first band, without exposing any area outside the image.
      await tester.drag(
        _preview,
        wide ? Offset(size.width * 2, 0) : Offset(0, size.height * 2),
      );
      await tester.pumpAndSettle();
      final result = await _send(tester, dialog);
      expect((result.width, result.height), (320, 240));
      expect(result.pixels, everyElement(0xffff0000.toSigned(32)));
    });
  }

  testWidgets('edited and moved text is composited into SSTV pixels and PNG', (
    tester,
  ) async {
    final source = _image(320, 240, (canvas, rect) {
      canvas.drawRect(rect, Paint()..color = const Color(0xff0000ff));
    });
    addTearDown(source.dispose);
    final dialog = await _open(tester, source);
    await tester.tap(find.text('Add text'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'CQ');
    await tester.tap(find.text('Sans serif'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monospace').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<Color>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('#FF4444').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<Color>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('#FFFF00').last);
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.byType(Slider).first));
    await tester.tapAt(tester.getCenter(find.byType(Slider).last));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    final preview = tester.getRect(_preview);
    await tester.dragFrom(
      Offset(preview.center.dx, preview.top + preview.height * 0.77),
      -preview.size.bottomRight(Offset.zero),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Monospace'), findsOneWidget);
    expect(find.text('Font size: 35'), findsOneWidget);
    expect(find.text('Background opacity: 50%'), findsOneWidget);
    expect(find.text('#FF4444'), findsOneWidget);
    expect(find.text('#FFFF00'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'CQ CQ');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    final pd120 = find.text('PD 120  (640 x 496)').last;
    await tester.ensureVisible(pd120);
    await tester.pumpAndSettle();
    await tester.tap(pd120);
    await tester.pumpAndSettle();
    final result = await _send(tester, dialog);
    expect((result.width, result.height), (640, 496));
    final blue = 0xff0000ff.toSigned(32);
    expect(result.pixels.indexWhere((pixel) => pixel != blue), 0);
    final corner = Color(result.pixels.first);
    // Yellow at 50% opacity over blue produces mid-gray.
    expect((corner.r * 255).round(), closeTo(128, 1));
    expect((corner.g * 255).round(), closeTo(128, 1));
    expect((corner.b * 255).round(), closeTo(128, 1));
    expect(result.pixels, contains(0xffff4444.toSigned(32)));
    expect(result.pixels.skip(result.width * 130), everyElement(blue));

    await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(result.pngBytes);
      try {
        final image = (await codec.getNextFrame()).image;
        try {
          expect((image.width, image.height), (result.width, result.height));
          final bytes = (await image.toByteData())!;
          final pngPixels = List.generate(result.pixels.length, (i) {
            final rgba = bytes.getUint32(i * 4);
            return ((rgba >>> 8) | ((rgba & 0xff) << 24)).toSigned(32);
          });
          expect(pngPixels, result.pixels);
        } finally {
          image.dispose();
        }
      } finally {
        codec.dispose();
      }
    });
  });
}

ui.Image _image(int width, int height, void Function(Canvas, Rect) paint) {
  final recorder = ui.PictureRecorder();
  paint(
    Canvas(recorder),
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
  );
  final picture = recorder.endRecording();
  try {
    return picture.toImageSync(width, height);
  } finally {
    picture.dispose();
  }
}

Future<Future<SstvSendResult?> Function()> _open(
  WidgetTester tester,
  ui.Image source,
) async {
  late Future<SstvSendResult?> result;
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => result = showDialog<SstvSendResult>(
              context: context,
              builder: (context) => SstvSendDialog(sourceImage: source),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tester.runAsync(() => tester.tap(find.text('Open')));
  await tester.pumpAndSettle();
  return () => result;
}

Future<SstvSendResult> _send(
  WidgetTester tester,
  Future<SstvSendResult?> Function() dialog,
) async {
  await tester.ensureVisible(find.text('Send'));
  await tester.pumpAndSettle();
  final result = await tester.runAsync(() async {
    await tester.tap(find.text('Send'));
    return (await dialog().timeout(const Duration(seconds: 5)))!;
  });
  await tester.pumpAndSettle();
  return result!;
}
