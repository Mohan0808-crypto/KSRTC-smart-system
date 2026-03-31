class PassModel {
  final int? id;
  final int userId;
  final String passType; // DAILY, WEEKLY, MONTHLY
  final String origin;
  final String destination;
  final double distance;
  final double fare;
  final DateTime purchaseDate;
  final DateTime validFrom;
  final DateTime validUntil;
  final bool isActive;
  final double co2Saved;

  PassModel({
    this.id,
    required this.userId,
    required this.passType,
    required this.origin,
    required this.destination,
    required this.distance,
    required this.fare,
    required this.purchaseDate,
    required this.validFrom,
    required this.validUntil,
    this.isActive = true,
    this.co2Saved = 0.0,
  });

  factory PassModel.fromJson(Map<String, dynamic> json) {
    // Helper to safely convert to double
    double safeDouble(dynamic val) {
      if (val == null) return 0.0;
      if (val is double) return val;
      if (val is int) return val.toDouble();
      if (val is String) return double.tryParse(val) ?? 0.0;
      return 0.0;
    }
    
    return PassModel(
      id: json['id'],
      userId: json['user_id'],
      passType: json['pass_type'],
      origin: json['origin'],
      destination: json['destination'],
      distance: safeDouble(json['distance']),
      fare: safeDouble(json['fare']),
      purchaseDate: DateTime.parse(json['purchase_date']),
      validFrom: DateTime.parse(json['valid_from']),
      validUntil: DateTime.parse(json['valid_until']),
      isActive: json['is_active'] == 1,
      co2Saved: safeDouble(json['co2_saved']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'pass_type': passType,
      'origin': origin,
      'destination': destination,
      'distance': distance,
      'fare': fare,
      'purchase_date': purchaseDate.toIso8601String(),
      'valid_from': validFrom.toIso8601String(),
      'valid_until': validUntil.toIso8601String(),
      'is_active': isActive ? 1 : 0,
      'co2_saved': co2Saved,
    };
  }

  bool isValid() {
    final now = DateTime.now();
    return isActive && now.isAfter(validFrom) && now.isBefore(validUntil);
  }

  int daysRemaining() {
    return validUntil.difference(DateTime.now()).inDays;
  }
}
