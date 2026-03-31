class RouteModel {
  final int? id;
  final String routeId;
  final String routeName;
  final String origin;
  final String destination;
  final double distance;
  final int estimatedDuration; // minutes
  final List<Stop> stops;
  final bool isActive;

  RouteModel({
    this.id,
    required this.routeId,
    required this.routeName,
    required this.origin,
    required this.destination,
    required this.distance,
    required this.estimatedDuration,
    this.stops = const [],
    this.isActive = true,
  });

  factory RouteModel.fromJson(Map<String, dynamic> json) {
    List<Stop> stopsList = [];
    if (json['stops'] != null) {
      stopsList = (json['stops'] as List)
          .map((stop) => Stop.fromJson(stop))
          .toList();
    }

    // Helper to safely convert to double
    double safeDouble(dynamic val) {
      if (val == null) return 0.0;
      if (val is double) return val;
      if (val is int) return val.toDouble();
      if (val is String) return double.tryParse(val) ?? 0.0;
      return 0.0;
    }

    return RouteModel(
      id: json['id'],
      routeId: json['route_id'],
      routeName: json['route_name'],
      origin: json['origin'],
      destination: json['destination'],
      distance: safeDouble(json['distance']),
      estimatedDuration: json['estimated_duration'] ?? 0,
      stops: stopsList,
      isActive: json['is_active'] == 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'route_id': routeId,
      'route_name': routeName,
      'origin': origin,
      'destination': destination,
      'distance': distance,
      'estimated_duration': estimatedDuration,
      'stops': stops.map((stop) => stop.toJson()).toList(),
      'is_active': isActive ? 1 : 0,
    };
  }
}

class Stop {
  final int? id;
  final String stopName;
  final double latitude;
  final double longitude;
  final int stopOrder;
  final int estimatedMinutesFromOrigin;

  Stop({
    this.id,
    required this.stopName,
    required this.latitude,
    required this.longitude,
    required this.stopOrder,
    required this.estimatedMinutesFromOrigin,
  });

  factory Stop.fromJson(Map<String, dynamic> json) {
    // Helper to safely convert to double
    double safeDouble(dynamic val) {
      if (val == null) return 0.0;
      if (val is double) return val;
      if (val is int) return val.toDouble();
      if (val is String) return double.tryParse(val) ?? 0.0;
      return 0.0;
    }
    
    return Stop(
      id: json['id'],
      stopName: json['stop_name'],
      latitude: safeDouble(json['latitude']),
      longitude: safeDouble(json['longitude']),
      stopOrder: json['stop_order'] ?? 0,
      estimatedMinutesFromOrigin: json['estimated_minutes_from_origin'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'stop_name': stopName,
      'latitude': latitude,
      'longitude': longitude,
      'stop_order': stopOrder,
      'estimated_minutes_from_origin': estimatedMinutesFromOrigin,
    };
  }
}
