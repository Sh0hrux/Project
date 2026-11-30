import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:startup_app/core/network/api_endpoints.dart';
import 'package:startup_app/core/network/session_manager.dart';
import 'package:startup_app/core/network/token_refresher.dart';
import 'package:startup_app/core/storage/organization_storage.dart';
import 'package:startup_app/core/storage/token_storage.dart';
import 'package:startup_app/core/utils/jwt_validator.dart';

class AuthInterceptor extends Interceptor {
  static const String orgIdExtraKey = '_requestOrganizationId';
  static const String epochExtraKey = '_requestSessionEpoch';
  static const String retriedExtraKey = 'retried';

  final TokenStorage tokenStorage;
  final TokenRefresher tokenRefresher;
  final OrganizationStorage? organizationStorage;
  final SessionManager? sessionManager;
  final VoidCallback? onUnauthorized;
  final VoidCallback? onOrganizationAccessDenied;
  Dio? dio;

  Completer<String?>? _refreshCompleter;

  AuthInterceptor({
    required this.tokenStorage,
    required this.tokenRefresher,
    this.organizationStorage,
    this.sessionManager,
    this.onUnauthorized,
    this.onOrganizationAccessDenied,
    this.dio,
  });

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (sessionManager != null && !options.extra.containsKey(epochExtraKey)) {
      options.extra[epochExtraKey] = sessionManager!.epoch;
    }
    options.cancelToken ??= sessionManager?.currentCancelToken;

    final token = await tokenStorage.getAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    if (options.extra[retriedExtraKey] == true) {
      final savedOrgId = options.extra[orgIdExtraKey] as String?;
      if (savedOrgId != null && savedOrgId.isNotEmpty) {
        options.headers['X-Organization-Id'] = savedOrgId;
      } else {
        options.headers.remove('X-Organization-Id');
      }
    } else {
      final orgId = await organizationStorage?.getOrganizationId();
      options.extra[orgIdExtraKey] = orgId;
      if (orgId != null && orgId.isNotEmpty) {
        options.headers['X-Organization-Id'] = orgId;
      }
    }

    super.onRequest(options, handler);
  }

  @override
  Future<void> onResponse(
    Response response,
    ResponseInterceptorHandler handler,
  ) async {
    final reqEpoch = response.requestOptions.extra[epochExtraKey] as int?;
    if (sessionManager != null &&
        reqEpoch != null &&
        reqEpoch != sessionManager!.epoch) {
      return handler.reject(
        DioException(
          requestOptions: response.requestOptions,
          type: DioExceptionType.cancel,
          message: "Sessiya o'zgargani sababli javob tashlab yuborildi",
        ),
      );
    }

    final reqOrgId = response.requestOptions.extra[orgIdExtraKey] as String?;
    if (reqOrgId != null) {
      final currentOrgId = await organizationStorage?.getOrganizationId();
      if (currentOrgId != reqOrgId) {
        return handler.reject(
          DioException(
            requestOptions: response.requestOptions,
            type: DioExceptionType.cancel,
            message: "Tashkilot almashtirilgani sababli javob tashlab yuborildi",
          ),
        );
      }
    }

    super.onResponse(response, handler);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final reqOrgId = err.requestOptions.extra[orgIdExtraKey] as String?;
    final reqEpoch = err.requestOptions.extra[epochExtraKey] as int?;

    if ((statusCode == 403 || statusCode == 404) &&
        reqOrgId != null &&
        reqOrgId.isNotEmpty) {
      await organizationStorage?.clear();
      sessionManager?.bumpEpoch();
      onOrganizationAccessDenied?.call();
      return handler.next(err);
    }

    if (statusCode == 401) {
      final path = err.requestOptions.path;
      if (_matchesEndpoint(path, ApiEndpoints.login) ||
          _matchesEndpoint(path, ApiEndpoints.logout)) {
        return handler.next(err);
      }

      if (_matchesEndpoint(path, ApiEndpoints.refreshToken)) {
        await _clearSessionAndNotify();
        return handler.next(err);
      }

      if (_isStaleContext(reqEpoch)) {
        return handler.next(err);
      }

      if (reqOrgId != null) {
        final currentOrgId = await organizationStorage?.getOrganizationId();
        if (currentOrgId != reqOrgId) {
          return handler.next(err);
        }
      }

      if (err.requestOptions.extra[retriedExtraKey] == true) {
        await _clearSessionAndNotify();
        return handler.next(err);
      }

      final newAccessToken = await _refreshTokenLocked(reqEpoch);
      if (newAccessToken != null && newAccessToken.isNotEmpty) {
        if (_isStaleContext(reqEpoch)) {
          return handler.next(err);
        }
        if (reqOrgId != null) {
          final currentOrgId = await organizationStorage?.getOrganizationId();
          if (currentOrgId != reqOrgId) {
            return handler.next(err);
          }
        }

        final options = err.requestOptions;
        options.extra[retriedExtraKey] = true;
        options.headers['Authorization'] = 'Bearer $newAccessToken';
        if (reqOrgId != null && reqOrgId.isNotEmpty) {
          options.headers['X-Organization-Id'] = reqOrgId;
        }

        if (dio != null) {
          try {
            final response = await dio!.fetch<dynamic>(options);
            return handler.resolve(response);
          } on DioException catch (retryErr) {
            return handler.next(retryErr);
          }
        }
      }

      return handler.next(err);
    }
    super.onError(err, handler);
  }

  bool _matchesEndpoint(String path, String endpoint) {
    return path == endpoint || path.endsWith(endpoint);
  }

  bool _isStaleContext(int? reqEpoch) {
    return sessionManager != null &&
        reqEpoch != null &&
        reqEpoch != sessionManager!.epoch;
  }

  Future<String?> _refreshTokenLocked(int? expectedEpoch) async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;
    final startEpoch = expectedEpoch ?? sessionManager?.epoch;

    try {
      final refreshToken = await tokenStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        if (!_isStaleContext(startEpoch)) {
          await _clearSessionAndNotify();
        }
        completer.complete(null);
        return null;
      }

      final result = await tokenRefresher.refresh(refreshToken);

      if (_isStaleContext(startEpoch)) {
        completer.complete(null);
        return null;
      }

      if (result != null && JwtValidator.isValid(result.accessToken)) {
        final nextRefreshToken =
            (result.refreshToken != null && result.refreshToken!.isNotEmpty)
                ? result.refreshToken!
                : refreshToken;
        await tokenStorage.saveTokens(result.accessToken, nextRefreshToken);
        completer.complete(result.accessToken);
        return result.accessToken;
      }

      await _clearSessionAndNotify();
      completer.complete(null);
      return null;
    } catch (_) {
      if (!_isStaleContext(startEpoch)) {
        await _clearSessionAndNotify();
      }
      if (!completer.isCompleted) {
        completer.complete(null);
      }
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<void> _clearSessionAndNotify() async {
    sessionManager?.bumpEpoch();
    await tokenStorage.clear();
    await organizationStorage?.clear();
    onUnauthorized?.call();
  }
}
