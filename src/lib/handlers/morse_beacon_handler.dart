/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:async';
import 'dart:typed_data';

import '../radio/morse_code_engine.dart';
import '../radio/radio_models.dart';
import '../services/bluetooth_service.dart';
import '../services/data_broker.dart';
import '../services/data_broker_client.dart';

class MorseBeaconSettings {
  const MorseBeaconSettings({
    required this.callsign,
    this.intervalMinutes = 10,
    this.wpm = 15,
    this.clearSeconds = 10,
  });

  final String callsign;
  final int intervalMinutes;
  final int wpm;
  final int clearSeconds;

  static bool validCallsign(String callsign) =>
      RegExp(r'^[A-Z0-9]+(/[A-Z0-9]+)*$').hasMatch(callsign) &&
      callsign.length <= 16;

  static MorseBeaconSettings? fromMap(Object? value) {
    if (value is! Map) return null;
    final callsign = value['callsign'];
    final interval = value['intervalMinutes'];
    final wpm = value['wpm'];
    final clear = value['clearSeconds'];
    if (callsign is! String ||
        !validCallsign(callsign) ||
        interval is! int ||
        interval < 1 ||
        interval > 1440 ||
        wpm is! int ||
        wpm < 5 ||
        wpm > 40 ||
        clear is! int ||
        clear < 1 ||
        clear > 300) {
      return null;
    }
    return MorseBeaconSettings(
      callsign: callsign,
      intervalMinutes: interval,
      wpm: wpm,
      clearSeconds: clear,
    );
  }

  Map<String, Object> toMap() => {
    'callsign': callsign,
    'intervalMinutes': intervalMinutes,
    'wpm': wpm,
    'clearSeconds': clearSeconds,
  };
}

enum MorseBeaconPhase { countdown, waiting, sending, unavailable, failed }

typedef MorseBeaconTuning = ({
  int region,
  int vfo,
  int configuredVfo,
  int channel,
  int rxHz,
  int txHz,
});

class MorseBeaconTarget {
  const MorseBeaconTarget({
    required this.tuning,
    required this.label,
    required this.clear,
    required this.transmit,
    required this.cancel,
  });

  final MorseBeaconTuning tuning;
  final String label;
  final bool clear;
  final Future<ExclusiveAudioResult> Function(int id, Uint8List pcm) transmit;
  final void Function(int id) cancel;
}

class MorseBeaconHandler {
  MorseBeaconHandler({
    MorseBeaconTarget? Function(int deviceId)? readTarget,
    Duration Function()? now,
  }) : _readTarget = readTarget ?? _physicalTarget,
       _now = now ?? (() => _clock.elapsed);

  static final _clock = Stopwatch()..start();
  static const settingsKey = 'MorseBeaconSettings';
  static const stateKey = 'MorseBeaconState';
  static const startCommand = 'StartMorseBeacon';
  static const sendCommand = 'SendMorseBeaconNow';
  static const cancelCommand = 'CancelMorseBeacon';

  final _broker = DataBrokerClient();
  final MorseBeaconTarget? Function(int) _readTarget;
  final Duration Function() _now;
  final Set<int> _voiceTransmitting = {};
  DataBrokerClient? _radioEvents;
  Timer? _timer;
  _MorseBeaconSession? _session;
  int _nextId = 0;
  (MorseBeaconPhase, String, int)? _published;

  void init() {
    _broker.subscribe(deviceId: 1, name: startCommand, callback: _onStart);
    _broker.subscribe(
      deviceId: 1,
      name: sendCommand,
      callback: (_, _, _) {
        final session = _session;
        if (session == null || session.jobId != null) return;
        session.due = _now();
        _update();
      },
    );
    _broker.subscribe(
      deviceId: 1,
      name: cancelCommand,
      callback: (_, _, _) => _stop(),
    );
    for (final key in ['SelectedRadioDeviceId', 'AllowTransmit']) {
      _broker.subscribe(
        deviceId: key == 'AllowTransmit' ? 0 : 1,
        name: key,
        callback: (_, _, _) => _update(),
      );
    }
    _broker.subscribe(
      deviceId: DataBroker.allDevices,
      name: 'VoiceTransmitStateChanged',
      callback: (deviceId, _, data) {
        if (data is Map && data['transmitting'] == true) {
          _voiceTransmitting.add(deviceId);
        } else {
          _voiceTransmitting.remove(deviceId);
        }
        if (_session?.deviceId == deviceId) _update();
      },
    );
  }

