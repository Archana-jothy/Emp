import 'dart:async';
import 'dart:convert';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../models/employee_model.dart';
import 'auth_service.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class EmployeeApiService extends GetxService {
  static const Duration _timeout = Duration(seconds: 12);

  EmployeeApiService(this._auth);

  final AuthService _auth;

  RxString get baseUrl => _auth.baseUrl;

  Future<Map<String, dynamic>> checkHealth() async {
    try {
      final response = await http
          .get(
            _auth.buildUri({'action': 'health'}),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(_timeout);
      return _decodeJson(response);
    } on TimeoutException {
      throw const ApiException('Connection timed out while contacting API.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Unable to reach backend at ${baseUrl.value}: $e');
    }
  }

  Future<EmployeeListResponse> fetchEmployees() async {
    try {
      final response = await http
          .get(_auth.buildUri(), headers: _auth.authHeaders())
          .timeout(_timeout);
      final body = _decodeJson(response);
      final rawList = (body['data'] as List<dynamic>? ?? const []);
      final employees = rawList
          .whereType<Map<String, dynamic>>()
          .map(Employee.fromJson)
          .toList();

      final summary = body['summary'] is Map<String, dynamic>
          ? EmployeeSummary.fromJson(body['summary'] as Map<String, dynamic>)
          : EmployeeSummary.fromEmployees(employees);

      return EmployeeListResponse(
        employees: employees,
        summary: summary,
        tableName: (body['table'] ?? 'Emp').toString(),
      );
    } on TimeoutException {
      throw const ApiException(
        'Request timed out. Verify the PHP server is running on port 8000.',
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
        'Could not connect to ${baseUrl.value}. Make sure PHP server is running and CORS is enabled.',
      );
    }
  }

  Future<Employee> createEmployee(Employee employee) async {
    try {
      final response = await http
          .post(
            _auth.buildUri(),
            headers: _auth.authHeaders(),
            body: jsonEncode(employee.toPayload()),
          )
          .timeout(_timeout);
      final body = _decodeJson(response);
      return Employee.fromJson(body['data'] as Map<String, dynamic>);
    } on TimeoutException {
      throw const ApiException('Timed out while creating employee.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to create employee: $e');
    }
  }

  Future<Employee> updateEmployee(Employee employee) async {
    try {
      final response = await http
          .put(
            _auth.buildUri({'id': employee.id.toString()}),
            headers: _auth.authHeaders(),
            body: jsonEncode({
              'id': employee.id,
              ...employee.toPayload(),
            }),
          )
          .timeout(_timeout);
      final body = _decodeJson(response);
      return Employee.fromJson(body['data'] as Map<String, dynamic>);
    } on TimeoutException {
      throw const ApiException('Timed out while updating employee.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to update employee: $e');
    }
  }

  Future<Employee> toggleEmployeeStatus(Employee employee) async {
    try {
      final response = await http
          .patch(
            _auth.buildUri({'id': employee.id.toString()}),
            headers: _auth.authHeaders(),
            body: jsonEncode({
              'id': employee.id,
              'is_active': !employee.isActive,
            }),
          )
          .timeout(_timeout);
      final body = _decodeJson(response);
      return Employee.fromJson(body['data'] as Map<String, dynamic>);
    } on TimeoutException {
      throw const ApiException('Timed out while updating employee status.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to update status: $e');
    }
  }

  Future<void> deleteEmployee(int id) async {
    try {
      final response = await http
          .delete(
            _auth.buildUri({'id': id.toString()}),
            headers: _auth.authHeaders(),
          )
          .timeout(_timeout);
      _decodeJson(response);
    } on TimeoutException {
      throw const ApiException('Timed out while deleting employee.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to delete employee: $e');
    }
  }

  Map<String, dynamic> _decodeJson(http.Response response) {
    Map<String, dynamic> decoded;
    try {
      final raw = jsonDecode(response.body);
      if (raw is! Map<String, dynamic>) {
        throw const ApiException('Unexpected response format from server.');
      }
      decoded = raw;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
        'Invalid response from backend (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode == 401) {
      _auth.clearSession();
      throw ApiException(
        (decoded['message'] ?? 'Session expired. Please sign in again.')
            .toString(),
        statusCode: 401,
      );
    }

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        decoded['success'] == false) {
      throw ApiException(
        (decoded['message'] ?? 'Request failed (HTTP ${response.statusCode}).')
            .toString(),
        statusCode: response.statusCode,
      );
    }

    return decoded;
  }
}
