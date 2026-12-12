@Tags(['backend'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:startup_app/core/config/app_config.dart';
import 'package:startup_app/core/network/dio_client.dart';
import 'package:startup_app/core/network/session_manager.dart';
import 'package:startup_app/core/storage/organization_storage.dart';
import 'package:startup_app/core/storage/token_storage.dart';
import 'package:startup_app/core/utils/jwt_validator.dart';
import 'package:startup_app/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:startup_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:startup_app/features/organization/data/datasources/organization_remote_data_source.dart';
import 'package:startup_app/features/organization/data/repositories/organization_repository_impl.dart';
import 'package:startup_app/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:startup_app/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:startup_app/features/tasks/data/datasources/task_remote_data_source.dart';
import 'package:startup_app/features/tasks/data/repositories/task_repository_impl.dart';

const String _apiBaseUrl = String.fromEnvironment('API_BASE_URL');
const String _testEmail = String.fromEnvironment('TEST_EMAIL');
const String _testPassword = String.fromEnvironment('TEST_PASSWORD');

class _MemoryTokenStorage implements TokenStorage {
  String? _accessToken;
  String? _refreshToken;

  @override
  Future<void> clear() async {
    _accessToken = null;
    _refreshToken = null;
  }

  @override
  Future<String?> getAccessToken() async => _accessToken;

  @override
  Future<String?> getRefreshToken() async => _refreshToken;

  @override
  Future<void> saveTokens(String accessToken, String refreshToken) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
  }
}

class _MemoryOrganizationStorage implements OrganizationStorage {
  String? _orgId;

  @override
  Future<void> clear() async => _orgId = null;

  @override
  Future<String?> getOrganizationId() async => _orgId;

  @override
  Future<void> saveOrganizationId(String organizationId) async =>
      _orgId = organizationId;
}

void main() {
  final hasCredentials = _apiBaseUrl.isNotEmpty &&
      _testEmail.isNotEmpty &&
      _testPassword.isNotEmpty;

  test(
    'Haqiqiy backend oqimi: login, tashkilotlar, switch, profil, vazifalar, refresh, logout',
    () async {
      expect(
        AppConfigValidator.validateApiBaseUrl(
          _apiBaseUrl,
          isReleaseMode: false,
        ),
        isNull,
      );

      final tokenStorage = _MemoryTokenStorage();
      final orgStorage = _MemoryOrganizationStorage();
      final sessionManager = SessionManager();

      final dioClient = DioClient(
        tokenStorage: tokenStorage,
        organizationStorage: orgStorage,
        sessionManager: sessionManager,
      );

      final authRepo = AuthRepositoryImpl(
        remoteDataSource: AuthRemoteDataSourceImpl(client: dioClient),
        tokenStorage: tokenStorage,
        organizationStorage: orgStorage,
        tokenRefresher: dioClient.authInterceptor.tokenRefresher,
      );
      final orgRepo = OrganizationRepositoryImpl(
        remoteDataSource: OrganizationRemoteDataSourceImpl(client: dioClient),
      );
      final profileRepo = ProfileRepositoryImpl(
        remoteDataSource: ProfileRemoteDataSourceImpl(client: dioClient),
      );
      final taskRepo = TaskRepositoryImpl(
        remoteDataSource: TaskRemoteDataSourceImpl(client: dioClient),
      );

      // 1. Login (OAuth2 form -> TokenResponse -> GET /auth/me)
      final user = await authRepo.login(
        email: _testEmail,
        password: _testPassword,
      );
      expect(user.email, isNotEmpty);
      expect(JwtValidator.isValid(await tokenStorage.getAccessToken()), isTrue);
      final initialRefresh = await tokenStorage.getRefreshToken();
      expect(initialRefresh, isNotNull);

      // 2. Tashkilotlar ro'yxati va switch-organization
      final orgs = await orgRepo.getOrganizations();
      expect(orgs, isNotEmpty);
      final switched = await orgRepo.switchOrganization(orgs.first.id);
      expect(switched.id, orgs.first.id);
      await orgStorage.saveOrganizationId(switched.id);
      expect(await orgStorage.getOrganizationId(), switched.id);

      // 3. Profil olish (GET /auth/me)
      final profile = await profileRepo.getProfile();
      expect(profile.id, isNotEmpty);
      expect(profile.email, isNotEmpty);

      // 4. Vazifalar ro'yxati (GET /tasks/)
      final tasks = await taskRepo.getTasks();
      expect(tasks, isA<List>());

      // 5. Parolni tiklash so'rovi (POST /auth/forgot-password — parolni o'zgartirmasdan)
      final resetToken = await authRepo.sendResetCode(email: _testEmail);
      if (resetToken != null) {
        expect(resetToken.length, greaterThanOrEqualTo(10));
        await authRepo.verifyCode(email: _testEmail, code: resetToken);
      }

      // 6. Refresh token rotation
      final refreshed =
          await dioClient.authInterceptor.tokenRefresher.refresh(initialRefresh!);
      expect(refreshed, isNotNull);
      expect(JwtValidator.isValid(refreshed!.accessToken), isTrue);
      await tokenStorage.saveTokens(
        refreshed.accessToken,
        refreshed.refreshToken ?? initialRefresh,
      );

      // 7. Logout va sessiya darhol yopilganini tekshirish
      final accessBeforeLogout = await tokenStorage.getAccessToken();
      await authRepo.logout();
      expect(await tokenStorage.getAccessToken(), isNull);
      expect(await tokenStorage.getRefreshToken(), isNull);
      expect(await orgStorage.getOrganizationId(), isNull);

      // Revoke bo'lgan eski token bilan GET /auth/me endi null qaytarishi shart
      await tokenStorage.saveTokens(accessBeforeLogout!, '');
      final afterLogoutUser = await authRepo.getCurrentUser();
      expect(afterLogoutUser, isNull);
    },
    skip: !hasCredentials
        ? 'API_BASE_URL, TEST_EMAIL va TEST_PASSWORD dart-define qiymatlari berilmagan.'
        : false,
  );
}
