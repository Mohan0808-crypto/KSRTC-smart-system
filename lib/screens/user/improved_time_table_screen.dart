import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';

class ImprovedTimeTableScreen extends StatefulWidget {
  const ImprovedTimeTableScreen({super.key});

  @override
  State<ImprovedTimeTableScreen> createState() => _ImprovedTimeTableScreenState();
}

class _ImprovedTimeTableScreenState extends State<ImprovedTimeTableScreen> {
  List<String> _allLocations = [];
  String? _selectedOrigin;
  String? _selectedDestination;
  List<dynamic> _schedules = [];
  bool _isLoading = false;
  String? _error;
  List<String> _filteredOrigins = [];
  List<String> _filteredDestinations = [];
  late TextEditingController _originController;
  late TextEditingController _destinationController;
  bool _showOriginList = false;
  bool _showDestinationList = false;
  late FocusNode _originFocusNode;
  late FocusNode _destinationFocusNode;

  @override
  void initState() {
    super.initState();
    _originController = TextEditingController();
    _destinationController = TextEditingController();
    _originFocusNode = FocusNode();
    _destinationFocusNode = FocusNode();
    _loadLocations();
    _originController.addListener(_onOriginChanged);
    _destinationController.addListener(_onDestinationChanged);
    _originFocusNode.addListener(_onOriginFocusChanged);
    _destinationFocusNode.addListener(_onDestinationFocusChanged);
  }

  @override
  void dispose() {
    _originController.dispose();
    _destinationController.dispose();
    _originFocusNode.dispose();
    _destinationFocusNode.dispose();
    super.dispose();
  }

  void _onOriginFocusChanged() {
    if (_originFocusNode.hasFocus) {
      setState(() {
        _showOriginList = true;
        if (_originController.text.isEmpty) {
          _filteredOrigins = List.from(_allLocations);
        }
      });
    }
  }

  void _onDestinationFocusChanged() {
    if (_destinationFocusNode.hasFocus) {
      setState(() {
        _showDestinationList = true;
        if (_destinationController.text.isEmpty) {
          _filteredDestinations = List.from(_allLocations);
        }
      });
    }
  }

