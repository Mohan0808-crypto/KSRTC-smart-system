class DriverModel {
  final int? id;
  final String driverName;
  final String licenseNumber;
  final String phone;
  final int depotId;
  final String? depotLocation;
  final int? currentBusId;
  final String? currentBusNumber;
  final String? currentRoute;
  final bool isOnTrip;
  final DateTime? tripStartTime;
  final DateTime? lastLocationUpdate;
  final bool isActive;

  DriverModel({
    this.id,
    required this.driverName,
    required this.licenseNumber,
    required this.phone,
    required this.depotId,
    this.depotLocation,
    this.currentBusId,
    this.currentBusNumber,
    this.currentRoute,
    this.isOnTrip = false,
    this.tripStartTime,
    this.lastLocationUpdate,
    this.isActive = true,
  });

  factory DriverModel.fromJson(Map<String, dynamic> json) {
    return DriverModel(
      id: json['id'],
      driverName: json['driver_name'],
      licenseNumber: json['license_number'],
      phone: json['phone'],
      depotId: json['depot_id'],
      depotLocation: json['depot_location'],
      currentBusId: json['current_bus_id'],
      currentBusNumber: json['current_bus_number'],
      currentRoute: json['current_route'],
      isOnTrip: json['is_on_trip'] == 1,
      tripStartTime: json['trip_start_time'] != null
          ? DateTime.parse(json['trip_start_time'])
          : null,
      lastLocationUpdate: json['last_location_update'] != null
          ? DateTime.parse(json['last_location_update'])
          : null,
      isActive: json['is_active'] == 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'driver_name': driverName,
      'license_number': licenseNumber,
      'phone': phone,
      'depot_id': depotId,
      'depot_location': depotLocation,
      'current_bus_id': currentBusId,
      'current_bus_number': currentBusNumber,
      'current_route': currentRoute,
      'is_on_trip': isOnTrip ? 1 : 0,
      'trip_start_time': tripStartTime?.toIso8601String(),
      'last_location_update': lastLocationUpdate?.toIso8601String(),
      'is_active': isActive ? 1 : 0,
    };
  }
}
