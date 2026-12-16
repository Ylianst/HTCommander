/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0

The BBS text menu, shared by radio clients (AX.25, XARA...) and the HTTP BBS.

Besides the software information, it offers a message board, the stations
that recently connected, the APRS messages this station received (all, or only
the ones addressed to the caller), a file area (see bbs_files.dart) and, when an
offline callsign database is installed, callsign lookups. Clients that keep a
session state map also get a few text games (see bbs_games.dart).
*/

import 'dart:async';
import 'dart:math' as math;

import '../aprs/aprs_packet.dart';
import '../aprs/message_data.dart';
import '../aprs/packet_data_type.dart';
import '../aprsis/aprsis_manager.dart';
import '../callsign/callsign_record.dart';
import '../services/callsign_lookup_service.dart';
import '../services/data_broker.dart';
import 'aprs_handler.dart';
import 'bbs_files.dart';
import 'bbs_games.dart';
import 'bbs_settings.dart';
import 'bbs_store.dart';
import 'bbs_text.dart';

/// Reply to a single BBS menu command.
class BbsMenuReply {
  /// Text to send back (lines terminated by `\r`).
  final String text;

  /// The client asked to end the session.
  final bool disconnect;

  /// A file the transport should send to the client after [text]. For YAPP
  /// the prompt is left to the transport, to send once the transfer ends.
  final BbsFile? download;

  const BbsMenuReply(this.text, {this.disconnect = false, this.download});
}

/// How a client can exchange files with the BBS.
enum BbsFileTransfer {
  /// No file transfer (e.g. XARA links): files can only be listed.
  none,

  /// YAPP over an AX.25 connected session.
  yapp,

  /// HTTP downloads and uploads from the web BBS page.
  web,
}

/// An APRS message received by this station, as listed by the BBS.
class BbsAprsMessage {
  const BbsAprsMessage({
    required this.time,
    required this.source,
    required this.addressee,
    required this.text,
  });

  final DateTime time;
  final String source;
  final String addressee;
  final String text;
}

/// Looks up a callsign (no SSID) in the offline callsign database.
typedef BbsCallsignLookup = Future<CallsignRecord?> Function(String callsign);

class _BbsDraft {
  final List<String> lines = [];
  int length = 0;
}

/// The BBS menu. Each command is a line starting with a command word, optionally
/// followed by an argument (e.g. `B 20`, `P Hello all`, `C W1AW`).
class BbsMenu {
  BbsMenu({
    BbsStore? store,
    BbsFileStore? files,
    List<AprsPacket> Function()? aprsPackets,
    bool Function()? callsignLookupAvailable,
    BbsCallsignLookup? callsignLookup,
    String Function()? stationCallsign,
    DateTime Function()? clock,
    math.Random? random,
  }) : _games = BbsGames(random ?? math.Random()),
       _storeOverride = store,
       _filesOverride = files,
       _aprsPackets = aprsPackets ?? _defaultAprsPackets,
       _lookupAvailable =
           callsignLookupAvailable ??
           (() => CallsignLookupService.instance.isAvailable),
       _lookup = callsignLookup ?? _defaultLookup,
       _stationCallsign = stationCallsign ?? _defaultStationCallsign,
       _clock = clock ?? DateTime.now;

  static const String banner = 'Handy-Talky Commander BBS\r[M] for menu\r';

  /// Sent to stations the access list keeps out, before disconnecting.
  static const String accessDenied =
      'Handy-Talky Commander BBS\rAccess denied, goodbye.\r';

  /// Prompt sent after every reply.
  static const String prompt = '>\r';

  /// Number of entries listed when no count is given.
  static const int defaultCount = 10;

  /// Most entries listed at once, to keep replies short on slow radio links.
  static const int maxCount = 50;

  final BbsStore? _storeOverride;
  final BbsFileStore? _filesOverride;
  final List<AprsPacket> Function() _aprsPackets;
  final bool Function() _lookupAvailable;
  final BbsCallsignLookup _lookup;
  final String Function() _stationCallsign;
  final DateTime Function() _clock;
  final BbsGames _games;

  BbsStore get store => _storeOverride ?? BbsStore.instance;

  BbsFileStore get files => _filesOverride ?? BbsFileStore.instance;

  String languageFor(String callsign) {
    final saved = store.language(callsign);
    return BbsText.languageNames.containsKey(saved)
        ? saved!
        : BbsText.hostLanguage();
  }

  String bannerFor(String callsign) =>
      'Handy-Talky Commander BBS\r${BbsText.menuHint.line(languageFor(callsign))}';

