import 'package:startup_app/core/error/error_handler.dart';
import 'package:startup_app/core/error/failures.dart';
import 'package:startup_app/core/network/token_refresher.dart';
import 'package:startup_app/core/storage/organization_storage.dart';
import 'package:startup_app/core/storage/token_storage.dart';
import 'package:startup_app/core/utils/jwt_validator.dart';
import 'package:startup_app/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:startup_app/features/auth/domain/entities/user_entity.dart';
import 'package:startup_app/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final TokenStorage? tokenStorage;
  final OrganizationStorage? organizationStorage;
  final TokenRefresher? tokenRefresher;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    this.tokenStorage,
    this.organizationStorage,
    this.tokenRefresher,
  });

  @override
  Future<UserEntity> login({
    required String email,
    required String password,
  }) async {
    try {
      final result = await remoteDataSource.login(
        email: email,
        password: password,
      );
      if (!JwtValidator.isValid(result.tokens.accessToken) ||
          result.tokens.refreshToken.isEmpty) {
        throw const InvalidTokenFailure();
      }
      await tokenStorage?.saveTokens(
        result.tokens.accessToken,
        result.tokens.refreshToken,
      );

      if (result.user != null && result.user!.id.isNotEmpty) {
        return result.user!;
      }

      try {
        final currentUser = await remoteDataSource.getCurrentUser();
        if (currentUser == null || currentUser.id.isEmpty) {
          await _clearSession();
          throw const ServerFailure(
            message: "Foydalanuvchi ma'lumotlarini olishda xatolik yuz berdi",
          );
        }
        return currentUser;
      } catch (e) {
        await _clearSession();
        rethrow;
      }
    } catch (e) {
      throw ErrorHandler.handleException(e);
    }
  }

  @override
  Future<void> logout() async {
    try {
      await remoteDataSource.logout();
    } catch (e) {
      throw ErrorHandler.handleException(e);
    } finally {
      await tokenStorage?.clear();
      await organizationStorage?.clear();
    }
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    try {
      if (tokenStorage != null) {
        final accessToken = await tokenStorage!.getAccessToken();
        if (!JwtValidator.isValid(accessToken)) {
          final refreshToken = await tokenStorage!.getRefreshToken();
          if (refreshToken == null ||
              refreshToken.isEmpty ||
              tokenRefresher == null) {
            await _clearSession();
            return null;
          }

          final refreshResult = await tokenRefresher!.refresh(refreshToken);
          if (refreshResult == null ||
              !JwtValidator.isValid(refreshResult.accessToken)) {
            await _clearSession();
            return null;
          }

          final nextRefreshToken = (refreshResult.refreshToken != null &&
                  refreshResult.refreshToken!.isNotEmpty)
              ? refreshResult.refreshToken!
              : refreshToken;
          await tokenStorage!.saveTokens(
            refreshResult.accessToken,
            nextRefreshToken,
          );
        }
      }

      return await remoteDataSource.getCurrentUser();
    } catch (_) {
      await _clearSession();
      return null;
    }
  }

  Future<void> _clearSession() async {
    await tokenStorage?.clear();
    await organizationStorage?.clear();
  }

  @override
  Future<String?> sendResetCode({required String email}) async {
    try {
      return await remoteDataSource.sendResetCode(email: email);
    } catch (e) {
      throw ErrorHandler.handleException(e);
    }
  }

  @override
  Future<void> verifyCode({required String email, required String code}) async {
    try {
      await remoteDataSource.verifyCode(email: email, code: code);
    } catch (e) {
      throw ErrorHandler.handleException(e);
    }
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      await remoteDataSource.resetPassword(
        email: email,
        code: code,
        newPassword: newPassword,
      );
    } catch (e) {
      throw ErrorHandler.handleException(e);
    }
  }
}
