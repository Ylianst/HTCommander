/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import '../radio/repeaterbook_client.dart';
import 'app_localizations.dart';

String repeaterBookErrorMessage(
  AppLocalizations l10n,
  RepeaterBookException error,
) {
  final message = switch (error.failure) {
    RepeaterBookFailure.missingToken => l10n.rpbErrorMissingToken,
    RepeaterBookFailure.timeout => l10n.rpbErrorTimeout,
    RepeaterBookFailure.responseTooLarge => l10n.rpbErrorTooLarge,
    RepeaterBookFailure.network => l10n.rpbErrorNetwork,
    RepeaterBookFailure.rateLimited => l10n.rpbErrorRateLimited,
    RepeaterBookFailure.tokenRejected => l10n.rpbErrorTokenRejected,
    RepeaterBookFailure.http => l10n.rpbErrorHttp(error.statusCode!),
    RepeaterBookFailure.invalidResponse => l10n.rpbErrorInvalidResponse,
  };
  final serverMessage = error.serverMessage;
  return serverMessage == null ? message : '$message ($serverMessage)';
}