  String accessDeniedFor(String callsign) =>
      'Handy-Talky Commander BBS\r${BbsText.accessDenied.line(languageFor(callsign))}';

  BbsMenuReply commandFailed(String callsign) => _withPrompt(
    BbsMenuReply(BbsText.commandFailed.line(languageFor(callsign))),
  );

  static bool isComposing(Map<String, Object?> session) =>
      session['bbsDraft'] is _BbsDraft;

  bool get _hasCallsignLookup {
    if (!BbsSettings.load().callsignLookupEnabled) return false;
    try {
      return _lookupAvailable();
    } catch (_) {
      return false;
    }
  }

  static List<AprsPacket> _defaultAprsPackets() => [
    ...?DataBroker.getDataHandler<AprsHandler>('AprsHandler')?.getAprsFrames(),
    ...?DataBroker.getDataHandler<AprsIsManager>(
      'AprsIsManager',
    )?.historyPackets,
  ];

  static Future<CallsignRecord?> _defaultLookup(String callsign) async =>
      (await CallsignLookupService.instance.lookup(callsign))?.record;

  static String _defaultStationCallsign() =>
      DataBroker.getValue<String>(0, 'CallSign', '') ?? '';

  // ---- session start --------------------------------------------------------

  /// Records that [callsign] connected over [protocol] and returns a short
  /// greeting to send after the [banner], summarizing what is new since the
  /// station's last visit.
  String welcome(String callsign, String protocol) {
    final call = callsign.trim().toUpperCase();
    if (call.isEmpty) return '';
    final language = languageFor(call);
    final previous = store.recordVisit(call, protocol, time: _clock());
    final settings = BbsSettings.load();
    final news = _hasAnnouncement(settings)
        ? BbsText.announcementHint.line(language)
        : '';
    final sb = StringBuffer();
    if (previous == null) {
      sb.write(BbsText.welcome.line(language, [call]));
      final count = store.messages.length;
      if (count > 0) {
        sb.write(
          BbsText.boardWelcome.line(language, [
            _plural(count, 'message'),
            count,
          ]),
        );
      }
      sb.write(news);
      return sb.toString();
    }

    sb.write(
      BbsText.welcomeBack.line(language, [call, _date(previous.lastSeen)]),
    );
    final base = _baseCall(call);
    final newPosts = store.messages
        .where(
          (m) =>
              m.time.isAfter(previous.lastSeen) &&
              _baseCall(m.callsign) != base,
        )
        .length;
    if (newPosts > 0) {
      sb.write(
        BbsText.newPosts.line(language, [
          _plural(newPosts, 'new board message'),
          newPosts,
        ]),
      );
    }
    final newAprs = !settings.aprsMessagesEnabled
        ? 0
        : aprsMessages()
              .where(
                (m) =>
                    m.time.isAfter(previous.lastSeen) &&
                    _baseCall(m.addressee) == base,
              )
              .length;
    if (newAprs > 0) {
      sb.write(
        BbsText.newAprs.line(language, [
          _plural(newAprs, 'new APRS message'),
          newAprs,
        ]),
      );
    }
    sb.write(news);
    return sb.toString();
  }

  // ---- commands -------------------------------------------------------------

