class UserModel {
  final int? id;
  final String username;
  final String email;
  final String? password;
  final String role;
  final String? phone;
  final int? depotId;
  final String? depotName;
  final String? depotLocation;
  final DateTime? createdAt;
  final bool isActive;

  UserModel({
    this.id,
    required this.username,
    required this.email,
    this.password,
    required this.role,
    this.phone,
    this.depotId,
    this.depotName,
    this.depotLocation,
    this.createdAt,
    this.isActive = true,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      username: json['username'],
      email: json['email'],
      role: json['role'],
      phone: json['phone'],
      depotId: json['depot_id'],
      depotName: json['depot_name'],
      depotLocation: json['depot_location'] ?? json['location'],
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : null,
      isActive: json['is_active'] == 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'password': password,
      'role': role,
      'phone': phone,
      'depot_id': depotId,
      'depot_name': depotName,
      'depot_location': depotLocation,
      'location': depotLocation,
      'created_at': createdAt?.toIso8601String(),
      'is_active': isActive ? 1 : 0,
    };
  }

  UserModel copyWith({
    int? id,
    String? username,
    String? email,
    String? password,
    String? role,
    String? phone,
    int? depotId,
    String? depotName,
    String? depotLocation,
    DateTime? createdAt,
    bool? isActive,
  }) {
    return UserModel(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      password: password ?? this.password,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      depotId: depotId ?? this.depotId,
      depotName: depotName ?? this.depotName,
      depotLocation: depotLocation ?? this.depotLocation,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
    );
  }
}
