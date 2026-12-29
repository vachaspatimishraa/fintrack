import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/core/utils/formatter.dart';
import 'package:fintrack/features/goals/domain/entities/goal_entity.dart';
import 'package:fintrack/features/goals/presentation/controllers/goal_controller.dart';
import 'package:fintrack/features/goals/presentation/screens/create_edit_goal_screen.dart';
import 'package:fintrack/features/goals/providers/goal_provider.dart';

class GoalDetailsScreen extends ConsumerWidget {
  final String goalId;

  const GoalDetailsScreen({super.key, required this.goalId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalAsync = ref.watch(goalDetailsProvider(goalId));
    final forecastAsync = ref.watch(goalForecastProvider(goalId));
    final milestonesAsync = ref.watch(goalMilestonesProvider(goalId));
    final contributionsAsync = ref.watch(goalContributionsProvider(goalId));
    final controller = ref.read(goalControllerProvider);
    final theme = Theme.of(context);

    return goalAsync.when(
      data: (goal) {
        if (goal == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Goal Details')),
            body: const Center(child: Text('Goal not found.')),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(goal.title),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Edit goal',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => CreateEditGoalScreen(existingGoal: goal)),
                  );
                },
              ),
              PopupMenuButton<String>(
                onSelected: (action) async {
                  if (action == 'archive') {
                    await controller.archiveGoal(goal.uuid);
                  } else if (action == 'restore') {
                    await controller.restoreGoal(goal.uuid);
                  } else if (action == 'delete') {
                    await controller.deleteGoal(goal.uuid);
                    if (context.mounted) Navigator.pop(context);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: goal.status == 'archived' ? 'restore' : 'archive',
                    child: Text(goal.status == 'archived' ? 'Restore Goal' : 'Archive Goal'),
                  ),
                  const PopupMenuItem(value: 'delete', child: Text('Delete Goal')),
                ],
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddContributionDialog(context, ref, goal),
            icon: const Icon(Icons.add),
            label: const Text('Contribute'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              Card(
                elevation: 0,
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${AppFormatter.formatCurrency(goal.currentAmount)} / ${AppFormatter.formatCurrency(goal.targetAmount)}',
                        style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Semantics(
                        label: '${(goal.progress * 100).clamp(0, 100).toStringAsFixed(0)} percent saved',
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: goal.progress.clamp(0.0, 1.0),
                            minHeight: 10,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Deadline: ${AppFormatter.formatDate(goal.deadline)} • Status: ${goal.status.toUpperCase()}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              forecastAsync.when(
                data: (forecast) => Card(
                  elevation: 0,
                  child: ListTile(
                    leading: const Icon(Icons.insights),
                    title: Text('Forecast: ${forecast.feasibilityStatus}'),
                    subtitle: Text(
                      'Projected: ${AppFormatter.formatCurrency(forecast.projectedSavingsRate)}/mo • Required: ${AppFormatter.formatCurrency(forecast.requiredSavingsRate)}/mo',
                    ),
                  ),
                ),
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Milestones', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  TextButton.icon(
                    onPressed: () => _showAddMilestoneDialog(context, ref, goal),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add'),
                  ),
                ],
              ),
              milestonesAsync.when(
                data: (milestones) => milestones.isEmpty
                    ? const Card(
                        child: ListTile(title: Text('No milestones yet. Add one to break down your goal.')),
                      )
                    : Card(
                        child: Column(
                          children: milestones.map((m) {
                            return CheckboxListTile(
                              value: m.isCompleted,
                              onChanged: (_) => controller.toggleMilestone(m),
                              title: Text(m.title),
                              subtitle: Text('Target: ${AppFormatter.formatCurrency(m.targetAmount)}'),
                            );
                          }).toList(),
                        ),
                      ),
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Error loading milestones: $e'),
              ),
              const SizedBox(height: 16),
              Text('Contributions', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              contributionsAsync.when(
                data: (items) => items.isEmpty
                    ? const Card(child: ListTile(title: Text('No contributions recorded yet.')))
                    : Card(
                        child: Column(
                          children: items.map((c) {
                            return ListTile(
                              leading: const Icon(Icons.savings_outlined),
                              title: Text(AppFormatter.formatCurrency(c.amount)),
                              subtitle: Text(
                                '${AppFormatter.formatDate(c.createdAt)}${c.note != null ? ' • ${c.note}' : ''}',
                              ),
                              trailing: IconButton(
                                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => controller.deleteContribution(c.uuid, goal.uuid),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Error loading contributions: $e'),
              ),
            ],
          ),
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator.adaptive())),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Goal Details')),
        body: Center(child: Text('Error: $err')),
      ),
    );
  }

  Future<void> _showAddContributionDialog(BuildContext context, WidgetRef ref, GoalEntity goal) async {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Text('Add Contribution'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dlgCtx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
              if (amount <= 0) return;
              Navigator.pop(dlgCtx);
              await ref.read(goalControllerProvider).addContribution(
                    goalId: goal.uuid,
                    amount: amount,
                    note: noteCtrl.text,
                  );
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddMilestoneDialog(BuildContext context, WidgetRef ref, GoalEntity goal) async {
    final titleCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Text('Add Milestone'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Milestone Title'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: targetCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Target Amount'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dlgCtx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final target = double.tryParse(targetCtrl.text.trim()) ?? 0;
              if (titleCtrl.text.trim().isEmpty || target <= 0) return;
              Navigator.pop(dlgCtx);
              await ref.read(goalControllerProvider).addMilestone(
                    goalId: goal.uuid,
                    title: titleCtrl.text,
                    targetAmount: target,
                  );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
