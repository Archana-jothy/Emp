import 'dart:async';
import 'dart:convert';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../../config/api_config.dart';
import '../models/manager_model.dart';

class AuthException implements Exception {
  final String message;
  final int? statusCode;

  const AuthException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class AuthService extends GetxService {
  static const Duration _timeout = Duration(seconds: 12);

  final RxString baseUrl = ApiConfig.defaultBaseUrl.obs;
  final RxString token = ''.obs;
  final Rxn<Manager> currentManager = Rxn<Manager>();

  bool get isAuthenticated =>
      token.value.isNotEmpty && currentManager.value != null;

  Uri buildUri([Map<String, String>? queryParameters]) {
    final parsed = Uri.parse(baseUrl.value.trim());
    if (queryParameters == null || queryParameters.isEmpty) {
      return parsed;
    }
    return parsed.replace(
      queryParameters: {
        ...parsed.queryParameters,
        ...queryParameters,
      },
    );
  }

  Map<String, String> authHeaders() => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token.value.isNotEmpty) 'Authorization': 'Bearer ${token.value}',
      };

  void setBaseUrl(String newUrl) {
    final trimmed = newUrl.trim();
    if (trimmed.isNotEmpty) {
      baseUrl.value = trimmed;
    }
  }

  Future<String> testConnection() async {
    try {
      final response = await http
          .get(
            buildUri({'action': 'health'}),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(_timeout);
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          decoded['success'] == true) {
        final db = decoded['database'] ?? 'postgres';
        final table = decoded['table'] ?? 'Emp';
        return 'Connected to $db."$table"';
      }
      return 'Failed: ${decoded['message'] ?? 'HTTP ${response.statusCode}'}';
    } on TimeoutException {
      return 'Failed: Connection timed out.';
    } catch (e) {
      return 'Failed: Unable to reach ${baseUrl.value}';
    }
  }

  Future<Manager> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            buildUri({'action': 'login'}),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
            }),
          )
          .timeout(_timeout);

      Map<String, dynamic> decoded;
      try {
        decoded = jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {
        throw AuthException(
          'Invalid response from backend (HTTP ${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          decoded['success'] == false) {
        throw AuthException(
          (decoded['message'] ?? 'Login failed.').toString(),
          statusCode: response.statusCode,
        );
      }

      final newToken = (decoded['token'] ?? '').toString();
      final managerData = decoded['manager'] as Map<String, dynamic>?;
      if (newToken.isEmpty || managerData == null) {
        throw const AuthException('Incomplete authentication response.');
      }

      final manager = Manager.fromJson(managerData);
      token.value = newToken;
      currentManager.value = manager;
      return manager;
    } on TimeoutException {
      throw const AuthException(
        'Connection timed out. Verify the PHP server is running on port 8000.',
      );
    } on AuthException {
      rethrow;
    } catch (_) {
      throw AuthException(
        'Could not connect to ${baseUrl.value}. Make sure the PHP backend is running.',
      );
    }
  }

  Future<void> logout() async {
    final existingToken = token.value;
    token.value = '';
    currentManager.value = null;

    if (existingToken.isNotEmpty) {
      try {
        await http
            .post(
              buildUri({'action': 'logout'}),
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
                'Authorization': 'Bearer $existingToken',
              },
            )
            .timeout(const Duration(seconds: 5));
      } catch (_) {
        // Local session is already cleared even if backend is unreachable.
      }
    }
  }

  void clearSession() {
    token.value = '';
    currentManager.value = null;
  }
}
