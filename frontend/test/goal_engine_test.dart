import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/core/database/isar/collections/goal_model.dart';
import 'package:fintrack/features/goals/data/datasources/local/goals_local_datasource.dart';
import 'package:fintrack/features/goals/data/repositories/goal_repository_impl.dart';
import 'package:fintrack/features/goals/domain/entities/contribution_entity.dart';
import 'package:fintrack/features/goals/domain/entities/goal_entity.dart';
import 'package:fintrack/features/goals/domain/entities/milestone_entity.dart';
import 'package:fintrack/features/goals/domain/repositories/goals_remote_datasource.dart';
import 'package:fintrack/features/goals/domain/services/goal_engine.dart';

class _InMemoryGoalsLocalDatasource implements GoalsLocalDatasource {
  final Map<String, GoalModel> _goals = {};
  final Map<String, MilestoneModel> _milestones = {};
  final Map<String, ContributionModel> _contributions = {};
  final _goalsStream = StreamController<List<GoalModel>>.broadcast();

  @override
  Future<void> saveGoal(GoalModel goal) async {
    _goals[goal.uuid] = goal;
    _goalsStream.add(_goals.values.toList());
  }

  @override
  Future<List<GoalModel>> loadGoals(String ownerId) async => _goals.values.toList();

  @override
  Stream<List<GoalModel>> watchGoals(String ownerId) => _goalsStream.stream;

  @override
  Future<GoalModel?> findGoalByUuid(String uuid) async => _goals[uuid];

  @override
  Future<void> deleteGoal(String goalId) async {
    _goals.remove(goalId);
    _goalsStream.add(_goals.values.toList());
  }

  @override
  Future<List<MilestoneModel>> loadMilestones(String goalId) async =>
      _milestones.values.where((m) => m.goalId == goalId).toList();

  @override
  Future<void> saveMilestone(MilestoneModel milestone) async {
    _milestones[milestone.uuid] = milestone;
  }

  @override
  Future<void> deleteMilestone(String uuid) async => _milestones.remove(uuid);

  @override
  Future<List<ContributionModel>> loadContributions(String goalId) async =>
      _contributions.values.where((c) => c.goalId == goalId).toList();

  @override
  Future<void> saveContribution(ContributionModel contribution) async {
    _contributions[contribution.uuid] = contribution;
  }

  @override
  Future<void> deleteContribution(String uuid) async => _contributions.remove(uuid);
}

class _NoopGoalsRemoteDatasource implements GoalsRemoteDatasource {
  @override
  Future<void> downloadGoals() async {}

  @override
  Future<void> synchronize() async {}

  @override
  Future<void> uploadGoals() async {}
}

