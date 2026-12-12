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
                trailing: Text(
                  formatEgp(w.balance, locale: locale),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: w.balance < 0 ? Theme.of(context).colorScheme.error : null,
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
    _run(() async {
      if (w == null) {
        final text = _balance.text.trim();
        await repo.addWallet(
          name: _name.text,
          type: _type,
          openingBalance: text.isEmpty ? 0 : double.parse(text),
        );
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

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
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
                onPressed: _busy ? null : _delete,
                icon: const Icon(Icons.delete_outline),
                label: Text(t.delete),
                style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
