import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/radio/ble_write_queue.dart';

void main() {
  group('BleWriteQueue', () {
    test('runs writes serially in the order they were submitted', () async {
      final BleWriteQueue queue = BleWriteQueue();
      final Completer<void> firstGate = Completer<void>();
      final List<int> order = <int>[];
      var active = 0;
      var maxActive = 0;

      Future<void> write(int value, {Future<void>? gate}) async {
        active++;
        if (active > maxActive) maxActive = active;
        order.add(value);
        if (gate != null) await gate;
        active--;
      }

      final first = queue.enqueue(() => write(1, gate: firstGate.future));
      final second = queue.enqueue(() => write(2));
      final third = queue.enqueue(() => write(3));

      await Future<void>.delayed(Duration.zero);
      expect(order, <int>[1]);
      firstGate.complete();
      await Future.wait(<Future<void>>[first, second, third]);

      expect(order, <int>[1, 2, 3]);
      expect(maxActive, 1);
    });

    test('continues after a failed write', () async {
      final BleWriteQueue queue = BleWriteQueue();
      final List<int> order = <int>[];

      final first = queue.enqueue<int>(() async {
        order.add(1);
        throw StateError('write failed');
      });
      final second = queue.enqueue<int>(() async {
        order.add(2);
        return 2;
      });

      await expectLater(first, throwsStateError);
      expect(await second, 2);
      expect(order, <int>[1, 2]);
    });
  });
}
