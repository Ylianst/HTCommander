// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/comms_history_search.dart';
import '../services/data_broker_client.dart';
import '../utils/comms_export.dart';
import '../widgets/chat_widget.dart';

/// Searches the stored Comms archive (speech transcripts, chat, Morse, ...)
/// one bounded page at a time, and exports every matching record.
class CommsHistorySearchDialog extends StatefulWidget {
  const CommsHistorySearchDialog({
    super.key,
    required this.messageBuilder,
    this.onMessageDoubleTap,
    this.onMessageContextMenu,
  });

  final ChatMessage? Function(Map<String, dynamic> data, int id) messageBuilder;
  final ValueChanged<ChatMessage>? onMessageDoubleTap;
  final void Function(ChatMessage, Offset)? onMessageContextMenu;

  /// Upper bound on records written by one export.
  static const int maxExportRecords = 20000;

  @override
  State<CommsHistorySearchDialog> createState() =>
      _CommsHistorySearchDialogState();
}

class _CommsHistorySearchDialogState extends State<CommsHistorySearchDialog> {
  final DataBrokerClient _broker = DataBrokerClient();
  // A literal bound: on the web, `1 << 32` wraps to 0.
  final String _clientId =
      '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(0xFFFFFFFF)}';
  final Map<String, Completer<Map>> _pending = {};
  final TextEditingController _text = TextEditingController();
  Timer? _debounce;
  int _serial = 0;
  int _loadGeneration = 0;

  CommsHistoryType _type = CommsHistoryType.all;
  CommsHistoryDirection _direction = CommsHistoryDirection.all;
  DateTimeRange? _range;

