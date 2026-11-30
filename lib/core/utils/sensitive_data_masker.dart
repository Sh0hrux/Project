/// Loglarda maxfiy va shaxsiy ma'lumotlarni maskalash uchun yagona markaz.
class SensitiveDataMasker {
  SensitiveDataMasker._();

  static const String mask = '***';

  /// Barcha maxfiy va shaxsiy maydon kalitlari ro'yxati (kichik harflarda).
  static const List<String> sensitiveKeys = [
    'password',
    'new_password',
    'confirm_password',
    'token',
    'access_token',
    'refresh_token',
    'refresh',
    'secret',
    'authorization',
    'cookie',
    'set-cookie',
    'email',
    'code',
    'otp',
    'pin',
    'phone',
    'name',
    'full_name',
    'first_name',
    'last_name',
  ];

  static final RegExp _emailPattern = RegExp(
    r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}',
  );

  static final RegExp _bearerPattern = RegExp(
    r'Bearer\s+[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );

  static final RegExp _jwtPattern = RegExp(
    r'\beyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]*',
  );

  static bool isSensitiveKey(String key) {
    final normalized = key.trim().toLowerCase();
    for (final sensitive in sensitiveKeys) {
      if (normalized == sensitive || normalized.contains(sensitive)) {
        return true;
      }
    }
    if (normalized.contains('accesstoken') ||
        normalized.contains('refreshtoken') ||
        normalized.contains('newpassword') ||
        normalized.contains('fullname')) {
      return true;
    }
    return false;
  }

  static dynamic maskValue(dynamic data) {
    if (data is Map) {
      return maskMap(data);
    }
    if (data is List) {
      return data.map(maskValue).toList();
    }
    if (data is String) {
      return maskText(data);
    }
    return data;
  }

  static Map<dynamic, dynamic> maskMap(Map<dynamic, dynamic> map) {
    final result = <dynamic, dynamic>{};
    for (final entry in map.entries) {
      final keyStr = entry.key.toString();
      if (isSensitiveKey(keyStr)) {
        result[entry.key] = mask;
      } else {
        result[entry.key] = maskValue(entry.value);
      }
    }
    return result;
  }

  static String maskText(String text) {
    var masked = text.replaceAll(_bearerPattern, 'Bearer $mask');
    masked = masked.replaceAll(_jwtPattern, mask);
    masked = masked.replaceAll(_emailPattern, mask);
    return masked;
  }
}
