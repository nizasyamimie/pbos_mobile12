import 'package:cloud_firestore/cloud_firestore.dart';

class EquipmentModel {
  final String id;
  final String name;
  final String type; // e.g., "Paraglider", "Harness", "Helmet"
  final String? description;
  final String? serialNumber;
  final String barcode; // Unique barcode
  final bool isActive;
  final Timestamp? purchaseDate;
  final Timestamp? retiredAt;
  final Timestamp createdAt;
  final Timestamp? updatedAt;

  EquipmentModel({
    required this.id,
    required this.name,
    required this.type,
    this.description,
    this.serialNumber,
    required this.barcode,
    this.isActive = true,
    this.purchaseDate,
    this.retiredAt,
    required this.createdAt,
    this.updatedAt,
  });

  bool get isRetired => retiredAt != null;

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'type': type,
      'description': description,
      'serialNumber': serialNumber,
      'barcode': barcode,
      'isActive': isActive,
      'purchaseDate': purchaseDate,
      'retiredAt': retiredAt,
      'createdAt': createdAt,
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
    };
  }

  factory EquipmentModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    return EquipmentModel(
      id: doc.id,
      name: data['name'] ?? '',
      type: data['type'] ?? '',
      description: data['description'] as String?,
      serialNumber: data['serialNumber'] as String?,
      barcode: data['barcode'] ?? '',
      isActive: data['isActive'] ?? true,
      purchaseDate: data['purchaseDate'] as Timestamp?,
      retiredAt: data['retiredAt'] as Timestamp?,
      createdAt: data['createdAt'] as Timestamp? ?? Timestamp.now(),
      updatedAt: data['updatedAt'] as Timestamp?,
    );
  }

  EquipmentModel copyWith({
    String? id,
    String? name,
    String? type,
    String? description,
    String? serialNumber,
    String? barcode,
    bool? isActive,
    Timestamp? purchaseDate,
    Timestamp? retiredAt,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return EquipmentModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      description: description ?? this.description,
      serialNumber: serialNumber ?? this.serialNumber,
      barcode: barcode ?? this.barcode,
      isActive: isActive ?? this.isActive,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      retiredAt: retiredAt ?? this.retiredAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
