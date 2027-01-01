/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'package:flutter/foundation.dart';
import 'utils.dart';

/// Radio channel type for dual-channel mode. Also used by the HT status and the
/// settings `doubleChannel` field to report the selected VFO: off = single
/// channel, a/b/c = dual-channel with that VFO selected.
enum RadioChannelType { off, a, b, c }

enum ExclusiveAudioResult { sent, busy, cancelled, failed }

/// Radio modulation type
enum RadioModulationType { fm, am, dmr, reserved }

/// Radio bandwidth type
enum RadioBandwidthType { narrow, wide }

/// NOAA weather frequencies (Hz) mapped to the radio's WX1-WX7 numbering.
const noaaWeatherChannels = {
  162550000: 1,
  162400000: 2,
  162475000: 3,
  162425000: 4,
  162450000: 5,
  162500000: 6,
  162525000: 7,
};

/// Radio command state for responses
enum RadioCommandState {
  success,
  notSupported,
  notAuthenticated,
  insufficientResources,
  authenticating,
  invalidParameter,
  incorrectState,
  inProgress,
}

/// Radio connection state
enum RadioState {
  disconnected,
  connecting,
  connected,
  multiRadioSelect,
  unableToConnect,
  bluetoothNotAvailable,
  notRadioFound,
  accessDenied,
}

/// Radio device info - device capabilities and configuration
class RadioDevInfo {
  final Uint8List raw;
  final int vendorId;
  final int productId;
  final int hwVer;
  final int softVer;
  final bool supportRadio;
  final bool supportMediumPower;
  final bool fixedLocSpeakerVol;
  final bool notSupportSoftPowerCtrl;
  final bool haveNoSpeaker;
  final bool haveHmSpeaker;
  final int regionCount;
  final bool supportNoaa;
  final bool gmrs;
  final bool supportVfo;
  final bool supportDmr;
  final int channelCount;
  final int freqRangeCount;

  RadioDevInfo.fromBytes(Uint8List msg)
    : raw = msg,
      vendorId = RadioUtils.getByte(msg, 5),
      productId = RadioUtils.getShort(msg, 6),
      hwVer = RadioUtils.getByte(msg, 8),
      softVer = RadioUtils.getShort(msg, 9),
      supportRadio = (RadioUtils.getByte(msg, 11) & 0x80) != 0,
      supportMediumPower = (RadioUtils.getByte(msg, 11) & 0x40) != 0,
      fixedLocSpeakerVol = (RadioUtils.getByte(msg, 11) & 0x20) != 0,
      notSupportSoftPowerCtrl = (RadioUtils.getByte(msg, 11) & 0x10) != 0,
      haveNoSpeaker = (RadioUtils.getByte(msg, 11) & 0x08) != 0,
      haveHmSpeaker = (RadioUtils.getByte(msg, 11) & 0x04) != 0,
      regionCount =
          ((RadioUtils.getByte(msg, 11) & 0x03) << 4) +
          ((RadioUtils.getByte(msg, 12) & 0xF0) >> 4),
      supportNoaa = (RadioUtils.getByte(msg, 12) & 0x08) != 0,
      gmrs = (RadioUtils.getByte(msg, 12) & 0x04) != 0,
      supportVfo = (RadioUtils.getByte(msg, 12) & 0x02) != 0,
      supportDmr = (RadioUtils.getByte(msg, 12) & 0x01) != 0,
      channelCount = RadioUtils.getByte(msg, 13),
      freqRangeCount = (RadioUtils.getByte(msg, 14) & 0xF0) >> 4;

  /// Get a friendly device name based on product ID
  String get name {
    switch (productId) {
      case 0x0001:
        return 'VR-N7500';
      case 0x0002:
        return 'VR-N76';
      case 0x0003:
        return 'SA-888S';
      case 0x0004:
        return 'HG-UV98';
      case 0x0005:
        return 'HAM-AIO';
      case 0x0302:
        return 'Zastone D9000-APP';
      case 0x1002:
        return 'Benshi AP-2';
      default:
        return 'Unknown Radio ($productId)';
    }
  }

  Map<String, dynamic> toJson() => {
    'vendorId': vendorId,
    'productId': productId,
    'hwVer': hwVer,
    'softVer': softVer,
    'supportRadio': supportRadio,
    'supportMediumPower': supportMediumPower,
    'haveHmSpeaker': haveHmSpeaker,
    'channelCount': channelCount,
    'regionCount': regionCount,
    'supportNoaa': supportNoaa,
    'gmrs': gmrs,
    'supportVfo': supportVfo,
    'supportDmr': supportDmr,
    'freqRangeCount': freqRangeCount,
  };
}

/// Radio HT status - live status information from the radio
class RadioHtStatus {
  final Uint8List raw;
  final bool isPowerOn;
  final bool isInTx;
  final bool isSq;
  final bool isInRx;
  final RadioChannelType doubleChannel;
  bool get isScan =>
      doubleChannel == RadioChannelType.off &&
      (RadioUtils.getByte(raw, 5) & 0x02) != 0;
  final bool isRadio;
  final int currChIdLower;
  final bool isGpsLocked;
  final bool isHfpConnected;
  final bool isAocConnected;
  final int currChId;
  final int rssi;
  final int currRegion;
  final int currChannelIdUpper;

  bool get isClearForBeacon => isPowerOn && !isInRx && !isInTx && rssi == 0;

  RadioHtStatus.fromBytes(Uint8List msg)
    : raw = msg,
      isPowerOn = (RadioUtils.getByte(msg, 5) & 0x80) != 0,
      isInTx = (RadioUtils.getByte(msg, 5) & 0x40) != 0,
      isSq = (RadioUtils.getByte(msg, 5) & 0x20) != 0,
      isInRx = (RadioUtils.getByte(msg, 5) & 0x10) != 0,
      doubleChannel =
          RadioChannelType.values[(RadioUtils.getByte(msg, 5) & 0x0C) >> 2],
      isRadio = (RadioUtils.getByte(msg, 5) & 0x01) != 0,
      currChIdLower = RadioUtils.getByte(msg, 6) >> 4,
      isGpsLocked = (RadioUtils.getByte(msg, 6) & 0x08) != 0,
      isHfpConnected = (RadioUtils.getByte(msg, 6) & 0x04) != 0,
      isAocConnected = (RadioUtils.getByte(msg, 6) & 0x02) != 0,
      rssi = RadioUtils.getByte(msg, 7) >> 4,
      currRegion =
          ((RadioUtils.getByte(msg, 7) & 0x0F) << 2) +
          (RadioUtils.getByte(msg, 8) >> 6),
      currChannelIdUpper = (RadioUtils.getByte(msg, 8) & 0x3C) >> 2,
      currChId =
          (((RadioUtils.getByte(msg, 8) & 0x3C) >> 2) << 4) +
          (RadioUtils.getByte(msg, 6) >> 4);

