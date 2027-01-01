/*
Copyright 2026 Ylian Saint-Hilaire
Licensed under the Apache License, Version 2.0 (the "License");
http://www.apache.org/licenses/LICENSE-2.0
*/

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/aprs/aprs_events.dart';
import 'package:htcommander/aprs/aprs_packet.dart';
import 'package:htcommander/aprsis/tnc2_codec.dart';
import 'package:htcommander/l10n/app_localizations.dart';
import 'package:htcommander/meshcore/meshcore_manager.dart';
import 'package:htcommander/models/aircraft.dart';
import 'package:htcommander/satellite/satellite_models.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/window_service.dart';
import 'package:htcommander/utils/map_tile_source.dart';
import 'package:htcommander/widgets/map_tab.dart';
import 'package:htcommander/widgets/tab_visibility.dart';
import 'package:htcommander/widgets/weather_radar_layer.dart';
import 'package:latlong2/latlong.dart';

void _send(int deviceId, String name, Object? data) =>
    DataBroker.dispatch(deviceId: deviceId, name: name, data: data);

Map<String, Object> _voice(double latitude) => {
  'source': 'TEST',
  'latitude': latitude,
  'longitude': -98.0,
  'time': DateTime.now().millisecondsSinceEpoch,
  'completed': true,
};

SatellitePosition _satellite(double latitude) => SatellitePosition(
  noradId: 25544,
  name: 'ISS',
  latitudeDeg: latitude,
  longitudeDeg: -98,
  altitudeKm: 420,
  azimuthDeg: 135,
  elevationDeg: 30,
  rangeKm: 800,
  rangeRateKmS: 1,
  utc: DateTime.now().toUtc(),
);

Widget _app({bool visible = true, bool dark = false, bool smallText = false}) =>
    MaterialApp(
      theme: smallText
          ? ThemeData(
              textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 10)),
              popupMenuTheme: const PopupMenuThemeData(
                labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 10)),
              ),
            )
          : dark
          ? ThemeData.dark()
          : ThemeData.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: TabVisibility(visible: visible, child: const MapTab()),
      ),
    );

List<Marker> _markers(WidgetTester tester, String key) =>
    tester.widget<MarkerLayer>(find.byKey(ValueKey(key))).markers;

List<Polyline> _tracks(WidgetTester tester, String key) =>
    tester.widget<PolylineLayer>(find.byKey(ValueKey(key))).polylines;

