import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../dialogs/channel_details_dialog.dart';
import '../radio/radio_models.dart' as radio;
import '../utils/channel_colors.dart';
import '../utils/channel_share.dart';
import 'tab_visibility.dart';

/// Authentication state for chat messages
enum ChatAuthState { unknown, none, success, failed }

/// Chat message data
class ChatMessage {
  final String id;
  final String route;
  final String senderCallsign;
  final String message;
  final DateTime time;
  final bool isSender; // true = sent (right), false = received (left)
  final ChatAuthState authState;
  final double? latitude;
  final double? longitude;
  final IconData? icon;

  /// Optional colour for [icon]; falls back to the theme's onSurfaceVariant.
  /// Used to make distress messages (SARSAT beacons) stand out.
  final Color? iconColor;
  final Object? tag;

  /// Optional widget drawn inside the bubble (to the left of the text), used
  /// to show a mapped APRS symbol icon for the message.
  final Widget? bubbleSymbol;

  /// Optional override for the received-bubble background colour. Used to tint
  /// messages from a distinct source (e.g. gated in from the APRS-IS internet
  /// service) so they stand apart from RF traffic. Only applied to received
  /// messages with no auth state; sender/auth colours still take precedence.
  final Color? bubbleColorOverride;

  /// Filename of an associated media file (e.g. an audio recording), if any.
  final String? filename;

  /// Absolute path to an inline image to display in the bubble (e.g. a decoded
  /// SSTV picture), if any.
  final String? imagePath;
  final Widget? bubbleContent;
  final Widget? bubbleFooter;

  /// Highlights all MeshCore `@[name]` mentions without changing the text.
  final bool highlightMentions;

  ChatMessage({
    required this.id,
    required this.route,
    required this.senderCallsign,
    required this.message,
    required this.time,
    required this.isSender,
    this.authState = ChatAuthState.unknown,
    this.latitude,
    this.longitude,
    this.icon,
    this.iconColor,
    this.tag,
    this.bubbleSymbol,
    this.bubbleColorOverride,
    this.filename,
    this.imagePath,
    this.bubbleContent,
    this.bubbleFooter,
    this.highlightMentions = false,
  });

  bool get hasLocation => latitude != null && longitude != null;

  /// Channel-share tokens (`HTC:1:...*CK`) found in [message], computed lazily
  /// and cached. Parsing runs a regex over the whole text and decodes each
  /// match, which is far too expensive to repeat on every bubble rebuild (the
  /// item builder re-runs for each visible bubble on every scroll frame). The
  /// result is cached on the message instance so it is computed at most once.
  List<ChannelShareMatch>? _channelMatches;
  List<ChannelShareMatch> get channelMatches =>
      _channelMatches ??= ChannelShare.findAll(message);

  /// Cached inline spans for the message body (URLs turned into tappable link
  /// spans, channel-share tokens turned into chips). Building them runs a URL
  /// regex and allocates [TapGestureRecognizer]s, which is far too expensive to
  /// repeat on every bubble rebuild (each resize/scroll frame re-runs the item
  /// builder for every visible bubble). The message text is immutable, so the
  /// result is computed at most once and cached here for the app session, the
  /// same approach used by [channelMatches]. The recognizers are referenced by
  /// the spans and therefore kept alive alongside them; they intentionally live
  /// for the life of the message rather than being disposed per rebuild.
  List<InlineSpan>? bodySpans;

  static final RegExp _mentionPattern = RegExp(r'@\[([^\]\r\n]+)\]');

  static Iterable<({String name, int start, int end})> mentions(
    String text,
  ) sync* {
    for (final match in _mentionPattern.allMatches(text)) {
      final name = match.group(1)!;
      if (name.trim().isNotEmpty) {
        yield (name: name, start: match.start, end: match.end);
      }
    }
  }

  static ({String name, int end})? leadingMention(String text) {
    for (final mention in mentions(text)) {
      return mention.start == 0 ? (name: mention.name, end: mention.end) : null;
    }
    return null;
  }
}