  Map<String, dynamic> toJson() => {
    'isPowerOn': isPowerOn,
    'isInTx': isInTx,
    'isSq': isSq,
    'isInRx': isInRx,
    'doubleChannel': doubleChannel.index,
    'isScan': isScan,
    'isRadio': isRadio,
    'isGpsLocked': isGpsLocked,
    'isHfpConnected': isHfpConnected,
    'isAocConnected': isAocConnected,
    'currChId': currChId,
    'rssi': rssi,
    'currRegion': currRegion,
  };
}

/// FM broadcast radio status parsed from the RADIO_GET_STATUS reply and the
/// radioStatusChanged notification. Both place the payload at offset 5:
/// [flags, 0x00, freqHi, freqLo]. flags: 0x80 = FM on, 0x10 = seeking.
/// Frequency is a big-endian uint16 in units of 10 kHz (e.g. 0x290E = 10510 ->
/// 105.10 MHz -> 105_100_000 Hz). Confirmed from live notifications:
///   08 D0 00 29 0E -> on, 105.10   |   08 40 00 29 AE -> off.
class RadioFmRadioStatus {
  final bool isOn;
  final bool isSeeking;
  final int freqHz;

  RadioFmRadioStatus.fromBytes(Uint8List msg)
    : isOn = (RadioUtils.getByte(msg, 5) & 0x80) != 0,
      isSeeking = (RadioUtils.getByte(msg, 5) & 0x10) != 0,
      freqHz = RadioUtils.getShort(msg, 7) * 10000;

  Map<String, dynamic> toJson() => {
    'isOn': isOn,
    'isSeeking': isSeeking,
    'freqHz': freqHz,
  };
}

/// Radio settings - configuration settings for the radio
class RadioSettings {
  final Uint8List rawData;
  final int channelA;
  final int channelB;
  bool get scan =>
      doubleChannel == 0 && (RadioUtils.getByte(rawData, 6) & 0x80) != 0;
  final bool aghfpCallMode;
  // Encodes the selected VFO: 0 = off, 1 = dual/VFO A, 2 = dual/VFO B, 3 = VFO C.
  final int doubleChannel;
  final int squelchLevel;
  final bool tailElim;

  /// Manufacturer application's "Audio Relay" setting.
  final bool autoRelayEn;
  final bool autoPowerOn;
  final bool keepAghfpLink;
  final int micGain;
  final int txHoldTime;
  final int txTimeLimit;
  final int localSpeaker;
  final int btMicGain;
  final bool adaptiveResponse;
  final bool disTone;
  final bool powerSavingMode;
  final int autoPowerOff;
  final int autoShareLocCh;
  final int hmSpeaker;
  final int positioningSystem;
  final int timeOffset;
  final bool useFreqRange2;
  final bool pttLock;
  final bool leadingSyncBitEn;
  final bool pairingAtPowerOn;
  final int screenTimeout;
  final int vfoX;
  final bool imperialUnit;
  final int wxMode;
  final int noaaCh;
  final int vfolTxPowerX;
  final int vfo2TxPowerX;
  final bool disDigitalMute;
  final bool signalingEccEn;
  final bool chDataLock;
  final int vfo1ModFreqX;
  final int vfo2ModFreqX;

  RadioSettings.fromBytes(Uint8List msg)
    : rawData = msg,
      channelA =
          ((RadioUtils.getByte(msg, 5) & 0xF0) >> 4) +
          (RadioUtils.getByte(msg, 14) & 0xF0),
      channelB =
          (RadioUtils.getByte(msg, 5) & 0x0F) +
          ((RadioUtils.getByte(msg, 14) & 0x0F) << 4),
      aghfpCallMode = (RadioUtils.getByte(msg, 6) & 0x40) != 0,
      doubleChannel = (RadioUtils.getByte(msg, 6) & 0x30) >> 4,
      squelchLevel = RadioUtils.getByte(msg, 6) & 0x0F,
      tailElim = (RadioUtils.getByte(msg, 7) & 0x80) != 0,
      autoRelayEn = (RadioUtils.getByte(msg, 7) & 0x40) != 0,
      autoPowerOn = (RadioUtils.getByte(msg, 7) & 0x20) != 0,
      keepAghfpLink = (RadioUtils.getByte(msg, 7) & 0x10) != 0,
      micGain = (RadioUtils.getByte(msg, 7) & 0x0E) >> 1,
      txHoldTime =
          ((RadioUtils.getByte(msg, 7) & 0x01) << 4) +
          ((RadioUtils.getByte(msg, 8) & 0xE0) >> 4),
      txTimeLimit = RadioUtils.getByte(msg, 8) & 0x1F,
      localSpeaker = RadioUtils.getByte(msg, 9) >> 6,
      btMicGain = (RadioUtils.getByte(msg, 9) & 0x38) >> 3,
      adaptiveResponse = (RadioUtils.getByte(msg, 9) & 0x04) != 0,
      disTone = (RadioUtils.getByte(msg, 9) & 0x02) != 0,
      powerSavingMode = (RadioUtils.getByte(msg, 9) & 0x01) != 0,
      autoPowerOff = RadioUtils.getByte(msg, 10) >> 5,
      // auto_share_loc_ch is an 8-bit value split across two bytes: the low 5
      // bits live in byte 10 (bits 4-0) and the upper 3 bits in byte 16 (bits
      // 2-0, right after chDataLock). Combined = (upper << 5) | lower.
      autoShareLocCh =
          (RadioUtils.getByte(msg, 10) & 0x1F) |
          ((RadioUtils.getByte(msg, 16) & 0x07) << 5),
      hmSpeaker = RadioUtils.getByte(msg, 11) >> 6,
      positioningSystem = (RadioUtils.getByte(msg, 11) & 0x3C) >> 2,
      timeOffset =
          ((RadioUtils.getByte(msg, 11) & 0x03) << 4) +
          ((RadioUtils.getByte(msg, 12) & 0xF0) >> 4),
      useFreqRange2 = (RadioUtils.getByte(msg, 12) & 0x08) != 0,
      pttLock = (RadioUtils.getByte(msg, 12) & 0x04) != 0,
      leadingSyncBitEn = (RadioUtils.getByte(msg, 12) & 0x02) != 0,
      pairingAtPowerOn = (RadioUtils.getByte(msg, 12) & 0x01) != 0,
      screenTimeout = RadioUtils.getByte(msg, 13) >> 3,
      vfoX = (RadioUtils.getByte(msg, 13) & 0x06) >> 1,
      imperialUnit = (RadioUtils.getByte(msg, 13) & 0x01) != 0,
      wxMode = RadioUtils.getByte(msg, 15) >> 6,
      noaaCh = (RadioUtils.getByte(msg, 15) & 0x3C) >> 2,
      vfolTxPowerX = RadioUtils.getByte(msg, 15) & 0x03,
      vfo2TxPowerX = RadioUtils.getByte(msg, 16) >> 6,
      disDigitalMute = (RadioUtils.getByte(msg, 16) & 0x20) != 0,
      signalingEccEn = (RadioUtils.getByte(msg, 16) & 0x10) != 0,
      chDataLock = (RadioUtils.getByte(msg, 16) & 0x08) != 0,
      vfo1ModFreqX = RadioUtils.getInt(msg, 17),
      vfo2ModFreqX = RadioUtils.getInt(msg, 21);

