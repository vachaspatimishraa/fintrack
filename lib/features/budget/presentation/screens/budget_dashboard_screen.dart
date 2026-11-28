import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/features/budget/providers/budget_provider.dart';
import 'package:fintrack/features/budget/presentation/widgets/overall_budget_card.dart';
import 'package:fintrack/features/budget/presentation/widgets/budget_statistics_card.dart';
import 'package:fintrack/features/budget/presentation/widgets/budget_efficiency_card.dart';
import 'package:fintrack/features/budget/presentation/widgets/category_budget_progress_ring.dart';
import 'package:fintrack/features/budget/presentation/widgets/category_budget_grid.dart';
import 'package:fintrack/features/budget/presentation/widgets/budget_alert_section.dart';
import 'package:fintrack/features/budget/presentation/widgets/budget_recommendation_section.dart';
import 'package:fintrack/features/budget/presentation/widgets/recent_activity_timeline.dart';
import 'package:fintrack/features/budget/presentation/widgets/quick_action_panel.dart';
import 'package:fintrack/shared/widgets/active_wallet_pill.dart';
import 'package:fintrack/shared/widgets/adaptive_layout.dart';

class BudgetDashboardScreen extends ConsumerWidget {
  const BudgetDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(budgetDashboardProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budget Dashboard'),
        actions: [
          const ActiveWalletPill(),
          IconButton(
            tooltip: 'Refresh budget dashboard',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(budgetDashboardProvider),
          ),
        ],
      ),
      body: dashboardAsync.when(
        data: (data) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(budgetDashboardProvider),
          child: AdaptiveDualPane(
            primaryFlex: 5,
            secondaryFlex: 7,
            compactBuilder: (_) => ListView(
              padding: const EdgeInsets.all(16),
              children: [
                OverallBudgetCard(budget: data.overallBudget),
                if (data.overallBudget != null) ...[
                  const SizedBox(height: 24),
                  Center(
                    child: CategoryBudgetProgressRing(
                      progress: data.overallBudget!.progress,
                      size: 200,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                BudgetStatisticsCard(statistics: data.statistics),
                const SizedBox(height: 16),
                BudgetEfficiencyCard(
                  score: data.statistics.overallProgress,
                  status: 'Good',
                ),
                const SizedBox(height: 16),
                BudgetAlertSection(alerts: data.alerts),
                const SizedBox(height: 16),
                CategoryBudgetGrid(budgets: data.categoryBudgets),
                const SizedBox(height: 16),
                BudgetRecommendationSection(recommendations: data.recommendations),
                const SizedBox(height: 16),
                RecentActivityTimeline(activity: data.recentActivity),
                const SizedBox(height: 16),
                const QuickActionPanel(),
                const SizedBox(height: 100),
              ],
            ),
            primary: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 0, 24),
              children: [
                OverallBudgetCard(budget: data.overallBudget),
                if (data.overallBudget != null) ...[
                  const SizedBox(height: 20),
                  Center(
                    child: CategoryBudgetProgressRing(
                      progress: data.overallBudget!.progress,
                      size: 200,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                BudgetStatisticsCard(statistics: data.statistics),
                const SizedBox(height: 16),
                BudgetEfficiencyCard(
                  score: data.statistics.overallProgress,
                  status: 'Good',
                ),
              ],
            ),
            secondary: ListView(
              padding: const EdgeInsets.fromLTRB(0, 16, 20, 48),
              children: [
                const QuickActionPanel(),
                const SizedBox(height: 16),
                BudgetAlertSection(alerts: data.alerts),
                const SizedBox(height: 16),
                CategoryBudgetGrid(budgets: data.categoryBudgets),
                const SizedBox(height: 16),
                BudgetRecommendationSection(recommendations: data.recommendations),
                const SizedBox(height: 16),
                RecentActivityTimeline(activity: data.recentActivity),
              ],
            ),
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
    );
  }
}
