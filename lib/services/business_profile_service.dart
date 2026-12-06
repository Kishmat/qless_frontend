
import 'package:qless/services/api_service.dart';

class BusinessProfileService {
  // Retrieve the logged-in business owner's profile.
  static Future<Map<String, dynamic>> getMyProfile() async {
    final response = await ApiService.get(
      'business.php?action=my_profile',
      requiresAuth: true,
    );

    final data = response['data'];

    if (data is! Map<String, dynamic>) {
      throw Exception('Invalid business profile information received.');
    }

    return data;
  }

  // Update the logged-in business owner's profile.
  static Future<void> updateMyProfile({
    required Map<String, dynamic> profile,
  }) async {
    await ApiService.post(
      'business.php?action=update_my_profile',
      body: profile,
      requiresAuth: true,
    );
  }
}
