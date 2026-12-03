/// Shared input validators (M2 owns and extends these; everyone reuses them).
/// Each returns null when valid, or an error key/message when invalid.
class Validators {
  Validators._();

  static final _amountPattern = RegExp(r'^\d+(\.\d{1,2})?$');

  /// Amount > 0 with at most 2 decimals.
  static String? amount(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter an amount';
    if (!_amountPattern.hasMatch(v)) return 'Use a number with up to 2 decimals';
    if (double.parse(v) <= 0) return 'Amount must be more than 0';
    return null;
  }

  static final _egPhone = RegExp(r'^0?1[0125]\d{8}$');
  static final _spaces = RegExp(r'[\s-]');

  /// Egyptian mobile number typed after +20, e.g. 1012345678 or 01012345678.
  /// Optional unless [required] is true.
  static String? egyptianPhone(String? value, {bool required = false}) {
    final v = (value ?? '').replaceAll(_spaces, '');
    if (v.isEmpty) return required ? 'Enter your phone number' : null;
    if (!_egPhone.hasMatch(v)) return 'Enter a valid Egyptian mobile number';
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
    if (!_amountPattern.hasMatch(v)) return 'Use a number with up to 2 decimals';
    return null;
  }

  static String? required(String? value, {String field = 'This field'}) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your email';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
      return 'Enter a valid email';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    return null;
  }

  /// Expense date must not be in the future.
  static String? notInFuture(DateTime? date) {
    if (date == null) return 'Pick a date';
    if (date.isAfter(DateTime.now())) return 'Date cannot be in the future';
    return null;
  }
}
