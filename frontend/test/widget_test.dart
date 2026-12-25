import 'package:employee_management/data/services/auth_service.dart';
import 'package:employee_management/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  setUp(() {
    Get.reset();
    Get.put<AuthService>(AuthService(), permanent: true);
  });

  testWidgets('App opens on Manager Sign In screen with demo option',
      (tester) async {
    await tester.pumpWidget(const EmployeeManagementApp());
    await tester.pump();

    expect(find.text('Manager Sign In'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Fill Demo'), findsOneWidget);
  });
}
