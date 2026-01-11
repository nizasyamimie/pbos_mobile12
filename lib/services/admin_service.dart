import 'auth_service.dart';

/// Admin Service - Simple utility to check admin status
/// Note: Admin accounts are created manually in Firebase by the developer
class AdminService {
  final AuthService _authService = AuthService();

  /// Check if current user is admin
  Future<bool> isAdmin() async {
    final role = await _authService.getUserRole();
    return role == 'admin';
  }
}
