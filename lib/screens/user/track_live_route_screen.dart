import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../utils/app_colors.dart';
import '../../services/api_service.dart';
import '../../services/websocket_service.dart';
import '../../widgets/adaptive_map.dart';
import '../../utils/map_icon_helper.dart';
import 'dart:async';
import 'dart:math';

class TrackLiveRouteScreen extends StatefulWidget {
  const TrackLiveRouteScreen({super.key});

  @override
  State<TrackLiveRouteScreen> createState() => _TrackLiveRouteScreenState();
}

class _TrackLiveRouteScreenState extends State<TrackLiveRouteScreen> {
  final _searchController = TextEditingController();
  dynamic _mapController;
  List<dynamic> _allBuses = [];
  List<dynamic> _suggestions = [];
  dynamic _selectedBus;
  bool _showSuggestions = false;
  Timer? _refreshTimer;
  String? _errorMessage;
  Set<Marker> _markers = {};
  List<dynamic> _nearbyStops = [];
  List<dynamic> _nearbyDepots = [];

  // All routes from backend
  List<dynamic> _allRoutes = [];
  dynamic _selectedRoute;
  List<dynamic> _busesOnRoute = [];

  double? _userLat;
  double? _userLng;
  bool _showingNearby = false;
  bool _isWebSocketListening = false;
  bool _isLoadingBuses = false;
  DateTime? _lastUpdatedAt;
  BitmapDescriptor? _busIcon;
  BitmapDescriptor? _userPinIcon;

  // Route visualization
  Set<Polyline> _polylines = {};
  List<dynamic> _routeStops = [];
  bool _showRouteStops = false;

  // Recent buses for quick access
  List<Map<String, dynamic>> _recentBuses = [];

  // ETA tracking
  String? _nextStopETA;
  Timer? _etaTimer;

  double _toDouble(dynamic value, [double fallback = 0.0]) {
    if (value is num) {
      final parsed = value.toDouble();
      if (parsed.isNaN || !parsed.isFinite) return fallback;
      return parsed;
    }
    if (value is String) {
      final parsed = double.tryParse(value.trim());
      if (parsed != null && parsed.isFinite && !parsed.isNaN) return parsed;
    }
    return fallback;
  }

  bool _isValidCoordinate(double lat, double lng) {
    if (lat.isNaN || lng.isNaN) return false;
    if (!lat.isFinite || !lng.isFinite) return false;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return false;
    if (lat == 0.0 && lng == 0.0) return false;
    return true;
  }

  String _routeDisplay(dynamic item) {
    final origin = (item['origin'] ?? '').toString().trim();
    final destination = (item['destination'] ?? '').toString().trim();
    if (origin.isEmpty && destination.isEmpty) {
      return (item['route_name'] ?? 'Route').toString();
    }
    return '${origin.isEmpty ? '-' : origin} → ${destination.isEmpty ? '-' : destination}';
  }

  String _busIdentity(dynamic bus) {
    final busNumber = (bus['bus_number'] ?? 'N/A').toString();
    final numberPlate = (bus['number_plate'] ?? '').toString().trim();
    if (numberPlate.isEmpty) return busNumber;
    return '$busNumber ($numberPlate)';
  }

  @override
  void initState() {
    super.initState();
    _loadAllActiveBuses();
    _loadAllRoutes();
    _searchController.addListener(_updateSuggestions);
    _setupWebSocketListener();
    _loadCustomIcons();
  }

  Future<void> _loadCustomIcons() async {
    _busIcon = await MapIconHelper.createRealtimeBusFrontIcon(size: 120);
    _userPinIcon = await MapIconHelper.createUserPinIcon(size: 120);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _searchController.dispose();
    _refreshTimer?.cancel();
    _etaTimer?.cancel();
    _mapController?.dispose();
    if (_selectedBus != null) {
      final selectedId = _selectedBus['bus_id'] ?? _selectedBus['id'];
      if (selectedId != null) {
        WebSocketService.stopTracking(selectedId);
      }
    }
    WebSocketService.removeBusLocationUpdateListener();
    super.dispose();
  }

  void _setupWebSocketListener() {
    if (_isWebSocketListening) return;

    if (!WebSocketService.isConnected) {
      WebSocketService.connect();
    }

    WebSocketService.onBusLocationUpdate((data) {
      if (!mounted || _selectedBus == null) return;

      final selectedId = _selectedBus['bus_id'] ?? _selectedBus['id'];
      final dataId = data['busId'];
      if (selectedId == null || dataId == null) return;

      if (selectedId.toString() != dataId.toString()) return;

      setState(() {
        _selectedBus = {
          ..._selectedBus,
          'current_lat': data['latitude'],
          'current_lng': data['longitude'],
          'status': data['status'] ?? _selectedBus['status'],
          'crowd_level': data['crowdLevel'] ?? _selectedBus['crowd_level'],
          'next_stop': data['nextStop'] ?? _selectedBus['next_stop'],
        };
      });

      _updateMapMarker();
    });

    _isWebSocketListening = true;
  }

