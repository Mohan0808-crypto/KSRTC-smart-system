import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/location_provider.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import 'driver_profile_screen.dart';

class DriverDashboard extends StatefulWidget {
  const DriverDashboard({super.key});

  @override
  State<DriverDashboard> createState() => _DriverDashboardState();
}

class _DriverDashboardState extends State<DriverDashboard> {
  List<Map<String, dynamic>> _schedules = [];
  List<String> _availableLocations = [];
  bool _isLoading = true;
  String? _error;
  int? _activeScheduleId;
  bool _isStartingTrip = false;
  bool _isEndingTrip = false;
  bool _isUpdatingRoute = false;
  bool _isUpdatingStatus = false;
  bool _isUpdatingPassengers = false;
  Timer? _locationTimer;
  int _selectedIndex = 0;
  int? _statusFormScheduleId;
  String? _selectedOrigin;
  String? _selectedDestination;
  String? _selectedNextStop;
  double _crowdLevel = 0;
  int _passengerCount = 0;

  @override
  void initState() {
    super.initState();
    _loadSchedules();
    _loadAvailableLocations();
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadSchedules() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await ApiService.get(
        '/schedules/my-today',
        requiresAuth: true,
      );
      if (response['success'] == true) {
        final data = response['data'];
        final List<dynamic> raw = data is List ? data : (data['schedules'] ?? []);
        final schedules = raw.map((e) => Map<String, dynamic>.from(e)).toList();

        // Find any currently active trip
        int? active;
        Map<String, dynamic>? activeSchedule;
        for (final s in schedules) {
          if (s['status'] == 'IN_PROGRESS') {
            active = s['schedule_id'] ?? s['id'];
            activeSchedule = s;
            break;
          }
        }

        final mergedLocations = <String>{..._availableLocations};
        for (final s in schedules) {
          final origin = (s['origin'] ?? '').toString().trim();
          final destination = (s['destination'] ?? '').toString().trim();
          if (origin.isNotEmpty) mergedLocations.add(origin);
          if (destination.isNotEmpty) mergedLocations.add(destination);
        }

        String? selectedOrigin = _selectedOrigin;
        String? selectedDestination = _selectedDestination;
        String? selectedNextStop = _selectedNextStop;
        double crowdLevel = _crowdLevel;
        int passengerCount = _passengerCount;
        int? statusFormScheduleId = _statusFormScheduleId;

        if (activeSchedule != null) {
          final sid = activeSchedule['schedule_id'] ?? activeSchedule['id'];
          if (sid != _statusFormScheduleId) {
            final origin = (activeSchedule['origin'] ?? '').toString().trim();
            final destination = (activeSchedule['destination'] ?? '').toString().trim();
            selectedOrigin = origin.isNotEmpty ? origin : null;
            selectedDestination = destination.isNotEmpty ? destination : null;
            final nextStopValue = (activeSchedule['next_stop'] ?? destination)
                .toString()
                .trim();
            selectedNextStop = nextStopValue.isNotEmpty ? nextStopValue : null;
            final crowd = double.tryParse('${activeSchedule['crowd_level'] ?? 0}') ?? 0;
            crowdLevel = crowd.clamp(0, 100).toDouble();
            passengerCount = int.tryParse('${activeSchedule['passenger_count'] ?? 0}') ?? 0;
            if (passengerCount < 0) passengerCount = 0;
            statusFormScheduleId = sid;
          }
        } else {
          statusFormScheduleId = null;
        }

        if (mounted) {
          setState(() {
            _schedules = schedules;
            _activeScheduleId = active;
            _availableLocations = mergedLocations.toList()..sort();
            _selectedOrigin = selectedOrigin;
            _selectedDestination = selectedDestination;
            _selectedNextStop = selectedNextStop;
            _crowdLevel = crowdLevel;
            _passengerCount = passengerCount;
            _statusFormScheduleId = statusFormScheduleId;
            _isLoading = false;
          });

          if (active != null) {
            _startLocationStream(active);
          }
        }
      } else {
        if (mounted) {
          setState(() {
            _error = response['error'] ?? 'Failed to load schedule';
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadAvailableLocations() async {
    try {
      final response = await ApiService.get(
        '/schedules/locations/available',
        requiresAuth: true,
      );
      if (response['success'] == true && mounted) {
        final raw = response['data'];
        final items = raw is List ? raw : const [];
        final locations = items
            .map((e) {
              if (e is Map<String, dynamic>) {
                return (e['location'] ?? '').toString().trim();
              }
              return e.toString().trim();
            })
            .where((e) => e.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
        setState(() => _availableLocations = locations);
      }
    } catch (_) {
      // Silent - dropdown can still work with schedule-based locations.
    }
  }

  Map<String, dynamic> _getActiveSchedule() {
    return _schedules.firstWhere(
      (s) =>
          (s['schedule_id'] ?? s['id']) == _activeScheduleId ||
          s['status'] == 'IN_PROGRESS',
      orElse: () => <String, dynamic>{},
    );
  }

  String _resolveBusNumber(Map<String, dynamic> schedule) {
    return (schedule['bus_number'] ?? schedule['number_plate'] ?? '')
        .toString()
        .trim();
  }

  Future<void> _applyRoutePlan(Map<String, dynamic> active) async {
    if (_activeScheduleId == null || _isUpdatingRoute) return;
    final origin = (_selectedOrigin ?? '').trim();
    final destination = (_selectedDestination ?? '').trim();

    if (origin.isEmpty || destination.isEmpty) {
      _showError('Please select both origin and destination');
      return;
    }

    setState(() => _isUpdatingRoute = true);
    try {
      final response = await ApiService.post(
        '/schedules/${_activeScheduleId!}/route-plan',
        {
          'origin': origin,
          'destination': destination,
          'route_mode': (active['bus_type'] ?? 'NORMAL').toString().toUpperCase(),
        },
        requiresAuth: true,
      );

      if (response['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Bus route details updated successfully.'),
              backgroundColor: Colors.green,
            ),
          );
        }
        await _loadSchedules();
      } else {
        _showError(response['error'] ?? 'Failed to update route details');
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isUpdatingRoute = false);
    }
  }

  Future<void> _updateStatus(Map<String, dynamic> active) async {
    if (_isUpdatingStatus) return;
    final busNo = _resolveBusNumber(active);
    if (busNo.isEmpty) {
      _showError('Bus number not found for active trip');
      return;
    }

    final nextStop = (_selectedNextStop ?? '').trim();
    setState(() => _isUpdatingStatus = true);
    try {
      final response = await ApiService.post(
        '/location/updateStatus',
        {
          'bus_no': busNo,
          'crowd_level': _crowdLevel.round(),
          'next_stop': nextStop,
        },
        requiresAuth: true,
      );

      if (response['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Crowd level and next stop updated.'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        _showError(response['error'] ?? 'Failed to update live status');
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isUpdatingStatus = false);
    }
  }

  Future<void> _changePassengerCount(Map<String, dynamic> active, int delta) async {
    if (_isUpdatingPassengers) return;
    final busNo = _resolveBusNumber(active);
    if (busNo.isEmpty) {
      _showError('Bus number not found for active trip');
      return;
    }

    final nextCount = (_passengerCount + delta) < 0 ? 0 : (_passengerCount + delta);
    setState(() => _isUpdatingPassengers = true);
    try {
      final response = await ApiService.post(
        '/location/updatePassengers',
        {
          'bus_no': busNo,
          'passenger_count': nextCount,
        },
        requiresAuth: true,
      );

      if (response['success'] == true) {
        if (mounted) {
          setState(() => _passengerCount = nextCount);
        }
      } else {
        _showError(response['error'] ?? 'Failed to update passengers');
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isUpdatingPassengers = false);
    }
  }

  Future<void> _startTrip(int scheduleId) async {
    if (_isStartingTrip) return;
    setState(() => _isStartingTrip = true);
    try {
      final response = await ApiService.post(
        '/schedules/$scheduleId/start',
        {},
        requiresAuth: true,
      );
      if (response['success'] == true) {
        setState(() => _activeScheduleId = scheduleId);
        _startLocationStream(scheduleId);
        await _loadSchedules();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Trip started! GPS tracking active.'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        _showError(response['error'] ?? 'Failed to start trip');
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isStartingTrip = false);
    }
  }

  Future<void> _endTrip(int scheduleId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('End Trip'),
        content: const Text('Are you sure you want to end this trip?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('End Trip'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    if (_isEndingTrip) return;
    setState(() => _isEndingTrip = true);
    try {
      final response = await ApiService.post(
        '/schedules/$scheduleId/end',
        {},
        requiresAuth: true,
      );
      if (response['success'] == true) {
        _locationTimer?.cancel();
        _locationTimer = null;
        setState(() => _activeScheduleId = null);
        await _loadSchedules();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Trip completed successfully.'),
              backgroundColor: Colors.blue,
            ),
          );
        }
      } else {
        _showError(response['error'] ?? 'Failed to end trip');
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isEndingTrip = false);
    }
  }

  void _startLocationStream(int scheduleId) {
    _locationTimer?.cancel();
    _locationTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _sendLocation(scheduleId);
    });
  }

