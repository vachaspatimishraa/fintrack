import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/features/budget/domain/entities/budget_alert_entity.dart';
import 'package:fintrack/features/budget/domain/entities/budget_analytics.dart';
import 'package:fintrack/features/budget/domain/entities/budget_category_entity.dart';
import 'package:fintrack/features/budget/domain/entities/budget_dashboard_data.dart';
import 'package:fintrack/features/budget/domain/entities/budget_entity.dart';
import 'package:fintrack/features/budget/domain/entities/budget_event_bus.dart';
import 'package:fintrack/features/budget/domain/entities/budget_history_entity.dart';
import 'package:fintrack/features/budget/domain/entities/budget_history_record.dart';
import 'package:fintrack/features/budget/domain/entities/budget_insight.dart';
import 'package:fintrack/features/budget/domain/entities/budget_query_filter.dart';
import 'package:fintrack/features/budget/domain/entities/budget_recommendation_entity.dart';
import 'package:fintrack/features/budget/domain/entities/budget_statistics.dart';
import 'package:fintrack/features/budget/domain/entities/category_budget_distribution.dart';
import 'package:fintrack/features/goals/domain/entities/goal_analytics_model.dart';
import 'package:fintrack/features/goals/domain/entities/goal_forecast_model.dart';
import 'package:fintrack/features/goals/domain/entities/goal_progress_model.dart';
import 'package:fintrack/features/goals/domain/entities/goal_reminder_model.dart';
import 'package:fintrack/features/goals/domain/entities/goal_sync_status.dart';
import 'package:fintrack/features/goals/domain/entities/goal_template_model.dart';

