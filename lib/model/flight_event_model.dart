import 'package:cloud_firestore/cloud_firestore.dart';

enum FlightStatus {
  pending,
  weatherCheck,
  weatherUnsafe,
  readyForAssignment,
  reschedulePendingCustomer,
  approved,
  rescheduled,
  cancelled,
  completed,
}

enum SafetyStatus {
  safe,
  notSafe,
}

class FlightEventModel {
  final String id;
  final String slotId;
  final String bookingId;
  final DateTime scheduledDate;
  final String timeRange;
  final List<String> customerIds; // List of customer UIDs
  final String? assignedPilotId; // Pilot UID
  final List<String> assignedEquipmentIds;
  final SafetyStatus? safetyStatus;
  final Map<String, bool>? safetyChecks; // weather, equipment, pilot availability
  final FlightStatus status;
  final String? rescheduleReason;
  final String? cancelReason;
  final String? notes;
  final Timestamp createdAt;
  final Timestamp? updatedAt;
  final String? finalizedBy; // Admin UID who finalized

  FlightEventModel({
    required this.id,
    required this.slotId,
    required this.bookingId,
    required this.scheduledDate,
    required this.timeRange,
    required this.customerIds,
    this.assignedPilotId,
    this.assignedEquipmentIds = const [],
    this.safetyStatus,
    this.safetyChecks,
    this.status = FlightStatus.pending,
    this.rescheduleReason,
    this.cancelReason,
    this.notes,
    required this.createdAt,
    this.updatedAt,
    this.finalizedBy,
  });

  bool get isApproved => status == FlightStatus.approved;
  bool get isSafe => safetyStatus == SafetyStatus.safe;
  bool get hasPilot => assignedPilotId != null && assignedPilotId!.isNotEmpty;
  bool get hasEquipment => assignedEquipmentIds.isNotEmpty;

  Map<String, dynamic> toJson() {
    return {
      'slotId': slotId,
      'bookingId': bookingId,
      'scheduledDate': Timestamp.fromDate(scheduledDate),
      'timeRange': timeRange,
      'customerIds': customerIds,
      'assignedPilotId': assignedPilotId,
      'assignedEquipmentIds': assignedEquipmentIds,
      'safetyStatus': safetyStatus?.name,
      'safetyChecks': safetyChecks,
      'status': status.name,
      'rescheduleReason': rescheduleReason,
      'cancelReason': cancelReason,
      'notes': notes,
      'createdAt': createdAt,
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
      'finalizedBy': finalizedBy,
    };
  }

  factory FlightEventModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    
    FlightStatus status = FlightStatus.pending;
    if (data['status'] != null) {
      status = FlightStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => FlightStatus.pending,
      );
    }

    SafetyStatus? safetyStatus;
    if (data['safetyStatus'] != null) {
      safetyStatus = SafetyStatus.values.firstWhere(
        (e) => e.name == data['safetyStatus'],
        orElse: () => SafetyStatus.notSafe,
      );
    }

    final timestamp = data['scheduledDate'] as Timestamp?;
    final scheduledDate = timestamp?.toDate() ?? DateTime.now();

    return FlightEventModel(
      id: doc.id,
      slotId: data['slotId'] ?? '',
      bookingId: data['bookingId'] ?? '',
      scheduledDate: scheduledDate,
      timeRange: data['timeRange'] ?? '',
      customerIds: List<String>.from(data['customerIds'] ?? []),
      assignedPilotId: data['assignedPilotId'] as String?,
      assignedEquipmentIds: List<String>.from(data['assignedEquipmentIds'] ?? []),
      safetyStatus: safetyStatus,
      safetyChecks: data['safetyChecks'] != null
          ? Map<String, bool>.from(data['safetyChecks'])
          : null,
      status: status,
      rescheduleReason: data['rescheduleReason'] as String?,
      cancelReason: data['cancelReason'] as String?,
      notes: data['notes'] as String?,
      createdAt: data['createdAt'] as Timestamp? ?? Timestamp.now(),
      updatedAt: data['updatedAt'] as Timestamp?,
      finalizedBy: data['finalizedBy'] as String?,
    );
  }

  FlightEventModel copyWith({
    String? id,
    String? slotId,
    String? bookingId,
    DateTime? scheduledDate,
    String? timeRange,
    List<String>? customerIds,
    String? assignedPilotId,
    List<String>? assignedEquipmentIds,
    SafetyStatus? safetyStatus,
    Map<String, bool>? safetyChecks,
    FlightStatus? status,
    String? rescheduleReason,
    String? cancelReason,
    String? notes,
    Timestamp? createdAt,
    Timestamp? updatedAt,
    String? finalizedBy,
  }) {
    return FlightEventModel(
      id: id ?? this.id,
      slotId: slotId ?? this.slotId,
      bookingId: bookingId ?? this.bookingId,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      timeRange: timeRange ?? this.timeRange,
      customerIds: customerIds ?? this.customerIds,
      assignedPilotId: assignedPilotId ?? this.assignedPilotId,
      assignedEquipmentIds: assignedEquipmentIds ?? this.assignedEquipmentIds,
      safetyStatus: safetyStatus ?? this.safetyStatus,
      safetyChecks: safetyChecks ?? this.safetyChecks,
      status: status ?? this.status,
      rescheduleReason: rescheduleReason ?? this.rescheduleReason,
      cancelReason: cancelReason ?? this.cancelReason,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      finalizedBy: finalizedBy ?? this.finalizedBy,
    );
  }
}