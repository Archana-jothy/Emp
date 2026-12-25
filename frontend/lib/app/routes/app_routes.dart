import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../../data/services/auth_service.dart';
import '../../modules/auth/login_binding.dart';
import '../../modules/auth/login_view.dart';
import '../../modules/employees/employee_binding.dart';
import '../../modules/employees/employee_list_view.dart';

class AuthMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final auth = Get.find<AuthService>();
    if (!auth.isAuthenticated) {
      return const RouteSettings(name: AppRoutes.login);
    }
    return null;
  }
}

class AppRoutes {
  static const String login = '/login';
  static const String employees = '/';

  static final List<GetPage<dynamic>> pages = [
    GetPage(
      name: login,
      page: () => const LoginView(),
      binding: LoginBinding(),
    ),
    GetPage(
      name: employees,
      page: () => const EmployeeListView(),
      binding: EmployeeBinding(),
      middlewares: [AuthMiddleware()],
    ),
  ];
}
