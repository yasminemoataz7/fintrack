import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The text keys of an ARB file, without the `@key` descriptions.
Set<String> keysOf(String path) =>
    (jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>)
        .keys
        .where((k) => !k.startsWith('@'))
        .toSet();

void main() {
  test('English and Arabic have exactly the same keys', () {
    final en = keysOf('lib/l10n/app_en.arb');
    final ar = keysOf('lib/l10n/app_ar.arb');
    expect(en, isNotEmpty);

    final missingInArabic = en.difference(ar).toList()..sort();
    final missingInEnglish = ar.difference(en).toList()..sort();
    expect(missingInArabic, isEmpty, reason: 'Missing in app_ar.arb: $missingInArabic');
    expect(missingInEnglish, isEmpty, reason: 'Missing in app_en.arb: $missingInEnglish');
  });
}
