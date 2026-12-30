import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:fintrack/core/utils/date_range.dart';
import 'package:fintrack/features/transactions/presentation/controllers/transaction_list_controller.dart';

class SevenDayFilterBar extends ConsumerWidget {
  final DateTime? now;

  const SevenDayFilterBar({super.key, this.now});

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool isSelectedDay(DateRange? range, DateTime day) {
    if (range == null) return false;
    final start = _dayOnly(range.start);
    final end = _dayOnly(range.end);
    final target = _dayOnly(day);
    return start == target && end == target;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(transactionListProvider).filter;
    final notifier = ref.read(transactionListProvider.notifier);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final today = _dayOnly(now ?? DateTime.now());
    final days = List<DateTime>.generate(
      7,
      (index) => today.subtract(Duration(days: 6 - index)),
    );

    return Row(
      children: [
        for (int i = 0; i < days.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: _DayPill(
              day: days[i],
              isToday: days[i] == today,
              isSelected: isSelectedDay(filter.dateRange, days[i]),
              colorScheme: colorScheme,
              onTap: () {
                final target = days[i];
                final currentlySelected = isSelectedDay(filter.dateRange, target);
                final nextRange = currentlySelected
                    ? null
                    : DateRange(start: target, end: target);
                notifier.updateFilter(filter.copyWith(dateRange: nextRange));
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _DayPill extends StatelessWidget {
  final DateTime day;
  final bool isToday;
  final bool isSelected;
  final ColorScheme colorScheme;
  final VoidCallback onTap;

  const _DayPill({
    required this.day,
    required this.isToday,
    required this.isSelected,
    required this.colorScheme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final weekday = DateFormat('EEE').format(day);
    final fullLabel = DateFormat('EEE, d MMM yyyy').format(day);
    final tooltip = isSelected ? '$fullLabel (tap to clear)' : fullLabel;

    final backgroundColor = isSelected
        ? colorScheme.primary
        : (isToday
            ? colorScheme.primaryContainer.withValues(alpha: 0.45)
            : colorScheme.surfaceContainerHighest);

    final borderColor = isSelected
        ? colorScheme.primary
        : (isToday
            ? colorScheme.primary.withValues(alpha: 0.6)
            : colorScheme.outlineVariant);

    final labelColor = isSelected
        ? colorScheme.onPrimary.withValues(alpha: 0.9)
        : (isToday ? colorScheme.primary : colorScheme.onSurfaceVariant);

    final numberColor = isSelected
        ? colorScheme.onPrimary
        : (isToday ? colorScheme.primary : colorScheme.onSurface);

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        selected: isSelected,
        label: tooltip,
        child: Material(
          color: backgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: borderColor, width: isSelected || isToday ? 1.2 : 1.0),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 2.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    weekday,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.fade,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: labelColor,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    '${day.day}',
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: numberColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
