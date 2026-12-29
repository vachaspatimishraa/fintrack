import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/core/database/isar/collections/goal_model.dart';
import 'package:fintrack/features/goals/data/datasources/local/goals_local_datasource.dart';
import 'package:fintrack/features/goals/data/repositories/goal_repository_impl.dart';
import 'package:fintrack/features/goals/data/services/local_goal_notification_service.dart';
import 'package:fintrack/features/goals/domain/entities/contribution_entity.dart';
import 'package:fintrack/features/goals/domain/entities/goal_entity.dart';
import 'package:fintrack/features/goals/domain/entities/goal_reminder_model.dart';
import 'package:fintrack/features/goals/domain/entities/milestone_entity.dart';
import 'package:fintrack/features/goals/domain/repositories/goals_remote_datasource.dart';
import 'package:fintrack/features/goals/domain/services/goal_notification_service.dart';

class _InMemoryGoalsLocalDatasource implements GoalsLocalDatasource {
  final Map<String, GoalModel> _goals = {};
  final Map<String, MilestoneModel> _milestones = {};
  final Map<String, ContributionModel> _contributions = {};
  final _goalsStream = StreamController<List<GoalModel>>.broadcast();

  void _emit() => _goalsStream.add(_goals.values.toList());

  @override
  Future<void> saveGoal(GoalModel goal) async {
    _goals[goal.uuid] = goal;
    _emit();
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
    _emit();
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
  Future<void> uploadGoals() async {}

  @override
  Future<void> downloadGoals() async {}

  @override
  Future<void> synchronize() async {}
}

void main() {
  group('GoalNotificationService & GoalRepositoryImpl wiring', () {
    test('GoalNotificationEvent supports equality, hashCode, and copyWith', () {
      final now = DateTime(2026, 11, 27, 14, 40);
      final ev = GoalNotificationEvent(
        type: GoalNotificationType.reminderScheduled,
        goalId: 'g-1',
        title: 'Save Weekly',
        message: 'Keep going',
        timestamp: now,
        reminderId: 'rem-1',
      );
      expect(ev, equals(ev.copyWith()));
      expect(ev.hashCode, equals(ev.copyWith().hashCode));
      expect(ev.copyWith(clearReminderId: true).reminderId, isNull);
    });

    test('LocalGoalNotificationService maps repeat intervals and schedules/cancels cleanly', () async {
      final service = LocalGoalNotificationService(enablePlatformNotifications: false);
      addTearDown(service.dispose);

      expect(LocalGoalNotificationService.repeatComponentForInterval('Daily'), DateTimeComponents.time);
      expect(
        LocalGoalNotificationService.repeatComponentForInterval('Weekly'),
        DateTimeComponents.dayOfWeekAndTime,
      );
      expect(
        LocalGoalNotificationService.repeatComponentForInterval('Monthly'),
        DateTimeComponents.dayOfMonthAndTime,
      );
      expect(LocalGoalNotificationService.repeatComponentForInterval('None'), isNull);

      final id1 = LocalGoalNotificationService.notificationIdForKey('rem-1');
      final id2 = LocalGoalNotificationService.notificationIdForKey('rem-1');
      expect(id1, equals(id2));
      expect(id1, greaterThan(0));

      final emitted = <GoalNotificationEvent>[];
      final sub = service.events.listen(emitted.add);
      addTearDown(sub.cancel);

      final reminder = GoalReminderModel(
        uuid: 'rem-1',
        goalId: 'g-1',
        title: 'Weekly Deposit',
        message: 'Time to save toward Emergency Fund',
        scheduledDate: DateTime(2026, 12, 1, 9, 0),
        repeatInterval: 'Weekly',
      );

      await service.scheduleReminder(reminder);
      await pumpEventQueue();
      expect(service.scheduledReminders.containsKey('rem-1'), isTrue);
      expect(emitted.last.type, GoalNotificationType.reminderScheduled);

      // Disabled reminder cancels existing schedule.
      await service.scheduleReminder(reminder.copyWith(isEnabled: false));
      await pumpEventQueue();
      expect(service.scheduledReminders.containsKey('rem-1'), isFalse);
      expect(emitted.last.type, GoalNotificationType.reminderCancelled);
    });

    test('GoalRepositoryImpl notifies milestone & goal completion transitions without financial figures', () async {
      final notificationService = LocalGoalNotificationService(enablePlatformNotifications: false);
      addTearDown(notificationService.dispose);

      final repo = GoalRepositoryImpl(
        localDatasource: _InMemoryGoalsLocalDatasource(),
        remoteDatasource: _NoopGoalsRemoteDatasource(),
        notificationService: notificationService,
      );

      final emitted = <GoalNotificationEvent>[];
      final sub = notificationService.events.listen(emitted.add);
      addTearDown(sub.cancel);

      final now = DateTime(2026, 11, 27);
      await repo.saveGoal(
        GoalEntity(
          uuid: 'goal-1',
          ownerId: 'u-1',
          title: 'Laptop Upgrade',
          category: 'Tech',
          targetAmount: 1000,
          currentAmount: 0,
          currency: 'INR',
          startDate: now,
          deadline: now.add(const Duration(days: 60)),
          priority: 1,
          status: 'active',
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repo.addMilestone(
        MilestoneEntity(
          uuid: 'ms-1',
          goalId: 'goal-1',
          title: 'Halfway',
          targetAmount: 500,
          createdAt: now,
          updatedAt: now,
        ),
      );

      await repo.addContribution(
        ContributionEntity(
          uuid: 'c-1',
          goalId: 'goal-1',
          amount: 500,
          createdAt: now,
        ),
      );
      await pumpEventQueue();

      expect(emitted.map((e) => e.type), contains(GoalNotificationType.milestoneReached));
      expect(emitted.any((e) => e.type == GoalNotificationType.goalCompleted), isFalse);
      expect(emitted.last.message.contains('500'), isFalse);

      // Next contribution completes goal without re-notifying ms-1.
      emitted.clear();
      await repo.addContribution(
        ContributionEntity(
          uuid: 'c-2',
          goalId: 'goal-1',
          amount: 500,
          createdAt: now,
        ),
      );
      await pumpEventQueue();

      expect(emitted.where((e) => e.type == GoalNotificationType.milestoneReached), isEmpty);
      expect(emitted.where((e) => e.type == GoalNotificationType.goalCompleted), hasLength(1));
      expect(emitted.last.message.contains('1000'), isFalse);

      // Scheduling & cancelling reminders delegates through GoalNotificationService.
      await repo.scheduleGoalReminder(
        GoalReminderModel(
          uuid: 'rem-9',
          goalId: 'goal-1',
          title: 'Laptop Savings Reminder',
          message: 'Stay consistent',
          scheduledDate: now.add(const Duration(days: 7)),
          repeatInterval: 'Weekly',
        ),
      );
      await pumpEventQueue();
      expect(notificationService.scheduledReminders.containsKey('rem-9'), isTrue);

      await repo.cancelReminder('rem-9');
      await pumpEventQueue();
      expect(notificationService.scheduledReminders.containsKey('rem-9'), isFalse);
    });
  });
}
