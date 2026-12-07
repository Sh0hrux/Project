import 'package:equatable/equatable.dart';

abstract class TasksEvent extends Equatable {
  const TasksEvent();

  @override
  List<Object?> get props => [];
}

class LoadTasksEvent extends TasksEvent {
  final String? statusFilter;
  final String? organizationId;

  const LoadTasksEvent({
    this.statusFilter,
    this.organizationId,
  });

  @override
  List<Object?> get props => [statusFilter, organizationId];
}

class ResetTasksEvent extends TasksEvent {
  const ResetTasksEvent();
}

class UpdateTaskStatusEvent extends TasksEvent {
  final String taskId;
  final String status;
  final String? note;

  const UpdateTaskStatusEvent({
    required this.taskId,
    required this.status,
    this.note,
  });

  @override
  List<Object?> get props => [taskId, status, note];
}
