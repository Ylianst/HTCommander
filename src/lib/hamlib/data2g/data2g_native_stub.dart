// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:typed_data';

import 'data2g_types.dart';

bool get supported => false;
int get sampleRate => 16000;
int get protocolVersion => 0;
String get version => '';

void setTxPath(String path) =>
    throw UnsupportedError('Data2G FM is unavailable on this platform');

class NativeData2gFm {
  NativeData2gFm({
    required String callsign,
    required Data2gTiming timing,
    int seed = -1,
  }) {
    throw UnsupportedError('Data2G FM is unavailable on this platform');
  }

  void setTiming(Data2gTiming timing) {}
  bool step(Float32List input, Float32List output) => false;
  void command(String line) {}
  void dataIn(Uint8List data) {}
  List<String> takeLines() => const [];
  Uint8List takeData() => Uint8List(0);
  List<Float32List> takeTx() => const [];
  void setAnalysis(bool enabled) {}
  Data2gBurst? takeBurst() => null;
  void dispose() {}
}
