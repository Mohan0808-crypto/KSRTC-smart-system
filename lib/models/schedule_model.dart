class ScheduleModel {
  final int? id;
  final String routeId;
  final String busType;
  final String departureTime;
  final String arrivalTime;
  final int frequencyMinutes;
  final List<String> operatingDays; // ALL, WEEKDAYS, WEEKENDS, or specific days
  final bool isFestivalSchedule;
  final DateTime? festivalStartDate;
  final DateTime? festivalEndDate;
  final bool isActive;

  ScheduleModel({
    this.id,
    required this.routeId,
    required this.busType,
    required this.departureTime,
    required this.arrivalTime,
    required this.frequencyMinutes,
    this.operatingDays = const ['ALL'],
    this.isFestivalSchedule = false,
    this.festivalStartDate,
    this.festivalEndDate,
    this.isActive = true,
  });

  factory ScheduleModel.fromJson(Map<String, dynamic> json) {
    List<String> days = [];
    if (json['operating_days'] != null) {
      days = (json['operating_days'] as String).split(',');
    }

    return ScheduleModel(
      id: json['id'],
      routeId: json['route_id'],
      busType: json['bus_type'],
      departureTime: json['departure_time'],
      arrivalTime: json['arrival_time'],
      frequencyMinutes: json['frequency_minutes'] ?? 0,
      operatingDays: days,
      isFestivalSchedule: json['is_festival_schedule'] == 1,
      festivalStartDate: json['festival_start_date'] != null
          ? DateTime.parse(json['festival_start_date'])
          : null,
      festivalEndDate: json['festival_end_date'] != null
          ? DateTime.parse(json['festival_end_date'])
          : null,
      isActive: json['is_active'] == 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'route_id': routeId,
      'bus_type': busType,
      'departure_time': departureTime,
      'arrival_time': arrivalTime,
      'frequency_minutes': frequencyMinutes,
      'operating_days': operatingDays.join(','),
      'is_festival_schedule': isFestivalSchedule ? 1 : 0,
      'festival_start_date': festivalStartDate?.toIso8601String(),
      'festival_end_date': festivalEndDate?.toIso8601String(),
      'is_active': isActive ? 1 : 0,
    };
  }

  bool isOperatingToday() {
    if (operatingDays.contains('ALL')) return true;
    
    final today = DateTime.now();
    final dayName = _getDayName(today.weekday);
    
    return operatingDays.contains(dayName);
  }

  String _getDayName(int weekday) {
    switch (weekday) {
      case 1: return 'MONDAY';
      case 2: return 'TUESDAY';
      case 3: return 'WEDNESDAY';
      case 4: return 'THURSDAY';
      case 5: return 'FRIDAY';
      case 6: return 'SATURDAY';
      case 7: return 'SUNDAY';
      default: return 'UNKNOWN';
    }
  }
}
