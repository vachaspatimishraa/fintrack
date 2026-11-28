import 'package:flutter/material.dart';
import 'package:fintrack/features/budget/domain/entities/budget_insight.dart';

class BudgetInsightCard extends StatelessWidget {
  final BudgetInsight insight;

  const BudgetInsightCard({super.key, required this.insight});

  static IconData _resolveIcon(String iconName) {
    return switch (iconName) {
      'warning' => Icons.warning,
      'info' => Icons.info,
      'check_circle' => Icons.check_circle,
      'trending_down' => Icons.trending_down,
      _ => Icons.lightbulb_outline,
    };
  }

  @override
  Widget build(BuildContext context) {
    final color = Color(insight.colorValue);
    return Card(
      color: color.withValues(alpha: 0.05),
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: 0.2)),
      ),
      child: ListTile(
        leading: Icon(_resolveIcon(insight.iconName), color: color),
        title: Text(
          insight.message,
          style: TextStyle(fontSize: 14, color: color.withValues(alpha: 0.8), fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
