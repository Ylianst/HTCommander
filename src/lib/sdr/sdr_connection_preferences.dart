// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:shared_preferences/shared_preferences.dart';

import '../services/data_broker.dart';

typedef SdrConnectionTarget = ({String host, int port, bool autoConnect});

// Detached windows must not write SharedPreferences themselves: the desktop
// store rewrites its whole file from each engine's own stale cache. They read
// the main window's copy and ask it to save instead.
const _mirrorName = 'SdrConnectionTarget';
const sdrSaveConnectionTargetName = 'SdrSaveConnectionTarget';

class SdrConnectionPreferences {
  const SdrConnectionPreferences._();

  static const _key = 'sdrConnectionTarget';

  static Future<SdrConnectionTarget?> load() async {
    if (DataBroker.isClient) {
      return decode(DataBroker.getValue<Object>(1, _mirrorName));
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.get(_key);
      if (saved == null) return null;
      final target = decode(saved);
      if (target != null) {
        _publish(target);
        return target;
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
    if (DataBroker.isClient) {
      DataBroker.dispatch(
        deviceId: 1,
        name: sdrSaveConnectionTargetName,
        data: _encode(target),
        store: false,
      );
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setStringList(_key, _encode(target))) {
        debugPrint('SDR: Could not save the connection address.');
      }
      _publish(target);
    } on PlatformException catch (error) {
      debugPrint('SDR: Could not save the connection address: $error');
    } on FormatException catch (error) {
      debugPrint('SDR: Could not save the connection address: $error');
    }
  }

  static SdrConnectionTarget? decode(Object? saved) {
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
    return null;
  }

  static List<String> _encode(SdrConnectionTarget target) => [
    target.host,
    '${target.port}',
    '${target.autoConnect}',
  ];

  static void _publish(SdrConnectionTarget target) => DataBroker.dispatch(
    deviceId: 1,
    name: _mirrorName,
    data: _encode(target),
  );
}
