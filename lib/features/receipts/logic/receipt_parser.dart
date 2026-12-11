/// Finds the total, date and shop name in the text of a receipt.
///
/// Plain Dart: no plugin, so every rule here is covered by unit tests.
/// The text can come from any OCR engine; lines are split on new lines.
library;

/// What was found. Anything not found is null; the user fills it in.
class ReceiptFields {
  const ReceiptFields({this.total, this.date, this.merchant});

  final double? total;

  /// The day on the receipt (at midday).
  final DateTime? date;
  final String? merchant;

  bool get isEmpty => total == null && date == null && merchant == null;
}

ReceiptFields parseReceipt(String text, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final lines = text
      .split(RegExp(r'\r?\n'))
      .map(_asciiDigits)
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
  return ReceiptFields(
    total: _findTotal(lines),
    date: _findDate(lines.join('\n'), today),
    merchant: _findMerchant(lines),
  );
}

// ── digits ──────────────────────────────────────────────────────────────────

const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';
const _persianDigits = '۰۱۲۳۴۵۶۷۸۹';

/// Arabic-Indic digits and separators → 0-9 . ,
String _asciiDigits(String s) {
  final out = StringBuffer();
  for (final c in s.split('')) {
    var i = _arabicDigits.indexOf(c);
    if (i < 0) i = _persianDigits.indexOf(c);
    out.write(
      i >= 0
          ? '$i'
          : c == '٫'
              ? '.'
              : c == '٬'
                  ? ','
                  : c,
    );
  }
  return out.toString();
}

// ── dates ───────────────────────────────────────────────────────────────────

const _months = 'jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec';

final _dmy = RegExp(r'(?<!\d)(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{4}|\d{2})(?!\d)');
final _ymd = RegExp(r'(?<!\d)(\d{4})[/\-.](\d{1,2})[/\-.](\d{1,2})(?!\d)');
final _dMonY = RegExp(
  '(?<!\\d)(\\d{1,2})(?:st|nd|rd|th)?[\\s\\-]+($_months)[a-z]*\\.?,?[\\s\\-]+(\\d{4}|\\d{2})(?!\\d)',
  caseSensitive: false,
);
final _monDY = RegExp(
  '($_months)[a-z]*\\.?\\s+(\\d{1,2})(?:st|nd|rd|th)?,?\\s+(\\d{4})(?!\\d)',
  caseSensitive: false,
);
final _time = RegExp(r'\d{1,2}:\d{2}(:\d{2})?');

/// All the date-like pieces of [s] replaced by spaces, so their numbers are
/// not mistaken for amounts.
String _withoutDates(String s) => s
    .replaceAll(_ymd, ' ')
    .replaceAll(_dmy, ' ')
    .replaceAll(_dMonY, ' ')
    .replaceAll(_monDY, ' ')
    .replaceAll(_time, ' ');

int _month(String name) => _months.split('|').indexOf(name.toLowerCase().substring(0, 3)) + 1;

DateTime? _validDate(int y, int m, int d, DateTime today) {
  if (y < 100) y += 2000;
  if (m < 1 || m > 12 || d < 1 || y < 2000) return null;
  if (d > DateTime(y, m + 1, 0).day) return null;
  final date = DateTime(y, m, d, 12);
  // A receipt cannot be from the future.
  return date.isAfter(DateTime(today.year, today.month, today.day, 23, 59)) ? null : date;
}

DateTime? _findDate(String text, DateTime today) {
  final found = <(int, DateTime?)>[];
  for (final m in _ymd.allMatches(text)) {
    found.add((m.start, _validDate(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!), today)));
  }
  for (final m in _dmy.allMatches(text)) {
    // Day first, as in Egypt. Only when the day cannot be a month is it swapped.
    var a = int.parse(m[1]!);
    var b = int.parse(m[2]!);
    if (a <= 12 && b > 12) (a, b) = (b, a);
    found.add((m.start, _validDate(int.parse(m[3]!), b, a, today)));
  }
  for (final m in _dMonY.allMatches(text)) {
    found.add((m.start, _validDate(int.parse(m[3]!), _month(m[2]!), int.parse(m[1]!), today)));
  }
  for (final m in _monDY.allMatches(text)) {
    found.add((m.start, _validDate(int.parse(m[3]!), _month(m[1]!), int.parse(m[2]!), today)));
  }
  found.sort((a, b) => a.$1.compareTo(b.$1));
  for (final (_, date) in found) {
    if (date != null) return date;
  }
  return null;
}

// ── amounts ─────────────────────────────────────────────────────────────────

typedef _Amount = ({double value, bool hasDecimals});

final _token = RegExp(r'\d[\d.,]*\d|\d');

