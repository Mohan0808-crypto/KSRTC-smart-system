# 📱 Frontend Implementation Guide

## Driver Dashboard Implementation

### 1. Load Driver's Assigned Trips

**File:** `lib/screens/driver/driver_dashboard.dart`

```dart
class DriverDashboardState extends State<DriverDashboard> {
  List<DriverTrip> todayTrips = [];
  DriverTrip? activeTrip;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadMyTrips();
  }

  Future<void> _loadMyTrips() async {
    setState(() => isLoading = true);
    try {
      final today = DateTime.now().toIso8601String().split('T')[0];
      final result = await ApiService.get(
        '/api/trips/driver/my-trips?date=$today',
        requiresAuth: true,
      );

      if (result['success'] == true) {
        final trips = (result['data'] as List)
            .map((t) => DriverTrip.fromJson(t))
            .toList();
        
        setState(() {
          todayTrips = trips;
          // Find active trip
          activeTrip = trips.firstWhereOrNull(
            (t) => t.tripStatus == 'ACTIVE'
          );
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading trips: $e')),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (todayTrips.isEmpty) {
      return const Scaffold(
        body: Center(
          child: Text('No trips assigned for today'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Trips Today'),
        elevation: 0,
      ),
      body: ListView.builder(
        itemCount: todayTrips.length,
        padding: const EdgeInsets.all(16),
        itemBuilder: (context, index) => _buildTripCard(todayTrips[index]),
      ),
    );
  }

  Widget _buildTripCard(DriverTrip trip) {
    final statusColor = _getStatusColor(trip.tripStatus);
    final canStart = _canStartTrip(trip);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Route info
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trip.route,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${trip.departure} - ${trip.arrival}',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    trip.tripStatus,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Bus info
            Row(
              children: [
                Icon(Icons.directions_bus, size: 20, color: Colors.grey[600]),
                const SizedBox(width: 8),
                Text(trip.bus),
              ],
            ),
            const SizedBox(height: 12),
            // Crowd level (if active)
            if (trip.tripStatus == 'ACTIVE') ...[
              Text('Crowd Level: ${trip.crowdLevel}%'),
              const SizedBox(height: 8),
              Slider(
                value: trip.crowdLevel.toDouble(),
                min: 0,
                max: 100,
                divisions: 10,
                label: '${trip.crowdLevel}%',
                onChanged: (value) {
                  _updateCrowdLevel(trip.tripId!, value.toInt());
                },
              ),
              const SizedBox(height: 12),
            ],
            // Action buttons
            Row(
              children: [
                if (trip.tripStatus != 'ACTIVE' && canStart)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _startTrip(trip),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Start Trip'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                      ),
                    ),
                  ),
                if (trip.tripStatus == 'ACTIVE')
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _endTrip(trip),
                      icon: const Icon(Icons.stop),
                      label: const Text('End Trip'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                    ),
                  ),
                if (trip.tripStatus != 'ACTIVE' && !canStart)
                  Expanded(
                    child: ElevatedButton(
                      onPressed: null,
                      child: Text(
                        'Available at ${_getAvailableTime(trip.departure)}',
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _startTrip(DriverTrip trip) async {
    try {
      final result = await ApiService.post(
        '/api/trips/start',
        {
          'trip_assignment_id': trip.assignmentId,
          'schedule_id': trip.scheduleId,
          'driver_id': trip.driverId,
          'bus_id': trip.busId,
        },
        requiresAuth: true,
      );

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Trip started! GPS enabled.'),
            backgroundColor: Colors.green,
          ),
        );
        _loadMyTrips();
        // Start GPS polling
        _startGpsPolling();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error starting trip: $e')),
      );
    }
  }

  Future<void> _updateCrowdLevel(int tripId, int level) async {
    try {
      await ApiService.put(
        '/api/trips/$tripId/update',
        {
          'crowd_level': level,
          'delay_minutes': 0,
        },
        requiresAuth: true,
      );
    } catch (e) {
      print('Error updating crowd: $e');
    }
  }

  Future<void> _endTrip(DriverTrip trip) async {
    try {
      final result = await ApiService.post(
        '/api/trips/${trip.tripId}/end',
        {},
        requiresAuth: true,
      );

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Trip completed!'),
            backgroundColor: Colors.green,
          ),
        );
        _loadMyTrips();
        // Stop GPS polling
        _stopGpsPolling();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error ending trip: $e')),
      );
    }
  }

  Future<void> _startGpsPolling() async {
    // Implement GPS polling here
    // Call _updateGpsLocation() every 5-10 seconds
  }

  void _stopGpsPolling() {
    // Cancel GPS polling
  }

  bool _canStartTrip(DriverTrip trip) {
    if (trip.tripStatus == 'ACTIVE' || trip.tripStatus == 'COMPLETED') {
      return false;
    }

    final now = DateTime.now();
    final depTime = _parseTime(trip.departure);
    final minutesUntil = depTime.difference(now).inMinutes;

    // Can start from 10 min before to 30 min after scheduled time
    return minutesUntil >= -10 && minutesUntil <= 10;
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'ACTIVE':
        return Colors.green;
      case 'READY':
        return Colors.blue;
      case 'COMPLETED':
        return Colors.grey;
      default:
        return Colors.orange;
    }
  }

  String _getAvailableTime(String departure) {
    final time = _parseTime(departure);
    final twoHoursBefore = time.subtract(const Duration(hours: 2));
    return '${twoHoursBefore.hour.toString().padLeft(2, '0')}:${twoHoursBefore.minute.toString().padLeft(2, '0')}';
  }

  DateTime _parseTime(String timeStr) {
    final parts = timeStr.split(':');
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, int.parse(parts[0]), int.parse(parts[1]));
  }
}
```

