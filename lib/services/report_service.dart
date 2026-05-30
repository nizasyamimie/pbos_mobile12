import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/report_model.dart';
import '../model/flight_event_model.dart';

class ReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ── Pilot Salary Report ──────────────────────────────────────────────────────

  /// Generates pilot salary report for any given month/year (past or future).
  Future<List<PilotSalaryReport>> generatePilotSalaryReport({
    required int month,
    required int year,
  }) async {
    
    try {
      final startDate = DateTime(year, month, 1);
      final endDate   = DateTime(year, month + 1, 0, 23, 59, 59);

      final eventsSnapshot = await _firestore
          .collection('flight_events')
          .where('status', isEqualTo: 'completed')
          .where('scheduledDate',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('scheduledDate',
              isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .get();

      // Group completed flights by pilot
      final Map<String, List<FlightEventModel>> pilotFlights = {};

      for (final doc in eventsSnapshot.docs) {
        final event   = FlightEventModel.fromFirestore(doc);
        final pilotId = event.assignedPilotId;
        if (pilotId == null || pilotId.isEmpty) continue;
        pilotFlights.putIfAbsent(pilotId, () => []).add(event);
      }

      // Resolve pilot names and build reports
      const double salaryPerFlight = 100.0;
      final List<PilotSalaryReport> reports = [];

      for (final entry in pilotFlights.entries) {
        final pilotDoc = await _firestore
            .collection('pilots')
            .doc(entry.key)
            .get();

        if (!pilotDoc.exists) continue;

        final pilotName = pilotDoc.data()?['name'] as String? ?? 'Unknown Pilot';

        reports.add(PilotSalaryReport(
          pilotId:      entry.key,
          pilotName:    pilotName,
          totalFlights: entry.value.length,
          totalSalary:  entry.value.length * salaryPerFlight,
          month:        month,
          year:         year,
        ));
      }

      reports.sort((a, b) => b.totalSalary.compareTo(a.totalSalary));
      return reports;
    } catch (e) {
      throw Exception('Failed to generate pilot salary report: $e');
    }
  }

  // ── Monthly Booking Report ───────────────────────────────────────────────────

  /// Generates monthly booking report.
  ///
  /// - Revenue    → derived from completed flights (flight_events where status = 'completed')
  /// - Cancelled  → from flight_events where status = 'cancelled'
  /// - Approved   → from bookings where status = 'approved'
  Future<MonthlyReport> generateMonthlyReport({
    required int month,
    required int year,
  }) async {
    try {
      final startDate = DateTime(year, month, 1);
      final endDate   = DateTime(year, month + 1, 0, 23, 59, 59);

      // ── 1. Bookings ────────────────────────────────────────────────────────
      final bookingsSnapshot = await _firestore
          .collection('bookings')
          .where('createdAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('createdAt',
              isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .get();

      int totalBookings    = bookingsSnapshot.docs.length;
      int approvedBookings = 0;
      final Set<String> uniqueCustomers = {};

      for (final doc in bookingsSnapshot.docs) {
        final data   = doc.data();
        final status = data['status'] as String? ?? '';

        if (status == 'approved') approvedBookings++;

        final userId = data['userId'] as String? ?? '';
        if (userId.isNotEmpty) uniqueCustomers.add(userId);
      }

      // ── 2. Completed flights → drives revenue ──────────────────────────────
      final completedSnapshot = await _firestore
          .collection('flight_events')
          .where('scheduledDate',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('scheduledDate',
              isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .where('status', isEqualTo: 'completed')
          .get();

      final int    totalFlights  = completedSnapshot.docs.length;
      final double totalRevenue  = totalFlights * 180.0;

      // ── 3. Cancelled flights from flight_events ────────────────────────────
      final cancelledSnapshot = await _firestore
          .collection('flight_events')
          .where('scheduledDate',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('scheduledDate',
              isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .where('status', isEqualTo: 'cancelled')
          .get();

      return MonthlyReport(
        month:             month,
        year:              year,
        totalBookings:     totalBookings,
        approvedBookings:  approvedBookings,
        cancelledBookings: cancelledSnapshot.docs.length,
        totalRevenue:      totalRevenue,
        totalFlights:      totalFlights,
        totalCustomers:    uniqueCustomers.length,
      );
    } catch (e) {
      throw Exception('Failed to generate monthly report: $e');
    }
  }
} 