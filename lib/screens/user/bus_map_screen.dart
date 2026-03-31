import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../../widgets/adaptive_map.dart';
import 'package:provider/provider.dart';
import '../../models/bus_model.dart';
import '../../models/route_model.dart';
import '../../providers/bus_provider.dart';
import '../../providers/location_provider.dart';
import '../../services/directions_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/map_icon_helper.dart';

class BusMapScreen extends StatefulWidget {
  final BusModel? bus;
  final String? routeId;

  const BusMapScreen({super.key, this.bus, this.routeId});

  @override
  State<BusMapScreen> createState() => _BusMapScreenState();
}

class _BusMapScreenState extends State<BusMapScreen> {
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  bool _isLoading = true;
  RouteModel? _currentRoute;
  final DirectionsService _directionsService = DirectionsService();

  // Cache for custom marker icons
  BitmapDescriptor? _busIcon;
  BitmapDescriptor? _depotIcon;

  @override
  void initState() {
    super.initState();
    _initializeMap();
    _setupWebSocketListener();
  }

  void _setupWebSocketListener() {
    final busProvider = Provider.of<BusProvider>(context, listen: false);

    // Start listening to WebSocket updates
    busProvider.startListeningToWebSocket();

    // Track specific bus or route
    if (widget.bus != null && widget.bus!.id != null) {
      busProvider.trackBus(widget.bus!.id!);
    } else if (widget.routeId != null) {
      busProvider.trackRoute(widget.routeId!);
    }
  }

  @override
  void dispose() {
    final busProvider = Provider.of<BusProvider>(context, listen: false);

    // Stop tracking when leaving screen
    if (widget.bus != null && widget.bus!.id != null) {
      busProvider.stopTracking(widget.bus!.id!);
    } else if (widget.routeId != null) {
      busProvider.stopTracking(widget.routeId!);
    }

    super.dispose();
  }

  Future<void> _initializeMap() async {
    final locationProvider =
        Provider.of<LocationProvider>(context, listen: false);
    final busProvider = Provider.of<BusProvider>(context, listen: false);

    await locationProvider.getCurrentLocation();

    // Pre-load custom marker icons
    _busIcon = await MapIconHelper.createRealtimeBusFrontIcon(size: 120);
    _depotIcon = await MapIconHelper.createDepotIcon();

    // Always load all buses first to show on map
    await busProvider.fetchBuses();

    if (widget.bus != null) {
      // Tracking specific bus
      await _addBusMarker(widget.bus!);
    } else if (widget.routeId != null) {
      // Tracking route - show all buses on that route
      await _loadRouteBuses();
    } else {
      // No specific bus or route - show ALL buses on map
      for (var bus in busProvider.buses) {
        if (bus.currentLat != null && bus.currentLng != null) {
          await _addBusMarker(bus);
        }
      }
    }

    setState(() => _isLoading = false);
  }

  Future<void> _loadRouteBuses() async {
    final busProvider = Provider.of<BusProvider>(context, listen: false);
    await busProvider.fetchBuses(routeId: widget.routeId);

    for (var bus in busProvider.buses) {
      await _addBusMarker(bus);
    }

    // Load route details and polyline
    await _loadRoutePolyline();

    // Listen to bus provider changes to update markers
    busProvider.addListener(_updateMarkers);
  }

  Future<void> _updateMarkers() async {
    final busProvider = Provider.of<BusProvider>(context, listen: false);
    _markers.clear();

    // Add stop markers if route exists
    if (_currentRoute != null) {
      await _addStopMarkers(_currentRoute!);
    }

    for (var bus in busProvider.buses) {
      if (bus.currentLat != null && bus.currentLng != null) {
        await _addBusMarker(bus);
      }
    }
  }

