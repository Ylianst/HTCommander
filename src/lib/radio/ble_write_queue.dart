import 'dart:async';

/// Runs Bluetooth GATT writes in submission order.
///
/// Some BLE stacks reject overlapping characteristic writes, while
/// write-without-response can otherwise allow a burst to overrun the adapter
/// or radio. Each operation completes independently so one failed write does
/// not poison the queue.
class BleWriteQueue {
  BleWriteQueue({
    this.maxPendingOperations = 256,
    this.maxPendingBytes = 1024 * 1024,
  }) : assert(maxPendingOperations > 0),
       assert(maxPendingBytes > 0);

  /// Bounds queued and currently executing writes so a slow Bluetooth stack
  /// cannot retain an unbounded backlog of stale radio commands.
  final int maxPendingOperations;
  final int maxPendingBytes;

  Future<void> _tail = Future<void>.value();
  int _pendingOperations = 0;
  int _pendingBytes = 0;
  int _generation = 0;

  /// Invalidates writes that have not started, such as after a BLE disconnect.
  /// An in-flight platform write cannot be cancelled here.
  void cancelPending() => _generation++;

  Future<T> enqueue<T>(
    Future<T> Function() operation, {
    int weight = 0,
  }) {
    if (weight < 0) throw ArgumentError.value(weight, 'weight');
    if (_pendingOperations >= maxPendingOperations ||
        weight > maxPendingBytes - _pendingBytes) {
      return Future<T>.error(
        BleWriteQueueFullException(
          pendingOperations: _pendingOperations,
          pendingBytes: _pendingBytes,
          maxPendingOperations: maxPendingOperations,
          maxPendingBytes: maxPendingBytes,
        ),
      );
    }

    _pendingOperations++;
    _pendingBytes += weight;
    final generation = _generation;
    final Completer<T> result = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        if (generation != _generation) {
          throw const BleWriteQueueCancelledException();
        }
        result.complete(await operation());
      } catch (error, stackTrace) {
        result.completeError(error, stackTrace);
      } finally {
        _pendingOperations--;
        _pendingBytes -= weight;
      }
    });
    return result.future;
  }
}

class BleWriteQueueCancelledException implements Exception {
  const BleWriteQueueCancelledException();

  @override
  String toString() => '蓝牙连接已变化，已取消尚未发送的旧帧';
}

class BleWriteQueueFullException implements Exception {
  const BleWriteQueueFullException({
    required this.pendingOperations,
    required this.pendingBytes,
    required this.maxPendingOperations,
    required this.maxPendingBytes,
  });

  final int pendingOperations;
  final int pendingBytes;
  final int maxPendingOperations;
  final int maxPendingBytes;

  @override
  String toString() =>
      'BLE 写入队列已满（$pendingOperations/$maxPendingOperations 项，'
      '$pendingBytes/$maxPendingBytes 字节）';
}
