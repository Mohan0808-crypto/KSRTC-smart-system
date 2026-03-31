import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../utils/constants.dart';

class DriverLocationService {
  static final DriverLocationService _instance =
      DriverLocationService._internal();

  Timer? _locationTimer;
  Position? _lastPosition;
  bool _isSharing = false;

  factory DriverLocationService() {
    return _instance;
  }

  DriverLocationService._internal();

  // Start sharing location every 5 seconds
  Future<void> startLocationSharing(
      int assignmentId, String busNumber, String accessToken) async {
    if (_isSharing) return; // Already sharing

    _isSharing = true;

    // Get initial location
    await _updateLocation(assignmentId, busNumber, accessToken);

    // Update every 5 seconds
    _locationTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      _updateLocation(assignmentId, busNumber, accessToken);
    });

    print('✅ Started sharing location for assignment $assignmentId');
  }

  // Stop sharing location
  Future<void> stopLocationSharing() async {
    _locationTimer?.cancel();
    _locationTimer = null;
    _isSharing = false;
    print('⏹️ Stopped sharing location');
  }

  // Update location to backend
  Future<void> _updateLocation(
      int assignmentId, String busNumber, String accessToken) async {
    try {
      // Get current position
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
        timeLimit: const Duration(seconds: 15),
      );

      _lastPosition = position;

      // Send to backend
      await _sendLocationToBackend(
        assignmentId: assignmentId,
        busNumber: busNumber,
        latitude: position.latitude,
        longitude: position.longitude,
        speed: position.speed,
        accuracy: position.accuracy,
        accessToken: accessToken,
      );
    } catch (e) {
      print('❌ Location update error: $e');
    }
  }

  // Send location to backend API
  Future<void> _sendLocationToBackend({
    required int assignmentId,
    required String busNumber,
    required double latitude,
    required double longitude,
    required double speed,
    required double accuracy,
    required String accessToken,
  }) async {
    try {
      final url =
          Uri.parse('${AppConstants.baseUrl}/bus-tracking/update-location');

      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $accessToken',
            },
            body: jsonEncode({
              'assignmentId': assignmentId,
              'busNumber': busNumber,
              'latitude': latitude,
              'longitude': longitude,
              'speed': speed,
              'accuracy': accuracy,
            }),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception('Request timeout'),
          );

      if (response.statusCode == 200) {
        print('✅ Location sent: ($latitude, $longitude)');
      } else {
        print('❌ Failed to send location: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error sending location to backend: $e');
    }
  }

  // Update crowd level
  Future<bool> updateCrowdLevel(
      int assignmentId, String crowdLevel, String accessToken) async {
    try {
      final url =
          Uri.parse('${AppConstants.baseUrl}/bus-tracking/update-crowd-level');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({
          'assignmentId': assignmentId,
          'crowdLevel': crowdLevel,
        }),
      );

      if (response.statusCode == 200) {
        print('✅ Crowd level updated: $crowdLevel');
        return true;
      } else {
        print('❌ Failed to update crowd level');
        return false;
      }
    } catch (e) {
      print('❌ Error updating crowd level: $e');
      return false;
    }
  }

  // Update next stop
  Future<bool> updateNextStop(
      int assignmentId, String nextStop, String accessToken) async {
    try {
      final url =
          Uri.parse('${AppConstants.baseUrl}/bus-tracking/update-next-stop');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({
          'assignmentId': assignmentId,
          'nextStop': nextStop,
        }),
      );

      if (response.statusCode == 200) {
        print('✅ Next stop updated: $nextStop');
        return true;
      } else {
        print('❌ Failed to update next stop');
        return false;
      }
    } catch (e) {
      print('❌ Error updating next stop: $e');
      return false;
    }
  }

  // Start trip
  Future<bool> startTrip(int assignmentId, String accessToken) async {
    try {
      final url = Uri.parse('${AppConstants.baseUrl}/bus-tracking/start-trip');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({'assignmentId': assignmentId}),
      );

      if (response.statusCode == 200) {
        print('✅ Trip started');
        return true;
      } else {
        print('❌ Failed to start trip');
        return false;
      }
    } catch (e) {
      print('❌ Error starting trip: $e');
      return false;
    }
  }

  // End trip
  Future<bool> endTrip(int assignmentId, String accessToken) async {
    try {
      // Stop location sharing first
      await stopLocationSharing();

      final url = Uri.parse('${AppConstants.baseUrl}/bus-tracking/end-trip');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({'assignmentId': assignmentId}),
      );

      if (response.statusCode == 200) {
        print('✅ Trip ended');
        return true;
      } else {
        print('❌ Failed to end trip');
        return false;
      }
    } catch (e) {
      print('❌ Error ending trip: $e');
      return false;
    }
  }

  // Get last position
  Position? getLastPosition() {
    return _lastPosition;
  }

  // Check if location sharing is active
  bool isSharing() {
    return _isSharing;
  }
}
