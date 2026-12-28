import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/load_error_view.dart';
import '../../../l10n/app_localizations.dart';
import '../../transactions/logic/transaction_providers.dart';
import '../../wallets/data/wallet_models.dart';
import '../../wallets/logic/wallet_providers.dart';
import '../data/group_models.dart';
import '../logic/group_providers.dart';
import '../logic/split_calculator.dart';
import 'group_ui_helpers.dart';
import 'settle_wallet.dart';

/// Add shared expense (M4): who paid, and how it is split: equally, by
/// exact amounts or by percentages. Shares must add up to the amount and
/// percentages to 100% before it can be saved.
class AddSharedExpenseScreen extends ConsumerWidget {
  const AddSharedExpenseScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final members = ref.watch(groupMembersProvider(groupId));
    return Scaffold(
      appBar: AppBar(title: Text(t.addExpense)),
      body: members.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => LoadErrorView(
          message: t.groupsLoadError,
          onRetry: () => ref.invalidate(groupMembersProvider(groupId)),
        ),
        data: (m) => m.isEmpty
            ? Center(child: Text(t.groupNotFound))
            : _ExpenseForm(groupId: groupId, members: m),
      ),
    );
  }
}

class _ExpenseForm extends ConsumerStatefulWidget {
  const _ExpenseForm({required this.groupId, required this.members});

  final String groupId;
  final List<GroupMember> members;

