// Match get 4.7.3's package:flutter/material.dart Form and TextEditingController context.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes/app_routes.dart';
import '../../data/services/auth_service.dart';

class LoginController extends GetxController {
  LoginController(this._auth);

  static const String demoEmail = 'manager@company.com';
  static const String demoPassword = 'password123';

  final AuthService _auth;

  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  final RxBool isPasswordVisible = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxString errorMessage = ''.obs;

  String get currentApiUrl => _auth.baseUrl.value;

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }

  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  void fillDemoCredentials() {
    emailController.text = demoEmail;
    passwordController.text = demoPassword;
    errorMessage.value = '';
  }

  void setApiUrl(String url) {
    _auth.setBaseUrl(url);
  }

  Future<String> testConnection() => _auth.testConnection();

  Future<void> signIn() async {
    errorMessage.value = '';
    if (!(formKey.currentState?.validate() ?? false)) return;

    isSubmitting.value = true;
    try {
      await _auth.login(
        email: emailController.text,
        password: passwordController.text,
      );
      Get.offAllNamed(AppRoutes.employees);
    } on AuthException catch (e) {
      errorMessage.value = e.message;
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isSubmitting.value = false;
    }
  }
}
