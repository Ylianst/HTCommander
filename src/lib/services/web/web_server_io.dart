/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0

A minimal HTTP + WebSocket server that serves the Flutter web build (see
[_resolveWebAppDir]) and bridges the radio to connected browsers over a
WebSocket at `/websocket.aspx`. It binds to all IPv4 interfaces by default;
`loopbackOnly` restricts it to the local machine for use behind a local gateway.

The served Flutter UI connects back over that WebSocket to share the host's
radio instead of using the browser's Web Bluetooth (see
radio/websocket_transport.dart).

This class is only responsible for transport (HTTP static files + WebSocket
framing). The bridge logic that connects WebSocket clients to the radio lives in
[WebServerHandler].
*/

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;

import '../../l10n/app_localizations.dart';
import '../data_broker_client.dart';
import 'browser_localizations.dart';

/// Callback raised when a WebSocket [client] connects or disconnects.
typedef WebSocketClientCallback = void Function(WebSocketClient client);

/// Callback raised when a text message is received from a WebSocket [client].
typedef WebSocketTextCallback =
    void Function(WebSocketClient client, String message);

/// Callback raised when a binary message is received from a WebSocket [client].
typedef WebSocketBinaryCallback =
    void Function(WebSocketClient client, Uint8List data);

/// A single connected WebSocket client.
class WebSocketClient {
  WebSocketClient(
    this.id,
    this._socket, {
    int maxQueuedBytes = defaultMaxQueuedBytes,
  }) : _maxQueuedBytes = maxQueuedBytes < 1 ? 1 : maxQueuedBytes;

  /// Maximum outbound data retained while a remote client is slow to read.
  static const int defaultMaxQueuedBytes = 4 * 1024 * 1024;

  /// Monotonically increasing client identifier.
  final int id;
  final WebSocket _socket;
  final int _maxQueuedBytes;
  Future<void> _outbound = Future<void>.value();
  int _queuedBytes = 0;
  bool _closing = false;

  Duration? get pingInterval => _socket.pingInterval;

  /// Approximate bytes waiting to be written to this client.
  int get queuedBytes => _queuedBytes;

  /// Sends a text frame to this client.
  void sendText(String message) {
    _enqueue(message, utf8.encode(message).length);
  }

  /// Sends a binary frame to this client.
  void sendBinary(List<int> data) {
    _enqueue(Uint8List.fromList(data), data.length);
  }

  void _enqueue(Object message, int byteCount) {
    if (_closing) return;
    if (byteCount > _maxQueuedBytes - _queuedBytes) {
      _closing = true;
      _close(
        WebSocketStatus.policyViolation,
        'Client too slow to receive messages',
      );
      return;
    }
    _queuedBytes += byteCount;
    _outbound = _outbound
        .then((_) async {
          if (_closing) return;
          await _socket.addStream(Stream<Object>.value(message));
        })
        .catchError((Object _) {
          _close();
        })
        .whenComplete(() {
          _queuedBytes -= byteCount;
        });
  }

  void _close([int? code, String? reason]) {
    _closing = true;
    try {
      _socket.close(code, reason);
    } catch (_) {
      // Already closed.
    }
  }
}

class _LoginRateLimit {
  int failures = 0;
  DateTime? lockedUntil;
  DateTime lastAttempt = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
}

/// Serves the Flutter web build over HTTP and bridges the radio over a
/// WebSocket on desktop platforms.
class WebServer {
  /// Largest inbound WebSocket message accepted from a hosted-web client.
  /// Radio commands and file-transfer chunks are much smaller than this cap.
  static const int maxWebSocketMessageBytes = 64 * 1024;
  static const Duration webSocketPingInterval = Duration(seconds: 30);