  /// Serialize settings to bytes for writing to radio
  Uint8List toByteArray(
    int chA,
    int chB,
    int dualChannel,
    bool scanEnabled,
    int squelch,
  ) {
    // Match C# behavior: buffer size is rawData.length - 5
    final bufLen = rawData.length - 5;
    final data = Uint8List(bufLen);

    // Copy all raw data starting from offset 5 (matching C# Array.Copy)
    for (int i = 0; i < bufLen && i + 5 < rawData.length; i++) {
      data[i] = rawData[i + 5];
    }

    // Channel A and B (split between two bytes)
    data[0] = ((chA & 0x0F) << 4) | (chB & 0x0F);

    // Scan, aghfp, double channel, squelch
    data[1] =
        (scanEnabled && (dualChannel & 0x03) == 0 ? 0x80 : 0) |
        (aghfpCallMode ? 0x40 : 0) |
        ((dualChannel & 0x03) << 4) |
        (squelch & 0x0F);

    // Update channel A/B upper bits (chA high nibble in upper, chB high nibble shifted to lower)
    if (data.length > 9) {
      data[9] = (chA & 0xF0) | ((chB >> 4) & 0x0F);
    }

    return data;
  }

  Map<String, dynamic> toJson() => {
    'channelA': channelA,
    'channelB': channelB,
    'scan': scan,
    'aghfpCallMode': aghfpCallMode,
    'doubleChannel': doubleChannel,
    'squelchLevel': squelchLevel,
    'tailElim': tailElim,
    'autoRelayEn': autoRelayEn,
    'autoPowerOn': autoPowerOn,
    'keepAghfpLink': keepAghfpLink,
    'micGain': micGain,
    'txHoldTime': txHoldTime,
    'txTimeLimit': txTimeLimit,
    'localSpeaker': localSpeaker,
    'btMicGain': btMicGain,
    'adaptiveResponse': adaptiveResponse,
    'disTone': disTone,
    'powerSavingMode': powerSavingMode,
    'autoPowerOff': autoPowerOff,
    'autoShareLocCh': autoShareLocCh,
    'hmSpeaker': hmSpeaker,
    'positioningSystem': positioningSystem,
    'timeOffset': timeOffset,
    'useFreqRange2': useFreqRange2,
    'pttLock': pttLock,
    'leadingSyncBitEn': leadingSyncBitEn,
    'pairingAtPowerOn': pairingAtPowerOn,
    'screenTimeout': screenTimeout,
    'vfoX': vfoX,
    'imperialUnit': imperialUnit,
    'wxMode': wxMode,
    'noaaCh': noaaCh,
    'vfolTxPowerX': vfolTxPowerX,
    'vfo2TxPowerX': vfo2TxPowerX,
    'disDigitalMute': disDigitalMute,
    'signalingEccEn': signalingEccEn,
    'chDataLock': chDataLock,
    'vfo1ModFreqX': vfo1ModFreqX,
    'vfo2ModFreqX': vfo2ModFreqX,
  };

  /// Create a modified byte array for settings, using current values for any null parameters
  Uint8List toByteArrayWith({
    int? channelA,
    int? channelB,
    int? doubleChannel,
    bool? scan,
    int? squelchLevel,
    int? wxMode,
    bool? autoRelayEn,
    int? autoShareLocCh,
  }) {
    if (autoRelayEn != null && rawData.length < 8) {
      throw StateError('Settings block is too short to change Audio Relay');
    }
    if (autoShareLocCh != null) {
      RangeError.checkValueInInterval(autoShareLocCh, 0, 255, 'autoShareLocCh');
      if (rawData.length < 17) {
        throw StateError(
          'Settings block is too short to change beacon channel',
        );
      }
    }
    final data = toByteArray(
      channelA ?? this.channelA,
      channelB ?? this.channelB,
      doubleChannel ?? this.doubleChannel,
      scan ?? this.scan,
      squelchLevel ?? this.squelchLevel,
    );
    if (autoRelayEn != null) {
      data[2] = (data[2] & 0xBF) | (autoRelayEn ? 0x40 : 0);
    }
    if (autoShareLocCh != null) {
      data[5] = (data[5] & 0xE0) | (autoShareLocCh & 0x1F);
      data[11] = (data[11] & 0xF8) | ((autoShareLocCh >> 5) & 0x07);
    }
    // Weather mode (0=off, 1=monitor, 2=alert) is the top 2 bits of raw byte
    // 15, i.e. index 10 of the header-stripped write buffer.
    if (wxMode != null && data.length > 10) {
      data[10] = (data[10] & 0x3F) | ((wxMode & 0x03) << 6);
    }
    return data;
  }
}

/// Radio channel info - information about a single channel
class RadioChannelInfo {
  final Uint8List raw;
  final int channelId;
  final RadioModulationType txMod;
  final int txFreq;
  final RadioModulationType rxMod;
  final int rxFreq;
  final int txSubAudio;
  final int rxSubAudio;
  final bool scan;
  final bool txAtMaxPower;
  final bool talkAround;
  final RadioBandwidthType bandwidth;
  final bool preDeEmphBypass;
  final bool sign;
  final bool txAtMedPower;
  final bool txDisable;
  final bool fixedFreq;
  final bool fixedBandwidth;
  final bool fixedTxPower;
  final bool mute;
  final String name;

  /// Generative constructor used when building a channel from edited form
  /// values (e.g. the channel editor dialog) rather than from radio bytes.
  /// [raw] is not needed for [toByteArray], which rebuilds the payload from the
  /// individual fields, so it defaults to an empty buffer.
  RadioChannelInfo({
    required this.channelId,
    this.name = '',
    this.txMod = RadioModulationType.fm,
    this.txFreq = 0,
    this.rxMod = RadioModulationType.fm,
    this.rxFreq = 0,
    this.txSubAudio = 0,
    this.rxSubAudio = 0,
    this.scan = false,
    this.txAtMaxPower = true,
    this.talkAround = false,
    this.bandwidth = RadioBandwidthType.narrow,
    this.preDeEmphBypass = false,
    this.sign = false,
    this.txAtMedPower = false,
    this.txDisable = false,
    this.fixedFreq = false,
    this.fixedBandwidth = false,
    this.fixedTxPower = false,
    this.mute = false,
  }) : raw = Uint8List(0);

