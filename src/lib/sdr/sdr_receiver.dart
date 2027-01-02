// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show ChangeNotifier, debugPrint, visibleForTesting;

import '../widgets/spectrogram/spectrogram_fft.dart';
import '../services/data_broker.dart';
import '../services/data_broker_client.dart';
import 'sdr_fm_channel.dart';
import 'sdr_fm_worker_stub.dart' if (dart.library.ffi) 'sdr_fm_worker.dart';
import 'usb/r82xx.dart';
import 'usb/rtl2832u.dart';
import 'usb/rtl_com.dart';
import 'usb/sdr_usb_device.dart';

typedef SdrSettings = ({
  int frequency,
  int sampleRate,
  int? gain,
  int ppm,
  bool digitalAgc,
});

const SdrSettings sdrDefaultSettings = (
  frequency: 145000000,
  sampleRate: 2048000,
  gain: null,
  ppm: 0,
  digitalAgc: false,
);
const sdrSampleRates = [250000, 1024000, 1536000, 2048000, 2400000];
const sdrFftSize = 1024;
const _fmCenterGuardHz = 35000;
const _timeout = Duration(seconds: 5);

enum SdrStatus { disconnected, connecting, connected }

/// Where the IQ samples come from.
sealed class SdrSource {
  const SdrSource();
}

/// An rtl_tcp server.
final class SdrTcpSource extends SdrSource {
  const SdrTcpSource(this.host, this.port);

  final String host;
  final int port;

  @override
  bool operator ==(Object other) =>
      other is SdrTcpSource && other.host == host && other.port == port;

  @override
  int get hashCode => Object.hash(host, port);
}

/// An RTL2832U dongle on a local USB port. An empty [path] and [serial] pick
/// the first dongle found; a saved dongle is found again by serial if it was
/// moved to another port.
final class SdrUsbSource extends SdrSource {
  const SdrUsbSource({this.path = '', this.serial = ''});

  final String path;
  final String serial;

  @override
  bool operator ==(Object other) =>
      other is SdrUsbSource && other.path == path && other.serial == serial;

  @override
  int get hashCode => Object.hash(path, serial);
}

/// Opens a USB dongle inside the receiver worker; replaceable for tests.
typedef SdrUsbOpener = SdrUsbDevice Function(SdrUsbSource source);

SdrUsbDevice _openUsb(SdrUsbSource source) =>
    openSdrUsbDevice(source.path, source.serial);

enum _Signal { start, row, stop, fmConsumed }

typedef _Configure = ({int revision, SdrSettings settings, int fmRevision});
typedef _ConfigureFm = ({
  int fmRevision,
  List<SdrFmChannel> channels,
  int? selectedId,
});
typedef _FmDiscontinuity = ({int fmGapRevision});
typedef _Row = ({int revision, Uint8List levels});
typedef _Tuner = ({int type, int gainSteps, String? name});
typedef _UsbError = ({int code, String message});

/// One SDR session (rtl_tcp or USB). The UI requests at most one row at a
/// time; the connection and all IQ buffers stay in the worker even when the
/// waterfall is hidden.
class SdrReceiver extends ChangeNotifier {
  SdrReceiver({@visibleForTesting SdrUsbOpener? usbOpener})
    : _usbOpener = usbOpener ?? _openUsb;

  final SdrUsbOpener _usbOpener;
  final _rows = StreamController<Uint8List>.broadcast(sync: true);
  Stream<Uint8List> get rows => _rows.stream;

  SdrStatus _status = SdrStatus.disconnected;
  SdrStatus get status => _status;
  SdrSettings _settings = sdrDefaultSettings;
  SdrSettings get settings => _settings;
  SdrSource _source = const SdrTcpSource('127.0.0.1', 1234);
  SdrSource get source => _source;
  String? _error;
  String? get error => _error;

  /// libusb error behind [error], when the USB dongle could not be used.
  int? _usbErrorCode;
  int? get usbErrorCode => _usbErrorCode;
  _Tuner? _tuner;
  int? get tunerType => _tuner?.type;
  int? get gainSteps => _tuner?.gainSteps;

