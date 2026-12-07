import 'package:equatable/equatable.dart';
import 'package:startup_app/features/tasks/domain/entities/task_item.dart';

enum TasksStatus { initial, loading, loaded, failure }

class TasksState extends Equatable {
  final TasksStatus status;
  final List<TaskItem> tasks;
  final String? statusFilter;
  final String? loadedOrganizationId;
  final String? updatingTaskId;
  final String? errorMessage;

  const TasksState({
    this.status = TasksStatus.initial,
    this.tasks = const [],
    this.statusFilter,
    this.loadedOrganizationId,
    this.updatingTaskId,
    this.errorMessage,
  });

  TasksState copyWith({
    TasksStatus? status,
    List<TaskItem>? tasks,
    String? statusFilter,
    bool clearStatusFilter = false,
    String? loadedOrganizationId,
    bool clearLoadedOrganizationId = false,
    String? updatingTaskId,
    bool clearUpdatingTaskId = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TasksState(
      status: status ?? this.status,
      tasks: tasks ?? this.tasks,
      statusFilter:
          clearStatusFilter ? null : (statusFilter ?? this.statusFilter),
      loadedOrganizationId: clearLoadedOrganizationId
          ? null
          : (loadedOrganizationId ?? this.loadedOrganizationId),
      updatingTaskId: clearUpdatingTaskId
          ? null
          : (updatingTaskId ?? this.updatingTaskId),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        tasks,
        statusFilter,
        loadedOrganizationId,
        updatingTaskId,
        errorMessage,
      ];
}