void main() {
  setUp(() {
    for (final id in [0, 1, meshCoreDeviceId]) {
      DataBroker.clearDevice(id);
    }
    // Disable raster tiles so these layer tests need neither disk nor network.
    _send(0, customMapEnabledKey, 1);
    _send(0, customMapUrlKey, '');
    _send(0, 'ShowAirplanesOnMap', 1);
    _send(0, 'MeshCoreSupport', 1);
    _send(meshCoreDeviceId, 'MeshCoreInfo', {
      'publicKey': 'self',
      'name': 'Companion',
      'lat': 40.0,
      'lon': -98.0,
    });
    _send(1, 'DecodedTextHistory', [_voice(38), _voice(39)]);
  });

  tearDown(() {
    for (final id in [0, 1, meshCoreDeviceId]) {
      DataBroker.clearDevice(id);
    }
  });

  testWidgets('Back cancels map tools before dismissing the info card', (
    tester,
  ) async {
    _send(0, 'MapLatitude', '40');
    _send(0, 'MapLongitude', '-98');
    _send(0, 'MapZoom', 7);
    await tester.pumpWidget(_app(smallText: true));
    await tester.pumpAndSettle();
    final navigator = Navigator.of(tester.element(find.byType(MapTab)));
    expect(await navigator.maybePop(), isFalse);

    final marker = _markers(tester, 'mapStationMarkers').first;
    await tester.tap(find.byWidget(marker.child));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.close), findsOneWidget);
    final markerLayers = find.byType(MarkerLayer).evaluate().length;
    await tester.tap(find.byTooltip('Measure distance'));
    await tester.pumpAndSettle();
    expect(find.byType(MarkerLayer), findsNWidgets(markerLayers + 1));

    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/MenuIcon.png',
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cache Area...'));
    await tester.pumpAndSettle();
    expect(find.text('Drag to select area to cache'), findsOneWidget);

    await tester.pumpWidget(_app(visible: false, smallText: true));
    await tester.pumpAndSettle();
    expect(await navigator.maybePop(), isFalse);
    await tester.pumpWidget(_app(smallText: true));
    await tester.pumpAndSettle();
    expect(find.text('Drag to select area to cache'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Drag to select area to cache'), findsNothing);
    expect(find.byType(MarkerLayer), findsNWidgets(markerLayers + 1));
    expect(find.byIcon(Icons.close), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MarkerLayer), findsNWidgets(markerLayers));
    expect(find.byIcon(Icons.close), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.close), findsNothing);
    expect(await navigator.maybePop(), isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'layers tool toggles live layers and shares saved menu settings',
    (tester) async {
      _send(0, 'MapOfflineMode', 1);
      _send(0, 'AirplaneServer', 'https://example.invalid');
      _send(0, 'SatelliteSupport', 1);
      _send(0, 'ShowSatellitesOnMap', 1);
      await tester.pumpWidget(_app(smallText: true));
      _send(0, 'SatellitePositions', [_satellite(39)]);
      await tester.pump();
      expect(find.byIcon(Icons.satellite_alt), findsNothing);
      expect(find.byType(CircleLayer), findsNothing);
      final layersButton = find.byTooltip('Layers');
      expect(
        tester.getTopLeft(layersButton).dy,
        greaterThan(
          tester.getBottomLeft(find.byTooltip('Measure distance')).dy,
        ),
      );
      await tester.tap(layersButton);
      await tester.pumpAndSettle();

      Finder toggle(String label) =>
          find.widgetWithText(CheckboxMenuButton, label);
      expect(
        tester.getTopLeft(toggle('APRS-RF')).dy,
        lessThan(tester.getTopLeft(toggle('APRS-IS')).dy),
      );
      expect(
        tester.getTopLeft(toggle('APRS-IS')).dy,
        lessThan(tester.getTopLeft(toggle('APRS Tracks')).dy),
      );
      for (final (label, setting, initial) in [
        ('APRS Tracks', 'MapShowTracks', true),
        ('Weather radar (US)', weatherRadarEnabledKey, false),
        ('Airplanes', 'ShowAirplanesOnMap', true),
        ('APRS-IS', 'AprsShowAprsIs', true),
        ('APRS-RF', 'MapShowAprsRf', true),
        ('Winlink Gateways', 'MapShowWinlinkGateways', false),
        ('MeshCore Stations', 'MapShowMeshCore', true),
      ]) {
        await tester.ensureVisible(toggle(label));
        expect(tester.widget<CheckboxMenuButton>(toggle(label)).value, initial);
        await tester.tap(toggle(label));
        await tester.pumpAndSettle();
        expect(
          tester.widget<CheckboxMenuButton>(toggle(label)).value,
          !initial,
        );
        expect(DataBroker.getValue<int>(0, setting), initial ? 0 : 1);
      }
      expect(find.byType(CheckboxMenuButton), findsNWidgets(7));
      expect(find.text('APRS Symbols'), findsNothing);
      expect(find.text('Satellites'), findsNothing);
      expect(find.byKey(const ValueKey('mapStationTracks')), findsNothing);
      expect(find.byKey(const ValueKey('mapAirplaneMarkers')), findsNothing);
      expect(
        tester
            .widget<WeatherRadarLayer>(find.byType(WeatherRadarLayer))
            .enabled,
        isTrue,
      );
      expect(find.text('Radar hidden in offline mode'), findsOneWidget);

      await tester.tap(layersButton);
      await tester.pumpAndSettle();
      expect(find.byType(CheckboxMenuButton), findsNothing);
      await tester.tap(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName ==
                  'assets/images/MenuIcon.png',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Show Satellites'), findsNothing);
      final dividers = find.byType(PopupMenuDivider);
      expect(dividers, findsNWidgets(windowService.canDetach ? 3 : 2));
      final separator = dividers.at(1);
      final entries = find
          .byWidgetPredicate((widget) => widget is PopupMenuEntry<String>)
          .evaluate()
          .map((element) => element.widget)
          .toList();
      if (windowService.canDetach) {
        expect(entries.last, isA<PopupMenuItem<String>>());
        expect((entries.last as PopupMenuItem<String>).value, 'detach');
        expect(entries[entries.length - 2], isA<PopupMenuDivider>());
      }
      final symbols = find.text('Show APRS Symbols');
      final tracks = find.text('Show APRS Tracks');
      expect(
        tester.getBottomLeft(symbols).dy,
        lessThan(tester.getTopLeft(separator).dy),
      );
      var previous = separator;
      for (final layer in [
        find.text('Show APRS-RF'),
        find.text('Show APRS-IS'),
        tracks,
      ]) {
        expect(
          tester.getTopLeft(layer).dy,
          greaterThan(tester.getBottomLeft(previous).dy),
        );
        previous = layer;
      }
      await tester.tap(tracks);
      await tester.pumpAndSettle();
      expect(DataBroker.getValue<int>(0, 'MapShowTracks'), 1);
      expect(find.byKey(const ValueKey('mapStationTracks')), findsOneWidget);
      await tester.tap(layersButton);
      await tester.pumpAndSettle();
      expect(
        tester.widget<CheckboxMenuButton>(toggle('APRS Tracks')).value,
        isTrue,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      await tester.tap(layersButton);
      await tester.pumpAndSettle();
      expect(
        tester.widget<CheckboxMenuButton>(toggle('APRS-RF')).value,
        isFalse,
      );
      expect(
        tester.widget<CheckboxMenuButton>(toggle('Weather radar (US)')).value,
        isTrue,
      );
      expect(
        tester.widget<CheckboxMenuButton>(toggle('MeshCore Stations')).value,
        isFalse,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('compact layers panel hides unconfigured optional layers', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 360));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    _send(0, 'AirplaneServer', '');
    _send(0, 'MeshCoreSupport', 0);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Layers'));
    await tester.pumpAndSettle();
    expect(find.text('Airplanes'), findsNothing);
    expect(find.text('MeshCore Stations'), findsNothing);
    final gateways = find.widgetWithText(
      CheckboxMenuButton,
      'Winlink Gateways',
    );
    await tester.ensureVisible(gateways);
    await tester.tap(gateways);
    await tester.pumpAndSettle();
    expect(DataBroker.getValue<int>(0, 'MapShowWinlinkGateways'), 1);
    await tester.tapAt(const Offset(10, 20));
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxMenuButton), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'map menu enables and persists weather radar without online tiles',
    (tester) async {
      _send(0, 'MapOfflineMode', 1);
      await tester.pumpWidget(_app(smallText: true));
      await tester.pump();
      expect(
        tester
            .widget<WeatherRadarLayer>(find.byType(WeatherRadarLayer))
            .enabled,
        isFalse,
      );
      await tester.tap(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName ==
                  'assets/images/MenuIcon.png',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weather radar (US)'));
      await tester.pumpAndSettle();
      expect(DataBroker.getValue<int>(0, weatherRadarEnabledKey, 0), 1);
      expect(find.text('Radar hidden in offline mode'), findsOneWidget);
      expect(find.byType(TileLayer), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(_app(smallText: true));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<WeatherRadarLayer>(find.byType(WeatherRadarLayer))
            .enabled,
        isTrue,
      );
      expect(find.text('Radar hidden in offline mode'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('live layers update without rebuilding unrelated collections', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pump();
    final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
    final stations = _markers(tester, 'mapStationMarkers');
    final mesh = stations.first;
    final tracks = _tracks(tester, 'mapStationTracks');
    expect(stations.map((m) => m.point.latitude), [40, 39]);

    _send(0, 'Airplanes', [
      const Aircraft(flight: 'TEST FLIGHT', latitude: 39, longitude: -97),
    ]);
    await tester.pump();
    final airplanes = _markers(tester, 'mapAirplaneMarkers');
    expect(tester.widget<FlutterMap>(find.byType(FlutterMap)), same(map));
    expect(_markers(tester, 'mapStationMarkers'), same(stations));
    expect(_tracks(tester, 'mapStationTracks'), same(tracks));

    _send(0, 'Airplanes', [
      const Aircraft(flight: 'TEST FLIGHT', latitude: 41, longitude: -97),
    ]);
    await tester.pump();
    final movedAirplanes = _markers(tester, 'mapAirplaneMarkers');
    expect(movedAirplanes.single.point.latitude, 41);
    expect(movedAirplanes, isNot(same(airplanes)));
    expect(_markers(tester, 'mapStationMarkers'), same(stations));
    expect(tester.widget<FlutterMap>(find.byType(FlutterMap)), same(map));

    _send(1, 'TextReady', _voice(42));
    await tester.pump();
    final updated = _markers(tester, 'mapStationMarkers');
    expect(updated.map((m) => m.point.latitude), [42, 40]);
    expect(updated.last, same(mesh));
    expect(_tracks(tester, 'mapStationTracks').single.points.last.latitude, 42);
    expect(_markers(tester, 'mapAirplaneMarkers'), same(movedAirplanes));

    _send(0, 'Airplanes', []);
    await tester.pump();
    expect(_markers(tester, 'mapAirplaneMarkers'), isEmpty);
    expect(_markers(tester, 'mapStationMarkers'), same(updated));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('cached collections follow contacts, theme and mesh updates', (
    tester,
  ) async {
    _send(0, 'MapShowContactsOnly', 1);
    _send(0, 'Stations', [
      {'Callsign': 'TEST'},
    ]);
    await tester.pumpWidget(_app());
    await tester.pump();
    final stations = _markers(tester, 'mapStationMarkers');
    final tracks = _tracks(tester, 'mapStationTracks');

    _send(1, 'WinlinkBusy', true);
    await tester.pump();
    expect(_markers(tester, 'mapStationMarkers'), same(stations));
    expect(_tracks(tester, 'mapStationTracks'), same(tracks));

    await tester.pumpWidget(_app(dark: true));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_markers(tester, 'mapStationMarkers'), isNot(same(stations)));
    expect(_tracks(tester, 'mapStationTracks'), same(tracks));

    _send(0, 'Stations', []);
    await tester.pump();
    expect(_markers(tester, 'mapStationMarkers').single.point.latitude, 40);
    expect(find.byKey(const ValueKey('mapStationTracks')), findsNothing);
    _send(0, 'Stations', [
      {'Callsign': 'TEST'},
    ]);
    _send(meshCoreDeviceId, 'MeshCoreInfo', {
      'publicKey': 'self',
      'name': 'Companion',
      'lat': 43.0,
      'lon': -98.0,
    });
    await tester.pump();
    expect(_markers(tester, 'mapStationMarkers').map((m) => m.point.latitude), [
      43,
      39,
    ]);
    expect(_tracks(tester, 'mapStationTracks').single.points, [
      const LatLng(38, -98),
      const LatLng(39, -98),
    ]);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the hidden aircraft layer resumes with its latest snapshot', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pump();
    await tester.pumpWidget(_app(visible: false));
    await tester.pump();
    final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
    _send(0, 'Airplanes', [
      const Aircraft(flight: 'LATEST', latitude: 42, longitude: -97),
    ]);
    await tester.pump();
    expect(tester.widget<FlutterMap>(find.byType(FlutterMap)), same(map));
    expect(find.byKey(const ValueKey('mapAirplaneMarkers')), findsNothing);
    await tester.pumpWidget(_app());
    await tester.pump();
    expect(_markers(tester, 'mapAirplaneMarkers').single.point.latitude, 42);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('APRS caches follow movement, source filtering and clearing', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pump();
    final mesh = _markers(tester, 'mapStationMarkers').first;
    void beacon(
      String latitude, {
      String callsign = 'W1AW-9',
      bool fromAprsIs = true,
    }) {
      final packet = Tnc2Codec.decode(
        '$callsign>APRS:!${latitude}N/09800.00W>Test',
      )!;
      final aprs = AprsPacket.parse(packet)!..fromAprsIs = fromAprsIs;
      _send(1, 'AprsFrame', AprsFrameEventArgs(aprs, packet, null));
    }

    beacon('4100.00');
    await tester.pump();
    beacon('4200.00');
    await tester.pump();
    final stations = _markers(tester, 'mapStationMarkers');
    expect(stations.map((m) => m.point.latitude), [42, 40, 39]);
    expect(stations[1], same(mesh));
    final tracks = _tracks(tester, 'mapStationTracks');
    expect(tracks, hasLength(2));
    expect(tracks.first.points.map((p) => p.latitude), [41, 42]);

    _send(0, 'Airplanes', [
      const Aircraft(flight: 'TEST FLIGHT', latitude: 43, longitude: -97),
    ]);
    await tester.pump();
    expect(_markers(tester, 'mapStationMarkers'), same(stations));
    expect(_tracks(tester, 'mapStationTracks'), same(tracks));

    _send(0, 'AprsShowAprsIs', 0);
    await tester.pump();
    expect(_markers(tester, 'mapStationMarkers').map((m) => m.point.latitude), [
      40,
      39,
    ]);
    expect(_tracks(tester, 'mapStationTracks'), hasLength(1));
    _send(0, 'AprsShowAprsIs', 1);
    await tester.pump();
    expect(_markers(tester, 'mapStationMarkers'), hasLength(3));

    beacon('4300.00', callsign: 'W1AW-10', fromAprsIs: false);
    beacon('4400.00', callsign: 'W1AW-10', fromAprsIs: false);
    beacon('4500.00', fromAprsIs: false);
    await tester.pump();
    Iterable<double> stationLatitudes() =>
        _markers(tester, 'mapStationMarkers').map((m) => m.point.latitude);
    expect(stationLatitudes(), [45, 44, 40, 39]);
    _send(0, 'MapShowAprsRf', 0);
    await tester.pump();
    expect(stationLatitudes(), [42, 40, 39]);
    expect(_tracks(tester, 'mapStationTracks'), hasLength(2));
    expect(
      _tracks(tester, 'mapStationTracks').first.points.map((p) => p.latitude),
      [41, 42],
    );
    _send(0, 'AprsShowAprsIs', 0);
    await tester.pump();
    expect(stationLatitudes(), [40, 39]);
    expect(_tracks(tester, 'mapStationTracks'), hasLength(1));
    _send(0, 'MapShowAprsRf', 1);
    await tester.pump();
    expect(stationLatitudes(), unorderedEquals([44, 45, 40, 39]));
    expect(_tracks(tester, 'mapStationTracks'), hasLength(2));
    expect(
      _tracks(tester, 'mapStationTracks').first.points.map((p) => p.latitude),
      [43, 44],
    );

    _send(1, 'AprsPacketsCleared', null);
    _send(0, 'AprsShowAprsIs', 1);
    await tester.pump();
    expect(_markers(tester, 'mapStationMarkers').map((m) => m.point.latitude), [
      40,
      39,
    ]);
    expect(_tracks(tester, 'mapStationTracks'), hasLength(1));
    expect(_markers(tester, 'mapStationMarkers').first, same(mesh));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
