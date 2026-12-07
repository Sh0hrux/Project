import 'package:startup_app/features/tasks/domain/entities/task_item.dart';

abstract class TaskRepository {
  Future<List<TaskItem>> getTasks({
    String? status,
    int page = 1,
    int size = 50,
  });

  Future<TaskItem> updateTaskStatus({
    required String taskId,
    required String status,
    String? note,
  });
}
