import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/websocket_service.dart';

class AuthProvider with ChangeNotifier {
  UserModel? _currentUser;
  bool _isAuthenticated = false;

  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _isAuthenticated;
  String? get userRole => _currentUser?.role;

  Future<bool> login({
    required String username,
    required String password,
    required String role,
    String? depotLocation,
  }) async {
    try {
      debugPrint('🔐 Login attempt: username=$username, role=$role');
      final response = await ApiService.login(
        username: username,
        password: password,
        role: role,
        depotLocation: depotLocation,
      );

      debugPrint('📡 Login response: $response');

      if (response['success'] == true) {
        // Backend returns {success, message, data: {token, user}}
        final responseData = response['data'];
        final token = responseData['token'] as String;
        final userData = responseData['user'] as Map<String, dynamic>;

        // Save token
        await ApiService.saveToken(token);

        // Create user model from backend response (includes depot_id, depot_name, location)
        _currentUser = UserModel(
          id: userData['id'],
          username: userData['username'],
          email: userData['email'] ?? '',
          phone: userData['phone'],
          role: userData['role'],
          depotId: userData['depotId'],
          depotName: userData['depot_name'],
          depotLocation: userData['location'] ?? depotLocation,
          isActive: true,
          createdAt: DateTime.now(),
        );
        _isAuthenticated = true;

        debugPrint('✅ Login successful for ${_currentUser!.username}');
        debugPrint('   Role: ${_currentUser!.role}');
        debugPrint('   Depot ID: ${_currentUser!.depotId}');
        debugPrint('   Depot Name: ${_currentUser!.depotName}');
        debugPrint('   Location: ${_currentUser!.depotLocation}');

        // Connect to WebSocket for real-time updates (non-blocking)
        try {
          WebSocketService.connect();
        } catch (e) {
          debugPrint('⚠️ WebSocket connection failed: $e');
        }

        notifyListeners();
        return true;
      }
      debugPrint('❌ Login failed: success flag not true');
      return false;
    } catch (e) {
      debugPrint('❌ Login error: $e');
      return false;
    }
  }

  Future<bool> register({
    required String username,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final response = await ApiService.register(
        username: username,
        email: email,
        phone: phone,
        password: password,
      );

      if (response['success'] == true) {
        final userData = response['data']['user'];
        final token = response['data']['token'];

        // Save token
        await ApiService.saveToken(token);

        // Create user model
        _currentUser = UserModel(
          id: userData['id'],
          username: userData['username'],
          email: userData['email'],
          phone: userData['phone'],
          role: userData['role'],
          isActive: true,
          createdAt: DateTime.now(),
        );
        _isAuthenticated = true;

        // Connect to WebSocket
        WebSocketService.connect();

        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Registration error: $e');
      return false;
    }
  }

  Future<void> logout(BuildContext context) async {
    // Disconnect WebSocket
    WebSocketService.disconnect();

    // Remove token
    await ApiService.removeToken();

    _currentUser = null;
    _isAuthenticated = false;
    notifyListeners();

    // Navigate to role selection screen
    if (context.mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
    }
  }

  Future<void> updateProfile(UserModel user) async {
    _currentUser = user;
    notifyListeners();
  }

  // Refresh user data from server
  Future<void> refreshUser() async {
    try {
      final response =
          await ApiService.get('/user/profile', requiresAuth: true);
      if (response['success'] == true && response['data'] != null) {
        final userData = response['data'];
        _currentUser = UserModel(
          id: userData['id'],
          username: userData['username'],
          email: userData['email'] ?? '',
          phone: userData['phone'] ?? '',
          role: userData['role'],
          depotId: userData['depot_id'],
          depotName: userData['depot_name'],
          depotLocation: userData['location'],
          isActive: true,
          createdAt:
              DateTime.tryParse(userData['created_at'] ?? '') ?? DateTime.now(),
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error refreshing user: $e');
    }
  }

  // Get user as map for compatibility
  Map<String, dynamic>? get user {
    if (_currentUser == null) return null;
    return {
      'id': _currentUser!.id,
      'username': _currentUser!.username,
      'full_name':
          _currentUser!.username, // Using username as full_name for now
      'email': _currentUser!.email,
      'phone': _currentUser!.phone,
      'role': _currentUser!.role,
      'depot_id': _currentUser!.depotId,
      'depot_name': _currentUser!.depotName,
      'location': _currentUser!.depotLocation,
    };
  }

  // Verify stored token and restore session
  Future<bool> verifyAndRestoreSession() async {
    try {
      final response = await ApiService.verifyToken();

      if (response['success'] == true) {
        final userData = response['data']['user'];
        _currentUser = UserModel(
          id: userData['id'],
          username: userData['username'],
          email: userData['email'] ?? '',
          phone: userData['phone'],
          role: userData['role'],
          isActive: true,
          createdAt: DateTime.now(),
        );
        _isAuthenticated = true;

        // Reconnect WebSocket
        WebSocketService.connect();

        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Session verification error: $e');
      return false;
    }
  }
}
