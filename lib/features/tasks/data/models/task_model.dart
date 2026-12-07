import 'package:startup_app/features/tasks/domain/entities/task_item.dart';

class TaskModel extends TaskItem {
  const TaskModel({
    required super.id,
    required super.title,
    super.description,
    required super.assigneeId,
    required super.assigneeName,
    super.creatorName,
    required super.status,
    required super.priority,
    required super.due,
    super.note,
    super.canManage,
    super.canAdvance,
  });

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    final canMap = json['can'] is Map<String, dynamic>
        ? json['can'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final advanceRaw = canMap['advance'];
    final advance = advanceRaw is List
        ? advanceRaw.map((e) => e.toString()).toList()
        : const <String>[];

    return TaskModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      assigneeId: json['assignee_id']?.toString() ?? '',
      assigneeName: json['assignee_name']?.toString() ?? '',
      creatorName: json['creator_name']?.toString(),
      status: json['status']?.toString() ?? 'todo',
      priority: json['priority']?.toString() ?? 'medium',
      due: json['due']?.toString() ?? '',
      note: json['note']?.toString(),
      canManage: canMap['manage'] == true,
      canAdvance: advance,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'assignee_id': assigneeId,
      'assignee_name': assigneeName,
      if (creatorName != null) 'creator_name': creatorName,
      'status': status,
      'priority': priority,
      'due': due,
      if (note != null) 'note': note,
      'can': {
        'manage': canManage,
        'advance': canAdvance,
      },
    };
  }
}
