import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../home/models/equipment_model.dart';

class EquipmentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();

  /// Generate unique barcode
  String _generateBarcode() {
    return 'EQP-${_uuid.v4().substring(0, 8).toUpperCase()}';
  }

  /// Get all equipment
  Stream<List<EquipmentModel>> getAllEquipment() {
    return _firestore
        .collection('equipment')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => EquipmentModel.fromFirestore(doc))
            .toList());
  }

  /// Get active equipment only
  Future<List<EquipmentModel>> getActiveEquipment() async {
    final snapshot = await _firestore
        .collection('equipment')
        .where('isActive', isEqualTo: true)
        .get();
    
    return snapshot.docs
        .map((doc) => EquipmentModel.fromFirestore(doc))
        .toList();
  }

  /// Get equipment by ID
  Future<EquipmentModel?> getEquipmentById(String equipmentId) async {
    final doc = await _firestore.collection('equipment').doc(equipmentId).get();
    if (!doc.exists) return null;
    return EquipmentModel.fromFirestore(doc);
  }

  /// Get equipment by barcode
  Future<EquipmentModel?> getEquipmentByBarcode(String barcode) async {
    final snapshot = await _firestore
        .collection('equipment')
        .where('barcode', isEqualTo: barcode)
        .limit(1)
        .get();
    
    if (snapshot.docs.isEmpty) return null;
    return EquipmentModel.fromFirestore(snapshot.docs.first);
  }

  /// Add new equipment (generates unique barcode automatically)
  Future<EquipmentModel> addEquipment({
    required String name,
    required String type,
    String? description,
    String? serialNumber,
    DateTime? purchaseDate,
  }) async {
    try {
      final barcode = _generateBarcode();
      
      // Ensure barcode is unique
      var existing = await getEquipmentByBarcode(barcode);
      while (existing != null) {
        final newBarcode = _generateBarcode();
        existing = await getEquipmentByBarcode(newBarcode);
        if (existing == null) {
          final equipmentData = EquipmentModel(
            id: '',
            name: name,
            type: type,
            description: description,
            serialNumber: serialNumber,
            barcode: newBarcode,
            purchaseDate: purchaseDate != null ? Timestamp.fromDate(purchaseDate) : null,
            createdAt: Timestamp.now(),
          );

          final docRef = await _firestore
              .collection('equipment')
              .add(equipmentData.toJson());
          
          return EquipmentModel.fromFirestore(await docRef.get());
        }
      }

      final equipmentData = EquipmentModel(
        id: '',
        name: name,
        type: type,
        description: description,
        serialNumber: serialNumber,
        barcode: barcode,
        purchaseDate: purchaseDate != null ? Timestamp.fromDate(purchaseDate) : null,
        createdAt: Timestamp.now(),
      );

      final docRef = await _firestore
          .collection('equipment')
          .add(equipmentData.toJson());
      
      return EquipmentModel.fromFirestore(await docRef.get());
    } catch (e) {
      throw Exception('Failed to add equipment: $e');
    }
  }

  /// Update equipment information
  Future<void> updateEquipment({
    required String equipmentId,
    String? name,
    String? type,
    String? description,
    String? serialNumber,
    DateTime? purchaseDate,
  }) async {
    try {
      final updateData = <String, dynamic>{};
      
      if (name != null) updateData['name'] = name;
      if (type != null) updateData['type'] = type;
      if (description != null) updateData['description'] = description;
      if (serialNumber != null) updateData['serialNumber'] = serialNumber;
      if (purchaseDate != null) {
        updateData['purchaseDate'] = Timestamp.fromDate(purchaseDate);
      }
      
      updateData['updatedAt'] = FieldValue.serverTimestamp();

      await _firestore.collection('equipment').doc(equipmentId).update(updateData);
    } catch (e) {
      throw Exception('Failed to update equipment: $e');
    }
  }

  /// Retire equipment (soft delete)
  Future<void> retireEquipment(String equipmentId) async {
    try {
      await _firestore.collection('equipment').doc(equipmentId).update({
        'isActive': false,
        'retiredAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to retire equipment: $e');
    }
  }

  /// Reactivate equipment
  Future<void> reactivateEquipment(String equipmentId) async {
    try {
      await _firestore.collection('equipment').doc(equipmentId).update({
        'isActive': true,
        'retiredAt': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to reactivate equipment: $e');
    }
  }
}
