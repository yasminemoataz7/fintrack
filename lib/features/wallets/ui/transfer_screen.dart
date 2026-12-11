import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/money.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/error_snackbar.dart';
import '../../../l10n/app_localizations.dart';
import '../data/wallet_models.dart';
import '../logic/wallet_providers.dart';
import 'wallet_icons.dart';

/// Move money between two wallets (e.g. withdraw cash from the bank card).
class TransferScreen extends ConsumerStatefulWidget {
  const TransferScreen({super.key});

  @override
  ConsumerState<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends ConsumerState<TransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  String? _fromId;
  String? _toId;
  bool _busy = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final t = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_fromId == null || _toId == null) {
      showErrorSnackBar(context, t.chooseWallet);
      return;
    }
    if (_fromId == _toId) {
      showErrorSnackBar(context, t.sameWalletError);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(walletRepositoryProvider).transfer(
            fromWalletId: _fromId!,
            toWalletId: _toId!,
            amount: double.parse(_amount.text.trim()),
            note: _note.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.transferSaved)));
      context.pop();
    } on InsufficientFundsException {
      if (mounted) showErrorSnackBar(context, t.notEnoughMoney);
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _picker(String label, List<Wallet> wallets, String? selected, ValueChanged<String> onPick) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final w in wallets)
              ChoiceChip(
                avatar: Icon(walletIcon(w.type), size: 18),
                label: Text('${w.name} · ${formatEgp(w.balance, locale: locale)}'),
                selected: w.id == selected,
                onSelected: (_) => setState(() => onPick(w.id)),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final wallets = ref.watch(walletsProvider).valueOrNull ?? const <Wallet>[];
    return Scaffold(
      appBar: AppBar(title: Text(t.transfer)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _picker(t.fromWallet, wallets, _fromId, (id) => _fromId = id),
            const SizedBox(height: 20),
            _picker(t.toWallet, wallets, _toId, (id) => _toId = id),
            const SizedBox(height: 20),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: Validators.amount,
              decoration: InputDecoration(
                labelText: t.amountEgp,
                prefixIcon: const Icon(Icons.payments_outlined),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _note,
              decoration: InputDecoration(
                labelText: t.noteHint,
                prefixIcon: const Icon(Icons.edit_note),
              ),
            ),
            const SizedBox(height: 28),
            PrimaryButton(label: t.save, busy: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
