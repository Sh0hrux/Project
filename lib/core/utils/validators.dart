class Validators {
  Validators._();

  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9.!#$%&’*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+$',
  );

  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email kiriting';
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return 'Yaroqli email kiriting';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Parol kiriting';
    }
    if (value.length < 6) {
      return 'Parol kamida 6 belgidan iborat bo\'lishi kerak';
    }
    return null;
  }

  static String? validateStrongPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Parol kiriting';
    }
    if (value.length < 8 || value.length > 128) {
      return 'Parol kamida 8 belgidan iborat bo\'lishi kerak';
    }
    final hasLower = RegExp(r'[a-z]').hasMatch(value);
    final hasUpper = RegExp(r'[A-Z]').hasMatch(value);
    final hasDigit = RegExp(r'\d').hasMatch(value);
    if (!hasLower || !hasUpper || !hasDigit) {
      return 'Parolda katta harf, kichik harf va raqam bo\'lishi kerak';
    }
    return null;
  }

  static String? validateResetCode(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Tiklash tokenini kiriting';
    }
    final trimmed = value.trim();
    if (trimmed.length < 10 || trimmed.length > 256) {
      return 'Token kamida 10 ta belgidan iborat bo\'lishi kerak';
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.trim().isEmpty) {
      return 'Parolni tasdiqlang';
    }
    if (value != password) {
      return 'Parollar mos kelmadi';
    }
    return null;
  }
}
