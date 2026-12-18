// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:typed_data';

import 'native_modulator.dart';
import 'native_receiver.dart';
import 'vardefm_link.dart';
import 'vardefm_protocol.dart';

const int _stationSampleRate = 48000;

class VardeFmStationTx {
  const VardeFmStationTx({
    required this.header,
    required this.samples,
    required this.duration,
  });

  final VardeFmHeader header;
  final Float32List samples;
  final double duration;
}

/// Combines the Dart direct-link state machine with the native VardeFM PHY.
///
/// The owner advances [poll] and supplies decoded-rate 48 kHz mono samples to
/// [pushRx]. Radio sample-rate conversion and PTT/audio delivery belong to the
/// host adapter.
class VardeFmStation {
  VardeFmStation({
    required this.bandwidth,
    required String callsign,
    List<String> aliases = const [],
    int seed = 1,
    int maxLevel = 6,
    double txDelaySeconds = 0.1,
    double txLatencySeconds = 0.2,
  }) : txDelaySeconds = txDelaySeconds,
       txLatencySeconds = txLatencySeconds,
       link = VardeFmLink(
         wide: bandwidth == VardeFmBandwidth.wide,
         seed: seed,
         maxLevel: maxLevel,
       ) {
    if (!txDelaySeconds.isFinite || txDelaySeconds < 0 || txDelaySeconds > 2) {
      throw ArgumentError.value(txDelaySeconds, 'txDelaySeconds');
    }
    if (!txLatencySeconds.isFinite || txLatencySeconds < 0) {
      throw ArgumentError.value(txLatencySeconds, 'txLatencySeconds');
    }
    link.setMyCalls([callsign, ...aliases]);
    _receiver = createVardeFmReceiver(bandwidth: bandwidth);
  }

  final VardeFmBandwidth bandwidth;
  final double txDelaySeconds;
  final double txLatencySeconds;
  late final VardeFmReceiver _receiver;
  final VardeFmLink link;
  double? _txDoneAt;
  bool _disposed = false;

  bool get isBusy => _receiver.isBusy;

  void setListen(bool listen) => link.setListen(listen);

  bool connect(double now, String source, String destination) =>
      link.connect(now, source, destination);

  void sendData(Uint8List bytes) => link.sendData(bytes);

  void disconnect(double now) => link.disconnect(now);

  void abort() => link.abort();

  List<VardeFmLinkEvent> takeEvents() => link.takeEvents();

  /// Pushes consecutive 48 kHz mono float samples into the native receiver.
  void pushRx(
    Float32List samples, {
    required double now,
    void Function(VardeFmRxResult)? onAnalysis,
  }) {
    _checkOpen();
    for (final burst in _receiver.push(
      samples,
      captureConstellation: onAnalysis != null,
    )) {
      link.onBurst(now, burst);
      onAnalysis?.call(burst);
    }
  }

  /// Advances link timers and renders one 48 kHz float burst when ready.
  VardeFmStationTx? poll(double now, {required bool busy}) {
    _checkOpen();
    final txDoneAt = _txDoneAt;
    if (txDoneAt != null) {
      if (now < txDoneAt) return null;
      link.txDone(txDoneAt);
      _txDoneAt = null;
    }
    final tx = link.poll(now, busy: busy);
    if (tx == null) return null;
    final payload = Uint8List.fromList(
      tx.payload.expand((word) => word).toList(),
    );
    final samples = modulateVardeFmBurst(
      bandwidth: bandwidth,
      txDelaySeconds: txDelaySeconds,
      header: tx.header.pack(),
      payload: payload,
    );
    final duration = samples.length / _stationSampleRate;
    _txDoneAt = now + duration + txLatencySeconds;
    return VardeFmStationTx(
      header: tx.header,
      samples: samples,
      duration: duration,
    );
  }

  void _checkOpen() {
    if (_disposed) throw StateError('VardeFM station is disposed');
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _receiver.dispose();
  }
}
