import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/logic/auth_providers.dart';
import '../../categories/data/category_models.dart';
import '../../categories/logic/category_providers.dart';
import '../../categories/ui/category_icons.dart';
import '../../wallets/logic/wallet_providers.dart';
import '../data/transaction_models.dart';
import '../logic/transaction_providers.dart';

/// Home feed (M2): total balance, this month's income / spending, and the
/// month's transactions. Tap a row to edit it, + to add one.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final now = DateTime.now();
    final profile = ref.watch(myProfileProvider).valueOrNull;
    final txns = ref.watch(monthTransactionsProvider(DateTime(now.year, now.month)));
    final total = ref.watch(totalBalanceProvider).valueOrNull ?? 0;

    // Category id → category, for names and icons in the list.
    final categories = <String, Category>{
      for (final type in EntryType.values)
        for (final c in ref.watch(pickableCategoriesProvider(type)).valueOrNull ?? const <Category>[])
          c.id: c,
    };

    return Scaffold(
      appBar: AppBar(title: Text(t.hello(profile?.fullName ?? ''))),
      floatingActionButton: FloatingActionButton(
        key: const Key('home-add-transaction'),
        tooltip: t.addTransaction,
        onPressed: () => context.push(Routes.addTransaction),
        child: const Icon(Icons.add),
      ),
      body: txns.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (items) {
          var income = 0.0;
          var spent = 0.0;
          for (final tx in items) {
            if (tx.type == EntryType.income) {
              income += tx.amount;
            } else {
              spent += tx.amount;
            }
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              _SummaryCard(
                total: formatEgp(total, locale: locale),
                income: formatEgp(roundMoney(income), locale: locale),
                spent: formatEgp(roundMoney(spent), locale: locale),
                onWallets: () => context.push(Routes.wallets),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text(t.thisMonth, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      t.noTransactionsYet,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.grey),
                    ),
                  ),
                ),
              for (final tx in items)
                _TransactionTile(
                  tx: tx,
                  category: categories[tx.categoryId],
                  amount: formatEgp(tx.signedAmount, locale: locale),
                  onTap: () => context.push(Routes.editTransaction(tx.id)),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.total,
    required this.income,
    required this.spent,
    required this.onWallets,
  });

  final String total;
  final String income;
  final String spent;
  final VoidCallback onWallets;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: onWallets,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(t.totalBalance, style: const TextStyle(color: AppColors.grey)),
                  const Spacer(),
                  Text(t.wallets, style: const TextStyle(color: AppColors.mint)),
                  const Icon(Icons.chevron_right, color: AppColors.mint, size: 18),
                ],
              ),
              const SizedBox(height: 4),
              Text(total, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _Stat(icon: Icons.arrow_downward, label: t.income, value: income, color: AppColors.mint)),
                  Expanded(
                    child: _Stat(
                      icon: Icons.arrow_upward,
                      label: t.expense,
                      value: spent,
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, required this.value, required this.color});

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: AppColors.grey)),
                Text(value, style: const TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      );
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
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
