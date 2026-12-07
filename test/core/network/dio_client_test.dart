import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:startup_app/core/error/failures.dart';
import 'package:startup_app/core/network/api_endpoints.dart';
import 'package:startup_app/core/network/dio_client.dart';
import 'package:startup_app/core/network/mock_token_refresher.dart';
import 'package:startup_app/core/storage/organization_storage.dart';
import 'package:startup_app/core/storage/token_storage.dart';
import 'package:startup_app/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:startup_app/features/organization/data/datasources/organization_remote_data_source.dart';
import 'package:startup_app/features/organization/data/repositories/organization_repository_impl.dart';
import 'package:startup_app/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:startup_app/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:startup_app/features/tasks/data/datasources/task_remote_data_source.dart';

class _FakeTokenStorage implements TokenStorage {
  final String? accessToken;
  final String? refreshToken;

  _FakeTokenStorage({this.accessToken, this.refreshToken});

  @override
  Future<void> saveTokens(String accessToken, String refreshToken) async {}

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<void> clear() async {}
}

class _FakeOrganizationStorage implements OrganizationStorage {
  final String? orgId;

  _FakeOrganizationStorage({this.orgId});

  @override
  Future<void> saveOrganizationId(String organizationId) async {}

  @override
  Future<String?> getOrganizationId() async => orgId;

  @override
  Future<void> clear() async {}
}

class _FakeHttpClientAdapter implements HttpClientAdapter {
  RequestOptions? lastRequestOptions;
  final Future<ResponseBody> Function(RequestOptions options)? onFetch;

  _FakeHttpClientAdapter({this.onFetch});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequestOptions = options;
    if (onFetch != null) {
      return onFetch!(options);
    }
    return ResponseBody.fromString(
      jsonEncode({'status': 'ok'}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  DioClient createTestClient(
    _FakeHttpClientAdapter adapter, {
    String? accessToken = 'secret_access_123',
    String? refreshToken,
    String? orgId = 'org_99',
  }) {
    final dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl))
      ..httpClientAdapter = adapter;

    return DioClient(
      dio: dio,
      tokenStorage: _FakeTokenStorage(
        accessToken: accessToken,
        refreshToken: refreshToken,
      ),
      organizationStorage: _FakeOrganizationStorage(orgId: orgId),
      tokenRefresher: MockTokenRefresher(),
    );
  }

