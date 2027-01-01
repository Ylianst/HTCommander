/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/services/windows_key_event_workaround.dart';

void main() {
  const leftDown = {
    'keymap': 'windows',
    'type': 'keydown',
    'keyCode': 0x5B,
    'scanCode': 57435,
    'characterCodePoint': 0,
    'modifiers': 0,
  };

  test(
    'restores a missing Win key flag without discarding other modifiers',
    () {
      expect(normalizeWindowsMetaKeyDown(leftDown), {
        ...leftDown,
        'modifiers': 1 << 9,
      });
      final rightDown = {...leftDown, 'keyCode': 0x5C, 'modifiers': 1};
      expect(normalizeWindowsMetaKeyDown(rightDown), {
        ...rightDown,
        'modifiers': (1 << 10) | 1,
      });
    },
  );

  test('does not alter key-up events, other keys, or valid Win key events', () {
    for (final message in [
      {...leftDown, 'type': 'keyup'},
      {...leftDown, 'keyCode': 0x41},
      {...leftDown, 'keymap': 'web'},
      {...leftDown, 'modifiers': 1 << 9},
    ]) {
      expect(normalizeWindowsMetaKeyDown(message), same(message));
    }
  });

  testWidgets('dispatches the reported Win key event without an assertion', (
    tester,
  ) async {
    installWindowsKeyEventWorkaround();
    final messenger = tester.binding.defaultBinaryMessenger;
    final channel = SystemChannels.keyEvent;
    for (final type in ['keydown', 'keyup']) {
      final reply = await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMessage({...leftDown, 'type': type}),
        null,
      );
      expect(channel.codec.decodeMessage(reply), contains('handled'));
    }
    expect(tester.takeException(), isNull);
  });
}