void main() {
  final now = DateTime(2026, 11, 27, 14, 30);

  group('Budget domain entities value equality & copyWith', () {
    test('all budget entities implement equality, hashCode, and copyWith', () {
      final alert = BudgetAlertEntity(
        uuid: 'al-1',
        budgetId: 'b-1',
        alertType: 'warning',
        severity: 'high',
        title: '80% reached',
        message: 'Almost at limit',
        threshold: 0.8,
        createdAt: now,
      );
      expect(alert, equals(alert.copyWith()));
      expect(alert.hashCode, equals(alert.copyWith().hashCode));

      const analytics = BudgetAnalytics(
        currentMonthBudget: 1000,
        currentMonthSpent: 400,
        remainingBudget: 600,
        utilizationPercentage: 40,
        averageDailySpending: 20,
        remainingDailyLimit: 30,
        monthlySavings: 600,
        overspentAmount: 0,
        forecastedSpending: 600,
        budgetEfficiencyScore: 85,
        healthStatus: 'Good',
        successRate: 90,
      );
      expect(analytics, equals(analytics.copyWith()));
      expect(analytics.hashCode, equals(analytics.copyWith().hashCode));

      final cat = BudgetCategoryEntity(
        uuid: 'bc-1',
        budgetId: 'b-1',
        categoryId: 'Food',
        allocatedAmount: 500,
        createdAt: now,
        updatedAt: now,
      );
      expect(cat, equals(cat.copyWith()));
      expect(cat.hashCode, equals(cat.copyWith().hashCode));

      const stats = BudgetStatistics(
        totalBudget: 1000,
        totalSpent: 400,
        remaining: 600,
        overallProgress: 0.4,
        activeBudgets: 1,
        completedBudgets: 0,
        exceededBudgets: 0,
        averageBudget: 1000,
        averageSpending: 400,
      );
      expect(stats, equals(stats.copyWith()));
      expect(stats.hashCode, equals(stats.copyWith().hashCode));

      final budget = BudgetEntity(
        uuid: 'b-1',
        ownerId: 'u-1',
        title: 'Monthly',
        budgetType: 'overall',
        amount: 1000,
        startDate: now,
        endDate: now.add(const Duration(days: 30)),
        createdAt: now,
        updatedAt: now,
      );
      final dash = BudgetDashboardData(
        overallBudget: budget,
        categoryBudgets: [budget],
        statistics: stats,
        alerts: [alert],
        recommendations: const [
          BudgetInsight(
            message: 'Healthy',
            iconName: 'check_circle',
            colorValue: 0xFF4CAF50,
            type: 'positive',
          ),
        ],
        recentActivity: const ['created'],
      );
      expect(dash, equals(dash.copyWith()));
      expect(dash.hashCode, equals(dash.copyWith().hashCode));
      expect(dash.copyWith(clearOverallBudget: true).overallBudget, isNull);

      const ev = BudgetEvent(
        type: BudgetEventType.budgetCreated,
        budgetUuid: 'b-1',
        payload: {'x': 1},
      );
      expect(ev, equals(ev.copyWith()));
      expect(ev.hashCode, equals(ev.copyWith().hashCode));

      final hist = BudgetHistoryEntity(
        uuid: 'h-1',
        budgetId: 'b-1',
        action: 'update',
        oldValue: '900',
        newValue: '1000',
        timestamp: now,
        deviceId: 'dev-1',
      );
      expect(hist, equals(hist.copyWith()));
      expect(hist.hashCode, equals(hist.copyWith().hashCode));

      final histRec = BudgetHistoryRecord(
        month: 'Nov',
        year: 2026,
        budgetAmount: 1000,
        spentAmount: 400,
        remainingAmount: 600,
        savings: 600,
        utilizationPercentage: 40,
        status: 'Successful',
        createdAt: now,
        updatedAt: now,
      );
      expect(histRec, equals(histRec.copyWith()));
      expect(histRec.hashCode, equals(histRec.copyWith().hashCode));

      const qf = BudgetQueryFilter(query: 'food', status: 'active');
      expect(qf, equals(qf.copyWith()));
      expect(qf.hashCode, equals(qf.copyWith().hashCode));

      final rec = BudgetRecommendationEntity(
        uuid: 'r-1',
        userId: 'u-1',
        type: 'reduce',
        title: 'Cut Dining',
        message: 'Save 15%',
        reason: 'Trend up',
        createdAt: now,
        severity: 'medium',
      );
      expect(rec, equals(rec.copyWith()));
      expect(rec.hashCode, equals(rec.copyWith().hashCode));

      const dist = CategoryBudgetDistribution(
        categoryId: 'Food',
        categoryName: 'Food',
        allocatedAmount: 500,
        spentAmount: 200,
        percentageOfTotalBudget: 50,
        progress: 40,
      );
      expect(dist, equals(dist.copyWith()));
      expect(dist.hashCode, equals(dist.copyWith().hashCode));
    });
  });

  group('Goals domain entities value equality & copyWith', () {
    test('all goal models implement equality, hashCode, and copyWith', () {
      const ga = GoalAnalyticsModel(
        goalId: 'g-1',
        monthlyProgress: [100, 200],
        averageMonthlyContribution: 150,
        highestContribution: 200,
        totalContributions: 2,
        averageTimeBetweenContributions: Duration(days: 30),
      );
      expect(ga, equals(ga.copyWith()));
      expect(ga.hashCode, equals(ga.copyWith().hashCode));

      final gf = GoalForecastModel(
        goalId: 'g-1',
        expectedCompletionDate: now,
        projectedSavingsRate: 200,
        requiredSavingsRate: 180,
        feasibilityStatus: 'On track',
      );
      expect(gf, equals(gf.copyWith()));
      expect(gf.hashCode, equals(gf.copyWith().hashCode));

      const gp = GoalProgressModel(
        goalId: 'g-1',
        percentage: 50,
        currentAmount: 500,
        targetAmount: 1000,
        remainingAmount: 500,
        completedMilestones: 1,
        totalMilestones: 2,
      );
      expect(gp, equals(gp.copyWith()));
      expect(gp.hashCode, equals(gp.copyWith().hashCode));

      final gr = GoalReminderModel(
        uuid: 'rem-1',
        goalId: 'g-1',
        title: 'Save today',
        message: 'Deposit 100',
        scheduledDate: now,
        repeatInterval: 'Monthly',
      );
      expect(gr, equals(gr.copyWith()));
      expect(gr.hashCode, equals(gr.copyWith().hashCode));

      final gs = GoalSyncStatus(
        isSyncing: false,
        lastSyncAt: now,
        pendingItems: 0,
      );
      expect(gs, equals(gs.copyWith()));
      expect(gs.copyWith(clearLastSyncAt: true).lastSyncAt, isNull);

      const gt = GoalTemplateModel(
        uuid: 'tpl-1',
        title: 'Emergency Fund',
        category: 'Savings',
        suggestedAmount: 5000,
        commonMilestones: ['1 month', '3 months'],
      );
      expect(gt, equals(gt.copyWith()));
      expect(gt.hashCode, equals(gt.copyWith().hashCode));
    });
  });
}
