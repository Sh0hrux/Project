import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:startup_app/core/error/exceptions.dart';
import 'package:startup_app/core/network/api_endpoints.dart';
import 'package:startup_app/core/network/auth_interceptor.dart';
import 'package:startup_app/core/network/dio_client.dart';
import 'package:startup_app/core/network/session_manager.dart';
import 'package:startup_app/core/network/token_refresher.dart';
import 'package:startup_app/core/storage/organization_storage.dart';
import 'package:startup_app/core/storage/token_storage.dart';
import 'package:startup_app/features/auth/data/datasources/mock_jwt_helper.dart';

class FakeTokenStorage implements TokenStorage {
  String? _accessToken;
  String? _refreshToken;
  bool clearCalled = false;

  @override
  Future<void> saveTokens(String accessToken, String refreshToken) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
  }

  @override
  Future<String?> getAccessToken() async => _accessToken;

  @override
  Future<String?> getRefreshToken() async => _refreshToken;

  @override
  Future<void> clear() async {
    _accessToken = null;
    _refreshToken = null;
    clearCalled = true;
  }
}

class FakeOrganizationStorage implements OrganizationStorage {
  String? _orgId;
  bool clearCalled = false;

  @override
  Future<void> saveOrganizationId(String organizationId) async {
    _orgId = organizationId;
  }

  @override
  Future<String?> getOrganizationId() async => _orgId;

  @override
  Future<void> clear() async {
    _orgId = null;
    clearCalled = true;
  }
}

class _CountingTokenRefresher implements TokenRefresher {
  int callCount = 0;
  final Future<TokenRefreshResult?> Function(String refreshToken) onRefresh;

  _CountingTokenRefresher(this.onRefresh);

  @override
  Future<TokenRefreshResult?> refresh(String refreshToken) async {
    callCount++;
    return onRefresh(refreshToken);
  }
}

class _TestRequestInterceptorHandler extends RequestInterceptorHandler {
  @override
  void next(RequestOptions requestOptions) {}
}

class _TestErrorInterceptorHandler extends ErrorInterceptorHandler {
  bool nextCalled = false;
  bool resolveCalled = false;

  @override
  void next(DioException err) {
    nextCalled = true;
  }

  @override
  void resolve(Response response) {
    resolveCalled = true;
  }
}

