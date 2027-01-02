// Copyright 2027 Ylian Saint-Hilaire - Apache 2.0
import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import '../radio/pcm_player.dart';
import '../radio/software_modem.dart';
import '../services/data_broker_client.dart';
import 'sdr_fm_channel.dart';

/// The main window owns the modem, Comms and speaker even when the SDR is
/// detached. Only native-demodulated PCM crosses the window boundary.
class SdrFmRouter {
  SdrFmRouter(this._modem) {
    _broker.subscribe(
      deviceId: 1,
      name: sdrFmAudio,
      callback: (_, _, data) => _onAudio(data),
    );
    _broker.subscribe(
      deviceId: 1,
      name: sdrFmReset,
      callback: (_, _, data) {
        if (data == _detached) reset();
      },
    );
    _broker.subscribe(
      deviceId: 1,
      name: sdrFmGap,
      callback: (_, _, data) {
        if (data != _detached) return;
        _resetStreams();
        _speakerQueue.clear();
      },
    );
    _broker.subscribe(
      deviceId: 1,
      name: sdrFmMonitor,
      callback: (_, _, data) {
        if (data == _detached) _stopSpeaker();
      },
    );
  }

  final SoftwareModem _modem;
  final _broker = DataBrokerClient();
  final _modems = <int>{};
  final _runs = <int, int>{};
  final _sourceIds = <int, int>{};
  int _nextSourceId = sdrFmAudioDeviceIdStart;
  PcmPlayer? _player;
  final _speakerQueue = Queue<Uint8List>();
  static const _sampleRate = 32000;
  // Leave headroom below the shared Windows output's 800 ms queue limit.
  static const _maxBufferedFrames = _sampleRate * 600 ~/ 1000;
  int _bufferedFrames = 0;
  bool _setupFailed = false;
  bool _feedFailed = false;
  bool _playing = false;
  int _playerGeneration = 0;
  bool _detached = false;

  void setDetached(bool value) {
    if (value == _detached) return;
    reset();
    _detached = value;
  }

  void _onAudio(Object? value) {
    if (value case {
      'channel': final Object? config,
      'open': final bool open,
      'monitor': final bool monitor,
      'detached': final bool detached,
      'data': final Uint8List? pcm,
    } when detached == _detached) {
      final channel = SdrFmChannel.fromJson(config);
      if (channel == null) return;
      final id = _sourceIds.putIfAbsent(channel.id, () => _nextSourceId++);
      if (channel.usage == SdrFmUsage.voice) {
        if (!open) {
          _endVoice(id);
        } else if (pcm != null && pcm.isNotEmpty) {
          _voice(id, channel, pcm);
          if (monitor && !_setupFailed) {
            if (_speakerQueue.length == 8) _speakerQueue.removeFirst();
            _speakerQueue.add(pcm);
            unawaited(_play());
          }
        }
      } else if (pcm != null && pcm.isNotEmpty) {
        if (_modems.add(id)) {
          final aprs = channel.usage == SdrFmUsage.aprs;
          _modem.registerExternalSource(
            sourceId: id,
            mode: channel.usage == SdrFmUsage.psk2400
                ? SoftwareModemMode.psk2400
                : SoftwareModemMode.afsk1200,
            fecEnabled: true,
            attributeDeviceId: id,
            channelName: aprs ? 'APRS' : channel.name,
            passiveMonitor: true,
          );
        }
        _modem.feedExternalSamples(id, pcm);
      }
    }
  }

  void _voice(int id, SdrFmChannel channel, Uint8List pcm) {
    final started = _runs.putIfAbsent(id, () {
      final now = DateTime.now().millisecondsSinceEpoch;
      _publishVoice(id, 'AudioDataStart', {
        'startTime': now,
        'channelName': channel.name,
        'frequencyHz': channel.frequency,
      });
      return now;
    });
    _publishVoice(id, 'AudioDataAvailable', {
      'data': pcm,
      'offset': 0,
      'length': pcm.length,
      'channelName': channel.name,
      'frequencyHz': channel.frequency,
      'audioRunStartTime': started,
    });
  }

  void _endVoice(int id) {
    if (_runs.remove(id) case final started?) {
      _publishVoice(id, 'AudioDataEnd', {'startTime': started});
    }
  }

  void _publishVoice(int id, String event, Map<String, Object> data) {
    _broker.dispatch(
      deviceId: id,
      name: event,
      data: {...data, 'transmit': false, 'muted': false},
      store: false,
    );
  }

  Future<void> _play() async {
    if (_playing) return;
    _playing = true;
    try {
      while (_speakerQueue.isNotEmpty) {
        final generation = _playerGeneration;
        var player = _player;
        if (player == null) {
          player = PcmPlayer();
          var attached = false;
          try {
            await player.setup(
              sampleRate: _sampleRate,
              channelCount: 1,
              deviceId: _broker.getValue<String>(0, 'OutputAudioDevice'),
            );
            if (generation != _playerGeneration) continue;
            player.setFeedCallback((remaining) => _bufferedFrames = remaining);
            player.start();
            _player = player;
            attached = true;
          } on Exception catch (error) {
            if (generation == _playerGeneration) {
              _setupFailed = true;
              _speakerQueue.clear();
              _broker.logError('SDR FM: Could not open audio output: $error');
            }
            continue;
          } finally {
            if (!attached) await _releaseSpeaker(player);
          }
        }
        final pcm = _speakerQueue.removeFirst();
        final frames = pcm.length ~/ 2;
        if (_bufferedFrames + frames > _maxBufferedFrames) continue;
        final samples = pcm.offsetInBytes.isEven
            ? Int16List.view(pcm.buffer, pcm.offsetInBytes, frames)
            : Int16List.sublistView(Uint8List.fromList(pcm), 0, frames * 2);
        _bufferedFrames += frames;
        try {
          await player.feed(samples);
          if (generation == _playerGeneration) _feedFailed = false;
        } on Exception catch (error) {
          if (generation != _playerGeneration) continue;
          _bufferedFrames = 0;
          if (!_feedFailed) {
            _broker.logError('SDR FM: Could not feed audio output: $error');
            _feedFailed = true;
          }
        }
      }
    } finally {
      _playing = false;
    }
  }

  void reset() {
    _resetStreams();
    _stopSpeaker();
  }

  void _resetStreams() {
    for (final id in _runs.keys.toList()) {
      _endVoice(id);
    }
    for (final id in _modems) {
      _modem.unregisterExternalSource(id);
    }
    _modems.clear();
  }

  void _stopSpeaker() {
    _speakerQueue.clear();
    _playerGeneration++;
    _bufferedFrames = 0;
    _setupFailed = false;
    _feedFailed = false;
    final player = _player;
    _player = null;
    if (player != null) {
      player.setFeedCallback(null);
      unawaited(_releaseSpeaker(player));
    }
  }

  Future<void> _releaseSpeaker(PcmPlayer player) async {
    try {
      await player.release();
    } on Exception catch (error) {
      _broker.logError('SDR FM: Could not release audio output: $error');
    }
  }

  void dispose() {
    reset();
    _broker.dispose();
  }
}
