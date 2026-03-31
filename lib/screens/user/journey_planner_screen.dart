import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import 'bus_tracking_screen.dart';

class JourneyPlannerScreen extends StatefulWidget {
  const JourneyPlannerScreen({super.key});

  @override
  State<JourneyPlannerScreen> createState() => _JourneyPlannerScreenState();
}

class _JourneyPlannerScreenState extends State<JourneyPlannerScreen> {
  List<dynamic> _routes = [];
  List<dynamic> _schedules = [];
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String _busTypeFilter = 'ALL';

  String? _selectedOrigin;
  String? _selectedDestination;
  List<String> _origins = [];
  List<String> _destinations = [];
  dynamic _selectedRoute;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadRoutes();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadRoutes() async {
    setState(() => _isLoading = true);
    try {
      final result = await ApiService.get('/routes', requiresAuth: true);
      if (result['success'] == true) {
        final routes = result['data'] ?? [];
        setState(() {
          _routes = routes;
          // Extract unique origins and destinations
          _origins = routes
              .map((r) => r['origin']?.toString() ?? '')
              .where((o) => o.isNotEmpty)
              .toSet()
              .toList()
            ..sort();
          _destinations = routes
              .map((r) => r['destination']?.toString() ?? '')
              .where((d) => d.isNotEmpty)
              .toSet()
              .toList()
            ..sort();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading routes: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _searchRoutes() async {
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
            content: Text('Origin and destination cannot be the same')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final result = await ApiService.get(
        '/buses?origin=$_selectedOrigin&destination=$_selectedDestination&busType=$_busTypeFilter&date=${_formatDateLabel()}',
        requiresAuth: true,
      );

      if (result['success'] == true) {
        setState(() {
          _schedules = result['data'] ?? [];
          // Find the matching route
          _selectedRoute = _routes.firstWhere(
            (r) =>
                r['origin'] == _selectedOrigin &&
                r['destination'] == _selectedDestination,
            orElse: () => null,
          );
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error searching buses: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadSchedulesForRoute(int routeId) async {
    setState(() => _isLoading = true);
    try {
      final result = await ApiService.get('/schedules?routeId=$routeId',
          requiresAuth: true);
      if (result['success'] == true) {
        setState(() {
          _schedules = result['data'] ?? [];
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading schedules: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  List<dynamic> get _filteredSchedules {
    final selectedMinutes = _selectedTime == null
        ? null
        : _selectedTime!.hour * 60 + _selectedTime!.minute;

    return _schedules.where((schedule) {
      if (selectedMinutes == null) return true;
      final departureMinutes = _parseMinutes(schedule['departure_time']);
      if (departureMinutes == null) return true;
      return departureMinutes >= selectedMinutes;
    }).where((schedule) {
      if (_busTypeFilter == 'ALL') return true;
      final busType = (schedule['bus_type'] ?? '').toString().toUpperCase();
      if (_busTypeFilter == 'EXPRESS') return busType == 'EXPRESS';
      return busType != 'EXPRESS';
    }).toList();
  }

  int? _parseMinutes(dynamic timeStr) {
    if (timeStr == null) return null;
    final parts = timeStr.toString().split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return hour * 60 + minute;
  }

  String _formatDateLabel() {
    final date = _selectedDate ?? DateTime.now();
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _formatTimeLabel() {
    if (_selectedTime == null) return 'Any time';
    final hour = _selectedTime!.hour.toString().padLeft(2, '0');
    final minute = _selectedTime!.minute.toString().padLeft(2, '0');
    return '$hour:$minute onwards';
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
      body: _isLoading && _routes.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Route Selection Card
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Plan Your Journey',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 16),

                          // Origin Dropdown
                          DropdownButtonFormField<String>(
                            value: _selectedOrigin,
                            items: _origins.map((origin) {
                              return DropdownMenuItem<String>(
                                value: origin,
                                child: Text(origin),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedOrigin = value;
                                _schedules = []; // Clear previous results
                              });
                            },
                            decoration: InputDecoration(
                              labelText: 'From (Origin)',
                              hintText: 'Select starting location',
                              prefixIcon: const Icon(Icons.trip_origin,
                                  color: Colors.green),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Destination Dropdown
                          DropdownButtonFormField<String>(
                            value: _selectedDestination,
                            items: _destinations.map((destination) {
                              return DropdownMenuItem<String>(
                                value: destination,
                                child: Text(destination),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedDestination = value;
                                _schedules = []; // Clear previous results
                              });
                            },
                            decoration: InputDecoration(
                              labelText: 'To (Destination)',
                              hintText: 'Select destination',
                              prefixIcon: const Icon(Icons.location_on,
                                  color: Colors.red),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Search Button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _searchRoutes,
                              icon: const Icon(Icons.search),
                              label: const Text('Search Buses'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryColor,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),

                          if (_selectedOrigin != null &&
                              _selectedDestination != null) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _selectDate,
                                    icon: const Icon(Icons.date_range),
                                    label: Text('Date: ${_formatDateLabel()}'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _selectTime,
                                    icon: const Icon(Icons.access_time),
                                    label: Text('Time: ${_formatTimeLabel()}'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (_selectedRoute != null) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Selected: ${_selectedRoute['origin']} → ${_selectedRoute['destination']}',
                                    style: const TextStyle(
                                        fontSize: 12, color: Colors.grey),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryColor,
                                  side: const BorderSide(
                                      color: AppColors.primaryColor),
                                ),
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (context) => BusTrackingScreen(
                                        routeId: _selectedRoute['id'] as int,
                                        origin:
                                            _selectedRoute['origin'] as String,
                                        destination:
                                            _selectedRoute['destination']
                                                as String,
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.map),
                                label: const Text('View on Map'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Buses for this route
                  if (_selectedRoute != null) ...[
                    Row(
                      children: [
                        const Icon(Icons.directions_bus,
                            color: AppColors.primaryColor),
                        const SizedBox(width: 8),
                        Text(
                          'Available Buses',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const Spacer(),
                        DropdownButton<String>(
                          value: _busTypeFilter,
                          underline: const SizedBox.shrink(),
                          items: const [
                            DropdownMenuItem(value: 'ALL', child: Text('All')),
                            DropdownMenuItem(
                                value: 'EXPRESS', child: Text('Express')),
                            DropdownMenuItem(
                                value: 'NORMAL', child: Text('Non-Express')),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _busTypeFilter = val);
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_isLoading)
                      const Center(child: CircularProgressIndicator())
                    else if (_filteredSchedules.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Column(
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 48,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 16),
                              Text('No buses match the selected time/type'),
                            ],
                          ),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _filteredSchedules.length,
                        itemBuilder: (context, index) {
                          final schedule = _filteredSchedules[index];
                          return _buildBusCard(schedule);
                        },
                      ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildBusCard(dynamic schedule) {
    final busNumber = schedule['bus_number'] ?? 'N/A';
    final driverName = schedule['driver_name'] ?? 'Unassigned';
    final departureTime = schedule['departure_time'] ?? '00:00';
    final arrivalTime = schedule['arrival_time'] ?? '00:00';
    final busType = schedule['bus_type'] ?? 'NORMAL';
    final crowdLevelValue = schedule['crowd_level'];
    final crowdLevel = _getCrowdLevelName(crowdLevelValue);
    final stops = schedule['stops'] ?? [];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: ExpansionTile(
        title: Column(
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
                        'Bus $busNumber',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Driver: $driverName',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: busType == 'EXPRESS' ? Colors.red : Colors.blue,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    busType.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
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
                    const Icon(Icons.access_time, size: 14, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      '$departureTime → $arrivalTime',
                      style: const TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _getCrowdColor(crowdLevelValue),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Crowd: $crowdLevel',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (stops.isNotEmpty) ...[
                  const Text(
                    'Journey Details:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  ...stops.asMap().entries.map((entry) {
                    final stop = entry.value;
                    final estimatedMinutes =
                        stop['estimatedMinutesFromOrigin'] ?? 0;
                    final hours = estimatedMinutes ~/ 60;
                    final mins = estimatedMinutes % 60;
                    final timeStr = hours > 0 ? '$hours h $mins m' : '$mins m';

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.primaryColor.withOpacity(0.2),
                            ),
                            child: Center(
                              child: Text(
                                '${stop['stopOrder']}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  stop['stopName'] ?? 'Unknown Stop',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  timeStr,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ] else
                  const Text(
                    'Direct route - No intermediate stops',
                    style: TextStyle(
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                      color: Colors.grey,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getCrowdColor(dynamic crowdLevel) {
    final level = (crowdLevel as num?)?.toInt() ?? 2;
    if (level == 3) return Colors.red;
    if (level == 2) return Colors.orange;
    return Colors.green;
  }

  String _getCrowdLevelName(dynamic crowdLevel) {
    final level = (crowdLevel as num?)?.toInt() ?? 2;
    if (level == 3) return 'HIGH';
    if (level == 2) return 'MEDIUM';
    return 'LOW';
  }
}
