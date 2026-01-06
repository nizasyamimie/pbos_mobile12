// lib/models/flight_model.dart
class Flight {
  final String id;
  final DateTime date;
  final String timeRange;
  final String status;
  final String location;
  
  Flight({
    required this.id,
    required this.date,
    required this.timeRange,
    required this.status,
    required this.location,
  });
  
  factory Flight.fromJson(Map<String, dynamic> json, String id) {
    return Flight(
      id: id,
      date: DateTime.parse(json['date']),
      timeRange: json['timeRange'],
      status: json['status'],
      location: json['location'],
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(),
      'timeRange': timeRange,
      'status': status,
      'location': location,
    };
  }
}