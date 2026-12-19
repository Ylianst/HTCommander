/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/l10n/meshcore_messages.dart';

Map<String, dynamic> readArb(String language) =>
    jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync())
        as Map<String, dynamic>;

Map<String, String> recentMessages(AppLocalizations l10n) => {
  'settingsEnableAgentApi': l10n.settingsEnableAgentApi,
  'agentControlActive': l10n.agentControlActive(2),
  'agentControlActiveRadios': l10n.agentControlActiveRadios(2, '101, 102'),
  'agentControlStop': l10n.agentControlStop,
  'settingsAgentApiToken': l10n.settingsAgentApiToken,
  'settingsAgentApiCopyToken': l10n.settingsAgentApiCopyToken,
  'settingsAgentApiNewToken': l10n.settingsAgentApiNewToken,
  'settingsAgentApiTokenCopied': l10n.settingsAgentApiTokenCopied,
  'settingsAgentApiWarning': l10n.settingsAgentApiWarning,
  'settingsRepeaterBookTokenRequired': l10n.settingsRepeaterBookTokenRequired,
  'settingsRepeaterBookTokenSuccess': l10n.settingsRepeaterBookTokenSuccess(4),
  'settingsRepeaterBookTokenFailure': l10n.settingsRepeaterBookTokenFailure(
    'network error',
  ),
  'rpbSearchProgress': l10n.rpbSearchProgress,
  'rpbNoResults': l10n.rpbNoResults,
  'rpbSearchTitle': l10n.rpbSearchTitle,
  'rpbWriteCount': l10n.rpbWriteCount(2),
  'terminalBusy': l10n.terminalBusy,
  'terminalXaraRequiresAudio': l10n.terminalXaraRequiresAudio,
  'terminalXaraNoAnswer': l10n.terminalXaraNoAnswer,
  'terminalXaraLockTimeout': l10n.terminalXaraLockTimeout,
  'terminalXaraDisconnectTimeout': l10n.terminalXaraDisconnectTimeout,
  'terminalXaraPathInvalid': l10n.terminalXaraPathInvalid,
  'xaraSettingsTitle': l10n.xaraSettingsTitle,
  'xaraSettingsKeyUp': l10n.xaraSettingsKeyUp,
  'xaraSettingsKeyUpHelp': l10n.xaraSettingsKeyUpHelp,
  'xaraSettingsLatency': l10n.xaraSettingsLatency,
  'xaraSettingsLatencyHelp': l10n.xaraSettingsLatencyHelp,
  'xaraSettingsDefaultMs': l10n.xaraSettingsDefaultMs(300),
  'xaraSettingsTimingInvalid': l10n.xaraSettingsTimingInvalid,
  'xaraSettingsLinkWarning': l10n.xaraSettingsLinkWarning,
  'xaraSettingsRestoreDefaults': l10n.xaraSettingsRestoreDefaults,
  'xaraSettingsSave': l10n.xaraSettingsSave,
};

