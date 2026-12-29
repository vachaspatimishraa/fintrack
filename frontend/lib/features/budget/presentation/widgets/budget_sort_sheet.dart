import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/features/budget/presentation/controllers/budget_list_controller.dart';

class BudgetSortSheet extends ConsumerWidget {
  const BudgetSortSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sortBy = ref.watch(budgetListProvider).filter.sortBy;

    return SafeArea(
      child: RadioGroup<String>(
        groupValue: sortBy,
        onChanged: (val) {
          if (val != null) _handleSort(ref, context, val);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('Sort By', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            const _SortTile(label: 'Newest First', value: 'newest'),
            const _SortTile(label: 'Oldest First', value: 'oldest'),
            const _SortTile(label: 'Name (A-Z)', value: 'name'),
            const _SortTile(label: 'Highest Amount', value: 'amount_high'),
            const _SortTile(label: 'Lowest Amount', value: 'amount_low'),
            const _SortTile(label: 'Highest Progress', value: 'progress_high'),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _handleSort(WidgetRef ref, BuildContext context, String value) {
    ref.read(budgetListProvider.notifier).setSortBy(value);
    Navigator.pop(context);
  }
}

class _SortTile extends StatelessWidget {
  final String label;
  final String value;

  const _SortTile({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return RadioListTile<String>(
      title: Text(label),
      value: value,
    );
  }
}
