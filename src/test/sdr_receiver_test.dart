// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/sdr/sdr_receiver.dart';
import 'package:htcommander/sdr/usb/sdr_usb_device.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/sdr/sdr_fm_channel.dart';

import 'helpers/fake_rtl_sdr.dart';

const _timeout = Duration(seconds: 5);

// Runs in the receiver isolate.
SdrUsbDevice _openFakeDongle(SdrUsbSource source) {
  if (source.serial == 'missing') {
    throw const SdrUsbException(sdrUsbErrorNotSupported, 'open');
  }
  return FakeRtlDongle(rtlTone(103, sdrFftSize, blocks: 8));
}

Uint8List _tone(int bin) {
  final block = Uint8List(sdrFftSize * 2 * 16);
  for (var i = 0; i < block.length ~/ 2; i++) {
    final angle = 2 * math.pi * bin * (i % sdrFftSize) / sdrFftSize;
    block[2 * i] = (127.5 + 110 * math.cos(angle)).round();
    block[2 * i + 1] = (127.5 + 110 * math.sin(angle)).round();
  }
  return block;
}

Future<void> _waitFor(SdrReceiver receiver, SdrStatus status) async {
  if (receiver.status == status) return;
  final ready = Completer<void>();
  void update() {
    if (receiver.status == status && !ready.isCompleted) ready.complete();
  }

  receiver.addListener(update);
  try {
    await ready.future.timeout(
      _timeout,
      onTimeout: () =>
          fail('Expected $status, got ${receiver.status}: ${receiver.error}'),
    );
  } finally {
    receiver.removeListener(update);
  }
}

Future<List<(int, int)>> _commands(StreamIterator<int> input, int count) async {
  final commands = <(int, int)>[];
  for (var i = 0; i < count; i++) {
    final data = ByteData(5);
    for (var j = 0; j < 5; j++) {
      if (!await input.moveNext()) {
        fail('Incomplete command from rtl_tcp client');
      }
      data.setUint8(j, input.current);
    }
    commands.add((data.getUint8(0), data.getInt32(1)));
  }
  return commands;
}

