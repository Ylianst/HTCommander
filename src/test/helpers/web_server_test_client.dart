import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Logs into the local hosted-web service and returns its session cookie.
Future<String> loginWebServerForTest(int port, String password) async {
  final body = 'password=${Uri.encodeQueryComponent(password)}';
  final socket = await Socket.connect(InternetAddress.loopbackIPv4, port);
  socket.write(
    'POST /remote-login HTTP/1.1\r\n'
    'Host: 127.0.0.1:$port\r\n'
    'Content-Type: application/x-www-form-urlencoded\r\n'
    'Content-Length: ${utf8.encode(body).length}\r\n'
    'Connection: close\r\n\r\n'
    '$body',
  );
  await socket.flush();
  final response = await socket
      .timeout(const Duration(seconds: 3))
      .fold<BytesBuilder>(BytesBuilder(copy: false), (builder, chunk) {
        builder.add(chunk);
        return builder;
      })
      .then(
        (builder) => utf8.decode(builder.takeBytes(), allowMalformed: true),
      );
  await socket.close();

  final header = response.split('\r\n\r\n').first;
  if (!header.startsWith('HTTP/1.1 303')) {
    throw StateError(
      'Web-server test login failed: ${header.split('\r\n').first}',
    );
  }
  final setCookie = header
      .split('\r\n')
      .firstWhere((line) => line.toLowerCase().startsWith('set-cookie:'));
  return setCookie.substring('set-cookie:'.length).trim().split(';').first;
}
