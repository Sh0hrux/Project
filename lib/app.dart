import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_app/core/router/app_router.dart';
import 'package:startup_app/core/theme/app_theme.dart';
import 'package:startup_app/core/theme/theme_cubit.dart';
import 'package:startup_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:startup_app/features/organization/presentation/bloc/organization_bloc.dart';

class App extends StatefulWidget {
  final AuthBloc? authBloc;
  final ThemeCubit? themeCubit;
  final OrganizationBloc? organizationBloc;

  const App({
    super.key,
    this.authBloc,
    this.themeCubit,
    this.organizationBloc,
  });

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AuthBloc _authBloc;
  OrganizationBloc? _organizationBloc;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authBloc = widget.authBloc ?? context.read<AuthBloc>();
    _organizationBloc = widget.organizationBloc;
    if (_organizationBloc == null) {
      try {
        _organizationBloc = context.read<OrganizationBloc>();
      } catch (_) {
        _organizationBloc = null;
      }
    }

    _router = AppRouter.createRouter(
      _authBloc,
      organizationBloc: _organizationBloc,
    );

    if (_authBloc.state.status == AuthStatus.initial &&
        !_authBloc.hasCheckedSession) {
      _authBloc.add(const SessionCheckRequestedEvent());
    }
  }

  @override
  Widget build(BuildContext context) {
    ThemeMode themeMode = ThemeMode.system;
    if (widget.themeCubit != null) {
      themeMode = widget.themeCubit!.state;
    } else {
      try {
        themeMode = context.watch<ThemeCubit>().state;
      } catch (_) {
        themeMode = ThemeMode.system;
      }
    }

    return BlocListener<AuthBloc, AuthState>(
      bloc: _authBloc,
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == AuthStatus.authenticated &&
            _organizationBloc != null &&
            _organizationBloc!.state.status == OrganizationStatus.initial) {
          _organizationBloc!.add(const LoadOrganizationsEvent());
        }
      },
      child: MaterialApp.router(
        title: 'Startup App',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        routerConfig: _router,
      ),
    );
  }
}
