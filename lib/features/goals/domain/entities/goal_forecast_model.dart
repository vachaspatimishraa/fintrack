class GoalForecastModel {
  final String goalId;
  final DateTime expectedCompletionDate;
  final double projectedSavingsRate;
  final double requiredSavingsRate;
  final String feasibilityStatus; // On track, Behind, Critical

  const GoalForecastModel({
    required this.goalId,
    required this.expectedCompletionDate,
    required this.projectedSavingsRate,
    required this.requiredSavingsRate,
    required this.feasibilityStatus,
  });

  GoalForecastModel copyWith({
    String? goalId,
    DateTime? expectedCompletionDate,
    double? projectedSavingsRate,
    double? requiredSavingsRate,
    String? feasibilityStatus,
  }) {
    return GoalForecastModel(
      goalId: goalId ?? this.goalId,
      expectedCompletionDate: expectedCompletionDate ?? this.expectedCompletionDate,
      projectedSavingsRate: projectedSavingsRate ?? this.projectedSavingsRate,
      requiredSavingsRate: requiredSavingsRate ?? this.requiredSavingsRate,
      feasibilityStatus: feasibilityStatus ?? this.feasibilityStatus,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GoalForecastModel &&
        other.goalId == goalId &&
        other.expectedCompletionDate == expectedCompletionDate &&
        other.projectedSavingsRate == projectedSavingsRate &&
        other.requiredSavingsRate == requiredSavingsRate &&
        other.feasibilityStatus == feasibilityStatus;
  }

  @override
  int get hashCode => Object.hash(
        goalId,
        expectedCompletionDate,
        projectedSavingsRate,
        requiredSavingsRate,
        feasibilityStatus,
      );
}
