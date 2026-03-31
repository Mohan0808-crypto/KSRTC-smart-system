import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import '../models/route_model.dart';

class DirectionsService {
  // TODO: Replace with your actual Google Maps API key
  static const String _googleApiKey = 'YOUR_GOOGLE_MAPS_API_KEY';

  final PolylinePoints _polylinePoints = PolylinePoints();

  /// Fetches directions from Google Directions API and returns polyline coordinates
  Future<List<LatLng>?> getRoutePolyline({
    required LatLng origin,
    required LatLng destination,
    List<LatLng>? waypoints,
  }) async {
    try {
      String waypointsStr = '';
      if (waypoints != null && waypoints.isNotEmpty) {
        waypointsStr =
            '&waypoints=${waypoints.map((w) => '${w.latitude},${w.longitude}').join('|')}';
      }

      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/directions/json'
        '?origin=${origin.latitude},${origin.longitude}'
        '&destination=${destination.latitude},${destination.longitude}'
        '$waypointsStr'
        '&key=$_googleApiKey',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final encodedPolyline =
              data['routes'][0]['overview_polyline']['points'];
          return _decodePolyline(encodedPolyline);
        }
      }

      return null;
    } catch (e) {
      print('Error fetching route polyline: $e');
      return null;
    }
  }

  /// Fetches polyline for a RouteModel using its stops
  Future<List<LatLng>?> getRoutePolylineFromStops(RouteModel route) async {
    if (route.stops.isEmpty) return null;

    // Use first stop as origin and last stop as destination
    final origin = LatLng(
      route.stops.first.latitude,
      route.stops.first.longitude,
    );

    final destination = LatLng(
      route.stops.last.latitude,
      route.stops.last.longitude,
    );

    // Use intermediate stops as waypoints
    List<LatLng>? waypoints;
    if (route.stops.length > 2) {
      waypoints = route.stops
          .sublist(1, route.stops.length - 1)
          .map((stop) => LatLng(stop.latitude, stop.longitude))
          .toList();
    }

    return await getRoutePolyline(
      origin: origin,
      destination: destination,
      waypoints: waypoints,
    );
  }

  /// Creates a simple straight-line polyline between stops (fallback when API unavailable)
  List<LatLng> getSimplePolylineFromStops(RouteModel route) {
    if (route.stops.isEmpty) return [];

    return route.stops
        .map((stop) => LatLng(stop.latitude, stop.longitude))
        .toList();
  }

  /// Decodes an encoded polyline string into a list of LatLng coordinates
  List<LatLng> _decodePolyline(String encoded) {
    List<PointLatLng> result = _polylinePoints.decodePolyline(encoded);
    return result
        .map((point) => LatLng(point.latitude, point.longitude))
        .toList();
  }

  /// Creates a Polyline object for use in GoogleMap
  Polyline createPolyline({
    required String polylineId,
    required List<LatLng> points,
    required Color color,
    double width = 5.0,
  }) {
    return Polyline(
      polylineId: PolylineId(polylineId),
      points: points,
      color: color,
      width: width.toInt(),
      patterns: [PatternItem.dash(20), PatternItem.gap(10)],
      geodesic: true,
      startCap: Cap.roundCap,
      endCap: Cap.roundCap,
    );
  }
}
