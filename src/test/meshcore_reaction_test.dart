import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/meshcore/meshcore_message.dart';
import 'package:htcommander/meshcore/meshcore_reaction.dart';

MeshCoreMessage _message({
  String kind = MeshCoreKind.user,
  String text = 'Hello',
  String sender = 'Alice',
  int senderTime = 1,
}) => MeshCoreMessage(
  time: DateTime.fromMillisecondsSinceEpoch(1000),
  senderTime: senderTime,
  kind: kind,
  peer: kind == MeshCoreKind.group ? 'channel' : 'peer',
  outgoing: false,
  sender: sender,
  text: text,
  state: MeshCoreDelivery.received,
);

void main() {
  test(
    'MeshCore One hashes UTF-8 message text and little-endian timestamp',
    () {
      expect(MeshCoreReactionCodec.meshCoreOneHash('Hello', 1), 'h9wdtr79');
      expect(
        MeshCoreReactionCodec.meshCoreOneHash('target message', 1700000000),
        '95b5fpd6',
      );
    },
  );

  test('builds direct and channel MeshCore One wire formats', () {
    expect(MeshCoreReactionCodec.build(_message(), '👍'), '👍\nh9wdtr79');
    expect(
      MeshCoreReactionCodec.build(_message(kind: MeshCoreKind.group), '👍'),
      '@[Alice]👍\nh9wdtr79',
    );
    expect(
      () => MeshCoreReactionCodec.build(_message(), '👍🏻😂'),
      throwsArgumentError,
    );
    expect(
      () => MeshCoreReactionCodec.build(
        _message(kind: MeshCoreKind.group, sender: ''),
        '👍',
      ),
      throwsArgumentError,
    );
  });

  test('parses current and legacy MeshCore One channel formats', () {
    for (final text in [
      '@[Alice]👍\nh9wdtr79',
      '👍@[Alice]\nh9wdtr79',
      '@[Alice]👍\nH9WDTR79',
    ]) {
      final parsed = MeshCoreReactionCodec.parse(text);
      expect(parsed?.emoji, '👍');
      expect(parsed?.targetSender, 'Alice');
      expect(parsed?.hash, 'h9wdtr79');
      expect(parsed?.format, MeshCoreReactionFormat.meshCoreOne);
    }

    expect(MeshCoreReactionCodec.parse('hello\nh9wdtr79'), isNull);
    expect(MeshCoreReactionCodec.parse('字\nh9wdtr79'), isNull);
    expect(MeshCoreReactionCodec.parse('👍\nh9wdtr7u'), isNull);
    expect(MeshCoreReactionCodec.parse('😀😂\nh9wdtr79'), isNull);
    expect(MeshCoreReactionCodec.parse('👍\nO1WDTI79')?.hash, '01wdt179');
  });

  test('parses meshcore-open reaction indexes and stable hashes', () {
    expect(MeshCoreReactionCodec.meshCoreOpenHash('Hello', 1), '771f');
    expect(
      MeshCoreReactionCodec.meshCoreOpenHash('Hello', 1, sender: 'Alice'),
      '43d9',
    );
    expect(MeshCoreReactionCodec.parse('r:771f:00')?.emoji, '👍');
    expect(MeshCoreReactionCodec.parse('r:771f:b7')?.emoji, '🚀');
    expect(MeshCoreReactionCodec.parse('r:771f:b8'), isNull);
    expect(MeshCoreReactionCodec.parse('r:771F:00'), isNull);
  });

  test('message reaction state round-trips and deduplicates senders', () {
    final message = _message();
    expect(message.addReaction('👍', 'peer-a'), isTrue);
    expect(message.addReaction('👍', 'peer-a'), isFalse);
    expect(message.addReaction('👍', 'peer-b'), isTrue);

    final restored = MeshCoreMessage.fromJson(message.toJson());
    expect(restored.reactions, [
      const MeshCoreReaction(emoji: '👍', sender: 'peer-a'),
      const MeshCoreReaction(emoji: '👍', sender: 'peer-b'),
    ]);
  });
}
