import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/error_snackbar.dart';
import '../../../l10n/app_localizations.dart';
import '../../categories/data/category_models.dart';
import '../../transactions/data/transaction_models.dart';
import '../../transactions/logic/transaction_providers.dart';
import '../data/wallet_models.dart';
import '../logic/wallet_providers.dart';
import 'wallet_icons.dart';

/// All wallets with their balances, total, add / edit / delete, and a
/// shortcut to Transfer.
class WalletsScreen extends ConsumerWidget {
  const WalletsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final wallets = ref.watch(walletsProvider);
    final total = ref.watch(totalBalanceProvider).valueOrNull ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.wallets),
        actions: [
          IconButton(
            tooltip: t.transfer,
            icon: const Icon(Icons.swap_horiz),
            onPressed: () => context.push(Routes.transfer),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showWalletSheet(context),
        icon: const Icon(Icons.add),
        label: Text(t.addWallet),
      ),
      body: wallets.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (items) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            ListTile(
              title: Text(t.totalBalance, style: const TextStyle(color: AppColors.grey)),
              subtitle: Text(
                formatEgp(total, locale: locale),
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
              ),
            ),
            const Divider(),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text(t.noWalletsYet)),
              ),
            for (final w in items)
              ListTile(
                leading: CircleAvatar(child: Icon(walletIcon(w.type))),
                title: Text(w.name),
                subtitle: Text(walletTypeLabel(t, w.type)),
                // Bigger than before, and shrinks instead of overflowing on a
                // narrow phone or with large text.
                trailing: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 130),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formatEgp(w.balance, locale: locale),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: w.balance < 0 ? Theme.of(context).colorScheme.error : null,
                      ),
                    ),
                  ),
                ),
                onTap: () => showWalletSheet(context, wallet: w),
              ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet to add a wallet, or edit / delete [wallet].
Future<void> showWalletSheet(BuildContext context, {Wallet? wallet}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _WalletSheet(wallet: wallet),
    );

class _WalletSheet extends ConsumerStatefulWidget {
  const _WalletSheet({this.wallet});

  final Wallet? wallet;

  @override
  ConsumerState<_WalletSheet> createState() => _WalletSheetState();
}

class _WalletSheetState extends ConsumerState<_WalletSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.wallet?.name ?? '');
  late final _balance = TextEditingController();
  late WalletType _type = widget.wallet?.type ?? WalletType.cash;
  late bool _allowNegative = widget.wallet?.allowNegative ?? false;
  bool _busy = false;

  bool get _isEdit => widget.wallet != null;

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    final t = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) Navigator.pop(context);
    } on WalletInUseException {
      if (mounted) showErrorSnackBar(context, t.walletInUse);
    } on InsufficientFundsException {
      if (mounted) showErrorSnackBar(context, t.notEnoughMoney);
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final repo = ref.read(walletRepositoryProvider);
    final w = widget.wallet;
    final openingNote = AppLocalizations.of(context).openingBalanceEntry;
    _run(() async {
      if (w == null) {
        final text = _balance.text.trim();
        final money = text.isEmpty ? 0.0 : double.parse(text);
        final transactions = ref.read(transactionRepositoryProvider);
        // The money is added as a row, so the feed explains the total.
        final wallet = await repo.addWallet(name: _name.text, type: _type);
        if (money > 0) {
          await transactions.add(
            AppTransaction(
              id: '',
              walletId: wallet.id,
              type: EntryType.income,
              amount: money,
              note: openingNote,
              occurredAt: DateTime.now(),
              isAdjustment: true,
            ),
          );
        }
      } else {
        await repo.updateWallet(
          w.copyWith(name: _name.text.trim(), type: _type, allowNegative: _allowNegative),
        );
      }
    });
  }

  Future<void> _delete() async {
    final t = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(t.deleteWalletConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t.cancel)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(t.delete)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _run(() => ref.read(walletRepositoryProvider).deleteWallet(widget.wallet!.id));
  }

  /// Records the difference between the stored balance and the real one as
  /// a "Balance correction" transaction, so history and balance still agree.
  Future<void> _adjust() async {
    final t = AppLocalizations.of(context);
    final w = widget.wallet!;
    final real = await showDialog<double>(context: context, builder: (_) => const _AdjustBalanceDialog());
    if (real == null || !mounted) return;
    final diff = roundMoney(real - w.balance);
    if (diff == 0) {
      Navigator.pop(context);
      return;
    }
    final income = diff > 0;
    await _run(() async {
      // No category: a correction is neither income nor spending.
      await ref.read(transactionRepositoryProvider).add(
            AppTransaction(
              id: '',
              walletId: w.id,
              type: income ? EntryType.income : EntryType.expense,
              amount: diff.abs(),
              note: t.balanceCorrection,
              occurredAt: DateTime.now(),
              isAdjustment: true,
            ),
          );
    });
    if (mounted) ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(t.balanceAdjusted)));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // Scrolls when the sheet is taller than the space, e.g. sideways.
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEdit ? t.editWallet : t.addWallet,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              SegmentedButton<WalletType>(
                segments: [
                  for (final type in WalletType.values)
                    ButtonSegment(
                      value: type,
                      label: Text(walletTypeLabel(t, type)),
                      icon: Icon(walletIcon(type)),
                    ),
                ],
                selected: {_type},
                onSelectionChanged: (v) => setState(() => _type = v.first),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                validator: (v) => Validators.required(v, field: t.walletName),
                decoration: InputDecoration(labelText: t.walletName),
              ),
              if (!_isEdit) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _balance,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: Validators.nonNegativeAmount,
                  decoration: InputDecoration(labelText: t.openingBalance),
                ),
              ] else
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(t.allowNegativeBalance),
                  value: _allowNegative,
                  onChanged: (v) => setState(() => _allowNegative = v),
                ),
              const SizedBox(height: 20),
              PrimaryButton(label: t.save, busy: _busy, onPressed: _save),
              if (_isEdit) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  key: const Key('adjust-balance'),
                  onPressed: _busy ? null : _adjust,
                  icon: const Icon(Icons.tune),
                  label: Text(t.adjustBalance),
                ),
                TextButton.icon(
                  onPressed: _busy ? null : _delete,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(t.delete),
                  style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks for the wallet's real balance. Owns its text controller, so it is
/// disposed only after the dialog has finished closing.
class _AdjustBalanceDialog extends StatefulWidget {
  const _AdjustBalanceDialog();

  @override
  State<_AdjustBalanceDialog> createState() => _AdjustBalanceDialogState();
}

class _AdjustBalanceDialogState extends State<_AdjustBalanceDialog> {
  final _key = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(t.adjustBalance),
      content: Form(
        key: _key,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t.adjustBalanceHint),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('adjust-balance-field'),
              controller: _controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) => Validators.required(v, field: t.realBalance) ?? Validators.nonNegativeAmount(v),
              decoration: InputDecoration(labelText: t.realBalance),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
        TextButton(
          onPressed: () {
            if (_key.currentState?.validate() ?? false) {
              Navigator.pop(context, double.parse(_controller.text.trim()));
            }
          },
          child: Text(t.save),
        ),
      ],
    );
  }
}