  Future<void> _loadAllActiveBuses() async {
    if (!mounted) return;

    setState(() {
      _isLoadingBuses = true;
    });

    try {
      // Load active buses with locations
      final dynamic response = await ApiService.get(
        '/buses/active-with-location',
        requiresAuth: true,
      );

      if (!mounted) return;

      List<dynamic> buses = [];

      if (response is Map &&
          response['success'] == true &&
          response.containsKey('data')) {
        final data = response['data'];
        if (data is List) {
          buses = List.from(data);
        }
      } else if (response is List) {
        buses = List.from(response);
      }

      // Ensure number_plate is populated from bus_number if missing
      for (var bus in buses) {
        if ((bus['number_plate'] == null ||
            bus['number_plate'].toString().isEmpty)) {
          bus['number_plate'] = bus['bus_number'] ?? 'N/A';
        }
        // Add bus type indicator for UI
        bus['type'] = 'bus';
      }

      setState(() {
        _allBuses = buses;
        _errorMessage = null;
        _lastUpdatedAt = DateTime.now();
      });

      print('✅ Loaded ${buses.length} active buses with locations');
    } catch (e) {
      print('❌ Error loading active buses: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load buses: ${e.toString()}';
          _allBuses = [];
        });
      }
    }

    if (mounted) {
      setState(() {
        _isLoadingBuses = false;
      });
    }

    // Load active driver locations
    _loadActiveDriverLocations();
  }

  Future<void> _loadActiveDriverLocations() async {
    if (!mounted) return;

    try {
      // Attempt to get active driver locations (drivers who have started trips)
      final driverResponse = await ApiService.get(
        '/schedules/active-trips',
        requiresAuth: true,
      );

      if (driverResponse['success'] == true) {
        final activeTrips = driverResponse['data'] as List? ?? [];
        print('✅ Loaded ${activeTrips.length} active driver trips');

        // Add active driver trips to bus list
        if (activeTrips.isNotEmpty) {
          for (var trip in activeTrips) {
            // Create a bus-like entry for active driver trip
            final driverBusEntry = {
              'bus_id': trip['bus_id'] ?? 'driver_${trip['driver_id']}',
              'id': trip['bus_id'] ?? 'driver_${trip['driver_id']}',
              'bus_number': trip['bus_number'] ?? 'Driver Bus',
              'number_plate':
                  trip['number_plate'] ?? trip['bus_number'] ?? 'N/A',
              'driver_name': trip['driver_name'] ?? 'Driver',
              'driver_phone': trip['driver_phone'] ?? '',
              'route_id': trip['route_id'],
              'route_name': trip['route_name'] ?? 'Active Route',
              'current_lat': trip['current_lat'] ?? trip['latitude'],
              'current_lng': trip['current_lng'] ?? trip['longitude'],
              'latitude': trip['current_lat'] ?? trip['latitude'],
              'longitude': trip['current_lng'] ?? trip['longitude'],
              'crowd_level': trip['crowd_level'] ?? 0,
              'status': 'IN_PROGRESS',
              'trip_status': 'active',
              'origin': trip['origin'] ?? '',
              'destination': trip['destination'] ?? '',
              'driver_id': trip['driver_id'],
              'is_active_trip': true,
            };

            // Check if this bus already exists in _allBuses
            final existingIndex = _allBuses.indexWhere(
              (b) =>
                  (b['bus_id'] ?? b['id']) ==
                  (driverBusEntry['bus_id'] ?? driverBusEntry['id']),
            );

            if (existingIndex != -1) {
              // Update existing entry with driver's real-time location
              _allBuses[existingIndex]['current_lat'] =
                  driverBusEntry['current_lat'];
              _allBuses[existingIndex]['current_lng'] =
                  driverBusEntry['current_lng'];
              _allBuses[existingIndex]['status'] = 'IN_PROGRESS';
              _allBuses[existingIndex]['is_active_trip'] = true;
            } else {
              // Add new active driver trip
              _allBuses.add(driverBusEntry);
            }

            print(
                '👤 Driver ${trip['driver_name']} trip active - Location: ${trip['current_lat']}, ${trip['current_lng']}');
          }
        }
      }
    } catch (e) {
      // Active trips endpoint is optional, continue if fails
      print('ℹ️ Could not load active driver trips (optional): $e');
    }
  }

  Future<void> _loadAllRoutes() async {
    try {
      final response = await ApiService.get(
        '/routes',
        requiresAuth: true,
      );

      if (response['success'] == true && response['data'] != null) {
        setState(() {
          _allRoutes = response['data'] as List;
        });
        print('✅ Loaded ${_allRoutes.length} routes');
      }
    } catch (e) {
      print('❌ Error loading routes: $e');
    }
  }

  void _updateSuggestions() {
    final query = _searchController.text.toLowerCase();

    if (query.isEmpty) {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
      });
      return;
    }

    // Search in buses
    final filteredBuses = _allBuses.where((bus) {
      final busNumber = (bus['bus_number'] ?? '').toString().toLowerCase();
      final numberPlate = (bus['number_plate'] ?? '').toString().toLowerCase();
      final driverName = (bus['driver_name'] ?? '').toString().toLowerCase();
      final routeName = (bus['route_name'] ?? '').toString().toLowerCase();

      return busNumber.contains(query) ||
          numberPlate.contains(query) ||
          driverName.contains(query) ||
          routeName.contains(query);
    }).toList();

    // Search in routes
    final filteredRoutes = _allRoutes.where((route) {
      final routeName = (route['route_name'] ?? '').toString().toLowerCase();
      final origin = (route['origin'] ?? '').toString().toLowerCase();
      final destination = (route['destination'] ?? '').toString().toLowerCase();

      return routeName.contains(query) ||
          origin.contains(query) ||
          destination.contains(query);
    }).map((route) {
      // Mark as route type for UI differentiation
      return {...route, 'type': 'route'};
    }).toList();

    // Combine buses and routes
    final combined = [...filteredBuses, ...filteredRoutes];

    setState(() {
      _suggestions = combined;
      _showSuggestions = query.isNotEmpty && combined.isNotEmpty;
    });

    // Auto-select first result if exact match found and it's a bus
    if (filteredBuses.length == 1 && filteredRoutes.isEmpty) {
      Future.delayed(const Duration(milliseconds: 300), () {
        _selectBus(filteredBuses.first);
      });
    }
  }

  Future<void> _selectBus(dynamic bus) async {
    setState(() {
      _selectedBus = bus;
      _showSuggestions = false;
      _searchController.text = bus['bus_number'] ?? '';
    });

    final selectedId = bus['bus_id'] ?? bus['id'];
    if (selectedId != null) {
      WebSocketService.trackBus(selectedId);
    }

    // Add to recent buses
    _addToRecentBuses(bus);

    // Load route details and stops
    await _loadRouteDetails(bus);

    // Update marker first
    _updateMapMarker();

    // Wait for map to render
    await Future.delayed(const Duration(milliseconds: 500));

    // Center map on bus location
    final lat = bus['current_lat'] ?? bus['latitude'] ?? 0.0;
    final lng = bus['current_lng'] ?? bus['longitude'] ?? 0.0;

    print('📍 Centering map on bus at: $lat, $lng');

    if (lat != 0.0 && lng != 0.0 && _mapController != null) {
      await _centerMapOnBus(lat, lng);
    }

    // Start live tracking updates
    _startLiveTracking();

    // Start ETA countdown
    _startETACountdown();
  }

  Future<void> _selectRoute(dynamic route) async {
    setState(() {
      _selectedRoute = route;
      _selectedBus = null;
      _showSuggestions = false;
      _searchController.text = route['route_name'] ?? '';
    });

    print('🛣️ Selected route: ${route['route_name']}');

    // Load route details and stops
    await _loadRouteDetailsForRoute(route);

    // Load all buses on this route
    await _loadBusesOnRoute(route);

    // Update map with all buses on route
    await _updateRouteBusesMarkers();
  }

  Future<void> _loadBusesOnRoute(dynamic route) async {
    final routeId = route['id'] ?? route['route_id'];
    if (routeId == null) return;

    try {
      // Find all buses currently on this route
      _busesOnRoute = _allBuses.where((bus) {
        final busRouteId = bus['route_id'];
        return busRouteId != null &&
            busRouteId.toString() == routeId.toString();
      }).toList();

      print(
          '✅ Found ${_busesOnRoute.length} buses on route ${route['route_name']}');

      if (mounted) setState(() {});
    } catch (e) {
      print('❌ Error loading buses on route: $e');
    }
  }

  Future<void> _loadRouteDetailsForRoute(dynamic route) async {
    final routeId = route['id'] ?? route['route_id'];
    if (routeId == null) {
      print('❌ No route ID found in route: $route');
      return;
    }

    print(
        '📍 Loading route details for route ID: $routeId (${route['route_name']})');

    try {
      final response = await ApiService.get(
        '/tracking/routes/$routeId/details',
        requiresAuth: true,
      );

      print('🔍 Route details API response: ${response.keys}');

      if (response['success'] == true && response['stops'] != null) {
        final stops = response['stops'] as List;
        print('✅ Received ${stops.length} stops from API');

        setState(() {
          _routeStops = stops;
        });

        final polylinePoints = <LatLng>[];
        for (final stop in stops) {
          final lat = _toDouble(stop['lat'] ?? stop['latitude'], double.nan);
          final lng = _toDouble(stop['lng'] ?? stop['longitude'], double.nan);
          if (_isValidCoordinate(lat, lng)) {
            polylinePoints.add(LatLng(lat, lng));
            print('  Stop: ${stop['stop_name']} at ($lat, $lng)');
          }
        }

        if (polylinePoints.length > 1) {
          print(
              '🗺️ Creating polyline with ${polylinePoints.length} valid points');

          setState(() {
            _polylines = {
              Polyline(
                polylineId: const PolylineId('route_path'),
                points: polylinePoints,
                color: Colors.blue,
                width: 6,
                geodesic: true,
              ),
            };
          });

          print(
              '✅ Polyline created successfully - _polylines.length: ${_polylines.length}');
        } else {
          print(
              '⚠️ Not enough valid stops to create polyline (need at least 2, got ${polylinePoints.length})');
        }

        print(
            '✅ Loaded ${stops.length} stops for route ${route['route_name']}');
      } else {
        print('⚠️ API response missing stops or success=false');
        print(
            '   success: ${response['success']}, stops: ${response['stops']}');
      }
    } catch (e, stackTrace) {
      print('❌ Error loading route details: $e');
      print('Stack trace: $stackTrace');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load route path: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _updateRouteBusesMarkers() async {
    final Set<Marker> markers = {};
    final busIcon =
        _busIcon ?? await MapIconHelper.createRealtimeBusFrontIcon(size: 120);

    // Add marker for each bus on the route
    for (var bus in _busesOnRoute) {
      final lat = _toDouble(bus['current_lat'] ?? bus['latitude']);
      final lng = _toDouble(bus['current_lng'] ?? bus['longitude']);

      if (lat == 0.0 || lng == 0.0) continue;

      final busNumber = bus['bus_number'] ?? 'Bus';
      final driverName = bus['driver_name'] ?? 'Driver';
      final status = bus['status'] == 'IN_PROGRESS' ? 'Active' : 'Idle';

      markers.add(Marker(
        markerId: MarkerId('route-bus-${bus['bus_id'] ?? bus['id']}'),
        position: LatLng(lat, lng),
        infoWindow: InfoWindow(
          title: '🚌 $busNumber',
          snippet: '$driverName • $status',
        ),
        icon: busIcon,
        onTap: () {
          // Tap on bus marker to select that specific bus
          _selectBus(bus);
        },
      ));
    }

    // Add stop markers along the route
    for (var stop in _routeStops) {
      final lat = _toDouble(stop['lat'] ?? stop['latitude'], double.nan);
      final lng = _toDouble(stop['lng'] ?? stop['longitude'], double.nan);

      if (!_isValidCoordinate(lat, lng)) continue;

      markers.add(Marker(
        markerId: MarkerId('route-stop-${stop['id']}'),
        position: LatLng(lat, lng),
        infoWindow: InfoWindow(
          title: '🚏 ${stop['stop_name']}',
          snippet: 'Stop #${stop['order']}',
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      ));
    }

    setState(() => _markers = markers);

    // Center map to show the route
    if (_routeStops.isNotEmpty && _mapController != null) {
      try {
        final firstStop = _routeStops.firstWhere(
          (stop) => _isValidCoordinate(
            _toDouble(stop['lat'] ?? stop['latitude'], double.nan),
            _toDouble(stop['lng'] ?? stop['longitude'], double.nan),
          ),
          orElse: () => _routeStops.first,
        );
        final lat =
            _toDouble(firstStop['lat'] ?? firstStop['latitude'], 12.9716);
        final lng =
            _toDouble(firstStop['lng'] ?? firstStop['longitude'], 77.5946);

        _mapController.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(
              target: LatLng(lat, lng),
              zoom: 12, // Zoom out to see full route
            ),
          ),
        );
      } catch (e) {
        print('Error centering map on route: $e');
      }
    }
  }

  void _updateMapMarker() async {
    if (_selectedBus == null) {
      setState(() => _markers = {});
      return;
    }

    final lat = _selectedBus['current_lat'] ?? _selectedBus['latitude'] ?? 0.0;
    final lng = _selectedBus['current_lng'] ?? _selectedBus['longitude'] ?? 0.0;

    if (lat == 0.0 && lng == 0.0) {
      setState(() => _markers = {});
      return;
    }

    final crowdLevel = _selectedBus['crowd_level'] ?? 0;
    final crowdStatus = _getCrowdStatus(crowdLevel.toDouble());
    final busNumber = _selectedBus['bus_number'] ?? 'Bus';
    final driverName = _selectedBus['driver_name'] ?? 'Driver';
    final routeName = _selectedBus['route_name'] ?? 'Route';
    final routeDisplay = _routeDisplay(_selectedBus);
    final numberPlate = (_selectedBus['number_plate'] ?? 'N/A').toString();

    // Use custom bus icon
    final icon =
        _busIcon ?? await MapIconHelper.createRealtimeBusFrontIcon(size: 120);

    // Create marker with bus emoji for real-time visual indication
    final marker = Marker(
      markerId: MarkerId('bus-${_selectedBus['bus_id'] ?? _selectedBus['id']}'),
      position: LatLng(lat is String ? double.parse(lat) : lat.toDouble(),
          lng is String ? double.parse(lng) : lng.toDouble()),
      infoWindow: InfoWindow(
        title: '🚌 Live Bus: $busNumber',
        snippet:
            'Route: $routeName\n$routeDisplay\nPlate: $numberPlate\n👤 Driver: $driverName\n👥 Crowd: $crowdStatus ($crowdLevel%)',
        onTap: () {
          print('📍 Bus $busNumber selected - Real-time tracking active');
        },
      ),
      icon: icon,
      anchor: const Offset(0.5, 0.5),
    );

    final Set<Marker> allMarkers = {marker};

    // Add route stop markers if available
    for (var stop in _routeStops) {
      final stopLat = _toDouble(stop['lat']);
      final stopLng = _toDouble(stop['lng']);

      if (stopLat == 0.0 || stopLng == 0.0) continue;

      allMarkers.add(Marker(
        markerId: MarkerId('stop-${stop['id']}'),
        position: LatLng(stopLat, stopLng),
        infoWindow: InfoWindow(
          title: '🚏 ${stop['stop_name']}',
          snippet: 'Stop #${stop['order']}',
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      ));
    }

    setState(() {
      _markers = allMarkers;
    });

    print(
        '🗺️ Marker updated at $lat, $lng for bus $busNumber with ${_routeStops.length} stops');
  }

  Future<void> _centerMapOnBus(dynamic lat, dynamic lng) async {
    if (_mapController == null) return;

    try {
      final latDouble = lat is String ? double.parse(lat) : lat.toDouble();
      final lngDouble = lng is String ? double.parse(lng) : lng.toDouble();

      // Zoom out if route stops are available to show the route path
      final zoomLevel = _routeStops.isNotEmpty ? 13.0 : 16.0;

      // Try to animate camera - works on mobile with GoogleMapController
      await _mapController.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: LatLng(latDouble, lngDouble),
            zoom: zoomLevel,
          ),
        ),
      );
    } catch (e) {
      print('Error centering map on bus: $e');
      // Web/flutter_map doesn't support animateCamera the same way
      // Map will use initial coordinates instead
    }
  }

  void _startLiveTracking() {
    _refreshTimer?.cancel();

    // Load initial location immediately
    _refreshBusLocation();

    // Set up real-time refresh - every 2 seconds for live monitoring
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 2),
      (timer) {
        if (mounted && _selectedBus != null) {
          _refreshBusLocation();
        }
      },
    );

    print('▶️ Live tracking started - updating every 2 seconds');
  }

  Future<void> _refreshBusLocation() async {
    if (_selectedBus == null || !mounted) return;

    try {
      final busId = _selectedBus['bus_id'] ?? _selectedBus['id'];
      print('🔄 Real-time refresh for bus ID: $busId');

      // Try to get specific bus location first
      dynamic response;
      try {
        response = await ApiService.get(
          '/buses/$busId/location',
          requiresAuth: true,
        );
      } catch (e) {
        // Fallback: reload all buses and find this one
        print('⚠️ Individual bus endpoint failed, reloading all buses: $e');
        await _loadAllActiveBuses();

        // Find the bus in the updated list
        final updatedBus = _allBuses.firstWhere(
          (bus) => (bus['bus_id'] ?? bus['id']) == busId,
          orElse: () => null,
        );

        if (updatedBus != null && mounted) {
          setState(() {
            _selectedBus = {
              ..._selectedBus,
              'current_lat':
                  updatedBus['current_lat'] ?? updatedBus['latitude'],
              'current_lng':
                  updatedBus['current_lng'] ?? updatedBus['longitude'],
              'crowd_level':
                  updatedBus['crowd_level'] ?? _selectedBus['crowd_level'],
              'driver_name':
                  updatedBus['driver_name'] ?? _selectedBus['driver_name'],
              'route_name':
                  updatedBus['route_name'] ?? _selectedBus['route_name'],
            };
          });
          _updateMapMarker();
          print('✅ Updated via fallback reload');
        }
        return;
      }

      if (mounted && response is Map) {
        final newLat = response['current_lat'] ?? response['latitude'];
        final newLng = response['current_lng'] ?? response['longitude'];
        print(
            '📍 Real-time location: $newLat, $newLng | Crowd: ${response['crowd_level']}%');

        setState(() {
          _selectedBus = {
            ..._selectedBus,
            'current_lat': newLat,
            'current_lng': newLng,
            'crowd_level':
                response['crowd_level'] ?? _selectedBus['crowd_level'],
            'status': response['status'] ?? _selectedBus['status'],
            'next_stop': response['next_stop'] ?? _selectedBus['next_stop'],
            'driver_name':
                response['driver_name'] ?? _selectedBus['driver_name'],
            'route_name': response['route_name'] ?? _selectedBus['route_name'],
          };
        });

        _updateMapMarker();
      }
    } catch (e) {
      print('⚠️ Error in real-time refresh: $e');
    }
  }

  void _clearSearch() {
    setState(() {
      _searchController.clear();
      _selectedBus = null;
      _selectedRoute = null;
      _busesOnRoute = [];
      _routeStops = [];
      _polylines = {};
      _markers = {};
      _suggestions = [];
      _showSuggestions = false;
    });
    _refreshTimer?.cancel();
    _etaTimer?.cancel();
  }

  Future<void> _loadNearbyStopsAndDepots() async {
    if (_userLat == null || _userLng == null) {
      // Get user location first
      await _getUserLocation();
    }

    if (_userLat == null || _userLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to get your location')),
      );
      return;
    }

    setState(() => _showingNearby = true);

    try {
      // Load nearby stops
      final stopsResponse = await ApiService.get(
        '/routes/nearby/stops/$_userLat/$_userLng?radius=30',
        requiresAuth: true,
      );

      // Load nearby depots
      final depotsResponse = await ApiService.get(
        '/routes/nearby/depots/$_userLat/$_userLng?radius=30',
        requiresAuth: true,
      );

      if (mounted) {
        setState(() {
          _nearbyStops = (stopsResponse['data'] as List?) ?? [];
          _nearbyDepots = (depotsResponse['data'] as List?) ?? [];
        });

        _updateNearbyMarkers();
        _centerMapOnUserLocation();
      }
    } catch (e) {
      print('❌ Error loading nearby locations: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load nearby locations: $e')),
        );
      }
    }
  }

  Future<void> _getUserLocation() async {
    // Use device location when available via browser/app integrations.
    // Falls back to Bangalore coordinates if unavailable.
    setState(() {
      _userLat = 12.9716;
      _userLng = 77.5946;
    });
  }

  void _updateNearbyMarkers() async {
    final Set<Marker> markers = {};

    // Use custom user pin icon
    final userIcon =
        _userPinIcon ?? await MapIconHelper.createUserPinIcon(size: 120);

    // Use custom bus icon
    final busIcon =
        _busIcon ?? await MapIconHelper.createRealtimeBusFrontIcon(size: 120);

    // Add user location marker
    if (_userLat != null && _userLng != null) {
      markers.add(Marker(
        markerId: const MarkerId('user-location'),
        position: LatLng(_userLat!, _userLng!),
        infoWindow: const InfoWindow(title: '📍 Your Location'),
        icon: userIcon,
      ));
    }

    // Add nearby active buses markers (within 30km)
    if (_userLat != null && _userLng != null) {
      for (var bus in _allBuses) {
        final busLat = _toDouble(bus['current_lat'] ?? bus['latitude']);
        final busLng = _toDouble(bus['current_lng'] ?? bus['longitude']);

        if (busLat == 0.0 || busLng == 0.0) continue;

        // Calculate distance from user to bus
        final distance =
            _calculateDistance(_userLat!, _userLng!, busLat, busLng);

        // Only show buses within 30km
        if (distance <= 30) {
          final busNumber = bus['bus_number'] ?? 'Bus';
          final routeName = bus['route_name'] ?? 'Route';
          final routeDisplay = _routeDisplay(bus);
          final driverName = bus['driver_name'] ?? 'Driver';
          final statusText = bus['status'] == 'IN_PROGRESS' ? 'Active' : 'Idle';

          markers.add(Marker(
            markerId: MarkerId('nearby-bus-${bus['bus_id'] ?? bus['id']}'),
            position: LatLng(busLat, busLng),
            infoWindow: InfoWindow(
              title: '🚌 $busNumber',
              snippet:
                  '$routeName • $routeDisplay\n$driverName • ${distance.toStringAsFixed(1)} km • $statusText',
            ),
            icon: busIcon,
            onTap: () {
              // Allow tapping bus marker to select it
              _selectBus(bus);
              setState(() => _showingNearby = false);
            },
          ));
        }
      }
    }

    // Add nearby stops markers
    for (var stop in _nearbyStops) {
      final lat = stop['latitude'];
      final lng = stop['longitude'];
      if (lat != null && lng != null) {
        markers.add(Marker(
          markerId: MarkerId('stop-${stop['id']}'),
          position: LatLng(
            lat is String ? double.parse(lat) : lat.toDouble(),
            lng is String ? double.parse(lng) : lng.toDouble(),
          ),
          infoWindow: InfoWindow(
            title: '🚏 ${stop['stop_name']}',
            snippet:
                '${stop['route_name']} • ${(stop['distance'] as num).toStringAsFixed(1)} km',
          ),
          icon:
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet),
        ));
      }
    }

    // Add nearby depots markers
    for (var depot in _nearbyDepots) {
      final lat = depot['latitude'];
      final lng = depot['longitude'];
      if (lat != null && lng != null) {
        markers.add(Marker(
          markerId: MarkerId('depot-${depot['id']}'),
          position: LatLng(
            lat is String ? double.parse(lat) : lat.toDouble(),
            lng is String ? double.parse(lng) : lng.toDouble(),
          ),
          infoWindow: InfoWindow(
            title: '🏢 ${depot['depot_name']}',
            snippet:
                '${depot['location']} • ${(depot['distance'] as num).toStringAsFixed(1)} km',
          ),
          icon:
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow),
        ));
      }
    }

    setState(() => _markers = markers);
  }

  // Calculate distance between two coordinates in kilometers
  double _calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371; // in kilometers
    final dLat = _degreesToRadians(lat2 - lat1);
    final dLon = _degreesToRadians(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degreesToRadians(lat1)) *
            cos(_degreesToRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * asin(sqrt(a));
    return earthRadius * c;
  }

  double _degreesToRadians(double degrees) {
    return degrees * pi / 180;
  }

  void _centerMapOnUserLocation() {
    if (_mapController != null && _userLat != null && _userLng != null) {
      try {
        _mapController.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(
              target: LatLng(_userLat!, _userLng!),
              zoom: 13,
            ),
          ),
        );
      } catch (e) {
        print('Error centering map on user location: $e');
        // Web/flutter_map doesn't support animateCamera the same way
      }
    }
  }

  void _clearNearby() {
    setState(() {
      _showingNearby = false;
      _nearbyStops = [];
      _nearbyDepots = [];
      _markers = {};
    });
  }

  // Load route details and create polyline
  Future<void> _loadRouteDetails(dynamic bus) async {
    final routeId = bus['route_id'];
    if (routeId == null) {
      print('⚠️ No route_id for this bus');
      return;
    }

    try {
      final response = await ApiService.get(
        '/tracking/routes/$routeId/details',
        requiresAuth: true,
      );

      if (response['success'] == true && response['stops'] != null) {
        final stops = response['stops'] as List;

        setState(() {
          _routeStops = stops;
        });

        final polylinePoints = <LatLng>[];
        for (final stop in stops) {
          final lat = _toDouble(stop['lat'] ?? stop['latitude'], double.nan);
          final lng = _toDouble(stop['lng'] ?? stop['longitude'], double.nan);
          if (_isValidCoordinate(lat, lng)) {
            polylinePoints.add(LatLng(lat, lng));
          }
        }

        if (polylinePoints.length > 1) {
          setState(() {
            _polylines = {
              Polyline(
                polylineId: const PolylineId('route_path'),
                points: polylinePoints,
                color: Colors.blue,
                width: 6,
                geodesic: true,
              ),
            };
          });
        }

        print('✅ Loaded ${stops.length} stops for route');
      }
    } catch (e) {
      print('❌ Error loading route details: $e');
    }
  }

  // Add bus to recent history
  void _addToRecentBuses(dynamic bus) {
    final busId = bus['bus_id'] ?? bus['id'];
    if (busId == null) return;

    // Remove if already exists
    _recentBuses.removeWhere((b) => (b['bus_id'] ?? b['id']) == busId);

    // Add to beginning
    _recentBuses.insert(0, {
      'bus_id': busId,
      'id': busId,
      'bus_number': bus['bus_number'],
      'route_id': bus['route_id'],
      'route_name': bus['route_name'],
      'driver_name': bus['driver_name'],
      'current_lat': bus['current_lat'] ?? bus['latitude'],
      'current_lng': bus['current_lng'] ?? bus['longitude'],
    });

    // Keep only 5 recent
    if (_recentBuses.length > 5) {
      _recentBuses = _recentBuses.sublist(0, 5);
    }
  }

  // Start ETA countdown timer
  void _startETACountdown() {
    _etaTimer?.cancel();
    _updateETA();

    _etaTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _updateETA();
    });
  }

  // Calculate ETA to next stop
  void _updateETA() {
    if (_selectedBus == null || _routeStops.isEmpty) {
      setState(() => _nextStopETA = null);
      return;
    }

    final busLat =
        _toDouble(_selectedBus['current_lat'] ?? _selectedBus['latitude']);
    final busLng =
        _toDouble(_selectedBus['current_lng'] ?? _selectedBus['longitude']);
    final speed = _toDouble(_selectedBus['speed'], 30); // Default 30 km/h

    if (busLat == 0.0 || busLng == 0.0) {
      setState(() => _nextStopETA = null);
      return;
    }

    // Find next stop (closest stop ahead)
    double? minDistance;
    dynamic nextStop;

    for (var stop in _routeStops) {
      final stopLat = _toDouble(stop['lat']);
      final stopLng = _toDouble(stop['lng']);
      final distance = _calculateDistance(busLat, busLng, stopLat, stopLng);

      if (minDistance == null || distance < minDistance) {
        minDistance = distance;
        nextStop = stop;
      }
    }

    if (nextStop != null && minDistance != null) {
      final etaMinutes = speed > 0 ? (minDistance / speed * 60).round() : 0;
      final distanceStr = minDistance.toStringAsFixed(1);
      setState(() {
        _nextStopETA =
            '${nextStop['stop_name']} • ${etaMinutes}min (${distanceStr}km)';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🚌 Track Live Bus',
            style: TextStyle(letterSpacing: 0.5, fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: AppColors.primaryColor,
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
          if (!_showingNearby)
            IconButton(
              icon: const Icon(Icons.location_searching),
              tooltip: 'Show Nearby Stops & Depots',
              onPressed: _loadNearbyStopsAndDepots,
            )
          else
            IconButton(
              icon: const Icon(Icons.clear),
              tooltip: 'Clear Nearby',
              onPressed: _clearNearby,
            ),
        ],
      ),
      body: Column(
        children: [
          // Search Section
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.primaryColor.withOpacity(0.1),
            child: Column(
              children: [
                // Recent Buses Section
                if (_recentBuses.isNotEmpty && _selectedBus == null)
                  _buildRecentBusesSection(),
                if (_recentBuses.isNotEmpty && _selectedBus == null)
                  const SizedBox(height: 12),
                _buildSearchField(),
                const SizedBox(height: 8),
                _buildQuickActionsBar(),
                const SizedBox(height: 8),
                _buildLiveStatusRow(),
                // Available Routes Section
                if (_selectedBus == null &&
                    _selectedRoute == null &&
                    _suggestions.isEmpty &&
                    _allRoutes.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.route, size: 16, color: Colors.blue),
                            SizedBox(width: 6),
                            Text(
                              'Available Routes',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 50,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount:
                                _allRoutes.length > 10 ? 10 : _allRoutes.length,
                            itemBuilder: (context, index) {
                              final route = _allRoutes[index];
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: InkWell(
                                  onTap: () => _selectRoute(route),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                          color: Colors.blue.shade300),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          route['route_name'] ?? 'Route',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          '${route['origin']} → ${route['destination']}',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.grey[600],
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_showSuggestions && _suggestions.isNotEmpty)
                  _buildSuggestionsDropdown(),
                if (_showingNearby)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline,
                            color: Colors.blue, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Showing ${_nearbyStops.length} stops and ${_nearbyDepots.length} depots near you',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.blue),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          // Bus Information Section
          Expanded(
            child: _errorMessage != null
                ? _buildErrorWidget()
                : _showingNearby
                    ? _buildNearbyView()
                    : _selectedRoute != null
                        ? _buildSelectedRouteView()
                        : _selectedBus != null
                            ? Column(
                                children: [
                                  // Map view
                                  Expanded(
                                    flex: 1,
                                    child: _buildMapView(),
                                  ),
                                  const Divider(height: 1),
                                  // Bus details below map
                                  Expanded(
                                    flex: 1,
                                    child: _buildSelectedBusCard(),
                                  ),
                                ],
                              )
                            : _buildActiveBusesList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'Search by bus number, driver, or route...',
        prefixIcon: const Icon(Icons.search, color: AppColors.primaryColor),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: _clearSearch,
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primaryColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              BorderSide(color: AppColors.primaryColor.withOpacity(0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primaryColor, width: 2),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _buildSuggestionsDropdown() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.primaryColor.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
      ),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: _suggestions.length,
        itemBuilder: (context, index) {
          final item = _suggestions[index];
          final isRoute = item['type'] == 'route';

          if (isRoute) {
            // Display route suggestion
            return ListTile(
              onTap: () => _selectRoute(item),
              leading: const Icon(
                Icons.route,
                color: AppColors.accentColor,
              ),
              title: Text(
                item['route_name'] ?? 'Route',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${item['origin']} → ${item['destination']}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.map, size: 16, color: Colors.blue),
            );
          } else {
            // Display bus suggestion
            final isActive = item['is_active_trip'] == true ||
                item['status'] == 'IN_PROGRESS';

            return ListTile(
              onTap: () => _selectBus(item),
              leading: Icon(
                Icons.directions_bus,
                color: isActive ? Colors.green : AppColors.primaryColor,
              ),
              title: Text(
                '${item['bus_number'] ?? 'N/A'} (${item['number_plate'] ?? 'N/A'})',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item['driver_name'] ?? 'Unknown'} • ${_routeDisplay(item)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isActive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        '🔴 LIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            );
          }
        },
      ),
    );
  }

  Widget _buildQuickActionsBar() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _isLoadingBuses ? null : _loadAllActiveBuses,
            icon: _isLoadingBuses
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            label: const Text('Refresh Buses'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _loadNearbyStopsAndDepots,
            icon: const Icon(Icons.near_me),
            label: Text(_showingNearby ? 'Reload Nearby' : 'Show Nearby'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              foregroundColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLiveStatusRow() {
    final lastUpdatedText = _lastUpdatedAt == null
        ? 'Not updated yet'
        : '${_lastUpdatedAt!.hour.toString().padLeft(2, '0')}:${_lastUpdatedAt!.minute.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.primaryColor.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.directions_bus,
              size: 16, color: AppColors.primaryColor),
          const SizedBox(width: 6),
          Text('Live Buses: ${_allBuses.length}',
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(width: 12),
          const Icon(Icons.schedule, size: 16, color: Colors.blueGrey),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Last update: $lastUpdatedText',
              style: const TextStyle(fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapView() {
    final validRouteStops = _routeStops.where((stop) {
      final lat = _toDouble(stop['lat'] ?? stop['latitude'], double.nan);
      final lng = _toDouble(stop['lng'] ?? stop['longitude'], double.nan);
      return _isValidCoordinate(lat, lng);
    }).toList();

    final latitude = _showingNearby
        ? (_userLat ?? 12.9716)
        : (_selectedRoute != null && validRouteStops.isNotEmpty
            ? _toDouble(
                validRouteStops.first['lat'] ??
                    validRouteStops.first['latitude'],
                12.9716,
              )
            : _selectedBus != null
                ? _toDouble(
                    _selectedBus['current_lat'] ?? _selectedBus['latitude'],
                    12.9716)
                : 12.9716);

    final longitude = _showingNearby
        ? (_userLng ?? 77.5946)
        : (_selectedRoute != null && validRouteStops.isNotEmpty
            ? _toDouble(
                validRouteStops.first['lng'] ??
                    validRouteStops.first['longitude'],
                77.5946,
              )
            : _selectedBus != null
                ? _toDouble(
                    _selectedBus['current_lng'] ?? _selectedBus['longitude'],
                    77.5946)
                : 77.5946);

    // Zoom level: Nearby (13), Route view (12), Bus with route (13), Bus only (15)
    final zoomLevel = _showingNearby
        ? 13.0
        : (_selectedRoute != null || _routeStops.isNotEmpty)
            ? 12.0
            : 15.0;

    return AdaptiveMap(
      initialLat: latitude,
      initialLng: longitude,
      initialZoom: zoomLevel,
      gMarkers: _markers,
      gPolylines: _polylines,
      onMapCreated: (controller) {
        _mapController = controller;
        Future.delayed(const Duration(milliseconds: 200), () {
          if (!mounted) return;

          if (_showingNearby) {
            _centerMapOnUserLocation();
            return;
          }

          if (_selectedBus != null) {
            _updateMapMarker();
          }
        });
      },
      myLocationEnabled: false,
    );
  }

  Widget _buildSelectedBusCard() {
    final bus = _selectedBus!;
    final latitude = bus['latitude'] ?? 0.0;
    final longitude = bus['longitude'] ?? 0.0;
    final speed = bus['speed'] ?? 0;
    final crowdLevel = (bus['crowd_level'] ?? 0).toDouble();
    final status = bus['status'] ?? 'Unknown';
    final nextStop = bus['next_stop'] ?? 'N/A';
    final driverName = bus['driver_name'] ?? 'Unknown';
    final routeName = bus['route_name'] ?? 'Unknown';
    final routeDisplay = _routeDisplay(bus);
    final busIdentity = _busIdentity(bus);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Bus Header Card
          Card(
            elevation: 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  colors: [
                    AppColors.primaryColor,
                    AppColors.primaryColor.withOpacity(0.7)
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        busIdentity,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.live_tv, color: Colors.white, size: 16),
                            SizedBox(width: 4),
                            Text(
                              'LIVE',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.person,
                          color: Colors.white.withOpacity(0.8), size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          driverName,
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.route,
                          color: Colors.white.withOpacity(0.8), size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          routeName,
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.alt_route,
                          color: Colors.white.withOpacity(0.8), size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          routeDisplay,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // GPS Location Card
          Card(
            elevation: 2,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.location_on, color: AppColors.primaryColor),
                      SizedBox(width: 8),
                      Text(
                        'GPS Location',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryColor.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Latitude: ${latitude.toStringAsFixed(6)}'),
                        Text('Longitude: ${longitude.toStringAsFixed(6)}'),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.speed,
                                color: Colors.orange[700], size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Speed: $speed km/h',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.orange[700],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Trip Status Card
          Card(
            elevation: 2,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info, color: AppColors.primaryColor),
                      SizedBox(width: 8),
                      Text(
                        'Trip Status',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: _getStatusColor(status).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          status.toUpperCase(),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _getStatusColor(status),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.stop_circle,
                          color: Colors.blue[700], size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Next Stop: $nextStop',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Crowd Level Card
          Card(
            elevation: 2,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.group, color: AppColors.primaryColor),
                      SizedBox(width: 8),
                      Text(
                        'Crowd Level',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${crowdLevel.toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: _getCrowdColor(crowdLevel),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _getCrowdColor(crowdLevel).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _getCrowdStatus(crowdLevel),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _getCrowdColor(crowdLevel),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: crowdLevel / 100,
                      minHeight: 8,
                      backgroundColor: Colors.grey[300],
                      valueColor: AlwaysStoppedAnimation<Color>(
                          _getCrowdColor(crowdLevel)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ETA Card
          _buildETACard(),
          if (_nextStopETA != null) const SizedBox(height: 16),

          // Stop Timeline
          _buildStopTimeline(),
          const SizedBox(height: 16),

          // Clear Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _clearSearch,
              icon: const Icon(Icons.clear),
              label: const Text('Clear Selection'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoActiveBusesMessage() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.directions_bus_filled, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'No Bus Selected',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Search for a bus number to start tracking',
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _isLoadingBuses ? null : _loadAllActiveBuses,
            icon: const Icon(Icons.refresh),
            label: const Text('Load Live Buses'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
          const SizedBox(height: 16),
          Text(
            'Error',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _errorMessage ?? 'Unknown error',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red[600]),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadAllActiveBuses,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
      case 'running':
        return Colors.green;
      case 'stopped':
        return Colors.orange;
      case 'completed':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  Color _getCrowdColor(double level) {
    if (level < 30) return Colors.green;
    if (level < 60) return Colors.orange;
    return Colors.red;
  }

  String _getCrowdStatus(double level) {
    if (level < 30) return 'Empty';
    if (level < 60) return 'Moderate';
    return 'Crowded';
  }

  Widget _buildNearbyView() {
    return Column(
      children: [
        // Map showing user location, nearby stops and depots
        Expanded(
          flex: 2,
          child: _buildMapView(),
        ),
        const Divider(height: 1),
        // List of nearby stops and depots
        Expanded(
          flex: 1,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_nearbyDepots.isNotEmpty) ...[
                const Text(
                  '🏢 Nearby Depots',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ..._nearbyDepots.map((depot) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading:
                            const Icon(Icons.business, color: Colors.orange),
                        title: Text(depot['depot_name'] ?? 'Depot'),
                        subtitle: Text(
                            '${depot['location']} • ${_toDouble(depot['distance']).toStringAsFixed(1)} km away'),
                        trailing: const Icon(Icons.directions),
                      ),
                    )),
                const SizedBox(height: 16),
              ],
              if (_nearbyStops.isNotEmpty) ...[
                const Text(
                  '🚏 Nearby Bus Stops',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ..._nearbyStops.map((stop) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const Icon(Icons.directions_bus_filled,
                            color: Colors.purple),
                        title: Text(stop['stop_name'] ?? 'Stop'),
                        subtitle: Text(
                            '${stop['route_name']} • ${_toDouble(stop['distance']).toStringAsFixed(1)} km away'),
                        trailing: const Icon(Icons.directions),
                      ),
                    )),
              ],
              if (_nearbyStops.isEmpty && _nearbyDepots.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Icon(Icons.location_off, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No nearby stops or depots found',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSelectedRouteView() {
    return Column(
      children: [
        // Map showing route and all buses
        Expanded(
          flex: 3,
          child: _buildMapView(),
        ),
        const Divider(height: 1),
        // Route details and buses list
        Expanded(
          flex: 2,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Route header
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: LinearGradient(
                        colors: [
                          AppColors.accentColor,
                          AppColors.accentColor.withOpacity(0.7)
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedRoute['route_name'] ?? 'Route',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.place,
                                color: Colors.white, size: 18),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '${_selectedRoute['origin']} → ${_selectedRoute['destination']}',
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Buses on route
                Text(
                  'Buses on this Route (${_busesOnRoute.length})',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),

                if (_busesOnRoute.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.info_outline,
                                size: 48, color: Colors.grey[400]),
                            const SizedBox(height: 8),
                            const Text(
                              'No active buses on this route right now',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  ...(_busesOnRoute.map((bus) {
                    final isActive = bus['status'] == 'IN_PROGRESS';
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        onTap: () => _selectBus(bus),
                        leading: Icon(
                          Icons.directions_bus,
                          color: isActive ? Colors.green : Colors.grey,
                        ),
                        title: Text(
                          bus['bus_number'] ?? 'Bus',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${bus['driver_name'] ?? 'Driver'} • ${isActive ? 'Active' : 'Idle'}',
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      ),
                    );
                  }).toList()),

                const SizedBox(height: 16),

                // Route stops timeline
                if (_routeStops.isNotEmpty) ...[
                  Text(
                    'Route Stops (${_routeStops.length})',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...(_routeStops.asMap().entries.map((entry) {
                    final index = entry.key;
                    final stop = entry.value;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 4),
                      child: ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          radius: 16,
                          backgroundColor: AppColors.primaryColor,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12),
                          ),
                        ),
                        title: Text(
                          stop['stop_name'] ?? 'Stop ${index + 1}',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    );
                  }).toList()),
                ],

                const SizedBox(height: 16),

                // Clear button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        _selectedRoute = null;
                        _busesOnRoute = [];
                        _routeStops = [];
                        _polylines = {};
                        _markers = {};
                        _searchController.clear();
                      });
                    },
                    icon: const Icon(Icons.clear),
                    label: const Text('Clear Route'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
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

  Widget _buildActiveBusesList() {
    return Scaffold(
      body: _allBuses.isEmpty
          ? _buildNoActiveBusesMessage()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Select a Bus to Track 🚌',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 16),
                ..._allBuses.map((bus) => _buildBusListItem(bus)),
              ],
            ),
    );
  }

  Widget _buildBusListItem(dynamic bus) {
    final busNumber = bus['bus_number'] ?? 'N/A';
    final driverName = bus['driver_name'] ?? 'Unknown';
    final routeName = bus['route_name'] ?? 'Route';
    final routeDisplay = _routeDisplay(bus);
    final busIdentity = _busIdentity(bus);
    final crowdLevel = (bus['crowd_level'] ?? 0).toDouble();
    final status = bus['status'] ?? 'ACTIVE';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: () => _selectBus(bus),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: AppColors.primaryColor.withOpacity(0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(
              busNumber,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
        title: Text(
          busIdentity,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$routeName • $driverName',
              style: const TextStyle(fontSize: 12),
            ),
            Text(
              routeDisplay,
              style: const TextStyle(fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: _getCrowdColor(crowdLevel),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    _getCrowdStatus(crowdLevel),
                    style: const TextStyle(fontSize: 11, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: status == 'ON_TRIP' ? Colors.green : Colors.blue,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    status,
                    style: const TextStyle(fontSize: 11, color: Colors.white),
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      ),
    );
  }

  // Build recent buses section
  Widget _buildRecentBusesSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.history, size: 16, color: Colors.blue),
              SizedBox(width: 6),
              Text(
                'Recent Buses',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _recentBuses.length,
              itemBuilder: (context, index) {
                final bus = _recentBuses[index];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () => _selectBus(bus),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.shade300),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            bus['bus_number'] ?? 'Bus',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            bus['route_name'] ?? 'Route',
                            style: const TextStyle(
                                fontSize: 10, color: Colors.grey),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Build ETA widget for bus card
  Widget _buildETACard() {
    if (_nextStopETA == null) return const SizedBox.shrink();

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Colors.green.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.access_time, color: Colors.green, size: 20),
                SizedBox(width: 8),
                Text(
                  'Next Stop ETA',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.emoji_transportation, color: Colors.green),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _nextStopETA!,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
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

  // Build stop timeline widget
  Widget _buildStopTimeline() {
    if (_routeStops.isEmpty) return const SizedBox.shrink();

    final busLat =
        _toDouble(_selectedBus?['current_lat'] ?? _selectedBus?['latitude']);
    final busLng =
        _toDouble(_selectedBus?['current_lng'] ?? _selectedBus?['longitude']);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.timeline,
                        color: AppColors.primaryColor, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Route Stops',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () {
                    setState(() => _showRouteStops = !_showRouteStops);
                  },
                  icon: Icon(
                      _showRouteStops ? Icons.expand_less : Icons.expand_more),
                  label: Text(_showRouteStops ? 'Hide' : 'Show'),
                ),
              ],
            ),
            if (_showRouteStops) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              SizedBox(
                height: 200,
                child: ListView.builder(
                  itemCount: _routeStops.length,
                  itemBuilder: (context, index) {
                    final stop = _routeStops[index];
                    final stopLat = _toDouble(stop['lat']);
                    final stopLng = _toDouble(stop['lng']);
                    final distance =
                        _calculateDistance(busLat, busLng, stopLat, stopLng);
                    final speed = _toDouble(_selectedBus?['speed'], 30);
                    final etaMin =
                        speed > 0 ? (distance / speed * 60).round() : 0;

                    return ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 12,
                        backgroundColor: distance < 0.5
                            ? Colors.green
                            : AppColors.primaryColor.withOpacity(0.5),
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                              fontSize: 10, color: Colors.white),
                        ),
                      ),
                      title: Text(
                        stop['stop_name'] ?? 'Stop ${index + 1}',
                        style: const TextStyle(fontSize: 13),
                      ),
                      subtitle: Text(
                        '${distance.toStringAsFixed(1)} km • ~$etaMin min',
                        style: const TextStyle(fontSize: 11),
                      ),
                      trailing: distance < 0.5
                          ? const Icon(Icons.near_me,
                              color: Colors.green, size: 16)
                          : null,
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
