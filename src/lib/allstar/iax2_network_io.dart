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
// iax2_network_io.dart - dart:io implementation of Iax2Network. Binds one UDP
// socket on an ephemeral local port; IAX2 replies come back to that same port.
// Host names are resolved once and cached. Not exercised by unit tests (real
// sockets); the call logic is tested against a fake network.
//

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'iax2_network.dart';

class DartIoIax2Network implements Iax2Network {
  RawDatagramSocket? _sock;
  StreamSubscription<RawSocketEvent>? _sub;
  final Map<String, InternetAddress> _resolved = <String, InternetAddress>{};
  final Map<String, DateTime> _resolvedAt = <String, DateTime>{};
  final Map<String, Future<InternetAddress?>> _lookupsInFlight =
      <String, Future<InternetAddress?>>{};
  static const Duration _dnsTimeout = Duration(seconds: 8);
  static const Duration _dnsCacheTtl = Duration(minutes: 5);

  /// Optional sink for human-readable connection diagnostics (resolved IP
  /// addresses, DNS failures). Wired by the manager to the Debug tab.
  void Function(String message)? onDiagnostic;

  final StreamController<Iax2Datagram> _in =
      StreamController<Iax2Datagram>.broadcast();

  @override
  Stream<Iax2Datagram> get datagramsIn => _in.stream;

  @override
  Future<void> open({int bindPort = 0}) async {
    final RawDatagramSocket sock = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      bindPort,
    );
    _sock = sock;
    _sub = sock.listen(_onEvent);
  }

  void _onEvent(RawSocketEvent e) {
    if (e != RawSocketEvent.read) return;
    final RawDatagramSocket? sock = _sock;
    if (sock == null) return;
    final Datagram? dg = sock.receive();
    if (dg == null) return;
    _in.add(
      Iax2Datagram(dg.address.address, dg.port, Uint8List.fromList(dg.data)),
    );
  }

  @override
  void send(String host, int port, Uint8List data) {
    final RawDatagramSocket? sock = _sock;
    if (sock == null) return;
    final InternetAddress? addr = _resolved[host];
    final DateTime? resolvedAt = _resolvedAt[host];
    if (addr != null &&
        resolvedAt != null &&
        DateTime.now().difference(resolvedAt) < _dnsCacheTtl) {
      sock.send(data, addr, port);
      return;
    }
    // Fast path for literal IPs; otherwise resolve and cache asynchronously.
    final InternetAddress? literal = InternetAddress.tryParse(host);
    if (literal != null) {
      _resolved[host] = literal;
      _resolvedAt[host] = DateTime.now();
      onDiagnostic?.call('正在连接 ${literal.address}:$port');
      sock.send(data, literal, port);
      return;
    }
    _resolveAndSend(host, port, data);
  }

  Future<void> _resolveAndSend(String host, int port, Uint8List data) async {
    Future<InternetAddress?>? lookup = _lookupsInFlight[host];
    if (lookup == null) {
      lookup = InternetAddress.lookup(host, type: InternetAddressType.IPv4)
          .timeout(_dnsTimeout)
          .then<InternetAddress?>((List<InternetAddress> addrs) {
            if (addrs.isEmpty) {
              onDiagnostic?.call('域名 $host 未解析到 IPv4 地址');
              return null;
            }
            final InternetAddress addr = addrs.first;
            _resolved[host] = addr;
            _resolvedAt[host] = DateTime.now();
            onDiagnostic?.call('域名 $host 已解析为 ${addr.address}:$port');
            return addr;
          })
          .catchError((Object e) {
            onDiagnostic?.call('解析域名 $host 失败或超时：$e');
            return null;
          });
      _lookupsInFlight[host] = lookup;
    }

    InternetAddress? addr;
    try {
      addr = await lookup;
    } finally {
      if (identical(_lookupsInFlight[host], lookup)) {
        _lookupsInFlight.remove(host);
      }
    }
    if (addr == null) return;
    _sock?.send(data, addr, port);
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    _sub = null;
    _sock?.close();
    _sock = null;
    _lookupsInFlight.clear();
    if (!_in.isClosed) await _in.close();
  }
}
