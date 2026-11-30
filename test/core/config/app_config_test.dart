import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:startup_app/core/config/app_config.dart';
import 'package:startup_app/core/widgets/configuration_error_app.dart';

void main() {
  group('AppConfigValidator Tests', () {
    test('1. Release rejimda useMock=true bo\'lsa konfiguratsiya xatosi qaytaradi', () {
      final error = AppConfigValidator.validate(
        useMock: true,
        isReleaseMode: true,
        apiBaseUrl: 'https://api.example.com/v1',
      );

      expect(error, isNotNull);
      expect(error, contains('USE_MOCK=true'));
    });

    test('2. Release rejimda useMock=false va https API_BASE_URL bilan ruxsat beradi', () {
      final error = AppConfigValidator.validate(
        useMock: false,
        isReleaseMode: true,
        apiBaseUrl: 'https://api.startup.uz/v1',
      );

      expect(error, isNull);
    });

    test('3. Debug rejimda useMock=true va http localhost ruxsat etiladi', () {
      final error = AppConfigValidator.validate(
        useMock: true,
        isReleaseMode: false,
        apiBaseUrl: 'http://localhost:8080/v1',
      );

      expect(error, isNull);
    });

    test('4. Yaroqsiz API_BASE_URL (bo\'sh, noto\'g\'ri format, release da http) rad etiladi', () {
      expect(
        AppConfigValidator.validateApiBaseUrl('', isReleaseMode: false),
        isNotNull,
      );
      expect(
        AppConfigValidator.validateApiBaseUrl('   ', isReleaseMode: true),
        isNotNull,
      );
      expect(
        AppConfigValidator.validateApiBaseUrl('not-a-url', isReleaseMode: false),
        isNotNull,
      );
      expect(
        AppConfigValidator.validateApiBaseUrl(
          'ftp://api.example.com',
          isReleaseMode: false,
        ),
        isNotNull,
      );
      expect(
        AppConfigValidator.validateApiBaseUrl(
          'http://api.example.com/v1',
          isReleaseMode: true,
        ),
        isNotNull,
      );
    });

    testWidgets('5. ConfigurationErrorApp xavfsiz xato ekranini ko\'rsatadi', (tester) async {
      await tester.pumpWidget(
        const ConfigurationErrorApp(
          message: 'Release rejimda USE_MOCK=true ishlatish taqiqlangan.',
        ),
      );

      expect(find.text('Konfiguratsiya xatosi'), findsOneWidget);
      expect(
        find.text('Release rejimda USE_MOCK=true ishlatish taqiqlangan.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });
  });
}
