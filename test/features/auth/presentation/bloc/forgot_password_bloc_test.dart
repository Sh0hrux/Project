import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:startup_app/core/router/app_router.dart';
import 'package:startup_app/core/router/app_routes.dart';
import 'package:startup_app/features/auth/data/repositories/mock_auth_repository_impl.dart';
import 'package:startup_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:startup_app/features/auth/presentation/bloc/forgot_password_bloc.dart';

void main() {
  group('ForgotPasswordBloc Unit Tests', () {
    late MockAuthRepositoryImpl mockAuthRepository;

    setUp(() {
      mockAuthRepository = MockAuthRepositoryImpl();
    });

    blocTest<ForgotPasswordBloc, ForgotPasswordState>(
      '1. Token so\'rovi yuborilganda step verifyCode ga o\'tadi',
      build: () => ForgotPasswordBloc(authRepository: mockAuthRepository),
      act: (bloc) =>
          bloc.add(const SendResetCodeEvent(email: 'user@startup.uz')),
      expect: () => [
        const ForgotPasswordState(
          status: ForgotPasswordStatus.loading,
          step: ForgotPasswordStep.enterEmail,
        ),
        const ForgotPasswordState(
          status: ForgotPasswordStatus.success,
          step: ForgotPasswordStep.verifyCode,
          email: 'user@startup.uz',
        ),
      ],
    );

    blocTest<ForgotPasswordBloc, ForgotPasswordState>(
      '2. Yaroqsiz tiklash tokeni kiritilganda failure holati chiqadi',
      build: () => ForgotPasswordBloc(authRepository: mockAuthRepository),
      seed: () => const ForgotPasswordState(
        step: ForgotPasswordStep.verifyCode,
        email: 'user@startup.uz',
      ),
      act: (bloc) => bloc.add(const VerifyResetCodeEvent(code: 'short')),
      expect: () => [
        const ForgotPasswordState(
          status: ForgotPasswordStatus.loading,
          step: ForgotPasswordStep.verifyCode,
          email: 'user@startup.uz',
        ),
        const ForgotPasswordState(
          status: ForgotPasswordStatus.failure,
          step: ForgotPasswordStep.verifyCode,
          email: '',
          code: '',
          errorMessage: 'Tiklash tokeni yaroqsiz yoki muddati o\'tgan',
        ),
      ],
    );

    blocTest<ForgotPasswordBloc, ForgotPasswordState>(
      '3. Yaroqli token va yangi kuchli parol o\'rnatilganda completed bo\'ladi va token/email tozalanadi',
      build: () => ForgotPasswordBloc(authRepository: mockAuthRepository),
      seed: () => const ForgotPasswordState(
        step: ForgotPasswordStep.verifyCode,
        email: 'user@startup.uz',
      ),
      act: (bloc) async {
        bloc.add(
          const VerifyResetCodeEvent(code: 'valid_reset_token_2026'),
        );
        await Future.delayed(Duration.zero);
        bloc.add(
          const ResetPasswordSubmittedEvent(newPassword: 'NewPass#2026'),
        );
      },
      expect: () => [
        const ForgotPasswordState(
          status: ForgotPasswordStatus.loading,
          step: ForgotPasswordStep.verifyCode,
          email: 'user@startup.uz',
        ),
        const ForgotPasswordState(
          status: ForgotPasswordStatus.success,
          step: ForgotPasswordStep.resetPassword,
          email: 'user@startup.uz',
          code: 'valid_reset_token_2026',
        ),
        const ForgotPasswordState(
          status: ForgotPasswordStatus.loading,
          step: ForgotPasswordStep.resetPassword,
          email: 'user@startup.uz',
          code: 'valid_reset_token_2026',
        ),
        const ForgotPasswordState(
          status: ForgotPasswordStatus.success,
          step: ForgotPasswordStep.completed,
          email: '',
          code: '',
        ),
      ],
    );

    blocTest<ForgotPasswordBloc, ForgotPasswordState>(
      '4. Bekor qilinganda (ResetForgotPasswordFlowEvent) token va email state dan tozalanadi',
      build: () => ForgotPasswordBloc(authRepository: mockAuthRepository),
      seed: () => const ForgotPasswordState(
        status: ForgotPasswordStatus.success,
        step: ForgotPasswordStep.resetPassword,
        email: 'user@startup.uz',
        code: 'valid_reset_token_2026',
      ),
      act: (bloc) => bloc.add(const ResetForgotPasswordFlowEvent()),
      expect: () => [const ForgotPasswordState()],
    );

    testWidgets(
      '5. Ekran yopilganda ForgotPasswordBloc close bo\'ladi, UI da Mock yozuvi yo\'q',
      (tester) async {
        final authBloc = AuthBloc(authRepository: mockAuthRepository);
        addTearDown(authBloc.close);
        authBloc.emit(const AuthState(status: AuthStatus.unauthenticated));
        final router = AppRouter.createRouter(authBloc);

        await tester.pumpWidget(
          BlocProvider<AuthBloc>.value(
            value: authBloc,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        router.push(AppRoutes.forgotPassword);
        await tester.pumpAndSettle();

        final forgotContext =
            tester.element(find.byKey(const Key('forgot_email_input')));
        final firstBloc = forgotContext.read<ForgotPasswordBloc>();

        await tester.enterText(
          find.byKey(const Key('forgot_email_input')),
          'user@startup.uz',
        );
        await tester.tap(find.byKey(const Key('forgot_send_code_button')));
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(firstBloc.state.email, 'user@startup.uz');
        expect(find.byKey(const Key('verify_code_input')), findsOneWidget);
        expect(find.textContaining('Mock'), findsNothing);

        // Login ga qaytib oqimni yopish -> bloc close bo'lishi kerak
        router.go(AppRoutes.login);
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(firstBloc.isClosed, isTrue);

        // Qayta ochilganda yangi toza ForgotPasswordBloc yaratiladi
        router.push(AppRoutes.forgotPassword);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        final secondContext =
            tester.element(find.byKey(const Key('forgot_email_input')));
        final secondBloc = secondContext.read<ForgotPasswordBloc>();
        expect(identical(firstBloc, secondBloc), isFalse);
        expect(secondBloc.state, const ForgotPasswordState());
      },
    );
  });
}
