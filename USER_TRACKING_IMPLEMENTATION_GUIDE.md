# 🌍 User Tracking Implementation Guide

Complete implementation guide for real-world bus tracking with maps, real-time updates, and geolocation.

---

## Table of Contents

1. [API Service Setup](#api-service-setup)
2. [Authentication Service](#authentication-service)
3. [Models](#models)
4. [Complete Screen Implementations](#complete-screen-implementations)
5. [Integration Checklist](#integration-checklist)

---

## API Service Setup

### Enhanced API Service with Auth

**File: `lib/services/api_service.dart`**

```dart
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';

class ApiService {
  static const String baseUrl = 'http://localhost:3000/api';
  static String? _authToken;
  static const _secureStorage = FlutterSecureStorage();

  // ============================================
  // INITIALIZATION
  // ============================================

  static Future<void> init() async {
    _authToken = await _secureStorage.read(key: 'auth_token');
  }

  static void setAuthToken(String token) {
    _authToken = token;
  }

  static void clearAuthToken() {
    _authToken = null;
  }

  // ============================================
  // HTTP HELPERS
  // ============================================

  static Future<Map<String, dynamic>> get(
    String endpoint, {
    bool requiresAuth = true,
  }) async {
    try {
      final headers = <String, String>{
        'Content-Type': 'application/json',
      };

      if (requiresAuth && _authToken != null) {
        headers['Authorization'] = 'Bearer $_authToken';
      }

      final response = await http.get(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
      ).timeout(const Duration(seconds: 15));

      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> post(
    String endpoint,
    Map<String, dynamic> body, {
    bool requiresAuth = true,
  }) async {
    try {
      final headers = <String, String>{
        'Content-Type': 'application/json',
      };

      if (requiresAuth && _authToken != null) {
        headers['Authorization'] = 'Bearer $_authToken';
      }

      final response = await http.post(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 15));

      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> put(
    String endpoint,
    Map<String, dynamic> body, {
    bool requiresAuth = true,
  }) async {
    try {
      final headers = <String, String>{
        'Content-Type': 'application/json',
      };

      if (requiresAuth && _authToken != null) {
        headers['Authorization'] = 'Bearer $_authToken';
      }

      final response = await http.put(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 15));

      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  // ============================================
  // RESPONSE HANDLING
  // ============================================

  static Map<String, dynamic> _handleResponse(http.Response response) {
    try {
      final json = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 || response.statusCode == 201) {
        return json;
      } else if (response.statusCode == 401) {
        return {'success': false, 'error': 'Unauthorized - Please login again'};
      } else if (response.statusCode == 403) {
        return {'success': false, 'error': 'Access denied'};
      } else if (response.statusCode == 404) {
        return {'success': false, 'error': 'Not found'};
      } else {
        return json;
      }
    } catch (e) {
      return {'success': false, 'error': 'Parse error: $e'};
    }
  }
}
```

---

## Authentication Service

### Complete Auth Service with Logout

**File: `lib/services/auth_service.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';
import 'api_service.dart';

class AuthService extends ChangeNotifier {
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'user_data';
  static const String _roleKey = 'user_role';

  static final _secureStorage = FlutterSecureStorage();
  static late SharedPreferences _prefs;

  static User? _currentUser;
  static String? _currentRole;

  // ============================================
  // INITIALIZATION
  // ============================================

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    await ApiService.init();
  }

  // ============================================
  // LOGIN
  // ============================================

  static Future<Map<String, dynamic>> login({
    required String username,
    required String password,
    required String role, // 'user', 'driver', 'depot', 'admin'
  }) async {
    try {
      final result = await ApiService.post(
        '/auth/login',
        {
          'username': username,
          'password': password,
          'role': role,
        },
        requiresAuth: false,
      );

      if (result['success'] == true && result['token'] != null) {
        final token = result['token'];
        final userData = result['user'] as Map<String, dynamic>;

        // Save token securely
        await _secureStorage.write(key: _tokenKey, value: token);

        // Save user data
        _currentUser = User.fromJson(userData);
        await _prefs.setString(_userKey, jsonEncode(userData));
        await _prefs.setString(_roleKey, role);

        // Set API token
        ApiService.setAuthToken(token);
        _currentRole = role;

        return {
          'success': true,
          'user': _currentUser,
          'role': role,
        };
      } else {
        return {
          'success': false,
          'error': result['error'] ?? 'Login failed',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Login error: $e',
      };
    }
  }

  // ============================================
  // LOGOUT
  // ============================================

  static Future<bool> logout() async {
    try {
      // Call logout API
      await ApiService.post('/auth/logout', {}, requiresAuth: true);

      // Clear everything
      await _secureStorage.delete(key: _tokenKey);
      await _prefs.remove(_userKey);
      await _prefs.remove(_roleKey);

      _currentUser = null;
      _currentRole = null;
      ApiService.clearAuthToken();

      return true;
    } catch (e) {
      print('Logout error: $e');
      // Still clear local data even if API call fails
      await _secureStorage.delete(key: _tokenKey);
      await _prefs.remove(_userKey);
      await _prefs.remove(_roleKey);

      _currentUser = null;
      _currentRole = null;
      ApiService.clearAuthToken();

      return false;
    }
  }

  // ============================================
  // USER QUERIES
  // ============================================

  static Future<User?> getCurrentUser() async {
    if (_currentUser != null) {
      return _currentUser;
    }

    try {
      final userJson = _prefs.getString(_userKey);
      if (userJson == null) return null;

      _currentUser = User.fromJson(jsonDecode(userJson));
      return _currentUser;
    } catch (e) {
      return null;
    }
  }

  static Future<String?> getCurrentRole() async {
    _currentRole ??= _prefs.getString(_roleKey);
    return _currentRole;
  }

  static Future<bool> isLoggedIn() async {
    final token = await _secureStorage.read(key: _tokenKey);
    return token != null && token.isNotEmpty;
  }

  static Future<String?> getToken() async {
    return await _secureStorage.read(key: _tokenKey);
  }

  // ============================================
  // PROFILE UPDATE
  // ============================================

  static Future<Map<String, dynamic>> getProfile() async {
    try {
      final result = await ApiService.get('/auth/me', requiresAuth: true);

      if (result['success'] == true) {
        final userData = result['user'] as Map<String, dynamic>;
        _currentUser = User.fromJson(userData);
        await _prefs.setString(_userKey, jsonEncode(userData));
        return result;
      } else {
        return {
          'success': false,
          'error': result['error'] ?? 'Failed to fetch profile',
        };
      }
    } catch (e) {
      return {'success': false, 'error': 'Profile error: $e'};
    }
  }
}

// ============================================
// USER MODEL
// ============================================

class User {
  final int id;
  final String username;
  final String email;
  final String? phone;
  final String? fullName;
  final String role;
  final bool isActive;
  final int? depotId;
  final DateTime createdAt;

  User({
    required this.id,
    required this.username,
    required this.email,
    this.phone,
    this.fullName,
    required this.role,
    required this.isActive,
    this.depotId,
    required this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? 0,
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'],
      fullName: json['full_name'],
      role: json['role'] ?? 'user',
      isActive: json['is_active'] ?? true,
      depotId: json['depot_id'],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }

  String get displayName => fullName ?? username;

  String get initials {
    final name = displayName;
    if (name.isEmpty) return '?';
    return name.split(' ').take(2).map((e) => e[0]).join().toUpperCase();
  }
}
```

---

## Models

### Bus Tracking Model

**File: `lib/models/bus_tracking_model.dart`**

```dart
class BusTrackingData {
  final int id;
  final String busNumber;
  final String driverName;
  double currentLat;
  double currentLng;
  double? currentSpeed;
  int crowdLevel;
  int delayMinutes;
  final bool isActive;
  final String origin;
  final String destination;
  final double? originLat;
  final double? originLng;
  final double? destinationLat;
  final double? destinationLng;
  final List<RouteStop>? routeStops;

  BusTrackingData({
    required this.id,
    required this.busNumber,
    required this.driverName,
    required this.currentLat,
    required this.currentLng,
    this.currentSpeed,
    required this.crowdLevel,
    required this.delayMinutes,
    required this.isActive,
    required this.origin,
    required this.destination,
    this.originLat,
    this.originLng,
    this.destinationLat,
    this.destinationLng,
    this.routeStops,
  });

  factory BusTrackingData.fromJson(Map<String, dynamic> json) {
    return BusTrackingData(
      id: json['id'] ?? 0,
      busNumber: json['bus_number'] ?? '',
      driverName: json['driver_name'] ?? '',
      currentLat: _safeDouble(json['current_lat']) ?? 0.0,
      currentLng: _safeDouble(json['current_lng']) ?? 0.0,
      currentSpeed: _safeDouble(json['current_speed']),
      crowdLevel: json['crowd_level'] ?? 0,
      delayMinutes: json['delay_minutes'] ?? 0,
      isActive: json['is_active'] ?? false,
      origin: json['origin'] ?? '',
      destination: json['destination'] ?? '',
      originLat: _safeDouble(json['origin_lat']),
      originLng: _safeDouble(json['origin_lng']),
      destinationLat: _safeDouble(json['destination_lat']),
      destinationLng: _safeDouble(json['destination_lng']),
      routeStops: (json['route_stops'] as List?)
          ?.map((s) => RouteStop.fromJson(s))
          .toList(),
    );
  }

  static double? _safeDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}

class RouteStop {
  final int id;
  final String stopName;
  final int order;
  final double lat;
  final double lng;
  final int minutesFromOrigin;

  RouteStop({
    required this.id,
    required this.stopName,
    required this.order,
    required this.lat,
    required this.lng,
    required this.minutesFromOrigin,
  });

  factory RouteStop.fromJson(Map<String, dynamic> json) {
    return RouteStop(
      id: json['id'] ?? 0,
      stopName: json['stop_name'] ?? '',
      order: json['order'] ?? 0,
      lat: (json['lat'] ?? 0).toDouble(),
      lng: (json['lng'] ?? 0).toDouble(),
      minutesFromOrigin: json['minutes_from_origin'] ?? 0,
    );
  }
}

class NearbyStop {
  final int id;
  final String stopName;
  final double latitude;
  final double longitude;
  final String address;
  final String city;
  final double distance; // in km

  NearbyStop({
    required this.id,
    required this.stopName,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.city,
    required this.distance,
  });

  factory NearbyStop.fromJson(Map<String, dynamic> json) {
    return NearbyStop(
      id: json['id'] ?? 0,
      stopName: json['stop_name'] ?? '',
      latitude: (json['latitude'] ?? 0).toDouble(),
      longitude: (json['longitude'] ?? 0).toDouble(),
      address: json['address'] ?? '',
      city: json['city'] ?? '',
      distance: (json['distance'] ?? 0).toDouble(),
    );
  }
}

class NearbyDepot {
  final int id;
  final String depotName;
  final double latitude;
  final double longitude;
  final String address;
  final String city;
  final String? phone;
  final double distance; // in km

  NearbyDepot({
    required this.id,
    required this.depotName,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.city,
    this.phone,
    required this.distance,
  });

  factory NearbyDepot.fromJson(Map<String, dynamic> json) {
    return NearbyDepot(
      id: json['id'] ?? 0,
      depotName: json['depot_name'] ?? '',
      latitude: (json['latitude'] ?? 0).toDouble(),
      longitude: (json['longitude'] ?? 0).toDouble(),
      address: json['address'] ?? '',
      city: json['city'] ?? '',
      phone: json['phone'],
      distance: (json['distance'] ?? 0).toDouble(),
    );
  }
}

class ActiveBus {
  final int id;
  final String busNumber;
  final String numberPlate;
  final double currentLat;
  final double currentLng;
  final double? currentSpeed;
  final int crowdLevel;
  final int delayMinutes;
  final String origin;
  final String destination;
  final String driverName;
  final String depotName;

  ActiveBus({
    required this.id,
    required this.busNumber,
    required this.numberPlate,
    required this.currentLat,
    required this.currentLng,
    this.currentSpeed,
    required this.crowdLevel,
    required this.delayMinutes,
    required this.origin,
    required this.destination,
    required this.driverName,
    required this.depotName,
  });

  factory ActiveBus.fromJson(Map<String, dynamic> json) {
    return ActiveBus(
      id: json['id'] ?? 0,
      busNumber: json['bus_number'] ?? '',
      numberPlate: json['number_plate'] ?? '',
      currentLat: (json['current_lat'] ?? 0).toDouble(),
      currentLng: (json['current_lng'] ?? 0).toDouble(),
      currentSpeed: json['current_speed'] != null
          ? (json['current_speed']).toDouble()
          : null,
      crowdLevel: json['crowd_level'] ?? 0,
      delayMinutes: json['delay_minutes'] ?? 0,
      origin: json['origin'] ?? '',
      destination: json['destination'] ?? '',
      driverName: json['driver_name'] ?? '',
      depotName: json['depot_name'] ?? '',
    );
  }
}
```

---

## Complete Screen Implementations

### 1. Login Screen with Role Selection

**File: `lib/screens/auth/login_screen.dart`**

```dart
import 'package:flutter/material.dart';
import '../../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  String _selectedRole = 'user';
  bool _isLoading = false;
  bool _showPassword = false;

  final List<Map<String, dynamic>> _roles = [
    {'value': 'user', 'label': 'User', 'icon': Icons.person},
    {'value': 'driver', 'label': 'Driver', 'icon': Icons.directions_car},
    {'value': 'depot', 'label': 'Depot Admin', 'icon': Icons.location_on},
    {'value': 'admin', 'label': 'Super Admin', 'icon': Icons.admin_panel_settings},
  ];

  Future<void> _login() async {
    if (_usernameController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter username and password')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final result = await AuthService.login(
      username: _usernameController.text.trim(),
      password: _passwordController.text,
      role: _selectedRole,
    );

    setState(() => _isLoading = false);

    if (result['success'] == true) {
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/home');
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['error'] ?? 'Login failed'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.blue[700]!, Colors.blue[400]!],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                // App logo/title
                const Text(
                  '🚍 Bus Tracking',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Real-time bus location tracking',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 40),
                // Role selector
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.95),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Login As',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GridView.builder(
                        shrinkWrap: true,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 1.5,
                        ),
                        itemCount: _roles.length,
                        itemBuilder: (context, index) {
                          final role = _roles[index];
                          final isSelected = _selectedRole == role['value'];

                          return GestureDetector(
                            onTap: () {
                              setState(() => _selectedRole = role['value']);
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.blue[100]
                                    : Colors.grey[100],
                                border: Border.all(
                                  color: isSelected ? Colors.blue : Colors.grey,
                                  width: 2,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    role['icon'],
                                    size: 24,
                                    color: isSelected ? Colors.blue : Colors.grey,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    role['label'],
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected ? Colors.blue : Colors.grey,
                                    ),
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
                const SizedBox(height: 24),
                // Username field
                TextField(
                  controller: _usernameController,
                  decoration: InputDecoration(
                    hintText: 'Username',
                    prefixIcon: const Icon(Icons.person),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Password field
                TextField(
                  controller: _passwordController,
                  obscureText: !_showPassword,
                  decoration: InputDecoration(
                    hintText: 'Password',
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _showPassword ? Icons.visibility : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() => _showPassword = !_showPassword);
                      },
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Login button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation(Colors.blue),
                            ),
                          )
                        : const Text(
                            'Login',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}
```

### 2. Profile Screen with Logout

[Provided in REALWORLD_BUS_TRACKING_IMPLEMENTATION.md]

### 3. Track Bus Screen

[Provided in REALWORLD_BUS_TRACKING_IMPLEMENTATION.md]

---

## Integration Checklist

### Prerequisites
- [ ] Install dependencies: `google_maps_flutter`, `geolocator`, `web_socket_channel`, `shared_preferences`, `flutter_secure_storage`
- [ ] Google Maps API key configured
- [ ] Add permissions to AndroidManifest.xml and Info.plist

### Database
- [ ] Verify `bus_stops` table exists
- [ ] Verify `depots` table has latitude/longitude
- [ ] Verify `route_stops` table has latitude/longitude
- [ ] Create indexes on latitude/longitude for performance

### Backend
- [ ] Add `/api/buses/track` endpoint
- [ ] Add `/api/nearby/stops` endpoint
- [ ] Add `/api/nearby/depots` endpoint
- [ ] Add `/api/auth/logout` endpoint
- [ ] Add `/api/auth/me` endpoint
- [ ] Test all endpoints with curl

### Frontend
- [ ] Create services: ApiService, AuthService
- [ ] Create models: BusTrackingData, RouteStop, NearbyStop, NearbyDepot, User
- [ ] Implement LoginScreen
- [ ] Implement ProfileScreen
- [ ] Implement TrackBusScreen
- [ ] Implement NearbyStopsScreen
- [ ] Setup main.dart with AuthWrapper

### Testing
- [ ] Test login/logout flow
- [ ] Test bus tracking by number plate
- [ ] Test nearby stops search
- [ ] Test nearby depots search
- [ ] Test map interactions
- [ ] Test real-time updates
- [ ] Test location permissions

---

**All code ready for implementation!** ✅
