/// Station / contact data model ported from the C# `StationInfoClass`.
///
/// Stations are persisted on DataBroker device 0 under the `Stations` key as a
/// `List<Map<String, dynamic>>` so they survive across sessions and can be read
/// by the APRS handler for authentication lookups.
library;

import '../utils/modem_setting.dart';

/// Station type. The integer index matches the C# `StationInfoClass.StationTypes`
/// enum so serialized values stay compatible. New values are appended so the
/// stored index of existing types never changes.
enum StationType {
  generic, // 0
  aprs, // 1
  terminal, // 2
  bbs, // 3
  winlink, // 4
  torrent, // 5
  agwpe, // 6
  sms, // 7 - SMS / phone number contact
  email, // 8 - email contact
  meshCore, // 9 - MeshCore user; [StationInfo.callsign] holds the 64-hex public key
}

/// Terminal protocol. Existing integer indices match the C#
/// `StationInfoClass.TerminalProtocols` enum; new protocols are appended.
enum TerminalProtocol {
  rawX25, // 0
  aprs, // 1
  rawX25Compress, // 2
  x25Session, // 3
  xaraNarrow, // 4
  xaraWide, // 5
  vardeFm, // 6
  data2gFm; // 7

  bool get isXara => this == xaraNarrow || this == xaraWide;
  bool get isVardeFm => this == vardeFm;
  bool get isData2gFm => this == data2gFm;
}

/// A configured station / contact.
class StationInfo {
  String callsign;
  String name;
  String description;
  StationType stationType;
  String aprsRoute;
  TerminalProtocol terminalProtocol;
  String channel;
  int frequencyHz;

  /// Name of the radio region the [channel] belongs to. Empty when unknown
  /// (older contacts or free-text channels). Used to switch the radio to the
  /// correct region before a Terminal / Winlink connection.
  String channelRegion;

  /// Alias for contacts created before the frequency field was named in Hz.
  int get frequency => frequencyHz;
  set frequency(int value) => frequencyHz = value;
  String ax25Destination;

  /// Optional AX.25 digipeater path used when opening a connected-mode session
  /// (Terminal / Winlink) with this contact. Comma-separated list of up to 8
  /// hops, e.g. `RELAY-1,WIDE1-1`. Empty when the station is directly reachable.
  String ax25Path;
  bool waitForConnection;
  String? authPassword;

  /// Modem to use for Terminal / Winlink sessions with this contact.
  ///
  /// `'Hardware'` (the default) uses the radio's built-in AFSK 1200 TNC. The
  /// other values (`'AFSK1200'`, `'PSK2400'`, `'XARA'`, `'VardeFM'`,
  /// `'Data2GFM'`) select one of the software modem modes, which is only
  /// available on platforms that support the audio channel (not web or iOS).
  /// XARA Narrow / Wide, VardeFM and Data2G FM are selected by
  /// [terminalProtocol], not this field.
  /// The legacy Winlink modem value `'XARA'` is accepted for older contacts.
  String modem;

  /// Name of a chosen built-in avatar logo (see `contact_avatar.dart`), or null
  /// to fall back to an automatic service icon / initials.
  String? avatarIcon;

  /// Base64-encoded 64x64 PNG of a custom avatar image, or null when none. When
  /// set it takes precedence over [avatarIcon] and the initials.
  String? avatarImage;

  StationInfo({
    this.callsign = '',
    this.name = '',
    this.description = '',
    this.stationType = StationType.generic,
    this.aprsRoute = '',
    this.terminalProtocol = TerminalProtocol.x25Session,
    this.channel = '',
    int? frequencyHz,
    this.channelRegion = '',
    int frequency = 0,
    this.ax25Destination = '',
    this.ax25Path = '',
    this.waitForConnection = false,
    this.authPassword,
    this.modem = 'Hardware',
    this.avatarIcon,
    this.avatarImage,
  }) : frequencyHz = frequencyHz ?? frequency;

  /// Callsign with a trailing `-0` SSID removed (matches C# `CallsignNoZero`).
  String get callsignNoZero {
    if (callsign.endsWith('-0')) {
      return callsign.substring(0, callsign.length - 2);
    }
    return callsign;
  }