  void _onOriginChanged() {
    final query = _originController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredOrigins = _showOriginList ? List.from(_allLocations) : [];
        _selectedOrigin = null;
      } else {
        _filteredOrigins = _allLocations
            .where((location) => location.toLowerCase().contains(query))
            .toList();
        _showOriginList = true;
      }
    });
  }

  void _onDestinationChanged() {
    final query = _destinationController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredDestinations = _showDestinationList ? List.from(_allLocations) : [];
        _selectedDestination = null;
      } else {
        _filteredDestinations = _allLocations
            .where((location) => location.toLowerCase().contains(query))
            .toList();
        _showDestinationList = true;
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
    

      // Filter schedules to only show buses between 05:00 and 23:00
      List<dynamic> filteredSchedules = [];
      for (final schedule in schedules) {
        if (schedule is Map) {
          final departureTime = (schedule['departure_time'] ?? 'N/A').toString();
          if (departureTime != 'N/A' && departureTime.isNotEmpty) {
            try {
              final timeParts = departureTime.split(':');
              if (timeParts.isNotEmpty) {
                final hour = int.parse(timeParts[0]);
                // Only include buses departing between 05:00 and 22:59
                if (hour >= 5 && hour <= 22) {
                  filteredSchedules.add(schedule);
                }
              }
            } catch (e) {
              // If parsing fails, include the schedule anyway
              filteredSchedules.add(schedule);
            }
          }
        }
      }

      setState(() {
        _schedules = filteredSchedules;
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

  String _calculateArrivalTime(String departureTime, int minutesFromOrigin) {
    try {
      final parts = departureTime.split(':');
      int hours = int.parse(parts[0]);
      int minutes = int.parse(parts[1]);

      minutes += minutesFromOrigin;
      while (minutes >= 60) {
        hours += 1;
        minutes -= 60;
      }

      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'N/A';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🕐 Time Table', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: const CircleAvatar(
              backgroundColor: AppColors.secondaryColor,
              child: Text('SOS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search type tabs
            Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Colors.amber, width: 3),
                      ),
                    ),
                    child: TextButton(
                      onPressed: () {},
                      child: const Text(
                        'SEARCH BY STOP',
                        style: TextStyle(
                          color: Colors.amber,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () {},
                    child: const Text(
                      'SEARCH BY ROUTE',
                      style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // White card container
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.2),
                    spreadRadius: 2,
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Origin and Destination with connecting line
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Left side - Icons with connecting line
                      Column(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: const BoxDecoration(
                              color: Colors.teal,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.location_on, color: Colors.white, size: 20),
                          ),
                          Container(
                            width: 2,
                            height: 60,
                            color: Colors.grey[300],
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            child: const Center(
                              child: Text(':', style: TextStyle(color: Colors.grey, fontSize: 16)),
                            ),
                          ),
                          Container(
                            width: 32,
                            height: 32,
                            decoration: const BoxDecoration(
                              color: Colors.teal,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.location_on, color: Colors.white, size: 20),
                          ),
                        ],
                      ),

                      const SizedBox(width: 16),

                      // Right side - Text fields
                      Expanded(
                        child: Column(
                          children: [
                            // Origin field
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _showOriginList = true;
                                  if (_originController.text.isEmpty) {
                                    _filteredOrigins = List.from(_allLocations);
                                  }
                                });
                              },
                              child: TextField(
                                controller: _originController,
                                focusNode: _originFocusNode,
                                decoration: InputDecoration(
                                  hintText: 'Enter Origin',
                                  hintStyle: TextStyle(color: Colors.grey[400], fontSize: 16),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(color: Colors.grey[300]!),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(color: Colors.grey[300]!),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(color: Colors.teal, width: 2),
                                  ),
                                  filled: true,
                                  fillColor: Colors.grey[50],
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                ),
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Destination field
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _showDestinationList = true;
                                  if (_destinationController.text.isEmpty) {
                                    _filteredDestinations = List.from(_allLocations);
                                  }
                                });
                              },
                              child: TextField(
                                controller: _destinationController,
                                focusNode: _destinationFocusNode,
                                decoration: InputDecoration(
                                  hintText: 'Enter Destination',
                                  hintStyle: TextStyle(color: Colors.grey[400], fontSize: 16),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(color: Colors.grey[300]!),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(color: Colors.grey[300]!),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(color: Colors.teal, width: 2),
                                  ),
                                  filled: true,
                                  fillColor: Colors.grey[50],
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 12),

                      // Swap button
                      Container(
                        width: 40,
                        height: 120,
                        alignment: Alignment.center,
                        child: IconButton(
                          onPressed: () {
                            // Swap origin and destination
                            final temp = _originController.text;
                            _originController.text = _destinationController.text;
                            _destinationController.text = temp;
                            
                            final tempSelected = _selectedOrigin;
                            _selectedOrigin = _selectedDestination;
                            _selectedDestination = tempSelected;
                            
                            setState(() {});
                          },
                          icon: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: Colors.teal,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.swap_vert, color: Colors.white, size: 24),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Filter and Search buttons
                  Row(
                    children: [
                      Expanded(
                        flex: 1,
                        child: OutlinedButton.icon(
                          onPressed: () {},
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(color: Colors.grey[400]!),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          icon: Icon(Icons.filter_list, color: Colors.grey[600], size: 20),
                          label: Text(
                            'Filter',
                            style: TextStyle(color: Colors.grey[600], fontSize: 16),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 1,
                        child: ElevatedButton.icon(
                          onPressed: _isLoading ? null : _searchBuses,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFE91E63),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 0,
                          ),
                          icon: _isLoading 
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.search, color: Colors.white, size: 20),
                          label: Text(
                            _isLoading ? 'Searching...' : 'Search',
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Location dropdowns
            if (_filteredOrigins.isNotEmpty && _showOriginList)
              Container(
                margin: const EdgeInsets.only(top: 12),
                constraints: const BoxConstraints(maxHeight: 300),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    )
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.teal[50],
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(12),
                          topRight: Radius.circular(12),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Select Origin Location (${_filteredOrigins.length})',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () {
                              setState(() {
                                _showOriginList = false;
                                _filteredOrigins = [];
                              });
                              _originFocusNode.unfocus();
                            },
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        itemCount: _filteredOrigins.length,
                        separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey[200]),
                        itemBuilder: (context, index) {
                          return ListTile(
                            leading: const Icon(Icons.location_on, color: Colors.teal, size: 22),
                            title: Text(
                              _filteredOrigins[index],
                              style: const TextStyle(fontSize: 15),
                            ),
                            onTap: () {
                              _originController.text = _filteredOrigins[index];
                              _selectedOrigin = _filteredOrigins[index];
                              setState(() {
                                _showOriginList = false;
                                _filteredOrigins = [];
                              });
                              _originFocusNode.unfocus();
                            },
                            hoverColor: Colors.teal[50],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

            if (_filteredDestinations.isNotEmpty && _showDestinationList)
              Container(
                margin: const EdgeInsets.only(top: 12),
                constraints: const BoxConstraints(maxHeight: 300),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    )
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.teal[50],
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(12),
                          topRight: Radius.circular(12),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Select Destination Location (${_filteredDestinations.length})',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () {
                              setState(() {
                                _showDestinationList = false;
                                _filteredDestinations = [];
                              });
                              _destinationFocusNode.unfocus();
                            },
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        itemCount: _filteredDestinations.length,
                        separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey[200]),
                        itemBuilder: (context, index) {
                          return ListTile(
                            leading: const Icon(Icons.location_on, color: Colors.teal, size: 22),
                            title: Text(
                              _filteredDestinations[index],
                              style: const TextStyle(fontSize: 15),
                            ),
                            onTap: () {
                              _destinationController.text = _filteredDestinations[index];
                              _selectedDestination = _filteredDestinations[index];
                              setState(() {
                                _showDestinationList = false;
                                _filteredDestinations = [];
                              });
                              _destinationFocusNode.unfocus();
                            },
                            hoverColor: Colors.teal[50],
                          );
                        },
                      ),
                    ),
                  ],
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
                child: Text(
                  _error!,
                  style: TextStyle(color: Colors.red[900]),
                ),
              ),

            const SizedBox(height: 16),

            // Buses List
            if (_schedules.isNotEmpty) ...[
              const Text(
                'Available Buses',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _schedules.length,
                itemBuilder: (context, index) => _buildBusCard(_schedules[index]),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBusCard(Map<String, dynamic> schedule) {
    final busNumber = schedule['bus_number'] ?? 'N/A';
    final busType = schedule['bus_type'] ?? 'NORMAL';
    final driverName = schedule['driver_name'] ?? 'Unknown';
    final driverPhone = schedule['driver_phone'] ?? 'N/A';
    final departureTime = schedule['departure_time'] ?? 'N/A';
    final arrivalTime = schedule['arrival_time'] ?? 'N/A';
    final stops = schedule['stops'] as List<dynamic>? ?? [];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: ExpansionTile(
        title: Row(
          children: [
            Icon(
              Icons.directions_bus,
              color: busType == 'EXPRESS' ? Colors.red : Colors.blue,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$busNumber - $busType',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  Text(
                    '$departureTime → $arrivalTime',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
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
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Driver Information',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.person, size: 16, color: Colors.blue),
                          const SizedBox(width: 8),
                          Text('Name: $driverName'),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.phone, size: 16, color: Colors.blue),
                          const SizedBox(width: 8),
                          Text('Phone: $driverPhone'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Stops Timeline
                if (stops.isNotEmpty) ...[
                  const Text(
                    'Stop-by-Stop Timing',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  ...stops.map((stop) {
                    if (stop is Map) {
                      final stopName = stop['stopName'] ?? 'Unknown';
                      final minutesFromOrigin = stop['estimatedMinutesFromOrigin'] ?? 0;
                      final arrivalTime = _calculateArrivalTime(departureTime, minutesFromOrigin as int);
                      
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            const Icon(Icons.circle, size: 8, color: Colors.orange),
                            const SizedBox(width: 12),
                            Expanded(child: Text(stopName.toString())),
                            Text(
                              arrivalTime,
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange),
                            ),
                          ],
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  }),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
