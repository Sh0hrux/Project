import 'package:startup_app/core/network/api_endpoints.dart';

class AppConfigValidator {
  AppConfigValidator._();

  /// Ilova ishga tushish konfiguratsiyasini tekshiradi.
  static String? validate({
    required bool useMock,
    required bool isReleaseMode,
    String apiBaseUrl = ApiEndpoints.baseUrl,
  }) {
    if (isReleaseMode && useMock) {
      return 'Release rejimda USE_MOCK=true ishlatish taqiqlangan.';
    }

    return validateApiBaseUrl(
      apiBaseUrl,
      isReleaseMode: isReleaseMode,
    );
  }

  /// `API_BASE_URL` qiymatini tekshiradi (bo'sh emas, to'g'ri URL, release'da HTTPS).
  static String? validateApiBaseUrl(
    String rawUrl, {
    required bool isReleaseMode,
  }) {
    final url = rawUrl.trim();
    if (url.isEmpty) {
      return "API_BASE_URL bo'sh bo'lishi mumkin emas.";
    }

    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return "API_BASE_URL to'g'ri URL formatida emas.";
    }

    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') {
      return "API_BASE_URL faqat http yoki https protokolida bo'lishi kerak.";
    }

    if (isReleaseMode && scheme != 'https') {
      return "Release rejimda API_BASE_URL faqat https bo'lishi shart.";
    }

    return null;
  }
}
