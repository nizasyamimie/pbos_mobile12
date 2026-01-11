import 'package:cloud_firestore/cloud_firestore.dart';
import '../home/models/pilot_model.dart';
import 'auth_service.dart';

class PilotService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();

  /// Get all pilots (active and retired)
  Stream<List<PilotModel>> getAllPilots() {
    return _firestore
        .collection('pilots')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => PilotModel.fromFirestore(doc))
            .toList());
  }

  /// Get active pilots only
  Future<List<PilotModel>> getActivePilots() async {
    final snapshot = await _firestore
        .collection('pilots')
        .where('isActive', isEqualTo: true)
        .get();
    
    return snapshot.docs
        .map((doc) => PilotModel.fromFirestore(doc))
        .toList();
  }

  /// Get pilot by ID
  Future<PilotModel?> getPilotById(String pilotId) async {
    final doc = await _firestore.collection('pilots').doc(pilotId).get();
    if (!doc.exists) return null;
    return PilotModel.fromFirestore(doc);
  }

  /// Get pilot by UID (Firebase Auth)
  Future<PilotModel?> getPilotByUid(String uid) async {
    final snapshot = await _firestore
        .collection('pilots')
        .where('uid', isEqualTo: uid)
        .limit(1)
        .get();
    
    if (snapshot.docs.isEmpty) return null;
    return PilotModel.fromFirestore(snapshot.docs.first);
  }

  /// Register new pilot (creates auth account and pilot record)
  Future<PilotModel> registerPilot({
    required String name,
    required String email,
    required String password,
    required String phone,
    String? licenseNumber,
    int? experienceYears,
  }) async {
    try {
      // Create auth account
      final user = await _authService.signUp(
        email: email,
        password: password,
      );
      
      if (user == null) throw Exception('Failed to create pilot account');

      // Create pilot document
      final pilotData = PilotModel(
        id: '', // Will be set by Firestore
        uid: user.uid,
        name: name,
        email: email,
        phone: phone,
        licenseNumber: licenseNumber,
        experienceYears: experienceYears,
        createdAt: Timestamp.now(),
      );

      final docRef = await _firestore.collection('pilots').add(pilotData.toJson());
      
      // Update user role in users collection
      await _firestore.collection('users').doc(user.uid).update({
        'role': 'pilot',
        'name': name,
        'phone': phone,
      });

      return PilotModel.fromFirestore(
        await docRef.get(),
      );
    } catch (e) {
      throw Exception('Failed to register pilot: $e');
    }
  }

  /// Update pilot information
  Future<void> updatePilot({
    required String pilotId,
    String? name,
    String? email,
    String? phone,
    String? licenseNumber,
    int? experienceYears,
  }) async {
    try {
      final updateData = <String, dynamic>{};
      
      if (name != null) updateData['name'] = name;
      if (email != null) updateData['email'] = email;
      if (phone != null) updateData['phone'] = phone;
      if (licenseNumber != null) updateData['licenseNumber'] = licenseNumber;
      if (experienceYears != null) updateData['experienceYears'] = experienceYears;
      
      updateData['updatedAt'] = FieldValue.serverTimestamp();

      await _firestore.collection('pilots').doc(pilotId).update(updateData);
    } catch (e) {
      throw Exception('Failed to update pilot: $e');
    }
  }

  /// Retire pilot (soft delete)
  Future<void> retirePilot(String pilotId) async {
    try {
      await _firestore.collection('pilots').doc(pilotId).update({
        'isActive': false,
        'retiredAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to retire pilot: $e');
    }
  }

  /// Reactivate pilot
  Future<void> reactivatePilot(String pilotId) async {
    try {
      await _firestore.collection('pilots').doc(pilotId).update({
        'isActive': true,
        'retiredAt': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to reactivate pilot: $e');
    }
  }
}
