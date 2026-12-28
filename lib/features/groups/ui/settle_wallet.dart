import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../categories/data/category_models.dart';
import '../../categories/logic/category_providers.dart';
import '../../transactions/data/transaction_models.dart';
import '../../transactions/logic/transaction_providers.dart';
import '../../wallets/data/wallet_models.dart';
import '../../wallets/logic/wallet_providers.dart';
import '../../wallets/ui/wallet_icons.dart';
import '../data/group_models.dart';
import '../logic/split_calculator.dart';
import 'group_ui_helpers.dart';

// Group money in my own wallet: what I pay for the group or pay back is an
// expense, and what a friend pays me back is income. The other person's wallet
// is private, so each of them adds their own side.

final myTransactionsProvider = StreamProvider.autoDispose<List<AppTransaction>>(
  (ref) => ref.watch(transactionRepositoryProvider).watchAll(),
);

/// A group payment as a normal transaction, under the default "Other" category.
Future<AppTransaction> walletEntry(
  WidgetRef ref, {
  required bool iPay,
  required String walletId,
  required double amount,
  required DateTime when,
  required String note,
}) async {
  final type = iPay ? EntryType.expense : EntryType.income;
  final other = iPay ? 'Other' : 'Other income';
  final categories = await ref.read(categoryRepositoryProvider).getCategories(type: type);
  return AppTransaction(
    id: '',
    walletId: walletId,
    categoryId: categories.where((c) => c.isDefault && c.name == other).firstOrNull?.id,
    type: type,
    amount: amount,
    note: note,
    occurredAt: when,
  );
}

/// My wallet transaction for a group payment, if I added one. Both are saved
/// with exactly the same time and amount, which is what links them.
AppTransaction? walletEntryOf(Iterable<AppTransaction> all, Settlement s, String me) =>
    _find(all, s.fromUser == me ? EntryType.expense : EntryType.income, s.amount, s.settledAt);

/// The same for a shared expense that I paid. The name is compared too.
AppTransaction? walletEntryOfExpense(Iterable<AppTransaction> all, SharedExpense e) =>
    _find(all.where((x) => x.note == e.description), EntryType.expense, e.amount, e.occurredAt);

AppTransaction? _find(Iterable<AppTransaction> all, EntryType type, double amount, DateTime when) => all
    .where((x) => x.type == type && x.amount == amount && x.occurredAt.isAtSameMomentAs(when))
    .firstOrNull;

bool hasEnough(Wallet w, double amount) => w.allowNegative || toPiastres(w.balance) >= toPiastres(amount);

/// The wallet to pay from: the chosen one, or the first with enough money.
Wallet? walletToPayFrom(List<Wallet> wallets, String? chosenId, double amount) =>
    wallets.where((w) => w.id == chosenId).firstOrNull ??
    wallets.where((w) => hasEnough(w, amount)).firstOrNull ??
    wallets.firstOrNull;

/// "Take it from my wallet", with the wallets below it while it is on.
class PayFromWallet extends StatelessWidget {
  const PayFromWallet({
    super.key,
    required this.wallets,
    required this.on,
    required this.selectedId,
    required this.onChanged,
    required this.onSelected,
  });

  final List<Wallet> wallets;
  final bool on;
  final String? selectedId;
  final ValueChanged<bool>? onChanged;
  final ValueChanged<String>? onSelected;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          key: const Key('pay-from-wallet'),
          contentPadding: EdgeInsets.zero,
          title: Text(t.takeFromWallet),
          subtitle: Text(t.settleWalletPay),
          value: on,
          onChanged: onChanged,
        ),
        if (on) WalletChips(wallets: wallets, selectedId: selectedId, onSelected: onSelected),
      ],
    );
  }
}

/// One chip per wallet, with its balance.
class WalletChips extends StatelessWidget {
  const WalletChips({super.key, required this.wallets, required this.selectedId, required this.onSelected});

  final List<Wallet> wallets;
  final String? selectedId;
  final ValueChanged<String>? onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final w in wallets)
            ChoiceChip(
              key: Key('settle-wallet-${w.id}'),
              avatar: Icon(walletIcon(w.type), size: 18),
              label: Text('${w.name} · ${egpOf(context, w.balance)}'),
              selected: w.id == selectedId,
              onSelected: onSelected == null ? null : (_) => onSelected!(w.id),
            ),
        ],
      );
}

/// Adds one group payment or expense to a wallet afterwards.
Future<void> showAddToWalletSheet(
  BuildContext context, {
  required bool iPay,
  required double amount,
  required DateTime when,
  required String note,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AddToWalletSheet(iPay: iPay, amount: amount, when: when, note: note),
    );

class _AddToWalletSheet extends ConsumerStatefulWidget {
  const _AddToWalletSheet({required this.iPay, required this.amount, required this.when, required this.note});

  final bool iPay;
  final double amount;
  final DateTime when;

  /// "Omar paid you", or the name of the expense.
  final String note;

  @override
  ConsumerState<_AddToWalletSheet> createState() => _AddToWalletSheetState();
}

class _AddToWalletSheetState extends ConsumerState<_AddToWalletSheet> {
  String? _walletId; // null = the first wallet
  bool _busy = false;
  String? _error;

  Future<void> _save(String walletId) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final t = AppLocalizations.of(context);
    try {
      final entry = await walletEntry(ref,
          iPay: widget.iPay,
          walletId: walletId,
          amount: widget.amount,
          when: widget.when,
          note: widget.note);
      if (!mounted) return;
      await ref.read(transactionRepositoryProvider).add(entry);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      showGroupMessage(messenger, t.walletUpdated);
    } on InsufficientFundsException {
      if (mounted) setState(() => _error = t.notEnoughMoney);
    } catch (_) {
      if (mounted) setState(() => _error = t.errGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final wallets = ref.watch(walletsProvider).valueOrNull ?? const <Wallet>[];
    final selected = widget.iPay
        ? walletToPayFrom(wallets, _walletId, widget.amount)?.id
        : _walletId ?? wallets.firstOrNull?.id;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.iPay ? t.takeFromWallet : t.settleAddToWallet,
              style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text('${widget.note} · ${egpOf(context, widget.amount)}', textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(widget.iPay ? t.settleWalletPay : t.settleWalletReceive,
              style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          WalletChips(
            wallets: wallets,
            selectedId: selected,
            onSelected: _busy ? null : (id) => setState(() => _walletId = id),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('wallet-save'),
            onPressed: _busy || selected == null ? null : () => _save(selected),
            child: Text(t.save),
          ),
        ],
      ),
    );
  }
}
