class GoalProgressModel {
  final String goalId;
  final double percentage;
  final double currentAmount;
  final double targetAmount;
  final double remainingAmount;
  final int completedMilestones;
  final int totalMilestones;

  const GoalProgressModel({
    required this.goalId,
    required this.percentage,
    required this.currentAmount,
    required this.targetAmount,
    required this.remainingAmount,
    required this.completedMilestones,
    required this.totalMilestones,
  });

  GoalProgressModel copyWith({
    String? goalId,
    double? percentage,
    double? currentAmount,
    double? targetAmount,
    double? remainingAmount,
    int? completedMilestones,
    int? totalMilestones,
  }) {
    return GoalProgressModel(
      goalId: goalId ?? this.goalId,
      percentage: percentage ?? this.percentage,
      currentAmount: currentAmount ?? this.currentAmount,
      targetAmount: targetAmount ?? this.targetAmount,
      remainingAmount: remainingAmount ?? this.remainingAmount,
      completedMilestones: completedMilestones ?? this.completedMilestones,
      totalMilestones: totalMilestones ?? this.totalMilestones,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GoalProgressModel &&
        other.goalId == goalId &&
        other.percentage == percentage &&
        other.currentAmount == currentAmount &&
        other.targetAmount == targetAmount &&
        other.remainingAmount == remainingAmount &&
        other.completedMilestones == completedMilestones &&
        other.totalMilestones == totalMilestones;
  }

  @override
  int get hashCode => Object.hash(
        goalId,
        percentage,
        currentAmount,
        targetAmount,
        remainingAmount,
        completedMilestones,
        totalMilestones,
      );
}
