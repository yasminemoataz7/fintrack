import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/logic/auth_providers.dart';
import '../../categories/data/category_models.dart';
import '../logic/transaction_providers.dart';

/// Home feed. Owner: M2 — this version only proves the wiring works
/// (profile + mock transactions through Riverpod). Replace freely.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final now = DateTime.now();
    final profile = ref.watch(myProfileProvider).valueOrNull;
    final txns = ref.watch(monthTransactionsProvider(DateTime(now.year, now.month)));

    return Scaffold(
      appBar: AppBar(title: Text(t.hello(profile?.fullName ?? ''))),
      body: txns.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (items) => ListView.separated(
          itemCount: items.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final tx = items[i];
            final income = tx.type == EntryType.income;
            return ListTile(
              leading: Icon(income ? Icons.arrow_downward : Icons.arrow_upward,
                  color: income ? Colors.green : Theme.of(context).colorScheme.error),
              title: Text(tx.note ?? tx.merchant ?? ''),
              subtitle: Text(MaterialLocalizations.of(context).formatMediumDate(tx.occurredAt)),
              trailing: Text(formatEgp(tx.signedAmount, locale: locale)),
            );
          },
        ),
      ),
    );
  }
}
