/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../aprs/aprs_util.dart';
import '../l10n/app_localizations.dart';
import '../services/data_broker.dart';
import '../services/data_broker_client.dart';
import '../utils/map_tile_provider.dart';

/// Maps the approximate center and geographic area of a Maidenhead subsquare.
Future<void> showAprsGridLocationDialog(
  BuildContext context,
  String grid, {
  required String zoomStorageKey,
}) {
  final center = AprsUtil.gridSquareToLatLon(grid);
  final bounds = AprsUtil.gridSquareBounds(grid);
  return showAprsLocationDialog(
    context,
    latitude: center.latitude,
    longitude: center.longitude,
    title: AppLocalizations.of(context).otaGridCenterTitle(grid),
    defaultZoom: 11,
    zoomStorageKey: zoomStorageKey,
    areaBounds: LatLngBounds(
      LatLng(bounds.south, bounds.west),
      LatLng(bounds.north, bounds.east),
    ),
  );
}

/// Shows a dialog with a map permanently centered on [latitude]/[longitude]
/// with a red marker at that location. Mirrors the C# APRS "Show Location..."
/// feature.
Future<void> showAprsLocationDialog(
  BuildContext context, {
  required double latitude,
  required double longitude,
  String? title,
  String zoomStorageKey = 'AprsLocationZoom',
  double defaultZoom = 14.0,
  ValueListenable<LatLng>? livePosition,
  Widget? centerMarker,
  double centerMarkerWidth = 30,
  double centerMarkerHeight = 30,
  LatLngBounds? areaBounds,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AprsLocationDialog(
      latitude: latitude,
      longitude: longitude,
      title: title,
      zoomStorageKey: zoomStorageKey,
      defaultZoom: defaultZoom,
      livePosition: livePosition,
      centerMarker: centerMarker,
      centerMarkerWidth: centerMarkerWidth,
      centerMarkerHeight: centerMarkerHeight,
      areaBounds: areaBounds,
    ),
  );
}

/// A dialog that displays a map always centered on a fixed location with a red
/// marker at the center. Provides the same zoom in/out buttons as the map tab
/// and disables map rotation.
class AprsLocationDialog extends StatefulWidget {
  const AprsLocationDialog({
    super.key,
    required this.latitude,
    required this.longitude,
    this.title,
    this.zoomStorageKey = 'AprsLocationZoom',
    this.defaultZoom = 14.0,
    this.livePosition,
    this.centerMarker,
    this.centerMarkerWidth = 30,
    this.centerMarkerHeight = 30,
    this.areaBounds,
  });

  final double latitude;
  final double longitude;
  final String? title;

  /// DataBroker key (device 0) under which this dialog's zoom is persisted, so
  /// different callers (e.g. APRS vs. satellites) keep independent zoom levels.
  final String zoomStorageKey;

  /// Zoom used the first time this dialog is opened with no saved value.
  final double defaultZoom;

  /// When set, the marker and map follow this live position as it changes
  /// (e.g. a moving satellite) instead of staying on the fixed coordinates.
  final ValueListenable<LatLng>? livePosition;

  /// Custom marker widget drawn at the center; when null a red location pin is
  /// used. Its [centerMarkerWidth]/[centerMarkerHeight] size the enclosing
  /// Marker so the widget is not clipped.
  final Widget? centerMarker;
  final double centerMarkerWidth;
  final double centerMarkerHeight;

  /// Optional geographic area outlined beneath the location marker.
  final LatLngBounds? areaBounds;

  @override
  State<AprsLocationDialog> createState() => _AprsLocationDialogState();
}

class _AprsLocationDialogState extends State<AprsLocationDialog> {
  final MapController _mapController = MapController();
  final DataBrokerClient _broker = DataBrokerClient();
  late final TileProvider _tileProvider = mapTileProvider(offline: false);

  /// Zoom level restored from persistent storage (device 0), so the dialog
  /// reopens at the same zoom the user last left it.
  late final double _initialZoom =
      (DataBroker.getValue<int>(
                0,
                widget.zoomStorageKey,
                widget.defaultZoom.toInt(),
              ) ??
              widget.defaultZoom.toInt())
          .toDouble()
          .clamp(3, 18)
          .toDouble();

