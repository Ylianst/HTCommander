import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/radio/ble_write_queue.dart';

void main() {
  group('BleWriteQueue', () {
    test('runs writes serially in the order they were submitted', () async {
      final BleWriteQueue queue = BleWriteQueue();
      final Completer<bool> firstGate = Completer<bool>();
      final List<int> order = <int>[];
      var active = 0;
      var maxActive = 0;

      Future<bool> write(int value, {Future<bool>? gate}) async {
        active++;
        if (active > maxActive) maxActive = active;
        order.add(value);
        if (gate != null) await gate;
        active--;
        return true;
      }

      final first = queue.enqueue(() => write(1, gate: firstGate.future));
      final second = queue.enqueue(() => write(2));
      final third = queue.enqueue(() => write(3));

      await Future<void>.delayed(Duration.zero);
      expect(order, <int>[1]);
      firstGate.complete(true);
      await Future.wait<bool>(<Future<bool>>[first, second, third]);

      expect(order, <int>[1, 2, 3]);
      expect(maxActive, 1);
    });

    test('continues after a failed write', () async {
      final BleWriteQueue queue = BleWriteQueue();
      final List<int> order = <int>[];

      final first = queue.enqueue(() async {
        order.add(1);
        throw StateError('write failed');
      });
      final second = queue.enqueue(() async {
        order.add(2);
        return true;
      });

      await expectLater(first, throwsStateError);
      expect(await second, isTrue);
      expect(order, <int>[1, 2]);
    });

    test('rejects writes when operation or byte capacity is exhausted', () async {
      final BleWriteQueue queue = BleWriteQueue(
        maxPendingOperations: 4,
        maxPendingBytes: 8,
      );
      final Completer<bool> gate = Completer<bool>();
      final first = queue.enqueue(() => gate.future, weight: 4);
      final second = queue.enqueue(() async => true, weight: 4);

      await expectLater(
        queue.enqueue(() async => true, weight: 1),
        throwsA(isA<BleWriteQueueFullException>()),
      );
      gate.complete(true);
      await Future.wait<bool>(<Future<bool>>[first, second]);

      expect(await queue.enqueue(() async => true, weight: 8), isTrue);

      final operationBounded = BleWriteQueue(
        maxPendingOperations: 1,
        maxPendingBytes: 8,
      );
      final operationGate = Completer<bool>();
      final active = operationBounded.enqueue(() => operationGate.future);
      await expectLater(
        operationBounded.enqueue(() async => true),
        throwsA(isA<BleWriteQueueFullException>()),
      );
      operationGate.complete(true);
      await active;
    });

    test('cancels writes queued for a connection that has disconnected', () async {
      final BleWriteQueue queue = BleWriteQueue();
      final Completer<bool> gate = Completer<bool>();
      var staleWriteStarted = false;
      final active = queue.enqueue(() => gate.future);
      final stale = queue.enqueue(() async {
        staleWriteStarted = true;
        return true;
      });
      queue.cancelPending();
      gate.complete(true);
      await active;
      expect(await stale, isFalse);

      expect(staleWriteStarted, isFalse);
      expect(await queue.enqueue(() async {
        staleWriteStarted = true;
        return true;
      }), isTrue);
      expect(staleWriteStarted, isTrue);
    });
  });
}
