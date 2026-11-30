import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_app/core/router/app_routes.dart';
import 'package:startup_app/core/router/not_found_screen.dart';
import 'package:startup_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:startup_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:startup_app/features/auth/presentation/bloc/forgot_password_bloc.dart';
import 'package:startup_app/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:startup_app/features/auth/presentation/screens/home_screen.dart';
import 'package:startup_app/features/auth/presentation/screens/login_screen.dart';
import 'package:startup_app/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:startup_app/features/auth/presentation/screens/splash_screen.dart';
import 'package:startup_app/features/auth/presentation/screens/verify_code_screen.dart';
import 'package:startup_app/features/organization/presentation/bloc/organization_bloc.dart';
import 'package:startup_app/features/organization/presentation/screens/organization_select_screen.dart';
import 'package:startup_app/features/profile/presentation/screens/profile_screen.dart';

class GoRouterRefreshStream extends ChangeNotifier {
  late final StreamSubscription<dynamic> _subscription;

  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen(
          (dynamic _) => notifyListeners(),
        );
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

class AppRouter {
  AppRouter._();

  /// Login bo'lmasdan ochiladigan ochiq auth marshrutlari.
  static const Set<String> unauthenticatedPublicRoutes = {
    AppRoutes.login,
    AppRoutes.forgotPassword,
    AppRoutes.verifyCode,
    AppRoutes.resetPassword,
  };

  /// Biznes sahifalaridan tashqari ochiq marshrutlar (tashkilot tanlanmasdan kirish mumkin).
  static const Set<String> publicRoutes = {
    AppRoutes.splash,
    AppRoutes.login,
    AppRoutes.forgotPassword,
    AppRoutes.verifyCode,
    AppRoutes.resetPassword,
    AppRoutes.organization,
  };

  static GoRouter createRouter(
    AuthBloc authBloc, {
    OrganizationBloc? organizationBloc,
  }) {
    final Listenable refreshListenable = organizationBloc != null
        ? Listenable.merge([
            GoRouterRefreshStream(authBloc.stream),
            GoRouterRefreshStream(organizationBloc.stream),
          ])
        : GoRouterRefreshStream(authBloc.stream);

    return GoRouter(
      initialLocation: AppRoutes.splash,
      refreshListenable: refreshListenable,
      redirect: (context, state) {
        if (state.error != null) {
          return null;
        }

        final status = authBloc.state.status;
        final location = state.matchedLocation;

        final isSplash = location == AppRoutes.splash;
        final isUnauthenticatedPublic =
            unauthenticatedPublicRoutes.contains(location);

        if (status == AuthStatus.initial ||
            (status == AuthStatus.loading && isSplash)) {
          return isSplash ? null : AppRoutes.splash;
        }

        final isAuthenticated = status == AuthStatus.authenticated;

        if (!isAuthenticated) {
          return isUnauthenticatedPublic ? null : AppRoutes.login;
        }

        if (organizationBloc != null &&
            organizationBloc.state.selectedOrganization == null) {
          if (!publicRoutes.contains(location) ||
              isSplash ||
              isUnauthenticatedPublic) {
            return AppRoutes.organization;
          }
          return null;
        }

        if (isSplash || isUnauthenticatedPublic) {
          return AppRoutes.home;
        }

        return null;
      },
      routes: [
        GoRoute(
          path: AppRoutes.splash,
          name: AppRoutes.splashName,
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: AppRoutes.login,
          name: AppRoutes.loginName,
          builder: (context, state) => const LoginScreen(),
        ),
        ShellRoute(
          builder: (context, state, child) => _ForgotPasswordFlowScope(
            authRepository: authBloc.authRepository,
            child: child,
          ),
          routes: [
            GoRoute(
              path: AppRoutes.forgotPassword,
              name: AppRoutes.forgotPasswordName,
              builder: (context, state) => const ForgotPasswordScreen(),
            ),
            GoRoute(
              path: AppRoutes.verifyCode,
              name: AppRoutes.verifyCodeName,
              builder: (context, state) => const VerifyCodeScreen(),
            ),
            GoRoute(
              path: AppRoutes.resetPassword,
              name: AppRoutes.resetPasswordName,
              builder: (context, state) => const ResetPasswordScreen(),
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.organization,
          name: AppRoutes.organizationName,
          builder: (context, state) => const OrganizationSelectScreen(),
        ),
        GoRoute(
          path: AppRoutes.home,
          name: AppRoutes.homeName,
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: AppRoutes.profile,
          name: AppRoutes.profileName,
          builder: (context, state) => const ProfileScreen(),
        ),
      ],
      errorBuilder: (context, state) => NotFoundScreen(
        uri: state.uri.toString(),
      ),
    );
  }
}

class _ForgotPasswordFlowScope extends StatefulWidget {
  final AuthRepository authRepository;
  final Widget child;

  const _ForgotPasswordFlowScope({
    required this.authRepository,
    required this.child,
  });

  @override
  State<_ForgotPasswordFlowScope> createState() =>
      _ForgotPasswordFlowScopeState();
}

class _ForgotPasswordFlowScopeState extends State<_ForgotPasswordFlowScope> {
  late final ForgotPasswordBloc _bloc;

  @override
  void initState() {
    super.initState();
    _bloc = ForgotPasswordBloc(authRepository: widget.authRepository);
  }

  @override
  void dispose() {
    _bloc.add(const ResetForgotPasswordFlowEvent());
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ForgotPasswordBloc>.value(
      value: _bloc,
      child: widget.child,
    );
  }
}
