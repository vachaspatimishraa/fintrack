import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/core/config/supabase_config_service.dart';
import 'package:fintrack/features/accounts/providers/account_provider.dart';
import 'package:fintrack/features/auth/providers/auth_provider.dart';
import 'package:fintrack/features/splash/providers/initialization_provider.dart';
import 'package:fintrack/features/sync/providers/sync_provider.dart';
import 'package:fintrack/features/budget/data/datasources/local/budget_local_datasource.dart';
import 'package:fintrack/features/budget/data/datasources/remote/budget_remote_datasource.dart';
import 'package:fintrack/features/budget/data/repositories/budget_repository_impl.dart';
import 'package:fintrack/features/budget/domain/entities/budget_entity.dart';
import 'package:fintrack/features/budget/domain/entities/budget_alert_entity.dart';
import 'package:fintrack/features/budget/domain/repositories/budget_repository.dart';

import 'package:fintrack/features/budget/domain/repositories/budget_alert_repository.dart';
import 'package:fintrack/features/budget/data/repositories/budget_alert_repository_impl.dart';
import 'package:fintrack/features/budget/data/datasources/local/budget_alert_local_datasource.dart';
import 'package:fintrack/features/budget/domain/utils/budget_dashboard_engine.dart';
import 'package:fintrack/features/budget/domain/entities/budget_dashboard_data.dart';
import 'package:fintrack/features/budget/providers/budget_analytics_provider.dart';

final budgetLocalDatasourceProvider = Provider<BudgetLocalDatasource>((ref) {
  final isarService = ref.watch(isarInitializationServiceProvider);
  return BudgetLocalDatasource(isarService.isar);
});

final budgetRemoteDatasourceProvider = Provider<BudgetRemoteDataSource>((ref) {
  final supabase = SupabaseConfigService.clientOrNull;
  return BudgetRemoteDataSource(supabase);
});

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  ref.watch(authProvider.select((s) => s.status));
  ref.watch(authProvider.select((s) => s.user?.id));
  final localDatasource = ref.watch(budgetLocalDatasourceProvider);
  final remoteDatasource = ref.watch(budgetRemoteDatasourceProvider);
  final syncService = ref.watch(syncServiceProvider);
  final supabase = SupabaseConfigService.clientOrNull;
  final isarService = ref.watch(isarInitializationServiceProvider);
  final selectedAccountId = ref.watch(currentAccountProvider);
  return BudgetRepositoryImpl(
    localDatasource: localDatasource,
    remoteDatasource: remoteDatasource,
    syncService: syncService,
    supabase: supabase,
    isar: isarService.isar,
    selectedAccountId: selectedAccountId,
  );
});

final budgetsStreamProvider = StreamProvider<List<BudgetEntity>>((ref) {
  final repository = ref.watch(budgetRepositoryProvider);
  return repository.watchBudgets();
});

final budgetDashboardEngineProvider = Provider<BudgetDashboardEngine>((ref) {
  final budgetRepo = ref.watch(budgetRepositoryProvider);
  final alertRepo = ref.watch(budgetAlertRepositoryProvider);
  final analyticsRepo = ref.watch(budgetAnalyticsRepositoryProvider);
  return BudgetDashboardEngine(
    budgetRepository: budgetRepo,
    alertRepository: alertRepo,
    analyticsRepository: analyticsRepo,
  );
});

final budgetDashboardProvider = FutureProvider<BudgetDashboardData>((ref) {
  final engine = ref.watch(budgetDashboardEngineProvider);
  // Listen to streams to trigger refresh when data changes
  ref.watch(budgetsStreamProvider);
  ref.watch(activeAlertsStreamProvider);
  
  return engine.getDashboardData();
});

final budgetAlertRepositoryProvider = Provider<BudgetAlertRepository>((ref) {
  final isarService = ref.watch(isarInitializationServiceProvider);
  return BudgetAlertRepositoryImpl(BudgetAlertLocalDatasource(isarService.isar));
});

final activeAlertsStreamProvider = StreamProvider<List<BudgetAlertEntity>>((ref) {
  final repository = ref.watch(budgetAlertRepositoryProvider);
  return repository.watchActiveAlerts();
});

final alertHistoryStreamProvider = StreamProvider<List<BudgetAlertEntity>>((ref) {
  final repository = ref.watch(budgetAlertRepositoryProvider);
  return repository.watchAlertHistory();
});

final watchBudgetProvider = StreamProvider.family<BudgetEntity?, String>((ref, uuid) {
  final repository = ref.watch(budgetRepositoryProvider);
  return repository.watchBudget(uuid);
});

final categoryBudgetsProvider = Provider<List<BudgetEntity>>((ref) {
  final budgetsAsync = ref.watch(budgetsStreamProvider);
  return budgetsAsync.maybeWhen(
    data: (budgets) => budgets.where((b) => b.budgetType == 'category').toList(),
    orElse: () => [],
  );
});

final categoryBudgetStatsProvider = Provider<Map<String, dynamic>>((ref) {
  final categoryBudgets = ref.watch(categoryBudgetsProvider);
  double totalAllocated = 0;
  double totalSpent = 0;
  for (final b in categoryBudgets) {
    totalAllocated += b.amount;
    totalSpent += b.spentAmount;
  }
  return {
    'totalAllocated': totalAllocated,
    'totalSpent': totalSpent,
    'count': categoryBudgets.length,
  };
});
