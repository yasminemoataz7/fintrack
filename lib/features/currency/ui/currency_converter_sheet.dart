import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/validation/validators.dart';
import '../../../l10n/app_localizations.dart';
import '../data/exchange_rate_service.dart';
import '../logic/currency_providers.dart';

/// Lets the user type an amount in another currency. Returns the amount in
/// Egyptian pounds, or null if the sheet was closed.
Future<double?> showCurrencyConverter(BuildContext context) => showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _ConverterSheet(),
    );

class _ConverterSheet extends ConsumerStatefulWidget {
  const _ConverterSheet();

  @override
  ConsumerState<_ConverterSheet> createState() => _ConverterSheetState();
}

class _ConverterSheetState extends ConsumerState<_ConverterSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();

  String _currency = convertibleCurrencies.first;
  bool _loading = false;
  RateProblem? _problem;
  ExchangeRate? _rate;
  double? _result;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  /// Drops an old result, so it never belongs to a changed input.
  void _clear() => setState(() {
        _problem = null;
        _rate = null;
        _result = null;
      });

  Future<void> _convert() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = double.parse(_amount.text.trim());
    final currency = _currency;
    _clear();
    setState(() => _loading = true);
    try {
      final rate = await ref.read(exchangeRateServiceProvider).rateToEgp(currency);
      // Ignore an answer for an input the user has changed since.
      if (!mounted || currency != _currency || amount != double.tryParse(_amount.text.trim())) return;
      setState(() {
        _rate = rate;
        _result = roundMoney(amount * rate.egpPerUnit);
      });
    } on RateException catch (e) {
      if (mounted) setState(() => _problem = e.problem);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final result = _result;
    final rate = _rate;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(t.convertCurrency, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: const Key('convert-currency'),
                initialValue: _currency,
                decoration: InputDecoration(labelText: t.currency),
                items: [
                  for (final c in convertibleCurrencies)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (v) {
                  _currency = v ?? _currency;
                  _clear();
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('convert-amount'),
                controller: _amount,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: Validators.amount,
                onChanged: (_) => _clear(),
                onFieldSubmitted: (_) => _convert(),
                decoration: InputDecoration(labelText: t.foreignAmount),
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('convert-run'),
                onPressed: _loading ? null : _convert,
                child: _loading
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(t.convert),
              ),
              if (_problem != null) ...[
                const SizedBox(height: 12),
                Text(
                  _problem == RateProblem.noConnection ? t.rateNoConnection : t.rateBadAnswer,
                  key: const Key('convert-error'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (result != null && rate != null) ...[
                const SizedBox(height: 16),
                Text(
                  formatEgp(result, locale: locale),
                  key: const Key('convert-result'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                ),
                Text(
                  t.rateUpdated(MaterialLocalizations.of(context).formatMediumDate(rate.updatedAt.toLocal())),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.grey, fontSize: 13),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  key: const Key('convert-use'),
                  onPressed: () => Navigator.pop(context, result),
                  child: Text(t.useAmount),
                ),
              ],
              const SizedBox(height: 12),
              const Text(
                'Rates by ExchangeRate-API (exchangerate-api.com)',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.grey, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
