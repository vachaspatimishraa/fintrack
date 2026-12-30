import 'package:flutter/material.dart';
import 'package:fintrack/core/utils/formatter.dart';

class StickyDateHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String title;
  final double incomeTotal;
  final double expenseTotal;

  StickyDateHeaderDelegate({
    required this.title,
    this.incomeTotal = 0.0,
    this.expenseTotal = 0.0,
  });

  @override
  double get minExtent => 44.0;

  @override
  double get maxExtent => 44.0;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasIncome = incomeTotal > 0;
    final hasExpense = expenseTotal > 0;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
            width: 0.8,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            flex: 2,
            child: Text(
              title,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          if (hasIncome || hasExpense) ...[
            const SizedBox(width: 8),
            Flexible(
              flex: 3,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasIncome)
                      Text(
                        '+${AppFormatter.formatCurrency(incomeTotal)}',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.primary,
                          fontFeatures: const [
                            FontFeature.tabularFigures(),
                            FontFeature.slashedZero(),
                          ],
                        ),
                      ),
                    if (hasIncome && hasExpense) const SizedBox(width: 8),
                    if (hasExpense)
                      Text(
                        '-${AppFormatter.formatCurrency(expenseTotal)}',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.error,
                          fontFeatures: const [
                            FontFeature.tabularFigures(),
                            FontFeature.slashedZero(),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant StickyDateHeaderDelegate oldDelegate) {
    return oldDelegate.title != title ||
        oldDelegate.incomeTotal != incomeTotal ||
        oldDelegate.expenseTotal != expenseTotal;
  }
}
