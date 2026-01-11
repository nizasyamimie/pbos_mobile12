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
        .orderBy('name')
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
      print('🚀 PilotService: Starting pilot registration for $email');
      
      // Create auth account with UPDATED signUp method
      final user = await _authService.signUp(
        email: email,
        password: password,
        name: name,
        role: 'pilot',
      );
      
      if (user == null) {
        print('❌ PilotService: Failed to create pilot auth account');
        throw Exception('Failed to create pilot account');
      }

      print('✅ PilotService: Auth account created with UID: ${user.uid}');

      // Create pilot document data matching PilotModel
      final pilotData = {
        'uid': user.uid,
        'name': name,
        'email': email,
        'phone': phone,
        'licenseNumber': licenseNumber,
        'experienceYears': experienceYears,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      print('📝 PilotService: Creating pilot document...');
      
      // Add pilot document
      final docRef = await _firestore.collection('pilots').add(pilotData);
      
      print('✅ PilotService: Pilot document created with ID: ${docRef.id}');
      
      // Get the created document and convert to PilotModel
      final pilotDoc = await docRef.get();
      
      print('✅ PilotService: Pilot registration completed successfully');
      return PilotModel.fromFirestore(pilotDoc);
      
    } catch (e) {
      print('❌ PilotService: Error registering pilot: $e');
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
    bool? isActive,
  }) async {
    try {
      print('🔄 PilotService: Updating pilot $pilotId');
      
      final updateData = <String, dynamic>{};
      
      if (name != null) updateData['name'] = name;
      if (email != null) updateData['email'] = email;
      if (phone != null) updateData['phone'] = phone;
      if (licenseNumber != null) updateData['licenseNumber'] = licenseNumber;
      if (experienceYears != null) updateData['experienceYears'] = experienceYears;
      if (isActive != null) updateData['isActive'] = isActive;
      
      updateData['updatedAt'] = FieldValue.serverTimestamp();

      await _firestore.collection('pilots').doc(pilotId).update(updateData);
      
      print('✅ PilotService: Pilot updated successfully');
    } catch (e) {
      print('❌ PilotService: Error updating pilot: $e');
      throw Exception('Failed to update pilot: $e');
    }
  }

  /// Retire pilot (soft delete)
  Future<void> retirePilot(String pilotId) async {
    try {
      print('👴 PilotService: Retiring pilot $pilotId');
      
      await _firestore.collection('pilots').doc(pilotId).update({
        'isActive': false,
        'retiredAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      print('✅ PilotService: Pilot retired successfully');
    } catch (e) {
      print('❌ PilotService: Error retiring pilot: $e');
      throw Exception('Failed to retire pilot: $e');
    }
  }

  /// Reactivate pilot
  Future<void> reactivatePilot(String pilotId) async {
    try {
      print('👨‍✈️ PilotService: Reactivating pilot $pilotId');
      
      await _firestore.collection('pilots').doc(pilotId).update({
        'isActive': true,
        'retiredAt': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      print('✅ PilotService: Pilot reactivated successfully');
    } catch (e) {
      print('❌ PilotService: Error reactivating pilot: $e');
      throw Exception('Failed to reactivate pilot: $e');
    }
  }

  /// Delete pilot permanently (use with caution)
  Future<void> deletePilot(String pilotId) async {
    try {
      print('🗑️ PilotService: Deleting pilot $pilotId');
      
      // Get pilot data first to delete auth account if needed
      final pilot = await getPilotById(pilotId);
      
      if (pilot != null) {
        // Delete auth user (optional - you might want to keep the auth account)
        // await FirebaseAuth.instance.currentUser?.delete(); // Requires re-authentication
        
        // Delete from users collection
        await _firestore.collection('users').doc(pilot.uid).delete();
      }
      
      // Delete pilot document
      await _firestore.collection('pilots').doc(pilotId).delete();
      
      print('✅ PilotService: Pilot deleted successfully');
    } catch (e) {
      print('❌ PilotService: Error deleting pilot: $e');
      throw Exception('Failed to delete pilot: $e');
    }
  }

  /// Get pilots statistics
  /// Get pilots statistics with safeguards against negative values
Future<Map<String, dynamic>> getPilotsStats() async {
  try {
    print('📊 PilotService: Getting pilots statistics');
    
    // Get total count
    final totalSnapshot = await _firestore.collection('pilots').count().get();
    final total = totalSnapshot.count ?? 0;
    
    // Get active count
   final activeSnapshot = await _firestore
    .collection('pilots')
    .where('isActive', isEqualTo: true)
    .count()
    .get();
final active = activeSnapshot.count ?? 0;  // Provide default value of 0

// SAFEGUARD: Ensure active count doesn't exceed total
final validatedActive = active > total ? total : active;

// Calculate retired count with safeguard
final retired = total - validatedActive;

print('📊 PilotService: Stats - Total: $total, Active: $validatedActive, Retired: $retired');

return {
  'total': total,
  'active': validatedActive,
  'retired': retired,
  // Add validation flag if inconsistency detected
  if (active != validatedActive) 'inconsistencyResolved': true,
};
  } catch (e) {
    print('❌ PilotService: Error getting stats: $e');
    return {
      'total': 0,
      'active': 0,
      'retired': 0,
      'error': e.toString(),
    };
  }
}

  /// Search pilots by name or license number
  Future<List<PilotModel>> searchPilots(String query) async {
    try {
      if (query.isEmpty) return await getActivePilots();
      
      final snapshot = await _firestore
          .collection('pilots')
          .where('isActive', isEqualTo: true)
          .get();
      
      final allPilots = snapshot.docs
          .map((doc) => PilotModel.fromFirestore(doc))
          .toList();
      
      return allPilots.where((pilot) {
        return pilot.name.toLowerCase().contains(query.toLowerCase()) ||
               (pilot.licenseNumber?.toLowerCase() ?? '')
                   .contains(query.toLowerCase());
      }).toList();
    } catch (e) {
      print('❌ PilotService: Error searching pilots: $e');
      return [];
    }
  }

  /// Get pilot's current status
  String getPilotStatus(PilotModel pilot) {
    if (!pilot.isActive) return 'Inactive';
    if (pilot.retiredAt != null) return 'Retired';
    return 'Active';
  }
}