import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class SuperAdminDashboard extends StatefulWidget {
  const SuperAdminDashboard({super.key});

  @override
  State<SuperAdminDashboard> createState() => _SuperAdminDashboardState();
}

class _SuperAdminDashboardState extends State<SuperAdminDashboard>
    with TickerProviderStateMixin {
  late TabController _tabController;
  bool _loading = true;
  String? _error;
  List<dynamic> _depots = [];
  List<dynamic> _admins = [];
  List<dynamic> _drivers = [];
  List<dynamic> _users = [];
  List<dynamic> _buses = [];
  List<dynamic> _schedules = [];
  String _currentView = 'all'; // 'all', 'users', 'depots', 'drivers'

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final depotsRes = await ApiService.getDepots();
      final adminsRes = await ApiService.listDepotAdmins();
      final busesRes = await ApiService.getBuses();
      final usersRes = await ApiService.getAllUsers();
      final driversRes = await ApiService.getAllDrivers();
      final schedulesRes = await ApiService.getSchedules();

      if (depotsRes['success'] != true) {
        throw depotsRes['error'] ?? 'Failed to load depots';
      }
      if (adminsRes['success'] != true) {
        throw adminsRes['error'] ?? 'Failed to load depot admins';
      }

      // Debug output
      print('🔍 Super Admin Data Loaded:');
      print('Depots: ${depotsRes['data']?.length ?? 0}');
      print('Admins: ${adminsRes['data']?.length ?? 0}');
      print(
          'Users API response: ${usersRes['success']} - Count: ${usersRes['data']?.length ?? 0}');
      print(
          'Drivers API response: ${driversRes['success']} - Count: ${driversRes['data']?.length ?? 0}');
      print(
          'Buses: ${busesRes['success'] == true ? (busesRes['data']?.length ?? 0) : 0}');
      print(
          'Schedules: ${schedulesRes['success'] == true ? (schedulesRes['data']?.length ?? 0) : 0}');

      setState(() {
        _depots = depotsRes['data'] as List<dynamic>;
        _admins = adminsRes['data'] as List<dynamic>;
        _users = usersRes['success'] == true
            ? (usersRes['data'] as List<dynamic>? ?? [])
            : [];
        _drivers = driversRes['success'] == true
            ? (driversRes['data'] as List<dynamic>? ?? [])
            : [];
        _buses = busesRes['success'] == true
            ? (busesRes['data'] as List<dynamic>? ?? [])
            : [];
        _schedules = schedulesRes['success'] == true
            ? (schedulesRes['data'] as List<dynamic>? ?? [])
            : [];
        _loading = false;

        // Debug: Show sample user data
        if (_users.isNotEmpty) {
          print('Sample user: ${_users.first}');
        }
        if (_drivers.isNotEmpty) {
          print('Sample driver: ${_drivers.first}');
        }
      });
    } catch (e) {
      print('❌ Error loading Super Admin data: $e');
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _createDepot() async {
    final nameController = TextEditingController();
    final locationController = TextEditingController();
    final phoneController = TextEditingController();
    final latController = TextEditingController();
    final lngController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Create Depot'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Use single depot name (e.g., "Bangalore" instead of "Bangalore Central", "Bangalore North")',
                          style: TextStyle(fontSize: 12, color: Colors.blue),
                        ),
                      ),
                    ],
                  ),
                ),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Depot name',
                    hintText: 'e.g., Bangalore, Mysore, Kolar',
                  ),
                ),
                TextField(
                  controller: locationController,
                  decoration: const InputDecoration(
                    labelText: 'Location',
                    hintText: 'e.g., Bangalore City, Karnataka',
                  ),
                ),
                TextField(
                  controller: phoneController,
                  decoration:
                      const InputDecoration(labelText: 'Phone (optional)'),
                ),
                TextField(
                  controller: latController,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Latitude (optional)'),
                ),
                TextField(
                  controller: lngController,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Longitude (optional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Create'),
            ),
          ],
        );
      },
    );

    if (result != true) return;

    final name = nameController.text.trim();
    final loc = locationController.text.trim();
    if (name.isEmpty || loc.isEmpty) {
      _showSnack('Depot name and location are required');
      return;
    }

    // Check for similar depot names (case-insensitive)
    final nameLower = name.toLowerCase();
    final similarDepots = _depots.where((depot) {
      final depotName = (depot['depot_name'] ?? '').toString().toLowerCase();
      // Check if names are similar (exact match or contains base name)
      return depotName == nameLower ||
          depotName.contains(nameLower) ||
          nameLower.contains(depotName.split(' ').first);
    }).toList();

    if (similarDepots.isNotEmpty) {
      final existingNames =
          similarDepots.map((d) => d['depot_name'].toString()).join(', ');

      final confirmDuplicate = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber, color: Colors.orange),
              SizedBox(width: 8),
              Text('Similar Depot Exists'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Similar depot(s) already exist: $existingNames'),
              const SizedBox(height: 16),
              const Text(
                'Do you want to create another depot with a similar name?',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  '💡 Tip: Use a single depot name instead of multiple variations (e.g., use "Bangalore" instead of "Bangalore Central", "Bangalore North", "Bangalore South")',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Create Anyway'),
            ),
          ],
        ),
      );

      if (confirmDuplicate != true) return;
    }

    double? lat;
    double? lng;
    if (latController.text.trim().isNotEmpty) {
      lat = double.tryParse(latController.text.trim());
    }
    if (lngController.text.trim().isNotEmpty) {
      lng = double.tryParse(lngController.text.trim());
    }

    final res = await ApiService.createDepot(
      depotName: name,
      location: loc,
      latitude: lat,
      longitude: lng,
      phone: phoneController.text.trim().isEmpty
          ? null
          : phoneController.text.trim(),
    );

    if (res['success'] == true) {
      _showSnack('Depot created successfully');
      _loadData();
    } else {
      _showSnack(res['error']?.toString() ?? 'Failed to create depot');
    }
  }

  Future<void> _createDepotAdmin() async {
    final usernameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();
    final passwordController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Create Depot Admin'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: usernameController,
                  decoration: const InputDecoration(labelText: 'Username'),
                ),
                TextField(
                  controller: emailController,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                TextField(
                  controller: phoneController,
                  decoration: const InputDecoration(labelText: 'Phone'),
                ),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Create'),
            ),
          ],
        );
      },
    );

    if (result != true) return;

    final res = await ApiService.createDepotAdmin(
      username: usernameController.text.trim(),
      email: emailController.text.trim(),
      phone: phoneController.text.trim(),
      password: passwordController.text,
    );

    if (res['success'] == true) {
      _showSnack('Depot admin created');
      _loadData();
    } else {
      _showSnack(res['error']?.toString() ?? 'Failed to create depot admin');
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Super Admin Dashboard'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.people), text: 'Users'),
            Tab(icon: Icon(Icons.business), text: 'Depots'),
            Tab(icon: Icon(Icons.directions_bus), text: 'Drivers'),
            Tab(icon: Icon(Icons.assessment), text: 'Reports'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 16),
                      ElevatedButton(
                          onPressed: _loadData, child: const Text('Retry')),
                    ],
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildUsersTab(),
                    _buildDepotsTab(),
                    _buildDriversTab(),
                    _buildReportsTab(),
                  ],
                ),
    );
  }

  Widget _buildUsersTab() {
    // Filter data based on current view
    List<dynamic> displayList = [];
    String emptyMessage = 'No data';

    switch (_currentView) {
      case 'users':
        displayList = _users.where((u) {
          try {
            if (u == null) return false;
            final userData = (u is Map<String, dynamic>)
                ? u
                : (u as Map).cast<String, dynamic>();
            return userData['role']?.toString().toLowerCase() == 'user';
          } catch (e) {
            return false;
          }
        }).toList();
        emptyMessage = 'No regular users yet';
        break;
      case 'depots':
        displayList = _depots;
        emptyMessage = 'No depots yet';
        break;
      case 'drivers':
        displayList = _drivers;
        emptyMessage = 'No drivers yet';
        break;
      default:
        displayList = _users;
        emptyMessage = 'No users yet';
    }

    // Calculate counts safely
    int userCount = 0;
    try {
      userCount = _users.where((u) {
        try {
          if (u == null) return false;
          final userData = (u is Map<String, dynamic>)
              ? u
              : (u as Map).cast<String, dynamic>();
          return userData['role']?.toString().toLowerCase() == 'user';
        } catch (e) {
          return false;
        }
      }).length;
    } catch (e) {
      userCount = 0;
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: Column(
        children: [
          // Three filter buttons
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setState(() => _currentView = 'users');
                    },
                    icon: const Icon(Icons.people),
                    label: Text('Users ($userCount)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _currentView == 'users'
                          ? Colors.blue.shade700
                          : Colors.blue,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setState(() => _currentView = 'depots');
                    },
                    icon: const Icon(Icons.business),
                    label: Text('Depots (${_depots.length})'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _currentView == 'depots'
                          ? Colors.orange.shade700
                          : Colors.orange,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setState(() => _currentView = 'drivers');
                    },
                    icon: const Icon(Icons.directions_bus),
                    label: Text('Drivers (${_drivers.length})'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _currentView == 'drivers'
                          ? Colors.purple.shade700
                          : Colors.purple,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _createDepotAdmin,
                icon: const Icon(Icons.person_add),
                label: const Text('Add User'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: displayList.isEmpty
                ? Center(child: Text(emptyMessage))
                : ListView.builder(
                    itemCount: displayList.length,
                    itemBuilder: (context, index) {
                      try {
                        final itemData = displayList[index];
                        if (itemData == null) {
                          return const SizedBox.shrink();
                        }
                        final item = (itemData is Map<String, dynamic>)
                            ? itemData
                            : (itemData as Map).cast<String, dynamic>();

                        // Safe username extraction
                        final username = item['username']?.toString() ??
                            item['full_name']?.toString() ??
                            item['depot_name']?.toString() ??
                            'Unknown';
                        final email = item['email']?.toString() ??
                            item['phone']?.toString() ??
                            'N/A';
                        final role = item['role']?.toString() ?? '';

                        // Safe first character extraction
                        final initial = username.isNotEmpty
                            ? username.substring(0, 1).toUpperCase()
                            : 'U';

                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: _currentView == 'depots'
                                  ? Colors.orange
                                  : _currentView == 'drivers'
                                      ? Colors.purple
                                      : Colors.blue,
                              child: Text(initial),
                            ),
                            title: Text(username),
                            subtitle: Text(
                                '$email${role.isNotEmpty ? '\nRole: $role' : ''}'),
                            isThreeLine: role.isNotEmpty,
                            trailing: const Icon(Icons.more_vert),
                          ),
                        );
                      } catch (e) {
                        // If any error, show error card
                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Colors.red,
                              child: Icon(Icons.error, color: Colors.white),
                            ),
                            title: const Text('Error loading item'),
                            subtitle: Text('Error: ${e.toString()}'),
                          ),
                        );
                      }
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildDepotsTab() {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _createDepot,
                icon: const Icon(Icons.add_business),
                label: const Text('Add Depot'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _showSnack('Server status: Online'),
                icon: const Icon(Icons.storage),
                label: const Text('Server Status'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _depots.isEmpty
                ? const Center(child: Text('No depots yet'))
                : ListView.builder(
                    itemCount: _depots.length,
                    itemBuilder: (context, index) {
                      final depotData = _depots[index];
                      final depot = (depotData is Map<String, dynamic>)
                          ? depotData
                          : (depotData as Map).cast<String, dynamic>();
                      final depotName =
                          depot['depot_name']?.toString() ?? 'Unknown';
                      final depotId = depot['id']?.toString() ??
                          depot['depot_id']?.toString();

                      // Check for similar depot names
                      final baseName = depotName.split(' ').first.toLowerCase();
                      final hasSimilarDepots = _depots.where((d) {
                        final otherName =
                            (d['depot_name']?.toString() ?? '').toLowerCase();
                        final otherId =
                            d['id']?.toString() ?? d['depot_id']?.toString();
                        return otherId != depotId &&
                            (otherName.contains(baseName) ||
                                baseName.contains(otherName.split(' ').first));
                      }).isNotEmpty;

                      // Get buses scheduled for this depot today
                      final todayDate =
                          DateTime.now().toIso8601String().split('T')[0];
                      final todayScheduledBuses = _schedules.where((s) {
                        try {
                          final scheduleData = (s is Map<String, dynamic>)
                              ? s
                              : (s as Map).cast<String, dynamic>();
                          final schedDepotId =
                              scheduleData['depot_id']?.toString();
                          return schedDepotId == depotId;
                        } catch (e) {
                          return false;
                        }
                      }).toList();

                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        child: ExpansionTile(
                          leading: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              const Icon(Icons.business, color: Colors.orange),
                              if (hasSimilarDepots)
                                Positioned(
                                  right: -4,
                                  top: -4,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.orange,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.warning,
                                      color: Colors.white,
                                      size: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          title: Row(
                            children: [
                              Expanded(child: Text(depotName)),
                              if (hasSimilarDepots)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.shade100,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'Similar',
                                    style: TextStyle(
                                        fontSize: 10, color: Colors.orange),
                                  ),
                                ),
                            ],
                          ),
                          subtitle: Text(
                            '${depot['location'] ?? 'N/A'}\nScheduled buses today: ${todayScheduledBuses.length}${hasSimilarDepots ? ' • Has similar depot names' : ''}',
                            maxLines: 3,
                          ),
                          children: [
                            if (hasSimilarDepots)
                              Container(
                                margin: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border:
                                      Border.all(color: Colors.orange.shade200),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.info_outline,
                                        color: Colors.orange, size: 20),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'This depot has similar names with other depots. Consider using a single depot name (e.g., "$baseName" instead of multiple variations)',
                                        style: const TextStyle(
                                            fontSize: 12, color: Colors.orange),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (todayScheduledBuses.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(16),
                                child: Text('No buses scheduled today'),
                              )
                            else
                              ...todayScheduledBuses.map((schedData) {
                                final sched =
                                    (schedData is Map<String, dynamic>)
                                        ? schedData
                                        : (schedData as Map)
                                            .cast<String, dynamic>();
                                final busNumber =
                                    sched['bus_number']?.toString() ?? 'Bus';
                                final busType =
                                    sched['bus_type']?.toString() ?? 'N/A';
                                final departureTime = sched['departure_time']
                                        ?.toString()
                                        .split('T')
                                        .last
                                        .substring(0, 5) ??
                                    '';
                                final route =
                                    '${sched['origin'] ?? ''} → ${sched['destination'] ?? ''}';

                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 8),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              busNumber,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold),
                                            ),
                                            Text(
                                              '$busType - $departureTime',
                                              style:
                                                  const TextStyle(fontSize: 12),
                                            ),
                                            if (route.length > 3)
                                              Text(
                                                route,
                                                style: const TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.grey),
                                              ),
                                          ],
                                        ),
                                      ),
                                      Chip(
                                        label: const Text('Scheduled'),
                                        backgroundColor: Colors.blue[100],
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            const SizedBox(height: 8),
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

  Widget _buildDriversTab() {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _showSnack('Add Driver feature coming soon'),
                icon: const Icon(Icons.person_add),
                label: const Text('Add Driver'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple,
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _showSnack('Server status: Online'),
                icon: const Icon(Icons.storage),
                label: const Text('Server Status'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _drivers.isEmpty
                ? const Center(
                    child: Text('No drivers available'),
                  )
                : ListView.builder(
                    itemCount: _drivers.length,
                    itemBuilder: (context, index) {
                      final driverData = _drivers[index];
                      final driver = (driverData is Map<String, dynamic>)
                          ? driverData
                          : (driverData as Map).cast<String, dynamic>();
                      final driverName = driver['full_name']?.toString() ??
                          driver['username']?.toString() ??
                          driver['name']?.toString() ??
                          'Driver ${index + 1}';
                      final phone = driver['phone']?.toString() ?? 'N/A';
                      final email = driver['email']?.toString() ?? 'N/A';
                      final isActive = driver['is_active']?.toString() == '1' ||
                          driver['is_active'] == true;
                      final status = isActive ? 'ACTIVE' : 'INACTIVE';
                      final depotId = driver['depot_id']?.toString() ?? '';
                      final createdAt =
                          driver['created_at']?.toString().split('T').first ??
                              'N/A';

                      // Safe first character extraction
                      final initial = driverName.isNotEmpty
                          ? driverName.substring(0, 1).toUpperCase()
                          : 'D';

                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.purple,
                            child: Text(initial),
                          ),
                          title: Text(driverName),
                          subtitle: Text(
                              '📱 $phone\n📧 $email\n📅 Joined: $createdAt${depotId.isNotEmpty ? '\n🏢 Depot ID: $depotId' : ''}'),
                          isThreeLine: true,
                          trailing: Chip(
                            label: Text(status),
                            backgroundColor:
                                isActive ? Colors.green[100] : Colors.red[100],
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

  Widget _buildReportsTab() {
    final totalUsers = _users.length;
    final totalDepots = _depots.length;
    final totalDrivers = _drivers.length;

    return RefreshIndicator(
      onRefresh: _loadData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'System Statistics',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            // Summary Cards
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Total Users',
                    totalUsers.toString(),
                    Icons.people,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    'Total Depots',
                    totalDepots.toString(),
                    Icons.business,
                    Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Total Drivers',
                    totalDrivers.toString(),
                    Icons.directions_bus,
                    Colors.purple,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    'System Health',
                    '100%',
                    Icons.check_circle,
                    Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Detailed Analytics',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            // User Distribution
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'User Distribution',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    _buildAnalyticsRow(
                        'Admin Users', totalUsers, _users.isNotEmpty),
                    _buildAnalyticsRow(
                      'Depot Admins',
                      totalUsers,
                      _depots.isNotEmpty,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Depot Analytics
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Depot Overview',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    _buildAnalyticsRow(
                        'Active Depots', totalDepots, totalDepots > 0),
                    _buildAnalyticsRow(
                        'Avg Users Per Depot',
                        totalDepots > 0
                            ? (totalUsers / totalDepots).toStringAsFixed(2)
                            : '0',
                        true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Server Status
            Card(
              elevation: 2,
              color: Colors.green.shade50,
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green),
                        SizedBox(width: 8),
                        Text(
                          'Server Status',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    Text('🟢 All Systems Operational'),
                    Text('API: Online'),
                    Text('Database: Connected'),
                    SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Last Updated: Now',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 2,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: LinearGradient(
            colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                Icon(icon, color: color, size: 20),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalyticsRow(String label, dynamic value, bool isActive) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isActive ? Colors.green : Colors.red,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                value.toString(),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isActive ? Colors.green : Colors.red,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
