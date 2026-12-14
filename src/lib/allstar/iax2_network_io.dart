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
// iax2_network_io.dart - dart:io implementation of Iax2Network. Binds IPv4
// and IPv6 UDP sockets when available; IAX2 replies return to the socket used
// for each call. Host names are resolved once and cached with all address
// families.
//

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'iax2_network.dart';

typedef Iax2SocketBinder =
    Future<RawDatagramSocket> Function(InternetAddress address, int port);
typedef Iax2HostResolver = Future<List<InternetAddress>> Function(String host);
typedef Iax2Clock = DateTime Function();

class DartIoIax2Network implements Iax2Network {
  DartIoIax2Network({
    Iax2SocketBinder? bindSocket,
    Iax2HostResolver? resolveHost,
    Iax2Clock? clock,
  }) : _bindSocket = bindSocket ?? RawDatagramSocket.bind,
       _resolveHost = resolveHost ?? InternetAddress.lookup,
       _clock = clock ?? DateTime.now;

  final Iax2SocketBinder _bindSocket;
  final Iax2HostResolver _resolveHost;
  final Iax2Clock _clock;
  final Map<InternetAddressType, RawDatagramSocket> _sockets =
      <InternetAddressType, RawDatagramSocket>{};
  final Map<RawDatagramSocket, StreamSubscription<RawSocketEvent>> _subs =
      <RawDatagramSocket, StreamSubscription<RawSocketEvent>>{};
  final Map<String, List<InternetAddress>> _resolved =
      <String, List<InternetAddress>>{};
  final Map<String, DateTime> _resolvedAt = <String, DateTime>{};
  final Map<String, DateTime> _lookupRetryAt = <String, DateTime>{};
  final Map<String, Future<List<InternetAddress>?>> _lookupsInFlight =
      <String, Future<List<InternetAddress>?>>{};
  static const Duration _dnsTimeout = Duration(seconds: 8);
  static const Duration _dnsCacheTtl = Duration(minutes: 5);
  static const Duration _dnsRetryDelay = Duration(seconds: 30);

  /// Optional sink for human-readable connection diagnostics (resolved IP
  /// addresses, DNS failures). Wired by the manager to the Debug tab.
  void Function(String message)? onDiagnostic;

  final StreamController<Iax2Datagram> _in =
      StreamController<Iax2Datagram>.broadcast();

  @override
  Stream<Iax2Datagram> get datagramsIn => _in.stream;

  @override
  Future<void> open({int bindPort = 0}) async {
    if (_sockets.isNotEmpty) return;
    Object? ipv4Error;
    Object? ipv6Error;
    try {
      final RawDatagramSocket ipv4 = await _bindSocket(
        InternetAddress.anyIPv4,
        bindPort,
      );
      _sockets[InternetAddressType.IPv4] = ipv4;
    } catch (error) {
      ipv4Error = error;
      onDiagnostic?.call('无法绑定 IPv4 UDP 套接字：$error');
    }
    try {
      final RawDatagramSocket ipv6 = await _bindSocket(
        InternetAddress.anyIPv6,
        bindPort,
      );
      _sockets[InternetAddressType.IPv6] = ipv6;
    } catch (error) {
      ipv6Error = error;
      onDiagnostic?.call('无法绑定 IPv6 UDP 套接字：$error');
    }
    if (_sockets.isEmpty) {
      throw SocketException(
        '无法绑定 IPv4 或 IPv6 UDP 套接字（IPv4：$ipv4Error；IPv6：$ipv6Error）',
      );
    }
    for (final RawDatagramSocket socket in _sockets.values) {
      _subs[socket] = socket.listen(
        (RawSocketEvent event) => _onEvent(socket, event),
      );
    }
  }

  void _onEvent(RawDatagramSocket sock, RawSocketEvent e) {
    if (e != RawSocketEvent.read) return;
    final Datagram? dg = sock.receive();
    if (dg == null) return;
    _in.add(
      Iax2Datagram(dg.address.address, dg.port, Uint8List.fromList(dg.data)),
    );
  }

