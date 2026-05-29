import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/notification_model.dart';

// ─────────────────────────────────────────────────────────────
//  NotificationService
//
//  Pure Firestore — no FCM, no backend.
//
//  Firestore indexes needed (create in Firebase console):
//    Collection: notifications
//      • userId ASC + createdAt DESC        (for notification list)
//      • userId ASC + isRead ASC            (for unread count)
//
//  Assumes your `users` collection has a `role` field.
//  e.g.  users/{uid}  →  { role: "admin" | "customer", ... }
//  Adapt _getAdminUids() if your schema differs.
// ─────────────────────────────────────────────────────────────

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const _col = 'notifications';

  // ── Low-level write ────────────────────────────────────────

  /// Create a single notification document.
  Future<void> createNotification({
    required String userId,
    required String title,
    required String message,
    required String type,
    Map<String, dynamic>? data,
  }) async {
    await _db.collection(_col).add({
      'userId': userId,
      'title': title,
      'message': message,
      'type': type,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
      if (data != null) 'data': data,
    });
  }

  /// Send a notification to every user whose role == 'admin'.
  Future<void> notifyAdmins({
    required String title,
    required String message,
    required String type,
    Map<String, dynamic>? data,
  }) async {
    final adminUids = await _getAdminUids();
    if (adminUids.isEmpty) return;

    final batch = _db.batch();
    for (final uid in adminUids) {
      final ref = _db.collection(_col).doc();
      batch.set(ref, {
        'userId': uid,
        'title': title,
        'message': message,
        'type': type,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
        if (data != null) 'data': data,
      });
    }
    await batch.commit();
  }

  // ── Reads ──────────────────────────────────────────────────

  /// Real-time stream of all notifications for a user, newest first.
  Stream<List<NotificationModel>> getUserNotifications(String userId) {
    return _db
        .collection(_col)
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map(NotificationModel.fromFirestore).toList());
  }

  /// Real-time unread count — drives the badge widget.
  Stream<int> getUnreadCount(String userId) {
    return _db
        .collection(_col)
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  // ── Mark read ──────────────────────────────────────────────

  Future<void> markAsRead(String notificationId) async {
    await _db.collection(_col).doc(notificationId).update({'isRead': true});
  }

  Future<void> markAllAsRead(String userId) async {
    final unread = await _db
        .collection(_col)
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();

    final batch = _db.batch();
    for (final doc in unread.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  // ── Booking-event convenience methods ──────────────────────

  /// Call after createBookingWithSlotUpdate() succeeds.
  Future<void> onBookingCreated({
    required String bookingId,
    required String customerId,
    required String customerName,
    required String flightDate, // e.g. "Jan 15, 2025 • 09:00–11:00"
  }) async {
    await notifyAdmins(
      title: 'New Booking Request',
      message: '$customerName has submitted a booking for $flightDate. '
          'Payment proof attached — please review.',
      type: NotificationType.newBooking,
      data: {'bookingId': bookingId, 'customerId': customerId},
    );
  }

  /// Call after approveBooking() succeeds.
  Future<void> onBookingApproved({
    required String bookingId,
    required String customerId,
    required String flightDate,
  }) async {
    await createNotification(
      userId: customerId,
      title: 'Booking Approved ✈️',
      message: 'Great news! Your booking for $flightDate has been approved. '
          'Check your upcoming flights.',
      type: NotificationType.bookingApproved,
      data: {'bookingId': bookingId},
    );
  }

  /// Call after rejectBooking() succeeds.
  Future<void> onBookingRejected({
    required String bookingId,
    required String customerId,
    required String flightDate,
    required String reason,
  }) async {
    await createNotification(
      userId: customerId,
      title: 'Action Required — Booking Update',
      message: 'Your booking for $flightDate needs attention. '
          'Reason: $reason. '
          'Please re-upload your payment proof or cancel the booking.',
      type: NotificationType.bookingRejected,
      data: {'bookingId': bookingId, 'reason': reason},
    );
  }

  /// Call after customer re-uploads payment proof on a rejected booking.
  Future<void> onPaymentResubmitted({
    required String bookingId,
    required String customerId,
    required String customerName,
    required String flightDate,
  }) async {
    await notifyAdmins(
      title: 'Payment Proof Resubmitted',
      message: '$customerName has uploaded a new payment proof for '
          '$flightDate. Please review again.',
      type: NotificationType.paymentResubmitted,
      data: {'bookingId': bookingId, 'customerId': customerId},
    );
  }

  /// Call after customer cancels a rejected booking.
  Future<void> onBookingCancelledByCustomer({
    required String bookingId,
    required String customerName,
    required String flightDate,
  }) async {
    await notifyAdmins(
      title: 'Booking Cancelled by Customer',
      message: '$customerName has cancelled their booking for $flightDate.',
      type: NotificationType.bookingCancelled,
      data: {'bookingId': bookingId},
    );
  }

  // ── Private helpers ────────────────────────────────────────

  /// Fetch UIDs of all admin users.
  /// Adapt the query if your role field or collection name differs.
  Future<List<String>> _getAdminUids() async {
    try {
      final snap = await _db
          .collection('users')
          .where('role', isEqualTo: 'admin')
          .get();
      return snap.docs.map((d) => d.id).toList();
    } catch (e) {
      // If no 'users' collection or index missing, return empty.
      // See INTEGRATION.md for Firestore setup.
      return [];
    }
  }
}