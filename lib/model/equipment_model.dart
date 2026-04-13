import 'package:cloud_firestore/cloud_firestore.dart';

class EquipmentModel {
  final String id;
  final String name;
  final String type;
  final String status;
  final String? serialNumber;
  final DateTime? lastMaintenanceDate;
  final Timestamp createdAt;
  final Timestamp? updatedAt;

  EquipmentModel({
    required this.id,
    required this.name,
    required this.type,
    required this.status,
    this.serialNumber,
    this.lastMaintenanceDate,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'type': type,
      'status': status,
      'serialNumber': serialNumber,
      'lastMaintenanceDate': lastMaintenanceDate != null
          ? Timestamp.fromDate(lastMaintenanceDate!)
          : null,
      'createdAt': createdAt,
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
    };
  }

  factory EquipmentModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    final lastMaintenanceTimestamp = data['lastMaintenanceDate'] as Timestamp?;

    return EquipmentModel(
      id: doc.id,
      name: data['name'] ?? '',
      type: data['type'] ?? '',
      status: data['status'] ?? 'available',
      serialNumber: data['serialNumber'] as String?,
      lastMaintenanceDate: lastMaintenanceTimestamp?.toDate(),
      createdAt: data['createdAt'] as Timestamp? ?? Timestamp.now(),
      updatedAt: data['updatedAt'] as Timestamp?,
    );
  }

  EquipmentModel copyWith({
    String? id,
    String? name,
    String? type,
    String? status,
    String? serialNumber,
    DateTime? lastMaintenanceDate,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return EquipmentModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      status: status ?? this.status,
      serialNumber: serialNumber ?? this.serialNumber,
      lastMaintenanceDate: lastMaintenanceDate ?? this.lastMaintenanceDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