  /// Handles a [line] typed by [callsign]. Returns the reply right away, or a
  /// future for commands that need to wait (callsign lookup or saving a
  /// language preference). Replies other
  /// than a disconnect end with the [prompt], except YAPP downloads (the
  /// transport sends the prompt when the transfer ends). [transfer] says how
  /// this client can exchange files. [session] is the client's session state,
  /// needed to compose messages and play games. Drafts receive lines before
  /// command parsing, so command words can be included in a message.
  FutureOr<BbsMenuReply> handleLine(
    String callsign,
    String line, {
    BbsFileTransfer transfer = BbsFileTransfer.none,
    Map<String, Object?>? session,
  }) {
    final caller = callsign.trim().toUpperCase();
    final language = languageFor(caller);
    if (session != null && isComposing(session)) {
      return _withPrompt(
        BbsMenuReply(_compose(caller, line, session, language)),
      );
    }
    if (session != null && BbsGames.isPlaying(session)) {
      return _withPrompt(BbsMenuReply(_games.play(session, line)));
    }
    final trimmed = line.trim();
    final space = trimmed.indexOf(RegExp(r'\s'));
    final key = (space > 0 ? trimmed.substring(0, space) : trimmed)
        .toUpperCase();
    final arg = space > 0 ? trimmed.substring(space + 1).trim() : '';

    switch (key) {
      case 'D' || 'DISC' || 'DISCONNECT' || 'BYE' || 'QUIT':
        return const BbsMenuReply('', disconnect: true);
      case 'LANG' || 'LANGUAGE':
        return _languageCommand(caller, arg, language);
      case 'C' || 'CALL' || 'LOOKUP':
        if (_hasCallsignLookup) {
          return _callsignLookup(caller, arg, language).then(_withPrompt);
        }
        return _withPrompt(BbsMenuReply(BbsText.lookupOff.line(language)));
      case 'DL' || 'GET' || 'DOWNLOAD':
        final reply = _download(arg, transfer, language);
        return reply.download != null && transfer == BbsFileTransfer.yapp
            ? reply
            : _withPrompt(reply);
    }

    final settings = BbsSettings.load();
    final aprsOff = BbsText.aprsOff.line(language);
    final String text = switch (key) {
      'M' || 'MENU' || 'H' || 'HELP' || '?' => _menuText(
        caller,
        transfer,
        settings,
        language,
        games: session != null,
      ),
      'S' || 'SOFTWARE' => BbsText.software.line(language, [
        'https://github.com/Ylianst/HTCommander',
      ]),
      'N' || 'NEWS' => _announcement(settings, language),
      'B' || 'BOARD' => _board(arg, language),
      'R' || 'READ' => _read(arg, language),
      'P' || 'POST' =>
        arg.isEmpty && session != null
            ? _startDraft(session, language)
            : _post(caller, arg, language),
      'K' || 'KILL' || 'DEL' || 'DELETE' => _delete(caller, arg, language),
      'A' || 'APRS' =>
        settings.aprsMessagesEnabled
            ? _aprs(caller, arg, language, toCaller: false)
            : aprsOff,
      'AM' =>
        settings.aprsMessagesEnabled
            ? _aprs(caller, arg, language, toCaller: true)
            : aprsOff,
      'AP' =>
        settings.aprsLookupEnabled ? _aprsStation(arg, language) : aprsOff,
      'AH' => settings.aprsHeardEnabled ? _aprsHeard(arg, language) : aprsOff,
      'L' || 'LAST' => _lastVisitors(arg, language),
      'F' || 'FILES' || 'DIR' || 'LS' => _listFiles(arg, transfer, language),
      'UL' || 'PUT' || 'UPLOAD' => _upload(transfer, language),
      'FK' || 'FKILL' || 'FDEL' => _deleteFile(caller, arg, language),
      'G' || 'GAME' || 'GAMES' =>
        session == null
            ? BbsText.noGames.line(language)
            : _games.command(session, arg),
      _ => BbsText.unknownCommand.line(language),
    };
    return _withPrompt(BbsMenuReply(text));
  }

  FutureOr<BbsMenuReply> _languageCommand(String caller, String arg, String current) {
    final tag = arg.toLowerCase();
    final name = BbsText.languageNames[tag];
    if (name != null && caller.isNotEmpty) {
      final pending = store.setLanguage(caller, tag);
      final reply = _withPrompt(BbsMenuReply(BbsText.languageChanged.line(tag, [name])));
      return pending == null ? reply : pending.then((_) => reply);
    }
    return _withPrompt(BbsMenuReply(
        '${arg.isEmpty ? '' : BbsText.languageInvalid.line(current, [arg])}'
        '${BbsText.languageUsage.line(current)}'
        '${BbsText.languageNames.entries.map((e) => '${e.key} ${e.value}').join(' / ')}\r',
    ));
  }

  static BbsMenuReply _withPrompt(BbsMenuReply reply) => reply.disconnect
      ? reply
      : BbsMenuReply('${reply.text}$prompt', download: reply.download);