  @override
  ConsumerState<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends ConsumerState<_ExpenseForm> {
  final _form = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _amount = TextEditingController();
  late String _paidBy = _defaultPayer();
  late DateTime _date = ref.read(groupClockProvider)();
  SplitType _type = SplitType.equal;
  late final Set<String> _included = {for (final m in widget.members) m.userId};
  final _values = <String, TextEditingController>{};
  bool _busy = false;
  bool _triedSave = false;
  String? _error;
  bool _fromWallet = true;
  String? _walletId; // null = the first wallet with enough money

  String _defaultPayer() {
    final me = ref.read(groupRepositoryProvider).currentUserId;
    return widget.members.any((m) => m.userId == me) ? me : widget.members.first.userId;
  }

  TextEditingController _valueFor(String userId) =>
      _values.putIfAbsent(userId, () => TextEditingController()..addListener(_refresh));

  void _refresh() => setState(() {});

  @override
  void initState() {
    super.initState();
    _amount.addListener(_refresh);
  }

  @override
  void dispose() {
    _description.dispose();
    _amount.dispose();
    for (final c in _values.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Only money I paid can leave my wallet.
  bool get _iPaid => _paidBy == ref.read(groupRepositoryProvider).currentUserId;

  Wallet? _chosen(List<Wallet> wallets) => walletToPayFrom(wallets, _walletId, _amountValue ?? 0);

  double? get _amountValue =>
      Validators.amount(_amount.text) == null ? double.parse(_amount.text.trim()) : null;

  SplitResult _calculate() {
    final values = <String, double>{};
    if (_type != SplitType.equal) {
      for (final m in widget.members) {
        final v = double.tryParse(_valueFor(m.userId).text.trim());
        if (v != null && v > 0) values[m.userId] = v;
      }
    }
    return calculateSplits(
      type: _type,
      amount: _amountValue ?? 0,
      participants: [for (final m in widget.members) if (_included.contains(m.userId)) m.userId],
      values: values,
    );
  }

  /// Per-person field: a number ≥ 0 with up to 2 decimals (or empty).
  String? _validateValue(String? v) {
    final t = AppLocalizations.of(context);
    if (Validators.nonNegativeAmount(v) != null) return t.invalidAmount;
    if (_type == SplitType.percentage && (double.tryParse(v?.trim() ?? '') ?? 0) > 100) {
      return t.invalidAmount;
    }
    return null;
  }

  Future<void> _pickDate() async {
    final now = ref.read(groupClockProvider)();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 2),
      lastDate: now, // expense date can't be in the future
    );
    if (picked != null) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day, now.hour, now.minute));
    }
  }

  String? _problemText(SplitProblem p) {
    final t = AppLocalizations.of(context);
    return switch (p) {
      SplitProblem.noParticipants => t.errNoParticipants,
      SplitProblem.exactTotalMismatch => t.errExactMismatch,
      SplitProblem.percentTotalMismatch => t.errPercentMismatch,
    };
  }

  Future<void> _save() async {
    setState(() {
      _triedSave = true;
      _error = null;
    });
    if (!_form.currentState!.validate()) return;
    final result = _calculate();
    if (!result.isValid) {
      setState(() => _error = _problemText(result.problem!));
      return;
    }
    final t = AppLocalizations.of(context);
    final amount = _amountValue!;
    final description = _description.text.trim();
    final wallet =
        _fromWallet && _iPaid ? _chosen(ref.read(walletsProvider).valueOrNull ?? const []) : null;
    // Checked before anything is saved, so the group and wallet stay in step.
    if (wallet != null && !hasEnough(wallet, amount)) {
      setState(() => _error = t.notEnoughMoney);
      return;
    }
    setState(() => _busy = true);
    try {
      // Read first: the screen may be closed while the expense is saving.
      final groups = ref.read(groupRepositoryProvider);
      final transactions = ref.read(transactionRepositoryProvider);
      final entry = wallet == null
          ? null
          : await walletEntry(ref,
              iPay: true, walletId: wallet.id, amount: amount, when: _date, note: description);
      await groups.addExpense(SharedExpense(
            id: '',
            groupId: widget.groupId,
            paidBy: _paidBy,
            amount: amount,
            description: description,
            splitType: _type,
            occurredAt: _date,
            splits: result.splits,
          ));
      // Saved online by now. If the wallet fails, say so and close: saving
      // again would add the expense twice.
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
      final text = walletFailed ? t.walletNotUpdated : t.expenseAdded;
      context.pop();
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
    final me = ref.read(groupRepositoryProvider).currentUserId;
    String name(GroupMember m) => m.userId == me ? t.you : m.name;
    final wallets = ref.watch(walletsProvider).valueOrNull ?? const <Wallet>[];
    final result = _calculate();
    final sharesByUser = {for (final s in result.splits) s.userId: s.share};

    return Form(
      key: _form,
      autovalidateMode: _triedSave ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          FieldLabel(t.expenseLabel),
          AppTextField(
            key: const Key('expense-description'),
            controller: _description,
            hint: t.expenseDescription,
            icon: Icons.notes_outlined,
            textCapitalization: TextCapitalization.sentences,
            validator: (v) => (v == null || v.trim().isEmpty) ? t.expenseDescriptionRequired : null,
          ),
          const SizedBox(height: 12),
          FieldLabel(t.amountEgp),
          AppTextField(
            key: const Key('expense-amount'),
            controller: _amount,
            hint: '0.00',
            icon: Icons.payments_outlined,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (v) => Validators.amount(v) == null ? null : t.invalidAmount,
          ),
          const SizedBox(height: 12),
          FieldLabel(t.paidBy),
          DropdownButtonFormField<String>(
            key: const Key('expense-paid-by'),
            initialValue: _paidBy,
            decoration: const InputDecoration(prefixIcon: Icon(Icons.person_outline, size: 20)),
            items: [
              for (final m in widget.members) DropdownMenuItem(value: m.userId, child: Text(name(m))),
            ],
            onChanged: (v) => setState(() => _paidBy = v ?? _paidBy),
          ),
          const SizedBox(height: 12),
          FieldLabel(t.dateLabel),
          InkWell(
            key: const Key('expense-date'),
            borderRadius: BorderRadius.circular(AppTheme.radius),
            onTap: _pickDate,
            child: InputDecorator(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.event_outlined, size: 20),
              ),
              child: Text(MaterialLocalizations.of(context).formatMediumDate(_date)),
            ),
          ),
          const SizedBox(height: 20),
          Text(t.splitType, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<SplitType>(
            key: const Key('split-type'),
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: SplitType.equal, label: Text(t.splitEqual, key: const Key('split-equal'))),
              ButtonSegment(value: SplitType.exact, label: Text(t.splitExact, key: const Key('split-exact'))),
              ButtonSegment(value: SplitType.percentage, label: Text(t.splitPercent, key: const Key('split-percent'))),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() {
              _type = s.first;
              _error = null;
            }),
          ),
          const SizedBox(height: 8),
          for (final m in widget.members)
            if (_type == SplitType.equal)
              CheckboxListTile(
                key: Key('split-include-${m.userId}'),
                contentPadding: EdgeInsets.zero,
                value: _included.contains(m.userId),
                onChanged: (v) => setState(() => v == true ? _included.add(m.userId) : _included.remove(m.userId)),
                secondary: InitialAvatar(m.name),
                title: Text(name(m)),
                subtitle: (_amountValue == null || sharesByUser[m.userId] == null)
                    ? null
                    : Text(egpOf(context, sharesByUser[m.userId]!)),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  InitialAvatar(m.name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name(m)),
                      if (_type == SplitType.percentage && sharesByUser[m.userId] != null)
                        Text(egpOf(context, sharesByUser[m.userId]!), style: Theme.of(context).textTheme.bodySmall),
                    ]),
                  ),
                  SizedBox(
                    width: 120,
                    child: TextFormField(
                      key: Key('split-value-${m.userId}'),
                      controller: _valueFor(m.userId),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textAlign: TextAlign.end,
                      validator: _validateValue,
                      decoration: InputDecoration(
                        hintText: '0',
                        suffixText: _type == SplitType.percentage ? '%' : t.currencyShort,
                        isDense: true,
                      ),
                    ),
                  ),
                ]),
              ),
          const SizedBox(height: 8),
          _SplitStatus(type: _type, result: result, amountEntered: _amountValue != null),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!,
                key: const Key('expense-error'),
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 20),
          if (_iPaid && wallets.isNotEmpty)
            PayFromWallet(
              wallets: wallets,
              on: _fromWallet,
              selectedId: _chosen(wallets)?.id,
              onChanged: _busy ? null : (on) => setState(() => _fromWallet = on),
              onSelected: _busy ? null : (id) => setState(() => _walletId = id),
            ),
          if (!_iPaid || !_fromWallet || wallets.isEmpty)
            Text(t.groupsWalletNote,
                key: const Key('expense-wallet-note'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('expense-save'),
            onPressed: _busy ? null : _save,
            child: Text(t.save),
          ),
        ],
      ),
    );
  }
}

