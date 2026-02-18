import 'package:cloud_firestore/cloud_firestore.dart';
import '../home/models/flight_event_model.dart';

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

  /// Get flight events by pilot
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

  /// Get flight event by ID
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
        status: FlightStatus.approved,
        createdAt: Timestamp.now(),
      );

      final docRef = await _firestore
          .collection('flight_events')
          .add(eventData.toJson());
      
      return FlightEventModel.fromFirestore(await docRef.get());
    } catch (e) {
      throw Exception('Failed to create flight event: $e');
    }
  }

  /// Perform safety check
  Future<void> performSafetyCheck({
    required String eventId,
    required Map<String, bool> safetyChecks, // weather, equipment, pilot
    required SafetyStatus safetyStatus,
  }) async {
    try {
      await _firestore.collection('flight_events').doc(eventId).update({
        'safetyChecks': safetyChecks,
        'safetyStatus': safetyStatus.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to perform safety check: $e');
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

  /// Approve and finalize flight event
  Future<void> approveAndFinalizeFlightEvent({
    required String eventId,
    required String adminId,
    String? notes,
  }) async {
    try {
      // Get the flight event to check safety status
      final event = await getFlightEventById(eventId);
      if (event == null) {
        throw Exception('Flight event not found');
      }
      
      if (event.safetyStatus != SafetyStatus.safe) {
        throw Exception('Cannot approve flight event with unsafe status');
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
      await _firestore.collection('flight_events').doc(eventId).update({
        'scheduledDate': Timestamp.fromDate(newDate),
        'status': FlightStatus.rescheduled.name,
        'rescheduleReason': reason,
        'updatedAt': FieldValue.serverTimestamp(),
      });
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
