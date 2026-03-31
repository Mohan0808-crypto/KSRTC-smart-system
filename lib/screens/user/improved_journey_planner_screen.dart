import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import 'bus_tracking_screen.dart';

class ImprovedJourneyPlannerScreen extends StatefulWidget {
  const ImprovedJourneyPlannerScreen({super.key});

  @override
  State<ImprovedJourneyPlannerScreen> createState() =>
      _ImprovedJourneyPlannerScreenState();
}

class _ImprovedJourneyPlannerScreenState
    extends State<ImprovedJourneyPlannerScreen> {
  List<String> _allLocations = [];
  String? _selectedOrigin;
  String? _selectedDestination;
  List<dynamic> _searchResults = [];
  List<dynamic> _transferResults = [];
  bool _isLoading = false;
  String? _error;
  List<String> _filteredOrigins = [];
  List<String> _filteredDestinations = [];
  late TextEditingController _originController;
  late TextEditingController _destinationController;

  // Filters
  String _busTypeFilter = 'ALL'; // ALL, EXPRESS, ORDINARY
  DateTime _selectedDate = DateTime.now();
  final String _selectedDay = DateFormat('EEEE').format(DateTime.now());
  TimeOfDay? _selectedTime;

  @override
  void initState() {
    super.initState();
    _originController = TextEditingController();
    _destinationController = TextEditingController();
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
        _selectedOrigin = null;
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
        _selectedDestination = null;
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
      if (result['data'] is List) {
        routes = result['data'] as List<dynamic>;
      }

      final locations = <String>{};

      for (final route in routes) {
        if (route is Map) {
          final origin =
              (route['origin'] ?? route['route_name'] ?? '').toString().trim();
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
      setState(() => _error = 'Error loading locations: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _searchJourneys() async {
    if (_selectedOrigin == null || _selectedDestination == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select both origin and destination')),
      );
      return;
    }

    if (_selectedOrigin == _selectedDestination) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Origin and destination must be different')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _searchResults = [];
      _transferResults = [];
    });

    try {
      final assignedDate = DateFormat('yyyy-MM-dd').format(_selectedDate);

      // Search for direct and connecting routes
      final directResult = await ApiService.searchRoutes(
        origin: _selectedOrigin!,
        destination: _selectedDestination!,
      );

      final data =
          (directResult['data'] is Map) ? directResult['data'] as Map : {};
      final directRoutes = data['directRoutes'] is List
          ? List<dynamic>.from(data['directRoutes'] as List)
          : <dynamic>[];

      // Get schedules for each direct route
      List<dynamic> results = [];
      for (final route in directRoutes) {
        final routeDbId = route['routeDbId'] ?? route['id'];
        if (routeDbId == null) continue;

        final schedulesResult = await ApiService.getSchedules(
          routeId: routeDbId.toString(),
          assignedDate: assignedDate,
        );

        List<dynamic> schedules = [];
        if (schedulesResult['data'] is List) {
          schedules = schedulesResult['data'];
        }

        for (final schedule in schedules) {
          // Apply filters
          if (_busTypeFilter != 'ALL') {
            final busType =
                (schedule['bus_type'] ?? '').toString().toUpperCase();
            if (_busTypeFilter == 'EXPRESS' && !busType.contains('EXPRESS'))
              continue;
            if (_busTypeFilter == 'ORDINARY' && busType.contains('EXPRESS'))
              continue;
          }

          // Time filter
          if (_selectedTime != null) {
            final depTime = schedule['departure_time'] ?? '';
            final parts = depTime.split(':');
            if (parts.length >= 2) {
              final scheduleHour = int.tryParse(parts[0]) ?? 0;
              final scheduleMinute = int.tryParse(parts[1]) ?? 0;
              final scheduleTotalMinutes = scheduleHour * 60 + scheduleMinute;
              final selectedTotalMinutes =
                  _selectedTime!.hour * 60 + _selectedTime!.minute;

              // Show buses within 2 hours of selected time
              if ((scheduleTotalMinutes - selectedTotalMinutes).abs() > 120)
                continue;
            }
          }

          results.add(<String, dynamic>{
            'id': schedule['id'],
            'route_id': schedule['route_id'],
            'bus_id': schedule['bus_id'],
            'driver_id': schedule['driver_id'],
            'departure_time': schedule['departure_time'],
            'arrival_time': schedule['arrival_time'],
            'bus_number': schedule['bus_number'],
            'bus_type': schedule['bus_type'],
            'driver_name': schedule['driver_name'],
            'driver_phone': schedule['driver_phone'],
            'stops': schedule['stops'] ?? [],
            'journeyType': 'DIRECT',
            'routeName': route['route_name'] ?? 'Route ${route['route_id']}',
            'distance': route['distance'],
            'origin': route['origin'],
            'destination': route['destination'],
          });
        }
      }

      // Fallback: if still empty, search schedules by location keyword (origin) and filter to destination
      if (results.isEmpty) {
        final fallbackResp = await ApiService.getSchedules(
          location: _selectedOrigin,
          assignedDate: assignedDate,
        );
        if (fallbackResp['data'] is List) {
          final fallbackSchedules = (fallbackResp['data'] as List)
              .map((s) {
                if (s is Map) return Map<String, dynamic>.from(s);
                return <String, dynamic>{};
              })
              .where((s) => s.isNotEmpty)
              .toList();
          for (final schedule in fallbackSchedules) {
            final routeDest =
                (schedule['destination'] ?? '').toString().toLowerCase();
            if (!routeDest.contains(_selectedDestination!.toLowerCase()))
              continue;

            if (_busTypeFilter != 'ALL') {
              final busType =
                  (schedule['bus_type'] ?? '').toString().toUpperCase();
              if (_busTypeFilter == 'EXPRESS' && !busType.contains('EXPRESS'))
                continue;
              if (_busTypeFilter == 'ORDINARY' && busType.contains('EXPRESS'))
                continue;
            }

            if (_selectedTime != null) {
              final depTime = schedule['departure_time'] ?? '';
              final parts = depTime.split(':');
              if (parts.length >= 2) {
                final scheduleHour = int.tryParse(parts[0]) ?? 0;
                final scheduleMinute = int.tryParse(parts[1]) ?? 0;
                final scheduleTotalMinutes = scheduleHour * 60 + scheduleMinute;
                final selectedTotalMinutes =
                    _selectedTime!.hour * 60 + _selectedTime!.minute;
                if ((scheduleTotalMinutes - selectedTotalMinutes).abs() > 120)
                  continue;
              }
            }

            results.add(<String, dynamic>{
              'id': schedule['id'],
              'route_id': schedule['route_id'],
              'bus_id': schedule['bus_id'],
              'driver_id': schedule['driver_id'],
              'departure_time': schedule['departure_time'],
              'arrival_time': schedule['arrival_time'],
              'bus_number': schedule['bus_number'],
              'bus_type': schedule['bus_type'],
              'driver_name': schedule['driver_name'],
              'driver_phone': schedule['driver_phone'],
              'stops': schedule['stops'] ?? [],
              'journeyType': 'DIRECT',
              'routeName':
                  schedule['route_name'] ?? schedule['route_number'] ?? 'Route',
              'distance': schedule['distance'],
              'origin': schedule['origin'],
              'destination': schedule['destination'],
            });
          }
        }
      }

      // Search for transfer routes if no direct routes found
      List<dynamic> transfers = [];
      if (results.isEmpty) {
        transfers = await _searchTransferRoutes(assignedDate);
      }

      setState(() {
        _searchResults = results;
        _transferResults = transfers;
        _error = (results.isEmpty && transfers.isEmpty)
            ? 'No journeys found. Try different locations or filters.'
            : null;
      });
    } catch (e) {
      setState(() => _error = 'Error searching: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<List<dynamic>> _searchTransferRoutes(String assignedDate) async {
    try {
      // Get all routes
      final routesResult = await ApiService.get('/routes', requiresAuth: true);
      List<dynamic> allRoutes = [];
      if (routesResult['data'] is List) {
        allRoutes = routesResult['data'];
      }

      List<dynamic> transferOptions = [];

      // Find routes from origin
      final fromOriginRoutes = allRoutes.where((route) {
        final origin = (route['origin'] ?? '').toString().toLowerCase();
        return origin.contains(_selectedOrigin!.toLowerCase()) ||
            _selectedOrigin!.toLowerCase().contains(origin);
      }).toList();

      // Find routes to destination
      final toDestRoutes = allRoutes.where((route) {
        final dest = (route['destination'] ?? '').toString().toLowerCase();
        return dest.contains(_selectedDestination!.toLowerCase()) ||
            _selectedDestination!.toLowerCase().contains(dest);
      }).toList();

      // Find common transfer points
      for (final firstRoute in fromOriginRoutes) {
        final firstDest = (firstRoute['destination'] ?? '').toString();

        for (final secondRoute in toDestRoutes) {
          final secondOrigin = (secondRoute['origin'] ?? '').toString();

          // Check if they connect at a common point
          if (firstDest.toLowerCase().contains(secondOrigin.toLowerCase()) ||
              secondOrigin.toLowerCase().contains(firstDest.toLowerCase())) {
            // Get schedules for both routes
            final firstSchedules = await ApiService.getSchedules(
              routeId: firstRoute['id']?.toString(),
              assignedDate: assignedDate,
            );
            final secondSchedules = await ApiService.getSchedules(
              routeId: secondRoute['id']?.toString(),
              assignedDate: assignedDate,
            );

            List<dynamic> firstScheds = [];
            List<dynamic> secondScheds = [];

            if (firstSchedules['data'] is List) {
              firstScheds = firstSchedules['data'];
            }

            if (secondSchedules['data'] is List) {
              secondScheds = secondSchedules['data'];
            }

            if (firstScheds.isNotEmpty && secondScheds.isNotEmpty) {
              transferOptions.add({
                'journeyType': 'TRANSFER',
                'transferPoint': firstDest,
                'firstLeg': {
                  'route': firstRoute,
                  'schedule': firstScheds.first,
                  'origin': firstRoute['origin'],
                  'destination': firstDest,
                },
                'secondLeg': {
                  'route': secondRoute,
                  'schedule': secondScheds.first,
                  'origin': secondOrigin,
                  'destination': secondRoute['destination'],
                },
                'totalDistance': (firstRoute['distance'] ?? 0) +
                    (secondRoute['distance'] ?? 0),
              });
            }
          }
        }
      }

      return transferOptions.take(5).toList(); // Limit to 5 transfer options
    } catch (e) {
      print('Error finding transfer routes: $e');
      return [];
    }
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
        title: const Text('🗺️ Journey Planner',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('From (Origin)',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                TextField(
                  controller: _originController,
                  decoration: InputDecoration(
                    hintText: 'Type origin (min 1 letter)',
                    prefixIcon: const Icon(Icons.location_on_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                ),
                if (_filteredOrigins.isNotEmpty)
                  Container(
                    constraints: const BoxConstraints(maxHeight: 200),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _filteredOrigins.length,
                      itemBuilder: (context, index) {
                        return ListTile(
                          title: Text(_filteredOrigins[index]),
                          onTap: () {
                            _originController.text = _filteredOrigins[index];
                            _selectedOrigin = _filteredOrigins[index];
                            setState(() => _filteredOrigins = []);
                            FocusScope.of(context).unfocus();
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 16),

            // Destination Selection
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('To (Destination)',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                TextField(
                  controller: _destinationController,
                  decoration: InputDecoration(
                    hintText: 'Type destination (min 1 letter)',
                    prefixIcon: const Icon(Icons.location_on),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                ),
                if (_filteredDestinations.isNotEmpty)
                  Container(
                    constraints: const BoxConstraints(maxHeight: 200),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _filteredDestinations.length,
                      itemBuilder: (context, index) {
                        return ListTile(
                          title: Text(_filteredDestinations[index]),
                          onTap: () {
                            _destinationController.text =
                                _filteredDestinations[index];
                            _selectedDestination = _filteredDestinations[index];
                            setState(() => _filteredDestinations = []);
                            FocusScope.of(context).unfocus();
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 16),

            // Filters Section
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Filters',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 12),

                    // Bus Type Filter
                    Wrap(
                      spacing: 8,
                      children: [
                        const Icon(Icons.directions_bus,
                            size: 20, color: AppColors.primaryColor),
                        const Text('Type:',
                            style: TextStyle(fontWeight: FontWeight.w500)),
                        ChoiceChip(
                          label: const Text('All'),
                          selected: _busTypeFilter == 'ALL',
                          onSelected: (selected) =>
                              setState(() => _busTypeFilter = 'ALL'),
                        ),
                        ChoiceChip(
                          label: const Text('Express'),
                          selected: _busTypeFilter == 'EXPRESS',
                          onSelected: (selected) =>
                              setState(() => _busTypeFilter = 'EXPRESS'),
                        ),
                        ChoiceChip(
                          label: const Text('Ordinary'),
                          selected: _busTypeFilter == 'ORDINARY',
                          onSelected: (selected) =>
                              setState(() => _busTypeFilter = 'ORDINARY'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Date Selection
                    Row(
                      children: [
                        const Icon(Icons.calendar_today,
                            size: 20, color: AppColors.primaryColor),
                        const SizedBox(width: 8),
                        const Text('Date:',
                            style: TextStyle(fontWeight: FontWeight.w500)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextButton.icon(
                            onPressed: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate: _selectedDate,
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now()
                                    .add(const Duration(days: 60)),
                              );
                              if (date != null) {
                                setState(() => _selectedDate = date);
                              }
                            },
                            icon: const Icon(Icons.edit_calendar),
                            label: Text(DateFormat('dd MMM yyyy')
                                .format(_selectedDate)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Time Selection
                    Row(
                      children: [
                        const Icon(Icons.access_time,
                            size: 20, color: AppColors.primaryColor),
                        const SizedBox(width: 8),
                        const Text('Time:',
                            style: TextStyle(fontWeight: FontWeight.w500)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextButton.icon(
                            onPressed: () async {
                              final time = await showTimePicker(
                                context: context,
                                initialTime: _selectedTime ?? TimeOfDay.now(),
                              );
                              if (time != null) {
                                setState(() => _selectedTime = time);
                              }
                            },
                            icon: const Icon(Icons.schedule),
                            label: Text(_selectedTime != null
                                ? _selectedTime!.format(context)
                                : 'Any time'),
                          ),
                        ),
                        if (_selectedTime != null)
                          IconButton(
                            icon: const Icon(Icons.clear, size: 20),
                            onPressed: () =>
                                setState(() => _selectedTime = null),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Search Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: _isLoading ? null : _searchJourneys,
                icon: const Icon(Icons.search),
                label: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Search Journeys',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),

            const SizedBox(height: 24),

            // Error Message
            if (_error != null && _searchResults.isEmpty)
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

            // Results List
            if (_searchResults.isNotEmpty) ...[
              const Text(
                'Direct Routes',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.green),
              ),
              const SizedBox(height: 12),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _searchResults.length,
                itemBuilder: (context, index) =>
                    _buildJourneyCard(_searchResults[index]),
              ),
            ],

            // Transfer Results
            if (_transferResults.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange, width: 2),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'No direct routes found. Change buses at these locations:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _transferResults.length,
                itemBuilder: (context, index) =>
                    _buildTransferCard(_transferResults[index]),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildJourneyCard(Map<String, dynamic> journey) {
    final busNumber = journey['bus_number'] ?? 'N/A';
    final busType = journey['bus_type'] ?? 'NORMAL';
    final driverName = journey['driver_name'] ?? 'Unknown';
    final driverPhone = journey['driver_phone'] ?? 'N/A';
    final departureTime = journey['departure_time'] ?? 'N/A';
    final arrivalTime = journey['arrival_time'] ?? 'N/A';
    final stops = journey['stops'] as List<dynamic>? ?? [];
    final journeyType = journey['journeyType'] ?? 'DIRECT';
    final routeId =
        journey['route_id'] ?? journey['routeId'] ?? journey['routeDbId'];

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
                    '$busNumber - $busType ($journeyType)',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14),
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
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.person, size: 18),
                          const SizedBox(width: 8),
                          Text(driverName,
                              style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                      if (driverPhone != 'N/A') ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.phone, size: 18),
                            const SizedBox(width: 8),
                            Text(driverPhone,
                                style: const TextStyle(fontSize: 13)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Stops Timeline
                const Text(
                  'Stop Timings',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (stops.isEmpty)
                  const Text('No stops information available',
                      style: TextStyle(fontSize: 12, color: Colors.grey))
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: stops.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (context, index) {
                      final stop = stops[index];
                      final stopName = stop['stopName'] ?? 'Unknown';
                      final minutes = stop['estimatedMinutesFromOrigin'] ?? 0;
                      final arrivalDateTime =
                          _calculateArrivalTime(departureTime, minutes);

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Column(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color:
                                        index == 0 ? Colors.green : Colors.blue,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                if (index < stops.length - 1)
                                  Container(
                                    width: 2,
                                    height: 30,
                                    color: Colors.grey[300],
                                  ),
                              ],
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    stopName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    'Arrival: $arrivalDateTime',
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 16),
                if (routeId != null)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                      ),
                      onPressed: () {
                        final int? parsedRouteId =
                            int.tryParse(routeId.toString());
                        if (parsedRouteId != null) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BusTrackingScreen(
                                routeId: parsedRouteId,
                                origin: journey['origin'] ?? 'Origin',
                                destination:
                                    journey['destination'] ?? 'Destination',
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.location_searching),
                      label: const Text('Track live buses on this route'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransferCard(Map<String, dynamic> transfer) {
    final transferPoint = transfer['transferPoint'] ?? 'Unknown';
    final firstLeg = transfer['firstLeg'] as Map<String, dynamic>;
    final secondLeg = transfer['secondLeg'] as Map<String, dynamic>;
    final totalDistance = transfer['totalDistance'] ?? 0;

    final firstRoute = firstLeg['route'] as Map<String, dynamic>;
    final firstSchedule = firstLeg['schedule'] as Map<String, dynamic>;
    final secondRoute = secondLeg['route'] as Map<String, dynamic>;
    final secondSchedule = secondLeg['schedule'] as Map<String, dynamic>;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 3,
      color: Colors.orange[50],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Transfer Header
            Row(
              children: [
                const Icon(Icons.transfer_within_a_station,
                    color: Colors.orange, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Transfer Journey',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Text(
                        'Total Distance: ${totalDistance.toStringAsFixed(1)} km',
                        style:
                            const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // First Leg
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('1️⃣ ', style: TextStyle(fontSize: 16)),
                      const Icon(Icons.directions_bus,
                          color: Colors.blue, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Bus ${firstSchedule['bus_number']} - ${firstSchedule['bus_type']}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 18, color: Colors.green),
                      const SizedBox(width: 4),
                      Text(firstLeg['origin'] ?? 'N/A'),
                      const Text(' → '),
                      const Icon(Icons.location_on,
                          size: 18, color: Colors.red),
                      const SizedBox(width: 4),
                      Expanded(child: Text(firstLeg['destination'] ?? 'N/A')),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '⏰ ${firstSchedule['departure_time']} - ${firstSchedule['arrival_time']}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Transfer Point
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange, width: 2),
              ),
              child: Row(
                children: [
                  const Icon(Icons.sync_alt, color: Colors.orange),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Change buses at:',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                        Text(
                          transferPoint,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Second Leg
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.purple),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('2️⃣ ', style: TextStyle(fontSize: 16)),
                      const Icon(Icons.directions_bus,
                          color: Colors.purple, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Bus ${secondSchedule['bus_number']} - ${secondSchedule['bus_type']}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 18, color: Colors.green),
                      const SizedBox(width: 4),
                      Text(secondLeg['origin'] ?? 'N/A'),
                      const Text(' → '),
                      const Icon(Icons.location_on,
                          size: 18, color: Colors.red),
                      const SizedBox(width: 4),
                      Expanded(child: Text(secondLeg['destination'] ?? 'N/A')),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '⏰ ${secondSchedule['departure_time']} - ${secondSchedule['arrival_time']}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
