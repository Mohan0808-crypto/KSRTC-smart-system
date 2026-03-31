import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../depot/depot_profile_screen.dart';
import 'depot_assignment_manager.dart';
import 'add_bus_screen.dart';
import 'add_driver_screen.dart';
import 'assign_bus_screen.dart';
import 'add_schedule_screen.dart';

class DepotAdminDashboard extends StatefulWidget {
  final int depotId;
  final String depotName;

  const DepotAdminDashboard({
    super.key,
    required this.depotId,
    required this.depotName,
  });

  @override
  State<DepotAdminDashboard> createState() => _DepotAdminDashboardState();
}

class _DepotAdminDashboardState extends State<DepotAdminDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = false;
  dynamic _depotData;
  List<dynamic> _todaySchedules = [];
  List<dynamic> _drivers = [];
  List<dynamic> _buses = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadDepotData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadDepotData() async {
    setState(() => _isLoading = true);
    try {
      final result =
          await ApiService.get('/depots/${widget.depotId}', requiresAuth: true);

      if (result['success'] == true) {
        setState(() {
          _depotData = result['depot'];
          _todaySchedules = result['todaySchedules'] ?? [];
        });
      }

      // Load drivers
      final driverResult = await ApiService.get(
        '/depot/drivers',
        requiresAuth: true,
        queryParams: {'depot_id': widget.depotId.toString()},
      );
      if (driverResult['success'] == true) {
        setState(() {
          _drivers = driverResult['data'] ?? [];
        });
      }

      // Load buses
      final busResult = await ApiService.get(
        '/depot/buses',
        requiresAuth: true,
        queryParams: {'depot_id': widget.depotId.toString()},
      );
      if (busResult['success'] == true) {
        setState(() {
          _buses = busResult['data'] ?? [];
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading depot data: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;
    final headerName = widget.depotName.isNotEmpty
        ? widget.depotName
        : (user?['full_name'] ?? 'Depot Admin');

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(120),
        child: AppBar(
          elevation: 0,
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryColor, AppColors.secondaryColor],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryColor.withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                  spreadRadius: 1,
                ),
              ],
            ),
            child: SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primaryColor.withOpacity(0.2),
                            AppColors.secondaryColor.withOpacity(0.2)
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.secondaryColor.withOpacity(0.3),
                            blurRadius: 8,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.warehouse,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '🏢 Hello, $headerName',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Text(
                            'Depot Management',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.person, color: Colors.white),
                          constraints: const BoxConstraints.tightFor(
                              width: 36, height: 36),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const DepotProfileScreen()),
                            );
                          },
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          icon: const Icon(Icons.logout, color: Colors.white),
                          constraints: const BoxConstraints.tightFor(
                              width: 36, height: 36),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          onPressed: () async {
                            await authProvider.logout(context);
                            if (context.mounted) {
                              Navigator.pushNamedAndRemoveUntil(
                                context,
                                '/register',
                                (route) => false,
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          bottom: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(icon: Icon(Icons.schedule), text: 'Timetable'),
              Tab(icon: Icon(Icons.people), text: 'Drivers'),
              Tab(icon: Icon(Icons.directions_bus), text: 'Buses'),
              Tab(icon: Icon(Icons.assignment), text: 'Assignments'),
              Tab(icon: Icon(Icons.trending_up), text: 'Reports'),
            ],
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildTodaySchedules(),
                _buildDriversList(),
                _buildBusesList(),
                _buildAssignments(),
                _buildReports(),
              ],
            ),
    );
  }

  Widget _buildTodaySchedules() {
    if (_todaySchedules.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.schedule, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            const Text('No buses scheduled for today'),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddBusScreen(depotId: widget.depotId),
                  ),
                );
                if (result == true) {
                  _loadDepotData();
                }
              },
              icon: const Icon(Icons.directions_bus_filled),
              label: const Text('Add New Bus'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Container(
          color: Colors.grey[100],
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Today\'s Schedules',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  final result = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          AddScheduleScreen(depotId: widget.depotId),
                    ),
                  );
                  if (result == true) {
                    _loadDepotData();
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Add Schedule'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C3483),
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadDepotData,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _todaySchedules.length,
              itemBuilder: (context, index) {
                final bus = _todaySchedules[index];
                return _buildScheduleCard(bus);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleCard(dynamic bus) {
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
                        color: Color(0xFF6C3483),
                      ),
                    ),
                    Text(
                      bus['bus_type'] ?? 'Regular',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: bus['assignment_status'] == 'ASSIGNED'
                        ? Colors.green[100]
                        : Colors.orange[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    bus['assignment_status'] ?? 'UNASSIGNED',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: bus['assignment_status'] == 'ASSIGNED'
                          ? Colors.green[700]
                          : Colors.orange[700],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.location_on, size: 16, color: Colors.teal),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${bus['origin']} → ${bus['destination']}',
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.access_time, size: 16, color: Colors.purple),
                const SizedBox(width: 6),
                Text(
                  '${bus['departure_time']} - ${bus['arrival_time']}',
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
            if (bus['driver_name'] != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.person, size: 16, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text(
                    'Driver: ${bus['driver_name']}',
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ],
            if (bus['crowd_level'] != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.people, size: 16, color: Colors.teal),
                  const SizedBox(width: 6),
                  Text(
                    'Crowd: ${bus['crowd_level']}%',
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDriversList() {
    if (_drivers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            const Text('No drivers assigned to this depot'),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        AddDriverScreen(depotId: widget.depotId),
                  ),
                );
                if (result == true) {
                  _loadDepotData();
                }
              },
              icon: const Icon(Icons.person_add),
              label: const Text('Create New Driver'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Container(
          color: Colors.grey[100],
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'All Drivers',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  final result = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          AddDriverScreen(depotId: widget.depotId),
                    ),
                  );
                  if (result == true) {
                    _loadDepotData();
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Add Driver'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadDepotData,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _drivers.length,
              itemBuilder: (context, index) {
                final driver = _drivers[index];
                return _buildDriverCard(driver);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDriverCard(dynamic driver) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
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
                      driver['full_name'] ?? 'N/A',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      driver['email'] ?? 'N/A',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${driver['total_assignments'] ?? 0} trips',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blue[700],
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
                Column(
                  children: [
                    const Text('Completed',
                        style: TextStyle(fontSize: 10, color: Colors.grey)),
                    Text(
                      '${driver['completed_trips'] ?? 0}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
                Column(
                  children: [
                    const Text('License',
                        style: TextStyle(fontSize: 10, color: Colors.grey)),
                    Text(
                      driver['license_number'] ?? 'N/A',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C3483),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  ),
                  child: const Text(
                    'View',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBusesList() {
    if (_buses.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.directions_bus, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            const Text('No buses in this depot'),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddBusScreen(depotId: widget.depotId),
                  ),
                );
                if (result == true) {
                  _loadDepotData();
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Add New Bus'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Container(
          color: Colors.grey[100],
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'All Buses',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  final result = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          AddBusScreen(depotId: widget.depotId),
                    ),
                  );
                  if (result == true) {
                    _loadDepotData();
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Add Bus'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadDepotData,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _buses.length,
              itemBuilder: (context, index) {
                final bus = _buses[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Colors.green,
                      child: Icon(Icons.directions_bus, color: Colors.white),
                    ),
                    title: Text(
                      bus['bus_number'] ?? 'N/A',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                        '${bus['bus_type'] ?? 'N/A'} • Capacity: ${bus['capacity'] ?? 'N/A'}'),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: bus['status'] == 'ACTIVE'
                            ? Colors.green[100]
                            : Colors.grey[300],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        bus['status'] ?? 'UNKNOWN',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: bus['status'] == 'ACTIVE'
                              ? Colors.green[700]
                              : Colors.grey[700],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAssignments() {
    return DepotAssignmentManager(depotId: widget.depotId);
  }

  Widget _buildReports() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.trending_up, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text('Reports coming soon'),
        ],
      ),
    );
  }

  Widget _buildFloatingButtons() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, right: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Add Bus Button
          FloatingActionButton(
            onPressed: () async {
              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (context) => AddBusScreen(depotId: widget.depotId),
                ),
              );
              if (result == true) {
                _loadDepotData();
              }
            },
            heroTag: 'add_bus',
            backgroundColor: Colors.green,
            tooltip: 'Add Bus',
            child: const Icon(Icons.add),
          ),
          const SizedBox(height: 12),

          // Add Driver Button
          FloatingActionButton(
            onPressed: () async {
              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      AddDriverScreen(depotId: widget.depotId),
                ),
              );
              if (result == true) {
                _loadDepotData();
              }
            },
            heroTag: 'add_driver',
            backgroundColor: Colors.blue,
            tooltip: 'Add Driver',
            child: const Icon(Icons.add),
          ),
          const SizedBox(height: 12),

          // Assign Bus Button
          FloatingActionButton(
            onPressed: () async {
              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      AssignBusScreen(depotId: widget.depotId),
                ),
              );
              if (result == true) {
                _loadDepotData();
              }
            },
            heroTag: 'assign_bus',
            backgroundColor: Colors.purple,
            tooltip: 'Assign Bus to Driver',
            child: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}
