
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  static const FlutterSecureStorage _storage =
  FlutterSecureStorage();

  static const String _tokenKey = 'qless_api_token';
  static const String _roleKey = 'qless_user_role';

  // Save authentication token.
  static Future<void> saveToken(String token) async {
    await _storage.write(
      key: _tokenKey,
      value: token,
    );
  }

  // Save user role.
  static Future<void> saveRole(String role) async {
    await _storage.write(
      key: _roleKey,
      value: role,
    );
  }

  // Save both token and role after successful login.
  static Future<void> saveSession({
    required String token,
    required String role,
  }) async {
    await _storage.write(
      key: _tokenKey,
      value: token,
    );

    await _storage.write(
      key: _roleKey,
      value: role,
    );
  }

  // Retrieve authentication token.
  static Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }

  // Retrieve user role.
  static Future<String?> getRole() async {
    return await _storage.read(key: _roleKey);
  }

  // Delete both token and role during logout.
  static Future<void> deleteToken() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _roleKey);
  }

  static Future<void> deleteSession() async {
    await deleteToken();
  }
}