void main() {
  late SdrReceiver receiver;
  late ServerSocket server;
  late StreamIterator<Socket> peers;

  setUp(() async {
    DataBroker.reset();
    receiver = SdrReceiver();
    server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    peers = StreamIterator(server);
  });

  tearDown(() async {
    receiver.dispose();
    await peers.cancel();
    await server.close();
    DataBroker.reset();
  });

  Future<Socket> connect() async {
    final ready = peers.moveNext().timeout(_timeout);
    await receiver.connect(
      SdrTcpSource('127.0.0.1', server.port),
      sdrDefaultSettings,
    );
    expect(await ready, isTrue);
    final peer = peers.current;
    addTearDown(peer.destroy);
    return peer;
  }

  test(
    'fragmented RTL0 and IQ, live commands, and backpressured FFT rows',
    () async {
      final peer = await connect();
      final incoming = StreamIterator(peer.expand((bytes) => bytes));
      addTearDown(incoming.cancel);
      final firstTone = _tone(103);
      peer.add([0x52, 0x54, 0x4c]);
      await peer.flush();
      expect(receiver.status, SdrStatus.connecting);
      // End the header and begin IQ in the same write, leaving an unmatched I.
      peer.add([0x30, 0, 0, 0, 6, 0, 0, 0, 29, firstTone[0]]);
      expect(
        await _commands(incoming, 5).timeout(
          _timeout,
          onTimeout: () => fail(
            'No initial commands: ${receiver.status}, ${receiver.error}',
          ),
        ),
        [(0x02, 2048000), (0x01, 145000000), (0x05, 0), (0x03, 0), (0x08, 0)],
      );
      await _waitFor(receiver, SdrStatus.connected);
      expect(receiver.tunerType, 6);
      expect(receiver.gainSteps, 29);

      final rows = <Uint8List>[];
      final subscription = receiver.rows.listen(rows.add);
      addTearDown(subscription.cancel);
      Future<Uint8List> streamTone(Uint8List tone, {int start = 0}) async {
        final row = receiver.rows.first.timeout(
          _timeout,
          onTimeout: () =>
              fail('No waterfall row: ${receiver.status}, ${receiver.error}'),
        );
        receiver.requestRow();
        receiver.requestRow();
        if (start != 0) peer.add(Uint8List.sublistView(tone, start));
        // 4 MiB of IQ with odd TCP write sizes. A consumer that only grants one
        // row cannot cause the worker to block or queue additional FFT rows.
        for (var i = 0; i < 128; i++) {
          peer.add(Uint8List.sublistView(tone, 0, 1025));
          peer.add(Uint8List.sublistView(tone, 1025));
          await peer.flush();
        }
        return row;
      }

      void expectPeak(Uint8List levels, int bin) {
        expect(levels, hasLength(sdrFftSize));
        final peak = levels.reduce(math.max);
        expect(peak, greaterThan(230));
        expect(levels.indexOf(peak), sdrFftSize ~/ 2 + bin);
      }

      expectPeak(await streamTone(firstTone, start: 1), 103);
      await Future<void>.delayed(const Duration(milliseconds: 125));
      expect(rows, hasLength(1));

      receiver.configure((
        frequency: 433920000,
        sampleRate: 1024000,
        gain: -10,
        ppm: -12,
        digitalAgc: true,
      ));
      expect(
        await _commands(incoming, 6).timeout(
          _timeout,
          onTimeout: () =>
              fail('No retune commands: ${receiver.status}, ${receiver.error}'),
        ),
        [
          (0x02, 1024000),
          (0x01, 433920000),
          (0x05, -12),
          (0x03, 1),
          (0x04, -10),
          (0x08, 1),
        ],
      );
      expectPeak(await streamTone(_tone(-171)), -171);
      expect(rows, hasLength(2));

      receiver.disconnect();
      expect(receiver.status, SdrStatus.disconnected);
      expect(
        await incoming.moveNext().timeout(
          _timeout,
          onTimeout: () => fail('Disconnect did not close the TCP socket'),
        ),
        isFalse,
      );
    },
  );

  test(
    'rejects an invalid header and can reconnect after remote EOF',
    () async {
      final badPeer = await connect();
      badPeer.add(Uint8List(12));
      await badPeer.flush();
      await _waitFor(receiver, SdrStatus.disconnected);
      expect(receiver.error, contains('RTL0'));

      final peer = await connect();
      peer.add([0x52, 0x54, 0x4c, 0x30, 0, 0, 0, 5, 0, 0, 0, 1]);
      await _waitFor(receiver, SdrStatus.connected);
      expect(receiver.error, isNull);
      await peer.close();
      await _waitFor(receiver, SdrStatus.disconnected);
      expect(receiver.error, contains('closed the connection'));
    },
  );

  group('USB', () {
    late SdrReceiver usb;
    setUp(() => usb = SdrReceiver(usbOpener: _openFakeDongle));
    tearDown(() => usb.dispose());

    test('streams FFT rows from a dongle and applies new settings', () async {
      await usb.connect(const SdrUsbSource(), sdrDefaultSettings);
      await _waitFor(usb, SdrStatus.connected);
      expect(usb.tunerType, 5);
      expect(usb.tunerName, 'R820T/R820T2');
      expect(usb.source, const SdrUsbSource());

      Future<Uint8List> row() {
        final next = usb.rows.first.timeout(
          _timeout,
          onTimeout: () => fail('No USB waterfall row: ${usb.error}'),
        );
        usb.requestRow();
        return next;
      }

      var levels = await row();
      var peak = levels.reduce(math.max);
      expect(levels.indexOf(peak), sdrFftSize ~/ 2 + 103);

      usb.configure((
        frequency: 7100000,
        sampleRate: 1024000,
        gain: 200,
        ppm: 5,
        digitalAgc: true,
      ));
      levels = await row();
      peak = levels.reduce(math.max);
      expect(levels.indexOf(peak), sdrFftSize ~/ 2 + 103);
      expect(usb.error, isNull);

      usb.disconnect();
      expect(usb.status, SdrStatus.disconnected);
    });

    test('selecting an out-of-window channel retunes the SDR', () async {
      const channel = SdrFmChannel(
        id: 1,
        frequency: 500000000,
        name: 'Test voice',
        wide: true,
        usage: SdrFmUsage.voice,
        squelch: 2,
        enabled: false,
      );
      await usb.loadFmChannels();
      await usb.saveFmChannels([channel]);
      usb.selectFmChannel(channel.id);

      await usb.connect(const SdrUsbSource(), sdrDefaultSettings);
      await _waitFor(usb, SdrStatus.connected);

      expect(usb.settings.frequency, 499488000);
      expect(usb.selectedFmChannelId, channel.id);
      expect(usb.fmState(channel), isNot(SdrFmState.disabled));
    });

    test('reports libusb errors with their code', () async {
      await usb.connect(
        const SdrUsbSource(serial: 'missing'),
        sdrDefaultSettings,
      );
      await _waitFor(usb, SdrStatus.disconnected);
      expect(usb.usbErrorCode, sdrUsbErrorNotSupported);
      expect(usb.error, contains('open failed'));
    });
  });
}
