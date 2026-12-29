import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/money.dart';
import '../../../l10n/app_localizations.dart';
import '../data/income_allocation_models.dart';
import '../logic/budget_calculator.dart';
import '../logic/budget_providers.dart';
import 'budget_icons.dart';
import 'budget_widgets.dart';

/// Asks what to do with one piece of extra income: count it toward
/// safe-to-spend, or put it toward a category budget of this month.
///
/// Opened from the Budgets screen. M2's add-transaction flow can call it too,
/// right after an income is saved.
Future<void> showIncomeDecision(
  BuildContext context, {
  required BudgetOverview overview,
  required ExtraIncome income,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => IncomeDecisionSheet(overview: overview, income: income),
    );

/// Dropdown value for "safe-to-spend" (category ids are used for the rest).
const _safeKey = '__safe__';

class IncomeDecisionSheet extends ConsumerStatefulWidget {
  const IncomeDecisionSheet({super.key, required this.overview, required this.income});

  final BudgetOverview overview;
  final ExtraIncome income;

  @override
  ConsumerState<IncomeDecisionSheet> createState() => _IncomeDecisionSheetState();
}

class _IncomeDecisionSheetState extends ConsumerState<IncomeDecisionSheet> {
  final _form = GlobalKey<FormState>();
  late String? _choice = _initialChoice();
  bool _busy = false;
  String? _error;

  bool get _canUseBudgets => widget.overview.canPutTowardBudget(widget.income);

  String? _initialChoice() {
    final income = widget.income;
    if (income.countsTowardSafeToSpend) return _safeKey;
    final c = income.categoryId;
    // Only pre-select a category that's still offered.
    if (c != null && _canUseBudgets && widget.overview.categoryBudgets.any((p) => p.budget.categoryId == c)) {
      return c;
    }
    return null;
  }
  //bsave el decision ely hkhdo fe exttra money
  Future<void> _save() async {// async 3ashan el save byakhod wa2t
    if (!_form.currentState!.validate()) return;// lw ma5tartsh haga, o2af
    final repo = ref.read(incomeAllocationRepositoryProvider);// hat masdar el data
    final existing = widget.income.allocation;// fe 2arar 2adeem?
    final decision = IncomeAllocation(// e3mel el 2arar
      id: existing?.id ?? '',// nafs el id, aw fady lw gded
      transactionId: widget.income.transaction.id,// anhy dakhl
      use: _choice == _safeKey ? IncomeUse.safeToSpend : IncomeUse.category,// fen yroh
      categoryId: _choice == _safeKey ? null : _choice,// anhy category
    );

  // e2fel zorar Save
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Add/Edit pattern: no decision yet → add, otherwise → update.
      if (existing == null) {
        await repo.addAllocation(decision);// awel mara: add
      } else {
        await repo.updateAllocation(decision);// abl kda: update
      }
      if (mounted) Navigator.of(context).pop(); //e2fel el bottom sheet w erga3 lel shasha
    } catch (_) {
      if (mounted) setState(() => _error = AppLocalizations.of(context).budgetSaveError);
    } finally {//abe3t error message
      if (mounted) setState(() => _busy = false);// rag3 el zorar
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final o = widget.overview;
    final hint = !_canUseBudgets
        ? (o.categoryBudgets.isEmpty ? t.incomeNoBudgetsHint : t.incomeOnlySafeEarlier)
        : null;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              t.incomeDecisionTitle(formatEgp(widget.income.amount, locale: locale)),
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(t.incomeDecisionBody, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              key: const Key('income-use'),
              initialValue: _choice,
              isExpanded: true,
              decoration: InputDecoration(labelText: t.incomeUseLabel, helperText: hint, helperMaxLines: 2),
              validator: (v) => v == null ? t.incomeUsePick : null,
              onChanged: (v) => setState(() => _choice = v),
              items: [
                DropdownMenuItem(
                  value: _safeKey,
                  child: Row(children: [
                    const Icon(Icons.account_balance_wallet_outlined, size: 18),
                    const SizedBox(width: 8),
                    Flexible(child: Text(t.incomeUseSafe, overflow: TextOverflow.ellipsis)),
                  ]),
                ),
                if (_canUseBudgets)
                  for (final p in o.categoryBudgets)
                    DropdownMenuItem(
                      value: p.budget.categoryId,
                      child: Row(children: [
                        Icon(budgetIconFor(o.categoriesById[p.budget.categoryId]?.icon), size: 18),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            t.incomeUseBudget(
                                budgetCategoryName(t, o.categoriesById[p.budget.categoryId])),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ]),
                    ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                key: const Key('income-error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('income-save'),
              onPressed: _busy ? null : _save,
              child: Text(t.save),
            ),
          ],
        ),
      ),
    );
  }
}
