import 'package:cloud_firestore/cloud_firestore.dart';
import '../home/models/user_model.dart';

class CustomerService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get all customers
  Stream<List<UserModel>> getAllCustomers() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'customer')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => UserModel.fromFirestore(doc))
            .toList());
  }

  /// Get active customers only
  Future<List<UserModel>> getActiveCustomers() async {
    final snapshot = await _firestore
        .collection('users')
        .where('role', isEqualTo: 'customer')
        .where('isActive', isEqualTo: true)
        .get();
    
    return snapshot.docs
        .map((doc) => UserModel.fromFirestore(doc))
        .toList();
  }

  /// Get customer by ID
  Future<UserModel?> getCustomerById(String customerId) async {
    final doc = await _firestore.collection('users').doc(customerId).get();
    if (!doc.exists) return null;
    final user = UserModel.fromFirestore(doc);
    return user.isCustomer ? user : null;
  }

  /// Update customer information
  Future<void> updateCustomer({
    required String customerId,
    String? name,
    String? email,
    String? phone,
  }) async {
    try {
      final updateData = <String, dynamic>{};
      
      if (name != null) updateData['name'] = name;
      if (email != null) updateData['email'] = email;
      if (phone != null) updateData['phone'] = phone;
      
      updateData['updatedAt'] = FieldValue.serverTimestamp();

      await _firestore.collection('users').doc(customerId).update(updateData);
    } catch (e) {
      throw Exception('Failed to update customer: $e');
    }
  }

  /// Deactivate customer account
  Future<void> deactivateCustomer(String customerId) async {
    try {
      await _firestore.collection('users').doc(customerId).update({
        'isActive': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to deactivate customer: $e');
    }
  }

  /// Activate customer account
  Future<void> activateCustomer(String customerId) async {
    try {
      await _firestore.collection('users').doc(customerId).update({
        'isActive': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to activate customer: $e');
    }
  }

  /// Get customer details with bookings count
  Future<Map<String, dynamic>> getCustomerDetails(String customerId) async {
    try {
      final customer = await getCustomerById(customerId);
      if (customer == null) throw Exception('Customer not found');

      // Get bookings count
      final bookingsSnapshot = await _firestore
          .collection('bookings')
          .where('userId', isEqualTo: customerId)
          .get();

      return {
        'customer': customer,
        'totalBookings': bookingsSnapshot.docs.length,
        'activeBookings': bookingsSnapshot.docs
            .where((doc) => 
                doc.data()['status'] == 'approved' ||
                doc.data()['status'] == 'pending_approval')
            .length,
      };
    } catch (e) {
      throw Exception('Failed to get customer details: $e');
    }
  }
}
