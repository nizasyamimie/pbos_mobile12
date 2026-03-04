import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/flight_event_model.dart';

class FlightEventService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get all flight events
  Stream<List<FlightEventModel>> getAllFlightEvents() {
    return _firestore
        .collection('flight_events')
        .orderBy('scheduledDate', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => FlightEventModel.fromFirestore(doc))
            .toList());
  }

  /// Get flight events by status
  Future<List<FlightEventModel>> getFlightEventsByStatus(
    FlightStatus status,
  ) async {
    final snapshot = await _firestore
        .collection('flight_events')
        .where('status', isEqualTo: status.name)
        .orderBy('scheduledDate', descending: false)
        .get();

    return snapshot.docs
        .map((doc) => FlightEventModel.fromFirestore(doc))
        .toList();
  }

  /// Get flight events by pilot for pilot view their assigned flights
  Stream<List<FlightEventModel>> getFlightEventsByPilot(String pilotId) {
    return _firestore
        .collection('flight_events')
        .where('assignedPilotId', isEqualTo: pilotId)
        .orderBy('scheduledDate', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => FlightEventModel.fromFirestore(doc))
            .toList());
  }

  /// Get single flight event by ID
  Future<FlightEventModel?> getFlightEventById(String eventId) async {
    final doc = await _firestore.collection('flight_events').doc(eventId).get();
    if (!doc.exists) return null;
    return FlightEventModel.fromFirestore(doc);
  }

  /// Create flight event from approved booking
  Future<FlightEventModel> createFlightEvent({
    required String slotId,
    required String bookingId,
    required DateTime scheduledDate,
    required String timeRange,
    required List<String> customerIds,
  }) async {
    try {
      final eventData = FlightEventModel(
        id: '',
        slotId: slotId,
        bookingId: bookingId,
        scheduledDate: scheduledDate,
        timeRange: timeRange,
        customerIds: customerIds,
        status: FlightStatus.weatherCheck,
        createdAt: Timestamp.now(),
      );

      final docRef =
          await _firestore.collection('flight_events').add(eventData.toJson());

      return FlightEventModel.fromFirestore(await docRef.get());
    } catch (e) {
      throw Exception('Failed to create flight event: $e');
    }
  }

  /// Save weather/safety checks and move state accordingly.
  Future<void> updateSafetyChecks({
    required String eventId,
    required Map<String, bool> checks,
  }) async {
    try {
      final weatherSafe = checks['weather'] == true;
      final isSafe = weatherSafe;

      await _firestore.collection('flight_events').doc(eventId).update({
        'safetyChecks': checks,
        'safetyStatus': isSafe ? SafetyStatus.safe.name : SafetyStatus.notSafe.name,
        'status': isSafe
            ? FlightStatus.readyForAssignment.name
            : FlightStatus.weatherUnsafe.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update safety checks: $e');
    }
  }

  /// Assign pilot to flight event
  Future<void> assignPilot({
    required String eventId,
    required String pilotId,
  }) async {
    try {
      await _firestore.collection('flight_events').doc(eventId).update({
        'assignedPilotId': pilotId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to assign pilot: $e');
    }
  }

  /// Assign equipment to flight event
  Future<void> assignEquipment({
    required String eventId,
    required List<String> equipmentIds,
  }) async {
    try {
      await _firestore.collection('flight_events').doc(eventId).update({
        'assignedEquipmentIds': equipmentIds,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to assign equipment: $e');
    }
  }

  /// Mark event as pending customer decision after admin reschedules.
  Future<void> markReschedulePendingCustomer({
    required String eventId,
    required DateTime newDate,
    required String reason,
  }) async {
    try {
      await _firestore.collection('flight_events').doc(eventId).update({
        'scheduledDate': Timestamp.fromDate(newDate),
        'rescheduleReason': reason,
        'status': FlightStatus.reschedulePendingCustomer.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to mark reschedule pending customer: $e');
    }
  }

  /// Approve and finalize flight event
  Future<void> approveAndFinalizeFlightEvent({
    required String eventId,
    required String adminId,
    String? notes,
  }) async {
    try {
      final event = await getFlightEventById(eventId);
      if (event == null) {
        throw Exception('Flight event not found');
      }

      if (event.safetyStatus != SafetyStatus.safe) {
        throw Exception('Cannot approve flight event with unsafe status');
      }

      if (!event.hasPilot || !event.hasEquipment) {
        throw Exception('Pilot and equipment must be assigned first');
      }

      await _firestore.collection('flight_events').doc(eventId).update({
        'status': FlightStatus.approved.name,
        'finalizedBy': adminId,
        'notes': notes,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to approve flight event: $e');
    }
  }

  /// Reschedule flight event
  Future<void> rescheduleFlightEvent({
    required String eventId,
    required DateTime newDate,
    required String reason,
  }) async {
    try {
      await markReschedulePendingCustomer(
        eventId: eventId,
        newDate: newDate,
        reason: reason,
      );
    } catch (e) {
      throw Exception('Failed to reschedule flight event: $e');
    }
  }

  /// Cancel flight event
  Future<void> cancelFlightEvent({
    required String eventId,
    required String reason,
  }) async {
    try {
      await _firestore.collection('flight_events').doc(eventId).update({
        'status': FlightStatus.cancelled.name,
        'cancelReason': reason,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to cancel flight event: $e');
    }
  }

  /// Update flight event notes
  Future<void> updateNotes({
    required String eventId,
    required String notes,
  }) async {
    try {
      await _firestore.collection('flight_events').doc(eventId).update({
        'notes': notes,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update notes: $e');
    }
  }
}