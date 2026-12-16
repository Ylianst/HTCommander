import 'dart:convert';

/// Decodes text from a connected transport whose chunks can split UTF-8.
class Utf8TextStream {
  final _buffer = StringBuffer();
  late final _decoder = const Utf8Decoder(
    allowMalformed: true,
  ).startChunkedConversion(StringConversionSink.fromStringSink(_buffer));

  String decode(List<int> data) {
    _decoder.add(data);
    final text = _buffer.toString();
    _buffer.clear();
    return text;
  }
}
