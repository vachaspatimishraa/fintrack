import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/core/utils/formatter.dart';
import 'package:fintrack/features/goals/domain/entities/goal_entity.dart';
import 'package:fintrack/features/goals/domain/entities/goal_template_model.dart';
import 'package:fintrack/features/goals/presentation/controllers/goal_controller.dart';
import 'package:fintrack/features/goals/presentation/screens/create_edit_goal_screen.dart';
import 'package:fintrack/features/goals/presentation/screens/goal_details_screen.dart';
import 'package:fintrack/features/goals/providers/goal_provider.dart';

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  String _selectedFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final goalsAsync = ref.watch(goalsStreamProvider);
    final summaryAsync = ref.watch(goalSummaryProvider);
    final templatesAsync = ref.watch(goalTemplateProvider);
    final controller = ref.read(goalControllerProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Savings Goals'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            tooltip: 'Sync goals',
            onPressed: () async {
              await controller.sync();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Goals synced')),
                );
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateEditGoalScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('New Goal'),
      ),
      body: goalsAsync.when(
        data: (goals) {
          final filtered = _filterGoals(goals);
          return LayoutBuilder(
            builder: (context, constraints) {
              final isTablet = constraints.maxWidth >= 720;
              return RefreshIndicator.adaptive(
                onRefresh: () async {
                  ref.invalidate(goalsStreamProvider);
                  ref.invalidate(goalSummaryProvider);
                },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  children: [
                    _SummaryBanner(summaryAsync: summaryAsync),
                    const SizedBox(height: 16),
                    _FilterBar(
                      selected: _selectedFilter,
                      onSelected: (value) => setState(() => _selectedFilter = value),
                    ),
                    const SizedBox(height: 16),
                    templatesAsync.when(
                      data: (templates) => _TemplatesStrip(
                        templates: templates,
                        onApply: (tpl) async {
                          await controller.applyTemplate(tpl.uuid);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Created "${tpl.title}" goal')),
                            );
                          }
                        },
                      ),
                      loading: () => const SizedBox.shrink(),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 16),
                    if (filtered.isEmpty)
                      _EmptyGoalsCard(
                        filter: _selectedFilter,
                        onCreate: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const CreateEditGoalScreen()),
                          );
                        },
                      )
                    else if (isTablet)
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.55,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) => _GoalCard(
                          goal: filtered[index],
                          onTap: () => _openDetails(context, filtered[index]),
                          onContribute: () => _showQuickContribute(context, filtered[index]),
                        ),
                      )
                    else
                      ...filtered.map(
                        (goal) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _GoalCard(
                            goal: goal,
                            onTap: () => _openDetails(context, goal),
                            onContribute: () => _showQuickContribute(context, goal),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator.adaptive()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Unable to load goals: $err', style: theme.textTheme.bodyLarge),
          ),
        ),
      ),
    );
  }

  List<GoalEntity> _filterGoals(List<GoalEntity> goals) {
    if (_selectedFilter == 'all') return goals;
    return goals.where((g) => g.status == _selectedFilter).toList();
  }

  void _openDetails(BuildContext context, GoalEntity goal) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => GoalDetailsScreen(goalId: goal.uuid)),
    );
  }

  Future<void> _showQuickContribute(BuildContext context, GoalEntity goal) async {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            MediaQuery.viewInsetsOf(sheetCtx).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Add Contribution to ${goal.title}',
                style: Theme.of(sheetCtx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixIcon: Icon(Icons.savings_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: () async {
                  final amount = double.tryParse(amountController.text.trim()) ?? 0;
                  if (amount <= 0) return;
                  Navigator.pop(sheetCtx);
                  await ref.read(goalControllerProvider).addContribution(
                        goalId: goal.uuid,
                        amount: amount,
                        note: noteController.text,
                      );
                },
                icon: const Icon(Icons.check),
                label: const Text('Save Contribution'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SummaryBanner extends StatelessWidget {
  final AsyncValue<Map<String, dynamic>> summaryAsync;

  const _SummaryBanner({required this.summaryAsync});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return summaryAsync.when(
      data: (summary) {
        final totalSaved = (summary['totalSavedAmount'] as num?)?.toDouble() ?? 0.0;
        final totalTarget = (summary['totalTargetAmount'] as num?)?.toDouble() ?? 0.0;
        final progress = (summary['overallProgress'] as num?)?.toDouble() ?? 0.0;
        final active = summary['activeGoals'] as int? ?? 0;
        final completed = summary['completedGoals'] as int? ?? 0;

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primaryContainer,
                theme.colorScheme.secondaryContainer,
              ],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total Saved',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  Chip(
                    label: Text('$active active • $completed done'),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${AppFormatter.formatCurrency(totalSaved)} / ${AppFormatter.formatCurrency(totalTarget)}',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 12),
              Semantics(
                label: 'Overall savings progress ${(progress * 100).toStringAsFixed(0)} percent',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 8,
                  ),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox(height: 100, child: Center(child: CircularProgressIndicator.adaptive())),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelected;

  const _FilterBar({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    const options = [
      ('all', 'All'),
      ('active', 'Active'),
      ('completed', 'Completed'),
      ('archived', 'Archived'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options.map((opt) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(opt.$2),
              selected: selected == opt.$1,
              onSelected: (_) => onSelected(opt.$1),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _TemplatesStrip extends StatelessWidget {
  final List<GoalTemplateModel> templates;
  final ValueChanged<GoalTemplateModel> onApply;

  const _TemplatesStrip({required this.templates, required this.onApply});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (templates.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Templates',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: templates.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final tpl = templates[index];
              return ActionChip(
                avatar: const Icon(Icons.auto_awesome, size: 18),
                label: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tpl.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                    if (tpl.suggestedAmount != null)
                      Text(
                        AppFormatter.formatCurrency(tpl.suggestedAmount!),
                        style: theme.textTheme.labelSmall,
                      ),
                  ],
                ),
                onPressed: () => onApply(tpl),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  final GoalEntity goal;
  final VoidCallback onTap;
  final VoidCallback onContribute;

  const _GoalCard({
    required this.goal,
    required this.onTap,
    required this.onContribute,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pct = (goal.progress * 100).clamp(0.0, 100.0);
    final daysLeft = goal.deadline.difference(DateTime.now()).inDays;
    final remaining = (goal.targetAmount - goal.currentAmount).clamp(0.0, double.infinity);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Semantics(
                label: '${goal.title} progress ${pct.toStringAsFixed(0)} percent',
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: CustomPaint(
                    painter: _GoalRingPainter(
                      progress: goal.progress.clamp(0.0, 1.0),
                      color: goal.isCompleted
                          ? Colors.green
                          : theme.colorScheme.primary,
                      trackColor: theme.colorScheme.surfaceContainerHighest,
                    ),
                    child: Center(
                      child: Text(
                        '${pct.toStringAsFixed(0)}%',
                        style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            goal.title,
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            goal.category,
                            style: theme.textTheme.labelSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${AppFormatter.formatCurrency(goal.currentAmount)} of ${AppFormatter.formatCurrency(goal.targetAmount)}',
                      style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      remaining == 0
                          ? 'Goal completed'
                          : '${AppFormatter.formatCurrency(remaining)} left • ${daysLeft >= 0 ? '$daysLeft days left' : 'Past deadline'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (!goal.isCompleted && goal.status == 'active')
                IconButton(
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  tooltip: 'Add contribution',
                  icon: Icon(Icons.add_circle_outline, color: theme.colorScheme.primary),
                  onPressed: onContribute,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyGoalsCard extends StatelessWidget {
  final String filter;
  final VoidCallback onCreate;

  const _EmptyGoalsCard({required this.filter, required this.onCreate});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Icon(Icons.flag_outlined, size: 52, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(
              filter == 'all' ? 'No savings goals yet' : 'No $filter goals',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Pick a template above or create a custom target to track your milestones.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(160, 48)),
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('Create Goal'),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;

  const _GoalRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 5;
    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke;
    final fillPaint = Paint()
      ..color = color
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      fillPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GoalRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor;
  }
}