  /// Tuner description reported by the USB driver.
  String? get tunerName => _tuner?.name;
  int _revision = 0;
  int get revision => _revision;

  ReceivePort? _events;
  Isolate? _isolate;
  SendPort? _commands;
  bool _requested = false;
  final _fmOpen = <int, bool>{};
  int _fmRevision = 0;
  List<SdrFmChannel> _fmChannels = const [];
  DataBrokerClient? _fmBroker;
  int? _fmMonitorId;
  int? _selectedFmChannelId;
  Object? _fmValue;

  List<SdrFmChannel> get fmChannels => _fmChannels;
  int? get fmMonitorId => _fmMonitorId;
  int? get selectedFmChannelId => _selectedFmChannelId;

  Future<void> loadFmChannels() async {
    if (_fmBroker != null) return;
    final broker = _fmBroker = DataBrokerClient();
    broker.subscribe(
      deviceId: 0,
      name: sdrFmChannelsKey,
      callback: (_, _, value) => _loadFmValue(value),
    );
    broker.subscribe(
      deviceId: 0,
      name: sdrFmSelectedChannelKey,
      callback: (_, _, value) => _loadSelectedFmChannel(value),
    );
    _loadSelectedFmChannel(
      DataBroker.getValue<int>(0, sdrFmSelectedChannelKey),
    );
    _loadFmValue(DataBroker.getValue<String>(0, sdrFmChannelsKey));
  }

  void _loadSelectedFmChannel(Object? value) {
    final id = value is int ? value : null;
    if (id == _selectedFmChannelId) return;
    _selectedFmChannelId = id;
    _syncFmSelection();
  }

  void _loadFmValue(Object? value) {
    if (value == null || value == _fmValue) return;
    final channels = decodeSdrFmSettings(value);
    if (channels == null) {
      _fmBroker?.logError('SDR: Invalid saved FM channels.');
      return;
    }
    _fmValue = value;
    _resetFm();
    _fmChannels = channels;
    if (!channels.any((channel) => channel.id == _selectedFmChannelId)) {
      _selectedFmChannelId = null;
    }
    _syncFmSelection();
    _commands?.send((
      fmRevision: _fmRevision,
      channels: channels,
      selectedId: _selectedFmChannelId,
    ));
    notifyListeners();
  }

  void _syncFmSelection() {
    final selected = _fmChannels
        .where((channel) => channel.id == _selectedFmChannelId)
        .firstOrNull;
    _fmMonitorId = selected?.usage == SdrFmUsage.voice ? selected!.id : null;
    _resetFm();
    DataBroker.dispatch(
      deviceId: 1,
      name: sdrFmMonitor,
      data: DataBroker.isClient,
      store: false,
    );
    _commands?.send((
      fmRevision: _fmRevision,
      channels: _fmChannels,
      selectedId: _selectedFmChannelId,
    ));
    if (selected != null && status == SdrStatus.connected) {
      _tuneFmChannel(selected);
    }
    notifyListeners();
  }

  void selectFmChannel(int? id) {
    if (id != null && !_fmChannels.any((channel) => channel.id == id)) return;
    if (_selectedFmChannelId == id) {
      if (id != null && status == SdrStatus.connected) {
        _tuneFmChannel(_fmChannels.firstWhere((channel) => channel.id == id));
      }
      return;
    }
    _selectedFmChannelId = id;
    DataBroker.dispatch(
      deviceId: DataBroker.isClient ? 1 : 0,
      name: DataBroker.isClient
          ? sdrFmSaveSelectedChannel
          : sdrFmSelectedChannelKey,
      data: id,
      store: !DataBroker.isClient,
    );
    _syncFmSelection();
  }

