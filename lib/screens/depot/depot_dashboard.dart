import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_colors.dart';
import 'manage_buses_screen.dart';
import 'manage_drivers_screen.dart';
import 'manage_schedules_screen.dart';
import 'depot_profile_screen.dart';

class DepotDashboard extends StatefulWidget {
  const DepotDashboard({super.key});

  @override
  State<DepotDashboard> createState() => _DepotDashboardState();
}

class _DepotDashboardState extends State<DepotDashboard> {
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  void _loadStats() {
    setState(() {
      _stats = {
        'totalBuses': 45,
        'activeBuses': 38,
        'maintenanceBuses': 5,
        'offlineBuses': 2,
        'totalDrivers': 52,
        'onDutyDrivers': 38,
        'totalRoutes': 12,
        'todayTrips': 156,
        'completedTrips': 142,
        'ongoingTrips': 14,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Depot Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DepotProfileScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              authProvider.logout(context);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _loadStats();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeCard(user?.username ?? 'Depot Admin'),
              const SizedBox(height: 24),
              _buildQuickStats(),
              const SizedBox(height: 24),
              _buildManagementCards(),
              const SizedBox(height: 24),
              _buildRecentActivity(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeCard(String name) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [AppColors.primaryColor, AppColors.primaryColor.withOpacity(0.7)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(children: [
        const CircleAvatar(radius: 30, backgroundColor: Colors.white, child: Icon(Icons.person, size: 32, color: AppColors.primaryColor)),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Welcome Back,', style: TextStyle(color: Colors.white70, fontSize: 14)),
          Text(name, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          Text('Bangalore Central Depot', style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
        ])),
      ]),
    );
  }

  Widget _buildQuickStats() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Quick Stats', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.5,
        children: [
          _buildStatCard('Active Buses', '${_stats['activeBuses']}/${_stats['totalBuses']}', Icons.directions_bus, Colors.green),
          _buildStatCard('On Duty Drivers', '${_stats['onDutyDrivers']}/${_stats['totalDrivers']}', Icons.person, Colors.blue),
          _buildStatCard('Today\'s Trips', '${_stats['todayTrips']}', Icons.route, Colors.orange),
          _buildStatCard('Maintenance', '${_stats['maintenanceBuses']}', Icons.build, Colors.red),
        ],
      ),
    ]);
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(colors: [Colors.white, color.withOpacity(0.05)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(child: Text(title, style: TextStyle(color: Colors.grey.shade700, fontSize: 13, fontWeight: FontWeight.w500))),
            Icon(icon, color: color, size: 24),
          ]),
          Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
        ]),
      ),
    );
  }

  Widget _buildManagementCards() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Manage', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      _buildManagementCard('Manage Buses', 'View and manage all buses in your depot', Icons.directions_bus, Colors.blue, () {
        Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageBusesScreen()));
      }),
      const SizedBox(height: 12),
      _buildManagementCard('Manage Drivers', 'View and assign drivers to routes', Icons.people, Colors.green, () {
        Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageDriversScreen()));
      }),
      const SizedBox(height: 12),
      _buildManagementCard('Manage Schedules', 'Create and update bus schedules', Icons.schedule, Colors.orange, () {
        Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageSchedulesScreen()));
      }),
    ]);
  }

  Widget _buildManagementCard(String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 28)),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(subtitle, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
            ])),
            const Icon(Icons.arrow_forward_ios, size: 16),
          ]),
        ),
      ),
    );
  }

  Widget _buildRecentActivity() {
    final activities = [
      {'title': 'Bus KA-01-AB-1234 maintenance completed', 'time': '2 hours ago', 'icon': Icons.check_circle, 'color': Colors.green},
      {'title': 'Driver Rajesh assigned to Route BLR-HSR-001', 'time': '4 hours ago', 'icon': Icons.assignment, 'color': Colors.blue},
      {'title': 'New schedule created for Route BLR-KLG-002', 'time': '5 hours ago', 'icon': Icons.schedule, 'color': Colors.orange},
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Recent Activity', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      Card(
        elevation: 2,
        child: ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: activities.length,
          separatorBuilder: (context, index) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final activity = activities[index];
            return ListTile(
              leading: Icon(activity['icon'] as IconData, color: activity['color'] as Color),
              title: Text(activity['title'] as String, style: const TextStyle(fontSize: 14)),
              subtitle: Text(activity['time'] as String, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            );
          },
        ),
      ),
    ]);
  }
  }
