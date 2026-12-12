import 'package:flutter/foundation.dart';

class ApiEndpoints {
  ApiEndpoints._();

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: kReleaseMode
        ? 'https://api.aiops.uz/api/v1'
        : 'http://10.0.2.2:8000/api/v1',
  );

  /// Platformaga mos haqiqiy API manzili (`--dart-define=API_BASE_URL=...` berilmasa,
  /// debug rejimda Android emulyatorda `10.0.2.2:8000`, boshqa platformalarda `127.0.0.1:8000`).
  static String get resolvedBaseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl;
    }
    if (kReleaseMode) {
      return baseUrl;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://127.0.0.1:8000/api/v1';
  }

  // Auth endpoints (ABUBAKR12u/CRM FastAPI /api/v1)
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String refreshToken = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String switchOrganization = '/auth/switch-organization';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';

  // Profile endpoints
  static const String profile = '/auth/me';
  static const String updateProfile = '/profile/';

  // Organization endpoints
  static const String organizations = '/organizations/';
  static const String currentOrganization = '/organizations/current';

  // Tasks endpoints
  static const String tasks = '/tasks/';
  static String taskStatus(String id) => '/tasks/$id/status';

  // Request timeouts
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);
}
