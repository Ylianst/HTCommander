/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License").
See http://www.apache.org/licenses/LICENSE-2.0
*/

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../aprs/weather_data.dart';
import '../callsign/callsign_record.dart';
import '../l10n/app_localizations.dart';
import '../l10n/repeaterbook_messages.dart';
import '../radio/radio_models.dart';
import '../radio/repeaterbook_client.dart';
import '../services/data_broker.dart';
import '../services/data_broker_client.dart';
import '../utils/channel_colors.dart';
import '../widgets/callsign_license_line.dart';
import 'channel_context_menu.dart';
import 'channel_details_dialog.dart';
import 'dialog_utils.dart';

/// Colour matrix that inverts luminance (matching the APRS map tab) to turn the
/// light OpenStreetMap tiles into a dark-themed map. Coloured markers are drawn
/// above the filtered tile layer so they keep their own colours.
const ColorFilter _darkMapTileFilter = ColorFilter.matrix(<double>[
  -0.2126, -0.7152, -0.0722, 0, 255, //
  -0.2126, -0.7152, -0.0722, 0, 255, //
  -0.2126, -0.7152, -0.0722, 0, 255, //
  0, 0, 0, 1, 0, //
]);

/// Opens the "RepeaterBook" dialog. Search results appear on the left; the
/// radio's channel slots are on the right. The user drags a repeater onto a
/// slot (or selects both and presses the move button); nothing is written to
/// the radio until OK is pressed.
Future<void> showRepeaterBookDialog(
  BuildContext context, {
  required String token,
  required int deviceId,
  String? radioName,
  required List<RadioChannelInfo> radioChannels,
  double? currentLat,
  double? currentLon,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => RepeaterBookDialog(
      token: token,
      deviceId: deviceId,
      radioName: radioName,
      radioChannels: radioChannels,
      currentLat: currentLat,
      currentLon: currentLon,
    ),
  );
}

/// A search result mapped to a channel, with its distance from the operator.
class _ResultChannel {
  final RadioChannelInfo channel;
  final RepeaterBookResult source;
  final double? distanceKm;
  _ResultChannel(this.channel, this.source, this.distanceKm);
}

class RepeaterBookDialog extends StatefulWidget {
  final String token;
  final int deviceId;
  final String? radioName;
  final List<RadioChannelInfo> radioChannels;
  final double? currentLat;
  final double? currentLon;

  const RepeaterBookDialog({
    super.key,
    required this.token,
    required this.deviceId,
    this.radioName,
    required this.radioChannels,
    this.currentLat,
    this.currentLon,
  });

  @override
  State<RepeaterBookDialog> createState() => _RepeaterBookDialogState();
}

class _RepeaterBookDialogState extends State<RepeaterBookDialog> {
  static const double _tileWidth = 156;
  static const double _tileHeight = 52;
  static const double _dragHandleWidth = 40;
  static const double _infoButtonWidth = 44;
  static const double _minWidthForInfoButton = 210;
  static const double _slotMinTextWidth = 110;

  final DataBrokerClient _broker = DataBrokerClient();

  String _country = 'United States';
  String _state = '';
  String _city = '';
  bool _searching = false;
  String _status = '';
  bool _statusIsError = false;

  /// Mapped, open/on-air search results (the left column).
  List<_ResultChannel> _results = const [];

  /// Radio slots sorted by channel id (the right column).
  late final List<RadioChannelInfo> _slots;

  /// Pending assignments: slot channel id -> repeater channel to write.
  final Map<int, RadioChannelInfo> _staged = <int, RadioChannelInfo>{};

  int? _selectedResultIndex;
  int? _selectedSlotId;

  /// When true the results area is replaced by a map of the search results.
  bool _showMap = false;
  final MapController _mapController = MapController();

  RepeaterBookClient? _client;

  /// Offline callsign-database records by repeater callsign (null = unknown),
  /// filled lazily when a station is selected on the map.
  final Map<String, CallsignRecord?> _licenseCache = {};
  final Set<String> _licensePending = {};

  /// Returns the cached license record for [callsign], starting a lookup (and
  /// rebuilding when it completes) the first time it is requested.
  CallsignRecord? _licenseFor(String callsign) {
    final key = callsign.trim().toUpperCase();
    if (key.isEmpty) return null;
    if (_licenseCache.containsKey(key)) return _licenseCache[key];
    if (_licensePending.add(key)) {
      lookupCallsignRecord(key).then((rec) {
        _licensePending.remove(key);
        if (!mounted) return;
        setState(() => _licenseCache[key] = rec);
      });
    }
    return null;
  }

  // Tunable bands reported by the radio (READ_FREQ_RANGE), each in MHz with a
  // modulation flag (0=FM, 1=AM, 2=DMR). Empty until the radio reports them, in
  // which case the built-in FM VHF/UHF limits are used instead.
  List<({double lowMhz, double highMhz, int mod})> _radioBands = const [];