  WebServer(
    this.port,
    this._accessPassword, {
    this.loopbackOnly = false,
    bool requireAuthentication = true,
    this._loginBodyTimeout = _defaultLoginBodyTimeout,
    int maxLoginRateLimitEntries = _defaultMaxLoginRateLimitEntries,
    int maxSessions = _defaultMaxSessions,
    int maxWebSocketClients = _defaultMaxWebSocketClients,
    int maxWebSocketQueuedBytes = WebSocketClient.defaultMaxQueuedBytes,
  }) : _requiresAuthentication = requireAuthentication,
       _broker = DataBrokerClient(),
       _maxLoginRateLimitEntries = maxLoginRateLimitEntries < 1
           ? 1
           : maxLoginRateLimitEntries,
       _maxSessions = maxSessions < 1 ? 1 : maxSessions,
       _maxWebSocketClients = maxWebSocketClients < 1
           ? 1
           : maxWebSocketClients,
       _maxWebSocketQueuedBytes = maxWebSocketQueuedBytes < 1
           ? 1
           : maxWebSocketQueuedBytes;

  /// The WebSocket endpoint the browser connects to.
  static const String _webSocketPath = '/websocket.aspx';

  final int port;
  final bool loopbackOnly;
  final String _accessPassword;
  final bool _requiresAuthentication;
  final DataBrokerClient _broker;
  static const String _sessionCookieName = 'htc_remote_session';
  static const Duration _sessionLifetime = Duration(hours: 12);
  static const int _maxLoginBodyBytes = 4096;
  static const Duration _defaultLoginBodyTimeout = Duration(seconds: 10);
  static const int _defaultMaxLoginRateLimitEntries = 4096;
  static const int _defaultMaxSessions = 4096;
  static const int _defaultMaxWebSocketClients = 32;
  static const Duration _loginRateLimitEntryLifetime = Duration(hours: 1);
  final Duration _loginBodyTimeout;
  final int _maxLoginRateLimitEntries;
  final int _maxSessions;
  final int _maxWebSocketClients;
  final int _maxWebSocketQueuedBytes;
  final Map<String, DateTime> _sessions = <String, DateTime>{};
  final Map<String, _LoginRateLimit> _loginRateLimits =
      <String, _LoginRateLimit>{};
  final Random _secureRandom = Random.secure();

  HttpServer? _server;
  bool _running = false;
  int _startGeneration = 0;
  int _nextClientId = 1;
  int _pendingWebSocketUpgrades = 0;
  final Map<int, WebSocketClient> _clients = <int, WebSocketClient>{};

  /// Cached, resolved Flutter web build directory. Null until first resolved;
  /// only cached once a valid build is found so a build produced after startup
  /// is still picked up.
  Directory? _webAppDir;

  /// Raised when a new WebSocket client connects.
  WebSocketClientCallback? onClientConnected;

  /// Raised when a WebSocket client disconnects.
  WebSocketClientCallback? onClientDisconnected;

  /// Raised when a text message is received from a WebSocket client.
  WebSocketTextCallback? onTextMessage;

  /// Raised when a binary message is received from a WebSocket client.
  WebSocketBinaryCallback? onBinaryMessage;

  /// Whether the server is currently listening.
  bool get isRunning => _running;

  /// The actual port the server is bound to, or `null` if not running. Differs
  /// from [port] only when [port] is `0` (ephemeral port selection).
  int? get boundPort => _server?.port;

  /// The address this server listens on, or `null` when stopped.
  String? get boundAddress => _server?.address.address;

  /// Number of currently connected WebSocket clients.
  int get clientCount => _clients.length;

