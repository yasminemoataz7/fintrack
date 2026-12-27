import 'dart:ui' show Locale;

import '../../l10n/app_localizations.dart';

/// Shared input validators (M2 owns and extends these; everyone reuses them).
/// Each returns null when valid, or a message in the app's language when invalid.
class Validators {
  Validators._();

  /// Language of the messages. The app sets it whenever its language changes.
  static AppLocalizations l10n = lookupAppLocalizations(const Locale('en'));

  static final _amountPattern = RegExp(r'^\d+(\.\d{1,2})?$');

  /// Amount > 0 with at most 2 decimals.
  static String? amount(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return l10n.errAmountEmpty;
    if (!_amountPattern.hasMatch(v)) return l10n.errAmountFormat;
    if (double.parse(v) <= 0) return l10n.errAmountZero;
    return null;
  }

  static final _egPhone = RegExp(r'^0?1[0125]\d{8}$');
  static final _spaces = RegExp(r'[\s-]');

  /// Egyptian mobile number typed after +20, e.g. 1012345678 or 01012345678.
  /// Optional unless [required] is true.
  static String? egyptianPhone(String? value, {bool required = false}) {
    final v = (value ?? '').replaceAll(_spaces, '');
    if (v.isEmpty) return required ? l10n.errPhoneEmpty : null;
    if (!_egPhone.hasMatch(v)) return l10n.errPhoneInvalid;
    return null;
  }

  /// 01012345678 → +201012345678
  static String toEgyptE164(String value) {
    final v = value.replaceAll(_spaces, '');
    return '+20${v.startsWith('0') ? v.substring(1) : v}';
  }

  /// Amount >= 0 with at most 2 decimals; empty counts as 0.
  static String? nonNegativeAmount(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    if (!_amountPattern.hasMatch(v)) return l10n.errAmountFormat;
    return null;
  }

  static String? required(String? value, {String? field}) {
    if (value == null || value.trim().isEmpty) return field == null ? l10n.fieldRequired : l10n.errRequired(field);
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return l10n.errEmailEmpty;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
      return l10n.invalidEmail;
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.length < 8) {
      return l10n.errPasswordShort;
    }
    return null;
  }

  /// Expense date must not be in the future.
  static String? notInFuture(DateTime? date) {
    if (date == null) return l10n.errDateEmpty;
    if (date.isAfter(DateTime.now())) return l10n.errDateFuture;
    return null;
  }
}
