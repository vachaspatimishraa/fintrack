import 'package:fintrack/features/goals/domain/entities/goal_entity.dart';
import 'package:fintrack/features/goals/domain/entities/goal_reminder_model.dart';
import 'package:fintrack/features/goals/domain/entities/milestone_entity.dart';

enum GoalNotificationType {
  reminderScheduled,
  reminderCancelled,
  milestoneReached,
  goalCompleted,
}

/// Immutable notification event emitted when goal reminders or milestones trigger.
class GoalNotificationEvent {
  final GoalNotificationType type;
  final String goalId;
  final String title;
  final String message;
  final DateTime timestamp;
  final String? reminderId;
  final String? milestoneId;

  const GoalNotificationEvent({
    required this.type,
    required this.goalId,
    required this.title,
    required this.message,
    required this.timestamp,
    this.reminderId,
    this.milestoneId,
  });

  GoalNotificationEvent copyWith({
    GoalNotificationType? type,
    String? goalId,
    String? title,
    String? message,
    DateTime? timestamp,
    String? reminderId,
    bool clearReminderId = false,
    String? milestoneId,
    bool clearMilestoneId = false,
  }) {
    return GoalNotificationEvent(
      type: type ?? this.type,
      goalId: goalId ?? this.goalId,
      title: title ?? this.title,
      message: message ?? this.message,
      timestamp: timestamp ?? this.timestamp,
      reminderId: clearReminderId ? null : (reminderId ?? this.reminderId),
      milestoneId: clearMilestoneId ? null : (milestoneId ?? this.milestoneId),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GoalNotificationEvent &&
        other.type == type &&
        other.goalId == goalId &&
        other.title == title &&
        other.message == message &&
        other.timestamp == timestamp &&
        other.reminderId == reminderId &&
        other.milestoneId == milestoneId;
  }

  @override
  int get hashCode => Object.hash(
        type,
        goalId,
        title,
        message,
        timestamp,
        reminderId,
        milestoneId,
      );
}

/// Domain abstraction for offline-first goal reminder scheduling and milestone alerts.
abstract class GoalNotificationService {
  Stream<GoalNotificationEvent> get events;
  Future<void> scheduleReminder(GoalReminderModel reminder);
  Future<void> cancelReminder(String reminderId);
  Future<void> notifyMilestoneReached({
    required GoalEntity goal,
    required MilestoneEntity milestone,
  });
  Future<void> notifyGoalCompleted({required GoalEntity goal});
}
