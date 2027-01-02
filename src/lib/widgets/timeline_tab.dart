/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:path_provider/path_provider.dart';

import '../dialogs/image_view_dialog.dart';
import '../dialogs/message_details_dialog.dart';
import '../l10n/app_localizations.dart';
import '../services/data_broker_client.dart';
import '../services/recording_storage.dart';
import '../services/window_service.dart';
import '../timeline/timeline_event.dart';
import '../timeline/timeline_scale.dart';
import '../timeline/timeline_service.dart';
import '../utils/comms_export.dart';
import '../utils/format_utils.dart';
import 'tab_menu_icon.dart';
import 'tab_visibility.dart';
import 'timeline_recording_player.dart';

const _trackColors = {
  TimelineTrack.comms: Color(0xFF42A5F5),
  TimelineTrack.aprs: Color(0xFFFFA726),
  TimelineTrack.meshcore: Color(0xFFAB47BC),
};

enum _EventAction { details, play, view, save, zoom, copy }

const _rowPalettes = {
  TimelineTrack.comms: [
    Color(0xFF42A5F5),
    Color(0xFF26C6DA),
    Color(0xFF26A69A),
    Color(0xFF5C6BC0),
    Color(0xFF29B6F6),
    Color(0xFF4DD0E1),
  ],
  TimelineTrack.aprs: [Color(0xFFFFA726), Color(0xFFFFCA28), Color(0xFFFF7043)],
  TimelineTrack.meshcore: [
    Color(0xFFAB47BC),
    Color(0xFFEC407A),
    Color(0xFF7E57C2),
    Color(0xFFBA68C8),
    Color(0xFFF06292),
  ],
};

/// One sub-timeline as returned for the current viewport.
class _RowView {
  _RowView(this.row, this.total, this.counts, this.cover, this.marks);

  final TimelineRow row;
  final int total;
  final List<int>? counts;
  final List<int>? cover;
  final List<TimelineMark>? marks;
}

/// The service's answer for one fetched time range.
class _ViewData {
  _ViewData({
    required this.revision,
    required this.step,
    required this.edges,
    required this.maxMarks,
    required this.tracks,
    required this.rows,
    required this.extent,
    required this.trackExtents,
    required this.totals,
    required this.overviewFrom,
    required this.overviewStep,
    required this.overview,
  });

  final int revision;
  final TimelineStep step;
  final List<int> edges;
  final int maxMarks;
  final Set<TimelineTrack> tracks;
  final List<_RowView> rows;
  final (int, int)? extent;

  /// Oldest start and newest end of each track's events, by track name.
  final Map<String, (int, int)> trackExtents;
  final Map<String, int> totals;
  final int overviewFrom;
  final int overviewStep;
  final Map<TimelineTrack, List<int>> overview;

  int get from => edges.first;
  int get to => edges.last;
}

/// A vertical slot in the lanes area: a track header or one of its rows.
class _Lane {
  _Lane({
    required this.track,
    required this.top,
    required this.height,
    required this.color,
    this.row,
    this.counts,
    this.cover,
    this.marks,
    this.collapsed = false,
  });

  final TimelineTrack track;
  final _RowView? row;
  final double top;
  final double height;
  final Color color;
  final List<int>? counts;
  final List<int>? cover;
  final List<TimelineMark>? marks;
  final bool collapsed;

  bool get isHeader => row == null;
  double get bottom => top + height;
}

/// A drawn event: a diamond, a recording bar or a cluster of nearby events.
class _Glyph {
  _Glyph({
    required this.rect,
    required this.color,
    required this.marks,
    required this.span,
  });

  Rect rect;
  final Color color;
  final List<TimelineMark> marks;
  final bool span;
  String? label;

  bool get cluster => marks.length > 1;
  bool get outgoing => marks.every((m) => m.outgoing);
  TimelineMark get first => marks.first;
}

/// Zoomable history of Comms, APRS and MeshCore activity.
class TimelineTab extends StatefulWidget {
  const TimelineTab({super.key});

  @override
  State<TimelineTab> createState() => _TimelineTabState();
}