  /// Builds a channel from a broker JSON map (as produced by [toJson]).
  factory RadioChannelInfo.fromJson(Map<String, dynamic> json) {
    return RadioChannelInfo(
      channelId: json['channelId'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      txMod: RadioModulationType.values[json['txMod'] as int? ?? 0],
      txFreq: json['txFreq'] as int? ?? 0,
      rxMod: RadioModulationType.values[json['rxMod'] as int? ?? 0],
      rxFreq: json['rxFreq'] as int? ?? 0,
      txSubAudio: json['txSubAudio'] as int? ?? 0,
      rxSubAudio: json['rxSubAudio'] as int? ?? 0,
      scan: json['scan'] as bool? ?? false,
      txAtMaxPower: json['txAtMaxPower'] as bool? ?? false,
      talkAround: json['talkAround'] as bool? ?? false,
      bandwidth: (json['bandwidth'] as int? ?? 0) == 1
          ? RadioBandwidthType.wide
          : RadioBandwidthType.narrow,
      preDeEmphBypass: json['preDeEmphBypass'] as bool? ?? false,
      sign: json['sign'] as bool? ?? false,
      txAtMedPower: json['txAtMedPower'] as bool? ?? false,
      txDisable: json['txDisable'] as bool? ?? false,
      fixedFreq: json['fixedFreq'] as bool? ?? false,
      fixedBandwidth: json['fixedBandwidth'] as bool? ?? false,
      fixedTxPower: json['fixedTxPower'] as bool? ?? false,
      mute: json['mute'] as bool? ?? false,
    );
  }

  /// Returns a copy of this channel with the given fields replaced.
  RadioChannelInfo copyWith({
    int? channelId,
    String? name,
    RadioModulationType? txMod,
    int? txFreq,
    RadioModulationType? rxMod,
    int? rxFreq,
    int? txSubAudio,
    int? rxSubAudio,
    bool? scan,
    bool? txAtMaxPower,
    bool? talkAround,
    RadioBandwidthType? bandwidth,
    bool? preDeEmphBypass,
    bool? sign,
    bool? txAtMedPower,
    bool? txDisable,
    bool? fixedFreq,
    bool? fixedBandwidth,
    bool? fixedTxPower,
    bool? mute,
  }) {
    return RadioChannelInfo(
      channelId: channelId ?? this.channelId,
      name: name ?? this.name,
      txMod: txMod ?? this.txMod,
      txFreq: txFreq ?? this.txFreq,
      rxMod: rxMod ?? this.rxMod,
      rxFreq: rxFreq ?? this.rxFreq,
      txSubAudio: txSubAudio ?? this.txSubAudio,
      rxSubAudio: rxSubAudio ?? this.rxSubAudio,
      scan: scan ?? this.scan,
      txAtMaxPower: txAtMaxPower ?? this.txAtMaxPower,
      talkAround: talkAround ?? this.talkAround,
      bandwidth: bandwidth ?? this.bandwidth,
      preDeEmphBypass: preDeEmphBypass ?? this.preDeEmphBypass,
      sign: sign ?? this.sign,
      txAtMedPower: txAtMedPower ?? this.txAtMedPower,
      txDisable: txDisable ?? this.txDisable,
      fixedFreq: fixedFreq ?? this.fixedFreq,
      fixedBandwidth: fixedBandwidth ?? this.fixedBandwidth,
      fixedTxPower: fixedTxPower ?? this.fixedTxPower,
      mute: mute ?? this.mute,
    );
  }

  RadioChannelInfo.fromBytes(Uint8List msg)
    : raw = msg,
      channelId = RadioUtils.getByte(msg, 5),
      txMod = RadioModulationType.values[RadioUtils.getByte(msg, 6) >> 6],
      txFreq = RadioUtils.getInt(msg, 6) & 0x3FFFFFFF,
      rxMod = RadioModulationType.values[RadioUtils.getByte(msg, 10) >> 6],
      rxFreq = RadioUtils.getInt(msg, 10) & 0x3FFFFFFF,
      txSubAudio = RadioUtils.getShort(msg, 14),
      rxSubAudio = RadioUtils.getShort(msg, 16),
      scan = (RadioUtils.getByte(msg, 18) & 0x80) != 0,
      txAtMaxPower = (RadioUtils.getByte(msg, 18) & 0x40) != 0,
      talkAround = (RadioUtils.getByte(msg, 18) & 0x20) != 0,
      bandwidth = (RadioUtils.getByte(msg, 18) & 0x10) != 0
          ? RadioBandwidthType.wide
          : RadioBandwidthType.narrow,
      preDeEmphBypass = (RadioUtils.getByte(msg, 18) & 0x08) != 0,
      sign = (RadioUtils.getByte(msg, 18) & 0x04) != 0,
      txAtMedPower = (RadioUtils.getByte(msg, 18) & 0x02) != 0,
      txDisable = (RadioUtils.getByte(msg, 18) & 0x01) != 0,
      fixedFreq = (RadioUtils.getByte(msg, 19) & 0x80) != 0,
      fixedBandwidth = (RadioUtils.getByte(msg, 19) & 0x40) != 0,
      fixedTxPower = (RadioUtils.getByte(msg, 19) & 0x20) != 0,
      mute = (RadioUtils.getByte(msg, 19) & 0x10) != 0,
      name = RadioUtils.decodeGbkTrimmed(msg, 20, 10);

  /// Frequency display in MHz with 3 decimal places
  String get frequencyDisplay {
    if (rxFreq == 0) return '';
    return (rxFreq / 1000000).toStringAsFixed(3);
  }

  /// A channel with no receive frequency is treated as unprogrammed, even if it
  /// carries a leftover name.
  bool get isConfigured => rxFreq > 0;

  /// Serialize channel info to bytes for writing to radio
  Uint8List toByteArray() {
    final r = Uint8List(25);
    r[0] = channelId;
    RadioUtils.setInt(r, 1, txFreq);
    r[1] = (r[1] & 0x3F) | ((txMod.index & 0x03) << 6);
    RadioUtils.setInt(r, 5, rxFreq);
    r[5] = (r[5] & 0x3F) | ((rxMod.index & 0x03) << 6);
    RadioUtils.setShort(r, 9, txSubAudio);
    RadioUtils.setShort(r, 11, rxSubAudio);

    r[13] =
        (scan ? 0x80 : 0) |
        (txAtMaxPower ? 0x40 : 0) |
        (talkAround ? 0x20 : 0) |
        (bandwidth == RadioBandwidthType.wide ? 0x10 : 0) |
        (preDeEmphBypass ? 0x08 : 0) |
        (sign ? 0x04 : 0) |
        (txAtMedPower ? 0x02 : 0) |
        (txDisable ? 0x01 : 0);

    r[14] =
        (fixedFreq ? 0x80 : 0) |
        (fixedBandwidth ? 0x40 : 0) |
        (fixedTxPower ? 0x20 : 0) |
        (mute ? 0x10 : 0);

    final nameBytes = RadioUtils.encodeGbkPadded(name, 10);
    for (int i = 0; i < 10; i++) {
      r[15 + i] = nameBytes[i];
    }

    return r;
  }

  Map<String, dynamic> toJson() => {
    'channelId': channelId,
    'name': name,
    'rxFreq': rxFreq,
    'txFreq': txFreq,
    'txSubAudio': txSubAudio,
    'rxSubAudio': rxSubAudio,
    'scan': scan,
    'txAtMaxPower': txAtMaxPower,
    'txAtMedPower': txAtMedPower,
    'talkAround': talkAround,
    'preDeEmphBypass': preDeEmphBypass,
    'sign': sign,
    'txDisable': txDisable,
    'mute': mute,
    'fixedFreq': fixedFreq,
    'fixedBandwidth': fixedBandwidth,
    'fixedTxPower': fixedTxPower,
    'txMod': txMod.index,
    'rxMod': rxMod.index,
    'bandwidth': bandwidth == RadioBandwidthType.wide ? 1 : 0,
  };
}

/// Parameters for FREQ_MODE_SET_PAR (35) — puts the radio into frequency (VFO)
/// mode and tunes explicit RX/TX frequencies plus sub-audio. This is the
/// command used to steer the VFO for satellite Doppler tracking (sent ~once a
/// second with freshly Doppler-corrected frequencies).
///
/// The 16-byte payload (all multi-byte fields big-endian):
///   0..3   RX (downlink) frequency in Hz; top 2 bits = modulation, low 30 = Hz
///   4..7   TX (uplink) frequency, same encoding
///   8..9   RX sub-audio (CTCSS/DCS) in units of 0.01 Hz (0 = none)
///   10..11 TX sub-audio, same units
///   12..13 status/mode flags (settles to 0 once in VFO mode)
///   14..15 constant channel step (0x61A8 = 25000) sent unchanged each update
class RadioFreqModePar {
  final int rxFreq;
  final int txFreq;
  final RadioModulationType rxMod;
  final RadioModulationType txMod;

