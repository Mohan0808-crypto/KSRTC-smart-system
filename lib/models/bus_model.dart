class BusModel {
  final int? id;
  final String busNumber;
  final String numberPlate;
  final String busType; // EXPRESS or NON_EXPRESS
  final String routeId;
  final int depotId;
  final int? driverId;
  final String? driverName;
  final String status; // ON_TIME, DELAYED, FAST, TRAFFIC
  final double? currentLat;
  final double? currentLng;
  final DateTime? lastUpdated;
  final int? crowdLevel; // 0-100
  final String? nextStop;
  final DateTime? estimatedArrival;
  final int? delayMinutes;
  final bool isActive;
  final double? speedKmph;

  BusModel({
    this.id,
    required this.busNumber,
    required this.numberPlate,
    required this.busType,
    required this.routeId,
    required this.depotId,
    this.driverId,
    this.driverName,
    this.status = 'ON_TIME',
    this.currentLat,
    this.currentLng,
    this.lastUpdated,
    this.crowdLevel,
    this.nextStop,
    this.estimatedArrival,
    this.delayMinutes,
    this.isActive = true,
    this.speedKmph,
  });

  factory BusModel.fromJson(Map<String, dynamic> json) {
    // Helper to safely convert to double
    double? safeDouble(dynamic val) {
      if (val == null) return null;
      if (val is double) return val;
      if (val is int) return val.toDouble();
      if (val is String) return double.tryParse(val);
      return null;
    }

    // Helper to safely convert route_id to string
    String safeRouteId(dynamic val) {
      if (val == null) return '';
      if (val is String) return val;
      if (val is int) return val.toString();
      return val.toString();
    }
    
    return BusModel(
      id: json['id'],
      busNumber: json['bus_number'],
      numberPlate: json['number_plate'],
      busType: json['bus_type'],
      routeId: safeRouteId(json['route_id']),
      depotId: json['depot_id'],
      driverId: json['driver_id'],
      driverName: json['driver_name'],
      status: json['status'] ?? 'ON_TIME',
      currentLat: safeDouble(json['current_lat']),
      currentLng: safeDouble(json['current_lng']),
      lastUpdated: json['last_updated'] != null
          ? DateTime.parse(json['last_updated'])
          : null,
      crowdLevel: json['crowd_level'],
      nextStop: json['next_stop'],
      estimatedArrival: json['estimated_arrival'] != null
          ? DateTime.parse(json['estimated_arrival'])
          : null,
      delayMinutes: json['delay_minutes'],
      isActive: json['is_active'] == 1,
      speedKmph: safeDouble(json['speed_kmph']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bus_number': busNumber,
      'number_plate': numberPlate,
      'bus_type': busType,
      'route_id': routeId,
      'depot_id': depotId,
      'driver_id': driverId,
      'driver_name': driverName,
      'status': status,
      'current_lat': currentLat,
      'current_lng': currentLng,
      'last_updated': lastUpdated?.toIso8601String(),
      'crowd_level': crowdLevel,
      'next_stop': nextStop,
      'estimated_arrival': estimatedArrival?.toIso8601String(),
      'delay_minutes': delayMinutes,
      'is_active': isActive ? 1 : 0,
      'speed_kmph': speedKmph,
    };
  }

  String getStatusEmoji() {
    switch (status) {
      case 'FAST':
        return '⚡';
      case 'DELAYED':
        return '🐌';
      case 'TRAFFIC':
        return '🚦';
      default:
        return '✓';
    }
  }

  String getCrowdStatus() {
    if (crowdLevel == null) return 'Unknown';
    if (crowdLevel! < 30) return 'Low';
    if (crowdLevel! < 70) return 'Moderate';
    return 'High';
  }
}
