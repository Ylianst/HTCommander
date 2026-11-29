import 'aprs_conversation.dart';

bool isFindPeer(String? peer) => peer != null && aprsPeerKey(peer) == 'FIND';

class FindReply {
  final String station;
  final String lastHeard;
  final String gateway;
  final String? speed;
  final String distance;
  final String grid;

  const FindReply({
    required this.station,
    required this.lastHeard,
    required this.gateway,
    required this.speed,
    required this.distance,
    required this.grid,
  });
}

final _findReplyPattern = RegExp(
  r'^([A-Z0-9]{1,6}(?:-(?:[0-9]|1[0-5]))?):\s+'
  r'((?=\d)(?:\d+d)?(?:\d+h)?(?:\d+m)?(?:\d+s)?)\s+ago\s+'
  r'Via\s+([A-Z0-9-]+)\s+'
  r'(?:(\d+(?:\.\d+)?(?:mph|kmh|kph))\s+)?'
  r'(\d+(?:\.\d+)?(?:mi|km))\s+away\s+'
  r'([A-R]{2}[0-9]{2}[A-X]{2})$',
  caseSensitive: false,
);

/// Unknown or incomplete bot replies keep their ordinary chat rendering.
FindReply? decodeFindReply(String text) {
  final match = _findReplyPattern.firstMatch(text.trim());
  if (match == null) return null;
  return FindReply(
    station: match[1]!.toUpperCase(),
    lastHeard: match[2]!,
    gateway: match[3]!,
    speed: match[4],
    distance: match[5]!,
    grid: match[6]!,
  );
}
