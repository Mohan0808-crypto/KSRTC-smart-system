import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmap;
import 'package:flutter_map/flutter_map.dart' as fmap;
import 'package:latlong2/latlong.dart' as ll2;
import '../utils/map_icon_helper.dart';

class AdaptiveMap extends StatelessWidget {
  final double initialLat;
  final double initialLng;
  final double initialZoom;
  final Set<gmap.Marker> gMarkers;
  final Set<gmap.Polyline> gPolylines;
  final ValueChanged<dynamic>?
      onMapCreated; // gmap.GoogleMapController or fmap.MapController
  final bool myLocationEnabled;

  const AdaptiveMap({
    super.key,
    required this.initialLat,
    required this.initialLng,
    this.initialZoom = 13,
    this.gMarkers = const {},
    this.gPolylines = const {},
    this.onMapCreated,
    this.myLocationEnabled = false,
  });

  bool get _useGoogle => !kIsWeb;

  @override
  Widget build(BuildContext context) {
    if (_useGoogle) {
      return gmap.GoogleMap(
        initialCameraPosition: gmap.CameraPosition(
          target: gmap.LatLng(initialLat, initialLng),
          zoom: initialZoom,
        ),
        markers: gMarkers,
        polylines: gPolylines,
        myLocationEnabled: myLocationEnabled,
        myLocationButtonEnabled: false,
        zoomControlsEnabled: false,
        onMapCreated: (controller) => onMapCreated?.call(controller),
      );
    }

    // Desktop/Web fallback using OpenStreetMap via flutter_map
    final mapController = fmap.MapController();
    // Convert Google markers to flutter_map markers honoring custom icons.
    final markers = gMarkers.map((m) {
      final title = m.infoWindow.title ?? '';
      final snippet = m.infoWindow.snippet ?? '';
      final isDepot = title.startsWith('🏠');
      final isUser = title.startsWith('👤') || title.startsWith('📍');
      String? statusEmoji;
      for (final e in const ['⚡', '🚦', '⏰', '✅']) {
        if (snippet.contains(e)) {
          statusEmoji = e;
          break;
        }
      }
      return fmap.Marker(
        point: ll2.LatLng(m.position.latitude, m.position.longitude),
        width: isUser ? 52 : 48,
        height: isUser ? 52 : 48,
        child: GestureDetector(
          onTap: () => m.onTap?.call(),
          child: FutureBuilder(
            future: isDepot
                ? MapIconHelper.createDepotBytes(size: 80)
                : (isUser
                    ? MapIconHelper.createUserPinBytes(size: 96)
                    : MapIconHelper.createRealtimeBusFrontBytes(size: 96)),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                return Image.memory(snapshot.data as Uint8List,
                    fit: BoxFit.contain);
              }
              return const Icon(Icons.location_pin,
                  color: Colors.red, size: 32);
            },
          ),
        ),
      );
    }).toList();

    final polylines = gPolylines
        .map((p) => fmap.Polyline(
              points: p.points
                  .map((pt) => ll2.LatLng(pt.latitude, pt.longitude))
                  .toList(),
              strokeWidth: p.width.toDouble(),
              color: p.color,
            ))
        .toList();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      onMapCreated?.call(mapController);
    });

    return fmap.FlutterMap(
      mapController: mapController,
      options: fmap.MapOptions(
        initialCenter: ll2.LatLng(initialLat, initialLng),
        initialZoom: initialZoom,
      ),
      children: [
        fmap.TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.ksrtc.smart',
        ),
        if (polylines.isNotEmpty) fmap.PolylineLayer(polylines: polylines),
        fmap.MarkerLayer(markers: markers),
      ],
    );
  }
}
