import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';

class NewTimeTableScreen extends StatefulWidget {
  const NewTimeTableScreen({super.key});

  @override
  State<NewTimeTableScreen> createState() => _NewTimeTableScreenState();
}

class _NewTimeTableScreenState extends State<NewTimeTableScreen> {
  List<String> _allLocations = [];
  String? _selectedOrigin;
  String? _selectedDestination;
  List<dynamic> _schedules = [];
  List<dynamic> _stops = [];
  bool _isLoading = false;
  String? _error;
  List<String> _filteredOrigins = [];
  List<String> _filteredDestinations = [];
  final TextEditingController _originController = TextEditingController();
  final TextEditingController _destinationController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadLocations();
    _originController.addListener(_onOriginChanged);
    _destinationController.addListener(_onDestinationChanged);
  }

  @override
  void dispose() {
    _originController.dispose();
    _destinationController.dispose();
    super.dispose();
  }

  void _onOriginChanged() {
    final query = _originController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredOrigins = [];
      } else {
        _filteredOrigins = _allLocations
            .where((location) => location.toLowerCase().startsWith(query))
            .toList();
      }
    });
  }

  void _onDestinationChanged() {
    final query = _destinationController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredDestinations = [];
      } else {
        _filteredDestinations = _allLocations
            .where((location) => location.toLowerCase().startsWith(query))
            .toList();
      }
    });
  }

  Future<void> _loadLocations() async {
    setState(() => _isLoading = true);
    try {
      final result = await ApiService.get('/routes', requiresAuth: true);
      List<dynamic> routes = [];
      if (result is List) {
        routes = result as List<dynamic>;
      } else {
        final data = result['data'];
        if (data is List) {
          routes = data as List<dynamic>;
        }
      }
    
      
      final locations = <String>{};
      
      for (final route in routes) {
        if (route is Map) {
          final origin = (route['origin'] ?? route['route_name'] ?? '').toString().trim();
          final dest = (route['destination'] ?? '').toString().trim();
          if (origin.isNotEmpty) locations.add(origin);
          if (dest.isNotEmpty) locations.add(dest);
        }
      }
      
      setState(() {
        _allLocations = locations.toList()..sort();
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _searchBuses() async {
    if (_selectedOrigin == null || _selectedDestination == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select both origin and destination')),
      );
      return;
    }

    if (_selectedOrigin == _selectedDestination) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Origin and destination must be different')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Get all routes and filter
      final routesResult = await ApiService.get('/routes', requiresAuth: true);
      List<dynamic> routes = [];
      if (routesResult is List) {
        routes = routesResult as List<dynamic>;
      } else {
        final data = routesResult['data'];
        if (data is List) {
          routes = data as List<dynamic>;
        }
      }
    

      // Find matching route
      dynamic matchingRoute;
      for (final route in routes) {
        if (route is Map) {
          if ((route['origin'] ?? '').toString().toLowerCase() == _selectedOrigin!.toLowerCase() &&
              (route['destination'] ?? '').toString().toLowerCase() == _selectedDestination!.toLowerCase()) {
            matchingRoute = route;
            break;
          }
        }
      }

      if (matchingRoute == null) {
        // No direct route - suggest alternatives
        _showAlternativeRoutes();
        setState(() => _isLoading = false);
        return;
      }

      final routeMap = matchingRoute as Map<dynamic, dynamic>;
      final routeId = routeMap['id'];

      // Get schedules for this route
      final schedulesResult = await ApiService.get(
        '/schedules?routeId=$routeId',
        requiresAuth: true,
      );

      List<dynamic> schedules = [];
      if (schedulesResult is List) {
        schedules = schedulesResult as List<dynamic>;
      } else {
        final data = schedulesResult['data'];
        if (data is List) {
          schedules = data as List<dynamic>;
        }
      }
    

      // Get stops
      final stopsResult = await ApiService.get(
        '/route-stops/$routeId',
        requiresAuth: true,
      );

      List<dynamic> stops = [];
      if (stopsResult is List) {
        stops = stopsResult as List<dynamic>;
      } else {
        final data = stopsResult['data'];
        if (data is List) {
          stops = data as List<dynamic>;
        }
      }
    

      setState(() {
        _schedules = schedules;
        _stops = stops;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'Error searching buses: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showAlternativeRoutes() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('No Direct Route Available'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('No direct bus available from $_selectedOrigin to $_selectedDestination'),
            const SizedBox(height: 16),
            const Text('Suggested alternatives:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('🚌 Option 1: Take a bus to an intermediate stop and change buses'),
            const SizedBox(height: 8),
            const Text('🚶 Option 2: Walk to a nearby bus stop with connecting routes'),
            const SizedBox(height: 8),
            const Text('🛕 Option 3: Use auto-rickshaw to reach a nearby station'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🕐 Bus Timetable', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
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
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Origin Selection
            _buildLocationSelector(
              label: 'Origin',
              icon: Icons.location_on_outlined,
              selectedValue: _selectedOrigin,
              onChanged: (value) => setState(() => _selectedOrigin = value),
            ),

            const SizedBox(height: 16),

            // Destination Selection
            _buildLocationSelector(
              label: 'Destination',
              icon: Icons.location_on,
              selectedValue: _selectedDestination,
              onChanged: (value) => setState(() => _selectedDestination = value),
            ),

            const SizedBox(height: 24),

            // Search Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: _isLoading ? null : _searchBuses,
                icon: const Icon(Icons.search),
                label: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Search Buses', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),

            const SizedBox(height: 24),

            // Error Message
            if (_error != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  border: Border.all(color: Colors.red[200]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red[700]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _error!,
                        style: TextStyle(color: Colors.red[700]),
                      ),
                    ),
                  ],
                ),
              ),

            // Schedules List
            if (_schedules.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                'Available Buses (${_schedules.length} found)',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ..._schedules.map((schedule) => _buildBusCard(schedule)),
            ] else if (!_isLoading && _selectedOrigin != null && _selectedDestination != null && _schedules.isEmpty && _error == null)
              ...[
                const SizedBox(height: 24),
                Center(
                  child: Column(
                    children: [
                      Icon(Icons.directions_bus_outlined, size: 64, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(
                        'No buses found',
                        style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ],
          ],
        ),
      ),
    );
  }

  Widget _buildLocationSelector({
    required String label,
    required IconData icon,
    required String? selectedValue,
    required Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Autocomplete<String>(
          optionsBuilder: (TextEditingValue textEditingValue) {
            if (textEditingValue.text.isEmpty) {
              return _allLocations;
            }
            return _allLocations.where((String option) {
              return option.toLowerCase().contains(textEditingValue.text.toLowerCase());
            });
          },
          onSelected: (String selection) => onChanged(selection),
          fieldViewBuilder: (context, textController, focusNode, onFieldSubmitted) {
            if (selectedValue != null && textController.text != selectedValue) {
              textController.text = selectedValue;
            }
            return TextField(
              controller: textController,
              focusNode: focusNode,
              decoration: InputDecoration(
                hintText: 'Type to search $label (min 1 letter)',
                prefixIcon: Icon(icon),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                filled: true,
                fillColor: Colors.grey[50],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildBusCard(Map<String, dynamic> schedule) {
    final busNumber = schedule['bus_number'] ?? 'N/A';
    final busType = schedule['bus_type'] ?? 'NORMAL';
    final driverName = schedule['driver_name'] ?? 'Unknown';
    final driverPhone = schedule['driver_phone'] ?? 'N/A';
    final numberPlate = schedule['number_plate'] ?? 'N/A';
    final departureTime = schedule['departure_time'] ?? 'N/A';
    final arrivalTime = schedule['arrival_time'] ?? 'N/A';
    final capacity = schedule['capacity'] ?? 50;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: ExpansionTile(
        title: Row(
          children: [
            Icon(Icons.directions_bus, color: busType == 'EXPRESS' ? Colors.red : Colors.blue),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  busNumber,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text(
                  '$departureTime → $arrivalTime',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: busType == 'EXPRESS' ? Colors.red[100] : Colors.blue[100],
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                busType,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: busType == 'EXPRESS' ? Colors.red[700] : Colors.blue[700],
                ),
              ),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Driver Info
                _infoRow('👨‍✈️ Driver', driverName),
                _infoRow('📱 Phone', driverPhone),
                _infoRow('🚗 Number Plate', numberPlate),
                _infoRow('👥 Capacity', '$capacity seats'),

                const Divider(height: 24),

                // Stops with Timings
                const Text(
                  'Stops & Timings:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 12),

                if (_stops.isNotEmpty)
                  ..._stops.map((stop) {
                    final stopName = stop['stop_name'] ?? 'Unknown';
                    final estimatedTime = stop['estimated_minutes_from_origin'] ?? 0;
                    final hours = estimatedTime ~/ 60;
                    final mins = estimatedTime % 60;
                    final timeStr = hours > 0 
                      ? '${hours}h ${mins}m' 
                      : '${mins}m';

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Icon(Icons.location_on_outlined, size: 18, color: Colors.grey[600]),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              stopName,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              timeStr,
                              style: TextStyle(fontSize: 11, color: Colors.grey[700]),
                            ),
                          ),
                        ],
                      ),
                    );
                  })
                else
                  Text(
                    'No stop information available',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),

                const SizedBox(height: 16),

                // Book Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryColor,
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Booking feature coming soon!')),
                      );
                    },
                    child: const Text('Book Now'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}
