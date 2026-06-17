import 'package:cloud_firestore/cloud_firestore.dart';
import 'flight_event_model.dart';

enum BookingActionType { reschedule, cancel }

enum BookingActionStatus { pendingAdminReview, approved, rejected, executed }

enum RefundStatus { pending, approved, rejected, processed, completed }

enum CancellationStatus {
  cancelRequested,
  cancellationApproved,
  bankDetailsPending,
  bankDetailsSubmitted,
  refundProcessing,
  refunded,
  cancelled,
}

extension CancellationStatusWireValue on CancellationStatus {
  String get wireValue {
    switch (this) {
      case CancellationStatus.cancelRequested:
        return 'cancel_requested';
      case CancellationStatus.cancellationApproved:
        return 'cancellation_approved';
      case CancellationStatus.bankDetailsPending:
        return 'bank_details_pending';
      case CancellationStatus.bankDetailsSubmitted:
        return 'bank_details_submitted';
      case CancellationStatus.refundProcessing:
        return 'refund_processing';
      case CancellationStatus.refunded:
        return 'refunded';
      case CancellationStatus.cancelled:
        return 'cancelled';
    }
  }
}

CancellationStatus? cancellationStatusFromWireValue(String? value) {
  if (value == null || value.isEmpty) return null;

  for (final status in CancellationStatus.values) {
    if (status.wireValue == value || status.name == value) {
      return status;
    }
  }

  return null;
}

class BookingAction {
  final String id;
  final String bookingId;
  final String flightEventId;
  final String customerId;
  final BookingActionType actionType;
  final Timestamp createdAt;

  // Status tracking
  final BookingActionStatus status;
  final CancellationStatus? cancellationStatus;
  final Timestamp submittedAt;
  final String requestedBy;

  // Common validation
  final Timestamp originalFlightDate;
  final int hoursBeforeFlight;
  final bool isValidByBusinessRules;

  // Reschedule data (conditional)
  final RescheduleData? rescheduleData;
  final FlightStatus? previousStatus;

  // Cancellation data (conditional)
  final CancellationData? cancellationData;

  BookingAction({
    required this.id,
    required this.bookingId,
    required this.flightEventId,
    required this.customerId,
    required this.actionType,
    required this.createdAt,
    required this.status,
    this.cancellationStatus,
    required this.submittedAt,
    required this.requestedBy,
    required this.originalFlightDate,
    required this.hoursBeforeFlight,
    required this.isValidByBusinessRules,
    this.rescheduleData,
    this.previousStatus,
    this.cancellationData,
  });