  void _tuneFmChannel(SdrFmChannel channel) {
    final offset = (channel.frequency - settings.frequency).abs();
    if (sdrFmInRange(channel, settings.frequency, settings.sampleRate) &&
        offset >= _fmCenterGuardHz) {
      return;
    }
    final tuneOffset = settings.sampleRate ~/ 4;
    final lowerCenter = channel.frequency - tuneOffset;
    final frequency = lowerCenter > 0
        ? lowerCenter
        : channel.frequency + tuneOffset;
    configure((
      frequency: frequency,
      sampleRate: settings.sampleRate,
      gain: settings.gain,
      ppm: settings.ppm,
      digitalAgc: settings.digitalAgc,
    ));
  }

  Future<void> saveFmChannels(List<SdrFmChannel> channels) async {
    await loadFmChannels();
    final value = jsonEncode(
      channels.map((channel) => channel.toJson()).toList(),
    );
    if (decodeSdrFmSettings(value) == null) {
      throw ArgumentError('Invalid SDR FM channels.');
    }
    DataBroker.dispatch(
      deviceId: DataBroker.isClient ? 1 : 0,
      name: DataBroker.isClient ? sdrFmSaveChannels : sdrFmChannelsKey,
      data: value,
      store: !DataBroker.isClient,
    );
    if (DataBroker.isClient) _loadFmValue(value);
  }

  Future<void> setFmChannelEnabled(int id, bool enabled) async {
    final channels = fmChannels;
    if (!channels.any(
      (channel) => channel.id == id && channel.enabled != enabled,
    )) {
      return;
    }
    await saveFmChannels([
      for (final channel in channels)
        if (channel.id == id) channel.copyWith(enabled: enabled) else channel,
    ]);
  }

  Future<void> setSelectedFmSquelch(int id, int level) async {
    final channels = fmChannels;
    final selected = channels.where((channel) => channel.id == id).firstOrNull;
    if (id != _selectedFmChannelId || selected == null) {
      throw ArgumentError('The SDR channel is no longer selected.');
    }
    if (level < 0 || level > 9) {
      throw ArgumentError('SDR squelch must be between 0 and 9.');
    }
    if (selected.squelch == level) return;
    await saveFmChannels([
      for (final channel in channels)
        channel.id == id ? channel.copyWith(squelch: level) : channel,
    ]);
  }

  void monitorFm(int? id) {
    if (id == _fmMonitorId) return;
    _fmMonitorId = id;
    DataBroker.dispatch(
      deviceId: 1,
      name: sdrFmMonitor,
      data: DataBroker.isClient,
      store: false,
    );
    notifyListeners();
  }

  SdrFmState fmState(SdrFmChannel channel) {
    if (!channel.enabled && channel.id != _selectedFmChannelId) {
      return SdrFmState.disabled;
    }
    if (status != SdrStatus.connected) return SdrFmState.disconnected;
    if (!sdrFmInRange(channel, settings.frequency, settings.sampleRate)) {
      return SdrFmState.outOfRange;
    }
    if (!sdrFmEligible(
      _fmChannels,
      settings.frequency,
      settings.sampleRate,
      selectedId: _selectedFmChannelId,
    ).any((candidate) => candidate.id == channel.id)) {
      return SdrFmState.capacity;
    }
    return (_fmOpen[channel.id] ?? channel.squelch == 0)
        ? SdrFmState.listening
        : SdrFmState.squelched;
  }

  void _resetFm() {
    _fmRevision++;
    _fmOpen.clear();
    if (_fmChannels.isNotEmpty && status != SdrStatus.disconnected) {
      DataBroker.dispatch(
        deviceId: 1,
        name: sdrFmReset,
        data: DataBroker.isClient,
        store: false,
      );
    }
  }

