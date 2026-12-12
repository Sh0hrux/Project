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
  static const String hasOrgTrackingExtraKey = '_hasOrganizationTracking';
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
    } else if (organizationStorage != null) {
      final orgId = await organizationStorage!.getOrganizationId();
      options.extra[hasOrgTrackingExtraKey] = true;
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

    if (await _hasOrgContextChanged(response.requestOptions)) {
      return handler.reject(
        DioException(
          requestOptions: response.requestOptions,
          type: DioExceptionType.cancel,
          message: "Tashkilot o'zgargani sababli javob tashlab yuborildi",
        ),
      );
    }

    super.onResponse(response, handler);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final path = err.requestOptions.path;
    final method = err.requestOptions.method.toUpperCase();
    final reqOrgId = err.requestOptions.extra[orgIdExtraKey] as String?;
    final reqEpoch = err.requestOptions.extra[epochExtraKey] as int?;
    final detail = _extractDetail(err.response?.data);

    if (statusCode == 403 && !_isPublicAuthEndpoint(path)) {
      if (detail == 'blocked') {
        await _clearSessionAndNotify();
        return handler.next(err);
      }
      if (detail == 'noOrganization') {
        await _clearOrganizationAndNotify();
        return handler.next(err);
      }
      if (!_matchesEndpoint(path, ApiEndpoints.switchOrganization) &&
          method == 'GET' &&
          !_isRoleRestrictedGetEndpoint(path) &&
          reqOrgId != null &&
          reqOrgId.isNotEmpty) {
        await _clearOrganizationAndNotify();
        return handler.next(err);
      }
    }

    if (statusCode == 404 &&
        _matchesEndpoint(path, ApiEndpoints.currentOrganization) &&
        reqOrgId != null &&
        reqOrgId.isNotEmpty) {
      await _clearOrganizationAndNotify();
      return handler.next(err);
    }

    if (statusCode == 401) {
      if (_matchesEndpoint(path, ApiEndpoints.login) ||
          _matchesEndpoint(path, ApiEndpoints.logout)) {
        return handler.next(err);
      }

      if (_matchesEndpoint(path, ApiEndpoints.refreshToken) ||
          detail == 'tokenReused') {
        await _clearSessionAndNotify();
        return handler.next(err);
      }

      if (_isStaleContext(reqEpoch) ||
          await _hasOrgContextChanged(err.requestOptions)) {
        return handler.next(err);
      }

      if (err.requestOptions.extra[retriedExtraKey] == true) {
        await _clearSessionAndNotify();
        return handler.next(err);
      }

      final newAccessToken = await _refreshTokenLocked(reqEpoch);
      if (newAccessToken != null && newAccessToken.isNotEmpty) {
        if (_isStaleContext(reqEpoch) ||
            await _hasOrgContextChanged(err.requestOptions)) {
          return handler.next(err);
        }

        final options = err.requestOptions;
        options.extra[retriedExtraKey] = true;
        options.headers['Authorization'] = 'Bearer $newAccessToken';
        if (reqOrgId != null && reqOrgId.isNotEmpty) {
          options.headers['X-Organization-Id'] = reqOrgId;
        } else {
          options.headers.remove('X-Organization-Id');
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

  Future<bool> _hasOrgContextChanged(RequestOptions options) async {
    if (organizationStorage == null) return false;
    final tracked = options.extra[hasOrgTrackingExtraKey] == true;
    if (!tracked) return false;
    if (_isOrgAgnosticEndpoint(options.path)) return false;

    final reqOrgId = options.extra[orgIdExtraKey] as String?;
    final currentOrgId = await organizationStorage!.getOrganizationId();
    return (reqOrgId ?? '') != (currentOrgId ?? '');
  }

  String? _extractDetail(dynamic data) {
    if (data is Map && data['detail'] is String) {
      return data['detail'] as String;
    }
    return null;
  }

  bool _isPublicAuthEndpoint(String path) {
    return _matchesEndpoint(path, ApiEndpoints.login) ||
        _matchesEndpoint(path, ApiEndpoints.register) ||
        _matchesEndpoint(path, ApiEndpoints.forgotPassword) ||
        _matchesEndpoint(path, ApiEndpoints.resetPassword);
  }

  bool _isOrgAgnosticEndpoint(String path) {
    return _isPublicAuthEndpoint(path) ||
        _matchesEndpoint(path, ApiEndpoints.logout) ||
        _matchesEndpoint(path, ApiEndpoints.refreshToken) ||
        _matchesEndpoint(path, ApiEndpoints.organizations) ||
        _matchesEndpoint(path, ApiEndpoints.switchOrganization);
  }

  bool _isRoleRestrictedGetEndpoint(String path) {
    return path.contains('/members') ||
        path.contains('/invitations') ||
        path.contains('/team') ||
        path.contains('/audit') ||
        path.contains('/dashboard/analytics');
  }

  bool _matchesEndpoint(String path, String endpoint) {
    final normalizedPath =
        path.endsWith('/') && path.length > 1 ? path.substring(0, path.length - 1) : path;
    final normalizedEndpoint = endpoint.endsWith('/') && endpoint.length > 1
        ? endpoint.substring(0, endpoint.length - 1)
        : endpoint;
    return normalizedPath == normalizedEndpoint ||
        normalizedPath.endsWith(normalizedEndpoint);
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

  Future<void> _clearOrganizationAndNotify() async {
    await organizationStorage?.clear();
    sessionManager?.bumpEpoch();
    onOrganizationAccessDenied?.call();
  }

  Future<void> _clearSessionAndNotify() async {
    sessionManager?.bumpEpoch();
    await tokenStorage.clear();
    await organizationStorage?.clear();
    onUnauthorized?.call();
  }
}
