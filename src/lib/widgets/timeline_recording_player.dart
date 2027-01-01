/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/recording_storage.dart';
import '../utils/format_utils.dart';

/// Lays out the player's [playButton] and [seekBar] in the surrounding UI.
typedef TimelinePlayerBuilder =
    Widget Function(BuildContext context, Widget playButton, Widget seekBar);

/// Inline play/pause and seek bar for a recording in the Timeline's details
/// panel.
///
/// The native player is only created on the first Play, so browsing
/// recordings never opens audio files. Disposing the widget (closing the
/// panel or selecting another event) stops playback.
class TimelineRecordingPlayer extends StatefulWidget {
  const TimelineRecordingPlayer({
    super.key,
    required this.fileName,
    required this.length,
    required this.color,
    required this.builder,
    this.playRequest = 0,
    this.onComplete,
    this.onPlayPressed,
  });

  /// Recording file name inside [RecordingStorage.directory].
  final String fileName;

  /// Archived duration, shown until the player reports the real one.
  final Duration length;

  final Color color;

  final TimelinePlayerBuilder builder;

  /// Toggles playback whenever it changes to a new non-zero value, e.g. when
  /// the recording is double-clicked on the timeline.
  final int playRequest;

  /// Reports the clip's actual duration, rather than its rounded archive length.
  final ValueChanged<Duration>? onComplete;
  final VoidCallback? onPlayPressed;

  @override
  State<TimelineRecordingPlayer> createState() =>
      _TimelineRecordingPlayerState();
}

enum _PlayerError { missing, failed }

class _TimelineRecordingPlayerState extends State<TimelineRecordingPlayer> {
  AudioPlayer? _player;
  final List<StreamSubscription<Object?>> _subscriptions = [];
  late Duration _duration = widget.length;
  Duration _position = Duration.zero;
  double? _dragValue;
  bool _playing = false;
  bool _busy = false;
  bool _seekPending = false;
  _PlayerError? _error;

  @override
  void initState() {
    super.initState();
    if (widget.playRequest != 0) unawaited(_toggle());
  }

  @override
  void didUpdateWidget(TimelineRecordingPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playRequest != 0 &&
        widget.playRequest != oldWidget.playRequest) {
      unawaited(_toggle());
    }
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(_player?.dispose());
    super.dispose();
  }

  Future<AudioPlayer?> _ensurePlayer() async {
    final existing = _player;
    if (existing != null) return existing;
    final dir = await RecordingStorage.directory();
    final path = '${dir.path}${Platform.pathSeparator}${widget.fileName}';
    if (!await File(path).exists()) {
      if (mounted) setState(() => _error = _PlayerError.missing);
      return null;
    }
    if (!mounted) return null;
    final player = AudioPlayer();
    _player = player;
    _subscriptions.addAll([
      player.onDurationChanged.listen((d) {
        if (mounted && d > Duration.zero) setState(() => _duration = d);
      }),
      player.onPositionChanged.listen((p) {
        if (mounted && _dragValue == null) setState(() => _position = p);
      }),
      player.onPlayerStateChanged.listen((state) {
        if (mounted) setState(() => _playing = state == PlayerState.playing);
      }),
      player.onPlayerComplete.listen((_) {
        if (mounted) {
          setState(() {
            _playing = false;
            _position = _duration;
          });
          widget.onComplete?.call(_duration);
        }
      }),
    ]);
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setSource(DeviceFileSource(path));
    // Honor a seek made before the first Play.
    _seekPending = _position > Duration.zero;
    return player;
  }

  Future<void> _toggle() async {
    if (_busy || _error != null) return;
    _busy = true;
    try {
      final player = await _ensurePlayer();
      if (player == null || !mounted) return;
      if (_playing) {
        await player.pause();
        return;
      }
      if (_duration > Duration.zero && _position >= _duration) {
        setState(() => _position = Duration.zero);
        _seekPending = true;
      }
      if (_seekPending) {
        _seekPending = false;
        await player.seek(_position);
      }
      await player.resume();
    } catch (_) {
      if (mounted) setState(() => _error = _PlayerError.failed);
    } finally {
      _busy = false;
    }
  }

  Future<void> _seek(double ms) async {
    final target = Duration(milliseconds: ms.round());
    setState(() {
      _position = target;
      _dragValue = null;
    });
    final player = _player;
    if (player == null) {
      _seekPending = true;
      return;
    }
    try {
      await player.seek(target);
    } catch (_) {
      if (mounted) setState(() => _error = _PlayerError.failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final error = _error;
    final playButton = SizedBox.square(
      dimension: 44,
      child: IconButton.filled(
        key: const ValueKey('timeline-play'),
        tooltip: _playing ? l10n.timelinePause : l10n.timelinePlay,
        onPressed: error != null
            ? null
            : () {
                widget.onPlayPressed?.call();
                unawaited(_toggle());
              },
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          backgroundColor: widget.color,
          foregroundColor: Colors.white,
          disabledBackgroundColor: widget.color.withValues(alpha: 0.22),
          disabledForegroundColor: widget.color,
        ),
        icon: Icon(_playing ? Icons.pause : Icons.play_arrow, size: 26),
      ),
    );
    return widget.builder(context, playButton, _buildSeekBar(l10n, theme));
  }

  Widget _buildSeekBar(AppLocalizations l10n, ThemeData theme) {
    final error = _error;
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
          children: [
            Icon(Icons.error_outline, size: 18, color: theme.colorScheme.error),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                error == _PlayerError.missing
                    ? l10n.timelineRecordingMissing
                    : l10n.rpbFailedToLoad,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          ],
        ),
      );
    }
    final maxMs = _duration.inMilliseconds.toDouble();
    final value = (_dragValue ?? _position.inMilliseconds.toDouble()).clamp(
      0.0,
      maxMs <= 0 ? 0.0 : maxMs,
    );
    final shown = Duration(milliseconds: value.round());
    final timeStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Row(
      children: [
        Text(formatDurationClock(shown), style: timeStyle),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: widget.color,
              thumbColor: widget.color,
              inactiveTrackColor: widget.color.withValues(alpha: 0.25),
              overlayColor: widget.color.withValues(alpha: 0.15),
            ),
            child: Slider(
              key: const ValueKey('timeline-seek'),
              value: value,
              max: maxMs <= 0 ? 1 : maxMs,
              onChanged: maxMs <= 0
                  ? null
                  : (v) => setState(() => _dragValue = v),
              onChangeEnd: maxMs <= 0 ? null : (v) => unawaited(_seek(v)),
            ),
          ),
        ),
        Text(formatDurationClock(_duration), style: timeStyle),
        const SizedBox(width: 4),
      ],
    );
  }
}