/// Reusable chat widget for displaying message conversations
/// Used by the APRS, Comms and MeshCore tabs.
class ChatWidget extends StatefulWidget {
  final List<ChatMessage> messages;
  final Widget? historyHeader;

  /// An available composer to focus when the user clicks the message feed.
  final ({FocusNode focusNode, TextEditingController controller})? composer;

  /// A non-null tab or thread identity that triggers desktop composer focus
  /// when it first becomes visible or changes.
  final Object? composerAutofocusTarget;
  final ValueChanged<ChatMessage>? onMessageTap;
  final ValueChanged<ChatMessage>? onMessageDoubleTap;
  final ValueChanged<ChatMessage>? onMessageLongPress;

  /// Invoked on right-click (secondary tap) or long-press, providing the
  /// global pointer position so the caller can show a context menu anchored
  /// to the pointer. When set, it takes precedence over [onMessageLongPress].
  final void Function(ChatMessage message, Offset globalPosition)?
  onMessageContextMenu;

  /// Invoked when the message's leading icon is tapped. Used to open the
  /// location map when a message carries a position marker.
  final ValueChanged<ChatMessage>? onMessageIconTap;

  /// Optional view-specific message body; null keeps the normal text/URL body.
  final Widget? Function(BuildContext context, ChatMessage message)?
  messageBodyBuilder;
  final Widget? Function(BuildContext context, ChatMessage message)?
  messagePrefixBuilder;
  final Color bubbleColor;
  final Color bubbleAuthColor;
  final Color bubbleFailedColor;
  final Color senderBubbleColor;
  final Color? routeTextColor;
  final Color? timeTextColor;

  /// Maximum bubble width in logical pixels. A fixed cap (rather than a
  /// fraction of the window width) means widening the window past the cap does
  /// not change the bubble's constraints, so the text engine skips re-layout
  /// entirely — the key to smooth resizing with many messages. On windows
  /// narrower than the cap the surrounding [Flexible]/[Row] still shrinks the
  /// bubble to fit, so wrapping remains correct.
  final double bubbleMaxWidth;

  const ChatWidget({
    super.key,
    required this.messages,
    this.historyHeader,
    this.composer,
    this.composerAutofocusTarget,
    this.onMessageTap,
    this.onMessageDoubleTap,
    this.onMessageLongPress,
    this.onMessageContextMenu,
    this.onMessageIconTap,
    this.messageBodyBuilder,
    this.messagePrefixBuilder,
    this.bubbleColor = const Color(0xFF8AC0DB), // Darkened light blue
    this.bubbleAuthColor = const Color(0xFF6ECD6E), // Darkened light green
    this.bubbleFailedColor = const Color(0xFFEB96A2), // Darkened light pink
    this.senderBubbleColor = const Color(0xFFBEE1A5), // Darkened sent green
    this.routeTextColor,
    this.timeTextColor,
    this.bubbleMaxWidth = 600,
  });

  @override
  State<ChatWidget> createState() => _ChatWidgetState();
}

class _ChatWidgetState extends State<ChatWidget> {
  final ScrollController _scrollController = ScrollController();
  PointerDownEvent? _composerClick;
  Object? _visibleComposerTarget;

  void _focusComposer() {
    final composer = widget.composer;
    if (composer == null || !composer.focusNode.canRequestFocus) return;
    final controller = composer.controller;
    controller.selection = TextSelection.collapsed(
      offset: controller.text.length,
    );
    composer.focusNode.requestFocus();
  }

  void _updateComposerAutofocus() {
    final visible = TabVisibility.of(context);
    final platform = Theme.of(context).platform;
    final mobile =
        platform == TargetPlatform.android || platform == TargetPlatform.iOS;
    final target = visible && !mobile ? widget.composerAutofocusTarget : null;
    if (target == _visibleComposerTarget) return;
    _visibleComposerTarget = target;
    final composer = widget.composer;
    if (target == null || composer == null) return;
    final route = ModalRoute.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          _visibleComposerTarget == target &&
          widget.composer == composer &&
          composer.focusNode.context != null &&
          route?.isCurrent != false) {
        _focusComposer();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateComposerAutofocus();
  }

