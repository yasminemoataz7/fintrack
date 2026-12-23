import 'package:intl/intl.dart';

/// Amounts in Arabic are written with 0-9 (see formatEgp), but dates default
/// to ٠-٩. Makes dates use 0-9 too, so a screen never mixes both. Call before
/// the first frame: Flutter keeps the date formats it creates.
void useSameDigitsInArabicDates() => DateFormat.useNativeDigitsByDefaultFor('ar', false);