  @override
  void initState() {
    super.initState();
    _slots = List<RadioChannelInfo>.from(widget.radioChannels)
      ..sort((a, b) => a.channelId.compareTo(b.channelId));

    // Restore the last-used search so reopening the dialog is pre-filled.
    _country =
        DataBroker.getValue<String>(
          0,
          'RepeaterBookCountry',
          'United States',
        ) ??
        'United States';
    _state = DataBroker.getValue<String>(0, 'RepeaterBookState', '') ?? '';
    _city = DataBroker.getValue<String>(0, 'RepeaterBookCity', '') ?? '';
    _showMap =
        DataBroker.getValue<bool>(0, 'RepeaterBookMapView', true) ?? true;

    // Track the radio's tunable frequency bands to gate unsupported repeaters.
    _loadFreqRanges();
    _broker.subscribe(
      deviceId: widget.deviceId,
      name: 'FreqRanges',
      callback: _onFreqRangesChanged,
    );
  }

  @override
  void dispose() {
    _client?.close();
    _mapController.dispose();
    _broker.dispose();
    super.dispose();
  }

  bool get _hasLocation =>
      widget.currentLat != null && widget.currentLon != null;

  // --- Search ----------------------------------------------------------------

  Future<void> _search() async {
    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    final country = _country.trim();
    final state = _state.trim();
    final city = _city.trim();

    // export.php needs a state (or city) to narrow the query; guide the user.
    if (RepeaterBookClient.resolveStateId(state).isEmpty &&
        city.isEmpty &&
        (country == 'United States' ||
            country == 'Canada' ||
            country == 'Mexico')) {
      setState(() {
        _status = l10n.rpbEnterStateOrCity;
        _statusIsError = true;
      });
      return;
    }

    // The radio is analog-only, so the search is fixed to FM analog.
    final query = RepeaterBookQuery(
      service: RepeaterBookService.amateur,
      country: country,
      state: state,
      city: city,
      mode: 'analog',
    );

    // Remember the inputs so the dialog is pre-filled next time.
    DataBroker.dispatch(
      deviceId: 0,
      name: 'RepeaterBookCountry',
      data: country,
    );
    DataBroker.dispatch(deviceId: 0, name: 'RepeaterBookState', data: state);
    DataBroker.dispatch(deviceId: 0, name: 'RepeaterBookCity', data: city);

    setState(() {
      _searching = true;
      _status = l10n.rpbSearchProgress;
      _statusIsError = false;
      _results = const [];
    });

    _client ??= RepeaterBookClient();
    try {
      final raw = await _client!.search(query, widget.token);
      if (!mounted) return;

      final mapped = <_ResultChannel>[];
      for (final r in raw) {
        // Only open, on-air repeaters (hide closed/private/off-air).
        if (!r.isOpenAndOnAir) continue;
        final ch = RepeaterBookClient.toRadioChannelInfo(r);
        if (ch == null) continue;
        double? dist;
        if (_hasLocation && r.latitude != null && r.longitude != null) {
          dist = RepeaterBookClient.distanceKm(
            widget.currentLat!,
            widget.currentLon!,
            r.latitude!,
            r.longitude!,
          );
        }
        mapped.add(_ResultChannel(ch, r, dist));
      }

      if (_hasLocation) {
        mapped.sort(
          (a, b) => (a.distanceKm ?? double.infinity).compareTo(
            b.distanceKm ?? double.infinity,
          ),
        );
      }

      setState(() {
        _results = mapped;
        _searching = false;
        _selectedResultIndex = null;
        _status = mapped.isEmpty ? l10n.rpbNoResults : '';
        _statusIsError = false;
      });

      // Reframe the map on the new results when it is the active view.
      if (_showMap) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _fitMapToResults());
      }
    } on RepeaterBookException catch (e) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _status = repeaterBookErrorMessage(l10n, e);
        _statusIsError = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _status = l10n.rpbSearchFailed(e.toString());
        _statusIsError = true;
      });
    }
  }

  // --- Assign / write --------------------------------------------------------

  void _assign(RadioChannelInfo repeater, int slotId) {
    if (!_isChannelSupported(repeater)) return;
    setState(() {
      _staged[slotId] = repeater;
      _selectedSlotId = slotId;
    });
  }

  void _moveSelected() {
    final idx = _selectedResultIndex;
    final slotId = _selectedSlotId;
    if (idx == null || slotId == null) return;
    if (idx < 0 || idx >= _results.length) return;
    _assign(_results[idx].channel, slotId);
  }

  void _clearStaged(int slotId) {
    setState(() => _staged.remove(slotId));
  }

  // --- Radio frequency-range support ----------------------------------------

  void _onFreqRangesChanged(int deviceId, String name, Object? data) {
    if (!mounted) return;
    setState(() => _radioBands = _parseBands(data));
  }

  void _loadFreqRanges() {
    _radioBands = _parseBands(
      _broker.getValue<Object?>(widget.deviceId, 'FreqRanges', null),
    );
  }

  /// Normalizes the broker's `FreqRanges` value (a list of
  /// `{lowHz, highHz, mod}` maps) into MHz bands.
  List<({double lowMhz, double highMhz, int mod})> _parseBands(Object? data) {
    if (data is! List) return const [];
    final bands = <({double lowMhz, double highMhz, int mod})>[];
    for (final e in data) {
      if (e is Map) {
        final low = (e['lowHz'] as num?)?.toDouble();
        final high = (e['highHz'] as num?)?.toDouble();
        final mod = (e['mod'] as num?)?.toInt() ?? 0;
        if (low != null && high != null) {
          bands.add((lowMhz: low / 1000000, highMhz: high / 1000000, mod: mod));
        }
      }
    }
    return bands;
  }

  /// True when [mhz] falls in an FM-capable band (FM or DMR, never AM airband).
  /// Falls back to the built-in VHF/UHF limits until the radio reports bands.
  bool _isFreqSupportedMhz(double mhz) {
    if (_radioBands.isNotEmpty) {
      for (final b in _radioBands) {
        if (b.mod == 1) continue; // AM airband — not usable for FM repeaters
        if (mhz >= b.lowMhz && mhz <= b.highMhz) return true;
      }
      return false;
    }
    if (mhz >= 136 && mhz <= 174) return true;
    if (mhz >= 300 && mhz <= 550) return true;
    return false;
  }

  /// True when both the repeater's output (RX) and input (TX) frequencies are
  /// within the radio's supported ranges.
  bool _isChannelSupported(RadioChannelInfo ch) {
    final rxOk = ch.rxFreq > 0 && _isFreqSupportedMhz(ch.rxFreq / 1000000);
    final txOk = ch.txFreq == 0 || _isFreqSupportedMhz(ch.txFreq / 1000000);
    return rxOk && txOk;
  }

  void _onOk() {
    // Write every staged channel to the radio, re-targeted to its slot id.
    for (final entry in _staged.entries) {
      final channel = entry.value.copyWith(channelId: entry.key);
      _broker.dispatch(
        deviceId: widget.deviceId,
        name: 'WriteChannel',
        data: channel,
        store: false,
      );
    }
    Navigator.of(context).pop();
  }

  String _slotLabel(RadioChannelInfo slot) {
    final channel = _staged[slot.channelId] ?? slot;
    if (channel.name.isNotEmpty && channel.isConfigured) return channel.name;
    return 'Ch ${slot.channelId + 1}';
  }

  /// Formats a distance in kilometres using miles or km, following the OS
  /// regional setting (same detection as the APRS weather feature).
  String _formatDistance(double km) => WeatherData.systemUsesMetric
      ? '${km.toStringAsFixed(0)} km'
      : '${(km / 1.609344).toStringAsFixed(0)} mi';

  /// Secondary text for the map info card (the frequency is shown separately).
  String? _resultSubtitle(_ResultChannel rc) {
    final parts = <String>[];
    if (rc.distanceKm != null) parts.add(_formatDistance(rc.distanceKm!));
    if (rc.source.pl.isNotEmpty) parts.add('PL ${rc.source.pl}');
    if (rc.source.nearestCity.isNotEmpty && parts.length < 2) {
      parts.add(rc.source.nearestCity);
    }
    return parts.isEmpty ? null : parts.join('  •  ');
  }

  // --- UI --------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radio = widget.radioName;
    final title = (radio != null && radio.isNotEmpty)
        ? 'RepeaterBook — $radio'
        : 'RepeaterBook';

    // In map mode the dialog fills the whole application so the map is as big
    // as possible. On small (compact) displays the list view also fills the
    // application so the channel tiles aren't squeezed; wide displays keep the
    // fixed dialog size.
    final media = MediaQuery.of(context).size;
    final compact = media.width < 600;
    final fillScreen = _showMap || compact;

    return AlertDialog(
      insetPadding: fillScreen
          ? const EdgeInsets.all(8)
          : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      // Map mode drops the title bar to give the map more room; the map/list
      // toggle moves into the search header instead.
      title: _showMap
          ? null
          : Row(
              children: [
                Expanded(child: Text(title, overflow: TextOverflow.ellipsis)),
                _buildToggleButton(),
              ],
            ),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      content: SizedBox(
        // Fill the window in map mode and on compact displays (minus the
        // dialog's inset/content padding) so the content is as large as the
        // application allows.
        width: fillScreen ? media.width - 48 : 660,
        height: fillScreen ? media.height - 40 : 560,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSearchHeader(),
            const SizedBox(height: 8),
            if (_status.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  _status,
                  style: TextStyle(
                    fontSize: 12,
                    color: _statusIsError
                        ? scheme.error
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            Expanded(
              child: _showMap
                  ? _buildMapView(compact)
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _buildResultsColumn()),
                        _buildMoveButtons(),
                        Expanded(child: _buildRadioColumn()),
                      ],
                    ),
            ),
            const SizedBox(height: 8),
            _buildBottomBar(compact),
          ],
        ),
      ),
    );
  }

  /// The bottom action bar: the RepeaterBook attribution link on the left and
  /// the Cancel / Write buttons on the right. Sharing one row leaves the map
  /// as much vertical space as possible.
  Widget _buildBottomBar(bool compact) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              onTap: () => launchUrl(
                Uri.parse('https://www.repeaterbook.com'),
                mode: LaunchMode.externalApplication,
              ),
              child: Text(
                l10n.rpbCourtesy,
                style: DialogStyles.linkStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: DialogStyles.secondaryButtonStyle(context),
          child: Text(l10n.commonCancel),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          onPressed: _staged.isEmpty ? null : _onOk,
          style: DialogStyles.primaryButtonStyle(context),
          child: Text(l10n.rpbWriteCount(_staged.length)),
        ),
      ],
    );
  }

  /// The map layout with the radio's channels alongside it: to the right on a
  /// wide window, or as a 3-wide grid under the map on a narrow (mobile) one.
  Widget _buildMapView(bool compact) {
    final map = _buildMap();
    final channels = _buildMapRadioChannels(compact);
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: map),
          const SizedBox(height: 8),
          SizedBox(height: 148, child: channels),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: map),
        const SizedBox(width: 8),
        SizedBox(width: 200, child: channels),
      ],
    );
  }

  /// The radio's channels shown next to the map. Reuses the vertical slot list
  /// when wide, and a compact 3-wide grid when narrow. Both are drag targets.
  Widget _buildMapRadioChannels(bool compact) {
    final l10n = AppLocalizations.of(context);
    if (!compact) return _buildRadioColumn();
    // Compact: drop the header to give the channel grid all the space.
    if (_slots.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            l10n.rpbConnectRadioHelp,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    return Material(
      type: MaterialType.transparency,
      child: GridView.builder(
        padding: const EdgeInsets.symmetric(vertical: 4),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisExtent: _tileHeight,
          crossAxisSpacing: 6,
          mainAxisSpacing: 6,
        ),
        itemCount: _slots.length,
        itemBuilder: (context, i) => _buildSlotTile(_slots[i]),
      ),
    );
  }

  Widget _buildSearchHeader() {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        SizedBox(
          height: 40,
          child: ElevatedButton.icon(
            onPressed: _searching ? null : _openSearchParams,
            style: DialogStyles.primaryButtonStyle(context),
            icon: _searching
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.search, size: 18),
            label: Text(l10n.rpbSearchButton),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            _criteriaSummary(),
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        // In map mode the map/list toggle lives here (top-right) since the
        // dialog title bar is hidden.
        if (_showMap) _buildToggleButton(),
      ],
    );
  }

  Widget _buildToggleButton() {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      tooltip: _showMap ? l10n.rpbToggleList : l10n.rpbToggleMap,
      icon: Icon(_showMap ? Icons.view_list_outlined : Icons.map_outlined),
      onPressed: _toggleMap,
    );
  }

  String _criteriaSummary() {
    final l10n = AppLocalizations.of(context);
    final parts = <String>[
      if (_country.trim().isNotEmpty) _country.trim(),
      if (_state.trim().isNotEmpty) _state.trim(),
      if (_city.trim().isNotEmpty) _city.trim(),
    ];
    return parts.isEmpty ? l10n.rpbChooseArea : parts.join('  •  ');
  }

  Future<void> _openSearchParams() async {
    final result =
        await showDialog<({String country, String state, String city})>(
          context: context,
          builder: (context) => _SearchParamsDialog(
            country: _country,
            state: _state,
            city: _city,
          ),
        );
    if (result == null || !mounted) return;
    setState(() {
      _country = result.country;
      _state = result.state;
      _city = result.city;
    });
    await _search();
  }

  // --- Map -------------------------------------------------------------------

  void _toggleMap() {
    setState(() => _showMap = !_showMap);
    // Remember the view so it is restored the next time the dialog (or app)
    // opens, even if the dialog is cancelled.
    DataBroker.dispatch(
      deviceId: 0,
      name: 'RepeaterBookMapView',
      data: _showMap,
    );
    // The map is (re)built with an initial camera fit, but refit once it has a
    // size in case results changed while it was hidden.
    if (_showMap) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fitMapToResults());
    }
  }

  /// The map points for the current results that carry coordinates.
  List<LatLng> get _resultPoints {
    final points = <LatLng>[];
    for (final rc in _results) {
      final lat = rc.source.latitude;
      final lon = rc.source.longitude;
      if (lat != null && lon != null) points.add(LatLng(lat, lon));
    }
    return points;
  }

  /// A camera that frames every mapped result, or null when there are none.
  CameraFit? _resultsCameraFit() {
    final points = _resultPoints;
    if (points.isEmpty) return null;
    return CameraFit.bounds(
      bounds: LatLngBounds.fromPoints(points),
      // Reserve extra room at the bottom for the station info bar so no marker
      // ends up hidden behind it.
      padding: const EdgeInsets.only(left: 48, top: 48, right: 48, bottom: 120),
      maxZoom: 13,
    );
  }

  void _fitMapToResults() {
    final fit = _resultsCameraFit();
    if (fit == null) return;
    _mapController.fitCamera(fit);
  }

  /// Force the map to always stay north-up. Even though the rotate gesture is
  /// disabled, other paths (keyboard/cursor rotation, restored state) can leave
  /// the camera tilted with no UI to correct it. Snap any residual rotation
  /// back to zero after the current frame to avoid re-entrancy with the
  /// in-progress position change. Mirrors the APRS map tab.
  void _onMapPositionChanged(MapCamera camera, bool hasGesture) {
    if (camera.rotation != 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_mapController.camera.rotation != 0) {
          _mapController.rotate(0);
        }
      });
    }
  }

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    if (currentZoom < 18) {
      _mapController.move(_mapController.camera.center, currentZoom + 1);
    }
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    if (currentZoom > 2) {
      _mapController.move(_mapController.camera.center, currentZoom - 1);
    }
  }

  Widget _buildZoomButton(String label, VoidCallback onPressed) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 32,
      height: 32,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: scheme.surface,
          foregroundColor: scheme.onSurface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildMap() {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    // Station locations with at least one radio-tunable channel. A station can
    // appear as several results (one per channel); its pin is red when any of
    // them is supported, grey when none are.
    final supportedPoints = <String>{};
    for (final rc in _results) {
      final lat = rc.source.latitude;
      final lon = rc.source.longitude;
      if (lat == null || lon == null) continue;
      if (_isChannelSupported(rc.channel)) supportedPoints.add('$lat,$lon');
    }

    final markers = <Marker>[];
    for (int i = 0; i < _results.length; i++) {
      final r = _results[i].source;
      final lat = r.latitude;
      final lon = r.longitude;
      if (lat == null || lon == null) continue;
      final selected = _selectedResultIndex == i;
      final supported = supportedPoints.contains('$lat,$lon');
      markers.add(
        Marker(
          point: LatLng(lat, lon),
          width: 40,
          height: 40,
          alignment: Alignment.topCenter,
          child: GestureDetector(
            onTap: () => setState(() => _selectedResultIndex = i),
            // Match the APRS map's large, icon-less station markers: a location
            // pin whose tip marks the exact position. Grey marks a station with
            // no channel the radio can tune.
            child: Icon(
              Icons.location_pin,
              size: selected ? 40 : 30,
              color: selected
                  ? scheme.primary
                  : (supported ? Colors.red : Colors.grey),
              shadows: const [Shadow(blurRadius: 2, color: Colors.black45)],
            ),
          ),
        ),
      );
    }

    // Fall back to the operator's location, then a world view, when no result
    // has coordinates yet.
    final initialCenter = _resultPoints.isNotEmpty
        ? _resultPoints.first
        : (_hasLocation
              ? LatLng(widget.currentLat!, widget.currentLon!)
              : const LatLng(20, 0));

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: initialCenter,
              initialZoom: _resultPoints.isEmpty ? 2 : 10,
              initialCameraFit: _resultsCameraFit(),
              // Keep the map permanently north-up: allow all touch gestures
              // except rotation (e.g. two-finger twist on a touch screen),
              // matching the APRS map tab.
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              onPositionChanged: _onMapPositionChanged,
              onTap: (_, _) => setState(() => _selectedResultIndex = null),
            ),
            children: [
              // In dark mode the light tiles are run through an inverting filter
              // so the map matches the theme (matching the APRS map tab).
              Builder(
                builder: (context) {
                  final Widget tiles = TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.meshcentral.htcommander',
                  );
                  if (Theme.of(context).brightness == Brightness.dark) {
                    return ColorFiltered(
                      colorFilter: _darkMapTileFilter,
                      child: tiles,
                    );
                  }
                  return tiles;
                },
              ),
              MarkerLayer(markers: markers),
            ],
          ),
          // Zoom buttons overlay (top-left), matching the APRS map.
          Positioned(
            left: 10,
            top: 10,
            child: Column(
              children: [
                _buildZoomButton('+', _zoomIn),
                const SizedBox(height: 4),
                _buildZoomButton('−', _zoomOut),
              ],
            ),
          ),
          if (markers.isEmpty)
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: scheme.surface.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _searching ? l10n.rpbSearchProgress : l10n.rpbSearchMapHint,
                  style: TextStyle(color: scheme.onSurface),
                ),
              ),
            ),
          if (_selectedResultIndex != null &&
              _selectedResultIndex! < _results.length)
            _buildMapInfoCard(_results[_selectedResultIndex!]),
        ],
      ),
    );
  }

  /// A small banner shown over the map naming the tapped station.
  Widget _buildMapInfoCard(_ResultChannel rc) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final compact = MediaQuery.of(context).size.width < 600;
    final channel = rc.channel;
    final name = channel.name.isNotEmpty ? channel.name : rc.source.callsign;
    final freq = channel.rxFreq > 0
        ? '${(channel.rxFreq / 1000000).toStringAsFixed(3)} MHz'
        : null;
    final subtitle = _resultSubtitle(rc);
    final license = _licenseFor(rc.source.callsign);
    final gradeText = licenseGradeText(license);
    final licenseLine = buildLicenseLine(context, license);
    return Positioned(
      left: 8,
      right: 8,
      bottom: 8,
      child: Card(
        margin: EdgeInsets.zero,
        color: scheme.surface.withValues(alpha: 0.95),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
          child: Row(
            children: [
              _buildInfoCardChannel(rc),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          name.isEmpty ? l10n.rpbRepeater : name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (gradeText != null) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              gradeText,
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (freq != null || subtitle != null)
                      Text(
                        [?freq, ?subtitle].join('  •  '),
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ?licenseLine,
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.importChannelDetails,
                icon: const Icon(Icons.info_outline, size: 20),
                onPressed: () => showChannelDetailsDialog(
                  context,
                  channel: rc.channel,
                  callsign: rc.source.callsign,
                ),
              ),
              // On a narrow screen, tapping the map closes the bar, so the
              // explicit close button is redundant.
              if (!compact)
                IconButton(
                  tooltip: l10n.commonClose,
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => setState(() => _selectedResultIndex = null),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The draggable golden channel rectangle on the left of the map info card.
  /// Dragging it onto a radio slot stages this repeater for writing, matching
  /// the channel blocks shown in the radio tab.
  Widget _buildInfoCardChannel(_ResultChannel rc) {
    final channel = rc.channel;
    final palette = ChannelPalette.of(context);
    final label = channel.name.isNotEmpty ? channel.name : 'RPT';
    Widget tile({bool dragging = false}) => _channelTile(
      label: label,
      freqHz: channel.rxFreq,
      background: dragging ? palette.selected : palette.base,
      highlight: dragging,
      width: _tileWidth,
    );
    // Unsupported repeaters are greyed out and not draggable from the map card.
    if (!_isChannelSupported(channel)) {
      return Opacity(opacity: 0.4, child: tile());
    }
    return Draggable<RadioChannelInfo>(
      data: channel,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: Material(
        color: Colors.transparent,
        child: Opacity(opacity: 0.9, child: tile(dragging: true)),
      ),
      childWhenDragging: Opacity(opacity: 0.4, child: tile()),
      child: tile(),
    );
  }

  Widget _buildResultsColumn() {
    final l10n = AppLocalizations.of(context);
    return _buildColumnFrame(
      header: l10n.rpbResultsHeader(_results.length),
      child: _results.isEmpty
          ? Center(
              child: Text(
                _searching ? '' : l10n.rpbSearchListHint,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < _results.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _buildResultTile(i, _results[i]),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildRadioColumn() {
    final l10n = AppLocalizations.of(context);
    return _buildColumnFrame(
      header: l10n.importRadioChannelsHeader(_slots.length),
      child: _slots.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  l10n.rpbConnectRadioHelp,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final slot in _slots)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _buildSlotTile(slot),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildColumnFrame({required String header, required Widget child}) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(4)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(3),
              ),
            ),
            child: Text(
              header,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            // Give the tiles a Material to paint their ink on.
            child: Material(type: MaterialType.transparency, child: child),
          ),
        ],
      ),
    );
  }

  Widget _buildMoveButtons() {
    final canMove = _selectedResultIndex != null && _selectedSlotId != null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            tooltip: AppLocalizations.of(context).rpbAssign,
            icon: const Icon(Icons.arrow_forward),
            onPressed: canMove ? _moveSelected : null,
            style: IconButton.styleFrom(
              backgroundColor: canMove
                  ? Theme.of(context).colorScheme.primaryContainer
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultTile(int index, _ResultChannel rc) {
    final channel = rc.channel;
    final selected = _selectedResultIndex == index;
    final palette = ChannelPalette.of(context);
    final label = channel.name.isNotEmpty ? channel.name : 'RPT';
    final distance = rc.distanceKm != null
        ? _formatDistance(rc.distanceKm!)
        : null;
    final supported = _isChannelSupported(channel);

    // The info button only appears when the tile is wide enough to leave the
    // text readable; the long-press / right-click menu always offers Details.
    return LayoutBuilder(
      builder: (context, constraints) {
        final showInfo = constraints.maxWidth >= _minWidthForInfoButton;
        final leftInset = supported ? _dragHandleWidth : 0.0;
        final rightInset = showInfo ? _infoButtonWidth : 6.0;

        final tile = _channelTile(
          label: label,
          freqHz: channel.rxFreq,
          freqSuffix: distance,
          background: selected ? palette.selected : palette.base,
          highlight: selected,
          leftInset: leftInset,
          textRightInset: rightInset,
          onTap: supported
              ? () => setState(() => _selectedResultIndex = index)
              : null,
          onContextMenu: (pos) => showChannelContextMenu(
            context: context,
            globalPosition: pos,
            channel: channel,
            onDetails: () => showChannelDetailsDialog(
              context,
              channel: channel,
              callsign: rc.source.callsign,
            ),
          ),
        );

        final withInfo = Stack(
          children: [
            tile,
            if (showInfo)
              _infoButton(
                palette,
                () => showChannelDetailsDialog(
                  context,
                  channel: channel,
                  callsign: rc.source.callsign,
                ),
              ),
          ],
        );

        // Repeaters outside the radio's tunable ranges are greyed out and
        // cannot be selected or dragged onto a slot.
        if (!supported) {
          return Opacity(
            opacity: 0.4,
            child: Tooltip(
              message: "Outside the radio's supported frequency ranges",
              child: withInfo,
            ),
          );
        }

        final feedback = Material(
          color: Colors.transparent,
          child: Opacity(
            opacity: 0.9,
            child: _channelTile(
              label: label,
              freqHz: channel.rxFreq,
              freqSuffix: distance,
              background: palette.selected,
              highlight: true,
              width: _tileWidth,
            ),
          ),
        );

        return _wrapDraggableTile(
          channel: channel,
          tile: withInfo,
          feedback: feedback,
          palette: palette,
        );
      },
    );
  }

  /// A plain [Draggable] tile swallows vertical swipes, so the results list
  /// can't be scrolled by dragging over the repeaters (a problem on any touch
  /// screen, including touch-enabled desktops). We keep the tile body
  /// scrollable/tappable and expose a dedicated drag handle, filling the left
  /// edge of the tile, as the only drag source.
  Widget _wrapDraggableTile({
    required RadioChannelInfo channel,
    required Widget tile,
    required Widget feedback,
    required ChannelPalette palette,
  }) {
    return Stack(
      children: [
        tile,
        Positioned(
          top: 0,
          left: 0,
          bottom: 0,
          width: _dragHandleWidth,
          child: Draggable<RadioChannelInfo>(
            data: channel,
            dragAnchorStrategy: pointerDragAnchorStrategy,
            feedback: feedback,
            child: MouseRegion(
              cursor: SystemMouseCursors.grab,
              child: Tooltip(
                message: AppLocalizations.of(context).rpbDragToRadioChannel,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: palette.onChannel.withValues(alpha: 0.14),
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(3),
                    ),
                  ),
                  child: Icon(
                    Icons.drag_indicator,
                    size: 28,
                    color: palette.onChannel,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Full-height, touch-sized Details button pinned to the right edge of a tile
  /// ([offset] shifts it left to make room for another button).
  Widget _infoButton(
    ChannelPalette palette,
    VoidCallback onPressed, {
    double offset = 0,
  }) {
    return Positioned(
      top: 0,
      right: offset,
      bottom: 0,
      width: _infoButtonWidth,
      child: IconButton(
        tooltip: AppLocalizations.of(context).importChannelDetails,
        padding: EdgeInsets.zero,
        iconSize: 24,
        icon: Icon(Icons.info_outline, color: palette.onChannel),
        onPressed: onPressed,
      ),
    );
  }

  Widget _buildSlotTile(RadioChannelInfo slot) {
    final staged = _staged[slot.channelId];
    final isStaged = staged != null;
    final selected = _selectedSlotId == slot.channelId;
    final channel = staged ?? slot;
    final detailsChannel = isStaged
        ? channel.copyWith(channelId: slot.channelId)
        : slot;
    final detailsTitle = isStaged ? 'Pending: ${_slotLabel(slot)}' : null;

    return DragTarget<RadioChannelInfo>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) => _assign(details.data, slot.channelId),
      builder: (context, candidate, rejected) {
        final hovering = candidate.isNotEmpty;
        final palette = ChannelPalette.of(context);
        return LayoutBuilder(
          builder: (context, constraints) {
            final buttons = isStaged ? 2 : 1;
            final showButtons =
                constraints.maxWidth >=
                _slotMinTextWidth + buttons * _infoButtonWidth;
            void showDetails() => showChannelDetailsDialog(
              context,
              channel: detailsChannel,
              title: detailsTitle,
            );
            final tile = _channelTile(
              label: _slotLabel(slot),
              freqHz: channel.rxFreq,
              background: isStaged
                  ? palette.pending
                  : (selected || hovering ? palette.selected : palette.base),
              highlight: selected || hovering || isStaged,
              textRightInset: showButtons ? buttons * _infoButtonWidth : 30,
              onTap: () => setState(() => _selectedSlotId = slot.channelId),
              // Without room for the big buttons, fall back to the small
              // clear icon so a staged channel can still be cleared.
              onClear: isStaged && !showButtons
                  ? () => _clearStaged(slot.channelId)
                  : null,
              onContextMenu: (pos) => showChannelContextMenu(
                context: context,
                globalPosition: pos,
                channel: detailsChannel,
                onDetails: showDetails,
                onPaste: (pasted) => _assign(pasted, slot.channelId),
                onClear: isStaged ? () => _clearStaged(slot.channelId) : null,
              ),
            );
            if (!showButtons) return tile;
            return Stack(
              children: [
                tile,
                if (isStaged)
                  Positioned(
                    top: 0,
                    right: 0,
                    bottom: 0,
                    width: _infoButtonWidth,
                    child: IconButton(
                      tooltip: AppLocalizations.of(context).importClearTooltip,
                      padding: EdgeInsets.zero,
                      iconSize: 24,
                      icon: Icon(
                        Icons.cancel_outlined,
                        color: palette.onChannel,
                      ),
                      onPressed: () => _clearStaged(slot.channelId),
                    ),
                  ),
                _infoButton(
                  palette,
                  showDetails,
                  offset: isStaged ? _infoButtonWidth : 0,
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _channelTile({
    required String label,
    required int freqHz,
    required Color background,
    bool highlight = false,
    bool showFreq = true,
    String? freqSuffix,
    double? width,
    double leftInset = 0,
    double textRightInset = 30,
    VoidCallback? onTap,
    VoidCallback? onClear,
    void Function(Offset globalPosition)? onContextMenu,
  }) {
    final freq = showFreq && freqHz > 0
        ? [
            '${(freqHz / 1000000).toStringAsFixed(3)} MHz',
            ?freqSuffix,
          ].join('  •  ')
        : null;
    final palette = ChannelPalette.of(context);
    return GestureDetector(
      onTap: onTap,
      onSecondaryTapDown: onContextMenu == null
          ? null
          : (d) => onContextMenu(d.globalPosition),
      onLongPressStart: onContextMenu == null
          ? null
          : (d) => onContextMenu(d.globalPosition),
      child: Container(
        width: width,
        height: _tileHeight,
        padding: EdgeInsets.fromLTRB(6 + leftInset, 2, 6, 2),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(
            color: highlight ? palette.borderHighlight : palette.border,
            width: highlight ? 1.5 : 0.5,
          ),
        ),
        child: Stack(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(right: textRightInset),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: palette.onChannel,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (freq != null)
                    Padding(
                      padding: EdgeInsets.only(right: textRightInset),
                      child: Text(
                        freq,
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.onChannelSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
            if (onClear != null)
              Positioned(
                top: -6,
                right: -6,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  iconSize: 16,
                  tooltip: AppLocalizations.of(context).importClearTooltip,
                  icon: Icon(Icons.cancel, color: palette.onChannel),
                  onPressed: onClear,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Modal that collects the RepeaterBook search area (country / state / city).
/// Stacked vertically so it stays usable on a phone. Returns the values on OK,
/// or null on Cancel.
class _SearchParamsDialog extends StatefulWidget {
  final String country;
  final String state;
  final String city;

  const _SearchParamsDialog({
    required this.country,
    required this.state,
    required this.city,
  });

  @override
  State<_SearchParamsDialog> createState() => _SearchParamsDialogState();
}

class _SearchParamsDialogState extends State<_SearchParamsDialog> {
  static const _countries = ['United States', 'Canada', 'Mexico', 'Other'];

  late final TextEditingController _stateController;
  late final TextEditingController _cityController;
  late final TextEditingController _otherCountryController;

  String _country = 'United States';
  String? _error;

  @override
  void initState() {
    super.initState();
    _stateController = TextEditingController(text: widget.state);
    _cityController = TextEditingController(text: widget.city);
    _otherCountryController = TextEditingController();
    if (_countries.contains(widget.country)) {
      _country = widget.country;
    } else if (widget.country.isNotEmpty) {
      _country = 'Other';
      _otherCountryController.text = widget.country;
    }
  }

  @override
  void dispose() {
    _stateController.dispose();
    _cityController.dispose();
    _otherCountryController.dispose();
    super.dispose();
  }

  void _onOk() {
    final l10n = AppLocalizations.of(context);
    final isOther = _country == 'Other';
    final country = isOther ? _otherCountryController.text.trim() : _country;
    final state = isOther ? '' : _stateController.text.trim();
    final city = _cityController.text.trim();
    final isNa =
        country == 'United States' ||
        country == 'Canada' ||
        country == 'Mexico';

    if (country.isEmpty) {
      setState(() => _error = l10n.rpbEnterCountry);
      return;
    }
    if (isNa &&
        RepeaterBookClient.resolveStateId(state).isEmpty &&
        city.isEmpty) {
      setState(() => _error = l10n.rpbEnterStateOrCity);
      return;
    }
    Navigator.of(context).pop((country: country, state: state, city: city));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isOther = _country == 'Other';
    return AlertDialog(
      title: Text(l10n.rpbSearchTitle),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _country,
              isExpanded: true,
              decoration: DialogStyles.inputDecoration(
                context,
                labelText: l10n.rpbCountry,
              ),
              items: [
                for (final c in _countries)
                  DropdownMenuItem(
                    value: c,
                    child: Text(c == 'Other' ? l10n.rpbOtherCountry : c),
                  ),
              ],
              onChanged: (v) => setState(() {
                _country = v ?? 'United States';
                _error = null;
              }),
            ),
            const SizedBox(height: 12),
            if (isOther)
              TextField(
                controller: _otherCountryController,
                decoration: DialogStyles.inputDecoration(
                  context,
                  labelText: l10n.rpbCountryName,
                  hintText: l10n.rpbCountryExample,
                ),
              )
            else
              TextField(
                controller: _stateController,
                decoration: DialogStyles.inputDecoration(
                  context,
                  labelText: l10n.rpbStateProvince,
                  hintText: l10n.rpbStateExample,
                ),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _cityController,
              onSubmitted: (_) => _onOk(),
              decoration: DialogStyles.inputDecoration(
                context,
                labelText: l10n.rpbCityOptional,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: DialogStyles.secondaryButtonStyle(context),
          child: Text(l10n.commonCancel),
        ),
        ElevatedButton(
          onPressed: _onOk,
          style: DialogStyles.primaryButtonStyle(context),
          child: Text(l10n.commonOk),
        ),
      ],
    );
  }
}
