import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pointycastle/api.dart';
import 'package:pointycastle/block/aes.dart';

import 'meshcore_protocol.dart';

class MeshCoreRoute {
  final String mode;
  final int width;
  final Uint8List bytes;

  MeshCoreRoute(this.mode, this.width, this.bytes);

  factory MeshCoreRoute.fromJson(Map map) {
    final mode = map['mode'];
    final width = map['width'] ?? 1;
    if (mode is! String ||
        !['auto', 'flood', 'direct', 'manual'].contains(mode) ||
        width is! int ||
        width < 1 ||
        width > 3) {
      throw const FormatException('Invalid routing mode or hash width');
    }
    final bytes = hexToBytes('${map['path'] ?? ''}');
    if ((mode == 'manual' &&
            (bytes.isEmpty ||
                bytes.length % width != 0 ||
                bytes.length > 64 ||
                bytes.length ~/ width > 63)) ||
        (mode != 'manual' && bytes.isNotEmpty)) {
      throw const FormatException('Invalid route path');
    }
    return MeshCoreRoute(mode, mode == 'manual' ? width : 1, bytes);
  }

  int get packedLength => mode == 'flood'
      ? 0xff
      : mode == 'direct'
      ? 0
      : ((width - 1) << 6) | (bytes.length ~/ width);

  Map<String, dynamic> toJson() => {
    'mode': mode,
    'width': width,
    'path': bytesToHex(bytes),
  };

  MeshCoreContact apply(MeshCoreContact contact) => MeshCoreContact.fromJson({
    ...contact.toJson(),
    'pathLen': packedLength,
    'pathBytes': bytes.toList(),
  });
}

Map<String, num> parseMeshCoreStats(Uint8List frame, int type) {
  if (frame.length < 2 || frame[0] != MeshCoreResp.stats || frame[1] != type) {
    throw const FormatException('Invalid statistics response');
  }
  final data = ByteData.sublistView(frame);
  if (type == 0 && frame.length >= 8) {
    return {
      'batteryMv': data.getUint16(2, Endian.little),
      'uptimeSeconds': data.getUint32(4, Endian.little),
      if (frame.length >= 10) 'errorFlags': data.getUint16(8, Endian.little),
      if (frame.length >= 11) 'outboundQueue': frame[10],
    };
  }
  if (type == 1 && frame.length >= 14) {
    return {
      'noiseDbm': data.getInt16(2, Endian.little),
      'rssiDbm': data.getInt8(4),
      'snrDb': data.getInt8(5) / 4,
      'txAirSeconds': data.getUint32(6, Endian.little),
      'rxAirSeconds': data.getUint32(10, Endian.little),
    };
  }
  if (type == 2 && frame.length >= 26) {
    const names = [
      'packetsRx',
      'packetsTx',
      'floodTx',
      'directTx',
      'floodRx',
      'directRx',
    ];
    return {
      for (var i = 0; i < names.length; i++)
        names[i]: data.getUint32(2 + i * 4, Endian.little),
      if (frame.length >= 30) 'rxErrors': data.getUint32(26, Endian.little),
    };
  }
  throw const FormatException('Truncated or unsupported statistics response');
}