  void _onFmBatch(SdrFmBatch batch) {
    _commands?.send(_Signal.fmConsumed);
    if (batch.fmRevision != _fmRevision) return;
    if (batch.gap) {
      DataBroker.dispatch(
        deviceId: 1,
        name: sdrFmGap,
        data: DataBroker.isClient,
        store: false,
      );
      _fmBroker?.logError('SDR FM: Audio processing fell behind.');
    }
    var changed = false;
    for (final output in batch.outputs) {
      final channel = _fmChannels
          .where((value) => value.id == output.id)
          .firstOrNull;
      if (channel == null) continue;
      if (_fmOpen[output.id] != output.open) {
        _fmOpen[output.id] = output.open;
        changed = true;
      }
      final pcm = output.pcm?.materialize().asUint8List();
      if (pcm == null && channel.usage != SdrFmUsage.voice) continue;
      DataBroker.dispatch(
        deviceId: 1,
        name: sdrFmAudio,
        data: {
          'channel': channel.toJson(),
          'open': output.open,
          'monitor': _fmMonitorId == channel.id,
          'detached': DataBroker.isClient,
          'data': pcm,
        },
        store: false,
      );
    }
    if (changed) notifyListeners();
  }

  Future<void> connect(SdrSource source, SdrSettings settings) async {
    if (_status != SdrStatus.disconnected) return;
    _source = source;
    _settings = settings;
    _error = null;
    _usbErrorCode = null;
    _status = SdrStatus.connecting;
    final events = _events = ReceivePort();
    events.listen((Object? message) => _onEvent(events, message));
    notifyListeners();
    try {
      final isolate = await Isolate.spawn(
        _runReceiver,
        (
          events.sendPort,
          source,
          _revision,
          settings,
          _usbOpener,
          (
            fmRevision: _fmRevision,
            channels: _fmChannels,
            selectedId: _selectedFmChannelId,
          ),
        ),
        onError: events.sendPort,
        onExit: events.sendPort,
        debugName: source is SdrUsbSource ? 'rtl_sdr_usb' : 'rtl_tcp',
      );
      if (_events == events) {
        _isolate = isolate;
        _commands?.send(_Signal.start);
      } else {
        isolate.kill(priority: Isolate.immediate);
      }
    } on IsolateSpawnException catch (error) {
      if (_events == events) _failed(error.toString());
    }
  }

  void _onEvent(ReceivePort events, Object? message) {
    if (events != _events) return;
    switch (message) {
      case final SendPort commands:
        _commands = commands;
        commands.send((
          fmRevision: _fmRevision,
          channels: _fmChannels,
          selectedId: _selectedFmChannelId,
        ));
        if (_isolate != null) commands.send(_Signal.start);
      case final _Tuner tuner:
        _tuner = tuner;
        _status = SdrStatus.connected;
        if (_selectedFmChannelId case final id?) {
          final selected = _fmChannels
              .where((channel) => channel.id == id)
              .firstOrNull;
          if (selected != null) _tuneFmChannel(selected);
        }
        notifyListeners();
      case (:final int revision, :final Uint8List levels):
        _requested = false;
        if (revision == _revision) {
          _rows.add(levels);
        } else if (_rows.hasListener) {
          requestRow();
        }
      case final SdrFmBatch batch:
        _onFmBatch(batch);
      case final _FmDiscontinuity discontinuity:
        if (discontinuity.fmGapRevision == _fmRevision) {
          DataBroker.dispatch(
            deviceId: 1,
            name: sdrFmGap,
            data: DataBroker.isClient,
            store: false,
          );
          _fmBroker?.logError('SDR FM: The USB receiver lost IQ samples.');
        }
      case (:final int code, :final String message):
        _usbErrorCode = code;
        _failed(message);
      case final String error:
        _failed(error);
      case [final String error, String _]:
        _failed(error);
      case null:
        _failed('The SDR worker stopped unexpectedly.');
    }
  }

  void configure(SdrSettings settings) {
    if (status == SdrStatus.connecting || settings == _settings) return;
    _settings = settings;
    if (status == SdrStatus.connected) {
      _resetFm();
      _commands!.send((
        revision: ++_revision,
        settings: settings,
        fmRevision: _fmRevision,
      ));
    }
    notifyListeners();
  }

  void requestRow() {
    if (status != SdrStatus.connected || _requested) return;
    _requested = true;
    _commands!.send(_Signal.row);
  }

