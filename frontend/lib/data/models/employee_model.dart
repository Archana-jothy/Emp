import 'package:intl/intl.dart';

class Employee {
  final int id;
  final String name;
  final String email;
  final String department;
  final String designation;
  final double? salary;
  final DateTime? joiningDate;
  final bool isActive;
  final int yearsCompleted;
  final int monthsCompleted;
  final bool overFiveYears;
  final bool isHighlighted;

  const Employee({
    required this.id,
    required this.name,
    required this.email,
    required this.department,
    required this.designation,
    required this.salary,
    required this.joiningDate,
    required this.isActive,
    required this.yearsCompleted,
    required this.monthsCompleted,
    required this.overFiveYears,
    required this.isHighlighted,
  });

  /// Exact business rule check on the client (mirrors PHP `calculateTenure`):
  /// strictly more than 5 years (`today > joiningDate + 5 years`).
  static bool computeOverFiveYears(DateTime? joiningDate, {DateTime? now}) {
    if (joiningDate == null) return false;
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final join = DateTime(joiningDate.year, joiningDate.month, joiningDate.day);

    // Handle Feb 29 -> Mar 1 when adding 5 years safely.
    final fiveYearsDate = DateTime(join.year + 5, join.month, join.day);
    return today.isAfter(fiveYearsDate);
  }

  static ({int years, int months}) computeTenureParts(
    DateTime? joiningDate, {
    DateTime? now,
  }) {
    if (joiningDate == null) return (years: 0, months: 0);
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final join = DateTime(joiningDate.year, joiningDate.month, joiningDate.day);
    if (join.isAfter(today)) return (years: 0, months: 0);

    var years = today.year - join.year;
    var months = today.month - join.month;
    if (today.day < join.day) {
      months -= 1;
    }
    if (months < 0) {
      years -= 1;
      months += 12;
    }
    return (years: years < 0 ? 0 : years, months: months < 0 ? 0 : months);
  }

  factory Employee.fromJson(Map<String, dynamic> json) {
    final parsedDate = _parseDate(json['joining_date']);
    final isActive = _parseBool(json['is_active'] ?? json['status']);
    final tenureParts = computeTenureParts(parsedDate);
    final overFive = json['over_five_years'] is bool
        ? json['over_five_years'] as bool
        : computeOverFiveYears(parsedDate);
    final highlighted = json['is_highlighted'] is bool
        ? json['is_highlighted'] as bool
        : (isActive && overFive);

    return Employee(
      id: _parseInt(json['id']),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      department: (json['department'] ?? 'General').toString(),
      designation: (json['designation'] ?? 'Employee').toString(),
      salary: _parseDouble(json['salary']),
      joiningDate: parsedDate,
      isActive: isActive,
      yearsCompleted: json['years_completed'] is num
          ? (json['years_completed'] as num).toInt()
          : tenureParts.years,
      monthsCompleted: json['months_completed'] is num
          ? (json['months_completed'] as num).toInt()
          : tenureParts.months,
      overFiveYears: overFive,
      isHighlighted: highlighted,
    );
  }

  Map<String, dynamic> toPayload() {
    return {
      'name': name.trim(),
      'email': email.trim().isEmpty ? null : email.trim(),
      'department': department.trim().isEmpty ? null : department.trim(),
      'designation': designation.trim().isEmpty ? null : designation.trim(),
      'salary': salary,
      'joining_date': joiningDate != null
          ? DateFormat('yyyy-MM-dd').format(joiningDate!)
          : null,
      'is_active': isActive,
    };
  }

  String get formattedJoiningDate {
    if (joiningDate == null) return 'N/A';
    return DateFormat('dd MMM yyyy').format(joiningDate!);
  }

  String get tenureLabel {
    if (joiningDate == null) return 'Tenure unavailable';
    final yearWord = yearsCompleted == 1 ? 'yr' : 'yrs';
    final monthWord = monthsCompleted == 1 ? 'mo' : 'mos';
    if (yearsCompleted == 0 && monthsCompleted == 0) {
      return 'Less than 1 mo';
    }
    if (yearsCompleted == 0) {
      return '$monthsCompleted $monthWord';
    }
    if (monthsCompleted == 0) {
      return '$yearsCompleted $yearWord';
    }
    return '$yearsCompleted $yearWord $monthsCompleted $monthWord';
  }

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  String get formattedSalary {
    if (salary == null) return '—';
    return NumberFormat.currency(symbol: '₹', decimalDigits: 0).format(salary);
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double? _parseDouble(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value.toInt() == 1;
    final str = (value ?? '').toString().trim().toLowerCase();
    return const {'true', 't', '1', 'yes', 'y', 'active', 'enabled'}
        .contains(str);
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    final raw = value.toString().trim();
    if (raw.isEmpty) return null;
    return DateTime.tryParse(raw.length >= 10 ? raw.substring(0, 10) : raw);
  }
}

class EmployeeSummary {
  final int total;
  final int active;
  final int inactive;
  final int seniorActive;

  const EmployeeSummary({
    required this.total,
    required this.active,
    required this.inactive,
    required this.seniorActive,
  });

  factory EmployeeSummary.empty() => const EmployeeSummary(
        total: 0,
        active: 0,
        inactive: 0,
        seniorActive: 0,
      );

  factory EmployeeSummary.fromEmployees(List<Employee> list) {
    var active = 0;
    var inactive = 0;
    var seniorActive = 0;
    for (final emp in list) {
      if (emp.isActive) {
        active++;
      } else {
        inactive++;
      }
      if (emp.isHighlighted) {
        seniorActive++;
      }
    }
    return EmployeeSummary(
      total: list.length,
      active: active,
      inactive: inactive,
      seniorActive: seniorActive,
    );
  }

  factory EmployeeSummary.fromJson(Map<String, dynamic> json) {
    return EmployeeSummary(
      total: (json['total'] as num?)?.toInt() ?? 0,
      active: (json['active'] as num?)?.toInt() ?? 0,
      inactive: (json['inactive'] as num?)?.toInt() ?? 0,
      seniorActive: (json['senior_active'] as num?)?.toInt() ?? 0,
    );
  }
}

class EmployeeListResponse {
  final List<Employee> employees;
  final EmployeeSummary summary;
  final String tableName;

  const EmployeeListResponse({
    required this.employees,
    required this.summary,
    required this.tableName,
  });
}
