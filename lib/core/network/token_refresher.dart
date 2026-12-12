import 'package:dio/dio.dart';
import 'package:startup_app/core/network/api_endpoints.dart';
import 'package:startup_app/core/utils/jwt_validator.dart';

class TokenRefreshResult {
  final String accessToken;
  final String? refreshToken;

  const TokenRefreshResult({
    required this.accessToken,
    this.refreshToken,
  });
}

abstract class TokenRefresher {
  Future<TokenRefreshResult?> refresh(String refreshToken);
}

class DioTokenRefresher implements TokenRefresher {
  final Dio _dio;

  DioTokenRefresher({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: ApiEndpoints.resolvedBaseUrl,
                connectTimeout: ApiEndpoints.connectTimeout,
                receiveTimeout: ApiEndpoints.receiveTimeout,
                headers: const {
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
              ),
            );

  @override
  Future<TokenRefreshResult?> refresh(String refreshToken) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.refreshToken,
        data: {'refresh_token': refreshToken},
      );
      final raw = response.data;
      if (raw is Map<String, dynamic>) {
        final data = raw['data'] is Map<String, dynamic>
            ? raw['data'] as Map<String, dynamic>
            : raw;
        final tokens = data['tokens'] is Map<String, dynamic>
            ? data['tokens'] as Map<String, dynamic>
            : data;

        final access = (tokens['access_token'] ?? tokens['accessToken'])
                ?.toString()
                .trim() ??
            '';
        if (!JwtValidator.isValid(access)) {
          return null;
        }

        final nextRefresh =
            (tokens['refresh_token'] ?? tokens['refreshToken'])
                ?.toString()
                .trim();

        return TokenRefreshResult(
          accessToken: access,
          refreshToken:
              (nextRefresh != null && nextRefresh.isNotEmpty) ? nextRefresh : null,
        );
      }
      return null;
    } on DioException {
      return null;
    } catch (_) {
      return null;
    }
  }
}
