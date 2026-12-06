
import 'api_service.dart';
import 'token_storage.dart';

class AuthSessionService {
  static Future<String?> restoreSession() async {
    final token = await TokenStorage.getToken();

    if (token == null || token.trim().isEmpty) {
      return null;
    }

    var role = (await TokenStorage.getRole())?.toLowerCase().trim();

    if (role != 'customer' && role != 'business') {
      role = await _detectRole();
      await TokenStorage.saveRole(role);
    }

    await _validateRole(role!);

    return role;
  }

  static Future<String> _detectRole() async {
    try {
      await ApiService.get(
        'customer.php?action=profile',
        requiresAuth: true,
      );

      return 'customer';
    } catch (_) {
      // Try the business application status endpoint.
    }

    try {
      await getBusinessApplicationStatus();
      return 'business';
    } catch (_) {
      throw Exception(
        'Could not verify your saved login. Please check your connection '
            'and try again, or sign in again.',
      );
    }
  }

  static Future<void> _validateRole(String role) async {
    if (role == 'customer') {
      await ApiService.get(
        'customer.php?action=profile',
        requiresAuth: true,
      );

      return;
    }

    if (role == 'business') {
      await getBusinessApplicationStatus();
      return;
    }

    throw Exception(
      'This account type is not supported in the mobile app.',
    );
  }

  static Future<Map<String, dynamic>>
  getBusinessApplicationStatus() async {
    final response = await ApiService.get(
      'auth.php?action=business_status',
      requiresAuth: true,
    );

    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw Exception('Invalid business application status response.');
    }

    return data;
  }
}