  /// The main menu. Listing commands show how many entries they have, e.g.
  /// `List board messages (3)`.
  String _menuText(
    String caller,
    BbsFileTransfer transfer,
    BbsSettings settings,
    String language, {
    required bool games,
  }) {
    final sb = StringBuffer();
    final welcome = settings.welcomeMessage.trim();
    if (welcome == BbsSettings.defaultWelcomeMessage) {
      sb.write(BbsText.defaultWelcome.line(language));
    } else if (welcome.isNotEmpty) {
      sb.write('${_toBbsText(welcome)}\r');
    }
    sb
      ..write('---\r')
      ..write(BbsText.mainMenu.line(language));
    if (_hasAnnouncement(settings)) {
      sb.write(BbsText.newsMenu.line(language));
    }
    sb
      ..write(BbsText.boardMenu.line(language, [store.messages.length]))
      ..write(BbsText.readMenu.line(language))
      ..write(BbsText.postMenu.line(language));
    if (games) sb.write(BbsText.composeMenu.line(language));
    sb.write(BbsText.deleteMenu.line(language));
    if (settings.aprsMessagesEnabled) {
      final aprs = aprsMessages();
      final base = _baseCall(caller);
      final aprsForCaller = aprs
          .where((m) => _baseCall(m.addressee) == base)
          .length;
      sb
        ..write(BbsText.aprsMenu.line(language, [aprs.length]))
        ..write(BbsText.aprsMineMenu.line(language, [aprsForCaller]));
    }
    if (settings.aprsLookupEnabled) {
      sb.write(BbsText.aprsStationMenu.line(language));
    }
    if (settings.aprsHeardEnabled) {
      sb.write(BbsText.aprsHeardMenu.line(language));
    }
    sb.write(BbsText.visitorsMenu.line(language, [store.visitCount]));
    if (files.isAvailable) {
      sb.write(BbsText.filesMenu.line(language, [files.list().length]));
      if (transfer != BbsFileTransfer.none) {
        sb.write(BbsText.downloadMenu.line(language));
        if (files.uploadsEnabled) {
          sb.write(BbsText.uploadMenu.line(language));
        }
      }
      sb.write(BbsText.deleteFileMenu.line(language));
    }
    if (_hasCallsignLookup) {
      sb.write(BbsText.lookupMenu.line(language));
    }
    if (games && BbsGames.anyEnabled) {
      sb.write(BbsText.gamesMenu.line(language));
    }
    sb
      ..write(BbsText.languageMenu.line(language))
      ..write(BbsText.softwareMenu.line(language))
      ..write(BbsText.disconnectMenu.line(language))
      ..write('---\r');
    return sb.toString();
  }

  /// Multi-line sysop text with `\r` line endings and no control characters.
  static String _toBbsText(String text) => text
      .replaceAll('\r\n', '\r')
      .replaceAll('\n', '\r')
      .replaceAll(RegExp(r'[\x00-\x0C\x0E-\x1F\x7F]'), ' ');

  static bool _hasAnnouncement(BbsSettings settings) =>
      settings.announcementEnabled &&
      settings.announcementText.trim().isNotEmpty;

  static String _announcement(BbsSettings settings, String language) =>
      _hasAnnouncement(settings)
      ? '${_toBbsText(settings.announcementText.trim())}\r'
      : BbsText.noAnnouncement.line(language);

  /// Parses an optional entry count; null when [arg] is not a valid count.
  static int? _count(String arg) {
    if (arg.isEmpty) return defaultCount;
    final n = int.tryParse(arg);
    if (n == null || n < 1) return null;
    return math.min(n, maxCount);
  }

  /// Parses a message number, accepting an optional leading `#`.
  static int? _number(String arg) {
    final s = arg.startsWith('#') ? arg.substring(1) : arg;
    final n = int.tryParse(s.trim());
    return n == null || n < 1 ? null : n;
  }

  // ---- message board --------------------------------------------------------

  String _board(String arg, String language) {
    final count = _count(arg);
    if (count == null) {
      return BbsText.usageCount.line(language, ['B', maxCount]);
    }
    final all = store.messages;
    if (all.isEmpty) {
      return BbsText.boardEmpty.line(language);
    }
    final shown = all.sublist(math.max(0, all.length - count));
    final sb = StringBuffer(
      shown.length == all.length
          ? BbsText.boardAll.line(language, [
              _plural(all.length, 'message'),
              all.length,
            ])
          : BbsText.boardRecent.line(language, [shown.length, all.length]),
    );
    for (final m in shown) {
      sb.write(_messageText(m, language, preview: true));
    }
    return sb.toString();
  }

  static String _messageText(
    BbsBoardMessage m,
    String language, {
    bool preview = false,
  }) {
    final lines = _toBbsText(m.text).split('\r');
    final first = lines.first;
    final excerpt = first.length > BbsStore.maxMessageLength
        ? first.substring(0, BbsStore.maxMessageLength)
        : first;
    final body =
        preview &&
            (lines.length > 1 || first.length > BbsStore.maxMessageLength)
        ? '$excerpt ... (${BbsText.readMore.text(language, [m.id])})'
        : lines.join('\r  ');
    return '#${m.id} ${m.callsign} ${_date(m.time)}\r  $body\r';
  }

