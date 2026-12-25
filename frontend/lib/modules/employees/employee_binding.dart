import 'package:get/get.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/employee_api_service.dart';
import 'employee_controller.dart';

class EmployeeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<EmployeeApiService>(
      () => EmployeeApiService(Get.find<AuthService>()),
      fenix: true,
    );
    Get.lazyPut<EmployeeController>(
      () => EmployeeController(
        Get.find<EmployeeApiService>(),
        Get.find<AuthService>(),
      ),
    );
  }
}