class _TimelineTabState extends State<TimelineTab>
    with
        AutomaticKeepAliveClientMixin,
        TabVisibilityStateMixin,
        TickerProviderStateMixin {
  // Matches _MainFormState.compactWidthThreshold (phone-sized layout).
  static const double _compactWidthThreshold = 800;
  static const double _headerLaneHeight = 30;
  static const double _rowLaneHeight = 30;
  static const double _rulerHeight = 40;
  static const double _cellPx = 9;
  static const double _minSpan = 20 * 1000;
  static const double _maxSpan = 5 * 365.25 * 86400000;
  static const int _overviewBuckets = 360;
  static const _dayMs = 86400000;

  final DataBrokerClient _broker = DataBrokerClient();
  final FocusNode _focus = FocusNode(debugLabel: 'timeline');

  late double _start;
  late double _end;
  double _scrollY = 0;
  double _laneWidth = 0;
  bool _compact = false;

  double get _gutterWidth => _compact ? 104 : 176;
  double _viewportHeight = 0;

  Set<TimelineTrack> _tracks = TimelineTrack.values.toSet();
  Set<TimelineTrack> _collapsed = {};

  _ViewData? _view;
  bool? _available;
  String? _error;
  String? _pendingViewId;
  ({TimelineStep step, List<int> edges, int maxMarks})? _pendingRequest;
  Set<TimelineTrack> _pendingTracks = {};
  Timer? _timeout;
  int _knownRevision = -1;
  int _requestSeq = 0;

  String? _selectedId;
  String? _pendingDetailId;
  String? _pendingNextId;
  ({String id, Offset position})? _pendingMenu;
  TimelineEvent? _selected;
  String? _picturePath;
  _Glyph? _hover;
  ({String id, DateTime time, Offset position})? _lastTap;
  String? _playRequestId;
  int _playRequest = 0;

  // Gesture state.
  double _gestureSpan = 0;
  double _gestureAnchor = 0;
  late final AnimationController _fling = AnimationController.unbounded(
    vsync: this,
  )..addListener(_onFling);
  double _flingLast = 0;
  late final AnimationController _zoomAnim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  )..addListener(_onZoomAnim);
  double _animFromCenter = 0;
  double _animFromSpan = 1;
  double _animToCenter = 0;
  double _animToSpan = 1;
  Timer? _clock;

  // Layout of the last build, used for hit testing.
  List<_Lane> _lanes = const [];
  List<_Glyph> _glyphs = const [];

  @override
  bool get wantKeepAlive => true;

  double get _span => _end - _start;
  int get _now => DateTime.now().millisecondsSinceEpoch;

  @override
  void initState() {
    super.initState();
    final now = _now.toDouble();
    _end = now + _dayMs / 4;
    _start = now - 7 * _dayMs;
    _tracks = _parseTracks(
      _broker.getValue<String>(0, 'TimelineTracks', null),
      TimelineTrack.values.toSet(),
    );
    _collapsed = _parseTracks(
      _broker.getValue<String>(0, 'TimelineCollapsed', null),
      {},
    );
    _broker.subscribe(
      deviceId: 1,
      name: timelineResponseEvent,
      callback: (_, _, data) => _onResponse(data),
    );
    _broker.subscribe(
      deviceId: 1,
      name: timelineChangedEvent,
      callback: (_, _, data) {
        final revision = data is Map ? data['revision'] : null;
        if (revision is int && revision != _view?.revision) {
          _knownRevision = revision;
          _ensureData();
        }
      },
    );
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && isTabVisible) setState(() {});
    });
  }

  static Set<TimelineTrack> _parseTracks(
    String? raw,
    Set<TimelineTrack> fallback,
  ) {
    if (raw == null) return fallback;
    final names = TimelineTrack.values.asNameMap();
    return {for (final name in raw.split(',')) ?names[name.trim()]};
  }

  @override
  void dispose() {
    _timeout?.cancel();
    _clock?.cancel();
    _fling.dispose();
    _zoomAnim.dispose();
    _focus.dispose();
    _broker.dispose();
    super.dispose();
  }

  @override
  void onTabVisibilityChanged(bool visible) {
    if (visible) _ensureData();
  }

  // ---------------------------------------------------------------------------
  // Data
  // ---------------------------------------------------------------------------

  TimelineStep get _bucketStep =>
      timelineStepAtLeast(_span / math.max(1, _laneWidth) * _cellPx);

  int get _maxMarks => math.max(12, (_laneWidth * 3 / 7).round());

  void _ensureData({bool force = false}) {
    if (!mounted || _laneWidth <= 0 || !isTabVisible) return;
    if (_available == false) return;
    final view = _view;
    if (!force &&
        view != null &&
        view.step == _bucketStep &&
        view.from <= _start &&
        view.to >= _end &&
        view.maxMarks == _maxMarks &&
        setEquals(view.tracks, _tracks) &&
        (_knownRevision < 0 || view.revision >= _knownRevision)) {
      return;
    }
    // A request in flight re-checks the viewport when it completes.
    if (_pendingViewId != null) return;
    _requestView();
  }

  void _requestView({String type = 'view'}) {
    final span = _span;
    final step = _bucketStep;
    final edges = step.edges(
      (_start - span).round(),
      (_end + span).round(),
      maxCount: 5000,
    );
    final id = 'timeline-${identityHashCode(this)}-${_requestSeq++}';
    _pendingViewId = id;
    _pendingRequest = (step: step, edges: edges, maxMarks: _maxMarks);
    _pendingTracks = Set.of(_tracks);
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 60), () {
      if (_pendingViewId != id || !mounted) return;
      _pendingViewId = null;
      setState(() {
        if (_view == null) _available = false;
      });
    });
    _broker.dispatch(
      deviceId: 1,
      name: timelineRequestEvent,
      data: {
        'requestId': id,
        'type': type,
        'edges': edges,
        'maxMarks': _maxMarks,
        'tracks': [for (final t in _tracks) t.name],
        'overviewBuckets': _overviewBuckets,
      },
      store: false,
    );
  }

  void _onResponse(Object? data) {
    if (data is! Map || !mounted) return;
    final id = data['requestId'];
    if (id == null) return;
    final menu = _pendingMenu;
    if (menu != null && id == menu.id) {
      _pendingMenu = null;
      final event = _responseEvent(data);
      if (event != null) unawaited(_showEventMenu(event, menu.position));
      return;
    }
    if (id == _pendingNextId) {
      _pendingNextId = null;
      final event = _responseEvent(data, allowEmpty: true);
      if (event != null) {
        _playEvent(event);
        if (event.start < _start || event.start >= _end) {
          final center = event.start.toDouble();
          _animateTo(center - _span / 2, center + _span / 2);
        }
      }
      return;
    }
    if (id == _pendingDetailId) {
      _pendingDetailId = null;
      final event = _responseEvent(data);
      if (event == null) {
        setState(_clearSelection);
        return;
      }
      setState(() {
        _selected = event;
        _picturePath = null;
      });
      unawaited(_resolvePicture(event));
      return;
    }
    if (id != _pendingViewId) return;
    _pendingViewId = null;
    _timeout?.cancel();
    final request = _pendingRequest!;
    if (data['available'] == false) {
      setState(() => _available = false);
      return;
    }
    if (data['error'] != null) {
      setState(() => _error = '${data['error']}');
      return;
    }
    final firstLoad = _view == null;
    final view = _parseView(data, request);
    setState(() {
      _available = true;
      _error = null;
      _view = view;
      if (_knownRevision < view.revision) _knownRevision = view.revision;
    });
    if (firstLoad) _focusActivity(view);
    // Catch up with any pan/zoom that happened while this request was out.
    _ensureData();
  }

  TimelineEvent? _responseEvent(Map data, {bool allowEmpty = false}) {
    final l10n = AppLocalizations.of(context);
    final raw = data['event'];
    if (raw is Map) return TimelineEvent.fromJson(raw);
    if (data['error'] case final error?) {
      _notify(l10n.timelineError('$error'));
    } else if (!allowEmpty || data['available'] != true) {
      _notify(l10n.apdNoDetails);
    }
    return null;
  }

  void _notify(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  _ViewData _parseView(
    Map data,
    ({TimelineStep step, List<int> edges, int maxMarks}) request,
  ) {
    final rows = <_RowView>[];
    for (final raw in data['rows'] as List? ?? const []) {
      if (raw is! Map) continue;
      rows.add(
        _RowView(
          TimelineRow.fromJson(raw),
          (raw['n'] as num?)?.toInt() ?? 0,
          (raw['c'] as List?)?.cast<num>().map((v) => v.toInt()).toList(),
          (raw['v'] as List?)?.cast<num>().map((v) => v.toInt()).toList(),
          (raw['m'] as List?)
              ?.whereType<Map>()
              .map(TimelineMark.fromJson)
              .toList(),
        ),
      );
    }
    final extent = data['extent'] as List?;
    final overview = data['overview'] as Map?;
    return _ViewData(
      revision: (data['revision'] as num?)?.toInt() ?? 0,
      step: request.step,
      edges: request.edges,
      maxMarks: request.maxMarks,
      tracks: _pendingTracks,
      rows: rows,
      extent: extent == null || extent.length != 2
          ? null
          : ((extent[0] as num).toInt(), (extent[1] as num).toInt()),
      trackExtents: {
        for (final e in (data['trackExtents'] as Map? ?? {}).entries)
          if (e.value case [final num a, final num b])
            '${e.key}': (a.toInt(), b.toInt()),
      },
      totals: {
        for (final e in (data['totals'] as Map? ?? {}).entries)
          '${e.key}': (e.value as num).toInt(),
      },
      overviewFrom: (overview?['from'] as num?)?.toInt() ?? 0,
      overviewStep: (overview?['step'] as num?)?.toInt() ?? 0,
      overview: {
        for (final e in (overview?['counts'] as Map? ?? {}).entries)
          ?TimelineTrack.values.asNameMap()[e.key]: (e.value as List)
              .cast<num>()
              .map((v) => v.toInt())
              .toList(),
      },
    );
  }

  /// On first open, make sure the default week actually shows something.
  void _focusActivity(_ViewData view) {
    final latest = view.trackExtents.values.fold<int>(
      0,
      (value, extent) => math.max(value, extent.$2),
    );
    if (latest == 0 || (latest >= _start && latest <= _end)) return;
    final span = _span;
    _animateTo(latest - span * 0.75, latest + span * 0.25);
  }

  String _eventRequestId() =>
      'timeline-event-${identityHashCode(this)}-${_requestSeq++}';

  void _requestEvent(
    String requestId,
    String type,
    String eventId, {
    int? end,
  }) => _broker.dispatch(
    deviceId: 1,
    name: timelineRequestEvent,
    data: {'requestId': requestId, 'type': type, 'id': eventId, 'end': ?end},
    store: false,
  );

  Future<File?> _mediaFile(TimelineEvent event) async {
    final name = event.file;
    if (kIsWeb || name == null) return null;
    final separator = Platform.pathSeparator;
    try {
      final directory = switch (event.kind) {
        'Recording' => (await RecordingStorage.directory()).path,
        'Picture' =>
          '${(await getApplicationSupportDirectory()).path}${separator}SSTV',
        _ => null,
      };
      return directory == null ? null : File('$directory$separator$name');
    } catch (error) {
      if (error is! PlatformException &&
          error is! MissingPlatformDirectoryException &&
          error is! MissingPluginException) {
        rethrow;
      }
      _broker.logError('Timeline: unable to locate $name: $error');
      return null;
    }
  }

  Future<void> _resolvePicture(TimelineEvent event) async {
    if (event.kind != 'Picture') return;
    final file = await _mediaFile(event);
    if (file != null &&
        await file.exists() &&
        mounted &&
        identical(_selected, event)) {
      setState(() => _picturePath = file.path);
    }
  }

  // ---------------------------------------------------------------------------
  // Navigation
  // ---------------------------------------------------------------------------

  void _setView(double start, double end) {
    var span = (end - start).clamp(_minSpan, _maxSpan);
    var center = (start + end) / 2;
    final now = _now.toDouble();
    final earliest = (_view?.extent?.$1.toDouble() ?? now - 30 * _dayMs);
    center = center.clamp(math.min(earliest, now) - span / 2, now + span / 2);
    if (span.isNaN) span = _minSpan;
    _start = center - span / 2;
    _end = center + span / 2;
    _hover = null;
    setState(() {});
    _ensureData();
  }

  void _zoomAround(double factor, double anchorTime) {
    final span = (_span * factor).clamp(_minSpan, _maxSpan);
    final ratio = (anchorTime - _start) / _span;
    final start = anchorTime - ratio * span;
    _setView(start, start + span);
  }

  void _zoomBy(double factor) => _zoomAround(factor, _start + _span / 2);

  void _pan(double fraction) {
    final shift = _span * fraction;
    _setView(_start + shift, _end + shift);
  }

  void _stopMotion() {
    _fling.stop();
    _zoomAnim.stop();
  }

  void _animateTo(double start, double end) {
    _stopMotion();
    _animFromCenter = (_start + _end) / 2;
    _animFromSpan = _span;
    final span = (end - start).clamp(_minSpan, _maxSpan);
    _animToCenter = (start + end) / 2;
    _animToSpan = span;
    _zoomAnim.forward(from: 0);
  }

  void _onZoomAnim() {
    final t = Curves.easeOutCubic.transform(_zoomAnim.value);
    final center = _animFromCenter + (_animToCenter - _animFromCenter) * t;
    final span = _animFromSpan * math.pow(_animToSpan / _animFromSpan, t);
    _setView(center - span / 2, center + span / 2);
  }

  void _onFling() {
    final value = _fling.value;
    final dx = value - _flingLast;
    _flingLast = value;
    final shift = -dx / math.max(1, _laneWidth) * _span;
    _setView(_start + shift, _end + shift);
  }

  void _goNow() {
    final span = _span;
    final now = _now.toDouble();
    _animateTo(now - span * 0.85, now + span * 0.15);
  }

  void _fitAll() {
    final extent = _view?.extent;
    if (extent == null) return;
    final last = math.max(extent.$2.toDouble(), _now.toDouble());
    _fitRange(extent.$1.toDouble(), last);
  }

  void _fitRange(double first, double last) {
    final pad = math.max((last - first) * 0.03, 60000.0);
    _animateTo(first - pad, last + pad);
  }

  /// Frames every event of [track], from its oldest to its newest, and
  /// scrolls its section into view.
  void _fitTrack(TimelineTrack track) {
    _revealTrack(track);
    final extent = _view?.trackExtents[track.name];
    if (extent == null) return;
    _fitRange(extent.$1.toDouble(), extent.$2.toDouble());
  }

  void _revealTrack(TimelineTrack track) {
    final section = _lanes.where((l) => l.track == track);
    if (section.isEmpty) return;
    final top = section.first.top;
    final bottom = section.last.bottom;
    if (top >= _scrollY && bottom <= _scrollY + _viewportHeight) return;
    final max = math.max(0.0, _contentHeight - _viewportHeight);
    final next = top.clamp(0.0, max);
    if (next != _scrollY) setState(() => _scrollY = next);
  }

  void _scrollBy(double dy) {
    final max = math.max(0.0, _contentHeight - _viewportHeight);
    final next = (_scrollY + dy).clamp(0.0, max);
    if (next != _scrollY) setState(() => _scrollY = next);
  }

  double _contentHeight = 0;

  void _toggleTrack(TimelineTrack track) {
    setState(() {
      _tracks = _tracks.contains(track)
          ? (Set.of(_tracks)..remove(track))
          : (Set.of(_tracks)..add(track));
      if (_selected?.track == track && !_tracks.contains(track)) {
        _clearSelection();
      }
    });
    _saveTracks();
    _ensureData();
  }

  void _toggleCollapsed(TimelineTrack track) {
    setState(() {
      _collapsed = _collapsed.contains(track)
          ? (Set.of(_collapsed)..remove(track))
          : (Set.of(_collapsed)..add(track));
    });
    _saveTracks();
  }

  void _setAllCollapsed(bool collapsed) {
    setState(() {
      _collapsed = collapsed ? TimelineTrack.values.toSet() : {};
      _scrollY = 0;
    });
    _saveTracks();
  }

  void _saveTracks() {
    String names(Set<TimelineTrack> set) => [
      for (final t in TimelineTrack.values)
        if (set.contains(t)) t.name,
    ].join(',');
    _broker.dispatch(deviceId: 0, name: 'TimelineTracks', data: names(_tracks));
    _broker.dispatch(
      deviceId: 0,
      name: 'TimelineCollapsed',
      data: names(_collapsed),
    );
  }

  void _select(TimelineMark mark) {
    final requestId = _eventRequestId();
    setState(() {
      _pendingMenu = null;
      _pendingNextId = null;
      _pendingDetailId = requestId;
      _selectedId = mark.id;
      if (_playRequestId != mark.id) _playRequestId = null;
      if (_selected?.id != mark.id) {
        _selected = null;
        _picturePath = null;
      }
    });
    _requestEvent(requestId, 'detail', mark.id);
  }

  void _playEvent(TimelineEvent event) {
    setState(() {
      _pendingDetailId = null;
      _pendingNextId = null;
      _picturePath = null;
      _lastTap = null;
      _selectedId = event.id;
      _selected = event;
      _playRequestId = event.id;
      _playRequest++;
    });
  }

  void _onRecordingComplete(TimelineEvent event, Duration length) {
    if (_selectedId != event.id ||
        event.channel == null ||
        length <= Duration.zero) {
      return;
    }
    final requestId = _pendingNextId = _eventRequestId();
    _requestEvent(
      requestId,
      'nextRecording',
      event.id,
      end: event.start + length.inMilliseconds,
    );
  }

  void _clearSelection() {
    _selectedId = null;
    _playRequestId = null;
    _selected = null;
    _picturePath = null;
    _pendingDetailId = null;
    _pendingNextId = null;
    _pendingMenu = null;
    _lastTap = null;
  }

  // ---------------------------------------------------------------------------
  // Input
  // ---------------------------------------------------------------------------

  double _timeAt(double x) => _start + x / math.max(1, _laneWidth) * _span;

  /// A scale recognizer only claims a one-finger drag after twice the touch
  /// slop, while the enclosing TabBarView claims horizontal drags after one,
  /// so touch pans would switch tabs. Shrink the slop so panning wins.
  static DeviceGestureSettings _panGestureSettings(BuildContext context) {
    final touchSlop =
        MediaQuery.maybeGestureSettingsOf(context)?.touchSlop ?? kTouchSlop;
    return DeviceGestureSettings(touchSlop: math.max(1, touchSlop / 2 - 1));
  }

  void _onScaleStart(ScaleStartDetails details) {
    _stopMotion();
    _gestureSpan = _span;
    _gestureAnchor = _timeAt(details.localFocalPoint.dx - _gutterWidth);
    _focus.requestFocus();
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final scale = details.horizontalScale > 0 ? details.horizontalScale : 1.0;
    final span = (_gestureSpan / scale).clamp(_minSpan, _maxSpan);
    final fraction =
        (details.localFocalPoint.dx - _gutterWidth) / math.max(1, _laneWidth);
    final start = _gestureAnchor - fraction * span;
    _setView(start, start + span);
    if (details.pointerCount <= 1) _scrollBy(-details.focalPointDelta.dy);
  }

  void _onScaleEnd(ScaleEndDetails details) {
    final velocity = details.velocity.pixelsPerSecond.dx;
    if (details.pointerCount == 0 && velocity.abs() > 250) {
      _flingLast = 0;
      _fling.value = 0;
      _fling.animateWith(FrictionSimulation(0.08, 0, velocity));
    }
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      GestureBinding.instance.pointerSignalResolver.register(event, (event) {
        final scroll = event as PointerScrollEvent;
        _stopMotion();
        final dx = scroll.scrollDelta.dx;
        final dy = scroll.scrollDelta.dy;
        final x = scroll.localPosition.dx - _gutterWidth;
        final shift = HardwareKeyboard.instance.isShiftPressed;
        if (x < 0 && !shift) {
          _scrollBy(dy);
        } else if (shift || dx.abs() > dy.abs()) {
          final delta = dx.abs() > dy.abs() ? dx : dy;
          _pan(delta / math.max(1, _laneWidth));
        } else {
          _zoomAround(math.exp(dy * 0.0018), _timeAt(x));
        }
      });
    } else if (event is PointerScaleEvent) {
      GestureBinding.instance.pointerSignalResolver.register(event, (event) {
        final scale = (event as PointerScaleEvent).scale;
        if (scale <= 0) return;
        _zoomAround(1 / scale, _timeAt(event.localPosition.dx - _gutterWidth));
      });
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      _pan(-0.15);
    } else if (key == LogicalKeyboardKey.arrowRight) {
      _pan(0.15);
    } else if (key == LogicalKeyboardKey.arrowUp) {
      _scrollBy(-_rowLaneHeight * 2);
    } else if (key == LogicalKeyboardKey.arrowDown) {
      _scrollBy(_rowLaneHeight * 2);
    } else if (key == LogicalKeyboardKey.equal ||
        key == LogicalKeyboardKey.add ||
        key == LogicalKeyboardKey.numpadAdd) {
      _zoomBy(0.5);
    } else if (key == LogicalKeyboardKey.minus ||
        key == LogicalKeyboardKey.numpadSubtract) {
      _zoomBy(2);
    } else if (key == LogicalKeyboardKey.home ||
        key == LogicalKeyboardKey.end) {
      _goNow();
    } else if (key == LogicalKeyboardKey.escape && _selectedId != null) {
      setState(_clearSelection);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  _Glyph? _glyphAt(Offset position) {
    final point = Offset(position.dx, position.dy + _scrollY);
    _Glyph? best;
    var bestDistance = double.infinity;
    for (final glyph in _glyphs) {
      final hit = glyph.rect.inflate(glyph.span ? 2 : 5);
      if (!hit.contains(point)) continue;
      final distance = (glyph.rect.center - point).distanceSquared;
      if (distance < bestDistance) {
        best = glyph;
        bestDistance = distance;
      }
    }
    return best;
  }

  void _onLanesTap(TapUpDetails details) {
    _focus.requestFocus();
    final position = details.localPosition;
    if (position.dx < _gutterWidth) return;
    final glyph = _glyphAt(position);
    if (glyph != null) {
      if (glyph.cluster) {
        _openCluster(glyph, details.globalPosition);
      } else {
        final mark = glyph.first;
        _select(mark);
        // Detected by hand so single clicks don't wait out the timeout.
        final now = DateTime.now();
        final last = _lastTap;
        final isDouble =
            last != null &&
            last.id == mark.id &&
            now.difference(last.time) <= kDoubleTapTimeout &&
            (last.position - position).distance <= kDoubleTapSlop;
        _lastTap = isDouble
            ? null
            : (id: mark.id, time: now, position: position);
        if (isDouble && mark.kind == 'Recording') {
          setState(() {
            _playRequestId = mark.id;
            _playRequest++;
          });
        }
      }
      return;
    }
    // A heat cell dives into its time bucket.
    final view = _view;
    final y = position.dy + _scrollY;
    final lane = _lanes.where((l) => y >= l.top && y < l.bottom).firstOrNull;
    if (view == null || lane == null || lane.counts == null) {
      if (_selectedId != null) setState(_clearSelection);
      return;
    }
    final time = _timeAt(position.dx - _gutterWidth);
    final bucket = _bucketAt(view.edges, time);
    if (bucket == null || lane.counts![bucket] == 0) {
      if (_selectedId != null) setState(_clearSelection);
      return;
    }
    final from = view.edges[bucket].toDouble();
    final to = view.edges[bucket + 1].toDouble();
    final pad = (to - from) * 0.15;
    _animateTo(from - pad, to + pad);
  }

  static int? _bucketAt(List<int> edges, double time) {
    if (edges.length < 2 || time < edges.first || time >= edges.last) {
      return null;
    }
    var low = 0;
    var high = edges.length - 2;
    while (low < high) {
      final mid = (low + high + 1) >> 1;
      if (edges[mid] <= time) {
        low = mid;
      } else {
        high = mid - 1;
      }
    }
    return low;
  }

  Future<void> _openCluster(_Glyph glyph, Offset globalPosition) async {
    final first = glyph.marks.first.start.toDouble();
    final last = glyph.marks
        .map((m) => (m.end ?? m.start).toDouble())
        .reduce(math.max);
    if (_span > _minSpan * 1.05) {
      final pad = math.max((last - first) * 0.4, _minSpan / 2);
      _animateTo(first - pad, last + pad);
      return;
    }
    final picked = await _pickClusterEvent(
      glyph.marks.take(40),
      globalPosition,
    );
    if (picked != null && mounted) _select(picked);
  }

  RelativeRect _menuPosition(Offset globalPosition) {
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    return RelativeRect.fromSize(
      overlay.globalToLocal(globalPosition) & const Size(1, 1),
      overlay.size,
    );
  }

  Future<TimelineMark?> _pickClusterEvent(
    Iterable<TimelineMark> marks,
    Offset globalPosition,
  ) {
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;
    return showMenu<TimelineMark>(
      context: context,
      position: _menuPosition(globalPosition),
      items: [
        for (final mark in marks)
          PopupMenuItem(
            value: mark,
            child: Text(
              '${DateFormat.Hms(locale).format(DateTime.fromMillisecondsSinceEpoch(mark.start))}  '
              '${mark.title}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }

  Future<void> _onLanesSecondaryTap(TapUpDetails details) async {
    final position = details.localPosition - const Offset(0, _rulerHeight);
    if (position.dx < _gutterWidth || position.dy < 0) return;
    final glyph = _glyphAt(position);
    if (glyph == null) return;
    _lastTap = null;
    _focus.requestFocus();
    final mark = glyph.cluster
        ? await _pickClusterEvent(glyph.marks, details.globalPosition)
        : glyph.first;
    if (mark == null || !mounted) return;
    final requestId = _eventRequestId();
    _pendingMenu = (id: requestId, position: details.globalPosition);
    _requestEvent(requestId, 'detail', mark.id);
  }

  Future<void> _showEventMenu(TimelineEvent event, Offset position) async {
    final l10n = AppLocalizations.of(context);
    final hasMedia = !kIsWeb && event.file != null;
    final canPlay = hasMedia && event.kind == 'Recording';
    final canView = hasMedia && event.kind == 'Picture';
    final message = event.body;
    final action = await showMenu<_EventAction>(
      context: context,
      position: _menuPosition(position),
      items: [
        if (canPlay)
          PopupMenuItem(
            value: _EventAction.play,
            child: Text(l10n.commsPlayRecording),
          ),
        if (canView)
          PopupMenuItem(
            value: _EventAction.view,
            child: Text('${l10n.timelineViewPicture}...'),
          ),
        if (canPlay || canView)
          PopupMenuItem(
            value: _EventAction.save,
            child: Text(l10n.commsSaveAsMenu),
          ),
        PopupMenuItem(
          value: _EventAction.details,
          child: Text(l10n.aprsDetails),
        ),
        PopupMenuItem(
          value: _EventAction.zoom,
          child: Text(l10n.timelineZoomToEvent),
        ),
        if (message != null)
          PopupMenuItem(
            value: _EventAction.copy,
            child: Text(l10n.aprsCopyMessage),
          ),
      ],
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _EventAction.details:
        await _showEventDetails(event, l10n);
      case _EventAction.play:
        _playEvent(event);
      case _EventAction.view:
      case _EventAction.save:
        final file = await _mediaFile(event);
        if (!mounted) return;
        if (file == null) {
          _notify(l10n.commsFileNoLongerExists);
        } else if (action == _EventAction.save) {
          await saveCommsMedia(context, file);
        } else {
          await _viewPicture(file);
        }
      case _EventAction.zoom:
        _zoomToEvent(event);
      case _EventAction.copy:
        await Clipboard.setData(ClipboardData(text: message!));
    }
  }

  Future<void> _showEventDetails(TimelineEvent event, AppLocalizations l10n) =>
      showDialog<void>(
        context: context,
        builder: (_) => MessageDetailsDialog(
          items: [
            MessageDetailItem(l10n.msgdFieldType, _kindName(l10n, event.kind)),
            MessageDetailItem(
              l10n.msgdFieldTime,
              timelineTimestamp(event.start, l10n.localeName),
            ),
            MessageDetailItem(
              l10n.msgdFieldDirection,
              event.outgoing ? l10n.timelineSent : l10n.timelineReceived,
            ),
            if (event.isSpan)
              MessageDetailItem(
                l10n.msgdFieldDuration,
                formatDurationClock(
                  Duration(milliseconds: event.end! - event.start),
                ),
              ),
            if (event.channel case final channel?)
              MessageDetailItem(l10n.packetsColChannel, channel),
            if (event.from case final from?)
              MessageDetailItem(l10n.msgdFieldSource, from),
            if (event.to case final to?)
              MessageDetailItem(l10n.msgdFieldReceiver, to),
            if (event.body ?? (event.title.isEmpty ? null : event.title)
                case final text?)
              MessageDetailItem(l10n.msgdFieldMessage, text),
            if (event.file case final file?)
              MessageDetailItem(l10n.msgdFieldFile, file),
          ],
        ),
      );

  Future<void> _viewPicture(File file) async {
    final exists = await file.exists();
    if (!mounted) return;
    if (!exists) {
      _notify(AppLocalizations.of(context).commsFileNoLongerExists);
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (_) => ImageViewDialog(filePath: file.path),
    );
  }

  void _onHover(PointerHoverEvent event) {
    final position = event.localPosition - const Offset(0, _rulerHeight);
    final glyph = position.dx < _gutterWidth || position.dy < 0
        ? null
        : _glyphAt(position);
    if (!identical(glyph, _hover) &&
        (glyph == null ||
            _hover == null ||
            glyph.first.id != _hover!.first.id ||
            glyph.marks.length != _hover!.marks.length)) {
      setState(() => _hover = glyph);
    }
  }

  // ---------------------------------------------------------------------------
  // Layout
  // ---------------------------------------------------------------------------

  Color _rowColor(TimelineTrack track, int index) {
    final palette = _rowPalettes[track]!;
    return palette[index % palette.length];
  }

  List<_Lane> _buildLanes(_ViewData? view) {
    final lanes = <_Lane>[];
    var y = 0.0;
    for (final track in TimelineTrack.values) {
      if (!_tracks.contains(track)) continue;
      final rows = [
        for (final row in view?.rows ?? const <_RowView>[])
          if (row.row.track == track) row,
      ];
      final collapsed = _collapsed.contains(track);
      List<int>? sum;
      List<int>? cover;
      List<TimelineMark>? merged;
      if (view != null && view.edges.length >= 2) {
        final buckets = view.edges.length - 1;
        sum = List<int>.filled(buckets, 0);
        for (final row in rows) {
          final counts = row.counts;
          if (counts == null || counts.length != buckets) continue;
          for (var i = 0; i < buckets; i++) {
            sum[i] += counts[i];
          }
          final rowCover = row.cover;
          if (rowCover != null && rowCover.length == buckets) {
            cover ??= List<int>.filled(buckets, 0);
            for (var i = 0; i < buckets; i++) {
              cover[i] += rowCover[i];
            }
          }
        }
        if (collapsed &&
            rows.isNotEmpty &&
            rows.every((r) => r.marks != null) &&
            rows.fold<int>(0, (n, r) => n + r.marks!.length) <= view.maxMarks) {
          merged = [for (final r in rows) ...r.marks!]
            ..sort((a, b) => a.start.compareTo(b.start));
        }
      }
      lanes.add(
        _Lane(
          track: track,
          top: y,
          height: _headerLaneHeight,
          color: _trackColors[track]!,
          counts: sum,
          cover: cover,
          marks: merged,
          collapsed: collapsed,
        ),
      );
      y += _headerLaneHeight;
      if (collapsed) continue;
      for (final (index, row) in rows.indexed) {
        lanes.add(
          _Lane(
            track: track,
            row: row,
            top: y,
            height: _rowLaneHeight,
            color: _rowColor(track, index),
            counts: row.counts,
            cover: row.cover,
            marks: row.marks,
          ),
        );
        y += _rowLaneHeight;
      }
    }
    _contentHeight = y;
    return lanes;
  }

  double _x(num time) => _gutterWidth + (time - _start) / _span * _laneWidth;

  /// Width of the pill drawn for a cluster of [count] events.
  static double _clusterWidth(int count) =>
      math.max(18.0, '$count'.length * 6.5 + 10);

  List<_Glyph> _layoutGlyphs(List<_Lane> lanes) {
    final glyphs = <_Glyph>[];
    final left = _gutterWidth - 20;
    final right = _gutterWidth + _laneWidth + 20;
    for (final lane in lanes) {
      final marks = lane.marks;
      if (marks == null) continue;
      if (lane.bottom < _scrollY || lane.top > _scrollY + _viewportHeight) {
        continue;
      }
      final cy = lane.top + lane.height / 2;
      final laneGlyphs = <_Glyph>[];
      for (final mark in marks) {
        final x0 = _x(mark.start);
        final x1 = mark.isSpan ? _x(mark.end!) : x0;
        if (x1 < left || x0 > right) continue;
        if (mark.isSpan && x1 - x0 >= 8) {
          laneGlyphs.add(
            _Glyph(
              rect: Rect.fromLTRB(x0, cy - 8, x1, cy + 8),
              color: lane.color,
              marks: [mark],
              span: true,
            ),
          );
          continue;
        }
        final previous = laneGlyphs.lastOrNull;
        if (previous != null &&
            !previous.span &&
            x0 - 7 < previous.rect.right + 2) {
          previous.marks.add(mark);
          // Grow the hit box to the pill painted for the new count.
          final anchor = previous.marks.length == 2
              ? previous.rect.center.dx
              : previous.rect.left + 7;
          previous.rect = Rect.fromLTWH(
            anchor - 7,
            cy - 8,
            _clusterWidth(previous.marks.length),
            16,
          );
          continue;
        }
        laneGlyphs.add(
          _Glyph(
            rect: Rect.fromCenter(
              center: Offset(x0, cy),
              width: 12,
              height: 12,
            ),
            color: lane.color,
            marks: [mark],
            span: false,
          ),
        );
      }
      // Single events get their title when there is room before the next one.
      for (var i = 0; i < laneGlyphs.length; i++) {
        final glyph = laneGlyphs[i];
        if (glyph.cluster) continue;
        final next = i + 1 < laneGlyphs.length
            ? laneGlyphs[i + 1].rect.left
            : right;
        final room = next - glyph.rect.right - 10;
        if (glyph.span) {
          if (glyph.rect.width > 60) glyph.label = glyph.first.title;
        } else if (room >= 70) {
          glyph.label = glyph.first.title;
        }
      }
      glyphs.addAll(laneGlyphs);
    }
    return glyphs;
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    _compact = MediaQuery.sizeOf(context).width < _compactWidthThreshold;
    return Focus(
      focusNode: _focus,
      onKeyEvent: _onKey,
      child: Column(
        children: [
          _buildHeader(l10n),
          if (_pendingViewId != null && _view == null)
            const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = math.max(
                  0.0,
                  constraints.maxWidth - _gutterWidth,
                );
                if (width != _laneWidth) {
                  _laneWidth = width;
                  WidgetsBinding.instance.addPostFrameCallback(
                    (_) => _ensureData(),
                  );
                }
                return _buildBody(context, l10n, constraints);
              },
            ),
          ),
          if (_selectedId != null) _buildDetails(context, l10n),
        ],
      ),
    );
  }

  String _trackName(AppLocalizations l10n, TimelineTrack track) =>
      switch (track) {
        TimelineTrack.comms => l10n.tabComms,
        TimelineTrack.aprs => l10n.tabAprs,
        TimelineTrack.meshcore => 'MeshCore',
      };

  String _rowName(AppLocalizations l10n, TimelineRow row) {
    if (!row.localized) return row.label;
    return switch (row.label) {
      TimelineRowLabel.conversations => l10n.timelineRowConversations,
      TimelineRowLabel.bulletins => l10n.aprsBulletins,
      TimelineRowLabel.telemetry => l10n.timelineRowTelemetry,
      TimelineRowLabel.directMessages => l10n.timelineRowDirectMessages,
      TimelineRowLabel.unknownChannel => l10n.timelineRowUnknownChannel,
      _ => row.label,
    };
  }

  String _rangeLabel(AppLocalizations l10n) {
    final locale = l10n.localeName;
    final a = DateTime.fromMillisecondsSinceEpoch(_start.round());
    final b = DateTime.fromMillisecondsSinceEpoch(_end.round());
    if (a.year == b.year && a.month == b.month && a.day == b.day) {
      return '${DateFormat.yMMMEd(locale).format(a)} · '
          '${DateFormat.Hm(locale).format(a)} – ${DateFormat.Hm(locale).format(b)}';
    }
    if (_span < 3 * _dayMs) {
      return '${DateFormat.MMMd(locale).add_Hm().format(a)} – '
          '${DateFormat.MMMd(locale).add_Hm().format(b)}';
    }
    return '${DateFormat.yMMMd(locale).format(a)} – '
        '${DateFormat.yMMMd(locale).format(b)}';
  }

  Widget _headerButton(IconData icon, String tooltip, VoidCallback? onTap) =>
      IconButton(
        icon: Icon(icon, size: 20),
        tooltip: tooltip,
        visualDensity: VisualDensity.compact,
        onPressed: onTap,
      );

  Widget _buildHeader(AppLocalizations l10n) {
    final theme = Theme.of(context);
    return Container(
      height: 40,
      color: theme.colorScheme.surfaceContainerHigh,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Text(
            l10n.tabTimeline,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _rangeLabel(l10n),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          _headerButton(Icons.zoom_out, l10n.timelineZoomOut, () {
            _stopMotion();
            _zoomBy(2);
          }),
          _headerButton(Icons.zoom_in, l10n.timelineZoomIn, () {
            _stopMotion();
            _zoomBy(0.5);
          }),
          _headerButton(
            Icons.fit_screen,
            l10n.timelineFitAll,
            _view?.extent == null ? null : _fitAll,
          ),
          _headerButton(Icons.update, l10n.timelineNow, _goNow),
          const SizedBox(width: 4),
          PopupMenuButton<String>(
            child: const TabMenuIcon(),
            itemBuilder: (_) => [
              for (final track in TimelineTrack.values)
                CheckedPopupMenuItem(
                  value: 'track:${track.name}',
                  checked: _tracks.contains(track),
                  child: Text(_trackName(l10n, track)),
                ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'expand',
                child: Text(l10n.timelineExpandAll),
              ),
              PopupMenuItem(
                value: 'collapse',
                child: Text(l10n.timelineCollapseAll),
              ),
              PopupMenuItem(
                value: 'fit',
                enabled: _view?.extent != null,
                child: Text(l10n.timelineFitAll),
              ),
              PopupMenuItem(
                value: 'refresh',
                child: Text(l10n.timelineRefresh),
              ),
              if (windowService.canDetach) ...[
                const PopupMenuDivider(),
                PopupMenuItem(value: 'detach', child: Text(l10n.tabDetach)),
              ],
            ],
            onSelected: (value) {
              if (value.startsWith('track:')) {
                _toggleTrack(TimelineTrack.values.byName(value.substring(6)));
                return;
              }
              switch (value) {
                case 'expand':
                  _setAllCollapsed(false);
                case 'collapse':
                  _setAllCollapsed(true);
                case 'fit':
                  _fitAll();
                case 'refresh':
                  setState(() {
                    _available = null;
                    _error = null;
                  });
                  if (_pendingViewId == null) _requestView(type: 'refresh');
                case 'detach':
                  windowService.createWindow('timeline');
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppLocalizations l10n,
    BoxConstraints constraints,
  ) {
    final theme = Theme.of(context);
    if (_available == false) {
      return _message(
        theme,
        Icons.history_toggle_off,
        l10n.timelineUnavailable,
      );
    }
    final view = _view;
    final lanes = _buildLanes(view);
    _lanes = lanes;
    final overviewHeight = view?.extent == null ? 0.0 : 30.0;
    final legend = _buildLegend(l10n, view);
    return Column(
      children: [
        if (view?.extent != null) _buildOverview(view!, overviewHeight),
        legend,
        Expanded(
          child: LayoutBuilder(
            builder: (context, inner) {
              _viewportHeight = math.max(0, inner.maxHeight - _rulerHeight);
              final maxScroll = math.max(0.0, _contentHeight - _viewportHeight);
              if (_scrollY > maxScroll) _scrollY = maxScroll;
              _glyphs = _layoutGlyphs(lanes);
              return _buildLanes2(context, l10n, theme, view, lanes);
            },
          ),
        ),
      ],
    );
  }

  Widget _message(ThemeData theme, IconData icon, String text) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: theme.colorScheme.outline),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildOverview(_ViewData view, double height) {
    final tracks = [
      for (final t in TimelineTrack.values)
        if (_tracks.contains(t) && view.overview[t] != null) t,
    ];
    final buckets = view.overview.values.firstOrNull?.length ?? 0;
    final from = view.overviewFrom.toDouble();
    final to = from + view.overviewStep * buckets;
    void jump(double dx, double width, {bool animate = false}) {
      final time = from + (dx / width).clamp(0.0, 1.0) * (to - from);
      final span = _span;
      if (animate) {
        _animateTo(time - span / 2, time + span / 2);
      } else {
        _stopMotion();
        _setView(time - span / 2, time + span / 2);
      }
    }

    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              key: const ValueKey('timeline-overview'),
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => jump(d.localPosition.dx, width, animate: true),
              onHorizontalDragUpdate: (d) => jump(d.localPosition.dx, width),
              child: CustomPaint(
                size: Size(width, height),
                painter: _OverviewPainter(
                  tracks: tracks,
                  counts: view.overview,
                  from: from,
                  to: to,
                  start: _start,
                  end: _end,
                  now: _now.toDouble(),
                  background: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLegend(AppLocalizations l10n, _ViewData? view) {
    final number = NumberFormat.decimalPattern(l10n.localeName);
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final track in TimelineTrack.values)
              if (_tracks.contains(track))
                Tooltip(
                  message: l10n.timelineShowTrack(_trackName(l10n, track)),
                  child: TextButton.icon(
                    key: ValueKey('timeline-legend-${track.name}'),
                    onPressed: view?.trackExtents[track.name] == null
                        ? null
                        : () => _fitTrack(track),
                    icon: Icon(
                      Icons.square,
                      color: _trackColors[track],
                      size: 12,
                    ),
                    label: Text(
                      view == null || _compact
                          ? _trackName(l10n, track)
                          : '${_trackName(l10n, track)} · '
                                '${number.format(view.totals[track.name] ?? 0)}',
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanes2(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
    _ViewData? view,
    List<_Lane> lanes,
  ) {
    final scheme = theme.colorScheme;
    final locale = l10n.localeName;
    final msPerPx = _span / math.max(1, _laneWidth);
    final labelStep = timelineStepAtLeast(msPerPx * 84);
    final format = TimelineRulerFormat(labelStep, locale);
    final ticks = labelStep.edges(_start.floor(), _end.ceil(), maxCount: 400);
    final contextStep = format.contextStep;
    final contextTicks = contextStep?.edges(
      _start.floor(),
      _end.ceil(),
      maxCount: 400,
    );
    final now = _now.toDouble();
    String? emptyMessage;
    if (_error != null) {
      emptyMessage = l10n.timelineError(_error!);
    } else if (_tracks.isEmpty) {
      emptyMessage = l10n.timelineNoTracks;
    } else if (view == null) {
      emptyMessage = l10n.timelineLoading;
    } else if (view.extent == null) {
      emptyMessage = l10n.timelineEmpty;
    }
    final hover = _hover;
    return Listener(
      onPointerSignal: _onPointerSignal,
      child: MouseRegion(
        cursor: hover != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.grab,
        onHover: _onHover,
        onExit: (_) {
          if (_hover != null) setState(() => _hover = null);
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _onLanesTap(
            TapUpDetails(
              kind: d.kind,
              globalPosition: d.globalPosition,
              localPosition: d.localPosition - const Offset(0, _rulerHeight),
            ),
          ),
          onSecondaryTapUp: _onLanesSecondaryTap,
          onLongPressStart: (d) {
            HapticFeedback.selectionClick();
            _onLanesSecondaryTap(
              TapUpDetails(
                kind: PointerDeviceKind.touch,
                globalPosition: d.globalPosition,
                localPosition: d.localPosition,
              ),
            );
          },
          child: RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            gestures: {
              ScaleGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<ScaleGestureRecognizer>(
                    () => ScaleGestureRecognizer(debugOwner: this),
                    (recognizer) => recognizer
                      ..gestureSettings = _panGestureSettings(context)
                      ..onStart = _onScaleStart
                      ..onUpdate = _onScaleUpdate
                      ..onEnd = _onScaleEnd,
                  ),
            },
            child: ClipRect(
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: _rulerHeight,
                    child: CustomPaint(
                      painter: _RulerPainter(
                        start: _start,
                        end: _end,
                        laneLeft: _gutterWidth,
                        ticks: ticks,
                        contextTicks: contextTicks,
                        format: format,
                        now: now,
                        textColor: scheme.onSurface,
                        mutedColor: scheme.onSurfaceVariant,
                        lineColor: scheme.outlineVariant,
                        background: scheme.surfaceContainerLow,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: _rulerHeight,
                    bottom: 0,
                    child: CustomPaint(
                      key: const ValueKey('timeline-lanes'),
                      painter: _LanesPainter(
                        lanes: lanes,
                        glyphs: _glyphs,
                        edges: view?.edges,
                        start: _start,
                        end: _end,
                        laneLeft: _gutterWidth,
                        scrollY: _scrollY,
                        contentHeight: _contentHeight,
                        ticks: ticks,
                        contextTicks: contextTicks,
                        now: now,
                        selectedId: _selectedId,
                        hoverGlyph: hover,
                        scheme: scheme,
                        textDirection: Directionality.of(context),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    width: _gutterWidth,
                    top: _rulerHeight,
                    bottom: 0,
                    child: ClipRect(
                      child: Stack(
                        children: [
                          for (final lane in lanes)
                            if (lane.bottom >= _scrollY &&
                                lane.top <= _scrollY + _viewportHeight)
                              Positioned(
                                left: 0,
                                right: 0,
                                top: lane.top - _scrollY,
                                height: lane.height,
                                child: _buildGutterLabel(l10n, theme, lane),
                              ),
                        ],
                      ),
                    ),
                  ),
                  if (emptyMessage != null)
                    Positioned(
                      left: _gutterWidth,
                      right: 0,
                      top: _rulerHeight + _contentHeight - _scrollY,
                      bottom: 0,
                      child: IgnorePointer(
                        child: _message(
                          theme,
                          view == null && _error == null && _tracks.isNotEmpty
                              ? Icons.hourglass_top
                              : Icons.view_timeline_outlined,
                          emptyMessage,
                        ),
                      ),
                    ),
                  if (hover != null) _buildHoverCard(theme, l10n, hover),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGutterLabel(AppLocalizations l10n, ThemeData theme, _Lane lane) {
    final number = NumberFormat.compact(locale: l10n.localeName);
    final scheme = theme.colorScheme;
    if (lane.isHeader) {
      final total = _view?.totals[lane.track.name] ?? 0;
      return Material(
        color: Color.alphaBlend(
          lane.color.withValues(alpha: 0.16),
          scheme.surfaceContainer,
        ),
        child: InkWell(
          key: ValueKey('timeline-track-${lane.track.name}'),
          onTap: () => _toggleCollapsed(lane.track),
          child: Padding(
            padding: EdgeInsets.only(left: 2, right: _compact ? 4 : 8),
            child: Row(
              children: [
                Icon(
                  lane.collapsed ? Icons.chevron_right : Icons.expand_more,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: lane.color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _trackName(l10n, lane.track),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (!_compact)
                  Text(
                    number.format(total),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }
    final row = lane.row!;
    final name = _rowName(l10n, row.row);
    final detail = row.row.detail;
    return Tooltip(
      message: [name, ?detail, l10n.timelineEventCount(row.total)].join('\n'),
      waitDuration: const Duration(milliseconds: 600),
      child: Container(
        color: scheme.surface,
        padding: EdgeInsets.only(
          left: _compact ? 6 : 14,
          right: _compact ? 4 : 8,
        ),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 16,
              decoration: BoxDecoration(
                color: lane.color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            SizedBox(width: _compact ? 6 : 8),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: name),
                    if (detail != null)
                      TextSpan(
                        text: '  $detail',
                        style: TextStyle(color: scheme.outline, fontSize: 11),
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
            ),
            if (!_compact)
              Text(
                number.format(row.total),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.outline,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHoverCard(ThemeData theme, AppLocalizations l10n, _Glyph glyph) {
    final locale = l10n.localeName;
    final first = glyph.first;
    final lines = <String>[];
    if (glyph.cluster) {
      lines.add(l10n.timelineEventCount(glyph.marks.length));
      for (final mark in glyph.marks.take(4)) {
        lines.add(
          '${DateFormat.Hms(locale).format(DateTime.fromMillisecondsSinceEpoch(mark.start))}  ${mark.title}',
        );
      }
      if (glyph.marks.length > 4) lines.add('…');
    } else {
      lines.add(first.title);
      var time = timelineTimestamp(first.start, locale);
      if (first.isSpan) {
        time +=
            ' · ${formatDurationClock(Duration(milliseconds: first.end! - first.start))}';
      }
      lines.add(time);
    }
    const cardWidth = 300.0;
    final rect = glyph.rect.translate(0, _rulerHeight - _scrollY);
    var left = rect.center.dx - cardWidth / 2;
    left = left.clamp(
      _gutterWidth,
      math.max(_gutterWidth, _gutterWidth + _laneWidth - cardWidth),
    );
    final below = rect.bottom + 6;
    final showAbove = below + 70 > _rulerHeight + _viewportHeight;
    return Positioned(
      left: left,
      width: cardWidth,
      top: showAbove ? null : below,
      bottom: showAbove
          ? (_rulerHeight + _viewportHeight) - rect.top + 6
          : null,
      child: IgnorePointer(
        child: Material(
          elevation: 6,
          borderRadius: BorderRadius.circular(8),
          color: theme.colorScheme.inverseSurface,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, line) in lines.indexed)
                  Text(
                    line,
                    maxLines: i == 0 ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: i == 0 || glyph.cluster && i > 0
                          ? theme.colorScheme.onInverseSurface
                          : theme.colorScheme.onInverseSurface.withValues(
                              alpha: 0.7,
                            ),
                      fontSize: i == 0 ? 13 : 12,
                      fontWeight: i == 0 ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Details
  // ---------------------------------------------------------------------------

  static IconData _kindIcon(String kind) => switch (kind) {
    'Recording' => Icons.play_circle,
    'Picture' => Icons.image,
    'Voice' => Icons.record_voice_over,
    'VoiceClip' => Icons.mic,
    'Morse' => Icons.more_horiz,
    'AX25' || 'BSS' => Icons.chat,
    'Ident' => Icons.flag,
    'EchoLink' || 'AllStarLink' => Icons.public,
    'Sarsat' => Icons.sos,
    'Radiosonde' => Icons.air,
    'message' => Icons.chat_bubble,
    'bulletin' || 'announcement' => Icons.campaign,
    'telemetry' => Icons.insights,
    'group' => Icons.forum,
    'direct' => Icons.person,
    _ => Icons.circle,
  };

  static String _kindName(AppLocalizations l10n, String kind) => switch (kind) {
    'message' => l10n.timelineKindMessage,
    'bulletin' => l10n.timelineKindBulletin,
    'announcement' => l10n.timelineKindAnnouncement,
    'telemetry' => l10n.timelineKindTelemetry,
    'group' => l10n.timelineKindGroup,
    'direct' => l10n.timelineKindDirect,
    'VoiceClip' => 'Clip',
    'AX25' => 'AX.25',
    'BSS' => 'Chat',
    'Picture' => 'SSTV',
    'Sarsat' => 'SARSAT',
    _ => kind,
  };

  Color _eventColor(TimelineEvent event) {
    for (final lane in _lanes) {
      if (lane.row?.row.key == event.row) return lane.color;
    }
    return _trackColors[event.track]!;
  }

  void _zoomToEvent(TimelineEvent event) {
    final length = (event.end ?? event.start) - event.start;
    final span = math.max(length * 1.6, 10 * 60000.0);
    final center = event.start + length / 2;
    _animateTo(center - span / 2, center + span / 2);
  }

  Widget _buildDetails(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final event = _selected;
    if (event == null) {
      return Container(
        height: 4,
        color: scheme.surfaceContainer,
        child: const LinearProgressIndicator(minHeight: 2),
      );
    }
    final locale = l10n.localeName;
    final color = _eventColor(event);
    final facts = <String>[
      timelineTimestamp(event.start, locale),
      if (event.isSpan)
        formatDurationClock(Duration(milliseconds: event.end! - event.start)),
      _kindName(l10n, event.kind),
      event.outgoing ? l10n.timelineSent : l10n.timelineReceived,
      if (event.channel != null) event.channel!,
    ];
    final route = [
      if (event.from != null) '${l10n.timelineFrom}: ${event.from}',
      if (event.to != null) '${l10n.timelineTo}: ${event.to}',
    ].join('   ');
    final canPlay = event.kind == 'Recording' && event.file != null && !kIsWeb;
    final picture = _picturePath;
    Widget layout(Widget leading, Widget? seekBar) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        leading,
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title.isEmpty
                            ? _kindName(l10n, event.kind)
                            : event.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        facts.join(' · '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      if (route.isNotEmpty)
                        Text(
                          route,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      if (event.body != null && event.body != event.title) ...[
                        const SizedBox(height: 6),
                        SelectableText(event.body!),
                      ],
                    ],
                  ),
                ),
              ),
              ?seekBar,
            ],
          ),
        ),
        if (picture != null)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: InkWell(
              onTap: () => _viewPicture(File(picture)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.file(
                  File(picture),
                  height: 96,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        const SizedBox(width: 8),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: const ValueKey('timeline-zoom-to-event'),
                  icon: const Icon(Icons.center_focus_strong),
                  tooltip: l10n.timelineZoomToEvent,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _zoomToEvent(event),
                ),
                IconButton(
                  key: const ValueKey('timeline-details-close'),
                  icon: const Icon(Icons.close),
                  tooltip: l10n.commonClose,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(_clearSelection),
                ),
              ],
            ),
            if (picture != null)
              TextButton.icon(
                onPressed: () => _viewPicture(File(picture)),
                icon: const Icon(Icons.image),
                label: Text(l10n.timelineViewPicture),
              ),
          ],
        ),
      ],
    );
    return Container(
      key: const ValueKey('timeline-details'),
      constraints: const BoxConstraints(maxHeight: 190),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border(top: BorderSide(color: color, width: 3)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      // The play button takes the icon's place, saving a row of space.
      child: canPlay
          ? TimelineRecordingPlayer(
              key: ValueKey('timeline-player-${event.id}'),
              fileName: event.file!,
              length: Duration(
                milliseconds: (event.end ?? event.start) - event.start,
              ),
              color: color,
              playRequest: _playRequestId == event.id ? _playRequest : 0,
              onComplete: (length) => _onRecordingComplete(event, length),
              onPlayPressed: () => _pendingNextId = null,
              builder: (_, playButton, seekBar) => layout(playButton, seekBar),
            )
          : layout(
              CircleAvatar(
                radius: 22,
                backgroundColor: color.withValues(alpha: 0.22),
                child: Icon(_kindIcon(event.kind), color: color),
              ),
              null,
            ),
    );
  }
}

/// Log-scaled opacity for a bucket with [count] events.
double _heat(int count) {
  if (count <= 0) return 0;
  return 0.22 + 0.78 * math.min(1.0, math.log(1 + count) / math.log(1 + 24));
}

class _OverviewPainter extends CustomPainter {
  _OverviewPainter({
    required this.tracks,
    required this.counts,
    required this.from,
    required this.to,
    required this.start,
    required this.end,
    required this.now,
    required this.background,
  });

  final List<TimelineTrack> tracks;
  final Map<TimelineTrack, List<int>> counts;
  final double from;
  final double to;
  final double start;
  final double end;
  final double now;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final span = to - from;
    if (span <= 0 || tracks.isEmpty) return;
    final bandHeight = (size.height - 5) / tracks.length;
    for (final (row, track) in tracks.indexed) {
      final list = counts[track]!;
      if (list.isEmpty) continue;
      final w = size.width / list.length;
      final color = _trackColors[track]!;
      final top = row * bandHeight;
      for (var i = 0; i < list.length; i++) {
        final heat = _heat(list[i]);
        if (heat == 0) continue;
        canvas.drawRect(
          Rect.fromLTWH(i * w, top, w + 0.6, bandHeight),
          Paint()..color = color.withValues(alpha: heat),
        );
      }
    }
    double x(double t) => ((t - from) / span).clamp(0.0, 1.0) * size.width;
    final a = x(start);
    final b = math.max(a + 3, x(end));
    canvas.drawRect(
      Rect.fromLTRB(a, size.height - 5, b, size.height),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(
      Rect.fromLTRB(a, 0, b, size.height),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    final nowX = x(now);
    canvas.drawRect(
      Rect.fromLTWH(nowX - 1, 0, 2, size.height),
      Paint()..color = const Color(0xFFE53935),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _RulerPainter extends CustomPainter {
  _RulerPainter({
    required this.start,
    required this.end,
    required this.laneLeft,
    required this.ticks,
    required this.contextTicks,
    required this.format,
    required this.now,
    required this.textColor,
    required this.mutedColor,
    required this.lineColor,
    required this.background,
  });

  final double start;
  final double end;
  final double laneLeft;
  final List<int> ticks;
  final List<int>? contextTicks;
  final TimelineRulerFormat format;
  final double now;
  final Color textColor;
  final Color mutedColor;
  final Color lineColor;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final width = size.width - laneLeft;
    if (width <= 0) return;
    double x(num t) => laneLeft + (t - start) / (end - start) * width;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(laneLeft, 0, size.width, size.height));
    final line = Paint()
      ..color = lineColor
      ..strokeWidth = 1;
    final tickStyle = TextStyle(color: mutedColor, fontSize: 11);
    for (final tick in ticks) {
      final tx = x(tick);
      canvas.drawLine(
        Offset(tx, size.height - 8),
        Offset(tx, size.height),
        line,
      );
      // A label cut off by the gutter is just noise; the next tick has one.
      if (tx < laneLeft) continue;
      _text(canvas, format.label(tick), Offset(tx + 3, 20), tickStyle, 120);
    }
    final context = contextTicks;
    if (context != null) {
      final style = TextStyle(
        color: textColor,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      );
      for (var i = 0; i < context.length - 1; i++) {
        final a = x(context[i]);
        final b = x(context[i + 1]);
        if (b < laneLeft) continue;
        canvas.drawLine(Offset(a, 0), Offset(a, size.height), line);
        // Sticky label: stays visible at the left edge while its period is.
        final left = math.max(a, laneLeft) + 4;
        _text(
          canvas,
          format.contextLabel(context[i]),
          Offset(left, 3),
          style,
          math.max(0, b - left - 4),
        );
      }
    }
    final nowX = x(now);
    canvas.drawRect(
      Rect.fromLTWH(nowX - 1, 0, 2, size.height),
      Paint()..color = const Color(0xFFE53935),
    );
    canvas.restore();
    canvas.drawLine(
      Offset(0, size.height - 0.5),
      Offset(size.width, size.height - 0.5),
      line,
    );
  }

  static void _text(
    Canvas canvas,
    String text,
    Offset offset,
    TextStyle style,
    double maxWidth,
  ) {
    if (maxWidth < 12) return;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _LanesPainter extends CustomPainter {
  _LanesPainter({
    required this.lanes,
    required this.glyphs,
    required this.edges,
    required this.start,
    required this.end,
    required this.laneLeft,
    required this.scrollY,
    required this.contentHeight,
    required this.ticks,
    required this.contextTicks,
    required this.now,
    required this.selectedId,
    required this.hoverGlyph,
    required this.scheme,
    required this.textDirection,
  });

  final List<_Lane> lanes;
  final List<_Glyph> glyphs;
  final List<int>? edges;
  final double start;
  final double end;
  final double laneLeft;
  final double scrollY;
  final double contentHeight;
  final List<int> ticks;
  final List<int>? contextTicks;
  final double now;
  final String? selectedId;
  final _Glyph? hoverGlyph;
  final ColorScheme scheme;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width - laneLeft;
    if (width <= 0) return;
    double x(num t) => laneLeft + (t - start) / (end - start) * width;
    final area = Rect.fromLTRB(laneLeft, 0, size.width, size.height);
    canvas.save();
    canvas.clipRect(area);

    // Lane backgrounds.
    for (final lane in lanes) {
      final top = lane.top - scrollY;
      if (top > size.height || top + lane.height < 0) continue;
      final rect = Rect.fromLTWH(laneLeft, top, width, lane.height);
      canvas.drawRect(
        rect,
        Paint()
          ..color = lane.isHeader
              ? Color.alphaBlend(
                  lane.color.withValues(alpha: 0.07),
                  scheme.surfaceContainerLow,
                )
              : scheme.surface,
      );
      canvas.drawLine(
        Offset(laneLeft, top + lane.height - 0.5),
        Offset(size.width, top + lane.height - 0.5),
        Paint()..color = scheme.outlineVariant.withValues(alpha: 0.35),
      );
    }

    // Future shading and the time grid.
    final nowX = x(now);
    if (nowX < size.width) {
      canvas.drawRect(
        Rect.fromLTRB(math.max(nowX, laneLeft), 0, size.width, size.height),
        Paint()..color = scheme.onSurface.withValues(alpha: 0.04),
      );
    }
    final grid = Paint()
      ..color = scheme.outlineVariant.withValues(alpha: 0.25)
      ..strokeWidth = 1;
    for (final tick in ticks) {
      final tx = x(tick);
      canvas.drawLine(Offset(tx, 0), Offset(tx, size.height), grid);
    }
    final strongGrid = Paint()
      ..color = scheme.outlineVariant.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    for (final tick in contextTicks ?? const <int>[]) {
      final tx = x(tick);
      canvas.drawLine(Offset(tx, 0), Offset(tx, size.height), strongGrid);
    }

    // Heat cells and recording coverage.
    final e = edges;
    if (e != null && e.length >= 2) {
      final first = math.max(0, _bucketFloor(e, start));
      for (final lane in lanes) {
        final top = lane.top - scrollY;
        if (top > size.height || top + lane.height < 0) continue;
        final cy = top + lane.height / 2;
        final counts = lane.counts;
        final showMarks = lane.marks != null;
        canvas.drawLine(
          Offset(laneLeft, cy),
          Offset(size.width, cy),
          Paint()
            ..color = lane.color.withValues(alpha: 0.22)
            ..strokeWidth = 1,
        );
        if (counts == null || counts.length != e.length - 1) continue;
        final inset = lane.isHeader && !lane.collapsed ? 10.0 : 6.0;
        final fade = lane.isHeader && !lane.collapsed ? 0.55 : 1.0;
        for (var b = first; b < counts.length; b++) {
          final x0 = x(e[b]);
          if (x0 > size.width) break;
          final x1 = x(e[b + 1]);
          if (x1 < laneLeft) continue;
          final cover = lane.cover?[b] ?? 0;
          if (cover > 0 && !showMarks) {
            final fraction = cover / (e[b + 1] - e[b]);
            canvas.drawRect(
              Rect.fromLTRB(
                x0,
                top + lane.height - inset - 3,
                x1,
                top + lane.height - inset + 1,
              ),
              Paint()
                ..color = Colors.white.withValues(
                  alpha: 0.35 + 0.6 * fraction.clamp(0.0, 1.0),
                ),
            );
          }
          final count = counts[b];
          if (count == 0 || showMarks) continue;
          final heat = _heat(count) * fade;
          final rect = RRect.fromRectAndRadius(
            Rect.fromLTRB(
              x0 + 0.5,
              top + inset,
              math.max(x0 + 2, x1 - 0.5),
              top + lane.height - inset,
            ),
            const Radius.circular(2),
          );
          canvas.drawRRect(
            rect,
            Paint()..color = lane.color.withValues(alpha: heat),
          );
          if (heat > 0.85 && x1 - x0 > 5) {
            // Hotspots glow a little brighter at the top.
            canvas.drawRect(
              Rect.fromLTRB(x0 + 0.5, top + inset, x1 - 0.5, top + inset + 2),
              Paint()..color = Colors.white.withValues(alpha: 0.45),
            );
          }
        }
      }
    }
    canvas.restore();

    // Event glyphs.
    canvas.save();
    canvas.clipRect(area);
    canvas.translate(0, -scrollY);
    for (final glyph in glyphs) {
      _paintGlyph(canvas, glyph, size.width);
    }
    canvas.restore();

    // Now line and vertical scroll indicator.
    if (nowX >= laneLeft && nowX <= size.width) {
      canvas.drawRect(
        Rect.fromLTWH(nowX - 1, 0, 2, size.height),
        Paint()..color = const Color(0xFFE53935),
      );
    }
    if (contentHeight > size.height && size.height > 0) {
      final thumb = size.height * size.height / contentHeight;
      final top =
          scrollY / (contentHeight - size.height) * (size.height - thumb);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(size.width - 5, top, 4, thumb),
          const Radius.circular(2),
        ),
        Paint()..color = scheme.onSurface.withValues(alpha: 0.3),
      );
    }
  }

  static int _bucketFloor(List<int> edges, double time) {
    var low = 0;
    var high = edges.length - 2;
    while (low < high) {
      final mid = (low + high + 1) >> 1;
      if (edges[mid] <= time) {
        low = mid;
      } else {
        high = mid - 1;
      }
    }
    return low;
  }

  void _paintGlyph(Canvas canvas, _Glyph glyph, double right) {
    final selected = glyph.marks.any((m) => m.id == selectedId);
    final hovered = identical(glyph, hoverGlyph);
    final color = glyph.color;
    final outgoing = glyph.outgoing;
    final fill = Paint()..color = color;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final ring = Paint()
      ..color = scheme.onSurface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    if (glyph.span) {
      final rect = RRect.fromRectAndRadius(
        glyph.rect,
        const Radius.circular(4),
      );
      canvas.drawRRect(
        rect,
        Paint()..color = color.withValues(alpha: outgoing ? 0.35 : 0.85),
      );
      if (outgoing) canvas.drawRRect(rect, stroke);
      if (selected || hovered) canvas.drawRRect(rect.inflate(2), ring);
      final r = glyph.rect;
      var textLeft = r.left + 5;
      if (r.width >= 16) {
        final cy = r.center.dy;
        final px = math.max(r.left, laneLeft) + 5;
        final triangle = Path()
          ..moveTo(px, cy - 5)
          ..lineTo(px + 8, cy)
          ..lineTo(px, cy + 5)
          ..close();
        canvas.drawPath(triangle, Paint()..color = Colors.white);
        textLeft = px + 12;
      }
      final label = glyph.label;
      if (label != null) {
        final maxWidth = math.min(r.right, right) - textLeft - 4;
        _text(
          canvas,
          label,
          Offset(textLeft, r.center.dy - 7),
          const TextStyle(color: Colors.white, fontSize: 11),
          maxWidth,
        );
      }
      return;
    }
    final c = glyph.rect.center;
    if (glyph.cluster) {
      final text = '${glyph.marks.length}';
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: textDirection,
      )..layout();
      final pill = RRect.fromRectAndRadius(
        glyph.rect,
        const Radius.circular(8),
      );
      canvas.drawRRect(pill, fill);
      canvas.drawRRect(
        pill,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      if (selected || hovered) canvas.drawRRect(pill.inflate(2), ring);
      painter.paint(
        canvas,
        Offset(pill.center.dx - painter.width / 2, c.dy - painter.height / 2),
      );
      return;
    }
    final half = selected ? 8.0 : 6.5;
    final diamond = Path()
      ..moveTo(c.dx, c.dy - half)
      ..lineTo(c.dx + half, c.dy)
      ..lineTo(c.dx, c.dy + half)
      ..lineTo(c.dx - half, c.dy)
      ..close();
    if (outgoing) {
      canvas.drawPath(diamond, Paint()..color = scheme.surface);
      canvas.drawPath(diamond, stroke);
    } else {
      canvas.drawPath(diamond, fill);
    }
    if (selected || hovered) {
      final outer = Path()
        ..moveTo(c.dx, c.dy - half - 3)
        ..lineTo(c.dx + half + 3, c.dy)
        ..lineTo(c.dx, c.dy + half + 3)
        ..lineTo(c.dx - half - 3, c.dy)
        ..close();
      canvas.drawPath(outer, ring);
    }
    final label = glyph.label;
    if (label != null) {
      _text(
        canvas,
        label,
        Offset(c.dx + half + 4, c.dy - 7),
        TextStyle(color: scheme.onSurface, fontSize: 11),
        260,
      );
    }
  }

  void _text(
    Canvas canvas,
    String text,
    Offset offset,
    TextStyle style,
    double maxWidth,
  ) {
    if (maxWidth < 14) return;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: textDirection,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
