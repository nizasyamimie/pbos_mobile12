import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/equipment_group_model.dart';

class EquipmentGroupService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<EquipmentGroupModel>> getAllGroups() {
    return _firestore
        .collection('equipment_groups')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => EquipmentGroupModel.fromFirestore(doc))
            .toList());
  }

  Future<void> createGroup({
    required String groupName,
    required List<String> equipmentIds,
  }) async {
    await _firestore.collection('equipment_groups').add({
      'groupName': groupName,
      'equipmentIds': equipmentIds,
      'createdAt': Timestamp.now(),
    });
  }

  Future<void> updateGroup({
    required String groupId,
    required String groupName,
    required List<String> equipmentIds,
  }) async {
    await _firestore.collection('equipment_groups').doc(groupId).update({
      'groupName': groupName,
      'equipmentIds': equipmentIds,
    });
  }

  Future<void> deleteGroup(String groupId) async {
    await _firestore.collection('equipment_groups').doc(groupId).delete();
  }
}
