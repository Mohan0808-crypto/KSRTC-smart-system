import 'dart:async';
import 'dart:math' as Math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../providers/bus_provider.dart';
import '../../providers/location_provider.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/map_icon_helper.dart';
import '../../models/bus_model.dart';
import '../../widgets/adaptive_map.dart';
import 'bus_map_screen.dart';

class TrackBusScreen extends StatefulWidget {
  const TrackBusScreen({super.key});

  @override
  State<TrackBusScreen> createState() => _TrackBusScreenState();
}

class _TrackBusScreenState extends State<TrackBusScreen> {
  final _searchController = TextEditingController();
  BusModel? _trackedBus;
  bool _isLoading = false;
  List<BusModel> _allBuses = [];
  List<BusModel> _busSuggestions = [];
  Timer? _debounce;

  // NEW: Real-time tracking variables
  Timer? _realtimeTimer;
  Map<String, dynamic>? _liveLocation;
  double? _userLat;
  double? _userLng;
  double? _distanceKm;
  final bool _autoRefreshEnabled = true;
  bool _showBusDetails = false;
  int? _etaMinutes;
  bool _showMapView = false;
  double? _bearing; // Direction angle from user to bus
  GoogleMapController? _mapController;
  BitmapDescriptor? _busIcon;
  BitmapDescriptor? _userPinIcon;
  List<LatLng> _routeDirectionPoints = [];
  LatLng? _originPoint;
  LatLng? _destinationPoint;
  String _mappedOriginName = '';
  String _mappedDestinationName = '';

  LatLng? _currentBusPoint() {
    if (_liveLocation == null) return null;
    final lat = double.tryParse(_liveLocation!['latitude']?.toString() ?? '');
    final lng = double.tryParse(_liveLocation!['longitude']?.toString() ?? '');
    if (lat == null || lng == null) return null;
    return LatLng(lat, lng);
  }

  Future<void> _fitMapToRouteAndBus() async {
    if (!mounted || _mapController == null || !_showMapView) return;

    final points = <LatLng>[];
    if (_originPoint != null) points.add(_originPoint!);
    if (_destinationPoint != null) points.add(_destinationPoint!);

    final busPoint = _currentBusPoint();
    if (busPoint != null) points.add(busPoint);

    if (points.isEmpty) return;

    if (points.length == 1) {
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(points.first, 15),
      );
      return;
    }

    var minLat = points.first.latitude;
    var maxLat = points.first.latitude;
    var minLng = points.first.longitude;
    var maxLng = points.first.longitude;

