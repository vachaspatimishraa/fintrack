import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/features/auth/providers/auth_provider.dart';
import 'package:fintrack/features/splash/providers/initialization_provider.dart';
import 'package:fintrack/features/sync/providers/sync_provider.dart';
import 'package:fintrack/features/goals/data/repositories/goal_repository_impl.dart';
import 'package:fintrack/features/goals/data/datasources/local/goals_local_datasource_impl.dart';
import 'package:fintrack/features/goals/data/datasources/remote/goals_remote_datasource_impl.dart';
import 'package:fintrack/features/goals/data/services/local_goal_notification_service.dart';
import 'package:fintrack/features/goals/domain/entities/goal_entity.dart';
import 'package:fintrack/features/goals/domain/entities/goal_progress_model.dart';
import 'package:fintrack/features/goals/domain/entities/goal_forecast_model.dart';
import 'package:fintrack/features/goals/domain/entities/goal_analytics_model.dart';
import 'package:fintrack/features/goals/domain/entities/goal_template_model.dart';
import 'package:fintrack/features/goals/domain/entities/goal_sync_status.dart';
import 'package:fintrack/features/goals/domain/entities/milestone_entity.dart';
import 'package:fintrack/features/goals/domain/entities/contribution_entity.dart';
import 'package:fintrack/features/goals/domain/entities/goal_reminder_model.dart';
import 'package:fintrack/features/goals/domain/repositories/goal_repository.dart';
import 'package:fintrack/features/goals/domain/services/goal_engine.dart';
import 'package:fintrack/features/goals/domain/services/goal_notification_service.dart';
import 'package:fintrack/core/config/supabase_config_service.dart';

final goalEngineProvider = Provider<GoalEngine>((ref) {
  final repository = ref.watch(goalRepositoryProvider);
  return DeterministicGoalEngine(repository);
});

final goalNotificationServiceProvider = Provider<GoalNotificationService>((ref) {
  final service = LocalGoalNotificationService();
  ref.onDispose(service.dispose);
  return service;
});

final goalLocalDatasourceProvider = Provider((ref) {
  final isarService = ref.watch(isarInitializationServiceProvider);
  return GoalsLocalDatasourceImpl(isarService.isar);
});

final goalRemoteDatasourceProvider = Provider((ref) {
  final supabase = SupabaseConfigService.clientOrNull;
  return GoalsRemoteDatasourceImpl(supabase);
});

final goalRepositoryProvider = Provider<GoalRepository>((ref) {
  ref.watch(authProvider.select((s) => s.status));
  ref.watch(authProvider.select((s) => s.user?.id));
  final localDatasource = ref.watch(goalLocalDatasourceProvider);
  final remoteDatasource = ref.watch(goalRemoteDatasourceProvider);
  final syncService = ref.watch(syncServiceProvider);
  final supabase = SupabaseConfigService.clientOrNull;
  final isarService = ref.watch(isarInitializationServiceProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  final notificationService = ref.watch(goalNotificationServiceProvider);
  return GoalRepositoryImpl(
    localDatasource: localDatasource,
    remoteDatasource: remoteDatasource,
    supabase: supabase,
    syncService: syncService,
    isar: isarService.isar,
    prefs: prefs,
    notificationService: notificationService,
  );
});

final goalsStreamProvider = StreamProvider<List<GoalEntity>>((ref) {
  final repository = ref.watch(goalRepositoryProvider);
  return repository.watchGoals();
});

final activeGoalsProvider = Provider<List<GoalEntity>>((ref) {
  final goalsAsync = ref.watch(goalsStreamProvider);
  return goalsAsync.maybeWhen(
    data: (goals) => goals.where((g) => g.status == 'active').toList(),
    orElse: () => [],
  );
});

final completedGoalsProvider = Provider<List<GoalEntity>>((ref) {
  final goalsAsync = ref.watch(goalsStreamProvider);
  return goalsAsync.maybeWhen(
    data: (goals) => goals.where((g) => g.status == 'completed').toList(),
    orElse: () => [],
  );
});

final goalDetailsProvider = FutureProvider.family<GoalEntity?, String>((ref, uuid) {
  final repository = ref.watch(goalRepositoryProvider);
  return repository.loadGoal(uuid);
});

final goalProgressProvider = FutureProvider.family<GoalProgressModel, String>((ref, uuid) {
  final repository = ref.watch(goalRepositoryProvider);
  return repository.calculateProgress(uuid);
});

final goalForecastProvider = FutureProvider.family<GoalForecastModel, String>((ref, uuid) {
  final repository = ref.watch(goalRepositoryProvider);
  return repository.forecastCompletion(uuid);
});

final goalAnalyticsProvider = FutureProvider.family<GoalAnalyticsModel, String>((ref, uuid) {
  final repository = ref.watch(goalRepositoryProvider);
  return repository.generateAnalytics(uuid);
});

final goalTemplateProvider = FutureProvider<List<GoalTemplateModel>>((ref) {
  final repository = ref.watch(goalRepositoryProvider);
  return repository.loadTemplates();
});

final goalSyncProvider = StreamProvider<GoalSyncStatus>((ref) {
  final repository = ref.watch(goalRepositoryProvider);
  return repository.watchSynchronization();
});

final goalMilestonesProvider = FutureProvider.family<List<MilestoneEntity>, String>((ref, goalId) {
  final repository = ref.watch(goalRepositoryProvider);
  return repository.loadMilestones(goalId);
});

final goalContributionsProvider = FutureProvider.family<List<ContributionEntity>, String>((ref, goalId) {
  final repository = ref.watch(goalRepositoryProvider);
  return repository.loadContributions(goalId);
});

final goalRemindersProvider = FutureProvider<List<GoalReminderModel>>((ref) {
  final repository = ref.watch(goalRepositoryProvider);
  return repository.loadReminders();
});

final goalSummaryProvider = FutureProvider<Map<String, dynamic>>((ref) {
  final repository = ref.watch(goalRepositoryProvider);
  ref.watch(goalsStreamProvider);
  return repository.generateSummary();
});

final goalNotificationEventsProvider = StreamProvider<GoalNotificationEvent>((ref) {
  final service = ref.watch(goalNotificationServiceProvider);
  return service.events;
});
