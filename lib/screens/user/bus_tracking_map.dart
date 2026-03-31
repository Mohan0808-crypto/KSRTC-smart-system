import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';

class BusTrackingMapScreen extends StatefulWidget {
  const BusTrackingMapScreen({super.key});

  @override
  State<BusTrackingMapScreen> createState() => _BusTrackingMapScreenState();
}

class _BusTrackingMapScreenState extends State<BusTrackingMapScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = false;
  bool _showAllActiveBuses = false;
  List<Map<String, dynamic>> _searchResults = [];
  Map<String, dynamic>? _selectedBus;
  List<Map<String, dynamic>> _busLocations = [];

  @override
  void initState() {
    super.initState();
    _loadAllActiveBuses(); // Load active buses on startup
  }

  Future<void> _loadAllActiveBuses() async {
    setState(() => _isLoading = true);
    try {
      final result = await ApiService.get(
        '/buses/active-with-location',
        requiresAuth: true,
      );

      if (result['success'] == true) {
        final buses = (result['data'] as List?)
                ?.map<Map<String, dynamic>>((b) => {
                      'bus_id': b['bus_id'] ?? 0,
                      'bus_number': b['bus_number']?.toString() ?? 'N/A',
                      'number_plate': b['number_plate']?.toString() ?? 'N/A',
                      'route':
                          '${b['origin'] ?? 'Unknown'} → ${b['destination'] ?? 'Unknown'}',
                      'route_name': b['route_name']?.toString() ?? 'N/A',
                      'driver': b['driver_name']?.toString() ?? 'Not assigned',
                      'driver_id': b['driver_id'],
                      'status': b['status']?.toString() ?? 'ON_TIME',
                      'is_on_trip':
                          b['is_on_trip'] == 1 || b['is_on_trip'] == true,
                      'lat': b['current_lat'] ?? 0.0,
                      'lng': b['current_lng'] ?? 0.0,
                      'depot': b['depot_name']?.toString() ?? 'Unknown',
                      'last_update':
                          b['last_location_update']?.toString() ?? 'N/A',
                    })
                .toList() ??
            [];

        setState(() {
          _busLocations = buses;
          if (_showAllActiveBuses) {
            _searchResults = buses;
          }
        });

        print('✅ Loaded ${buses.length} active buses with live locations');
      }
    } catch (e) {
      print('Error loading active buses: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _searchBuses(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _selectedBus = null;
      });
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Search for ACTIVE buses only (with drivers currently on trips)
      final result = await ApiService.get(
        '/buses/active-with-location?query=$query',
        requiresAuth: true,
      );

      if (result['success'] == true) {
        final buses = (result['data'] as List?)
                ?.map<Map<String, dynamic>>((b) => {
                      'bus_id': b['bus_id'] ?? 0,
                      'bus_number': b['bus_number']?.toString() ?? 'N/A',
                      'number_plate': b['number_plate']?.toString() ?? 'N/A',
                      'route':
                          '${b['origin'] ?? 'Unknown'} → ${b['destination'] ?? 'Unknown'}',
                      'route_name': b['route_name']?.toString() ?? 'N/A',
                      'driver': b['driver_name']?.toString() ?? 'Not assigned',
                      'driver_id': b['driver_id'],
                      'status': b['status']?.toString() ?? 'scheduled',
                      'is_on_trip':
                          b['is_on_trip'] == 1 || b['is_on_trip'] == true,
                      'lat': b['current_lat'] ?? 0.0,
                      'lng': b['current_lng'] ?? 0.0,
                      'depot': b['depot_name']?.toString() ?? 'Unknown',
                      'last_update':
                          b['last_location_update']?.toString() ?? 'N/A',
                    })
                .toList() ??
            [];

        // Filter: Only show buses that are on trip with valid locations
        final activeBuses = buses
            .where((bus) =>
                bus['is_on_trip'] == true &&
                bus['driver_id'] != null &&
                bus['lat'] != 0.0 &&
                bus['lng'] != 0.0)
            .toList();

        setState(() => _searchResults = activeBuses);

        if (activeBuses.isEmpty && buses.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'No active buses found. Only buses with drivers on duty are shown.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      print('Error searching buses: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error searching buses: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _trackBus(Map<String, dynamic> bus) async {
    setState(() {
      _selectedBus = bus;
    });

    // In a real app, you would navigate to a map showing the bus location
    // For now, show a detailed view
    _showBusDetailsModal(bus);
  }

  void _showBusDetailsModal(Map<String, dynamic> bus) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bus['bus_number'] ?? 'Bus',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        bus['route'] ?? 'Route',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Location Card
              GestureDetector(
                onTap: () => _navigateToBusLocation(bus),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: AppColors.primaryColor.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.location_on,
                              color: AppColors.primaryColor),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Current Location (Tap to navigate)',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryColor,
                              ),
                            ),
                          ),
                          Icon(Icons.arrow_forward,
                              color: AppColors.primaryColor, size: 20),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        bus['location'] ?? 'Location not available',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (bus['lat'] != null && bus['lng'] != null)
                        Text(
                          '📍 ${bus['lat']}, ${bus['lng']}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              // Bus Details Grid
              GridView.count(
                shrinkWrap: true,
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                controller: scrollController,
                children: [
                  _buildDetailCard(
                    'Driver',
                    bus['driver'] ?? 'Not assigned',
                    Icons.person,
                    Colors.blue,
                  ),
                  _buildDetailCard(
                    'Departure',
                    bus['departure'] ?? 'N/A',
                    Icons.access_time,
                    Colors.orange,
                  ),
                  _buildDetailCard(
                    'Status',
                    (bus['status'] as String?)
                            ?.replaceAll('_', ' ')
                            .toUpperCase() ??
                        'SCHEDULED',
                    Icons.info,
                    Colors.green,
                  ),
                  _buildDetailCard(
                    'Route',
                    bus['route'] ?? 'N/A',
                    Icons.route,
                    Colors.purple,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Live Map Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () => _navigateToBusLocation(bus),
                  icon: const Icon(Icons.map),
                  label: const Text('Navigate to Bus Location'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _navigateToBusLocation(Map<String, dynamic> bus) async {
    try {
      final lat = bus['lat'];
      final lng = bus['lng'];
      final busNumber = bus['bus_number'] ?? 'Bus';

      if (lat != null && lng != null) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Navigate to Bus'),
              content: Text(
                  '$busNumber is at: ${bus['location'] ?? 'Unknown'}\n\nLat: $lat\nLng: $lng'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Navigating to $busNumber...')),
                    );
                    Navigator.pop(context);
                  },
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      }
    } catch (e) {
      print('Error: $e');
    }
  }

  Widget _buildDetailCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_showAllActiveBuses
            ? 'Live Bus Map (${_busLocations.length})'
            : 'Track Bus'),
        elevation: 0,
        backgroundColor: AppColors.primaryColor,
        actions: [
          // Show All Active Buses button
          IconButton(
            icon: Icon(
              _showAllActiveBuses ? Icons.map : Icons.map_outlined,
              color: _showAllActiveBuses ? Colors.yellow : Colors.white,
            ),
            tooltip: _showAllActiveBuses ? 'Hide Map' : 'Show Live Map',
            onPressed: () {
              setState(() {
                _showAllActiveBuses = !_showAllActiveBuses;
                if (_showAllActiveBuses) {
                  _searchResults = _busLocations;
                } else {
                  _searchResults = [];
                  _searchController.clear();
                }
              });
            },
          ),
          // Refresh button
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _loadAllActiveBuses,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.all(12),
            color: AppColors.primaryColor.withOpacity(0.05),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by route, location, or bus number...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchResults = []);
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              onChanged: _searchBuses,
            ),
          ),

          // Results
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _searchResults.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.directions_bus,
                              size: 64,
                              color: Colors.grey[300],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchController.text.isEmpty
                                  ? 'Search for buses to track'
                                  : 'No buses found',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _searchResults.length,
                        itemBuilder: (context, index) {
                          final bus = _searchResults[index];
                          final isSelected =
                              _selectedBus?['bus_number'] == bus['bus_number'];

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            elevation: isSelected ? 4 : 1,
                            color: isSelected
                                ? AppColors.primaryColor.withOpacity(0.05)
                                : null,
                            child: ListTile(
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.primaryColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Stack(
                                  children: [
                                    const Icon(
                                      Icons.directions_bus,
                                      color: AppColors.primaryColor,
                                      size: 28,
                                    ),
                                    if (bus['is_on_trip'] == true)
                                      Positioned(
                                        right: 0,
                                        top: 0,
                                        child: Container(
                                          width: 8,
                                          height: 8,
                                          decoration: const BoxDecoration(
                                            color: Colors.green,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              title: Row(
                                children: [
                                  Text(
                                    bus['bus_number'] ?? 'Bus',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                          color: Colors.green, width: 1),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(Icons.wifi_tethering,
                                            size: 10, color: Colors.green),
                                        SizedBox(width: 2),
                                        Text(
                                          'LIVE',
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                    bus['route'] ?? 'Route',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      const Icon(Icons.person,
                                          size: 12, color: Colors.blue),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          'Driver: ${bus['driver'] ?? 'Not assigned'}',
                                          style: const TextStyle(fontSize: 11),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      const Icon(Icons.location_on,
                                          size: 12, color: Colors.red),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          bus['depot'] ?? 'Unknown',
                                          style: const TextStyle(fontSize: 11),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: _getStatusColor(bus['status']),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      (bus['status'] as String?)
                                              ?.replaceAll('_', ' ')
                                              .toUpperCase() ??
                                          'ON TIME',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  if (bus['number_plate'] != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      bus['number_plate'],
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              onTap: () => _trackBus(bus),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'boarding':
        return Colors.orange[100]!;
      case 'departed':
        return Colors.green[100]!;
      case 'completed':
        return Colors.blue[100]!;
      default:
        return Colors.grey[200]!;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
