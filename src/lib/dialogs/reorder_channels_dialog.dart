import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

class ReorderChannelsDialog extends StatefulWidget {
  const ReorderChannelsDialog({super.key, required this.channels});

  final List<({String title, String subtitle})> channels;

  @override
  State<ReorderChannelsDialog> createState() => _ReorderChannelsDialogState();
}

class _ReorderChannelsDialogState extends State<ReorderChannelsDialog> {
  late final _original = List.generate(widget.channels.length, (index) => index);
  late final _order = [..._original];

  void _move(int from, int to) => setState(() {
    _order.insert(to, _order.removeAt(from));
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final widgets = WidgetsLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(l10n.radioReorderTitle),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.radioReorderHint),
            const SizedBox(height: 12),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: ReorderableListView.builder(
                  shrinkWrap: true,
                  buildDefaultDragHandles: false,
                  itemCount: _order.length,
                  onReorderItem: _move,
                  itemBuilder: (context, index) {
                    final id = _order[index];
                    final channel = widget.channels[id];
                    return Card(
                      key: ValueKey(id),
                      color: colors.surfaceContainerHigh,
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 6),
                      child: ListTile(
                        contentPadding: const EdgeInsetsDirectional.fromSTEB(
                          12, 0, 4, 0,
                        ),
                        leading: CircleAvatar(
                          radius: 15,
                          backgroundColor: colors.secondaryContainer,
                          foregroundColor: colors.onSecondaryContainer,
                          child: Text('${index + 1}'),
                        ),
                        title: Text(
                          channel.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: channel.subtitle.isEmpty
                            ? null
                            : Text(
                                channel.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: widgets.reorderItemUp,
                              onPressed: index > 0
                                  ? () => _move(index, index - 1)
                                  : null,
                              icon: const Icon(Icons.keyboard_arrow_up),
                            ),
                            IconButton(
                              tooltip: widgets.reorderItemDown,
                              onPressed: index < _order.length - 1
                                  ? () => _move(index, index + 1)
                                  : null,
                              icon: const Icon(Icons.keyboard_arrow_down),
                            ),
                            ReorderableDragStartListener(
                              index: index,
                              enabled: _order.length > 1,
                              child: MouseRegion(
                                cursor: _order.length > 1
                                    ? SystemMouseCursors.grab
                                    : MouseCursor.defer,
                                child: const SizedBox(
                                  width: 36,
                                  height: 48,
                                  child: Icon(Icons.drag_handle),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: listEquals(_original, _order)
              ? null
              : () => Navigator.pop(context, _order),
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
