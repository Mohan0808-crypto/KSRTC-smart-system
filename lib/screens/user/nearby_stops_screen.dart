import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../widgets/adaptive_map.dart';
import '../../providers/location_provider.dart';
import '../../models/depot_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/map_icon_helper.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';

class NearbyStopsScreen extends StatefulWidget {
  const NearbyStopsScreen({super.key});

  @override
  State<NearbyStopsScreen> createState() => _NearbyStopsScreenState();
}

class _NearbyStopsScreenState extends State<NearbyStopsScreen> {
  static const double _nearbyDepotMaxDistanceKm = 30.0;

  List<DepotModel> _allDepots = [];
  List<DepotModel> _depotsMissingCoords = [];
  List<Map<String, dynamic>> _nearbyStops = [];
  bool _isLoading = true;
  CameraPosition? _initialCamera;
  BitmapDescriptor? _userPinIcon;
  BitmapDescriptor? _depotPinIcon;
  GoogleMapController? _mapController;
  Set<Polyline> _routePolylines = {};

  @override
  void initState() {
    super.initState();
    _loadUserIcon();
    _loadNearbyStops();
  }

  double _toDouble(dynamic value, double fallback) {
    if (value is num) return value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(value.trim());
      if (parsed != null) return parsed;

      final numericMatch = RegExp(r'-?\d+(?:\.\d+)?').firstMatch(value);
      if (numericMatch != null) {
        final extracted = double.tryParse(numericMatch.group(0)!);
        if (extracted != null) return extracted;
      }
    }
    return fallback;
  }

  bool _isValidCoord(double lat, double lng) {
    if (lat.isNaN || lng.isNaN) return false;
    if (lat.abs() > 90 || lng.abs() > 180) return false;
    if (lat == 0.0 && lng == 0.0) return false;
    return true;
  }

  LatLng? _getFallbackDepotCoords(String name, String location) {
    final normalized = '${name.toLowerCase()} ${location.toLowerCase()}'
        .replaceAll('-', ' ')
        .replaceAll('_', ' ');

    if (normalized.contains('harohalli')) {
      return const LatLng(12.7393, 77.4180);
    }

    if (normalized.contains('kanakapura') ||
        normalized.contains('kankapura') ||
        normalized.contains('kanakpura') ||
        normalized.contains('kanakapur')) {
      return const LatLng(12.5411, 77.4155);
    }

    return null;
  }

  bool _isDepotMatch(DepotModel existing, DepotModel critical) {
    final name = existing.depotName.toLowerCase();
    final location = existing.location.toLowerCase();

    if (existing.id == critical.id) return true;

    if (critical.location.toLowerCase() == 'kanakapura') {
      return name.contains('kanakapura') ||
          name.contains('kankapura') ||
          name.contains('kanakpura') ||
          location.contains('kanakapura') ||
          location.contains('kankapura') ||
          location.contains('kanakpura');
    }

    if (critical.location.toLowerCase() == 'harohalli') {
      return name.contains('harohalli') || location.contains('harohalli');
    }

    return name.contains(critical.location.toLowerCase()) ||
        location.contains(critical.location.toLowerCase());
  }

  void _ensureCriticalDepotsPresent() {
    final criticalDepots = <DepotModel>[
      DepotModel(
        id: 42,
        depotName: 'Kanakapura Depot',
        location: 'Kanakapura',
        latitude: 12.5411,
        longitude: 77.4155,
      ),
      DepotModel(
        id: 43,
        depotName: 'Harohalli Depot',
        location: 'Harohalli',
        latitude: 12.7393,
        longitude: 77.4180,
      ),
    ];

    for (final critical in criticalDepots) {
      final existingIndex =
          _allDepots.indexWhere((d) => _isDepotMatch(d, critical));

      if (existingIndex == -1) {
        _allDepots.add(critical);
      } else {
        final existing = _allDepots[existingIndex];
        _allDepots[existingIndex] = DepotModel(
          id: existing.id ?? critical.id,
          depotName: existing.depotName,
          location: existing.location,
          latitude: critical.latitude,
          longitude: critical.longitude,
          phone: existing.phone,
          email: existing.email,
          totalBuses: existing.totalBuses,
          activeBuses: existing.activeBuses,
          totalDrivers: existing.totalDrivers,
          isActive: existing.isActive,
        );
      }
    }
  }

  Future<void> _loadUserIcon() async {
    _userPinIcon = await MapIconHelper.createUserPinIcon(size: 120);
    _depotPinIcon = await MapIconHelper.createDepotIcon(emoji: '🏠', size: 100);
    if (mounted) setState(() {});
  }

  Future<void> _loadNearbyStops() async {
    setState(() => _isLoading = true);

    final locationProvider =
        Provider.of<LocationProvider>(context, listen: false);

    // Force fresh GPS location - improved location fetching
    try {
      bool hasPermission = await locationProvider.checkPermissions();

      if (hasPermission) {
        // Try to get GPS location with timeout
        int retries = 0;
        while (locationProvider.currentPosition == null && retries < 3) {
          await locationProvider.getCurrentLocation(useGPS: true);
          if (locationProvider.currentPosition == null) {
            retries++;
            await Future.delayed(const Duration(seconds: 1));
          }
        }
      }
    } catch (e) {
      debugPrint('Error getting location: $e');
    }

    // Load depots from backend - ensure ALL depots are loaded
    try {
      final depotResp = await ApiService.get('/depots', requiresAuth: false);
      if (depotResp['success'] == true && depotResp['data'] is List) {
        _allDepots =
            List<Map<String, dynamic>>.from(depotResp['data']).map((d) {
          final depotName =
              (d['depot_name'] ?? d['name'] ?? d['depotName'] ?? 'Depot')
                  .toString();
          final depotLocation =
              (d['location'] ?? d['address'] ?? d['area'] ?? '').toString();

          double lat = _toDouble(
            d['latitude'] ?? d['lat'] ?? d['depot_latitude'] ?? d['depotLat'],
            0.0,
          );
          double lng = _toDouble(
            d['longitude'] ?? d['lng'] ?? d['depot_longitude'] ?? d['depotLng'],
            0.0,
          );

          if (!_isValidCoord(lat, lng)) {
            final fallback = _getFallbackDepotCoords(depotName, depotLocation);
            if (fallback != null) {
              lat = fallback.latitude;
              lng = fallback.longitude;
            }
          }

          return DepotModel(
            id: d['id'] ?? 0,
            depotName: depotName,
            location: depotLocation,
            latitude: lat,
            longitude: lng,
            phone: d['phone'] ?? '',
            totalBuses: d['total_buses'] ?? d['total_drivers'] ?? 0,
            activeBuses: d['active_buses'] ?? d['active_drivers'] ?? 0,
          );
        }).toList();

        _ensureCriticalDepotsPresent();

        // Filter out depots with invalid coordinates
        _depotsMissingCoords = _allDepots
            .where((d) => !_isValidCoord(d.latitude, d.longitude))
            .toList();

        debugPrint(
            '✅ Loaded ${_allDepots.length} depots, ${_depotsMissingCoords.length} missing coordinates');
      }
    } catch (e) {
      debugPrint('❌ Error loading depots: $e');
    }

    if (locationProvider.currentPosition != null) {
      // Sort depots by distance from user
      _allDepots.sort((a, b) {
        final distA = locationProvider.calculateDistance(
          locationProvider.currentLatitude!,
          locationProvider.currentLongitude!,
          a.latitude,
          a.longitude,
        );
        final distB = locationProvider.calculateDistance(
          locationProvider.currentLatitude!,
          locationProvider.currentLongitude!,
          b.latitude,
          b.longitude,
        );
        return distA.compareTo(distB);
      });

      // Load nearby bus stops from API
      final resp = await ApiService.getNearbyStops(
        locationProvider.currentLatitude!,
        locationProvider.currentLongitude!,
        radius: 50.0, // Show all within 50km
      );
      if (resp['success'] == true && resp['data'] is List) {
        _nearbyStops = List<Map<String, dynamic>>.from(resp['data']);
      } else {
        _nearbyStops = [];
      }

      // Prepare initial camera position
      _initialCamera = CameraPosition(
        target: LatLng(locationProvider.currentLatitude!,
            locationProvider.currentLongitude!),
        zoom: 13,
      );
    } else {
      _nearbyStops = [];
      _initialCamera = const CameraPosition(
        target:
            LatLng(AppConstants.defaultLatitude, AppConstants.defaultLongitude),
        zoom: 11,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Using default location. Please enable location access.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }

    setState(() => _isLoading = false);

    _fitMapToNearbyDepots(locationProvider);
  }

  Future<void> _goToUserLocation() async {
    final locationProvider =
        Provider.of<LocationProvider>(context, listen: false);

    await _loadNearbyStops();

    if (!mounted) return;

    final lat = locationProvider.currentLatitude;
    final lng = locationProvider.currentLongitude;

    if (_mapController != null && lat != null && lng != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(lat, lng), 15),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not get current GPS location'),
        backgroundColor: Colors.orange,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locationProvider = Provider.of<LocationProvider>(context);
    final nearestDepots = _getNearestDepots(locationProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('📍 Nearby Stops',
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
                  color: Colors.white),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Location Info
          if (locationProvider.currentPosition != null)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_on, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Your location: ${locationProvider.currentLatitude!.toStringAsFixed(4)}, ${locationProvider.currentLongitude!.toStringAsFixed(4)}',
                      style: const TextStyle(fontSize: 12, color: Colors.green),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          // Map Section
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : Stack(
                    children: [
                      AdaptiveMap(
                        initialLat: (_initialCamera?.target.latitude) ??
                            AppConstants.defaultLatitude,
                        initialLng: (_initialCamera?.target.longitude) ??
                            AppConstants.defaultLongitude,
                        initialZoom: _initialCamera?.zoom ?? 11,
                        gMarkers: _buildMarkers(locationProvider),
                        gPolylines: _routePolylines,
                        myLocationEnabled: true,
                        onMapCreated: (controller) {
                          _mapController = controller;
                          _fitMapToNearbyDepots(locationProvider);
                        },
                      ),
                      Positioned(
                        right: 16,
                        top: 16,
                        child: FloatingActionButton(
                          heroTag: 'nearbyGpsFab',
                          backgroundColor: Colors.white,
                          onPressed: _isLoading ? null : _goToUserLocation,
                          child: const Icon(
                            Icons.my_location,
                            color: AppColors.primaryColor,
                          ),
                        ),
                      ),
                      if (_depotsMissingCoords.isNotEmpty)
                        Positioned(
                          left: 16,
                          top: 16,
                          child: Material(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            elevation: 3,
                            child: InkWell(
                              onTap: _showMissingDepotsDialog,
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.info_outline,
                                        color: Colors.orange, size: 18),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${_depotsMissingCoords.length} depots missing location',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (nearestDepots.isNotEmpty)
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 16,
                          child: _buildNearbyStrip(
                              locationProvider, nearestDepots),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  List<DepotModel> _getNearestDepots(LocationProvider locationProvider) {
    final hasUserLoc = locationProvider.currentLatitude != null &&
        locationProvider.currentLongitude != null;

    if (!hasUserLoc) {
      return [];
    }

    final depots = _allDepots
        .where((d) => _isValidCoord(d.latitude, d.longitude))
        .toList();

    depots.sort((a, b) {
      final distA = locationProvider.calculateDistance(
        locationProvider.currentLatitude!,
        locationProvider.currentLongitude!,
        a.latitude,
        a.longitude,
      );
      final distB = locationProvider.calculateDistance(
        locationProvider.currentLatitude!,
        locationProvider.currentLongitude!,
        b.latitude,
        b.longitude,
      );
      return distA.compareTo(distB);
    });

    return depots.where((depot) {
      final distance = locationProvider.calculateDistance(
        locationProvider.currentLatitude!,
        locationProvider.currentLongitude!,
        depot.latitude,
        depot.longitude,
      );
      return distance <= _nearbyDepotMaxDistanceKm;
    }).toList();
  }

  void _fitMapToNearbyDepots(LocationProvider lp) {
    if (_mapController == null ||
        lp.currentLatitude == null ||
        lp.currentLongitude == null) {
      return;
    }

    final points = <LatLng>[
      LatLng(lp.currentLatitude!, lp.currentLongitude!),
    ];

    for (final depot in _allDepots) {
      if (!_isValidCoord(depot.latitude, depot.longitude)) continue;
      final distance = lp.calculateDistance(
        lp.currentLatitude!,
        lp.currentLongitude!,
        depot.latitude,
        depot.longitude,
      );
      if (distance <= _nearbyDepotMaxDistanceKm) {
        points.add(LatLng(depot.latitude, depot.longitude));
      }
    }

    if (points.length < 2) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(lp.currentLatitude!, lp.currentLongitude!),
          13,
        ),
      );
      return;
    }

    final minLat =
        points.map((p) => p.latitude).reduce((a, b) => a < b ? a : b);
    final maxLat =
        points.map((p) => p.latitude).reduce((a, b) => a > b ? a : b);
    final minLng =
        points.map((p) => p.longitude).reduce((a, b) => a < b ? a : b);
    final maxLng =
        points.map((p) => p.longitude).reduce((a, b) => a > b ? a : b);

    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        70,
      ),
    );
  }

  Set<Marker> _buildMarkers(LocationProvider lp) {
    final markers = <Marker>{};

    // User marker with custom blue pin
    if (lp.currentLatitude != null && lp.currentLongitude != null) {
      markers.add(Marker(
        markerId: const MarkerId('user'),
        position: LatLng(lp.currentLatitude!, lp.currentLongitude!),
        infoWindow: const InfoWindow(title: '👤 You are here'),
        icon: _userPinIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
      ));
    }

    // Depot markers - show ALL depots with home icon (using default marker)
    for (final d in _allDepots) {
      if (!_isValidCoord(d.latitude, d.longitude)) {
        continue;
      }
      final hasUserLoc =
          lp.currentLatitude != null && lp.currentLongitude != null;
      final distance = hasUserLoc
          ? lp.calculateDistance(
              lp.currentLatitude!,
              lp.currentLongitude!,
              d.latitude,
              d.longitude,
            )
          : null;
      final markerKey =
          'depot_${d.id ?? 'x'}_${d.depotName}_${d.latitude.toStringAsFixed(4)}_${d.longitude.toStringAsFixed(4)}';
      markers.add(Marker(
        markerId: MarkerId(markerKey),
        position: LatLng(d.latitude, d.longitude),
        infoWindow: InfoWindow(
          title: '🏠 ${d.depotName}',
          snippet: distance != null
              ? 'Depot • ${distance.toStringAsFixed(1)} km away'
              : 'Depot',
        ),
        onTap: () {
          _centerMapOnDepot(d);
          _showRouteToDepot(d);
        },
        icon: _depotPinIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
      ));
    }

    // Bus stop markers from API
    for (final s in _nearbyStops) {
      final lat = _toDouble(s['latitude'] ?? s['lat'], double.nan);
      final lng = _toDouble(s['longitude'] ?? s['lng'], double.nan);
      if (!lat.isNaN && !lng.isNaN) {
        markers.add(Marker(
          markerId: MarkerId(
              'stop_${s['id'] ?? s['stop_id'] ?? s['stop_name'] ?? UniqueKey().toString()}'),
          position: LatLng(lat, lng),
          infoWindow: InfoWindow(
            title: '🚏 ${(s['stop_name'] ?? s['name'] ?? 'Bus Stop')}',
            snippet: 'Bus Stop',
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        ));
      }
    }

    return markers;
  }

  Widget _buildNearbyStrip(
      LocationProvider locationProvider, List<DepotModel> depots) {
    if (depots.isEmpty) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 150),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 10),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.near_me, color: Colors.orange.shade700, size: 18),
                  const SizedBox(width: 8),
                  const Text(
                    'Near Me Depots (≤ 30 km)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 90,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: depots.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final depot = depots[index];
                    final distance = locationProvider.calculateDistance(
                      locationProvider.currentLatitude!,
                      locationProvider.currentLongitude!,
                      depot.latitude,
                      depot.longitude,
                    );
                    return _buildNearbyDepotCard(depot, distance);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDepotCard(DepotModel depot, int index, double? distance) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () {
          _showDepotDetails(depot, distance);
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.location_city,
                      color: AppColors.primaryColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          depot.depotName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          depot.location,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (distance != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.successColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${distance.toStringAsFixed(1)} km',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.successColor,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildInfoChip(
                    Icons.garage,
                    '${depot.activeBuses}/${depot.totalBuses} Buses',
                  ),
                  const SizedBox(width: 8),
                  if (depot.phone != null && depot.phone!.isNotEmpty)
                    _buildInfoChip(Icons.phone, depot.phone!),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textLight),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textLight,
            ),
          ),
        ],
      ),
    );
  }

  void _showMissingDepotsDialog() {
    if (_depotsMissingCoords.isEmpty) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Depots Missing Location'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _depotsMissingCoords.length,
            itemBuilder: (context, index) {
              final depot = _depotsMissingCoords[index];
              return ListTile(
                leading: const Icon(Icons.home, color: Colors.orange),
                title: Text(depot.depotName),
                subtitle: Text(depot.location.isEmpty
                    ? 'Location missing'
                    : depot.location),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showDepotDetails(DepotModel depot, double? distance) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              depot.depotName,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 16),
            _buildDetailRow('Location', depot.location),
            if (distance != null)
              _buildDetailRow('Distance', '${distance.toStringAsFixed(2)} km'),
            _buildDetailRow('Total Buses', '${depot.totalBuses}'),
            _buildDetailRow('Active Buses', '${depot.activeBuses}'),
            if (depot.phone != null) _buildDetailRow('Phone', depot.phone!),
            if (depot.email != null) _buildDetailRow('Email', depot.email!),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _centerMapOnDepot(depot);
                    },
                    icon: const Icon(Icons.map),
                    label: const Text('Show on Map'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryColor,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _showRouteToDepot(depot);
                    },
                    icon: const Icon(Icons.directions),
                    label: const Text('Route'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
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

  Widget _buildNearbyDepotCard(DepotModel depot, double distance) {
    return InkWell(
      onTap: () {
        _centerMapOnDepot(depot);
        _showRouteToDepot(depot);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 180,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.home_work,
                    color: AppColors.primaryColor,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    depot.depotName,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.social_distance,
                        size: 12, color: AppColors.textLight),
                    const SizedBox(width: 4),
                    Text(
                      '${distance.toStringAsFixed(1)} km',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textLight,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.successColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${depot.activeBuses} buses',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.successColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _centerMapOnDepot(DepotModel depot) {
    if (_mapController != null &&
        _isValidCoord(depot.latitude, depot.longitude)) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(depot.latitude, depot.longitude),
          15,
        ),
      );
    }
  }

  Future<void> _showRouteToDepot(DepotModel depot) async {
    final locationProvider =
        Provider.of<LocationProvider>(context, listen: false);

    if (locationProvider.currentLatitude == null ||
        locationProvider.currentLongitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to get your location')),
      );
      return;
    }

    if (!_isValidCoord(depot.latitude, depot.longitude)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${depot.depotName} location is not available')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Use OSRM API to get route
      final result = await _fetchRoadRoute(
        locationProvider.currentLatitude!,
        locationProvider.currentLongitude!,
        depot.latitude,
        depot.longitude,
      );

      if (result != null && result['points'] != null) {
        final points = result['points'] as List<LatLng>;
        setState(() {
          _routePolylines = {
            Polyline(
              polylineId: const PolylineId('route_to_depot'),
              points: points,
              color: AppColors.primaryColor,
              width: 4,
            ),
          };
        });

        // Zoom to show both user and depot
        if (_mapController != null) {
          final bounds = LatLngBounds(
            southwest: LatLng(
              points.map((p) => p.latitude).reduce((a, b) => a < b ? a : b),
              points.map((p) => p.longitude).reduce((a, b) => a < b ? a : b),
            ),
            northeast: LatLng(
              points.map((p) => p.latitude).reduce((a, b) => a > b ? a : b),
              points.map((p) => p.longitude).reduce((a, b) => a > b ? a : b),
            ),
          );
          _mapController!
              .animateCamera(CameraUpdate.newLatLngBounds(bounds, 100));
        }

        final distanceKm = result['distanceKm'] ?? 0.0;
        final durationMin = (result['durationSec'] ?? 0) ~/ 60;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Route to ${depot.depotName}: ${distanceKm.toStringAsFixed(1)} km, ~$durationMin min',
            ),
            backgroundColor: AppColors.successColor,
          ),
        );
      } else {
        // Fallback to straight line
        setState(() {
          _routePolylines = {
            Polyline(
              polylineId: const PolylineId('route_to_depot'),
              points: [
                LatLng(locationProvider.currentLatitude!,
                    locationProvider.currentLongitude!),
                LatLng(depot.latitude, depot.longitude),
              ],
              color: AppColors.primaryColor.withOpacity(0.5),
              width: 3,
              patterns: [PatternItem.dash(20), PatternItem.gap(10)],
            ),
          };
        });
      }
    } catch (e) {
      debugPrint('Error fetching route: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not fetch route')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<Map<String, dynamic>?> _fetchRoadRoute(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) async {
    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/$startLng,$startLat;$endLng,$endLat?overview=full&geometries=geojson',
      );

      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] != null && (data['routes'] as List).isNotEmpty) {
          final route = data['routes'][0];
          final geometry = route['geometry'];
          final coordinates = geometry['coordinates'] as List;

          final List<LatLng> points = coordinates.map((coord) {
            return LatLng(coord[1] as double, coord[0] as double);
          }).toList();

          final distanceMeters = route['distance'] as num;
          final durationSec = route['duration'] as num;

          return {
            'points': points,
            'distanceKm': distanceMeters / 1000,
            'durationSec': durationSec,
          };
        }
      }
    } catch (e) {
      debugPrint('OSRM API error: $e');
    }
    return null;
  }
}
