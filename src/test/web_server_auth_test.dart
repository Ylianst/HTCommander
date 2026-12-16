import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/dialogs/app_settings.dart';
import 'package:htcommander/handlers/web_server_handler.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/services/web/web_server_io.dart';

import 'helpers/web_server_test_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('authentication toggles HTTP and WebSocket access', () async {
    final dir = await Directory.systemTemp.createTemp('htc-web-test-');
    addTearDown(() => dir.delete(recursive: true));
    const app = '<html><title>HTCommander app</title></html>';
    await File(
      '${dir.path}${Platform.pathSeparator}index.html',
    ).writeAsString(app);
    addTearDown(DataBroker.reset);
    final reservation = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = reservation.port;
    await reservation.close();
    DataBroker.dispatch(deviceId: 0, name: 'webAppPath', data: dir.path);
    final probe = DataBrokerClient();
    addTearDown(probe.dispose);
    var listening = Completer<void>();
    probe.subscribe(
      deviceId: 1,
      name: 'LogInfo',
      callback: (_, _, data) {
        if (data == '[WebServer] Listening on port $port') listening.complete();
      },
    );
    final handler = WebServerHandler()..init();
    addTearDown(handler.dispose);
    AppSettings.loadFromDataBroker()
        .copyWith(
          webServerEnabled: true,
          webServerLocalOnly: true,
          webServerPort: port,
        )
        .saveToDataBroker();
    await listening.future.timeout(const Duration(seconds: 3));

    final index = await _request(port, 'GET', '/');
    expect(index.statusCode, HttpStatus.ok);
    expect(index.body, app);
    expect(index.headers['set-cookie'], isNull);
    final login = await _request(port, 'POST', '/remote-login');
    expect(login.statusCode, HttpStatus.notFound);
    expect(login.headers['set-cookie'], isNull);

    final wsUrl = 'ws://127.0.0.1:$port/websocket.aspx';
    await expectLater(
      WebSocket.connect(wsUrl, headers: {'origin': 'https://other.example'}),
      throwsA(isA<WebSocketException>()),
    );
    final socket = await WebSocket.connect(
      wsUrl,
      headers: {'origin': 'http://127.0.0.1:$port'},
    );
    final disconnected = socket.listen((_) {}).asFuture<void>();

    listening = Completer<void>();
    AppSettings.loadFromDataBroker()
        .copyWith(
          webServerAuthEnabled: true,
          webServerPassword: 'new-access-password',
        )
        .saveToDataBroker();
    await listening.future.timeout(const Duration(seconds: 3));
    await disconnected.timeout(const Duration(seconds: 3));
    expect(
      (await _request(port, 'GET', '/')).body,
      contains('HTCommander Remote Access'),
    );
    await expectLater(
      WebSocket.connect(wsUrl),
      throwsA(isA<WebSocketException>()),
    );

    listening = Completer<void>();
    AppSettings.loadFromDataBroker()
        .copyWith(webServerAuthEnabled: false)
        .saveToDataBroker();
    await listening.future.timeout(const Duration(seconds: 3));
    expect((await _request(port, 'GET', '/')).body, app);
    final reopened = await WebSocket.connect(wsUrl);
    await reopened.close();
  });

  test('stopping an open listener during bind cancels startup', () async {
    final server = WebServer(
      0,
      '',
      loopbackOnly: true,
      requireAuthentication: false,
    );
    addTearDown(server.dispose);
    final startup = server.start();
    server.stop();
    expect(await startup, isFalse);
    expect(server.boundPort, isNull);
  });

  test('web app and WebSocket require a password session', () async {
    final server = WebServer(
      0,
      'test-access-password-12',
      maxWebSocketClients: 1,
    );
    WebSocketClient? connectedClient;
    server.onClientConnected = (client) => connectedClient = client;
    expect(await server.start(), isTrue);
    final port = server.boundPort!;

    try {
      final loginPage = await _request(port, 'GET', '/');
      expect(loginPage.statusCode, HttpStatus.ok);
      expect(loginPage.body, contains('HTCommander Remote Access'));
      expect(loginPage.headers['content-language'], 'en');
      expect(loginPage.body, isNot(contains('Flutter web build not found')));

      await expectLater(
        WebSocket.connect('ws://127.0.0.1:$port/websocket.aspx'),
        throwsA(anything),
      );

      final badLogin = await _request(
        port,
        'POST',
        '/remote-login',
        acceptLanguage: 'zh-CN',
        body: Uri(
          queryParameters: <String, String>{'password': 'not-the-password'},
        ).query,
      );
      expect(badLogin.statusCode, HttpStatus.unauthorized);
      expect(badLogin.headers['content-language'], 'zh');
      expect(badLogin.body, contains('HTCommander 远程访问'));
      expect(badLogin.body, contains('密码不正确'));

      final crossSiteLogin = await _request(
        port,
        'POST',
        '/remote-login',
        forwardedProto: 'https',
        forwardedHost: 'bi4apf.asia',
        origin: 'https://attacker.example',
        body: Uri(
          queryParameters: <String, String>{
            'password': 'test-access-password-12',
          },
        ).query,
      );
      expect(crossSiteLogin.statusCode, HttpStatus.forbidden);

      final goodLogin = await _request(
        port,
        'POST',
        '/remote-login',
        forwardedProto: 'https',
        forwardedHost: 'bi4apf.asia',
        origin: 'https://bi4apf.asia',
        body: Uri(
          queryParameters: <String, String>{
            'password': 'test-access-password-12',
          },
        ).query,
      );
      expect(goodLogin.statusCode, HttpStatus.seeOther);
      final setCookie = goodLogin.headers['set-cookie']!;
      final cookie = Cookie.fromSetCookieValue(setCookie);
      expect(cookie.name, 'htc_remote_session');
      expect(cookie.httpOnly, isTrue);
      expect(cookie.sameSite, SameSite.strict);
      expect(cookie.secure, isTrue);

      final response = await _request(
        port,
        'GET',
        '/missing',
        cookie: '${cookie.name}=${cookie.value}',
      );
      expect(response.statusCode, HttpStatus.notFound);
      expect(response.body, isNot(contains('HTCommander Remote Access')));

      await expectLater(
        WebSocket.connect(
          'ws://127.0.0.1:$port/websocket.aspx',
          headers: <String, dynamic>{
            'cookie': '${cookie.name}=${cookie.value}',
            'origin': 'https://attacker.example',
          },
        ),
        throwsA(anything),
      );

      for (final origin in <String>[
        'http://127.0.0.1:${port + 1}',
        'https://127.0.0.1:$port',
        'http://127.0.0.1:$port/other-path',
      ]) {
        await expectLater(
          WebSocket.connect(
            'ws://127.0.0.1:$port/websocket.aspx',
            headers: <String, dynamic>{
              'cookie': '${cookie.name}=${cookie.value}',
              'origin': origin,
            },
          ),
          throwsA(anything),
        );
      }

      final socket = await WebSocket.connect(
        'ws://127.0.0.1:$port/websocket.aspx',
        headers: <String, dynamic>{
          'cookie': '${cookie.name}=${cookie.value}',
          'origin': 'https://bi4apf.asia',
          'x-forwarded-proto': 'https',
          'x-forwarded-host': 'bi4apf.asia',
        },
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(server.clientCount, 1);
      expect(connectedClient?.pingInterval, WebServer.webSocketPingInterval);

      await expectLater(
        WebSocket.connect(
          'ws://127.0.0.1:$port/websocket.aspx',
          headers: <String, dynamic>{
            'cookie': '${cookie.name}=${cookie.value}',
          },
        ),
        throwsA(anything),
      );
      expect(server.clientCount, 1);
      await socket.close();
    } finally {
      server.dispose();
    }
  });

  test('refuses to start without a strong access password', () async {
    for (final password in ['', 'short']) {
      final server = WebServer(0, password, requireAuthentication: true);
      addTearDown(server.dispose);
      expect(await server.start(), isFalse);
      expect(server.isRunning, isFalse);
    }
  });

  test('closes clients that send oversized WebSocket messages', () async {
    final server = WebServer(0, 'test-access-password-12');
    var textMessagesForwarded = 0;
    var binaryMessagesForwarded = 0;
    server.onTextMessage = (_, _) => textMessagesForwarded++;
    server.onBinaryMessage = (_, _) => binaryMessagesForwarded++;
    expect(await server.start(), isTrue);

    try {
      final cookie = await loginWebServerForTest(
        server.boundPort!,
        'test-access-password-12',
      );
      for (final payload in <Object>[
        List<String>.filled(WebServer.maxWebSocketMessageBytes + 1, 'x').join(),
        List<String>.filled(30 * 1024, '中').join(),
        Uint8List(WebServer.maxWebSocketMessageBytes + 1),
      ]) {
        final socket = await WebSocket.connect(
          'ws://127.0.0.1:${server.boundPort}/websocket.aspx',
          headers: <String, dynamic>{'cookie': cookie},
        );
        final closed = socket.listen((_) {}).asFuture<void>();
        socket.add(payload);
        await closed.timeout(const Duration(seconds: 3));
        expect(socket.closeCode, WebSocketStatus.protocolError);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(server.clientCount, 0);
      }
      expect(textMessagesForwarded, 0);
      expect(binaryMessagesForwarded, 0);
    } finally {
      server.dispose();
    }
  });

  test('closes a WebSocket client when its outbound queue is full', () async {
    final server = WebServer(
      0,
      'test-access-password-12',
      maxWebSocketQueuedBytes: 10,
    );
    final connected = Completer<void>();
    server.onClientConnected = (_) {
      if (!connected.isCompleted) connected.complete();
    };
    expect(await server.start(), isTrue);

    try {
      final cookie = await loginWebServerForTest(
        server.boundPort!,
        'test-access-password-12',
      );
      final socket = await WebSocket.connect(
        'ws://127.0.0.1:${server.boundPort}/websocket.aspx',
        headers: <String, dynamic>{'cookie': cookie},
      );
      await connected.future.timeout(const Duration(seconds: 3));
      final closed = socket.listen((_) {}).asFuture<void>();

      // Queue both frames in one event turn so the second frame exceeds the
      // deliberately small per-client budget deterministically.
      server.broadcastBinary(Uint8List(6));
      server.broadcastBinary(Uint8List(6));

      await closed.timeout(const Duration(seconds: 3));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(server.clientCount, 0);
    } finally {
      server.dispose();
    }
  });

  test('caps active sessions without invalidating existing sessions', () async {
    final server = WebServer(0, 'test-access-password-12', maxSessions: 1);
    expect(await server.start(), isTrue);
    final port = server.boundPort!;

    try {
      final first = await _request(
        port,
        'POST',
        '/remote-login',
        forwardedProto: 'https',
        forwardedFor: '2001:db8::1',
        body: Uri(
          queryParameters: <String, String>{
            'password': 'test-access-password-12',
          },
        ).query,
      );
      expect(first.statusCode, HttpStatus.seeOther);
      final cookie = Cookie.fromSetCookieValue(first.headers['set-cookie']!);

      final overflow = await _request(
        port,
        'POST',
        '/remote-login',
        forwardedProto: 'https',
        forwardedFor: '2001:db8::2',
        body: Uri(
          queryParameters: <String, String>{
            'password': 'test-access-password-12',
          },
        ).query,
      );
      expect(overflow.statusCode, HttpStatus.serviceUnavailable);
      expect(overflow.headers[HttpHeaders.retryAfterHeader], '60');
      expect(overflow.body, contains('The remote session limit'));

      final stillAuthenticated = await _request(
        port,
        'GET',
        '/missing',
        cookie: '${cookie.name}=${cookie.value}',
      );
      expect(stillAuthenticated.statusCode, HttpStatus.notFound);
    } finally {
      server.dispose();
    }
  });

  test('loopback-only mode binds the web server to this PC', () async {
    final server = WebServer(
      0,
      'test-access-password-12',
      loopbackOnly: true,
    );
    expect(await server.start(), isTrue);
    try {
      expect(server.boundAddress, '127.0.0.1');
      final response = await _request(server.boundPort!, 'GET', '/');
      expect(response.statusCode, HttpStatus.ok);
    } finally {
      server.dispose();
    }
  });

  test(
    'closes a login request whose body exceeds the total deadline',
    () async {
      final server = WebServer(
        0,
        'test-access-password-12',
        loginBodyTimeout: const Duration(milliseconds: 100),
      );
      expect(await server.start(), isTrue);
      final socket = await Socket.connect('127.0.0.1', server.boundPort!);
      try {
        socket.write(
          'POST /remote-login HTTP/1.1\r\n'
          'Host: 127.0.0.1:${server.boundPort}\r\n'
          'Content-Type: application/x-www-form-urlencoded\r\n'
          'Content-Length: 100\r\n'
          'Connection: close\r\n\r\n'
          'password=',
        );
        await socket.flush();
        final bytes = <int>[];
        await for (final chunk in socket.timeout(const Duration(seconds: 2))) {
          bytes.addAll(chunk);
        }
        final response = latin1.decode(bytes);
        expect(response, contains('408'));
      } finally {
        socket.destroy();
        server.dispose();
      }
    },
  );

  test(
    'bounds login rate-limit entries and preserves active lockouts',
    () async {
      final server = WebServer(
        0,
        'test-access-password-12',
        maxLoginRateLimitEntries: 2,
      );
      expect(await server.start(), isTrue);
      final port = server.boundPort!;
      final body = Uri(
        queryParameters: <String, String>{'password': 'wrong-password'},
      ).query;
      try {
        for (final ip in <String>['2001:db8::1', '2001:db8::2']) {
          for (var attempt = 0; attempt < 5; attempt++) {
            final response = await _request(
              port,
              'POST',
              '/remote-login',
              forwardedProto: 'https',
              forwardedFor: ip,
              body: body,
            );
            expect(response.statusCode, HttpStatus.unauthorized);
          }
        }

        final overflow = await _request(
          port,
          'POST',
          '/remote-login',
          forwardedProto: 'https',
          forwardedFor: '2001:db8::3',
          body: Uri(
            queryParameters: <String, String>{
              'password': 'test-access-password-12',
            },
          ).query,
        );
        expect(overflow.statusCode, HttpStatus.tooManyRequests);
      } finally {
        server.dispose();
      }
    },
  );

  test(
    'reports a readable Chinese diagnostic when the port cannot be bound',
    () async {
      final occupied = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
      final diagnostics = <String>[];
      final listener = DataBrokerClient();
      listener.subscribe(
        deviceId: 1,
        name: 'LogError',
        callback: (_, _, data) => diagnostics.add(data! as String),
      );
      final server = WebServer(occupied.port, 'test-access-password-12');
      try {
        expect(await server.start(), isFalse);
        expect(
          diagnostics.single,
          matches(r'^\[WebServer\] (Port already in use|Access denied|Cannot listen on this port)'),
        );
        expect(diagnostics.single, contains('${occupied.port}'));
      } finally {
        server.dispose();
        listener.dispose();
        await occupied.close();
      }
    },
  );

  test(
    'limits repeated password failures per forwarded client address',
    () async {
      final server = WebServer(0, 'test-access-password-12');
      expect(await server.start(), isTrue);
      final port = server.boundPort!;

      try {
        for (var attempt = 0; attempt < 5; attempt++) {
          final response = await _request(
            port,
            'POST',
            '/remote-login',
            forwardedProto: 'https',
            forwardedFor: '2001:db8::1',
            body: Uri(
              queryParameters: <String, String>{'password': 'wrong-password'},
            ).query,
          );
          expect(response.statusCode, HttpStatus.unauthorized);
        }
        final blocked = await _request(
          port,
          'POST',
          '/remote-login',
          forwardedProto: 'https',
          forwardedFor: '2001:db8::1',
          body: Uri(
            queryParameters: <String, String>{
              'password': 'test-access-password-12',
            },
          ).query,
        );
        expect(blocked.statusCode, HttpStatus.tooManyRequests);

        final otherClient = await _request(
          port,
          'POST',
          '/remote-login',
          forwardedProto: 'https',
          forwardedFor: '2001:db8::2',
          body: Uri(
            queryParameters: <String, String>{
              'password': 'test-access-password-12',
            },
          ).query,
        );
        expect(otherClient.statusCode, HttpStatus.seeOther);
      } finally {
        server.dispose();
      }
    },
  );
}

