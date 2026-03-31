import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';

class TimeTableScreenNew extends StatefulWidget {
  const TimeTableScreenNew({super.key});

  @override
  State<TimeTableScreenNew> createState() => _TimeTableScreenNewState();
}

class _TimeTableScreenNewState extends State<TimeTableScreenNew> {
  List<dynamic> _locations = [];
  List<dynamic> _schedules = [];
  String? _selectedLocation;
  bool _isLoading = false;
  bool _showUpcomingOnly = true;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadLocations();
    // Auto-refresh every minute to update countdown timers
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      if (_selectedLocation != null) {
        _loadSchedules(_selectedLocation!);
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadLocations() async {
    setState(() => _isLoading = true);
    try {
      final result = await ApiService.get(
        '/schedules/locations/available',
        requiresAuth: true,
      );
      if (result['success'] == true) {
        setState(() => _locations = result['data'] ?? []);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading locations: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadSchedules(String location) async {
    setState(() => _isLoading = true);
    try {
      // Fetch schedules for location - use upcoming endpoint if toggle enabled
      final endpoint = _showUpcomingOnly ? '/schedules/upcoming' : '/schedules';
      final result = await ApiService.get(
        endpoint,
        requiresAuth: true,
        queryParams: {
          'location': location,
          'assigned_date': DateTime.now().toIso8601String().split('T')[0],
          if (_showUpcomingOnly) 'hoursAhead': '3',
        },
      );

      if (result['success'] == true) {
        final schedules = result['data'] ?? [];

        // Merge with real-time assignment data (current driver, bus, status)
        final merged = schedules.map((s) {
          return {
            ...s,
            // Assignment data already includes current driver/bus from API JOIN
            'assignment_status': s['assignment_status'] ?? 'ASSIGNED',
            'assignment_id': s['assignment_id'],
          };
        }).toList();

        setState(() => _schedules = merged);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🕐 Timetable',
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
      body: _isLoading && _locations.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Location Selection
                  Text(
                    'Select Location',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _selectedLocation,
                    items: _locations
                        .map<String>((loc) =>
                            (loc is Map ? loc['location'] : loc)?.toString() ??
                            '')
                        .where((name) => name.isNotEmpty)
                        .map((name) => DropdownMenuItem<String>(
                              value: name,
                              child: Text(name),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null && value.isNotEmpty) {
                        setState(() => _selectedLocation = value);
                        _loadSchedules(value);
                      }
                    },
                    decoration: InputDecoration(
                      hintText: 'Choose a location',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Upcoming buses toggle
                  if (_selectedLocation != null) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Show Upcoming Buses Only',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        Switch(
                          value: _showUpcomingOnly,
                          onChanged: (value) {
                            setState(() => _showUpcomingOnly = value);
                            _loadSchedules(_selectedLocation!);
                          },
                          activeColor: AppColors.primaryColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Schedules List
                  if (_selectedLocation != null) ...[
                    Text(
                      'Schedules for $_selectedLocation',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 16),
                    if (_isLoading)
                      const Center(child: CircularProgressIndicator())
                    else if (_schedules.isEmpty)
                      const Center(
                        child: Text('No schedules available for this location'),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _schedules.length,
                        itemBuilder: (context, index) {
                          final schedule = _schedules[index];
                          return _buildScheduleCard(schedule);
                        },
                      ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildScheduleCard(dynamic schedule) {
    final routeNumber = schedule['route_number'] ?? 'N/A';
    final busNumber = schedule['bus_number'] ?? 'N/A';
    final driverName = schedule['driver_name'] ?? 'Unassigned';
    final departureTime = schedule['departure_time'] ?? '00:00';
    final arrivalTime = schedule['arrival_time'] ?? '00:00';
    final crowdLevel = schedule['crowd_level'] ?? 'N/A';
    final busType = (schedule['bus_type'] ?? '').toString().toUpperCase();
    final isExpress = busType == 'EXPRESS' || schedule['is_express'] == 1;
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
                  child: Text(
                    'Route $routeNumber | Bus $busNumber',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isExpress ? Colors.red : Colors.blue,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        isExpress ? 'EXPRESS' : 'NORMAL',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Assignment Status Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusColor(schedule['assignment_status']),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        schedule['assignment_status']
                                ?.toString()
                                .toUpperCase() ??
                            'ASSIGNED',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            // Show countdown timer if available
            if (schedule['minutes_until_departure'] != null) ...[
              const SizedBox(height: 8),
              _buildCountdownBanner(
                  schedule['minutes_until_departure'], schedule['time_status']),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Departure: $departureTime',
                      style: const TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                    Text(
                      'Driver: $driverName',
                      style: const TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Arrival: $arrivalTime',
                      style: const TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: _getCrowdColor(crowdLevel),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Crowd: $crowdLevel',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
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
                if (!isExpress && stops.isNotEmpty) ...[
                  const Text(
                    'Intermediate Stops:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  ...stops.asMap().entries.map((entry) {
                    final stop = entry.value;
                    final estimatedMinutes =
                        stop['estimatedMinutesFromOrigin'] ?? 0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.primaryColor.withOpacity(0.2),
                            ),
                            child: Center(
                              child: Text(
                                "${stop['stopOrder']}",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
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
                                      fontWeight: FontWeight.w500),
                                ),
                                Text(
                                  '$estimatedMinutes mins from origin',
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
                ] else if (isExpress)
                  const Text(
                    'Express Bus - No intermediate stops',
                    style: TextStyle(
                      fontSize: 14,
                      fontStyle: FontStyle.italic,
                      color: Colors.grey,
                    ),
                  )
                else
                  const Text(
                    'No stops information available',
                    style: TextStyle(
                      fontSize: 14,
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

  Color _getStatusColor(dynamic status) {
    final st = status?.toString().toUpperCase() ?? '';
    if (st == 'COMPLETED') return Colors.green;
    if (st == 'IN_PROGRESS') return Colors.orange;
    return Colors.blue;
  }

  Color _getCrowdColor(dynamic crowdLevel) {
    final level = crowdLevel.toString().toUpperCase();
    if (level.contains('HIGH')) return Colors.red;
    if (level.contains('MEDIUM')) return Colors.orange;
    return Colors.green;
  }

  Widget _buildCountdownBanner(dynamic minutesUntil, dynamic timeStatus) {
    final minutes = (minutesUntil is int)
        ? minutesUntil
        : int.tryParse(minutesUntil.toString()) ?? 0;
    final status = timeStatus?.toString() ?? 'scheduled';

    Color bannerColor;
    String bannerText;
    IconData bannerIcon;

    if (minutes < 0) {
      bannerColor = Colors.grey;
      bannerText = 'Departed';
      bannerIcon = Icons.check_circle;
    } else if (status == 'boarding') {
      bannerColor = Colors.red.shade700;
      bannerText = 'Boarding Now - Departs in $minutes min';
      bannerIcon = Icons.warning_amber_rounded;
    } else if (status == 'soon') {
      bannerColor = Colors.orange.shade700;
      bannerText = 'Departing Soon - $minutes min';
      bannerIcon = Icons.schedule;
    } else {
      bannerColor = Colors.green.shade700;
      final hours = minutes ~/ 60;
      final mins = minutes % 60;
      bannerText = hours > 0
          ? 'Departs in ${hours}h ${mins}m'
          : 'Departs in $minutes min';
      bannerIcon = Icons.access_time;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bannerColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(bannerIcon, color: Colors.white, size: 16),
          const SizedBox(width: 6),
          Text(
            bannerText,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
