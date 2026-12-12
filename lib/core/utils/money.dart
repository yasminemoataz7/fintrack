import 'package:intl/intl.dart';

/// Formats an amount in EGP for the current locale, e.g. "EGP 1,250.50"
/// in English or "‏١٬٢٥٠٫٥٠ ج.م.‏" in Arabic.
String formatEgp(num amount, {String? locale}) {
  final f = NumberFormat.currency(
    locale: locale,
    name: 'EGP',
    symbol: locale != null && locale.startsWith('ar') ? 'ج.م.' : 'EGP ',
    decimalDigits: 2,
  );
  return f.format(amount);
}

/// Rounds to 2 decimals (piastres) so repeated +/- on balances never drifts,
/// e.g. 0.1 + 0.2 → 0.3, not 0.30000000000000004.
double roundMoney(num value) => (value * 100).roundToDouble() / 100;
