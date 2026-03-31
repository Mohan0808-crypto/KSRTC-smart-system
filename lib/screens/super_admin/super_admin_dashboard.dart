import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import 'super_admin_profile_screen.dart';

class SuperAdminDashboard extends StatefulWidget {
  const SuperAdminDashboard({super.key});

  @override
  State<SuperAdminDashboard> createState() => _SuperAdminDashboardState();
}

class _SuperAdminDashboardState extends State<SuperAdminDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = false;
  List<dynamic> _allDepots = [];
  List<dynamic> _allUsers = [];
  List<dynamic> _allDrivers = [];
  List<dynamic> _schedules = [];
  List<dynamic> _allFeedback = [];
  Map<String, dynamic> _statistics = {};
  String _currentUserFilter = 'all'; // 'all', 'users', 'depots', 'drivers'

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _tabController.addListener(() {
      setState(() {}); // Rebuild to show/hide FAB
    });
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    try {
      await Future.wait([
        _loadDepots(),
        _loadUsers(),
        _loadAllDrivers(),
        _loadStatistics(),
        _loadSchedules(),
        _loadAllFeedback(),
      ]);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadSchedules() async {
    try {
      final result = await ApiService.get('/schedules', requiresAuth: true);
      if (result['success'] == true) {
        setState(() {
          _schedules = result['data'] ?? [];
        });
        print('✅ Loaded ${_schedules.length} schedules');
        if (_schedules.isNotEmpty) {
          print('Sample schedule: ${_schedules.first}');
          // Log depot_ids from schedules
          final depotIds =
              _schedules.map((s) => s['depot_id']).toSet().toList();
          print('Unique depot_ids in schedules: $depotIds');
        }
      }
    } catch (e) {
      print('❌ Error loading schedules: $e');
    }
  }

  Future<void> _loadAllFeedback() async {
    try {
      final result =
          await ApiService.get('/admin/feedback', requiresAuth: true);
      if (result['success'] == true) {
        setState(() {
          _allFeedback = result['data'] ?? [];
        });
        print('✅ Loaded ${_allFeedback.length} feedback items');
      }
    } catch (e) {
      print('❌ Error loading feedback: $e');
    }
  }

  Future<void> _loadStatistics() async {
    try {
      final result =
          await ApiService.get('/admin/statistics', requiresAuth: true);
      if (result['success'] == true) {
        setState(() {
          _statistics = result['data'] ?? {};
        });
      }
    } catch (e) {
      print('Error loading statistics: $e');
    }
  }

  Future<void> _loadAllDrivers() async {
    try {
      final result =
          await ApiService.get('/admin/all-drivers', requiresAuth: true);
      if (result['success'] == true) {
        setState(() {
          _allDrivers = result['data'] ?? [];
        });
      }
    } catch (e) {
      print('Error loading drivers: $e');
    }
  }

  Future<void> _loadUsers() async {
    try {
      final result = await ApiService.get('/admin/users', requiresAuth: true);
      if (result['success'] == true) {
        setState(() {
          _allUsers = result['data'] ?? [];
        });
      }
    } catch (e) {
      print('Error loading users: $e');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadDepots() async {
    try {
      final result = await ApiService.get('/depots', requiresAuth: true);
      if (result['success'] == true) {
        setState(() {
          _allDepots = result['data'] ?? [];
        });
        print('✅ Loaded ${_allDepots.length} depots');
        if (_allDepots.isNotEmpty) {
          print('Sample depot: ${_allDepots.first}');
          // Log depot IDs
          final depotIds = _allDepots.map((d) => d['id']).toList();
          print('Depot IDs: $depotIds');
        }
      }
    } catch (e) {
      print('❌ Error loading depots: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading depots: $e')),
      );
    }
  }

  Future<void> _createDepot() async {
    final nameController = TextEditingController();
    final locationController = TextEditingController();
    final latController = TextEditingController();
    final lonController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create New Depot'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(hintText: 'Depot Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: locationController,
                decoration: const InputDecoration(hintText: 'Location'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: latController,
                decoration: const InputDecoration(hintText: 'Latitude'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: lonController,
                decoration: const InputDecoration(hintText: 'Longitude'),
                keyboardType: TextInputType.number,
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
                final result = await ApiService.post(
                  '/depots',
                  {
                    'depotName': nameController.text,
                    'location': locationController.text,
                    'latitude': double.tryParse(latController.text),
                    'longitude': double.tryParse(lonController.text),
                  },
                  requiresAuth: true,
                );

                if (result['success'] == true) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Depot created successfully')),
                  );
                  _loadDepots();
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;
    final userName = user?['full_name'] ?? 'Admin';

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
                      padding: const EdgeInsets.all(12),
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
                        Icons.directions_bus,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '🚌 Hello, $userName',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Text(
                            'Super Admin Panel',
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
                                  builder: (_) =>
                                      const SuperAdminProfileScreen()),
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
              Tab(icon: Icon(Icons.trending_up), text: 'Overview'),
              Tab(icon: Icon(Icons.location_on), text: 'Depots'),
              Tab(icon: Icon(Icons.people), text: 'Users'),
              Tab(icon: Icon(Icons.directions_bus), text: 'All Drivers'),
              Tab(icon: Icon(Icons.feedback), text: 'Feedback'),
            ],
          ),
        ),
      ),
      floatingActionButton: _tabController.index == 1
          ? FloatingActionButton(
              onPressed: _createDepot,
              backgroundColor: AppColors.primaryColor,
              child: const Icon(Icons.add),
            )
          : null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(),
                _buildDepotsList(),
                _buildUsersList(),
                _buildAllDriversList(),
                _buildFeedbackTab(),
              ],
            ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Statistics Cards
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Total Depots',
                  '${_statistics['total_depots'] ?? 0}',
                  Icons.location_on,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Total Drivers',
                  '${_statistics['total_drivers'] ?? 0}',
                  Icons.people,
                  Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Total Buses',
                  '${_statistics['total_buses'] ?? 0}',
                  Icons.directions_bus,
                  Colors.orange,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Total Users',
                  '${_statistics['total_users'] ?? 0}',
                  Icons.supervised_user_circle,
                  Colors.purple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text('Depots Overview',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          if (_allDepots.isEmpty)
            const Center(child: Text('No depots found'))
          else
            Column(
              children: List.generate(_allDepots.length, (index) {
                final depot = _allDepots[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primaryColor,
                      child: Text(
                        '${depot['total_drivers'] ?? 0}',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                    title: Text(depot['depot_name'] ?? 'Unknown'),
                    subtitle: Text(
                        '${depot['location']} • ${depot['active_drivers'] ?? 0} active drivers'),
                    trailing: const Icon(Icons.arrow_forward),
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(title,
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 4),
            Text(value,
                style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryColor)),
          ],
        ),
      ),
    );
  }

  Widget _buildDepotsList() {
    if (_allDepots.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_off, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            const Text('No depots found'),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => await _loadAllData(),
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _allDepots.length,
        itemBuilder: (context, index) {
          final depot = _allDepots[index];

          // Get all scheduled buses for this depot with route info
          final depotId = depot['id'];
          final totalDrivers = depot['total_drivers'] ?? 0;
          final activeDrivers = depot['active_drivers'] ?? 0;

          // Buses are linked to depots, not schedules directly
          // We need to filter schedules by checking if the bus belongs to this depot
          List<Map<String, dynamic>> scheduledBuses = [];
          try {
            // Get all buses for this depot first
            final depotBusIds = <int>{};
            // Since we don't have buses loaded, we'll use the backend's today_buses count
            // and show a message to view details

            // For now, just use the count from backend
            final busesCount = depot['today_buses'] ?? 0;

            // Create a simple message instead of trying to match without proper data
            if (busesCount > 0) {
              for (int i = 0; i < busesCount; i++) {
                scheduledBuses.add({
                  'bus_number': 'Bus ${i + 1}',
                  'route_name': 'Click View for details',
                  'departure_time': '--:--',
                });
              }
            }
          } catch (e) {
            print('❌ Error getting scheduled buses for depot $depotId: $e');
          }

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
                            depot['depot_name'] ?? 'N/A',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryColor,
                            ),
                          ),
                          Text(
                            depot['location'] ?? 'N/A',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                      ElevatedButton(
                        onPressed: () => _showDepotDetails(depot),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryColor,
                        ),
                        child: const Text('View'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildDepotStat('Drivers', '$totalDrivers'),
                      _buildDepotStat('Active', '$activeDrivers'),
                      _buildDepotStat('Buses', '${depot['today_buses'] ?? 0}'),
                    ],
                  ),
                  if (scheduledBuses.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 8),
                    const Text(
                      'Scheduled Buses:',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: scheduledBuses.map((bus) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color: AppColors.primaryColor.withOpacity(0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.directions_bus,
                                      size: 14, color: AppColors.primaryColor),
                                  const SizedBox(width: 4),
                                  Text(
                                    bus['bus_number'] ?? 'N/A',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                bus['route_name'] ?? 'Unknown',
                                style: const TextStyle(
                                    fontSize: 10, color: Colors.black87),
                              ),
                              Text(
                                '🕒 ${bus['departure_time'] ?? 'N/A'}',
                                style: const TextStyle(
                                    fontSize: 9, color: Colors.grey),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDepotStat(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryColor,
          ),
        ),
      ],
    );
  }

  void _showDepotDetails(dynamic depot) {
    final depotId = depot['id'];
    final driversInDepot =
        _allDrivers.where((d) => d['depot_id'] == depotId).toList();

    // Get schedules for buses belonging to this depot
    List<Map<String, dynamic>> depotSchedules = [];
    try {
      // We need to filter schedules by checking if they use buses from this depot
      // Since we don't have bus-depot mapping in schedules, we'll fetch from API
      depotSchedules = _schedules
          .where((s) {
            // For now, show all schedules and let user filter
            return s['bus_number'] != null;
          })
          .map<Map<String, dynamic>>((s) => {
                'bus_number': s['final_bus_number']?.toString() ??
                    s['bus_number']?.toString() ??
                    'N/A',
                'route':
                    '${s['origin'] ?? 'Unknown'} → ${s['destination'] ?? 'Unknown'}',
                'departure':
                    s['departure_time']?.toString().substring(0, 5) ?? 'N/A',
                'arrival':
                    s['arrival_time']?.toString().substring(0, 5) ?? 'N/A',
                'driver': s['driver_name']?.toString() ?? 'Not assigned',
              })
          .toList();
    } catch (e) {
      print('Error getting depot schedules: $e');
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          depot['depot_name'],
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        Text(depot['location'],
                            style: const TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Statistics
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatChip('Drivers', '${driversInDepot.length}',
                      Icons.people, Colors.blue),
                  _buildStatChip('Buses', '${depot['today_buses'] ?? 0}',
                      Icons.directions_bus, Colors.orange),
                ],
              ),

              const SizedBox(height: 20),

              // Tabs for Drivers and Schedules
              DefaultTabController(
                length: 2,
                child: Expanded(
                  child: Column(
                    children: [
                      const TabBar(
                        labelColor: AppColors.primaryColor,
                        tabs: [
                          Tab(text: 'Drivers'),
                          Tab(text: 'Bus Schedules'),
                        ],
                      ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            // Drivers Tab
                            driversInDepot.isEmpty
                                ? const Center(
                                    child: Text('No drivers assigned'))
                                : ListView.builder(
                                    controller: scrollController,
                                    itemCount: driversInDepot.length,
                                    itemBuilder: (context, index) {
                                      final driver = driversInDepot[index];
                                      final fullName =
                                          driver['full_name']?.toString() ??
                                              'Unknown';
                                      final phone =
                                          driver['phone']?.toString() ??
                                              'No phone';
                                      final isActive = driver['is_active'] == 1;

                                      return ListTile(
                                        leading: CircleAvatar(
                                          child: Text(fullName.isNotEmpty
                                              ? fullName[0]
                                              : '?'),
                                        ),
                                        title: Text(fullName),
                                        subtitle: Text(phone),
                                        trailing: Chip(
                                          label: Text(
                                              isActive ? 'Active' : 'Inactive'),
                                          backgroundColor: isActive
                                              ? Colors.green[100]
                                              : Colors.grey[100],
                                        ),
                                      );
                                    },
                                  ),

                            // Schedules Tab
                            depotSchedules.isEmpty
                                ? const Center(
                                    child: Text('No schedules available'))
                                : ListView.builder(
                                    controller: scrollController,
                                    itemCount: depotSchedules.length,
                                    itemBuilder: (context, index) {
                                      final schedule = depotSchedules[index];
                                      return Card(
                                        margin: const EdgeInsets.symmetric(
                                            vertical: 8, horizontal: 4),
                                        child: ListTile(
                                          leading: Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryColor
                                                  .withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(Icons.directions_bus,
                                                    color:
                                                        AppColors.primaryColor,
                                                    size: 20),
                                                Text(
                                                  schedule['bus_number'] ??
                                                      'N/A',
                                                  style: const TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    color:
                                                        AppColors.primaryColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          title: Text(
                                            schedule['route'] ??
                                                'Unknown Route',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold),
                                          ),
                                          subtitle: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const SizedBox(height: 4),
                                              Row(
                                                children: [
                                                  const Icon(Icons.access_time,
                                                      size: 14,
                                                      color: Colors.grey),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                      '${schedule['departure']} - ${schedule['arrival']}'),
                                                ],
                                              ),
                                              Row(
                                                children: [
                                                  const Icon(Icons.person,
                                                      size: 14,
                                                      color: Colors.grey),
                                                  const SizedBox(width: 4),
                                                  Text(schedule['driver'] ??
                                                      'Not assigned'),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatChip(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildUsersList() {
    // Filter users based on selected filter
    List<dynamic> filteredUsers = [];
    try {
      if (_currentUserFilter == 'all') {
        filteredUsers = _allUsers;
      } else if (_currentUserFilter == 'users') {
        filteredUsers = _allUsers.where((u) {
          final role = u['role']?.toString().toLowerCase() ?? '';
          return role == 'user';
        }).toList();
      } else if (_currentUserFilter == 'depots') {
        filteredUsers = _allUsers.where((u) {
          final role = u['role']?.toString().toLowerCase() ?? '';
          return role == 'depot_admin';
        }).toList();
      } else if (_currentUserFilter == 'drivers') {
        filteredUsers = _allUsers.where((u) {
          final role = u['role']?.toString().toLowerCase() ?? '';
          return role == 'driver';
        }).toList();
      }
    } catch (e) {
      print('Error filtering users: $e');
      filteredUsers = _allUsers;
    }

    // Count each type
    int normalUsersCount = _allUsers
        .where((u) => u['role']?.toString().toLowerCase() == 'user')
        .length;
    int depotAdminsCount = _allUsers
        .where((u) => u['role']?.toString().toLowerCase() == 'depot_admin')
        .length;
    int driversCount = _allUsers
        .where((u) => u['role']?.toString().toLowerCase() == 'driver')
        .length;

    return Column(
      children: [
        // Filter buttons
        Container(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => setState(() => _currentUserFilter = 'users'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _currentUserFilter == 'users'
                        ? AppColors.primaryColor
                        : Colors.grey[300],
                    foregroundColor: _currentUserFilter == 'users'
                        ? Colors.white
                        : Colors.black87,
                  ),
                  child: Text('Users ($normalUsersCount)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () =>
                      setState(() => _currentUserFilter = 'depots'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _currentUserFilter == 'depots'
                        ? AppColors.primaryColor
                        : Colors.grey[300],
                    foregroundColor: _currentUserFilter == 'depots'
                        ? Colors.white
                        : Colors.black87,
                  ),
                  child: Text('Depots ($depotAdminsCount)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () =>
                      setState(() => _currentUserFilter = 'drivers'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _currentUserFilter == 'drivers'
                        ? AppColors.primaryColor
                        : Colors.grey[300],
                    foregroundColor: _currentUserFilter == 'drivers'
                        ? Colors.white
                        : Colors.black87,
                  ),
                  child: Text('Drivers ($driversCount)'),
                ),
              ),
            ],
          ),
        ),
        // List of filtered users
        Expanded(
          child: filteredUsers.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.people_alt, size: 64, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      Text('No $_currentUserFilter found'),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () async => await _loadUsers(),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: filteredUsers.length,
                    itemBuilder: (context, index) {
                      try {
                        final user = filteredUsers[index];
                        if (user == null) return const SizedBox.shrink();

                        final fullName =
                            user['full_name']?.toString() ?? 'Unknown';
                        final username =
                            user['username']?.toString() ?? 'Unknown';
                        final phone = user['phone']?.toString() ?? 'No phone';
                        final role = user['role']?.toString() ?? 'user';
                        final roleColor = _getRoleColor(role);

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: roleColor,
                              child: Text(
                                fullName.isNotEmpty
                                    ? fullName[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                            title: Text(fullName),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(username),
                                Text(phone,
                                    style: const TextStyle(fontSize: 12)),
                              ],
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Chip(
                                  label: Text(role),
                                  backgroundColor: roleColor.withOpacity(0.2),
                                  labelStyle: TextStyle(color: roleColor),
                                ),
                              ],
                            ),
                            onTap: () => _showUserEditDialog(user),
                          ),
                        );
                      } catch (e) {
                        print('Error building user card at index $index: $e');
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: const Icon(Icons.error, color: Colors.red),
                            title: const Text('Error loading user'),
                            subtitle: Text('$e'),
                          ),
                        );
                      }
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildAllDriversList() {
    if (_allDrivers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_alt, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            const Text('No drivers found'),
          ],
        ),
      );
    }

    // Group drivers by depot with null safety
    Map<int, List<dynamic>> driversByDepot = {};
    for (var driver in _allDrivers) {
      try {
        final depotId = driver['depot_id'];
        if (depotId != null) {
          final id =
              depotId is int ? depotId : int.tryParse(depotId.toString()) ?? 0;
          if (!driversByDepot.containsKey(id)) {
            driversByDepot[id] = [];
          }
          driversByDepot[id]!.add(driver);
        }
      } catch (e) {
        print('Error grouping driver: $e');
      }
    }

    return RefreshIndicator(
      onRefresh: () async => await _loadAllDrivers(),
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: driversByDepot.length,
        itemBuilder: (context, depotIndex) {
          final depotId = driversByDepot.keys.elementAt(depotIndex);
          final drivers = driversByDepot[depotId]!;
          final depotName = _getDepotName(depotId);

          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    depotName,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryColor),
                  ),
                  const SizedBox(height: 8),
                  ...drivers.map((driver) {
                    try {
                      final fullName =
                          driver['full_name']?.toString() ?? 'Unknown';
                      final phone = driver['phone']?.toString() ?? 'No phone';
                      final isActive = driver['is_active'] == 1 ||
                          driver['is_active'] == true;

                      return ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          radius: 18,
                          backgroundColor: Colors.blue,
                          child: Text(
                            fullName.isNotEmpty
                                ? fullName[0].toUpperCase()
                                : '?',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(fullName),
                        subtitle:
                            Text(phone, style: const TextStyle(fontSize: 11)),
                        trailing: Chip(
                          label: Text(isActive ? 'Active' : 'Inactive'),
                          backgroundColor:
                              isActive ? Colors.green[100] : Colors.grey[100],
                        ),
                        onTap: () => _showDriverDetails(driver),
                      );
                    } catch (e) {
                      print('Error building driver tile: $e');
                      return const ListTile(
                        dense: true,
                        leading: Icon(Icons.error, color: Colors.red),
                        title: Text('Error loading driver'),
                      );
                    }
                  }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _getDepotName(int depotId) {
    try {
      return _allDepots.firstWhere((d) => d['id'] == depotId)['depot_name'] ??
          'Unknown Depot';
    } catch (e) {
      return 'Unknown Depot';
    }
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'super_admin':
        return Colors.red;
      case 'depot_admin':
        return Colors.orange;
      case 'driver':
        return Colors.green;
      case 'user':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  void _showUserEditDialog(dynamic user) {
    final nameController = TextEditingController(text: user['full_name']);
    final phoneController = TextEditingController(text: user['phone'] ?? '');
    String selectedRole = user['role'];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit User: ${user['username']}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneController,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 10),
              DropdownButton<String>(
                value: selectedRole,
                isExpanded: true,
                items: ['super_admin', 'depot_admin', 'driver', 'user']
                    .map((role) =>
                        DropdownMenuItem(value: role, child: Text(role)))
                    .toList(),
                onChanged: (value) {
                  if (value != null) selectedRole = value;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              try {
                final result = await ApiService.put(
                  '/admin/users/${user['id']}',
                  {
                    'full_name': nameController.text,
                    'phone': phoneController.text,
                    'role': selectedRole,
                  },
                  requiresAuth: true,
                );
                if (result['success'] == true) {
                  Navigator.pop(context);
                  await _loadUsers();
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('User updated successfully')));
                }
              } catch (e) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text('Error: $e')));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showDriverDetails(dynamic driver) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              driver['full_name'],
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text('Driver ID: ${driver['id']}',
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            _buildInfoRow('Phone', driver['phone'] ?? 'N/A'),
            _buildInfoRow(
                'Status', driver['is_active'] == 1 ? 'Active' : 'Inactive'),
            if (driver['current_lat'] != null)
              _buildInfoRow('Current Location',
                  '📍 ${driver['current_lat']}, ${driver['current_lng']}'),
            _buildInfoRow('Assigned Buses', driver['assigned_buses'] ?? 'None'),
            _buildInfoRow('Routes', driver['routes'] ?? 'None'),
          ],
        ),
      ),
    );
  }

  void _showFeedbackDetails(dynamic feedback) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              feedback['user_name'] ?? 'Anonymous',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text('Category: ${feedback['category'] ?? 'General'}'),
            Text('Status: ${feedback['status'] ?? 'PENDING'}'),
            Text('Rating: ${feedback['rating'] ?? 0}/5'),
            Text('Bus: ${feedback['bus_number'] ?? 'N/A'}'),
            const SizedBox(height: 12),
            const Text('Comments',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(feedback['comments'] ?? 'No comments'),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Future<void> _updateFeedbackStatus(int feedbackId, String status) async {
    try {
      final result = await ApiService.put(
        '/feedback/$feedbackId/status',
        {'status': status},
        requiresAuth: true,
      );

      if (result['success'] == true) {
        await _loadAllFeedback();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Feedback updated to $status')),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(result['error'] ?? 'Failed to update feedback')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating feedback: $e')),
        );
      }
    }
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.grey)),
          ),
          Expanded(
              child: Text(value,
                  style: const TextStyle(fontWeight: FontWeight.w500))),
        ],
      ),
    );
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

  Widget _buildFeedbackTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'User Feedback',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_allFeedback.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_allFeedback.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.feedback, size: 64, color: Colors.grey[300]),
                    const SizedBox(height: 16),
                    const Text(
                      'No feedback received yet',
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                  ],
                ),
              ),
            )
          else
            ..._allFeedback.map((feedback) => _buildFeedbackCard(feedback)),
        ],
      ),
    );
  }

  Widget _buildFeedbackCard(dynamic feedback) {
    final statusColors = {
      'PENDING': Colors.orange,
      'IN_PROGRESS': Colors.blue,
      'RESOLVED': Colors.green,
      'REJECTED': Colors.red,
    };

    final feedbackId = int.tryParse((feedback['id'] ?? '').toString());
    final currentStatus = (feedback['status'] ?? 'PENDING').toString();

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
                        feedback['user_name'] ?? 'Anonymous',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        feedback['category'] ?? 'General',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColors[feedback['status'] ?? 'PENDING']
                        ?.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    feedback['status'] ?? 'PENDING',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: statusColors[feedback['status'] ?? 'PENDING'],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (((feedback['rating'] as num?) ?? 0) > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: List.generate(
                    5,
                    (index) => Icon(
                      index < (feedback['rating'] ?? 0)
                          ? Icons.star
                          : Icons.star_border,
                      size: 16,
                      color: Colors.amber,
                    ),
                  ),
                ),
              ),
            Text(
              feedback['comments'] ?? 'No comments',
              style: const TextStyle(fontSize: 14),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Bus: ${feedback['bus_number'] ?? 'N/A'}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                Text(
                  feedback['created_at'] ?? '',
                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                ),
              ],
            ),
            if (feedbackId != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () => _showFeedbackDetails(feedback),
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('View'),
                  ),
                  const SizedBox(width: 8),
                  if (currentStatus != 'IN_PROGRESS')
                    TextButton.icon(
                      onPressed: () =>
                          _updateFeedbackStatus(feedbackId, 'IN_PROGRESS'),
                      icon: const Icon(Icons.hourglass_top, size: 18),
                      label: const Text('In Progress'),
                    ),
                  const SizedBox(width: 8),
                  if (currentStatus != 'RESOLVED')
                    TextButton.icon(
                      onPressed: () =>
                          _updateFeedbackStatus(feedbackId, 'RESOLVED'),
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Complete'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