void main() {
  final englishArb = readArb('en');
  final messageKeys = englishArb.keys.where((key) => !key.startsWith('@'));

  for (final locale in AppLocalizations.supportedLocales) {
    test('${locale.languageCode} has every message and placeholder', () {
      final arb = readArb(locale.languageCode);
      for (final key in messageKeys) {
        expect(arb[key], isA<String>(), reason: key);
        final metadata = englishArb['@$key'] as Map<String, dynamic>?;
        final placeholders = metadata?['placeholders'] as Map<String, dynamic>?;
        for (final placeholder in placeholders?.keys ?? <String>[]) {
          expect(
            arb[key],
            matches(RegExp('\\{$placeholder\\s*[,}]')),
            reason: '$key must retain $placeholder',
          );
        }
      }
    });

    if (locale.languageCode == 'en') continue;

    test('${locale.languageCode} translates OTA and file transfer', () async {
      final arb = readArb(locale.languageCode);
      for (final key in messageKeys.where(
        (key) =>
            (key.startsWith('ota') && key != 'otaTitle') ||
            key.startsWith('fileTransfer') ||
            key == 'commsTransferFile',
      )) {
        expect(arb[key], isNotEmpty, reason: key);
        // Spanish uses "bytes", so this placeholder-only label is unchanged.
        if (locale.languageCode == 'es' && key == 'fileTransferSelectedFile') {
          continue;
        }
        expect(arb[key], isNot(englishArb[key]), reason: key);
      }

      final l10n = await AppLocalizations.delegate.load(locale);
      expect(l10n.otaWaitingPosition('TEST-1'), contains('TEST-1'));
      expect(l10n.otaTimer(17, 42), allOf(contains('17'), contains('42')));
      expect(
        l10n.otaPages(2, 3, 7, 11),
        allOf(contains('2'), contains('3'), contains('7'), contains('11')),
      );
      expect(
        l10n.fileTransferSize(1234, 567),
        allOf(contains('1234'), contains('567')),
      );
      expect(
        l10n.fileTransferSelectedFile('test.txt', 123),
        allOf(contains('test.txt'), contains('123')),
      );
      expect(l10n.fileTransferError('test error'), contains('test error'));
    });

    test(
      '${locale.languageCode} translates automation and XARA messages',
      () async {
        final l10n = await AppLocalizations.delegate.load(locale);
        final english = recentMessages(
          await AppLocalizations.delegate.load(const Locale('en')),
        );
        final messages = recentMessages(l10n);
        expect(messages, hasLength(32));
        for (final entry in messages.entries) {
          expect(entry.value, isNotEmpty, reason: entry.key);
          // "Token" is also the local term in several languages.
          if (entry.key == 'settingsAgentApiToken') continue;
          expect(entry.value, isNot(english[entry.key]), reason: entry.key);
        }
        for (final count in [0, 1, 2, 5, 12, 22]) {
          expect(l10n.agentControlActive(count), isNotEmpty);
          expect(
            l10n.agentControlActiveRadios(count, '101, 102'),
            startsWith(l10n.agentControlActive(count)),
          );
          expect(
            l10n.agentControlActiveRadios(count, '101, 102'),
            endsWith('101, 102'),
          );
        }
        expect(l10n.xaraSettingsDefaultMs(300), contains('300'));
        expect(l10n.xaraSettingsDefaultMs(300), contains('0-5000'));
        expect(l10n.settingsRepeaterBookTokenSuccess(4), contains('4'));
        expect(
          l10n.settingsRepeaterBookTokenFailure('network error'),
          contains('network error'),
        );
      },
    );

    if (locale.languageCode == 'en') continue;

    test('${locale.languageCode} translates radio backup messages', () async {
      final l10n = await AppLocalizations.delegate.load(locale);
      final english = await AppLocalizations.delegate.load(const Locale('en'));
      final messages = {
        'menuRadioBackup': l10n.menuRadioBackup,
        'menuRadioRestore': l10n.menuRadioRestore,
        'radioBackupUnavailable': l10n.radioBackupUnavailable,
        'radioBackupIncomplete': l10n.radioBackupIncomplete,
        'radioBackupInvalid': l10n.radioBackupInvalid,
        'radioBackupIncompatible': l10n.radioBackupIncompatible,
        'radioBackupSaved': l10n.radioBackupSaved,
        'radioBackupDownloadStarted': l10n.radioBackupDownloadStarted,
        'radioBackupSaveFailed': l10n.radioBackupSaveFailed,
        'radioBackupOpenFailed': l10n.radioBackupOpenFailed,
        'radioRestoreAction': l10n.radioRestoreAction,
        'radioRestoreInterrupted': l10n.radioRestoreInterrupted,
        'radioRestoreSent': l10n.radioRestoreSent,
        'radioRegionTransferFailed': l10n.radioRegionTransferFailed,
      };
      final englishMessages = {
        'menuRadioBackup': english.menuRadioBackup,
        'menuRadioRestore': english.menuRadioRestore,
        'radioBackupUnavailable': english.radioBackupUnavailable,
        'radioBackupIncomplete': english.radioBackupIncomplete,
        'radioBackupInvalid': english.radioBackupInvalid,
        'radioBackupIncompatible': english.radioBackupIncompatible,
        'radioBackupSaved': english.radioBackupSaved,
        'radioBackupDownloadStarted': english.radioBackupDownloadStarted,
        'radioBackupSaveFailed': english.radioBackupSaveFailed,
        'radioBackupOpenFailed': english.radioBackupOpenFailed,
        'radioRestoreAction': english.radioRestoreAction,
        'radioRestoreInterrupted': english.radioRestoreInterrupted,
        'radioRestoreSent': english.radioRestoreSent,
        'radioRegionTransferFailed': english.radioRegionTransferFailed,
      };
      for (final entry in messages.entries) {
        expect(entry.value, isNotEmpty, reason: entry.key);
        expect(entry.value, isNot(englishMessages[entry.key]), reason: entry.key);
      }
      expect(
        l10n.radioRestoreConfirm('Test radio'),
        allOf(isNotEmpty, contains('Test radio'), isNot(english.radioRestoreConfirm('Test radio'))),
      );
    });
  }

  test('Polish agent counts use singular, few and many forms', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('pl'));
    expect(l10n.agentControlActive(1), 'Agent testowy steruje tą stacją');
    for (final count in [2, 22]) {
      expect(
        l10n.agentControlActive(count),
        '$count agenci testowi sterują tą stacją',
      );
    }
    for (final count in [0, 5, 12]) {
      expect(
        l10n.agentControlActive(count),
        '$count agentów testowych steruje tą stacją',
      );
    }
  });

  test(
    'MeshCore action errors are localized and keep failure details',
    () async {
      for (final locale in AppLocalizations.supportedLocales) {
        final l10n = await AppLocalizations.delegate.load(locale);
        expect(
          localizedMeshCoreError(l10n, 'Unable to save chat visibility'),
          l10n.meshErrorSaveConversation,
        );
        expect(
          localizedMeshCoreError(l10n, 'Unable to store message: disk full'),
          l10n.meshErrorSaveMessage('disk full'),
        );
        expect(
          localizedMeshCoreError(
            l10n,
            'Multi-byte paths require firmware code 10+',
          ),
          l10n.meshErrorPathFirmware,
        );
        expect(
          localizedMeshCoreError(l10n, 'Firmware error 123'),
          'Firmware error 123',
        );
      }
    },
  );
}
