import 'package:flutter/foundation.dart';
import 'dart:math' as Math;
import '../models/bus_model.dart';
import '../models/route_model.dart';
import '../models/schedule_model.dart';
import '../services/api_service.dart';
import '../services/websocket_service.dart';

class BusProvider with ChangeNotifier {
  List<BusModel> _buses = [];
  List<RouteModel> _routes = [];
  List<ScheduleModel> _schedules = [];
  BusModel? _selectedBus;
  bool _isLoading = false;
  bool _isWebSocketListening = false;

  List<BusModel> get buses => _buses;
  List<RouteModel> get routes => _routes;
  List<ScheduleModel> get schedules => _schedules;
  BusModel? get selectedBus => _selectedBus;
  bool get isLoading => _isLoading;

  // Initialize WebSocket listener for real-time updates
  void startListeningToWebSocket() {
    if (_isWebSocketListening) return;

    if (!WebSocketService.isConnected) {
      WebSocketService.connect();
    }

    WebSocketService.onBusLocationUpdate((data) {
      final busId = data['busId'];
      final lat = data['latitude'];
      final lng = data['longitude'];
      final status = data['status'];
      final crowdLevel = data['crowdLevel'];
      final nextStop = data['nextStop'];

      // Update the bus in local list
      final index = _buses.indexWhere((bus) => bus.id == busId);
      if (index != -1) {
        // Compute speed from last known position/time
        double? speedKmph;
        final prev = _buses[index];
        if (prev.currentLat != null && prev.currentLng != null && prev.lastUpdated != null) {
          final dKm = _haversineKm(prev.currentLat!, prev.currentLng!, lat, lng);
          final dtSec = DateTime.now().difference(prev.lastUpdated!).inMilliseconds / 1000.0;
          if (dtSec > 0) {
            final calc = (dKm / (dtSec / 3600.0));
            // Guard against extreme spikes
            if (calc.isFinite) {
              speedKmph = calc.clamp(0, 120);
            }
          }
        }
        _buses[index] = BusModel(
          id: _buses[index].id,
          busNumber: _buses[index].busNumber,
          numberPlate: _buses[index].numberPlate,
          busType: _buses[index].busType,
          routeId: _buses[index].routeId,
          depotId: _buses[index].depotId,
          driverId: _buses[index].driverId,
          driverName: _buses[index].driverName,
          status: status ?? _buses[index].status,
          currentLat: lat,
          currentLng: lng,
          lastUpdated: DateTime.now(),
          crowdLevel: crowdLevel,
          nextStop: nextStop,
          estimatedArrival: _buses[index].estimatedArrival,
          isActive: _buses[index].isActive,
          speedKmph: speedKmph ?? _buses[index].speedKmph,
        );
        notifyListeners();
      }
    });

    _isWebSocketListening = true;
  }

