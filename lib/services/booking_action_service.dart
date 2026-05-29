import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/booking_action_model.dart';
import '../model/flight_event_model.dart';

class BookingActionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collectionName = 'booking_actions';

  // ─────────────────────────────────────────────
  // RESCHEDULE OPERATIONS
  // ─────────────────────────────────────────────

  /// Validate if reschedule is allowed
  /// Returns: (isValid: bool, errors: List<String>)
  Future<(bool, List<String>)> validateReschedule({
    required String flightEventId,
    required String customerId,
    required Timestamp requestedNewDate,
  }) async {
    final errors = <String>[];

    try {
      // Get flight event
      final flightSnapshot = await _firestore
          .collection('flight_events')
          .doc(flightEventId)
          .get();

      if (!flightSnapshot.exists) {
        errors.add('Flight event not found');
        return (false, errors);
      }

      final flight = FlightEventModel.fromFirestore(flightSnapshot);

      // Check: flight belongs to customer
      if (!flight.customerIds.contains(customerId)) {
        errors.add('This flight does not belong to you');
      }

      // Check: >8 hours before flight
      final now = DateTime.now();
      final hoursUntilFlight =
          flight.scheduledDate.difference(now).inHours;

      if (hoursUntilFlight <= 8) {
        errors.add('Must reschedule more than 8 hours before flight');
      }

      // Check: only 1 reschedule per booking
      final pendingReschedule = await _firestore
          .collection(_collectionName)
          .where('bookingId', isEqualTo: flight.bookingId)
          .where('actionType', isEqualTo: 'reschedule')
          .where('status', isNotEqualTo: 'rejected')
          .get();

      if (pendingReschedule.docs.isNotEmpty) {
        errors.add('You already have a pending reschedule for this booking');
      }

      // Check: requested date is in future
      if (requestedNewDate.toDate().isBefore(now)) {
        errors.add('Requested date must be in the future');
      }

      return (errors.isEmpty, errors);
    } catch (e) {
      errors.add('Validation error: $e');
      return (false, errors);
    }
  }

  /// Create reschedule booking action
  Future<String> createRescheduleAction({
    required String flightEventId,
    required String bookingId,
    required String customerId,
    required Timestamp requestedNewDate,
    required String requestedTimeSlot,
    required String rescheduleReason,
  }) async {
    try {
      // Validate first
      final (isValid, errors) = await validateReschedule(
        flightEventId: flightEventId,
        customerId: customerId,
        requestedNewDate: requestedNewDate,
      );

      if (!isValid) {
        throw Exception('Validation failed: ${errors.join(", ")}');
      }

      // Get flight to calculate hoursBeforeFlight
      final flightDoc = await _firestore
          .collection('flight_events')
          .doc(flightEventId)
          .get();

      final flight = FlightEventModel.fromFirestore(flightDoc);
      final now = DateTime.now();
      final hoursBeforeFlight =
          flight.scheduledDate.difference(now).inHours;

      // Get previous reschedule count
      final previousReschedules = await _firestore
          .collection(_collectionName)
          .where('bookingId', isEqualTo: bookingId)
          .where('actionType', isEqualTo: 'reschedule')
          .where('status', isEqualTo: 'executed')
          .get();

      final actionRef = _firestore
          .collection(_collectionName)
          .doc();

      final rescheduleData = RescheduleData(
        requestedNewDate: requestedNewDate,
        requestedTimeSlot: requestedTimeSlot,
        rescheduleReason: rescheduleReason,
        rescheduleCount: previousReschedules.docs.length + 1,
        isWithinRescheduleLimit: previousReschedules.docs.length < 1,
      );

      final action = BookingAction(
        id: actionRef.id,
        bookingId: bookingId,
        flightEventId: flightEventId,
        customerId: customerId,
        actionType: BookingActionType.reschedule,
        createdAt: Timestamp.now(),
        status: BookingActionStatus.pendingAdminReview,
        submittedAt: Timestamp.now(),
        requestedBy: customerId,
        originalFlightDate: Timestamp.fromDate(flight.scheduledDate),
        hoursBeforeFlight: hoursBeforeFlight,
        isValidByBusinessRules: isValid,
        validationErrors: errors.isEmpty ? null : errors,
        rescheduleData: rescheduleData,
        lastModifiedAt: Timestamp.now(),
      );

      await actionRef.set(action.toJson());

      // Update flight_event: link to this action
      await _firestore
          .collection('flight_events')
          .doc(flightEventId)
          .update({
            'currentRescheduleActionId': actionRef.id,
            'originalDate': Timestamp.fromDate(flight.scheduledDate),
            'rescheduleReason': rescheduleReason,
            'status': FlightStatus.reschedulePendingCustomer.name,
          });

      return actionRef.id;
    } catch (e) {
      throw Exception('Failed to create reschedule action: $e');
    }
  }

  /// Create an admin-initiated reschedule request that follows the same
  /// customer reschedule flow and allows the customer to immediately choose
  /// a new slot without another approval step.
  Future<String> createAdminRequestedRescheduleAction({
    required String flightEventId,
    required String bookingId,
    required String customerId,
    required String adminId,
    required String rescheduleReason,
  }) async {
    try {
      final flightDoc = await _firestore
          .collection('flight_events')
          .doc(flightEventId)
          .get();

      if (!flightDoc.exists) {
        throw Exception('Flight event not found');
      }

      final flight = FlightEventModel.fromFirestore(flightDoc);
      final requestedNewDate = Timestamp.fromDate(flight.scheduledDate);
      final requestedTimeSlot = flight.timeRange;

      final (isValid, errors) = await validateReschedule(
        flightEventId: flightEventId,
        customerId: customerId,
        requestedNewDate: requestedNewDate,
      );

      if (!isValid) {
        throw Exception('Validation failed: ${errors.join(', ')}');
      }

      final now = DateTime.now();
      final hoursBeforeFlight = flight.scheduledDate.difference(now).inHours;

      final previousReschedules = await _firestore
          .collection(_collectionName)
          .where('bookingId', isEqualTo: bookingId)
          .where('actionType', isEqualTo: 'reschedule')
          .where('status', isEqualTo: 'executed')
          .get();

      final actionRef = _firestore.collection(_collectionName).doc();

      final rescheduleData = RescheduleData(
        requestedNewDate: requestedNewDate,
        requestedTimeSlot: requestedTimeSlot,
        rescheduleReason: rescheduleReason,
        rescheduleCount: previousReschedules.docs.length + 1,
        isWithinRescheduleLimit: previousReschedules.docs.length < 1,
      );

      final action = BookingAction(
        id: actionRef.id,
        bookingId: bookingId,
        flightEventId: flightEventId,
        customerId: customerId,
        actionType: BookingActionType.reschedule,
        createdAt: Timestamp.now(),
        status: BookingActionStatus.approved,
        submittedAt: Timestamp.now(),
        requestedBy: adminId,
        adminApprovedAt: Timestamp.now(),
        adminApprovedBy: adminId,
        originalFlightDate: requestedNewDate,
        hoursBeforeFlight: hoursBeforeFlight,
        isValidByBusinessRules: isValid,
        validationErrors: errors.isEmpty ? null : errors,
        rescheduleData: rescheduleData,
        lastModifiedAt: Timestamp.now(),
      );

      await actionRef.set(action.toJson());

      await _firestore
          .collection('flight_events')
          .doc(flightEventId)
          .update({
            'currentRescheduleActionId': actionRef.id,
            'originalDate': Timestamp.fromDate(flight.scheduledDate),
            'rescheduleReason': rescheduleReason,
            'status': FlightStatus.reschedulePendingCustomer.name,
          });

      return actionRef.id;
    } catch (e) {
      throw Exception('Failed to create admin reschedule action: $e');
    }
  }

  // ─────────────────────────────────────────────
  // CANCELLATION OPERATIONS
  // ─────────────────────────────────────────────

  /// Calculate refund based on hours before flight
  /// If [isRescheduleRejection] is true, customer gets 100% refund
  Future<RefundCalculated> calculateRefund({
    required String flightEventId,
    bool isRescheduleRejection = false,
  }) async {
    try {
      final flightDoc = await _firestore
          .collection('flight_events')
          .doc(flightEventId)
          .get();

      if (!flightDoc.exists) {
        throw Exception('Flight event not found');
      }

      final flight = FlightEventModel.fromFirestore(flightDoc);

      final now = DateTime.now();
      final hoursBeforeFlight =
          flight.scheduledDate.difference(now).inHours;

      // TODO: Get original price from booking or flight_event
      // For now, using placeholder - should be fetched from booking
      const originalPrice = 180.0;

      int refundPercentage = 0;
      String refundReason = '';
      bool isRefundable = true;
      String? denyReason;

      // If customer rejected a reschedule, give full refund
      if (isRescheduleRejection) {
        refundPercentage = 100;
        refundReason = 'Full refund: Reschedule rejection';
      } else if (hoursBeforeFlight >= 48) {
        refundPercentage = 85;
        refundReason = '≥48 hours: 85%';
      } else if (hoursBeforeFlight >= 24) {
        refundPercentage = 75;
        refundReason = '24–48 hours: 75%';
      } else if (hoursBeforeFlight >= 12) {
        refundPercentage = 50;
        refundReason = '12–24 hours: 50%';
      } else if (hoursBeforeFlight >= 6) {
        refundPercentage = 30;
        refundReason = '6–12 hours: 30%';
      } else {
        isRefundable = false;
        denyReason = 'Less than 6 hours before flight - no refund';
      }

      final estimatedRefund = originalPrice * (refundPercentage / 100);

      return RefundCalculated(
        requestedAt: Timestamp.now(),
        timelineHours: hoursBeforeFlight,
        refundPercentage: refundPercentage,
        refundReason: refundReason,
        isRefundable: isRefundable,
        denyReason: denyReason,
        estimatedRefundAmount: estimatedRefund,
      );
    } catch (e) {
      throw Exception('Failed to calculate refund: $e');
    }
  }

  /// Create cancellation booking action
  Future<String> createCancellationAction({
    required String flightEventId,
    required String bookingId,
    required String customerId,
    required String cancellationReason,
    String? bankAccountDetails,
  }) async {
    try {
      // Get flight
      final flightDoc = await _firestore
          .collection('flight_events')
          .doc(flightEventId)
          .get();

      if (!flightDoc.exists) {
        throw Exception('Flight event not found');
      }

      final flight = FlightEventModel.fromFirestore(flightDoc);

      // Check: flight belongs to customer
      if (!flight.customerIds.contains(customerId)) {
        throw Exception('This flight does not belong to you');
      }

      // Detect if this is a reschedule rejection
      final isRescheduleRejection = cancellationReason.contains('rejected reschedule');

      // Calculate refund (full 100% if reschedule rejection, otherwise time-based)
      final refundCalculated = await calculateRefund(
        flightEventId: flightEventId,
        isRescheduleRejection: isRescheduleRejection,
      );

      // Check: if not refundable, block cancellation
      if (!refundCalculated.isRefundable) {
        throw Exception(
          'Cancellation not allowed: ${refundCalculated.denyReason}',
        );
      }

      // Check: no other pending cancel
      final pendingCancel = await _firestore
          .collection(_collectionName)
          .where('bookingId', isEqualTo: bookingId)
          .where('actionType', isEqualTo: 'cancel')
          .where('status', isNotEqualTo: 'rejected')
          .get();

      if (pendingCancel.docs.isNotEmpty) {
        throw Exception('You already have a pending cancellation for this booking');
      }

      final now = DateTime.now();
      final hoursBeforeFlight =
          flight.scheduledDate.difference(now).inHours;

      final actionRef = _firestore
          .collection(_collectionName)
          .doc();

      final cancellationData = CancellationData(
        cancellationReason: cancellationReason,
        bankAccountDetails: bankAccountDetails,
        refundCalculated: refundCalculated,
      );

      final action = BookingAction(
        id: actionRef.id,
        bookingId: bookingId,
        flightEventId: flightEventId,
        customerId: customerId,
        actionType: BookingActionType.cancel,
        createdAt: Timestamp.now(),
        status: BookingActionStatus.pendingAdminReview,
        submittedAt: Timestamp.now(),
        requestedBy: customerId,
        originalFlightDate: Timestamp.fromDate(flight.scheduledDate),
        hoursBeforeFlight: hoursBeforeFlight,
        isValidByBusinessRules: refundCalculated.isRefundable,
        cancellationData: cancellationData,
        lastModifiedAt: Timestamp.now(),
      );

      await actionRef.set(action.toJson());

      // Update flight_event: link to this action
      await _firestore
          .collection('flight_events')
          .doc(flightEventId)
          .update({
            'currentCancelActionId': actionRef.id,
          });

      return actionRef.id;
    } catch (e) {
      throw Exception('Failed to create cancellation action: $e');
    }
  }

  /// Create an admin-initiated cancellation request for unsafe weather or
  /// operational cancellations. This feeds the admin "Cancellations" queue.
  Future<String> createAdminCancellationAction({
    required String flightEventId,
    required String bookingId,
    required String customerId,
    required String adminId,
    required String cancellationReason,
    String? bankAccountDetails,
  }) async {
    try {
      final flightDoc = await _firestore
          .collection('flight_events')
          .doc(flightEventId)
          .get();

      if (!flightDoc.exists) {
        throw Exception('Flight event not found');
      }

      final flight = FlightEventModel.fromFirestore(flightDoc);

      if (!flight.customerIds.contains(customerId)) {
        throw Exception('This flight does not belong to the selected customer');
      }

      final pendingCancel = await _firestore
          .collection(_collectionName)
          .where('bookingId', isEqualTo: bookingId)
          .where('actionType', isEqualTo: BookingActionType.cancel.name)
          .where('status', isNotEqualTo: BookingActionStatus.rejected.name)
          .get();

      if (pendingCancel.docs.isNotEmpty) {
        throw Exception('This booking already has a pending cancellation');
      }

      final refundCalculated = await calculateRefund(
        flightEventId: flightEventId,
      );
      final now = DateTime.now();
      final hoursBeforeFlight = flight.scheduledDate.difference(now).inHours;
      final actionRef = _firestore.collection(_collectionName).doc();

      final cancellationData = CancellationData(
        cancellationReason: cancellationReason,
        bankAccountDetails: bankAccountDetails,
        refundCalculated: refundCalculated,
      );

      final action = BookingAction(
        id: actionRef.id,
        bookingId: bookingId,
        flightEventId: flightEventId,
        customerId: customerId,
        actionType: BookingActionType.cancel,
        createdAt: Timestamp.now(),
        status: BookingActionStatus.pendingAdminReview,
        submittedAt: Timestamp.now(),
        requestedBy: adminId,
        originalFlightDate: Timestamp.fromDate(flight.scheduledDate),
        hoursBeforeFlight: hoursBeforeFlight,
        isValidByBusinessRules: true,
        cancellationData: cancellationData,
        lastModifiedAt: Timestamp.now(),
      );

      final batch = _firestore.batch();
      batch.set(actionRef, action.toJson());
      batch.update(_firestore.collection('flight_events').doc(flightEventId), {
        'currentCancelActionId': actionRef.id,
        'cancelReason': cancellationReason,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();

      return actionRef.id;
    } catch (e) {
      throw Exception('Failed to create admin cancellation action: $e');
    }
  }

  // ─────────────────────────────────────────────
  // ADMIN APPROVAL/REJECTION
  // ─────────────────────────────────────────────

  /// Admin approves reschedule
  Future<void> adminApproveReschedule({
    required String actionId,
    required String adminId,
    String? adminNotes,
  }) async {
    try {
      final actionDoc = await _firestore
          .collection(_collectionName)
          .doc(actionId)
          .get();

      if (!actionDoc.exists) {
        throw Exception('Booking action not found');
      }

      final action = BookingAction.fromFirestore(actionDoc);

      if (action.status != BookingActionStatus.pendingAdminReview) {
        throw Exception('Action is not pending admin review');
      }

      if (action.actionType != BookingActionType.reschedule) {
        throw Exception('This action is not a reschedule request');
      }

      // Update booking action
      await _firestore
          .collection(_collectionName)
          .doc(actionId)
          .update({
            'status': 'approved',
            'adminApprovedAt': Timestamp.now(),
            'adminApprovedBy': adminId,
            'adminNotes': adminNotes,
            'lastModifiedAt': Timestamp.now(),
          });
    } catch (e) {
      throw Exception('Failed to approve reschedule: $e');
    }
  }

  /// Admin rejects reschedule
  Future<void> adminRejectReschedule({
    required String actionId,
    required String adminId,
    required String rejectionReason,
  }) async {
    try {
      final actionDoc = await _firestore
          .collection(_collectionName)
          .doc(actionId)
          .get();

      if (!actionDoc.exists) {
        throw Exception('Booking action not found');
      }

      final action = BookingAction.fromFirestore(actionDoc);

      if (action.status != BookingActionStatus.pendingAdminReview) {
        throw Exception('Action is not pending admin review');
      }

      // Update booking action
      await _firestore
          .collection(_collectionName)
          .doc(actionId)
          .update({
            'status': 'rejected',
            'adminRejectedAt': Timestamp.now(),
            'adminRejectedBy': adminId,
            'adminRejectionReason': rejectionReason,
            'lastModifiedAt': Timestamp.now(),
          });

      // Update flight_event: clear the link
      await _firestore
          .collection('flight_events')
          .doc(action.flightEventId)
          .update({
            'currentRescheduleActionId': FieldValue.delete(),
            'rescheduleReason': FieldValue.delete(),
            'status': FlightStatus.readyForFlight.name,
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      throw Exception('Failed to reject reschedule: $e');
    }
  }

  /// Admin approves cancellation & refund
  Future<void> adminApproveCancellation({
    required String actionId,
    required String adminId,
    required double approvedRefundAmount,
    String? adminNotes,
  }) async {
    try {
      final actionDoc = await _firestore
          .collection(_collectionName)
          .doc(actionId)
          .get();

      if (!actionDoc.exists) {
        throw Exception('Booking action not found');
      }

      final action = BookingAction.fromFirestore(actionDoc);

      if (action.status != BookingActionStatus.pendingAdminReview) {
        throw Exception('Action is not pending admin review');
      }

      if (action.actionType != BookingActionType.cancel) {
        throw Exception('This action is not a cancellation request');
      }

      final cancellationData = action.cancellationData!;

      final refundApproved = RefundApproved(
        approvedAt: Timestamp.now(),
        approvedBy: adminId,
        approvedAmount: approvedRefundAmount,
        adminNotes: adminNotes,
        refundMethod: 'manual',
        status: RefundStatus.approved,
      );

      // Update booking action
      await _firestore
          .collection(_collectionName)
          .doc(actionId)
          .update({
            'status': 'approved',
            'adminApprovedAt': Timestamp.now(),
            'adminApprovedBy': adminId,
            'cancellationData': {
              ...cancellationData.toJson(),
              'refundApproved': refundApproved.toJson(),
            },
            'lastModifiedAt': Timestamp.now(),
          });

      // Update flight_event: track refund
      await _firestore
          .collection('flight_events')
          .doc(action.flightEventId)
          .update({
            'status': FlightStatus.cancelled.name,
            'currentCancelActionId': FieldValue.delete(),
            'refundApprovedAmount': approvedRefundAmount,
            'refundStatus': 'approved',
            'updatedAt': FieldValue.serverTimestamp(),
          });

      await _firestore.collection('bookings').doc(action.bookingId).update({
        'status': 'cancelled',
      });
    } catch (e) {
      throw Exception('Failed to approve cancellation: $e');
    }
  }

  /// Admin rejects cancellation
  Future<void> adminRejectCancellation({
    required String actionId,
    required String adminId,
    required String rejectionReason,
  }) async {
    try {
      final actionDoc = await _firestore
          .collection(_collectionName)
          .doc(actionId)
          .get();

      if (!actionDoc.exists) {
        throw Exception('Booking action not found');
      }

      final action = BookingAction.fromFirestore(actionDoc);

      if (action.status != BookingActionStatus.pendingAdminReview) {
        throw Exception('Action is not pending admin review');
      }

      final cancellationData = action.cancellationData!;

      final refundRejected = RefundRejected(
        rejectedAt: Timestamp.now(),
        rejectedBy: adminId,
        reason: rejectionReason,
      );

      // Update booking action
      await _firestore
          .collection(_collectionName)
          .doc(actionId)
          .update({
            'status': 'rejected',
            'adminRejectedAt': Timestamp.now(),
            'adminRejectedBy': adminId,
            'adminRejectionReason': rejectionReason,
            'cancellationData': {
              ...cancellationData.toJson(),
              'refundRejected': refundRejected.toJson(),
            },
            'lastModifiedAt': Timestamp.now(),
          });

      // Update flight_event: clear the link
      await _firestore
          .collection('flight_events')
          .doc(action.flightEventId)
          .update({
            'currentCancelActionId': FieldValue.delete(),
          });
    } catch (e) {
      throw Exception('Failed to reject cancellation: $e');
    }
  }

  // ─────────────────────────────────────────────
  // EXECUTION (System/Scheduled Job)
  // ─────────────────────────────────────────────

  /// Execute approved reschedule
  /// Called by: Scheduled job or trigger after admin approval
  Future<void> executeApprovedReschedule({
    required String actionId,
  }) async {
    try {
      final actionDoc = await _firestore
          .collection(_collectionName)
          .doc(actionId)
          .get();

      if (!actionDoc.exists) {
        throw Exception('Booking action not found');
      }

      final action = BookingAction.fromFirestore(actionDoc);

      if (action.status != BookingActionStatus.approved) {
        throw Exception('Action is not approved');
      }

      if (action.actionType != BookingActionType.reschedule) {
        throw Exception('This action is not a reschedule request');
      }

      final rescheduleData = action.rescheduleData!;

      // Get original flight_event to copy data
      final originalFlightDoc = await _firestore
          .collection('flight_events')
          .doc(action.flightEventId)
          .get();

      final originalFlight =
          FlightEventModel.fromFirestore(originalFlightDoc);

      // Create NEW flight_event for rescheduled date
      final newFlightRef = _firestore
          .collection('flight_events')
          .doc();

      final newFlight = FlightEventModel(
        id: newFlightRef.id,
        slotId: originalFlight.slotId,
        bookingId: originalFlight.bookingId,
        scheduledDate: rescheduleData.approvedNewDate!.toDate(),
        timeRange: rescheduleData.approvedTimeSlot ?? originalFlight.timeRange,
        customerIds: originalFlight.customerIds,
        status: FlightStatus.approved,
        createdAt: Timestamp.now(),
      );

      await newFlightRef.set(newFlight.toJson());

      // Update original flight_event: mark as rescheduled
      await _firestore
          .collection('flight_events')
          .doc(action.flightEventId)
          .update({
            'status': 'rescheduled',
            'currentRescheduleActionId': FieldValue.delete(),
            'updatedAt': Timestamp.now(),
          });

      // Update booking_action: mark as executed
      await _firestore
          .collection(_collectionName)
          .doc(actionId)
          .update({
            'status': 'executed',
            'executedAt': Timestamp.now(),
            'rescheduleData': {
              ...rescheduleData.toJson(),
              'newFlightEventId': newFlightRef.id,
              'oldFlightEventId': action.flightEventId,
            },
            'lastModifiedAt': Timestamp.now(),
          });
    } catch (e) {
      throw Exception('Failed to execute reschedule: $e');
    }
  }

  /// Execute approved cancellation
  /// Called by: Scheduled job or trigger after admin approval
  Future<void> executeApprovedCancellation({
    required String actionId,
  }) async {
    try {
      final actionDoc = await _firestore
          .collection(_collectionName)
          .doc(actionId)
          .get();

      if (!actionDoc.exists) {
        throw Exception('Booking action not found');
      }

      final action = BookingAction.fromFirestore(actionDoc);

      if (action.status != BookingActionStatus.approved) {
        throw Exception('Action is not approved');
      }

      if (action.actionType != BookingActionType.cancel) {
        throw Exception('This action is not a cancellation request');
      }

      final cancellationData = action.cancellationData!;
      final refundApproved = cancellationData.refundApproved!;

      // Update flight_event: mark as cancelled
      await _firestore
          .collection('flight_events')
          .doc(action.flightEventId)
          .update({
            'status': 'cancelled',
            'currentCancelActionId': FieldValue.delete(),
            'refundApprovedAmount': refundApproved.approvedAmount,
            'refundStatus': 'approved',
            'refundProcessedAt': Timestamp.now(),
            'updatedAt': Timestamp.now(),
          });

      // Update booking: mark as cancelled
      await _firestore
          .collection('bookings')
          .doc(action.bookingId)
          .update({
            'status': 'cancelled',
          });

      // Update booking_action: mark as executed
      await _firestore
          .collection(_collectionName)
          .doc(actionId)
          .update({
            'status': 'executed',
            'executedAt': Timestamp.now(),
            'cancellationData': {
              ...cancellationData.toJson(),
              'bookingMarkedCancelledAt': Timestamp.now(),
            },
            'lastModifiedAt': Timestamp.now(),
          });
    } catch (e) {
      throw Exception('Failed to execute cancellation: $e');
    }
  }

  // ─────────────────────────────────────────────
  // QUERY METHODS
  // ─────────────────────────────────────────────

  /// Get all pending booking actions for admin dashboard
  Future<List<BookingAction>> getPendingActions() async {
    try {
      final snapshot = await _firestore
          .collection(_collectionName)
          .where('status', isEqualTo: 'pendingAdminReview')
          .orderBy('submittedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => BookingAction.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch pending actions: $e');
    }
  }

  /// Stream of pending actions (real-time updates for admin)
  Stream<List<BookingAction>> streamPendingActions() {
    return _firestore
        .collection(_collectionName)
        .where('status', isEqualTo: 'pendingAdminReview')
        .orderBy('submittedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => BookingAction.fromFirestore(doc))
            .toList());
  }

  /// Get booking actions for a specific booking (customer view)
  Future<List<BookingAction>> getActionsByBookingId(String bookingId) async {
    try {
      final snapshot = await _firestore
          .collection(_collectionName)
          .where('bookingId', isEqualTo: bookingId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => BookingAction.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch booking actions: $e');
    }
  }

  /// Get all actions for a specific customer
  Future<List<BookingAction>> getCustomerActions(String customerId) async {
    try {
      final snapshot = await _firestore
          .collection(_collectionName)
          .where('customerId', isEqualTo: customerId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => BookingAction.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch customer actions: $e');
    }
  }

  /// Get a single booking action by ID
  Future<BookingAction?> getActionById(String actionId) async {
    try {
      final doc = await _firestore
          .collection(_collectionName)
          .doc(actionId)
          .get();

      if (!doc.exists) {
        return null;
      }

      return BookingAction.fromFirestore(doc);
    } catch (e) {
      throw Exception('Failed to fetch booking action: $e');
    }
  }

  /// Get pending actions for a specific flight event
  Future<BookingAction?> getPendingActionForFlight(String flightEventId) async {
    try {
      final snapshot = await _firestore
          .collection(_collectionName)
          .where('flightEventId', isEqualTo: flightEventId)
          .where('status', isEqualTo: 'pendingAdminReview')
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        return null;
      }

      return BookingAction.fromFirestore(snapshot.docs.first);
    } catch (e) {
      throw Exception('Failed to fetch pending action for flight: $e');
    }
  }

  /// Get most recent reschedule action for a flight event
  Future<BookingAction?> getCurrentRescheduleAction(String flightEventId) async {
    try {
      final snapshot = await _firestore
          .collection(_collectionName)
          .where('flightEventId', isEqualTo: flightEventId)
          .where('actionType', isEqualTo: BookingActionType.reschedule.name)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;
      return BookingAction.fromFirestore(snapshot.docs.first);
    } catch (e) {
      throw Exception('Failed to fetch current reschedule action: $e');
    }
  }
}
