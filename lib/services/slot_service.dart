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
            'booked': slot.booked + participants,
            'status': 'unavailable',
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


  /// Auto-generate slots for a month using a template
  /// templateSlots: List of maps with 'startTime', 'endTime', 'capacity'
  Future<void> generateSlotsForMonth(int year, int month, List<Map<String, dynamic>> templateSlots) async {
    try {
      print('Starting slot generation for month: $month/$year with ${templateSlots.length} templates per day');
      final startDate = DateTime(year, month, 1);
      final endDate = DateTime(year, month + 1, 1).subtract(const Duration(days: 1));
      final batch = _firestore.batch();
      int batchCount = 0;
      const int maxBatchSize = 400;

      for (DateTime date = startDate; date.isBefore(endDate) || date.isAtSameMomentAs(endDate); date = date.add(const Duration(days: 1))) {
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
          batchCount++;

          // Commit batch if it reaches the limit
          if (batchCount >= maxBatchSize) {
            print('Committing batch of $batchCount slots');
            await batch.commit();
            batchCount = 0;
          }
        }
      }

      // Commit remaining operations
      if (batchCount > 0) {
        print('Committing final batch of $batchCount slots');
        await batch.commit();
      }

      final daysInMonth = endDate.day;
      print('Successfully generated ${daysInMonth * templateSlots.length} slots for ${DateTime(year, month).toString().split(' ')[0].substring(0, 7)}');
    } catch (e) {
      print('Error generating slots for month $month/$year: $e');
      throw Exception('Failed to generate slots for month $month/$year: $e');
    }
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

  /// Maintain future slots using rolling window strategy
  /// Ensures 90-180 days of slots are always available
  /// templateSlots: List of maps with 'startTime', 'endTime'
  Future<void> maintainFutureSlots(List<Map<String, dynamic>> templateSlots) async {
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day); // Start of today

      // Define the rolling window: 90-180 days ahead
      const minDaysAhead = 90;
      const maxDaysAhead = 180;

      final minDate = today.add(const Duration(days: minDaysAhead));
      final maxDate = today.add(const Duration(days: maxDaysAhead));

      print('Checking slot availability from ${minDate.toString().split(' ')[0]} to ${maxDate.toString().split(' ')[0]}');

      // Get latest slot date
      final latestSlotDate = await getLatestSlotDate();
      print('Latest slot date in database: ${latestSlotDate?.toString().split(' ')[0] ?? 'None'}');

      // Determine generation start date
      DateTime generationStartDate;
      if (latestSlotDate == null) {
        // No slots exist, start from today
        generationStartDate = today;
        print('No existing slots found, starting generation from today');
      } else if (latestSlotDate.isBefore(minDate)) {
        // Latest slot is before minimum window, start from day after latest
        generationStartDate = latestSlotDate.add(const Duration(days: 1));
        print('Latest slot is before minimum window, starting from ${generationStartDate.toString().split(' ')[0]}');
      } else {
        // Check if we have enough slots in the window
        final slotsInWindow = await countFutureSlots(minDate, maxDate);
        final expectedSlotsInWindow = (maxDate.difference(minDate).inDays + 1) * templateSlots.length;

        print('Found $slotsInWindow slots in window, expected $expectedSlotsInWindow');

        if (slotsInWindow >= expectedSlotsInWindow * 0.8) { // 80% coverage is sufficient
          print('Sufficient slots available, no generation needed');
          return;
        }

        // Need more slots, start from day after latest
        generationStartDate = latestSlotDate.add(const Duration(days: 1));
        print('Insufficient slots, starting generation from ${generationStartDate.toString().split(' ')[0]}');
      }

      // Generate slots up to maxDate
      final generationEndDate = maxDate;
      final daysToGenerate = generationEndDate.difference(generationStartDate).inDays + 1;

      if (daysToGenerate <= 0) {
        print('No days need generation');
        return;
      }

      print('Generating slots for $daysToGenerate days (${daysToGenerate * templateSlots.length} total slots)');

      // Generate in batches to avoid Firestore limits
      const int maxBatchSize = 400;
      var batch = _firestore.batch();
      int batchCount = 0;
      int totalGenerated = 0;

      for (DateTime date = generationStartDate;
           date.isBefore(generationEndDate) || date.isAtSameMomentAs(generationEndDate);
           date = date.add(const Duration(days: 1))) {

        // Skip if slots already exist for this date (duplicate prevention)
        final existingSlots = await getSlotsByDate(date);
        if (existingSlots.isNotEmpty) {
          print('Slots already exist for ${date.toString().split(' ')[0]}, skipping');
          continue;
        }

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
          batchCount++;
          totalGenerated++;

          // Commit batch if it reaches the limit
          if (batchCount >= maxBatchSize) {
            print('Committing batch of $batchCount slots');
            await batch.commit();
            batch = _firestore.batch(); // Create new batch
            batchCount = 0;
          }
        }
      }

      // Commit remaining operations
      if (batchCount > 0) {
        print('Committing final batch of $batchCount slots');
        await batch.commit();
      }

      print('Successfully maintained future slots: generated $totalGenerated new slots');

    } catch (e) {
      print('Error maintaining future slots: $e');
      throw Exception('Failed to maintain future slots: $e');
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
