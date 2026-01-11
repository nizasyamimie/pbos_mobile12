import 'package:cloud_firestore/cloud_firestore.dart';
import '../home/models/booking_model.dart';

class BookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collectionName = 'bookings';

  /// Create a new booking
  /// Returns booking ID if successful
  Future<String> createBooking({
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

      final docRef = await _firestore
          .collection(_collectionName)
          .add(booking.toJson());

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create booking: $e');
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
      await _firestore
          .collection(_collectionName)
          .doc(bookingId)
          .update({
        'status': 'approved',
        'approvedAt': FieldValue.serverTimestamp(),
        'approvedBy': adminUid,
        'barcodeUrl': barcodeUrl,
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
      await _firestore
          .collection(_collectionName)
          .doc(bookingId)
          .update({
        'status': 'rejected',
        'rejectionReason': reason,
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
