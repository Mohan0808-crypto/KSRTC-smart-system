import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';

class DepotLocationDashboard extends StatefulWidget {
  final int depotId;
  final String depotName;
  final String location;

  const DepotLocationDashboard({
    super.key,
    required this.depotId,
    required this.depotName,
    required this.location,
  });

  @override
  State<DepotLocationDashboard> createState() => _DepotLocationDashboardState();
}

class _DepotLocationDashboardState extends State<DepotLocationDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = false;
  List<dynamic> _todaySchedules = [];
  List<dynamic> _drivers = [];
  List<dynamic> _buses = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadLocationData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadLocationData() async {
    setState(() => _isLoading = true);
    try {
      print('🔍 Loading data for depot ${widget.depotId} (${widget.location})');

      // Load today's schedules for this depot
      final scheduleResult = await ApiService.get(
        '/depot/today-schedule',
        requiresAuth: true,
        queryParams: {
          'depot_id': widget.depotId.toString(),
          'assigned_date': DateTime.now().toIso8601String().split('T')[0],
        },
      );

      print(
          '📅 Schedule result: ${scheduleResult['success']}, count: ${scheduleResult['count']}');
      if (scheduleResult['success'] == true) {
        setState(() => _todaySchedules = scheduleResult['data'] ?? []);
        print('✅ Loaded ${_todaySchedules.length} schedules');
      } else {
        print('❌ Schedule load failed: ${scheduleResult['message']}');
      }

      // Load drivers for this depot
      final driverResult = await ApiService.get(
        '/depot/drivers',
        requiresAuth: true,
        queryParams: {
          'depot_id': widget.depotId.toString(),
          'assigned_date': DateTime.now().toIso8601String().split('T')[0],
        },
      );

      print(
          '👨‍✈️ Driver result: ${driverResult['success']}, data length: ${(driverResult['data'] as List?)?.length}');
      if (driverResult['success'] == true) {
        setState(() => _drivers = driverResult['data'] ?? []);
        print('✅ Loaded ${_drivers.length} drivers');
      } else {
        print('❌ Driver load failed: ${driverResult['message']}');
      }

      // Load buses for this depot
      final busResult = await ApiService.get(
        '/depot/buses',
        requiresAuth: true,
        queryParams: {
          'depot_id': widget.depotId.toString(),
          'assigned_date': DateTime.now().toIso8601String().split('T')[0],
        },
      );

      print(
          '🚌 Bus result: ${busResult['success']}, data length: ${(busResult['data'] as List?)?.length}');
      if (busResult['success'] == true) {
        setState(() => _buses = busResult['data'] ?? []);
        print('✅ Loaded ${_buses.length} buses');
      } else {
        print('❌ Bus load failed: ${busResult['message']}');
      }
    } catch (e) {
      print('❌ Error loading location data: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading location data: $e'),
            duration: const Duration(seconds: 5),
          ),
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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.depotName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              'Location: ${widget.location}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        backgroundColor: AppColors.primaryColor,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              icon: Icon(Icons.schedule),
              text: 'Timetable',
            ),
            Tab(
              icon: Icon(Icons.people),
              text: 'Drivers',
            ),
            Tab(
              icon: Icon(Icons.directions_bus),
              text: 'Buses',
            ),
          ],
        ),
      ),
      floatingActionButton: _tabController.index == 1
          ? FloatingActionButton(
              onPressed: _showCreateDriverDialog,
              backgroundColor: AppColors.primaryColor,
              child: const Icon(Icons.person_add),
            )
          : _tabController.index == 2
              ? FloatingActionButton(
                  onPressed: _showCreateBusDialog,
                  backgroundColor: AppColors.primaryColor,
                  child: const Icon(Icons.add),
                )
              : null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildTodaySchedules(),
                _buildDriversList(),
                _buildBusesList(),
              ],
            ),
    );
  }

  // ===== TIMETABLE TAB =====
  Widget _buildTodaySchedules() {
    if (_todaySchedules.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.schedule, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'No schedules for ${widget.location} today',
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () => _showAddScheduleDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Add Schedule'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _loadLocationData,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
            ),
          ],
        ),
      );
    }

    // Sort schedules by departure time
    final sortedSchedules = List<dynamic>.from(_todaySchedules);
    sortedSchedules.sort((a, b) {
      final timeA = a['departure_time'] ?? '00:00:00';
      final timeB = b['departure_time'] ?? '00:00:00';
      return timeA.compareTo(timeB);
    });

    return RefreshIndicator(
      onRefresh: _loadLocationData,
      child: Column(
        children: [
          // Header with count
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.primaryColor.withOpacity(0.1),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${sortedSchedules.length} Schedules for ${widget.location}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _showAddScheduleDialog(),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: _loadLocationData,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: sortedSchedules.length,
              itemBuilder: (context, index) {
                final schedule = sortedSchedules[index];
                final assignmentStatus =
                    schedule['assignment_status'] ?? 'ASSIGNED';
                final statusColor = assignmentStatus == 'COMPLETED'
                    ? Colors.green
                    : assignmentStatus == 'IN_PROGRESS'
                        ? Colors.orange
                        : Colors.blue;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 2,
                  child: ExpansionTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Icon(Icons.directions_bus, color: statusColor),
                      ),
                    ),
                    title: Text(
                      'Bus ${schedule['bus_number'] ?? 'N/A'}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    subtitle: Text(
                      '${schedule['origin'] ?? 'N/A'} → ${schedule['destination'] ?? 'N/A'}',
                      style: const TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildScheduleRow(
                                'Route', schedule['route_number'] ?? 'N/A'),
                            _buildScheduleRow(
                              'Time',
                              '${schedule['departure_time'] ?? '00:00'} - ${schedule['arrival_time'] ?? '00:00'}',
                            ),
                            _buildScheduleRow(
                              'Driver',
                              schedule['driver_name'] ?? 'Unassigned',
                              icon: Icons.person,
                            ),
                            _buildScheduleRow(
                              'Capacity',
                              '${schedule['capacity'] ?? 0} seats',
                              icon: Icons.event_seat,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 8, horizontal: 12),
                                    decoration: BoxDecoration(
                                      color: statusColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Center(
                                      child: Text(
                                        assignmentStatus.toUpperCase(),
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: statusColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                ElevatedButton.icon(
                                  onPressed: () =>
                                      _showEditScheduleDialog(schedule),
                                  icon: const Icon(Icons.edit, size: 18),
                                  label: const Text('Edit'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primaryColor,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  onPressed: () =>
                                      _confirmDeleteSchedule(schedule),
                                  icon: const Icon(Icons.delete, size: 18),
                                  label: const Text('Delete'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ===== DRIVERS TAB =====
  Widget _buildDriversList() {
    if (_drivers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'No drivers in ${widget.location} depot',
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _showCreateDriverDialog,
              icon: const Icon(Icons.person_add),
              label: const Text('Create Driver'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _loadLocationData,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadLocationData,
      child: Column(
        children: [
          Container(
            color: Colors.grey[100],
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_drivers.length} Drivers in ${widget.location}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: _showCreateDriverDialog,
                  icon: const Icon(Icons.person_add, size: 18),
                  label: const Text('Create Driver'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _drivers.length,
              itemBuilder: (context, index) {
                final driver = _drivers[index];
                // Safely parse numeric values that might be strings or numbers
                final tripCount = int.tryParse(
                        driver['total_assignments']?.toString() ?? '0') ??
                    0;
                final completedTrips = int.tryParse(
                        driver['completed_trips']?.toString() ?? '0') ??
                    0;
                final activeTrips =
                    int.tryParse(driver['active_trips']?.toString() ?? '0') ??
                        0;
                final hasLocation = driver['current_lat'] != null &&
                    driver['current_lng'] != null;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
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
                                    driver['full_name'] ??
                                        driver['username'] ??
                                        'Unknown Driver',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    driver['phone'] ?? 'N/A',
                                    style: const TextStyle(
                                        fontSize: 12, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: driver['is_active'] == true
                                        ? Colors.green[100]
                                        : Colors.grey[300],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    driver['is_active'] == true
                                        ? 'Active'
                                        : 'Inactive',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: driver['is_active'] == true
                                          ? Colors.green[700]
                                          : Colors.grey[700],
                                    ),
                                  ),
                                ),
                                if (hasLocation)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 6),
                                    child: Icon(Icons.location_on,
                                        color: Colors.red, size: 16),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        if (hasLocation) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.location_on,
                                  size: 16, color: Colors.red),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '📍 ${driver['current_lat']}, ${driver['current_lng']}',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.red),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        // Assigned Buses
                        if (driver['assigned_buses'] != null &&
                            driver['assigned_buses'].toString().isNotEmpty) ...[
                          Row(
                            children: [
                              const Icon(Icons.directions_bus,
                                  size: 16, color: AppColors.primaryColor),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Buses: ${driver['assigned_buses']}',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                        ],
                        // Routes
                        if (driver['routes'] != null &&
                            driver['routes'].toString().isNotEmpty) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.route,
                                  size: 16, color: AppColors.primaryColor),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Routes: ${driver['routes']}',
                                  style: const TextStyle(fontSize: 13),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                        ],
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildStatCard('Trips', '$tripCount', Colors.blue),
                            _buildStatCard(
                                'Completed', '$completedTrips', Colors.green),
                            _buildStatCard(
                                'Active', '$activeTrips', Colors.orange),
                          ],
                        ),
                      ],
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

  // Show upcoming buses matching timetable
  Future<void> _showUpcomingBuses() async {
    try {
      final result = await ApiService.get(
        '/schedules/upcoming',
        requiresAuth: true,
        queryParams: {
          'location': widget.location,
          'hoursAhead': '6',
        },
      );

      if (!mounted) return;

      if (result['success'] == true) {
        final upcomingSchedules = result['data'] ?? [];
        _showUpcomingDialog(upcomingSchedules);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text(result['error'] ?? 'Failed to load upcoming buses')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _showUpcomingDialog(List<dynamic> schedules) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Upcoming Buses - ${widget.location}'),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: schedules.isEmpty
              ? const Center(child: Text('No upcoming buses in next 6 hours'))
              : ListView.builder(
                  itemCount: schedules.length,
                  itemBuilder: (context, index) {
                    final schedule = schedules[index];
                    final minutesUntil =
                        schedule['minutes_until_departure'] ?? 0;
                    final timeStatus = schedule['time_status'] ?? 'upcoming';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: timeStatus == 'boarding'
                              ? Colors.orange
                              : timeStatus == 'soon'
                                  ? Colors.blue
                                  : Colors.green,
                          child: Text(
                            '$minutesUntil',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12),
                          ),
                        ),
                        title: Text(
                          'Bus ${schedule['bus_number'] ?? 'N/A'}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                '${schedule['origin']} → ${schedule['destination']}'),
                            Text(
                              'Departs: ${schedule['departure_time']}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                        trailing: Text(
                          '$minutesUntil min',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // ===== BUSES TAB =====
  Widget _buildBusesList() {
    if (_buses.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bus_alert, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'No buses in ${widget.location} depot',
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _loadLocationData,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadLocationData,
      child: Column(
        children: [
          // Header with "Upcoming Buses" button
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.primaryColor.withOpacity(0.1),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_buses.length} Buses in ${widget.location}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: _showUpcomingBuses,
                  icon: const Icon(Icons.access_time, size: 18),
                  label: const Text('Upcoming'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _buses.length,
              itemBuilder: (context, index) {
                final bus = _buses[index];
                final busType = bus['bus_type'] ?? 'NORMAL';
                final isExpress = busType.toString().toUpperCase() == 'EXPRESS';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 2,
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
                                Text(
                                  bus['bus_number'] ?? 'N/A',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  bus['number_plate'] ?? 'N/A',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.grey),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: isExpress
                                    ? Colors.red[100]
                                    : Colors.blue[100],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                isExpress ? 'EXPRESS' : 'NORMAL',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isExpress
                                      ? Colors.red[700]
                                      : Colors.blue[700],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Assigned Drivers
                        if (bus['assigned_drivers'] != null &&
                            bus['assigned_drivers'].toString().isNotEmpty) ...[
                          Row(
                            children: [
                              const Icon(Icons.person,
                                  size: 16, color: AppColors.primaryColor),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Drivers: ${bus['assigned_drivers']}',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                        Row(
                          children: [
                            const Icon(Icons.location_on,
                                size: 16, color: AppColors.primaryColor),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Route: ${bus['route_name'] ?? bus['origin'] ?? 'N/A'}',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.event_seat,
                                size: 16, color: AppColors.primaryColor),
                            const SizedBox(width: 6),
                            Text(
                              'Capacity: ${bus['capacity'] ?? 0} seats | Trips: ${bus['scheduled_trips'] ?? 0}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.info,
                                size: 16, color: AppColors.primaryColor),
                            const SizedBox(width: 6),
                            Text(
                              'Status: ${bus['status'] ?? 'AVAILABLE'}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ],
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

  // ===== HELPER WIDGETS =====
  Widget _buildScheduleRow(String label, String value, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: AppColors.primaryColor),
            const SizedBox(width: 8),
          ],
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: color,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }

// Show dialog to add new schedule
  Future<void> _showAddScheduleDialog() async {
    final departureController = TextEditingController();
    final arrivalController = TextEditingController();
    int? selectedRouteId;
    int? selectedBusId;
    int? selectedDriverId;
    List<dynamic> routes = [];
    final availableBuses = List<dynamic>.from(_buses);
    final availableDrivers = List<dynamic>.from(_drivers);

    // Fetch available routes
    try {
      final routesResult = await ApiService.get(
        '/depot/available-routes',
        requiresAuth: true,
      );
      if (routesResult['success'] == true) {
        routes = (routesResult['data'] as List<dynamic>? ?? []);
      } else {
        final fallbackRoutes =
            await ApiService.get('/routes', requiresAuth: true);
        if (fallbackRoutes['success'] == true) {
          routes = (fallbackRoutes['data'] as List<dynamic>? ?? []);
        }
      }
    } catch (e) {
      try {
        final fallbackRoutes =
            await ApiService.get('/routes', requiresAuth: true);
        if (fallbackRoutes['success'] == true) {
          routes = (fallbackRoutes['data'] as List<dynamic>? ?? []);
        }
      } catch (_) {}
      print('Error fetching routes: $e');
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Add New Schedule'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Route dropdown
                DropdownButtonFormField<int>(
                  decoration: const InputDecoration(
                    labelText: 'Route',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedRouteId,
                  hint: Text(
                      routes.isEmpty ? 'No routes available' : 'Select route'),
                  items: routes.map<DropdownMenuItem<int>>((route) {
                    return DropdownMenuItem<int>(
                      value: route['id'],
                      child: Text(route['route_name'] != null
                          ? '${route['route_name']} (${route['origin'] ?? 'Unknown'} → ${route['destination'] ?? 'Unknown'})'
                          : '${route['origin'] ?? 'Unknown'} → ${route['destination'] ?? 'Unknown'}'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => selectedRouteId = value);
                  },
                ),
                const SizedBox(height: 12),
                // Bus dropdown
                DropdownButtonFormField<int>(
                  decoration: const InputDecoration(
                    labelText: 'Bus',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedBusId,
                  hint: Text(availableBuses.isEmpty
                      ? 'No buses available'
                      : 'Select bus'),
                  items: availableBuses.map<DropdownMenuItem<int>>((bus) {
                    return DropdownMenuItem<int>(
                      value: bus['id'],
                      child: Text('${bus['bus_number']} (${bus['bus_type']})'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => selectedBusId = value);
                  },
                ),
                const SizedBox(height: 12),
                // Driver dropdown
                DropdownButtonFormField<int>(
                  decoration: const InputDecoration(
                    labelText: 'Driver',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedDriverId,
                  hint: Text(availableDrivers.isEmpty
                      ? 'No drivers available'
                      : 'Select driver'),
                  items: availableDrivers.map<DropdownMenuItem<int>>((driver) {
                    return DropdownMenuItem<int>(
                      value: driver['id'],
                      child: Text(driver['full_name'] ??
                          driver['username'] ??
                          'Unknown'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => selectedDriverId = value);
                  },
                ),
                const SizedBox(height: 12),
                if (availableDrivers.isEmpty)
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Create a driver first in Drivers tab.',
                      style: TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ),
                if (availableBuses.isEmpty) ...[
                  const SizedBox(height: 6),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Create a bus first in Buses tab.',
                      style: TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                // Departure time
                TextField(
                  controller: departureController,
                  decoration: const InputDecoration(
                    labelText: 'Departure Time (HH:MM)',
                    border: OutlineInputBorder(),
                    hintText: '08:00',
                  ),
                ),
                const SizedBox(height: 12),
                // Arrival time
                TextField(
                  controller: arrivalController,
                  decoration: const InputDecoration(
                    labelText: 'Arrival Time (HH:MM)',
                    border: OutlineInputBorder(),
                    hintText: '10:00',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedRouteId == null ||
                    selectedBusId == null ||
                    selectedDriverId == null ||
                    departureController.text.isEmpty ||
                    arrivalController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please fill all fields')),
                  );
                  return;
                }

                try {
                  final result = await ApiService.post(
                    '/depot/schedule/add',
                    {
                      'routeId': selectedRouteId,
                      'busId': selectedBusId,
                      'driverId': selectedDriverId,
                      'departureTime': '${departureController.text}:00',
                      'arrivalTime': '${arrivalController.text}:00',
                    },
                    requiresAuth: true,
                  );

                  if (!context.mounted) return;
                  Navigator.pop(context);

                  if (result['success'] == true) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Schedule added successfully')),
                    );
                    _loadLocationData();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text(
                              'Error: ${result['message'] ?? 'Unknown error'}')),
                    );
                  }
                } catch (e) {
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: const Text('Add Schedule'),
            ),
          ],
        ),
      ),
    );
  }

  // Show dialog to edit schedule
  Future<void> _showEditScheduleDialog(dynamic schedule) async {
    final departureController = TextEditingController(
      text: (schedule['departure_time'] ?? '').toString().substring(0, 5),
    );
    final arrivalController = TextEditingController(
      text: (schedule['arrival_time'] ?? '').toString().substring(0, 5),
    );
    int? selectedBusId = schedule['bus_id'];
    int? selectedDriverId = schedule['driver_id'];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Edit Schedule'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${schedule['origin']} → ${schedule['destination']}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 16),
                // Bus dropdown
                DropdownButtonFormField<int>(
                  decoration: const InputDecoration(
                    labelText: 'Bus',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedBusId,
                  items: _buses.map<DropdownMenuItem<int>>((bus) {
                    return DropdownMenuItem<int>(
                      value: bus['id'],
                      child: Text('${bus['bus_number']} (${bus['bus_type']})'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => selectedBusId = value);
                  },
                ),
                const SizedBox(height: 12),
                // Driver dropdown
                DropdownButtonFormField<int>(
                  decoration: const InputDecoration(
                    labelText: 'Driver',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedDriverId,
                  items: _drivers.map<DropdownMenuItem<int>>((driver) {
                    return DropdownMenuItem<int>(
                      value: driver['id'],
                      child: Text(driver['full_name'] ??
                          driver['username'] ??
                          'Unknown'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => selectedDriverId = value);
                  },
                ),
                const SizedBox(height: 12),
                // Departure time
                TextField(
                  controller: departureController,
                  decoration: const InputDecoration(
                    labelText: 'Departure Time (HH:MM)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                // Arrival time
                TextField(
                  controller: arrivalController,
                  decoration: const InputDecoration(
                    labelText: 'Arrival Time (HH:MM)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  final result = await ApiService.put(
                    '/depot/schedule/update',
                    {
                      'scheduleId': schedule['schedule_id'],
                      'busId': selectedBusId,
                      'driverId': selectedDriverId,
                      'departureTime': '${departureController.text}:00',
                      'arrivalTime': '${arrivalController.text}:00',
                    },
                    requiresAuth: true,
                  );

                  if (!context.mounted) return;
                  Navigator.pop(context);

                  if (result['success'] == true) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Schedule updated successfully')),
                    );
                    _loadLocationData();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text(
                              'Error: ${result['message'] ?? 'Unknown error'}')),
                    );
                  }
                } catch (e) {
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );
  }

  // Confirm delete schedule
  Future<void> _confirmDeleteSchedule(dynamic schedule) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Schedule'),
        content: Text(
          'Are you sure you want to delete this schedule?\n\n'
          '${schedule['origin']} → ${schedule['destination']}\n'
          'Departure: ${schedule['departure_time']}\n'
          'Bus: ${schedule['bus_number']}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final result = await ApiService.delete(
                  '/depot/schedule/delete/${schedule['schedule_id']}',
                  requiresAuth: true,
                );

                if (!context.mounted) return;
                Navigator.pop(context);

                if (result['success'] == true) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Schedule deleted successfully')),
                  );
                  _loadLocationData();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(
                            'Error: ${result['message'] ?? 'Unknown error'}')),
                  );
                }
              } catch (e) {
                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showEditOptions(dynamic schedule) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Edit Schedule',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.edit_calendar),
              title: const Text('Update Times'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Update times feature coming soon')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Reassign Driver'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Reassign driver feature coming soon')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.directions_bus),
              title: const Text('Change Bus'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Change bus feature coming soon')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ===== CREATE DRIVER DIALOG =====
  void _showCreateDriverDialog() {
    final usernameController = TextEditingController();
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create New Driver'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: usernameController,
                decoration: const InputDecoration(
                  labelText: 'Username',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.badge),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  prefixIcon: Icon(Icons.phone),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passwordController,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  prefixIcon: Icon(Icons.lock),
                  border: OutlineInputBorder(),
                ),
                obscureText: true,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (usernameController.text.isEmpty ||
                  nameController.text.isEmpty ||
                  phoneController.text.isEmpty ||
                  passwordController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text(
                          'Username, name, phone and password are required')),
                );
                return;
              }

              final generatedEmail =
                  '${usernameController.text.trim()}@depot.local';
              final emailToUse = emailController.text.trim().isEmpty
                  ? generatedEmail
                  : emailController.text.trim();

              try {
                final result = await ApiService.post(
                  '/depot/drivers',
                  {
                    'username': usernameController.text.trim(),
                    'full_name': nameController.text.trim(),
                    'phone': phoneController.text.trim(),
                    'email': emailToUse,
                    'password': passwordController.text,
                    'depot_id': widget.depotId,
                  },
                  requiresAuth: true,
                );

                if (result['success'] == true) {
                  final createdDriver = result['data'];
                  if (createdDriver is Map) {
                    setState(() {
                      _drivers.insert(0, {
                        ...createdDriver,
                        'total_assignments': 0,
                        'completed_trips': 0,
                        'active_trips': 0,
                        'is_active': true,
                      });
                    });
                  }

                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Driver created successfully')),
                  );
                  _tabController.animateTo(1);
                  _loadLocationData();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content:
                            Text(result['error'] ?? 'Failed to create driver')),
                  );
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
            ),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  // ===== CREATE BUS DIALOG =====
  void _showCreateBusDialog() {
    final busNumberController = TextEditingController();
    final numberPlateController = TextEditingController();
    final capacityController = TextEditingController(text: '40');
    String selectedType = 'ORDINARY';
    int? selectedDriverId;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Create New Bus'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: busNumberController,
                  decoration: const InputDecoration(
                    labelText: 'Bus Number',
                    prefixIcon: Icon(Icons.directions_bus),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: numberPlateController,
                  decoration: const InputDecoration(
                    labelText: 'Number Plate (e.g., KA-01-AB-1234)',
                    prefixIcon: Icon(Icons.pin),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Bus Type',
                    prefixIcon: Icon(Icons.category),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: 'ORDINARY', child: Text('Ordinary')),
                    DropdownMenuItem(value: 'EXPRESS', child: Text('Express')),
                    DropdownMenuItem(value: 'DELUXE', child: Text('Deluxe')),
                    DropdownMenuItem(value: 'AC', child: Text('AC')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => selectedType = value);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: capacityController,
                  decoration: const InputDecoration(
                    labelText: 'Capacity',
                    prefixIcon: Icon(Icons.event_seat),
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: selectedDriverId,
                  decoration: const InputDecoration(
                    labelText: 'Assign Driver (Optional)',
                    prefixIcon: Icon(Icons.person),
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('None')),
                    ..._drivers.map((d) => DropdownMenuItem(
                          value: d['id'] as int,
                          child: Text(d['full_name'] ??
                              d['username'] ??
                              'Driver ${d['id']}'),
                        )),
                  ],
                  onChanged: (value) =>
                      setState(() => selectedDriverId = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (busNumberController.text.isEmpty ||
                    numberPlateController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Bus number and plate are required')),
                  );
                  return;
                }

                try {
                  final result = await ApiService.post(
                    '/depot/buses',
                    {
                      'bus_number': busNumberController.text,
                      'number_plate': numberPlateController.text,
                      'bus_type': selectedType,
                      'capacity': int.tryParse(capacityController.text) ?? 40,
                      'driver_id': selectedDriverId,
                    },
                    requiresAuth: true,
                  );

                  if (result['success'] == true) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Bus created successfully')),
                    );
                    _loadLocationData();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content:
                              Text(result['error'] ?? 'Failed to create bus')),
                    );
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
              ),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }
}
