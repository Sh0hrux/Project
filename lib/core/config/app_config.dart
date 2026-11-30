class AppConfigValidator {
  AppConfigValidator._();

  /// Ilova ishga tushish konfiguratsiyasini tekshiradi.
  static String? validate({
    required bool useMock,
    required bool isReleaseMode,
  }) {
    if (isReleaseMode && useMock) {
      return 'Release rejimda USE_MOCK=true ishlatish taqiqlangan.';
    }
    return null;
  }
}
