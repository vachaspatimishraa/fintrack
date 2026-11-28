import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/core/utils/formatter.dart';
import 'package:fintrack/features/goals/domain/entities/goal_entity.dart';
import 'package:fintrack/features/goals/presentation/controllers/goal_controller.dart';

class CreateEditGoalScreen extends ConsumerStatefulWidget {
  final GoalEntity? existingGoal;

  const CreateEditGoalScreen({super.key, this.existingGoal});

  @override
  ConsumerState<CreateEditGoalScreen> createState() => _CreateEditGoalScreenState();
}

class _CreateEditGoalScreenState extends ConsumerState<CreateEditGoalScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _targetController;
  late final TextEditingController _savedController;
  late final TextEditingController _descController;
  late String _category;
  late int _priority;
  late DateTime _deadline;
  bool _isSaving = false;

  static const _categories = ['Savings', 'Safety Net', 'Travel', 'Education', 'Housing', 'Gadget', 'Other'];

  @override
  void initState() {
    super.initState();
    final existing = widget.existingGoal;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _targetController = TextEditingController(
      text: existing != null ? existing.targetAmount.toStringAsFixed(0) : '',
    );
    _savedController = TextEditingController(
      text: existing != null ? existing.currentAmount.toStringAsFixed(0) : '0',
    );
    _descController = TextEditingController(text: existing?.description ?? '');
    _category = existing?.category ?? 'Savings';
    _priority = existing?.priority ?? 3;
    _deadline = existing?.deadline ?? DateTime.now().add(const Duration(days: 180));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _savedController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingGoal != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Goal' : 'Create Goal')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Goal Title',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a goal title' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _targetController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Target Amount',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                final val = double.tryParse(v?.trim() ?? '');
                if (val == null || val <= 0) return 'Enter a target greater than 0';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _savedController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Current Saved Amount',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                final val = double.tryParse(v?.trim() ?? '');
                if (val == null || val < 0) return 'Enter 0 or a positive amount';
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _categories.contains(_category) ? _category : 'Savings',
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _category = val);
              },
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Theme.of(context).colorScheme.outline),
              ),
              leading: const Icon(Icons.calendar_today),
              title: const Text('Target Deadline'),
              subtitle: Text(AppFormatter.formatDate(_deadline)),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _deadline,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 3650)),
                );
                if (picked != null) setState(() => _deadline = picked);
              },
            ),
            const SizedBox(height: 16),
            Text('Priority ($_priority / 5)', style: Theme.of(context).textTheme.labelLarge),
            Slider(
              value: _priority.toDouble(),
              min: 1,
              max: 5,
              divisions: 4,
              label: '$_priority',
              onChanged: (v) => setState(() => _priority = v.round()),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: _isSaving ? null : _submit,
              child: _isSaving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(isEdit ? 'Save Changes' : 'Create Goal'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);
    try {
      final now = DateTime.now();
      final existing = widget.existingGoal;
      final target = double.parse(_targetController.text.trim());
      final saved = double.parse(_savedController.text.trim());
      final goal = GoalEntity(
        uuid: existing?.uuid ?? '',
        ownerId: existing?.ownerId ?? '',
        title: _titleController.text.trim(),
        description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
        targetAmount: target,
        currentAmount: saved,
        currency: existing?.currency ?? AppFormatter.currentCurrency,
        startDate: existing?.startDate ?? now,
        deadline: _deadline,
        status: saved >= target ? 'completed' : (existing?.status ?? 'active'),
        priority: _priority,
        category: _category,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      await ref.read(goalControllerProvider).saveGoal(goal);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
