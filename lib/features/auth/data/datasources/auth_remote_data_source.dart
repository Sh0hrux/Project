import 'package:startup_app/core/error/exceptions.dart';
import 'package:startup_app/core/network/api_endpoints.dart';
import 'package:startup_app/core/network/dio_client.dart';
import 'package:startup_app/features/auth/data/models/token_pair.dart';
import 'package:startup_app/features/auth/data/models/user_model.dart';

class AuthLoginResponse {
  final UserModel user;
  final TokenPair tokens;

  const AuthLoginResponse({
    required this.user,
    required this.tokens,
  });
}

abstract class AuthRemoteDataSource {
  Future<AuthLoginResponse> login({
    required String email,
    required String password,
  });

  Future<void> logout();

  Future<UserModel?> getCurrentUser();

  Future<void> sendResetCode({required String email});

  Future<void> verifyCode({required String email, required String code});

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final DioClient client;

  AuthRemoteDataSourceImpl({required this.client});

  @override
  Future<AuthLoginResponse> login({
    required String email,
    required String password,
  }) async {
    final response = await client.post(
      ApiEndpoints.login,
      data: {
        'email': email,
        'password': password,
      },
    );

    if (response.data is Map<String, dynamic>) {
      final raw = response.data as Map<String, dynamic>;
      final data = raw['data'] is Map<String, dynamic>
          ? raw['data'] as Map<String, dynamic>
          : raw;
      final userJson = data['user'] is Map<String, dynamic>
          ? data['user'] as Map<String, dynamic>
          : data;
      return AuthLoginResponse(
        user: UserModel.fromJson(userJson),
        tokens: TokenPair.fromJson(raw),
      );
    }
    throw const ServerException(
      message: "Login javobi noto'g'ri formatda",
    );
  }

  @override
  Future<void> logout() async {
    await client.post(ApiEndpoints.logout);
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final response = await client.get(ApiEndpoints.profile);
    if (response.data is Map<String, dynamic>) {
      final raw = response.data as Map<String, dynamic>;
      final data = raw['data'] is Map<String, dynamic>
          ? raw['data'] as Map<String, dynamic>
          : raw;
      return UserModel.fromJson(data);
    }
    return null;
  }

  @override
  Future<void> sendResetCode({required String email}) async {
    await client.post(
      ApiEndpoints.forgotPassword,
      data: {'email': email},
    );
  }

  @override
  Future<void> verifyCode({required String email, required String code}) async {
    await client.post(
      ApiEndpoints.verifyCode,
      data: {'email': email, 'code': code},
    );
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await client.post(
      ApiEndpoints.resetPassword,
      data: {
        'email': email,
        'code': code,
        'new_password': newPassword,
      },
    );
  }
}
