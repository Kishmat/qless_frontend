
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'token_storage.dart';

class ApiService {
  static Future<Map<String, dynamic>> get(
      String endpoint, {
        bool requiresAuth = false,
      }) async {
    return _request(
      'GET',
      endpoint,
      requiresAuth: requiresAuth,
    );
  }

  static Future<Map<String, dynamic>> post(
      String endpoint, {
        Map<String, dynamic>? body,
        bool requiresAuth = false,
      }) async {
    return _request(
      'POST',
      endpoint,
      body: body,
      requiresAuth: requiresAuth,
    );
  }

  static Future<Map<String, dynamic>> _request(
      String method,
      String endpoint, {
        Map<String, dynamic>? body,
        bool requiresAuth = false,
      }) async {
    final url = Uri.parse(
      '${ApiConfig.baseUrl}/$endpoint',
    );

    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    if (requiresAuth) {
      final token = await TokenStorage.getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Authentication token not found. Please log in.');
      }

      headers['X-Authorization'] = 'Bearer $token';
    }

    try {
      late http.Response response;

      if (method == 'GET') {
        response = await http
            .get(url, headers: headers)
            .timeout(const Duration(seconds: 20));
      } else {
        response = await http
            .post(
          url,
          headers: headers,
          body: jsonEncode(body ?? {}),
        )
            .timeout(const Duration(seconds: 20));
      }

      final Map<String, dynamic> responseData;

      try {
        final decoded = jsonDecode(response.body);

        if (decoded is! Map<String, dynamic>) {
          throw Exception('Invalid API response format.');
        }

        responseData = decoded;
      } catch (_) {
        throw Exception(
          'The server returned an invalid response. '
              'HTTP status: ${response.statusCode}',
        );
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          responseData['success'] != true) {
        throw Exception(
          responseData['message'] ??
              'API request failed. Status: ${response.statusCode}',
        );
      }

      return responseData;
    } catch (e) {
      if (e is Exception) {
        rethrow;
      }

      throw Exception('Unable to connect to the server.');
    }
  }
}
