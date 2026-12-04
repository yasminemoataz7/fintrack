// Text clean-up shared by keyword rules and (week 6) the Naive Bayes model.

final _tashkeel = RegExp(r'[ً-ْـ]'); // Arabic diacritics + tatweel
final _alef = RegExp('[أإآ]');
final _notWord = RegExp(r'[^\p{L}\p{N}&]+', unicode: true);
final _spaces = RegExp(r'\s+');
const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

/// Lower-case, unify Arabic letter variants (أ/إ/آ→ا, ة→ه, ى→ي), remove
/// diacritics and punctuation, and collapse spaces.
/// "Uber  to CAMPUS!" → "uber to campus", "الكُشري" → "الكشري".
String normalizeText(String input) {
  var s = input.toLowerCase().replaceAll(_tashkeel, '');
  s = s.replaceAll(_alef, 'ا').replaceAll('ة', 'ه').replaceAll('ى', 'ي');
  for (var i = 0; i < _arabicDigits.length; i++) {
    s = s.replaceAll(_arabicDigits[i], '$i');
  }
  return s.replaceAll(_notWord, ' ').trim().replaceAll(_spaces, ' ');
}

/// Words of an already-normalized text.
List<String> tokenize(String normalized) =>
    normalized.isEmpty ? const [] : normalized.split(' ');

/// Removes common Arabic prefixes: و, ال, بال, فال, كال, لل.
/// "والمترو" → "مترو", "بالكارت" → "كارت".
String arabicStem(String token) {
  var t = token;
  if (t.length > 3 && t.startsWith('و')) t = t.substring(1);
  for (final prefix in const ['بال', 'فال', 'كال', 'لل', 'ال']) {
    if (t.length > prefix.length + 1 && t.startsWith(prefix)) {
      return t.substring(prefix.length);
    }
  }
  return t;
}
