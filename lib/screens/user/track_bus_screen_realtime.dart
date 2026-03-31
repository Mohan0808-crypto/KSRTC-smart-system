import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:async';
import 'dart:convert';
import '../../utils/constants.dart';
import '../../utils/app_colors.dart';
import '../../utils/map_icon_helper.dart';

class TrackBusScreen extends StatefulWidget {
  const TrackBusScreen({super.key});

  @override
  State<TrackBusScreen> createState() => _TrackBusScreenState();
}

class _TrackBusScreenState extends State<TrackBusScreen> {
  final TextEditingController _busNumberController = TextEditingController();
  GoogleMapController? _mapController;
  Timer? _locationUpdateTimer;

  // Map state
  LatLng? _busLocation;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  bool _isLoading = false;
  String? _errorMessage;
  String? _currentBusNumber;
  bool _mapReady = false;
  BitmapDescriptor? _busIcon;

  // Bus info
  Map<String, dynamic>? _busInfo;
  final List<List<double>> _locationHistory = [];

  @override
  void dispose() {
    _locationUpdateTimer?.cancel();
    _busNumberController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadBusIcon();
  }

  Future<void> _loadBusIcon() async {
    _busIcon = await MapIconHelper.createRealtimeBusFrontIcon(size: 120);
    if (mounted) setState(() {});
  }

