import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../../core/widgets/load_error_view.dart';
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
Future<bool> confirmDeleteBudget(BuildContext context) {
  final t = AppLocalizations.of(context);
  return confirmDelete(context,
      title: t.deleteBudgetTitle, body: t.deleteBudgetBody, keyPrefix: 'budget');
}

/// Friendly "couldn't load your budgets" message with a Try again button.
class BudgetsErrorView extends StatelessWidget {
  const BudgetsErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => LoadErrorView(
        key: const Key('budgets-error'),
        message: AppLocalizations.of(context).budgetsLoadError,
        retryKey: const Key('budgets-retry'),
        onRetry: onRetry,
      );
}
