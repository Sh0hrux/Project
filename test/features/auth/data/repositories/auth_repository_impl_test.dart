import 'dart:convert';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:startup_app/core/error/failures.dart';
import 'package:startup_app/core/network/api_endpoints.dart';
import 'package:startup_app/core/network/dio_client.dart';
import 'package:startup_app/core/network/mock_token_refresher.dart';
import 'package:startup_app/core/storage/organization_storage.dart';
import 'package:startup_app/core/storage/token_storage.dart';
import 'package:startup_app/core/utils/jwt_validator.dart';
import 'package:startup_app/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:startup_app/features/auth/data/datasources/mock_jwt_helper.dart';
import 'package:startup_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:startup_app/features/auth/presentation/bloc/auth_bloc.dart';

class _InMemoryTokenStorage implements TokenStorage {
  String? accessToken;
  String? refreshToken;
  int saveCount = 0;
  bool clearCalled = false;

  @override
  Future<void> saveTokens(String accessToken, String refreshToken) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
    saveCount++;
  }

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<void> clear() async {
    accessToken = null;
    refreshToken = null;
    clearCalled = true;
  }
}

class _InMemoryOrganizationStorage implements OrganizationStorage {
  String? orgId;
  bool clearCalled = false;

  @override
  Future<void> saveOrganizationId(String organizationId) async {
    orgId = organizationId;
  }

  @override
  Future<String?> getOrganizationId() async => orgId;

  @override
  Future<void> clear() async {
    orgId = null;
    clearCalled = true;
  }
}