void main() {
  group('DeterministicGoalEngine', () {
    final start = DateTime(2026, 1, 1);
    final asOf = DateTime(2026, 3, 2); // 60 days (2.0 months) elapsed

    GoalEntity buildGoal({
      double target = 1200,
      double current = 600,
      DateTime? deadline,
    }) {
      return GoalEntity(
        uuid: 'g-1',
        ownerId: 'u-1',
        title: 'Vacation',
        targetAmount: target,
        currentAmount: current,
        currency: 'USD',
        startDate: start,
        deadline: deadline ?? DateTime(2026, 5, 1), // 60 days remaining
        status: current >= target ? 'completed' : 'active',
        priority: 1,
        category: 'Travel',
        createdAt: start,
        updatedAt: asOf,
      );
    }

    test('evaluateProgress computes non-negative remaining amount and milestone counts', () {
      final goal = buildGoal(target: 1000, current: 1200);
      final milestones = [
        MilestoneEntity(
          uuid: 'm-1',
          goalId: 'g-1',
          title: '50%',
          targetAmount: 500,
          isCompleted: true,
          completedAt: asOf,
          createdAt: start,
          updatedAt: asOf,
        ),
        MilestoneEntity(
          uuid: 'm-2',
          goalId: 'g-1',
          title: '100%',
          targetAmount: 1000,
          isCompleted: false,
          createdAt: start,
          updatedAt: start,
        ),
      ];

      final progress = DeterministicGoalEngine.evaluateProgress(
        goal: goal,
        milestones: milestones,
      );

      expect(progress.goalId, 'g-1');
      expect(progress.remainingAmount, 0.0);
      expect(progress.completedMilestones, 1);
      expect(progress.totalMilestones, 2);
      expect(progress.percentage, closeTo(1.2, 0.001));
    });

    test('findNewlyCompletedMilestones returns only uncompleted milestones whose threshold is met', () {
      final milestones = [
        MilestoneEntity(
          uuid: 'm-1',
          goalId: 'g-1',
          title: 'Done',
          targetAmount: 200,
          isCompleted: true,
          completedAt: start,
          createdAt: start,
          updatedAt: start,
        ),
        MilestoneEntity(
          uuid: 'm-2',
          goalId: 'g-1',
          title: 'Reached Now',
          targetAmount: 500,
          isCompleted: false,
          createdAt: start,
          updatedAt: start,
        ),
        MilestoneEntity(
          uuid: 'm-3',
          goalId: 'g-1',
          title: 'Future',
          targetAmount: 800,
          isCompleted: false,
          createdAt: start,
          updatedAt: start,
        ),
      ];

      final newlyCompleted = DeterministicGoalEngine.findNewlyCompletedMilestones(
        milestones: milestones,
        currentAmount: 600,
        evaluatedAt: asOf,
      );

      expect(newlyCompleted, hasLength(1));
      expect(newlyCompleted.first.uuid, 'm-2');
      expect(newlyCompleted.first.isCompleted, isTrue);
      expect(newlyCompleted.first.completedAt, asOf);
    });

    test('evaluateForecast deterministically classifies On track, Behind, Critical, and completed', () {
      // 60 days elapsed (2 months), 600 saved -> 300/month; 600 left over 2 months -> 300/month required => On track
      final onTrack = DeterministicGoalEngine.evaluateForecast(
        goal: buildGoal(target: 1200, current: 600, deadline: DateTime(2026, 5, 1)),
        contributions: [
          ContributionEntity(uuid: 'c-1', goalId: 'g-1', amount: 600, createdAt: asOf),
        ],
        asOf: asOf,
      );
      expect(onTrack.feasibilityStatus, 'On track');
      expect(onTrack.projectedSavingsRate, closeTo(300.0, 0.01));
      expect(onTrack.requiredSavingsRate, closeTo(300.0, 0.01));

      // Deadline already passed with remaining amount => Critical
      final pastDeadline = DeterministicGoalEngine.evaluateForecast(
        goal: buildGoal(target: 1200, current: 600, deadline: DateTime(2026, 2, 1)),
        contributions: const [],
        asOf: asOf,
      );
      expect(pastDeadline.feasibilityStatus, 'Critical');

      // Behind (projected >= 60% of required, < 100%)
      // Remaining = 700 over 2 months => required = 350; saved = 600 over 2 months => projected = 300 (85.7%)
      final behind = DeterministicGoalEngine.evaluateForecast(
        goal: buildGoal(target: 1300, current: 600, deadline: DateTime(2026, 5, 1)),
        contributions: [
          ContributionEntity(uuid: 'c-1', goalId: 'g-1', amount: 600, createdAt: asOf),
        ],
        asOf: asOf,
      );
      expect(behind.feasibilityStatus, 'Behind');

      // Completed => On track at asOf
      final completed = DeterministicGoalEngine.evaluateForecast(
        goal: buildGoal(target: 1000, current: 1000),
        contributions: const [],
        asOf: asOf,
      );
      expect(completed.feasibilityStatus, 'On track');
      expect(completed.expectedCompletionDate, asOf);
    });

    test('DeterministicGoalEngine calculateProgress and forecast integrate with GoalRepository', () async {
      final repo = GoalRepositoryImpl(
        localDatasource: _InMemoryGoalsLocalDatasource(),
        remoteDatasource: _NoopGoalsRemoteDatasource(),
      );
      await repo.saveGoal(buildGoal(target: 1200, current: 600));
      final engine = DeterministicGoalEngine(repo, clock: () => asOf);

      final progress = await engine.calculateProgress('g-1');
      expect(progress.remainingAmount, 600.0);

      final forecast = await engine.forecast('g-1');
      expect(forecast.feasibilityStatus, 'On track');

      expect(() => engine.calculateProgress('missing'), throwsException);
    });
  });
}