  int? get _selectedDevice => _broker.getValue<int>(1, 'SelectedRadioDeviceId');
  bool get _allowTransmit => _broker.getValue<int>(0, 'AllowTransmit', 0) == 1;

  void _onStart(int deviceId, String name, Object? data) {
    if (_session != null) return;
    final settings = MorseBeaconSettings.fromMap(data);
    final selected = _selectedDevice;
    final requested = data is Map ? data['deviceId'] : null;
    final target = _allowTransmit && selected != null && selected == requested
        ? _readTarget(selected)
        : null;
    if (settings == null || selected == null || target == null) {
      final reason = settings == null
          ? 'invalid settings'
          : !_allowTransmit
          ? 'transmit is not allowed in settings'
          : selected == null || selected != requested
          ? 'the selected radio changed'
          : _readTarget == _physicalTarget
          ? _physicalUnavailableReason(selected) ?? 'radio not ready'
          : 'radio not ready';
      _broker.logError('[MorseBeacon] Cannot arm: $reason.');
      _publish(MorseBeaconPhase.unavailable, '', 0);
      return;
    }

    final session = _MorseBeaconSession(
      deviceId: selected,
      target: target,
      settings: settings,
      pcm: MorseCodeEngine.generateMorsePcm16(
        settings.callsign,
        wpm: settings.wpm,
      ),
      due: _now() + Duration(minutes: settings.intervalMinutes),
    );
    _session = session;
    final events = _radioEvents = DataBrokerClient();
    for (final key in [
      'State',
      'AudioState',
      'HtStatus',
      'Settings',
      'RegionChange',
      'VfoChannels',
      'Channel_${target.tuning.channel}',
      'FreqModeActive',
      'LockState',
    ]) {
      events.subscribe(
        deviceId: selected,
        name: key,
        callback: (_, _, _) => _update(),
      );
    }
    _broker.dispatch(deviceId: 0, name: settingsKey, data: settings.toMap());
    _timer = Timer.periodic(
      const Duration(milliseconds: 200),
      (_) => _update(),
    );
    _update();
  }

  void _update() {
    final session = _session;
    if (session == null) return;
    final target = _allowTransmit && _selectedDevice == session.deviceId
        ? _readTarget(session.deviceId)
        : null;
    if (target == null || target.tuning != session.target.tuning) {
      _broker.logInfo('[MorseBeacon] Stopped: radio or channel changed.');
      _stop();
      return;
    }
    final now = _now();
    if (target.clear && !_voiceTransmitting.contains(session.deviceId)) {
      session.clearSince ??= now;
    } else {
      session.clearSince = null;
    }
    if (session.jobId != null) return;

    final remaining = session.due - now;
    if (remaining > Duration.zero) {
      _publish(
        MorseBeaconPhase.countdown,
        target.label,
        (remaining.inMicroseconds + 999999) ~/ 1000000,
      );
    } else if (session.clearSince == null ||
        now - session.clearSince! <
            Duration(seconds: session.settings.clearSeconds)) {
      _publish(MorseBeaconPhase.waiting, target.label, 0);
    } else {
      final id = ++_nextId;
      session.jobId = id;
      _publish(MorseBeaconPhase.sending, target.label, 0);
      if (_session == session) unawaited(_send(session, target, id));
    }
  }

  Future<void> _send(
    _MorseBeaconSession session,
    MorseBeaconTarget target,
    int id,
  ) async {
    final result = await target.transmit(id, session.pcm);
    if (_session == session && result == ExclusiveAudioResult.cancelled) {
      _update();
    }
    if (_session != session) return;
    session.jobId = null;
    session.clearSince = null;
    switch (result) {
      case ExclusiveAudioResult.sent:
        session.due =
            _now() + Duration(minutes: session.settings.intervalMinutes);
      case ExclusiveAudioResult.busy:
        break;
      case ExclusiveAudioResult.cancelled:
      case ExclusiveAudioResult.failed:
        _broker.logError('[MorseBeacon] Transmission ended: ${result.name}.');
        _stop();
        _publish(MorseBeaconPhase.failed, target.label, 0);
        return;
    }
    _update();
  }

  void _publish(MorseBeaconPhase phase, String label, int seconds) {
    final value = (phase, label, seconds);
    if (_published == value) return;
    _published = value;
    _broker.dispatch(
      deviceId: 1,
      name: stateKey,
      data: {'phase': phase.name, 'label': label, 'seconds': seconds},
    );
  }

