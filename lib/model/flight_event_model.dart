import 'package:cloud_firestore/cloud_firestore.dart';

enum FlightStatus {
  pending,
  weatherCheck,
  weatherUnsafe,
  readyForAssignment,
  readyForFlight, // ← pilot + equipment assigned, awaiting admin confirmation
  reschedulePendingCustomer,
  rescheduleRejected,
  approved,
  rescheduled,
  cancelled,
  waitingEquipmentCheck,
  completed,
}

enum SafetyStatus { safe, notSafe }

class FlightEventModel {
  final String id;
  final String slotId;
  final String bookingId;
  final DateTime scheduledDate;
  final String timeRange;
  final List<String> customerIds;
  final String? assignedPilotId;
  final List<String> assignedEquipmentIds;
  final SafetyStatus? safetyStatus;
  final Map<String, bool>? safetyChecks;
  final FlightStatus status;
  final FlightStatus? previousStatus;
  final String? rescheduleReason;

  /// The original date BEFORE the admin rescheduled.
  /// Stored by the service when admin calls markReschedulePendingCustomer().
  /// Used so the customer can compare old vs new date on the reschedule card.
  final DateTime? originalDate;

  final String? cancelReason;
  final String? notes;
  final String? currentRescheduleActionId;
  final String? currentCancelActionId;
  final String? cancellationStatus;
  final double? refundApprovedAmount;
  final String? refundStatus;
  final Timestamp? refundProcessedAt;
  final Timestamp createdAt;
  final Timestamp? updatedAt;
  final Timestamp? customerRespondedAt;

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
    this.previousStatus,
    this.rescheduleReason,
    this.originalDate,
    this.cancelReason,
    this.notes,
    this.currentRescheduleActionId,
    this.currentCancelActionId,
    this.cancellationStatus,
    this.refundApprovedAmount,
    this.refundStatus,
    this.refundProcessedAt,
    required this.createdAt,
    this.updatedAt,
    this.customerRespondedAt,
  });

  // ── Convenience getters ──────────────────────
  bool get isApproved => status == FlightStatus.approved;
  bool get isReadyForFlight => status == FlightStatus.readyForFlight;
  bool get isSafe => safetyStatus == SafetyStatus.safe;
  bool get hasPilot => assignedPilotId != null && assignedPilotId!.isNotEmpty;
  bool get hasEquipment => assignedEquipmentIds.isNotEmpty;
  bool get isPendingCustomerResponse =>
      status == FlightStatus.reschedulePendingCustomer;

  // ── Serialisation ────────────────────────────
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
      'previousStatus': previousStatus?.name,
      'rescheduleReason': rescheduleReason,
      'originalDate': originalDate != null
          ? Timestamp.fromDate(originalDate!)
          : null,
      'cancelReason': cancelReason,
      'notes': notes,
      'currentRescheduleActionId': currentRescheduleActionId,
      'currentCancelActionId': currentCancelActionId,
      'cancellationStatus': cancellationStatus,
      'refundApprovedAmount': refundApprovedAmount,
      'refundStatus': refundStatus,
      'refundProcessedAt': refundProcessedAt,
      'createdAt': createdAt,
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
      'customerRespondedAt': customerRespondedAt,
    };
  }

  factory FlightEventModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};

    // ── status ───────────────────────────────────
    FlightStatus status = FlightStatus.pending;
    if (data['status'] != null) {
      status = FlightStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => FlightStatus.pending,
      );
    }

    FlightStatus? previousStatus;
    if (data['previousStatus'] != null) {
      previousStatus = FlightStatus.values.firstWhere(
        (e) => e.name == data['previousStatus'],
        orElse: () => FlightStatus.readyForFlight,
      );
    }

    // ── safetyStatus ─────────────────────────────
    SafetyStatus? safetyStatus;
    if (data['safetyStatus'] != null) {
      safetyStatus = SafetyStatus.values.firstWhere(
        (e) => e.name == data['safetyStatus'],
        orElse: () => SafetyStatus.notSafe,
      );
    }

    // ── dates ────────────────────────────────────
    final scheduledDate =
        (data['scheduledDate'] as Timestamp?)?.toDate() ?? DateTime.now();

    final originalDate = (data['originalDate'] as Timestamp?)?.toDate();

    return FlightEventModel(
      id: doc.id,
      slotId: data['slotId'] ?? '',
      bookingId: data['bookingId'] ?? '',
      scheduledDate: scheduledDate,
      timeRange: data['timeRange'] ?? '',
      customerIds: List<String>.from(data['customerIds'] ?? []),
      assignedPilotId: data['assignedPilotId'] as String?,
      assignedEquipmentIds: List<String>.from(
        data['assignedEquipmentIds'] ?? [],
      ),
      safetyStatus: safetyStatus,
      safetyChecks: data['safetyChecks'] != null
          ? Map<String, bool>.from(data['safetyChecks'])
          : null,
      status: status,
      previousStatus: previousStatus,
      rescheduleReason: data['rescheduleReason'] as String?,
      originalDate: originalDate,
      cancelReason: data['cancelReason'] as String?,
      notes: data['notes'] as String?,
      currentRescheduleActionId: data['currentRescheduleActionId'] as String?,
      currentCancelActionId: data['currentCancelActionId'] as String?,
      cancellationStatus: data['cancellationStatus'] as String?,
      refundApprovedAmount: (data['refundApprovedAmount'] as num?)?.toDouble(),
      refundStatus: data['refundStatus'] as String?,
      refundProcessedAt: data['refundProcessedAt'] as Timestamp?,
      createdAt: data['createdAt'] as Timestamp? ?? Timestamp.now(),
      updatedAt: data['updatedAt'] as Timestamp?,
      customerRespondedAt: data['customerRespondedAt'] as Timestamp?,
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
    FlightStatus? previousStatus,
    String? rescheduleReason,
    DateTime? originalDate,
    String? cancelReason,
    String? notes,
    String? currentRescheduleActionId,
    String? currentCancelActionId,
    String? cancellationStatus,
    double? refundApprovedAmount,
    String? refundStatus,
    Timestamp? refundProcessedAt,
    Timestamp? createdAt,
    Timestamp? updatedAt,
    Timestamp? customerRespondedAt,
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
      previousStatus: previousStatus ?? this.previousStatus,
      rescheduleReason: rescheduleReason ?? this.rescheduleReason,
      originalDate: originalDate ?? this.originalDate,
      cancelReason: cancelReason ?? this.cancelReason,
      notes: notes ?? this.notes,
      currentRescheduleActionId:
          currentRescheduleActionId ?? this.currentRescheduleActionId,
      currentCancelActionId:
          currentCancelActionId ?? this.currentCancelActionId,
      cancellationStatus: cancellationStatus ?? this.cancellationStatus,
      refundApprovedAmount: refundApprovedAmount ?? this.refundApprovedAmount,
      refundStatus: refundStatus ?? this.refundStatus,
      refundProcessedAt: refundProcessedAt ?? this.refundProcessedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      customerRespondedAt: customerRespondedAt ?? this.customerRespondedAt,
    );
  }
}
