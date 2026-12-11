import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../l10n/app_localizations.dart';
import '../data/receipt_scanner.dart';
import '../logic/receipt_parser.dart';

/// "Take a photo" or "Choose from gallery". Null if closed.
Future<ReceiptSource?> showReceiptSourceSheet(BuildContext context) {
  final t = AppLocalizations.of(context);
  return showModalBottomSheet<ReceiptSource>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: const Key('receipt-camera'),
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(t.takePhoto),
            onTap: () => Navigator.pop(context, ReceiptSource.camera),
          ),
          ListTile(
            key: const Key('receipt-gallery'),
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(t.chooseFromGallery),
            onTap: () => Navigator.pop(context, ReceiptSource.gallery),
          ),
        ],
      ),
    ),
  );
}

/// Shows what was found on the receipt, so the user can correct it before it
/// goes into the form. Returns the confirmed values, or null if closed.
Future<ReceiptFields?> showReceiptConfirmSheet(BuildContext context, ReceiptFields found) =>
    showModalBottomSheet<ReceiptFields>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ConfirmSheet(found: found),
    );

class _ConfirmSheet extends StatefulWidget {
  const _ConfirmSheet({required this.found});

  final ReceiptFields found;

  @override
  State<_ConfirmSheet> createState() => _ConfirmSheetState();
}

class _ConfirmSheetState extends State<_ConfirmSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController(text: _amountText(widget.found.total));
  late final _merchant = TextEditingController(text: widget.found.merchant ?? '');
  late DateTime? _date = widget.found.date;

  static String _amountText(double? v) =>
      v == null ? '' : v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2);

  @override
  void dispose() {
    _amount.dispose();
    _merchant.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day, 12));
    }
  }

  void _use() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final merchant = _merchant.text.trim();
    Navigator.pop(
      context,
      ReceiptFields(
        total: double.parse(_amount.text.trim()),
        date: _date,
        merchant: merchant.isEmpty ? null : merchant,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.receiptConfirmTitle,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                widget.found.total == null ? t.receiptNoAmount : t.receiptCheckHint,
                style: TextStyle(
                  color: widget.found.total == null
                      ? Theme.of(context).colorScheme.error
                      : AppColors.grey,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('receipt-amount'),
                controller: _amount,
                autofocus: widget.found.total == null,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: Validators.amount,
                decoration: InputDecoration(
                  labelText: t.amountEgp,
                  prefixIcon: const Icon(Icons.payments_outlined),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('receipt-merchant'),
                controller: _merchant,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: t.merchantOptional,
                  prefixIcon: const Icon(Icons.storefront_outlined),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(
                  _date == null
                      ? t.dateLabel
                      : MaterialLocalizations.of(context).formatMediumDate(_date!),
                ),
              ),
              const SizedBox(height: 20),
              PrimaryButton(key: const Key('receipt-use'), label: t.useDetails, onPressed: _use),
            ],
          ),
        ),
      ),
    );
  }
}
