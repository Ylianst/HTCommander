// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:async';

import '../services/data_broker.dart';
import 'rtl_tcp_receiver.dart';

// rtl_tcp accepts one client, so only one window owns the session. Detaching
// the SDR tab moves it to the detached window, and closing that window moves
// it back. The last session is kept as a stored broker value so the main
// window can resume even if the detached window closes abruptly.
const _deviceId = 1;
const sdrSessionName = 'SdrSession';
const sdrShowFrequencyName = 'SdrShowFrequency';

typedef SdrSession = ({
  bool connected,
  String host,
  int port,
  SdrSettings settings,
});

SdrSession sdrSessionOf(RtlTcpReceiver receiver) => (
  connected: receiver.status != SdrStatus.disconnected,
  host: receiver.host,
  port: receiver.port,
  settings: receiver.settings,
);

void publishSdrSession(SdrSession session) {
  final settings = session.settings;
  DataBroker.dispatch(
    deviceId: _deviceId,
    name: sdrSessionName,
    data: {
      'connected': session.connected,
      'host': session.host,
      'port': session.port,
      'frequency': settings.frequency,
      'sampleRate': settings.sampleRate,
      'gain': settings.gain,
      'ppm': settings.ppm,
      'digitalAgc': settings.digitalAgc,
    },
  );
}

SdrSession? readSdrSession() {
  final value = DataBroker.getValue<Object>(_deviceId, sdrSessionName);
  if (value case {
    'connected': final bool connected,
    'host': final String host,
    'port': final int port,
    'frequency': final int frequency,
    'sampleRate': final int sampleRate,
    'gain': final int? gain,
    'ppm': final int ppm,
    'digitalAgc': final bool digitalAgc,
  }) {
    return (
      connected: connected,
      host: host,
      port: port,
      settings: (
        frequency: frequency,
        sampleRate: sampleRate,
        gain: gain,
        ppm: ppm,
        digitalAgc: digitalAgc,
      ),
    );
  }
  return null;
}

/// Applies a handed-over session to a disconnected [receiver], reconnecting
/// when the previous owner was connected.
Future<void> resumeSdrSession(
  RtlTcpReceiver receiver,
  SdrSession? session, {
  required bool allowConnect,
}) async {
  if (session == null || receiver.status != SdrStatus.disconnected) return;
  receiver.configure(session.settings);
  if (session.connected && allowConnect) {
    await receiver.connect(session.host, session.port, session.settings);
  }
}

/// Asks the window that owns the SDR session to show [frequency].
void requestSdrFrequency(int frequency) => DataBroker.dispatch(
  deviceId: _deviceId,
  name: sdrShowFrequencyName,
  data: frequency,
  store: false,
);

/// Detached window side: takes over the session handed over by the main
/// window, keeps the main window's copy of it current (so it can resume even
/// after an abrupt close), and hands it back on [release].
class DetachedSdrSession {
  DetachedSdrSession(this.receiver, {required bool allowConnect}) {
    unawaited(
      resumeSdrSession(
        receiver,
        readSdrSession(),
        allowConnect: allowConnect,
      ),
    );
    receiver.addListener(_publish);
  }

  final RtlTcpReceiver receiver;
  bool _released = false;

  void _publish() => publishSdrSession(sdrSessionOf(receiver));

  /// Disconnects so the main window can reconnect, recording whether the
  /// session was in use.
  void release() {
    if (_released) return;
    _released = true;
    final session = sdrSessionOf(receiver);
    receiver
      ..removeListener(_publish)
      ..disconnect();
    publishSdrSession(session);
  }

  void dispose() => receiver.removeListener(_publish);
}
