import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:startup_app/core/error/failures.dart';
import 'package:startup_app/features/tasks/domain/repositories/task_repository.dart';
import 'package:startup_app/features/tasks/presentation/bloc/tasks_event.dart';
import 'package:startup_app/features/tasks/presentation/bloc/tasks_state.dart';

export 'tasks_event.dart';
export 'tasks_state.dart';

class TasksBloc extends Bloc<TasksEvent, TasksState> {
  final TaskRepository taskRepository;
  int _generation = 0;

  TasksBloc({required this.taskRepository}) : super(const TasksState()) {
    on<LoadTasksEvent>(_onLoadTasks);
    on<ResetTasksEvent>(_onResetTasks);
    on<UpdateTaskStatusEvent>(_onUpdateTaskStatus);
  }

  void _onResetTasks(
    ResetTasksEvent event,
    Emitter<TasksState> emit,
  ) {
    _generation++;
    emit(const TasksState());
  }

  Future<void> _onLoadTasks(
    LoadTasksEvent event,
    Emitter<TasksState> emit,
  ) async {
    final requestGen = ++_generation;
    emit(
      state.copyWith(
        status: TasksStatus.loading,
        statusFilter: event.statusFilter,
        clearStatusFilter: event.statusFilter == null,
        loadedOrganizationId: event.organizationId,
        clearError: true,
      ),
    );

    try {
      final tasks = await taskRepository.getTasks(status: event.statusFilter);
      if (requestGen != _generation) {
        return;
      }
      emit(
        state.copyWith(
          status: TasksStatus.loaded,
          tasks: tasks,
          loadedOrganizationId: event.organizationId,
          clearError: true,
        ),
      );
    } on Failure catch (e) {
      if (requestGen != _generation) {
        return;
      }
      emit(
        state.copyWith(
          status: TasksStatus.failure,
          errorMessage: e.message,
        ),
      );
    } catch (_) {
      if (requestGen != _generation) {
        return;
      }
      emit(
        state.copyWith(
          status: TasksStatus.failure,
          errorMessage: "Vazifalarni yuklashda xatolik yuz berdi",
        ),
      );
    }
  }

  Future<void> _onUpdateTaskStatus(
    UpdateTaskStatusEvent event,
    Emitter<TasksState> emit,
  ) async {
    final requestGen = _generation;
    emit(
      state.copyWith(
        updatingTaskId: event.taskId,
        clearError: true,
      ),
    );

    try {
      final updated = await taskRepository.updateTaskStatus(
        taskId: event.taskId,
        status: event.status,
        note: event.note,
      );
      if (requestGen != _generation) {
        return;
      }

      final updatedList = state.tasks
          .map((item) => item.id == updated.id ? updated : item)
          .toList();

      emit(
        state.copyWith(
          status: TasksStatus.loaded,
          tasks: updatedList,
          clearUpdatingTaskId: true,
          clearError: true,
        ),
      );
    } on Failure catch (e) {
      if (requestGen != _generation) {
        return;
      }
      emit(
        state.copyWith(
          status: TasksStatus.failure,
          errorMessage: e.message,
          clearUpdatingTaskId: true,
        ),
      );
    } catch (_) {
      if (requestGen != _generation) {
        return;
      }
      emit(
        state.copyWith(
          status: TasksStatus.failure,
          errorMessage: "Vazifa holatini yangilashda xatolik yuz berdi",
          clearUpdatingTaskId: true,
        ),
      );
    }
  }
}
