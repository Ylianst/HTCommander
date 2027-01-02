// Copyright 2027 Ylian Saint-Hilaire - Apache 2.0
import 'dart:async';

import '../services/data_broker.dart';
import '../services/data_broker_client.dart';
import 'sdr_connection_preferences.dart';
import 'sdr_fm_channel.dart';
import 'sdr_receiver.dart';

const sdrRadioDeviceId = 206;
const sdrRadioCommand = 'SdrRadioCommand';
const sdrRadioInfo = 'SdrRadioInfo';

class SdrRadioController {
  SdrRadioController(this._getReceiver, {required this._isActive}) {
    _broker.subscribe(deviceId: 1, name: sdrRadioCommand, callback: _onCommand);
  }

  final SdrReceiver Function() _getReceiver;
  final bool Function() _isActive;
  final _broker = DataBrokerClient();
  SdrReceiver? _receiver;
  String? _commandError;

  void bind(SdrReceiver receiver) {
    if (identical(_receiver, receiver) && _listening) return;
    _receiver = receiver;
    _listening = true;
    receiver.addListener(_publish);
    unawaited(receiver.loadFmChannels());
    _publish();
  }

  SdrReceiver get _activeReceiver {
    bind(_receiver ?? _getReceiver());
    return _receiver!;
  }

  bool _listening = false;

  void _onCommand(int _, String _, Object? data) {
    if (!_isActive() || data is! Map || data['action'] is! String) return;
    unawaited(_handleCommand(data));
  }

  Future<void> _handleCommand(Map data) async {
    final receiver = _activeReceiver;
    _commandError = null;
    try {
      switch (data['action']) {
        case 'connect':
          if (receiver.status != SdrStatus.disconnected) return;
          final target = await SdrConnectionPreferences.load();
          if (target == null) {
            _commandError = 'Configure an SDR connection on the SDR tab first.';
            _publish();
            return;
          }
          await receiver.connect(target.source, receiver.settings);
        case 'disconnect':
          receiver.disconnect();
        case 'select':
          final id = data['id'];
          if (id != null && id is! int) {
            throw const FormatException('Invalid SDR channel selection.');
          }
          receiver.selectFmChannel(id as int?);
        case 'saveChannels':
          final channels = SdrFmChannel.decode(data['channels']);
          if (channels == null) {
            throw const FormatException('Invalid SDR FM channel list.');
          }
          await receiver.saveFmChannels(channels);
        case 'setEnabled':
          if (data['id'] is! int || data['enabled'] is! bool) {
            throw const FormatException('Invalid SDR channel setting.');
          }
          await receiver.setFmChannelEnabled(
            data['id'] as int,
            data['enabled'] as bool,
          );
        case 'setSquelch':
          if (data case {'id': final int id, 'level': final int level}) {
            await receiver.setSelectedFmSquelch(id, level);
          } else {
            throw const FormatException('Invalid SDR squelch setting.');
          }
        default:
          throw const FormatException('Unknown SDR radio command.');
      }
    } on FormatException catch (error) {
      _commandError = error.message;
      _broker.logError('SDR radio: ${error.message}');
    } on ArgumentError catch (error) {
      _commandError = error.message?.toString() ?? 'Invalid SDR channel list.';
      _broker.logError('SDR radio: $_commandError');
    } on Exception catch (error) {
      _commandError = error.toString();
      _broker.logError('SDR radio command failed: $error');
    } finally {
      _publish();
    }
  }

  void _publish() {
    final receiver = _receiver;
    if (receiver == null || !_isActive()) return;
    final status = switch (receiver.status) {
      SdrStatus.disconnected => 'Disconnected',
      SdrStatus.connecting => 'Connecting',
      SdrStatus.connected => 'Connected',
    };
    DataBroker.dispatch(
      deviceId: sdrRadioDeviceId,
      name: 'State',
      data: status,
      store: true,
    );
    DataBroker.dispatch(
      deviceId: sdrRadioDeviceId,
      name: sdrRadioInfo,
      data: {
        'status': status,
        'frequency': receiver.settings.frequency,
        'sampleRate': receiver.settings.sampleRate,
        'selectedId': receiver.selectedFmChannelId,
        'error': _commandError ?? receiver.error,
        'channels': [
          for (final channel in receiver.fmChannels)
            {...channel.toJson(), 'state': receiver.fmState(channel).name},
        ],
      },
      store: true,
    );
  }

  void dispose() {
    if (_listening) _receiver?.removeListener(_publish);
    _broker.dispose();
  }
}
