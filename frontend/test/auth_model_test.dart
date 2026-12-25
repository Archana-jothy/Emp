import 'package:employee_management/data/models/manager_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Manager.fromJson parses profile and computes initials', () {
    final manager = Manager.fromJson({
      'id': 1,
      'name': 'Arjun Manager',
      'email': 'manager@company.com',
      'role': 'HR Manager',
    });

    expect(manager.id, 1);
    expect(manager.name, 'Arjun Manager');
    expect(manager.email, 'manager@company.com');
    expect(manager.role, 'HR Manager');
    expect(manager.initials, 'AM');
  });
}
