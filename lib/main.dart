import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:startup_app/app.dart';
import 'package:startup_app/core/bloc/app_bloc_observer.dart';
import 'package:startup_app/core/config/app_config.dart';
import 'package:startup_app/core/network/api_endpoints.dart';
import 'package:startup_app/core/network/dio_client.dart';
import 'package:startup_app/core/network/session_manager.dart';
import 'package:startup_app/core/storage/organization_storage.dart';
import 'package:startup_app/core/storage/token_storage.dart';
import 'package:startup_app/core/theme/theme_cubit.dart';
import 'package:startup_app/core/widgets/configuration_error_app.dart';
import 'package:startup_app/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:startup_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:startup_app/features/auth/data/repositories/mock_auth_repository_impl.dart';
import 'package:startup_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:startup_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:startup_app/features/auth/presentation/bloc/forgot_password_bloc.dart';
import 'package:startup_app/features/organization/data/datasources/organization_remote_data_source.dart';
import 'package:startup_app/features/organization/data/repositories/organization_repository_impl.dart';
import 'package:startup_app/features/organization/presentation/bloc/organization_bloc.dart';
import 'package:startup_app/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:startup_app/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:startup_app/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:startup_app/features/tasks/data/datasources/task_remote_data_source.dart';
import 'package:startup_app/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:startup_app/features/tasks/presentation/bloc/tasks_bloc.dart';

const bool useMock = bool.fromEnvironment('USE_MOCK', defaultValue: false);

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final configError = AppConfigValidator.validate(
    useMock: useMock,
    isReleaseMode: kReleaseMode,
    apiBaseUrl: ApiEndpoints.resolvedBaseUrl,
  );
  if (configError != null) {
    runApp(ConfigurationErrorApp(message: configError));
    return;
  }

  final blocObserver = buildAppBlocObserver(isReleaseMode: kReleaseMode);
  if (blocObserver != null) {
    Bloc.observer = blocObserver;
  }

  final sessionManager = SessionManager();
  final tokenStorage = SecureTokenStorage();
  final organizationStorage = SharedPreferencesOrganizationStorage();

  late final AuthBloc authBloc;
  late final ForgotPasswordBloc forgotPasswordBloc;
  late final ProfileBloc profileBloc;
  late final OrganizationBloc organizationBloc;
  late final TasksBloc tasksBloc;

  late final AuthRepository authRepository;
  late final ProfileRemoteDataSource profileRemoteDataSource;
  late final OrganizationRemoteDataSource organizationRemoteDataSource;
  late final TaskRemoteDataSource taskRemoteDataSource;

  if (useMock) {
    authRepository = MockAuthRepositoryImpl(
      tokenStorage: tokenStorage,
      organizationStorage: organizationStorage,
    );
    profileRemoteDataSource = MockProfileRemoteDataSourceImpl();
    organizationRemoteDataSource = MockOrganizationRemoteDataSourceImpl();
    taskRemoteDataSource = MockTaskRemoteDataSourceImpl(
      organizationStorage: organizationStorage,
    );
  } else {
    final dioClient = DioClient(
      tokenStorage: tokenStorage,
      organizationStorage: organizationStorage,
      sessionManager: sessionManager,
      onUnauthorized: () {
        authBloc.add(const LogoutRequestedEvent());
      },
      onOrganizationAccessDenied: () {
        organizationBloc.add(const ClearOrganizationEvent());
      },
    );
    authRepository = AuthRepositoryImpl(
      remoteDataSource: AuthRemoteDataSourceImpl(client: dioClient),
      tokenStorage: tokenStorage,
      organizationStorage: organizationStorage,
      tokenRefresher: dioClient.authInterceptor.tokenRefresher,
    );
    profileRemoteDataSource = ProfileRemoteDataSourceImpl(client: dioClient);
    organizationRemoteDataSource = OrganizationRemoteDataSourceImpl(
      client: dioClient,
    );
    taskRemoteDataSource = TaskRemoteDataSourceImpl(client: dioClient);
  }

  final profileRepository = ProfileRepositoryImpl(
    remoteDataSource: profileRemoteDataSource,
  );
  final organizationRepository = OrganizationRepositoryImpl(
    remoteDataSource: organizationRemoteDataSource,
  );
  final taskRepository = TaskRepositoryImpl(
    remoteDataSource: taskRemoteDataSource,
  );

  profileBloc = ProfileBloc(profileRepository: profileRepository);
  tasksBloc = TasksBloc(taskRepository: taskRepository);
  forgotPasswordBloc = ForgotPasswordBloc(authRepository: authRepository);
  organizationBloc = OrganizationBloc(
    organizationRepository: organizationRepository,
    organizationStorage: organizationStorage,
    sessionManager: sessionManager,
    onOrganizationChanged: () {
      profileBloc.add(const ResetProfileEvent());
      tasksBloc.add(const ResetTasksEvent());
    },
  );
  authBloc = AuthBloc(
    authRepository: authRepository,
    sessionManager: sessionManager,
    tokenStorage: tokenStorage,
    organizationStorage: organizationStorage,
    onLoggedOut: () {
      profileBloc.add(const ResetProfileEvent());
      organizationBloc.add(const ResetOrganizationsEvent());
      tasksBloc.add(const ResetTasksEvent());
      forgotPasswordBloc.add(const ResetForgotPasswordFlowEvent());
    },
  )..add(const SessionCheckRequestedEvent());

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (context) => authBloc,
        ),
        BlocProvider<ForgotPasswordBloc>(
          create: (context) => forgotPasswordBloc,
        ),
        BlocProvider<ProfileBloc>(
          create: (context) => profileBloc,
        ),
        BlocProvider<OrganizationBloc>(
          create: (context) => organizationBloc,
        ),
        BlocProvider<TasksBloc>(
          create: (context) => tasksBloc,
        ),
        BlocProvider<ThemeCubit>(
          create: (context) => ThemeCubit(),
        ),
      ],
      child: const App(),
    ),
  );
}
