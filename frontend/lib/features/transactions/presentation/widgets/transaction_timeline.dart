import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fintrack/features/transactions/presentation/widgets/sticky_date_header.dart';
import 'package:fintrack/features/transactions/presentation/widgets/transaction_tile.dart';

class _DayTransactionGroup {
  final String label;
  final List<TransactionEntity> transactions = [];
  double incomeTotal = 0.0;
  double expenseTotal = 0.0;

  _DayTransactionGroup({required this.label});

  void add(TransactionEntity tx) {
    transactions.add(tx);
    if (tx.type == 'income') {
      incomeTotal += tx.amount;
    } else {
      expenseTotal += tx.amount;
    }
  }
}

class TransactionTimeline extends StatelessWidget {
  final List<TransactionEntity> transactions;
  final DateTime? now;

  const TransactionTimeline({
    super.key,
    required this.transactions,
    this.now,
  });

  List<_DayTransactionGroup> _groupTransactions(List<TransactionEntity> list) {
    final referenceNow = now ?? DateTime.now();
    final today = DateTime(referenceNow.year, referenceNow.month, referenceNow.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final Map<DateTime, _DayTransactionGroup> grouped = {};
    for (final tx in list) {
      final dayKey = DateTime(tx.date.year, tx.date.month, tx.date.day);
      final group = grouped.putIfAbsent(
        dayKey,
        () => _DayTransactionGroup(
          label: _formatDayLabel(dayKey, today, yesterday),
        ),
      );
      group.add(tx);
    }
    return grouped.values.toList();
  }

  String _formatDayLabel(DateTime dayKey, DateTime today, DateTime yesterday) {
    if (dayKey == today) {
      return 'Today';
    } else if (dayKey == yesterday) {
      return 'Yesterday';
    } else {
      return DateFormat('d MMM yyyy').format(dayKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groupTransactions(transactions);

    return SliverMainAxisGroup(
      slivers: groups.expand((group) {
        return [
          SliverPersistentHeader(
            pinned: true,
            delegate: StickyDateHeaderDelegate(
              title: group.label,
              incomeTotal: group.incomeTotal,
              expenseTotal: group.expenseTotal,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final tx = group.transactions[index];
                  return TransactionTile(
                    key: ValueKey(tx.uuid),
                    transaction: tx,
                  );
                },
                childCount: group.transactions.length,
              ),
            ),
          ),
        ];
      }).toList(),
    );
  }
}
