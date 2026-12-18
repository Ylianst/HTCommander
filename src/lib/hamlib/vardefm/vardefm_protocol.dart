// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:typed_data';

const int vardefmMaxCodewords = 24;
const int vardefmMaxDigipeaters = 2;
const int vardefmFlagPoll = 1;
const int vardefmFlagUp = 2;
const int _routeShift = 2;
const int _offsetModulus = 1 << 24;
const List<int> _headerFields = [3, 8, 3, 5, 3, 3, 3, 24, 24, 4];

enum VardeFmKind { connectRequest, connectAck, data, disconnect, disconnectAck }

class VardeFmHeader {
  const VardeFmHeader({
    this.kind = 2,
    this.session = 0,
    this.level = 0,
    this.codewords = 0,
    this.requestedLevel = 0,
    this.burstId = 0,
    this.ackBurst = 0,
    this.ackOffset = 0,
    this.bitmap = 0,
    this.flags = 0,
  });

  final int kind;
  final int session;
  final int level;
  final int codewords;
  final int requestedLevel;
  final int burstId;
  final int ackBurst;
  final int ackOffset;
  final int bitmap;
  final int flags;

  VardeFmKind? get knownKind =>
      kind >= 0 && kind < VardeFmKind.values.length
      ? VardeFmKind.values[kind]
      : null;

  bool get routed => ((flags >> _routeShift) & 3) != 0;
  int get hop {
    final route = (flags >> _routeShift) & 3;
    return route == 0 ? 0 : route - 1;
  }
  bool get up => (flags & vardefmFlagUp) != 0;

  VardeFmHeader withHop(int value) => copyWith(
    flags:
        (flags & ~(3 << _routeShift)) |
        ((value.clamp(0, vardefmMaxDigipeaters) + 1) << _routeShift),
  );

  VardeFmHeader copyWith({
    int? kind,
    int? session,
    int? level,
    int? codewords,
    int? requestedLevel,
    int? burstId,
    int? ackBurst,
    int? ackOffset,
    int? bitmap,
    int? flags,
  }) => VardeFmHeader(
    kind: kind ?? this.kind,
    session: session ?? this.session,
    level: level ?? this.level,
    codewords: codewords ?? this.codewords,
    requestedLevel: requestedLevel ?? this.requestedLevel,
    burstId: burstId ?? this.burstId,
    ackBurst: ackBurst ?? this.ackBurst,
    ackOffset: ackOffset ?? this.ackOffset,
    bitmap: bitmap ?? this.bitmap,
    flags: flags ?? this.flags,
  );

  Uint8List pack() {
    final values = [
      kind,
      session,
      level,
      codewords,
      requestedLevel,
      burstId,
      ackBurst,
      ackOffset,
      bitmap,
      flags,
    ];
    final data = Uint8List(12);
    var bitIndex = 0;
    for (var field = 0; field < values.length; field++) {
      final width = _headerFields[field];
      final value = values[field];
      if (value < 0 || value >= (1 << width)) {
        throw RangeError.range(value, 0, (1 << width) - 1, 'header field $field');
      }
      for (var bit = width - 1; bit >= 0; bit--) {
        if (((value >> bit) & 1) != 0) {
          data[bitIndex >> 3] |= 1 << (7 - (bitIndex & 7));
        }
        bitIndex++;
      }
    }
    data[10] = _crc16(data, 10) >> 8;
    data[11] = _crc16(data, 10) & 0xff;
    return data;
  }

  /// Unpacks any CRC-valid kind (0-7), preserving future kinds. Invalid field
  /// values, wrong length, and CRC errors return null.
  static VardeFmHeader? unpack(Uint8List bytes) {
    if (bytes.length != 12 ||
        _crc16(bytes, 10) != ((bytes[10] << 8) | bytes[11])) {
      return null;
    }
    final values = <int>[];
    var bitIndex = 0;
    for (final width in _headerFields) {
      var value = 0;
      for (var bit = 0; bit < width; bit++) {
        value = (value << 1) |
            ((bytes[bitIndex >> 3] >> (7 - (bitIndex & 7))) & 1);
        bitIndex++;
      }
      values.add(value);
    }
    final header = VardeFmHeader(
      kind: values[0],
      session: values[1],
      level: values[2],
      codewords: values[3],
      requestedLevel: values[4],
      burstId: values[5],
      ackBurst: values[6],
      ackOffset: values[7],
      bitmap: values[8],
      flags: values[9],
    );
    if (header.level >= 7 ||
        header.requestedLevel >= 7 ||
        header.codewords > vardefmMaxCodewords) {
      return null;
    }
    return header;
  }
}

class VardeFmCalls {
  const VardeFmCalls({
    required this.source,
    required this.destination,
    this.digipeaters = const [],
  });

  final String source;
  final String destination;
  final List<String> digipeaters;
}

String normalizeVardeFmCall(String call) => call.trim().replaceAllMapped(
  RegExp(r'[a-z]'),
  (match) => String.fromCharCode(match[0]!.codeUnitAt(0) - 0x20),
);

