import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/aprs/aprs_packet.dart';
import 'package:htcommander/aprsis/tnc2_codec.dart';
import 'package:htcommander/services/car_aprs_state.dart';

final now = DateTime.utc(2026, 11, 30, 12);

AprsPacket report({
  String callsign = 'W1AW-9',
  double latitude = 49,
  double longitude = -72,
  int secondsAgo = 0,
  bool internet = false,
}) {
  final packet = AprsPacket.parse(
    Tnc2Codec.decode('$callsign>APRS:!4903.50N/07201.75W>test')!,
  )!;
  packet.position.coordinateSet.latitude.value = latitude;
  packet.position.coordinateSet.longitude.value = longitude;
  packet.timeStamp = now.subtract(Duration(seconds: secondsAgo));
  packet.fromAprsIs = internet;
  return packet;
}

void main() {
  test(
    'merges unordered history chronologically without duplicate track points',
    () {
      final state = CarAprsState();
      state.add(report(latitude: 51));
      state.add(report(latitude: 49, secondsAgo: 20));
      state.add(report(latitude: 50, secondsAgo: 10));
      state.add(report(latitude: 50, secondsAgo: 10));
      state.add(report(latitude: 51, secondsAgo: 5));
      final station = state.snapshot(now: now).single;
      expect(station['latitude'], 51);
      expect(station['time'], now.millisecondsSinceEpoch);
      expect(station['track'], [
        [49.0, -72.0],
        [50.0, -72.0],
        [51.0, -72.0],
      ]);
      expect(station['glyph'], isA<int>());
    },
  );

  test(
    'internet filtering does not leak internet positions into RF tracks',
    () {
      final state = CarAprsState()
        ..add(report(latitude: 49, secondsAgo: 10))
        ..add(report(latitude: 50, internet: true));
      final rf = state.snapshot(now: now, showInternet: false).single;
      expect(rf['latitude'], 49);
      expect(rf['track'], [
        [49.0, -72.0],
      ]);
      expect(state.snapshot(now: now).single['latitude'], 50);
    },
  );

  test(
    'an RF copy remains visible when an internet duplicate arrived first',
    () {
      final state = CarAprsState()
        ..add(report(internet: true))
        ..add(report());
      final station = state.snapshot(now: now, showInternet: false).single;
      expect(station['internet'], isFalse);
      expect(station['track'], [
        [49.0, -72.0],
      ]);
      expect(state.snapshot(now: now).single['internet'], isFalse);
    },
  );

  test(
    'bounds reports and stations, expires old history, and clears snapshots',
    () {
      final state = CarAprsState();
      for (var i = 0; i < 80; i++) {
        state.add(report(latitude: 49 + i / 1000, secondsAgo: 80 - i));
      }
      expect(
        (state.snapshot(now: now).single['track'] as List).length,
        CarAprsState.maxReports,
      );
      for (var i = 0; i < 150; i++) {
        state.add(report(callsign: 'W$i', secondsAgo: 0));
      }
      expect(state.snapshot(now: now).length, CarAprsState.maxStations);
      expect(state.snapshot(now: now.add(const Duration(hours: 25))), isEmpty);
      state.add(report());
      state.clear();
      expect(state.snapshot(now: now), isEmpty);
    },
  );

  test(
    'rejects invalid coordinates and uses the original third-party sender',
    () {
      final state = CarAprsState()
        ..add(report(latitude: double.nan))
        ..add(report(latitude: 91))
        ..add(report(longitude: 181))
        ..add(report(latitude: 0, longitude: 0));
      expect(state.snapshot(now: now), isEmpty);
      final packet = AprsPacket.parse(
        Tnc2Codec.decode(
          'IGATE>APRS:}W1AW-9>APRS,TCPIP*:!4903.50N/07201.75W>mobile',
        )!,
      )!..timeStamp = now;
      state.add(packet);
      expect(state.snapshot(now: now).single['callsign'], 'W1AW-9');
    },
  );

  test(
    'removes expired track points and never rewinds the latest metadata',
    () {
      final state = CarAprsState()
        ..add(report(latitude: 48, secondsAgo: 90000))
        ..add(report(latitude: 50, internet: true))
        ..add(report(latitude: 49, secondsAgo: 10));
      final station = state.snapshot(now: now).single;
      expect(station['internet'], isTrue);
      expect(station['track'], [
        [49.0, -72.0],
        [50.0, -72.0],
      ]);
    },
  );
}
