import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────────────────────────
//  Booking status constants — use these everywhere
// ─────────────────────────────────────────────────────────────
class BookingStatus {
  BookingStatus._();

  // Pending-actions bucket
  static const pendingApproval    = 'pending_approval';
  static const reschedulePending  = 'reschedule_pending';
  static const rescheduleProposed = 'reschedule_proposed'; // admin proposed, customer must act
  static const awaitingResponse   = 'awaiting_response';
  static const cancellationPending = 'cancellation_pending';
  static const refundProcessing   = 'refund_processing';
  static const rejected           = 'rejected';

  // Upcoming bucket
  static const approved  = 'approved';
  static const confirmed = 'confirmed';

  // Completed bucket
  static const completed = 'completed';

  // Cancelled (final, no bucket display)
  static const cancelled = 'cancelled';

  // Which statuses live in "Pending Actions"
  static const pendingActionStatuses = {
    pendingApproval,
    reschedulePending,
    rescheduleProposed,
    awaitingResponse,
    cancellationPending,
    refundProcessing,
    rejected,
  };

  // Which statuses live in "Upcoming"
  static const upcomingStatuses = {approved, confirmed};

  // Which statuses live in "Completed"
  static const completedStatuses = {completed};
}

// ─────────────────────────────────────────────────────────────
//  Notification type constants
// ─────────────────────────────────────────────────────────────
class NotificationType {
  NotificationType._();

  // Admin receives
  static const newBooking          = 'new_booking';
  static const rescheduleRequest   = 'reschedule_request';
  static const cancellationRequest = 'cancellation_request';

  // Customer receives
  static const bookingApproved      = 'booking_approved';
  static const bookingRejected      = 'booking_rejected';
  static const rescheduleProposed   = 'reschedule_proposed';
  static const rescheduleAccepted   = 'reschedule_accepted';
  static const rescheduleRejected   = 'reschedule_rejected';
  static const cancellationApproved = 'cancellation_approved';
  static const refundProcessing     = 'refund_processing';
  static const refundCompleted      = 'refund_completed';

  // Admin receives (from customer actions)
  static const paymentResubmitted  = 'payment_resubmitted';
  static const bookingCancelled    = 'booking_cancelled';
}

// ─────────────────────────────────────────────────────────────
//  NotificationModel
// ─────────────────────────────────────────────────────────────
class NotificationModel {
  final String id;
  final String userId;      // recipient UID
  final String title;
  final String message;
  final String type;        // one of NotificationType.*
  final bool isRead;
  final Timestamp createdAt;
  final Map<String, dynamic>? data; // bookingId, amount, date, etc.

  const NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.data,
  });

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return NotificationModel(
      id:        doc.id,
      userId:    d['userId']    ?? '',
      title:     d['title']     ?? '',
      message:   d['message']   ?? '',
      type:      d['type']      ?? '',
      isRead:    d['isRead']    ?? false,
      createdAt: d['createdAt'] as Timestamp? ?? Timestamp.now(),
      data:      d['data'] != null
                   ? Map<String, dynamic>.from(d['data'] as Map)
                   : null,
    );
  }

  Map<String, dynamic> toMap() => {
    'userId':    userId,
    'title':     title,
    'message':   message,
    'type':      type,
    'isRead':    isRead,
    'createdAt': createdAt,
    if (data != null) 'data': data,
  };

  NotificationModel copyWith({bool? isRead}) => NotificationModel(
    id:        id,
    userId:    userId,
    title:     title,
    message:   message,
    type:      type,
    isRead:    isRead ?? this.isRead,
    createdAt: createdAt,
    data:      data,
  );
}