import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

class CustomizeTabsDialog extends StatefulWidget {
  const CustomizeTabsDialog({
    super.key,
    required this.tabs,
    required this.defaultOrder,
    required this.hidden,
    required this.available,
  });

  final Map<String, ({String label, Widget icon})> tabs;
  final List<String> defaultOrder;
  final Set<String> hidden;
  final Set<String> available;

  @override
  State<CustomizeTabsDialog> createState() => _CustomizeTabsDialogState();
}

class _CustomizeTabsDialogState extends State<CustomizeTabsDialog> {
  late List<String> _order = widget.tabs.keys.toList();
  late final Set<String> _hidden = {...widget.hidden};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canSave = widget.available.any((tab) => !_hidden.contains(tab));
    // The checkbox tile centers its 18 px glyph in a 40 px control.
    const checkboxInset = (40 - Checkbox.width) / 2;
    return AlertDialog(
      title: Text(l10n.tabCustomizeTitle),
      contentPadding: const EdgeInsetsDirectional.fromSTEB(
        24 - checkboxInset,
        16,
        24,
        24,
      ),
      content: SizedBox(
        width: 440 + checkboxInset,
        height: 460,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(start: checkboxInset),
              child: Text(
                canSave ? l10n.tabCustomizeHint : l10n.tabCustomizeKeepOne,
                style: canSave
                    ? null
                    : TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ReorderableListView.builder(
                buildDefaultDragHandles: false,
                itemCount: _order.length,
                onReorderItem: (from, to) => setState(() {
                  _order.insert(to, _order.removeAt(from));
                }),
                itemBuilder: (context, index) {
                  final id = _order[index];
                  final tab = widget.tabs[id]!;
                  return Row(
                    key: ValueKey(id),
                    children: [
                      Expanded(
                        child: CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Row(
                            children: [
                              ExcludeSemantics(child: tab.icon),
                              const SizedBox(width: 8),
                              Expanded(child: Text(tab.label)),
                            ],
                          ),
                          value: !_hidden.contains(id),
                          onChanged: (visible) => setState(() {
                            if (visible == true) {
                              _hidden.remove(id);
                            } else {
                              _hidden.add(id);
                            }
                          }),
                          controlAffinity: ListTileControlAffinity.leading,
                        ),
                      ),
                      ReorderableDragStartListener(
                        index: index,
                        child: const MouseRegion(
                          cursor: SystemMouseCursors.grab,
                          child: SizedBox(
                            width: 44,
                            height: 48,
                            child: Icon(Icons.drag_handle),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => setState(() {
            _order = widget.defaultOrder.toList();
            _hidden.clear();
          }),
          child: Text(l10n.tabRestoreDefaults),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: canSave
              ? () => Navigator.pop(context, (order: _order, hidden: _hidden))
              : null,
          child: Text(l10n.commonOk),
        ),
      ],
    );
  }
}
