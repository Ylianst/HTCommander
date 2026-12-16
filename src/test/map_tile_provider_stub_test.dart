import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/utils/map_tile_provider_stub.dart';
import 'package:htcommander/utils/map_tile_source.dart';

Future<ui.Image> _load(TileProvider provider) {
  final completed = Completer<ui.Image>();
  final cancel = Completer<void>();
  final imageStream = provider
      .getImageWithCancelLoadingSupport(
        const TileCoordinates(0, 0, 0),
        TileLayer(urlTemplate: 'https://unused.invalid/{z}/{x}/{y}.png'),
        cancel.future,
      )
      .resolve(ImageConfiguration.empty);
  late ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      completed.complete(info.image.clone());
      imageStream.removeListener(listener);
    },
    onError: (Object error, StackTrace? stack) {
      completed.completeError(error, stack);
      imageStream.removeListener(listener);
    },
  );
  imageStream.addListener(listener);
  return completed.future.whenComplete(() {
    if (!cancel.isCompleted) cancel.complete();
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('custom browser tile request times out and logs the failure', () async {
    final originalHttpOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    var requests = 0;
    server.listen((_) => requests++);
    final source = MapTileSource.custom(
      'http://127.0.0.1:${server.port}/tiles/{z}/{x}/{y}.png',
    );
    expect(source.isCustom, isTrue);
    final provider = createMapTileProvider(
      offline: false,
      source: source,
      requestTimeout: const Duration(milliseconds: 80),
    );
    final broker = DataBrokerClient();
    final errors = <String>[];
    broker.subscribe(
      deviceId: 1,
      name: 'LogError',
      callback: (_, _, data) => errors.add(data! as String),
    );

    try {
      final image = await _load(provider).timeout(const Duration(seconds: 2));
      image.dispose();
      expect(
        requests,
        1,
        reason: 'errors=$errors; provider=${provider.runtimeType}',
      );
      expect(errors, hasLength(1));
      expect(errors.single, contains('Map tile request timed out'));
    } finally {
      provider.dispose();
      broker.dispose();
      await server.close(force: true);
      HttpOverrides.global = originalHttpOverrides;
    }
  });
}
