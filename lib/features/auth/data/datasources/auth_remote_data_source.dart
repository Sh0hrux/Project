import 'package:dio/dio.dart';
import 'package:startup_app/core/error/exceptions.dart';
import 'package:startup_app/core/network/api_endpoints.dart';
import 'package:startup_app/core/network/dio_client.dart';
import 'package:startup_app/features/auth/data/models/token_pair.dart';
import 'package:startup_app/features/auth/data/models/user_model.dart';

class AuthLoginResponse {
  final UserModel? user;
  final TokenPair tokens;

  const AuthLoginResponse({
    this.user,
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

  Future<String?> sendResetCode({required String email});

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
        'username': email.trim(),
        'password': password,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );

    if (response.data is Map<String, dynamic>) {
      final raw = response.data as Map<String, dynamic>;
      final data = raw['data'] is Map<String, dynamic>
          ? raw['data'] as Map<String, dynamic>
          : raw;
      UserModel? user;
      if (data['user'] is Map<String, dynamic>) {
        user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      } else if (data['id'] != null && data['email'] != null) {
        user = UserModel.fromJson(data);
      }
      return AuthLoginResponse(
        user: user,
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
    final response = await client.get(ApiEndpoints.me);
    if (response.data is Map<String, dynamic>) {
      final raw = response.data as Map<String, dynamic>;
      final data = raw['data'] is Map<String, dynamic>
          ? raw['data'] as Map<String, dynamic>
          : raw;
      final userJson = data['user'] is Map<String, dynamic>
          ? data['user'] as Map<String, dynamic>
          : data;
      return UserModel.fromJson(userJson);
    }
    return null;
  }

  @override
  Future<String?> sendResetCode({required String email}) async {
    final response = await client.post(
      ApiEndpoints.forgotPassword,
      data: {
        'email': email.trim(),
        'locale': 'uz',
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      final token = data['reset_token']?.toString().trim();
      if (token != null && token.isNotEmpty) {
        return token;
      }
    }
    return null;
  }

  @override
  Future<void> verifyCode({required String email, required String code}) async {
    final trimmed = code.trim();
    if (trimmed.length < 10 || trimmed.length > 256) {
      throw const ServerException(
        message: 'Tiklash tokeni yaroqsiz',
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
    await client.post(
      ApiEndpoints.resetPassword,
      data: {
        'token': code.trim(),
        'password': newPassword,
        'confirm': newPassword,
      },
    );
  }
}