  /// Number of messages seen at the last build. The messages list is mutated
  /// in place by the parent, so the widget's own list reference can't be
  /// compared frame-to-frame; this state value detects newly added bubbles.
  int _lastMessageCount = 0;
  String? _lastNewestMessageId;

  /// How close (in pixels) to the bottom the view must be for newly added
  /// messages to trigger auto-scroll.
  static const double _autoScrollThreshold = 80.0;

  @override
  void initState() {
    super.initState();
    _lastMessageCount = widget.messages.length;
    _lastNewestMessageId = widget.messages.lastOrNull?.id;
    // The list is rendered reversed (see build), so it opens already pinned to
    // the newest message at scroll offset 0 with no jump-to-bottom needed.
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(ChatWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateComposerAutofocus();
    final newCount = widget.messages.length;
    final newestId = widget.messages.lastOrNull?.id;
    final newestChanged = newestId != _lastNewestMessageId;
    _lastNewestMessageId = newestId;
    if (newCount <= _lastMessageCount || !newestChanged) {
      // No new bubbles (cleared, replaced, or unchanged). Just track the count.
      _lastMessageCount = newCount;
      return;
    }

    // The list is reversed, so the newest message lives at scroll offset 0 (the
    // visual bottom). Capture whether the view is currently pinned there before
    // the new bubbles lay out.
    var atBottom = true;
    if (_scrollController.hasClients) {
      final pos = _scrollController.position;
      atBottom = pos.pixels <= pos.minScrollExtent + _autoScrollThreshold;
    }
    _lastMessageCount = newCount;

    if (!atBottom) return;

    // Re-pin to the newest message. A reversed list already keeps offset 0
    // showing the latest bubble as items are appended; the short animation only
    // smooths the case where the view was slightly above the bottom.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.minScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  void scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.minScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  bool _shouldShowTimestamp(int index) {
    if (index == 0) return true;
    final current = widget.messages[index];
    final previous = widget.messages[index - 1];
    // Show timestamp if more than 5 minutes between messages
    return current.time.difference(previous.time).inMinutes > 5;
  }

  bool _shouldShowRoute(int index) {
    if (index == 0) return true;
    final current = widget.messages[index];
    final previous = widget.messages[index - 1];
    // Show route if different from previous message
    return current.route != previous.route;
  }

  String _formatTimestamp(DateTime time) {
    final now = DateTime.now();
    if (now.day == time.day &&
        now.month == time.month &&
        now.year == time.year) {
      // Same day - show time only
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    } else {
      // Different day - show date and time
      return '${time.month}/${time.day}/${time.year} ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
  }

  Color _getBubbleColor(ChatMessage message) {
    if (message.isSender) {
      return widget.senderBubbleColor;
    }
    switch (message.authState) {
      case ChatAuthState.success:
        return widget.bubbleAuthColor;
      case ChatAuthState.failed:
        return widget.bubbleFailedColor;
      default:
        return message.bubbleColorOverride ?? widget.bubbleColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final feed = Container(
      color: Theme.of(context).colorScheme.surface,
      child: ListView.builder(
        controller: _scrollController,
        // Rendering reversed opens the list already pinned to the newest
        // message (scroll offset 0 = visual bottom), so no post-layout
        // jump-to-bottom cascade is needed. That cascade forced several extra
        // layout passes on the first frame the tab became visible, which
        // stalled the tab-switch animation on large histories.
        reverse: true,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        // Bubbles are stateless, so there is no per-item state worth retaining
        // off-screen; disabling keep-alives avoids holding built elements for
        // scrolled-away bubbles in very long histories.
        addAutomaticKeepAlives: false,
        itemCount:
            widget.messages.length + (widget.historyHeader == null ? 0 : 1),
        itemBuilder: (context, index) {
          if (index == widget.messages.length) return widget.historyHeader!;
          // The list is reversed: map the reversed position back to the
          // chronological message index so the timestamp/route grouping logic
          // (which compares against the previous message) stays correct.
          final messageIndex = widget.messages.length - 1 - index;
          final message = widget.messages[messageIndex];
          // A stable key lets Flutter match elements to the right message when
          // the list changes (new bubble appended, filter toggled) instead of
          // rebuilding mismatched items.
          return KeyedSubtree(
            key: ValueKey(message.id),
            child: _buildMessageItem(message, messageIndex),
          );
        },
      ),
    );
    // Observe the click without competing with bubble taps or context menus.
    return Listener(
      onPointerDown: (event) {
        if (widget.composer != null &&
            event.kind == PointerDeviceKind.mouse &&
            event.buttons == kPrimaryMouseButton) {
          _composerClick = event;
        }
      },
      onPointerCancel: (event) {
        if (_composerClick?.pointer == event.pointer) _composerClick = null;
      },
      onPointerUp: (event) {
        final down = _composerClick;
        if (down == null || down.pointer != event.pointer) return;
        _composerClick = null;
        final distance = (event.position - down.position).distance;
        if (distance <= kPrecisePointerHitSlop) {
          _focusComposer();
        }
      },
      child: feed,
    );
  }

  Widget _buildMessageItem(ChatMessage message, int index) {
    final showTimestamp = _shouldShowTimestamp(index);
    final hasText = message.message.trim().isNotEmpty;
    // A bubble is shown when there is text, an inline image, or a mapped APRS
    // symbol (symbol-only position beacons carry no comment text). Only an
    // entry with none of these has no bubble at all.
    final hasBubble =
        hasText ||
        message.imagePath != null ||
        message.bubbleSymbol != null ||
        message.bubbleContent != null;
    // When there is no bubble, the header is the only content, so always show
    // it. A header with an icon (e.g. a recording) is tappable. Show the icon
    // in the header when there is no bubble at all, or when the bubble contains
    // an inline image (e.g. an SSTV picture) so the icon sits in the title
    // instead of beside the large image bubble.
    final iconHeader =
        message.icon != null && (!hasBubble || message.imagePath != null);
    final showRoute = iconHeader
        ? true
        : (hasText ? _shouldShowRoute(index) : true);

    return Column(
      crossAxisAlignment: message.isSender
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        // Timestamp (centered)
        if (showTimestamp)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Center(
              child: Text(
                _formatTimestamp(message.time),
                style: TextStyle(
                  color:
                      widget.timeTextColor ??
                      Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        // Route/callsign header (above bubble, or standalone when no bubble)
        if (showRoute) _buildHeader(message, withIcon: iconHeader),
        // Message bubble (shown when there is text or an inline image)
        if (hasBubble) _buildBubble(message),
        const SizedBox(height: 4),
      ],
    );
  }

  /// Wraps a leading message [icon] so it opens the location map when tapped.
  /// Only messages that carry a position (a location marker) become tappable;
  /// other icons (delivery ticks, pending clock) are left inert.
  Widget _wrapIconTap(ChatMessage message, Widget icon) {
    if (widget.onMessageIconTap == null || !message.hasLocation) return icon;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => widget.onMessageIconTap!(message),
        child: icon,
      ),
    );
  }

  /// Builds the route/callsign header. When [withIcon] is true the message's
  /// icon is shown next to the header and the whole header becomes tappable
  /// (used for recordings and other media that have no text bubble).
  Widget _buildHeader(ChatMessage message, {bool withIcon = false}) {
    Widget header = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (withIcon && message.icon != null) ...[
          _wrapIconTap(
            message,
            Icon(
              message.icon,
              size: 16,
              color:
                  message.iconColor ??
                  Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            message.route,
            style: TextStyle(
              color:
                  widget.routeTextColor ??
                  Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );

    if (withIcon &&
        (widget.onMessageTap != null || widget.onMessageDoubleTap != null)) {
      header = InkWell(
        onTap: widget.onMessageTap != null
            ? () => widget.onMessageTap!(message)
            : null,
        onDoubleTap: widget.onMessageDoubleTap != null
            ? () => widget.onMessageDoubleTap!(message)
            : null,
        child: header,
      );
    }

    // Right-click / long-press context menu on the message title.
    if (widget.onMessageContextMenu != null) {
      header = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onSecondaryTapDown: (details) =>
            widget.onMessageContextMenu!(message, details.globalPosition),
        onLongPressStart: (details) =>
            widget.onMessageContextMenu!(message, details.globalPosition),
        child: header,
      );
    }

    return Padding(
      padding: EdgeInsets.only(
        left: message.isSender ? 0 : 12,
        right: message.isSender ? 12 : 0,
        bottom: 2,
      ),
      child: header,
    );
  }

  Widget _buildBubble(ChatMessage message) {
    final prefix = widget.messagePrefixBuilder?.call(context, message);
    return GestureDetector(
      onTap: widget.onMessageTap != null
          ? () => widget.onMessageTap!(message)
          : null,
      onDoubleTap: widget.onMessageDoubleTap != null
          ? () => widget.onMessageDoubleTap!(message)
          : null,
      onLongPress:
          (widget.onMessageContextMenu == null &&
              widget.onMessageLongPress != null)
          ? () => widget.onMessageLongPress!(message)
          : null,
      onLongPressStart: widget.onMessageContextMenu != null
          ? (details) =>
                widget.onMessageContextMenu!(message, details.globalPosition)
          : null,
      onSecondaryTapDown: widget.onMessageContextMenu != null
          ? (details) =>
                widget.onMessageContextMenu!(message, details.globalPosition)
          : null,
      child: Row(
        mainAxisAlignment: message.isSender
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          // Icon on left for received messages (image bubbles show the icon
          // in the header instead).
          if (!message.isSender &&
              message.icon != null &&
              message.imagePath == null)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: _wrapIconTap(
                message,
                Icon(
                  message.icon,
                  size: 16,
                  color:
                      message.iconColor ??
                      Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          // Bubble
          Flexible(
            child: Container(
              constraints: BoxConstraints(maxWidth: widget.bubbleMaxWidth),
              decoration: BoxDecoration(
                color: _getBubbleColor(message),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(12),
                  topRight: const Radius.circular(12),
                  bottomLeft: message.isSender
                      ? const Radius.circular(12)
                      : Radius.zero,
                  bottomRight: message.isSender
                      ? Radius.zero
                      : const Radius.circular(12),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Theme.of(
                      context,
                    ).shadowColor.withValues(alpha: 0.15),
                    offset: const Offset(1, 1),
                    blurRadius: 2,
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: Colors.black),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Inline image (e.g. a decoded SSTV picture).
                    if (message.bubbleContent != null) message.bubbleContent!,
                    if (message.imagePath != null)
                      Padding(
                        padding: EdgeInsets.only(
                          bottom: message.message.isEmpty ? 0 : 6,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: _buildInlineImage(message.imagePath!),
                        ),
                      ),
                    // Text row (hidden for image-only bubbles with no caption).
                    if (message.message.isNotEmpty ||
                        message.bubbleSymbol != null ||
                        _buildAuthIcon(message).isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (prefix != null)
                            Padding(
                              padding: const EdgeInsets.only(
                                right: 6,
                                bottom: 1,
                              ),
                              child: prefix,
                            ),
                          // Mapped APRS symbol icon drawn inside the bubble.
                          if (message.bubbleSymbol != null) ...[
                            Padding(
                              padding: const EdgeInsets.only(
                                right: 6,
                                bottom: 1,
                              ),
                              child: message.bubbleSymbol,
                            ),
                          ],
                          if (message.message.trim().isNotEmpty)
                            Flexible(
                              child:
                                  widget.messageBodyBuilder?.call(
                                    context,
                                    message,
                                  ) ??
                                  _MessageBody(message: message),
                            ),
                          // Authentication indicator (lock = verified, broken =
                          // failed). Surfaces AX25 auth state on the bubble itself,
                          // complementing the bubble color coding.
                          ..._buildAuthIcon(message),
                        ],
                      ),
                    if (message.bubbleFooter != null) ...[
                      const SizedBox(height: 4),
                      message.bubbleFooter!,
                    ],
                  ],
                ),
              ),
            ),
          ),
          // Icon on right for sent messages (image bubbles show the icon in
          // the header instead).
          if (message.isSender &&
              message.icon != null &&
              message.imagePath == null)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: _wrapIconTap(
                message,
                Icon(
                  message.icon,
                  size: 16,
                  color:
                      message.iconColor ??
                      Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Builds the inline authentication indicator shown inside the bubble.
  /// Returns a green verified shield for verified messages, a red bad shield
  /// for messages that failed verification, and nothing otherwise. A shield
  /// (rather than a lock) is used so the indicator reads as "authenticated"
  /// rather than implying the message is encrypted.
  /// Builds an inline image for a bubble (e.g. a decoded SSTV picture).
  ///
  /// SSTV pictures are written to the same file path repeatedly while the
  /// image is still being received. A plain [FileImage] is keyed only by its
  /// path, so the image cache (and the already-resolved [Image] stream) keeps
  /// showing the first decode and never refreshes. Keying the provider on the
  /// file's last-modified time forces a reload whenever the file is rewritten,
  /// while [gaplessPlayback] keeps the previous frame visible until the new one
  /// is decoded so the bubble updates smoothly.
  Widget _buildInlineImage(String path) {
    final file = File(path);
    int version = 0;
    try {
      version = file.lastModifiedSync().millisecondsSinceEpoch;
    } catch (_) {
      // File may not exist yet; fall back to a stable version.
    }
    return Image(
      image: _VersionedFileImage(file, version),
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
    );
  }

  List<Widget> _buildAuthIcon(ChatMessage message) {
    final IconData icon;
    final Color color;
    final String tooltip;
    switch (message.authState) {
      case ChatAuthState.success:
        icon = Icons.verified_user;
        color = Colors.green.shade700;
        tooltip = 'Authenticated';
        break;
      case ChatAuthState.failed:
        icon = Icons.gpp_bad;
        color = Colors.red.shade700;
        tooltip = 'Authentication failed';
        break;
      case ChatAuthState.none:
      case ChatAuthState.unknown:
        return const [];
    }
    return [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 4),
        child: Tooltip(
          message: tooltip,
          child: Icon(icon, size: 14, color: color),
        ),
      ),
    ];
  }
}

/// A [FileImage] whose identity also depends on a [version] token, so the same
/// file path can be reloaded (bypassing the image cache) when the underlying
/// file is rewritten — used for in-progress SSTV pictures that are saved to the
/// same path as scan lines are received.
class _VersionedFileImage extends FileImage {
  const _VersionedFileImage(super.file, this.version);

  final int version;

  @override
  bool operator ==(Object other) {
    if (other.runtimeType != runtimeType) return false;
    return other is _VersionedFileImage &&
        other.file.path == file.path &&
        other.scale == scale &&
        other.version == version;
  }

  @override
  int get hashCode => Object.hash(file.path, scale, version);
}

/// The body of a message bubble. Renders the message text, replacing any
/// channel-share tokens (`HTC:1:...*CK`) with draggable "yellow block" chips
/// that can be dropped onto a radio slot to program the channel, and turning
/// any `http://` / `https://` URLs into clickable, link-styled text that opens
/// in the system browser.
///
/// The spans (link recognizers included) are parsed once and cached on the
/// [ChatMessage] via [ChatMessage.bodySpans], so rebuilds triggered by scroll
/// or resize reuse them instead of re-running the URL regex and re-allocating
/// [TapGestureRecognizer]s. The recognizers are kept alive by the cached spans
/// for the life of the message rather than being disposed per rebuild.
class _MessageBody extends StatelessWidget {
  final ChatMessage message;

  const _MessageBody({required this.message});

  /// Matches an `http`/`https` URL, or a bare `www.` host that looks like a
  /// DNS name (at least two dot-separated labels, e.g. `www.example.com`),
  /// or a bare `aprsota.org/` link from an APRS OTA reply.
  /// Trailing punctuation is trimmed separately so a URL at the end of a
  /// sentence doesn't swallow the period, etc.
  static final RegExp _urlPattern = RegExp(
    r'https?://\S+|www\.[\w-]+(?:\.[\w-]+)+\S*|(?<![\w./@-])aprsota\.org/\S+',
    caseSensitive: false,
  );

  /// Trailing characters trimmed off a matched URL (common sentence
  /// punctuation and closing brackets/quotes).
  static const String _trailingPunct = '.,;:!?)]}>"\'';

  static const TextStyle _textStyle = TextStyle(
    fontSize: 14,
    color: Colors.black,
  );

  static const TextStyle _linkStyle = TextStyle(
    fontSize: 14,
    color: Color(0xFF0B57D0),
    decoration: TextDecoration.underline,
    decorationColor: Color(0xFF0B57D0),
  );

  static const TextStyle _mentionStyle = TextStyle(
    fontWeight: FontWeight.w600,
    color: Color(0xFF4A148C),
    backgroundColor: Color(0xFFEDE7F6),
  );

  static Future<void> _launch(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static List<TextSpan> _textSpans(
    String text,
    int start,
    int end,
    Iterable<({String name, int start, int end})> mentions, {
    TextStyle? style,
    TapGestureRecognizer? recognizer,
  }) {
    final spans = <TextSpan>[];
    var cursor = start;
    for (final mention in mentions) {
      if (mention.end <= cursor) continue;
      if (mention.start >= end) break;
      if (mention.start > cursor) {
        spans.add(
          TextSpan(
            text: text.substring(cursor, mention.start),
            style: style,
            recognizer: recognizer,
          ),
        );
        cursor = mention.start;
      }
      final mentionEnd = mention.end < end ? mention.end : end;
      spans.add(
        TextSpan(
          text: text.substring(cursor, mentionEnd),
          style: style?.merge(_mentionStyle) ?? _mentionStyle,
          recognizer: recognizer,
        ),
      );
      cursor = mentionEnd;
    }
    if (cursor < end) {
      spans.add(
        TextSpan(
          text: text.substring(cursor, end),
          style: style,
          recognizer: recognizer,
        ),
      );
    }
    return spans;
  }

  /// Splits plain [text] into spans, turning any URLs into tappable link spans.
  /// Any recognizers created are appended to [recognizers] so callers can keep
  /// them alive alongside the returned spans.
  static List<InlineSpan> _linkSpans(
    String text,
    List<TapGestureRecognizer> recognizers, {
    required bool highlightMentions,
  }) {
    final spans = <InlineSpan>[];
    final mentions = highlightMentions
        ? ChatMessage.mentions(text).toList()
        : <({String name, int start, int end})>[];
    int cursor = 0;
    for (final m in _urlPattern.allMatches(text)) {
      if (mentions.any(
        (mention) => m.start >= mention.start && m.start < mention.end,
      )) {
        continue;
      }
      var url = m.group(0)!;
      var end = m.end;
      // Trim trailing punctuation that isn't part of the URL.
      while (url.isNotEmpty && _trailingPunct.contains(url[url.length - 1])) {
        url = url.substring(0, url.length - 1);
        end--;
      }
      if (url.isEmpty) continue;
      if (m.start > cursor) {
        spans.addAll(_textSpans(text, cursor, m.start, mentions));
      }
      final String href;
      if (url.toLowerCase().startsWith('aprsota.org/')) {
        href = 'https://$url';
      } else {
        href = url.toLowerCase().startsWith('http') ? url : 'http://$url';
      }
      final recognizer = TapGestureRecognizer()..onTap = () => _launch(href);
      recognizers.add(recognizer);
      spans.addAll(
        _textSpans(
          text,
          m.start,
          end,
          mentions,
          style: _linkStyle,
          recognizer: recognizer,
        ),
      );
      cursor = end;
    }
    if (cursor < text.length) {
      spans.addAll(_textSpans(text, cursor, text.length, mentions));
    }
    return spans;
  }

  /// Returns the cached body spans for [message], parsing them on first use.
  static List<InlineSpan> _spansFor(ChatMessage message) {
    final cached = message.bodySpans;
    if (cached != null) return cached;

    final text = message.message;
    final matches = message.channelMatches;
    // The recognizers are referenced by the spans that are cached on the
    // message, so they stay alive for the life of the message.
    final recognizers = <TapGestureRecognizer>[];

    final spans = <InlineSpan>[];
    int cursor = 0;
    final mentions = message.highlightMentions
        ? ChatMessage.mentions(text).toList()
        : <({String name, int start, int end})>[];
    for (final m in matches) {
      if (m.start < cursor ||
          mentions.any(
            (mention) => mention.start < m.end && mention.end > m.start,
          )) {
        continue;
      }
      if (m.start > cursor) {
        spans.addAll(
          _linkSpans(
            text.substring(cursor, m.start),
            recognizers,
            highlightMentions: message.highlightMentions,
          ),
        );
      }
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: _ChannelChip(channel: m.channel),
        ),
      );
      cursor = m.end;
    }
    if (cursor < text.length) {
      spans.addAll(
        _linkSpans(
          text.substring(cursor),
          recognizers,
          highlightMentions: message.highlightMentions,
        ),
      );
    }

    message.bodySpans = spans;
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final spans = _spansFor(message);

    // Fast path: no chips and no links -> a plain Text widget.
    if (spans.length == 1 && spans.first is TextSpan) {
      final only = spans.first as TextSpan;
      if (only.recognizer == null && only.children == null) {
        return Text(
          only.text ?? message.message,
          style: _textStyle.merge(only.style),
        );
      }
    }

    return Text.rich(TextSpan(style: _textStyle, children: spans));
  }
}

/// An inline "yellow block" representing a shared radio channel decoded from a
/// message. It can be dragged onto a radio slot to program the channel, and
/// tapped to inspect the full channel details.
class _ChannelChip extends StatelessWidget {
  final radio.RadioChannelInfo channel;

  const _ChannelChip({required this.channel});

  @override
  Widget build(BuildContext context) {
    final label = channel.name.isNotEmpty ? channel.name : 'Channel';
    final freq = channel.rxFreq > 0 ? '${channel.frequencyDisplay} MHz' : '';
    final palette = ChannelPalette.of(context);

    final chip = Container(
      margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: palette.selected,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: palette.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.radio, size: 14, color: palette.onChannel),
          const SizedBox(width: 4),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: palette.onChannel,
                ),
              ),
              if (freq.isNotEmpty)
                Text(
                  freq,
                  style: TextStyle(
                    fontSize: 9,
                    color: palette.onChannelSecondary,
                  ),
                ),
            ],
          ),
        ],
      ),
    );

    // No tooltip/help message: a stationary press-and-hold falls through to the
    // bubble's context menu (so the channel can be copied and pasted onto a
    // radio slot), while dragging still shares the channel via the Draggable.
    return MouseRegion(
      cursor: SystemMouseCursors.grab,
      child: Draggable<radio.RadioChannelInfo>(
        data: channel,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: Material(
          color: Colors.transparent,
          child: Opacity(opacity: 0.9, child: chip),
        ),
        childWhenDragging: Opacity(opacity: 0.4, child: chip),
        child: GestureDetector(
          onTap: () => showChannelDetailsDialog(context, channel: channel),
          child: chip,
        ),
      ),
    );
  }
}