class _FakeAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) onFetch;

  _FakeAdapter(this.onFetch);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      onFetch(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  late _InMemoryTokenStorage tokenStorage;
  late _InMemoryOrganizationStorage orgStorage;

  AuthRepositoryImpl createRepo(
    Future<ResponseBody> Function(RequestOptions options) onFetch,
  ) {
    final dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl))
      ..httpClientAdapter = _FakeAdapter(onFetch);
    final client = DioClient(
      dio: dio,
      tokenStorage: tokenStorage,
      organizationStorage: orgStorage,
      tokenRefresher: MockTokenRefresher(),
    );
    return AuthRepositoryImpl(
      remoteDataSource: AuthRemoteDataSourceImpl(client: client),
      tokenStorage: tokenStorage,
      organizationStorage: orgStorage,
    );
  }

  setUp(() {
    tokenStorage = _InMemoryTokenStorage();
    orgStorage = _InMemoryOrganizationStorage();
  });

  group('AuthRepositoryImpl JWT & Session Tests', () {
    test('1. Haqiqiy JWT login javobidan olinib tekshiriladi va saqlanadi', () async {
      final validAccess = MockJwtHelper.createToken(subject: 'u_10');
      final validRefresh = MockJwtHelper.createToken(
        subject: 'u_10',
        expiresIn: const Duration(days: 7),
      );
      final repo = createRepo(
        (_) async => _json({
          'access_token': validAccess,
          'refresh_token': validRefresh,
          'user': {
            'id': 'u_10',
            'email': 'ali@startup.uz',
            'name': 'Ali',
          },
        }),
      );

      final user = await repo.login(
        email: 'ali@startup.uz',
        password: 'password123',
      );

      expect(user.id, 'u_10');
      expect(tokenStorage.saveCount, 1);
      expect(await tokenStorage.getAccessToken(), validAccess);
      expect(await tokenStorage.getRefreshToken(), validRefresh);
      expect(JwtValidator.isValid(validAccess), isTrue);
    });

    test('2. Token yo\'q, bo\'sh, yaroqsiz yoki muddati o\'tgan bo\'lsa InvalidTokenFailure qaytaradi va saqlamaydi', () async {
      final expiredJwt = MockJwtHelper.createToken(
        subject: 'u_10',
        expiresIn: const Duration(minutes: -5),
      );

      final invalidResponses = <Map<String, dynamic>>[
        // Token yo'q
        {'id': 'u_1', 'email': 'a@b.uz'},
        // Bo'sh access token
        {'access_token': '', 'refresh_token': 'ref_1', 'id': 'u_1', 'email': 'a@b.uz'},
        // Yaroqsiz JWT formati
        {'access_token': 'not-a-jwt', 'refresh_token': 'ref_1', 'id': 'u_1', 'email': 'a@b.uz'},
        // Muddati o'tgan JWT
        {'access_token': expiredJwt, 'refresh_token': 'ref_1', 'id': 'u_1', 'email': 'a@b.uz'},
        // Refresh token bo'sh
        {
          'access_token': MockJwtHelper.createToken(),
          'refresh_token': '',
          'id': 'u_1',
          'email': 'a@b.uz',
        },
      ];

      for (final body in invalidResponses) {
        final repo = createRepo((_) async => _json(body));

        await expectLater(
          repo.login(email: 'a@b.uz', password: 'password123'),
          throwsA(isA<InvalidTokenFailure>()),
        );
      }

      expect(tokenStorage.saveCount, 0);
      expect(await tokenStorage.getAccessToken(), isNull);
      expect(await tokenStorage.getRefreshToken(), isNull);
    });

    blocTest<AuthBloc, AuthState>(
      '3. Login javobida token yaroqsiz bo\'lsa AuthBloc authenticated holatiga o\'tmaydi',
      build: () {
        final repo = createRepo(
          (_) async => _json({
            'access_token': 'invalid.token',
            'refresh_token': 'ref_1',
            'user': {'id': 'u_1', 'email': 'a@b.uz'},
          }),
        );
        return AuthBloc(authRepository: repo);
      },
      act: (bloc) => bloc.add(
        const LoginRequestedEvent(
          email: 'a@b.uz',
          password: 'password123',
        ),
      ),
      wait: const Duration(milliseconds: 50),
      expect: () => [
        const AuthState(status: AuthStatus.loading, errorMessage: null),
        const AuthState(
          status: AuthStatus.failure,
          errorMessage: "Token yaroqsiz yoki muddati o'tgan",
        ),
      ],
      verify: (_) {
        expect(tokenStorage.saveCount, 0);
      },
    );

    test('4. Splash tekshiruvida muddati o\'tgan token va refresh yo\'q bo\'lsa sessiya tozalanadi', () async {
      final expiredJwt = MockJwtHelper.createToken(
        expiresIn: const Duration(minutes: -10),
      );
      await tokenStorage.saveTokens(expiredJwt, '');
      await orgStorage.saveOrganizationId('org_1');

      var remoteCalled = false;
      final repo = createRepo((_) async {
        remoteCalled = true;
        return _json({'id': 'u_1', 'email': 'a@b.uz'});
      });

      final user = await repo.getCurrentUser();

      expect(user, isNull);
      expect(remoteCalled, isFalse);
      expect(tokenStorage.clearCalled, isTrue);
      expect(orgStorage.clearCalled, isTrue);
      expect(await tokenStorage.getAccessToken(), isNull);
      expect(await orgStorage.getOrganizationId(), isNull);
    });

    test('5. FastAPI TokenResponse (user maydonisiz) kelganda token saqlanib GET /auth/me dan foydalanuvchi olinadi', () async {
      final validAccess = MockJwtHelper.createToken(subject: '1');
      final validRefresh = MockJwtHelper.createToken(
        subject: '1',
        expiresIn: const Duration(days: 7),
      );
      var meCalled = false;
      final repo = createRepo((options) async {
        if (options.path == ApiEndpoints.login) {
          return _json({
            'access_token': validAccess,
            'refresh_token': validRefresh,
            'token_type': 'bearer',
            'expires_in': 900,
          });
        }
        if (options.path == ApiEndpoints.me) {
          meCalled = true;
          expect(options.headers['Authorization'], 'Bearer $validAccess');
          return _json({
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
            'organizations': [],
          });
        }
        return _json({}, statusCode: 404);
      });

      final user = await repo.login(
        email: 'admin@aiops.uz',
        password: 'Admin#2026',
      );

      expect(meCalled, isTrue);
      expect(user.id, '1');
      expect(user.email, 'admin@aiops.uz');
      expect(user.name, 'Aziza Karimova');
      expect(await tokenStorage.getAccessToken(), validAccess);
      expect(await tokenStorage.getRefreshToken(), validRefresh);
    });
  });
}