  /// Starts the web server. Returns `true` on success.
  Future<bool> start() async {
    if (_running) return true;
    if (_requiresAuthentication && _accessPassword.runes.length < 12) {
      _broker.logError(
        '[WebServer] Web access password must be at least 12 characters.',
      );
      return false;
    }
    final generation = ++_startGeneration;
    try {
      final server = await HttpServer.bind(
        loopbackOnly ? InternetAddress.loopbackIPv4 : InternetAddress.anyIPv4,
        port,
      );
      if (generation != _startGeneration) {
        await server.close(force: true);
        return false;
      }
      _server = server;
      _running = true;
      server.listen(
        _handleRequest,
        onError: (Object _) {
          // Ignore individual request errors while running.
        },
      );
      _broker.logInfo('[WebServer] Listening on port $port');
      return true;
    } catch (ex) {
      final hint = switch (ex) {
        SocketException(:final osError)
            when osError?.errorCode == 10048 ||
                osError?.errorCode == 98 ||
                osError?.errorCode == 48 =>
          'Port already in use; choose a different web server port',
        SocketException(:final osError)
            when osError?.errorCode == 10013 ||
                osError?.errorCode == 13 ||
                osError?.errorCode == 1 =>
          'Access denied; the port may be reserved or blocked by policy',
        SocketException() =>
          'Cannot listen on this port; it may be in use or restricted',
        _ => 'Could not start the network listener',
      };
      _broker.logError('[WebServer] $hint (port $port): $ex');
      _running = false;
      return false;
    }
  }

  /// Stops the web server and closes all WebSocket clients.
  void stop() {
    _startGeneration++;
    if (!_running && _server == null) return;
    _running = false;
    for (final client in List<WebSocketClient>.from(_clients.values)) {
      client._close();
    }
    _clients.clear();
    _server?.close(force: true);
    _server = null;
    _sessions.clear();
    _loginRateLimits.clear();
    _broker.logInfo('[WebServer] Stopped');
  }

  void dispose() {
    stop();
    _broker.dispose();
  }

  /// Sends a text message to every connected WebSocket client.
  void broadcastText(String message) {
    for (final client in _clients.values) {
      client.sendText(message);
    }
  }

  /// Sends a binary message to every connected WebSocket client.
  void broadcastBinary(List<int> data) {
    for (final client in _clients.values) {
      client.sendBinary(data);
    }
  }

  Future<void> _handleRequest(HttpRequest request) async {
    if (!_requiresAuthentication &&
        (request.uri.path == '/remote-login' ||
            request.uri.path == '/remote-logout')) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    if (request.uri.path == '/remote-login' && request.method == 'POST') {
      await _handleRemoteLogin(request);
      return;
    }
    if (request.uri.path == '/remote-logout') {
      _sessions.remove(_sessionFromRequest(request));
      request.response.cookies.add(
        Cookie(_sessionCookieName, '')
          ..path = '/'
          ..httpOnly = true
          ..sameSite = SameSite.strict
          ..maxAge = 0,
      );
      request.response.statusCode = HttpStatus.seeOther;
      request.response.headers.set(HttpHeaders.locationHeader, '/');
      await request.response.close();
      return;
    }
    if (_requiresAuthentication && !_isAuthenticated(request)) {
      if (WebSocketTransformer.isUpgradeRequest(request) ||
          request.method != 'GET') {
        request.response.statusCode = HttpStatus.unauthorized;
        await request.response.close();
      } else {
        await _sendLoginPage(request, browserLocalizations(request.headers));
      }
      return;
    }

    // WebSocket upgrade requests are bridged to the radio.
    if (WebSocketTransformer.isUpgradeRequest(request)) {
      await _handleWebSocket(request);
      return;
    }
    await _handleHttpRequest(request);
  }

  String? _sessionFromRequest(HttpRequest request) {
    for (final cookie in request.cookies) {
      if (cookie.name == _sessionCookieName) return cookie.value;
    }
    return null;
  }

  bool _isAuthenticated(HttpRequest request) {
    final token = _sessionFromRequest(request);
    if (token == null) return false;
    final expiry = _sessions[token];
    if (expiry == null) return false;
    if (!expiry.isAfter(DateTime.now().toUtc())) {
      _sessions.remove(token);
      return false;
    }
    _sessions[token] = DateTime.now().toUtc().add(_sessionLifetime);
    return true;
  }

  bool _isSecureOrLocalRequest(HttpRequest request) {
    final remote = request.connectionInfo?.remoteAddress;
    if (remote?.isLoopback == true) return true;
    // The supported HTTPS gateway runs on this machine and proxies from
    // loopback. Remote clients that bypass it must not submit a password over
    // plain HTTP.
    return false;
  }

