import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/features/transactions/presentation/controllers/transaction_list_controller.dart';
import 'package:fintrack/features/transactions/presentation/screens/add_edit_transaction_screen.dart';

class QuickAddPreset {
  final String title;
  final String category;
  final String type; // 'expense' or 'income'
  final String emoji;

  const QuickAddPreset({
    required this.title,
    required this.category,
    required this.type,
    required this.emoji,
  });
}

class InlineQuickAddChips extends ConsumerWidget {
  final ValueChanged<QuickAddPreset>? onQuickAdd;

  const InlineQuickAddChips({super.key, this.onQuickAdd});

  static const List<QuickAddPreset> defaultPresets = [
    QuickAddPreset(title: 'Tea', category: 'Food & Drinks', type: 'expense', emoji: '☕'),
    QuickAddPreset(title: 'Lunch', category: 'Food & Drinks', type: 'expense', emoji: '🌯'),
    QuickAddPreset(title: 'Travel', category: 'Transportation', type: 'expense', emoji: '🚕'),
    QuickAddPreset(title: 'Shopping', category: 'Shopping', type: 'expense', emoji: '🛍️'),
    QuickAddPreset(title: 'Bills', category: 'Utilities', type: 'expense', emoji: '🧾'),
    QuickAddPreset(title: 'Salary', category: 'Salary', type: 'income', emoji: '💰'),
    QuickAddPreset(title: 'Freelance', category: 'Freelance', type: 'income', emoji: '💻'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final surfaceColor = theme.scaffoldBackgroundColor;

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
            Icon(
              Icons.bolt_rounded,
              size: 16,
              color: colorScheme.primary,
            ),
            const SizedBox(width: 4),
            for (int i = 0; i < defaultPresets.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              _QuickAddChip(
                preset: defaultPresets[i],
                colorScheme: colorScheme,
                onPressed: () {
                  final preset = defaultPresets[i];
                  if (onQuickAdd != null) {
                    onQuickAdd!(preset);
                    return;
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddEditTransactionScreen(
                        initialType: preset.type,
                        initialCategory: preset.category,
                        initialTitle: preset.title,
                      ),
                    ),
                  ).then((_) {
                    if (context.mounted) {
                      ref.read(transactionListProvider.notifier).loadInitial();
                    }
                  });
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickAddChip extends StatelessWidget {
  final QuickAddPreset preset;
  final ColorScheme colorScheme;
  final VoidCallback onPressed;

  const _QuickAddChip({
    required this.preset,
    required this.colorScheme,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = preset.type == 'income';
    final accentColor = isIncome ? colorScheme.primary : colorScheme.outlineVariant;

    return ActionChip(
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
      labelPadding: const EdgeInsets.only(right: 4),
      avatar: Text(
        preset.emoji,
        style: const TextStyle(fontSize: 13),
      ),
      label: Text(
        '+ ${preset.title}',
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isIncome ? colorScheme.primary : colorScheme.onSurface,
        ),
      ),
      backgroundColor: isIncome
          ? colorScheme.primaryContainer.withValues(alpha: 0.35)
          : colorScheme.surfaceContainer,
      side: BorderSide(
        color: isIncome ? accentColor.withValues(alpha: 0.55) : accentColor,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      onPressed: onPressed,
    );
  }
}