### 2. DriverTrip Model

**File:** `lib/models/driver_trip.dart`

```dart
class DriverTrip {
  final int assignmentId;
  final int scheduleId;
  final int driverId;
  final int busId;
  final int depotId;
  final String route;
  final String departure;
  final String arrival;
  final String bus;
  final String busNumber;
  final String numberPlate;
  final String busType;
  final int capacity;
  final String depotName;
  final String tripStatus;  // UPCOMING, READY, ACTIVE, COMPLETED
  final int? tripId;
  final int crowdLevel;
  final double? currentLat;
  final double? currentLng;

  DriverTrip({
    required this.assignmentId,
    required this.scheduleId,
    required this.driverId,
    required this.busId,
    required this.depotId,
    required this.route,
    required this.departure,
    required this.arrival,
    required this.bus,
    required this.busNumber,
    required this.numberPlate,
    required this.busType,
    required this.capacity,
    required this.depotName,
    required this.tripStatus,
    this.tripId,
    this.crowdLevel = 0,
    this.currentLat,
    this.currentLng,
  });

  factory DriverTrip.fromJson(Map<String, dynamic> json) {
    return DriverTrip(
      assignmentId: json['assignment_id'] ?? 0,
      scheduleId: json['schedule_id'] ?? 0,
      driverId: json['driver_id'] ?? 0,
      busId: json['bus_id'] ?? 0,
      depotId: json['depot_id'] ?? 0,
      route: '${json['origin'] ?? ''} → ${json['destination'] ?? ''}',
      departure: json['departure_time'] ?? '',
      arrival: json['arrival_time'] ?? '',
      bus: json['bus_number'] ?? '',
      busNumber: json['bus_number'] ?? '',
      numberPlate: json['number_plate'] ?? '',
      busType: json['bus_type'] ?? '',
      capacity: json['capacity'] ?? 0,
      depotName: json['depot_name'] ?? '',
      tripStatus: json['trip_status'] ?? 'UPCOMING',
      tripId: json['trip_id'],
      crowdLevel: json['crowd_level'] ?? 0,
      currentLat: _safeParseDouble(json['current_lat']),
      currentLng: _safeParseDouble(json['current_lng']),
    );
  }

  static double? _safeParseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
```

---

## User Tracking Implementation

### 1. Track Live Bus Screen

**File:** `lib/screens/user/track_live_bus_screen.dart`

