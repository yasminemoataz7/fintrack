import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/error_snackbar.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/logic/auth_providers.dart';
import '../../categories/data/category_models.dart';
import '../../categories/logic/category_providers.dart';
import '../../categories/ui/category_icons.dart';
import '../../categories/ui/category_labels.dart';
import '../../currency/ui/currency_converter_sheet.dart';
import '../../receipts/data/receipt_scanner.dart';
import '../../receipts/logic/receipt_parser.dart';
import '../../receipts/logic/receipt_providers.dart';
import '../../receipts/ui/receipt_preview.dart';
import '../../receipts/ui/receipt_sheets.dart';
import '../../wallets/data/wallet_models.dart';
import '../../wallets/logic/wallet_providers.dart';
import '../../wallets/ui/wallet_icons.dart';
import '../data/transaction_models.dart';
import '../logic/transaction_providers.dart';

/// Add a new transaction, or edit one when [transactionId] is given.
class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key, this.transactionId});

  final String? transactionId;

  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _merchant = TextEditingController();//is the shop or business you paid

  EntryType _type = EntryType.expense;
  String? _walletId;
  String? _categoryId;
  DateTime _date = DateTime.now();

  AppTransaction? _original;//is the transaction as it was saved, before you change anything
  bool _loading = false;
  bool _saving = false;
  bool _scanning = false;

  /// The scanned photo, kept for upload when the transaction is saved.
  String? _receiptPhoto;

  bool get _isEdit => widget.transactionId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) _load();// editing: fetch the old transaction
  }

  @override
  //It frees the three text controllers
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _merchant.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final tx = await ref.read(transactionRepositoryProvider).getById(widget.transactionId!);
    if (!mounted) return;//If you already left the screen, stop
    setState(() {
      _loading = false;
      _original = tx;
      if (tx == null) return;
      _type = tx.type;
      _walletId = tx.walletId;
      _categoryId = tx.categoryId;
      _date = tx.occurredAt;
      _amount.text = tx.amount == tx.amount.roundToDouble()
          ? tx.amount.toStringAsFixed(0)
          : tx.amount.toStringAsFixed(2);
      _note.text = tx.note ?? '';
      _merchant.text = tx.merchant ?? '';
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(now) ? now : _date,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
    );
    if (picked == null) return;
    final isToday =
        picked.year == now.year && picked.month == now.month && picked.day == now.day;
    // Today keeps the current time; other days get midday (safe across time zones).
    setState(() => _date = isToday ? now : DateTime(picked.year, picked.month, picked.day, 12));
  }

  /// Photo or gallery → read the text → let the user check it → fill the form.
  Future<void> _scanReceipt() async {
    final t = AppLocalizations.of(context);
    final source = await showReceiptSourceSheet(context);
    if (source == null || !mounted) return;

    ReceiptScan? scan;
    setState(() => _scanning = true);
    try {
      scan = await ref.read(receiptScannerProvider).scan(source);
    } catch (_) {
      if (mounted) showErrorSnackBar(context, t.receiptScanFailed);
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
    if (scan == null || !mounted) return;

    final picked = await showReceiptConfirmSheet(context, parseReceipt(scan.text));
    if (picked == null || !mounted) return;
    setState(() {
      _receiptPhoto = scan!.imagePath;
      if (_type != EntryType.expense) {
        _type = EntryType.expense; // a receipt is something that was paid
        _categoryId = null;
      }
      _amount.text = picked.total! == picked.total!.roundToDouble()
          ? picked.total!.toStringAsFixed(0)
          : picked.total!.toStringAsFixed(2);
      if (picked.merchant != null) {
        _merchant.text = picked.merchant!;
        // An empty note starts as the shop name, so the feed shows it.
        if (_note.text.trim().isEmpty) _note.text = picked.merchant!;
      }
      final d = picked.date;
      if (d != null) {
        final now = DateTime.now();
        final isToday = d.year == now.year && d.month == now.month && d.day == now.day;
        _date = isToday ? now : DateTime(d.year, d.month, d.day, 12);
      }
    });
  }

  /// An amount in another currency (freelance pay, for example) → pounds.
  Future<void> _convertCurrency() async {
    final egp = await showCurrencyConverter(context);
    if (egp == null || !mounted) return;
    setState(() => _amount.text = egp == egp.roundToDouble() ? egp.toStringAsFixed(0) : egp.toStringAsFixed(2));
  }

  bool get _isAdjustment => _original?.isAdjustment ?? false;

  Future<void> _save() async {
    final t = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final problem = _walletId == null
        ? t.chooseWallet
        : _categoryId == null && !_isAdjustment
            ? t.pickCategory
            : Validators.notInFuture(_date);
    if (problem != null) {
      showErrorSnackBar(context, problem);
      return;
    }

    final note = _note.text.trim();
    final merchant = _merchant.text.trim();
    final tx = AppTransaction(
      id: _original?.id ?? '', // empty = the repository assigns a new id
      walletId: _walletId!,
      categoryId: _categoryId,
      type: _type,
      amount: double.parse(_amount.text.trim()),
      note: note.isEmpty ? null : note,
      merchant: merchant.isEmpty ? null : merchant,
      occurredAt: _date,
      receiptUrl: _original?.receiptUrl,
      recurringRuleId: _original?.recurringRuleId,
      isAdjustment: _isAdjustment,
    );

    setState(() => _saving = true);
    try {
      final repo = ref.read(transactionRepositoryProvider);
      var id = tx.id;
      if (_isEdit) {
        await repo.update(tx);
      } else {
        id = (await repo.add(tx)).id;
      }
      await _keepReceipt(id);
      if (mounted) context.pop();
    } on InsufficientFundsException {
      if (mounted) showErrorSnackBar(context, t.notEnoughMoney);
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Queues the photo and tries to upload it. Offline it stays on the phone.
  /// Never blocks saving: the transaction is already stored.
  Future<void> _keepReceipt(String transactionId) async {
    final photo = _receiptPhoto;
    if (photo == null) return;
    try {
      final userId = ref.read(authServiceProvider).currentUser?.id;
      if (userId == null) return;
      await ref.read(pendingReceiptsProvider).keep(
            userId: userId,
            transactionId: transactionId,
            photoPath: photo,
          );
      unawaited(ref.read(receiptUploaderProvider).run());
    } catch (_) {
      if (mounted) showErrorSnackBar(context, AppLocalizations.of(context).receiptNotSaved);
    }
  }

  Future<void> _confirmDelete() async {
    final t = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(t.deleteTransactionConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t.cancel)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(t.delete)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref.read(transactionRepositoryProvider).delete(widget.transactionId!);
      if (mounted) context.pop();
    } on InsufficientFundsException {
      if (mounted) showErrorSnackBar(context, t.notEnoughMoney);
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
    // Default to the first wallet for a new transaction.
    if (!_isEdit && _walletId == null && wallets.isNotEmpty) _walletId = wallets.first.id;
    // New income starts on "Allowance": M3's safe-to-spend treats income in
    // any other category as extra income, so the allowance must land here.
    if (!_isEdit && _type == EntryType.income && _categoryId == null) {
      for (final c in categories) {
        if (c.isDefault && c.name == 'Allowance') _categoryId = c.id;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? t.editTransaction : t.addTransaction),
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
              ? Center(child: Text(t.transactionNotFound))
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      OutlinedButton.icon(
                        key: const Key('scan-receipt'),
                        onPressed: _scanning || _saving ? null : _scanReceipt,
                        icon: _scanning
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.document_scanner_outlined),
                        label: Text(t.scanReceipt),
                      ),
                      if (_receiptPhoto != null) ...[
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: InputChip(
                            key: const Key('receipt-attached'),
                            avatar: const Icon(Icons.receipt_long, size: 18),
                            label: Text(t.receiptAttached),
                            deleteButtonTooltipMessage: t.removeReceiptPhoto,
                            onDeleted: () => setState(() => _receiptPhoto = null),
                          ),
                        ),
                        PickedReceiptThumbnail(path: _receiptPhoto!),
                      ] else if (_original != null) ...[
                        const SizedBox(height: 8),
                        SavedReceiptThumbnail(
                          transactionId: _original!.id,
                          remotePath: _original!.receiptUrl,
                        ),
                      ],
                      const SizedBox(height: 20),
                      if (!_isAdjustment) ...[
                        SegmentedButton<EntryType>(
                          segments: [
                            ButtonSegment(
                              value: EntryType.expense,
                              label: Text(t.expense),
                              icon: const Icon(Icons.arrow_upward),
                            ),
                            ButtonSegment(
                              value: EntryType.income,
                              label: Text(t.income),
                              icon: const Icon(Icons.arrow_downward),
                            ),
                          ],
                          selected: {_type},
                          onSelectionChanged: (v) => setState(() {
                            _type = v.first;
                            _categoryId = null; // categories differ per type
                          }),
                        ),
                        const SizedBox(height: 20),
                      ],
                      TextFormField(
                        key: const Key('tx-amount'),
                        controller: _amount,
                        autofocus: !_isEdit,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        textInputAction: TextInputAction.next,
                        validator: Validators.amount,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          labelText: t.amountEgp,
                          prefixIcon: const Icon(Icons.payments_outlined),
                        ),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          key: const Key('tx-convert'),
                          onPressed: _convertCurrency,
                          icon: const Icon(Icons.currency_exchange),
                          label: Text(t.convertCurrency),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        key: const Key('tx-note'),
                        controller: _note,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: t.noteHint,
                          prefixIcon: const Icon(Icons.edit_note),
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (!_isAdjustment) ...[
                        _SectionLabel(t.category),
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
                        const SizedBox(height: 20),
                      ],
                      _SectionLabel(t.wallet),
                      if (wallets.isEmpty)
                        Text(t.noWalletsYet, style: const TextStyle(color: AppColors.grey)),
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
                      const SizedBox(height: 20),
                      _SectionLabel(t.dateLabel),
                      OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_today_outlined, size: 18),
                        label: Text(MaterialLocalizations.of(context).formatMediumDate(_date)),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _merchant,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          labelText: t.merchantOptional,
                          prefixIcon: const Icon(Icons.storefront_outlined),
                        ),
                      ),
                      const SizedBox(height: 28),
                      PrimaryButton(
                        key: const Key('tx-save'),
                        label: t.save,
                        busy: _saving,
                        onPressed: _save,
                      ),
                    ],
                  ),
                ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
      );
}
