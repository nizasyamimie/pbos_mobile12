import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/booking_model.dart';
import '../services/notification_service.dart'; // ← NEW

class BookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final NotificationService _notifications = NotificationService(); // ← NEW
  static const String _collectionName = 'bookings';

  // ── Create ─────────────────────────────────────────────────

  /// Returns booking ID if successful.
  /// [flightDateDisplay] is used in admin notification e.g. "Jan 15, 2025 • 09:00–11:00"
  /// Pass it from BookingScreen: DateFormat('MMM dd, yyyy').format(widget.slot.date)
  Future<String> createBookingWithSlotUpdate({
    required String slotId,
    required String userId,
    required String name,
    required String email,
    required String phone,
    String? paymentProofUrl,
    String flightDateDisplay = 'your scheduled date', // ← NEW optional param
  }) async {
    try {
      const status = 'pending_approval';

      final bookingRef = _firestore.collection(_collectionName).doc();

      final booking = Booking(
        id: bookingRef.id,
        slotId: slotId,
        userId: userId,
        name: name,
        email: email,
        phone: phone,
        paymentProofUrl: paymentProofUrl,
        status: status,
        createdAt: Timestamp.now(),
      );

      final bookingId = await FirebaseFirestore.instance
          .runTransaction((transaction) async {
        transaction.set(bookingRef, booking.toJson());

        final slotRef = _firestore.collection('slots').doc(slotId);
        transaction.update(slotRef, {
          'status': 'pending',
          'bookingId': bookingRef.id,
          'booked': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        return bookingRef.id;
      });

      // ── NEW: notify all admins of new booking ──────────────
      await _notifications.onBookingCreated(
        bookingId: bookingId,
        customerId: userId,
        customerName: name,
        flightDate: flightDateDisplay,
      );

      return bookingId;
    } catch (e) {
      throw Exception('Failed to create booking and update slot: $e');
    }
  }

  // ── Read ───────────────────────────────────────────────────

  Future<List<Booking>> getBookingsByUserId(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => Booking.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch bookings for user $userId: $e');
    }
  }

  Future<List<Booking>> getAllBookings() async {
    try {
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .orderBy('createdAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => Booking.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch all bookings: $e');
    }
  }

  Future<List<Booking>> getBookingsByStatus(String status) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('status', isEqualTo: status)
          .orderBy('createdAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => Booking.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch bookings with status $status: $e');
    }
  }

  Future<Booking?> getBookingById(String bookingId) async {
    try {
      final doc = await _firestore
          .collection(_collectionName)
          .doc(bookingId)
          .get();

      if (!doc.exists) return null;
      return Booking.fromFirestore(doc);
    } catch (e) {
      throw Exception('Failed to fetch booking $bookingId: $e');
    }
  }

  // ── NEW: Real-time stream of pending/rejected bookings for a customer ──
  //
  //  Firestore index needed:
  //    Collection: bookings
  //    Fields: userId ASC, status ASC, createdAt DESC
  //  Create at: Firebase Console → Firestore → Indexes
  //
  Stream<List<Booking>> getCustomerPendingBookingsStream(String userId) {
    return _firestore
        .collection(_collectionName)
        .where('userId', isEqualTo: userId)
        .where('status', whereIn: ['pending_approval', 'rejected'])
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((doc) => Booking.fromFirestore(doc)).toList());
  }

  // ── Admin actions ──────────────────────────────────────────

  /// Approve a booking (Admin only).
  /// Pass [flightDateDisplay] so the customer notification is readable.
  Future<void> approveBooking(
    String bookingId,
    String adminUid,
    String? barcodeUrl, {
    String flightDateDisplay = 'your scheduled date', // ← NEW optional param
  }) async {
    try {
      final booking = await getBookingById(bookingId);
      if (booking == null) throw Exception('Booking not found');

      await _firestore.runTransaction((transaction) async {
        transaction.update(
          _firestore.collection(_collectionName).doc(bookingId),
          {
            'status': 'approved',
            'approvedAt': FieldValue.serverTimestamp(),
            'approvedBy': adminUid,
            'barcodeUrl': barcodeUrl,
          },
        );

        transaction.update(
          _firestore.collection('slots').doc(booking.slotId),
          {
            'status': 'confirmed',
            'updatedAt': FieldValue.serverTimestamp(),
          },
        );
      });

      // ── NEW: notify customer ───────────────────────────────
      await _notifications.onBookingApproved(
        bookingId: bookingId,
        customerId: booking.userId,
        flightDate: flightDateDisplay,
      );
    } catch (e) {
      throw Exception('Failed to approve booking $bookingId: $e');
    }
  }

  /// Reject a booking (Admin only).
  Future<void> rejectBooking(
    String bookingId,
    String reason, {
    String flightDateDisplay = 'your scheduled date', // ← NEW optional param
  }) async {
    try {
      final booking = await getBookingById(bookingId);
      if (booking == null) throw Exception('Booking not found');

      await _firestore.runTransaction((transaction) async {
        transaction.update(
          _firestore.collection(_collectionName).doc(bookingId),
          {
            'status': 'rejected',
            'rejectionReason': reason,
          },
        );

        // Restore slot to available
        transaction.update(
          _firestore.collection('slots').doc(booking.slotId),
          {
            'status': 'available',
            'bookingId': null,
            'booked': FieldValue.increment(-1),
            'updatedAt': FieldValue.serverTimestamp(),
          },
        );
      });

      // ── NEW: notify customer ───────────────────────────────
      await _notifications.onBookingRejected(
        bookingId: bookingId,
        customerId: booking.userId,
        flightDate: flightDateDisplay,
        reason: reason,
      );
    } catch (e) {
      throw Exception('Failed to reject booking $bookingId: $e');
    }
  }

  // ── NEW: Customer self-service after rejection ─────────────

  /// Customer re-uploads a new payment proof on a rejected booking.
  /// Resets status to pending_approval and notifies admins.
  Future<void> resubmitWithNewPaymentProof({
    required String bookingId,
    required String newPaymentProofUrl,
    required String customerName,
    String flightDateDisplay = 'your scheduled date',
  }) async {
    try {
      final booking = await getBookingById(bookingId);
      if (booking == null) throw Exception('Booking not found');

      // Restore slot to pending (re-lock it for this booking)
      await _firestore.runTransaction((transaction) async {
        transaction.update(
          _firestore.collection(_collectionName).doc(bookingId),
          {
            'paymentProofUrl': newPaymentProofUrl,
            'status': 'pending_approval',
            'rejectionReason': null, // clear old reason
          },
        );

        transaction.update(
          _firestore.collection('slots').doc(booking.slotId),
          {
            'status': 'pending',
            'bookingId': bookingId,
            'booked': FieldValue.increment(1), // re-lock seat
            'updatedAt': FieldValue.serverTimestamp(),
          },
        );
      });

      // Notify admins to review again
      await _notifications.onPaymentResubmitted(
        bookingId: bookingId,
        customerId: booking.userId,
        customerName: customerName,
        flightDate: flightDateDisplay,
      );
    } catch (e) {
      throw Exception('Failed to resubmit payment proof: $e');
    }
  }

  /// Customer cancels their own rejected booking and frees the linked slot.
  Future<void> cancelRejectedBookingByCustomer({
    required String bookingId,
    required String customerName,
    String flightDateDisplay = 'your scheduled date',
  }) async {
    try {
      final booking = await getBookingById(bookingId);
      if (booking == null) throw Exception('Booking not found');

      await _firestore.runTransaction((transaction) async {
        final bookingRef = _firestore.collection(_collectionName).doc(bookingId);
        final slotRef = _firestore.collection('slots').doc(booking.slotId);
        final slotDoc = await transaction.get(slotRef);

        transaction.update(bookingRef, {'status': 'cancelled'});

        if (!slotDoc.exists) return;

        final slotData = slotDoc.data() ?? {};
        final currentBooked = (slotData['booked'] as num?)?.toInt() ?? 0;
        final shouldReleaseBooked = slotData['status'] != 'available' ||
            slotData['bookingId'] == bookingId;

        transaction.update(slotRef, {
          'status': 'available',
          'bookingId': null,
          if (shouldReleaseBooked)
            'booked': currentBooked > 0 ? currentBooked - 1 : 0,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      // Notify admins so they're aware
      await _notifications.onBookingCancelledByCustomer(
        bookingId: bookingId,
        customerName: customerName,
        flightDate: flightDateDisplay,
      );
    } catch (e) {
      throw Exception('Failed to cancel booking $bookingId: $e');
    }
  }

  // ── Existing helpers (unchanged) ───────────────────────────

  Future<void> updatePaymentProof(
      String bookingId, String paymentProofUrl) async {
    try {
      await _firestore.collection(_collectionName).doc(bookingId).update({
        'paymentProofUrl': paymentProofUrl,
        'status': 'pending_approval',
      });
    } catch (e) {
      throw Exception(
          'Failed to update payment proof for booking $bookingId: $e');
    }
  }

  Future<void> deleteBooking(String bookingId) async {
    try {
      final booking = await getBookingById(bookingId);
      if (booking?.isApproved == true) {
        throw Exception('Cannot delete an approved booking');
      }
      await _firestore.collection(_collectionName).doc(bookingId).delete();
    } catch (e) {
      throw Exception('Failed to delete booking $bookingId: $e');
    }
  }

  Stream<List<Booking>> getBookingsByStatusStream(String status) {
    return _firestore
        .collection(_collectionName)
        .where('status', isEqualTo: status)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Booking.fromFirestore(doc))
            .toList());
  }

  Stream<List<Booking>> getAllBookingsStream() {
    return _firestore
        .collection(_collectionName)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Booking.fromFirestore(doc))
            .toList());
  }
}