class _FakeHttpClientAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  _FakeHttpClientAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  group('AuthInterceptor 401 & TokenRefresher Tests', () {
    late FakeTokenStorage fakeStorage;
    late FakeOrganizationStorage fakeOrgStorage;

    setUp(() {
      fakeStorage = FakeTokenStorage();
      fakeOrgStorage = FakeOrganizationStorage();
    });

    test('1. 401 javob kelganda va refresh token bo\'lmasa avtomatik logout va clear bo\'ladi', () async {
      await fakeOrgStorage.saveOrganizationId('org_1');
      bool unauthorizedTriggered = false;
      final refresher = _CountingTokenRefresher(
        (_) async => TokenRefreshResult(accessToken: MockJwtHelper.createToken()),
      );
      final interceptor = AuthInterceptor(
        tokenStorage: fakeStorage,
        tokenRefresher: refresher,
        organizationStorage: fakeOrgStorage,
        onUnauthorized: () {
          unauthorizedTriggered = true;
        },
      );

      final dioException = DioException(
        requestOptions: RequestOptions(path: '/api/v1/protected'),
        response: Response(
          requestOptions: RequestOptions(path: '/api/v1/protected'),
          statusCode: 401,
        ),
      );

      final handler = _TestErrorInterceptorHandler();
      await interceptor.onError(dioException, handler);

      expect(refresher.callCount, 0);
      expect(fakeStorage.clearCalled, isTrue);
      expect(fakeOrgStorage.clearCalled, isTrue);
      expect(unauthorizedTriggered, isTrue);
      expect(handler.nextCalled, isTrue);
    });

    test('2. Refresh muvaffaqiyatsiz bo\'lsa tokenlar, tashkilot tozalanadi va logout bo\'ladi', () async {
      await fakeStorage.saveTokens('expired_access', 'invalid_refresh_token');
      await fakeOrgStorage.saveOrganizationId('org_1');
      bool unauthorizedTriggered = false;

      final dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl))
        ..httpClientAdapter = _FakeHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({'message': 'Unauthorized'}),
            401,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

      final client = DioClient(
        dio: dio,
        tokenStorage: fakeStorage,
        organizationStorage: fakeOrgStorage,
        tokenRefresher: _CountingTokenRefresher((_) async => null),
        onUnauthorized: () {
          unauthorizedTriggered = true;
        },
      );

      await expectLater(
        client.get('/protected'),
        throwsA(isA<UnauthorizedException>()),
      );

      expect(fakeStorage.clearCalled, isTrue);
      expect(fakeOrgStorage.clearCalled, isTrue);
      expect(unauthorizedTriggered, isTrue);
      expect(await fakeStorage.getAccessToken(), isNull);
      expect(await fakeOrgStorage.getOrganizationId(), isNull);
    });

    test('3. Refresh muvaffaqiyatli bo\'lsa yangi token saqlanadi va so\'rov asl DioClient orqali qayta yuboriladi', () async {
      await fakeStorage.saveTokens('expired_access', 'valid_refresh_token');
      await fakeOrgStorage.saveOrganizationId('org_1');
      bool unauthorizedTriggered = false;
      final observedAuthHeaders = <String?>[];
      final freshJwt = MockJwtHelper.createToken(subject: 'user_fresh');

      final dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl))
        ..httpClientAdapter = _FakeHttpClientAdapter((options) async {
          observedAuthHeaders.add(options.headers['Authorization']?.toString());
          if (options.headers['Authorization'] == 'Bearer $freshJwt') {
            return ResponseBody.fromString(
              jsonEncode({'ok': true}),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          return ResponseBody.fromString(
            jsonEncode({'message': 'Expired'}),
            401,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

      final refresher = _CountingTokenRefresher((token) async {
        expect(token, 'valid_refresh_token');
        return TokenRefreshResult(accessToken: freshJwt);
      });

      final client = DioClient(
        dio: dio,
        tokenStorage: fakeStorage,
        organizationStorage: fakeOrgStorage,
        tokenRefresher: refresher,
        onUnauthorized: () {
          unauthorizedTriggered = true;
        },
      );

      final response = await client.get<Map<String, dynamic>>('/protected');

      expect(response.statusCode, 200);
      expect(response.data?['ok'], isTrue);
      expect(refresher.callCount, 1);
      expect(observedAuthHeaders, [
        'Bearer expired_access',
        'Bearer $freshJwt',
      ]);
      expect(await fakeStorage.getAccessToken(), freshJwt);
      expect(unauthorizedTriggered, isFalse);
    });

    test('4. Ikki parallel 401 da refresh faqat bir marta chaqiriladi', () async {
      await fakeStorage.saveTokens('expired_access', 'valid_refresh_token');
      await fakeOrgStorage.saveOrganizationId('org_1');
      final sharedJwt = MockJwtHelper.createToken(subject: 'user_shared');

      final dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl))
        ..httpClientAdapter = _FakeHttpClientAdapter((options) async {
          if (options.headers['Authorization'] == 'Bearer $sharedJwt') {
            return ResponseBody.fromString(
              jsonEncode({'path': options.path}),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          return ResponseBody.fromString(
            jsonEncode({'message': 'Expired'}),
            401,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

      final refresher = _CountingTokenRefresher((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 30));
        return TokenRefreshResult(accessToken: sharedJwt);
      });

      final client = DioClient(
        dio: dio,
        tokenStorage: fakeStorage,
        organizationStorage: fakeOrgStorage,
        tokenRefresher: refresher,
      );

      final results = await Future.wait([
        client.get<Map<String, dynamic>>('/first'),
        client.get<Map<String, dynamic>>('/second'),
      ]);

      expect(refresher.callCount, 1);
      expect(results[0].statusCode, 200);
      expect(results[0].data?['path'], '/first');
      expect(results[1].statusCode, 200);
      expect(results[1].data?['path'], '/second');
    });

    test('5. Qayta urinishda yana 401 kelsa cheksiz tsikl bo\'lmaydi va logout qilinadi', () async {
      await fakeStorage.saveTokens('expired_access', 'valid_refresh_token');
      bool unauthorizedTriggered = false;
      final stillBadJwt = MockJwtHelper.createToken(subject: 'user_bad');

      final dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl))
        ..httpClientAdapter = _FakeHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({'message': 'Still unauthorized'}),
            401,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

      final refresher = _CountingTokenRefresher(
        (_) async => TokenRefreshResult(accessToken: stillBadJwt),
      );

      final client = DioClient(
        dio: dio,
        tokenStorage: fakeStorage,
        organizationStorage: fakeOrgStorage,
        tokenRefresher: refresher,
        onUnauthorized: () {
          unauthorizedTriggered = true;
        },
      );

      await expectLater(
        client.get('/protected'),
        throwsA(isA<UnauthorizedException>()),
      );

      expect(refresher.callCount, 1);
      expect(fakeStorage.clearCalled, isTrue);
      expect(unauthorizedTriggered, isTrue);
    });

    test('6. AuthInterceptor tanlangan tashkilot ID sini X-Organization-Id headeriga qo\'shadi', () async {
      await fakeOrgStorage.saveOrganizationId('org_42');
      await fakeStorage.saveTokens('token_abc', 'refresh_abc');

      final interceptor = AuthInterceptor(
        tokenStorage: fakeStorage,
        tokenRefresher: _CountingTokenRefresher((_) async => null),
        organizationStorage: fakeOrgStorage,
      );

      final options = RequestOptions(path: '/api/v1/tasks');
      final handler = _TestRequestInterceptorHandler();

      await interceptor.onRequest(options, handler);

      expect(options.headers['Authorization'], 'Bearer token_abc');
      expect(options.headers['X-Organization-Id'], 'org_42');
    });

    test('7. Refresh javobida yangi refresh token kelsa saqlanadi, kelmasa eskisini qoldiradi', () async {
      // A) Yangi refresh token kelganda (rotation)
      await fakeStorage.saveTokens('expired_access', 'old_refresh_token');
      final rotatedAccess = MockJwtHelper.createToken(subject: 'rotated');

      final dioWithRotation = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl))
        ..httpClientAdapter = _FakeHttpClientAdapter((options) async {
          if (options.headers['Authorization'] == 'Bearer $rotatedAccess') {
            return ResponseBody.fromString(
              jsonEncode({'ok': true}),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          return ResponseBody.fromString(
            jsonEncode({'message': 'Expired'}),
            401,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

      final clientWithRotation = DioClient(
        dio: dioWithRotation,
        tokenStorage: fakeStorage,
        organizationStorage: fakeOrgStorage,
        tokenRefresher: _CountingTokenRefresher(
          (_) async => TokenRefreshResult(
            accessToken: rotatedAccess,
            refreshToken: 'new_rotated_refresh_token',
          ),
        ),
      );

      await clientWithRotation.get('/protected');
      expect(await fakeStorage.getAccessToken(), rotatedAccess);
      expect(await fakeStorage.getRefreshToken(), 'new_rotated_refresh_token');

      // B) Yangi refresh token kelmaganda eskisini qoldiradi
      await fakeStorage.saveTokens('expired_access_2', 'existing_refresh_token');
      final nextAccess = MockJwtHelper.createToken(subject: 'keep_refresh');

      final dioWithoutRotation = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl))
        ..httpClientAdapter = _FakeHttpClientAdapter((options) async {
          if (options.headers['Authorization'] == 'Bearer $nextAccess') {
            return ResponseBody.fromString(
              jsonEncode({'ok': true}),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          return ResponseBody.fromString(
            jsonEncode({'message': 'Expired'}),
            401,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

      final clientWithoutRotation = DioClient(
        dio: dioWithoutRotation,
        tokenStorage: fakeStorage,
        organizationStorage: fakeOrgStorage,
        tokenRefresher: _CountingTokenRefresher(
          (_) async => TokenRefreshResult(accessToken: nextAccess),
        ),
      );

      await clientWithoutRotation.get('/protected');
      expect(await fakeStorage.getAccessToken(), nextAccess);
      expect(await fakeStorage.getRefreshToken(), 'existing_refresh_token');
    });

    test('8. Logout va refresh bir vaqtda bo\'lsa refresh natijasi saqlanmaydi va qayta urinilmaydi', () async {
      await fakeStorage.saveTokens('expired_access', 'valid_refresh_token');
      final sessionManager = SessionManager();
      final refreshCompleter = Completer<TokenRefreshResult?>();
      var retryCount = 0;

      final dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl))
        ..httpClientAdapter = _FakeHttpClientAdapter((options) async {
          if (options.extra['retried'] == true) {
            retryCount++;
          }
          return ResponseBody.fromString(
            jsonEncode({'message': 'Unauthorized'}),
            401,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

      final client = DioClient(
        dio: dio,
        tokenStorage: fakeStorage,
        organizationStorage: fakeOrgStorage,
        sessionManager: sessionManager,
        tokenRefresher: _CountingTokenRefresher((_) => refreshCompleter.future),
      );

      final requestFuture = client.get('/protected');
      await Future<void>.delayed(const Duration(milliseconds: 20));

      // Refresh kutilayotganda logout yuz beradi (epoch oshadi, storage tozalanadi)
      sessionManager.advanceEpoch('Logout');
      await fakeStorage.clear();

      refreshCompleter.complete(
        TokenRefreshResult(
          accessToken: MockJwtHelper.createToken(subject: 'stale_user'),
          refreshToken: 'stale_refresh',
        ),
      );

      await expectLater(requestFuture, throwsA(isA<ServerException>()));
      expect(await fakeStorage.getAccessToken(), isNull);
      expect(await fakeStorage.getRefreshToken(), isNull);
      expect(retryCount, 0);
    });

    test('9. Tashkilot almashtirilganda eski javob tashlab yuboriladi va qayta urinish eski ID bilan ketmaydi', () async {
      // A) Eski javob tashlab yuboriladi
      await fakeStorage.saveTokens('valid_access', 'valid_refresh');
      await fakeOrgStorage.saveOrganizationId('org_1');
      final sessionManager = SessionManager();
      final adapterCompleter = Completer<ResponseBody>();

      final dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl))
        ..httpClientAdapter = _FakeHttpClientAdapter(
          (_) => adapterCompleter.future,
        );

      final client = DioClient(
        dio: dio,
        tokenStorage: fakeStorage,
        organizationStorage: fakeOrgStorage,
        sessionManager: sessionManager,
        tokenRefresher: _CountingTokenRefresher((_) async => null),
      );

      final pendingResponse = client.get('/profile');
      await Future<void>.delayed(const Duration(milliseconds: 20));

      // So'rov ketayotganda tashkilot almashtiriladi
      await fakeOrgStorage.saveOrganizationId('org_2');
      sessionManager.advanceEpoch('Switch org');

      adapterCompleter.complete(
        ResponseBody.fromString(
          jsonEncode({'name': 'Old Org Data'}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      );

      await expectLater(pendingResponse, throwsA(isA<ServerException>()));

      // B) 401 dan keyin tashkilot o'zgargan bo'lsa eski ID bilan qayta urinilmaydi
      await fakeOrgStorage.saveOrganizationId('org_1');
      final sessionManager2 = SessionManager();
      final refreshGate = Completer<TokenRefreshResult?>();
      final observedRetryOrgIds = <String?>[];

      final dio2 = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl))
        ..httpClientAdapter = _FakeHttpClientAdapter((options) async {
          if (options.extra['retried'] == true) {
            observedRetryOrgIds
                .add(options.headers['X-Organization-Id']?.toString());
          }
          return ResponseBody.fromString(
            jsonEncode({'message': 'Expired'}),
            401,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

      final client2 = DioClient(
        dio: dio2,
        tokenStorage: fakeStorage,
        organizationStorage: fakeOrgStorage,
        sessionManager: sessionManager2,
        tokenRefresher: _CountingTokenRefresher((_) => refreshGate.future),
      );

      final req2 = client2.get('/tasks');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await fakeOrgStorage.saveOrganizationId('org_2');
      refreshGate.complete(
        TokenRefreshResult(accessToken: MockJwtHelper.createToken()),
      );

      await expectLater(req2, throwsA(isA<UnauthorizedException>()));
      expect(observedRetryOrgIds, isEmpty);
    });

    test('10. Login/logout 401 refresh yoki logout tsiklini boshlamaydi; 403 da tashkilot tozalanadi', () async {
      await fakeStorage.saveTokens('expired_access', 'valid_refresh');
      await fakeOrgStorage.saveOrganizationId('org_1');
      var unauthorizedCount = 0;
      var orgDeniedCount = 0;
      final refresher = _CountingTokenRefresher(
        (_) async => TokenRefreshResult(accessToken: MockJwtHelper.createToken()),
      );

      final dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl))
        ..httpClientAdapter = _FakeHttpClientAdapter((options) async {
          if (options.path == '/forbidden') {
            return ResponseBody.fromString(
              jsonEncode({'message': 'Forbidden'}),
              403,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          return ResponseBody.fromString(
            jsonEncode({'message': 'Unauthorized'}),
            401,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

      final client = DioClient(
        dio: dio,
        tokenStorage: fakeStorage,
        organizationStorage: fakeOrgStorage,
        tokenRefresher: refresher,
        onUnauthorized: () => unauthorizedCount++,
        onOrganizationAccessDenied: () => orgDeniedCount++,
      );

      await expectLater(
        client.post(ApiEndpoints.login, data: {'email': 'a@b.uz'}),
        throwsA(isA<UnauthorizedException>()),
      );
      await expectLater(
        client.post(ApiEndpoints.logout),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(refresher.callCount, 0);
      expect(unauthorizedCount, 0);

      // Refresh 401 -> 1 marta logout, qayta refresh yo'q
      await expectLater(
        client.post(ApiEndpoints.refreshToken),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(refresher.callCount, 0);
      expect(unauthorizedCount, 1);

      // 403 tashkilotga ruxsat yo'q -> tashkilot tozalanadi
      await fakeOrgStorage.saveOrganizationId('org_1');
      await expectLater(
        client.get('/forbidden'),
        throwsA(isA<ServerException>()),
      );
      expect(await fakeOrgStorage.getOrganizationId(), isNull);
      expect(orgDeniedCount, 1);
    });

    test(
      '11. Birinchi tashkilot tanlanganda (null -> org_1) eski javob rad etiladi; 404 va action 403 tashkilotni o\'chirmaydi, blocked esa logout qiladi',
      () async {
        await fakeStorage.saveTokens('valid_access', 'valid_refresh');
        await fakeOrgStorage.clear();
        var unauthorizedCount = 0;
        var orgDeniedCount = 0;
        final pendingPreOrgCompleter = Completer<ResponseBody>();

        final dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl))
          ..httpClientAdapter = _FakeHttpClientAdapter((options) async {
            if (options.path == '/tasks/') {
              return pendingPreOrgCompleter.future;
            }
            if (options.path == '/tasks/999') {
              return ResponseBody.fromString(
                jsonEncode({'detail': 'notFound'}),
                404,
                headers: {
                  Headers.contentTypeHeader: [Headers.jsonContentType],
                },
              );
            }
            if (options.path == '/tasks/1/status') {
              return ResponseBody.fromString(
                jsonEncode({'detail': 'forbidden'}),
                403,
                headers: {
                  Headers.contentTypeHeader: [Headers.jsonContentType],
                },
              );
            }
            if (options.path == '/blocked-check') {
              return ResponseBody.fromString(
                jsonEncode({'detail': 'blocked'}),
                403,
                headers: {
                  Headers.contentTypeHeader: [Headers.jsonContentType],
                },
              );
            }
            return ResponseBody.fromString(
              jsonEncode({'ok': true}),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          });

        final client = DioClient(
          dio: dio,
          tokenStorage: fakeStorage,
          organizationStorage: fakeOrgStorage,
          tokenRefresher: _CountingTokenRefresher((_) async => null),
          onUnauthorized: () => unauthorizedCount++,
          onOrganizationAccessDenied: () => orgDeniedCount++,
        );

        // A) Tashkilot tanlanmasdan oldin ketgan /tasks/ so'rovi birinchi tashkilot tanlangach tashlab yuboriladi
        final preOrgFuture = client.get('/tasks/');
        await Future<void>.delayed(const Duration(milliseconds: 15));
        await fakeOrgStorage.saveOrganizationId('org_1');
        pendingPreOrgCompleter.complete(
          ResponseBody.fromString(
            jsonEncode({'items': []}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          ),
        );
        await expectLater(preOrgFuture, throwsA(isA<ServerException>()));

        // B) Oddiy biznes resurs 404 (/tasks/999) va PATCH 403 (/tasks/1/status) tanlangan tashkilotni o'chirmaydi
        await expectLater(
          client.get('/tasks/999'),
          throwsA(isA<ServerException>()),
        );
        expect(await fakeOrgStorage.getOrganizationId(), 'org_1');
        expect(orgDeniedCount, 0);

        await expectLater(
          client.patch('/tasks/1/status', data: {'status': 'done'}),
          throwsA(isA<ServerException>()),
        );
        expect(await fakeOrgStorage.getOrganizationId(), 'org_1');
        expect(orgDeniedCount, 0);

        // C) 403 detail: "blocked" kelganda to'liq logout qilinadi
        await expectLater(
          client.get('/blocked-check'),
          throwsA(isA<ServerException>()),
        );
        expect(unauthorizedCount, 1);
        expect(await fakeStorage.getAccessToken(), isNull);
        expect(await fakeOrgStorage.getOrganizationId(), isNull);
      },
    );
  });
}