  // Search for bus by bus number
  void _searchBus() async {
    final busNumber = _busNumberController.text.trim();

    if (busNumber.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter bus number';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Fetch live location
      await _fetchBusLocation(busNumber);

      // Start auto-update every 5 seconds
      _startLocationUpdates(busNumber);

      setState(() {
        _currentBusNumber = busNumber;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  // Fetch bus location from backend
  Future<void> _fetchBusLocation(String busNumber) async {
    try {
      final url =
          Uri.parse('${AppConstants.baseUrl}/location/trackBus/$busNumber');

      debugPrint('🔗 Fetching: $url');
      final response = await http.get(url).timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception('Request timeout'),
          );

      debugPrint('📥 Response: ${response.statusCode}');
      debugPrint('📦 Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['success'] != true) {
          throw Exception(data['error'] ?? 'API returned error');
        }

        final busData = data['data'];

        if (busData == null) {
          throw Exception('No bus data in response');
        }

        final lat = busData['latitude'];
        final lng = busData['longitude'];

        debugPrint('📍 Raw coordinates - Lat: $lat, Lng: $lng');

        if (lat == null || lng == null) {
          throw Exception('Bus location coordinates not available');
        }

        final double latitude =
            lat is String ? double.parse(lat) : (lat as num).toDouble();
        final double longitude =
            lng is String ? double.parse(lng) : (lng as num).toDouble();

        final location = LatLng(latitude, longitude);
        debugPrint(
            '✅ Parsed location: ${location.latitude}, ${location.longitude}');

        setState(() {
          _busLocation = location;
          _busInfo = busData;
          _locationHistory.add([location.latitude, location.longitude]);
          debugPrint('✅ State updated with location');
        });

        // Update map with location
        if (_mapReady && _mapController != null) {
          debugPrint('🗺️ Map is ready, updating marker');
          _updateMapMarker(location);
        } else {
          debugPrint(
              '⏳ Map not ready yet (_mapReady: $_mapReady, _mapController: ${_mapController != null}), scheduling update');
          // Schedule update for when map is ready
          Future.delayed(const Duration(milliseconds: 500), () {
            if (_mapReady && _mapController != null && _busLocation != null) {
              debugPrint('🗺️ Map ready after delay, updating marker');
              _updateMapMarker(_busLocation!);
            }
          });
        }
      } else if (response.statusCode == 404) {
        throw Exception('Bus not found or not currently in service');
      } else {
        throw Exception('API Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error in _fetchBusLocation: $e');
      throw Exception('Error: $e');
    }
  }

  // Start auto-updating bus location every 5 seconds
  void _startLocationUpdates(String busNumber) {
    _locationUpdateTimer?.cancel();

    _locationUpdateTimer = Timer.periodic(
      const Duration(seconds: 5),
      (timer) {
        _fetchBusLocation(busNumber).catchError((e) {
          print('Error updating location: $e');
        });
      },
    );
  }

  // Update marker on map
  void _updateMapMarker(LatLng location) async {
    debugPrint(
        '🗺️ Updating marker at: ${location.latitude}, ${location.longitude}');

    // Load icon if not already loaded
    final icon =
        _busIcon ?? await MapIconHelper.createRealtimeBusFrontIcon(size: 120);

    final newMarkers = <Marker>{
      Marker(
        markerId: const MarkerId('bus_location'),
        position: location,
        infoWindow: InfoWindow(
          title: _busInfo?['bus_number'] ?? 'Bus',
          snippet:
              'Location: ${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)}\nCrowd: ${_busInfo?['crowd_level'] ?? 'Unknown'}',
        ),
        icon: icon,
      ),
    };

    final newPolylines = <Polyline>{};
    if (_locationHistory.length > 1) {
      newPolylines.add(
        Polyline(
          polylineId: const PolylineId('route_history'),
          points:
              _locationHistory.map((loc) => LatLng(loc[0], loc[1])).toList(),
          color: Colors.blue,
          width: 3,
          geodesic: true,
        ),
      );
    }

    setState(() {
      _markers = newMarkers;
      _polylines = newPolylines;
    });

    // Move camera to bus location
    if (_mapReady && _mapController != null) {
      debugPrint('📍 Moving camera to location');
      _mapController!
          .animateCamera(CameraUpdate.newLatLngZoom(location, 15))
          .onError((error, stackTrace) {
        debugPrint('⚠️ Camera animation error: $error');
      });
    }
  }

  // Stop tracking
  void _stopTracking() {
    _locationUpdateTimer?.cancel();
    setState(() {
      _currentBusNumber = null;
      _busLocation = null;
      _busInfo = null;
      _markers.clear();
      _polylines.clear();
      _locationHistory.clear();
      _busNumberController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Track Bus - Live Location'),
        backgroundColor: AppColors.primaryColor,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              children: [
                TextField(
                  controller: _busNumberController,
                  decoration: InputDecoration(
                    hintText: 'Enter bus number (e.g., KA01AB1234)',
                    prefixIcon: const Icon(Icons.directions_bus),
                    suffixIcon: _currentBusNumber != null
                        ? IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: _stopTracking,
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onSubmitted: (_) => _searchBus(),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _searchBus,
                    icon: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.search),
                    label: const Text('Search Bus'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: AppColors.primaryColor,
                    ),
                  ),
                ),
                // Error message
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        border: Border.all(color: Colors.red),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.error_outline,
                                  color: Colors.red),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(
                                      color: Colors.red, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Try: KA-5000, KA-5001, KA-5002',
                            style: TextStyle(fontSize: 12, color: Colors.red),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Map
          Expanded(
            child: _currentBusNumber == null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.directions_bus,
                          size: 80,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Search for a bus to track',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  )
                : GoogleMap(
                    key: ValueKey(
                      _busLocation == null
                          ? 'default_location'
                          : '${_busLocation!.latitude},${_busLocation!.longitude}',
                    ),
                    onMapCreated: (controller) {
                      debugPrint('✅ GoogleMap created - controller ready');
                      _mapController = controller;
                      setState(() {
                        _mapReady = true;
                      });
                      debugPrint('✅ _mapReady set to true');
                      if (_busLocation != null) {
                        debugPrint(
                            '🗺️ Bus location available on map creation: $_busLocation');
                        _updateMapMarker(_busLocation!);
                      }
                    },
                    initialCameraPosition: CameraPosition(
                      target: _busLocation ?? const LatLng(12.9716, 77.5946),
                      zoom: 14,
                    ),
                    markers: _markers,
                    polylines: _polylines,
                    myLocationButtonEnabled: true,
                    myLocationEnabled: true,
                  ),
          ),
          // Bus Info Panel
          if (_busInfo != null)
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info_outline, color: AppColors.primaryColor),
                      SizedBox(width: 8),
                      Text(
                        'Bus Details',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    'Bus Number',
                    _busInfo!['bus_number'] ?? 'N/A',
                  ),
                  _buildInfoRow(
                    'Current Location (GPS)',
                    _formatLatLng(
                        _busInfo!['latitude'], _busInfo!['longitude']),
                  ),
                  _buildInfoRow(
                    'Driver',
                    _busInfo!['driver_name'] ?? 'N/A',
                  ),
                  _buildInfoRow(
                    'Status',
                    _busInfo!['status'] ?? 'N/A',
                  ),
                  _buildInfoRow(
                    'Crowd Level',
                    _busInfo!['crowd_level'] ?? 'Unknown',
                  ),
                  _buildInfoRow(
                    'Next Stop',
                    _busInfo!['next_stop'] ?? 'N/A',
                  ),
                  _buildInfoRow(
                    'Last Update',
                    _formatTime(_busInfo!['last_location_update']),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  String _formatLatLng(dynamic lat, dynamic lng) {
    try {
      final double? latVal =
          lat is num ? lat.toDouble() : double.tryParse(lat?.toString() ?? '');
      final double? lngVal =
          lng is num ? lng.toDouble() : double.tryParse(lng?.toString() ?? '');
      if (latVal == null || lngVal == null) return 'N/A';
      return '📍 ${latVal.toStringAsFixed(4)}, ${lngVal.toStringAsFixed(4)}';
    } catch (_) {
      return 'N/A';
    }
  }

  String _formatTime(String? dateString) {
    if (dateString == null) return 'N/A';
    try {
      final dateTime = DateTime.parse(dateString);
      return '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'N/A';
    }
  }
}
