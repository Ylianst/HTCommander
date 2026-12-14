import 'dart:async';

/// Forwards stream events only while they belong to the active BLE session.
///
/// Platform Bluetooth stacks can deliver notifications that were queued
/// before disconnect after a replacement connection has already started.
StreamSubscription<T> listenWithGenerationGuard<T>(
  Stream<T> source, {
  required int generation,
  required int Function() currentGeneration,
  required void Function(T event) onData,
}) => source.listen((event) {
  if (generation == currentGeneration()) onData(event);
});
