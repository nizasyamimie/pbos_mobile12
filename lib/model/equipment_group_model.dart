import 'package:cloud_firestore/cloud_firestore.dart';

class EquipmentGroupModel {
  final String id;
  final String groupName;
  final List<String> equipmentIds;
  final Timestamp createdAt;

  EquipmentGroupModel({
    required this.id,
    required this.groupName,
    required this.equipmentIds,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'groupName': groupName,
      'equipmentIds': equipmentIds,
      'createdAt': createdAt,
    };
  }

  factory EquipmentGroupModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};

    return EquipmentGroupModel(
      id: doc.id,
      groupName: data['groupName'] ?? '',
      equipmentIds: List<String>.from(data['equipmentIds'] ?? []),
      createdAt: data['createdAt'] as Timestamp? ?? Timestamp.now(),
    );
  }
}
