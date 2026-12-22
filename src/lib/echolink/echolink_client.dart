/*
Copyright 2026 Ylian Saint-Hilaire

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

   http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
*/

//
// echolink_client.dart - EchoLink internet radio for Data Broker device 200.
//
// Orchestrates the directory (login + station list), a single peer QSO (RTCP
// handshake, keep-alive/timeout, GSM voice), and publishes status onto the
// Data Broker at device 200. Networking and timers are injected so the logic is
// unit-testable without real sockets.
//

import 'dart:async';
import 'dart:typed_data';

import '../services/data_broker.dart';
import '../utils/pcm_sample_queue.dart';
import 'echolink_audio.dart';
import 'echolink_data_packet.dart';
import 'echolink_directory.dart';
import 'echolink_network.dart';
import 'echolink_qso.dart';
import 'echolink_station.dart';
import 'rtcp_packet.dart';

/// Data Broker device id for the internet-only EchoLink radio.
const int echoLinkDeviceId = 200;

/// High-level state of the EchoLink client.
enum EchoLinkClientState { offline, online, connecting, inQso }

/// Cancels a scheduled timer.
typedef CancelTimer = void Function();

/// Timer source, injectable for testing.
abstract class Scheduler {
  CancelTimer periodic(Duration d, void Function() cb);
  CancelTimer oneShot(Duration d, void Function() cb);
}

/// Default [Scheduler] backed by dart:async [Timer].
class RealScheduler implements Scheduler {
  @override
  CancelTimer periodic(Duration d, void Function() cb) {
    final Timer t = Timer.periodic(d, (_) => cb());
    return t.cancel;
  }

  @override
  CancelTimer oneShot(Duration d, void Function() cb) {
    final Timer t = Timer(d, cb);
    return t.cancel;
  }
}

class EchoLinkClient {
  final String localCallsign;
  final String localPassword;
  final String localName;
  final String localInfo;
  final List<String> directoryServers;

  final EchoLinkNetwork network;
  final Scheduler scheduler;

  /// Fired with one decoded voice packet of received audio at [sampleRate]
  /// (640 samples at 8 kHz, 2560 at 32 kHz).
  void Function(Int16List pcm)? onAudio;

  /// Fired with received chat messages.
  void Function(EchoLinkChat chat)? onChat;

  /// Fired with received station-info messages.
  void Function(String info)? onInfo;

  /// Fired with human-readable diagnostics about inbound UDP packet flow, for
  /// the Debug tab: the first control (SDES) and voice packets received from the
  /// connected station, and packets arriving from an unexpected source address
  /// (a common "connected but no audio" cause behind NAT/routers).
  void Function(String message)? onDiagnostic;

  /// Fired when the client state changes.
  void Function(EchoLinkClientState state)? onStateChanged;

  /// Fired with the latest station list after [refreshStations].
  void Function(DirectoryListing listing)? onStations;

  EchoLinkClientState _state = EchoLinkClientState.offline;
  EchoLinkQso? _qso;
  StationData? _remoteStation;
  String? _remoteHost;
  CancelTimer? _keepAlive;
  CancelTimer? _audioPrime;
  int _audioPrimeTicks = 0;
  CancelTimer? _timeout;
  bool _opened = false;
  bool _online = false;

  // Inbound-packet diagnostics for the current QSO (surfaced via onDiagnostic).
  int _rxVoicePackets = 0;
  int _rxControlPackets = 0;
  final Set<String> _loggedStrangerHosts = <String>{};

  // True once at least one datagram has been received on the audio port for the
  // current QSO. The QSO handshake completes on the control port (SDES), but we
  // don't report the connection as fully "Connected" until inbound audio-port
  // UDP is confirmed flowing — otherwise we stay in the "Connecting" state.
  bool _audioPortSeen = false;

  final PcmSampleQueue _txBuffer = PcmSampleQueue();

