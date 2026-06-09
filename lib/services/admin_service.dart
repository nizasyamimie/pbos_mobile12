import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/user_model.dart';
import 'auth_service.dart';

/// Admin Service - Manages admin users in the 'admins' collection
class AdminService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  static const String _collection = 'admins';

  // ── Authentication Check ─────────────────────────────────────────────────────

  /// Check if current user is admin
  Future<bool> isAdmin() async {
    final role = await _authService.getUserRole();
    return role == 'admin';
  }

  // ── Create: Add new admin ────────────────────────────────────────────────────

  /// Create a new admin user in the database.
  Future<void> createAdmin(UserModel admin) async {
    if (admin.role != UserRole.admin) {
      throw Exception('User role must be admin');
    }

    try {
      await _firestore.collection(_collection).doc(admin.uid).set(admin.toJson());
    } catch (e) {
      throw Exception('Failed to create admin: $e');
    }
  }

  // ── Read: Get admin(s) ───────────────────────────────────────────────────────

  /// Get a specific admin by uid.
  Future<UserModel?> getAdminById(String uid) async {
    try {
      final doc = await _firestore.collection(_collection).doc(uid).get();
      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get admin: $e');
    }
  }

  /// Get all active admins.
  Future<List<UserModel>> getAllActiveAdmins() async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('isActive', isEqualTo: true)
          .get();
      return querySnapshot.docs
          .map((doc) => UserModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get all active admins: $e');
    }
  }

  /// Get all admins (active and inactive).
  Future<List<UserModel>> getAllAdmins() async {
    try {
      final querySnapshot = await _firestore.collection(_collection).get();
      return querySnapshot.docs
          .map((doc) => UserModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get all admins: $e');
    }
  }

  /// Get admin by email.
  Future<UserModel?> getAdminByEmail(String email) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('email', isEqualTo: email)
          .limit(1)
          .get();
      if (querySnapshot.docs.isNotEmpty) {
        return UserModel.fromFirestore(querySnapshot.docs.first);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get admin by email: $e');
    }
  }

  // ── Update: Modify admin ─────────────────────────────────────────────────────

  /// Update an admin's details.
  Future<void> updateAdmin(UserModel admin) async {
    if (admin.role != UserRole.admin) {
      throw Exception('User role must be admin');
    }

    try {
      await _firestore
          .collection(_collection)
          .doc(admin.uid)
          .update(admin.toJson());
    } catch (e) {
      throw Exception('Failed to update admin: $e');
    }
  }

  /// Deactivate an admin.
  Future<void> deactivateAdmin(String uid) async {
    try {
      await _firestore
          .collection(_collection)
          .doc(uid)
          .update({'isActive': false});
    } catch (e) {
      throw Exception('Failed to deactivate admin: $e');
    }
  }

  /// Activate an admin.
  Future<void> activateAdmin(String uid) async {
    try {
      await _firestore
          .collection(_collection)
          .doc(uid)
          .update({'isActive': true});
    } catch (e) {
      throw Exception('Failed to activate admin: $e');
    }
  }

  // ── Delete: Remove admin ─────────────────────────────────────────────────────

  /// Delete an admin from the database.
  Future<void> deleteAdmin(String uid) async {
    try {
      await _firestore.collection(_collection).doc(uid).delete();
    } catch (e) {
      throw Exception('Failed to delete admin: $e');
    }
  }

  // ── Query: Search admins ─────────────────────────────────────────────────────

  /// Search admins by name (case-insensitive prefix match).
  Future<List<UserModel>> searchAdminsByName(String query) async {
    try {
      final normalizedQuery = query.toLowerCase();
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('isActive', isEqualTo: true)
          .get();

      return querySnapshot.docs
          .map((doc) => UserModel.fromFirestore(doc))
          .where((admin) => admin.name.toLowerCase().contains(normalizedQuery))
          .toList();
    } catch (e) {
      throw Exception('Failed to search admins by name: $e');
    }
  }

  /// Get count of all admins.
  Future<int> getAdminCount() async {
    try {
      final querySnapshot = await _firestore.collection(_collection).get();
      return querySnapshot.docs.length;
    } catch (e) {
      throw Exception('Failed to get admin count: $e');
    }
  }

  /// Get count of active admins.
  Future<int> getActiveAdminCount() async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('isActive', isEqualTo: true)
          .get();
      return querySnapshot.docs.length;
    } catch (e) {
      throw Exception('Failed to get active admin count: $e');
    }
  }
}
