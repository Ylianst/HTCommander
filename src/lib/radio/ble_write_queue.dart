import 'dart:async';

/// Runs Bluetooth GATT writes in submission order.
///
/// Some BLE stacks reject overlapping characteristic writes, while
/// write-without-response can otherwise allow a burst to overrun the adapter
/// or radio. Each operation completes independently so one failed write does
/// not poison the queue.
class BleWriteQueue {
  Future<void> _tail = Future<void>.value();

  Future<T> enqueue<T>(Future<T> Function() operation) {
    final Completer<T> result = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        result.complete(await operation());
      } catch (error, stackTrace) {
        result.completeError(error, stackTrace);
      }
    });
    return result.future;
  }
}
