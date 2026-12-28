import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../categories/data/category_models.dart';
import '../../categories/ui/category_labels.dart';
import '../../wallets/data/wallet_models.dart';
import '../../wallets/logic/wallet_providers.dart';
import '../data/transaction_models.dart';
import '../logic/transaction_providers.dart';
import 'transaction_filter_sheet.dart';
import 'transaction_tile.dart';

/// Search all transactions by text and filter them by type, date, wallet,
/// category and amount.
class SearchTransactionsScreen extends ConsumerStatefulWidget {
  const SearchTransactionsScreen({super.key});

  @override
  ConsumerState<SearchTransactionsScreen> createState() => _SearchTransactionsScreenState();
}

class _SearchTransactionsScreenState extends ConsumerState<SearchTransactionsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openFilters() async {
    FocusScope.of(context).unfocus();
    final picked = await showTransactionFilterSheet(context, ref.read(transactionFilterProvider));
    if (picked == null || !mounted) return;
    ref.read(transactionFilterProvider.notifier).apply(picked);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final filter = ref.watch(transactionFilterProvider);
    final notifier = ref.read(transactionFilterProvider.notifier);
    final results = ref.watch(filteredTransactionsProvider);
    final categories = ref.watch(categoriesByIdProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.searchTransactions),
        actions: [
          IconButton(
            key: const Key('open-filters'),
            tooltip: t.filters,
            icon: Badge.count(
              count: filter.activeCount,
              isLabelVisible: filter.activeCount > 0,
              child: const Icon(Icons.tune),
            ),
            onPressed: _openFilters,
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              key: const Key('tx-search'),
              controller: _search,
              textInputAction: TextInputAction.search,
              onChanged: notifier.setSearch,
              decoration: InputDecoration(
                hintText: t.searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: (filter.search ?? '').isEmpty
                    ? null
                    : IconButton(
                        tooltip: t.clearSearch,
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          notifier.setSearch('');
                        },
                      ),
              ),
            ),
          ),
          if (filter.activeCount > 0)
            _ActiveFilters(
              filter: filter,
              categories: categories,
              wallets: ref.watch(walletsProvider).valueOrNull ?? const <Wallet>[],
              onChanged: notifier.apply,
              onClear: notifier.clearFilters,
            ),
          Expanded(
            child: results.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (items) {
                if (items.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        t.noMatchingTransactions,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.grey),
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: items.length + 1,
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                        child: Text(
                          t.resultsCount(items.length),
                          style: const TextStyle(color: AppColors.grey),
                        ),
                      );
                    }
                    final tx = items[i - 1];
                    return TransactionTile(
                      key: ValueKey(tx.id),
                      tx: tx,
                      category: categories[tx.categoryId],
                      amount: formatEgp(tx.signedAmount, locale: locale),
                      onTap: () => context.push(Routes.editTransaction(tx.id)),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// One removable chip per active filter, plus "Clear all".
class _ActiveFilters extends StatelessWidget {
  const _ActiveFilters({
    required this.filter,
    required this.categories,
    required this.wallets,
    required this.onChanged,
    required this.onClear,
  });

  final TransactionFilter filter;
  final Map<String, Category> categories;
  final List<Wallet> wallets;
  final ValueChanged<TransactionFilter> onChanged;
  final VoidCallback onClear;

  String _walletName(String fallback) {
    for (final w in wallets) {
      if (w.id == filter.walletId) return w.name;
    }
    return fallback;
  }

  String _amountLabel(String locale) {
    final min = filter.minAmount;
    final max = filter.maxAmount;
    if (max == null) return '≥ ${formatEgp(min!, locale: locale)}';
    if (min == null) return '≤ ${formatEgp(max, locale: locale)}';
    return '${formatEgp(min, locale: locale)} – ${formatEgp(max, locale: locale)}';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final type = filter.type;

    Widget chip(String label, TransactionFilter without) => InputChip(
          label: Text(label),
          onDeleted: () => onChanged(without),
        );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (type != null)
            chip(
              type == EntryType.income ? t.income : t.expense,
              filter.copyWith(type: () => null),
            ),
          if (filter.from != null || filter.to != null)
            chip(
              formatFilterDates(context, filter.from, filter.to),
              filter.copyWith(from: () => null, to: () => null),
            ),
          if (filter.walletId != null)
            chip(_walletName(t.wallet), filter.copyWith(walletId: () => null)),
          if (filter.categoryId != null)
            chip(
              switch (categories[filter.categoryId]) {
                final c? => categoryLabel(t, c),
                null => t.category,
              },
              filter.copyWith(categoryId: () => null),
            ),
          if (filter.minAmount != null || filter.maxAmount != null)
            chip(
              _amountLabel(locale),
              filter.copyWith(minAmount: () => null, maxAmount: () => null),
            ),
          TextButton(onPressed: onClear, child: Text(t.clearAll)),
        ],
      ),
    );
  }
}