  bool _isHttpsRequest(HttpRequest request) {
    if (request.requestedUri.scheme.toLowerCase() == 'https') return true;
    // Only trust the reverse-proxy header on a loopback connection. The
    // configured Caddy gateway terminates TLS locally and sets this header.
    if (request.connectionInfo?.remoteAddress.isLoopback != true) return false;
    final forwardedProto = request.headers
        .value('x-forwarded-proto')
        ?.split(',')
        .last
        .trim()
        .toLowerCase();
    return forwardedProto == 'https';
  }

  Uri? _expectedRequestOrigin(HttpRequest request) {
    final scheme = _isHttpsRequest(request)
        ? 'https'
        : request.requestedUri.scheme.toLowerCase();
    var authority = request.requestedUri.authority;
    if (request.connectionInfo?.remoteAddress.isLoopback == true) {
      // A same-PC HTTPS proxy may present the public host while connecting to
      // this local HTTP listener. Trust its forwarded host only on loopback.
      final forwardedHost = request.headers
          .value('x-forwarded-host')
          ?.split(',')
          .last
          .trim();
      if (forwardedHost != null && forwardedHost.isNotEmpty) {
        authority = forwardedHost;
      }
    }
    final expected = Uri.tryParse('$scheme://$authority');
    if (expected == null ||
        expected.host.isEmpty ||
        expected.userInfo.isNotEmpty ||
        (expected.scheme != 'http' && expected.scheme != 'https')) {
      return null;
    }
    return expected;
  }

  bool _originMatchesRequest(HttpRequest request, String origin) {
    final received = Uri.tryParse(origin);
    final expected = _expectedRequestOrigin(request);
    return received != null &&
        expected != null &&
        (received.scheme == 'http' || received.scheme == 'https') &&
        received.host.isNotEmpty &&
        received.userInfo.isEmpty &&
        (received.path.isEmpty || received.path == '/') &&
        !received.hasQuery &&
        !received.hasFragment &&
        received.scheme.toLowerCase() == expected.scheme &&
        received.host.toLowerCase() == expected.host.toLowerCase() &&
        received.port == expected.port;
  }

  String _loginRateLimitKey(HttpRequest request) {
    final remote = request.connectionInfo?.remoteAddress;
    if (remote?.isLoopback == true) {
      // The local HTTPS reverse proxy forwards the original client address.
      // Use the last hop so a client-supplied prefix cannot select another
      // user's rate-limit bucket.
      final forwarded = request.headers.value('x-forwarded-for');
      final candidate = forwarded?.split(',').last.trim();
      final address = candidate == null
          ? null
          : InternetAddress.tryParse(candidate);
      if (address != null) return address.address;
    }
    return remote?.address ?? 'unknown';
  }

  void _pruneLoginRateLimits(DateTime now) {
    _loginRateLimits.removeWhere((_, rateLimit) {
      if (rateLimit.lockedUntil?.isAfter(now) == true) return false;
      return now.difference(rateLimit.lastAttempt) >
          _loginRateLimitEntryLifetime;
    });
  }

  bool _constantTimePasswordEquals(String candidate) {
    final expectedBytes = utf8.encode(_accessPassword);
    final candidateBytes = utf8.encode(candidate);
    var difference = expectedBytes.length ^ candidateBytes.length;
    final maxLength = max(expectedBytes.length, candidateBytes.length);
    for (var i = 0; i < maxLength; i++) {
      final expected = i < expectedBytes.length ? expectedBytes[i] : 0;
      final actual = i < candidateBytes.length ? candidateBytes[i] : 0;
      difference |= expected ^ actual;
    }
    return difference == 0;
  }

