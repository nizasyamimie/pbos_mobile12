import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/report_model.dart';
import '../model/flight_event_model.dart';

class ReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Generate pilot salary report for a specific month
  Future<List<PilotSalaryReport>> generatePilotSalaryReport({
    required int month,
    required int year,
  }) async {
    try {
      final startDate = DateTime(year, month, 1);
      final endDate = DateTime(year, month + 1, 0, 23, 59, 59);

      final eventsSnapshot = await _firestore
          .collection('flight_events')
          .where('status', isEqualTo: 'completed')
          .where('scheduledDate',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('scheduledDate',
              isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .get();

      // Group flights by pilot
      final Map<String, List<FlightEventModel>> pilotFlights = {};

      for (var doc in eventsSnapshot.docs) {
        final event = FlightEventModel.fromFirestore(doc);
        final pilotId = event.assignedPilotId;

        if (pilotId == null || pilotId.isEmpty) continue;

        pilotFlights.putIfAbsent(pilotId, () => []);
        pilotFlights[pilotId]!.add(event);
      }

      // Calculate salary for each pilot
      final List<PilotSalaryReport> reports = [];
      const double salaryPerFlight = 100.0;

      for (var entry in pilotFlights.entries) {
        final pilotDoc = await _firestore
            .collection('pilots')
            .doc(entry.key)
            .get();

        if (!pilotDoc.exists) continue;

        final pilotName = pilotDoc.data()?['name'] ?? 'Unknown Pilot';

        reports.add(PilotSalaryReport(
          pilotId: entry.key,
          pilotName: pilotName,
          totalFlights: entry.value.length,
          totalSalary: entry.value.length * salaryPerFlight,
          month: month,
          year: year,
        ));
      }

      // Sort by total salary descending
      reports.sort((a, b) => b.totalSalary.compareTo(a.totalSalary));

      return reports;
    } catch (e) {
      throw Exception('Failed to generate pilot salary report: $e');
    }
  }

  /// Generate monthly booking report
  Future<MonthlyReport> generateMonthlyReport({
    required int month,
    required int year,
  }) async {
    try {
      final startDate = DateTime(year, month, 1);
      final endDate = DateTime(year, month + 1, 0, 23, 59, 59);

      // Get all bookings for the month
      final bookingsSnapshot = await _firestore
          .collection('bookings')
          .where('createdAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('createdAt',
              isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .get();

      int totalBookings = bookingsSnapshot.docs.length;
      int approvedBookings = 0;
      int cancelledBookings = 0;
      double totalRevenue = 0.0;
      final Set<String> uniqueCustomers = {};

      for (var doc in bookingsSnapshot.docs) {
        final data = doc.data();
        final status = data['status'] as String? ?? '';

        if (status == 'approved') {
          approvedBookings++;
          totalRevenue += 180.0;
        }
        if (status == 'rejected') {
          cancelledBookings++;
        }

        final userId = data['userId'] as String? ?? '';
        if (userId.isNotEmpty) {
          uniqueCustomers.add(userId);
        }
      }

      // Get total completed flights for the month
      final eventsSnapshot = await _firestore
          .collection('flight_events')
          .where('scheduledDate',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('scheduledDate',
              isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .where('status', isEqualTo: 'completed')
          .get();

      return MonthlyReport(
        month: month,
        year: year,
        totalBookings: totalBookings,
        approvedBookings: approvedBookings,
        cancelledBookings: cancelledBookings,
        totalRevenue: totalRevenue,
        totalFlights: eventsSnapshot.docs.length,
        totalCustomers: uniqueCustomers.length,
      );
    } catch (e) {
      throw Exception('Failed to generate monthly report: $e');
    }
  }
}