import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_map/flutter_map.dart' as fmap;
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart' as ll2;
import 'package:provider/provider.dart';

import '../../models/bus_model.dart';
import '../../models/route_model.dart';
import '../../providers/bus_provider.dart';
import '../../providers/location_provider.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/map_icon_helper.dart';
import '../../widgets/adaptive_map.dart';

class EnhancedTrackBusScreen extends StatefulWidget {
  const EnhancedTrackBusScreen({super.key});

  @override
  State<EnhancedTrackBusScreen> createState() => _EnhancedTrackBusScreenState();
}

class _EnhancedTrackBusScreenState extends State<EnhancedTrackBusScreen> {
  final TextEditingController _searchController = TextEditingController();
  GoogleMapController? _mapController;
  fmap.MapController? _flutterMapController;

  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};

  BusModel? _selectedBus;
  RouteModel? _selectedRoute;
  List<BusModel> _allBuses = [];
  List<BusModel> _filteredBuses = [];

  Timer? _debounce;
  Timer? _busAnimationTimer;
  BusProvider? _busProvider;

  bool _showBusList = false;
  bool _isLoadingRoute = false;

  BitmapDescriptor? _busIcon;
  BitmapDescriptor? _userPinIcon;

  double? _userLat;
  double? _userLng;
  double? _userToBusDistanceKm;
  Duration? _userToBusDuration;
  DateTime? _userToBusEta;
  LatLng? _lastBusPosition;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadCustomIcons();
      await _loadAllBuses();
      _attachBusProviderListener();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _busAnimationTimer?.cancel();
    _searchController.dispose();
    _mapController?.dispose();
    _busProvider?.removeListener(_onBusProviderChange);
    super.dispose();
  }

  Future<void> _loadCustomIcons() async {
    _busIcon = await MapIconHelper.createRealtimeBusFrontIcon(size: 120);
    _userPinIcon = await MapIconHelper.createUserPinIcon(size: 120);
    if (mounted) setState(() {});
  }

  Future<void> _loadAllBuses() async {
    final busProvider = Provider.of<BusProvider>(context, listen: false);
    if (busProvider.buses.isEmpty) {
      await busProvider.fetchBuses();
    }

    if (!mounted) return;
    setState(() {
      _allBuses = List<BusModel>.from(busProvider.buses);
      _filteredBuses = _allBuses;
    });
  }

  void _attachBusProviderListener() {
    _busProvider = Provider.of<BusProvider>(context, listen: false);
    _busProvider?.addListener(_onBusProviderChange);
    _busProvider?.startListeningToWebSocket();
  }

  void _onBusProviderChange() {
    if (!mounted || _busProvider == null) return;

    final latest = List<BusModel>.from(_busProvider!.buses);
    setState(() {
      _allBuses = latest;
      _filteredBuses = _searchController.text.trim().isEmpty
          ? _allBuses
          : _applyBusFilter(_searchController.text.trim(), _allBuses);
    });

    if (_selectedBus == null) return;
    final updatedBus = latest
        .where((b) => b.id == _selectedBus!.id)
        .cast<BusModel?>()
        .firstWhere(
          (b) => b != null,
          orElse: () => _selectedBus,
        );

    if (updatedBus != null &&
        (updatedBus.currentLat != _selectedBus!.currentLat ||
            updatedBus.currentLng != _selectedBus!.currentLng)) {
      _selectedBus = updatedBus;
      _updateBusMarkerPosition(updatedBus);
    }
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      final query = _searchController.text.trim();
      if (!mounted) return;

      if (query.isEmpty) {
        setState(() {
          _filteredBuses = _allBuses;
          _showBusList = false;
        });
        return;
      }

      setState(() {
        _filteredBuses = _applyBusFilter(query, _allBuses);
        _showBusList = true;
      });
    });
  }

  List<BusModel> _applyBusFilter(String query, List<BusModel> source) {
    final q = query.toLowerCase();
    return source.where((bus) {
      final hasDriver = bus.driverId != null;
      final match = bus.busNumber.toLowerCase().contains(q) ||
          bus.numberPlate.toLowerCase().contains(q) ||
          bus.routeId.toLowerCase().contains(q) ||
          (bus.driverName?.toLowerCase().contains(q) ?? false);
      return hasDriver && match;
    }).toList();
  }

  Future<void> _selectBus(BusModel bus) async {
    setState(() {
      _selectedBus = bus;
      _showBusList = false;
      _searchController.text = bus.busNumber;
      _isLoadingRoute = true;
      _userToBusDistanceKm = null;
      _userToBusDuration = null;
      _userToBusEta = null;
    });

    final busProvider = Provider.of<BusProvider>(context, listen: false);
    if (bus.id != null) {
      busProvider.trackBus(bus.id!);
    }

    _navigateToBusLocation(bus, showSnack: false);
    await _loadRouteForBus(bus);

    if (!mounted) return;
    setState(() {
      _isLoadingRoute = false;
    });
    _navigateToBusLocation(bus);
  }

  void _navigateToBusLocation(BusModel bus, {bool showSnack = true}) {
    if (bus.currentLat == null || bus.currentLng == null) return;

    if (kIsWeb && _flutterMapController != null) {
      _flutterMapController!
          .move(ll2.LatLng(bus.currentLat!, bus.currentLng!), 16.0);
    } else if (_mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
            LatLng(bus.currentLat!, bus.currentLng!), 16),
      );
    }

    if (showSnack && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('📍 Navigating to ${bus.busNumber} location'),
          duration: const Duration(seconds: 2),
          backgroundColor: AppColors.primaryColor,
        ),
      );
    }
  }

  Future<void> _centerOnUserLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location service is OFF. Please enable GPS.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Location permission permanently denied. Enable it in app settings.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    if (permission == LocationPermission.denied) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permission denied.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    Position? gpsPos;
    try {
      gpsPos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
        timeLimit: const Duration(seconds: 12),
      );
    } catch (_) {
      gpsPos = await Geolocator.getLastKnownPosition();
    }

    if (gpsPos == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to fetch actual GPS location.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    _userLat = gpsPos.latitude;
    _userLng = gpsPos.longitude;

    if (kIsWeb && _flutterMapController != null) {
      _flutterMapController!.move(ll2.LatLng(_userLat!, _userLng!), 16.0);
    } else if (_mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(_userLat!, _userLng!), 16),
      );
    }

    _markers.removeWhere((m) => m.markerId.value == 'user_location');
    _markers.add(
      Marker(
        markerId: const MarkerId('user_location'),
        position: LatLng(_userLat!, _userLng!),
        icon: _userPinIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        infoWindow:
            const InfoWindow(title: '📍 Your Location', snippet: 'Start point'),
      ),
    );

    if (_selectedBus != null &&
        _selectedBus!.currentLat != null &&
        _selectedBus!.currentLng != null) {
      await _drawAndComputeUserRouteToBus(_selectedBus!);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _userToBusDistanceKm != null
              ? '📍 Route shown • ${_userToBusDistanceKm!.toStringAsFixed(2)} km • ${_userToBusDuration?.inMinutes ?? 0} min'
              : '📍 Moved to your location',
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: AppColors.primaryColor,
      ),
    );
    setState(() {});
  }

  Future<void> _drawAndComputeUserRouteToBus(BusModel bus) async {
    if (_userLat == null ||
        _userLng == null ||
        bus.currentLat == null ||
        bus.currentLng == null) {
      return;
    }

    final routeData = await _fetchRoadRouteToBus(bus);

    double distanceKm;
    Duration? duration;
    List<LatLng> routePoints;

    if (routeData != null) {
      distanceKm = routeData['distanceKm'] as double;
      duration = Duration(seconds: (routeData['durationSec'] as int));
      routePoints = routeData['points'] as List<LatLng>;
    } else {
      distanceKm = Geolocator.distanceBetween(
            _userLat!,
            _userLng!,
            bus.currentLat!,
            bus.currentLng!,
          ) /
          1000;
      duration = _estimatedDurationToBus(bus, distanceKm);
      routePoints = [
        LatLng(_userLat!, _userLng!),
        LatLng(bus.currentLat!, bus.currentLng!)
      ];
    }

    _polylines.removeWhere((p) => p.polylineId.value == 'user_to_bus_route');
    _polylines.add(
      Polyline(
        polylineId: const PolylineId('user_to_bus_route'),
        points: routePoints,
        color: Colors.green,
        width: 5,
        patterns: [PatternItem.dot, PatternItem.gap(8)],
      ),
    );

    _userToBusDistanceKm = distanceKm;
    _userToBusDuration = duration;
    _userToBusEta = duration != null ? DateTime.now().add(duration) : null;
  }

  Future<Map<String, dynamic>?> _fetchRoadRouteToBus(BusModel bus) async {
    if (_userLat == null ||
        _userLng == null ||
        bus.currentLat == null ||
        bus.currentLng == null) {
      return null;
    }

    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${_userLng!},${_userLat!};${bus.currentLng!},${bus.currentLat!}'
        '?overview=full&geometries=geojson',
      );

      final response = await http.get(url);
      if (response.statusCode != 200) return null;

      final data = json.decode(response.body) as Map<String, dynamic>;
      if (data['routes'] == null || (data['routes'] as List).isEmpty) {
        return null;
      }

      final route = (data['routes'] as List).first as Map<String, dynamic>;
      final geometry = route['geometry'] as Map<String, dynamic>?;
      final coords = geometry?['coordinates'] as List<dynamic>?;

      if (coords == null || coords.isEmpty) return null;

      final points = coords.map((c) {
        final lng = (c[0] as num).toDouble();
        final lat = (c[1] as num).toDouble();
        return LatLng(lat, lng);
      }).toList();

      final distanceMeters = (route['distance'] as num?)?.toDouble() ?? 0;
      final durationSec =
          ((route['duration'] as num?)?.toDouble() ?? 0).round();

      return {
        'points': points,
        'distanceKm': distanceMeters / 1000,
        'durationSec': durationSec,
      };
    } catch (_) {
      return null;
    }
  }

  double? _distanceFromUserKm(BusModel bus, LocationProvider locationProvider) {
    final lat = _userLat ?? locationProvider.currentPosition?.latitude;
    final lng = _userLng ?? locationProvider.currentPosition?.longitude;

    if (lat == null ||
        lng == null ||
        bus.currentLat == null ||
        bus.currentLng == null) {
      return null;
    }

    final meters =
        Geolocator.distanceBetween(lat, lng, bus.currentLat!, bus.currentLng!);
    return meters / 1000;
  }

  Duration? _estimatedDurationToBus(BusModel bus, double? distanceKm) {
    if (distanceKm == null) return null;
    final speed = (bus.speedKmph ?? 35).clamp(15, 80).toDouble();
    final minutes = ((distanceKm / speed) * 60).ceil();
    return Duration(minutes: minutes < 1 ? 1 : minutes);
  }

  String _formatArrivalClock(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  void _showBusDetailsBottomSheet(
      BusModel bus, LocationProvider locationProvider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        margin: const EdgeInsets.only(top: 40),
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.directions_bus,
                      color: AppColors.primaryColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      bus.busNumber,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _buildInfoRow('Number Plate', bus.numberPlate),
              _buildInfoRow(
                'Route',
                _selectedRoute != null
                    ? '${_selectedRoute!.origin} → ${_selectedRoute!.destination}'
                    : bus.routeId,
              ),
              _buildInfoRow('Driver', bus.driverName ?? 'Not Assigned'),
              _buildInfoRow('Status', '${bus.getStatusEmoji()} ${bus.status}'),
              _buildInfoRow('Next Stop', bus.nextStop ?? 'Unknown'),
              _buildInfoRow('Crowd', bus.getCrowdStatus()),
            ],
          ),
        ),
      ),
    );
  }

  void _upsertBusMarker(BusModel bus, LatLng position) {
    _markers.removeWhere((marker) => marker.markerId.value == 'bus_${bus.id}');
    _markers.add(
      Marker(
        markerId: MarkerId('bus_${bus.id}'),
        position: position,
        icon: _busIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        infoWindow: InfoWindow(
          title: '🚌 ${bus.busNumber}',
          snippet: '${bus.numberPlate} • Tap for details',
        ),
        onTap: () {
          final locationProvider =
              Provider.of<LocationProvider>(context, listen: false);
          _showBusDetailsBottomSheet(bus, locationProvider);
        },
      ),
    );
  }

  void _animateBusMarker(BusModel bus, LatLng from, LatLng to) {
    _busAnimationTimer?.cancel();
    const totalSteps = 15;
    const frameMs = 70;
    int currentStep = 0;

    _busAnimationTimer =
        Timer.periodic(const Duration(milliseconds: frameMs), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      currentStep++;
      final t = currentStep / totalSteps;
      final lat = from.latitude + (to.latitude - from.latitude) * t;
      final lng = from.longitude + (to.longitude - from.longitude) * t;

      _upsertBusMarker(bus, LatLng(lat, lng));
      setState(() {});

      if (currentStep >= totalSteps) {
        timer.cancel();
        _upsertBusMarker(bus, to);
        _lastBusPosition = to;
        if (_userLat != null && _userLng != null) {
          unawaited(_drawAndComputeUserRouteToBus(bus));
        }
        if (mounted) setState(() {});
      }
    });
  }

  void _updateBusMarkerPosition(BusModel bus) {
    if (bus.currentLat == null || bus.currentLng == null) return;

    final target = LatLng(bus.currentLat!, bus.currentLng!);
    if (_lastBusPosition == null) {
      _lastBusPosition = target;
      _upsertBusMarker(bus, target);
      if (_userLat != null && _userLng != null) {
        unawaited(_drawAndComputeUserRouteToBus(bus));
      }
      if (mounted) setState(() {});
      return;
    }

    final movedEnough = Geolocator.distanceBetween(
          _lastBusPosition!.latitude,
          _lastBusPosition!.longitude,
          target.latitude,
          target.longitude,
        ) >
        3;

    if (!movedEnough) {
      _upsertBusMarker(bus, target);
      _lastBusPosition = target;
      if (mounted) setState(() {});
      return;
    }

    _animateBusMarker(bus, _lastBusPosition!, target);
  }

  Future<void> _loadRouteForBus(BusModel bus) async {
    try {
      final result =
          await ApiService.get('/routes/${bus.routeId}', requiresAuth: true);

      if (result['success'] == true && result['data'] != null) {
        _selectedRoute = RouteModel.fromJson(result['data']);

        _markers.clear();
        _polylines.clear();

        if (_selectedRoute!.stops.isNotEmpty) {
          final firstStop = _selectedRoute!.stops.first;
          _markers.add(
            Marker(
              markerId: const MarkerId('origin'),
              position: LatLng(firstStop.latitude, firstStop.longitude),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueGreen),
              infoWindow: InfoWindow(
                title: '🚏 ${_selectedRoute!.origin}',
                snippet: 'Origin - ${firstStop.stopName}',
              ),
            ),
          );
        }

        if (_selectedRoute!.stops.length > 1) {
          final lastStop = _selectedRoute!.stops.last;
          _markers.add(
            Marker(
              markerId: const MarkerId('destination'),
              position: LatLng(lastStop.latitude, lastStop.longitude),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueRed),
              infoWindow: InfoWindow(
                title: '🏁 ${_selectedRoute!.destination}',
                snippet: 'Destination - ${lastStop.stopName}',
              ),
            ),
          );
        }

        if (_selectedRoute!.stops.length > 2) {
          for (var i = 1; i < _selectedRoute!.stops.length - 1; i++) {
            final stop = _selectedRoute!.stops[i];
            _markers.add(
              Marker(
                markerId: MarkerId('stop_${stop.id}'),
                position: LatLng(stop.latitude, stop.longitude),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueOrange),
                infoWindow: InfoWindow(
                  title: '📍 ${stop.stopName}',
                  snippet:
                      'Stop ${stop.stopOrder} • ${stop.estimatedMinutesFromOrigin} min',
                ),
              ),
            );
          }
        }

        if (bus.currentLat != null && bus.currentLng != null) {
          _lastBusPosition = LatLng(bus.currentLat!, bus.currentLng!);
          _upsertBusMarker(bus, _lastBusPosition!);
        }

        final allPoints = _selectedRoute!.stops
            .map((stop) => LatLng(stop.latitude, stop.longitude))
            .toList();

        if (allPoints.isNotEmpty) {
          _polylines.add(
            Polyline(
              polylineId: const PolylineId('main_route'),
              points: allPoints,
              color: Colors.blue,
              width: 6,
              patterns: [PatternItem.dash(20), PatternItem.gap(10)],
            ),
          );

          if (allPoints.length > 2) {
            for (var i = 0; i < allPoints.length - 1; i++) {
              _polylines.add(
                Polyline(
                  polylineId: PolylineId('segment_$i'),
                  points: [allPoints[i], allPoints[i + 1]],
                  color: Colors.red.withOpacity(0.7),
                  width: 4,
                ),
              );
            }
          }

          if (bus.currentLat == null || bus.currentLng == null) {
            _fitMarkersInView(allPoints);
          }
        }

        if (_userLat != null &&
            _userLng != null &&
            bus.currentLat != null &&
            bus.currentLng != null) {
          await _drawAndComputeUserRouteToBus(bus);
        }

        if (mounted) setState(() {});
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading route: $e')),
        );
      }
    }
  }

  void _fitMarkersInView(List<LatLng> points) {
    if (points.isEmpty || _mapController == null) return;

    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (final point in points) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }

    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        100,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locationProvider = Provider.of<LocationProvider>(context);
    final busProvider = Provider.of<BusProvider>(context);
    final userLocation = locationProvider.currentPosition;

    if (_selectedBus != null && busProvider.buses.isNotEmpty) {
      final candidate =
          busProvider.buses.where((b) => b.id == _selectedBus!.id).toList();
      if (candidate.isNotEmpty) {
        final updatedBus = candidate.first;
        if (updatedBus.currentLat != _selectedBus!.currentLat ||
            updatedBus.currentLng != _selectedBus!.currentLng) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _selectedBus = updatedBus;
            _updateBusMarkerPosition(updatedBus);
          });
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '🚌 Track A Bus',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        children: [
          AdaptiveMap(
            initialLat: userLocation?.latitude ?? 12.9716,
            initialLng: userLocation?.longitude ?? 77.5946,
            initialZoom: 12,
            gMarkers: _markers,
            gPolylines: _polylines,
            onMapCreated: (controller) {
              if (kIsWeb) {
                _flutterMapController = controller as fmap.MapController;
              } else {
                _mapController = controller as GoogleMapController;
              }
            },
            myLocationEnabled: true,
          ),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Column(
              children: [
                Container(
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
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search bus number (e.g., KA-5000)',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _showBusList = false;
                                  _selectedBus = null;
                                  _markers.clear();
                                  _polylines.clear();
                                  _userToBusDistanceKm = null;
                                  _userToBusDuration = null;
                                  _userToBusEta = null;
                                });
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                if (_showBusList && _filteredBuses.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    constraints: const BoxConstraints(maxHeight: 300),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _filteredBuses.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final bus = _filteredBuses[index];
                        return ListTile(
                          leading: const Icon(Icons.directions_bus,
                              color: AppColors.primaryColor),
                          title: Text(
                            bus.busNumber,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                              '👨‍🚗 ${bus.driverName ?? 'No Driver'} • ${bus.routeId}'),
                          onTap: () => _selectBus(bus),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          if (_selectedBus != null)
            Positioned(
              left: 16,
              bottom: 24,
              child: GestureDetector(
                onTap: () =>
                    _showBusDetailsBottomSheet(_selectedBus!, locationProvider),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.directions_bus,
                          color: AppColors.primaryColor, size: 24),
                      const SizedBox(width: 8),
                      Text(
                        _selectedBus!.busNumber,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.info_outline,
                          size: 18, color: Colors.grey),
                    ],
                  ),
                ),
              ),
            ),
          if (_userToBusDistanceKm != null && _userToBusDuration != null)
            Positioned(
              right: 16,
              bottom: 24,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Route to Bus',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[700],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_userToBusDistanceKm!.toStringAsFixed(2)} km • ${_userToBusDuration!.inMinutes} min',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    if (_userToBusEta != null)
                      Text(
                        'ETA ${_formatArrivalClock(_userToBusEta!)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (_isLoadingRoute)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
      floatingActionButton: _selectedBus != null &&
              _selectedBus!.currentLat != null &&
              _selectedBus!.currentLng != null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton(
                  heroTag: 'user_location_fab',
                  onPressed: _centerOnUserLocation,
                  backgroundColor: AppColors.accentColor,
                  tooltip: 'My Location',
                  child:
                      const Icon(Icons.person_pin_circle, color: Colors.white),
                ),
                const SizedBox(height: 10),
                FloatingActionButton(
                  heroTag: 'bus_location_fab',
                  onPressed: () => _navigateToBusLocation(_selectedBus!),
                  backgroundColor: AppColors.primaryColor,
                  tooltip: 'Center on Bus',
                  child: const Icon(Icons.my_location, color: Colors.white),
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.textDark,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
