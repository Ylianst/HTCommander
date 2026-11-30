import 'package:flutter/material.dart';

class CompactTabBar extends StatelessWidget {
  const CompactTabBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    required this.moreLabel,
    required this.showNames,
    required this.onContextMenu,
    required this.keyboardVisible,
  });

  final List<NavigationDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final String moreLabel;
  final bool showNames;
  final void Function(int index, Offset position) onContextMenu;
  final bool keyboardVisible;

  @override
  Widget build(BuildContext context) {
    if (keyboardVisible) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final slots = (constraints.maxWidth / (showNames ? 72 : 56))
                .floor()
                .clamp(1, destinations.length);
            final hasOverflow = slots < destinations.length;
            final visibleCount = hasOverflow ? slots - 1 : slots;
            final overflowSelected = selectedIndex >= visibleCount;

            Widget content(Widget icon, String label, bool selected) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    icon,
                    if (showNames) ...[
                      const SizedBox(height: 4),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: selected
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }

            return DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < visibleCount; i++)
                    Expanded(
                      child: Semantics(
                        selected: selectedIndex == i,
                        button: true,
                        label: destinations[i].label,
                        child: Tooltip(
                          message: destinations[i].label,
                          excludeFromSemantics: true,
                          child: GestureDetector(
                            onSecondaryTapUp: (details) =>
                                onContextMenu(i, details.globalPosition),
                            onLongPressStart: (details) =>
                                onContextMenu(i, details.globalPosition),
                            child: InkWell(
                              onTap: () => onSelected(i),
                              child: Ink(
                                color: selectedIndex == i
                                    ? scheme.secondaryContainer
                                    : null,
                                child: ExcludeSemantics(
                                  child: content(
                                    selectedIndex == i
                                        ? destinations[i].selectedIcon ??
                                              destinations[i].icon
                                        : destinations[i].icon,
                                    destinations[i].label,
                                    selectedIndex == i,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (hasOverflow)
                    Expanded(
                      child: Semantics(
                        selected: overflowSelected,
                        child: PopupMenuButton<int>(
                          tooltip: moreLabel,
                          onSelected: onSelected,
                          itemBuilder: (context) => [
                            for (
                              var i = visibleCount;
                              i < destinations.length;
                              i++
                            )
                              PopupMenuItem<int>(
                                value: i,
                                child: Semantics(
                                  selected: selectedIndex == i,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onSecondaryTapUp: (details) =>
                                        onContextMenu(
                                          i,
                                          details.globalPosition,
                                        ),
                                    onLongPressStart: (details) =>
                                        onContextMenu(
                                          i,
                                          details.globalPosition,
                                        ),
                                    child: Row(
                                      children: [
                                        destinations[i].icon,
                                        const SizedBox(width: 12),
                                        Flexible(
                                          child: Text(
                                            destinations[i].label,
                                            overflow: TextOverflow.ellipsis,
                                            style: selectedIndex == i
                                                ? TextStyle(
                                                    color: scheme.primary,
                                                    fontWeight: FontWeight.bold,
                                                  )
                                                : null,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                          child: Ink(
                            color: overflowSelected
                                ? scheme.secondaryContainer
                                : null,
                            child: content(
                              Icon(
                                Icons.more_horiz,
                                size: 32,
                                color: overflowSelected ? scheme.primary : null,
                              ),
                              moreLabel,
                              overflowSelected,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
