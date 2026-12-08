import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/widgets/meshcore_tab_icon.dart';

void main() {
  testWidgets('blue shading preserves every pixel of the hub silhouette', (
    tester,
  ) async {
    final shadedKey = GlobalKey();
    final flatKey = GlobalKey();

    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RepaintBoundary(key: shadedKey, child: const MeshCoreTabIcon()),
                RepaintBoundary(
                  key: flatKey,
                  child: const Icon(Icons.hub, size: 32, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final pixelRatio in [1.0, 2.0]) {
        final pixels = await tester.runAsync(() async {
          final images = <ui.Image>[];
          try {
            for (final key in [shadedKey, flatKey]) {
              final boundary =
                  key.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary;
              images.add(await boundary.toImage(pixelRatio: pixelRatio));
            }
            return [
              for (final image in images)
                (await image.toByteData(
                  format: ui.ImageByteFormat.rawRgba,
                ))!.buffer.asUint8List(),
            ];
          } finally {
            for (final image in images) {
              image.dispose();
            }
          }
        });
        final shaded = pixels![0];
        final flat = pixels[1];
        expect(shaded.length, flat.length);
        final blueLevels = <int>{};
        for (var i = 0; i < flat.length; i += 4) {
          expect(
            shaded[i + 3],
            flat[i + 3],
            reason: 'Alpha at pixel ${i ~/ 4}',
          );
          if (flat[i + 3] == 255) {
            expect(shaded[i + 2], greaterThan(shaded[i]));
            blueLevels.add(shaded[i + 2]);
          } else if (flat[i + 3] == 0) {
            expect(shaded.sublist(i, i + 4), flat.sublist(i, i + 4));
          }
        }
        expect(blueLevels.length, greaterThan(20));
      }
    }
  });
}
