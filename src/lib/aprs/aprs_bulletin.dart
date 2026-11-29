import 'aprs_packet.dart';
import 'aprs_conversation.dart' show aprsPeerKey;
import 'packet_data_type.dart';

/// Keeps successive changes to each slot, not every repeated broadcast.
/// Sorting first makes live, RF and restored internet history agree.
List<AprsPacket> aprsBulletinUpdates(Iterable<AprsPacket> packets) {
  int compare((int, AprsPacket) a, (int, AprsPacket) b) {
    final time = a.$2.packet!.time.compareTo(b.$2.packet!.time);
    return time == 0 ? a.$1.compareTo(b.$1) : time;
  }

  final sorted =
      packets.indexed
          .where(
            (entry) =>
                entry.$2.dataType == PacketDataType.message &&
                entry.$2.messageData.bulletin != null &&
                entry.$2.packet != null,
          )
          .toList()
        ..sort(compare);
  final latest = <String, int>{};
  final updates = <(int, AprsPacket)>[];
  for (final entry in sorted) {
    final packet = entry.$2;
    final key = packet.messageData.bulletin!.slotKey(
      aprsPeerKey(packet.sourceCallsignWithId),
    );
    final previousIndex = latest[key];
    final previous = previousIndex == null ? null : updates[previousIndex].$2;
    if (previousIndex != null &&
        previous != null &&
        previous.messageData.msgText == packet.messageData.msgText) {
      if (previous.fromAprsIs && !packet.fromAprsIs) {
        updates[previousIndex] = entry;
      }
      continue;
    }
    latest[key] = updates.length;
    updates.add(entry);
  }
  updates.sort(compare);
  return updates.map((entry) => entry.$2).toList();
}

bool isAprsBulletinRepeat(AprsPacket packet, Iterable<AprsPacket> history) {
  final address = packet.messageData.bulletin;
  if (address == null || packet.packet == null) return false;
  final key = address.slotKey(aprsPeerKey(packet.sourceCallsignWithId));
  AprsPacket? latest;
  for (final previous in history) {
    if (previous.dataType != PacketDataType.message ||
        previous.messageData.bulletin?.slotKey(
              aprsPeerKey(previous.sourceCallsignWithId),
            ) !=
            key ||
        previous.packet == null ||
        previous.packet!.time.isAfter(packet.packet!.time)) {
      continue;
    }
    if (latest == null ||
        !previous.packet!.time.isBefore(latest.packet!.time)) {
      latest = previous;
    }
  }
  return latest != null &&
      latest.messageData.msgText == packet.messageData.msgText;
}
