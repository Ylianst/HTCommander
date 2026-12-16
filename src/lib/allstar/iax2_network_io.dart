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
  final Map<String, String> _lastRouteByEndpoint = <String, String>{};
  final Set<String> _reportedUnavailableEndpoints = <String>{};
  final Map<String, Future<List<InternetAddress>?>> _lookupsInFlight =
      <String, Future<List<InternetAddress>?>>{};
  final Map<String, _PendingIax2Datagram> _pendingDnsDatagrams =
      <String, _PendingIax2Datagram>{};
  final Set<String> _pendingDnsSends = <String>{};
  static const Duration _dnsTimeout = Duration(seconds: 8);
  static const Duration _dnsCacheTtl = Duration(minutes: 5);
  static const Duration _dnsRetryDelay = Duration(seconds: 30);
  int _generation = 0;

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
      onDiagnostic?.call('Could not bind IPv4 UDP socket: $error');
    }
    try {
      final RawDatagramSocket ipv6 = await _bindSocket(
        InternetAddress.anyIPv6,
        bindPort,
      );
      _sockets[InternetAddressType.IPv6] = ipv6;
    } catch (error) {
      ipv6Error = error;
      onDiagnostic?.call('Could not bind IPv6 UDP socket: $error');
    }
    if (_sockets.isEmpty) {
      throw SocketException(
        'Could not bind an IPv4 or IPv6 UDP socket (IPv4: $ipv4Error; IPv6: $ipv6Error)',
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
      if (literal == null && _clock().difference(resolvedAt) >= _dnsCacheTtl) {
        unawaited(_resolveHostAddresses(host));
      }
      return;
    }
    // Fast path for literal IPs; otherwise resolve and cache asynchronously.
    if (literal != null) {
      _resolved[host] = <InternetAddress>[literal];
      _resolvedAt[host] = _clock();
      onDiagnostic?.call('Connecting to ${literal.address}:$port');
      _sendToResolvedAddress(<InternetAddress>[literal], port, data, host);
      return;
    }
    final DateTime? retryAt = _lookupRetryAt[host];
    if (!_lookupsInFlight.containsKey(host) &&
        retryAt != null &&
        _clock().isBefore(retryAt)) {
      return;
    }
    final String key = '$host:$port';
    // Before the first DNS answer there can be no valid destination for the
    // earlier datagrams. IAX2 retries the same reliable frame every second;
    // retain the newest frame per host/port instead of releasing a stale burst
    // when DNS eventually responds.
    _pendingDnsDatagrams[key] = _PendingIax2Datagram(
      port,
      Uint8List.fromList(data),
    );
    if (_pendingDnsSends.add(key)) {
      unawaited(_resolveAndSend(host, key, _generation));
    }
  }

  Future<void> _resolveAndSend(String host, String key, int generation) async {
    try {
      final List<InternetAddress>? addrs = await _resolveHostAddresses(host);
      if (generation != _generation) return;
      final _PendingIax2Datagram? pending = _pendingDnsDatagrams.remove(key);
      if (addrs == null || pending == null) return;
      _sendToResolvedAddress(addrs, pending.port, pending.data, host);
    } finally {
      if (generation == _generation) _pendingDnsSends.remove(key);
    }
  }

  Future<List<InternetAddress>?> _resolveHostAddresses(String host) async {
    Future<List<InternetAddress>?>? lookup = _lookupsInFlight[host];
    if (lookup == null) {
      final DateTime? retryAt = _lookupRetryAt[host];
      if (retryAt != null && _clock().isBefore(retryAt)) return null;
      _lookupRetryAt[host] = _clock().add(_dnsRetryDelay);
      lookup = () async {
        final int generation = _generation;
        try {
          final List<InternetAddress> addrs = await _resolveHost(
            host,
          ).timeout(_dnsTimeout);
          if (generation != _generation) return null;
          if (addrs.isEmpty) {
            onDiagnostic?.call('No IP addresses resolved for $host');
            return null;
          }
          _resolved[host] = List<InternetAddress>.unmodifiable(addrs);
          _resolvedAt[host] = _clock();
          _lookupRetryAt.remove(host);
          onDiagnostic?.call(
            'Resolved $host to ${addrs.map((InternetAddress addr) => addr.address).join(', ')}',
          );
          return addrs;
        } catch (error) {
          onDiagnostic?.call(
            'DNS lookup for $host failed or timed out: $error',
          );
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
    final String endpoint = '$host:$port';
    for (final InternetAddress addr in addrs) {
      final RawDatagramSocket? socket = _sockets[addr.type];
      if (socket == null) continue;
      if (socket.send(data, addr, port) > 0) {
        _reportedUnavailableEndpoints.remove(endpoint);
        final String route = '${addr.type.name}:${addr.address}';
        if (_lastRouteByEndpoint[endpoint] != route) {
          _lastRouteByEndpoint[endpoint] = route;
          onDiagnostic?.call(
            'Connecting via ${addr.type.name} to $host (${addr.address}:$port)',
          );
        }
        return true;
      }
    }
    if (_reportedUnavailableEndpoints.add(endpoint)) {
      onDiagnostic?.call(
        'No socket with a compatible address family for $host:$port',
      );
    }
    return false;
  }

  @override
  Future<void> close() async {
    _generation++;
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
    _pendingDnsDatagrams.clear();
    _pendingDnsSends.clear();
    _lastRouteByEndpoint.clear();
    _reportedUnavailableEndpoints.clear();
    if (!_in.isClosed) await _in.close();
  }
}

class _PendingIax2Datagram {
  const _PendingIax2Datagram(this.port, this.data);

  final int port;
  final Uint8List data;
}