  void _failed(String error) {
    _error = error;
    debugPrint('SDR: $error');
    disconnect();
  }

  void disconnect() {
    if (_status == SdrStatus.disconnected) return;
    _stop();
    notifyListeners();
  }

  void _stop() {
    _resetFm();
    _events?.close();
    _events = null;
    final commands = _commands;
    if (_isolate != null && commands != null) {
      commands.send(_Signal.stop);
    } else {
      _isolate?.kill(priority: Isolate.immediate);
    }
    _isolate = null;
    _commands = null;
    _requested = false;
    _tuner = null;
    _status = SdrStatus.disconnected;
    _revision++;
  }

  @override
  void dispose() {
    _stop();
    _fmBroker?.dispose();
    unawaited(_rows.close());
    super.dispose();
  }
}

/// Worker isolate state shared by the rtl_tcp and USB transports.
class _Worker {
  _Worker(this.events, this.revision, this.fmConfig);

  final SendPort events;
  final commands = ReceivePort();
  final start = Completer<void>();
  final _stopHandlers = <void Function()>[];
  bool stopped = false;
  bool requested = false;
  int revision;
  _ConfigureFm fmConfig;
  late final SdrFmWorker fm = SdrFmWorker(fmConfig.fmRevision, events.send);
  void Function()? configureFm;
  int iqPosition = 0;
  int _fmResumeAt = 0;
  void Function(_Configure)? configure;
  Timer? _frames;

  void listen() {
    commands.listen((Object? command) {
      switch (command) {
        case _Signal.start:
          if (!start.isCompleted) start.complete();
        case _Signal.row:
          requested = true;
        case _Signal.fmConsumed:
          fm.consumed();
        case _Signal.stop:
          stop();
          if (!start.isCompleted) start.complete();
        case final _Configure update:
          configure?.call(update);
        case final _ConfigureFm update:
          if (update.fmRevision == fmConfig.fmRevision) return;
          fmConfig = update;
          configureFm?.call();
      }
    });
    events.send(commands.sendPort);
  }

  void onStop(void Function() handler) => _stopHandlers.add(handler);

  void stop() {
    if (stopped) return;
    stopped = true;
    _frames?.cancel();
    fm.close();
    for (final handler in _stopHandlers) {
      handler();
    }
    commands.close();
  }

  void resetFm(SdrSettings settings, {bool settle = false}) {
    fm.revision = fmConfig.fmRevision;
    if (settle) {
      _fmResumeAt = (iqPosition + 2 * (settings.sampleRate ~/ 4) + 1) & ~1;
    }
    fm.configure(
      fmConfig.channels,
      settings.frequency,
      settings.sampleRate,
      selectedId: fmConfig.selectedId,
      discardBytes: math.max(iqPosition & 1, _fmResumeAt - iqPosition),
    );
  }

  void applyFmRevision(int revision) {
    if (revision > fmConfig.fmRevision) {
      fmConfig = (
        fmRevision: revision,
        channels: fmConfig.channels,
        selectedId: fmConfig.selectedId,
      );
    }
  }

  void addIq(_WaterfallFft fft, Uint8List chunk, int start) {
    fft.add(chunk, start, capture: requested);
    fm.add(chunk, start);
    iqPosition += chunk.length - start;
  }

  void sendRows(_WaterfallFft fft) {
    _frames = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!requested) return;
      final levels = fft.takeRow();
      if (levels == null) return;
      requested = false;
      final _Row row = (revision: revision, levels: levels);
      events.send(row);
    });
  }
}

Future<void> _runReceiver(
  (SendPort, SdrSource, int, SdrSettings, SdrUsbOpener, _ConfigureFm) args,
) async {
  final (events, source, initialRevision, initialSettings, openUsb, fm) = args;
  final worker = _Worker(events, initialRevision, fm)..listen();
  try {
    await worker.start.future;
    if (worker.stopped) return;
    switch (source) {
      case final SdrTcpSource tcp:
        await _runTcp(worker, tcp, initialSettings);
      case final SdrUsbSource usb:
        await _runUsb(worker, usb, initialSettings, openUsb);
    }
  } finally {
    worker.stop();
  }
}

