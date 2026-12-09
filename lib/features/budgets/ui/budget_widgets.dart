import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../l10n/app_localizations.dart';
import '../logic/budget_calculator.dart';

/// Colour + short label for a budget's status (ok / ≥80% / ≥100%), shared by
/// the overview tiles and the detail screen.
(Color, String) budgetStatusLook(BuildContext context, BudgetProgress p) {
  final t = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toLanguageTag();
  String egp(num v) => formatEgp(v, locale: locale);
  return switch (p.status) {
    BudgetStatus.ok => (AppColors.mint, t.budgetLeft(egp(p.remaining))),
    BudgetStatus.warning =>
      (AppColors.amber, t.budgetWarning((p.ratio * 100).floor(), egp(p.remaining))),
    BudgetStatus.exceeded =>
      (Theme.of(context).colorScheme.error, t.budgetOver(egp(-p.remaining))),
  };
}

/// Asks "Delete this budget?". True only if the student confirms.
Future<bool> confirmDeleteBudget(BuildContext context) async {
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
  return confirmed ?? false;
}

/// Friendly "couldn't load" message with a Try again button.
class BudgetsErrorView extends StatelessWidget {
  const BudgetsErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Center(
      key: const Key('budgets-error'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined, size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text(t.budgetsLoadError, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(
              key: const Key('budgets-retry'),
              onPressed: onRetry,
              child: Text(t.tryAgain),
            ),
          ],
        ),
      ),
    );
  }
}