  @override
  void send(String host, int port, Uint8List data) {
    if (_sockets.isEmpty) return;
    final InternetAddress? literal = InternetAddress.tryParse(host);
    final List<InternetAddress>? addrs = _resolved[host];
    final DateTime? resolvedAt = _resolvedAt[host];
    if (addrs != null && resolvedAt != null) {
      // Keep live IAX2 control and audio packets moving on the last known
      // address while refreshing expired DNS in the background. Waiting for
      // DNS here makes every packet sent during the lookup queue up and then
      // arrive as a burst, which adds latency and can overflow radio buffers.
      _sendToResolvedAddress(addrs, port, data, host);
      if (literal == null &&
          _clock().difference(resolvedAt) >= _dnsCacheTtl) {
        unawaited(_resolveHostAddresses(host));
      }
      return;
    }
    // Fast path for literal IPs; otherwise resolve and cache asynchronously.
    if (literal != null) {
      _resolved[host] = <InternetAddress>[literal];
      _resolvedAt[host] = _clock();
      onDiagnostic?.call('正在连接 ${literal.address}:$port');
      _sendToResolvedAddress(<InternetAddress>[literal], port, data, host);
      return;
    }
    _resolveAndSend(host, port, data);
  }

  Future<void> _resolveAndSend(String host, int port, Uint8List data) async {
    final List<InternetAddress>? addrs = await _resolveHostAddresses(host);
    if (addrs == null) return;
    _sendToResolvedAddress(addrs, port, data, host);
  }

  Future<List<InternetAddress>?> _resolveHostAddresses(String host) async {
    Future<List<InternetAddress>?>? lookup = _lookupsInFlight[host];
    if (lookup == null) {
      final DateTime? retryAt = _lookupRetryAt[host];
      if (retryAt != null && _clock().isBefore(retryAt)) return null;
      _lookupRetryAt[host] = _clock().add(_dnsRetryDelay);
      lookup = () async {
        try {
          final List<InternetAddress> addrs = await _resolveHost(
            host,
          ).timeout(_dnsTimeout);
          if (addrs.isEmpty) {
            onDiagnostic?.call('域名 $host 未解析到 IP 地址');
            return null;
          }
          _resolved[host] = List<InternetAddress>.unmodifiable(addrs);
          _resolvedAt[host] = _clock();
          _lookupRetryAt.remove(host);
          onDiagnostic?.call(
            '域名 $host 已解析为 ${addrs.map((InternetAddress addr) => addr.address).join('、')}',
          );
          return addrs;
        } catch (error) {
          onDiagnostic?.call('解析域名 $host 失败或超时：$error');
          return null;
        }
      }();
      _lookupsInFlight[host] = lookup;
    }

    List<InternetAddress>? addrs;
    try {
      addrs = await lookup;
    } finally {
      if (identical(_lookupsInFlight[host], lookup)) {
        _lookupsInFlight.remove(host);
      }
    }
    return addrs;
  }

  bool _sendToResolvedAddress(
    List<InternetAddress> addrs,
    int port,
    Uint8List data,
    String host,
  ) {
    for (final InternetAddress addr in addrs) {
      final RawDatagramSocket? socket = _sockets[addr.type];
      if (socket == null) continue;
      onDiagnostic?.call(
        '正在通过 ${addr.type.name} 连接 $host（${addr.address}:$port）',
      );
      if (socket.send(data, addr, port) > 0) return true;
    }
    onDiagnostic?.call('本机没有可用的 IP 地址族套接字，无法发送到 $host:$port');
    return false;
  }

  @override
  Future<void> close() async {
    for (final StreamSubscription<RawSocketEvent> sub in _subs.values) {
      await sub.cancel();
    }
    _subs.clear();
    for (final RawDatagramSocket socket in _sockets.values) {
      socket.close();
    }
    _sockets.clear();
    _lookupsInFlight.clear();
    _lookupRetryAt.clear();
    if (!_in.isClosed) await _in.close();
  }
}
