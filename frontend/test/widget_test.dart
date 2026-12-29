import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:fintrack/core/database/isar/collections/goal_model.dart';
import 'package:fintrack/features/goals/data/repositories/goal_repository_impl.dart';
import 'package:fintrack/features/goals/domain/entities/goal_entity.dart';
import 'package:fintrack/features/goals/data/datasources/local/goals_local_datasource.dart';
import 'package:fintrack/features/goals/domain/repositories/goals_remote_datasource.dart';
import 'package:fintrack/features/goals/presentation/screens/create_edit_goal_screen.dart';
import 'package:fintrack/features/goals/presentation/screens/goals_screen.dart';
import 'package:fintrack/features/goals/providers/goal_provider.dart';

class _InMemoryGoalsLocalDatasource implements GoalsLocalDatasource {
  final Map<String, GoalModel> _goals = {};
  final Map<String, MilestoneModel> _milestones = {};
  final Map<String, ContributionModel> _contributions = {};

  @override
  Future<void> saveGoal(GoalModel goal) async {
    _goals[goal.uuid] = goal;
  }

  @override
  Future<List<GoalModel>> loadGoals(String ownerId) async =>
      _goals.values.where((g) => g.ownerId == ownerId).toList();

  @override
  Stream<List<GoalModel>> watchGoals(String ownerId) =>
      Stream.value(_goals.values.where((g) => g.ownerId == ownerId).toList());

  @override
  Future<GoalModel?> findGoalByUuid(String uuid) async => _goals[uuid];

  @override
  Future<void> deleteGoal(String goalId) async {
    final g = _goals[goalId];
    if (g != null) {
      g.isDeleted = true;
    }
  }

  @override
  Future<List<MilestoneModel>> loadMilestones(String goalId) async =>
      _milestones.values.where((m) => m.goalId == goalId).toList();

  @override
  Future<void> saveMilestone(MilestoneModel milestone) async {
    _milestones[milestone.uuid] = milestone;
  }

  @override
  Future<void> deleteMilestone(String uuid) async {
    _milestones.remove(uuid);
  }

  @override
  Future<List<ContributionModel>> loadContributions(String goalId) async =>
      _contributions.values.where((c) => c.goalId == goalId).toList();

  @override
  Future<void> saveContribution(ContributionModel contribution) async {
    _contributions[contribution.uuid] = contribution;
  }

  @override
  Future<void> deleteContribution(String uuid) async {
    _contributions.remove(uuid);
  }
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
  setUpAll(() async {
    await initializeDateFormatting('en');
  });

  testWidgets('GoalsScreen displays summary, templates, and goal cards with Semantics',
      (tester) async {
    final local = _InMemoryGoalsLocalDatasource();
    final repo = GoalRepositoryImpl(
      localDatasource: local,
      remoteDatasource: _NoopGoalsRemoteDatasource(),
    );
    final now = DateTime.now();
    await repo.saveGoal(
      GoalEntity(
        uuid: 'goal-1',
        ownerId: '',
        title: 'Emergency Reserve',
        targetAmount: 10000,
        currentAmount: 2500,
        currency: 'INR',
        startDate: now,
        deadline: now.add(const Duration(days: 90)),
        status: 'active',
        priority: 4,
        category: 'Safety Net',
        createdAt: now,
        updatedAt: now,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          goalRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(
          home: GoalsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Savings Goals'), findsOneWidget);
    expect(find.text('Emergency Reserve'), findsOneWidget);
    expect(find.text('Quick Templates'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Emergency Reserve progress')), findsOneWidget);
  });

  testWidgets('CreateEditGoalScreen validates empty title and non-positive target',
      (tester) async {
    final local = _InMemoryGoalsLocalDatasource();
    final repo = GoalRepositoryImpl(
      localDatasource: local,
      remoteDatasource: _NoopGoalsRemoteDatasource(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          goalRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(
          home: CreateEditGoalScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final listView = find.byType(ListView);
    final submitBtn = find.widgetWithText(FilledButton, 'Create Goal');
    await tester.drag(listView, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    await tester.drag(listView, const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('Enter a goal title'), findsOneWidget);
    expect(find.text('Enter a target greater than 0'), findsOneWidget);
  });
}