  group('DioClient & RemoteDataSource Integration Tests', () {
    test(
      '1. DioClient so\'rovida Authorization va X-Organization-Id headerlari yuboriladi',
      () async {
        final adapter = _FakeHttpClientAdapter();
        final client = createTestClient(adapter);

        final response = await client.get(ApiEndpoints.organizations);

        expect(response.statusCode, 200);
        expect(adapter.lastRequestOptions?.path, ApiEndpoints.organizations);
        expect(
          adapter.lastRequestOptions?.headers['Authorization'],
          'Bearer secret_access_123',
        );
        expect(
          adapter.lastRequestOptions?.headers['X-Organization-Id'],
          'org_99',
        );
      },
    );

    test(
      '2. AuthRemoteDataSourceImpl login to\'g\'ri yo\'lga yuboradi va UserModel hamda TokenPair qaytaradi',
      () async {
        final adapter = _FakeHttpClientAdapter(
          onFetch: (options) async => _jsonResponse({
            'access_token': 'jwt_access',
            'refresh_token': 'jwt_refresh',
            'user': {
              'id': 'u_1',
              'email': 'shohrux@startup.uz',
              'name': 'Shohrux',
            },
          }),
        );
        final client = createTestClient(adapter, accessToken: null, orgId: null);
        final dataSource = AuthRemoteDataSourceImpl(client: client);

        final result = await dataSource.login(
          email: 'shohrux@startup.uz',
          password: 'password123',
        );

        expect(adapter.lastRequestOptions?.method, 'POST');
        expect(adapter.lastRequestOptions?.path, ApiEndpoints.login);
        expect(
          adapter.lastRequestOptions?.contentType,
          Headers.formUrlEncodedContentType,
        );
        expect(adapter.lastRequestOptions?.data, {
          'username': 'shohrux@startup.uz',
          'password': 'password123',
        });
        expect(result.user?.id, 'u_1');
        expect(result.user?.email, 'shohrux@startup.uz');
        expect(result.user?.name, 'Shohrux');
        expect(result.tokens.accessToken, 'jwt_access');
        expect(result.tokens.refreshToken, 'jwt_refresh');
      },
    );

    test(
      '3. ProfileRemoteDataSourceImpl to\'g\'ri yo\'l va headerlar bilan UserProfileModel qaytaradi',
      () async {
        final adapter = _FakeHttpClientAdapter(
          onFetch: (options) async => _jsonResponse({
            'id': 'u_1',
            'name': 'Shohrux',
            'email': 'shohrux@startup.uz',
            'avatar_url': 'https://example.com/avatar.png',
          }),
        );
        final client = createTestClient(adapter);
        final dataSource = ProfileRemoteDataSourceImpl(client: client);

        final profile = await dataSource.getProfile();

        expect(adapter.lastRequestOptions?.method, 'GET');
        expect(adapter.lastRequestOptions?.path, ApiEndpoints.profile);
        expect(
          adapter.lastRequestOptions?.headers['Authorization'],
          'Bearer secret_access_123',
        );
        expect(
          adapter.lastRequestOptions?.headers['X-Organization-Id'],
          'org_99',
        );
        expect(profile.id, 'u_1');
        expect(profile.name, 'Shohrux');
        expect(profile.avatarUrl, 'https://example.com/avatar.png');
      },
    );

    test(
      '4. OrganizationRemoteDataSourceImpl to\'g\'ri yo\'l va headerlar bilan OrganizationModel ro\'yxatini qaytaradi',
      () async {
        final adapter = _FakeHttpClientAdapter(
          onFetch: (options) async => _jsonResponse([
            {'id': 'org_1', 'name': 'TechCorp'},
            {'id': 'org_2', 'name': 'FinSolutions'},
          ]),
        );
        final client = createTestClient(adapter);
        final dataSource = OrganizationRemoteDataSourceImpl(client: client);

        final orgs = await dataSource.getOrganizations();

        expect(adapter.lastRequestOptions?.method, 'GET');
        expect(adapter.lastRequestOptions?.path, ApiEndpoints.organizations);
        expect(
          adapter.lastRequestOptions?.headers['Authorization'],
          'Bearer secret_access_123',
        );
        expect(
          adapter.lastRequestOptions?.headers['X-Organization-Id'],
          'org_99',
        );
        expect(orgs.length, 2);
        expect(orgs[0].id, 'org_1');
        expect(orgs[0].name, 'TechCorp');
        expect(orgs[1].id, 'org_2');
      },
    );

    test(
      '5. Dio xatolari (timeout, 401, 5xx) repozitoriyda mos Failure turlariga aylanadi',
      () async {
        // Timeout -> NetworkFailure
        final timeoutAdapter = _FakeHttpClientAdapter(
          onFetch: (options) async => throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionTimeout,
          ),
        );
        final timeoutRepo = ProfileRepositoryImpl(
          remoteDataSource: ProfileRemoteDataSourceImpl(
            client: createTestClient(timeoutAdapter),
          ),
        );
        await expectLater(
          timeoutRepo.getProfile(),
          throwsA(isA<NetworkFailure>()),
        );

        // 401 -> UnauthorizedFailure
        final unauthAdapter = _FakeHttpClientAdapter(
          onFetch: (options) async => _jsonResponse(
            {'message': 'Token yaroqsiz'},
            statusCode: 401,
          ),
        );
        final unauthRepo = OrganizationRepositoryImpl(
          remoteDataSource: OrganizationRemoteDataSourceImpl(
            client: createTestClient(unauthAdapter),
          ),
        );
        await expectLater(
          unauthRepo.getOrganizations(),
          throwsA(isA<UnauthorizedFailure>()),
        );

        // 500 -> ServerFailure
        final serverAdapter = _FakeHttpClientAdapter(
          onFetch: (options) async => _jsonResponse(
            {'message': 'Server xatosi'},
            statusCode: 500,
          ),
        );
        final serverRepo = ProfileRepositoryImpl(
          remoteDataSource: ProfileRemoteDataSourceImpl(
            client: createTestClient(serverAdapter),
          ),
        );
        await expectLater(
          serverRepo.getProfile(),
          throwsA(
            isA<ServerFailure>().having((f) => f.statusCode, 'statusCode', 500),
          ),
        );

        // HTML / noto'g'ri formatdagi 200 javob -> ServerFailure
        final htmlAdapter = _FakeHttpClientAdapter(
          onFetch: (options) async => ResponseBody.fromString(
            '<html><body>Gateway Error</body></html>',
            200,
            headers: {
              Headers.contentTypeHeader: ['text/html'],
            },
          ),
        );
        final htmlRepo = ProfileRepositoryImpl(
          remoteDataSource: ProfileRemoteDataSourceImpl(
            client: createTestClient(htmlAdapter),
          ),
        );
        await expectLater(
          htmlRepo.getProfile(),
          throwsA(isA<ServerFailure>()),
        );

        // DNS xatosi -> NetworkFailure
        final dnsAdapter = _FakeHttpClientAdapter(
          onFetch: (options) async => throw DioException(
            requestOptions: options,
            type: DioExceptionType.unknown,
            message: 'SocketException: Failed host lookup',
          ),
        );
        final dnsRepo = ProfileRepositoryImpl(
          remoteDataSource: ProfileRemoteDataSourceImpl(
            client: createTestClient(dnsAdapter),
          ),
        );
        await expectLater(
          dnsRepo.getProfile(),
          throwsA(isA<NetworkFailure>()),
        );
      },
    );

    test(
      '6. CRM FastAPI formati: MeResponse profil, switch-organization (int id), PATCH profile va Page[Task] to\'g\'ri o\'qiladi',
      () async {
        final adapter = _FakeHttpClientAdapter(
          onFetch: (options) async {
            if (options.path == ApiEndpoints.profile &&
                options.method == 'GET') {
              return _jsonResponse({
                'user': {
                  'id': 1,
                  'name': 'Aziza Karimova',
                  'email': 'admin@aiops.uz',
                },
                'organization': {
                  'id': 1,
                  'name': 'AI Ops',
                  'slug': 'ai-ops',
                  'role': 'admin',
                },
                'organizations': [
                  {
                    'id': 1,
                    'name': 'AI Ops',
                    'slug': 'ai-ops',
                    'role': 'admin',
                  },
                ],
                'membership': {
                  'branch_id': 1,
                  'department_id': 2,
                  'dept': 'Boshqaruv',
                  'manager_id': null,
                },
              });
            }
            if (options.path == ApiEndpoints.updateProfile &&
                options.method == 'PATCH') {
              return _jsonResponse({
                'id': 1,
                'name': 'Aziza Yangi',
                'email': 'admin@aiops.uz',
              });
            }
            if (options.path == ApiEndpoints.switchOrganization &&
                options.method == 'POST') {
              expect(options.data, {'organization_id': 2});
              return _jsonResponse({
                'user': {
                  'id': 1,
                  'name': 'Aziza Karimova',
                  'email': 'admin@aiops.uz',
                },
                'organization': {
                  'id': 2,
                  'name': 'Beta Savdo',
                  'slug': 'beta-savdo',
                  'role': 'manager',
                },
                'organizations': [],
              });
            }
            if (options.path == ApiEndpoints.tasks &&
                options.method == 'GET') {
              return _jsonResponse({
                'items': [
                  {
                    'id': 10,
                    'title': 'Oylik savdo hisoboti',
                    'description': 'Hisobot tayyorlash',
                    'assignee_id': 3,
                    'assignee_name': 'Dilnoza Rahimova',
                    'creator_id': 1,
                    'creator_name': 'Aziza Karimova',
                    'status': 'review',
                    'priority': 'medium',
                    'due': '2026-12-06',
                    'note': null,
                    'can': {
                      'manage': true,
                      'advance': ['done', 'in_progress'],
                    },
                  },
                ],
                'total': 1,
                'page': 1,
                'size': 50,
                'pages': 1,
              });
            }
            return _jsonResponse({}, statusCode: 404);
          },
        );
        final client = createTestClient(adapter, orgId: '1');

        final profileDs = ProfileRemoteDataSourceImpl(client: client);
        final profile = await profileDs.getProfile();
        expect(profile.id, '1');
        expect(profile.name, 'Aziza Karimova');
        expect(profile.organizationName, 'AI Ops');
        expect(profile.role, 'admin');
        expect(profile.department, 'Boshqaruv');

        final updated = await profileDs.updateProfile(name: 'Aziza Yangi');
        expect(updated.name, 'Aziza Yangi');

        final orgDs = OrganizationRemoteDataSourceImpl(client: client);
        final switched = await orgDs.switchOrganization('2');
        expect(switched.id, '2');
        expect(switched.name, 'Beta Savdo');
        expect(switched.role, 'manager');

        final taskDs = TaskRemoteDataSourceImpl(client: client);
        final tasks = await taskDs.getTasks();
        expect(tasks.length, 1);
        expect(tasks.first.id, '10');
        expect(tasks.first.title, 'Oylik savdo hisoboti');
        expect(tasks.first.canAdvance, ['done', 'in_progress']);
      },
    );
  });
}
