import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:startup_app/core/error/failures.dart';
import 'package:startup_app/core/network/session_manager.dart';
import 'package:startup_app/core/storage/organization_storage.dart';
import 'package:startup_app/features/auth/data/repositories/mock_auth_repository_impl.dart';
import 'package:startup_app/features/auth/domain/entities/user_entity.dart';
import 'package:startup_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:startup_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:startup_app/features/auth/presentation/bloc/forgot_password_bloc.dart';
import 'package:startup_app/features/organization/domain/entities/organization.dart';
import 'package:startup_app/features/organization/domain/repositories/organization_repository.dart';
import 'package:startup_app/features/organization/presentation/bloc/organization_bloc.dart';
import 'package:startup_app/features/profile/domain/entities/user_profile.dart';
import 'package:startup_app/features/profile/domain/repositories/profile_repository.dart';
import 'package:startup_app/features/profile/presentation/bloc/profile_bloc.dart';

class MockAuthRepository extends Mock implements AuthRepository {}
class _MockProfileRepository extends Mock implements ProfileRepository {}
class _MockOrganizationRepository extends Mock implements OrganizationRepository {}

class _TestOrgStorage implements OrganizationStorage {
  String? id = 'org_1';

  @override
  Future<void> saveOrganizationId(String organizationId) async => id = organizationId;

  @override
  Future<String?> getOrganizationId() async => id;

  @override
  Future<void> clear() async => id = null;
}

