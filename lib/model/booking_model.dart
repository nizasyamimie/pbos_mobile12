import 'package:cloud_firestore/cloud_firestore.dart';

class Booking {
  final String id;
  final String slotId;           // Reference to Slot document
  final String userId;           // Reference to User (Firebase Auth uid)
  final String name;             // Customer name
  final String email;            // Customer email
  final String phone;            // Customer phone
  final int participants;        // Number of participants
  final String? paymentProofUrl; // URL to payment proof image in Storage
  final String status;           // "pending_payment", "pending_approval", "approved", "rejected"
  final Timestamp createdAt;
  final Timestamp? approvedAt;
  final String? approvedBy;      // Admin uid who approved
  final String? barcodeUrl;      // URL to generated barcode
  final String? rejectionReason; // If rejected, reason for rejection

  Booking({
    required this.id,
    required this.slotId,
    required this.userId,
    required this.name,
    required this.email,
    required this.phone,
    required this.participants,
    this.paymentProofUrl,
    required this.status,
    required this.createdAt,
    this.approvedAt,
    this.approvedBy,
    this.barcodeUrl,
    this.rejectionReason,
  });

  // Check if booking is approved
  bool get isApproved => status == "approved";

  // Check if booking is pending approval
  bool get isPendingApproval => status == "pending_approval";

  // Check if booking is rejected
  bool get isRejected => status == "rejected";

  // Convert to JSON for Firestore
  Map<String, dynamic> toJson() {
    return {
      'bookingId': id,
      'slotId': slotId,
      'userId': userId,
      'name': name,
      'email': email,
      'phone': phone,
      'participants': participants,
      'paymentProofUrl': paymentProofUrl,
      'status': status,
      'createdAt': createdAt,
      'approvedAt': approvedAt,
      'approvedBy': approvedBy,
      'barcodeUrl': barcodeUrl,
      'rejectionReason': rejectionReason,
    };
  }

  // Create from Firestore document
  factory Booking.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    return Booking(
      id: doc.id,
      slotId: data['slotId'] ?? '',
      userId: data['userId'] ?? '',
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      participants: (data['participants'] as int?) ?? 0,
      paymentProofUrl: data['paymentProofUrl'] as String?,
      status: data['status'] ?? 'pending_payment',
      createdAt: data['createdAt'] as Timestamp? ?? Timestamp.now(),
      approvedAt: data['approvedAt'] as Timestamp?,
      approvedBy: data['approvedBy'] as String?,
      barcodeUrl: data['barcodeUrl'] as String?,
      rejectionReason: data['rejectionReason'] as String?,
    );
  }

  // Copy with
  Booking copyWith({
    String? id,
    String? slotId,
    String? userId,
    String? name,
    String? email,
    String? phone,
    int? participants,
    String? paymentProofUrl,
    String? status,
    Timestamp? createdAt,
    Timestamp? approvedAt,
    String? approvedBy,
    String? barcodeUrl,
    String? rejectionReason,
  }) {
    return Booking(
      id: id ?? this.id,
      slotId: slotId ?? this.slotId,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      participants: participants ?? this.participants,
      paymentProofUrl: paymentProofUrl ?? this.paymentProofUrl,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      approvedAt: approvedAt ?? this.approvedAt,
      approvedBy: approvedBy ?? this.approvedBy,
      barcodeUrl: barcodeUrl ?? this.barcodeUrl,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
  }

  @override
  String toString() => 'Booking(id: $id, slotId: $slotId, name: $name, participants: $participants, status: $status)';
}