  CommsHistorySearch? _search;
  List<ChatMessage> _messages = [];
  // Cursor used to load each page currently on the back stack; the last
  // element is the page on screen (null = newest).
  final List<List<int>?> _pageCursors = [];
  List<int>? _before;
  bool _hasMore = false;
  int? _total;
  bool _loading = false;
  bool _exporting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _broker.subscribe(
      deviceId: 1,
      name: 'StoredChatHistoryPage',
      callback: (_, _, data) {
        if (data is! Map) return;
        _pending.remove(data['requestId'])?.complete(data);
      },
    );
    _runSearch();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    _broker.dispose();
    super.dispose();
  }

  Future<Map> _request(CommsHistorySearch search, List<int>? before) {
    final requestId = '$_clientId-${_serial++}';
    final completer = Completer<Map>();
    _pending[requestId] = completer;
    _broker.dispatch(
      deviceId: 1,
      name: 'RequestStoredChatHistory',
      store: false,
      data: {
        'requestId': requestId,
        'source': 'comms',
        'before': before,
        'search': search.toJson(),
      },
    );
    return completer.future
        .timeout(
          const Duration(seconds: 15),
          onTimeout: () =>
              throw TimeoutException('Stored history request timed out'),
        )
        .then((response) {
          if (response['error'] != null) {
            throw StateError(response['error'].toString());
          }
          return response;
        })
        .whenComplete(() => _pending.remove(requestId));
  }

  void _runSearch() {
    _debounce?.cancel();
    final CommsHistorySearch search;
    try {
      search = CommsHistorySearch(
        text: _text.text,
        type: _type,
        direction: _direction,
        from: _range?.start,
        to: _range == null
            ? null
            : DateUtils.addDaysToDate(DateUtils.dateOnly(_range!.end), 1),
      );
    } on ArgumentError catch (error) {
      setState(() => _error = '${error.message}');
      return;
    }
    _search = search;
    _total = null;
    _loadPage(null, const []);
  }

  /// Loads the page at [before]; on success the back stack becomes [stack]
  /// plus [before], so a failed request leaves navigation unchanged.
  Future<void> _loadPage(List<int>? before, List<List<int>?> stack) async {
    final search = _search;
    if (search == null) return;
    final generation = ++_loadGeneration;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _request(search, before);
      if (!mounted || generation != _loadGeneration) return;
      final messages = _toMessages(data);
      setState(() {
        _messages = messages;
        _pageCursors
          ..clear()
          ..addAll(stack)
          ..add(before);
        _before = (data['before'] as List?)?.cast<int>();
        _hasMore = data['hasMore'] == true;
        if (data['total'] is int) _total = data['total'] as int;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      _broker.logError('Comms history search: $error');
      setState(() {
        _loading = false;
        _error = '$error';
      });
    }
  }

  List<ChatMessage> _toMessages(Map data) {
    final messages = <ChatMessage>[];
    for (final entry in data['entries'] as List) {
      final row = entry as Map;
      final message = widget.messageBuilder(
        Map<String, dynamic>.from(row['data'] as Map),
        row['id'] as int,
      );
      if (message != null) messages.add(message);
    }
    return messages;
  }

  void _olderPage() {
    if (_before != null) _loadPage(_before, List.of(_pageCursors));
  }

  void _newerPage() {
    if (_pageCursors.length < 2) return;
    final n = _pageCursors.length;
    _loadPage(_pageCursors[n - 2], _pageCursors.sublist(0, n - 2));
  }

  void _newestPage() => _loadPage(null, const []);

  Future<void> _export(CommsExportFormat format) async {
    final search = _search;
    if (search == null || _exporting) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _exporting = true);
    final pages = <List<ChatMessage>>[];
    var count = 0;
    var truncated = false;
    try {
      List<int>? before;
      while (true) {
        final data = await _request(search, before);
        final messages = _toMessages(data);
        pages.add(messages);
        count += messages.length;
        if (data['hasMore'] != true) break;
        if (count >= CommsHistorySearchDialog.maxExportRecords) {
          truncated = true;
          break;
        }
        before = (data['before'] as List).cast<int>();
      }
    } catch (error) {
      _broker.logError('Comms history export: $error');
      if (mounted) setState(() => _exporting = false);
      messenger.showSnackBar(
        SnackBar(content: Text('${l10n.commonError}: $error')),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _exporting = false);
    final messages = [for (final page in pages.reversed) ...page];
    if (messages.length > CommsHistorySearchDialog.maxExportRecords) {
      messages.removeRange(
        0,
        messages.length - CommsHistorySearchDialog.maxExportRecords,
      );
      truncated = true;
    }
    await saveMessagesToFile(context, messages, format, 'comms-search');
    if (truncated) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l10n.commsSearchExportLimited(
              CommsHistorySearchDialog.maxExportRecords,
            ),
          ),
        ),
      );
    }
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateUtils.dateOnly(now),
      initialDateRange: _range,
    );
    if (picked == null || !mounted) return;
    setState(() => _range = picked);
    _runSearch();
  }

  String _typeLabel(AppLocalizations l10n, CommsHistoryType type) =>
      switch (type) {
        CommsHistoryType.all => l10n.commsSearchTypeAll,
        CommsHistoryType.speech => l10n.commsSearchTypeSpeech,
        CommsHistoryType.messages => l10n.commsSearchTypeMessages,
        CommsHistoryType.morse => l10n.commsSearchTypeMorse,
        CommsHistoryType.recordings => l10n.commsSearchTypeRecordings,
        CommsHistoryType.pictures => l10n.commsSearchTypePictures,
        CommsHistoryType.other => l10n.commsSearchTypeOther,
      };

  String _directionLabel(
    AppLocalizations l10n,
    CommsHistoryDirection direction,
  ) => switch (direction) {
    CommsHistoryDirection.all => l10n.commsSearchDirectionAll,
    CommsHistoryDirection.received => l10n.commsSearchDirectionReceived,
    CommsHistoryDirection.sent => l10n.commsSearchDirectionSent,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final range = _range;
    final busy = _loading || _exporting;
    final status = _total != null
        ? l10n.commsSearchMatches(_total!)
        : l10n.commsSearchPageResults(_messages.length);
    return Dialog(
      child: SizedBox(
        width: 900,
        height: 650,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.commsSearchTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const CloseButton(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 12,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 320,
                    child: TextField(
                      controller: _text,
                      autofocus: true,
                      maxLength: CommsHistorySearch.maxTextLength,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: l10n.commsSearchHint,
                        counterText: '',
                        isDense: true,
                      ),
                      onChanged: (_) {
                        _debounce?.cancel();
                        _debounce = Timer(
                          const Duration(milliseconds: 400),
                          _runSearch,
                        );
                      },
                      onSubmitted: (_) => _runSearch(),
                    ),
                  ),
                  DropdownButton<CommsHistoryType>(
                    value: _type,
                    items: [
                      for (final type in CommsHistoryType.values)
                        DropdownMenuItem(
                          value: type,
                          child: Text(_typeLabel(l10n, type)),
                        ),
                    ],
                    onChanged: (type) {
                      if (type == null) return;
                      setState(() => _type = type);
                      _runSearch();
                    },
                  ),
                  DropdownButton<CommsHistoryDirection>(
                    value: _direction,
                    items: [
                      for (final direction in CommsHistoryDirection.values)
                        DropdownMenuItem(
                          value: direction,
                          child: Text(_directionLabel(l10n, direction)),
                        ),
                    ],
                    onChanged: (direction) {
                      if (direction == null) return;
                      setState(() => _direction = direction);
                      _runSearch();
                    },
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.date_range),
                        label: Text(
                          range == null
                              ? l10n.commsSearchAnyDate
                              : '${material.formatShortDate(range.start)} – '
                                    '${material.formatShortDate(range.end)}',
                        ),
                        onPressed: _pickDates,
                      ),
                      if (range != null)
                        IconButton(
                          tooltip: l10n.commsSearchClearDates,
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setState(() => _range = null);
                            _runSearch();
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
              child: Row(
                children: [
                  Expanded(child: Text(_loading ? '' : status)),
                  IconButton(
                    tooltip: material.firstPageTooltip,
                    icon: const Icon(Icons.first_page),
                    onPressed: busy || _pageCursors.length < 2
                        ? null
                        : _newestPage,
                  ),
                  IconButton(
                    tooltip: material.previousPageTooltip,
                    icon: const Icon(Icons.chevron_left),
                    onPressed: busy || _pageCursors.length < 2
                        ? null
                        : _newerPage,
                  ),
                  IconButton(
                    tooltip: material.nextPageTooltip,
                    icon: const Icon(Icons.chevron_right),
                    onPressed: busy || !_hasMore ? null : _olderPage,
                  ),
                  PopupMenuButton<CommsExportFormat>(
                    tooltip: l10n.commsSearchSaveResults,
                    enabled: !busy && _messages.isNotEmpty,
                    icon: _exporting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_alt),
                    onSelected: _export,
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: CommsExportFormat.csv,
                        child: Text(l10n.commsExportCsv),
                      ),
                      PopupMenuItem(
                        value: CommsExportFormat.txt,
                        child: Text(l10n.commsExportTxt),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (busy) const LinearProgressIndicator(),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: SelectableText('${l10n.commonError}: $_error'),
              ),
            Expanded(
              child: !_loading && _error == null && _messages.isEmpty
                  ? Center(child: Text(l10n.commsSearchNoResults))
                  : ChatWidget(
                      key: ValueKey(_loadGeneration),
                      messages: _messages,
                      onMessageDoubleTap: widget.onMessageDoubleTap,
                      onMessageContextMenu: widget.onMessageContextMenu,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
