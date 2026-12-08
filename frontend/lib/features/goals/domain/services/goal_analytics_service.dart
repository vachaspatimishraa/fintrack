import 'package:fintrack/features/goals/domain/entities/goal_analytics_model.dart';
import 'package:fintrack/features/goals/domain/repositories/goal_repository.dart';

class GoalAnalyticsService {
  final GoalRepository _repository;

  GoalAnalyticsService(this._repository);

  Future<GoalAnalyticsModel> analyze(String goalId) async {
    final contributions = await _repository.loadContributions(goalId);
    if (contributions.isEmpty) {
      return GoalAnalyticsModel(
        goalId: goalId,
        monthlyProgress: const [],
        averageMonthlyContribution: 0.0,
        highestContribution: 0.0,
        totalContributions: 0,
        averageTimeBetweenContributions: Duration.zero,
      );
    }

    final sorted = [...contributions]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final monthlyBuckets = <String, double>{};
    double highest = 0.0;
    double total = 0.0;

    for (final c in sorted) {
      total += c.amount;
      if (c.amount > highest) highest = c.amount;
      final key = '${c.createdAt.year}-${c.createdAt.month.toString().padLeft(2, '0')}';
      monthlyBuckets[key] = (monthlyBuckets[key] ?? 0.0) + c.amount;
    }

    final monthlyProgress = monthlyBuckets.values.toList();
    final avgMonthly = monthlyProgress.isNotEmpty ? total / monthlyProgress.length : 0.0;

    Duration avgInterval = Duration.zero;
    if (sorted.length >= 2) {
      final totalSpan = sorted.last.createdAt.difference(sorted.first.createdAt);
      avgInterval = Duration(milliseconds: totalSpan.inMilliseconds ~/ (sorted.length - 1));
    }

    return GoalAnalyticsModel(
      goalId: goalId,
      monthlyProgress: monthlyProgress,
      averageMonthlyContribution: avgMonthly,
      highestContribution: highest,
      totalContributions: contributions.length,
      averageTimeBetweenContributions: avgInterval,
    );
  }
}
