import '../aprs/aprs_packet.dart';
import '../aprs/aprs_symbols.dart';

/// Bounded APRS history shared with the car, independent of the phone map.
class CarAprsState {
  static const maxStations = 128;
  static const maxReports = 64;
  static const maxAge = Duration(hours: 24);

  final _stations = <String, List<_Report>>{};

  void clear() => _stations.clear();

  void add(AprsPacket packet) {
    if (!packet.position.isValid()) return;
    final latitude = packet.position.coordinateSet.latitude.value;
    final longitude = packet.position.coordinateSet.longitude.value;
    final callsign = packet.sourceCallsignWithId;
    if (callsign.isEmpty ||
        !validPosition(latitude, longitude) ||
        (latitude == 0 && longitude == 0)) {
      return;
    }
    final time = packet.timeStamp ?? packet.packet?.time;
    if (time == null) return;
    final reports = _stations.putIfAbsent(callsign, () => []);
    final report = _Report(
      latitude,
      longitude,
      time.millisecondsSinceEpoch,
      packet.symbolTable,
      packet.symbol,
      packet.comment,
      packet.fromAprsIs,
    );
    if (reports.any(
      (r) =>
          r.time == report.time &&
          r.latitude == latitude &&
          r.longitude == longitude &&
          r.internet == report.internet,
    )) {
      return;
    }
    reports.add(report);
    reports.sort((a, b) {
      final time = a.time.compareTo(b.time);
      if (time != 0) return time;
      return a.internet == b.internet ? 0 : (a.internet ? -1 : 1);
    });
    if (reports.length > maxReports) {
      reports.removeRange(0, reports.length - maxReports);
    }
    if (_stations.length > maxStations) {
      final oldest = _stations.keys.reduce(
        (a, b) => _stations[a]!.last.time <= _stations[b]!.last.time ? a : b,
      );
      _stations.remove(oldest);
    }
  }

  List<Map<String, Object?>> snapshot({
    required DateTime now,
    bool showInternet = true,
  }) {
    final cutoff = now.subtract(maxAge).millisecondsSinceEpoch;
    _stations.removeWhere((_, reports) => reports.last.time < cutoff);
    final result = <Map<String, Object?>>[];
    for (final entry in _stations.entries) {
      final reports = entry.value
          .where((r) => r.time >= cutoff && (showInternet || !r.internet))
          .toList();
      if (reports.isEmpty) continue;
      final latest = reports.last;
      final symbol = aprsSymbolFor(latest.table, latest.symbol);
      final track = <List<double>>[];
      for (final report in reports) {
        if (track.isEmpty ||
            track.last[0] != report.latitude ||
            track.last[1] != report.longitude) {
          track.add([report.latitude, report.longitude]);
        }
      }
      result.add({
        'callsign': entry.key,
        'latitude': latest.latitude,
        'longitude': latest.longitude,
        'time': latest.time,
        'comment': latest.comment,
        'internet': latest.internet,
        'glyph': aprsIconFor(latest.table, latest.symbol).codePoint,
        'badge': symbol?.badgeText ?? '',
        'overlay': aprsIsOverlay(latest.table) ? latest.table : '',
        'track': track,
      });
    }
    return result;
  }

  static bool validPosition(double latitude, double longitude) =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude.abs() <= 90 &&
      longitude.abs() <= 180;
}

class _Report {
  const _Report(
    this.latitude,
    this.longitude,
    this.time,
    this.table,
    this.symbol,
    this.comment,
    this.internet,
  );

  final double latitude;
  final double longitude;
  final int time;
  final String table;
  final String symbol;
  final String comment;
  final bool internet;
}