bool validVardeFmCall(String call) {
  final normalized = normalizeVardeFmCall(call);
  final parts = normalized.split('-');
  if (parts.length > 2) return false;
  final base = parts.first;
  if (base.length < 3 ||
      base.length > 7 ||
      !RegExp(r'^[A-Z0-9]+$').hasMatch(base)) {
    return false;
  }
  if (parts.length == 1) return true;
  final suffix = parts[1];
  if (suffix == 'T' || suffix == 'R') return true;
  final number = int.tryParse(suffix);
  return number != null &&
      number >= 1 &&
      number <= 15 &&
      !suffix.startsWith('0');
}

Uint8List packVardeFmCalls(VardeFmCalls calls) {
  if (calls.digipeaters.length > vardefmMaxDigipeaters) {
    throw ArgumentError.value(calls.digipeaters.length, 'digipeaters.length');
  }
  final fields = <String>[
    normalizeVardeFmCall(calls.source),
    normalizeVardeFmCall(calls.destination),
    ...calls.digipeaters.map(normalizeVardeFmCall),
  ];
  if (!fields.every(validVardeFmCall)) {
    throw ArgumentError.value(calls, 'calls', 'Contains an invalid call sign');
  }
  final bytes = <int>[
    ...(calls.digipeaters.isEmpty ? 'VFM1' : 'VFM2').codeUnits,
  ];
  for (final field in fields.take(2)) {
    final encoded = field.codeUnits;
    bytes
      ..add(encoded.length)
      ..addAll(encoded);
  }
  if (calls.digipeaters.isNotEmpty) {
    bytes.add(calls.digipeaters.length);
    for (final field in fields.skip(2)) {
      final encoded = field.codeUnits;
      bytes
        ..add(encoded.length)
        ..addAll(encoded);
    }
  }
  const payloadBytes = 146;
  if (bytes.length > payloadBytes) {
    throw ArgumentError.value(calls, 'calls', 'Connect payload exceeds level-0 codeword');
  }
  return Uint8List(payloadBytes)..setRange(0, bytes.length, bytes);
}

VardeFmCalls? unpackVardeFmCalls(Uint8List payload) {
  if (payload.length < 4) return null;
  final routed = String.fromCharCodes(payload.sublist(0, 4)) == 'VFM2';
  if (!routed && String.fromCharCodes(payload.sublist(0, 4)) != 'VFM1') {
    return null;
  }
  var at = 4;
  String? readCall() {
    if (at >= payload.length) return null;
    final length = payload[at++];
    if (length == 0 || at + length > payload.length) return null;
    final bytes = payload.sublist(at, at + length);
    at += length;
    final call = String.fromCharCodes(bytes);
    if (bytes.any((byte) => byte > 0x7f)) return null;
    return normalizeVardeFmCall(call);
  }

  final source = readCall();
  final destination = readCall();
  if (source == null ||
      destination == null ||
      !validVardeFmCall(source) ||
      !validVardeFmCall(destination)) {
    return null;
  }
  final digipeaters = <String>[];
  if (routed) {
    if (at >= payload.length) return null;
    final count = payload[at++];
    if (count == 0 || count > vardefmMaxDigipeaters) return null;
    for (var i = 0; i < count; i++) {
      final call = readCall();
      if (call == null || !validVardeFmCall(call)) return null;
      digipeaters.add(call);
    }
  }
  return VardeFmCalls(
    source: source,
    destination: destination,
    digipeaters: List.unmodifiable(digipeaters),
  );
}

int vardeFmPayloadBytes(int level) {
  const bits = [1200, 1200, 1800, 1200, 1800, 1600, 2000];
  if (level < 0 || level >= bits.length) {
    throw RangeError.range(level, 0, bits.length - 1, 'level');
  }
  return bits[level] ~/ 8 - 4;
}

Uint8List packVardeFmSegment(int level, int offset, Uint8List data) {
  final capacity = vardeFmPayloadBytes(level);
  if (offset < 0 || offset >= _offsetModulus) {
    throw RangeError.range(offset, 0, _offsetModulus - 1, 'offset');
  }
  if (data.length > capacity - 4 || data.length > 254) {
    throw ArgumentError.value(data.length, 'data.length', 'Segment is too large');
  }
  final bytes = Uint8List(capacity);
  bytes[0] = offset >> 16;
  bytes[1] = offset >> 8;
  bytes[2] = offset;
  bytes[3] = data.length;
  bytes.setRange(4, 4 + data.length, data);
  return bytes;
}

VardeFmSegment? unpackVardeFmSegment(int level, Uint8List codeword) {
  final capacity = vardeFmPayloadBytes(level);
  if (codeword.length != capacity || codeword[3] == 0xff) return null;
  final length = codeword[3];
  if (length > capacity - 4) return null;
  return VardeFmSegment(
    offset: (codeword[0] << 16) | (codeword[1] << 8) | codeword[2],
    data: Uint8List.fromList(codeword.sublist(4, 4 + length)),
  );
}

