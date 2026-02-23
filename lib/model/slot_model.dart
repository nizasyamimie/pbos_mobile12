import 'package:cloud_firestore/cloud_firestore.dart';

class Slot {
  final String id;
  final DateTime date;          // Date of the slot
  final String startTime;       // HH:mm format (e.g., "09:00")
  final String endTime;         // HH:mm format (e.g., "10:00")
  final int booked;             // Current number of bookings
  final String status;          // "available", "pending", "full", "unavailable"
  final String? bookingId;      // Reference to Booking document (for reverse lookup)
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  Slot({
    required this.id,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.booked,
    required this.status,
    this.bookingId,
    this.createdAt,
    this.updatedAt,
  });

  // Check if slot is available
  bool get isAvailable => status == "available";

  // Check if slot is pending booking
  bool get isPending => status == "pending";

  // Check if slot is confirmed (booking approved)
  bool get isConfirmed => status == "confirmed";

  // Convert to JSON for Firestore
  Map<String, dynamic> toJson() {
    return {
      'date': Timestamp.fromDate(date),
      'startTime': startTime,
      'endTime': endTime,
      'booked': booked,
      'status': status,
      'bookingId': bookingId,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
    };
  }

  // Create from Firestore document
  factory Slot.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final timestamp = data['date'] as Timestamp?;
    final date = timestamp != null ? timestamp.toDate() : DateTime.now();

    return Slot(
      id: doc.id,
      date: date,
      startTime: data['startTime'] ?? '',
      endTime: data['endTime'] ?? '',
      booked: (data['booked'] as int?) ?? 0,
      status: data['status'] ?? 'available',
      bookingId: data['bookingId'] as String?,
      createdAt: data['createdAt'] as Timestamp?,
      updatedAt: data['updatedAt'] as Timestamp?,
    );
  }

  // Copy with
  Slot copyWith({
    String? id,
    DateTime? date,
    String? startTime,
    String? endTime,
    int? capacity,
    int? booked,
    String? status,
    String? bookingId,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return Slot(
      id: id ?? this.id,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      booked: booked ?? this.booked,
      status: status ?? this.status,
      bookingId: bookingId ?? this.bookingId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() => 'Slot(id: $id, date: $date, time: $startTime-$endTime, booked: $booked, status: $status)';
}
