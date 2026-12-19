import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

Future<String?> showMeshCoreEmojiPicker(
  BuildContext context, {
  required GlobalKey anchorKey,
}) {
  final overlay =
      Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;

  Offset buttonTopRight(RenderBox button) => button.localToGlobal(
    button.size.topRight(Offset.zero),
    ancestor: overlay,
  );
  var anchor = buttonTopRight(
    anchorKey.currentContext!.findRenderObject()! as RenderBox,
  );

  return showDialog<String>(
    context: context,
    useRootNavigator: false,
    useSafeArea: false,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => LayoutBuilder(
        builder: (context, bounds) {
          // The composer may still be moving when insets or window bounds change.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return;
            final button = anchorKey.currentContext?.findRenderObject();
            if (button is! RenderBox || !button.attached || !button.hasSize) {
              return;
            }
            final position = buttonTopRight(button);
            if (position != anchor) setState(() => anchor = position);
          });
          final padding = MediaQuery.paddingOf(context);
          final insets = MediaQuery.viewInsetsOf(context);
          const margin = 8.0;
          const gap = 4.0;

          final l10n = AppLocalizations.of(context);
          final categories = [
            (
              Icons.emoji_emotions_outlined,
              l10n.meshEmojiSmileys,
              '😀 😃 😄 😁 😆 😅 😂 🙂 🙃 😉 😊 😇 🥰 😍 🤩 😎 '
                  '🤔 🤫 🤭 🙄 😴 😬 😮 😢 😭 😡 🤯 🥳 👍 👎 👋 🙌 🙏 👏 🤝 💪',
            ),
            (
              Icons.park_outlined,
              l10n.meshEmojiNature,
              '🐶 🐱 🐭 🦊 🐻 🐼 🐸 🐦 🦉 🐢 🐝 🦋 🐟 🐬 🐙 '
                  '🌱 🌲 🌵 🍀 🍁 🌻 🌷 🌊 ⛰️ 🌍 🌙 ⭐ ☀️ 🌤️ 🌧️ ⛈️ ❄️ 🌈 🔥',
            ),
            (
              Icons.emoji_objects_outlined,
              l10n.meshEmojiObjects,
              '📻 📡 🔋 🔌 📶 🔦 🧭 🗺️ 🕒 ⏰ 🔔 🔑 🔧 ⚙️ 🧰 '
                  '💡 📱 💻 📷 🎵 🎧 🎁 🎉 🚗 🚲 ✈️ 🛰️ ⛺ ⚽ ☕ 🍕 🍎',
            ),
            (
              Icons.favorite_border,
              l10n.meshEmojiSymbols,
              '❤️ 🧡 💛 💚 💙 💜 💔 💯 ✅ ❌ ⚠️ 🛑 ❗ ❓ ℹ️ '
                  '➕ ➖ ♻️ 🚫 ⬆️ ⬇️ ⬅️ ➡️ 🔄 🔴 🟡 🟢 🔵',
            ),
          ];
          return Dialog(
            alignment: Alignment.bottomRight,
            insetAnimationDuration: Duration.zero,
            // Dialog adds viewInsets to insetPadding itself.
            insetPadding: EdgeInsets.fromLTRB(
              padding.left + margin,
              padding.top + margin,
              math.max(
                padding.right + margin,
                bounds.maxWidth - anchor.dx - insets.right,
              ),
              math.max(
                padding.bottom + margin,
                bounds.maxHeight - anchor.dy + gap - insets.bottom,
              ),
            ),
            child: SizedBox(
              width: 400,
              height: 330,
              child: DefaultTabController(
                length: categories.length,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 16,
                        end: 4,
                        top: 4,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(
                                l10n.meshInsertEmoji,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                          ),
                          const CloseButton(),
                        ],
                      ),
                    ),
                    TabBar(
                      tabs: [
                        for (final (icon, label, _) in categories)
                          Tab(
                            icon: Tooltip(message: label, child: Icon(icon)),
                          ),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          for (final (_, _, emoji) in categories)
                            _EmojiGrid(emojis: emoji.split(' ')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _EmojiGrid extends StatelessWidget {
  const _EmojiGrid({required this.emojis});

  final List<String> emojis;

  @override
  Widget build(BuildContext context) => GridView.builder(
    padding: const EdgeInsets.all(8),
    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 52,
      mainAxisExtent: 48,
    ),
    itemCount: emojis.length,
    itemBuilder: (context, index) {
      final emoji = emojis[index];
      return TextButton(
        style: TextButton.styleFrom(
          minimumSize: Size.zero,
          padding: EdgeInsets.zero,
          textStyle: const TextStyle(fontSize: 24),
        ),
        onPressed: () => Navigator.pop(context, emoji),
        child: Text(emoji),
      );
    },
  );
}
