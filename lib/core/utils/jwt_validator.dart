import 'dart:convert';

/// Mijoz tomonida JWT formati va muddatini (`exp`) tekshiruvchi yordamchi.
///
/// Eslatma: JWT imzosi mijozda tekshirilmaydi — bu backend vazifasi.
class JwtValidator {
  JwtValidator._();

  static Map<String, dynamic>? decodePayload(String token) {
    final trimmed = token.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    final parts = trimmed.split('.');
    if (parts.length != 3 || parts.any((part) => part.isEmpty)) {
      return null;
    }

    try {
      final normalized = base64Url.normalize(parts[1]);
      final decodedBytes = base64Url.decode(normalized);
      final jsonString = utf8.decode(decodedBytes);
      final decoded = jsonDecode(jsonString);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static bool isValid(String? token, {DateTime? now}) {
    if (token == null) {
      return false;
    }
    final payload = decodePayload(token);
    if (payload == null) {
      return false;
    }

    final exp = payload['exp'];
    if (exp is! num) {
      return false;
    }

    final expiry = DateTime.fromMillisecondsSinceEpoch(
      (exp * 1000).round(),
      isUtc: true,
    );
    final current = (now ?? DateTime.now()).toUtc();
    return expiry.isAfter(current);
  }
}
