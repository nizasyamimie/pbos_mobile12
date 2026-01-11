// lib/services/route_service.dart - CORRECTED
import 'package:firebase_auth/firebase_auth.dart';
import 'auth_service.dart';

class RouteService {
  final AuthService _authService = AuthService();

  /// Get the initial route based on user authentication and role
  Future<String> getInitialRoute() async {
    print('RouteService: Starting getInitialRoute()');
    
    // Use FirebaseAuth directly to get current user
    final user = FirebaseAuth.instance.currentUser;
    print(' RouteService: FirebaseAuth current user = ${user?.email}');
    
    if (user == null) {
      print(' RouteService: No user → returning "/"');
      return '/'; // Go to login
    }

    // Get user role
    final role = await _authService.getUserRole();
    print(' RouteService: User role = $role');
    
    // Route based on role
    switch (role) {
      case 'admin':
        print(' RouteService: Returning "/admin/dashboard"');
        return '/admin/dashboard';
      case 'pilot':
        print(' RouteService: Returning "/pilot/flights"');
        return '/pilot/flights';
      case 'customer':
      default:
        print(' RouteService: Returning "/customer"');
        return '/customer';
    }
  }

  /// Check if user has required role
  Future<bool> hasRole(String requiredRole) async {
    final role = await _authService.getUserRole();
    return role == requiredRole;
  }

  /// Check if user is admin
  Future<bool> isAdmin() async {
    return await hasRole('admin');
  }

  /// Check if user is pilot
  Future<bool> isPilot() async {
    return await hasRole('pilot');
  }

  /// Check if user is customer
  Future<bool> isCustomer() async {
    return await hasRole('customer');
  }
}