/// "EGP 50.00 each" / "EGP 20.00 left to assign" / "10% too much"…
class _SplitStatus extends StatelessWidget {
  const _SplitStatus({required this.type, required this.result, required this.amountEntered});

  final SplitType type;
  final SplitResult result;
  final bool amountEntered;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (!amountEntered && type != SplitType.percentage) return const SizedBox.shrink();
    final ok = result.isValid;
    final r = result.remaining;
    String pct(double v) => v.toStringAsFixed(v % 1 == 0 ? 0 : 2);

    final text = switch (type) {
      SplitType.equal when result.splits.isNotEmpty =>
        t.splitEachPays(egpOf(context, result.splits.last.share)),
      SplitType.equal => t.errNoParticipants,
      _ when ok => t.splitAllAssigned,
      SplitType.exact when r > 0 => t.splitLeft(egpOf(context, r)),
      SplitType.exact => t.splitOver(egpOf(context, -r)),
      SplitType.percentage when r > 0 => t.percentLeft(pct(r)),
      SplitType.percentage => t.percentOver(pct(-r)),
    };
    final color = ok ? AppColors.mint : (type == SplitType.equal ? Theme.of(context).colorScheme.error : AppColors.amber);
    return Row(children: [
      Icon(ok ? Icons.check_circle_outline : Icons.info_outline, size: 18, color: color),
      const SizedBox(width: 6),
      Expanded(child: Text(text, key: const Key('split-status'), style: TextStyle(color: color))),
    ]);
  }
}
