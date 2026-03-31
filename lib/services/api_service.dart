import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';

class ApiService {
  static final String baseUrl = AppConstants.baseUrl;

  // Get stored token
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  // Save token
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  // Remove token
  static Future<void> removeToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  // Get headers with auth token
  static Future<Map<String, String>> getHeaders(
      {bool includeAuth = false}) async {
    final headers = {
      'Content-Type': 'application/json',
    };

    if (includeAuth) {
      final token = await getToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  // POST request
  static Future<Map<String, dynamic>> post(
    String endpoint,
    Map<String, dynamic> body, {
    bool requiresAuth = false,
  }) async {
    try {
      debugPrint('📤 API POST: $baseUrl$endpoint');
      debugPrint('📦 Body: ${jsonEncode(body)}');

      final headers = await getHeaders(includeAuth: requiresAuth);
      final response = await http
          .post(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
        body: jsonEncode(body),
      )
          .timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          debugPrint('⏰ Request timeout to $baseUrl$endpoint');
          throw TimeoutException('Request timeout');
        },
      );

      debugPrint('📥 Response status: ${response.statusCode}');
      debugPrint('📥 Response body: ${response.body}');

      return _handleResponse(response);
    } catch (e) {
      debugPrint('❌ API Error: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  // GET request
  static Future<Map<String, dynamic>> get(
    String endpoint, {
    bool requiresAuth = false,
    Map<String, String>? queryParams,
  }) async {
    try {
      final headers = await getHeaders(includeAuth: requiresAuth);
      var uri = Uri.parse('$baseUrl$endpoint');

      if (queryParams != null) {
        uri = uri.replace(queryParameters: queryParams);
      }

      final response = await http.get(uri, headers: headers);

      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // PUT request
  static Future<Map<String, dynamic>> put(
    String endpoint,
    Map<String, dynamic> body, {
    bool requiresAuth = false,
  }) async {
    try {
      final headers = await getHeaders(includeAuth: requiresAuth);
      final response = await http.put(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
        body: jsonEncode(body),
      );

      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // DELETE request
  static Future<Map<String, dynamic>> delete(
    String endpoint, {
    bool requiresAuth = false,
  }) async {
    try {
      final headers = await getHeaders(includeAuth: requiresAuth);
      final response = await http.delete(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
      );

      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // Handle HTTP response
  static Map<String, dynamic> _handleResponse(http.Response response) {
    try {
      debugPrint('📥 Response status: ${response.statusCode}');
      debugPrint('📥 Response body: ${response.body}');

      final decoded = jsonDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        // If the response is a Map, return it
        if (decoded is Map<String, dynamic>) {
          debugPrint('✅ _handleResponse returning Map: $decoded');
          return decoded;
        }
        // If the response is a List, wrap it
        else if (decoded is List) {
          debugPrint(
              '✅ _handleResponse wrapping List (${decoded.length} items)');
          return {
            'success': true,
            'data': decoded,
          };
        }
        // Other types
        else {
          return {
            'success': true,
            'data': decoded,
          };
        }
      } else {
        // Error responses
        if (decoded is Map<String, dynamic>) {
          return {
            'success': false,
            'error': decoded['error'] ?? 'Request failed',
            'statusCode': response.statusCode,
          };
        } else {
          return {
            'success': false,
            'error': 'Request failed',
            'statusCode': response.statusCode,
          };
        }
      }
    } catch (e) {
      debugPrint('❌ Parse error: $e');
      return {
        'success': false,
        'error': 'Failed to parse response: $e',
        'statusCode': response.statusCode,
      };
    }
  }

  // Authentication APIs
  static Future<Map<String, dynamic>> register({
    required String username,
    required String email,
    required String phone,
    required String password,
  }) async {
    return await post('/auth/register', {
      'username': username,
      'email': email,
      'phone': phone,
      'password': password,
    });
  }

  static Future<Map<String, dynamic>> login({
    required String username,
    required String password,
    required String role,
    String? depotLocation,
  }) async {
    debugPrint('📤 API: POST /auth/login with username=$username, role=$role');
    final result = await post('/auth/login', {
      'username': username,
      'password': password,
      'role': role,
      if (depotLocation != null) 'depotLocation': depotLocation,
    });
    debugPrint('📥 API: /auth/login response: $result');
    return result;
  }

  static Future<Map<String, dynamic>> verifyToken() async {
    return await get('/auth/verify', requiresAuth: true);
  }

  // Bus APIs
  static Future<Map<String, dynamic>> getBuses({
    String? status,
    String? routeId,
    int? depotId,
  }) async {
    final params = <String, String>{};
    if (status != null) params['status'] = status;
    if (routeId != null) params['routeId'] = routeId;
    if (depotId != null) params['depotId'] = depotId.toString();

    return await get('/buses', requiresAuth: true, queryParams: params);
  }

  static Future<Map<String, dynamic>> getBusById(int id) async {
    return await get('/buses/$id', requiresAuth: true);
  }

  static Future<Map<String, dynamic>> getBusesByRoute(String routeId) async {
    return await get('/buses/route/$routeId', requiresAuth: true);
  }

  static Future<Map<String, dynamic>> updateBusLocation({
    required int busId,
    required double latitude,
    required double longitude,
    String? status,
    int? crowdLevel,
    String? nextStop,
    String? estimatedArrival,
    int? delayMinutes,
    String? busNumber,
    String? numberPlate,
    String? driverName,
    String? routeName,
  }) async {
    return await put(
        '/buses/$busId/location',
        {
          'latitude': latitude,
          'longitude': longitude,
          if (status != null) 'status': status,
          if (crowdLevel != null) 'crowdLevel': crowdLevel,
          if (nextStop != null) 'nextStop': nextStop,
          if (estimatedArrival != null) 'estimatedArrival': estimatedArrival,
          if (delayMinutes != null) 'delayMinutes': delayMinutes,
          if (busNumber != null) 'busNumber': busNumber,
          if (numberPlate != null) 'numberPlate': numberPlate,
          if (driverName != null) 'driverName': driverName,
          if (routeName != null) 'routeName': routeName,
        },
        requiresAuth: true);
  }

  // Route APIs
  static Future<Map<String, dynamic>> getRoutes() async {
    return await get('/routes', requiresAuth: true);
  }

  static Future<Map<String, dynamic>> searchRoutes({
    required String origin,
    required String destination,
  }) async {
    return await get('/routes/search',
        requiresAuth: true,
        queryParams: {'origin': origin, 'destination': destination});
  }

  // Depot APIs
  static Future<Map<String, dynamic>> getDepots({String? query}) async {
    final params = <String, String>{};
    if (query != null && query.trim().isNotEmpty) {
      params['query'] = query.trim();
    }
    // Don't require auth - needed for login screen depot selection
    return await get('/depots', requiresAuth: false, queryParams: params);
  }

  static Future<Map<String, dynamic>> createDepot({
    required String depotName,
    required String location,
    double? latitude,
    double? longitude,
    String? phone,
  }) async {
    return await post(
        '/depots',
        {
          'depotName': depotName,
          'location': location,
          if (latitude != null) 'latitude': latitude,
          if (longitude != null) 'longitude': longitude,
          if (phone != null) 'phone': phone,
        },
        requiresAuth: true);
  }

  // Depot admin APIs (super admin)
  static Future<Map<String, dynamic>> listDepotAdmins() async {
    return await get('/auth/depot-admins', requiresAuth: true);
  }

  static Future<Map<String, dynamic>> getAllUsers() async {
    return await get('/admin/users', requiresAuth: true);
  }

  static Future<Map<String, dynamic>> getAllDrivers() async {
    return await get('/admin/drivers', requiresAuth: true);
  }

  static Future<Map<String, dynamic>> createDepotAdmin({
    required String username,
    required String email,
    required String phone,
    required String password,
  }) async {
    return await post(
        '/auth/create-depot-admin',
        {
          'username': username,
          'email': email,
          'phone': phone,
          'password': password,
        },
        requiresAuth: true);
  }

  static Future<Map<String, dynamic>> getRouteStops(String routeId) async {
    return await get('/routes/$routeId/stops', requiresAuth: true);
  }

  static Future<Map<String, dynamic>> getNearbyStops(double lat, double lng,
      {double radius = 5}) async {
    return await get(
      '/routes/nearby/$lat/$lng',
      requiresAuth: true,
      queryParams: {'radius': radius.toString()},
    );
  }

  // Schedule APIs
  static Future<Map<String, dynamic>> getSchedules({
    String? routeId,
    int? busId,
    int? depotId,
    String? assignedDate,
    String? location,
  }) async {
    final params = <String, String>{};
    if (routeId != null) params['routeId'] = routeId;
    if (busId != null) params['busId'] = busId.toString();
    if (depotId != null) params['depotId'] = depotId.toString();
    if (assignedDate != null) params['assigned_date'] = assignedDate;
    if (location != null && location.trim().isNotEmpty) {
      params['location'] = location.trim();
    }

    return await get('/schedules', requiresAuth: true, queryParams: params);
  }

  // Feedback APIs
  static Future<Map<String, dynamic>> submitFeedback({
    required String category,
    required double rating,
    String? busNumber,
    String? routeId,
    required String feedbackText,
  }) async {
    return await post(
        '/feedback',
        {
          'category': category,
          'rating': rating,
          if (busNumber != null) 'busNumber': busNumber,
          if (routeId != null) 'routeId': routeId,
          'feedbackText': feedbackText,
        },
        requiresAuth: true);
  }

  static Future<Map<String, dynamic>> getMyFeedback() async {
    return await get('/feedback/my', requiresAuth: true);
  }

  // Contact APIs
  static Future<Map<String, dynamic>> submitContactMessage({
    required String name,
    required String email,
    required String phone,
    required String message,
  }) async {
    return await post(
        '/contact',
        {
          'name': name,
          'email': email,
          'phone': phone,
          'message': message,
        },
        requiresAuth: true);
  }

  // Pass APIs
  static Future<Map<String, dynamic>> getMyPasses() async {
    return await get('/passes/my', requiresAuth: true);
  }

  static Future<Map<String, dynamic>> purchasePass({
    required String passType,
    required String origin,
    required String destination,
    required double amount,
    double? distance,
    required String startDate,
    required String endDate,
    required String paymentMethod,
    String? transactionId,
    String? passengerName,
    String? govtIdType,
    String? govtIdNumber,
    String? govtIdLast4,
  }) async {
    return await post(
        '/passes',
        {
          'passType': passType,
          'origin': origin,
          'destination': destination,
          'amount': amount,
          if (distance != null) 'distance': distance,
          'startDate': startDate,
          'endDate': endDate,
          'paymentMethod': paymentMethod,
          if (transactionId != null) 'transactionId': transactionId,
          if (passengerName != null) 'passengerName': passengerName,
          // Send both legacy and new field names to keep backend compatibility
          if (govtIdType != null) 'govtIdType': govtIdType,
          if (govtIdType != null) 'documentType': govtIdType,
          if (govtIdNumber != null) 'govtIdNumber': govtIdNumber,
          if (govtIdNumber != null) 'documentNumber': govtIdNumber,
          if (govtIdLast4 != null) 'govtIdLast4': govtIdLast4,
          if (govtIdLast4 != null) 'documentLastDigits': govtIdLast4,
        },
        requiresAuth: true);
  }
}