  late LatLng _center =
      widget.livePosition?.value ?? LatLng(widget.latitude, widget.longitude);

  @override
  void initState() {
    super.initState();
    widget.livePosition?.addListener(_onLivePositionChanged);
  }

  /// Follows a live position: recenters the map and moves the marker as the
  /// tracked object (e.g. a satellite) moves.
  void _onLivePositionChanged() {
    final next = widget.livePosition?.value;
    if (next == null || !mounted) return;
    setState(() => _center = next);
    _mapController.move(_center, _mapController.camera.zoom);
  }

  @override
  void dispose() {
    widget.livePosition?.removeListener(_onLivePositionChanged);
    _tileProvider.dispose();
    super.dispose();
  }

  /// Persists the current zoom level so the dialog reopens at the same zoom.
  void _saveZoom(double zoom) {
    _broker.dispatch(
      deviceId: 0,
      name: widget.zoomStorageKey,
      data: zoom.round(),
    );
  }

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    if (currentZoom < 18) {
      final newZoom = currentZoom + 1;
      _mapController.move(_center, newZoom);
      _saveZoom(newZoom);
    }
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    if (currentZoom > 3) {
      final newZoom = currentZoom - 1;
      _mapController.move(_center, newZoom);
      _saveZoom(newZoom);
    }
  }

  /// Keeps the map permanently centered on the message location: if the user
  /// pans, snap the center back to the fixed location. Also persists the zoom
  /// level so the dialog reopens where the user left it.
  void _onMapPositionChanged(MapCamera camera, bool hasGesture) {
    if (!hasGesture) return;
    _saveZoom(camera.zoom);
    final center = camera.center;
    if (center.latitude != _center.latitude ||
        center.longitude != _center.longitude) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _mapController.move(_center, camera.zoom);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header bar
            Container(
              height: 40,
              decoration: BoxDecoration(color: scheme.surfaceContainerHigh),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title ??
                          AppLocalizations.of(context).locationTitle,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    splashRadius: 16,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            // Map
            Expanded(
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _center,
                      initialZoom: _initialZoom,
                      minZoom: 3,
                      maxZoom: 18,
                      backgroundColor: scheme.secondaryContainer,
                      // Keep the map permanently north-up: allow all gestures
                      // except rotation.
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                      ),
                      onPositionChanged: _onMapPositionChanged,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName:
                            'HTCommander/1.0 (amateur-radio-app; github.com/Ylianst/HTCommander)',
                        tileProvider: _tileProvider,
                      ),
                      if (widget.areaBounds case final bounds?)
                        PolygonLayer(
                          polygons: [
                            Polygon(
                              points: [
                                LatLng(bounds.north, bounds.west),
                                LatLng(bounds.north, bounds.east),
                                LatLng(bounds.south, bounds.east),
                                LatLng(bounds.south, bounds.west),
                              ],
                              color: scheme.primary.withValues(alpha: 0.12),
                              borderColor: scheme.primary,
                              borderStrokeWidth: 2,
                            ),
                          ],
                        ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _center,
                            width: widget.centerMarker != null
                                ? widget.centerMarkerWidth
                                : 30,
                            height: widget.centerMarker != null
                                ? widget.centerMarkerHeight
                                : 30,
                            alignment: Alignment.topCenter,
                            child:
                                widget.centerMarker ??
                                const Icon(
                                  Icons.location_pin,
                                  color: Colors.red,
                                  size: 30,
                                ),
                          ),
                        ],
                      ),
                      // Required OpenStreetMap licence attribution (OSM Tile
                      // Usage Policy §2), always visible bottom-right.
                      Align(
                        alignment: Alignment.bottomRight,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              onTap: () => launchUrl(
                                Uri.parse(
                                  'https://www.openstreetmap.org/copyright',
                                ),
                                mode: LaunchMode.externalApplication,
                              ),
                              child: const Text(
                                '© OpenStreetMap contributors',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.black87,
                                  shadows: [
                                    Shadow(blurRadius: 2, color: Colors.white),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  // Zoom buttons overlay (top-left)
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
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
}