  Future<void> _loadRoutePolyline() async {
    if (widget.routeId == null) return;

    try {
      final busProvider = Provider.of<BusProvider>(context, listen: false);
      await busProvider.fetchRoutes();

      _currentRoute = busProvider.routes.firstWhere(
        (route) => route.routeId == widget.routeId,
        orElse: () => busProvider.routes.first,
      );

      if (_currentRoute != null && _currentRoute!.stops.isNotEmpty) {
        // Try to fetch polyline from Google Directions API
        List<LatLng>? polylineCoordinates =
            await _directionsService.getRoutePolylineFromStops(_currentRoute!);

        // Fallback to simple straight-line polyline if API fails
        polylineCoordinates ??=
            _directionsService.getSimplePolylineFromStops(_currentRoute!);

        if (polylineCoordinates.isNotEmpty) {
          final polyline = _directionsService.createPolyline(
            polylineId: 'route_${widget.routeId}',
            points: polylineCoordinates,
            color: AppColors.primaryColor,
            width: 6.0,
          );

          setState(() {
            _polylines.add(polyline);
          });

          // Add stop markers
          _addStopMarkers(_currentRoute!);

          // Adjust camera to show entire route
          _fitRouteInView(polylineCoordinates);
        }
      }
    } catch (e) {
      print('Error loading route polyline: $e');
    }
  }