  StationInfo copyWith({
    String? callsign,
    String? name,
    String? description,
    StationType? stationType,
    String? aprsRoute,
    TerminalProtocol? terminalProtocol,
    String? channel,
    int? frequencyHz,
    String? channelRegion,
    int? frequency,
    String? ax25Destination,
    String? ax25Path,
    bool? waitForConnection,
    String? authPassword,
    String? modem,
    String? avatarIcon,
    String? avatarImage,
  }) {
    return StationInfo(
      callsign: callsign ?? this.callsign,
      name: name ?? this.name,
      description: description ?? this.description,
      stationType: stationType ?? this.stationType,
      aprsRoute: aprsRoute ?? this.aprsRoute,
      terminalProtocol: terminalProtocol ?? this.terminalProtocol,
      channel: channel ?? this.channel,
      frequencyHz: frequencyHz ?? frequency ?? this.frequencyHz,
      channelRegion: channelRegion ?? this.channelRegion,
      frequency: frequency ?? this.frequency,
      ax25Destination: ax25Destination ?? this.ax25Destination,
      ax25Path: ax25Path ?? this.ax25Path,
      waitForConnection: waitForConnection ?? this.waitForConnection,
      authPassword: authPassword ?? this.authPassword,
      modem: modem ?? this.modem,
      avatarIcon: avatarIcon ?? this.avatarIcon,
      avatarImage: avatarImage ?? this.avatarImage,
    );
  }

  /// Serializes to a DataBroker JSON map. Keys match the C# property names so
  /// the value is readable by [AprsStationInfo] and the export format.
  Map<String, dynamic> toJson() {
    return {
      'Callsign': callsign,
      'Name': name,
      'Description': description,
      'StationType': stationType.index,
      'APRSRoute': aprsRoute,
      'TerminalProtocol': terminalProtocol.index,
      'Channel': channel,
      'FrequencyHz': frequencyHz,
      'ChannelRegion': channelRegion,
      'Frequency': frequency,
      'AX25Destination': ax25Destination,
      'AX25Path': ax25Path,
      'WaitForConnection': waitForConnection,
      'AuthPassword': authPassword,
      'Modem': modem,
      'AvatarIcon': avatarIcon,
      'AvatarImage': avatarImage,
    };
  }

  /// Builds a station from a DataBroker JSON map. Accepts a few key spellings
  /// for resilience.
  static StationInfo fromJson(Map<String, dynamic> json) {
    StationType parseType(Object? raw) {
      if (raw is int) {
        if (raw >= 0 && raw < StationType.values.length) {
          return StationType.values[raw];
        }
        return StationType.generic;
      }
      final s = raw?.toString().toLowerCase() ?? '';
      final asInt = int.tryParse(s);
      if (asInt != null && asInt >= 0 && asInt < StationType.values.length) {
        return StationType.values[asInt];
      }
      for (final t in StationType.values) {
        if (t.name == s) return t;
      }
      return StationType.generic;
    }

    TerminalProtocol parseProtocol(Object? raw) {
      if (raw is int) {
        if (raw >= 0 && raw < TerminalProtocol.values.length) {
          return TerminalProtocol.values[raw];
        }
        return TerminalProtocol.x25Session;
      }
      final asInt = int.tryParse(raw?.toString() ?? '');
      if (asInt != null &&
          asInt >= 0 &&
          asInt < TerminalProtocol.values.length) {
        return TerminalProtocol.values[asInt];
      }
      return TerminalProtocol.x25Session;
    }

    final pwd =
        (json['AuthPassword'] ?? json['authPassword'] ?? json['password'])
            ?.toString();

    return StationInfo(
      callsign: (json['Callsign'] ?? json['callsign'] ?? json['CallSign'] ?? '')
          .toString(),
      name: (json['Name'] ?? json['name'] ?? '').toString(),
      description: (json['Description'] ?? json['description'] ?? '')
          .toString(),
      stationType: parseType(json['StationType'] ?? json['stationType']),
      aprsRoute: (json['APRSRoute'] ?? json['aprsRoute'] ?? '').toString(),
      terminalProtocol: parseProtocol(
        json['TerminalProtocol'] ?? json['terminalProtocol'],
      ),
      channel: (json['Channel'] ?? json['channel'] ?? '').toString(),
      frequencyHz: _parseFrequency(
        json['FrequencyHz'] ??
            json['frequencyHz'] ??
            json['Frequency'] ??
            json['frequency'],
      ),
      channelRegion: (json['ChannelRegion'] ?? json['channelRegion'] ?? '')
          .toString(),
      frequency: _parseFrequency(json['Frequency'] ?? json['frequency']),
      ax25Destination:
          (json['AX25Destination'] ?? json['ax25Destination'] ?? '').toString(),
      ax25Path: (json['AX25Path'] ?? json['ax25Path'] ?? '').toString(),
      waitForConnection:
          (json['WaitForConnection'] ?? json['waitForConnection']) == true,
      authPassword: (pwd != null && pwd.isNotEmpty && pwd != 'null')
          ? pwd
          : null,
      modem: _parseModem(json['Modem'] ?? json['modem']),
      avatarIcon: _nonEmptyOrNull(json['AvatarIcon'] ?? json['avatarIcon']),
      avatarImage: _nonEmptyOrNull(json['AvatarImage'] ?? json['avatarImage']),
    );
  }

