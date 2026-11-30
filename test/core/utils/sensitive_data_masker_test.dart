import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:startup_app/core/bloc/app_bloc_observer.dart';
import 'package:startup_app/core/network/auth_interceptor.dart';
import 'package:startup_app/core/network/dio_client.dart';
import 'package:startup_app/core/network/logging_interceptor.dart';
import 'package:startup_app/core/network/mock_token_refresher.dart';
import 'package:startup_app/core/storage/token_storage.dart';
import 'package:startup_app/core/utils/sensitive_data_masker.dart';
import 'package:startup_app/features/auth/domain/entities/user_entity.dart';
import 'package:startup_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:startup_app/features/auth/presentation/bloc/forgot_password_bloc.dart';
import 'package:startup_app/features/profile/domain/entities/user_profile.dart';
import 'package:startup_app/features/profile/presentation/bloc/profile_bloc.dart';

class _DummyTokenStorage implements TokenStorage {
  @override
  Future<void> clear() async {}

  @override
  Future<String?> getAccessToken() async => null;

  @override
  Future<String?> getRefreshToken() async => null;

  @override
  Future<void> saveTokens(String accessToken, String refreshToken) async {}
}

void main() {
  group('SensitiveDataMasker & Production Logging Tests', () {
    test('1. Barcha maxfiy va shaxsiy kalitlar rekursiv *** ga maskalanadi', () {
      final input = <String, dynamic>{
        'id': 'user_1',
        'status': 'ok',
        'email': 'ali@startup.uz',
        'code': '123456',
        'otp': '654321',
        'pin': '9999',
        'password': 'secret_password',
        'new_password': 'new_secret_password',
        'confirm_password': 'new_secret_password',
        'token': 'tok_123',
        'access_token': 'acc_123',
        'refresh_token': 'ref_123',
        'refresh': 'ref_456',
        'secret': 'my_secret',
        'Authorization': 'Bearer abc.def.ghi',
        'Cookie': 'session=xyz',
        'Set-Cookie': 'session=xyz; HttpOnly',
        'name': 'Ali Valiyev',
        'full_name': 'Ali Valiyev',
        'phone': '+998901234567',
        'nested': {
          'email': 'nested@startup.uz',
          'user': [
            {'name': 'Nested Name', 'phone': '+998909998877', 'id': '2'},
          ],
        },
      };

      final masked = SensitiveDataMasker.maskMap(input);

      expect(masked['id'], 'user_1');
      expect(masked['status'], 'ok');
      for (final key in [
        'email',
        'code',
        'otp',
        'pin',
        'password',
        'new_password',
        'confirm_password',
        'token',
        'access_token',
        'refresh_token',
        'refresh',
        'secret',
        'Authorization',
        'Cookie',
        'Set-Cookie',
        'name',
        'full_name',
        'phone',
      ]) {
        expect(masked[key], SensitiveDataMasker.mask, reason: '$key maskalanmadi');
      }

      final nested = masked['nested'] as Map;
      expect(nested['email'], SensitiveDataMasker.mask);
      final nestedList = nested['user'] as List;
      final nestedUser = nestedList.first as Map;
      expect(nestedUser['name'], SensitiveDataMasker.mask);
      expect(nestedUser['phone'], SensitiveDataMasker.mask);
      expect(nestedUser['id'], '2');
    });

    test('2. maskText email, Bearer va JWT matnlarini maskalaydi', () {
      const raw =
          'User user@startup.uz failed with Bearer abcdef123 and eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.sig';
      final masked = SensitiveDataMasker.maskText(raw);

      expect(masked, isNot(contains('user@startup.uz')));
      expect(masked, isNot(contains('abcdef123')));
      expect(masked, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
      expect(masked, contains('Bearer ***'));
    });

    test('3. Event, State va Entity toString() da email, kod, parol va ism chiqmaydi', () {
      const user = UserEntity(
        id: 'u1',
        email: 'secret@startup.uz',
        name: 'Shohrux',
      );
      const profile = UserProfile(
        id: 'u1',
        name: 'Shohrux',
        email: 'secret@startup.uz',
      );
      const loginEvent = LoginRequestedEvent(
        email: 'secret@startup.uz',
        password: 'myPassword123',
      );
      const sendEvent = SendResetCodeEvent(email: 'secret@startup.uz');
      const verifyEvent = VerifyResetCodeEvent(code: '123456');
      const resetEvent = ResetPasswordSubmittedEvent(newPassword: 'newPass123');
      const forgotState = ForgotPasswordState(
        step: ForgotPasswordStep.resetPassword,
        status: ForgotPasswordStatus.success,
        email: 'secret@startup.uz',
        code: '123456',
      );
      const updateProfileEvent = UpdateProfileEvent(name: 'Shohrux');

      final outputs = [
        user.toString(),
        profile.toString(),
        loginEvent.toString(),
        AuthState(status: AuthStatus.authenticated, user: user).toString(),
        sendEvent.toString(),
        verifyEvent.toString(),
        resetEvent.toString(),
        forgotState.toString(),
        updateProfileEvent.toString(),
      ];

      for (final out in outputs) {
        expect(out, isNot(contains('secret@startup.uz')));
        expect(out, isNot(contains('myPassword123')));
        expect(out, isNot(contains('123456')));
        expect(out, isNot(contains('newPass123')));
        expect(out, isNot(contains('Shohrux')));
      }
    });

    test('4. Release rejimda LoggingInterceptor va AppBlocObserver qo\'shilmaydi', () {
      final authInterceptor = AuthInterceptor(
        tokenStorage: _DummyTokenStorage(),
        tokenRefresher: MockTokenRefresher(),
      );

      final releaseInterceptors = buildDioInterceptors(
        authInterceptor: authInterceptor,
        isReleaseMode: true,
      );
      expect(releaseInterceptors.whereType<LoggingInterceptor>(), isEmpty);
      expect(releaseInterceptors.whereType<AuthInterceptor>(), hasLength(1));

      final debugInterceptors = buildDioInterceptors(
        authInterceptor: authInterceptor,
        isReleaseMode: false,
      );
      expect(debugInterceptors.whereType<LoggingInterceptor>(), hasLength(1));

      final releaseClient = DioClient(
        dio: Dio(),
        tokenStorage: _DummyTokenStorage(),
        tokenRefresher: MockTokenRefresher(),
        isReleaseMode: true,
      );
      expect(releaseClient.dio.interceptors.whereType<LoggingInterceptor>(), isEmpty);
      expect(releaseClient.loggingInterceptor, isNull);

      expect(buildAppBlocObserver(isReleaseMode: true), isNull);
      expect(buildAppBlocObserver(isReleaseMode: false), isA<AppBlocObserver>());
    });
  });
}