class VardeFmSegment {
  const VardeFmSegment({required this.offset, required this.data});

  final int offset;
  final Uint8List data;
}

Uint8List vardeFmVoidCodeword(int level) {
  final bytes = Uint8List(vardeFmPayloadBytes(level));
  bytes[3] = 0xff;
  return bytes;
}

bool isVardeFmVoidCodeword(Uint8List codeword) =>
    codeword.length > 3 && codeword[3] == 0xff;

int expandVardeFmOffset(int offset, int near) {
  if (offset < 0 || offset >= _offsetModulus || near < 0) {
    throw RangeError('offset and near must be non-negative 24-bit / stream offsets');
  }
  final base = near - near % _offsetModulus;
  final candidates = <int>[
    if (base >= _offsetModulus) base - _offsetModulus,
    base,
    base + _offsetModulus,
  ].map((value) => value + offset);
  var best = candidates.first;
  for (final candidate in candidates.skip(1)) {
    if ((candidate - near).abs() < (best - near).abs()) best = candidate;
  }
  return best;
}

enum VardeFmCommandKind {
  myCall,
  listen,
  connect,
  disconnect,
  abort,
  version,
  ignored,
}

class VardeFmCommand {
  const VardeFmCommand({
    required this.kind,
    this.calls = const [],
    this.source,
    this.destination,
    this.digipeaters = const [],
    this.listen,
  });

  final VardeFmCommandKind kind;
  final List<String> calls;
  final String? source;
  final String? destination;
  final List<String> digipeaters;
  final bool? listen;
}

VardeFmCommand? parseVardeFmCommand(String line) {
  final normalizedLine = line.trim();
  if (normalizedLine.isEmpty) return null;
  final words = normalizedLine.split(RegExp(r'\s+'));
  final keyword = normalizeVardeFmCall(words.first);
  final args = words.skip(1).toList();
  final upper = args.map(normalizeVardeFmCall).toList();
  switch (keyword) {
    case 'MYCALL':
      if (args.isEmpty ||
          args.length > 5 ||
          !args.every(validVardeFmCall)) {
        return null;
      }
      return VardeFmCommand(
        kind: VardeFmCommandKind.myCall,
        calls: List.unmodifiable(upper),
      );
    case 'LISTEN':
      if (upper.length != 1 || !{'ON', 'OFF'}.contains(upper.first)) {
        return null;
      }
      return VardeFmCommand(
        kind: VardeFmCommandKind.listen,
        listen: upper.first == 'ON',
      );
    case 'CONNECT':
      if (args.length < 2 ||
          !validVardeFmCall(args[0]) ||
          !validVardeFmCall(args[1])) {
        return null;
      }
      final via = args.length == 2
          ? const <String>[]
          : upper.length >= 4 &&
                upper[2] == 'VIA' &&
                upper.length <= 5 &&
                args.skip(3).every(validVardeFmCall)
          ? upper.skip(3).toList()
          : null;
      if (via == null) return null;
      return VardeFmCommand(
        kind: VardeFmCommandKind.connect,
        source: upper[0],
        destination: upper[1],
        digipeaters: List.unmodifiable(via),
      );
    case 'DISCONNECT':
      return args.isEmpty
          ? const VardeFmCommand(kind: VardeFmCommandKind.disconnect)
          : null;
    case 'ABORT':
      return args.isEmpty
          ? const VardeFmCommand(kind: VardeFmCommandKind.abort)
          : null;
    case 'VERSION':
      return args.isEmpty
          ? const VardeFmCommand(kind: VardeFmCommandKind.version)
          : null;
    case 'PUBLIC':
    case 'CHAT':
    case 'CWID':
      return upper.length == 1 && {'ON', 'OFF'}.contains(upper.first)
          ? const VardeFmCommand(kind: VardeFmCommandKind.ignored)
          : null;
    case 'COMPRESSION':
      return upper.length == 1 &&
              {'OFF', 'TEXT', 'FILES'}.contains(upper.first)
          ? const VardeFmCommand(kind: VardeFmCommandKind.ignored)
          : null;
    case 'WINLINK':
    case 'P2P':
      return upper.length == 1 && upper.first == 'SESSION'
          ? const VardeFmCommand(kind: VardeFmCommandKind.ignored)
          : null;
    case 'BW500':
    case 'BW2300':
    case 'BW2750':
      return args.isEmpty
          ? const VardeFmCommand(kind: VardeFmCommandKind.ignored)
          : null;
    default:
      return null;
  }
}

int _crc16(Uint8List bytes, int length) {
  var crc = 0xffff;
  for (var i = 0; i < length; i++) {
    crc ^= bytes[i] << 8;
    for (var bit = 0; bit < 8; bit++) {
      crc = ((crc << 1) ^ ((crc & 0x8000) == 0 ? 0 : 0x1021)) & 0xffff;
    }
  }
  return crc;
}
