/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'bounded_http.dart';

class WeatherRadarFrame {
  const WeatherRadarFrame({required this.layerName, required this.observedAt});

  final String layerName;
  final DateTime observedAt;

  String get urlTemplate =>
      'https://mesonet.agron.iastate.edu/c/tile.py/1.0.0/'
      '$layerName/{z}/{x}/{y}.png';

  bool isStale(DateTime now) =>
      now.toUtc().difference(observedAt) >= const Duration(minutes: 15);

  static WeatherRadarFrame parse(String body, {required DateTime now}) {
    final data = jsonDecode(body);
    if (data is! Map<String, dynamic> || data['services'] is! List) {
      throw const FormatException('雷达元数据格式无效');
    }
    for (final entry in data['services'] as List) {
      if (entry is! Map<String, dynamic> || entry['id'] != 'ridge_uscomp_n0q') {
        continue;
      }
      final layer = entry['layername'];
      final time = entry['utc_valid'];
      if (layer is! String ||
          !RegExp(r'^ridge::USCOMP-N0Q-\d{12}$').hasMatch(layer) ||
          time is! String) {
        throw const FormatException('NEXRAD 雷达图层信息无效');
      }
      final observed = DateTime.tryParse(time);
      if (observed == null || !observed.isUtc) {
        throw const FormatException('雷达观测时间无效');
      }
      final stamp = observed
          .toIso8601String()
          .substring(0, 16)
          .replaceAll(RegExp('[-:T]'), '');
      if (!layer.endsWith(stamp) ||
          observed.difference(now.toUtc()) > const Duration(minutes: 10)) {
        throw const FormatException('雷达图层与观测时间不一致');
      }
      return WeatherRadarFrame(layerName: layer, observedAt: observed);
    }
    throw const FormatException('NEXRAD 雷达元数据不可用');
  }
}

class WeatherRadarHttpException implements Exception {
  const WeatherRadarHttpException(this.statusCode);
  final int statusCode;

  @override
  String toString() => '雷达元数据请求失败（HTTP $statusCode）';
}

Future<WeatherRadarFrame> fetchWeatherRadarFrame(
  http.Client client, {
  required DateTime now,
  Duration requestTimeout = const Duration(seconds: 20),
  int maxResponseBytes = 1024 * 1024,
}) async {
  final abort = Completer<void>();
  late final http.Response response;
  try {
    response = await sendBoundedRequest(
      client: client,
      request: http.AbortableRequest(
        'GET',
        Uri.parse('https://mesonet.agron.iastate.edu/json/tms.json'),
        abortTrigger: abort.future,
      ),
      abort: abort,
      timeout: requestTimeout,
      maxResponseBytes: maxResponseBytes,
    );
  } on HttpResponseTooLargeException {
    throw const FormatException('雷达元数据响应超过大小限制');
  }
  if (response.statusCode != 200) {
    throw WeatherRadarHttpException(response.statusCode);
  }
  return WeatherRadarFrame.parse(utf8.decode(response.bodyBytes), now: now);
}