Future<void> _runTcp(
  _Worker worker,
  SdrTcpSource source,
  SdrSettings initialSettings,
) async {
  final events = worker.events;
  ConnectionTask<Socket>? attempt;
  Socket? socket;
  Timer? handshake;
  worker.onStop(() {
    attempt?.cancel();
    socket?.destroy();
    handshake?.cancel();
  });
  try {
    final connection = socket =
        await Socket.startConnect(source.host, source.port)
            .then((task) {
              attempt = task;
              if (worker.stopped) task.cancel();
              return task.socket.then((connection) {
                if (worker.stopped) connection.destroy();
                return connection;
              });
            })
            .timeout(
              _timeout,
              onTimeout: () {
                attempt?.cancel();
                throw const SocketException('Timed out connecting to rtl_tcp.');
              },
            );
    attempt = null;
    if (worker.stopped) return;
    connection.setOption(SocketOption.tcpNoDelay, true);
    final fft = _WaterfallFft();
    final header = Uint8List(12);
    var headerLength = 0;
    SdrSettings? applied;

    void applySettings(SdrSettings settings) {
      connection.add(_encodeSettings(settings, applied));
      applied = settings;
      fft.configure(settings.sampleRate);
      worker.resetFm(settings, settle: true);
    }

    worker.configureFm = () {
      if (applied case final settings?) worker.resetFm(settings);
    };
    worker.configure = (update) {
      worker.revision = update.revision;
      worker.applyFmRevision(update.fmRevision);
      applySettings(update.settings);
    };
    handshake = Timer(_timeout, () {
      events.send('Timed out waiting for the rtl_tcp header.');
      connection.destroy();
    });
    worker.sendRows(fft);

    await for (final chunk in connection.timeout(_timeout)) {
      var start = 0;
      if (headerLength < header.length) {
        start = math.min(header.length - headerLength, chunk.length);
        header.setRange(headerLength, headerLength + start, chunk);
        headerLength += start;
        if (headerLength < header.length) continue;
        if (ByteData.sublistView(header).getUint32(0) != 0x52544c30) {
          throw const FormatException('Expected an RTL0 header from rtl_tcp.');
        }
        handshake.cancel();
        final info = ByteData.sublistView(header);
        final _Tuner tuner = (
          type: info.getUint32(4),
          gainSteps: info.getUint32(8),
          name: null,
        );
        applySettings(initialSettings);
        events.send(tuner);
      }
      worker.addIq(fft, chunk, start);
    }
    if (!worker.stopped) {
      events.send('The rtl_tcp server closed the connection.');
    }
  } on SocketException catch (error) {
    if (!worker.stopped) events.send(error.toString());
  } on TimeoutException {
    if (!worker.stopped) {
      events.send('Timed out waiting for IQ data from rtl_tcp.');
    }
  } on FormatException catch (error) {
    events.send(error.message);
  } finally {
    handshake?.cancel();
    socket?.destroy();
  }
}

// A detached window may try to open the dongle while the window handing it
// over is still releasing it, so busy/access errors are retried briefly.
const _usbOpenRetry = Duration(seconds: 3);

