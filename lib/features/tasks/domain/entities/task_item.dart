import 'package:equatable/equatable.dart';

class TaskItem extends Equatable {
  final String id;
  final String title;
  final String description;
  final String assigneeId;
  final String assigneeName;
  final String? creatorName;
  final String status;
  final String priority;
  final String due;
  final String? note;
  final bool canManage;
  final List<String> canAdvance;

  const TaskItem({
    required this.id,
    required this.title,
    this.description = '',
    required this.assigneeId,
    required this.assigneeName,
    this.creatorName,
    required this.status,
    required this.priority,
    required this.due,
    this.note,
    this.canManage = false,
    this.canAdvance = const [],
  });

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        assigneeId,
        assigneeName,
        creatorName,
        status,
        priority,
        due,
        note,
        canManage,
        canAdvance,
      ];
}
