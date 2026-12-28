import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../l10n/app_localizations.dart';
import '../../transactions/logic/transaction_providers.dart';
import '../../wallets/data/wallet_models.dart';
import '../../wallets/logic/wallet_providers.dart';
import '../data/group_models.dart';
import '../logic/debt_simplifier.dart';
import '../logic/group_providers.dart';
import '../logic/split_calculator.dart';
import 'group_ui_helpers.dart';
import 'settle_wallet.dart';

/// Settle up: record that I ([payment.from]) paid [payment.to]. The amount
/// starts at the suggested figure and can be lowered for a partial payment.
/// Unless I turn it off, it is also taken out of one of my wallets.
Future<void> showSettleUpSheet(
  BuildContext context, {
  required String groupId,
  required Payment payment,
  required String title,
  required String walletNote,
  required String fromName,
  required String toName,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SettleUpSheet(
        groupId: groupId,
        payment: payment,
        title: title,
        walletNote: walletNote,
        fromName: fromName,
        toName: toName,
      ),
    );

class SettleUpSheet extends ConsumerStatefulWidget {
  const SettleUpSheet({
    super.key,
    required this.groupId,
    required this.payment,
    required this.title,
    required this.walletNote,
    required this.fromName,
    required this.toName,
  });

  final String groupId;
  final Payment payment;

  /// "You pay Omar"
  final String title;

  /// "You paid Omar": the note of the wallet transaction.
  final String walletNote;

  /// Full names, for the avatars.
  final String fromName;
  final String toName;

  @override
  ConsumerState<SettleUpSheet> createState() => _SettleUpSheetState();
}

class _SettleUpSheetState extends ConsumerState<SettleUpSheet> {
  final _form = GlobalKey<FormState>();
  late final _amount = TextEditingController(text: widget.payment.amount.toStringAsFixed(2));
  bool _busy = false;
  String? _error;
  bool _fromWallet = true;
  String? _walletId; // null = the first wallet with enough money

  @override
  void initState() {
    super.initState();
    // The suggested wallet depends on the amount.
    _amount.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  String? _validate(String? v) {
    final basic = Validators.amount(v);
    if (basic != null) return AppLocalizations.of(context).invalidAmount;
    if (toPiastres(double.parse(v!.trim())) > toPiastres(widget.payment.amount)) {
      return AppLocalizations.of(context).settleTooMuch(egpOf(context, widget.payment.amount));
    }
    return null;
  }

  Wallet? _chosen(List<Wallet> wallets) =>
      walletToPayFrom(wallets, _walletId, double.tryParse(_amount.text.trim()) ?? 0);

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final t = AppLocalizations.of(context);
    final amount = double.parse(_amount.text.trim());
    final when = ref.read(groupClockProvider)();
    final wallet = _fromWallet ? _chosen(ref.read(walletsProvider).valueOrNull ?? const []) : null;
    // Checked before anything is saved, so the group and wallet stay in step.
    if (wallet != null && !hasEnough(wallet, amount)) {
      setState(() => _error = t.notEnoughMoney);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Read first: the sheet may be closed while the payment is saving.
      final groups = ref.read(groupRepositoryProvider);
      final transactions = ref.read(transactionRepositoryProvider);
      final entry = wallet == null
          ? null
          : await walletEntry(ref,
              iPay: true, walletId: wallet.id, amount: amount, when: when, note: widget.walletNote);
      await groups.addSettlement(Settlement(
            id: '',
            groupId: widget.groupId,
            fromUser: widget.payment.from,
            toUser: widget.payment.to,
            amount: amount,
            settledAt: when,
          ));
      // The payment is saved online by now. If the wallet fails, say so and
      // close: saving again would record the payment twice.
      var walletFailed = false;
      if (entry != null) {
        try {
          await transactions.add(entry);
        } catch (_) {
          walletFailed = true;
        }
      }
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final text = walletFailed ? t.walletNotUpdated : t.paymentRecorded;
      Navigator.of(context).pop();
      showGroupMessage(messenger, text);
    } catch (e) {
      if (mounted) setState(() => _error = groupErrorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final wallets = ref.watch(walletsProvider).valueOrNull ?? const <Wallet>[];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t.settleUpTitle, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                InitialAvatar(widget.fromName),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(Icons.arrow_forward),
                ),
                InitialAvatar(widget.toName),
              ],
            ),
            const SizedBox(height: 8),
            Text(widget.title, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FieldLabel(t.amountEgp),
            AppTextField(
              key: const Key('settle-amount'),
              controller: _amount,
              hint: '0.00',
              icon: Icons.payments_outlined,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.done,
              validator: _validate,
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 6),
            Text(t.settleHint, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
            if (wallets.isNotEmpty)
              PayFromWallet(
                wallets: wallets,
                on: _fromWallet,
                selectedId: _chosen(wallets)?.id,
                onChanged: _busy ? null : (on) => setState(() => _fromWallet = on),
                onSelected: _busy ? null : (id) => setState(() => _walletId = id),
              ),
            if (!_fromWallet || wallets.isEmpty) ...[
              const SizedBox(height: 6),
              Text(t.groupsWalletNote,
                  key: const Key('settle-wallet-note'),
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  key: const Key('settle-error'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('settle-save'),
              onPressed: _busy ? null : _save,
              child: Text(t.settleConfirm),
            ),
          ],
        ),
      ),
    );
  }
}