  Future<void> _sendLocation(int scheduleId) async {
    try {
      final locationProvider =
          Provider.of<LocationProvider>(context, listen: false);
      await locationProvider.getCurrentLocation();
      final lat = locationProvider.currentLatitude;
      final lng = locationProvider.currentLongitude;
      if (lat == null || lng == null) return;

      // Resolve bus number from the active schedule so the backend can
      // identify which bus to update even if busNumber lookup fails.
      final activeSchedule = _schedules.firstWhere(
        (s) => (s['schedule_id'] ?? s['id']) == scheduleId,
        orElse: () => <String, dynamic>{},
      );
      final busNumber = (activeSchedule['bus_number'] ??
              activeSchedule['number_plate'] ??
              '')
          .toString()
          .trim();

      final payload = <String, dynamic>{
        'latitude': lat,
        'longitude': lng,
        'schedule_id': scheduleId,
      };
      if (busNumber.isNotEmpty) payload['busNumber'] = busNumber;

      await ApiService.post('/location/updateLocation', payload,
          requiresAuth: true);
    } catch (_) {
      // Silent – location errors should not disrupt the UI
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Future<void> _logout() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    _locationTimer?.cancel();
    await authProvider.logout(context);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        elevation: 0,
        automaticallyImplyLeading: false,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primaryColor, AppColors.secondaryColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: const Text(
          'Driver Dashboard',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadSchedules,
            tooltip: 'Refresh',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onSelected: (value) {
              if (value == 'profile') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const DriverProfileScreen(),
                  ),
                );
              } else if (value == 'logout') {
                _logout();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person_outline),
                    SizedBox(width: 8),
                    Text('My Profile'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Logout', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _selectedIndex == 0 ? _buildScheduleTab(user) : _buildStatusTab(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (i) => setState(() => _selectedIndex = i),
        selectedItemColor: AppColors.primaryColor,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.schedule),
            label: 'Today\'s Trips',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.directions_bus),
            label: 'Trip Status',
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleTab(dynamic user) {
    return Column(
      children: [
        // Driver info card
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.primaryColor.withOpacity(0.1),
                AppColors.secondaryColor.withOpacity(0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primaryColor.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primaryColor,
                child: Text(
                  (user?.username ?? 'D')[0].toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.username ?? 'Driver',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Driver · KSRTC',
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (_activeScheduleId != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, color: Colors.white, size: 8),
                      SizedBox(width: 4),
                      Text(
                        'ON TRIP',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        // Schedule list
        Expanded(child: _buildScheduleList()),
      ],
    );
  }

  Widget _buildScheduleList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadSchedules,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_schedules.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.event_busy, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 12),
            Text(
              'No trips scheduled for today',
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSchedules,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _schedules.length,
        itemBuilder: (ctx, i) => _buildTripCard(_schedules[i]),
      ),
    );
  }