```dart
class TrackLiveBusScreen extends StatefulWidget {
  const TrackLiveBusScreen({super.key});

  @override
  State<TrackLiveBusScreen> createState() => _TrackLiveBusScreenState();
}

class _TrackLiveBusScreenState extends State<TrackLiveBusScreen> {
  List<ActiveTrip> activeBuses = [];
  ActiveTrip? selectedTrip;
  GoogleMapController? mapController;
  bool isLoading = false;
  late WebSocketChannel _wsChannel;

  @override
  void initState() {
    super.initState();
    _loadActiveBuses();
    _setupWebSocket();
  }

  Future<void> _loadActiveBuses() async {
    setState(() => isLoading = true);
    try {
      final result = await ApiService.get(
        '/api/trips/active/all',
        requiresAuth: true,
      );

      if (result['success'] == true) {
        final buses = (result['data'] as List)
            .map((b) => ActiveTrip.fromJson(b))
            .toList();
        
        setState(() {
          activeBuses = buses;
          if (buses.isNotEmpty) {
            selectedTrip = buses.first;
          }
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading buses: $e')),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _setupWebSocket() {
    // Connect to WebSocket for real-time updates
    // Implementation depends on your WebSocket setup
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Track Live Bus'),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Map view
          Expanded(
            flex: 2,
            child: selectedTrip != null
                ? _buildMapView(selectedTrip!)
                : const Center(
                    child: Text('No active buses'),
                  ),
          ),
          // Bus info panel
          Expanded(
            flex: 1,
            child: selectedTrip != null
                ? _buildBusInfoPanel(selectedTrip!)
                : const SizedBox(),
          ),
          // Bus list
          if (activeBuses.length > 1)
            SizedBox(
              height: 120,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: activeBuses.length,
                padding: const EdgeInsets.all(8),
                itemBuilder: (context, index) =>
                    _buildBusListItem(activeBuses[index], index),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMapView(ActiveTrip trip) {
    return GoogleMap(
      onMapCreated: (controller) {
        mapController = controller;
        if (trip.currentLat != null && trip.currentLng != null) {
          mapController?.animateCamera(
            CameraUpdate.newLatLng(
              LatLng(trip.currentLat!, trip.currentLng!),
            ),
          );
        }
      },
      initialCameraPosition: CameraPosition(
        target: trip.currentLat != null && trip.currentLng != null
            ? LatLng(trip.currentLat!, trip.currentLng!)
            : const LatLng(12.9716, 77.5946),
        zoom: 15,
      ),
      markers: {
        Marker(
          markerId: MarkerId(trip.id.toString()),
          position: LatLng(trip.currentLat ?? 12.9716, trip.currentLng ?? 77.5946),
          infoWindow: InfoWindow(
            title: trip.busNumber,
            snippet: '${trip.origin} → ${trip.destination}',
          ),
        ),
      },
    );
  }

  Widget _buildBusInfoPanel(ActiveTrip trip) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.grey[100],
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
                    trip.busNumber,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text('${trip.origin} → ${trip.destination}'),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _getCrowdColor(trip.crowdLevel),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Crowd: ${trip.crowdLevel}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('Speed: ${trip.currentSpeedKmph?.toStringAsFixed(1) ?? '0'} km/h'),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBusListItem(ActiveTrip trip, int index) {
    final isSelected = selectedTrip?.id == trip.id;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedTrip = trip;
        });
      },
      child: Card(
        color: isSelected ? Colors.blue[100] : Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                trip.busNumber,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text('${trip.crowdLevel}%', style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  Color _getCrowdColor(int crowd) {
    if (crowd < 30) return Colors.green;
    if (crowd < 70) return Colors.orange;
    return Colors.red;
  }

  @override
  void dispose() {
    mapController?.dispose();
    super.dispose();
  }
}
```

### 2. ActiveTrip Model

**File:** `lib/models/active_trip.dart`

```dart
class ActiveTrip {
  final int id;
  final int scheduleId;
  final int driverId;
  final int busId;
  final String departure;
  final String arrival;
  final String origin;
  final String destination;
  final double distance;
  final String busNumber;
  final String numberPlate;
  final String busType;
  final String driverName;
  final double? currentLat;
  final double? currentLng;
  final double? currentSpeedKmph;
  final int crowdLevel;
  final int delayMinutes;
  final DateTime actualStartTime;
  final String status;

  ActiveTrip({
    required this.id,
    required this.scheduleId,
    required this.driverId,
    required this.busId,
    required this.departure,
    required this.arrival,
    required this.origin,
    required this.destination,
    required this.distance,
    required this.busNumber,
    required this.numberPlate,
    required this.busType,
    required this.driverName,
    this.currentLat,
    this.currentLng,
    this.currentSpeedKmph,
    this.crowdLevel = 0,
    this.delayMinutes = 0,
    required this.actualStartTime,
    this.status = 'STARTED',
  });

  factory ActiveTrip.fromJson(Map<String, dynamic> json) {
    return ActiveTrip(
      id: json['id'] ?? 0,
      scheduleId: json['schedule_id'] ?? 0,
      driverId: json['driver_id'] ?? 0,
      busId: json['bus_id'] ?? 0,
      departure: json['departure_time'] ?? '',
      arrival: json['arrival_time'] ?? '',
      origin: json['origin'] ?? '',
      destination: json['destination'] ?? '',
      distance: _safeParseDouble(json['distance']) ?? 0.0,
      busNumber: json['bus_number'] ?? '',
      numberPlate: json['number_plate'] ?? '',
      busType: json['bus_type'] ?? '',
      driverName: json['driver_name'] ?? '',
      currentLat: _safeParseDouble(json['current_lat']),
      currentLng: _safeParseDouble(json['current_lng']),
      currentSpeedKmph: _safeParseDouble(json['current_speed_kmph']),
      crowdLevel: json['crowd_level'] ?? 0,
      delayMinutes: json['delay_minutes'] ?? 0,
      actualStartTime: DateTime.tryParse(json['actual_start_time'] ?? '') ?? DateTime.now(),
      status: json['status'] ?? 'STARTED',
    );
  }

  static double? _safeParseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
```

