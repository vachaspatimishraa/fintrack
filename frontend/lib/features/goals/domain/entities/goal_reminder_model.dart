class GoalReminderModel {
  final String uuid;
  final String goalId;
  final String title;
  final String message;
  final DateTime scheduledDate;
  final String repeatInterval; // Daily, Weekly, Monthly, None
  final bool isEnabled;

  const GoalReminderModel({
    required this.uuid,
    required this.goalId,
    required this.title,
    required this.message,
    required this.scheduledDate,
    required this.repeatInterval,
    this.isEnabled = true,
  });

  GoalReminderModel copyWith({
    String? uuid,
    String? goalId,
    String? title,
    String? message,
    DateTime? scheduledDate,
    String? repeatInterval,
    bool? isEnabled,
  }) {
    return GoalReminderModel(
      uuid: uuid ?? this.uuid,
      goalId: goalId ?? this.goalId,
      title: title ?? this.title,
      message: message ?? this.message,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      repeatInterval: repeatInterval ?? this.repeatInterval,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GoalReminderModel &&
        other.uuid == uuid &&
        other.goalId == goalId &&
        other.title == title &&
        other.message == message &&
        other.scheduledDate == scheduledDate &&
        other.repeatInterval == repeatInterval &&
        other.isEnabled == isEnabled;
  }

  @override
  int get hashCode => Object.hash(
        uuid,
        goalId,
        title,
        message,
        scheduledDate,
        repeatInterval,
        isEnabled,
      );
}