  Widget _buildTripCard(Map<String, dynamic> schedule) {
    final scheduleId = schedule['schedule_id'] ?? schedule['id'];
    final status = (schedule['status'] ?? 'ASSIGNED').toString().toUpperCase();
    final origin = schedule['origin'] ?? '';
    final destination = schedule['destination'] ?? '';
    final departure = schedule['departure_time'] ?? '';
    final arrival = schedule['arrival_time'] ?? '';
    final busNumber = schedule['bus_number'] ?? schedule['bus_id']?.toString() ?? '';
    final busType = (schedule['bus_type'] ?? '').toString().toUpperCase();
    final isActive = scheduleId == _activeScheduleId || status == 'IN_PROGRESS';
    final isCompleted = status == 'COMPLETED';

    Color statusColor;
    switch (status) {
      case 'IN_PROGRESS':
        statusColor = Colors.green;
        break;
      case 'COMPLETED':
        statusColor = Colors.grey;
        break;
      default:
        statusColor = AppColors.primaryColor;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: isActive ? 4 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isActive
            ? BorderSide(color: Colors.green, width: 2)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$origin → $destination',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    status.replaceAll('_', ' '),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Time and bus info
            Row(
              children: [
                const Icon(Icons.access_time, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Text(
                  '$departure – $arrival',
                  style: TextStyle(color: Colors.grey[700], fontSize: 13),
                ),
                const SizedBox(width: 16),
                const Icon(Icons.directions_bus, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Text(
                  busNumber.isNotEmpty ? busNumber : 'Bus assigned',
                  style: TextStyle(color: Colors.grey[700], fontSize: 13),
                ),
                if (busType.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: busType == 'EXPRESS'
                          ? Colors.orange.withOpacity(0.15)
                          : Colors.blue.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      busType,
                      style: TextStyle(
                        color: busType == 'EXPRESS'
                            ? Colors.orange[800]
                            : Colors.blue[800],
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),

            // Action button
            if (!isCompleted) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: isActive
                    ? ElevatedButton.icon(
                        onPressed: _isEndingTrip
                            ? null
                            : () => _endTrip(scheduleId),
                        icon: _isEndingTrip
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.stop_circle_outlined),
                        label: const Text('End Trip'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      )
                    : ElevatedButton.icon(
                        onPressed: (_isStartingTrip || _activeScheduleId != null)
                            ? null
                            : () => _startTrip(scheduleId),
                        icon: _isStartingTrip
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.play_circle_outline),
                        label: const Text('Start Trip'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
              ),
            ],

            if (isCompleted)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle,
                        color: Colors.green, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      'Trip completed',
                      style: TextStyle(color: Colors.green[700], fontSize: 13),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusTab() {
    if (_activeScheduleId == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.directions_bus_outlined,
                size: 72, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No active trip',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700]),
            ),
            const SizedBox(height: 8),
            Text(
              'Start a trip from Today\'s Trips tab to see live status.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    final active = _getActiveSchedule();
    final statusLocations = <String>{
      ..._availableLocations,
      (active['origin'] ?? '').toString().trim(),
      (active['destination'] ?? '').toString().trim(),
      (active['next_stop'] ?? '').toString().trim(),
      (_selectedOrigin ?? '').trim(),
      (_selectedDestination ?? '').trim(),
      (_selectedNextStop ?? '').trim(),
    }..removeWhere((e) => e.isEmpty);
    final locationItems = statusLocations.toList()..sort();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Live tracking card
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 3,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.gps_fixed, color: Colors.green),
                      const SizedBox(width: 8),
                      const Text(
                        'Live GPS Tracking Active',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Location is being sent to the server every 5 seconds.',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          if (active.isNotEmpty) ...[
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Current Trip',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const Divider(height: 20),
                    _infoRow(Icons.route, 'Route',
                        '${_selectedOrigin ?? active['origin'] ?? ''} → ${_selectedDestination ?? active['destination'] ?? ''}'),
                    _infoRow(Icons.access_time, 'Departure',
                        active['departure_time'] ?? '-'),
                    _infoRow(Icons.access_time_filled, 'Arrival',
                        active['arrival_time'] ?? '-'),
                    _infoRow(Icons.directions_bus, 'Bus',
                        active['bus_number'] ?? '-'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Update Bus Details',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: locationItems.contains(_selectedOrigin)
                          ? _selectedOrigin
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Route Origin',
                        border: OutlineInputBorder(),
                      ),
                        items: locationItems
                          .map(
                            (loc) => DropdownMenuItem(
                              value: loc,
                              child: Text(loc),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() {
                        _selectedOrigin = v;
                        _selectedNextStop ??= v;
                      }),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: locationItems.contains(_selectedDestination)
                          ? _selectedDestination
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Route Destination',
                        border: OutlineInputBorder(),
                      ),
                        items: locationItems
                          .map(
                            (loc) => DropdownMenuItem(
                              value: loc,
                              child: Text(loc),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() {
                        _selectedDestination = v;
                        _selectedNextStop ??= v;
                      }),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isUpdatingRoute
                            ? null
                            : () => _applyRoutePlan(active),
                        icon: _isUpdatingRoute
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.route),
                        label: const Text('Update Route Details'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryColor,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Crowd Level',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text('${_crowdLevel.round()}%'),
                      ],
                    ),
                    Slider(
                      value: _crowdLevel,
                      min: 0,
                      max: 100,
                      divisions: 20,
                      activeColor: AppColors.primaryColor,
                      onChanged: (v) => setState(() => _crowdLevel = v),
                    ),
                    DropdownButtonFormField<String>(
                      value: locationItems.contains(_selectedNextStop)
                          ? _selectedNextStop
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Next Stop',
                        border: OutlineInputBorder(),
                      ),
                        items: locationItems
                          .map(
                            (loc) => DropdownMenuItem(
                              value: loc,
                              child: Text(loc),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _selectedNextStop = v),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isUpdatingStatus
                            ? null
                            : () => _updateStatus(active),
                        icon: _isUpdatingStatus
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.sync),
                        label: const Text('Update Crowd & Next Stop'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const Divider(height: 24),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Passengers in Bus',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        IconButton(
                          onPressed: _isUpdatingPassengers
                              ? null
                              : () => _changePassengerCount(active, -1),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Container(
                          width: 44,
                          alignment: Alignment.center,
                          child: Text(
                            '$_passengerCount',
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                        IconButton(
                          onPressed: _isUpdatingPassengers
                              ? null
                              : () => _changePassengerCount(active, 1),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isEndingTrip
                    ? null
                    : () => _endTrip(_activeScheduleId!),
                icon: const Icon(Icons.stop_circle_outlined),
                label: const Text('End Trip'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primaryColor),
          const SizedBox(width: 8),
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w600)),
          Expanded(
            child: Text(value, style: TextStyle(color: Colors.grey[700])),
          ),
        ],
      ),
    );
  }
}