void main() {
  late MockAuthRepository mockAuthRepository;
  late AuthBloc authBloc;

  const testUser = UserEntity(
    id: 'user_1',
    email: 'test@example.com',
    name: 'Test User',
  );

  setUp(() {
    mockAuthRepository = MockAuthRepository();
    authBloc = AuthBloc(authRepository: mockAuthRepository);
  });

  tearDown(() {
    authBloc.close();
  });

  group('AuthBloc Unit Tests', () {
    test(
      '1. Boshlang\'ich holat AuthState(status: AuthStatus.initial) bo\'lishi kerak',
      () {
        expect(authBloc.state, const AuthState());
        expect(authBloc.state.status, AuthStatus.initial);
      },
    );

    blocTest<AuthBloc, AuthState>(
      '2. Login muvaffaqiyatli bo\'lganda [loading, authenticated] chiqaradi',
      build: () {
        when(
          () => mockAuthRepository.login(
            email: 'test@example.com',
            password: 'password123',
          ),
        ).thenAnswer((_) async => testUser);
        return authBloc;
      },
      act: (bloc) => bloc.add(
        const LoginRequestedEvent(
          email: 'test@example.com',
          password: 'password123',
        ),
      ),
      expect: () => [
        const AuthState(status: AuthStatus.loading, errorMessage: null),
        const AuthState(status: AuthStatus.authenticated, user: testUser),
      ],
      verify: (_) {
        verify(
          () => mockAuthRepository.login(
            email: 'test@example.com',
            password: 'password123',
          ),
        ).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      '3. Login xatolik bilan tugaganda [loading, failure] chiqaradi',
      build: () {
        when(
          () => mockAuthRepository.login(
            email: 'wrong@example.com',
            password: 'wrongpassword',
          ),
        ).thenThrow(
          const ServerFailure(message: 'Noto\'g\'ri login yoki parol'),
        );
        return authBloc;
      },
      act: (bloc) => bloc.add(
        const LoginRequestedEvent(
          email: 'wrong@example.com',
          password: 'wrongpassword',
        ),
      ),
      expect: () => [
        const AuthState(status: AuthStatus.loading, errorMessage: null),
        const AuthState(
          status: AuthStatus.failure,
          errorMessage: 'Noto\'g\'ri login yoki parol',
        ),
      ],
      verify: (_) {
        verify(
          () => mockAuthRepository.login(
            email: 'wrong@example.com',
            password: 'wrongpassword',
          ),
        ).called(1);
      },
    );
  });

  group('MockAuthRepositoryImpl bilan AuthBloc testlari', () {
    blocTest<AuthBloc, AuthState>(
      '4. Istalgan to\'g\'ri email va parol bilan muvaffaqiyatli kiradi',
      build: () => AuthBloc(authRepository: MockAuthRepositoryImpl()),
      act: (bloc) => bloc.add(
        const LoginRequestedEvent(
          email: 'user@startup.uz',
          password: 'secretpassword',
        ),
      ),
      expect: () => [
        const AuthState(status: AuthStatus.loading, errorMessage: null),
        const AuthState(
          status: AuthStatus.authenticated,
          user: UserEntity(
            id: 'mock_user_1',
            email: 'user@startup.uz',
            name: 'user',
          ),
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      '5. "error@test.com" emaili bilan kirilganda ServerFailure yuzaga keladi',
      build: () => AuthBloc(authRepository: MockAuthRepositoryImpl()),
      act: (bloc) => bloc.add(
        const LoginRequestedEvent(
          email: 'error@test.com',
          password: 'secretpassword',
        ),
      ),
      expect: () => [
        const AuthState(status: AuthStatus.loading, errorMessage: null),
        const AuthState(
          status: AuthStatus.failure,
          errorMessage:
              'Serverda xatolik yuz berdi. Iltimos keyinroq qayta urining.',
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      '6. LogoutRequestedEvent yuborilganda [loading, unauthenticated] chiqaradi va token tozalanadi',
      build: () {
        when(() => mockAuthRepository.logout()).thenAnswer((_) async {});
        return authBloc;
      },
      act: (bloc) => bloc.add(const LogoutRequestedEvent()),
      expect: () => [
        const AuthState(status: AuthStatus.loading, errorMessage: null),
        const AuthState(status: AuthStatus.unauthenticated, user: null, errorMessage: null),
      ],
      verify: (_) {
        verify(() => mockAuthRepository.logout()).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      '7. CheckAuthStatusEvent sessiyada foydalanuvchi bo\'lsa [loading, authenticated] chiqaradi',
      build: () {
        when(() => mockAuthRepository.getCurrentUser()).thenAnswer((_) async => testUser);
        return authBloc;
      },
      act: (bloc) => bloc.add(const CheckAuthStatusEvent()),
      expect: () => [
        const AuthState(status: AuthStatus.loading, errorMessage: null),
        const AuthState(status: AuthStatus.authenticated, user: testUser),
      ],
    );

    test(
      '8. Logout idempotent ishlaydi va barcha bloc holatlari (profil, tashkilot, forgot password) tozalanadi',
      () async {
        final sessionManager = SessionManager();
        final orgStorage = _TestOrgStorage();
        final profileBloc = ProfileBloc(profileRepository: _MockProfileRepository());
        final orgBloc = OrganizationBloc(
          organizationRepository: _MockOrganizationRepository(),
          organizationStorage: orgStorage,
        );
        final forgotBloc = ForgotPasswordBloc(authRepository: mockAuthRepository);

        profileBloc.emit(
          const ProfileState(
            status: ProfileStatus.loaded,
            profile: UserProfile(id: '1', name: 'Ali', email: 'ali@test.uz'),
          ),
        );
        orgBloc.emit(
          const OrganizationState(
            status: OrganizationStatus.loaded,
            organizations: [Organization(id: 'org_1', name: 'TechCorp')],
            selectedOrganization: Organization(id: 'org_1', name: 'TechCorp'),
          ),
        );
        forgotBloc.emit(
          const ForgotPasswordState(
            status: ForgotPasswordStatus.success,
            step: ForgotPasswordStep.verifyCode,
            email: 'ali@test.uz',
          ),
        );

        when(() => mockAuthRepository.logout()).thenAnswer((_) async {});

        final bloc = AuthBloc(
          authRepository: mockAuthRepository,
          sessionManager: sessionManager,
          onLoggedOut: () {
            profileBloc.add(const ResetProfileEvent());
            orgBloc.add(const ResetOrganizationsEvent());
            forgotBloc.add(const ResetForgotPasswordFlowEvent());
          },
        );
        bloc.emit(const AuthState(status: AuthStatus.authenticated, user: testUser));

        bloc.add(const LogoutRequestedEvent());
        bloc.add(const LogoutRequestedEvent());
        await Future<void>.delayed(const Duration(milliseconds: 30));

        verify(() => mockAuthRepository.logout()).called(1);
        expect(bloc.state, const AuthState(status: AuthStatus.unauthenticated));
        expect(profileBloc.state, const ProfileState());
        expect(orgBloc.state, const OrganizationState());
        expect(forgotBloc.state, const ForgotPasswordState());
        expect(await orgStorage.getOrganizationId(), isNull);
        expect(sessionManager.epoch, 1);

        await bloc.close();
        await profileBloc.close();
        await orgBloc.close();
        await forgotBloc.close();
      },
    );

    test(
      '9. SessionCheckRequestedEvent faqat bir marta bajariladi',
      () async {
        when(() => mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => testUser);

        final bloc = AuthBloc(authRepository: mockAuthRepository);
        bloc.add(const SessionCheckRequestedEvent());
        bloc.add(const SessionCheckRequestedEvent());
        await Future<void>.delayed(const Duration(milliseconds: 30));

        verify(() => mockAuthRepository.getCurrentUser()).called(1);
        expect(bloc.state.status, AuthStatus.authenticated);
        await bloc.close();
      },
    );

    test(
      '10. Login va Logout bir vaqtda bajarilganda kechikkan login sessiyani qayta tiklamaydi',
      () async {
        final loginCompleter = Completer<UserEntity>();
        final sessionManager = SessionManager();
        when(
          () => mockAuthRepository.login(
            email: 'test@example.com',
            password: 'password123',
          ),
        ).thenAnswer((_) => loginCompleter.future);
        when(() => mockAuthRepository.logout()).thenAnswer((_) async {});

        final bloc = AuthBloc(
          authRepository: mockAuthRepository,
          sessionManager: sessionManager,
        );
        addTearDown(bloc.close);

        bloc.add(
          const LoginRequestedEvent(
            email: 'test@example.com',
            password: 'password123',
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 15));
        expect(bloc.state.status, AuthStatus.loading);

        // Login kutayotgan paytda logout chaqiriladi
        bloc.add(const LogoutRequestedEvent());
        await Future<void>.delayed(const Duration(milliseconds: 15));
        expect(bloc.state.status, AuthStatus.unauthenticated);

        // Endi eski login javobi keladi -> sessiya authenticated ga o'tmasligi shart
        loginCompleter.complete(testUser);
        await Future<void>.delayed(const Duration(milliseconds: 30));

        expect(bloc.state.status, AuthStatus.unauthenticated);
        expect(bloc.state.user, isNull);
      },
    );

    test(
      '11. Logout ketayotganda yangi Login boshlansa, logout tugagach yangi login muvaffaqiyatli o\'tadi',
      () async {
        final logoutCompleter = Completer<void>();
        when(() => mockAuthRepository.logout())
            .thenAnswer((_) => logoutCompleter.future);
        when(
          () => mockAuthRepository.login(
            email: 'test@example.com',
            password: 'password123',
          ),
        ).thenAnswer((_) async => testUser);

        final bloc = AuthBloc(authRepository: mockAuthRepository);
        addTearDown(bloc.close);
        bloc.emit(
          const AuthState(status: AuthStatus.authenticated, user: testUser),
        );

        bloc.add(const LogoutRequestedEvent());
        await Future<void>.delayed(const Duration(milliseconds: 10));

        bloc.add(
          const LoginRequestedEvent(
            email: 'test@example.com',
            password: 'password123',
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 10));

        logoutCompleter.complete();
        await Future<void>.delayed(const Duration(milliseconds: 30));

        expect(bloc.state.status, AuthStatus.authenticated);
        expect(bloc.state.user, testUser);
      },
    );
  });
}
