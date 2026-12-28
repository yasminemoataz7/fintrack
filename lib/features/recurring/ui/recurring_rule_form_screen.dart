import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/error_snackbar.dart';
import '../../../l10n/app_localizations.dart';
import '../../categories/data/category_models.dart';
import '../../categories/logic/category_providers.dart';
import '../../categories/ui/category_icons.dart';
import '../../categories/ui/category_labels.dart';
import '../../wallets/data/wallet_models.dart';
import '../../wallets/logic/wallet_providers.dart';
import '../../wallets/ui/wallet_icons.dart';
import '../data/recurring_models.dart';
import '../logic/recurring_providers.dart';
import '../logic/recurring_schedule.dart';
import 'recurring_rules_screen.dart';

/// Add a recurring rule, or edit one when [ruleId] is given.
class RecurringRuleFormScreen extends ConsumerStatefulWidget {
  const RecurringRuleFormScreen({super.key, this.ruleId});

  final String? ruleId;

  @override
  ConsumerState<RecurringRuleFormScreen> createState() => _RecurringRuleFormScreenState();
}

class _RecurringRuleFormScreenState extends ConsumerState<RecurringRuleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _merchant = TextEditingController();

  EntryType _type = EntryType.expense;
  RecurringFrequency _frequency = RecurringFrequency.monthly;
  String? _walletId;
  String? _categoryId;
  DateTime _next = dateOnly(DateTime.now()).add(const Duration(hours: 12));

  RecurringRule? _original;
  bool _loading = false;
  bool _saving = false;

  bool get _isEdit => widget.ruleId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) _load();
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _merchant.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rule = await ref.read(recurringRuleRepositoryProvider).getById(widget.ruleId!);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _original = rule;
      if (rule == null) return;
      _type = rule.type;
      _frequency = rule.frequency;
      _walletId = rule.walletId;
      _categoryId = rule.categoryId;
      _next = rule.nextRunAt;
      _amount.text = rule.amount == rule.amount.roundToDouble()
          ? rule.amount.toStringAsFixed(0)
          : rule.amount.toStringAsFixed(2);
      _note.text = rule.note ?? '';
      _merchant.text = rule.merchant ?? '';
    });
  }

  Future<void> _pickDate() async {
    final today = dateOnly(DateTime.now());
    // No earlier dates: past transactions would be added all at once. An
    // overdue rule keeps its own date selectable.
    final first = _next.isBefore(today) ? dateOnly(_next) : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _next,
      firstDate: first,
      lastDate: DateTime(today.year + 2, today.month, today.day),
    );
    if (picked == null || !mounted) return;
    setState(() => _next = DateTime(picked.year, picked.month, picked.day, 12));
  }

  Future<void> _save() async {
    final t = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final problem = _walletId == null
        ? t.chooseWallet
        : _categoryId == null
            ? t.pickCategory
            : null;
    if (problem != null) {
      showErrorSnackBar(context, problem);
      return;
    }

    final note = _note.text.trim();
    final merchant = _merchant.text.trim();
    final rule = RecurringRule(
      id: _original?.id ?? '', // empty = the repository assigns a new id
      walletId: _walletId!,
      categoryId: _categoryId,
      type: _type,
      amount: double.parse(_amount.text.trim()),
      note: note.isEmpty ? null : note,
      merchant: merchant.isEmpty ? null : merchant,
      frequency: _frequency,
      nextRunAt: _next,
      isActive: _original?.isActive ?? true,
    );

    setState(() => _saving = true);
    try {
      final runner = ref.read(recurringRunnerProvider);
      await ref.read(recurringRuleRepositoryProvider).save(rule);
      await runner.run(); // a rule due today is added right away
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDelete() async {
    final t = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(t.deleteRecurringConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t.cancel)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(t.delete)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref.read(recurringRuleRepositoryProvider).delete(widget.ruleId!);
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final wallets = ref.watch(walletsProvider).valueOrNull ?? const <Wallet>[];
    final categories = ref.watch(pickableCategoriesProvider(_type)).valueOrNull ?? const <Category>[];
    if (!_isEdit && _walletId == null && wallets.isNotEmpty) _walletId = wallets.first.id;
    // Same default as the add screen: M3 expects the allowance in "Allowance".
    if (!_isEdit && _type == EntryType.income && _categoryId == null) {
      for (final c in categories) {
        if (c.isDefault && c.name == 'Allowance') _categoryId = c.id;
      }
    }

    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? t.editRecurring : t.addRecurring),
        actions: [
          if (_isEdit && _original != null)
            IconButton(
              tooltip: t.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: _saving ? null : _confirmDelete,
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_isEdit && _original == null)
              ? Center(child: Text(t.ruleNotFound))
              : Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SegmentedButton<EntryType>(
                          segments: [
                            ButtonSegment(value: EntryType.expense, label: Text(t.expense)),
                            ButtonSegment(value: EntryType.income, label: Text(t.income)),
                          ],
                          selected: {_type},
                          onSelectionChanged: (v) => setState(() {
                            _type = v.first;
                            _categoryId = null; // categories differ per type
                          }),
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          key: const Key('rule-amount'),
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
                          key: const Key('rule-note'),
                          controller: _note,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(
                            labelText: t.noteHint,
                            prefixIcon: const Icon(Icons.edit_note),
                          ),
                        ),
                        label(t.repeats),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final f in RecurringFrequency.values)
                              ChoiceChip(
                                label: Text(frequencyLabel(t, f)),
                                selected: f == _frequency,
                                onSelected: (_) => setState(() => _frequency = f),
                              ),
                          ],
                        ),
                        label(t.nextDate),
                        OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.calendar_today_outlined, size: 18),
                          label: Text(MaterialLocalizations.of(context).formatMediumDate(_next)),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            t.nextDateHint,
                            style: const TextStyle(color: AppColors.grey),
                          ),
                        ),
                        label(t.category),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final c in categories)
                              ChoiceChip(
                                avatar: Icon(categoryIcon(c.icon), size: 18),
                                label: Text(categoryLabel(t, c)),
                                selected: c.id == _categoryId,
                                onSelected: (_) => setState(() => _categoryId = c.id),
                              ),
                          ],
                        ),
                        label(t.wallet),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final w in wallets)
                              ChoiceChip(
                                avatar: Icon(walletIcon(w.type), size: 18),
                                label: Text(w.name),
                                selected: w.id == _walletId,
                                onSelected: (_) => setState(() => _walletId = w.id),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _merchant,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: t.merchantOptional,
                            prefixIcon: const Icon(Icons.storefront_outlined),
                          ),
                        ),
                        const SizedBox(height: 28),
                        PrimaryButton(
                          key: const Key('rule-save'),
                          label: t.save,
                          busy: _saving,
                          onPressed: _save,
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