Future<void> _runUsb(
  _Worker worker,
  SdrUsbSource source,
  SdrSettings initialSettings,
  SdrUsbOpener openUsb,
) async {
  final events = worker.events;
  SdrUsbDevice? device;
  Rtl2832u? rtl;
  try {
    final deadline = DateTime.now().add(_usbOpenRetry);
    while (true) {
      try {
        device = openUsb(source);
        break;
      } on SdrUsbException catch (error) {
        final retry =
            error.code == sdrUsbErrorBusy || error.code == sdrUsbErrorAccess;
        if (!retry || DateTime.now().isAfter(deadline)) rethrow;
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
      if (worker.stopped) return;
    }
    if (worker.stopped) return;
    final dongle = device;
    final radio = rtl = Rtl2832u.open(RtlCom(dongle));
    final fft = _WaterfallFft();
    SdrSettings? applied;

    void applySettings(SdrSettings settings) {
      final previous = applied;
      if (settings.ppm != previous?.ppm) {
        radio.setFrequencyCorrection(settings.ppm);
      }
      if (settings.sampleRate != previous?.sampleRate) {
        radio.setSampleRate(settings.sampleRate);
      }
      if (settings.frequency != previous?.frequency) {
        radio.setCenterFrequency(settings.frequency);
      }
      if (previous == null || settings.gain != previous.gain) {
        radio.setGain(settings.gain);
      }
      if (settings.digitalAgc != previous?.digitalAgc) {
        radio.setDigitalAgc(settings.digitalAgc);
      }
      applied = settings;
      fft.configure(settings.sampleRate);
      worker.resetFm(settings, settle: true);
    }

    // Settings are applied between reads, so the row revision only changes
    // once the dongle is retuned.
    _Configure? pending;
    worker.configure = (update) => pending = update;
    worker.configureFm = () {
      if (pending == null) {
        if (applied case final settings?) worker.resetFm(settings);
      }
    };
    applySettings(initialSettings);
    radio.resetBuffer();
    dongle.start();
    worker.sendRows(fft);
    final _Tuner tuner = (
      type: radio.tuner.type,
      gainSteps: 16,
      name: radio.tuner.name,
    );
    events.send(tuner);
    var lastDropped = dongle.dropped;
    while (!worker.stopped) {
      if (pending case final update?) {
        pending = null;
        worker.applyFmRevision(update.fmRevision);
        final previous = applied!;
        final newCapture =
            sdrFmEligible(
              worker.fmConfig.channels,
              update.settings.frequency,
              update.settings.sampleRate,
              selectedId: worker.fmConfig.selectedId,
            ).isNotEmpty &&
            (previous.frequency != update.settings.frequency ||
                previous.sampleRate != update.settings.sampleRate ||
                previous.ppm != update.settings.ppm);
        if (newCapture) {
          dongle.stop();
          worker.iqPosition = 0;
        }
        applySettings(update.settings);
        if (newCapture) {
          radio.resetBuffer();
          dongle.start();
          lastDropped = dongle.dropped;
        }
        worker.revision = update.revision;
      }
      final samples = dongle.read(20);
      final dropped = dongle.dropped;
      if (dropped != lastDropped) {
        lastDropped = dropped;
        final settings = applied!;
        if (sdrFmEligible(
          worker.fmConfig.channels,
          settings.frequency,
          settings.sampleRate,
          selectedId: worker.fmConfig.selectedId,
        ).isNotEmpty) {
          // The drop count does not locate the gap inside the ring. Replace
          // the capture rather than decode across a potentially spliced frame.
          dongle.stop();
          radio.resetBuffer();
          dongle.start();
          lastDropped = dongle.dropped;
          worker.iqPosition = 0;
          worker.resetFm(settings, settle: true);
          fft.configure(settings.sampleRate);
          events.send((fmGapRevision: worker.fmConfig.fmRevision));
          await Future<void>.delayed(Duration.zero);
          continue;
        }
      }
      if (samples.isNotEmpty) {
        worker.addIq(fft, samples, 0);
      }
      // Let commands and the row timer run between reads.
      await Future<void>.delayed(Duration.zero);
    }
  } on SdrUsbException catch (error) {
    if (!worker.stopped) {
      final _UsbError failure = (code: error.code, message: error.toString());
      events.send(failure);
    }
  } on RtlUnsupportedTunerException catch (error) {
    events.send(error.toString());
  } on R82xxException catch (error) {
    if (!worker.stopped) events.send(error.toString());
  } finally {
    final dongle = device;
    if (dongle != null) {
      try {
        dongle.stop();
        rtl?.close();
      } on Exception {
        // The dongle may already be unplugged.
      }
      dongle.close();
    }
  }
}

Uint8List _encodeSettings(SdrSettings settings, SdrSettings? previous) {
  final bytes = ByteData(30);
  var offset = 0;
  void command(int opcode, int value) {
    bytes
      ..setUint8(offset, opcode)
      ..setUint32(offset + 1, value.toUnsigned(32));
    offset += 5;
  }

  if (settings.sampleRate != previous?.sampleRate) {
    command(0x02, settings.sampleRate);
  }
  if (settings.frequency != previous?.frequency) {
    command(0x01, settings.frequency);
  }
  if (settings.ppm != previous?.ppm) command(0x05, settings.ppm);
  final gain = settings.gain;
  if (previous == null || (gain == null) != (previous.gain == null)) {
    command(0x03, gain == null ? 0 : 1);
  }
  if (gain != null && gain != previous?.gain) command(0x04, gain);
  if (settings.digitalAgc != previous?.digitalAgc) {
    command(0x08, settings.digitalAgc ? 1 : 0);
  }
  return Uint8List.sublistView(bytes, 0, offset);
}

class _WaterfallFft {
  static const _blockBytes = sdrFftSize * 2;
  static const _maxWindows = 8;
  static const _powerScale = 1 / (64 * sdrFftSize * 64 * sdrFftSize);
  final _fft = SpectrogramFft(sdrFftSize);
  final _window = Float64List.fromList(
    List.generate(
      sdrFftSize,
      (i) => 0.5 - 0.5 * math.cos(2 * math.pi * i / sdrFftSize),
    ),
  );
  final _iq = Uint8List(_blockBytes);
  final _re = Float64List(sdrFftSize);
  final _im = Float64List(sdrFftSize);
  final _power = Float64List(sdrFftSize);
  int _position = 0;
  int _next = 0;
  int _filled = 0;
  int _windows = 0;
  int _stride = _blockBytes;

  void configure(int sampleRate) {
    // Drop about 150 ms of IQ already in flight, without losing I/Q alignment.
    _next = (_position + (sampleRate * 3 ~/ 10) + 1) & ~1;
    _stride = math.max(_blockBytes, (sampleRate ~/ 160) * 2);
    _filled = 0;
    _clearPower();
  }

  void add(Uint8List bytes, int start, {required bool capture}) {
    final base = _position - start;
    _position = base + bytes.length;
    if (!capture || _windows == _maxWindows) return;
    if (_filled == 0) _next = math.max(_next, (base + start + 1) & ~1);
    while (_next + _filled < _position && _windows < _maxWindows) {
      final index = _next + _filled - base;
      final length = math.min(_blockBytes - _filled, bytes.length - index);
      _iq.setRange(_filled, _filled + length, bytes, index);
      _filled += length;
      if (_filled < _blockBytes) break;
      _accumulate();
      _filled = 0;
      _next += _stride;
    }
  }

  void _accumulate() {
    for (var i = 0; i < sdrFftSize; i++) {
      final weight = _window[i];
      _re[i] = (_iq[2 * i] - 127.5) * weight;
      _im[i] = (_iq[2 * i + 1] - 127.5) * weight;
    }
    _fft.forward(_re, _im);
    for (var i = 0; i < sdrFftSize; i++) {
      final bin = (i + sdrFftSize ~/ 2) % sdrFftSize;
      _power[i] += _re[bin] * _re[bin] + _im[bin] * _im[bin];
    }
    _windows++;
  }

  Uint8List? takeRow() {
    if (_windows == 0) return null;
    final row = Uint8List(sdrFftSize);
    final scale = _powerScale / _windows;
    for (var i = 0; i < row.length; i++) {
      final db = 10 / math.ln10 * math.log(math.max(1e-8, scale * _power[i]));
      row[i] = ((db + 80) * 255 / 80).round().clamp(0, 255);
    }
    _filled = 0;
    _clearPower();
    return row;
  }

  void _clearPower() {
    _windows = 0;
    _power.fillRange(0, _power.length, 0);
  }
}
