import 'meshcore_message.dart';

class MeshCoreBlockedStation {
  const MeshCoreBlockedStation({
    required this.kind,
    required this.id,
    required this.name,
  });

  final String kind;
  final String id;
  final String name;

  static bool isValidIdentity(String kind, String id) =>
      id.trim().isNotEmpty &&
      (kind == MeshCoreKind.group ||
          kind == MeshCoreKind.user &&
              RegExp(r'^[0-9a-f]{12}$').hasMatch(id));

  factory MeshCoreBlockedStation.fromJson(Object? value) {
    if (value is! Map ||
        value['kind'] is! String ||
        value['id'] is! String ||
        value['name'] is! String) {
      throw const FormatException('Invalid blocked station');
    }
    final kind = value['kind'] as String;
    final id = value['id'] as String;
    if (!isValidIdentity(kind, id)) {
      throw const FormatException('Invalid blocked station identity');
    }
    return MeshCoreBlockedStation(
      kind: kind,
      id: id,
      name: value['name'] as String,
    );
  }

  Map<String, String> toJson() => {'kind': kind, 'id': id, 'name': name};
}

class MeshCoreBlockList {
  const MeshCoreBlockList([this.entries = const []]);

  final List<MeshCoreBlockedStation> entries;

  factory MeshCoreBlockList.fromJson(Object? value) {
    if (value is! List) throw const FormatException('Invalid block list');
    return MeshCoreBlockList(
      List.unmodifiable(value.map(MeshCoreBlockedStation.fromJson)),
    );
  }

  bool contains(String kind, String id) =>
      entries.any((entry) => entry.kind == kind && entry.id == id);

  bool blocks(MeshCoreMessage message) =>
      !message.outgoing &&
      contains(
        message.kind,
        message.kind == MeshCoreKind.group
            ? message.sender
            : message.peer.toLowerCase(),
      );

  List<Map<String, String>> toJson() =>
      entries.map((entry) => entry.toJson()).toList();
}
