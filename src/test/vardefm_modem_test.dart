// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/hamlib/vardefm/native_modulator.dart';
import 'package:htcommander/radio/vardefm_modem.dart';

void main() {
  test('background modem starts and emits PCM for a connect request', () async {
    final transmitted = Completer<Uint8List>();
    final modem = VardeFmModem(
      config: const VardeFmModemConfig(callsign: 'LA1AAA'),
      onTransmit: (pcm) {
        if (!transmitted.isCompleted) transmitted.complete(pcm);
      },
      onEvent: (event) {
        if (event['evt'] == 'error' && !transmitted.isCompleted) {
          transmitted.completeError(
            StateError(event['error']?.toString() ?? 'VardeFM isolate error'),
          );
        }
      },
    );
    addTearDown(modem.dispose);

    modem.connect('LA2BBB');
    final pcm = await transmitted.future.timeout(const Duration(seconds: 10));
    expect(pcm, isNotEmpty);
    expect(pcm.length.isEven, isTrue);
  }, skip: !nativeVardeFmSupported);
}
