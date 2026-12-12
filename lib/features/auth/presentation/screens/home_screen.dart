import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_app/core/router/app_routes.dart';
import 'package:startup_app/core/theme/theme_cubit.dart';
import 'package:startup_app/core/widgets/empty_view.dart';
import 'package:startup_app/core/widgets/error_view.dart';
import 'package:startup_app/core/widgets/loading_indicator.dart';
import 'package:startup_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:startup_app/features/organization/domain/entities/organization.dart';
import 'package:startup_app/features/organization/presentation/bloc/organization_bloc.dart';
import 'package:startup_app/features/tasks/domain/entities/task_item.dart';
import 'package:startup_app/features/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:startup_app/features/tasks/presentation/widgets/task_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _lastRequestedOrgId;

  static const List<({String? value, String label})> _filters = [
    (value: null, label: 'Barchasi'),
    (value: 'todo', label: 'Yangi'),
    (value: 'in_progress', label: 'Jarayonda'),
    (value: 'review', label: 'Tekshiruvda'),
    (value: 'done', label: 'Bajarildi'),
  ];

  void _onLogout(BuildContext context) {
    context.read<AuthBloc>().add(const LogoutRequestedEvent());
  }

  TasksBloc? _tryReadTasksBloc(BuildContext context) {
    try {
      return context.read<TasksBloc>();
    } catch (_) {
      return null;
    }
  }

  void _ensureTasksLoaded(BuildContext context, Organization? selectedOrg) {
    if (selectedOrg == null) return;
    final tasksBloc = _tryReadTasksBloc(context);
    if (tasksBloc == null) return;

    final state = tasksBloc.state;
    if (state.status == TasksStatus.initial) {
      _lastRequestedOrgId = null;
    }
    final needsLoad = (state.status == TasksStatus.initial ||
            state.loadedOrganizationId != selectedOrg.id) &&
        _lastRequestedOrgId != selectedOrg.id;

    if (needsLoad) {
      _lastRequestedOrgId = selectedOrg.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        tasksBloc.add(LoadTasksEvent(organizationId: selectedOrg.id));
      });
    }
  }

  Future<void> _onAdvanceStatus(
    BuildContext context,
    TaskItem task,
    String nextStatus,
  ) async {
    final tasksBloc = _tryReadTasksBloc(context);
    if (tasksBloc == null) return;

    String? note;
    if (task.status == 'review' && nextStatus == 'in_progress') {
      note = await _showReturnNoteDialog(context);
      if (note == null || !mounted) return;
    }

    tasksBloc.add(
      UpdateTaskStatusEvent(
        taskId: task.id,
        status: nextStatus,
        note: note,
      ),
    );
  }

  Future<String?> _showReturnNoteDialog(BuildContext context) {
    return showDialog<String>(
      context: context,
      builder: (_) => const _ReturnNoteDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Organization? selectedOrg;
    try {
      selectedOrg =
          context.watch<OrganizationBloc>().state.selectedOrganization;
    } catch (_) {
      selectedOrg = null;
    }

    if (selectedOrg == null) {
      _lastRequestedOrgId = null;
    } else {
      _ensureTasksLoaded(context, selectedOrg);
    }

    final tasksBloc = _tryReadTasksBloc(context);

    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        final user = authState.user;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Bosh sahifa'),
            actions: [
              IconButton(
                key: const Key('home_profile_button'),
                tooltip: 'Profil',
                icon: const Icon(Icons.person_outline),
                onPressed: () {
                  context.push(AppRoutes.profile);
                },
              ),
              IconButton(
                tooltip: 'Mavzuni almashtirish',
                icon: const Icon(Icons.brightness_6),
                onPressed: () {
                  context.read<ThemeCubit>().toggleTheme();
                },
              ),
              IconButton(
                tooltip: 'Chiqish',
                icon: const Icon(Icons.logout),
                onPressed: () => _onLogout(context),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor:
                                theme.colorScheme.primaryContainer,
                            child: Icon(
                              Icons.business_outlined,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  selectedOrg?.name ?? 'Tashkilot tanlanmagan',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  user?.name?.isNotEmpty == true
                                      ? '${user!.name} • ${user.email}'
                                      : (user?.email ?? 'Foydalanuvchi'),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          TextButton.icon(
                            key: const Key('switch_organization_button'),
                            onPressed: () {
                              context.push(AppRoutes.organization);
                            },
                            icon: const Icon(Icons.swap_horiz, size: 18),
                            label: Text(
                              selectedOrg != null ? 'Almashtirish' : 'Tanlash',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (tasksBloc != null)
                  Expanded(
                    child: BlocBuilder<TasksBloc, TasksState>(
                      bloc: tasksBloc,
                      builder: (context, tasksState) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Vazifalar',
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  IconButton(
                                    key: const Key('tasks_refresh_button'),
                                    tooltip: 'Yangilash',
                                    icon: const Icon(Icons.refresh),
                                    onPressed: () {
                                      tasksBloc.add(
                                        LoadTasksEvent(
                                          statusFilter: tasksState.statusFilter,
                                          organizationId: selectedOrg?.id,
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(
                              height: 44,
                              child: ListView.separated(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                scrollDirection: Axis.horizontal,
                                itemCount: _filters.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (context, index) {
                                  final filter = _filters[index];
                                  final isSelected =
                                      tasksState.statusFilter == filter.value;
                                  return FilterChip(
                                    key: Key(
                                      'task_filter_${filter.value ?? 'all'}',
                                    ),
                                    label: Text(filter.label),
                                    selected: isSelected,
                                    onSelected: (_) {
                                      tasksBloc.add(
                                        LoadTasksEvent(
                                          statusFilter: filter.value,
                                          organizationId: selectedOrg?.id,
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 8),
                            Expanded(
                              child: _buildTasksBody(
                                context,
                                tasksBloc,
                                tasksState,
                                selectedOrg,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  )
                else
                  const Expanded(
                    child: Center(
                      child: Text('Muvaffaqiyatli kirdingiz!'),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTasksBody(
    BuildContext context,
    TasksBloc tasksBloc,
    TasksState state,
    Organization? selectedOrg,
  ) {
    if (state.status == TasksStatus.loading && state.tasks.isEmpty) {
      return const LoadingIndicator(message: 'Vazifalar yuklanmoqda...');
    }

    if (state.status == TasksStatus.failure && state.tasks.isEmpty) {
      return ErrorView(
        message: state.errorMessage ?? 'Vazifalarni yuklashda xatolik',
        onRetry: () {
          tasksBloc.add(
            LoadTasksEvent(
              statusFilter: state.statusFilter,
              organizationId: selectedOrg?.id,
            ),
          );
        },
      );
    }

    if (state.tasks.isEmpty) {
      return EmptyView(
        title: 'Vazifalar topilmadi',
        message: "Hozircha bu tashkilotda ko'rsatiladigan vazifalar yo'q",
        actionText: 'Qayta yuklash',
        onAction: () {
          tasksBloc.add(
            LoadTasksEvent(
              statusFilter: state.statusFilter,
              organizationId: selectedOrg?.id,
            ),
          );
        },
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        tasksBloc.add(
          LoadTasksEvent(
            statusFilter: state.statusFilter,
            organizationId: selectedOrg?.id,
          ),
        );
      },
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        itemCount: state.tasks.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final task = state.tasks[index];
          return TaskCard(
            task: task,
            isUpdating: state.updatingTaskId == task.id,
            onAdvanceStatus: (nextStatus) =>
                _onAdvanceStatus(context, task, nextStatus),
          );
        },
      ),
    );
  }
}

class _ReturnNoteDialog extends StatefulWidget {
  const _ReturnNoteDialog();

  @override
  State<_ReturnNoteDialog> createState() => _ReturnNoteDialogState();
}

class _ReturnNoteDialogState extends State<_ReturnNoteDialog> {
  final _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onSubmit() {
    final text = _controller.text.trim();
    if (text.length < 3) {
      setState(() {
        _errorText = 'Kamida 3 ta belgi kiriting';
      });
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Qaytarish izohi'),
      content: TextField(
        key: const Key('return_note_input'),
        controller: _controller,
        decoration: InputDecoration(
          hintText: 'Kamida 3 ta belgi kiriting',
          errorText: _errorText,
        ),
        autofocus: true,
        onChanged: (_) {
          if (_errorText != null) {
            setState(() {
              _errorText = null;
            });
          }
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Bekor qilish'),
        ),
        FilledButton(
          key: const Key('return_note_submit_button'),
          onPressed: _onSubmit,
          child: const Text('Yuborish'),
        ),
      ],
    );
  }
}