  bool get isPendingApproval =>
      status == BookingActionStatus.pendingAdminReview;
  bool get isApproved => status == BookingActionStatus.approved;
  bool get isRejected => status == BookingActionStatus.rejected;
  bool get isExecuted => status == BookingActionStatus.executed;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bookingId': bookingId,
      'flightEventId': flightEventId,
      'customerId': customerId,
      'actionType': actionType.name,
      'createdAt': createdAt,
      'status': status.name,
      'cancellationStatus': cancellationStatus?.wireValue,
      'submittedAt': submittedAt,
      'requestedBy': requestedBy,
      'originalFlightDate': originalFlightDate,
      'hoursBeforeFlight': hoursBeforeFlight,
      'isValidByBusinessRules': isValidByBusinessRules,
      'rescheduleData': rescheduleData?.toJson(),
      'previousStatus': previousStatus?.name,
      'cancellationData': cancellationData?.toJson(),
    };
  }

  factory BookingAction.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final actionType = BookingActionType.values.firstWhere(
      (e) => e.name == data['actionType'],
      orElse: () => BookingActionType.cancel,
    );
    final status = BookingActionStatus.values.firstWhere(
      (e) => e.name == data['status'],
      orElse: () => BookingActionStatus.pendingAdminReview,
    );
    final cancellationData = data['cancellationData'] != null
        ? CancellationData.fromJson(
            Map<String, dynamic>.from(data['cancellationData'] as Map),
          )
        : null;
    final cancellationStatus = actionType == BookingActionType.cancel
        ? cancellationStatusFromWireValue(
                data['cancellationStatus'] as String?,
              ) ??
              _inferCancellationStatus(status, cancellationData)
        : null;

    return BookingAction(
      id: doc.id,
      bookingId: data['bookingId'] ?? '',
      flightEventId: data['flightEventId'] ?? '',
      customerId: data['customerId'] ?? '',
      actionType: actionType,
      createdAt: data['createdAt'] as Timestamp? ?? Timestamp.now(),
      status: status,
      cancellationStatus: cancellationStatus,
      submittedAt: data['submittedAt'] as Timestamp? ?? Timestamp.now(),
      requestedBy: data['requestedBy'] ?? '',
      originalFlightDate:
          data['originalFlightDate'] as Timestamp? ?? Timestamp.now(),
      hoursBeforeFlight: data['hoursBeforeFlight'] ?? 0,
      isValidByBusinessRules: data['isValidByBusinessRules'] ?? false,
      rescheduleData: data['rescheduleData'] != null
          ? RescheduleData.fromJson(
              Map<String, dynamic>.from(data['rescheduleData'] as Map),
            )
          : null,
      previousStatus: data['previousStatus'] != null
          ? FlightStatus.values.firstWhere(
              (e) => e.name == data['previousStatus'],
              orElse: () => FlightStatus.pending,
            )
          : null,
      cancellationData: cancellationData,
    );
  }

  static CancellationStatus _inferCancellationStatus(
    BookingActionStatus status,
    CancellationData? cancellationData,
  ) {
    final bankDetails = cancellationData?.bankAccountDetails?.trim();
    final hasBankDetails = bankDetails != null && bankDetails.isNotEmpty;
    final refundStatus = cancellationData?.refundApproved?.status;

    if (refundStatus == RefundStatus.completed) {
      return CancellationStatus.refunded;
    }
    if (refundStatus == RefundStatus.processed) {
      return CancellationStatus.refundProcessing;
    }
    if (status == BookingActionStatus.executed) {
      return CancellationStatus.cancelled;
    }
    if (status == BookingActionStatus.approved) {
      return CancellationStatus.cancellationApproved;
    }
    if (hasBankDetails) return CancellationStatus.bankDetailsSubmitted;

    return CancellationStatus.bankDetailsPending;
  }
}

class RescheduleData {
  final Timestamp requestedNewDate;
  final String requestedTimeSlot;
  final String rescheduleReason;
  final int rescheduleCount;
  final bool isWithinRescheduleLimit;
  final Timestamp? approvedNewDate;
  final String? approvedTimeSlot;
  final String? newFlightEventId;
  final String? oldFlightEventId;

  RescheduleData({
    required this.requestedNewDate,
    required this.requestedTimeSlot,
    required this.rescheduleReason,
    required this.rescheduleCount,
    required this.isWithinRescheduleLimit,
    this.approvedNewDate,
    this.approvedTimeSlot,
    this.newFlightEventId,
    this.oldFlightEventId,
  });

  Map<String, dynamic> toJson() {
    return {
      'requestedNewDate': requestedNewDate,
      'requestedTimeSlot': requestedTimeSlot,
      'rescheduleReason': rescheduleReason,
      'rescheduleCount': rescheduleCount,
      'isWithinRescheduleLimit': isWithinRescheduleLimit,
    };
  }

  factory RescheduleData.fromJson(Map<String, dynamic> json) {
    return RescheduleData(
      requestedNewDate:
          json['requestedNewDate'] as Timestamp? ?? Timestamp.now(),
      requestedTimeSlot: json['requestedTimeSlot'] ?? '',
      rescheduleReason: json['rescheduleReason'] ?? '',
      rescheduleCount: json['rescheduleCount'] ?? 0,
      isWithinRescheduleLimit: json['isWithinRescheduleLimit'] ?? false,
      approvedNewDate: json['approvedNewDate'] as Timestamp?,
      approvedTimeSlot: json['approvedTimeSlot'],
      newFlightEventId: json['newFlightEventId'],
      oldFlightEventId: json['oldFlightEventId'],
    );
  }
}

class CancellationData {
  final String cancellationReason;
  final String? bankAccountDetails;
  final RefundCalculated refundCalculated;
  final RefundApproved? refundApproved;
  final RefundRejected? refundRejected;
  final Timestamp? bookingMarkedCancelledAt;

  CancellationData({
    required this.cancellationReason,
    this.bankAccountDetails,
    required this.refundCalculated,
    this.refundApproved,
    this.refundRejected,
    this.bookingMarkedCancelledAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'cancellationReason': cancellationReason,
      'bankAccountDetails': bankAccountDetails,
      'refundCalculated': refundCalculated.toJson(),
      'refundApproved': refundApproved?.toJson(),
      'refundRejected': refundRejected?.toJson(),
      'bookingMarkedCancelledAt': bookingMarkedCancelledAt,
    };
  }

