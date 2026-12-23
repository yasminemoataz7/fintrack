import 'package:fintrack/core/utils/arabic_digits.dart';
import 'package:fintrack/core/utils/money.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Arabic dates and amounts use the same digits', () async {
    useSameDigitsInArabicDates();
    final m = await GlobalMaterialLocalizations.delegate.load(const Locale('ar'));
    final date = m.formatShortDate(DateTime(2026, 12, 23));
    expect(date, contains('2026'));
    expect(date, isNot(matches('[٠-٩]')));
    expect(formatEgp(2900, locale: 'ar'), contains('2,900.00'));
  });
}
