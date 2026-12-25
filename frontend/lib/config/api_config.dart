import 'package:flutter/foundation.dart';

/// Resolves the backend API endpoint automatically per platform.
///
/// - Web (Chrome): `http://localhost:8000/api.php`
/// - Android Emulator: `http://10.0.2.2:8000/api.php`
/// - Override at build/run time with:
///   `flutter run --dart-define=API_URL=http://<ip>:8000/api.php`
class ApiConfig {
  static const String _envOverride = String.fromEnvironment('API_URL');

  static String get defaultBaseUrl {
    if (_envOverride.isNotEmpty) {
      return _envOverride;
    }
    if (kIsWeb) {
      return 'http://localhost:8000/api.php';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api.php';
    }
    return 'http://127.0.0.1:8000/api.php';
  }
}