  StreamSubscription<EchoLinkDatagram>? _audioSub;
  StreamSubscription<EchoLinkDatagram>? _controlSub;

  /// PCM rate for [sendAudio] and [onAudio]: 8000, or 32000 to resample inside
  /// the (native) GSM codec.
  final int sampleRate;

  EchoLinkClient({
    required this.localCallsign,
    this.localPassword = '',
    this.localName = '',
    this.localInfo = '',
    List<String>? directoryServers,
    required this.network,
    Scheduler? scheduler,
    this.sampleRate = 8000,
  }) : directoryServers = directoryServers ?? defaultDirectoryServers,
       scheduler = scheduler ?? RealScheduler();

  /// Samples per voice packet at [sampleRate].
  int get _packetSamples =>
      EchoLinkAudioEncoder.samplesPerPacket * sampleRate ~/ 8000;

  EchoLinkClientState get state => _state;
  StationData? get connectedStation => _remoteStation;

  void _setState(EchoLinkClientState s) {
    final bool changed = _state != s;
    _state = s;
    DataBroker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'State',
      data: _stateLabel(s),
    );
    DataBroker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'ClientState',
      data: s.name,
    );
    if (changed) onStateChanged?.call(s);
  }

  static String _stateLabel(EchoLinkClientState s) {
    switch (s) {
      case EchoLinkClientState.offline:
        return 'Disconnected';
      case EchoLinkClientState.online:
        return 'Online';
      case EchoLinkClientState.connecting:
        return 'Connecting';
      case EchoLinkClientState.inQso:
        return 'Connected';
    }
  }

  /// Opens the UDP sockets, wires packet routing and registers device 200.
  Future<void> open() async {
    if (_opened) return;
    await network.open();
    _audioSub = network.audioIn.listen(_onAudioDatagram);
    _controlSub = network.controlIn.listen(_onControlDatagram);
    _opened = true;

    DataBroker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'FriendlyName',
      data: 'EchoLink',
    );
    _setState(EchoLinkClientState.offline);
  }

  /// Registers presence with the directory server (status ONLINE).
  Future<void> goOnline({
    DirectoryStatus status = DirectoryStatus.online,
  }) async {
    final Uint8List cmd = buildLoginCommand(
      callsign: localCallsign,
      password: localPassword,
      description: localInfo,
      status: status,
      timeHHmm: _localHHmm(),
    );
    await network.directoryExchange(directoryServers, cmd);
    if (status == DirectoryStatus.offline) {
      _online = false;
      if (_qso == null) _setState(EchoLinkClientState.offline);
      return;
    }
    _online = true;
    if (_state == EchoLinkClientState.offline) {
      _setState(EchoLinkClientState.online);
    }
  }

  /// Fetches and publishes the current station list.
  Future<DirectoryListing> refreshStations() async {
    final Uint8List resp = await network.directoryExchange(
      directoryServers,
      buildListRequest(),
    );
    final DirectoryListing listing = parseStationList(resp);
    DataBroker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'StationList',
      data: listing.all.map(_stationMap).toList(),
    );
    onStations?.call(listing);
    return listing;
  }

  /// Opens a QSO to [station] (which must have a resolved [StationData.ip]).
  void connectTo(StationData station) {
    if (_qso != null) return;
    _remoteStation = station;
    _remoteHost = station.ip;

    final EchoLinkQso qso =
        EchoLinkQso(
            localCallsign: localCallsign,
            localName: localName,
            localInfo: localInfo,
            sendControl: (Uint8List p) => network.sendControl(_remoteHost!, p),
            sendAudio: (Uint8List p) => network.sendAudio(_remoteHost!, p),
            sampleRate: sampleRate,
          )
          ..onStateChanged = _onQsoState
          ..onKeepAlive = _resetTimeout
          ..onAudio = (Int16List pcm) {
            onAudio?.call(pcm);
          }
          ..onChat = (EchoLinkChat c) {
            onChat?.call(c);
          }
          ..onInfo = (String s) {
            onInfo?.call(s);
          }
          ..onRemoteStation = _onRemoteStation;
    _qso = qso;

    _txBuffer.clear();
    _rxVoicePackets = 0;
    _rxControlPackets = 0;
    _audioPortSeen = false;
    _loggedStrangerHosts.clear();
    _setState(EchoLinkClientState.connecting);
    qso.connect();

    _keepAlive = scheduler.periodic(
      const Duration(milliseconds: EchoLinkQso.keepAliveMs),
      () => _qso?.onKeepAliveTick(),
    );
    // Rapidly re-announce our audio endpoint for the first several seconds so
    // the far-end audio path (and any inbound NAT pinhole) is reachable well
    // before the user transmits, instead of only once per 10 s keep-alive.
    _audioPrimeTicks = 0;
    _audioPrime = scheduler.periodic(
      const Duration(milliseconds: EchoLinkQso.audioPrimeMs),
      () {
        _qso?.primeAudioPath();
        _audioPrimeTicks++;
        if (_audioPrimeTicks * EchoLinkQso.audioPrimeMs >=
            EchoLinkQso.audioPrimeWindowMs) {
          _audioPrime?.call();
          _audioPrime = null;
        }
      },
    );
    _resetTimeout();
  }

  /// Tears down the active QSO.
  void disconnect() {
    _qso?.disconnect();
    _endConnection();
  }

  /// Sends chat text over the active QSO.
  void sendChat(String msg) => _qso?.sendChat(msg);

  /// Sends station-info text over the active QSO.
  void sendInfo([String? info]) => _qso?.sendInfo(info);

  /// Queues mono PCM at [sampleRate] for transmission, emitting one voice
  /// packet per 80 ms. Returns the number of bytes actually sent to the server
  /// (0 if not in QSO).
  int sendAudio(Int16List pcm) {
    final EchoLinkQso? qso = _qso;
    if (qso == null || _state != EchoLinkClientState.inQso) return 0;
    _txBuffer.add(Int16List.fromList(pcm));
    final int block = _packetSamples;
    int bytesSent = 0;
    while (_txBuffer.length >= block) {
      bytesSent += qso.sendAudioFrame(_txBuffer.take(block));
    }
    return bytesSent;
  }

  /// Flushes any partial voice buffer left over at the end of a transmission,
  /// zero-padding it to a full packet so the trailing audio (up to 80 ms) is
  /// sent instead of being dropped. Call this when a push-to-talk burst ends.
  void flushAudio() {
    final EchoLinkQso? qso = _qso;
    if (qso == null || _state != EchoLinkClientState.inQso) return;
    if (_txBuffer.length == 0) return;
    final Int16List packet = Int16List(_packetSamples);
    final int n = _txBuffer.length < packet.length
        ? _txBuffer.length
        : packet.length;
    packet.setAll(0, _txBuffer.take(n));
    _txBuffer.clear();
    qso.sendAudioFrame(packet);
  }

  /// Closes sockets and releases resources.
  Future<void> close() async {
    disconnect();
    await _audioSub?.cancel();
    await _controlSub?.cancel();
    await network.close();
    _opened = false;
    _online = false;
  }

  // ---- internals ----------------------------------------------------------

  void _onAudioDatagram(EchoLinkDatagram dg) {
    if (_qso == null) return;
    if (dg.host != _remoteHost) {
      _warnStrangerHost(dg.host, 'audio');
      return;
    }
    // Any datagram on the audio port confirms the inbound UDP path (5198) is
    // open; only then do we promote a completed handshake to "Connected".
    _audioPortSeen = true;
    _promoteToInQsoIfReady();
    // Confirm inbound UDP on the audio port is flowing, distinguishing an
    // actual voice packet from a text (info/chat) packet so the user can tell
    // whether audio specifically is arriving.
    if (classifyAudioPortPacket(dg.data) == EchoLinkAudioPortPacket.audio) {
      _rxVoicePackets++;
      if (_rxVoicePackets == 1) {
        onDiagnostic?.call(
          'Receiving voice packets from $_remoteHost (UDP audio port working)',
        );
      }
    }
    _qso!.handleAudioPacket(dg.data);
  }

  void _onControlDatagram(EchoLinkDatagram dg) {
    if (_qso == null) return;
    if (dg.host != _remoteHost) {
      _warnStrangerHost(dg.host, 'control');
      return;
    }
    _rxControlPackets++;
    if (_rxControlPackets == 1) {
      onDiagnostic?.call(
        'Receiving control packets from $_remoteHost (UDP control port working)',
      );
    }
    _qso!.handleControlPacket(dg.data);
  }

  /// Logs (once per source host) that packets are arriving from an address that
  /// is not the connected station. This is the usual reason a QSO looks up but
  /// no audio is heard: the peer is behind NAT and replies from a different IP.
  void _warnStrangerHost(String host, String port) {
    if (_loggedStrangerHosts.add('$host/$port')) {
      onDiagnostic?.call(
        'Ignoring UDP $port packets from $host (expected $_remoteHost) — '
        'Possible NAT or router address mismatch.',
      );
    }
  }

  void _onQsoState(QsoState s) {
    switch (s) {
      case QsoState.connected:
        // The control-port handshake (SDES) is complete, but hold in the
        // "Connecting" state until inbound audio-port UDP is confirmed.
        _promoteToInQsoIfReady();
        break;
      case QsoState.disconnected:
        _endConnection();
        break;
      case QsoState.connecting:
      case QsoState.byeReceived:
        break;
    }
  }

  /// Transitions to the fully-connected [EchoLinkClientState.inQso] state once
  /// both the QSO handshake has completed and a datagram has been received on
  /// the audio port. Until the audio-port path is confirmed the client stays in
  /// the "Connecting" state so the UI reflects that audio is not yet flowing.
  void _promoteToInQsoIfReady() {
    if (_state == EchoLinkClientState.inQso) return;
    if (!_audioPortSeen) return;
    if (_qso?.state != QsoState.connected) return;
    _setState(EchoLinkClientState.inQso);
    DataBroker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'ConnectedStation',
      data: _remoteStation == null ? null : _stationMap(_remoteStation!),
    );
  }

  void _onRemoteStation(SdesStation st) {
    final StationData? cur = _remoteStation;
    _remoteStation = StationData(
      callsign: st.callsign,
      description: st.name,
      ip: cur?.ip ?? _remoteHost ?? '',
      id: cur?.id ?? 0,
      status: cur?.status ?? StationStatus.online,
    );
  }

  void _endConnection() {
    _keepAlive?.call();
    _audioPrime?.call();
    _timeout?.call();
    _keepAlive = null;
    _audioPrime = null;
    _timeout = null;
    _qso?.dispose();
    _qso = null;
    _remoteHost = null;
    _remoteStation = null;
    _txBuffer.clear();
    DataBroker.dispatch(
      deviceId: echoLinkDeviceId,
      name: 'ConnectedStation',
      data: null,
    );
    _setState(
      _online ? EchoLinkClientState.online : EchoLinkClientState.offline,
    );
  }

  void _resetTimeout() {
    _timeout?.call();
    _timeout = scheduler.oneShot(
      const Duration(milliseconds: EchoLinkQso.connectionTimeoutMs),
      () {
        _qso?.onConnectionTimeout();
        _endConnection();
      },
    );
  }

  Map<String, Object?> _stationMap(StationData s) => <String, Object?>{
    'Callsign': s.callsign,
    'Description': s.description,
    'Status': s.status.name,
    'Time': s.time,
    'Id': s.id,
    'Ip': s.ip,
  };

  String _localHHmm() {
    final DateTime now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(now.hour)}:${two(now.minute)}';
  }
}
