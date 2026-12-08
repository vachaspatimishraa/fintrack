import 'package:fintrack/features/goals/domain/entities/contribution_entity.dart';
import 'package:fintrack/features/goals/domain/entities/goal_entity.dart';
import 'package:fintrack/features/goals/domain/entities/goal_forecast_model.dart';
import 'package:fintrack/features/goals/domain/entities/goal_progress_model.dart';
import 'package:fintrack/features/goals/domain/entities/milestone_entity.dart';
import 'package:fintrack/features/goals/domain/repositories/goal_repository.dart';

/// Core engine for calculating goal progress, forecasts and achievements.
///
/// This service must remain deterministic and independently testable.
abstract class GoalEngine {
  /// Calculates real-time progress for a specific goal.
  Future<GoalProgressModel> calculateProgress(String goalId);

  /// Generates a financial forecast for when the goal will be reached.
  Future<GoalForecastModel> forecast(String goalId);
}

/// Deterministic, pure-Dart implementation of [GoalEngine] decoupled from UI views.
class DeterministicGoalEngine implements GoalEngine {
  final GoalRepository _repository;
  final DateTime Function() _clock;

  DeterministicGoalEngine(
    this._repository, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Deterministically computes progress metrics for [goal] and its [milestones].
  static GoalProgressModel evaluateProgress({
    required GoalEntity goal,
    required List<MilestoneEntity> milestones,
  }) {
    final completedMilestones = milestones.where((m) => m.isCompleted).length;
    final remainingAmount = (goal.targetAmount - goal.currentAmount).clamp(0.0, double.infinity);

    return GoalProgressModel(
      goalId: goal.uuid,
      percentage: goal.progress,
      currentAmount: goal.currentAmount,
      targetAmount: goal.targetAmount,
      remainingAmount: remainingAmount,
      completedMilestones: completedMilestones,
      totalMilestones: milestones.length,
    );
  }

  /// Evaluates [milestones] against [currentAmount] and returns only newly completed ones.
  static List<MilestoneEntity> findNewlyCompletedMilestones({
    required List<MilestoneEntity> milestones,
    required double currentAmount,
    required DateTime evaluatedAt,
  }) {
    return milestones
        .where((m) => !m.isCompleted && currentAmount >= m.targetAmount)
        .map((m) => m.copyWith(isCompleted: true, completedAt: evaluatedAt))
        .toList();
  }

  /// Deterministically forecasts goal completion and required savings pace.
  static GoalForecastModel evaluateForecast({
    required GoalEntity goal,
    required List<ContributionEntity> contributions,
    required DateTime asOf,
  }) {
    final remainingAmount = (goal.targetAmount - goal.currentAmount).clamp(0.0, double.infinity);

    final daysElapsed = asOf.difference(goal.startDate).inDays.clamp(1, 36500);
    final monthsElapsed = (daysElapsed / 30.0).clamp(1.0 / 30.0, 1200.0);

    final totalContributed = contributions.isNotEmpty
        ? contributions.fold<double>(0.0, (sum, c) => sum + c.amount)
        : goal.currentAmount;
    final projectedMonthlyRate = totalContributed > 0
        ? totalContributed / monthsElapsed.clamp(1.0, 1200.0)
        : 0.0;

    final daysRemaining = goal.deadline.difference(asOf).inDays;
    final monthsRemaining = daysRemaining > 0 ? (daysRemaining / 30.0).clamp(0.25, 1200.0) : 1.0;
    final requiredMonthlyRate = remainingAmount > 0 ? remainingAmount / monthsRemaining : 0.0;

    final DateTime expectedCompletionDate;
    if (remainingAmount <= 0) {
      expectedCompletionDate = asOf;
    } else if (projectedMonthlyRate > 0) {
      final estDays = ((remainingAmount / projectedMonthlyRate) * 30.0).round().clamp(1, 36500);
      expectedCompletionDate = asOf.add(Duration(days: estDays));
    } else {
      expectedCompletionDate = goal.deadline;
    }

    final String status;
    if (remainingAmount <= 0 ||
        (projectedMonthlyRate >= requiredMonthlyRate && daysRemaining >= 0)) {
      status = 'On track';
    } else if (daysRemaining < 0 || projectedMonthlyRate < requiredMonthlyRate * 0.6) {
      status = 'Critical';
    } else {
      status = 'Behind';
    }

    return GoalForecastModel(
      goalId: goal.uuid,
      expectedCompletionDate: expectedCompletionDate,
      projectedSavingsRate: projectedMonthlyRate,
      requiredSavingsRate: requiredMonthlyRate,
      feasibilityStatus: status,
    );
  }

  @override
  Future<GoalProgressModel> calculateProgress(String goalId) async {
    final goal = await _repository.loadGoal(goalId);
    if (goal == null) throw Exception('Goal not found');
    final milestones = await _repository.loadMilestones(goalId);
    return evaluateProgress(goal: goal, milestones: milestones);
  }

  @override
  Future<GoalForecastModel> forecast(String goalId) async {
    final goal = await _repository.loadGoal(goalId);
    if (goal == null) throw Exception('Goal not found');
    final contributions = await _repository.loadContributions(goalId);
    return evaluateForecast(
      goal: goal,
      contributions: contributions,
      asOf: _clock(),
    );
  }
}
