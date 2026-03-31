import 'package:flutter/foundation.dart';

class AppConstants {
  // API Configuration
  static const String _defaultMobileApi = 'http://192.168.31.78:3000/api';
  static const String _defaultWebDevApi = 'http://localhost:3000/api';
  static const String baseUrl = kIsWeb
      ? (kReleaseMode
          ? const String.fromEnvironment('API_BASE_URL', defaultValue: '/api')
          : const String.fromEnvironment(
              'API_BASE_URL',
              defaultValue: _defaultWebDevApi,
            ))
      : const String.fromEnvironment(
          'API_BASE_URL',
          defaultValue: _defaultMobileApi,
        );
  static const String apiVersion = 'v1';

  // Database Configuration
  static const String dbHost = 'localhost';
  static const int dbPort = 3306;
  static const String dbName = 'ksrtc_smart_transport';
  static const String dbUser = 'root';
  static const String dbPassword = '';

  // User Roles
  static const String roleUser = 'USER';
  static const String roleDepot = 'DEPOT';
  static const String roleDriver = 'DRIVER';
  static const String roleSuperAdmin = 'SUPER_ADMIN';

  // Bus Types
  static const String busTypeExpress = 'EXPRESS';
  static const String busTypeNonExpress = 'NON_EXPRESS';

  // Bus Status
  static const String busStatusOnTime = 'ON_TIME';
  static const String busStatusDelayed = 'DELAYED';
  static const String busStatusFast = 'FAST';
  static const String busStatusTraffic = 'TRAFFIC';

  // Pass Types
  static const String passTypeDaily = 'DAILY';
  static const String passTypeWeekly = 'WEEKLY';
  static const String passTypeMonthly = 'MONTHLY';

  // Map Configuration
  static const double defaultZoom = 14.0;
  static const double defaultLatitude = 12.9716;
  static const double defaultLongitude = 77.5946;

  // Timing Configuration
  static const String firstBusTime = '04:00';
  static const String lastBusTimeDefault = '22:00';
  static const String lastBusTimeExtended = '23:00';

  // Distance calculation (Pollution Saved)
  static const double co2SavedPerKm = 0.15; // kg CO2 saved per km by bus vs car

  // Update Intervals
  static const int locationUpdateInterval = 5; // seconds
  static const int etaUpdateInterval = 30; // seconds
}
