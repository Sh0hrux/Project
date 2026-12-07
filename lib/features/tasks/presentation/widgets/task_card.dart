import 'package:flutter/material.dart';
import 'package:startup_app/features/tasks/domain/entities/task_item.dart';

class TaskCard extends StatelessWidget {
  final TaskItem task;
  final bool isUpdating;
  final void Function(String nextStatus)? onAdvanceStatus;

  const TaskCard({
    super.key,
    required this.task,
    this.isUpdating = false,
    this.onAdvanceStatus,
  });

  static String statusLabel(String status) {
    switch (status) {
      case 'todo':
        return 'Yangi';
      case 'in_progress':
        return 'Jarayonda';
      case 'review':
        return 'Tekshiruvda';
      case 'done':
        return 'Bajarildi';
      default:
        return status;
    }
  }

  static String priorityLabel(String priority) {
    switch (priority) {
      case 'high':
        return 'Yuqori';
      case 'medium':
        return "O'rta";
      case 'low':
        return 'Past';
      default:
        return priority;
    }
  }

  static Color _statusColor(String status, ColorScheme scheme) {
    switch (status) {
      case 'done':
        return Colors.green.shade700;
      case 'in_progress':
        return scheme.primary;
      case 'review':
        return Colors.orange.shade700;
      default:
        return scheme.secondary;
    }
  }

  static Color _priorityColor(String priority, ColorScheme scheme) {
    switch (priority) {
      case 'high':
        return scheme.error;
      case 'medium':
        return Colors.orange.shade700;
      default:
        return scheme.onSurfaceVariant;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColor = _statusColor(task.status, scheme);
    final priorityColor = _priorityColor(task.priority, scheme);

    return Card(
      key: Key('task_card_${task.id}'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    task.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    statusLabel(task.status),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (task.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                task.description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                if (task.assigneeName.isNotEmpty)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.person_outline,
                        size: 15,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        task.assigneeName,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                if (task.due.isNotEmpty)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 14,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        task.due,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.flag_outlined,
                      size: 15,
                      color: priorityColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      priorityLabel(task.priority),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: priorityColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (task.note != null && task.note!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Izoh: ${task.note}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.error,
                ),
              ),
            ],
            if (task.canAdvance.isNotEmpty && onAdvanceStatus != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: task.canAdvance.map((next) {
                  return OutlinedButton(
                    key: Key('task_advance_${task.id}_$next'),
                    onPressed:
                        isUpdating ? null : () => onAdvanceStatus!(next),
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    child: isUpdating
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(statusLabel(next)),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
