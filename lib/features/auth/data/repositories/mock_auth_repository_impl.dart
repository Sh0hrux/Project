import 'package:startup_app/core/error/failures.dart';
import 'package:startup_app/core/storage/organization_storage.dart';
import 'package:startup_app/core/storage/token_storage.dart';
import 'package:startup_app/core/utils/jwt_validator.dart';
import 'package:startup_app/features/auth/data/datasources/mock_jwt_helper.dart';
import 'package:startup_app/features/auth/domain/entities/user_entity.dart';
import 'package:startup_app/features/auth/domain/repositories/auth_repository.dart';

class MockAuthRepositoryImpl implements AuthRepository {
  final TokenStorage? tokenStorage;
  final OrganizationStorage? organizationStorage;
  UserEntity? _currentUser;

  MockAuthRepositoryImpl({
    this.tokenStorage,
    this.organizationStorage,
  });

  @override
  Future<UserEntity> login({
    required String email,
    required String password,
  }) async {
    if (email.trim().toLowerCase() == 'error@test.com') {
      throw const ServerFailure(
        message: 'Serverda xatolik yuz berdi. Iltimos keyinroq qayta urining.',
        statusCode: 500,
      );
    }

    _currentUser = UserEntity(
      id: 'mock_user_1',
      email: email,
      name: email.split('@').first,
    );

    await tokenStorage?.saveTokens(
      MockJwtHelper.createToken(subject: 'mock_user_1'),
      MockJwtHelper.createToken(
        subject: 'mock_user_1',
        expiresIn: const Duration(days: 7),
      ),
    );

    return _currentUser!;
  }

  @override
  Future<void> logout() async {
    _currentUser = null;
    await tokenStorage?.clear();
    await organizationStorage?.clear();
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    final accessToken = await tokenStorage?.getAccessToken();
    if (JwtValidator.isValid(accessToken)) {
      _currentUser ??= const UserEntity(
        id: 'mock_user_1',
        email: 'user@startup.uz',
        name: 'user',
      );
      return _currentUser;
    }

    final refreshToken = await tokenStorage?.getRefreshToken();
    if (refreshToken != null && JwtValidator.isValid(refreshToken)) {
      await tokenStorage?.saveTokens(
        MockJwtHelper.createToken(subject: 'mock_user_1'),
        refreshToken,
      );
      _currentUser ??= const UserEntity(
        id: 'mock_user_1',
        email: 'user@startup.uz',
        name: 'user',
      );
      return _currentUser;
    }

    _currentUser = null;
    await tokenStorage?.clear();
    await organizationStorage?.clear();
    return null;
  }

  @override
  Future<String?> sendResetCode({required String email}) async {
    if (email.trim().toLowerCase() == 'error@test.com') {
      throw const ServerFailure(
        message: 'Tarmoq yoki server xatosi. Token yuborilmadi.',
        statusCode: 500,
      );
    }
    return null;
  }

  @override
  Future<void> verifyCode({required String email, required String code}) async {
    final trimmed = code.trim();
    if (trimmed.length < 10 || trimmed == 'invalid_token') {
      throw const ServerFailure(
        message: 'Tiklash tokeni yaroqsiz yoki muddati o\'tgan',
        statusCode: 400,
      );
    }
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    if (email.trim().toLowerCase() == 'error@test.com') {
      throw const ServerFailure(
        message: 'Parolni yangilashda server xatoligi yuz berdi.',
        statusCode: 500,
      );
    }
  }
}