Future<_HttpResponse> _request(
  int port,
  String method,
  String path, {
  String body = '',
  String? cookie,
  String? forwardedProto,
  String? forwardedHost,
  String? forwardedFor,
  String? origin,
  String? acceptLanguage,
}) async {
  final socket = await Socket.connect('127.0.0.1', port);
  final request = StringBuffer()
    ..write('$method $path HTTP/1.1\r\n')
    ..write('Host: 127.0.0.1:$port\r\n')
    ..write('Connection: close\r\n');
  if (cookie != null) request.write('Cookie: $cookie\r\n');
  if (origin != null) request.write('Origin: $origin\r\n');
  if (acceptLanguage != null) {
    request.write('Accept-Language: $acceptLanguage\r\n');
  }
  if (forwardedProto != null) {
    request.write('X-Forwarded-Proto: $forwardedProto\r\n');
  }
  if (forwardedHost != null) {
    request.write('X-Forwarded-Host: $forwardedHost\r\n');
  }
  if (forwardedFor != null) {
    request.write('X-Forwarded-For: $forwardedFor\r\n');
  }
  if (method == 'POST') {
    request
      ..write('Content-Type: application/x-www-form-urlencoded\r\n')
      ..write('Content-Length: ${utf8.encode(body).length}\r\n');
  }
  request.write('\r\n$body');
  socket.write(request.toString());
  await socket.flush();
  final bytes = <int>[];
  await for (final chunk in socket) {
    bytes.addAll(chunk);
  }
  final responseBytes = Uint8List.fromList(bytes);
  final headerEnd = _findHeaderEnd(responseBytes);
  final headerText = latin1.decode(responseBytes.sublist(0, headerEnd));
  final lines = headerText.split('\r\n');
  final status = int.parse(lines.first.split(' ')[1]);
  final headers = <String, String>{};
  for (final line in lines.skip(1)) {
    final separator = line.indexOf(':');
    if (separator > 0) {
      headers[line.substring(0, separator).toLowerCase()] = line
          .substring(separator + 1)
          .trim();
    }
  }
  final bodyBytes = responseBytes.sublist(headerEnd + 4);
  final decodedBody = headers['transfer-encoding']?.toLowerCase() == 'chunked'
      ? _decodeChunked(bodyBytes)
      : bodyBytes;
  await socket.close();
  return _HttpResponse(status, headers, utf8.decode(decodedBody));
}

