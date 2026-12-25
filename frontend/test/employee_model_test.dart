import 'package:employee_management/data/models/employee_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Employee 5-year tenure highlight rule', () {
    final referenceDate = DateTime(2026, 12, 24);

    test('returns true strictly after 5 years', () {
      final joined = DateTime(2021, 12, 23); // 5 yrs + 1 day
      expect(
        Employee.computeOverFiveYears(joined, now: referenceDate),
        isTrue,
      );
    });

    test('returns false on exact 5-year anniversary', () {
      final joined = DateTime(2021, 12, 24); // exactly 5 yrs
      expect(
        Employee.computeOverFiveYears(joined, now: referenceDate),
        isFalse,
      );
    });

    test('returns false for less than 5 years', () {
      final joined = DateTime(2023, 6, 1);
      expect(
        Employee.computeOverFiveYears(joined, now: referenceDate),
        isFalse,
      );
    });

    test('highlights only when active AND > 5 years', () {
      final activeSenior = Employee.fromJson({
        'id': 1,
        'name': 'Arjun Mehta',
        'joining_date': '2019-01-10',
        'is_active': true,
      });
      final inactiveSenior = Employee.fromJson({
        'id': 2,
        'name': 'Meera Sharma',
        'joining_date': '2017-04-12',
        'is_active': false,
      });
      final activeJunior = Employee.fromJson({
        'id': 3,
        'name': 'Sneha Iyer',
        'joining_date': '2024-02-10',
        'is_active': true,
      });

      expect(activeSenior.isHighlighted, isTrue);
      expect(inactiveSenior.isHighlighted, isFalse);
      expect(activeJunior.isHighlighted, isFalse);
    });
  });
}
