import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:fintrack/features/goals/domain/entities/contribution_entity.dart';
import 'package:fintrack/features/goals/domain/entities/goal_entity.dart';
import 'package:fintrack/features/goals/domain/entities/milestone_entity.dart';
import 'package:fintrack/features/goals/domain/repositories/goal_repository.dart';
import 'package:fintrack/features/goals/providers/goal_provider.dart';

/// Controller for orchestrating goal-related user interactions.
class GoalController {
  final Ref _ref;
  static const _uuid = Uuid();

  GoalController(this._ref);

  GoalRepository get _repository => _ref.read(goalRepositoryProvider);

  Future<void> saveGoal(GoalEntity goal) async {
    if (goal.title.trim().isEmpty) {
      throw ArgumentError('Goal title cannot be empty.');
    }
    if (goal.targetAmount <= 0) {
      throw ArgumentError('Target amount must be greater than zero.');
    }
    if (goal.currentAmount < 0) {
      throw ArgumentError('Saved amount cannot be negative.');
    }
    await _repository.saveGoal(goal);
    _invalidateGoalProviders(goal.uuid);
  }

  Future<void> deleteGoal(String uuid) async {
    await _repository.deleteGoal(uuid);
    _invalidateGoalProviders(uuid);
  }

  Future<void> archiveGoal(String uuid) async {
    await _repository.archiveGoal(uuid);
    _invalidateGoalProviders(uuid);
  }

  Future<void> restoreGoal(String uuid) async {
    await _repository.restoreGoal(uuid);
    _invalidateGoalProviders(uuid);
  }

  Future<void> addContribution({
    required String goalId,
    required double amount,
    String? note,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Contribution amount must be greater than zero.');
    }
    await _repository.addContribution(
      ContributionEntity(
        uuid: _uuid.v4(),
        goalId: goalId,
        amount: amount,
        note: note?.trim().isEmpty ?? true ? null : note!.trim(),
        createdAt: DateTime.now(),
      ),
    );
    _invalidateGoalProviders(goalId);
  }

  Future<void> deleteContribution(String contributionId, String goalId) async {
    await _repository.deleteContribution(contributionId);
    _invalidateGoalProviders(goalId);
  }

  Future<void> addMilestone({
    required String goalId,
    required String title,
    required double targetAmount,
  }) async {
    if (title.trim().isEmpty) {
      throw ArgumentError('Milestone title cannot be empty.');
    }
    if (targetAmount <= 0) {
      throw ArgumentError('Milestone target must be greater than zero.');
    }
    final now = DateTime.now();
    await _repository.addMilestone(
      MilestoneEntity(
        uuid: _uuid.v4(),
        goalId: goalId,
        title: title.trim(),
        targetAmount: targetAmount,
        createdAt: now,
        updatedAt: now,
      ),
    );
    _ref.invalidate(goalMilestonesProvider(goalId));
    _ref.invalidate(goalProgressProvider(goalId));
  }

  Future<void> toggleMilestone(MilestoneEntity milestone) async {
    await _repository.updateMilestone(
      milestone.copyWith(
        isCompleted: !milestone.isCompleted,
        completedAt: !milestone.isCompleted ? DateTime.now() : null,
        updatedAt: DateTime.now(),
      ),
    );
    _ref.invalidate(goalMilestonesProvider(milestone.goalId));
    _ref.invalidate(goalProgressProvider(milestone.goalId));
  }

  Future<void> applyTemplate(String templateId) async {
    await _repository.applyTemplate(templateId);
    _ref.invalidate(goalsStreamProvider);
    _ref.invalidate(goalSummaryProvider);
  }

  Future<void> sync() async {
    await _repository.synchronize();
  }

  void _invalidateGoalProviders(String goalId) {
    _ref.invalidate(goalsStreamProvider);
    _ref.invalidate(goalSummaryProvider);
    if (goalId.isNotEmpty) {
      _ref.invalidate(goalDetailsProvider(goalId));
      _ref.invalidate(goalProgressProvider(goalId));
      _ref.invalidate(goalForecastProvider(goalId));
      _ref.invalidate(goalAnalyticsProvider(goalId));
      _ref.invalidate(goalMilestonesProvider(goalId));
      _ref.invalidate(goalContributionsProvider(goalId));
    }
  }
}

final goalControllerProvider = Provider<GoalController>(GoalController.new);
