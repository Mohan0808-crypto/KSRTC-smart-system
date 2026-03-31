import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'dart:async';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/map_icon_helper.dart';

class EnhancedBusTrackingScreen extends StatefulWidget {
  final int routeId;
  final String origin;
  final String destination;

  const EnhancedBusTrackingScreen({
    super.key,
    required this.routeId,
    required this.origin,
    required this.destination,
  });

  @override
  State<EnhancedBusTrackingScreen> createState() =>
      _EnhancedBusTrackingScreenState();
}

class _EnhancedBusTrackingScreenState extends State<EnhancedBusTrackingScreen> {
  GoogleMapController? _mapController;
  dynamic _trackingData;
  bool _isLoading = true;
  String? _error;

  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadBusTracking();
    // Refresh tracking data every 10 seconds
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      _loadBusTracking();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _loadBusTracking() async {
    try {
      if (mounted) {
        setState(() => _isLoading = true);
      }

      final result = await ApiService.get(
        '/tracking/${widget.routeId}',
        requiresAuth: true,
      );

      if (result['success'] == true && mounted) {
        setState(() {
          _trackingData = result['data'];
          _error = null;
        });
        await _updateMapMarkers();
      } else if (mounted) {
        setState(
            () => _error = result['error'] ?? 'Failed to load tracking data');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Error: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _updateMapMarkers() async {
    if (_trackingData == null) return;

    final markers = <Marker>{};
    final polylineCoordinates = <LatLng>[];

    // Create bus icon
    final busIcon = await MapIconHelper.createRealtimeBusFrontIcon(size: 120);

    // Origin marker (green)
    if (_trackingData['origin'] != null) {
      final origin = _trackingData['origin'];
      final originLatLng = LatLng(
        (origin['latitude'] ?? 0.0).toDouble(),
        (origin['longitude'] ?? 0.0).toDouble(),
      );

      markers.add(
        Marker(
          markerId: const MarkerId('origin'),
          position: originLatLng,
          icon:
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          infoWindow:
              InfoWindow(title: 'Origin: ${origin['name'] ?? widget.origin}'),
        ),
      );
      polylineCoordinates.add(originLatLng);
    }

    // Stops markers (blue) and add to route
    if (_trackingData['stops'] != null) {
      final stops = _trackingData['stops'] as List<dynamic>;
      for (var stop in stops) {
        final lat = (stop['latitude'] ?? 0.0).toDouble();
        final lng = (stop['longitude'] ?? 0.0).toDouble();
        final stopLatLng = LatLng(lat, lng);

        polylineCoordinates.add(stopLatLng);

        markers.add(
          Marker(
            markerId: MarkerId('stop_${stop['stopOrder']}'),
            position: stopLatLng,
            icon:
                BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
            infoWindow: InfoWindow(
                title: stop['stopName'] ?? 'Stop ${stop['stopOrder']}'),
          ),
        );
      }
    }

    // Destination marker (red)
    if (_trackingData['destination'] != null) {
      final destination = _trackingData['destination'];
      final destLatLng = LatLng(
        (destination['latitude'] ?? 0.0).toDouble(),
        (destination['longitude'] ?? 0.0).toDouble(),
      );

      markers.add(
        Marker(
          markerId: const MarkerId('destination'),
          position: destLatLng,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(
              title:
                  'Destination: ${destination['name'] ?? widget.destination}'),
        ),
      );
      polylineCoordinates.add(destLatLng);
    }

    // Bus markers (red KSRTC buses)
    if (_trackingData['buses'] != null) {
      final buses = _trackingData['buses'] as List<dynamic>;
      for (var bus in buses) {
        if (bus['status'] == 'In Transit') {
          final lat = (bus['latitude'] ?? 0.0).toDouble();
          final lng = (bus['longitude'] ?? 0.0).toDouble();

          markers.add(
            Marker(
              markerId: MarkerId('bus_${bus['busNumber']}'),
              position: LatLng(lat, lng),
              icon: busIcon,
              infoWindow: InfoWindow(
                title: '🚌 ${bus['busNumber']}',
                snippet:
                    '${bus['status']} - ${bus['progress']}% complete\nDriver: ${bus['driverName']}',
              ),
            ),
          );
        }
      }
    }

    // Create blue polyline for route
    final polylines = <Polyline>{};
    if (polylineCoordinates.isNotEmpty) {
      polylines.add(
        Polyline(
          polylineId: const PolylineId('route'),
          points: polylineCoordinates,
          color: Colors.blue,
          width: 5,
          patterns: [PatternItem.dash(20), PatternItem.gap(10)],
        ),
      );
    }

    setState(() {
      _markers = markers;
      _polylines = polylines;
    });

    // Adjust camera to show all markers
    if (_mapController != null && polylineCoordinates.isNotEmpty) {
      _fitMapToRoute(polylineCoordinates);
    }
  }

  void _fitMapToRoute(List<LatLng> coordinates) {
    if (coordinates.isEmpty) return;

    double minLat = coordinates[0].latitude;
    double maxLat = coordinates[0].latitude;
    double minLng = coordinates[0].longitude;
    double maxLng = coordinates[0].longitude;

    for (var coord in coordinates) {
      if (coord.latitude < minLat) minLat = coord.latitude;
      if (coord.latitude > maxLat) maxLat = coord.latitude;
      if (coord.longitude < minLng) minLng = coord.longitude;
      if (coord.longitude > maxLng) maxLng = coord.longitude;
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );

    _mapController?.animateCamera(
      CameraUpdate.newLatLngBounds(bounds, 50),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasData = _trackingData != null;
    final origin = hasData ? _trackingData['origin'] : null;
    final destination = hasData ? _trackingData['destination'] : null;

    // Default center (Bangalore coordinates)
    final initialPosition = LatLng(
      origin != null ? (origin['latitude'] ?? 12.9716).toDouble() : 12.9716,
      origin != null ? (origin['longitude'] ?? 77.5946).toDouble() : 77.5946,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('🚌 Live Bus Tracking',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        centerTitle: true,
        backgroundColor: AppColors.primaryColor,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primaryColor, AppColors.accentColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryColor.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadBusTracking,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _error != null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red[400]),
                  const SizedBox(height: 16),
                  Text(_error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _loadBusTracking,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // Route info header
                Container(
                  padding: const EdgeInsets.all(16),
                  color: AppColors.primaryColor.withOpacity(0.1),
                  child: Row(
                    children: [
                      Icon(Icons.location_on_outlined,
                          color: Colors.green[700]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.origin,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      const Icon(Icons.arrow_forward,
                          color: AppColors.primaryColor),
                      const SizedBox(width: 8),
                      Icon(Icons.location_on, color: Colors.red[700]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.destination,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),

                // Google Map
                Expanded(
                  flex: 2,
                  child: Stack(
                    children: [
                      GoogleMap(
                        initialCameraPosition: CameraPosition(
                          target: initialPosition,
                          zoom: 12,
                        ),
                        onMapCreated: (controller) {
                          _mapController = controller;
                          if (_markers.isNotEmpty) {
                            final coords = _polylines.first.points;
                            _fitMapToRoute(coords);
                          }
                        },
                        markers: _markers,
                        polylines: _polylines,
                        myLocationButtonEnabled: false,
                        zoomControlsEnabled: true,
                        mapToolbarEnabled: false,
                      ),

                      // Loading overlay
                      if (_isLoading)
                        Container(
                          color: Colors.black26,
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        ),

                      // Legend
                      Positioned(
                        top: 16,
                        right: 16,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _legendItem(Colors.green, 'Origin'),
                              _legendItem(Colors.red, 'Destination'),
                              _legendItem(Colors.blue, 'Stops'),
                              _legendItem(Colors.red, 'KSRTC Bus', isBox: true),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Active buses list
                Expanded(
                  child: _buildBusList(),
                ),
              ],
            ),
    );
  }

  Widget _legendItem(Color color, String label, {bool isBox = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: isBox ? color : null,
              border: Border.all(color: color, width: 2),
              shape: isBox ? BoxShape.rectangle : BoxShape.circle,
              borderRadius: isBox ? BorderRadius.circular(2) : null,
            ),
          ),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildBusList() {
    if (_trackingData == null || _trackingData['buses'] == null) {
      return const Center(child: Text('No active buses'));
    }

    final buses = _trackingData['buses'] as List<dynamic>;
    final activeBuses = buses.where((b) => b['status'] != 'Completed').toList();

    if (activeBuses.isEmpty) {
      return const Center(child: Text('No active buses on this route'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: activeBuses.length,
      itemBuilder: (context, index) {
        final bus = activeBuses[index];
        return _buildBusCard(bus);
      },
    );
  }

  Widget _buildBusCard(Map<String, dynamic> bus) {
    final status = bus['status'] ?? 'Unknown';
    final progress = (bus['progress'] ?? 0).toDouble();

    Color statusColor = Colors.grey;
    if (status == 'In Transit') {
      statusColor = Colors.green;
    } else if (status == 'Scheduled') statusColor = Colors.orange;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.directions_bus, color: Colors.red, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bus['busNumber'] ?? 'N/A',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Driver: ${bus['driverName'] ?? 'N/A'}',
                        style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: statusColor),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Progress bar
            Row(
              children: [
                Expanded(
                  child: LinearProgressIndicator(
                    value: progress / 100,
                    backgroundColor: Colors.grey[300],
                    valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                    minHeight: 8,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${progress.toInt()}%',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _infoChip(Icons.schedule, '${bus['departureTime']}'),
                ),
                Expanded(
                  child:
                      _infoChip(Icons.event_seat, '${bus['capacity']} seats'),
                ),
                Expanded(
                  child: _infoChip(
                    Icons.people,
                    bus['crowdLevel'] ?? 'Low',
                    color: _getCrowdColor(bus['crowdLevel']),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label, {Color? color}) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color ?? Colors.grey[600]),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 12, color: color ?? Colors.grey[800]),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Color _getCrowdColor(String? level) {
    switch (level?.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }
}
