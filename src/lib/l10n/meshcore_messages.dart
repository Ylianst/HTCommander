/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'app_localizations.dart';

String localizedMeshCoreError(AppLocalizations l10n, Object? error) {
  final message = error?.toString() ?? '';
  return switch (message) {
    'The selected radio changed' => l10n.meshErrorSelectedRadioChanged,
    'Invalid channel index' => l10n.meshErrorInvalidChannelIndex,
    'Not paired' => l10n.meshErrorNotPaired,
    'Message is not available for retry' => l10n.meshErrorMessageNotRetryable,
    'Timed out waiting for the host to accept the message' =>
      l10n.meshErrorHostAcceptTimeout,
    '无法保存会话显示状态' => l10n.meshErrorSaveConversation,
    '电台未能移除该群组' => l10n.meshErrorRemoveGroup,
    '多字节路径需要固件代码 10 或更高版本' => l10n.meshErrorPathFirmware,
    '联系人不存在或无法唯一识别' => l10n.meshErrorContactMissing,
    _ when message.startsWith('无法保存消息：') => l10n.meshErrorSaveMessage(
      message.substring('无法保存消息：'.length),
    ),
    _ => message,
  };
}
