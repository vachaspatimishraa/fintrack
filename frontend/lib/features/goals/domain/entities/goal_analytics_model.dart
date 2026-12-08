import 'package:fintrack/core/utils/collection_equality.dart';

class GoalAnalyticsModel {
  final String goalId;
  final List<double> monthlyProgress;
  final double averageMonthlyContribution;
  final double highestContribution;
  final int totalContributions;
  final Duration averageTimeBetweenContributions;

  const GoalAnalyticsModel({
    required this.goalId,
    required this.monthlyProgress,
    required this.averageMonthlyContribution,
    required this.highestContribution,
    required this.totalContributions,
    required this.averageTimeBetweenContributions,
  });

  GoalAnalyticsModel copyWith({
    String? goalId,
    List<double>? monthlyProgress,
    double? averageMonthlyContribution,
    double? highestContribution,
    int? totalContributions,
    Duration? averageTimeBetweenContributions,
  }) {
    return GoalAnalyticsModel(
      goalId: goalId ?? this.goalId,
      monthlyProgress: monthlyProgress ?? this.monthlyProgress,
      averageMonthlyContribution: averageMonthlyContribution ?? this.averageMonthlyContribution,
      highestContribution: highestContribution ?? this.highestContribution,
      totalContributions: totalContributions ?? this.totalContributions,
      averageTimeBetweenContributions: averageTimeBetweenContributions ?? this.averageTimeBetweenContributions,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GoalAnalyticsModel &&
        other.goalId == goalId &&
        listEquals(other.monthlyProgress, monthlyProgress) &&
        other.averageMonthlyContribution == averageMonthlyContribution &&
        other.highestContribution == highestContribution &&
        other.totalContributions == totalContributions &&
        other.averageTimeBetweenContributions == averageTimeBetweenContributions;
  }

  @override
  int get hashCode => Object.hash(
        goalId,
        Object.hashAll(monthlyProgress),
        averageMonthlyContribution,
        highestContribution,
        totalContributions,
        averageTimeBetweenContributions,
      );
}