  /// RX sub-audio (CTCSS/DCS) in units of 0.01 Hz; 0 = none.
  final int rxSubAudio;

  /// TX sub-audio (CTCSS/DCS) in units of 0.01 Hz; 0 = none.
  final int txSubAudio;

  /// Status/mode flags word; 0 once the radio has settled into VFO mode.
  final int flags;

  /// Constant channel step sent on every update (0x61A8 = 25000).
  final int step;

  const RadioFreqModePar({
    required this.rxFreq,
    required this.txFreq,
    this.rxMod = RadioModulationType.fm,
    this.txMod = RadioModulationType.fm,
    this.rxSubAudio = 0,
    this.txSubAudio = 0,
    this.flags = 0,
    this.step = 0x61A8,
  });

  /// The teardown payload: an all-zero FREQ_MODE_SET_PAR drops the radio out of
  /// frequency (VFO) mode and restores its normal channel state, ending a
  /// tracking session. The radio needs it sent twice (see Radio.stopFreqMode).
  const RadioFreqModePar.stop()
    : rxFreq = 0,
      txFreq = 0,
      rxMod = RadioModulationType.fm,
      txMod = RadioModulationType.fm,
      rxSubAudio = 0,
      txSubAudio = 0,
      flags = 0,
      step = 0;

  /// Serialize to the 16-byte FREQ_MODE_SET_PAR payload.
  Uint8List toByteArray() {
    final r = Uint8List(16);
    RadioUtils.setInt(r, 0, rxFreq & 0x3FFFFFFF);
    r[0] = (r[0] & 0x3F) | ((rxMod.index & 0x03) << 6);
    RadioUtils.setInt(r, 4, txFreq & 0x3FFFFFFF);
    r[4] = (r[4] & 0x3F) | ((txMod.index & 0x03) << 6);
    RadioUtils.setShort(r, 8, rxSubAudio);
    RadioUtils.setShort(r, 10, txSubAudio);
    RadioUtils.setShort(r, 12, flags);
    RadioUtils.setShort(r, 14, step);
    return r;
  }
}

/// Payload for SET_SATELLITE_INFO (77) — names the satellite being tracked and
/// carries the live look-angle the radio shows on its own screen. Sent
/// immediately before each [RadioFreqModePar] update during a pass.
///
/// The 30-byte payload is a 20-byte NUL-padded ASCII name followed by a 10-byte
/// tracking block of big-endian fields, confirmed by comparing the values sent
/// against the radio's on-screen readout:
///   20–21  azimuth   × 128 (uint16, degrees)
///   22–23  elevation × 256 (signed int16, degrees)
///   24–25  slant range / distance in km (uint16)
///   26–27  altitude in km (uint16)
///   28–29  seconds until the next pass (uint16) — the "Next Pass" countdown
class RadioSatelliteInfo {
  /// Satellite name (TLE line-0), truncated/padded to 20 bytes.
  final String name;

  /// Topocentric azimuth in degrees (0 = north, clockwise).
  final double azimuthDeg;

  /// Elevation above the horizon in degrees.
  final double elevationDeg;

  /// Slant range (distance) from the observer in kilometres.
  final double rangeKm;

  /// Satellite height above the ellipsoid in kilometres.
  final double altitudeKm;

  /// Seconds until the next pass (AOS), shown as the radio's "Next Pass"
  /// countdown. 0 when unknown.
  final int secondsToNextPass;

  const RadioSatelliteInfo({
    required this.name,
    required this.azimuthDeg,
    required this.elevationDeg,
    required this.rangeKm,
    required this.altitudeKm,
    required this.secondsToNextPass,
  });