  Future<void> _handleRemoteLogin(HttpRequest request) async {
    final response = request.response;
    final l10n = browserLocalizations(request.headers);
    if (!_isSecureOrLocalRequest(request)) {
      response.statusCode = HttpStatus.forbidden;
      response.headers
        ..set(HttpHeaders.contentTypeHeader, 'text/plain; charset=utf-8')
        ..set('Content-Language', l10n.localeName)
        ..set(HttpHeaders.varyHeader, HttpHeaders.acceptLanguageHeader);
      response.write(l10n.webLoginHttpsOnly);
      await response.close();
      return;
    }
    final origin = request.headers.value('origin');
    if (origin != null && !_originMatchesRequest(request, origin)) {
      response.statusCode = HttpStatus.forbidden;
      await response.close();
      return;
    }

    final rateLimitKey = _loginRateLimitKey(request);
    final now = DateTime.now().toUtc();
    _pruneLoginRateLimits(now);
    var rateLimit = _loginRateLimits[rateLimitKey];
    if (rateLimit == null) {
      if (_loginRateLimits.length >= _maxLoginRateLimitEntries) {
        final evictable =
            _loginRateLimits.entries
                .where((entry) => entry.value.lockedUntil?.isAfter(now) != true)
                .toList()
              ..sort(
                (left, right) =>
                    left.value.lastAttempt.compareTo(right.value.lastAttempt),
              );
        if (evictable.isNotEmpty) {
          _loginRateLimits.remove(evictable.first.key);
        }
        if (_loginRateLimits.length >= _maxLoginRateLimitEntries) {
          response.statusCode = HttpStatus.tooManyRequests;
          response.headers.set(HttpHeaders.retryAfterHeader, '60');
          await _sendLoginPage(request, l10n, message: l10n.webLoginBusy);
          return;
        }
      }
      rateLimit = _LoginRateLimit();
      _loginRateLimits[rateLimitKey] = rateLimit;
    }
    rateLimit.lastAttempt = now;
    if (rateLimit.lockedUntil?.isAfter(now) == true) {
      response.statusCode = HttpStatus.tooManyRequests;
      response.headers.set(HttpHeaders.retryAfterHeader, '60');
      await _sendLoginPage(request, l10n, message: l10n.webLoginRateLimited);
      return;
    }

    final contentType = request.headers.contentType;
    if (contentType?.mimeType != 'application/x-www-form-urlencoded') {
      response.statusCode = HttpStatus.badRequest;
      await response.close();
      return;
    }
    final body = BytesBuilder(copy: false);
    var bodyLength = 0;
    final requestBody = StreamIterator<Uint8List>(request);
    final deadline = Stopwatch()..start();
    try {
      while (true) {
        final remaining = _loginBodyTimeout - deadline.elapsed;
        if (remaining <= Duration.zero) {
          throw TimeoutException('login body timeout');
        }
        if (!await requestBody.moveNext().timeout(remaining)) break;
        final chunk = requestBody.current;
        bodyLength += chunk.length;
        if (bodyLength > _maxLoginBodyBytes) {
          response.statusCode = HttpStatus.requestEntityTooLarge;
          await response.close();
          return;
        }
        body.add(chunk);
      }
    } on TimeoutException {
      response.statusCode = HttpStatus.requestTimeout;
      await response.close();
      return;
    } finally {
      await requestBody.cancel();
    }

    String? candidate;
    try {
      candidate = Uri.splitQueryString(
        utf8.decode(body.takeBytes()),
      )['password'];
    } on FormatException {
      candidate = null;
    }
    if (candidate == null || !_constantTimePasswordEquals(candidate)) {
      rateLimit.failures++;
      if (rateLimit.failures >= 5) {
        rateLimit.failures = 0;
        rateLimit.lockedUntil = now.add(const Duration(minutes: 1));
      }
      response.statusCode = HttpStatus.unauthorized;
      await _sendLoginPage(request, l10n, message: l10n.webLoginWrongPassword);
      return;
    }

    _sessions.removeWhere((_, expiry) => !expiry.isAfter(now));
    if (_sessions.length >= _maxSessions) {
      response.statusCode = HttpStatus.serviceUnavailable;
      response.headers.set(HttpHeaders.retryAfterHeader, '60');
      await _sendLoginPage(request, l10n, message: l10n.webLoginSessionsFull);
      return;
    }

    _loginRateLimits.remove(rateLimitKey);
    final token = List<int>.generate(
      32,
      (_) => _secureRandom.nextInt(256),
    ).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    _sessions[token] = now.add(_sessionLifetime);
    final cookie = Cookie(_sessionCookieName, token)
      ..path = '/'
      ..httpOnly = true
      ..sameSite = SameSite.strict
      ..maxAge = _sessionLifetime.inSeconds;
    cookie.secure = _isHttpsRequest(request);
    response.cookies.add(cookie);
    response.statusCode = HttpStatus.seeOther;
    response.headers.set(HttpHeaders.locationHeader, '/');
    await response.close();
  }

