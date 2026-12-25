// get 4.7.3 uses package:flutter/material.dart for snackbars and overlays.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme/app_theme.dart';
import '../../data/models/employee_model.dart';
import '../../data/models/manager_model.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/employee_api_service.dart';

enum EmployeeFilter {
  all('All'),
  seniorActive('5+ Yrs Active'),
  active('Active'),
  inactive('Inactive');

  const EmployeeFilter(this.label);
  final String label;
}

class EmployeeController extends GetxController {
  EmployeeController(this._api, this._auth);

  final EmployeeApiService _api;
  final AuthService _auth;

  Manager? get currentManager => _auth.currentManager.value;

  final RxList<Employee> employees = <Employee>[].obs;
  final Rx<EmployeeSummary> summary = EmployeeSummary.empty().obs;
  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxString errorMessage = ''.obs;
  final RxString tableName = 'Emp'.obs;
  final RxString searchQuery = ''.obs;
  final Rx<EmployeeFilter> selectedFilter = EmployeeFilter.all.obs;

  final TextEditingController searchController = TextEditingController();

  String get currentApiUrl => _api.baseUrl.value;

  List<Employee> get filteredEmployees {
    final query = searchQuery.value.trim().toLowerCase();
    final filter = selectedFilter.value;

    return employees.where((emp) {
      switch (filter) {
        case EmployeeFilter.seniorActive:
          if (!emp.isHighlighted) return false;
        case EmployeeFilter.active:
          if (!emp.isActive) return false;
        case EmployeeFilter.inactive:
          if (emp.isActive) return false;
        case EmployeeFilter.all:
          break;
      }

      if (query.isNotEmpty) {
        final haystack = [
          emp.name,
          emp.email,
          emp.department,
          emp.designation,
        ].join(' ').toLowerCase();
        return haystack.contains(query);
      }

      return true;
    }).toList();
  }

  @override
  void onInit() {
    super.onInit();
    loadEmployees();
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }

  void updateSearch(String value) {
    searchQuery.value = value;
  }

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
  }

  void selectFilter(EmployeeFilter filter) {
    selectedFilter.value = filter;
  }

  Future<void> loadEmployees() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final result = await _api.fetchEmployees();
      employees.assignAll(result.employees);
      summary.value = result.summary;
      tableName.value = result.tableName;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        Get.offAllNamed(AppRoutes.login);
        _showSnackbar(
          title: 'Session Expired',
          message: e.message,
          isError: true,
        );
        return;
      }
      errorMessage.value = e.message;
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> saveEmployee(Employee employee, {required bool isEdit}) async {
    isSubmitting.value = true;
    try {
      if (isEdit) {
        await _api.updateEmployee(employee);
      } else {
        await _api.createEmployee(employee);
      }
      await loadEmployees();
      _showSnackbar(
        title: isEdit ? 'Updated' : 'Added',
        message: isEdit
            ? '${employee.name} updated successfully.'
            : '${employee.name} added to PostgreSQL.',
        isError: false,
      );
      return true;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        Get.offAllNamed(AppRoutes.login);
        _showSnackbar(
          title: 'Session Expired',
          message: e.message,
          isError: true,
        );
        return false;
      }
      _showSnackbar(title: 'Save Failed', message: e.message, isError: true);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> toggleStatus(Employee employee) async {
    try {
      await _api.toggleEmployeeStatus(employee);
      await loadEmployees();
      final nextState = employee.isActive ? 'Inactive' : 'Active';
      _showSnackbar(
        title: 'Status Updated',
        message: '${employee.name} is now $nextState.',
        isError: false,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        Get.offAllNamed(AppRoutes.login);
      }
      _showSnackbar(title: 'Update Failed', message: e.message, isError: true);
    }
  }

  Future<void> deleteEmployee(Employee employee) async {
    try {
      await _api.deleteEmployee(employee.id);
      await loadEmployees();
      _showSnackbar(
        title: 'Deleted',
        message: '${employee.name} removed.',
        isError: false,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        Get.offAllNamed(AppRoutes.login);
      }
      _showSnackbar(title: 'Delete Failed', message: e.message, isError: true);
    }
  }

  void setApiUrl(String newUrl) {
    final trimmed = newUrl.trim();
    if (trimmed.isNotEmpty) {
      _api.baseUrl.value = trimmed;
    }
  }

  Future<void> updateApiUrlAndReconnect(String newUrl) async {
    final trimmed = newUrl.trim();
    if (trimmed.isEmpty) return;
    _api.baseUrl.value = trimmed;
    await loadEmployees();
  }

  Future<String> testConnection() async {
    try {
      final res = await _api.checkHealth();
      final table = res['table'] ?? 'Emp';
      final db = res['database'] ?? 'postgres';
      return 'Connected to $db."$table"';
    } on ApiException catch (e) {
      return 'Failed: ${e.message}';
    }
  }

  Future<void> logout() async {
    await _auth.logout();
    Get.offAllNamed(AppRoutes.login);
  }

  void _showSnackbar({
    required String title,
    required String message,
    required bool isError,
  }) {
    if (Get.isSnackbarOpen) {
      Get.closeCurrentSnackbar();
    }
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      backgroundColor: isError
          ? const Color(0xFF991B1B)
          : AppTheme.highlightGreenBadge,
      colorText: Colors.white,
      duration: Duration(seconds: isError ? 4 : 2),
      icon: Icon(
        isError ? Icons.error_outline : Icons.check_circle_outline,
        color: Colors.white,
      ),
    );
  }
}
