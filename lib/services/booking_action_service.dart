import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/booking_action_model.dart';
import '../model/flight_event_model.dart';

class BookingActionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collectionName = 'booking_actions';
  static const int _maxRescheduleCount = 2;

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
      final flightSnapshot = await _firestore
          .collection('flight_events')
          .doc(flightEventId)
          .get();

      if (!flightSnapshot.exists) {
        errors.add('Flight event not found');
        return (false, errors);
      }

      final flight = FlightEventModel.fromFirestore(flightSnapshot);

      if (!flight.customerIds.contains(customerId)) {
        errors.add('This flight does not belong to you');
      }

      final now = DateTime.now();
      final hoursUntilFlight = flight.scheduledDate.difference(now).inHours;

      if (hoursUntilFlight <= 8) {
        errors.add('Must reschedule more than 8 hours before flight');
      }

      final pendingReschedule = await _firestore
          .collection(_collectionName)
          .where('bookingId', isEqualTo: flight.bookingId)
          .where('actionType', isEqualTo: 'reschedule')
          .where('status', isNotEqualTo: 'rejected')
          .get();

      if (pendingReschedule.docs.isNotEmpty) {
        errors.add('You already have a pending reschedule for this booking');
      }

      final executedReschedules = await _firestore
          .collection(_collectionName)
          .where('bookingId', isEqualTo: flight.bookingId)
          .where('actionType', isEqualTo: 'reschedule')
          .where('status', isEqualTo: 'executed')
          .get();

      if (executedReschedules.docs.length >= _maxRescheduleCount) {
        errors.add('Reschedule limit reached. You may only reschedule up to $_maxRescheduleCount times.');
      }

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
      final (isValid, errors) = await validateReschedule(
        flightEventId: flightEventId,
        customerId: customerId,
        requestedNewDate: requestedNewDate,
      );

      if (!isValid) {
        throw Exception('Validation failed: ${errors.join(", ")}');
      }

      final flightDoc = await _firestore
          .collection('flight_events')
          .doc(flightEventId)
          .get();

      final flight = FlightEventModel.fromFirestore(flightDoc);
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
        isWithinRescheduleLimit: previousReschedules.docs.length < _maxRescheduleCount,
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
        previousStatus: flight.status,
        rescheduleData: rescheduleData,
      );

      await actionRef.set(action.toJson());

      await _firestore.collection('flight_events').doc(flightEventId).update({
        'currentRescheduleActionId': actionRef.id,
        'originalDate': Timestamp.fromDate(flight.scheduledDate),
        'previousStatus': flight.status.name,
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
        isWithinRescheduleLimit: previousReschedules.docs.length < _maxRescheduleCount,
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
        originalFlightDate: requestedNewDate,
        hoursBeforeFlight: hoursBeforeFlight,
        isValidByBusinessRules: isValid,
        previousStatus: flight.status,
        rescheduleData: rescheduleData,
      );

      await actionRef.set(action.toJson());

      await _firestore.collection('flight_events').doc(flightEventId).update({
        'currentRescheduleActionId': actionRef.id,
        'originalDate': Timestamp.fromDate(flight.scheduledDate),
        'previousStatus': flight.status.name,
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

  /// Calculate refund based on hours before flight.
  /// If [isRescheduleRejection] is true, customer gets 100% refund.
  Future<RefundCalculated> calculateRefund({
    required String flightEventId,
    bool isRescheduleRejection = false,
    bool isAdminCancellation = false,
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
      final hoursBeforeFlight = flight.scheduledDate.difference(now).inHours;

      // TODO: Get original price from booking or flight_event
      const originalPrice = 180.0;

      int refundPercentage = 0;
      String refundReason = '';
      bool isRefundable = true;
      String? denyReason;

      final isRescheduleRejectedStatus =
          flight.status == FlightStatus.rescheduleRejected;

      if (isRescheduleRejection ||
          isRescheduleRejectedStatus ||
          isAdminCancellation) {
        refundPercentage = 100;
        refundReason = isAdminCancellation
            ? 'Full refund: Admin cancellation'
            : 'Full refund: Reschedule rejection';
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

      if (!flight.customerIds.contains(customerId)) {
        throw Exception('This flight does not belong to you');
      }

      final refundCalculated = await calculateRefund(
        flightEventId: flightEventId,
        isRescheduleRejection: isRescheduleRejection,
      );

      if (!refundCalculated.isRefundable) {
        throw Exception(
          'Cancellation not allowed: ${refundCalculated.denyReason}',
        );
      }

      final pendingCancel = await _firestore
          .collection(_collectionName)
          .where('bookingId', isEqualTo: bookingId)
          .where('actionType', isEqualTo: 'cancel')
          .where('status', isNotEqualTo: 'rejected')
          .get();

      if (pendingCancel.docs.isNotEmpty) {
        throw Exception(
          'You already have a pending cancellation for this booking',
        );
      }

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
        cancellationStatus: bankAccountDetails?.trim().isNotEmpty == true
            ? CancellationStatus.bankDetailsSubmitted
            : CancellationStatus.cancelRequested,
        submittedAt: Timestamp.now(),
        requestedBy: customerId,
        originalFlightDate: Timestamp.fromDate(flight.scheduledDate),
        hoursBeforeFlight: hoursBeforeFlight,
        isValidByBusinessRules: refundCalculated.isRefundable,
        cancellationData: cancellationData,
      );

      await actionRef.set(action.toJson());

      await _firestore.collection('flight_events').doc(flightEventId).update({
        'currentCancelActionId': actionRef.id,
        'cancellationStatus': bankAccountDetails?.trim().isNotEmpty == true
            ? CancellationStatus.bankDetailsSubmitted.wireValue
            : CancellationStatus.cancelRequested.wireValue,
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
        isAdminCancellation: true,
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
        cancellationStatus: bankAccountDetails?.trim().isNotEmpty == true
            ? CancellationStatus.bankDetailsSubmitted
            : CancellationStatus.bankDetailsPending,
        submittedAt: Timestamp.now(),
        requestedBy: adminId,
        originalFlightDate: Timestamp.fromDate(flight.scheduledDate),
        hoursBeforeFlight: hoursBeforeFlight,
        isValidByBusinessRules: true,
        cancellationData: cancellationData,
      );

      final batch = _firestore.batch();
      batch.set(actionRef, action.toJson());
      batch.update(_firestore.collection('flight_events').doc(flightEventId), {
        'currentCancelActionId': actionRef.id,
        'cancellationStatus': bankAccountDetails?.trim().isNotEmpty == true
            ? CancellationStatus.bankDetailsSubmitted.wireValue
            : CancellationStatus.bankDetailsPending.wireValue,
        'cancelReason': cancellationReason,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();

      return actionRef.id;
    } catch (e) {
      throw Exception('Failed to create admin cancellation action: $e');
    }
  }

  /// Add bank account details to an existing cancellation action.
  Future<void> addBankDetailsToCancellationAction({
    required String actionId,
    required String bankAccountDetails,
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
      if (action.actionType != BookingActionType.cancel) {
        throw Exception('This action is not a cancellation request');
      }
      if (action.status != BookingActionStatus.pendingAdminReview) {
        throw Exception('Cancellation request is not pending review');
      }

      final cancellationData = action.cancellationData!;
      final batch = _firestore.batch();
      final actionRef = _firestore.collection(_collectionName).doc(actionId);
      final flightRef = _firestore
          .collection('flight_events')
          .doc(action.flightEventId);

      batch.update(actionRef, {
        'cancellationStatus': CancellationStatus.bankDetailsSubmitted.wireValue,
        'cancellationData': {
          ...cancellationData.toJson(),
          'bankAccountDetails': bankAccountDetails,
        },
        'lastModifiedAt': Timestamp.now(),
      });

      batch.update(flightRef, {
        'cancellationStatus': CancellationStatus.bankDetailsSubmitted.wireValue,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to update cancellation bank details: $e');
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

      await _firestore.collection(_collectionName).doc(actionId).update({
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

      if (action.actionType != BookingActionType.reschedule) {
        throw Exception('This action is not a reschedule request');
      }

      final flightDoc = await _firestore
          .collection('flight_events')
          .doc(action.flightEventId)
          .get();

      final previousStatus = action.previousStatus ??
          (flightDoc.exists ? FlightEventModel.fromFirestore(flightDoc).previousStatus : null);
      final restoredStatus = previousStatus ?? FlightStatus.readyForFlight;

      final batch = _firestore.batch();
      final actionRef = _firestore.collection(_collectionName).doc(actionId);
      final flightRef = _firestore
          .collection('flight_events')
          .doc(action.flightEventId);

      batch.update(actionRef, {
        'status': 'rejected',
        'adminRejectedAt': Timestamp.now(),
        'adminRejectedBy': adminId,
        'adminRejectionReason': rejectionReason,
        'previousStatus': FieldValue.delete(),
        'lastModifiedAt': Timestamp.now(),
      });

      batch.update(flightRef, {
        'currentRescheduleActionId': FieldValue.delete(),
        'previousStatus': FieldValue.delete(),
        'rescheduleReason': FieldValue.delete(),
        'status': restoredStatus.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();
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

      await _firestore.collection(_collectionName).doc(actionId).update({
        'status': 'approved',
        'adminApprovedAt': Timestamp.now(),
        'adminApprovedBy': adminId,
        'cancellationStatus': CancellationStatus.refundProcessing.wireValue,
        'cancellationData': {
          ...cancellationData.toJson(),
          'refundApproved': refundApproved.toJson(),
        },
        'lastModifiedAt': Timestamp.now(),
      });

      await _firestore
          .collection('flight_events')
          .doc(action.flightEventId)
          .update({
            'status': FlightStatus.cancelled.name,
            'currentCancelActionId': FieldValue.delete(),
            'cancellationStatus': CancellationStatus.refundProcessing.wireValue,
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

      await _firestore.collection(_collectionName).doc(actionId).update({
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

      await _firestore
          .collection('flight_events')
          .doc(action.flightEventId)
          .update({
            'currentCancelActionId': FieldValue.delete(),
            'cancellationStatus': FieldValue.delete(),
          });
    } catch (e) {
      throw Exception('Failed to reject cancellation: $e');
    }
  }

  /// Customer accepts an admin-initiated cancellation and finalizes the full refund.
  Future<void> acceptAdminCancellation({
    required String actionId,
    required String customerId,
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
      if (action.actionType != BookingActionType.cancel) {
        throw Exception('This action is not a cancellation request');
      }
      if (action.status != BookingActionStatus.pendingAdminReview) {
        throw Exception('Cancellation request is not pending review');
      }
      if (action.customerId != customerId) {
        throw Exception('You are not authorized to accept this cancellation');
      }

      final cancellationData = action.cancellationData!;
      final refundApproved = RefundApproved(
        approvedAt: Timestamp.now(),
        approvedBy: customerId,
        approvedAmount: cancellationData.refundCalculated.estimatedRefundAmount,
        adminNotes: 'Customer accepted admin cancellation',
        refundMethod: 'automatic',
        status: RefundStatus.approved,
      );

      final batch = _firestore.batch();
      final actionRef = _firestore.collection(_collectionName).doc(actionId);
      final flightRef = _firestore
          .collection('flight_events')
          .doc(action.flightEventId);
      final bookingRef = _firestore
          .collection('bookings')
          .doc(action.bookingId);

      batch.update(actionRef, {
        'status': BookingActionStatus.executed.name,
        'cancellationStatus': CancellationStatus.refundProcessing.wireValue,
        'executedAt': Timestamp.now(),
        'cancellationData': {
          ...cancellationData.toJson(),
          'refundApproved': refundApproved.toJson(),
          'bookingMarkedCancelledAt': Timestamp.now(),
        },
        'lastModifiedAt': Timestamp.now(),
      });

      batch.update(flightRef, {
        'status': FlightStatus.cancelled.name,
        'currentCancelActionId': FieldValue.delete(),
        'cancellationStatus': CancellationStatus.refundProcessing.wireValue,
        'refundApprovedAmount': refundApproved.approvedAmount,
        'refundStatus': 'approved',
        'refundProcessedAt': Timestamp.now(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      batch.update(bookingRef, {'status': 'cancelled'});

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to accept admin cancellation: $e');
    }
  }

  // ─────────────────────────────────────────────
  // EXECUTION (System/Scheduled Job)
  // ─────────────────────────────────────────────

  /// Execute approved reschedule
  /// Called by: Scheduled job or trigger after admin approval
  Future<void> executeApprovedReschedule({required String actionId}) async {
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

      final originalFlightDoc = await _firestore
          .collection('flight_events')
          .doc(action.flightEventId)
          .get();

      final originalFlight = FlightEventModel.fromFirestore(originalFlightDoc);

      final newFlightRef = _firestore.collection('flight_events').doc();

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

      await _firestore
          .collection('flight_events')
          .doc(action.flightEventId)
          .update({
            'status': 'rescheduled',
            'currentRescheduleActionId': FieldValue.delete(),
            'updatedAt': Timestamp.now(),
          });

      await _firestore.collection(_collectionName).doc(actionId).update({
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
  Future<void> executeApprovedCancellation({required String actionId}) async {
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

      await _firestore
          .collection('flight_events')
          .doc(action.flightEventId)
          .update({
            'status': 'cancelled',
            'currentCancelActionId': FieldValue.delete(),
            'cancellationStatus': CancellationStatus.refunded.wireValue,
            'refundApprovedAmount': refundApproved.approvedAmount,
            'refundStatus': 'approved',
            'refundProcessedAt': Timestamp.now(),
            'updatedAt': Timestamp.now(),
          });

      await _firestore.collection('bookings').doc(action.bookingId).update({
        'status': 'cancelled',
      });

      await _firestore.collection(_collectionName).doc(actionId).update({
        'status': 'executed',
        'cancellationStatus': CancellationStatus.refunded.wireValue,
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
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => BookingAction.fromFirestore(doc))
              .toList(),
        );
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

      if (!doc.exists) return null;

      return BookingAction.fromFirestore(doc);
    } catch (e) {
      throw Exception('Failed to fetch booking action: $e');
    }
  }

  /// Get pending action for a specific flight event
  Future<BookingAction?> getPendingActionForFlight(String flightEventId) async {
    try {
      final snapshot = await _firestore
          .collection(_collectionName)
          .where('flightEventId', isEqualTo: flightEventId)
          .where('status', isEqualTo: 'pendingAdminReview')
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;

      return BookingAction.fromFirestore(snapshot.docs.first);
    } catch (e) {
      throw Exception('Failed to fetch pending action for flight: $e');
    }
  }

  /// Get most recent reschedule action for a flight event
  Future<BookingAction?> getCurrentRescheduleAction(
    String flightEventId,
  ) async {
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
