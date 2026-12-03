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
