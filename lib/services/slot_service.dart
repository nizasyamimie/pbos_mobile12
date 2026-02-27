import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/slot_model.dart';

class SlotService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collectionName = 'slots';

  /// Get all slots for a specific date
  Future<List<Slot>> getSlotsByDate(DateTime date) async {
    try {
      // Normalize date to start of day
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      print('[SlotService] Query range: $startOfDay to $endOfDay');

      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('date', isLessThan: Timestamp.fromDate(endOfDay))
          .orderBy('date')
          .get();

      print('[SlotService] Query returned ${querySnapshot.docs.length} documents');

      final slots = querySnapshot.docs
          .map((doc) {
            print('[SlotService] Doc: ${doc.id}, data: ${doc.data()}');
            return Slot.fromFirestore(doc);
          })
          .toList();

      // Sort client-side by startTime (HH:mm) to avoid requiring a composite index
      slots.sort((a, b) {
        final aParts = a.startTime.split(":").map(int.parse).toList();
        final bParts = b.startTime.split(":").map(int.parse).toList();
        final aMinutes = aParts[0] * 60 + aParts[1];
        final bMinutes = bParts[0] * 60 + bParts[1];
        return aMinutes.compareTo(bMinutes);
      });

      print('[SlotService] Returning ${slots.length} sorted slots');
      return slots;
    } catch (e) {
      print('[SlotService] ERROR in getSlotsByDate: $e');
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
          .get();

      final slots = querySnapshot.docs
          .map((doc) => Slot.fromFirestore(doc))
          .toList();

      slots.sort((a, b) {
        final aParts = a.startTime.split(":").map(int.parse).toList();
        final bParts = b.startTime.split(":").map(int.parse).toList();
        final aMinutes = aParts[0] * 60 + aParts[1];
        final bMinutes = bParts[0] * 60 + bParts[1];
        return aMinutes.compareTo(bMinutes);
      });

      return slots;
    } catch (e) {
      throw Exception('Failed to fetch slots for date range: $e');
    }
  }

  /// Get all slots regardless of date
  Future<List<Slot>> getAllSlots() async {
    try {
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .orderBy('date')
          .get();

      final slots = querySnapshot.docs
          .map((doc) => Slot.fromFirestore(doc))
          .toList();

      slots.sort((a, b) {
        final aParts = a.startTime.split(":").map(int.parse).toList();
        final bParts = b.startTime.split(":").map(int.parse).toList();
        final aMinutes = aParts[0] * 60 + aParts[1];
        final bMinutes = bParts[0] * 60 + bParts[1];
        return aMinutes.compareTo(bMinutes);
      });

      return slots;
    } catch (e) {
      throw Exception('Failed to fetch all slots: $e');
    }
  }

  /// Get available slots for a date (booked < capacity and status = "available")
  Future<List<Slot>> getAvailableSlotsByDate(DateTime date) async {
    try {
      print('[SlotService] Fetching available slots for date: $date');
      final allSlots = await getSlotsByDate(date);
      print('[SlotService] Total slots fetched: ${allSlots.length}');
      for (var slot in allSlots) {
        print('[SlotService] Slot found: ${slot.id} - status:${slot.status}, isAvailable:${slot.isAvailable}');
      }
      final availableSlots = allSlots.where((slot) => slot.isAvailable).toList();
      print('[SlotService] Available slots (status=available): ${availableSlots.length}');
      return availableSlots;
    } catch (e) {
      print('[SlotService] Error fetching available slots: $e');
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

        // Check status
        if (slot.status != "available") { 
          return false; // Slot not available 
        }

        // Update the slot
        transaction.update(
          _firestore.collection(_collectionName).doc(slotId),
          {
            'status': 'pending',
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
  Future<void> generateSlotsForDate(
  DateTime selectedDate,
  List<Map<String, dynamic>> template,
) async {
  final batch = FirebaseFirestore.instance.batch();

  for (var slot in template) {

    final startParts = slot['startTime'].split(':');
    final endParts = slot['endTime'].split(':');

    final startHour = int.parse(startParts[0]);
    final startMinute = int.parse(startParts[1]);

    final endHour = int.parse(endParts[0]);
    final endMinute = int.parse(endParts[1]);

    final slotStartDateTime = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      startHour,
      startMinute,
      0,
      0,
    );

    final docRef = FirebaseFirestore.instance.collection('slots').doc();

    batch.set(docRef, {
      'date': Timestamp.fromDate(slotStartDateTime),
      'startTime': slot['startTime'],
      'endTime': slot['endTime'],
      'booked': 0,
      'status': 'available',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  await batch.commit();
}

  /// Get the latest slot date in Firestore
  /// Returns null if no slots exist
  Future<DateTime?> getLatestSlotDate() async {
    try {
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .orderBy('date', descending: true)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return null;
      }

      final data = querySnapshot.docs.first.data();
      final timestamp = data['date'] as Timestamp?;
      return timestamp?.toDate();
    } catch (e) {
      print('Error getting latest slot date: $e');
      throw Exception('Failed to get latest slot date: $e');
    }
  }

  /// Count future slots within a date range
  Future<int> countFutureSlots(DateTime startDate, DateTime endDate) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .get();

      return querySnapshot.docs.length;
    } catch (e) {
      print('Error counting future slots: $e');
      throw Exception('Failed to count future slots: $e');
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

  /// Update slot status
  Future<void> updateSlotStatus(String slotId, String status) async {
    try {
      await _firestore
          .collection(_collectionName)
          .doc(slotId)
          .update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update slot status for $slotId: $e');
    }
  }
}
