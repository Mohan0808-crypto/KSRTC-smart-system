class FeedbackModel {
  final int? id;
  final int userId;
  final String username;
  final int? busId;
  final String? busNumber;
  final int? routeId;
  final String? routeName;
  final int? depotId;
  final String? depotLocation;
  final double rating;
  final String category; // SERVICE, CLEANLINESS, DRIVER, PUNCTUALITY, SAFETY
  final String feedbackText;
  final DateTime createdAt;
  final String status; // PENDING, REVIEWED, RESOLVED
  final String? adminResponse;

  FeedbackModel({
    this.id,
    required this.userId,
    required this.username,
    this.busId,
    this.busNumber,
    this.routeId,
    this.routeName,
    this.depotId,
    this.depotLocation,
    required this.rating,
    required this.category,
    required this.feedbackText,
    required this.createdAt,
    this.status = 'PENDING',
    this.adminResponse,
  });

  factory FeedbackModel.fromJson(Map<String, dynamic> json) {
    return FeedbackModel(
      id: json['id'],
      userId: json['user_id'],
      username: json['username'],
      busId: json['bus_id'],
      busNumber: json['bus_number'],
      routeId: json['route_id'],
      routeName: json['route_name'],
      depotId: json['depot_id'],
      depotLocation: json['depot_location'],
      rating: json['rating']?.toDouble() ?? 0.0,
      category: json['category'],
      feedbackText: json['feedback_text'],
      createdAt: DateTime.parse(json['created_at']),
      status: json['status'] ?? 'PENDING',
      adminResponse: json['admin_response'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'username': username,
      'bus_id': busId,
      'bus_number': busNumber,
      'route_id': routeId,
      'route_name': routeName,
      'depot_id': depotId,
      'depot_location': depotLocation,
      'rating': rating,
      'category': category,
      'feedback_text': feedbackText,
      'created_at': createdAt.toIso8601String(),
      'status': status,
      'admin_response': adminResponse,
    };
  }
}
