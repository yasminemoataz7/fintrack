import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../categories/data/category_models.dart';
import '../../categories/ui/category_icons.dart';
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
    final income = tx.type == EntryType.income;
    final title = tx.note ?? tx.merchant ?? category?.name ?? '';
    final date = MaterialLocalizations.of(context).formatMediumDate(tx.occurredAt);
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(child: Icon(categoryIcon(category?.icon), size: 20)),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(category == null ? date : '${category!.name} · $date'),
      trailing: Text(
        amount,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: income ? AppColors.mint : Theme.of(context).colorScheme.error,
        ),
      ),
    );
  }
}
