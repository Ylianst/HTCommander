// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:shared_preferences/shared_preferences.dart';

typedef SdrConnectionTarget = ({String host, int port, bool autoConnect});

class SdrConnectionPreferences {
  const SdrConnectionPreferences._();

  static const _key = 'sdrConnectionTarget';

  static Future<SdrConnectionTarget?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.get(_key);
      if (saved == null) return null;
      if (saved case [final String host, final String portText, ...]) {
        final port = int.tryParse(portText, radix: 10);
        if (host.trim().isNotEmpty &&
            port != null &&
            port >= 1 &&
            port <= 65535) {
          return (
            host: host.trim(),
            port: port,
            autoConnect: saved.length == 3 && saved[2] == 'true',
          );
        }
      }
      debugPrint('SDR: Invalid saved connection address.');
    } on PlatformException catch (error) {
      debugPrint('SDR: Could not load the connection address: $error');
    } on FormatException catch (error) {
      debugPrint('SDR: Could not load the connection address: $error');
    }
    return null;
  }

  static Future<void> save(SdrConnectionTarget target) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setStringList(_key, [
        target.host,
        '${target.port}',
        '${target.autoConnect}',
      ])) {
        debugPrint('SDR: Could not save the connection address.');
      }
    } on PlatformException catch (error) {
      debugPrint('SDR: Could not save the connection address: $error');
    } on FormatException catch (error) {
      debugPrint('SDR: Could not save the connection address: $error');
    }
  }
}