List<Map<String, dynamic>> parseMeshCoreTelemetry(Uint8List bytes) {
  final result = <Map<String, dynamic>>[];
  final data = ByteData.sublistView(bytes);
  var offset = 0;
  const formats = <int, (int, double, bool, String)>{
    0: (1, 1, false, ''),
    1: (1, 1, false, ''),
    2: (2, 100, true, ''),
    3: (2, 100, true, ''),
    100: (4, 1, false, ''),
    101: (2, 1, false, 'lux'),
    102: (1, 1, false, ''),
    103: (2, 10, true, 'C'),
    104: (1, 2, false, '%'),
    115: (2, 10, false, 'hPa'),
    116: (2, 100, false, 'V'),
    117: (2, 1000, false, 'A'),
    118: (4, 1, false, 'Hz'),
    120: (1, 1, false, '%'),
    121: (2, 1, true, 'm'),
    125: (2, 1, false, 'ppm'),
    128: (2, 1, false, 'W'),
    130: (4, 1000, false, 'm'),
    131: (4, 1000, false, 'kWh'),
    132: (2, 1, false, 'deg'),
    133: (4, 1, false, 's'),
    142: (1, 1, false, ''),
  };
  while (offset < bytes.length) {
    if (bytes.length - offset < 2) {
      throw const FormatException('Truncated telemetry header');
    }
    final channel = bytes[offset++];
    final type = bytes[offset++];
    if (channel == 0 && type == 0 && bytes.skip(offset).every((b) => b == 0)) {
      break;
    }
    final format = formats[type];
    if (format == null) {
      final size = switch (type) {
        113 || 134 => 6,
        135 => 3,
        136 => 9,
        _ => 0,
      };
      if (size == 0) throw FormatException('Unsupported telemetry type $type');
      if (bytes.length - offset < size) {
        throw const FormatException('Truncated telemetry value');
      }
      final values = <num>[];
      if (type == 136) {
        for (var i = 0; i < 3; i++) {
          var value =
              (bytes[offset] << 16) |
              (bytes[offset + 1] << 8) |
              bytes[offset + 2];
          if (value & 0x800000 != 0) value -= 0x1000000;
          values.add(value / (i == 2 ? 100 : 10000));
          offset += 3;
        }
      } else if (type == 135) {
        values.addAll(bytes.sublist(offset, offset + 3));
        offset += 3;
      } else {
        for (var i = 0; i < 3; i++) {
          values.add(
            data.getInt16(offset, Endian.big) / (type == 113 ? 1000 : 100),
          );
          offset += 2;
        }
      }
      result.add({
        'channel': channel,
        'type': type,
        'value': values,
        'unit': type == 136 ? 'lat/lon/m' : '',
      });
      continue;
    }
    final (size, scale, signed, unit) = format;
    if (bytes.length - offset < size) {
      throw const FormatException('Truncated telemetry value');
    }
    final num value = switch (size) {
      1 => bytes[offset],
      2 =>
        signed
            ? data.getInt16(offset, Endian.big)
            : data.getUint16(offset, Endian.big),
      _ => data.getUint32(offset, Endian.big),
    };
    offset += size;
    result.add({
      'channel': channel,
      'type': type,
      'value': value / scale,
      'unit': unit,
    });
  }
  return result;
}

class MeshCorePacket {
  final Uint8List frame;
  final int routeType;
  final int width;
  final int hops;
  final Uint8List path;
  final Uint8List payload;

  MeshCorePacket._(
    this.frame,
    this.routeType,
    this.width,
    this.hops,
    this.path,
    this.payload,
  );

  int get payloadType => (frame[3] >> 2) & 15;
  int get version => frame[3] >> 6;
  bool get isFlood => routeType == 0 || routeType == 1;
  bool get isScoped => routeType == 0 || routeType == 3;
  int? get transportCode => isScoped ? frame[4] | (frame[5] << 8) : null;
  String get fingerprint => payloadFingerprint(payloadType, payload);

  static String payloadFingerprint(int type, List<int> payload) =>
      bytesToHex(sha256.convert([type, ...payload]).bytes);

  factory MeshCorePacket.parse(Uint8List frame) {
    if (frame.length < 5 || frame[0] != MeshCorePush.logRxData) {
      throw const FormatException('Truncated received packet');
    }
    final header = frame[3];
    final routeType = header & 3;
    var offset = (routeType == 0 || routeType == 3) ? 8 : 4;
    if (offset >= frame.length) {
      throw const FormatException('Truncated packet transport header');
    }
    final packed = frame[offset++];
    final width = (packed >> 6) + 1;
    final hops = packed & 63;
    final length = hops * width;
    if (packed == 0xff ||
        width > 3 ||
        length > 64 ||
        frame.length - offset < length) {
      throw const FormatException('Invalid received packet path');
    }
    final path = Uint8List.sublistView(frame, offset, offset + length);
    offset += length;
    return MeshCorePacket._(
      frame,
      routeType,
      width,
      hops,
      path,
      Uint8List.sublistView(frame, offset),
    );
  }