  factory CancellationData.fromJson(Map<String, dynamic> json) {
    return CancellationData(
      cancellationReason: json['cancellationReason'] ?? '',
      bankAccountDetails: json['bankAccountDetails'],
      refundCalculated: RefundCalculated.fromJson(
        Map<String, dynamic>.from(json['refundCalculated'] as Map? ?? {}),
      ),
      refundApproved: json['refundApproved'] != null
          ? RefundApproved.fromJson(
              Map<String, dynamic>.from(json['refundApproved'] as Map),
            )
          : null,
      refundRejected: json['refundRejected'] != null
          ? RefundRejected.fromJson(
              Map<String, dynamic>.from(json['refundRejected'] as Map),
            )
          : null,
      bookingMarkedCancelledAt: json['bookingMarkedCancelledAt'] as Timestamp?,
    );
  }
}

class RefundCalculated {
  final Timestamp requestedAt;
  final int timelineHours;
  final int refundPercentage;
  final String refundReason;
  final bool isRefundable;
  final String? denyReason;
  final double estimatedRefundAmount;

  RefundCalculated({
    required this.requestedAt,
    required this.timelineHours,
    required this.refundPercentage,
    required this.refundReason,
    required this.isRefundable,
    this.denyReason,
    required this.estimatedRefundAmount,
  });

  Map<String, dynamic> toJson() {
    return {
      'requestedAt': requestedAt,
      'timelineHours': timelineHours,
      'refundPercentage': refundPercentage,
      'refundReason': refundReason,
      'isRefundable': isRefundable,
      'denyReason': denyReason,
      'estimatedRefundAmount': estimatedRefundAmount,
    };
  }

  factory RefundCalculated.fromJson(Map<String, dynamic> json) {
    return RefundCalculated(
      requestedAt: json['requestedAt'] as Timestamp? ?? Timestamp.now(),
      timelineHours: json['timelineHours'] ?? 0,
      refundPercentage: json['refundPercentage'] ?? 0,
      refundReason: json['refundReason'] ?? '',
      isRefundable: json['isRefundable'] ?? false,
      denyReason: json['denyReason'],
      estimatedRefundAmount: (json['estimatedRefundAmount'] ?? 0).toDouble(),
    );
  }
}

class RefundApproved {
  final Timestamp approvedAt;
  final String approvedBy;
  final double approvedAmount;
  final String? adminNotes;
  final String refundMethod;
  final RefundStatus status;
  final Timestamp? completedAt;

  RefundApproved({
    required this.approvedAt,
    required this.approvedBy,
    required this.approvedAmount,
    this.adminNotes,
    required this.refundMethod,
    required this.status,
    this.completedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'approvedAt': approvedAt,
      'approvedBy': approvedBy,
      'approvedAmount': approvedAmount,
      'adminNotes': adminNotes,
      'refundMethod': refundMethod,
      'status': status.name,
      'completedAt': completedAt,
    };
  }

  factory RefundApproved.fromJson(Map<String, dynamic> json) {
    return RefundApproved(
      approvedAt: json['approvedAt'] as Timestamp? ?? Timestamp.now(),
      approvedBy: json['approvedBy'] ?? '',
      approvedAmount: (json['approvedAmount'] ?? 0).toDouble(),
      adminNotes: json['adminNotes'],
      refundMethod: json['refundMethod'] ?? 'manual',
      status: RefundStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => RefundStatus.approved,
      ),
      completedAt: json['completedAt'] as Timestamp?,
    );
  }
}

class RefundRejected {
  final Timestamp rejectedAt;
  final String rejectedBy;
  final String reason;
  final String? notes;

  RefundRejected({
    required this.rejectedAt,
    required this.rejectedBy,
    required this.reason,
    this.notes,
  });

  Map<String, dynamic> toJson() {
    return {
      'rejectedAt': rejectedAt,
      'rejectedBy': rejectedBy,
      'reason': reason,
      'notes': notes,
    };
  }

  factory RefundRejected.fromJson(Map<String, dynamic> json) {
    return RefundRejected(
      rejectedAt: json['rejectedAt'] as Timestamp? ?? Timestamp.now(),
      rejectedBy: json['rejectedBy'] ?? '',
      reason: json['reason'] ?? '',
      notes: json['notes'],
    );
  }
}