  Future<void> _addStopMarkers(RouteModel route) async {
    // Use cached depot icon or create if not available
    _depotIcon ??= await MapIconHelper.createDepotIcon();

    for (var stop in route.stops) {
      final marker = Marker(
        markerId: MarkerId('stop_${stop.id}'),
        position: LatLng(stop.latitude, stop.longitude),
        icon: _depotIcon ??
            BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueOrange,
            ),
        infoWindow: InfoWindow(
          title: '🏠 ${stop.stopName}',
          snippet:
              'Stop ${stop.stopOrder} • ${stop.estimatedMinutesFromOrigin} min from origin',
        ),
      );

      setState(() {
        _markers.add(marker);
      });
    }
  }

  void _fitRouteInView(List<LatLng> coordinates) {
    if (_mapController == null || coordinates.isEmpty) return;

    double minLat = coordinates.first.latitude;
    double maxLat = coordinates.first.latitude;
    double minLng = coordinates.first.longitude;
    double maxLng = coordinates.first.longitude;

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

    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(bounds, 50),
    );
  }

  Future<void> _addBusMarker(BusModel bus) async {
    if (bus.currentLat == null || bus.currentLng == null) return;

    // Use new realtime bus front icon
    final statusEmoji = _getBusStatusEmoji(bus);
    final busIcon =
        _busIcon ?? await MapIconHelper.createRealtimeBusFrontIcon(size: 120);

    // Red bus markers with status emoji
    final marker = Marker(
      markerId: MarkerId(bus.busNumber),
      position: LatLng(bus.currentLat!, bus.currentLng!),
      icon: busIcon,
      infoWindow: InfoWindow(
        title: '🚍 ${bus.busNumber}',
        snippet: '$statusEmoji ${bus.status} → ${bus.nextStop ?? "Unknown"}',
      ),
      onTap: () => _showBusDetails(bus),
      rotation: 0.0,
    );

    setState(() {
      _markers.add(marker);
    });
  }

  String _getBusStatusEmoji(BusModel bus) {
    // Speed/traffic emojis based on status
    if (bus.status == 'FAST') return '⚡'; // Fast speed
    if (bus.status == 'TRAFFIC') return '🚦'; // In traffic
    if (bus.status == 'DELAYED') return '⏰'; // Delayed
    if (bus.status == 'ON_TIME') return '✅'; // On time
    return '🚌'; // Default bus emoji
  }

  Future<void> _showBusDetails(BusModel bus) async {
    final locationProvider =
        Provider.of<LocationProvider>(context, listen: false);

    if (locationProvider.currentLatitude == null ||
        locationProvider.currentLongitude == null) {
      await locationProvider.getCurrentLocation();
    }

    final userLat = locationProvider.currentLatitude;
    final userLng = locationProvider.currentLongitude;
    final hasUserLocation = userLat != null && userLng != null;
    final hasBusLocation = bus.currentLat != null && bus.currentLng != null;

    double? distanceKm;
    Duration? estimatedDuration;
    DateTime? estimatedArrivalTime;

    if (hasUserLocation && hasBusLocation) {
      final distanceMeters = Geolocator.distanceBetween(
        userLat,
        userLng,
        bus.currentLat!,
        bus.currentLng!,
      );
      distanceKm = distanceMeters / 1000;
      final assumedSpeedKmph = (bus.speedKmph ?? 35).clamp(15, 80).toDouble();
      final estimatedMinutes = ((distanceKm / assumedSpeedKmph) * 60).ceil();
      estimatedDuration = Duration(minutes: estimatedMinutes);
      estimatedArrivalTime = DateTime.now().add(estimatedDuration);
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: ListView(
            controller: scrollController,
            children: [
              // Header with Bus Number and Type
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bus.busNumber,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryColor,
                        ),
                      ),
                      Text(
                        bus.numberPlate,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: bus.busType == 'EXPRESS'
                          ? const Color(0xFF4CAF50)
                          : AppColors.primaryColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      bus.busType,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Current Status Section
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Current Status',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                        'Status', '${_getBusStatusEmoji(bus)} ${bus.status}'),
                    _buildInfoRow('Driver', bus.driverName ?? 'Not Assigned'),
                    _buildInfoRow('Crowd Level', bus.getCrowdStatus()),
                    if (bus.currentLat != null && bus.currentLng != null)
                      _buildInfoRow('Location',
                          '${bus.currentLat!.toStringAsFixed(5)}, ${bus.currentLng!.toStringAsFixed(5)}'),
                    if (bus.speedKmph != null)
                      _buildInfoRow(
                          'Speed', '${bus.speedKmph!.toStringAsFixed(1)} km/h'),
                    if (bus.estimatedArrival != null)
                      _buildInfoRow('ETA', _formatTime(bus.estimatedArrival!)),
                    if (distanceKm != null)
                      _buildInfoRow('Distance from You',
                          '${distanceKm.toStringAsFixed(2)} km'),
                    if (estimatedDuration != null)
                      _buildInfoRow('Estimated Duration',
                          '${estimatedDuration.inMinutes} min'),
                    if (estimatedArrivalTime != null)
                      _buildInfoRow('Estimated Arrival',
                          _formatTime(estimatedArrivalTime)),
                    if (!hasUserLocation)
                      _buildInfoRow('Distance from You',
                          'Tap My Location button to calculate'),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Next Stop and Route Information
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Route Information',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow('Route', bus.routeId),
                    _buildInfoRow('Next Stop', bus.nextStop ?? 'Unknown'),
                    if (bus.busType == 'NON_EXPRESS')
                      _buildInfoRow('Stop Type', 'All Stops'),
                    if (bus.busType == 'EXPRESS')
                      _buildInfoRow('Stop Type', 'Limited Stops'),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Intermediate Stops (for Non-Express only)
              if (bus.busType == 'NON_EXPRESS')
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Upcoming Stops',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 5, // Show next 5 stops
                        separatorBuilder: (_, __) =>
                            Divider(height: 1, color: Colors.grey[200]),
                        itemBuilder: (_, i) {
                          final stopNames = [
                            'Sangam Circle',
                            'Jayananagara 5th Block',
                            'Marenahahlii Petrol Bunk',
                            'Ragigudda Temple',
                            'East End Jayanagara',
                          ];
                          final times = [
                            '10:15',
                            '10:22',
                            '10:30',
                            '10:38',
                            '10:45'
                          ];
                          return Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: i == 0
                                        ? AppColors.primaryColor
                                        : Colors.grey[300],
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${i + 1}',
                                      style: TextStyle(
                                        color: i == 0
                                            ? Colors.white
                                            : Colors.grey[600],
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        stopNames[i],
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        'Arrival: ${times[i]}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),

              // Depot Timing Information
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Depot Arrival Timing',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildDepotTiming(
                        'Origin Depot', 'Banashankari Bus Station', '08:00 AM'),
                    const SizedBox(height: 8),
                    _buildDepotTiming(
                        'Destination', 'Ragigudda Temple', '11:30 AM'),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _centerOnBus(bus);
                      },
                      icon: const Icon(Icons.location_searching),
                      label: const Text('Center on Map'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.close),
                      label: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDepotTiming(String label, String depotName, String time) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.departure_board,
            color: AppColors.primaryColor,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
              Text(
                depotName,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Text(
          time,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryColor,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textLight,
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  void _centerOnBus(BusModel bus) {
    if (bus.currentLat != null &&
        bus.currentLng != null &&
        _mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(bus.currentLat!, bus.currentLng!),
          16,
        ),
      );
    }
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final locationProvider = Provider.of<LocationProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.bus != null ? 'Bus Location' : 'Route Buses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _initializeMap,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                AdaptiveMap(
                  initialLat: locationProvider.currentLatitude ?? 12.9716,
                  initialLng: locationProvider.currentLongitude ?? 77.5946,
                  initialZoom: 14,
                  gMarkers: _markers,
                  gPolylines: _polylines,
                  myLocationEnabled: true,
                  onMapCreated: (controller) {
                    if (controller is GoogleMapController) {
                      _mapController = controller;
                    }
                  },
                ),
                // Floating Action Buttons
                Positioned(
                  bottom: 20,
                  right: 20,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FloatingActionButton(
                        heroTag: 'location',
                        mini: true,
                        backgroundColor: Colors.white,
                        onPressed: () async {
                          final position =
                              await locationProvider.getCurrentLocation();
                          if (position != null && _mapController != null) {
                            setState(() {});
                            _mapController!.animateCamera(
                              CameraUpdate.newLatLng(
                                LatLng(position.latitude, position.longitude),
                              ),
                            );
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Your location updated. Tap a bus marker to view distance & ETA.'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          }
                        },
                        child: const Icon(
                          Icons.my_location,
                          color: AppColors.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FloatingActionButton(
                        heroTag: 'refresh',
                        mini: true,
                        backgroundColor: Colors.white,
                        onPressed: _initializeMap,
                        child: const Icon(
                          Icons.refresh,
                          color: AppColors.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
                // Bus count indicator
                if (_markers.isNotEmpty)
                  Positioned(
                    top: 20,
                    left: 20,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.directions_bus,
                            color: AppColors.primaryColor,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${_markers.length} ${_markers.length == 1 ? "Bus" : "Buses"}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                // Distance to you indicator when tracking a single bus
                if (widget.bus != null &&
                    widget.bus!.currentLat != null &&
                    widget.bus!.currentLng != null)
                  Positioned(
                    bottom: 20,
                    left: 20,
                    child: _buildDistanceToYou(widget.bus!),
                  ),
              ],
            ),
    );
  }

  Widget _buildDistanceToYou(BusModel bus) {
    final lp = Provider.of<LocationProvider>(context, listen: false);
    final myLat = lp.currentLatitude ?? 12.9716;
    final myLng = lp.currentLongitude ?? 77.5946;
    final distMeters = Geolocator.distanceBetween(
        myLat, myLng, bus.currentLat!, bus.currentLng!);
    final distKm = distMeters / 1000;
    final avgSpeed = (bus.speedKmph ?? 35).clamp(15, 80).toDouble();
    final eta = lp.calculateETA(distKm, averageSpeedKmh: avgSpeed);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.route, color: AppColors.primaryColor, size: 18),
          const SizedBox(width: 8),
          Text('${distKm.toStringAsFixed(1)} km • ETA ${eta.inMinutes} min'),
        ],
      ),
    );
  }
}
