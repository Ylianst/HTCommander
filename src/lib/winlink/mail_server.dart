// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../services/data_broker_client.dart';
import 'mail_store.dart';

/// Shared native transport for the loopback-only, authenticated mail bridge.
abstract class MailServer {
  MailServer(
    this.port, {
    required this.store,
    required this.account,
    required this.password,
  });

  static const maxMessageBytes = 10 * 1024 * 1024;
  final int port;
  final MailStore store;
  final String account;
  final String password;
  final broker = DataBrokerClient();
  ServerSocket? _listener;
  final Map<MailSession, Future<void>> _sessions = {};
  bool get isRunning => _listener != null;
  int? get boundPort => _listener?.port;
  String get protocol;
  MailSession createSession(Socket socket);

  bool authenticate(String username, String suppliedPassword) {
    final normalized = username.toUpperCase();
    return password.isNotEmpty &&
        suppliedPassword == password &&
        (normalized == account.toUpperCase() ||
            normalized == '${account.toUpperCase()}@WINLINK.ORG');
  }

  Future<bool> start() async {
    if (isRunning) return true;
    if (account.isEmpty || password.isEmpty) {
      broker.logError('[$protocol] 启动服务需要呼号和桥接密码');
      return false;
    }
    try {
      _listener = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
      _listener!.listen(
        (socket) {
          if (!isRunning || _sessions.length >= 8) {
            socket.destroy();
            return;
          }
          final session = createSession(socket);
          _sessions[session] = session.run().whenComplete(() {
            _sessions.remove(session);
          });
        },
        onError: (Object error) {
          broker.logError('[$protocol] 监听器错误：$error');
        },
      );
      broker.logInfo('[$protocol] 正在监听 127.0.0.1:$boundPort');
      return true;
    } on SocketException catch (error) {
      broker.logError('[$protocol] 启动失败：$error');
      return false;
    }
  }

  Future<void> stop() async {
    final listener = _listener;
    _listener = null;
    final sessions = Map<MailSession, Future<void>>.of(_sessions);
    for (final session in sessions.keys) {
      session.abort();
    }
    await listener?.close();
    await Future.wait(sessions.values);
  }

  void dispose() {
    unawaited(stop());
    broker.dispose();
  }
}

abstract class MailSession {
  MailSession(this.server, this.socket);
  final MailServer server;
  final Socket socket;
  bool closed = false;
  int authFailures = 0;
  String get greeting;
  String get failureResponse;
  Future<void> handleLine(String line);
  void onClosed() {}

  void reply(String line) {
    if (!closed) socket.write('$line\r\n');
  }

  Future<void> finish() async {
    if (closed) return;
    closed = true;
    await socket.flush();
    await socket.close();
  }

  void abort() {
    closed = true;
    socket.destroy();
  }

  Future<void> run() async {
    try {
      reply(greeting);
      var buffered = '';
      await for (final bytes in socket.timeout(const Duration(minutes: 5))) {
        // Latin-1 preserves each octet, including UTF-8 split across packets.
        buffered += latin1.decode(bytes);
        while (!closed) {
          final end = buffered.indexOf('\n');
          if (end < 0) break;
          if (end > 65536) throw const FormatException('Mail line too long');
          var line = buffered.substring(0, end);
          buffered = buffered.substring(end + 1);
          if (line.endsWith('\r')) line = line.substring(0, line.length - 1);
          await handleLine(line);
        }
        if (closed) break;
        if (buffered.length > 65536) {
          throw const FormatException('Mail line too long');
        }
      }
    } on SocketException catch (error) {
      if (!closed) {
        server.broker.logError('[${server.protocol}] 客户端连接错误：$error');
      }
    } on TimeoutException {
      server.broker.logInfo('[${server.protocol}] 空闲客户端已断开');
    } catch (error) {
      server.broker.logError('[${server.protocol}] 会话处理失败：$error');
      reply(failureResponse);
      try {
        await finish();
      } on SocketException catch (error) {
        server.broker.logError('[${server.protocol}] 关闭客户端连接失败：$error');
      }
    } finally {
      abort();
      onClosed();
    }
  }
}
