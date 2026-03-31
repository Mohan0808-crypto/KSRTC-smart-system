import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class SimplePosition {
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final double accuracy;

  SimplePosition({
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.accuracy = 0,
  });
}

class LocationProvider with ChangeNotifier {
  static const double _targetWebAccuracyMeters = 1500; // ~1.5 km target on web
  static const double _maxUsableWebAccuracyMeters = 50000; // reject only extremely coarse fixes
  static const double _preciseOnlyMaxAccuracyMeters = 3000; // ~3 km for precise-only screens

  SimplePosition? _currentPosition;
  bool _isLoadingLocation = false;
  String? _errorMessage;

  SimplePosition? get currentPosition => _currentPosition;
  bool get isLoadingLocation => _isLoadingLocation;
  String? get errorMessage => _errorMessage;

  double? get currentLatitude => _currentPosition?.latitude;
  double? get currentLongitude => _currentPosition?.longitude;

  // Check and request location permissions
  Future<bool> checkPermissions() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Web: skip isLocationServiceEnabled() because browser geolocation
    // permission flow can report false positives for service state.
    if (kIsWeb) {
      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _errorMessage =
              'Location permission denied in browser. Please allow location for this site.';
          Future.microtask(() => notifyListeners());
          debugPrint('❌ Web location permission denied');
          return false;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _errorMessage =
            'Location blocked in browser settings. Enable location for this site and retry.';
        Future.microtask(() => notifyListeners());
        debugPrint('❌ Web location permission denied forever');
        return false;
      }

