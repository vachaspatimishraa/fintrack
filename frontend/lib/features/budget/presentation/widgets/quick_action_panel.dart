import 'package:flutter/material.dart';
import 'package:fintrack/core/constants/colors.dart';
import 'package:fintrack/features/budget/presentation/screens/add_edit_budget_screen.dart';
import 'package:fintrack/features/budget/presentation/screens/budget_analytics_screen.dart';
import 'package:fintrack/features/budget/presentation/screens/budget_history_screen.dart';
import 'package:fintrack/features/budget/presentation/screens/budget_recommendation_screen.dart';

class QuickActionPanel extends StatelessWidget {
  const QuickActionPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Text(
            'Quick Actions',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        Row(
          children: [
            _ActionChip(
              label: 'Create',
              icon: Icons.add_circle_outline_rounded,
              color: AppColors.primary,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddEditBudgetScreen()),
              ),
            ),
            const SizedBox(width: 8),
            _ActionChip(
              label: 'Analytics',
              icon: Icons.bar_chart_rounded,
              color: AppColors.sky,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const BudgetAnalyticsScreen()),
              ),
            ),
            const SizedBox(width: 8),
            _ActionChip(
              label: 'History',
              icon: Icons.history_rounded,
              color: AppColors.amber,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const BudgetHistoryScreen()),
              ),
            ),
            const SizedBox(width: 8),
            _ActionChip(
              label: 'Coach',
              icon: Icons.lightbulb_outline_rounded,
              color: AppColors.emerald,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const BudgetRecommendationScreen()),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ActionChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        label: '$label budget action',
        child: Card(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 4.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Icon(icon, size: 22, color: color),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
