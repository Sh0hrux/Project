import 'package:startup_app/core/error/exceptions.dart';
import 'package:startup_app/core/network/api_endpoints.dart';
import 'package:startup_app/core/network/dio_client.dart';
import 'package:startup_app/core/storage/organization_storage.dart';
import 'package:startup_app/features/tasks/data/models/task_model.dart';

abstract class TaskRemoteDataSource {
  Future<List<TaskModel>> getTasks({
    String? status,
    int page = 1,
    int size = 50,
  });

  Future<TaskModel> updateTaskStatus({
    required String taskId,
    required String status,
    String? note,
  });
}

class TaskRemoteDataSourceImpl implements TaskRemoteDataSource {
  final DioClient client;

  TaskRemoteDataSourceImpl({required this.client});

  @override
  Future<List<TaskModel>> getTasks({
    String? status,
    int page = 1,
    int size = 50,
  }) async {
    final query = <String, dynamic>{
      'page': page,
      'size': size,
      if (status != null && status.isNotEmpty) 'status': status,
    };

    final response = await client.get(
      ApiEndpoints.tasks,
      queryParameters: query,
    );
    final raw = response.data;
    if (raw is Map<String, dynamic> && raw['items'] is List) {
      return (raw['items'] as List)
          .whereType<Map<String, dynamic>>()
          .map(TaskModel.fromJson)
          .toList();
    }
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(TaskModel.fromJson)
          .toList();
    }
    throw const ServerException(
      message: "Vazifalar ro'yxati noto'g'ri formatda",
    );
  }

  @override
  Future<TaskModel> updateTaskStatus({
    required String taskId,
    required String status,
    String? note,
  }) async {
    final response = await client.patch(
      ApiEndpoints.taskStatus(taskId),
      data: {
        'status': status,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
    if (response.data is Map<String, dynamic>) {
      return TaskModel.fromJson(response.data as Map<String, dynamic>);
    }
    throw const ServerException(
      message: "Vazifa holatini yangilash javobi noto'g'ri formatda",
    );
  }
}

class MockTaskRemoteDataSourceImpl implements TaskRemoteDataSource {
  final OrganizationStorage? organizationStorage;

  MockTaskRemoteDataSourceImpl({this.organizationStorage});

  final Map<String, List<TaskModel>> _tasksByOrg = {
    'org_1': [
      const TaskModel(
        id: '1',
        title: 'Mijozlar bazasini yangilash',
        description: 'Yangi mijozlar ma\'lumotlarini CRM ga kiritish',
        assigneeId: '3',
        assigneeName: 'Dilnoza Rahimova',
        creatorName: 'Aziza Karimova',
        status: 'in_progress',
        priority: 'high',
        due: '2026-12-10',
        canManage: true,
        canAdvance: ['review', 'todo'],
      ),
      const TaskModel(
        id: '2',
        title: 'Oylik savdo hisoboti',
        description: 'Noyabr oyi natijalarini tekshirish',
        assigneeId: '3',
        assigneeName: 'Dilnoza Rahimova',
        creatorName: 'Aziza Karimova',
        status: 'review',
        priority: 'medium',
        due: '2026-12-09',
        canManage: true,
        canAdvance: ['done', 'in_progress'],
      ),
    ],
    'org_2': [
      const TaskModel(
        id: '101',
        title: "Ombor qoldig'ini sanash",
        description: 'Chilonzor filiali inventarizatsiyasi',
        assigneeId: '6',
        assigneeName: 'Barno Yusupova',
        creatorName: 'Bobur Qodirov',
        status: 'todo',
        priority: 'medium',
        due: '2026-12-11',
        canManage: true,
        canAdvance: ['in_progress'],
      ),
    ],
  };

  @override
  Future<List<TaskModel>> getTasks({
    String? status,
    int page = 1,
    int size = 50,
  }) async {
    final orgId = await organizationStorage?.getOrganizationId() ?? 'org_1';
    final items = List<TaskModel>.from(_tasksByOrg[orgId] ?? const []);
    if (status != null && status.isNotEmpty) {
      return items.where((task) => task.status == status).toList();
    }
    return items;
  }

  @override
  Future<TaskModel> updateTaskStatus({
    required String taskId,
    required String status,
    String? note,
  }) async {
    final orgId = await organizationStorage?.getOrganizationId() ?? 'org_1';
    final items = _tasksByOrg[orgId];
    if (items != null) {
      final index = items.indexWhere((t) => t.id == taskId);
      if (index != -1) {
        final current = items[index];
        final updated = TaskModel(
          id: current.id,
          title: current.title,
          description: current.description,
          assigneeId: current.assigneeId,
          assigneeName: current.assigneeName,
          creatorName: current.creatorName,
          status: status,
          priority: current.priority,
          due: current.due,
          note: note,
          canManage: current.canManage,
          canAdvance: const [],
        );
        items[index] = updated;
        return updated;
      }
    }
    throw const ServerException(
      message: "So'ralgan vazifa topilmadi",
      statusCode: 404,
    );
  }
}