  Map<String, dynamic> toJson() => {
    'snrDb': ByteData.sublistView(frame).getInt8(1) / 4,
    'rssiDbm': ByteData.sublistView(frame).getInt8(2),
    'routeType': routeType,
    'payloadType': payloadType,
    'version': version,
    'width': width,
    'hops': hops,
    if (transportCode != null)
      'transportCode': transportCode!.toRadixString(16).padLeft(4, '0'),
    'path': bytesToHex(path),
    'payloadBytes': payload.length,
    'raw': bytesToHex(frame),
  };
}

Map<String, dynamic> decodeMeshCorePacket(Uint8List frame) =>
    MeshCorePacket.parse(frame).toJson();

class MeshCoreDecodedChannelPayload {
  final int timestamp;
  final String text;

  const MeshCoreDecodedChannelPayload(this.timestamp, this.text);
}

MeshCoreDecodedChannelPayload? decodeMeshCoreGroupPayload(
  Uint8List secret,
  Uint8List payload,
) {
  if (secret.length != MeshCoreConst.channelSecretSize ||
      payload.length < 19 ||
      payload[0] != sha256.convert(secret).bytes.first) {
    return null;
  }
  final encrypted = Uint8List.sublistView(payload, 3);
  if (encrypted.length % 16 != 0) return null;
  final macKey = Uint8List(32)..setRange(0, 16, secret);
  final mac = Hmac(sha256, macKey).convert(encrypted).bytes;
  if (payload[1] != mac[0] || payload[2] != mac[1]) return null;

  final plain = Uint8List(encrypted.length);
  final cipher = AESEngine()..init(false, KeyParameter(secret));
  for (var offset = 0; offset < encrypted.length; offset += 16) {
    cipher.processBlock(encrypted, offset, plain, offset);
  }
  final timestamp = ByteData.sublistView(plain).getUint32(0, Endian.little);
  final end = plain.indexOf(0, 5);
  try {
    return MeshCoreDecodedChannelPayload(
      timestamp,
      utf8.decode(plain.sublist(5, end < 0 ? plain.length : end)),
    );
  } on FormatException {
    return null;
  }
}

/// Reconstructs only our own channel payload for exact echo matching.
/// Firmware excludes the terminator and zero-pads partial AES blocks.
Uint8List meshCoreGroupPayload(
  Uint8List secret,
  String name,
  String text,
  int timestamp,
) {
  final body = utf8.encode('$name: $text');
  if (secret.length != 16 ||
      body.length > MeshCoreConst.maxTextBytes ||
      timestamp < 0 ||
      timestamp > 0xffffffff) {
    throw const FormatException('Invalid outgoing channel payload');
  }
  final plain = Uint8List(((5 + body.length + 15) ~/ 16) * 16);
  ByteData.sublistView(plain).setUint32(0, timestamp, Endian.little);
  plain.setRange(5, 5 + body.length, body);
  final cipher = AESEngine()..init(true, KeyParameter(secret));
  final encrypted = Uint8List(plain.length);
  for (var offset = 0; offset < plain.length; offset += 16) {
    cipher.processBlock(plain, offset, encrypted, offset);
  }
  final macKey = Uint8List(32)..setRange(0, 16, secret);
  final mac = Hmac(sha256, macKey).convert(encrypted).bytes;
  return Uint8List.fromList([
    sha256.convert(secret).bytes.first,
    ...mac.take(2),
    ...encrypted,
  ]);
}
