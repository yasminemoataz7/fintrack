import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../l10n/app_localizations.dart';
import '../data/budget_models.dart';
import '../logic/budget_calculator.dart';
import '../logic/budget_providers.dart';
import 'budget_icons.dart';

/// Opens the add / edit budget sheet for the month in [overview].
Future<void> showBudgetEditor(
  BuildContext context, {
  required BudgetOverview overview,
  Budget? existing,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => BudgetEditorSheet(overview: overview, existing: existing),
    );

/// Value used in the category dropdown for the overall budget
/// (null can't be told apart from "nothing picked").
const _overallKey = '__overall__';

class BudgetEditorSheet extends ConsumerStatefulWidget {
  const BudgetEditorSheet({super.key, required this.overview, this.existing});

  final BudgetOverview overview;

  /// Null = new budget.
  final Budget? existing;

  @override
  ConsumerState<BudgetEditorSheet> createState() => _BudgetEditorSheetState();
}

class _BudgetEditorSheetState extends ConsumerState<BudgetEditorSheet> {
  final _form = GlobalKey<FormState>();
  late final _limit = TextEditingController(
    text: widget.existing == null ? '' : _plain(widget.existing!.limitAmount),
  );
  String? _categoryKey;
  bool _busy = false;
  String? _error;

  bool get _isNew => widget.existing == null;

  @override
  void dispose() {
    _limit.dispose();
    super.dispose();
  }

  static String _plain(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (mounted) Navigator.of(context).pop();
    } on DuplicateBudgetException {
      if (mounted) setState(() => _error = AppLocalizations.of(context).budgetDuplicate);
    } catch (_) {
      // Friendly message instead of the raw exception (Lecture 5).
      if (mounted) setState(() => _error = AppLocalizations.of(context).budgetSaveError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final repo = ref.read(budgetRepositoryProvider);
    final limit = double.parse(_limit.text.trim());
    final existing = widget.existing;
    // Add/Edit pattern from the SQFLite lab: no item → insert, else → update.
    if (existing == null) {
      await _run(() => repo.addBudget(Budget(
            id: '',
            categoryId: _categoryKey == _overallKey ? null : _categoryKey,
            month: widget.overview.month,
            limitAmount: limit,
          )));
    } else {
      await _run(() => repo.updateBudget(existing.copyWith(limitAmount: limit)));
    }
  }

  /// Ask first, then delete (SQFLite lab, step 4).
  Future<void> _delete() async {
    final t = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t.deleteBudgetTitle),
        content: Text(t.deleteBudgetBody),
        actions: [
          TextButton(
            key: const Key('budget-delete-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(t.cancel),
          ),
          TextButton(
            key: const Key('budget-delete-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(dialogContext).colorScheme.error),
            child: Text(t.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() => ref.read(budgetRepositoryProvider).deleteBudget(widget.existing!.id));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final overview = widget.overview;
    final existing = widget.existing;
    final noChoices = _isNew && !overview.canAddMore;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isNew ? t.newBudget : t.editBudget,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            if (noChoices)
              Text(t.allCategoriesBudgeted, textAlign: TextAlign.center)
            else ...[
              if (_isNew)
                DropdownButtonFormField<String>(
                  key: const Key('budget-category'),
                  initialValue: _categoryKey,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: t.budgetCategory),
                  validator: (v) => v == null ? t.pickCategory : null,
                  onChanged: (v) => setState(() => _categoryKey = v),
                  items: [
                    if (overview.canAddOverall)
                      DropdownMenuItem(value: _overallKey, child: Text(t.overallBudget)),
                    for (final c in overview.availableCategories)
                      DropdownMenuItem(
                        value: c.id,
                        child: Row(children: [
                          Icon(budgetIconFor(c.icon), size: 18),
                          const SizedBox(width: 8),
                          Flexible(child: Text(c.name, overflow: TextOverflow.ellipsis)),
                        ]),
                      ),
                  ],
                )
              else
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(existing!.isOverall
                      ? Icons.account_balance_wallet_outlined
                      : budgetIconFor(overview.categoriesById[existing.categoryId]?.icon)),
                  title: Text(existing.isOverall
                      ? t.overallBudget
                      : overview.categoriesById[existing.categoryId]?.name ?? t.deletedCategory),
                ),
              const SizedBox(height: 12),
              AppTextField(
                key: const Key('budget-limit'),
                controller: _limit,
                hint: t.budgetLimit,
                icon: Icons.payments_outlined,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.done,
                validator: Validators.amount,
                onSubmitted: (_) => _save(),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                key: const Key('budget-error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 20),
            if (!noChoices)
              FilledButton(
                key: const Key('budget-save'),
                onPressed: _busy ? null : _save,
                child: Text(t.save),
              ),
            if (!_isNew) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                key: const Key('budget-delete'),
                onPressed: _busy ? null : _delete,
                style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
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
