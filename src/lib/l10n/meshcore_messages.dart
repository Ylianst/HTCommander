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
    'Unable to save chat visibility' => l10n.meshErrorSaveConversation,
    'The radio did not remove the group' => l10n.meshErrorRemoveGroup,
    'Multi-byte paths require firmware code 10+' => l10n.meshErrorPathFirmware,
    'Unknown or ambiguous contact' => l10n.meshErrorContactMissing,
    _ when message.startsWith('Unable to store message: ') =>
      l10n.meshErrorSaveMessage(
        message.substring('Unable to store message: '.length),
      ),
    _ => message,
  };
}
