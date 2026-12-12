import 'package:fintrack/features/receipts/logic/receipt_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 11, 15);

  ReceiptFields parse(String text) => parseReceipt(text, now: now);

  test('supermarket receipt: total, not subtotal, tax or cash', () {
    final r = parse('''
CARREFOUR MAADI
Tel: 19999
Date: 05/12/2026 14:35
Milk 1L            32.50
Bread               8.00
Cheese            120.00
Subtotal          160.50
VAT 14%            22.47
TOTAL             182.97
Cash              200.00
Change             17.03
''');
    expect(r.total, 182.97);
    expect(r.date, DateTime(2026, 12, 5, 12));
    expect(r.merchant, 'CARREFOUR MAADI');
  });

  test('the amount on the line after "Total"', () {
    expect(parse('Shop\nTotal\n45.00\n').total, 45);
  });

  test('thousands separators and European decimals', () {
    expect(parse('Total 1,250.50').total, 1250.5);
    expect(parse('Total 1.250,50').total, 1250.5);
    expect(parse('Total 1,250').total, 1250);
    expect(parse('Total 99,5').total, 99.5);
  });

  test('Arabic digits and words', () {
    final r = parse('''
سوبر ماركت الأمل
التاريخ: ٠٣/١٢/٢٠٢٦
الإجمالي ٢٣٥٫٥٠
''');
    expect(r.total, 235.5);
    expect(r.date, DateTime(2026, 12, 3, 12));
    expect(r.merchant, 'سوبر ماركت الأمل');
  });

  test('without a "total" line, the largest amount with decimals wins', () {
    expect(parse('Cafe\nLatte 55.00\nCake 70.00\nCash 100.00').total, 70);
  });

  test('phone numbers, barcodes and quantities are not totals', () {
    expect(parse('Shop\nTel 01012345678\n2 x Pen\nbarcode 6221234567890').total, isNull);
  });

  test('no amount at all', () {
    final r = parse('Some shop\nThank you');
    expect(r.total, isNull);
  });

  test('sizes stuck to letters are not prices (12OZ read as 120Z)', () {
    expect(parse('Shop\nDARK ROAST COFFEE 120Z \$7.99\nTOTAL \$7.99').total, 7.99);
    expect(parse('Shop\nTOTAL\nDARK ROAST COFFEE 120Z\n\$7.99').total, 7.99);
  });

  test('the line after "Total" counts only when it is just a price', () {
    expect(parse('Shop\nTotal\nEGP 45.00').total, 45);
    expect(parse('Shop\nTotal\nBread 3\nMilk 20.00').total, 20);
  });

  test('a real phone scan: labels and prices come as two blocks, out of order', () {
    // Text read by ML Kit from a photographed receipt, as printed in the log.
    final r = parse('''
METRO FRESH MARKET
STORE #042 - (555) 019-2841
4820 ELM STREET, SPRINGFIELD
10/14/2026 05:42 PM REG 03 OP 104
ORGANIC BANANAS 1.42 LB @ 0.69/LB
WHOLE MILK 1 GAL
Sourdough Bread
FRESH STRAWBERRIES 1 LB
FREE RANGE EGGS LARGE 1 DOZ
GROUND TURKEY 1.25 LB
CRISP HONEYCRISP APPLES
ROASTED SALTED ALMONDS 100Z
TOTAL
DARK ROAST COFFEE 120Z
SHREDDED CHEDDAR 80Z
SUBTOTAL
TAX 6.5%
DEBIT CARD
ACCOUNT: ************4821
AUTH CODE: 094821
ITEMS SOLD: 10
\$0.98
CUSTOMER COPY
\$3.89
\$4.25
\$3.99
\$4.49
\$5.75
\$3.20
\$4.99
\$7.99
\$2.99
\$32.53
\$2.11
\$34.64
\$34.64
THANK YOU FOR SHOPPING AT METRO FRESH!
SAVE YOUR RECEIPT FOR RETURNS WITHIN 30 DAYS
''');
    expect(r.total, 34.64);
    expect(r.date, DateTime(2026, 10, 14, 12));
    expect(r.merchant, 'METRO FRESH MARKET');
  });

  group('dates', () {
    test('day first, month names and year first', () {
      expect(parse('12/11/2026').date, DateTime(2026, 11, 12, 12));
      expect(parse('25-11-26').date, DateTime(2026, 11, 25, 12));
      expect(parse('2026-10-03').date, DateTime(2026, 10, 3, 12));
      expect(parse('3 Oct 2026').date, DateTime(2026, 10, 3, 12));
      expect(parse('Oct 3, 2026').date, DateTime(2026, 10, 3, 12));
    });

    test('a month-first date is recognised when the day is over 12', () {
      expect(parse('11/25/2026').date, DateTime(2026, 11, 25, 12));
    });

    test('future and impossible dates are ignored', () {
      expect(parse('20/12/2026').date, isNull);
      expect(parse('31/02/2026').date, isNull);
      expect(parse('20/12/2026 and 01/12/2026').date, DateTime(2026, 12, 1, 12));
    });

    test('the date numbers are not read as amounts', () {
      expect(parse('Pen 12.50\n05/12/2026').total, 12.5);
    });
  });

  group('shop name', () {
    test('skips the receipt title, phone and date lines', () {
      final r = parse('RECEIPT\nTel 19999\n05/12/2026\nKoshary El Tahrir\nTotal 40.00');
      expect(r.merchant, 'Koshary El Tahrir');
    });

    test('is null when no line reads like a name', () {
      expect(parse('12345\n6.50').merchant, isNull);
    });
  });

  test('empty text finds nothing', () {
    expect(parse('').isEmpty, isTrue);
    expect(parse('   \n  ').isEmpty, isTrue);
  });
}
