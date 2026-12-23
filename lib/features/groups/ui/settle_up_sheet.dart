import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../l10n/app_localizations.dart';
import '../data/group_models.dart';
import '../logic/debt_simplifier.dart';
import '../logic/group_providers.dart';
import '../logic/split_calculator.dart';
import 'group_ui_helpers.dart';

/// Settle up: record that [payment.from] paid [payment.to]. The amount
/// starts at the suggested figure and can be lowered for a partial payment.
Future<void> showSettleUpSheet(
  BuildContext context, {
  required String groupId,
  required Payment payment,
  required String title,
  required String fromName,
  required String toName,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SettleUpSheet(groupId: groupId, payment: payment, title: title, fromName: fromName, toName: toName),
    );

class SettleUpSheet extends ConsumerStatefulWidget {
  const SettleUpSheet({
    super.key,
    required this.groupId,
    required this.payment,
    required this.title,
    required this.fromName,
    required this.toName,
  });

  final String groupId;
  final Payment payment;

  /// "Omar pays you"
  final String title;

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

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(groupRepositoryProvider).addSettlement(Settlement(
            id: '',
            groupId: widget.groupId,
            fromUser: widget.payment.from,
            toUser: widget.payment.to,
            amount: double.parse(_amount.text.trim()),
            settledAt: ref.read(groupClockProvider)(),
          ));
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final text = AppLocalizations.of(context).paymentRecorded;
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
            const SizedBox(height: 6),
            Text(t.groupsWalletNote,
                key: const Key('settle-wallet-note'),
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center),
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
