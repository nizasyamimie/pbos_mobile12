import 'package:cloud_firestore/cloud_firestore.dart';

enum ReportType {
  pilotSalary,
  monthlyBooking,
  equipmentUsage,
}

class PilotSalaryReport {
  final String pilotId;
  final String pilotName;
  final int totalFlights;
  final double totalSalary;
  final int month;
  final int year;

  PilotSalaryReport({
    required this.pilotId,
    required this.pilotName,
    required this.totalFlights,
    required this.totalSalary,
    required this.month,
    required this.year,
  });

  Map<String, dynamic> toJson() {
    return {
      'pilotId': pilotId,
      'pilotName': pilotName,
      'totalFlights': totalFlights,
      'totalSalary': totalSalary,
      'month': month,
      'year': year,
    };
  }

  factory PilotSalaryReport.fromJson(Map<String, dynamic> json) {
    return PilotSalaryReport(
      pilotId: json['pilotId'] ?? '',
      pilotName: json['pilotName'] ?? '',
      totalFlights: json['totalFlights'] ?? 0,
      totalSalary: (json['totalSalary'] ?? 0).toDouble(),
      month: json['month'] ?? 0,
      year: json['year'] ?? 0,
    );
  }
}

class MonthlyReport {
  final int month;
  final int year;
  final int totalBookings;
  final int approvedBookings;
  final int cancelledBookings;
  final double totalRevenue;
  final int totalFlights;
  final int totalCustomers;

  MonthlyReport({
    required this.month,
    required this.year,
    required this.totalBookings,
    required this.approvedBookings,
    required this.cancelledBookings,
    required this.totalRevenue,
    required this.totalFlights,
    required this.totalCustomers,
  });

  Map<String, dynamic> toJson() {
    return {
      'month': month,
      'year': year,
      'totalBookings': totalBookings,
      'approvedBookings': approvedBookings,
      'cancelledBookings': cancelledBookings,
      'totalRevenue': totalRevenue,
      'totalFlights': totalFlights,
      'totalCustomers': totalCustomers,
    };
  }

  factory MonthlyReport.fromJson(Map<String, dynamic> json) {
    return MonthlyReport(
      month: json['month'] ?? 0,
      year: json['year'] ?? 0,
      totalBookings: json['totalBookings'] ?? 0,
      approvedBookings: json['approvedBookings'] ?? 0,
      cancelledBookings: json['cancelledBookings'] ?? 0,
      totalRevenue: (json['totalRevenue'] ?? 0).toDouble(),
      totalFlights: json['totalFlights'] ?? 0,
      totalCustomers: json['totalCustomers'] ?? 0,
    );
  }
}