  // Haversine distance in kilometers
  double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371.0; // km
    double toRad(double d) => d * 3.141592653589793 / 180.0;
    final dLat = toRad(lat2 - lat1);
    final dLon = toRad(lon2 - lon1);
    final a =
        (Math.sin(dLat / 2) * Math.sin(dLat / 2)) +
            Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * (Math.sin(dLon / 2) * Math.sin(dLon / 2));
    final c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    return R * c;
  }

  // Fetch all buses from API
  Future<void> fetchBuses({String? routeId, int? depotId, String? status}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await ApiService.getBuses(
        routeId: routeId,
        depotId: depotId,
        status: status,
      );

      if (response['success'] == true) {
        final List<dynamic> busesData = response['data'];
        _buses = busesData.map((json) => BusModel.fromJson(json)).toList();
      } else {
        debugPrint('Failed to fetch buses: ${response['error']}');
        // Fallback to local dummy data so UI can still suggest values pre-login
        _buses = _generateDummyBuses();
      }
    } catch (e) {
      debugPrint('Error fetching buses: $e');
      // Fallback to dummy data on error
      _buses = _generateDummyBuses();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Track bus by number
  Future<BusModel?> trackBusByNumber(String busNumber) async {
    try {
      final normalized = busNumber.trim().toLowerCase();
      // First try to find in cached buses
      // Support partial match: "5001" matches "KA-5001"
      var bus = _buses.firstWhere(
        (b) =>
            b.busNumber.toLowerCase() == normalized ||
            b.numberPlate.toLowerCase() == normalized ||
            b.busNumber.toLowerCase().contains(normalized) ||
            b.numberPlate.toLowerCase().contains(normalized),
        orElse: () => BusModel(
          busNumber: '',
          numberPlate: '',
          busType: '',
          routeId: '',
          depotId: 0,
        ),
      );

      if (bus.busNumber.isEmpty) {
        // If not found, fetch all buses and search again
        await fetchBuses();
        bus = _buses.firstWhere(
          (b) =>
              b.busNumber.toLowerCase() == normalized ||
              b.numberPlate.toLowerCase() == normalized ||
              b.busNumber.toLowerCase().contains(normalized) ||
              b.numberPlate.toLowerCase().contains(normalized),
          orElse: () => BusModel(
            busNumber: '',
            numberPlate: '',
            busType: '',
            routeId: '',
            depotId: 0,
          ),
        );
      }

      if (bus.busNumber.isNotEmpty) {
        _selectedBus = bus;
        
        // Start tracking this bus via WebSocket
        if (bus.id != null) {
          WebSocketService.trackBus(bus.id!);
        }
        
        notifyListeners();
        return bus;
      }
      
      return null;
    } catch (e) {
      debugPrint('Error tracking bus: $e');
      return null;
    }
  }

  // Fetch routes from API
  Future<void> fetchRoutes() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await ApiService.getRoutes();

      if (response['success'] == true) {
        final List<dynamic> routesData = response['data'];
        _routes = routesData.map((json) => RouteModel.fromJson(json)).toList();
      } else {
        debugPrint('Failed to fetch routes: ${response['error']}');
        // Fallback to dummy data so suggestion fields still work pre-login
        _routes = _generateDummyRoutes();
      }
    } catch (e) {
      debugPrint('Error fetching routes: $e');
      _routes = _generateDummyRoutes();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch schedules from API
  Future<void> fetchSchedules(String routeId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await ApiService.getSchedules(routeId: routeId);

      if (response['success'] == true) {
        final List<dynamic> schedulesData = response['data'];
        _schedules = schedulesData.map((json) => ScheduleModel.fromJson(json)).toList();
      } else {
        debugPrint('Failed to fetch schedules: ${response['error']}');
        // Fallback to dummy schedules so timetable remains useful
        _schedules = _generateDummySchedules(routeId);
      }
    } catch (e) {
      debugPrint('Error fetching schedules: $e');
      _schedules = _generateDummySchedules(routeId);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Update bus location (for driver) - sends to API and WebSocket
  Future<bool> updateBusLocation({
    required int busId,
    required double lat,
    required double lng,
    String? status,
    int? crowdLevel,
    String? nextStop,
    String? busNumber,
    String? numberPlate,
    String? driverName,
    String? routeName,
  }) async {
    try {
      final response = await ApiService.updateBusLocation(
        busId: busId,
        latitude: lat,
        longitude: lng,
        status: status,
        crowdLevel: crowdLevel,
        nextStop: nextStop,
        busNumber: busNumber,
        numberPlate: numberPlate,
        driverName: driverName,
        routeName: routeName,
      );

      if (response['success'] == true) {
        // Also send via WebSocket for immediate updates
        WebSocketService.sendLocationUpdate(
          busId: busId,
          latitude: lat,
          longitude: lng,
          status: status,
          crowdLevel: crowdLevel,
          nextStop: nextStop,
        );

        // Update local state
        final index = _buses.indexWhere((bus) => bus.id == busId);
        if (index != -1) {
          _buses[index] = BusModel(
            id: _buses[index].id,
            busNumber: busNumber ?? _buses[index].busNumber,
            numberPlate: numberPlate ?? _buses[index].numberPlate,
            busType: _buses[index].busType,
            routeId: _buses[index].routeId,
            depotId: _buses[index].depotId,
            driverId: _buses[index].driverId,
            driverName: driverName ?? _buses[index].driverName,
            status: status ?? _buses[index].status,
            currentLat: lat,
            currentLng: lng,
            lastUpdated: DateTime.now(),
            crowdLevel: crowdLevel ?? _buses[index].crowdLevel,
            nextStop: nextStop ?? _buses[index].nextStop,
            estimatedArrival: _buses[index].estimatedArrival,
            isActive: _buses[index].isActive,
          );
          notifyListeners();
        }

        return true;
      }

      return false;
    } catch (e) {
      debugPrint('Error updating bus location: $e');
      return false;
    }
  }

  // Track a specific route via WebSocket
  void trackRoute(String routeId) {
    WebSocketService.trackRoute(routeId);
  }

  // Track a specific bus via WebSocket
  void trackBus(int busId) {
    WebSocketService.trackBus(busId);
  }

  // Stop tracking
  void stopTracking(dynamic id) {
    WebSocketService.stopTracking(id);
  }

  @override
  void dispose() {
    WebSocketService.removeAllListeners();
    super.dispose();
  }

  // Dummy data generators
  List<BusModel> _generateDummyBuses() {
    return [
      BusModel(id: 1, busNumber: 'KA57F1001', numberPlate: 'KA-57-F-1001', busType: 'NON_EXPRESS', routeId: 'BLR-KLG-001', depotId: 1, driverId: 1, driverName: 'Rajesh Kumar', status: 'ON_TIME', currentLat: 12.9716, currentLng: 77.5946, lastUpdated: DateTime.now(), crowdLevel: 45, nextStop: 'Electronic City', estimatedArrival: DateTime.now().add(const Duration(minutes: 15))),
      BusModel(id: 2, busNumber: 'KA57F1002', numberPlate: 'KA-57-F-1002', busType: 'EXPRESS', routeId: 'BLR-HSR-001', depotId: 1, driverId: 2, driverName: 'Suresh Babu', status: 'FAST', currentLat: 12.9116, currentLng: 77.6446, lastUpdated: DateTime.now(), crowdLevel: 30, nextStop: 'Hosur', estimatedArrival: DateTime.now().add(const Duration(minutes: 10))),
      BusModel(id: 3, busNumber: 'KA57F1003', numberPlate: 'KA-57-F-1003', busType: 'NON_EXPRESS', routeId: 'BLR-MYS-001', depotId: 2, driverId: 3, driverName: 'Mahesh Gowda', status: 'ON_TIME', currentLat: 12.7186, currentLng: 77.2824, lastUpdated: DateTime.now(), crowdLevel: 55, nextStop: 'Ramanagara', estimatedArrival: DateTime.now().add(const Duration(minutes: 20))),
      BusModel(id: 4, busNumber: 'KA09F2001', numberPlate: 'KA-09-F-2001', busType: 'EXPRESS', routeId: 'BLR-MYS-001', depotId: 4, driverId: 4, driverName: 'Krishna Murthy', status: 'ON_TIME', currentLat: 12.5218, currentLng: 76.8951, lastUpdated: DateTime.now(), crowdLevel: 60, nextStop: 'Mandya', estimatedArrival: DateTime.now().add(const Duration(minutes: 12))),
      BusModel(id: 5, busNumber: 'KA51F3001', numberPlate: 'KA-51-F-3001', busType: 'NON_EXPRESS', routeId: 'BLR-KLR-001', depotId: 1, driverId: 5, driverName: 'Venkatesh Reddy', status: 'ON_TIME', currentLat: 13.0711, currentLng: 77.7985, lastUpdated: DateTime.now(), crowdLevel: 40, nextStop: 'Hoskote', estimatedArrival: DateTime.now().add(const Duration(minutes: 8))),
      BusModel(id: 6, busNumber: 'KA57F1111', numberPlate: 'KA-57-F-1111', busType: 'EXPRESS', routeId: 'BLR-BLG-001', depotId: 1, driverId: 6, driverName: 'Ramesh Naik', status: 'FAST', currentLat: 13.3379, currentLng: 77.1006, lastUpdated: DateTime.now(), crowdLevel: 35, nextStop: 'Tumkur', estimatedArrival: DateTime.now().add(const Duration(minutes: 25))),
      BusModel(id: 7, busNumber: 'KA18F5001', numberPlate: 'KA-18-F-5001', busType: 'NON_EXPRESS', routeId: 'BLR-TPT-001', depotId: 1, driverId: 7, driverName: 'Nagaraj Rao', status: 'DELAYED', currentLat: 13.1360, currentLng: 78.1293, lastUpdated: DateTime.now(), crowdLevel: 70, nextStop: 'Kolar', estimatedArrival: DateTime.now().add(const Duration(minutes: 35)), delayMinutes: 5),
      BusModel(id: 8, busNumber: 'KA09F2222', numberPlate: 'KA-09-F-2222', busType: 'EXPRESS', routeId: 'MYS-HSR-001', depotId: 4, driverId: 8, driverName: 'Shivakumar', status: 'ON_TIME', currentLat: 12.4169, currentLng: 76.6947, lastUpdated: DateTime.now(), crowdLevel: 50, nextStop: 'Srirangapatna', estimatedArrival: DateTime.now().add(const Duration(minutes: 18))),
      BusModel(id: 9, busNumber: 'KA03F6001', numberPlate: 'KA-03-F-6001', busType: 'NON_EXPRESS', routeId: 'KLR-BLG-001', depotId: 5, driverId: 9, driverName: 'Prakash Shetty', status: 'ON_TIME', currentLat: 13.1360, currentLng: 78.1293, lastUpdated: DateTime.now(), crowdLevel: 42, nextStop: 'Kolar', estimatedArrival: DateTime.now().add(const Duration(minutes: 5))),
      BusModel(id: 10, busNumber: 'KA57F2345', numberPlate: 'KA-57-F-2345', busType: 'EXPRESS', routeId: 'BLR-HSR-001', depotId: 5, driverId: 10, driverName: 'Manjunath Gowda', status: 'TRAFFIC', currentLat: 12.8456, currentLng: 77.6603, lastUpdated: DateTime.now(), crowdLevel: 65, nextStop: 'Electronic City', estimatedArrival: DateTime.now().add(const Duration(minutes: 14))),
    ];
  }

  List<RouteModel> _generateDummyRoutes() {
    return [
      RouteModel(
        id: 1,
        routeId: 'BLR-KLG-001',
        routeName: 'Bangalore - Kollegal',
        origin: 'Bangalore',
        destination: 'Kollegal',
        distance: 95.0,
        estimatedDuration: 150,
        stops: [
          Stop(stopName: 'Bangalore Central', latitude: 12.9716, longitude: 77.5946, stopOrder: 1, estimatedMinutesFromOrigin: 0),
          Stop(stopName: 'Electronic City', latitude: 12.8456, longitude: 77.6603, stopOrder: 2, estimatedMinutesFromOrigin: 25),
          Stop(stopName: 'Anekal', latitude: 12.7111, longitude: 77.6953, stopOrder: 3, estimatedMinutesFromOrigin: 50),
          Stop(stopName: 'Kollegal', latitude: 12.1551, longitude: 77.1104, stopOrder: 4, estimatedMinutesFromOrigin: 150),
        ],
      ),
      RouteModel(
        id: 2,
        routeId: 'BLR-MYS-001',
        routeName: 'Bangalore - Mysore',
        origin: 'Bangalore',
        destination: 'Mysore',
        distance: 145.0,
        estimatedDuration: 180,
        stops: [
          Stop(stopName: 'Bangalore Satellite Bus Station', latitude: 12.9716, longitude: 77.5946, stopOrder: 1, estimatedMinutesFromOrigin: 0),
          Stop(stopName: 'Ramanagara', latitude: 12.7186, longitude: 77.2824, stopOrder: 2, estimatedMinutesFromOrigin: 45),
          Stop(stopName: 'Channapatna', latitude: 12.6513, longitude: 77.2069, stopOrder: 3, estimatedMinutesFromOrigin: 70),
          Stop(stopName: 'Maddur', latitude: 12.5818, longitude: 77.0438, stopOrder: 4, estimatedMinutesFromOrigin: 100),
          Stop(stopName: 'Mandya', latitude: 12.5218, longitude: 76.8951, stopOrder: 5, estimatedMinutesFromOrigin: 120),
          Stop(stopName: 'Srirangapatna', latitude: 12.4169, longitude: 76.6947, stopOrder: 6, estimatedMinutesFromOrigin: 150),
          Stop(stopName: 'Mysore City Bus Stand', latitude: 12.2958, longitude: 76.6394, stopOrder: 7, estimatedMinutesFromOrigin: 180),
        ],
      ),
      RouteModel(
        id: 3,
        routeId: 'BLR-HSR-001',
        routeName: 'Bangalore - Hosur',
        origin: 'Bangalore',
        destination: 'Hosur',
        distance: 45.0,
        estimatedDuration: 60,
        stops: [
          Stop(stopName: 'Silk Board', latitude: 12.9165, longitude: 77.6209, stopOrder: 1, estimatedMinutesFromOrigin: 0),
          Stop(stopName: 'Electronic City', latitude: 12.8456, longitude: 77.6603, stopOrder: 2, estimatedMinutesFromOrigin: 20),
          Stop(stopName: 'Attibele', latitude: 12.7718, longitude: 77.7682, stopOrder: 3, estimatedMinutesFromOrigin: 40),
          Stop(stopName: 'Hosur Bus Stand', latitude: 12.7409, longitude: 77.8253, stopOrder: 4, estimatedMinutesFromOrigin: 60),
        ],
      ),
      RouteModel(
        id: 4,
        routeId: 'BLR-KLR-001',
        routeName: 'Bangalore - Kolar',
        origin: 'Bangalore',
        destination: 'Kolar',
        distance: 68.0,
        estimatedDuration: 90,
        stops: [
          Stop(stopName: 'Majestic Bus Station', latitude: 12.9716, longitude: 77.5946, stopOrder: 1, estimatedMinutesFromOrigin: 0),
          Stop(stopName: 'KR Puram', latitude: 12.9899, longitude: 77.6958, stopOrder: 2, estimatedMinutesFromOrigin: 20),
          Stop(stopName: 'Hoskote', latitude: 13.0711, longitude: 77.7985, stopOrder: 3, estimatedMinutesFromOrigin: 45),
          Stop(stopName: 'Kolar Gold Fields', latitude: 12.9521, longitude: 78.2747, stopOrder: 4, estimatedMinutesFromOrigin: 70),
          Stop(stopName: 'Kolar Bus Stand', latitude: 13.1360, longitude: 78.1293, stopOrder: 5, estimatedMinutesFromOrigin: 90),
        ],
      ),
      RouteModel(
        id: 5,
        routeId: 'BLR-BLG-001',
        routeName: 'Bangalore - Belgaum',
        origin: 'Bangalore',
        destination: 'Belgaum',
        distance: 502.0,
        estimatedDuration: 600,
        stops: [
          Stop(stopName: 'Bangalore Satellite', latitude: 12.9716, longitude: 77.5946, stopOrder: 1, estimatedMinutesFromOrigin: 0),
          Stop(stopName: 'Tumkur', latitude: 13.3379, longitude: 77.1006, stopOrder: 2, estimatedMinutesFromOrigin: 90),
          Stop(stopName: 'Chitradurga', latitude: 14.2226, longitude: 76.3989, stopOrder: 3, estimatedMinutesFromOrigin: 240),
          Stop(stopName: 'Davangere', latitude: 14.4644, longitude: 75.9218, stopOrder: 4, estimatedMinutesFromOrigin: 300),
          Stop(stopName: 'Hubli', latitude: 15.3647, longitude: 75.1240, stopOrder: 5, estimatedMinutesFromOrigin: 450),
          Stop(stopName: 'Belgaum Central', latitude: 15.8497, longitude: 74.4977, stopOrder: 6, estimatedMinutesFromOrigin: 600),
        ],
      ),
      RouteModel(
        id: 6,
        routeId: 'BLR-TPT-001',
        routeName: 'Bangalore - Tirupati',
        origin: 'Bangalore',
        destination: 'Tirupati',
        distance: 250.0,
        estimatedDuration: 300,
        stops: [
          Stop(stopName: 'Bangalore Majestic', latitude: 12.9716, longitude: 77.5946, stopOrder: 1, estimatedMinutesFromOrigin: 0),
          Stop(stopName: 'Hoskote', latitude: 13.0711, longitude: 77.7985, stopOrder: 2, estimatedMinutesFromOrigin: 30),
          Stop(stopName: 'Kolar', latitude: 13.1360, longitude: 78.1293, stopOrder: 3, estimatedMinutesFromOrigin: 90),
          Stop(stopName: 'Palamaner', latitude: 13.1971, longitude: 78.7445, stopOrder: 4, estimatedMinutesFromOrigin: 180),
          Stop(stopName: 'Tirupati Bus Stand', latitude: 13.6288, longitude: 79.4192, stopOrder: 5, estimatedMinutesFromOrigin: 300),
        ],
      ),
      RouteModel(
        id: 7,
        routeId: 'MYS-HSR-001',
        routeName: 'Mysore - Hosur',
        origin: 'Mysore',
        destination: 'Hosur',
        distance: 180.0,
        estimatedDuration: 240,
        stops: [
          Stop(stopName: 'Mysore City', latitude: 12.2958, longitude: 76.6394, stopOrder: 1, estimatedMinutesFromOrigin: 0),
          Stop(stopName: 'Srirangapatna', latitude: 12.4169, longitude: 76.6947, stopOrder: 2, estimatedMinutesFromOrigin: 30),
          Stop(stopName: 'Mandya', latitude: 12.5218, longitude: 76.8951, stopOrder: 3, estimatedMinutesFromOrigin: 60),
          Stop(stopName: 'Maddur', latitude: 12.5818, longitude: 77.0438, stopOrder: 4, estimatedMinutesFromOrigin: 90),
          Stop(stopName: 'Ramanagara', latitude: 12.7186, longitude: 77.2824, stopOrder: 5, estimatedMinutesFromOrigin: 140),
          Stop(stopName: 'Electronic City', latitude: 12.8456, longitude: 77.6603, stopOrder: 6, estimatedMinutesFromOrigin: 200),
          Stop(stopName: 'Hosur', latitude: 12.7409, longitude: 77.8253, stopOrder: 7, estimatedMinutesFromOrigin: 240),
        ],
      ),
      RouteModel(
        id: 8,
        routeId: 'KLR-BLG-001',
        routeName: 'Kolar - Belgaum',
        origin: 'Kolar',
        destination: 'Belgaum',
        distance: 550.0,
        estimatedDuration: 660,
        stops: [
          Stop(stopName: 'Kolar', latitude: 13.1360, longitude: 78.1293, stopOrder: 1, estimatedMinutesFromOrigin: 0),
          Stop(stopName: 'Bangalore', latitude: 12.9716, longitude: 77.5946, stopOrder: 2, estimatedMinutesFromOrigin: 90),
          Stop(stopName: 'Tumkur', latitude: 13.3379, longitude: 77.1006, stopOrder: 3, estimatedMinutesFromOrigin: 180),
          Stop(stopName: 'Chitradurga', latitude: 14.2226, longitude: 76.3989, stopOrder: 4, estimatedMinutesFromOrigin: 330),
          Stop(stopName: 'Hubli', latitude: 15.3647, longitude: 75.1240, stopOrder: 5, estimatedMinutesFromOrigin: 540),
          Stop(stopName: 'Belgaum', latitude: 15.8497, longitude: 74.4977, stopOrder: 6, estimatedMinutesFromOrigin: 660),
        ],
      ),
    ];
  }

  List<ScheduleModel> _generateDummySchedules(String routeId) {
    // Generate schedules based on route type
    final isLongDistance = routeId.contains('BLG') || routeId.contains('TPT');
    final isMedium = routeId.contains('MYS') || routeId.contains('KLR');
    
    return [
      ScheduleModel(id: 1, routeId: routeId, busType: 'NON_EXPRESS', departureTime: '04:00', arrivalTime: isLongDistance ? '14:00' : (isMedium ? '07:00' : '06:00'), frequencyMinutes: isLongDistance ? 60 : (isMedium ? 30 : 15), operatingDays: ['ALL']),
      ScheduleModel(id: 2, routeId: routeId, busType: 'EXPRESS', departureTime: '05:00', arrivalTime: isLongDistance ? '13:30' : (isMedium ? '07:30' : '06:30'), frequencyMinutes: isLongDistance ? 120 : (isMedium ? 45 : 30), operatingDays: ['ALL']),
      ScheduleModel(id: 3, routeId: routeId, busType: 'NON_EXPRESS', departureTime: '06:00', arrivalTime: isLongDistance ? '16:00' : (isMedium ? '09:00' : '08:00'), frequencyMinutes: isLongDistance ? 60 : (isMedium ? 30 : 20), operatingDays: ['ALL']),
      ScheduleModel(id: 4, routeId: routeId, busType: 'EXPRESS', departureTime: '08:00', arrivalTime: isLongDistance ? '17:00' : (isMedium ? '11:00' : '10:00'), frequencyMinutes: isLongDistance ? 120 : (isMedium ? 60 : 30), operatingDays: ['WEEKDAYS']),
      ScheduleModel(id: 5, routeId: routeId, busType: 'NON_EXPRESS', departureTime: '10:00', arrivalTime: isLongDistance ? '20:00' : (isMedium ? '13:00' : '12:00'), frequencyMinutes: isLongDistance ? 90 : (isMedium ? 40 : 25), operatingDays: ['ALL']),
      ScheduleModel(id: 6, routeId: routeId, busType: 'EXPRESS', departureTime: '14:00', arrivalTime: isLongDistance ? '23:30' : (isMedium ? '17:00' : '16:00'), frequencyMinutes: isLongDistance ? 120 : (isMedium ? 60 : 30), operatingDays: ['ALL']),
      ScheduleModel(id: 7, routeId: routeId, busType: 'NON_EXPRESS', departureTime: '18:00', arrivalTime: isLongDistance ? '04:00' : (isMedium ? '21:00' : '20:00'), frequencyMinutes: isLongDistance ? 90 : (isMedium ? 45 : 30), operatingDays: ['ALL']),
      ScheduleModel(id: 8, routeId: routeId, busType: 'EXPRESS', departureTime: '20:00', arrivalTime: isLongDistance ? '05:30' : (isMedium ? '23:00' : '22:00'), frequencyMinutes: isLongDistance ? 180 : (isMedium ? 90 : 60), operatingDays: ['ALL']),
    ];
  }
}
