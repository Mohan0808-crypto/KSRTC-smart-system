class DepotModel {
  final int? id;
  final String depotName;
  final String location;
  final double latitude;
  final double longitude;
  final String? phone;
  final String? email;
  final int totalBuses;
  final int activeBuses;
  final int totalDrivers;
  final bool isActive;

  DepotModel({
    this.id,
    required this.depotName,
    required this.location,
    required this.latitude,
    required this.longitude,
    this.phone,
    this.email,
    this.totalBuses = 0,
    this.activeBuses = 0,
    this.totalDrivers = 0,
    this.isActive = true,
  });

  factory DepotModel.fromJson(Map<String, dynamic> json) {
    return DepotModel(
      id: json['id'],
      depotName: json['depot_name'],
      location: json['location'],
      latitude: json['latitude']?.toDouble() ?? 0.0,
      longitude: json['longitude']?.toDouble() ?? 0.0,
      phone: json['phone'],
      email: json['email'],
      totalBuses: json['total_buses'] ?? 0,
      activeBuses: json['active_buses'] ?? 0,
      totalDrivers: json['total_drivers'] ?? 0,
      isActive: json['is_active'] == 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'depot_name': depotName,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'phone': phone,
      'email': email,
      'total_buses': totalBuses,
      'active_buses': activeBuses,
      'total_drivers': totalDrivers,
      'is_active': isActive ? 1 : 0,
    };
  }
}