  Future<void> _sendLoginPage(
    HttpRequest request,
    AppLocalizations l10n, {
    String? message,
  }) async {
    final response = request.response;
    response.statusCode = message == null ? HttpStatus.ok : response.statusCode;
    response.headers
      ..set(HttpHeaders.contentTypeHeader, 'text/html; charset=utf-8')
      ..set('Content-Language', l10n.localeName)
      ..set(HttpHeaders.varyHeader, HttpHeaders.acceptLanguageHeader)
      ..set(HttpHeaders.cacheControlHeader, 'no-store')
      ..set('X-Content-Type-Options', 'nosniff')
      ..set('X-Frame-Options', 'DENY')
      ..set(
        'Content-Security-Policy',
        "default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; base-uri 'none'; frame-ancestors 'none'",
      );
    const escape = HtmlEscape();
    final title = escape.convert(l10n.webLoginTitle);
    final warning = _isSecureOrLocalRequest(request)
        ? ''
        : '<p class="warning">${escape.convert(l10n.webLoginHttpsOnly)}</p>';
    final error = message == null
        ? ''
        : '<p class="error">${escape.convert(message)}</p>';
    response.write('''<!doctype html>
<html lang="${escape.convert(l10n.localeName)}"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>$title</title>
<style>body{font:16px system-ui;background:#101923;color:#edf2f7;min-height:100vh;display:grid;place-items:center;margin:0}.card{width:min(360px,calc(100% - 40px));padding:24px;background:#1c2a38;border-radius:12px}h1{font-size:21px}p{color:#c5d1dd;line-height:1.5}input,button{box-sizing:border-box;width:100%;padding:12px;margin-top:10px;border-radius:7px;font:inherit}input{border:1px solid #718096;background:#101923;color:#fff}button{border:0;background:#1684e8;color:#fff;font-weight:600}.error{color:#ffb4ab}.warning{color:#ffd180}</style>
<main class="card"><h1>$title</h1><p>${escape.convert(l10n.webLoginPrompt)}</p>$warning$error<form method="post" action="/remote-login"><label for="password">${escape.convert(l10n.settingsWebServerPassword)}</label><input id="password" name="password" type="password" autocomplete="current-password" required autofocus><button type="submit">${escape.convert(l10n.webLoginSubmit)}</button></form></main>
</html>''');
    await response.close();
  }

