import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:startup_app/core/error/failures.dart';
import 'package:startup_app/core/storage/organization_storage.dart';
import 'package:startup_app/core/theme/theme_cubit.dart';
import 'package:startup_app/features/auth/domain/entities/user_entity.dart';
import 'package:startup_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:startup_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:startup_app/features/auth/presentation/screens/home_screen.dart';
import 'package:startup_app/features/organization/domain/entities/organization.dart';
import 'package:startup_app/features/organization/domain/repositories/organization_repository.dart';
import 'package:startup_app/features/organization/presentation/bloc/organization_bloc.dart';
import 'package:startup_app/features/tasks/domain/entities/task_item.dart';
import 'package:startup_app/features/tasks/domain/repositories/task_repository.dart';
import 'package:startup_app/features/tasks/presentation/bloc/tasks_bloc.dart';

class _MockTaskRepository extends Mock implements TaskRepository {}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockOrgRepository extends Mock implements OrganizationRepository {}

class _FakeOrgStorage implements OrganizationStorage {
  String? _id = '1';

  @override
  Future<void> clear() async => _id = null;

  @override
  Future<String?> getOrganizationId() async => _id;

  @override
  Future<void> saveOrganizationId(String organizationId) async =>
      _id = organizationId;
}

void main() {
  late _MockTaskRepository mockTaskRepository;

  const sampleTasks = [
    TaskItem(
      id: '1',
      title: 'Mijozlar bazasini yangilash',
      description: 'CRM ma\'lumotlarini yangilash',
      assigneeId: '3',
      assigneeName: 'Dilnoza Rahimova',
      status: 'in_progress',
      priority: 'high',
      due: '2026-12-10',
      canManage: true,
      canAdvance: ['review'],
    ),
  ];

  setUp(() {
    mockTaskRepository = _MockTaskRepository();
  });

  group('TasksBloc Unit Tests', () {
    blocTest<TasksBloc, TasksState>(
      '1. LoadTasksEvent vazifalarni backenddan yuklaydi',
      build: () {
        when(() => mockTaskRepository.getTasks(status: null))
            .thenAnswer((_) async => sampleTasks);
        return TasksBloc(taskRepository: mockTaskRepository);
      },
      act: (bloc) => bloc.add(const LoadTasksEvent(organizationId: '1')),
      expect: () => [
        const TasksState(
          status: TasksStatus.loading,
          loadedOrganizationId: '1',
        ),
        const TasksState(
          status: TasksStatus.loaded,
          tasks: sampleTasks,
          loadedOrganizationId: '1',
        ),
      ],
    );

    blocTest<TasksBloc, TasksState>(
      '2. Internet uzilganda tushunarli NetworkFailure xabarini chiqaradi',
      build: () {
        when(() => mockTaskRepository.getTasks(status: null)).thenThrow(
          const NetworkFailure(
            message: "Serverga ulanishda vaqt tugadi yoki internet yo'q",
          ),
        );
        return TasksBloc(taskRepository: mockTaskRepository);
      },
      act: (bloc) => bloc.add(const LoadTasksEvent(organizationId: '1')),
      expect: () => [
        const TasksState(
          status: TasksStatus.loading,
          loadedOrganizationId: '1',
        ),
        const TasksState(
          status: TasksStatus.failure,
          loadedOrganizationId: '1',
          errorMessage: "Serverga ulanishda vaqt tugadi yoki internet yo'q",
        ),
      ],
    );

    test(
      '3. Tashkilot almashtirilganda (ResetTasksEvent) eski tashkilotning kechikkan javobi state ga tushmaydi',
      () async {
        final completer = Completer<List<TaskItem>>();
        when(() => mockTaskRepository.getTasks(status: null))
            .thenAnswer((_) => completer.future);

        final bloc = TasksBloc(taskRepository: mockTaskRepository);
        addTearDown(bloc.close);

        bloc.add(const LoadTasksEvent(organizationId: '1'));
        await Future<void>.delayed(const Duration(milliseconds: 10));

        // Foydalanuvchi tashkilotni almashtirdi -> ResetTasksEvent
        bloc.add(const ResetTasksEvent());
        await Future<void>.delayed(const Duration(milliseconds: 10));

        // Eski tashkilotning sekin javobi endi yetib keldi -> tashlab yuborilishi shart
        completer.complete(sampleTasks);
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(bloc.state, const TasksState());
        expect(bloc.state.tasks, isEmpty);
      },
    );

    blocTest<TasksBloc, TasksState>(
      '4. UpdateTaskStatusEvent vazifa holatini yangilaydi',
      build: () {
        when(
          () => mockTaskRepository.updateTaskStatus(
            taskId: '1',
            status: 'review',
            note: null,
          ),
        ).thenAnswer(
          (_) async => const TaskItem(
            id: '1',
            title: 'Mijozlar bazasini yangilash',
            description: 'CRM ma\'lumotlarini yangilash',
            assigneeId: '3',
            assigneeName: 'Dilnoza Rahimova',
            status: 'review',
            priority: 'high',
            due: '2026-12-10',
            canManage: true,
            canAdvance: ['done'],
          ),
        );
        return TasksBloc(taskRepository: mockTaskRepository);
      },
      seed: () => const TasksState(
        status: TasksStatus.loaded,
        tasks: sampleTasks,
        loadedOrganizationId: '1',
      ),
      act: (bloc) => bloc.add(
        const UpdateTaskStatusEvent(taskId: '1', status: 'review'),
      ),
      expect: () => [
        const TasksState(
          status: TasksStatus.loaded,
          tasks: sampleTasks,
          loadedOrganizationId: '1',
          updatingTaskId: '1',
        ),
        const TasksState(
          status: TasksStatus.loaded,
          tasks: [
            TaskItem(
              id: '1',
              title: 'Mijozlar bazasini yangilash',
              description: 'CRM ma\'lumotlarini yangilash',
              assigneeId: '3',
              assigneeName: 'Dilnoza Rahimova',
              status: 'review',
              priority: 'high',
              due: '2026-12-10',
              canManage: true,
              canAdvance: ['done'],
            ),
          ],
          loadedOrganizationId: '1',
        ),
      ],
    );
  });

  group('HomeScreen Tasks Widget Tests', () {
    testWidgets('5. HomeScreen backenddan kelgan vazifalarni chiqaradi', (tester) async {
      when(() => mockTaskRepository.getTasks(status: null))
          .thenAnswer((_) async => sampleTasks);

      final authBloc = AuthBloc(authRepository: _MockAuthRepository());
      addTearDown(authBloc.close);
      authBloc.emit(
        const AuthState(
          status: AuthStatus.authenticated,
          user: UserEntity(
            id: '1',
            email: 'admin@aiops.uz',
            name: 'Aziza Karimova',
          ),
        ),
      );

      final orgBloc = OrganizationBloc(
        organizationRepository: _MockOrgRepository(),
        organizationStorage: _FakeOrgStorage(),
      );
      addTearDown(orgBloc.close);
      orgBloc.emit(
        const OrganizationState(
          status: OrganizationStatus.loaded,
          organizations: [Organization(id: '1', name: 'AI Ops', role: 'admin')],
          selectedOrganization:
              Organization(id: '1', name: 'AI Ops', role: 'admin'),
        ),
      );

      final tasksBloc = TasksBloc(taskRepository: mockTaskRepository);
      addTearDown(tasksBloc.close);

      final themeCubit = ThemeCubit();
      addTearDown(themeCubit.close);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: authBloc),
            BlocProvider<OrganizationBloc>.value(value: orgBloc),
            BlocProvider<TasksBloc>.value(value: tasksBloc),
            BlocProvider<ThemeCubit>.value(value: themeCubit),
          ],
          child: const MaterialApp(home: HomeScreen()),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('AI Ops'), findsOneWidget);
      expect(find.text('Vazifalar'), findsOneWidget);
      expect(find.text('Mijozlar bazasini yangilash'), findsOneWidget);
      expect(find.text('Dilnoza Rahimova'), findsOneWidget);
    });

    testWidgets(
      '6. Review vazifani Jarayonda ga qaytarish dialogi yopilganda xato (dispose/_dependents) bermaydi',
      (tester) async {
        const reviewTask = TaskItem(
          id: '2',
          title: 'Oylik savdo hisoboti',
          assigneeId: '3',
          assigneeName: 'Dilnoza Rahimova',
          status: 'review',
          priority: 'medium',
          due: '2026-12-09',
          canManage: true,
          canAdvance: ['done', 'in_progress'],
        );

        when(() => mockTaskRepository.getTasks(status: null))
            .thenAnswer((_) async => const [reviewTask]);
        when(
          () => mockTaskRepository.updateTaskStatus(
            taskId: '2',
            status: 'in_progress',
            note: 'Qayta tekshiring',
          ),
        ).thenAnswer(
          (_) async => const TaskItem(
            id: '2',
            title: 'Oylik savdo hisoboti',
            assigneeId: '3',
            assigneeName: 'Dilnoza Rahimova',
            status: 'in_progress',
            priority: 'medium',
            due: '2026-12-09',
            note: 'Qayta tekshiring',
          ),
        );

        final authBloc = AuthBloc(authRepository: _MockAuthRepository());
        addTearDown(authBloc.close);
        authBloc.emit(
          const AuthState(
            status: AuthStatus.authenticated,
            user: UserEntity(id: '1', email: 'admin@aiops.uz'),
          ),
        );

        final orgBloc = OrganizationBloc(
          organizationRepository: _MockOrgRepository(),
          organizationStorage: _FakeOrgStorage(),
        );
        addTearDown(orgBloc.close);
        orgBloc.emit(
          const OrganizationState(
            status: OrganizationStatus.loaded,
            organizations: [Organization(id: '1', name: 'AI Ops')],
            selectedOrganization: Organization(id: '1', name: 'AI Ops'),
          ),
        );

        final tasksBloc = TasksBloc(taskRepository: mockTaskRepository);
        addTearDown(tasksBloc.close);

        final themeCubit = ThemeCubit();
        addTearDown(themeCubit.close);

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: authBloc),
              BlocProvider<OrganizationBloc>.value(value: orgBloc),
              BlocProvider<TasksBloc>.value(value: tasksBloc),
              BlocProvider<ThemeCubit>.value(value: themeCubit),
            ],
            child: const MaterialApp(home: HomeScreen()),
          ),
        );

        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('task_advance_2_in_progress')));
        await tester.pumpAndSettle();

        expect(find.text('Qaytarish izohi'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('return_note_input')),
          'Qayta tekshiring',
        );
        await tester.tap(find.byKey(const Key('return_note_submit_button')));
        await tester.pumpAndSettle();

        verify(
          () => mockTaskRepository.updateTaskStatus(
            taskId: '2',
            status: 'in_progress',
            note: 'Qayta tekshiring',
          ),
        ).called(1);
        expect(find.text('Izoh: Qayta tekshiring'), findsOneWidget);
      },
    );
  });
}
