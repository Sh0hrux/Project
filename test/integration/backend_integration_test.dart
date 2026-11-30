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
    'Haqiqiy backend oqimi: login, tashkilotlar, profil, logout',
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

      // 1. Login
      final user = await authRepo.login(
        email: _testEmail,
        password: _testPassword,
      );
      expect(user.email, isNotEmpty);
      expect(JwtValidator.isValid(await tokenStorage.getAccessToken()), isTrue);

      // 2. Tashkilotlar ro'yxati va tanlash
      final orgs = await orgRepo.getOrganizations();
      expect(orgs, isNotEmpty);
      await orgStorage.saveOrganizationId(orgs.first.id);
      expect(await orgStorage.getOrganizationId(), orgs.first.id);

      // 3. Profil olish
      final profile = await profileRepo.getProfile();
      expect(profile.id, isNotEmpty);
      expect(profile.email, isNotEmpty);

      // 4. Logout
      await authRepo.logout();
      expect(await tokenStorage.getAccessToken(), isNull);
      expect(await tokenStorage.getRefreshToken(), isNull);
      expect(await orgStorage.getOrganizationId(), isNull);
    },
    skip: !hasCredentials
        ? 'API_BASE_URL, TEST_EMAIL va TEST_PASSWORD dart-define qiymatlari berilmagan.'
        : false,
  );
}
