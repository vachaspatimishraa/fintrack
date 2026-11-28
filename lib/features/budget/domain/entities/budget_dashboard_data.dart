import 'package:fintrack/core/utils/collection_equality.dart';
import 'package:fintrack/features/budget/domain/entities/budget_entity.dart';
import 'package:fintrack/features/budget/domain/entities/budget_statistics.dart';
import 'package:fintrack/features/budget/domain/entities/budget_alert_entity.dart';
import 'package:fintrack/features/budget/domain/entities/budget_insight.dart';

class BudgetDashboardData {
  final BudgetEntity? overallBudget;
  final List<BudgetEntity> categoryBudgets;
  final BudgetStatistics statistics;
  final List<BudgetAlertEntity> alerts;
  final List<BudgetInsight> recommendations;
  final List<dynamic> recentActivity; // Could be BudgetHistoryEntity or custom events

  const BudgetDashboardData({
    this.overallBudget,
    required this.categoryBudgets,
    required this.statistics,
    required this.alerts,
    required this.recommendations,
    required this.recentActivity,
  });

  BudgetDashboardData copyWith({
    BudgetEntity? overallBudget,
    bool clearOverallBudget = false,
    List<BudgetEntity>? categoryBudgets,
    BudgetStatistics? statistics,
    List<BudgetAlertEntity>? alerts,
    List<BudgetInsight>? recommendations,
    List<dynamic>? recentActivity,
  }) {
    return BudgetDashboardData(
      overallBudget: clearOverallBudget ? null : (overallBudget ?? this.overallBudget),
      categoryBudgets: categoryBudgets ?? this.categoryBudgets,
      statistics: statistics ?? this.statistics,
      alerts: alerts ?? this.alerts,
      recommendations: recommendations ?? this.recommendations,
      recentActivity: recentActivity ?? this.recentActivity,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BudgetDashboardData &&
        other.overallBudget == overallBudget &&
        listEquals(other.categoryBudgets, categoryBudgets) &&
        other.statistics == statistics &&
        listEquals(other.alerts, alerts) &&
        listEquals(other.recommendations, recommendations) &&
        listEquals(other.recentActivity, recentActivity);
  }

  @override
  int get hashCode => Object.hash(
        overallBudget,
        Object.hashAll(categoryBudgets),
        statistics,
        Object.hashAll(alerts),
        Object.hashAll(recommendations),
        Object.hashAll(recentActivity),
      );
}