  Future<void> _handleWebSocket(HttpRequest request) async {
    if (request.uri.path != _webSocketPath) {
      request.response.statusCode = HttpStatus.notFound;
      request.response.write('404 - Not Found');
      await request.response.close();
      return;
    }

    final origin = request.headers.value('origin');
    if (origin != null && !_originMatchesRequest(request, origin)) {
      request.response.statusCode = HttpStatus.forbidden;
      await request.response.close();
      return;
    }

    if (_clients.length + _pendingWebSocketUpgrades >= _maxWebSocketClients) {
      request.response
        ..statusCode = HttpStatus.serviceUnavailable
        ..headers.set(HttpHeaders.retryAfterHeader, '5')
        ..write('Remote connection limit reached. Try again later.');
      await request.response.close();
      return;
    }

    WebSocket socket;
    _pendingWebSocketUpgrades++;
    try {
      socket = await WebSocketTransformer.upgrade(
        request,
        maxPayloadLength: maxWebSocketMessageBytes,
      );
    } catch (error) {
      _broker.logError('[WebServer] WebSocket upgrade failed: $error');
      return;
    } finally {
      _pendingWebSocketUpgrades--;
    }
    if (!_running) {
      await socket.close(WebSocketStatus.goingAway);
      return;
    }

    // Keep mobile and reverse-proxy paths alive through idle periods, and let
    // dart:io close sessions whose peer has silently disappeared.
    socket.pingInterval = webSocketPingInterval;

    final clientId = _nextClientId++;
    final client = WebSocketClient(
      clientId,
      socket,
      maxQueuedBytes: _maxWebSocketQueuedBytes,
    );
    _clients[clientId] = client;
    _broker.logInfo('[WebServer] WebSocket client $clientId connected');
    onClientConnected?.call(client);

    socket.listen(
      (dynamic message) {
        if (message is String) {
          // String.length is a cheap lower bound on the UTF-8 byte length.
          // Encode only messages that could fit, avoiding an extra large
          // allocation for oversized text messages.
          if (message.length > maxWebSocketMessageBytes ||
              utf8.encode(message).length > maxWebSocketMessageBytes) {
            _broker.logError(
              '[WebServer] Closing client after oversized text message',
            );
            client._close(
              WebSocketStatus.messageTooBig,
              'Message exceeds 64 KiB limit',
            );
            return;
          }
          onTextMessage?.call(client, message);
        } else if (message is List<int>) {
          if (message.length > maxWebSocketMessageBytes) {
            _broker.logError(
              '[WebServer] Closing client after oversized binary message',
            );
            client._close(
              WebSocketStatus.messageTooBig,
              'Message exceeds 64 KiB limit',
            );
            return;
          }
          onBinaryMessage?.call(client, Uint8List.fromList(message));
        }
      },
      onError: (Object _) {
        _removeClient(client);
      },
      onDone: () {
        _removeClient(client);
      },
      cancelOnError: true,
    );
  }

  void _removeClient(WebSocketClient client) {
    if (_clients.remove(client.id) == null) return;
    _broker.logInfo('[WebServer] WebSocket client ${client.id} disconnected');
    onClientDisconnected?.call(client);
  }

  Future<void> _handleHttpRequest(HttpRequest request) async {
    final response = request.response;
    try {
      final dir = _resolveWebAppDir();
      if (dir == null) {
        response.statusCode = HttpStatus.notFound;
        response.headers.contentType = ContentType.text;
        response.write(
          '404 - Flutter web build not found. Run tools/build_web_app.ps1 or put the build in the web_app folder next to the app.',
        );
        await response.close();
        return;
      }

      var urlPath = request.uri.path;
      if (urlPath == '/' || urlPath.isEmpty) urlPath = '/index.html';
      final rel = urlPath.startsWith('/') ? urlPath.substring(1) : urlPath;
      final relativePath = Uri.decodeComponent(rel);

      // Security check: prevent path traversal.
      if (relativePath.contains('..') ||
          relativePath.contains('\\') ||
          relativePath.startsWith('/')) {
        response.statusCode = HttpStatus.badRequest;
        response.headers.contentType = ContentType.text;
        response.write('400 - Invalid request path');
        await response.close();
        return;
      }

      // De-duplication: the app's own pubspec assets (declared under `assets/`)
      // are bundled into the Flutter web build under `assets/assets/...`, which
      // is byte-identical to what the desktop app already carries in its asset
      // bundle. Serve those straight from `rootBundle` so the staged web build
      // need not ship a second copy (see tools/build_web_app.ps1). Engine files
      // (manifests, fonts, packages) live under a single `assets/` and are left
      // to the web build, which tree-shakes them per platform.
      if (relativePath.startsWith('assets/assets/')) {
        final bundleKey = relativePath.substring('assets/'.length);
        final bundled = await _tryLoadAsset(bundleKey);
        if (bundled != null) {
          response.statusCode = HttpStatus.ok;
          response.headers.contentType = _contentTypeFor(relativePath);
          response.headers.contentLength = bundled.length;
          response.add(bundled);
          await response.close();
          return;
        }
      }

      final file = File(
        '${dir.path}${Platform.pathSeparator}'
        '${relativePath.replaceAll('/', Platform.pathSeparator)}',
      );
      if (!file.existsSync()) {
        response.statusCode = HttpStatus.notFound;
        response.headers.contentType = ContentType.text;
        response.write('404 - File Not Found');
        await response.close();
        return;
      }

      final bytes = await file.readAsBytes();
      response.statusCode = HttpStatus.ok;
      response.headers.contentType = _contentTypeFor(relativePath);
      response.headers.contentLength = bytes.length;
      response.add(bytes);
      await response.close();
    } catch (ex) {
      _broker.logError('[WebServer] Failed to serve web resource: $ex');
      try {
        response.statusCode = HttpStatus.internalServerError;
        response.headers.contentType = ContentType.text;
        response.write('500 - Internal Server Error');
        await response.close();
      } catch (_) {
        // Response already (partly) sent; nothing more to do.
      }
    }
  }

