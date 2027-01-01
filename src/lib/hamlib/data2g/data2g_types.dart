// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:typed_data';

/// One burst the Data2G FM station heard (ht_d2g_take_burst).
class Data2gBurst {
  const Data2gBurst({
    required this.submode,
    required this.constellation,
    required this.snrDb,
    required this.codewords,
    required this.decoded,
    required this.failed,
    required this.lost,
    required this.iq,
    required this.points,
  });

  /// e.g. `f55-16qam-r47`.
  final String submode;

  /// The constellation table's name, e.g. `gray-qam16` or `c64-w48-r12`.
  final String constellation;

  /// Null when not measured (a lost burst).
  final double? snrDb;
  final int codewords;

  /// Codewords decoded / tried and failed; -1 when the burst was not read.
  final int decoded;
  final int failed;

  /// The header was heard but the burst was not.
  final bool lost;

  /// Equalized data symbols as interleaved I, Q (empty unless analysis is on).
  final Float32List iq;

  /// The reference constellation points as interleaved I, Q.
  final Float32List points;
}

/// The native station's settings (ht_d2g_create / ht_d2g_set_timing).
class Data2gTiming {
  const Data2gTiming({
    this.pttDelaySeconds = 0.25,
    this.txLatencySeconds = 0.3,
    this.turnSeconds = 1.5,
  });

  /// Silence ahead of each burst: covers key-up and the far squelch opening.
  final double pttDelaySeconds;

  /// From our sample clock to RF: resampling, SBC and Bluetooth buffering.
  final double txLatencySeconds;

  /// The turnaround this station advertises in CONNECT / CONNECT_ACK.
  final double turnSeconds;
}
