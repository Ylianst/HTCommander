/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:io';
import 'dart:ui' show Locale;

import '../../l10n/app_localizations.dart';

AppLocalizations browserLocalizations(HttpHeaders headers) {
  final languages = headers[HttpHeaders.acceptLanguageHeader] ?? [];
  var preferred = const Locale('en');
  var bestQuality = 0.0;
  for (final entry in languages.expand((line) => line.split(','))) {
    final parts = entry.trim().toLowerCase().split(';');
    final language = parts.first.trim().split('-').first;
    if (language.isEmpty) continue;
    final locale = Locale(language);
    if (!AppLocalizations.supportedLocales.contains(locale)) continue;
    var quality = 1.0;
    for (final parameter in parts.skip(1)) {
      final pair = parameter.split('=');
      if (pair.first.trim() != 'q') continue;
      quality = pair.length == 2 ? double.tryParse(pair[1].trim()) ?? 0 : 0;
      break;
    }
    if (!quality.isFinite || quality <= bestQuality || quality > 1) continue;
    preferred = locale;
    bestQuality = quality;
  }
  return lookupAppLocalizations(preferred);
}