  /// Resolves the Flutter web build directory, or `null` if none is found.
  ///
  /// Search order: the `webAppPath` setting (device 0), a `web_app` folder next
  /// to the executable (Windows/Linux) or in the app bundle's `Resources`
  /// (macOS), and `build/web` under the working directory (dev convenience). A
  /// directory only qualifies if it contains `index.html`.
  Directory? _resolveWebAppDir() {
    final cached = _webAppDir;
    if (cached != null &&
        File(
          '${cached.path}${Platform.pathSeparator}'
          'index.html',
        ).existsSync()) {
      return cached;
    }

    final sep = Platform.pathSeparator;
    final candidates = <String>[];
    final configured = _broker.getValue<String>(0, 'webAppPath', '') ?? '';
    if (configured.isNotEmpty) candidates.add(configured);
    try {
      final exeDir = File(Platform.resolvedExecutable).parent.path;
      candidates.add('$exeDir${sep}web_app');
      // macOS .app bundle: the web build is staged under Contents/Resources
      // (Contents/MacOS holds the executable) so it is sealed by code signing.
      candidates.add('$exeDir$sep..${sep}Resources${sep}web_app');
    } catch (_) {
      // resolvedExecutable may be unavailable in some test hosts.
    }
    candidates.add('build${sep}web');

    for (final path in candidates) {
      final dir = Directory(path);
      if (dir.existsSync() &&
          File('${dir.path}${Platform.pathSeparator}index.html').existsSync()) {
        _webAppDir = dir;
        return dir;
      }
    }
    return null;
  }

  /// Loads a bundled asset (from the desktop app's own asset bundle),
  /// returning its bytes or `null` if it does not exist.
  Future<List<int>?> _tryLoadAsset(String assetKey) async {
    try {
      final data = await rootBundle.load(assetKey);
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } catch (_) {
      return null;
    }
  }

  /// Returns the MIME content type for [path] based on its file extension,
  /// mirroring the C# `GetMimeType` switch (with a few common additions).
  static ContentType _contentTypeFor(String path) {
    final dot = path.lastIndexOf('.');
    final ext = dot >= 0 ? path.substring(dot + 1).toLowerCase() : '';
    switch (ext) {
      case 'html':
      case 'htm':
        return ContentType.html;
      case 'css':
        return ContentType('text', 'css', charset: 'utf-8');
      case 'js':
      case 'mjs':
        return ContentType('application', 'javascript', charset: 'utf-8');
      case 'json':
        return ContentType('application', 'json', charset: 'utf-8');
      case 'webmanifest':
        return ContentType('application', 'manifest+json', charset: 'utf-8');
      case 'png':
        return ContentType('image', 'png');
      case 'jpg':
      case 'jpeg':
        return ContentType('image', 'jpeg');
      case 'gif':
        return ContentType('image', 'gif');
      case 'svg':
        return ContentType('image', 'svg+xml');
      case 'ico':
        return ContentType('image', 'x-icon');
      case 'txt':
        return ContentType.text;
      default:
        return ContentType('application', 'octet-stream');
    }
  }
}
