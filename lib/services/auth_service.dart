import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// REGISTER (Sign Up) - sends email verification AND creates Firestore document
  Future<User?> signUp({
    required String email,
    required String password,
    required String name,
    String role = 'customer', // Default role
  }) async {
    try {
      print('🚀 AuthService: Starting signUp for $email');
      
      final result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      if (result.user != null) {
        print('✅ AuthService: User created in Firebase Auth - UID: ${result.user!.uid}');
        
        // Send email verification (commented for now as per your request)
        // if (!result.user!.emailVerified) {
        //   await result.user!.sendEmailVerification();
        //   print('📧 AuthService: Email verification sent');
        // }
        
        // CREATE USER DOCUMENT IN FIRESTORE - CRITICAL!
        await FirebaseFirestore.instance
            .collection('users')
            .doc(result.user!.uid)
            .set({
              'email': email,
              'name': name,
              'role': role,
              'createdAt': FieldValue.serverTimestamp(),
              'emailVerified': result.user!.emailVerified,
            });
        
        print('✅ AuthService: User document created in Firestore');
        print('📋 AuthService: User data saved - email: $email, name: $name, role: $role');
      }
      
      return result.user;
    } on FirebaseAuthException catch (e) {
      print('❌ AuthService: SignUp error: ${e.message}');
      throw Exception(e.message);
    }
  }

  /// LOGIN
  Future<User?> login({
    required String email,
    required String password,
  }) async {
    try {
      print('🚀 AuthService: Attempting login for $email');
      
      final result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      print('✅ AuthService: Login successful for ${result.user?.email}');
      print('🔑 AuthService: User UID: ${result.user?.uid}');
      
      return result.user;
    } on FirebaseAuthException catch (e) {
      print('❌ AuthService: Login error: ${e.message}');
      throw Exception(e.message);
    }
  }

  /// Resend email verification
  Future<void> resendEmailVerification() async {
    final user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    } else {
      throw Exception('No unverified user found');
    }
  }

  /// Check if email is verified
  bool get isEmailVerified {
    return _auth.currentUser?.emailVerified ?? false;
  }

  /// LOGOUT
  Future<void> logout() async {
    print('👋 AuthService: Logging out user ${_auth.currentUser?.email}');
    await _auth.signOut();
    print('✅ AuthService: Logout successful');
  }

  /// GET CURRENT USER
  User? get currentUser {
    final user = _auth.currentUser;
    print('👤 AuthService: currentUser getter called - ${user?.email ?? "null"}');
    return user;
  }

  /// Get user role from Firestore - FIXED VERSION
  Future<String> getUserRole() async {
    print('🎯 AuthService: getUserRole() called');
    
    final user = _auth.currentUser;
    if (user == null) {
      print('➡️ AuthService: No current user, returning "none"');
      return 'none';
    }
    
    print('🔍 AuthService: Looking for user document with UID: ${user.uid}');
    
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      
      if (!doc.exists) {
        print('❌ AuthService: User document NOT FOUND in Firestore for UID: ${user.uid}');
        print('💡 AuthService: Creating default document...');
        
        // Create a default document if missing
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set({
              'email': user.email,
              'name': 'User',
              'role': 'customer',
              'createdAt': FieldValue.serverTimestamp(),
              'emailVerified': user.emailVerified,
            });
        
        print('✅ AuthService: Created default document with role: customer');
        return 'customer';
      }
      
      final role = doc.data()?['role'] as String?;
      print('✅ AuthService: Retrieved role: "$role" for user: ${user.email}');
      
      return role ?? 'customer'; // Default to customer if role is null
      
    } catch (e) {
      print('🔥 AuthService: Error getting role: $e');
      return 'customer'; // Default role on error
    }
  }

  /// Create missing user document (for existing users)
  Future<void> createUserDocumentIfMissing({
    required String name,
    String role = 'customer',
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      print('❌ AuthService: No user to create document for');
      return;
    }
    
    print('🔧 AuthService: Checking/creating document for ${user.email}');
    
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      
      if (!doc.exists) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set({
              'email': user.email,
              'name': name,
              'role': role,
              'createdAt': FieldValue.serverTimestamp(),
              'emailVerified': user.emailVerified,
            });
        print('✅ AuthService: Created missing user document for ${user.email}');
      } else {
        print('✅ AuthService: User document already exists');
      }
    } catch (e) {
      print('🔥 AuthService: Error creating document: $e');
    }
  }
}