// Copyright 2027 Ylian Saint-Hilaire - Apache 2.0
import 'dart:isolate';
import 'dart:typed_data';

import 'sdr_fm_channel.dart';

typedef SdrFmOutput = ({int id, bool open, TransferableTypedData? pcm});
typedef SdrFmBatch = ({int fmRevision, bool gap, List<SdrFmOutput> outputs});

class SdrFmWorker {
  SdrFmWorker(this.revision, void Function(SdrFmBatch) send);
  int revision;
  void configure(
    List<SdrFmChannel> channels,
    int center,
    int rate, {
    int? selectedId,
    int discardBytes = 0,
  }) {}
  void add(Uint8List data, int offset) {}
  void consumed() {}
  void close() {}
}
