import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/equipment_model.dart';

class EquipmentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<EquipmentModel>> getAllEquipment() {
    return _firestore
        .collection('equipment')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => EquipmentModel.fromFirestore(doc))
            .toList());
  }

  Future<EquipmentModel?> getEquipmentById(String equipmentId) async {
    final doc = await _firestore.collection('equipment').doc(equipmentId).get();
    if (!doc.exists) return null;
    return EquipmentModel.fromFirestore(doc);
  }

  Future<EquipmentModel> addEquipment({
    required String name,
    required String type,
    required String status,
    String? serialNumber,
    DateTime? lastMaintenanceDate,
  }) async {
    final equipmentData = EquipmentModel(
      id: '',
      name: name,
      type: type,
      status: status,
      serialNumber: serialNumber,
      lastMaintenanceDate: lastMaintenanceDate,
      createdAt: Timestamp.now(),
      updatedAt: null,
    );

    final docRef = await _firestore.collection('equipment').add(equipmentData.toJson());
    return EquipmentModel.fromFirestore(await docRef.get());
  }

  Future<void> updateEquipment({
    required String equipmentId,
    required String name,
    required String type,
    required String status,
    String? serialNumber,
    DateTime? lastMaintenanceDate,
  }) async {
    final updateData = <String, dynamic>{
      'name': name,
      'type': type,
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (serialNumber != null) {
      updateData['serialNumber'] = serialNumber;
    }

    if (lastMaintenanceDate != null) {
      updateData['lastMaintenanceDate'] = Timestamp.fromDate(lastMaintenanceDate);
    } else {
      updateData['lastMaintenanceDate'] = null;
    }

    await _firestore.collection('equipment').doc(equipmentId).update(updateData);
  }

  Future<void> deleteEquipment(String equipmentId) async {
    await _firestore.collection('equipment').doc(equipmentId).delete();
  }
}