---

## Depot Dashboard Implementation

**File:** `lib/screens/depot_admin/depot_assignments.dart`

```dart
class DepotAssignmentsScreen extends StatefulWidget {
  final int depotId;

  const DepotAssignmentsScreen({
    super.key,
    required this.depotId,
  });

  @override
  State<DepotAssignmentsScreen> createState() => _DepotAssignmentsScreenState();
}

class _DepotAssignmentsScreenState extends State<DepotAssignmentsScreen> {
  List<AssignmentWithTrip> assignments = [];
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadAssignments();
  }

  Future<void> _loadAssignments() async {
    setState(() => isLoading = true);
    try {
      final today = DateTime.now().toIso8601String().split('T')[0];
      final result = await ApiService.get(
        '/api/trip-assignments/depot/${widget.depotId}?date=$today',
        requiresAuth: true,
      );

      if (result['success'] == true) {
        final data = (result['data'] as List)
            .map((a) => AssignmentWithTrip.fromJson(a))
            .toList();
        
        setState(() => assignments = data);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading assignments: $e')),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Today\'s Assignments'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAssignments,
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: assignments.length,
              padding: const EdgeInsets.all(8),
              itemBuilder: (context, index) =>
                  _buildAssignmentCard(assignments[index]),
            ),
    );
  }

  Widget _buildAssignmentCard(AssignmentWithTrip assignment) {
    final tripColor = assignment.tripStatus == 'ACTIVE'
        ? Colors.green
        : assignment.tripStatus == 'COMPLETED'
            ? Colors.grey
            : Colors.orange;

    return Card(
      margin: const EdgeInsets.all(8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Route and status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${assignment.origin} → ${assignment.destination}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${assignment.departureTime} - ${assignment.arrivalTime}',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: tripColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    assignment.tripStatus ?? 'ASSIGNED',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Driver and Bus
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Driver: ${assignment.driverName}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      Text(
                        'Bus: ${assignment.busNumber} (${assignment.numberPlate})',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                if (assignment.tripStatus == 'ACTIVE')
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue[100],
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Crowd: ${assignment.crowdLevel}%',
                      style: TextStyle(
                        color: Colors.blue[900],
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
```

### Depot Assignment Model

**File:** `lib/models/assignment_with_trip.dart`

```dart
class AssignmentWithTrip {
  final int assignmentId;
  final String origin;
  final String destination;
  final String departureTime;
  final String arrivalTime;
  final String driverName;
  final String busNumber;
  final String numberPlate;
  final int crowdLevel;
  final String? tripStatus;

  AssignmentWithTrip({
    required this.assignmentId,
    required this.origin,
    required this.destination,
    required this.departureTime,
    required this.arrivalTime,
    required this.driverName,
    required this.busNumber,
    required this.numberPlate,
    this.crowdLevel = 0,
    this.tripStatus,
  });

  factory AssignmentWithTrip.fromJson(Map<String, dynamic> json) {
    return AssignmentWithTrip(
      assignmentId: json['id'] ?? 0,
      origin: json['origin'] ?? '',
      destination: json['destination'] ?? '',
      departureTime: json['departure_time'] ?? '',
      arrivalTime: json['arrival_time'] ?? '',
      driverName: json['driver_name'] ?? '',
      busNumber: json['bus_number'] ?? '',
      numberPlate: json['number_plate'] ?? '',
      crowdLevel: json['crowd_level'] ?? 0,
      tripStatus: json['trip_status'],
    );
  }
}
```