  /// Returns the trimmed string value, or null when empty/absent/'null'.
  static String? _nonEmptyOrNull(Object? raw) {
    final s = raw?.toString() ?? '';
    return (s.isEmpty || s == 'null') ? null : s;
  }

  /// Parses a stored frequency in Hz; anything invalid or negative is 0.
  static int _parseFrequency(Object? raw) {
    final v = raw is num ? raw.toInt() : int.tryParse(raw?.toString() ?? '');
    return (v == null || v < 0) ? 0 : v;
  }

  /// Normalizes a stored modem value, defaulting to `'Hardware'`.
  static String _parseModem(Object? raw) {
    final s = raw?.toString() ?? '';
    switch (normalizeModemSetting(s).toUpperCase()) {
      case 'AFSK1200':
        return 'AFSK1200';
      case 'PSK2400':
        return 'PSK2400';
      case 'XARA':
        return 'XARA';
      default:
        return 'Hardware';
    }
  }

  /// Serializes a list of stations to the plain-text address-book format used
  /// by the C# import/export (`Serialize`).
  static String serializeList(List<StationInfo> stations) {
    final sb = StringBuffer();
    for (final station in stations) {
      sb.writeln('Station:');
      sb.writeln('Callsign=${station.callsign}');
      sb.writeln('Name=${station.name}');
      sb.writeln('Description=${station.description}');
      sb.writeln('StationType=${station.stationType.index}');
      sb.writeln('APRSRoute=${station.aprsRoute}');
      sb.writeln('TerminalProtocol=${station.terminalProtocol.index}');
      sb.writeln('Channel=${station.channel}');
      sb.writeln('FrequencyHz=${station.frequencyHz}');
      sb.writeln('ChannelRegion=${station.channelRegion}');
      sb.writeln('Frequency=${station.frequency}');
      sb.writeln('AX25Destination=${station.ax25Destination}');
      sb.writeln('AX25Path=${station.ax25Path}');
      sb.writeln('AuthPassword=${station.authPassword ?? ''}');
      sb.writeln('Modem=${station.modem}');
      sb.writeln('AvatarIcon=${station.avatarIcon ?? ''}');
      sb.writeln('AvatarImage=${station.avatarImage ?? ''}');
      sb.writeln();
    }
    return sb.toString();
  }

  /// Parses the plain-text address-book format into a list of stations.
  static List<StationInfo> deserializeList(String data) {
    final stations = <StationInfo>[];
    StationInfo? current;

    final lines = data.split(RegExp(r'[\r\n]+'));
    for (final raw in lines) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      if (line == 'Station:') {
        if (current != null) stations.add(current);
        current = StationInfo();
      } else if (current != null) {
        final idx = line.indexOf('=');
        if (idx <= 0) continue;
        final key = line.substring(0, idx).trim();
        final value = line.substring(idx + 1).trim();
        switch (key) {
          case 'Callsign':
            current.callsign = value;
            break;
          case 'Name':
            current.name = value;
            break;
          case 'Description':
            current.description = value;
            break;
          case 'StationType':
            final i = int.tryParse(value) ?? 0;
            current.stationType = (i >= 0 && i < StationType.values.length)
                ? StationType.values[i]
                : StationType.generic;
            break;
          case 'APRSRoute':
            current.aprsRoute = value;
            break;
          case 'TerminalProtocol':
            final i = int.tryParse(value) ?? 3;
            current.terminalProtocol =
                (i >= 0 && i < TerminalProtocol.values.length)
                ? TerminalProtocol.values[i]
                : TerminalProtocol.x25Session;
            break;
          case 'Channel':
            current.channel = value;
            break;
          case 'FrequencyHz':
            current.frequencyHz = int.tryParse(value) ?? 0;
            break;
          case 'ChannelRegion':
            current.channelRegion = value;
            break;
          case 'Frequency':
            current.frequency = _parseFrequency(value);
            break;
          case 'AX25Destination':
            current.ax25Destination = value;
            break;
          case 'AX25Path':
            current.ax25Path = value;
            break;
          case 'AuthPassword':
            current.authPassword = value.isEmpty ? null : value;
            break;
          case 'Modem':
            current.modem = _parseModem(value);
            break;
          case 'AvatarIcon':
            current.avatarIcon = value.isEmpty ? null : value;
            break;
          case 'AvatarImage':
            current.avatarImage = value.isEmpty ? null : value;
            break;
        }
      }
    }
    if (current != null) stations.add(current);
    return stations;
  }
}
