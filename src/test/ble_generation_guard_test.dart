import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/radio/ble_generation_guard.dart';

void main() {
  test('drops notifications queued by a stale BLE connection', () async {
    final source = StreamController<List<int>>.broadcast(sync: true);
    var activeGeneration = 4;
    final received = <List<int>>[];
    final subscription = listenWithGenerationGuard(
      source.stream,
      generation: activeGeneration,
      currentGeneration: () => activeGeneration,
      onData: received.add,
    );

    source.add([1, 2]);
    activeGeneration++;
    source.add([3, 4]);
    await subscription.cancel();
    await source.close();

    expect(received, [<int>[1, 2]]);
  });
}