      return true;
    }

    // Check if location services are enabled
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _errorMessage = 'Location services are disabled.';
      Future.microtask(() => notifyListeners());
      debugPrint('❌ Location services disabled');
      return false;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _errorMessage = 'Location permissions are denied';
        Future.microtask(() => notifyListeners());
        debugPrint('❌ Location permission denied');
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _errorMessage =
          'Location permissions are permanently denied, we cannot request permissions.';
      Future.microtask(() => notifyListeners());
      debugPrint('❌ Location permission denied forever');
      return false;
    }

    return true;
  }

  // Get current location - handles both web and mobile
  Future<SimplePosition?> getCurrentLocation({
    bool useGPS = true,
    bool allowApproximate = true,
  }) async {
    _isLoadingLocation = true;
    _errorMessage = null;
    // Defer notification to next frame
    Future.microtask(() => notifyListeners());

    try {
      if (kIsWeb) {
        if (useGPS) {
          // Fast path: use cached browser location immediately if available.
          try {
            final cached = await Geolocator.getLastKnownPosition();
            if (cached != null &&
                (allowApproximate ||
                    cached.accuracy <= _preciseOnlyMaxAccuracyMeters)) {
              _currentPosition = SimplePosition(
                latitude: cached.latitude,
                longitude: cached.longitude,
                timestamp: cached.timestamp ?? DateTime.now(),
                accuracy: cached.accuracy,
              );
              _isLoadingLocation = false;
              Future.microtask(() => notifyListeners());

              // Refine in background without blocking UI.
              unawaited(_refineWebLocationInBackground(cached.accuracy));
              return _currentPosition;
            }
          } catch (_) {}

          // For drivers, try browser GPS first
          debugPrint('📍 Requesting browser GPS permission...');
          try {
            final position = await _getWebLocation().timeout(
              const Duration(seconds: 12),
            );
            if (position != null) {
              if (!allowApproximate &&
                  position.accuracy > _preciseOnlyMaxAccuracyMeters) {
                _errorMessage =
                    'Location too coarse (${position.accuracy.toStringAsFixed(0)}m). Using approximate location.';
                _isLoadingLocation = false;
                Future.microtask(() => notifyListeners());
                return null;
              }
              _isLoadingLocation = false;
              Future.microtask(() => notifyListeners());
              return position;
            }
          } catch (e) {
            debugPrint('⚠️ Browser GPS failed: $e');
          }

          // Fallback to IP on web only when approximate locations are allowed.
          if (allowApproximate) {
            try {
              debugPrint('🌐 GPS failed, using IP-based fallback...');
              final ipPosition = await _getIPBasedLocation();
              _isLoadingLocation = false;
              Future.microtask(() => notifyListeners());
              return ipPosition;
            } catch (_) {
              throw Exception(
                'GPS location failed. Please enable browser location access.',
              );
            }
          }

          throw Exception(
            'Precise GPS location not available. Try mobile browser/location services.',
          );
        }
        // For web, use IP-based location as fallback
        debugPrint('🌐 Using IP-based location for web...');
        final result = await _getIPBasedLocation();
        _isLoadingLocation = false;
        Future.microtask(() => notifyListeners());
        return result;
      } else {
        // For mobile/desktop, use geolocator
        final result = await _getMobileLocation();
        _isLoadingLocation = false;
        Future.microtask(() => notifyListeners());
        return result;
      }
    } catch (e) {
      debugPrint('⚠️ All location methods failed: $e');
      _errorMessage = useGPS
          ? 'Unable to get your current GPS location. Please enable location access.'
          : 'Unable to get location. Using default.';

      // For explicit GPS requests, return null so UI can prompt user instead of showing wrong location.
      if (useGPS) {
        _isLoadingLocation = false;
        Future.microtask(() => notifyListeners());
        return null;
      }

      // Non-GPS fallback: Bangalore default.
      _currentPosition = SimplePosition(
        latitude: 12.9716,
        longitude: 77.5946,
        timestamp: DateTime.now(),
        accuracy: 0,
      );
      _isLoadingLocation = false;
      Future.microtask(() => notifyListeners());
      debugPrint('⚠️ Using Bangalore as fallback location');
      return _currentPosition;
    }
  }

  // Calculate distance between two points
  double calculateDistance(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) {
    final distanceMeters = Geolocator.distanceBetween(
      startLat,
      startLng,
      endLat,
      endLng,
    );
    return distanceMeters / 1000.0;
  }

  // Calculate ETA based on distance and average speed
  Duration calculateETA(double distanceKm, {double averageSpeedKmh = 40}) {
    final hours = distanceKm / averageSpeedKmh;
    return Duration(minutes: (hours * 60).round());
  }

  // Listen to location updates (driver tracking)
  Stream<SimplePosition> getLocationStream({
    LocationAccuracy accuracy = LocationAccuracy.best,
    int distanceFilter = 5,
  }) async* {
    final hasPermission = await checkPermissions();
    if (!hasPermission) {
      yield* Stream.error(_errorMessage ?? 'Location permission denied');
      return;
    }

    final settings = LocationSettings(
      accuracy: accuracy,
      distanceFilter: distanceFilter,
    );

    yield* Geolocator.getPositionStream(locationSettings: settings)
        .map((position) {
      final simple = SimplePosition(
        latitude: position.latitude,
        longitude: position.longitude,
        timestamp: position.timestamp ?? DateTime.now(),
        accuracy: position.accuracy,
      );
      _currentPosition = simple;
      _errorMessage = null;
      notifyListeners();
      return simple;
    });
  }

  // Get nearby buses based on current location
  Future<List<Map<String, dynamic>>> getNearbyBuses(
    List<Map<String, dynamic>> buses,
    double radiusKm,
  ) async {
    if (_currentPosition == null) {
      await getCurrentLocation();
    }

    if (_currentPosition == null) return [];

    return buses.where((bus) {
      final distance = calculateDistance(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        bus['latitude'],
        bus['longitude'],
      );
      return distance <= radiusKm;
    }).toList();
  }

  // Get location for mobile/desktop using geolocator
  Future<SimplePosition?> _getMobileLocation() async {
    try {
      // Check permissions first
      final hasPermission = await checkPermissions();
      if (!hasPermission) {
        throw Exception(_errorMessage ?? 'Permission denied');
      }

      // Get current position with timeout
      final Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
        timeLimit: const Duration(seconds: 15),
      );

      _currentPosition = SimplePosition(
        latitude: position.latitude,
        longitude: position.longitude,
        timestamp: position.timestamp ?? DateTime.now(),
        accuracy: position.accuracy,
      );
      _errorMessage = null;
      _isLoadingLocation = false;
      notifyListeners();
      debugPrint(
          '✅ Got your location: ${_currentPosition!.latitude}, ${_currentPosition!.longitude}');
      return _currentPosition;
    } catch (e) {
      debugPrint('❌ Mobile location error: $e');
      rethrow;
    }
  }

  // Get location for web using browser Geolocation API
  Future<SimplePosition?> _getWebLocation() async {
    try {
      final host = Uri.base.host.toLowerCase();
      final isLocalhost =
          host == 'localhost' || host == '127.0.0.1' || host == '::1';
      final isSecureContext = Uri.base.scheme == 'https' || isLocalhost;

      if (!isSecureContext) {
        throw Exception(
          'Browser GPS requires HTTPS or localhost. Open this app on https://... or http://localhost.',
        );
      }

      // On web, prompt path is more reliable when calling location directly.
      try {
        await Geolocator.requestPermission().timeout(
          const Duration(seconds: 5),
        );
      } catch (_) {}

      // First attempt: fast browser fix
      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.bestForNavigation,
          timeLimit: const Duration(seconds: 4),
        );
      } catch (_) {
        // Fallback attempt with lower accuracy, which is often faster on web.
        try {
          position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high,
            timeLimit: const Duration(seconds: 4),
          );
        } catch (_) {
          position = null;
        }
      }

      // If no immediate fix (or coarse), sample multiple updates and keep best.
      if (position == null || position.accuracy > _targetWebAccuracyMeters) {
        final settings = LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 0,
        );

        final samples = await Geolocator.getPositionStream(
          locationSettings: settings,
        ).take(2).toList().timeout(
          const Duration(seconds: 4),
          onTimeout: () => <Position>[],
        );

        if (samples.isNotEmpty) {
          Position best = samples.first;
          for (final p in samples) {
            if (p.accuracy < best.accuracy) best = p;
          }
          if (position == null || best.accuracy < position.accuracy) {
            position = best;
          }
        }
      }

      // Final fallback: last known browser position (unsupported on some web engines)
      if (position == null) {
        try {
          position = await Geolocator.getLastKnownPosition();
        } catch (_) {
          position = null;
        }
      }
      if (position == null) {
        throw Exception('No location available from browser.');
      }

      // Keep even coarse fixes so app can still show the best available location
      // instead of failing with null repeatedly on some desktop browsers.
      if (position.accuracy > _maxUsableWebAccuracyMeters) {
        _errorMessage =
            'Location is approximate (${position.accuracy.toStringAsFixed(0)}m). For precise location, use mobile browser GPS.';
        debugPrint(
          '⚠️ Very coarse web location accepted (${position.accuracy.toStringAsFixed(0)}m).',
        );
      } else if (position.accuracy > _targetWebAccuracyMeters) {
        _errorMessage =
            'Location is approximate (${position.accuracy.toStringAsFixed(0)}m).';
        debugPrint(
          '⚠️ Coarse web location accepted (${position.accuracy.toStringAsFixed(0)}m).',
        );
      }

      _currentPosition = SimplePosition(
        latitude: position.latitude,
        longitude: position.longitude,
        timestamp: position.timestamp ?? DateTime.now(),
        accuracy: position.accuracy,
      );

      // Refine in background when initial fix is coarse (do not block UI).
      if (position.accuracy > _targetWebAccuracyMeters) {
        unawaited(_refineWebLocationInBackground(position.accuracy));
      }

      if (position.accuracy <= _targetWebAccuracyMeters) {
        _errorMessage = null;
      }
      _isLoadingLocation = false;
      notifyListeners();

      debugPrint(
          '✅ Got your web location: ${_currentPosition!.latitude}, ${_currentPosition!.longitude}');
      return _currentPosition;
    } catch (e) {
      debugPrint('❌ Web location exception: $e');
      _errorMessage = 'Location error: $e';
      _isLoadingLocation = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> _refineWebLocationInBackground(double currentAccuracy) async {
    try {
      final settings = LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 0,
      );

      final samples = await Geolocator.getPositionStream(
        locationSettings: settings,
      ).take(4).toList().timeout(
        const Duration(seconds: 12),
        onTimeout: () => <Position>[],
      );

      if (samples.isEmpty) return;

      Position best = samples.first;
      for (final p in samples) {
        if (p.accuracy < best.accuracy) best = p;
      }

      if (best.accuracy < currentAccuracy) {
        _currentPosition = SimplePosition(
          latitude: best.latitude,
          longitude: best.longitude,
          timestamp: best.timestamp ?? DateTime.now(),
          accuracy: best.accuracy,
        );
        if (best.accuracy <= _targetWebAccuracyMeters) {
          _errorMessage = null;
        }
        notifyListeners();
        debugPrint(
          '✅ Refined web location: ${best.latitude}, ${best.longitude} (±${best.accuracy.toStringAsFixed(0)}m)',
        );
      }
    } catch (_) {
      // Ignore background refinement errors.
    }
  }

  // Get location from IP address (fallback for web)
  Future<SimplePosition?> _getIPBasedLocation() async {
    try {
      debugPrint('📡 Fetching location from IP address...');

      final response = await http
          .get(
            Uri.parse('https://ipapi.co/json/'),
          )
          .timeout(const Duration(seconds: 5));

      debugPrint('📡 IP API response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        debugPrint('📡 IP API data: $data');

        final latitude = (data['latitude'] as num?)?.toDouble();
        final longitude = (data['longitude'] as num?)?.toDouble();
        final city = data['city'] as String?;
        final region = data['region'] as String?;

        if (latitude != null && longitude != null) {
          _currentPosition = SimplePosition(
            latitude: latitude,
            longitude: longitude,
            timestamp: DateTime.now(),
            accuracy: 5000, // ~5km accuracy for IP-based location
          );
          _errorMessage = null;
          _isLoadingLocation = false;
          notifyListeners();
          debugPrint(
              '✅ Got IP-based location: $latitude, $longitude ($city, $region)');
          return _currentPosition;
        } else {
          debugPrint('❌ No lat/lng in response');
        }
      } else {
        debugPrint('❌ IP API returned status ${response.statusCode}');
      }

      throw Exception(
          'Failed to get IP-based location: status ${response.statusCode}');
    } catch (e) {
      debugPrint('❌ IP location error: $e');
      rethrow;
    }
  }
}
