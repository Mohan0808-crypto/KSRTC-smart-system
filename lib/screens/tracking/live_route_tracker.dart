import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import 'dart:async';

class LiveRouteTracker extends StatefulWidget {
  const LiveRouteTracker({super.key});

  @override
  State<LiveRouteTracker> createState() => _LiveRouteTrackerState();
}

class _LiveRouteTrackerState extends State<LiveRouteTracker> {
  // Search and tracking
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _allBuses = [];
  List<dynamic> _suggestions = [];
  bool _showSuggestions = false;

  // Selected bus info
  dynamic _selectedBus;
  Timer? _refreshTimer;
  final bool _isLoading = false;
  bool _isLoadingBuses = false;

  @override
  void initState() {
    super.initState();
    _loadAllActiveBuses();
    _searchController.addListener(_updateSuggestions);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadAllActiveBuses() async {
    setState(() => _isLoadingBuses = true);
    try {
      // Get all active buses (currently on trip)
      final result = await ApiService.get(
        '/api/buses/active',
        requiresAuth: true,
      );

      if (result['success'] == true) {
        final buses = result['data'] as List<dynamic>? ?? [];
        setState(() {
          _allBuses = buses;
          print('✅ Loaded ${buses.length} active buses');
        });
      } else {
        print('❌ Failed to load buses: ${result['message']}');
      }
    } catch (e) {
      print('❌ Error loading buses: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading buses: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingBuses = false);
      }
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

    // Filter buses that match the search query
    final filtered = _allBuses.where((bus) {
      final busNumber = (bus['bus_number'] ?? '').toLowerCase();
      final route = (bus['route_name'] ?? '').toLowerCase();
      return busNumber.contains(query) || route.contains(query);
    }).toList();

    setState(() {
      _suggestions = filtered;
      _showSuggestions = true;
    });
  }

  Future<void> _selectBus(dynamic bus) async {
    setState(() {
      _selectedBus = bus;
      _showSuggestions = false;
      _searchController.text = bus['bus_number'] ?? '';
    });

    // Start auto-refresh of bus location
    _startLiveTracking();
  }

  void _startLiveTracking() {
    // Cancel any existing timer
    _refreshTimer?.cancel();

    // Refresh every 5 seconds
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_selectedBus != null && mounted) {
        _refreshBusLocation();
      }
    });

    // Initial refresh
    _refreshBusLocation();
  }

  Future<void> _refreshBusLocation() async {
    if (_selectedBus == null) return;

    try {
      final busId = _selectedBus['bus_id'] ?? _selectedBus['id'];

      final result = await ApiService.get(
        '/api/buses/$busId/location',
        requiresAuth: true,
      );

      if (result['success'] == true && result['data'] != null) {
        setState(() {
          _selectedBus = {
            ..._selectedBus,
            'current_lat': result['data']['latitude'],
            'current_lng': result['data']['longitude'],
            'crowd_level': result['data']['crowd_level'],
            'status': result['data']['status'],
            'speed': result['data']['speed'],
            'next_stop': result['data']['next_stop'],
            'last_updated': DateTime.now(),
          };
        });
      }
    } catch (e) {
      print('Error refreshing location: $e');
    }
  }

  void _clearSearch() {
    _searchController.clear();
    _refreshTimer?.cancel();
    setState(() {
      _selectedBus = null;
      _suggestions = [];
      _showSuggestions = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('🗺️ Track Live Route'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search Field
            _buildSearchField(),
            const SizedBox(height: 16),

            // Suggestions Dropdown
            if (_showSuggestions && _suggestions.isNotEmpty)
              _buildSuggestionsDropdown(),

            const SizedBox(height: 24),

            // Selected Bus Info
            if (_selectedBus != null)
              _buildSelectedBusCard()
            else if (_allBuses.isEmpty && !_isLoadingBuses)
              _buildNoActiveBusesMessage()
            else if (_isLoadingBuses)
              const Center(child: CircularProgressIndicator()),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            const Icon(Icons.search, color: Colors.grey),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  hintText: 'Search bus number (e.g., KA-01-AB-1234)',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
                onChanged: (value) {
                  _updateSuggestions();
                },
              ),
            ),
            if (_searchController.text.isNotEmpty)
              GestureDetector(
                onTap: _clearSearch,
                child: const Icon(Icons.close, color: Colors.grey),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionsDropdown() {
    return Card(
      elevation: 3,
      child: Container(
        constraints: const BoxConstraints(maxHeight: 300),
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: _suggestions.length,
          itemBuilder: (context, index) {
            final bus = _suggestions[index];
            final busNumber = bus['bus_number'] ?? 'Unknown';
            final routeName = bus['route_name'] ?? 'No route';
            final crowdLevel = bus['crowd_level'] ?? 0;
            final driverName = bus['driver_name'] ?? 'Unknown Driver';

            return ListTile(
              leading: const Icon(Icons.directions_bus,
                  color: AppColors.primaryColor),
              title: Text(
                busNumber,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              subtitle: Text('$routeName • $driverName • $crowdLevel% crowd'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => _selectBus(bus),
              tileColor: Colors.blue.shade50,
            );
          },
        ),
      ),
    );
  }

  Widget _buildSelectedBusCard() {
    final busNumber = _selectedBus['bus_number'] ?? 'Unknown';
    final routeName = _selectedBus['route_name'] ?? 'No route';
    final driverName = _selectedBus['driver_name'] ?? 'Unknown Driver';
    final crowdLevel = _selectedBus['crowd_level'] ?? 0;
    final lat = _selectedBus['current_lat'] ?? 0.0;
    final lng = _selectedBus['current_lng'] ?? 0.0;
    final speed = _selectedBus['speed'] ?? 0;
    final status = _selectedBus['status'] ?? 'UNKNOWN';
    final nextStop = _selectedBus['next_stop'] ?? 'No info';

    // Color based on crowd level
    Color crowdColor = Colors.green;
    if (crowdLevel > 80) {
      crowdColor = Colors.red;
    } else if (crowdLevel > 50) {
      crowdColor = Colors.orange;
    }

    return Column(
      children: [
        // Bus Header Card
        Card(
          elevation: 3,
          color: Colors.blue.shade50,
          child: Padding(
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
                        const Text(
                          'Tracking',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        Text(
                          busNumber,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryColor,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.location_on,
                              color: Colors.white, size: 16),
                          SizedBox(width: 4),
                          Text(
                            'LIVE',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  routeName,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  'Driver: $driverName',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // GPS Location Card
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '📍 Current Location',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Latitude',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        Text(
                          lat.toStringAsFixed(4),
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Longitude',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        Text(
                          lng.toStringAsFixed(4),
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Speed',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        Text(
                          '$speed km/h',
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Status Card
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '📊 Trip Status',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Status',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: status == 'ON_TIME'
                                ? Colors.green
                                : Colors.orange,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            status,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Next Stop',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        Text(
                          nextStop,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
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
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '👥 Crowd Level',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: crowdColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$crowdLevel%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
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
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(crowdColor),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  crowdLevel > 80
                      ? '🔴 Very Crowded'
                      : crowdLevel > 50
                          ? '🟠 Moderately Crowded'
                          : '🟢 Normal',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Clear Button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _clearSearch,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey,
            ),
            icon: const Icon(Icons.clear),
            label: const Text('Clear Selection'),
          ),
        ),
      ],
    );
  }

  Widget _buildNoActiveBusesMessage() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(Icons.bus_alert, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            const Text(
              'No Active Buses',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'No buses are currently on trip',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}