/// "1,250.50", "1.250,50", "250,5" and "250" → a number; null if it is not one.
_Amount? _parseToken(String tok) {
  final digits = tok.replaceAll(RegExp(r'[.,]'), '');
  if (digits.length > 8) return null; // phone numbers, barcodes
  final sep = tok.lastIndexOf(RegExp(r'[.,]'));
  if (sep < 0) return (value: double.parse(tok), hasDecimals: false);
  final after = tok.length - sep - 1;
  if (after == 3) return (value: double.parse(digits), hasDecimals: false); // 1,250
  if (after > 3) return null;
  final whole = tok.substring(0, sep).replaceAll(RegExp(r'[.,]'), '');
  return (value: double.parse('$whole.${tok.substring(sep + 1)}'), hasDecimals: true);
}

final _anyLetter = RegExp(r'\p{L}', unicode: true);

/// The amounts on [line], left to right, ignoring dates and times. A number
/// stuck to letters is a size, not a price: "12OZ", "120Z", "500G".
List<_Amount> _amounts(String line) {
  final clean = _withoutDates(line);
  return [
    for (final m in _token.allMatches(clean))
      if (m.end >= clean.length || !_anyLetter.hasMatch(clean[m.end]))
        if (_parseToken(m[0]!) case final a?)
          if (a.value > 0 && a.value < 1000000) a,
  ];
}

final _currencyWord = RegExp(r'egp|l\.?e\.?|ج\.?م\.?|جنيه', caseSensitive: false);

/// The amounts on [line], but only when the line is nothing else than a price,
/// like "\$34.64" or "EGP 34.64". Used for the line after a "Total" label.
List<_Amount> _priceOnly(String line) {
  final rest = line.replaceAll(_currencyWord, '');
  return _anyLetter.hasMatch(rest) ? const [] : _amounts(rest);
}

final _totalWord = RegExp(
  r'\b(grand\s*total|total|amount\s*due|balance\s*due|net\s*total|net\s*amount|amount\s*payable|to\s*pay)\b'
  r'|إجمالي|اجمالي|الاجمالي|الإجمالي|المجموع|الصافي|المطلوب|المستحق',
  caseSensitive: false,
);
final _notTotal = RegExp(
  r'sub\s*-?\s*total|\bvat\b|\btax\b|\btip\b|change|tendered|discount|saving|points'
  r'|ضريب|الباقي|الفكة|خصم|المتبقي|قبل',
  caseSensitive: false,
);
final _payment = RegExp(r'\bcash\b|\bvisa\b|\bcard\b|\bpaid\b|نقد|مدفوع|فيزا', caseSensitive: false);

double? _findTotal(List<String> lines) {
  // 1. Lines that say "total": the amount on the line, or on the next line.
  final labelled = <_Amount>[];
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (!_totalWord.hasMatch(line) || _notTotal.hasMatch(line)) continue;
    var amounts = _amounts(line);
    if (amounts.isEmpty && i + 1 < lines.length) amounts = _priceOnly(lines[i + 1]);
    if (amounts.isNotEmpty) labelled.add(amounts.last);
  }
  if (labelled.isNotEmpty) {
    final withDecimals = labelled.where((a) => a.hasDecimals).toList();
    return _largest(withDecimals.isNotEmpty ? withDecimals : labelled);
  }

  // 2. No "total" line: the largest amount written with decimals, apart from
  //    payment and tax lines.
  final all = <_Amount>[
    for (final line in lines)
      if (!_notTotal.hasMatch(line) && !_payment.hasMatch(line))
        ..._amounts(line).where((a) => a.hasDecimals),
  ];
  return all.isEmpty ? null : _largest(all);
}

double _largest(List<_Amount> amounts) =>
    amounts.map((a) => a.value).reduce((a, b) => a > b ? a : b);

// ── shop name ───────────────────────────────────────────────────────────────

final _letter = RegExp(r'\p{L}', unicode: true);
final _digit = RegExp(r'\d');
final _notAName = RegExp(
  r'receipt|invoice|\btax\b|\bvat\b|cashier|\btel\b|phone|mobile|\bdate\b|\btime\b|www|http|@|welcome|thank|total'
  r'|فاتورة|ايصال|إيصال|كاشير|تليفون|هاتف|رقم|ضريبة|شكرا|شكراً|أهلا|اهلا',
  caseSensitive: false,
);

/// The first of the top lines that reads like a name.
String? _findMerchant(List<String> lines) {
  for (final line in lines.take(8)) {
    final letters = _letter.allMatches(line).length;
    final digits = _digit.allMatches(line).length;
    if (letters < 3 || digits / line.length > 0.3 || line.length > 50) continue;
    if (_notAName.hasMatch(line)) continue;
    final name = line
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'^[\-*#=_.:\s]+|[\-*#=_.:\s]+$'), '');
    if (name.isNotEmpty) return name;
  }
  return null;
}
