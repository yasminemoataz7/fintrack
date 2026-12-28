import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../l10n/app_localizations.dart';
import '../../categories/data/category_models.dart';
import '../../categories/ui/category_icons.dart';
import '../../categories/ui/category_labels.dart';
import '../../wallets/data/wallet_models.dart';
import '../../wallets/logic/wallet_providers.dart';
import '../../wallets/ui/wallet_icons.dart';
import '../data/transaction_models.dart';
import '../logic/transaction_providers.dart';

/// Opens the filter sheet. Returns the new filter (search text kept), or null
/// if the user closed the sheet without applying.
Future<TransactionFilter?> showTransactionFilterSheet(
  BuildContext context,
  TransactionFilter initial,
) =>
    showModalBottomSheet<TransactionFilter>(
      context: context,
      useRootNavigator: true, // above the bottom navigation bar
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(initial: initial),
    );

/// "Dec 1, 2026 – Dec 5, 2026". [to] is exclusive, so the day before is shown.
String formatFilterDates(BuildContext context, DateTime? from, DateTime? to) {
  final l = MaterialLocalizations.of(context);
  final start = from == null ? '…' : l.formatMediumDate(from);
  final end = to == null ? '…' : l.formatMediumDate(_dayBefore(to));
  return start == end ? start : '$start – $end';
}

DateTime _dayBefore(DateTime d) => DateTime(d.year, d.month, d.day - 1);

class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet({required this.initial});

  final TransactionFilter initial;

  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  final _formKey = GlobalKey<FormState>();
  final _min = TextEditingController();
  final _max = TextEditingController();
  late TransactionFilter _filter;

  @override
  void initState() {
    super.initState();
    _filter = widget.initial;
    _min.text = _amountText(_filter.minAmount);
    _max.text = _amountText(_filter.maxAmount);
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  static String _amountText(double? v) =>
      v == null ? '' : v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2);

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final from = _filter.from;
    final to = _filter.to;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      initialDateRange:
          from == null || to == null ? null : DateTimeRange(start: from, end: _dayBefore(to)),
    );
    if (picked == null || !mounted) return;
    final end = picked.end;
    setState(() {
      _filter = _filter.copyWith(
        from: () => picked.start,
        to: () => DateTime(end.year, end.month, end.day + 1),
      );
    });
  }

  void _setType(EntryType? type, Map<String, Category> categories) => setState(() {
        _filter = _filter.copyWith(type: () => type);
        // An expense category can never match income, and the other way round.
        final category = categories[_filter.categoryId];
        if (type != null && category != null && category.type != type) {
          _filter = _filter.copyWith(categoryId: () => null);
        }
      });

  String? _validateMax(String? value) {
    final error = Validators.nonNegativeAmount(value);
    if (error != null) return error;
    final min = double.tryParse(_min.text.trim());
    final max = double.tryParse(_max.text.trim());
    if (min != null && max != null && min > max) return AppLocalizations.of(context).minAboveMax;
    return null;
  }

  void _apply() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      _filter.copyWith(
        minAmount: () => double.tryParse(_min.text.trim()),
        maxAmount: () => double.tryParse(_max.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final wallets = ref.watch(walletsProvider).valueOrNull ?? const <Wallet>[];
    final categories = ref.watch(categoriesByIdProvider);
    final type = _filter.type;
    final hasDates = _filter.from != null || _filter.to != null;

    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
        );

    Widget amountField(
      Key key,
      TextEditingController controller,
      String text,
      FormFieldValidator<String> validator,
    ) =>
        Expanded(
          child: TextFormField(
            key: key,
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: validator,
            decoration: InputDecoration(labelText: text, errorMaxLines: 2),
          ),
        );

    return Padding(
      // Keeps the fields above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // null = both types.
                    SegmentedButton<EntryType?>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(value: null, label: Text(t.filterAll)),
                        ButtonSegment(value: EntryType.expense, label: Text(t.expense)),
                        ButtonSegment(value: EntryType.income, label: Text(t.income)),
                      ],
                      selected: {type},
                      onSelectionChanged: (v) => _setType(v.first, categories),
                    ),
                    label(t.dateLabel),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickDates,
                            icon: const Icon(Icons.date_range, size: 18),
                            label: Text(
                              hasDates
                                  ? formatFilterDates(context, _filter.from, _filter.to)
                                  : t.anyDate,
                            ),
                          ),
                        ),
                        if (hasDates)
                          IconButton(
                            tooltip: t.anyDate,
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(() {
                              _filter = _filter.copyWith(from: () => null, to: () => null);
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        amountField(
                          const Key('filter-min'),
                          _min,
                          t.minAmount,
                          Validators.nonNegativeAmount,
                        ),
                        const SizedBox(width: 12),
                        amountField(const Key('filter-max'), _max, t.maxAmount, _validateMax),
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
                            selected: w.id == _filter.walletId,
                            onSelected: (on) => setState(() {
                              _filter = _filter.copyWith(walletId: () => on ? w.id : null);
                            }),
                          ),
                      ],
                    ),
                    label(t.category),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in categories.values)
                          if (type == null || c.type == type)
                            ChoiceChip(
                              avatar: Icon(categoryIcon(c.icon), size: 18),
                              label: Text(categoryLabel(t, c)),
                              selected: c.id == _filter.categoryId,
                              onSelected: (on) => setState(() {
                                _filter = _filter.copyWith(categoryId: () => on ? c.id : null);
                              }),
                            ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(context, TransactionFilter(search: _filter.search)),
                    child: Text(t.clearAll),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrimaryButton(
                      key: const Key('apply-filters'),
                      label: t.applyFilters,
                      onPressed: _apply,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