int _findHeaderEnd(Uint8List bytes) {
  for (var i = 0; i + 3 < bytes.length; i++) {
    if (bytes[i] == 13 &&
        bytes[i + 1] == 10 &&
        bytes[i + 2] == 13 &&
        bytes[i + 3] == 10) {
      return i;
    }
  }
  throw const FormatException('Invalid HTTP response: missing header end.');
}

Uint8List _decodeChunked(Uint8List bytes) {
  final output = BytesBuilder(copy: false);
  var offset = 0;
  while (offset < bytes.length) {
    final lineEnd = _findCrlf(bytes, offset);
    final sizeText = ascii
        .decode(bytes.sublist(offset, lineEnd))
        .split(';')
        .first;
    final size = int.parse(sizeText, radix: 16);
    offset = lineEnd + 2;
    if (size == 0) break;
    output.add(bytes.sublist(offset, offset + size));
    offset += size + 2;
  }
  return output.takeBytes();
}

int _findCrlf(Uint8List bytes, int start) {
  for (var i = start; i + 1 < bytes.length; i++) {
    if (bytes[i] == 13 && bytes[i + 1] == 10) return i;
  }
  throw const FormatException('Invalid HTTP chunk.');
}

class _HttpResponse {
  const _HttpResponse(this.statusCode, this.headers, this.body);

  final int statusCode;
  final Map<String, String> headers;
  final String body;
}
