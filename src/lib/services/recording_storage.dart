// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'data_broker.dart';

class RecordingStorage {
  static const limitSetting = 'MaxRecordingMiB';
  static const bytesPerMiB = 1024 * 1024;
  static const prunedEvent = 'RecordingsPruned';

  static final _filename = RegExp(
    r'^Recording_\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2}_.+\.wav$',
    caseSensitive: false,
  );

  static int get limitMiB => DataBroker.getValue<int>(0, limitSetting, 0) ?? 0;

  static Future<Directory> directory() async {
    final base = await getApplicationSupportDirectory();
    return Directory('${base.path}${Platform.pathSeparator}recordings');
  }

  static Stream<({File file, String name, int bytes})> _savedFiles(
    Directory dir,
  ) async* {
    if (!await dir.exists()) return;
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = entity.path.split(Platform.pathSeparator).last;
      if (!_filename.hasMatch(name)) continue;
      final stat = await entity.stat();
      if (stat.type == FileSystemEntityType.file) {
        yield (file: entity, name: name, bytes: stat.size);
      }
    }
  }

  static Future<int?> usageBytes() async {
    if (kIsWeb) return null;
    try {
      return await _savedFiles(await directory()).fold<int>(
        0,
        (total, entry) => total + entry.bytes,
      );
    } catch (error) {
      if (error is! FileSystemException &&
          error is! MissingPlatformDirectoryException &&
          error is! PlatformException &&
          error is! MissingPluginException) {
        rethrow;
      }
      _logError('Failed to read storage usage: $error');
      return null;
    }
  }

  static void _logError(String message) => DataBroker.dispatch(
    deviceId: 1,
    name: 'LogError',
    data: '[Recording] $message',
    store: false,
  );

  /// Evicts the oldest saved WAVs first. Active clips use a separate suffix.
  static Future<Set<String>> prune(Directory dir) async {
    final files = await _savedFiles(dir).toList();
    var total = files.fold<int>(0, (total, entry) => total + entry.bytes);
    final limit = limitMiB * bytesPerMiB;
    if (limit <= 0 || total <= limit) return {};

    files.sort((a, b) => a.name.compareTo(b.name));
    final removed = <String>{};
    for (final entry in files) {
      final maxBytes = limitMiB * bytesPerMiB;
      if (maxBytes <= 0 || total <= maxBytes) break;
      try {
        await entry.file.delete();
      } on PathNotFoundException {
        // The file was already removed after listing.
      } on FileSystemException catch (error) {
        _logError('Failed to prune ${entry.name}: $error');
        break;
      }
      removed.add(entry.name);
      total -= entry.bytes;
    }
    return removed;
  }
}