  /// Serialize to the 30-byte SET_SATELLITE_INFO payload.
  Uint8List toByteArray() {
    final r = Uint8List(30);
    final nameBytes = RadioUtils.encodeUtf8Padded(name, 20);
    for (int i = 0; i < 20; i++) {
      r[i] = nameBytes[i];
    }
    // Azimuth in 1/128°, wrapped to [0, 360).
    final az = ((azimuthDeg % 360.0) * 128).round().clamp(0, 0xFFFF);
    RadioUtils.setShort(r, 20, az);
    // Elevation in 1/256° (signed).
    final el = (elevationDeg.clamp(-90.0, 90.0) * 256).round();
    RadioUtils.setShort(r, 22, el & 0xFFFF);
    // Slant range (distance) and altitude, both in km.
    RadioUtils.setShort(r, 24, rangeKm.round().clamp(0, 0xFFFF));
    RadioUtils.setShort(r, 26, altitudeKm.round().clamp(0, 0xFFFF));
    // Seconds until the next pass (the radio's "Next Pass" countdown).
    RadioUtils.setShort(r, 28, secondsToNextPass.clamp(0, 0xFFFF));
    return r;
  }
}

/// Radio position - GPS position information
class RadioPosition {
  final RadioCommandState status;
  final int latitudeRaw;
  final int longitudeRaw;
  final int altitude;
  final int speed;
  final int heading;
  final int timeRaw;
  final int accuracy;
  final double latitude;
  final double longitude;
  final DateTime timeUtc;
  final DateTime receivedTime;
  final bool locked;

  RadioPosition.fromBytes(Uint8List msg)
    : status = msg.length > 4
          ? RadioCommandState.values[msg[4]]
          : RadioCommandState.success,
      latitudeRaw =
          (RadioUtils.getByte(msg, 5) << 16) +
          (RadioUtils.getByte(msg, 6) << 8) +
          RadioUtils.getByte(msg, 7),
      longitudeRaw =
          (RadioUtils.getByte(msg, 8) << 16) +
          (RadioUtils.getByte(msg, 9) << 8) +
          RadioUtils.getByte(msg, 10),
      altitude =
          (RadioUtils.getByte(msg, 11) << 8) + RadioUtils.getByte(msg, 12),
      speed = (RadioUtils.getByte(msg, 13) << 8) + RadioUtils.getByte(msg, 14),
      heading =
          (RadioUtils.getByte(msg, 15) << 8) + RadioUtils.getByte(msg, 16),
      timeRaw =
          (RadioUtils.getByte(msg, 17) << 24) +
          (RadioUtils.getByte(msg, 18) << 16) +
          (RadioUtils.getByte(msg, 19) << 8) +
          RadioUtils.getByte(msg, 20),
      accuracy =
          (RadioUtils.getByte(msg, 21) << 8) + RadioUtils.getByte(msg, 22),
      latitude = _convertLatitude(
        (RadioUtils.getByte(msg, 5) << 16) +
            (RadioUtils.getByte(msg, 6) << 8) +
            RadioUtils.getByte(msg, 7),
      ),
      longitude = _convertLatitude(
        (RadioUtils.getByte(msg, 8) << 16) +
            (RadioUtils.getByte(msg, 9) << 8) +
            RadioUtils.getByte(msg, 10),
      ),
      timeUtc = msg.length > 17
          ? RadioUtils.unixTimeStampToDateTime(
              (RadioUtils.getByte(msg, 17) << 24) +
                  (RadioUtils.getByte(msg, 18) << 16) +
                  (RadioUtils.getByte(msg, 19) << 8) +
                  RadioUtils.getByte(msg, 20),
            )
          : DateTime.now().toUtc(),
      receivedTime = DateTime.now(),
      locked =
          msg.length > 4 &&
          RadioCommandState.values[msg[4]] == RadioCommandState.success;

  RadioPosition.fromCoordinates({
    required double lat,
    required double lon,
    double altitudeMetres = 0,
    double speedKnots = 0,
    double headingDegrees = 0,
    DateTime? utcTime,
  }) : status = RadioCommandState.success,
       latitude = lat,
       longitude = lon,
       latitudeRaw = (lat * 60.0 * 500.0).round(),
       longitudeRaw = (lon * 60.0 * 500.0).round(),
       altitude = altitudeMetres.round(),
       speed = speedKnots.round(),
       heading = headingDegrees.round(),
       timeRaw =
           ((utcTime ?? DateTime.now().toUtc()).millisecondsSinceEpoch ~/ 1000),
       timeUtc = utcTime ?? DateTime.now().toUtc(),
       receivedTime = DateTime.now(),
       accuracy = 0,
       locked = true;

  static double _convertLatitude(int latitudeRaw) {
    // Handle 24-bit two's complement. Dart ints are 64-bit, so OR-ing high
    // bits (as the 32-bit C# code does) would yield a large positive value
    // instead of a negative one. Subtract 2^24 when the sign bit is set.
    latitudeRaw &= 0x00FFFFFF;
    if ((latitudeRaw & 0x00800000) != 0) {
      latitudeRaw -= 0x01000000; // Sign extend (negative)
    }
    return latitudeRaw / 60.0 / 500.0;
  }

  bool isGpsLocked() {
    return locked &&
        status == RadioCommandState.success &&
        receivedTime.add(const Duration(seconds: 10)).isAfter(DateTime.now());
  }

  /// Serialize to 18-byte payload for SET_POSITION command
  Uint8List toByteArray() {
    return Uint8List.fromList([
      (latitudeRaw >> 16) & 0xFF,
      (latitudeRaw >> 8) & 0xFF,
      latitudeRaw & 0xFF,
      (longitudeRaw >> 16) & 0xFF,
      (longitudeRaw >> 8) & 0xFF,
      longitudeRaw & 0xFF,
      (altitude >> 8) & 0xFF,
      altitude & 0xFF,
      (speed >> 8) & 0xFF,
      speed & 0xFF,
      (heading >> 8) & 0xFF,
      heading & 0xFF,
      (timeRaw >> 24) & 0xFF,
      (timeRaw >> 16) & 0xFF,
      (timeRaw >> 8) & 0xFF,
      timeRaw & 0xFF,
      (accuracy >> 8) & 0xFF,
      accuracy & 0xFF,
    ]);
  }

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'altitude': altitude,
    'speed': speed,
    'heading': heading,
    'accuracy': accuracy,
    'locked': locked,
    'timestamp': timeUtc.toIso8601String(),
    'receivedTime': receivedTime.toIso8601String(),
  };
}

/// Radio BSS settings - beacon/location sharing settings
class RadioBssSettings {
  int maxFwdTimes;
  int timeToLive;
  bool pttReleaseSendLocation;
  bool pttReleaseSendIdInfo;
  bool pttReleaseSendBssUserId;
  bool shouldShareLocation;
  bool sendPwrVoltage;
  int packetFormat;
  bool allowPositionCheck;
  int aprsSsid;
  bool smartBeacon;
  int locationShareInterval;
  int bssUserIdLower;
  String pttReleaseIdInfo;
  String beaconMessage;
  String aprsSymbol;
  String aprsCallsign;

