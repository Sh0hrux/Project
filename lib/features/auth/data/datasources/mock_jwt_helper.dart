import 'dart:convert';

/// Faqat mock rejim va testlar uchun JWT shaklidagi soxta token yasaydi.
/// Haqiqiy API rejimida ishlatilmaydi.
class MockJwtHelper {
  MockJwtHelper._();

  static String createToken({
    String subject = 'mock_user_1',
    Duration expiresIn = const Duration(hours: 1),
    DateTime? now,
  }) {
    final current = (now ?? DateTime.now()).toUtc();
    final exp = current.add(expiresIn).millisecondsSinceEpoch ~/ 1000;
    final iat = current.millisecondsSinceEpoch ~/ 1000;

    final header = _encode({'alg': 'HS256', 'typ': 'JWT'});
    final payload = _encode({
      'sub': subject,
      'iat': iat,
      'exp': exp,
    });

    return '$header.$payload.mock_signature';
  }

  static String _encode(Map<String, dynamic> data) {
    final bytes = utf8.encode(jsonEncode(data));
    return base64Url.encode(bytes).replaceAll('=', '');
  }
}
