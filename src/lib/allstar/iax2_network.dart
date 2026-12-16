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
// iax2_network.dart - Networking abstraction for the IAX2 client. IAX2
// multiplexes signaling and media over one UDP association per peer; the
// transport may keep separate sockets for IPv4 and IPv6. The client depends
// only on this interface so its call logic can be unit-tested with a fake.
//

import 'dart:async';
import 'dart:typed_data';

/// A datagram received on the IAX2 UDP socket.
class Iax2Datagram {
  final String host;
  final int port;
  final Uint8List data;
  const Iax2Datagram(this.host, this.port, this.data);
}

/// UDP transport for IAX2, with at most one bound socket per address family.
abstract class Iax2Network {
  /// Binds available address-family sockets. Must be called before
  /// sending/receiving. When [bindPort] is non-zero, each socket attempts to
  /// bind that fixed local port (server/node mode); 0 uses ephemeral ports.
  Future<void> open({int bindPort = 0});

  /// Datagrams received on the socket.
  Stream<Iax2Datagram> get datagramsIn;

  /// Sends [data] to [host]:[port].
  void send(String host, int port, Uint8List data);

  /// Closes the socket and releases resources.
  Future<void> close();
}
