import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../categories/data/category_models.dart';
import '../../categories/ui/category_icons.dart';
import '../../categories/ui/category_labels.dart';
import '../data/transaction_models.dart';

/// One transaction row, used by the home feed and the search screen.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.tx,
    required this.category,
    required this.amount,
    required this.onTap,
  });

  final AppTransaction tx;
  final Category? category;
  final String amount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = category;
    final categoryName = c == null ? null : categoryLabel(t, c);
    final income = tx.type == EntryType.income;
    // Adjustment rows have no category; their note says which kind they are.
    final title = tx.note ??
        (tx.isAdjustment
            ? t.balanceCorrection
            : tx.merchant ?? categoryName ?? '');
    final date = MaterialLocalizations.of(context).formatMediumDate(tx.occurredAt);
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        child: Icon(tx.isAdjustment ? Icons.tune : categoryIcon(category?.icon), size: 20),
      ),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      // With no note or merchant the title is the category already.
      subtitle: Text(categoryName == null || categoryName == title ? date : '$categoryName · $date'),
      trailing: Text(
        income && !tx.isAdjustment ? '+$amount' : amount,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: tx.isAdjustment
              ? AppColors.grey
              : income
                  ? AppColors.mint
                  : Theme.of(context).colorScheme.error,
        ),
      ),
    );
  }
}
