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
// echolink_network_io.dart - dart:io implementation of EchoLinkNetwork.
//
// Binds the two EchoLink UDP ports (5198 audio / 5199 control) and performs the
// short-lived TCP directory exchange (port 5200). Not exercised by unit tests
// (real sockets); the client's logic is tested against a fake network.
//

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'echolink_directory.dart';
import 'echolink_qso.dart';
import 'echolink_network.dart';

typedef EchoLinkDatagramBinder =
    Future<RawDatagramSocket> Function(InternetAddress address, int port);

class DartIoEchoLinkNetwork implements EchoLinkNetwork {
  RawDatagramSocket? _audioSock;
  RawDatagramSocket? _controlSock;
  StreamSubscription<RawSocketEvent>? _audioSub;
  StreamSubscription<RawSocketEvent>? _controlSub;

  final StreamController<EchoLinkDatagram> _audioIn =
      StreamController<EchoLinkDatagram>.broadcast();
  final StreamController<EchoLinkDatagram> _controlIn =
      StreamController<EchoLinkDatagram>.broadcast();

  /// Timeout for the directory TCP exchange.
  final Duration directoryTimeout;
  final int directoryPort;
  final EchoLinkDatagramBinder _bindDatagram;

  DartIoEchoLinkNetwork({
    this.directoryTimeout = const Duration(seconds: 15),
    this.directoryPort = directoryServerPort,
    EchoLinkDatagramBinder? bindDatagram,
  }) : _bindDatagram = bindDatagram ?? RawDatagramSocket.bind;

  @override
  Stream<EchoLinkDatagram> get audioIn => _audioIn.stream;

  @override
  Stream<EchoLinkDatagram> get controlIn => _controlIn.stream;

  @override
  Future<void> open() async {
    RawDatagramSocket? audioSock;
    RawDatagramSocket? controlSock;
    late final RawDatagramSocket boundAudioSock;
    late final RawDatagramSocket boundControlSock;
    try {
      boundAudioSock = await _bindDatagram(
        InternetAddress.anyIPv4,
        echoLinkAudioPort,
      );
      audioSock = boundAudioSock;
      boundControlSock = await _bindDatagram(
        InternetAddress.anyIPv4,
        echoLinkControlPort,
      );
      controlSock = boundControlSock;
    } catch (_) {
      // Treat the two UDP listeners as one resource: if the second bind fails,
      // release the first immediately so a retry can recover without restart.
      audioSock?.close();
      controlSock?.close();
      rethrow;
    }
    _audioSock = boundAudioSock;
    _controlSock = boundControlSock;

    _audioSub = boundAudioSock.listen(
      (RawSocketEvent e) => _onRead(boundAudioSock, _audioIn, e),
    );
    _controlSub = boundControlSock.listen(
      (RawSocketEvent e) => _onRead(boundControlSock, _controlIn, e),
    );
  }

  void _onRead(
    RawDatagramSocket sock,
    StreamController<EchoLinkDatagram> out,
    RawSocketEvent e,
  ) {
    if (e != RawSocketEvent.read) return;
    final Datagram? dg = sock.receive();
    if (dg == null) return;
    out.add(
      EchoLinkDatagram(
        dg.address.address,
        dg.port,
        Uint8List.fromList(dg.data),
      ),
    );
  }

  @override
  void sendAudio(String host, Uint8List data) {
    _sendTo(_audioSock, host, echoLinkAudioPort, data);
  }

  @override
  void sendControl(String host, Uint8List data) {
    _sendTo(_controlSock, host, echoLinkControlPort, data);
  }

  void _sendTo(RawDatagramSocket? sock, String host, int port, Uint8List data) {
    if (sock == null) return;
    sock.send(data, InternetAddress(host), port);
  }

  @override
  Future<Uint8List> directoryExchange(
    List<String> servers,
    Uint8List request, {
    int? maxBytes,
  }) async {
    final responseLimit = (maxBytes ?? 512 * 1024)
        .clamp(1, 1024 * 1024)
        .toInt();
    Object? lastError;
    for (final String server in servers) {
      Socket? socket;
      try {
        socket = await Socket.connect(
          server,
          directoryPort,
          timeout: directoryTimeout,
        );
        socket.add(request);
        await socket.flush();

        final response = _readDirectoryResponse(socket, responseLimit).timeout(
          const Duration(seconds: 30),
          onTimeout: () {
            socket?.destroy();
            throw TimeoutException(
              'EchoLink directory response deadline exceeded',
            );
          },
        );
        return await response;
      } catch (e) {
        lastError = e;
      } finally {
        socket?.destroy();
      }
    }
    throw StateError('Directory exchange failed: $lastError');
  }

  Future<Uint8List> _readDirectoryResponse(Socket socket, int maxBytes) async {
    final buffer = BytesBuilder(copy: false);
    await for (final chunk in socket.timeout(directoryTimeout)) {
      final remaining = maxBytes - buffer.length;
      if (chunk.length > remaining) {
        throw StateError(
          'EchoLink directory response exceeded $maxBytes bytes',
        );
      }
      buffer.add(chunk);
    }
    return buffer.takeBytes();
  }

  @override
  Future<void> close() async {
    await _audioSub?.cancel();
    await _controlSub?.cancel();
    _audioSub = null;
    _controlSub = null;
    _audioSock?.close();
    _controlSock?.close();
    _audioSock = null;
    _controlSock = null;
    await _audioIn.close();
    await _controlIn.close();
  }
}