  RadioBssSettings.fromBytes(Uint8List msg)
    : maxFwdTimes = (RadioUtils.getByte(msg, 5) & 0xF0) >> 4,
      timeToLive = RadioUtils.getByte(msg, 5) & 0x0F,
      pttReleaseSendLocation = (RadioUtils.getByte(msg, 6) & 0x80) != 0,
      pttReleaseSendIdInfo = (RadioUtils.getByte(msg, 6) & 0x40) != 0,
      pttReleaseSendBssUserId = (RadioUtils.getByte(msg, 6) & 0x20) != 0,
      shouldShareLocation = (RadioUtils.getByte(msg, 6) & 0x10) != 0,
      sendPwrVoltage = (RadioUtils.getByte(msg, 6) & 0x08) != 0,
      packetFormat = (RadioUtils.getByte(msg, 6) & 0x04) >> 2,
      allowPositionCheck = (RadioUtils.getByte(msg, 6) & 0x02) != 0,
      aprsSsid = (RadioUtils.getByte(msg, 7) & 0xF0) >> 4,
      smartBeacon = (RadioUtils.getByte(msg, 7) & 0x08) != 0,
      locationShareInterval = RadioUtils.getByte(msg, 8) * 10,
      bssUserIdLower = _getInt32LESafe(msg, 9),
      pttReleaseIdInfo = RadioUtils.decodeUtf8Trimmed(msg, 13, 12),
      beaconMessage = RadioUtils.decodeUtf8Trimmed(msg, 25, 18),
      aprsSymbol = RadioUtils.decodeUtf8Trimmed(msg, 43, 2),
      aprsCallsign = RadioUtils.decodeUtf8Trimmed(msg, 45, 6);

  static int _getInt32LESafe(Uint8List data, int offset) {
    if (offset + 3 >= data.length) return 0;
    return data[offset] |
        (data[offset + 1] << 8) |
        (data[offset + 2] << 16) |
        (data[offset + 3] << 24);
  }

  static void _setInt32LE(Uint8List data, int offset, int value) {
    data[offset] = value & 0xFF;
    data[offset + 1] = (value >> 8) & 0xFF;
    data[offset + 2] = (value >> 16) & 0xFF;
    data[offset + 3] = (value >> 24) & 0xFF;
  }

  Uint8List toByteArray() {
    final msg = Uint8List(46);

    msg[0] = ((maxFwdTimes << 4) | (timeToLive & 0x0F));
    msg[1] =
        (pttReleaseSendLocation ? 0x80 : 0) |
        (pttReleaseSendIdInfo ? 0x40 : 0) |
        (pttReleaseSendBssUserId ? 0x20 : 0) |
        (shouldShareLocation ? 0x10 : 0) |
        (sendPwrVoltage ? 0x08 : 0) |
        ((packetFormat & 0x01) << 2) |
        (allowPositionCheck ? 0x02 : 0);
    msg[2] = ((aprsSsid & 0x0F) << 4) | (smartBeacon ? 0x08 : 0);
    msg[3] = (locationShareInterval ~/ 10);
    _setInt32LE(msg, 4, bssUserIdLower);

    final idInfoBytes = RadioUtils.encodeUtf8Padded(pttReleaseIdInfo, 12);
    for (int i = 0; i < 12; i++) {
      msg[8 + i] = idInfoBytes[i];
    }

    final beaconBytes = RadioUtils.encodeUtf8Padded(beaconMessage, 18);
    for (int i = 0; i < 18; i++) {
      msg[20 + i] = beaconBytes[i];
    }

    final symbolBytes = RadioUtils.encodeUtf8Padded(aprsSymbol, 2);
    msg[38] = symbolBytes[0];
    msg[39] = symbolBytes[1];

    final callsignBytes = RadioUtils.encodeUtf8Padded(aprsCallsign, 6);
    for (int i = 0; i < 6; i++) {
      msg[40 + i] = callsignBytes[i];
    }

    return msg;
  }

  Map<String, dynamic> toJson() => {
    'maxFwdTimes': maxFwdTimes,
    'timeToLive': timeToLive,
    'pttReleaseSendLocation': pttReleaseSendLocation,
    'pttReleaseSendIdInfo': pttReleaseSendIdInfo,
    'pttReleaseSendBssUserId': pttReleaseSendBssUserId,
    'shouldShareLocation': shouldShareLocation,
    'sendPwrVoltage': sendPwrVoltage,
    'packetFormat': packetFormat,
    'allowPositionCheck': allowPositionCheck,
    'aprsSsid': aprsSsid,
    'smartBeacon': smartBeacon,
    'locationShareInterval': locationShareInterval,
    'bssUserIdLower': bssUserIdLower,
    'pttReleaseIdInfo': pttReleaseIdInfo,
    'aprsCallsign': aprsCallsign,
    'aprsSymbol': aprsSymbol,
    'beaconMessage': beaconMessage,
  };

  /// Generative constructor used by [RadioBssSettings.fromJson] to rebuild a
  /// complete settings object from a previously serialized [toJson] map.
  RadioBssSettings._({
    required this.maxFwdTimes,
    required this.timeToLive,
    required this.pttReleaseSendLocation,
    required this.pttReleaseSendIdInfo,
    required this.pttReleaseSendBssUserId,
    required this.shouldShareLocation,
    required this.sendPwrVoltage,
    required this.packetFormat,
    required this.allowPositionCheck,
    required this.aprsSsid,
    required this.smartBeacon,
    required this.locationShareInterval,
    required this.bssUserIdLower,
    required this.pttReleaseIdInfo,
    required this.beaconMessage,
    required this.aprsSymbol,
    required this.aprsCallsign,
  });

  /// Rebuilds a [RadioBssSettings] from a [toJson] map. All fields are restored
  /// so the object round-trips losslessly and unchanged values are preserved
  /// when only a few fields are edited before writing back to the radio.
  factory RadioBssSettings.fromJson(Map<String, dynamic> json) {
    return RadioBssSettings._(
      maxFwdTimes: json['maxFwdTimes'] as int? ?? 0,
      timeToLive: json['timeToLive'] as int? ?? 0,
      pttReleaseSendLocation: json['pttReleaseSendLocation'] as bool? ?? false,
      pttReleaseSendIdInfo: json['pttReleaseSendIdInfo'] as bool? ?? false,
      pttReleaseSendBssUserId:
          json['pttReleaseSendBssUserId'] as bool? ?? false,
      shouldShareLocation: json['shouldShareLocation'] as bool? ?? false,
      sendPwrVoltage: json['sendPwrVoltage'] as bool? ?? false,
      packetFormat: json['packetFormat'] as int? ?? 0,
      allowPositionCheck: json['allowPositionCheck'] as bool? ?? false,
      aprsSsid: json['aprsSsid'] as int? ?? 0,
      smartBeacon: json['smartBeacon'] as bool? ?? false,
      locationShareInterval: json['locationShareInterval'] as int? ?? 0,
      bssUserIdLower: json['bssUserIdLower'] as int? ?? 0,
      pttReleaseIdInfo: json['pttReleaseIdInfo'] as String? ?? '',
      beaconMessage: json['beaconMessage'] as String? ?? '',
      aprsSymbol: json['aprsSymbol'] as String? ?? '',
      aprsCallsign: json['aprsCallsign'] as String? ?? '',
    );
  }
}

