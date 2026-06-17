import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../model/booking_action_model.dart';
import '../model/flight_event_model.dart';
import 'booking_action_service.dart';

class FlightEventService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ─────────────────────────────────────────────
  // ADMIN QUERIES
  // ─────────────────────────────────────────────

  /// Get all flight events (admin)
  Stream<List<FlightEventModel>> getAllFlightEvents() {
    return _firestore
        .collection('flight_events')
        .orderBy('scheduledDate', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => FlightEventModel.fromFirestore(doc))
            .toList());
  }

  /// Get flight events by status (admin)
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

  /// Get flight events by pilot (pilot view)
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

  // ─────────────────────────────────────────────
  // CUSTOMER QUERIES
  // ─────────────────────────────────────────────

  /// Get all flights belonging to the current customer,
  /// split into upcoming, completed, and reschedulePendingCustomer.
  ///
  /// Upcoming  : approved
  /// Completed : completed
  /// Reschedule: reschedulePendingCustomer  (shown at top with yellow badge)
  Stream<List<FlightEventModel>> getCustomerFlights() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('flight_events')
        .where('customerIds', arrayContains: user.uid)
        .orderBy('scheduledDate', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => FlightEventModel.fromFirestore(doc))
            .toList());
  }

  /// Stream of only the reschedule-pending events for the current customer.
  Stream<List<FlightEventModel>> getCustomerRescheduleFlights() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('flight_events')
        .where('customerIds', arrayContains: user.uid)
        .where('status', isEqualTo: FlightStatus.reschedulePendingCustomer.name)
        .orderBy('scheduledDate', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => FlightEventModel.fromFirestore(doc))
            .toList());
  }

  // ─────────────────────────────────────────────
  // SINGLE EVENT
  // ─────────────────────────────────────────────

  Future<FlightEventModel?> getFlightEventById(String eventId) async {
    final doc =
        await _firestore.collection('flight_events').doc(eventId).get();
    if (!doc.exists) return null;
    return FlightEventModel.fromFirestore(doc);
  }

  // ─────────────────────────────────────────────
  // CREATE
  // ─────────────────────────────────────────────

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

      final docRef = await _firestore
          .collection('flight_events')
          .add(eventData.toJson());

      return FlightEventModel.fromFirestore(await docRef.get());
    } catch (e) {
      throw Exception('Failed to create flight event: $e');
    }
  }

  // ─────────────────────────────────────────────
  // ADMIN ACTIONS
  // ─────────────────────────────────────────────

  /// Save weather/safety checks and move state accordingly.
  Future<void> updateSafetyChecks({
    required String eventId,
    required Map<String, bool> checks,
  }) async {
    try {
      final weatherSafe = checks['weather'] == true;

      await _firestore.collection('flight_events').doc(eventId).update({
        'safetyChecks': checks,
        'safetyStatus':
            weatherSafe ? SafetyStatus.safe.name : SafetyStatus.notSafe.name,
        'status': weatherSafe
            ? FlightStatus.readyForAssignment.name
            : FlightStatus.weatherUnsafe.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update safety checks: $e');
    }
  }

  /// Assign a pilot to the event.
  /// Automatically transitions to [readyForFlight] if equipment is also assigned.
  Future<void> assignPilot({
    required String eventId,
    required String pilotId,
  }) async {
    try {
      final event = await getFlightEventById(eventId);
      if (event == null) throw Exception('Flight event not found');

      final hasEquipment = event.assignedEquipmentIds.isNotEmpty;

      await _firestore.collection('flight_events').doc(eventId).update({
        'assignedPilotId': pilotId,
        // Auto-advance to readyForFlight when both pilot and equipment are set
        if (hasEquipment)
          'status': FlightStatus.readyForFlight.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to assign pilot: $e');
    }
  }

  /// Assign equipment to the event.
  /// Automatically transitions to [readyForFlight] if a pilot is also assigned.
  Future<void> assignEquipment({
    required String eventId,
    required List<String> equipmentIds,
  }) async {
    try {
      final event = await getFlightEventById(eventId);
      if (event == null) throw Exception('Flight event not found');

      final hasPilot = event.assignedPilotId != null &&
          event.assignedPilotId!.isNotEmpty;

      await _firestore.collection('flight_events').doc(eventId).update({
        'assignedEquipmentIds': equipmentIds,
        // Auto-advance to readyForFlight when both pilot and equipment are set
        if (hasPilot && equipmentIds.isNotEmpty)
          'status': FlightStatus.readyForFlight.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to assign equipment: $e');
    }
  }

  /// Directly update the flight status.
  /// Used by the UI to confirm a [readyForFlight] event → [approved].
  Future<void> updateFlightStatus({
    required String eventId,
    required FlightStatus status,
  }) async {
    try {
      await _firestore.collection('flight_events').doc(eventId).update({
        'status': status.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update flight status: $e');
    }
  }

  /// Admin sends a reschedule request to the customer.
  /// Keeps the current scheduled date in [originalDate] so the customer
  /// can compare the existing booking before choosing a new slot.
  Future<void> markReschedulePendingCustomer({
    required String eventId,
    required String reason,
  }) async {
    try {
      final existing = await getFlightEventById(eventId);
      final originalDate = existing?.scheduledDate;

      await _firestore.collection('flight_events').doc(eventId).update({
        if (originalDate != null)
          'originalDate': Timestamp.fromDate(originalDate),
        'previousStatus': existing?.status.name,
        'rescheduleReason': reason,
        'status': FlightStatus.reschedulePendingCustomer.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to mark reschedule pending customer: $e');
    }
  }

  Future<void> approveAndFinalizeFlightEvent({
    required String eventId,
    required String adminId,
    String? notes,
  }) async {
    try {
      final event = await getFlightEventById(eventId);
      if (event == null) throw Exception('Flight event not found');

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

  // ─────────────────────────────────────────────
  // CUSTOMER ACTIONS
  // ─────────────────────────────────────────────

  /// Customer accepts  → back to weatherCheck (admin re-finalizes).
  /// Customer rejects  → rescheduleRejected (admin will process refund).
  Future<void> respondToReschedule({
    required String eventId,
    required bool accept,
  }) async {
    try {
      final newStatus = accept
          ? FlightStatus.weatherCheck.name
          : FlightStatus.rescheduleRejected.name;

      await _firestore.collection('flight_events').doc(eventId).update({
        'status': newStatus,
        'customerRespondedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to respond to reschedule: $e');
    }
  }

  // ─────────────────────────────────────────────
  // SHARED ACTIONS
  // ─────────────────────────────────────────────

  Future<void> rescheduleFlightEvent({
    required String eventId,
    required String reason,
  }) async {
    try {
      await markReschedulePendingCustomer(
        eventId: eventId,
        reason: reason,
      );
    } catch (e) {
      throw Exception('Failed to reschedule flight event: $e');
    }
  }

  Future<void> updateRescheduleSlot({
    required String flightEventId,
    required String bookingId,
    required String newSlotId,
  }) async {
    try {
      final event = await getFlightEventById(flightEventId);
      if (event == null) throw Exception('Flight event not found');

      final bookingActionService = BookingActionService();
      final action = await bookingActionService.getCurrentRescheduleAction(flightEventId);

      if (action == null) {
        throw Exception('No reschedule action found for this flight');
      }

      if (action.actionType != BookingActionType.reschedule) {
        throw Exception('Current action is not a reschedule request');
      }

      if (action.status != BookingActionStatus.approved) {
        throw Exception('Reschedule request has not been approved yet');
      }

      final newSlotRef = _firestore.collection('slots').doc(newSlotId);
      final newSnap = await newSlotRef.get();
      if (!newSnap.exists) throw Exception('Slot not found');

      final newSlot = newSnap.data()!;
      final newDate = (newSlot['date'] as Timestamp).toDate();
      final newTimeRange = '${newSlot['startTime']} - ${newSlot['endTime']}';

      final oldSlotRef = _firestore.collection('slots').doc(event.slotId);
      final flightRef = _firestore.collection('flight_events').doc(flightEventId);
      final bookingRef = _firestore.collection('bookings').doc(bookingId);
      final actionRef = _firestore.collection('booking_actions').doc(action.id);

      final batch = _firestore.batch();

      batch.update(actionRef, {
        'status': 'executed',
        'executedAt': Timestamp.now(),
        'lastModifiedAt': Timestamp.now(),
        'rescheduleData': {
          ...action.rescheduleData!.toJson(),
          'approvedNewDate': Timestamp.fromDate(newDate),
          'approvedTimeSlot': newTimeRange,
        },
      });

      batch.update(flightRef, {
        'slotId': newSlotId,
        'scheduledDate': Timestamp.fromDate(newDate),
        'timeRange': newTimeRange,
        'assignedPilotId': null,
        'assignedEquipmentIds': [],
        'currentRescheduleActionId': FieldValue.delete(),
        'previousStatus': FieldValue.delete(),
        'rescheduleReason': FieldValue.delete(),
        'status': FlightStatus.weatherCheck.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      batch.update(bookingRef, {
        'slotId': newSlotId,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      batch.update(oldSlotRef, {'isAvailable': true});
      batch.update(newSlotRef, {'isAvailable': false});

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to update reschedule slot: $e');
    }
  }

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

  Future<String> getPilotName(String? pilotId) async {
    if (pilotId == null || pilotId.isEmpty) return 'Not Assigned';
    final doc = await FirebaseFirestore.instance
        .collection('pilots')
        .doc(pilotId)
        .get();
    return doc.data()?['name'] ?? 'Unknown';
  }
}