  void _stop() {
    final session = _session;
    _session = null;
    _timer?.cancel();
    _timer = null;
    _radioEvents?.dispose();
    _radioEvents = null;
    final id = session?.jobId;
    if (id != null) session!.target.cancel(id);
    if (_published != null) {
      _published = null;
      _broker.dispatch(deviceId: 1, name: stateKey, data: null);
    }
  }

  void dispose() {
    _stop();
    _broker.dispose();
  }

  static MorseBeaconTarget? _physicalTarget(int id) => _inspectPhysical(id).$1;

  static String? _physicalUnavailableReason(int id) => _inspectPhysical(id).$2;

  /// Returns the channel the radio will transmit on, or why it is unknown.
  /// In dual watch, currChId follows the last reception (possibly the other
  /// VFO), so the selected VFO decides. In single-channel mode, currChId must
  /// confirm channel A.
  static (int?, String?) transmitChannel(
    RadioHtStatus status,
    RadioSettings settings,
  ) => switch (status.doubleChannel) {
    RadioChannelType.a => (settings.channelA, null),
    RadioChannelType.b => (settings.channelB, null),
    RadioChannelType.c => (null, 'VFO C is selected'),
    RadioChannelType.off =>
      status.currChId == settings.channelA
          ? (settings.channelA, null)
          : (null, 'the active channel could not be confirmed'),
  };

  /// Returns the beacon target for a physical radio, or the reason it cannot
  /// be used.
  static (MorseBeaconTarget?, String?) _inspectPhysical(int id) {
    final audio = BluetoothService().radioAudioForDevice(id);
    if (audio == null) return (null, 'radio audio is not available');
    if (!audio.isAudioEnabled) return (null, 'radio audio is disabled');
    final radio = audio.radio;
    final status = radio.htStatus;
    final settings = radio.settings;
    final String? reason = radio.state != RadioState.connected
        ? 'radio is not connected'
        : status == null || settings == null
        ? 'radio status is not loaded'
        : !status.isPowerOn
        ? 'radio is powered off'
        : status.isScan || settings.scan
        ? 'radio is scanning'
        : status.isRadio
        ? 'FM broadcast radio is on'
        : settings.pttLock
        ? 'PTT is locked'
        : radio.lockUsage != null && radio.lockUsage != kAudioRelayLockUsage
        ? 'radio is locked by ${radio.lockUsage}'
        : DataBroker.getValue<bool>(id, 'FreqModeActive') == true
        ? 'radio is in frequency (VFO) mode'
        : null;
    if (reason != null) return (null, reason);
    final (selectedId, vfoReason) = transmitChannel(status!, settings!);
    if (vfoReason != null) return (null, vfoReason);
    final vfo = status.doubleChannel;
    final channelId = selectedId!;
    final channel = radio.channelById(channelId);
    final String? channelReason = channel == null
        ? 'channel ${channelId + 1} is not loaded'
        : channel.txDisable
        ? 'channel "${channel.name}" has transmit disabled'
        : channel.txMod != RadioModulationType.fm
        ? 'channel "${channel.name}" is not FM'
        : channel.rxFreq <= 0 || channel.txFreq <= 0
        ? 'channel "${channel.name}" has no frequency'
        : null;
    if (channelReason != null) return (null, channelReason);
    channel!;
    final txHz = channel.talkAround ? channel.rxFreq : channel.txFreq;
    final target = MorseBeaconTarget(
      tuning: (
        region: status.currRegion,
        vfo: vfo.index,
        configuredVfo: settings.doubleChannel,
        channel: channelId,
        rxHz: channel.rxFreq,
        txHz: txHz,
      ),
      label: channel.name.isNotEmpty
          ? channel.name
          : (txHz / 1000000).toStringAsFixed(5),
      clear: status.isClearForBeacon && radio.transmitQueueLength == 0,
      transmit: audio.transmitExclusive,
      cancel: audio.cancelExclusive,
    );
    return (target, null);
  }
}

class _MorseBeaconSession {
  _MorseBeaconSession({
    required this.deviceId,
    required this.target,
    required this.settings,
    required this.pcm,
    required this.due,
  });

  final int deviceId;
  final MorseBeaconTarget target;
  final MorseBeaconSettings settings;
  final Uint8List pcm;
  Duration due;
  Duration? clearSince;
  int? jobId;
}
