import 'package:flutter/material.dart';
import 'package:fintrack/features/analytics/presentation/widgets/skeleton_loaders.dart';

class SkeletonMonthlyReport extends StatelessWidget {
  const SkeletonMonthlyReport({super.key});

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 16);
    const summaryRow = Row(
      children: [
        Expanded(child: SkeletonCard(height: 120)),
        SizedBox(width: 12),
        Expanded(child: SkeletonCard(height: 120)),
      ],
    );
    const summaryAndBudget = <Widget>[
      summaryRow,
      SizedBox(height: 12),
      summaryRow,
      gap,
      SkeletonCard(height: 160),
    ];
    const categories = SkeletonCard(height: 220);
    const trend = SkeletonChart(height: 200);
    const score = SkeletonCard(height: 140);
    const recommendations = SkeletonCard(height: 180);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 720;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 48,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              if (isWide) ...[
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [...summaryAndBudget, gap, trend],
                      ),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          score,
                          gap,
                          categories,
                          gap,
                          recommendations,
                          gap,
                          SkeletonCard(height: 160), // Statistics
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const SkeletonCard(height: 120), // Export section
              ] else ...[
                ...summaryAndBudget,
                gap,
                categories,
                gap,
                trend,
                gap,
                score,
                gap,
                recommendations,
              ],
            ],
          ),
        );
      },
    );
  }
}
