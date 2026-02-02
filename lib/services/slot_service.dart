import 'package:cloud_firestore/cloud_firestore.dart';
import '../home/models/slot_model.dart';

class SlotService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collectionName = 'slots';

  /// Get all slots for a specific date
  Future<List<Slot>> getSlotsByDate(DateTime date) async {
    try {
      // Normalize date to start of day
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('date', isLessThan: Timestamp.fromDate(endOfDay))
          .orderBy('date')
          .orderBy('startTime')
          .get();

      return querySnapshot.docs
          .map((doc) => Slot.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch slots for date $date: $e');
    }
  }

  /// Get all slots in a date range
  Future<List<Slot>> getSlotsByDateRange(DateTime startDate, DateTime endDate) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .orderBy('date')
          .orderBy('startTime')
          .get();

      return querySnapshot.docs
          .map((doc) => Slot.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch slots for date range: $e');
    }
  }

  /// Get available slots for a date (booked < capacity and status = "available")
  Future<List<Slot>> getAvailableSlotsByDate(DateTime date) async {
    try {
      final allSlots = await getSlotsByDate(date);
      return allSlots.where((slot) => slot.isAvailable).toList();
    } catch (e) {
      throw Exception('Failed to fetch available slots: $e');
    }
  }

  /// Get a specific slot by ID
  Future<Slot?> getSlotById(String slotId) async {
    try {
      final doc = await _firestore
          .collection(_collectionName)
          .doc(slotId)
          .get();

      if (!doc.exists) return null;
      return Slot.fromFirestore(doc);
    } catch (e) {
      throw Exception('Failed to fetch slot $slotId: $e');
    }
  }

  /// Create a new slot (Admin only)
  Future<String> createSlot(Slot slot) async {
    try {
      final docRef = await _firestore
          .collection(_collectionName)
          .add(slot.toJson());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create slot: $e');
    }
  }

  /// Update slot (e.g., increment booked count atomically)
  Future<void> updateSlot(String slotId, Map<String, dynamic> updates) async {
    try {
      await _firestore
          .collection(_collectionName)
          .doc(slotId)
          .update({
        ...updates,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update slot $slotId: $e');
    }
  }

  /// Increment booked count (used when booking is approved)
  Future<void> incrementBookedCount(String slotId, int count) async {
    try {
      await _firestore
          .collection(_collectionName)
          .doc(slotId)
          .update({
        'booked': FieldValue.increment(count),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to increment booked count for slot $slotId: $e');
    }
  }

  /// Check availability and book atomically (prevents overbooking)
  /// Returns true if booking was successful, false if slot is full
  Future<bool> checkAndBookSlot(String slotId, int participants) async {
    try {
      final result = await _firestore.runTransaction((transaction) async {
        final slotDoc = await transaction.get(
          _firestore.collection(_collectionName).doc(slotId),
        );

        if (!slotDoc.exists) {
          throw Exception('Slot does not exist');
        }

        final slot = Slot.fromFirestore(slotDoc);

        // Check if slot has enough capacity
        if (slot.booked + participants > slot.capacity) {
          return false; // Not enough capacity
        }

        // Update the slot
        transaction.update(
          _firestore.collection(_collectionName).doc(slotId),
          {
            'booked': slot.booked + participants,
            'updatedAt': FieldValue.serverTimestamp(),
          },
        );

        return true; // Booking successful
      });

      return result;
    } catch (e) {
      throw Exception('Failed to check and book slot: $e');
    }
  }

  /// Delete a slot (Admin only)
  Future<void> deleteSlot(String slotId) async {
    try {
      await _firestore
          .collection(_collectionName)
          .doc(slotId)
          .delete();
    } catch (e) {
      throw Exception('Failed to delete slot $slotId: $e');
    }
  }

  /// Auto-generate slots for a date using a template
  /// templateSlots: List of maps with 'startTime', 'endTime', 'capacity'
  Future<void> generateSlotsForDate(DateTime date, List<Map<String, dynamic>> templateSlots) async {
    try {
      final batch = _firestore.batch();
      for (final template in templateSlots) {
        final slotData = {
          'date': Timestamp.fromDate(date),
          'startTime': template['startTime'],
          'endTime': template['endTime'],
          'booked': 0,
          'status': 'available',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        };

        final docRef = _firestore.collection(_collectionName).doc();
        batch.set(docRef, slotData);
      }

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to generate slots for date $date: $e');
    }
  }

  /// Delete all slots for a specific date (Admin only)
  Future<void> deleteAllSlotsForDate(DateTime date) async {
    try {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('date', isLessThan: Timestamp.fromDate(endOfDay))
          .get();

      final batch = _firestore.batch();
      for (final doc in querySnapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } catch (e) {
      throw Exception('Failed to delete slots for date $date: $e');
    }
  }
}
