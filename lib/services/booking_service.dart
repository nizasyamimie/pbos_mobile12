import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/booking_model.dart';

class BookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collectionName = 'bookings';

  // Create a new booking
  /// Returns booking ID if successful
  Future<String> createBookingWithSlotUpdate({
    required String slotId,
    required String userId,
    required String name,
    required String email,
    required String phone,
    String? paymentProofUrl,
  }) async {
    try {
      // Determine status based on payment proof
      final status = paymentProofUrl != null ? 'pending_approval' : 'pending_payment';

      // Create booking ref early so we can use its ID before the transaction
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

      final bookingId = await FirebaseFirestore.instance.runTransaction((transaction) async {
        transaction.set(bookingRef, booking.toJson());

        // Update slot with bookingId and increment booked count by 1 (1-to-1 relationship)
        final slotRef = _firestore.collection('slots').doc(slotId);
        transaction.update(slotRef, {
          'status': 'pending',
          'bookingId': bookingRef.id,
          'booked': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        return bookingRef.id;
      });

      return bookingId;
    } catch (e) {
      throw Exception('Failed to create booking and update slot: $e');
    }
  }

  /// Get bookings data for a user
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
      final booking = await getBookingById(bookingId);
      if (booking == null) {
        throw Exception('Booking not found');
      }

      await _firestore.runTransaction((transaction) async {
        transaction.update(
          _firestore.collection(_collectionName).doc(bookingId), //go to bookings table, get the document with bookingId
          {
            'status': 'approved',
            'approvedAt': FieldValue.serverTimestamp(),
            'approvedBy': adminUid,
            'barcodeUrl': barcodeUrl,
          },
        );

        transaction.update( //update below
          _firestore.collection('slots').doc(booking.slotId),//go to slot table, find slot using booking.slotId
          {
            'status': 'confirmed',
            'updatedAt': FieldValue.serverTimestamp(),
          },
        );
      });
    } catch (e) {
      throw Exception('Failed to approve booking $bookingId: $e');
    }
  }

  /// Reject a booking (Admin only)
  /// Sets status to "rejected", restores slot to available and decrements booked count
  Future<void> rejectBooking(
    String bookingId,
    String reason,
  ) async {
    try {
      final booking = await getBookingById(bookingId);
      if (booking == null) {
        throw Exception('Booking not found');
      }

      await _firestore.runTransaction((transaction) async {
        transaction.update(
          _firestore.collection(_collectionName).doc(bookingId),
          {
            'status': 'rejected',
            'rejectionReason': reason,
          },
        );

        // Restore slot: decrement booked by 1 (1-to-1) and set back to available
        transaction.update(
          _firestore.collection('slots').doc(booking.slotId),
          {
            'status': 'available',
            'bookingId': null,
            'booked': FieldValue.increment(-1), // ✅ fixed: was missing before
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
        'status': 'pending_approval',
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