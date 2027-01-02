// Copyright 2027 Ylian Saint-Hilaire - Apache 2.0
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'sdr_fm_channel.dart';

const _asset = 'package:htcommander/sdr_fm';

final class _Fm extends Opaque {}

@Native<Pointer<_Fm> Function(Int32, Int32, Int32)>(
  symbol: 'ht_sdr_fm_create',
  assetId: _asset,
)
external Pointer<_Fm> _create(int rate, int offset, int wide);

@Native<Void Function(Pointer<_Fm>)>(
  symbol: 'ht_sdr_fm_destroy',
  assetId: _asset,
)
external void _destroy(Pointer<_Fm> handle);

@Native<
  Int32 Function(
    Pointer<_Fm>,
    Pointer<Uint8>,
    Int32,
    Pointer<Int16>,
    Pointer<Int16>,
    Int32,
    Pointer<Float>,
  )
>(symbol: 'ht_sdr_fm_process', assetId: _asset)
external int _process(
  Pointer<_Fm> handle,
  Pointer<Uint8> iq,
  int length,
  Pointer<Int16> flat,
  Pointer<Int16> voice,
  int capacity,
  Pointer<Float> power,
);

typedef SdrFmOutput = ({int id, bool open, TransferableTypedData? pcm});
typedef SdrFmBatch = ({int fmRevision, bool gap, List<SdrFmOutput> outputs});

class SdrFmWorker {
  SdrFmWorker(this.revision, this._send);

  int revision;
  final void Function(SdrFmBatch) _send;
  final _channels = <_Channel>[];
  Pointer<Uint8> _iq = nullptr;
  Pointer<Int16> _flat = nullptr;
  Pointer<Int16> _voice = nullptr;
  Pointer<Float> _power = nullptr;
  Uint8List? _input;
  int _used = 0;
  int _skip = 0;
  bool _pending = false;
  bool _gap = false;
  int _blocks = 0;
  final _queued = <SdrFmOutput>[];

  // A 20 ms IQ block yields approximately 640 samples at every input rate.
  static const _capacity = 672;

  void configure(
    List<SdrFmChannel> channels,
    int center,
    int rate, {
    int? selectedId,
    int discardBytes = 0,
  }) {
    close();
    final eligible = sdrFmEligible(
      channels,
      center,
      rate,
      selectedId: selectedId,
    ).toList();
    if (eligible.isEmpty) return;
    try {
      final size = 2 * (rate ~/ 50);
      _iq = malloc<Uint8>(size);
      _input = _iq.asTypedList(size);
      _flat = malloc<Int16>(_capacity);
      _voice = malloc<Int16>(_capacity);
      _power = malloc<Float>();
      for (final channel in eligible) {
        final handle = _create(
          rate,
          channel.frequency - center,
          channel.wide ? 1 : 0,
        );
        if (handle == nullptr) {
          throw StateError('Could not initialize FM channel ${channel.name}.');
        }
        _channels.add(_Channel(channel, handle));
      }
      _skip = discardBytes;
    } catch (_) {
      close();
      rethrow;
    }
  }

  void consumed() {
    _pending = false;
    _flush();
  }

  void add(Uint8List data, int offset) {
    final input = _input;
    if (input == null) return;
    if (_skip > 0) {
      final skip = (_skip < data.length - offset)
          ? _skip
          : data.length - offset;
      _skip -= skip;
      offset += skip;
    }
    while (offset < data.length) {
      final remaining = data.length - offset;
      final space = input.length - _used;
      final count = remaining < space ? remaining : space;
      input.setRange(_used, _used + count, data, offset);
      _used += count;
      offset += count;
      if (_used == input.length) {
        _processBlock(input.length);
        _used = 0;
      }
    }
  }

  void _processBlock(int length) {
    if (_blocks == 8) {
      _queued.clear();
      _blocks = 0;
      _gap = true;
    }
    for (final channel in _channels) {
      final count = _process(
        channel.handle,
        _iq,
        length,
        _flat,
        _voice,
        _capacity,
        _power,
      );
      if (count < 0) {
        throw StateError(
          'FM processing failed on ${channel.config.name} ($count).',
        );
      }
      final wasOpen = channel.open;
      channel.update(_power.value);
      if (count == 0) continue;
      final voice = channel.config.usage == SdrFmUsage.voice;
      if (voice && channel.open && !wasOpen) {
        for (final pcm in channel.preRoll) {
          _queued.add((id: channel.config.id, open: true, pcm: pcm));
        }
        channel.preRoll.clear();
      }
      if (voice && !channel.open) {
        final preRoll = channel.preRoll;
        if (preRoll.length == 2) preRoll.removeAt(0);
        preRoll.add(
          TransferableTypedData.fromList([
            _voice.cast<Uint8>().asTypedList(count * 2),
          ]),
        );
      }
      final wantPcm = !voice || channel.open;
      final pcm = wantPcm
          ? (voice ? _voice : _flat).cast<Uint8>().asTypedList(count * 2)
          : null;
      if (voice && !channel.open && !wasOpen && !_gap) continue;
      _queued.add((
        id: channel.config.id,
        open: channel.open,
        pcm: pcm == null ? null : TransferableTypedData.fromList([pcm]),
      ));
    }
    _blocks++;
    _flush();
  }

  void _flush() {
    if (_pending) return;
    _blocks = 0;
    if (_queued.isEmpty && !_gap) return;
    _pending = true;
    _send((fmRevision: revision, gap: _gap, outputs: _queued.toList()));
    _queued.clear();
    _gap = false;
  }

  void close() {
    for (final channel in _channels) {
      _destroy(channel.handle);
    }
    _channels.clear();
    if (_iq != nullptr) malloc.free(_iq);
    if (_flat != nullptr) malloc.free(_flat);
    if (_voice != nullptr) malloc.free(_voice);
    if (_power != nullptr) malloc.free(_power);
    _iq = nullptr;
    _flat = nullptr;
    _voice = nullptr;
    _power = nullptr;
    _input = null;
    _used = 0;
    _skip = 0;
    _gap = false;
    _queued.clear();
    _blocks = 0;
  }
}

class _Channel {
  _Channel(this.config, this.handle) : open = config.squelch == 0;

  final SdrFmChannel config;
  final Pointer<_Fm> handle;
  final preRoll = <TransferableTypedData>[];
  bool open;
  int _hang = 0;
  double? _floor;

  void update(double power) {
    if (config.squelch == 0 || !power.isFinite) return;
    // Use a slow-rising floor so a carrier does not immediately become noise.
    // The cap also allows a strong carrier already present at startup to open.
    final floor = _floor ?? -55;
    _floor = (floor + (power - floor) * (power < floor ? .2 : .001)).clamp(
      -85.0,
      -35.0,
    );
    final threshold = _floor! + 2 + 2 * config.squelch;
    if (power >= threshold - (open ? 2 : 0)) {
      open = true;
      _hang = 8;
    } else if (_hang > 0) {
      _hang--;
    } else {
      open = false;
    }
  }
}
