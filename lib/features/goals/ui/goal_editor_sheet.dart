import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../../l10n/app_localizations.dart';
import '../data/goal_models.dart';
import '../logic/goal_providers.dart';

/// Opens the add / edit goal sheet. [existing] null = new goal.
/// [allowDelete] false hides the Delete button (the detail screen has its own).
Future<void> showGoalEditor(BuildContext context, {Goal? existing, bool allowDelete = true}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => GoalEditorSheet(existing: existing, allowDelete: allowDelete),
    );

class GoalEditorSheet extends ConsumerStatefulWidget {
  const GoalEditorSheet({super.key, this.existing, this.allowDelete = true});

  /// Null = new goal.
  final Goal? existing;
  final bool allowDelete;

  @override
  ConsumerState<GoalEditorSheet> createState() => _GoalEditorSheetState();
}

class _GoalEditorSheetState extends ConsumerState<GoalEditorSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _target = TextEditingController(
    text: widget.existing == null ? '' : _plain(widget.existing!.targetAmount),
  );
  late DateTime? _deadline = widget.existing?.deadline;
  bool _busy = false;
  String? _error;

  bool get _isNew => widget.existing == null;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  static String _plain(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  /// A new deadline can't be in the past. An old deadline that's already set
  /// stays pickable so the student can see and change it.
  Future<void> _pickDeadline() async {
    final today = dateOnly(ref.read(goalClockProvider)());
    final first = (_deadline != null && _deadline!.isBefore(today)) ? _deadline! : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline ?? today.add(const Duration(days: 30)),
      firstDate: first,
      lastDate: DateTime(today.year + 10, today.month, today.day),
    );
    if (picked != null) setState(() => _deadline = dateOnly(picked));
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      // Friendly message instead of the raw exception.
      if (mounted) setState(() => _error = AppLocalizations.of(context).budgetSaveError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final repo = ref.read(goalRepositoryProvider);
    final name = _name.text.trim();
    final target = double.parse(_target.text.trim());
    final existing = widget.existing;
    // Add/Edit pattern: no goal yet → add, otherwise → update.
    if (existing == null) {
      await _run(() => repo.addGoal(
          Goal(id: '', name: name, targetAmount: target, deadline: _deadline)));
    } else {
      await _run(() => repo.updateGoal(existing.copyWith(
          name: name, targetAmount: target, deadline: _deadline, clearDeadline: _deadline == null)));
    }
  }

  Future<void> _delete() async {
    final t = AppLocalizations.of(context);
    final confirmed = await confirmDelete(context,
        title: t.deleteGoalTitle, body: t.deleteGoalBody, keyPrefix: 'goal');
    if (!confirmed || !mounted) return;
    await _run(() => ref.read(goalRepositoryProvider).deleteGoal(widget.existing!.id));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isNew ? t.newGoal : t.editGoal,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            AppTextField(
              key: const Key('goal-name'),
              controller: _name,
              hint: t.goalName,
              icon: Icons.savings_outlined,
              textCapitalization: TextCapitalization.sentences,
              validator: (v) => (v == null || v.trim().isEmpty) ? t.goalNameRequired : null,
            ),
            const SizedBox(height: 12),
            AppTextField(
              key: const Key('goal-target'),
              controller: _target,
              hint: t.goalTarget,
              icon: Icons.payments_outlined,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.done,
              validator: Validators.amount,
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 12),
            InkWell(
              key: const Key('goal-deadline'),
              borderRadius: BorderRadius.circular(12),
              onTap: _pickDeadline,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: t.goalDeadline,
                  prefixIcon: const Icon(Icons.event_outlined, size: 20),
                  suffixIcon: _deadline == null
                      ? null
                      : IconButton(
                          key: const Key('goal-deadline-clear'),
                          tooltip: t.goalClearDeadline,
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => setState(() => _deadline = null),
                        ),
                ),
                child: Text(
                  _deadline == null
                      ? t.goalNoDeadline
                      : MaterialLocalizations.of(context).formatShortDate(_deadline!),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                key: const Key('goal-error'),
                style: TextStyle(color: scheme.error),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('goal-save'),
              onPressed: _busy ? null : _save,
              child: Text(t.save),
            ),
            if (!_isNew && widget.allowDelete) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                key: const Key('goal-delete'),
                onPressed: _busy ? null : _delete,
                style: TextButton.styleFrom(foregroundColor: scheme.error),
                icon: const Icon(Icons.delete_outline),
                label: Text(t.delete),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
