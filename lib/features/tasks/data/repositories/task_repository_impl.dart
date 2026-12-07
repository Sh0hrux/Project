import 'package:startup_app/core/error/error_handler.dart';
import 'package:startup_app/features/tasks/data/datasources/task_remote_data_source.dart';
import 'package:startup_app/features/tasks/domain/entities/task_item.dart';
import 'package:startup_app/features/tasks/domain/repositories/task_repository.dart';

class TaskRepositoryImpl implements TaskRepository {
  final TaskRemoteDataSource remoteDataSource;

  TaskRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<TaskItem>> getTasks({
    String? status,
    int page = 1,
    int size = 50,
  }) async {
    try {
      return await remoteDataSource.getTasks(
        status: status,
        page: page,
        size: size,
      );
    } catch (e) {
      throw ErrorHandler.handleException(e);
    }
  }

  @override
  Future<TaskItem> updateTaskStatus({
    required String taskId,
    required String status,
    String? note,
  }) async {
    try {
      return await remoteDataSource.updateTaskStatus(
        taskId: taskId,
        status: status,
        note: note,
      );
    } catch (e) {
      throw ErrorHandler.handleException(e);
    }
  }
}
