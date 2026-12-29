import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/sync/sync_models.dart';
import '../../../core/sync/sync_providers.dart';
import '../../../core/widgets/error_snackbar.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/logic/allowance_dates.dart';
import '../../auth/logic/auth_providers.dart';
import '../../categories/data/category_models.dart';
import '../../wallets/data/wallet_models.dart';
import '../../wallets/logic/wallet_providers.dart';
import '../../wallets/ui/transfer_tile.dart';
import '../data/transaction_models.dart';
import '../logic/transaction_providers.dart';
import 'transaction_tile.dart';

/// Home feed (M2): total balance, this month's income / spending, and the
/// month's transactions. Tap a row to edit it, + to add one.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);//The texts in English or Arabic
    final locale = Localizations.localeOf(context).toLanguageTag(); //The language, for formatting money
    final now = DateTime.now();
    final profile = ref.watch(myProfileProvider).valueOrNull;
    final txns = ref.watch(monthTransactionsProvider(DateTime(now.year, now.month)));//This month's transactions
    final total = ref.watch(totalBalanceProvider).valueOrNull ?? 0;

    final categories = ref.watch(categoriesByIdProvider);
    final walletNames = {
      for (final w in ref.watch(walletsProvider).valueOrNull ?? const <Wallet>[]) w.id: w.name,
    };
    final transfers = [
      for (final tr in ref.watch(transfersProvider).valueOrNull ?? const <Transfer>[])
        if (tr.occurredAt.year == now.year && tr.occurredAt.month == now.month) tr,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(t.hello(profile?.fullName ?? '')),
        actions: [
          IconButton(
            key: const Key('home-recurring'),
            tooltip: t.recurring,
            icon: const Icon(Icons.event_repeat), // transfers keep the swap arrows
            onPressed: () => context.push(Routes.recurring),
          ),
          IconButton(
            key: const Key('home-search'),
            tooltip: t.searchTransactions,
            icon: const Icon(Icons.search),
            onPressed: () => context.push(Routes.searchTransactions),
          ),
        ],
      ),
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
            if (tx.isAdjustment) continue;//balance correction
            if (tx.type == EntryType.income) {
              income += tx.amount;
            } else {
              spent += tx.amount;
            }
          }
          // Transactions and transfers in one list, newest first.
          DateTime dateOf(Object row) =>
              row is Transfer ? row.occurredAt : (row as AppTransaction).occurredAt;
          final rows = <Object>[...items, ...transfers]
            ..sort((a, b) => dateOf(b).compareTo(dateOf(a)));
          // ListView.builder only builds the rows that are on screen, so a
          // month with hundreds of transactions stays smooth. Row 0 is the
          // summary card, row 1 the "This month" header, the rest are the
          // transactions and transfers (or one "nothing yet" message).
          // In landscape the summary card moves to its own column, so the list
          // keeps the full height of the short screen.
          final isLandscape = MediaQuery.orientationOf(context) == Orientation.landscape;
          final allowance = profile?.monthlyAllowance;
          final day = profile?.allowanceDay;
          String? allowanceLine;
          if (allowance != null && allowance > 0 && day != null) {
            allowanceLine = t.allowanceLine(
              formatEgp(allowance, locale: locale),
              daysUntil(now, nextAllowanceDate(now, day)),
            );
          }
          final summary = _SummaryCard(
            allowanceLine: allowanceLine,
            total: formatEgp(total, locale: locale),
            income: formatEgp(roundMoney(income), locale: locale),
            spent: formatEgp(roundMoney(spent), locale: locale),
            onWallets: () => context.push(Routes.wallets),
          );
          final headerRows = isLandscape ? 1 : 2;
          final list = ListView.builder( //build one row at a time,
            padding: const EdgeInsets.only(bottom: 96),
            // So a short month can still be pulled down to refresh.
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: headerRows + (rows.isEmpty ? 1 : rows.length),
            itemBuilder: (context, index) {
              if (!isLandscape && index == 0) return summary;
              if (index == headerRows - 1) {
                return Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(t.thisMonth, style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      TextButton(
                        onPressed: () => context.push(Routes.searchTransactions),
                        child: Text(t.seeAll),
                      ),
                    ],
                  ),
                );
              }
              if (rows.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      t.noTransactionsYet,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.grey),
                    ),
                  ),
                );
              }
              final row = rows[index - headerRows];
//    row  = the item of the history that belongs at this screen position
              if (row is Transfer) {
                return TransferTile(
                  transfer: row,
                  from: walletNames[row.fromWalletId] ?? '',
                  to: walletNames[row.toWalletId] ?? '',
                  amount: formatEgp(row.amount, locale: locale),
                );
              }
              final tx = row as AppTransaction;
              return TransactionTile(
                tx: tx,
                category: categories[tx.categoryId],
                amount: formatEgp(tx.signedAmount, locale: locale),
                onTap: () => context.push(Routes.editTransaction(tx.id)),
              );
            },
          );
          final refreshable = RefreshIndicator(
            onRefresh: () async {
              final status = await ref.read(syncServiceProvider).syncNow();
              if (status.state != SyncState.idle && context.mounted) {
                showErrorSnackBar(context, t.syncFailed);
              }
            },
            child: list,
          );
          if (!isLandscape) return refreshable;
          return SafeArea(
            top: false,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 2, child: SingleChildScrollView(child: summary)),
                Expanded(flex: 3, child: refreshable),
              ],
            ),
          );
        },
      ),
    );
  }
}
//the card never changes its own values. It gets them from outside and draws them.Reruns Build to create new card
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.total,
    required this.income,
    required this.spent,
    required this.onWallets,
    this.allowanceLine,
  });

  final String? allowanceLine;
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
                  // Both labels shrink with ellipsis, so a narrow phone or a large
                  // text size never pushes the row past the card.
                  Expanded(
                    child: Text(
                      t.totalBalance,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.grey),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      t.wallets,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.mint),
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.mint, size: 18),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                total,
                key: const Key('home-total'),
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
              ),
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
              if (allowanceLine != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.event_available, size: 16, color: AppColors.grey),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        allowanceLine!,
                        key: const Key('home-allowance'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.grey, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ],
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
