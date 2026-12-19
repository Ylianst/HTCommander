/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

/// Serialization for a full radio backup — every region and channel (as in an
/// all-regions export) plus the radio's settings, BSS/APRS settings and beacon
/// path. Data that is specific to this pairing (the list of trusted/paired
/// Bluetooth devices) is intentionally excluded so a backup can be restored to
/// the same or a different radio without touching its pairings.
///
/// The file is JSON, e.g.:
///
/// ```json
/// {
///   "format": "htcommander-radio-backup",
///   "version": 1,
///   "regionCount": 8,
///   "channelCount": 32,
///   "regions": [ { "index": 0, "name": "...", "channels": [ ... ] }, ... ],
///   "settingsRaw": "<base64 of the raw settings frame>",
///   "bssSettings": { ... },
///   "aprsPath": "WIDE1-1,WIDE2-1"
/// }
/// ```
///
/// `settingsRaw` is the raw settings frame the radio reports; restoring it byte
/// for byte preserves every setting, including ones the parsed model omits.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'all_regions_file.dart';

class RadioBackupFile {
  /// Identifier stored in the `format` field so importers can recognise the
  /// file without relying on the extension.
  static const String formatId = 'htcommander-radio-backup';
  static const int formatVersion = 1;

  final int regionCount;
  final int channelCount;
  final List<RegionChannelData> regions;

  /// Combined vendor and product ID. Older backups do not identify the model.
  final int? radioModel;

  /// Base64 of the raw settings frame (as reported by the radio). Null when the
  /// radio never reported its settings.
  final String? settingsRaw;

  /// BSS/APRS settings as produced by `RadioBssSettings.toJson`. Null when
  /// unavailable.
  final Map<String, dynamic>? bssSettings;

  /// The APRS beacon digipeater path (e.g. "WIDE1-1,WIDE2-1"). Null when
  /// unavailable.
  final String? aprsPath;

  /// The programmable-function button table (`PfTable`): one map per slot as
  /// produced by the radio. Null when the table was never read.
  final List<Map<String, dynamic>>? pfTable;

  RadioBackupFile({
    required this.regionCount,
    required this.channelCount,
    required this.regions,
    this.radioModel,
    this.settingsRaw,
    this.bssSettings,
    this.aprsPath,
    this.pfTable,
  });

  /// Serializes to an indented JSON string suitable for saving to a file.
  String toJsonString() {
    final map = <String, dynamic>{
      'format': formatId,
      'version': formatVersion,
      'regionCount': regionCount,
      'channelCount': channelCount,
      'regions': regions.map((r) => r.toJson()).toList(),
      if (radioModel != null) 'radioModel': radioModel,
      if (settingsRaw != null) 'settingsRaw': settingsRaw,
      if (bssSettings != null) 'bssSettings': bssSettings,
      if (aprsPath != null) 'aprsPath': aprsPath,
      if (pfTable != null) 'pfTable': pfTable,
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  /// Attempts to parse [content] as a full radio backup file. Returns null if
  /// the content is not valid JSON or does not carry the expected format
  /// marker, so callers can fall back to other import parsers.
  static RadioBackupFile? tryParse(String content) {
    dynamic decoded;
    try {
      decoded = jsonDecode(content);
    } on FormatException {
      return null;
    }
    if (decoded is! Map<String, dynamic> ||
        decoded['format'] != formatId ||
        decoded['version'] != formatVersion) {
      return null;
    }

    final rawRegions = decoded['regions'];
    final regionCount = decoded['regionCount'];
    final channelCount = decoded['channelCount'];
    final radioModel = decoded['radioModel'];
    final settingsRaw = decoded['settingsRaw'];
    final bss = decoded['bssSettings'];
    final aprsPath = decoded['aprsPath'];
    final rawPf = decoded['pfTable'];
    if (regionCount is! int ||
        channelCount is! int ||
        rawRegions is! List ||
        (radioModel != null && radioModel is! int) ||
        (settingsRaw != null && settingsRaw is! String) ||
        (bss != null && bss is! Map<String, dynamic>) ||
        (aprsPath != null && aprsPath is! String) ||
        (rawPf != null && (rawPf is! List || !rawPf.every(_isButtonSlot)))) {
      return null;
    }
    try {
      final regions = <RegionChannelData>[];
      for (final region in rawRegions) {
        if (region is! Map<String, dynamic> ||
            region['index'] is! int ||
            region['name'] is! String ||
            region['channels'] is! List ||
            !(region['channels'] as List).every(
              (c) => c is Map<String, dynamic> && c['channelId'] is int,
            )) {
          return null;
        }
        regions.add(RegionChannelData.fromJson(region));
      }
      return RadioBackupFile(
        regionCount: regionCount,
        channelCount: channelCount,
        regions: regions,
        radioModel: radioModel as int?,
        settingsRaw: settingsRaw as String?,
        bssSettings: bss as Map<String, dynamic>?,
        aprsPath: aprsPath as String?,
        pfTable: rawPf is List ? rawPf.cast<Map<String, dynamic>>() : null,
      );
    } on TypeError {
      return null;
    } on RangeError {
      return null;
    }
  }

  static bool _isButtonSlot(Object? slot) {
    if (slot is! Map<String, dynamic>) return false;
    final effect = slot['effectValue'];
    return effect is int && effect >= 0 && effect <= 255;
  }

  bool get hasAllChannelSlots =>
      regionCount > 0 &&
      channelCount > 0 &&
      _coversSlots(regions.map((r) => r.index), regionCount) &&
      regions.every(
        (r) => _coversSlots(r.channels.map((c) => c.channelId), channelCount),
      );

  static bool _coversSlots(Iterable<int> ids, int count) =>
      ids.length == count &&
      ids.every((id) => id >= 0 && id < count) &&
      ids.toSet().length == count;

  /// Removes the command header and reply status/type byte.
  Uint8List? get settingsPayload {
    final raw = settingsRaw;
    if (raw == null) return null;
    final frame = base64Decode(raw);
    if (frame.length <= 5) throw const FormatException('Missing settings body');
    return Uint8List.sublistView(frame, 5);
  }

  /// The regions, exposed as an [AllRegionsFile] so the shared region-write
  /// dialog can program them.
  AllRegionsFile toAllRegionsFile() => AllRegionsFile(
    regionCount: regionCount,
    channelCount: channelCount,
    regions: regions,
  );
}
