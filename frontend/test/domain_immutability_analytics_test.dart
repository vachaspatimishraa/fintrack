import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/features/analytics/domain/entities/ai_insight_data.dart';
import 'package:fintrack/features/analytics/domain/entities/analytics_state.dart';
import 'package:fintrack/features/analytics/domain/entities/calendar_analytics_data.dart';
import 'package:fintrack/features/analytics/domain/entities/cash_flow_data.dart';
import 'package:fintrack/features/analytics/domain/entities/category_data.dart';
import 'package:fintrack/features/analytics/domain/entities/custom_report_data.dart';
import 'package:fintrack/features/analytics/domain/entities/expense_data.dart';
import 'package:fintrack/features/analytics/domain/entities/financial_health_data.dart';
import 'package:fintrack/features/analytics/domain/entities/income_data.dart';
import 'package:fintrack/features/analytics/domain/entities/monthly_report_data.dart';
import 'package:fintrack/features/analytics/domain/entities/spending_trend_data.dart';
import 'package:fintrack/features/analytics/domain/entities/weekly_report_data.dart';
import 'package:fintrack/features/analytics/domain/entities/yearly_report_data.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  final now = DateTime(2026, 11, 27, 14, 35);

  group('Analytics domain entities immutability, equality & copyWith', () {
    test('AIInsights, AnalyticsState, CashFlow, FinancialHealth, CustomReport', () {
      final insight = AIInsight(
        id: 'ai-1',
        title: 'Save more',
        description: 'Doing well',
        category: 'Savings',
        severity: 'Positive',
        confidence: 0.9,
        generatedAt: now,
      );
      final aiReport = AIInsightsReport(
        currentInsights: [insight],
        forecast: AIForecast.zero(),
        detectedPatterns: const [
          AISpendingPattern(
            name: 'Coffee',
            description: 'Daily coffee',
            frequency: 'daily',
            averageAmount: 5,
            category: 'Food',
          ),
        ],
      );
      expect(aiReport, equals(aiReport.copyWith()));
      expect(aiReport.hashCode, equals(aiReport.copyWith().hashCode));
      expect(aiReport.copyWith(isEmpty: true) == aiReport, isFalse);

      final st = AnalyticsState(
        totalBalance: 100,
        totalIncome: 200,
        totalExpense: 100,
        savings: 100,
        recentTransactions: [
          TransactionEntity(uuid: 't1', type: 'expense', category: 'Food', amount: 10, date: now),
        ],
      );
      expect(st, equals(st.copyWith()));
      expect(st.hashCode, equals(st.copyWith().hashCode));

      final cf = CashFlowReport(
        points: [CashFlowPoint(date: now, income: 10, expense: 5, netFlow: 5, runningBalance: 5)],
        netCashFlow: 5,
        averageDailyFlow: 5,
        highestIncome: 10,
        highestExpense: 5,
      );
      expect(cf, equals(cf.copyWith()));
      expect(cf.hashCode, equals(cf.copyWith().hashCode));

      final fh = FinancialHealthReport(
        overallScore: 80,
        rating: 'Good',
        ratingDescription: 'Healthy',
        improvementAdvice: 'Keep saving',
        breakdown: HealthBreakdown.zero(),
        strengths: const ['Savings'],
        weaknesses: const [],
        recommendations: const ['Invest'],
        historicalScores: [
          HistoricalHealthScore(
            date: now,
            overallScore: 80,
            savingsScore: 80,
            budgetScore: 80,
            cashFlowScore: 80,
            expenseScore: 80,
            incomeScore: 80,
            consistencyScore: 80,
          ),
        ],
      );
      expect(fh, equals(fh.copyWith()));
      expect(fh.hashCode, equals(fh.copyWith().hashCode));

      final cr = CustomReportDataset.empty().copyWith(
        filter: const CustomReportFilter(selectedCategories: ['Food']),
      );
      expect(cr, equals(cr.copyWith()));
      expect(cr.hashCode, equals(cr.copyWith().hashCode));
    });

    test('Calendar, Category, Expense, Income, Monthly, Trend, Weekly, Yearly', () {
      final calDay = CalendarDayData(
        date: now,
        income: 100,
        expense: 50,
        savings: 50,
        cashFlow: 50,
        transactionCount: 2,
        heatmapValue: 0.5,
        activityLevel: CalendarActivityLevel.medium,
        largestExpense: 50,
        largestIncome: 100,
        averageTransaction: 75,
        categoryDistribution: const {'Food': 50},
      );
      final calReport = CalendarAnalyticsReport.empty(now).copyWith(days: [calDay]);
      expect(calReport, equals(calReport.copyWith()));
      expect(calReport.hashCode, equals(calReport.copyWith().hashCode));

      final catReport = CategoryAnalyticsReport.empty().copyWith(
        rankings: const [
          CategoryRanking(
            categoryName: 'Food',
            amount: 100,
            percentage: 100,
            rank: 1,
            transactionCount: 2,
            categoryColor: '#4CAF50',
            categoryIcon: '🌯',
            averageAmount: 50,
          ),
        ],
      );
      expect(catReport, equals(catReport.copyWith()));
      expect(catReport.hashCode, equals(catReport.copyWith().hashCode));

      final expReport = ExpenseReport.empty().copyWith(totalExpense: 120);
      expect(expReport, equals(expReport.copyWith()));
      expect(expReport.hashCode, equals(expReport.copyWith().hashCode));

      final incReport = IncomeReport.empty().copyWith(totalIncome: 500);
      expect(incReport, equals(incReport.copyWith()));
      expect(incReport.hashCode, equals(incReport.copyWith().hashCode));

      final monReport = MonthlyReport(
        monthStart: now,
        monthEnd: now,
        summary: MonthlySummary.zero(),
        statistics: MonthlyStatistics.zero(),
        budgetProgress: MonthlyBudgetProgress.zero(),
        categories: const [],
        dailyBreakdown: const [],
        timeline: const [],
        comparison: MonthlyComparison.zero(),
        score: MonthlyScore.zero(),
        recommendations: const ['Save 10%'],
        exportHooks: MonthlyReportExportHooks.enabled(),
      );
      expect(monReport, equals(monReport.copyWith()));
      expect(monReport.hashCode, equals(monReport.copyWith().hashCode));

      final trendReport = SpendingTrendReport.empty().copyWith(totalSpending: 300);
      expect(trendReport, equals(trendReport.copyWith()));
      expect(trendReport.hashCode, equals(trendReport.copyWith().hashCode));

      final weekReport = WeeklyReport(
        weekStart: now,
        weekEnd: now,
        summary: const WeeklySummary(income: 100, expense: 50, savings: 50, cashFlow: 50),
        statistics: const WeeklyStatistics(
          totalTransactions: 1,
          incomeTransactions: 1,
          expenseTransactions: 0,
          averageDailyExpense: 0,
          averageDailyIncome: 100,
          averageTransaction: 100,
          largestExpense: 0,
          largestIncome: 100,
          mostActiveDay: null,
          leastActiveDay: null,
        ),
        categories: const [],
        dailyBreakdown: const [],
        timeline: const [],
        comparison: const WeeklyComparison(
          incomeChange: 0,
          expenseChange: 0,
          savingsChange: 0,
          cashFlowChange: 0,
          incomeGrowthPercentage: 0,
          expenseGrowthPercentage: 0,
          savingsGrowthPercentage: 0,
          cashFlowGrowthPercentage: 0,
        ),
        score: const WeeklyScore(score: 90, grade: 'A', status: 'Good', factors: ['Saving']),
        recommendations: const [],
        exportHooks: WeeklyReportExportHooks.enabled(),
      );
      expect(weekReport, equals(weekReport.copyWith()));
      expect(weekReport.hashCode, equals(weekReport.copyWith().hashCode));

      final yearReport = YearlyReport(
        yearStart: now,
        yearEnd: now,
        summary: YearlySummary.zero(),
        statistics: YearlyStatistics.zero(),
        budgetProgress: YearlyBudgetProgress.zero(),
        categories: const [],
        monthlyBreakdown: const [],
        timeline: const [],
        comparison: YearlyComparison.zero(),
        health: YearlyHealth.zero(),
        insights: const ['Steady growth'],
        exportHooks: YearlyReportExportHooks.enabled(),
      );
      expect(yearReport, equals(yearReport.copyWith()));
      expect(yearReport.hashCode, equals(yearReport.copyWith().hashCode));
    });
  });
}
