import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/core/utils/date_range.dart';
import 'package:fintrack/features/transactions/presentation/controllers/transaction_list_controller.dart';

class QuickFilterChips extends ConsumerWidget {
  const QuickFilterChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listState = ref.watch(transactionListProvider);
    final notifier = ref.read(transactionListProvider.notifier);
    final filter = listState.filter;

    final surfaceColor = Theme.of(context).scaffoldBackgroundColor;
    return ShaderMask(
      shaderCallback: (bounds) => LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.white,
          Colors.white,
          surfaceColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.9, 1.0],
      ).createShader(bounds),
      blendMode: BlendMode.dstIn,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(right: 20.0),
        child: Row(
          children: [
          // Today Chip
          _filterChip(
            context: context,
            label: 'Today',
            isSelected: _isToday(filter.dateRange),
            onSelected: (selected) {
              final range = selected ? DateRange(
                start: DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day),
                end: DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day),
              ) : null;
              notifier.updateFilter(filter.copyWith(dateRange: range));
            },
          ),
          const SizedBox(width: 8),

          // Week Chip (7 Days)
          _filterChip(
            context: context,
            label: 'Week',
            isSelected: _isPast7Days(filter.dateRange),
            onSelected: (selected) {
              final range = selected ? DateRange(
                start: DateTime.now().subtract(const Duration(days: 7)),
                end: DateTime.now(),
              ) : null;
              notifier.updateFilter(filter.copyWith(dateRange: range));
            },
          ),
          const SizedBox(width: 8),

          // Month Chip
          _filterChip(
            context: context,
            label: 'Month',
            isSelected: _isThisMonth(filter.dateRange),
            onSelected: (selected) {
              final range = selected ? DateRange(
                start: DateTime(DateTime.now().year, DateTime.now().month, 1),
                end: DateTime(DateTime.now().year, DateTime.now().month + 1, 0),
              ) : null;
              notifier.updateFilter(filter.copyWith(dateRange: range));
            },
          ),
          const SizedBox(width: 8),

          // Income Chip
          _filterChip(
            context: context,
            label: 'Income',
            isSelected: filter.type == 'income',
            onSelected: (selected) {
              notifier.updateFilter(filter.copyWith(type: selected ? 'income' : null));
            },
          ),
          const SizedBox(width: 8),

          // Expense Chip
          _filterChip(
            context: context,
            label: 'Expense',
            isSelected: filter.type == 'expense',
            onSelected: (selected) {
              notifier.updateFilter(filter.copyWith(type: selected ? 'expense' : null));
            },
          ),
          const SizedBox(width: 8),

          // Receipt Chip
          _filterChip(
            context: context,
            label: 'Receipt',
            isSelected: filter.hasReceipt == true,
            onSelected: (selected) {
              notifier.updateFilter(filter.copyWith(hasReceipt: selected ? true : null));
            },
          ),
          const SizedBox(width: 8),

          // Pending Sync Chip
          _filterChip(
            context: context,
            label: 'Pending Sync',
            isSelected: filter.syncStatus == 'pending',
            onSelected: (selected) {
              notifier.updateFilter(filter.copyWith(syncStatus: selected ? 'pending' : null));
            },
          ),
        ],
      ),
      ),
    );
  }

  Widget _filterChip({
    required BuildContext context,
    required String label,
    required bool isSelected,
    required ValueChanged<bool> onSelected,
  }) {
    final theme = Theme.of(context);
    return FilterChip(
      label: Text(
        label,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      selected: isSelected,
      onSelected: onSelected,
      selectedColor: theme.colorScheme.primaryContainer,
      checkmarkColor: theme.colorScheme.primary,
      backgroundColor: theme.colorScheme.surfaceContainerHighest,
      labelStyle: TextStyle(
        color: isSelected ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSurface,
      ),
      side: BorderSide(
        color: isSelected ? theme.colorScheme.primary : theme.colorScheme.outlineVariant,
      ),
    );
  }

  bool _isToday(DateRange? range) {
    if (range == null) return false;
    final now = DateTime.now();
    return range.start.year == now.year &&
        range.start.month == now.month &&
        range.start.day == now.day &&
        range.end.year == now.year &&
        range.end.month == now.month &&
        range.end.day == now.day;
  }

  bool _isPast7Days(DateRange? range) {
    if (range == null) return false;
    final diff = range.end.difference(range.start).inDays;
    return diff >= 6 && diff <= 8 && range.end.isAfter(DateTime.now().subtract(const Duration(minutes: 10)));
  }

  bool _isThisMonth(DateRange? range) {
    if (range == null) return false;
    final now = DateTime.now();
    return range.start.year == now.year &&
        range.start.month == now.month &&
        range.start.day == 1;
  }
}
