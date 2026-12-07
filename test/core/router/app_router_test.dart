import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:startup_app/core/router/app_router.dart';
import 'package:startup_app/core/router/app_routes.dart';
import 'package:startup_app/core/storage/organization_storage.dart';
import 'package:startup_app/features/auth/domain/entities/user_entity.dart';
import 'package:startup_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:startup_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:startup_app/features/organization/domain/entities/organization.dart';
import 'package:startup_app/features/organization/domain/repositories/organization_repository.dart';
import 'package:startup_app/features/organization/presentation/bloc/organization_bloc.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class _FakeOrgRepository implements OrganizationRepository {
  @override
  Future<List<Organization>> getOrganizations() async => const [
        Organization(id: 'org_1', name: 'TechCorp'),
      ];

  @override
  Future<Organization> switchOrganization(String organizationId) async =>
      Organization(id: organizationId, name: 'TechCorp');
}

class _FakeOrgStorage implements OrganizationStorage {
  String? _id;

  @override
  Future<void> saveOrganizationId(String organizationId) async => _id = organizationId;

  @override
  Future<String?> getOrganizationId() async => _id;

  @override
  Future<void> clear() async => _id = null;
}

void main() {
  late MockAuthRepository mockAuthRepository;

  const testUser = UserEntity(
    id: '1',
    email: 'user@example.com',
    name: 'Test User',
  );

  setUp(() {
    mockAuthRepository = MockAuthRepository();
  });

  testWidgets(
    '1. Tizimga kirmagan bo\'lsa (unauthenticated), /home ga so\'rov berganda /login ga redirect qiladi',
    (tester) async {
      when(() => mockAuthRepository.getCurrentUser()).thenAnswer((_) async => null);

      final authBloc = AuthBloc(authRepository: mockAuthRepository);
      authBloc.emit(const AuthState(status: AuthStatus.unauthenticated));

      final router = AppRouter.createRouter(authBloc);
      await tester.pumpWidget(
        BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      router.go(AppRoutes.home);
      await tester.pumpAndSettle();

      expect(find.text('Xush kelibsiz'), findsOneWidget);
      expect(find.text('Bosh sahifa'), findsNothing);
    },
  );

  testWidgets(
    '2. Tizimga kirgan bo\'lsa (authenticated), /login ga so\'rov berganda /home ga redirect qiladi',
    (tester) async {
      when(() => mockAuthRepository.getCurrentUser()).thenAnswer((_) async => testUser);

      final authBloc = AuthBloc(authRepository: mockAuthRepository);
      authBloc.emit(
        const AuthState(status: AuthStatus.authenticated, user: testUser),
      );

      final router = AppRouter.createRouter(authBloc);
      await tester.pumpWidget(
        BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      router.go(AppRoutes.login);
      await tester.pumpAndSettle();

      expect(find.text('Bosh sahifa'), findsOneWidget);
      expect(find.text('Xush kelibsiz'), findsNothing);
    },
  );

  testWidgets(
    '3. Noto\'g\'ri URL kiritilganda 404 ekrani (NotFoundScreen) ko\'rinadi',
    (tester) async {
      when(() => mockAuthRepository.getCurrentUser()).thenAnswer((_) async => testUser);

      final authBloc = AuthBloc(authRepository: mockAuthRepository);
      authBloc.emit(
        const AuthState(status: AuthStatus.authenticated, user: testUser),
      );

      final router = AppRouter.createRouter(authBloc);

      await tester.pumpWidget(
        BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      router.go('/unknown-route');
      await tester.pumpAndSettle();

      expect(find.text('404 - Sahifa topilmadi'), findsOneWidget);
    },
  );

  testWidgets(
    '4. Tashkilot tanlanmagan bo\'lsa /home va /profile bloklanib tashkilot tanlashga yo\'naltiriladi',
    (tester) async {
      final authBloc = AuthBloc(authRepository: mockAuthRepository);
      authBloc.emit(
        const AuthState(status: AuthStatus.authenticated, user: testUser),
      );
      final orgBloc = OrganizationBloc(
        organizationRepository: _FakeOrgRepository(),
        organizationStorage: _FakeOrgStorage(),
      );
      orgBloc.emit(
        const OrganizationState(
          status: OrganizationStatus.loaded,
          organizations: [Organization(id: 'org_1', name: 'TechCorp')],
          selectedOrganization: null,
        ),
      );

      final router = AppRouter.createRouter(authBloc, organizationBloc: orgBloc);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: authBloc),
            BlocProvider<OrganizationBloc>.value(value: orgBloc),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(find.text('Tashkilotni tanlang'), findsOneWidget);
      expect(find.text('Bosh sahifa'), findsNothing);

      router.go(AppRoutes.profile);
      await tester.pumpAndSettle();
      expect(find.text('Tashkilotni tanlang'), findsOneWidget);
      expect(find.text('Profil'), findsNothing);
    },
  );

  testWidgets(
    '5. Tashkilot tanlanganda /home ochiladi va /login tsiklsiz /home ga o\'tadi',
    (tester) async {
      final authBloc = AuthBloc(authRepository: mockAuthRepository);
      authBloc.emit(
        const AuthState(status: AuthStatus.authenticated, user: testUser),
      );
      final orgBloc = OrganizationBloc(
        organizationRepository: _FakeOrgRepository(),
        organizationStorage: _FakeOrgStorage(),
      );
      orgBloc.emit(
        const OrganizationState(
          status: OrganizationStatus.loaded,
          organizations: [Organization(id: 'org_1', name: 'TechCorp')],
          selectedOrganization: Organization(id: 'org_1', name: 'TechCorp'),
        ),
      );

      final router = AppRouter.createRouter(authBloc, organizationBloc: orgBloc);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: authBloc),
            BlocProvider<OrganizationBloc>.value(value: orgBloc),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      router.go(AppRoutes.login);
      await tester.pumpAndSettle();
      expect(find.text('Bosh sahifa'), findsOneWidget);
    },
  );
}
