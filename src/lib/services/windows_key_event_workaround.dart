/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

void installWindowsKeyEventWorkaround() {
  // Only the legacy dispatcher can process the legacy platform messages.
  // ignore: deprecated_member_use
  final manager = ServicesBinding.instance.keyEventManager;
  SystemChannels.keyEvent.setMessageHandler((message) {
    // Forward through Flutter's existing dispatcher so shortcuts and replies
    // still follow the normal key-event path.
    // ignore: deprecated_member_use
    return manager.handleRawKeyMessage(normalizeWindowsMetaKeyDown(message));
  });
}

@visibleForTesting
Object? normalizeWindowsMetaKeyDown(Object? message) {
  if (message is! Map<String, dynamic> ||
      message['keymap'] != 'windows' ||
      message['type'] != 'keydown' ||
      message['modifiers'] is! int) {
    return message;
  }

  // The legacy channel samples GetKeyState, which can omit the Win key
  // even when the message itself says that key went down.
  final metaFlag = switch (message['keyCode']) {
    0x5B => 1 << 9, // VK_LWIN
    0x5C => 1 << 10, // VK_RWIN
    _ => 0,
  };
  final modifiers = message['modifiers'] as int;
  if (modifiers & metaFlag == metaFlag) return message;
  return {...message, 'modifiers': modifiers | metaFlag};
}
