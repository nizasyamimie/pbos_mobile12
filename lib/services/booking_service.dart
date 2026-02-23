import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/booking_model.dart';

class BookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collectionName = 'bookings';

  /// Create a new booking and update slot atomically
  /// Returns booking ID if successful
  Future<String> createBookingWithSlotUpdate({
    required String slotId,
    required String userId,
    required String name,
    required String email,
    required String phone,
    required int participants,
    String? paymentProofUrl,
  }) async {
    try {
      // Determine status based on payment proof
      final status = paymentProofUrl != null ? 'pending_approval' : 'pending_payment';

      final booking = Booking(
        id: '', // Will be set by Firestore
        slotId: slotId,
        userId: userId,
        name: name,
        email: email,
        phone: phone,
        participants: participants,
        paymentProofUrl: paymentProofUrl,
        status: status,
        createdAt: Timestamp.now(),
      );

      // Use transaction to create booking and update slot atomically
      final bookingId = await FirebaseFirestore.instance.runTransaction((transaction) async {
        // Create booking document
        final bookingRef = _firestore.collection(_collectionName).doc();
        transaction.set(bookingRef, booking.toJson());

        // Update slot with bookingId and status
        final slotRef = _firestore.collection('slots').doc(slotId);
        transaction.update(slotRef, {
          'status': 'pending',
          'bookingId': bookingRef.id,
          'booked': FieldValue.increment(participants),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        return bookingRef.id;
      });

      return bookingId;
    } catch (e) {
      throw Exception('Failed to create booking and update slot: $e');
    }
  }

  /// Get all bookings for a user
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

  /// Get all bookings (Admin only)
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

  /// Get bookings by status (e.g., "pending_approval", "approved", "rejected")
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

  /// Get a specific booking by ID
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

  /// Approve a booking (Admin only)
  /// Sets status to "approved", stores approver ID and timestamp
  Future<void> approveBooking(
    String bookingId,
    String adminUid,
    String? barcodeUrl,
  ) async {
    try {
      // First get the booking to find the slotId
      final booking = await getBookingById(bookingId);
      if (booking == null) {
        throw Exception('Booking not found');
      }

      // Use transaction to update both booking and slot
      await _firestore.runTransaction((transaction) async {
        // Update booking
        transaction.update(
          _firestore.collection(_collectionName).doc(bookingId),
          {
            'status': 'approved',
            'approvedAt': FieldValue.serverTimestamp(),
            'approvedBy': adminUid,
            'barcodeUrl': barcodeUrl,
          },
        );

        // Update slot status to confirmed (or keep as pending but mark as booked)
        transaction.update(
          _firestore.collection('slots').doc(booking.slotId),
          {
            'status': 'confirmed', // New status for approved bookings
            'updatedAt': FieldValue.serverTimestamp(),
          },
        );
      });
    } catch (e) {
      throw Exception('Failed to approve booking $bookingId: $e');
    }
  }

  /// Reject a booking (Admin only)
  /// Sets status to "rejected" and stores rejection reason
  Future<void> rejectBooking(
    String bookingId,
    String reason,
  ) async {
    try {
      // First get the booking to find the slotId and participants count
      final booking = await getBookingById(bookingId);
      if (booking == null) {
        throw Exception('Booking not found');
      }

      // Use transaction to update both booking and slot
      await _firestore.runTransaction((transaction) async {
        // Update booking
        transaction.update(
          _firestore.collection(_collectionName).doc(bookingId),
          {
            'status': 'rejected',
            'rejectionReason': reason,
          },
        );

        // Update slot: decrement booked count and set back to available
        transaction.update(
          _firestore.collection('slots').doc(booking.slotId),
          {
            'status': 'available',
            'booked': FieldValue.increment(-booking.participants), // Decrement
            'bookingId': null, // Clear the bookingId reference
            'updatedAt': FieldValue.serverTimestamp(),
          },
        );
      });
    } catch (e) {
      throw Exception('Failed to reject booking $bookingId: $e');
    }
  }

  /// Update booking payment proof URL
  Future<void> updatePaymentProof(String bookingId, String paymentProofUrl) async {
    try {
      await _firestore
          .collection(_collectionName)
          .doc(bookingId)
          .update({
        'paymentProofUrl': paymentProofUrl,
        'status': 'pending_approval', // Mark as ready for approval after proof upload
      });
    } catch (e) {
      throw Exception('Failed to update payment proof for booking $bookingId: $e');
    }
  }

  /// Delete a booking (only if not yet approved)
  Future<void> deleteBooking(String bookingId) async {
    try {
      final booking = await getBookingById(bookingId);
      if (booking?.isApproved == true) {
        throw Exception('Cannot delete an approved booking');
      }

      await _firestore
          .collection(_collectionName)
          .doc(bookingId)
          .delete();
    } catch (e) {
      throw Exception('Failed to delete booking $bookingId: $e');
    }
  }

  /// Stream bookings by status (Real-time updates for admin)
  Stream<List<Booking>> getBookingsByStatusStream(String status) {
    return _firestore
        .collection(_collectionName)
        .where('status', isEqualTo: status)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => Booking.fromFirestore(doc))
          .toList();
    });
  }

  /// Stream all bookings (Real-time updates for admin)
  Stream<List<Booking>> getAllBookingsStream() {
    return _firestore
        .collection(_collectionName)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => Booking.fromFirestore(doc))
          .toList();
    });
  }
}