    for (final point in points.skip(1)) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }

    if ((maxLat - minLat).abs() < 0.0005) {
      minLat -= 0.002;
      maxLat += 0.002;
    }
    if ((maxLng - minLng).abs() < 0.0005) {
      minLng -= 0.002;
      maxLng += 0.002;
    }

    await _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        80,
      ),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _realtimeTimer?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadCustomIcons();
    _searchController.addListener(_onSearchChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _warmupBuses());
  }

  Future<void> _loadCustomIcons() async {
    _busIcon = await MapIconHelper.createRealtimeBusFrontIcon(size: 120);
    _userPinIcon = await MapIconHelper.createUserPinIcon(size: 120);
    if (mounted) setState(() {});
  }

  Future<void> _warmupBuses() async {
    final busProvider = Provider.of<BusProvider>(context, listen: false);
    if (busProvider.buses.isEmpty) {
      await busProvider.fetchBuses();
    }
    setState(() {
      _allBuses = List<BusModel>.from(busProvider.buses);
    });
    _filterSuggestions();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), _filterSuggestions);
  }

  void _filterSuggestions() {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      setState(() => _busSuggestions = []);
      return;
    }

    final source = _allBuses.isNotEmpty
        ? _allBuses
        : Provider.of<BusProvider>(context, listen: false).buses;

    final filtered = source
        .where((b) =>
            b.busNumber.toLowerCase().contains(query) ||
            b.numberPlate.toLowerCase().contains(query))
        .take(8)
        .toList();

    setState(() => _busSuggestions = filtered);
  }

  Future<void> _searchBus() async {
    if (_searchController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter bus number'),
          backgroundColor: AppColors.warningColor,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final busProvider = Provider.of<BusProvider>(context, listen: false);
    if (_allBuses.isEmpty && busProvider.buses.isEmpty) {
      await busProvider.fetchBuses();
      _allBuses = List<BusModel>.from(busProvider.buses);
    }
    final bus =
        await busProvider.trackBusByNumber(_searchController.text.trim());

    setState(() {
      _trackedBus = bus;
      _isLoading = false;
      if (bus == null) {
        _routeDirectionPoints = [];
        _originPoint = null;
        _destinationPoint = null;
        _mappedOriginName = '';
        _mappedDestinationName = '';
      }
    });

    // NEW: Start real-time location updates
    if (bus != null) {
      final busNo =
          bus.numberPlate.isNotEmpty ? bus.numberPlate : bus.busNumber;
      _startLiveTracking(busNo);
      _getUserLocation();
      await _loadRouteDirection(bus);
    }
  }

  Future<void> _loadRouteDirection(BusModel bus) async {
    try {
      final plate = bus.numberPlate.trim();
      if (plate.isEmpty) {
        return;
      }

      final response = await ApiService.get(
        '/tracking/buses/track',
        requiresAuth: true,
        queryParams: {'number_plate': plate},
      );

      if (response['success'] != true) return;
      final trip = response['trip'] as Map<String, dynamic>?;
      if (trip == null) return;

      final stops = trip['route_stops'] as List<dynamic>? ?? [];
      final points = <LatLng>[];

      for (final stop in stops) {
        final lat = double.tryParse(stop['lat']?.toString() ?? '');
        final lng = double.tryParse(stop['lng']?.toString() ?? '');
        if (lat == null || lng == null) continue;
        if (lat == 0.0 && lng == 0.0) continue;
        points.add(LatLng(lat, lng));
      }

      final originLat = double.tryParse(trip['origin_lat']?.toString() ?? '');
      final originLng = double.tryParse(trip['origin_lng']?.toString() ?? '');
      final destLat =
          double.tryParse(trip['destination_lat']?.toString() ?? '');
      final destLng =
          double.tryParse(trip['destination_lng']?.toString() ?? '');

      setState(() {
        _routeDirectionPoints = points;
        _originPoint = (originLat != null && originLng != null)
            ? LatLng(originLat, originLng)
            : null;
        _destinationPoint = (destLat != null && destLng != null)
            ? LatLng(destLat, destLng)
            : null;
        _mappedOriginName = (trip['origin'] ?? '').toString();
        _mappedDestinationName = (trip['destination'] ?? '').toString();
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _fitMapToRouteAndBus();
      });
    } catch (e) {
      debugPrint('⚠️ Failed to load route direction: $e');
    }
  }

  // NEW: Start fetching live bus location every 5 seconds
  void _startLiveTracking(String busNumber) {
    _realtimeTimer?.cancel();

    _realtimeTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      try {
        final response = await ApiService.get('/location/trackBus/$busNumber');

        if (response['success'] && response['data'] != null) {
          final data = response['data'];
          setState(() {
            _liveLocation = data;
          });

          WidgetsBinding.instance.addPostFrameCallback((_) {
            _fitMapToRouteAndBus();
          });

          // Calculate distance if we have user location
          if (_userLat != null &&
              _userLng != null &&
              data['latitude'] != null &&
              data['longitude'] != null) {
            _calculateDistance(
              _userLat!,
              _userLng!,
              double.parse(data['latitude'].toString()),
              double.parse(data['longitude'].toString()),
            );
          }

          debugPrint(
              '📍 Live update: lat=${data['latitude']}, lng=${data['longitude']}, crowd=${data['crowd_level']}');
        }
      } catch (e) {
        debugPrint('⚠️ Live tracking update failed: $e');
      }
    });
  }

  // NEW: Get user's current location
  Future<void> _getUserLocation() async {
    try {
      final locationProvider =
          Provider.of<LocationProvider>(context, listen: false);
      await locationProvider.getCurrentLocation();

      setState(() {
        _userLat = locationProvider.currentLatitude;
        _userLng = locationProvider.currentLongitude;
      });

      debugPrint('📍 User location: $_userLat, $_userLng');
    } catch (e) {
      debugPrint('⚠️ Failed to get user location: $e');
    }
  }

  // NEW: Calculate distance between user and bus using Haversine formula
  void _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371; // Earth's radius in km
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    final a = Math.sin(dLat / 2) * Math.sin(dLat / 2) +
        Math.cos(_toRadians(lat1)) *
            Math.cos(_toRadians(lat2)) *
            Math.sin(dLon / 2) *
            Math.sin(dLon / 2);
    final c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));

    final distanceKm = (R * c);
    final bearing = _calculateBearing(lat1, lon1, lat2, lon2);
    setState(() {
      _distanceKm = distanceKm;
      _etaMinutes = _estimateEtaMinutes(distanceKm);
      _bearing = bearing;
    });
  }

  // Calculate bearing (direction) from user to bus
  double _calculateBearing(double lat1, double lon1, double lat2, double lon2) {
    final dLon = _toRadians(lon2 - lon1);
    final lat1Rad = _toRadians(lat1);
    final lat2Rad = _toRadians(lat2);

    final y = Math.sin(dLon) * Math.cos(lat2Rad);
    final x = Math.cos(lat1Rad) * Math.sin(lat2Rad) -
        Math.sin(lat1Rad) * Math.cos(lat2Rad) * Math.cos(dLon);

    double bearing = Math.atan2(y, x);
    bearing = (bearing * 180 / Math.pi + 360) % 360; // Convert to 0-360 degrees
    return bearing;
  }

  // Get cardinal direction from bearing
  String _getCardinalDirection(double? bearing) {
    if (bearing == null) return '?';
    if (bearing < 22.5 || bearing >= 337.5) return 'N';
    if (bearing < 67.5) return 'NE';
    if (bearing < 112.5) return 'E';
    if (bearing < 157.5) return 'SE';
    if (bearing < 202.5) return 'S';
    if (bearing < 247.5) return 'SW';
    if (bearing < 292.5) return 'W';
    return 'NW';
  }

  int? _estimateEtaMinutes(double distanceKm) {
    if (distanceKm.isNaN || distanceKm.isInfinite) return null;
    const averageSpeedKmH = 30.0;
    final hours = distanceKm / averageSpeedKmH;
    final minutes = (hours * 60).round();
    if (minutes < 1) return 1;
    return minutes;
  }

  double _toRadians(double degrees) => degrees * Math.pi / 180;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🚌 Track a Bus',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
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
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: AppColors.secondaryColor,
              shape: BoxShape.circle,
            ),
            child: const Text(
              'SOS',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Section
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Search Vehicle Number',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Eg : KA57F1111',
                    hintStyle: const TextStyle(color: Colors.grey),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.grey),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.grey),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide:
                          const BorderSide(color: AppColors.primaryColor),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  textCapitalization: TextCapitalization.characters,
                  onSubmitted: (_) => _searchBus(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _searchBus,
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Search'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const BusMapScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.map, size: 18),
                        label: const Text('Map'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryColor,
                          side: const BorderSide(color: AppColors.primaryColor),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_busSuggestions.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _busSuggestions.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final bus = _busSuggestions[i];
                        return ListTile(
                          leading: const Icon(Icons.directions_bus,
                              color: AppColors.primaryColor),
                          title: Text(bus.busNumber),
                          subtitle: Text(bus.routeId),
                          trailing: Text(bus.busType,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          onTap: () {
                            _searchController.text = bus.busNumber;
                            _busSuggestions.clear();
                            setState(() {});
                            _searchBus();
                          },
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Results Section
          Expanded(
            child: _trackedBus == null
                ? const Center(
                    child: Text(
                      'Enter bus number to track',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 16,
                      ),
                    ),
                  )
                : _buildMapView(
                    _trackedBus!), // Always show map when bus is tracked
          ),
        ],
      ),
      // Floating action button to toggle map view
      floatingActionButton: _trackedBus != null
          ? FloatingActionButton.extended(
              onPressed: () {
                setState(() => _showMapView = !_showMapView);
              },
              icon: Icon(_showMapView ? Icons.list : Icons.map),
              label: Text(_showMapView ? 'Show Details' : 'Show Map'),
              backgroundColor: AppColors.primaryColor,
              tooltip: _showMapView ? 'View Bus Details' : 'View on Map',
            )
          : null,
    );
  }

  // NEW: Build map view showing user location, bus location, and distance
  Widget _buildMapView(BusModel bus) {
    final markers = <Marker>{};
    final polylines = <Polyline>{};

    if (_originPoint != null) {
      markers.add(Marker(
        markerId: const MarkerId('route_origin'),
        position: _originPoint!,
        infoWindow: InfoWindow(
          title: '🟢 Origin',
          snippet: _mappedOriginName.isNotEmpty ? _mappedOriginName : null,
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
      ));
    }

    if (_destinationPoint != null) {
      markers.add(Marker(
        markerId: const MarkerId('route_destination'),
        position: _destinationPoint!,
        infoWindow: InfoWindow(
          title: '🔴 Destination',
          snippet:
              _mappedDestinationName.isNotEmpty ? _mappedDestinationName : null,
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      ));
    }

    if (_routeDirectionPoints.length > 1) {
      polylines.add(
        Polyline(
          polylineId: const PolylineId('route_direction_line'),
          points: _routeDirectionPoints,
          color: Colors.blue,
          width: 5,
        ),
      );
    } else if (_originPoint != null && _destinationPoint != null) {
      polylines.add(
        Polyline(
          polylineId: const PolylineId('route_direction_fallback_line'),
          points: [_originPoint!, _destinationPoint!],
          color: Colors.blue,
          width: 5,
        ),
      );
    }

    // Add user location marker (custom blue pin)
    if (_userLat != null && _userLng != null) {
      markers.add(Marker(
        markerId: const MarkerId('user'),
        position: LatLng(_userLat!, _userLng!),
        infoWindow: const InfoWindow(title: '📍 You are here'),
        icon: _userPinIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
      ));
    }

    // Add bus location marker (custom red bus)
    if (_liveLocation != null &&
        _liveLocation!['latitude'] != null &&
        _liveLocation!['longitude'] != null) {
      final busLat = double.parse(_liveLocation!['latitude'].toString());
      final busLng = double.parse(_liveLocation!['longitude'].toString());

      // Build info snippet with distance and ETA
      String snippet = bus.numberPlate;
      if (_distanceKm != null) {
        snippet += ' • ${_distanceKm!.toStringAsFixed(2)} km away';
      }
      if (_etaMinutes != null) {
        snippet += ' • ~${_etaMinutes!} min';
      }
      if (_bearing != null) {
        snippet += ' • ${_getCardinalDirection(_bearing)}';
      }

      markers.add(Marker(
        markerId: const MarkerId('bus'),
        position: LatLng(busLat, busLng),
        infoWindow: InfoWindow(
          title: '🚌 ${bus.busNumber} - ${bus.routeId}',
          snippet: snippet,
        ),
        icon: _busIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        onTap: () {
          // Show bus details in bottom sheet when bus marker is tapped
          showModalBottomSheet(
            context: context,
            backgroundColor: Colors.transparent,
            builder: (context) => Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '🚌 ${bus.busNumber}',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryColor,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const Divider(),
                    _buildModalRow('Number Plate', bus.numberPlate),
                    _buildModalRow('Route', bus.routeId),
                    _buildModalRow(
                      'Mode',
                      (_liveLocation?['bus_type']?.toString().isNotEmpty ==
                          true)
                        ? _liveLocation!['bus_type'].toString()
                        : bus.busType),
                    _buildModalRow('Driver', bus.driverName ?? 'Unknown'),
                    _buildModalRow('Status', bus.status),
                    if (_distanceKm != null) ...[
                      const Divider(),
                      _buildModalRow('Distance from You',
                          '${_distanceKm!.toStringAsFixed(2)} km'),
                      if (_etaMinutes != null)
                        _buildModalRow('Estimated Time', '$_etaMinutes min'),
                      if (_bearing != null)
                        _buildModalRow('Direction',
                            '${_getCardinalDirection(_bearing)} (${_bearing!.toStringAsFixed(0)}°)'),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ));

      // Add polyline between user and bus
      if (_userLat != null && _userLng != null) {
        polylines.add(Polyline(
          polylineId: const PolylineId('distance_line'),
          points: [
            LatLng(_userLat!, _userLng!),
            LatLng(busLat, busLng),
          ],
          color: AppColors.primaryColor,
          width: 3,
        ));
      }
    }

    final initialLat = _userLat ?? 12.9716;
    final initialLng = _userLng ?? 77.5946;

    return Stack(
      children: [
        AdaptiveMap(
          initialLat: initialLat,
          initialLng: initialLng,
          initialZoom: 15,
          gMarkers: markers,
          gPolylines: polylines,
          myLocationEnabled: true,
          onMapCreated: (controller) {
            _mapController = controller;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _fitMapToRouteAndBus();
            });
          },
        ),
        // User Location Info Card - Top Left
        if (_userLat != null && _userLng != null) ...[
          Positioned(
            top: 16,
            left: 16,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                border: Border.all(color: Colors.blue, width: 2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.my_location, color: Colors.blue, size: 18),
                      SizedBox(width: 6),
                      Text(
                        'Your Location',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_userLat!.toStringAsFixed(4)}, ${_userLng!.toStringAsFixed(4)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.black87,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        // Bus Info Card - Top Right
        Positioned(
          top: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppColors.primaryColor, width: 2),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bus.busNumber,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  bus.numberPlate,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.grey,
                  ),
                ),
                if (_mappedOriginName.isNotEmpty ||
                    _mappedDestinationName.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 180,
                    child: Text(
                      '${_mappedOriginName.isEmpty ? '-' : _mappedOriginName} → ${_mappedDestinationName.isEmpty ? '-' : _mappedDestinationName}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        // My Location Button - Right side middle
        Positioned(
          right: 16,
          top: MediaQuery.of(context).size.height * 0.4,
          child: Column(
            children: [
              // User location with distance button
              if (_userLat != null && _userLng != null)
                Tooltip(
                  message: 'Your location & distance to bus',
                  child: FloatingActionButton(
                    heroTag: 'user_distance',
                    mini: false,
                    backgroundColor: Colors.purple,
                    onPressed: () {
                      // Show distance info
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Row(
                            children: [
                              Icon(Icons.my_location, color: Colors.purple),
                              SizedBox(width: 8),
                              Text('Your Location to Bus'),
                            ],
                          ),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildModalRow('Your Location',
                                  '${_userLat!.toStringAsFixed(4)}, ${_userLng!.toStringAsFixed(4)}'),
                              const Divider(),
                              if (_distanceKm != null) ...[
                                _buildModalRow('📍 Distance',
                                    '${_distanceKm!.toStringAsFixed(2)} km'),
                                if (_etaMinutes != null)
                                  _buildModalRow('⏱️ Estimated Time',
                                      '$_etaMinutes minutes'),
                                if (_bearing != null)
                                  _buildModalRow('🧭 Direction',
                                      '${_getCardinalDirection(_bearing)} (${_bearing!.toStringAsFixed(0)}°)'),
                              ] else ...[
                                const Text('Calculating distance...',
                                    style: TextStyle(color: Colors.grey)),
                              ],
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Close'),
                            ),
                          ],
                        ),
                      );
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.person_pin_circle,
                            size: 20, color: Colors.white),
                        if (_distanceKm != null)
                          Text(
                            '${_distanceKm!.toStringAsFixed(1)}km',
                            style: const TextStyle(
                                fontSize: 9,
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              // Center on my location button
              FloatingActionButton(
                heroTag: 'my_location',
                mini: true,
                backgroundColor: Colors.white,
                onPressed: () async {
                  if (_userLat != null &&
                      _userLng != null &&
                      _mapController != null) {
                    await _mapController!.animateCamera(
                      CameraUpdate.newLatLngZoom(
                        LatLng(_userLat!, _userLng!),
                        16,
                      ),
                    );
                  } else {
                    // Try to get location if not available
                    await _getUserLocation();
                    if (_userLat != null &&
                        _userLng != null &&
                        _mapController != null) {
                      await _mapController!.animateCamera(
                        CameraUpdate.newLatLngZoom(
                          LatLng(_userLat!, _userLng!),
                          16,
                        ),
                      );
                    }
                  }
                },
                child: const Icon(Icons.my_location,
                    color: AppColors.primaryColor),
              ),
              const SizedBox(height: 8),
              // Center on bus button
              FloatingActionButton(
                heroTag: 'bus_location',
                mini: true,
                backgroundColor: Colors.white,
                onPressed: () {
                  if (_liveLocation != null && _mapController != null) {
                    final busLat =
                        double.parse(_liveLocation!['latitude'].toString());
                    final busLng =
                        double.parse(_liveLocation!['longitude'].toString());
                    _mapController!.animateCamera(
                      CameraUpdate.newLatLngZoom(
                        LatLng(busLat, busLng),
                        16,
                      ),
                    );
                  }
                },
                child: const Icon(Icons.directions_bus, color: Colors.red),
              ),
              const SizedBox(height: 8),
              FloatingActionButton(
                heroTag: 'fit_route',
                mini: true,
                backgroundColor: Colors.white,
                onPressed: () async {
                  await _fitMapToRouteAndBus();
                },
                child: const Icon(Icons.fit_screen,
                    color: AppColors.primaryColor),
              ),
            ],
          ),
        ),
        // Distance and ETA card at bottom
        Positioned(
          bottom: 16,
          left: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.orange.shade50, Colors.red.shade50],
              ),
              border: Border.all(color: Colors.orange, width: 2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Distance',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _distanceKm == null
                              ? 'Calculating...'
                              : '${_distanceKm!.toStringAsFixed(2)} km',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Estimated Time',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _etaMinutes == null
                              ? 'Calculating...'
                              : '${_etaMinutes!} min',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Direction',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _bearing == null
                              ? 'N/A'
                              : '${_getCardinalDirection(_bearing)} (${_bearing!.toStringAsFixed(0)}°)',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.deepPurple,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Direction arrow
                if (_bearing != null)
                  Center(
                    child: Transform.rotate(
                      angle: (_bearing! * Math.pi / 180),
                      child: Container(
                        width: 40,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.blue.shade300,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.arrow_upward,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                // Action button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setState(() => _showMapView = false);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.info_outline,
                        size: 18, color: Colors.white),
                    label: const Text(
                      'View Bus Details',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBusDetails(BusModel bus) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // BIG PROMINENT MAP BUTTON - Always visible first
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.purple.shade100, Colors.blue.shade100],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.purple.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                const Icon(Icons.map, size: 48, color: Colors.purple),
                const SizedBox(height: 12),
                const Text(
                  'View Location & Distance on Map',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.purple,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _distanceKm != null
                      ? '${_distanceKm!.toStringAsFixed(2)} km away • ${_etaMinutes ?? "?"} min'
                      : 'See bus location, distance & direction',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setState(() => _showMapView = true);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 5,
                    ),
                    icon: const Icon(Icons.navigation,
                        size: 28, color: Colors.white),
                    label: const Text(
                      'SHOW ON MAP',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // NEW: Your Location Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.purple.shade50, Colors.blue.shade50],
              ),
              border: Border.all(color: Colors.purple, width: 2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.my_location, color: Colors.purple, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'YOUR LOCATION',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.purple,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    // Refresh location button
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.purple),
                      onPressed: () async {
                        await _getUserLocation();
                      },
                      tooltip: 'Refresh Location',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_userLat != null && _userLng != null) ...[
                  _buildLiveInfoRow(
                      'Your Latitude', _userLat!.toStringAsFixed(4)),
                  _buildLiveInfoRow(
                      'Your Longitude', _userLng!.toStringAsFixed(4)),
                  const SizedBox(height: 12),
                  // View on Map button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        setState(() => _showMapView = true);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(Icons.map, color: Colors.white),
                      label: const Text(
                        'View on Map with Distance & Direction',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ] else ...[
                  _buildLiveInfoRow('Location', 'Getting your location...'),
                  const SizedBox(height: 8),
                  const Text(
                    'Please allow location permission to see distance and map',
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                        fontStyle: FontStyle.italic),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // NEW: Distance & ETA from Your Location
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.orange.shade50, Colors.red.shade50],
              ),
              border: Border.all(color: Colors.orange, width: 2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.directions, color: Colors.orange, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'DISTANCE & TIME FROM YOU',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Distance
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '📍 Distance',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        _distanceKm == null
                            ? 'Calculating...'
                            : '${_distanceKm!.toStringAsFixed(2)} km',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                ),
                // ETA
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '⏱️ Estimated Time',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        _etaMinutes == null
                            ? 'Calculating...'
                            : '${_etaMinutes!} minutes',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
                // View on Map Button
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() => _showMapView = true);
                  },
                  icon: const Icon(Icons.map),
                  label: const Text('View on Map'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Live Location Card
          if (_liveLocation != null) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade50, Colors.blue.shade50],
                ),
                border: Border.all(color: Colors.green, width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          color: Colors.green, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'BUS LOCATION',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                          fontSize: 14,
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        onTap: () {
                          setState(() {
                            _showBusDetails = !_showBusDetails;
                          });
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.green.shade300),
                          ),
                          child: Icon(
                            Icons.directions_bus,
                            color: _showBusDetails
                                ? Colors.green
                                : Colors.grey.shade700,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_liveLocation!['driver_name'] != null ||
                      _liveLocation!['driver_username'] != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade100,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.shade300),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.person,
                              color: Colors.blue, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Driver',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.black54,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  (_liveLocation!['driver_name'] ??
                                          _liveLocation!['driver_username']) ??
                                      'N/A',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                if (_liveLocation!['driver_phone'] != null)
                                  Text(
                                    _liveLocation!['driver_phone'],
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black54,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  _buildLiveInfoRow('Bus Latitude',
                      _liveLocation!['latitude']?.toString() ?? 'N/A'),
                  _buildLiveInfoRow('Bus Longitude',
                      _liveLocation!['longitude']?.toString() ?? 'N/A'),
                  if (_liveLocation!['crowd_level'] != null)
                    _buildLiveInfoRow('Crowd Level',
                        _liveLocation!['crowd_level'] ?? 'MEDIUM'),
                  if (_liveLocation!['next_stop'] != null)
                    _buildLiveInfoRow(
                        'Next Stop', _liveLocation!['next_stop'] ?? 'Unknown'),
                  _buildLiveInfoRow(
                      'Last Updated', _formatTime(DateTime.now())),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
          if (!_showBusDetails)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.route,
                          color: AppColors.primaryColor, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Distance & ETA',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryColor,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildLiveInfoRow('Bus', bus.busNumber),
                  _buildLiveInfoRow(
                    'Distance',
                    _distanceKm == null
                        ? 'Calculating...'
                        : '${_distanceKm!.toStringAsFixed(2)} km',
                  ),
                  _buildLiveInfoRow(
                    'ETA',
                    _etaMinutes == null
                        ? 'Calculating...'
                        : '${_etaMinutes!} min',
                  ),
                ],
              ),
            )
          else
            GestureDetector(
              onTap: () {
                _showBusDetailsModal(bus);
              },
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                  border: Border.all(color: Colors.green.shade200, width: 2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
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
                              const SizedBox(height: 4),
                              Text(
                                'Tap to view more details',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: bus.busType == 'EXPRESS'
                                ? AppColors.expressBusColor
                                : AppColors.normalBusColor,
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
                    const SizedBox(height: 16),
                    _buildInfoRow('Driver', bus.driverName ?? 'Not Assigned'),
                    _buildInfoRow('Route', bus.routeId ?? 'Unknown'),
                    _buildInfoRow('Crowd Level', bus.getCrowdStatus()),
                    // USER LOCATION & DISTANCE INFO
                    if (_userLat != null && _userLng != null) ...[
                      const Divider(thickness: 2, color: Colors.purple),
                      _buildInfoRow('👤 Your Location',
                          '${_userLat!.toStringAsFixed(4)}, ${_userLng!.toStringAsFixed(4)}'),
                      if (_distanceKm != null)
                        _buildInfoRow('📍 Distance from You',
                            '${_distanceKm!.toStringAsFixed(2)} km'),
                      if (_etaMinutes != null)
                        _buildInfoRow(
                            '⏱️ Estimated Arrival', '$_etaMinutes minutes'),
                      if (_bearing != null)
                        _buildInfoRow('🧭 Direction',
                            '${_getCardinalDirection(_bearing)} (${_bearing!.toStringAsFixed(0)}°)'),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 20),
          // Track on Map Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BusMapScreen(bus: bus),
                  ),
                );
              },
              icon: const Icon(Icons.map),
              label: const Text('Track on Map'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // NEW: Show bus details modal when bus card is tapped
  void _showBusDetailsModal(BusModel bus) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Bus Details',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      Text(bus.busNumber,
                          style: TextStyle(
                              fontSize: 14, color: Colors.grey.shade600)),
                    ],
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.close),
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: 16),

              // Bus Info
              _buildModalRow('Bus Number', bus.busNumber),
              _buildModalRow('Number Plate', bus.numberPlate),
              _buildModalRow('Bus Type', bus.busType),
              _buildModalRow('Route', bus.routeId ?? 'Unknown'),
              _buildModalRow('Driver', bus.driverName ?? 'Not Assigned'),
              _buildModalRow(
                  'Distance',
                  _distanceKm == null
                      ? 'Calculating...'
                      : '${_distanceKm!.toStringAsFixed(2)} km'),
              _buildModalRow(
                  'ETA',
                  _etaMinutes == null
                      ? 'Calculating...'
                      : '${_etaMinutes!} min'),
              _buildModalRow('Status', bus.status),
              _buildModalRow('Crowd Level', bus.getCrowdStatus()),

              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => BusMapScreen(bus: bus),
                      ),
                    );
                  },
                  icon: const Icon(Icons.map),
                  label: const Text('View on Map'),
                  style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper for modal rows
  Widget _buildModalRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
          Text(value,
              style:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textLight,
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: valueColor ?? AppColors.textDark,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // NEW: Helper for live location info display
  Widget _buildLiveInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 13,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.black87,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