  static String _startDraft(Map<String, Object?> session, String language) {
    session['bbsDraft'] = _BbsDraft();
    return BbsText.composeStart.line(language, [
      BbsStore.maxComposedMessageLength,
    ]);
  }

  String _compose(
    String caller,
    String line,
    Map<String, Object?> session,
    String language,
  ) {
    final draft = session['bbsDraft'] as _BbsDraft;
    final command = line.trim().toUpperCase();
    if (command == '/ABORT') {
      session.remove('bbsDraft');
      return BbsText.postCancelled.line(language);
    }
    if (command == '/EX') {
      final text = draft.lines.join('\n');
      if (text.trim().isEmpty) {
        return BbsText.postEmpty.line(language);
      }
      final m = store.post(caller, text, time: _clock());
      session.remove('bbsDraft');
      return BbsText.posted.line(language, [m.id]);
    }
    var text = line.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), ' ');
    if (command == '//EX' || command == '//ABORT') {
      final slash = text.indexOf('/');
      text = text.replaceRange(slash, slash + 1, '');
    }
    final length = draft.length + text.length + (draft.lines.isEmpty ? 0 : 1);
    if (length > BbsStore.maxComposedMessageLength) {
      return BbsText.draftTooLong.line(language, [
        BbsStore.maxComposedMessageLength,
      ]);
    }
    draft.lines.add(text);
    draft.length = length;
    return '';
  }

  String _read(String arg, String language) {
    final id = _number(arg);
    if (id == null) return BbsText.usage.line(language, ['R <#>']);
    final m = store.message(id);
    if (m == null) return BbsText.messageMissing.line(language, [id]);
    return _messageText(m, language);
  }

  String _post(String caller, String arg, String language) {
    // Control characters could garble other users' terminals.
    final text = arg
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    const max = BbsStore.maxMessageLength;
    if (text.isEmpty) return BbsText.postUsage.line(language, [max]);
    if (text.length > max) {
      return BbsText.postTooLong.line(language, [text.length, max]);
    }
    final m = store.post(caller, text, time: _clock());
    return BbsText.posted.line(language, [m.id]);
  }

  String _delete(String caller, String arg, String language) {
    final id = _number(arg);
    if (id == null) return BbsText.usage.line(language, ['K <#>']);
    final m = store.message(id);
    if (m == null) return BbsText.messageMissing.line(language, [id]);
    final base = _baseCall(caller);
    final sysop = _baseCall(_stationCallsign());
    if (_baseCall(m.callsign) != base && (sysop.isEmpty || base != sysop)) {
      return BbsText.messageOwner.line(language, [id, m.callsign]);
    }
    store.delete(id);
    return BbsText.messageDeleted.line(language, [id]);
  }

  // ---- visitors -------------------------------------------------------------

  String _lastVisitors(String arg, String language) {
    final count = _count(arg);
    if (count == null) {
      return BbsText.usageCount.line(language, ['L', maxCount]);
    }
    final visits = store.recentVisits(count);
    if (visits.isEmpty) return BbsText.nobodyVisited.line(language);
    final now = _clock();
    final sb = StringBuffer(
      BbsText.recentVisitors.line(language, [
        visits.length == 1
            ? 'Last station to connect:'
            : 'Last ${visits.length} stations to connect:',
        visits.length,
      ]),
    );
    for (final v in visits) {
      sb.write(
        '${v.callsign.padRight(10)} ${_date(v.lastSeen)} '
        '${_ago(now, v.lastSeen, language).padRight(8)} ${v.protocol.padRight(6)} '
        '${BbsText.visits.line(language, [_plural(v.count, 'visit'), v.count])}',
      );
    }
    return sb.toString();
  }

  // ---- APRS -----------------------------------------------------------------

  /// APRS messages received by this station (over the air or from APRS-IS),
  /// oldest first. Acks, rejects, bulletins and our own messages are excluded,
  /// as are repeats of the same message.
  List<BbsAprsMessage> aprsMessages() {
    List<AprsPacket> packets;
    try {
      packets = _aprsPackets();
    } catch (_) {
      return const [];
    }
    final seen = <String>{};
    final out = <BbsAprsMessage>[];
    for (final p in packets) {
      final ax25 = p.packet;
      if (ax25 == null || !ax25.incoming) continue;
      if (p.dataType != PacketDataType.message) continue;
      final data = p.messageData;
      if (data.msgType != MessageType.mtGeneral) continue;
      final text = data.msgText.trim();
      if (text.isEmpty) continue;
      final source = _displayCall(p.sourceCallsignWithId);
      final addressee = _displayCall(data.addressee);
      // Bulletins, announcements and weather alerts are not user messages.
      if (RegExp(r'^(BLN|NWS)').hasMatch(addressee)) continue;
      // Senders repeat a message until acknowledged, and it may also be heard
      // both over the air and from APRS-IS.
      if (!seen.add('$source|$addressee|${data.seqId}|$text')) continue;
      out.add(
        BbsAprsMessage(
          time: ax25.time,
          source: source,
          addressee: addressee,
          text: text.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), ' '),
        ),
      );
    }
    out.sort((a, b) => a.time.compareTo(b.time));
    return out;
  }

  String _aprs(
    String caller,
    String arg,
    String language, {
    required bool toCaller,
  }) {
    final count = _count(arg);
    if (count == null) {
      return BbsText.usageCount.line(language, [
        toCaller ? 'AM' : 'A',
        maxCount,
      ]);
    }
    final base = _baseCall(caller);
    var messages = aprsMessages();
    if (toCaller) {
      messages = messages.where((m) => _baseCall(m.addressee) == base).toList();
    }
    if (messages.isEmpty) {
      return toCaller
          ? BbsText.aprsMineEmpty.line(language, [base])
          : BbsText.aprsEmpty.line(language);
    }
    final shown = messages.sublist(math.max(0, messages.length - count));
    final sb = StringBuffer(
      shown.length == messages.length
          ? (toCaller ? BbsText.aprsMine : BbsText.aprsAll).line(language, [
              _plural(shown.length, 'APRS message'),
              shown.length,
              base,
            ])
          : (toCaller ? BbsText.aprsMineRecent : BbsText.aprsRecent).line(
              language,
              [shown.length, messages.length, base],
            ),
    );
    for (final m in shown) {
      sb.write('${_date(m.time)} ${m.source} > ${m.addressee}: ${m.text}\r');
    }
    return sb.toString();
  }

  /// Incoming APRS packets with a source station.
  List<AprsPacket> _heardPackets() {
    try {
      return _aprsPackets()
          .where(
            (p) =>
                p.packet?.incoming == true && p.sourceCallsignWithId.isNotEmpty,
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// The last position, comment and weather heard from a station.
  String _aprsStation(String arg, String language) {
    final call = _displayCall(arg.split(RegExp(r'\s')).first);
    if (!RegExp(r'^[A-Z0-9/\-]{3,12}$').hasMatch(call)) {
      return BbsText.usage.line(language, [
        'AP <${BbsText.callsign.text(language)}>',
      ]);
    }
    final matches = _heardPackets().where((p) {
      final source = _displayCall(p.sourceCallsignWithId);
      return source == call ||
          (!call.contains('-') && _baseCall(source) == call);
    }).toList()..sort((a, b) => a.packet!.time.compareTo(b.packet!.time));
    if (matches.isEmpty) {
      return BbsText.aprsStationMissing.line(language, [call]);
    }

    final now = _clock();
    final last = matches.last;
    final station = _displayCall(last.sourceCallsignWithId);
    final fromStation = matches
        .where((p) => _displayCall(p.sourceCallsignWithId) == station)
        .toList();
    final sb = StringBuffer(
      BbsText.aprsLastHeard.line(language, [
        station,
        _date(last.packet!.time),
        _ago(now, last.packet!.time, language),
      ]),
    );
    final positioned = fromStation
        .where((p) => p.position.isValid())
        .lastOrNull;
    if (positioned != null) {
      final c = positioned.position.coordinateSet;
      final grid = positioned.position.gridsquare;
      sb.write(
        BbsText.position.line(language, [
          '${c.latitude.value.toStringAsFixed(4)}, '
              '${c.longitude.value.toStringAsFixed(4)}'
              '${grid.isEmpty ? '' : ' ($grid)'}, '
              '${_ago(now, positioned.packet!.time, language)}',
        ]),
      );
      final comment = positioned.comment
          .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), ' ')
          .trim();
      if (comment.isNotEmpty) {
        sb.write(BbsText.comment.line(language, [comment]));
      }
    }
    final weather = fromStation
        .where((p) => p.weather?.hasData == true)
        .lastOrNull;
    if (weather != null) {
      sb.write(
        BbsText.weather.line(language, [
          '${weather.weather!.toReadableString()}, '
              '${_ago(now, weather.packet!.time, language)}',
        ]),
      );
    }
    return sb.toString();
  }

  /// The stations heard most recently, newest first.
  String _aprsHeard(String arg, String language) {
    final count = _count(arg);
    if (count == null) {
      return BbsText.usageCount.line(language, ['AH', maxCount]);
    }
    final latest = <String, AprsPacket>{};
    for (final p in _heardPackets()) {
      final call = _displayCall(p.sourceCallsignWithId);
      final prev = latest[call];
      if (prev == null || !p.packet!.time.isBefore(prev.packet!.time)) {
        latest[call] = p;
      }
    }
    if (latest.isEmpty) return BbsText.aprsNoneHeard.line(language);
    final stations = latest.entries.toList()
      ..sort((a, b) => b.value.packet!.time.compareTo(a.value.packet!.time));
    final shown = stations.take(count).toList();
    final now = _clock();
    final sb = StringBuffer(
      shown.length == stations.length
          ? BbsText.aprsHeardAll.line(language, [
              _plural(shown.length, 'APRS station'),
              shown.length,
            ])
          : BbsText.aprsHeardRecent.line(language, [
              shown.length,
              stations.length,
            ]),
    );
    for (final e in shown) {
      final p = e.value;
      final grid = p.position.isValid() ? ' ${p.position.gridsquare}' : '';
      sb.write(
        '${e.key.padRight(10)} ${_ago(now, p.packet!.time, language).padRight(8)}$grid\r',
      );
    }
    return sb.toString();
  }

  // ---- files ----------------------------------------------------------------

  String _listFiles(String arg, BbsFileTransfer transfer, String language) {
    if (!files.isAvailable) return BbsText.noFileArea.line(language);
    final count = _count(arg);
    if (count == null) {
      return BbsText.usageCount.line(language, ['F', maxCount]);
    }
    final all = files.list();
    final canUpload = transfer != BbsFileTransfer.none && files.uploadsEnabled;
    if (all.isEmpty) {
      return (canUpload ? BbsText.noFilesUpload : BbsText.noFiles).line(
        language,
      );
    }
    final shown = all.sublist(math.max(0, all.length - count));
    final sb = StringBuffer(
      shown.length == all.length
          ? BbsText.filesAll.line(language, [all.length])
          : BbsText.filesRecent.line(language, [shown.length, all.length]),
    );
    final width = math.min(
      24,
      shown.fold<int>(0, (w, f) => math.max(w, f.name.length)),
    );
    for (final f in shown) {
      final uploader = f.uploader.isEmpty ? '' : ' ${f.uploader}';
      sb.write(
        '#${f.id} ${f.name.padRight(width)} ${_size(f.size, language).padLeft(8)} '
        '${_date(f.time)}$uploader\r',
      );
    }
    final hint = switch (transfer) {
      BbsFileTransfer.none => BbsText.downloadRequires,
      _ => canUpload ? BbsText.downloadUploadHint : BbsText.downloadHint,
    };
    sb.write(hint.line(language));
    return sb.toString();
  }

  BbsMenuReply _download(
    String arg,
    BbsFileTransfer transfer,
    String language,
  ) {
    if (!files.isAvailable) {
      return BbsMenuReply(BbsText.noFileArea.line(language));
    }
    if (arg.isEmpty) {
      return BbsMenuReply(
        BbsText.usage.line(language, [
          BbsText.fileUsage.text(language, ['DL']),
        ]),
      );
    }
    final file = files.find(arg);
    if (file == null) {
      return BbsMenuReply(BbsText.downloadMissing.line(language, [arg]));
    }
    final what = '${file.name} (${_size(file.size, language)})';
    return switch (transfer) {
      BbsFileTransfer.none => BbsMenuReply(
        BbsText.downloadRequires.line(language),
      ),
      BbsFileTransfer.yapp => BbsMenuReply(
        BbsText.yappSending.line(language, [what]),
        download: file,
      ),
      BbsFileTransfer.web => BbsMenuReply(
        BbsText.webDownloading.line(language, [what]),
        download: file,
      ),
    };
  }

  String _upload(BbsFileTransfer transfer, String language) {
    if (!files.isAvailable) return BbsText.noFileArea.line(language);
    if (!files.uploadsEnabled) return BbsText.uploadOff.line(language);
    final max = _size(BbsFileStore.maxUploadBytes, language);
    return switch (transfer) {
      BbsFileTransfer.none => BbsText.uploadRequires.line(language),
      BbsFileTransfer.yapp => BbsText.uploadYapp.line(language, [max]),
      BbsFileTransfer.web => BbsText.uploadWeb.line(language, [max]),
    };
  }

  String _deleteFile(String caller, String arg, String language) {
    if (!files.isAvailable) return BbsText.noFileArea.line(language);
    if (arg.isEmpty) {
      return BbsText.usage.line(language, [
        BbsText.fileUsage.text(language, ['FK']),
      ]);
    }
    final file = files.find(arg);
    if (file == null) return BbsText.fileMissing.line(language, [arg]);
    final base = _baseCall(caller);
    final sysop = _baseCall(_stationCallsign());
    final isSysop = sysop.isNotEmpty && base == sysop;
    if (!isSysop && _baseCall(file.uploader) != base) {
      return file.uploader.isEmpty
          ? BbsText.fileSysop.line(language, [file.id])
          : BbsText.fileOwner.line(language, [file.id, file.uploader]);
    }
    if (!files.delete(file.id)) {
      return BbsText.fileDeleteFailed.line(language, [file.id]);
    }
    return BbsText.fileDeleted.line(language, [file.id, file.name]);
  }

  /// A file size for display, e.g. `512 bytes`, `12.3 KB`, `1.5 MB`.
  static String _size(int bytes, String language) {
    if (bytes < 1024) {
      return bytes == 1 && language == 'en'
          ? '1 byte'
          : BbsText.bytes.text(language, [bytes]);
    }
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  // ---- callsign lookup ------------------------------------------------------

  Future<BbsMenuReply> _callsignLookup(
    String caller,
    String arg,
    String language,
  ) async {
    var call = (arg.isEmpty ? caller : arg.split(RegExp(r'\s')).first)
        .toUpperCase();
    final dash = call.indexOf('-');
    if (dash > 0) call = call.substring(0, dash);
    if (!RegExp(r'^[A-Z0-9]{3,8}$').hasMatch(call) ||
        !call.contains(RegExp(r'[0-9]'))) {
      return BbsMenuReply(
        BbsText.usage.line(language, [
          'C <${BbsText.callsign.text(language)}>',
        ]),
      );
    }
    CallsignRecord? record;
    try {
      record = await _lookup(call);
    } catch (_) {
      return BbsMenuReply(BbsText.lookupFailed.line(language, [call]));
    }
    if (record == null) {
      return BbsMenuReply(BbsText.lookupMissing.line(language, [call]));
    }
    final sb = StringBuffer(
      record.name.isEmpty
          ? '${record.callsign}\r'
          : '${record.callsign}: ${record.name}\r',
    );
    final license = [
      record.operatorClassName,
      record.statusName,
    ].where((s) => s.isNotEmpty).join(', ');
    if (license.isNotEmpty) sb.write(BbsText.license.line(language, [license]));
    if (record.qualificationsName.isNotEmpty) {
      sb.write(
        BbsText.qualifications.line(language, [record.qualificationsName]),
      );
    }
    if (record.location.isNotEmpty) {
      sb.write(BbsText.location.line(language, [record.location]));
    }
    if (record.expireDateFormatted.isNotEmpty) {
      sb.write(BbsText.expires.line(language, [record.expireDateFormatted]));
    }
    return BbsMenuReply(sb.toString());
  }

  // ---- formatting -----------------------------------------------------------

  /// Callsign without SSID, upper case.
  static String _baseCall(String call) {
    final c = call.trim().toUpperCase();
    final dash = c.indexOf('-');
    return dash > 0 ? c.substring(0, dash) : c;
  }

  /// Upper-case callsign, without the implicit `-0` SSID.
  static String _displayCall(String call) {
    final c = call.trim().toUpperCase();
    return c.endsWith('-0') ? c.substring(0, c.length - 2) : c;
  }

  static String _two(int v) => v.toString().padLeft(2, '0');

  /// Local date and time as `YYYY-MM-DD HH:MM`.
  static String _date(DateTime t) {
    final l = t.toLocal();
    return '${l.year}-${_two(l.month)}-${_two(l.day)} '
        '${_two(l.hour)}:${_two(l.minute)}';
  }

  static String _ago(DateTime now, DateTime t, String language) {
    final d = now.difference(t);
    if (d.inMinutes < 1) return BbsText.justNow.text(language);
    if (d.inHours < 1) return BbsText.agoMinutes.text(language, [d.inMinutes]);
    if (d.inDays < 1) return BbsText.agoHours.text(language, [d.inHours]);
    return BbsText.agoDays.text(language, [d.inDays]);
  }

  static String _plural(int n, String noun) =>
      n == 1 ? '1 $noun' : '$n ${noun}s';
}