/// Lock usage for app-driven FM satellite tracking (voice/repeater birds).
const String kSatelliteLockUsage = 'Satellite';

/// Lock usage for app-driven APRS/packet digipeater satellites. Behaves like
/// [kSatelliteLockUsage] (VFO steered directly via FREQ_MODE_SET_PAR) but is a
/// distinct lock so the app can tell the two tracking modes apart.
const String kAprsSatLockUsage = 'APRSSat';

/// Lock usages that put the radio into app-driven satellite tracking, where the
/// VFO is steered directly via FREQ_MODE_SET_PAR instead of a stored channel.
const Set<String> kSatelliteLockUsages = {
  kSatelliteLockUsage,
  kAprsSatLockUsage,
};

/// Lock usage held while the radio's own Audio Relay setting
/// ([RadioSettings.autoRelayEn]) is on. The radio re-transmits what it
/// receives, so it is unavailable for anything else. The lock follows the
/// setting and is only released by turning Audio Relay off.
const String kAudioRelayLockUsage = 'Audio Relay';

/// Lock usage for hosting an AllStarLink node: the radio is dedicated to
/// relaying audio between RF and the AllStarLink network.
const String kAllStarNodeLockUsage = 'AllStarLink';

/// Channel id to transmit on while locked in a satellite usage. The radio is in
/// frequency (VFO) mode—steered by FREQ_MODE_SET_PAR—rather than on a stored
/// channel, and it reports/uses this VFO as channel 254. Transmitting on 254
/// keeps data frames on the satellite uplink instead of a memory channel (0).
const int kSatelliteTransmitChannelId = 254;

/// The keypad "any frequency" (VFO) mode, entered by holding `*` on the radio,
/// selects a hidden memory slot past the regular channel table as channel A
/// (observed: 252). The slot holds the typed frequency, modulation and
/// bandwidth, is pushed via htChChanged and can be read with READ_RF_CH. Ids
/// from the radio's channel count up to (but excluding) 254 are such VFO slots.
const int kVfoChannelIdLimit = 254;

/// True when [channelId] is a keypad VFO memory slot rather than a regular
/// channel, given the radio's regular [channelCount].
bool isVfoChannelId(int channelId, int channelCount) =>
    channelCount > 0 &&
    channelId >= channelCount &&
    channelId < kVfoChannelIdLimit;

/// Slot the radio uses for keypad VFO mode on channel A (see
/// [isVfoChannelId]). HTCommander enters the mode by tuning this slot and
/// selecting it as channel A.
const int kKeypadVfoChannelId = 252;

/// A tunable band reported by READ_FREQ_RANGE. [mod] is the band capability:
/// 0 = FM RX, 1 = AM RX, 2 = FM TX/RX.
class RadioFreqBand {
  final int lowHz;
  final int highHz;
  final int mod;

  const RadioFreqBand(this.lowHz, this.highHz, this.mod);

  bool contains(int hz) => hz >= lowHz && hz <= highHz;

  /// AM is only valid in AM RX bands; FM in FM RX or FM TX/RX bands.
  bool supports(RadioModulationType m) =>
      m == RadioModulationType.am ? mod == 1 : (mod == 0 || mod == 2);
}

/// Limits used until the radio reports its bands (same as the channel editor).
const List<RadioFreqBand> kDefaultFreqBands = [
  RadioFreqBand(108000000, 136000000, 1),
  RadioFreqBand(136000000, 174000000, 2),
  RadioFreqBand(300000000, 550000000, 0),
];

/// Parses the broker `FreqRanges` value (list of `{lowHz, highHz, mod}` maps).
List<RadioFreqBand> parseFreqBands(Object? data) {
  if (data is! List) return const [];
  final out = <RadioFreqBand>[];
  for (final e in data) {
    if (e is! Map) continue;
    final low = (e['lowHz'] as num?)?.toInt();
    final high = (e['highHz'] as num?)?.toInt();
    if (low == null || high == null) continue;
    out.add(RadioFreqBand(low, high, (e['mod'] as num?)?.toInt() ?? 0));
  }
  return out;
}

/// The bands valid for modulation [m], falling back to [kDefaultFreqBands]
/// when the radio has not reported any.
List<RadioFreqBand> freqBandsFor(
  List<RadioFreqBand> bands,
  RadioModulationType m,
) => (bands.isEmpty ? kDefaultFreqBands : bands)
    .where((b) => b.supports(m))
    .toList();

/// True when [hz] lies within one of the radio's bands for modulation [m].
bool isFreqAllowed(List<RadioFreqBand> bands, int hz, RadioModulationType m) =>
    hz > 0 && freqBandsFor(bands, m).any((b) => b.contains(hz));

/// Radio lock state - for exclusive operations
class RadioLockState {
  bool isLocked;
  String? usage;
  int lockId;
  int regionId;
  int channelId;

  /// Modem override applied for the duration of the lock (e.g. 'Hardware',
  /// 'AFSK1200', 'PSK2400', 'XARA'). `null` means no override: the global
  /// software modem setting is used.
  String? modem;
  bool? xaraWide;

  RadioLockState({
    this.isLocked = false,
    this.usage,
    this.lockId = 0,
    this.regionId = -1,
    this.channelId = -1,
    this.modem,
    this.xaraWide,
  });

  Map<String, dynamic> toJson() => {
    'isLocked': isLocked,
    'usage': usage,
    'lockId': lockId,
    'regionId': regionId,
    'channelId': channelId,
    'modem': modem,
    'xaraWide': xaraWide,
  };

  factory RadioLockState.fromJson(Map<String, dynamic> json) {
    return RadioLockState(
      isLocked: json['isLocked'] as bool? ?? json['IsLocked'] as bool? ?? false,
      usage: json['usage'] as String? ?? json['Usage'] as String?,
      lockId: json['lockId'] as int? ?? 0,
      regionId: json['regionId'] as int? ?? json['RegionId'] as int? ?? -1,
      channelId: json['channelId'] as int? ?? json['ChannelId'] as int? ?? -1,
      modem: json['modem'] as String? ?? json['Modem'] as String?,
      xaraWide: json['xaraWide'] as bool? ?? json['XaraWide'] as bool?,
    );
  }
}

/// Compatible device info for Bluetooth scanning
class CompatibleDevice {
  final String name;
  final String mac;

  CompatibleDevice(this.name, this.mac);
}
