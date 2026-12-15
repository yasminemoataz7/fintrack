import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/export/report_csv_builder.dart';
import 'package:fintrack/features/reports/export/report_export_data.dart';
import 'package:fintrack/features/reports/logic/analytics_service.dart';
import 'package:fintrack/features/reports/ui/widgets/export_report_button.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

final november = DateTime(2026, 11);

AppTransaction tx(
  String id,
  EntryType type,
  double amount,
  DateTime date, {
  String? categoryId = 'c-food',
  String walletId = 'w-cash',
  String? note,
}) =>
    AppTransaction(
      id: id,
      walletId: walletId,
      type: type,
      amount: amount,
      occurredAt: date,
      categoryId: categoryId,
      note: note,
    );

final sample = [
  tx('inc', EntryType.income, 4500, DateTime(2026, 11, 1, 9),
      categoryId: 'c-allowance', walletId: 'w-bank'),
  tx('rent', EntryType.expense, 1500, DateTime(2026, 11, 2, 10),
      categoryId: 'c-rent', walletId: 'w-bank'),
  tx('food-1', EntryType.expense, 120.25, DateTime(2026, 11, 3, 12),
      note: 'secret note'),
  tx('odd', EntryType.expense, 0.1, DateTime(2026, 11, 4, 12),
      categoryId: 'c-odd', walletId: 'w-odd'),
  tx('oct', EntryType.expense, 999, DateTime(2026, 10, 31, 23, 59)),
];

const categories = {
  'c-allowance': Category(
    id: 'c-allowance',
    name: 'Allowance',
    type: EntryType.income,
    icon: 'account_balance_wallet',
  ),
  'c-rent': Category(
    id: 'c-rent',
    name: 'Rent',
    type: EntryType.expense,
    icon: 'home',
  ),
  'c-food': Category(
    id: 'c-food',
    name: 'أكل وشرب',
    type: EntryType.expense,
    icon: 'restaurant',
  ),
  'c-odd': Category(
    id: 'c-odd',
    name: '=HYPERLINK("http://x", "Food, \nDrinks")',
    type: EntryType.expense,
    icon: 'restaurant',
  ),
};

ReportExportData exportData(List<AppTransaction> transactions) {
  final report = const AnalyticsService()
      .buildMonthlyReport(month: november, transactions: transactions);
  return ReportExportData.from(
    report: report,
    transactions: transactions,
    generatedAt: DateTime(2026, 12, 15, 9, 30),
  );
}

Future<String> csvFor(String code, List<AppTransaction> transactions) async {
  final data = exportData(transactions);
  final t = await AppLocalizations.delegate.load(Locale(code));
  final labels = reportPdfLabels(
    t: t,
    locale: code,
    isRtl: code == 'ar',
    data: data,
    categories: categories,
    walletNames: const {'w-cash': 'Cash', 'w-bank': 'CIB Card', 'w-odd': '@me'},
  );
  return buildReportCsv(data: data, labels: labels);
}

/// A small RFC 4180 reader, to check the file parses back exactly.
List<List<String>> parseCsv(String text) {
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (quoted) {
      if (c == '"' && i + 1 < text.length && text[i + 1] == '"') {
        cell.write('"');
        i++;
      } else if (c == '"') {
        quoted = false;
      } else {
        cell.write(c);
      }
    } else if (c == '"') {
      quoted = true;
    } else if (c == ',') {
      row.add(cell.toString());
      cell.clear();
    } else if (c == '\r' && i + 1 < text.length && text[i + 1] == '\n') {
      row.add(cell.toString());
      cell.clear();
      rows.add(row);
      row = <String>[];
      i++;
    } else {
      cell.write(c);
    }
  }
  return rows;
}

List<String> rowAfter(List<List<String>> rows, String first, {int skip = 1}) =>
    rows[rows.lastIndexWhere((r) => r.first == first) + skip];

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting();
  });

  group('csv helpers', () {
    test('money keeps exact piasters with a dot', () {
      expect(csvMoney(150050), '1500.50');
      expect(csvMoney(-12025), '-120.25');
      expect(csvMoney(10), '0.10');
      expect(csvMoney(0), '0.00');
    });

    test('dates are YYYY-MM-DD', () {
      expect(csvDate(DateTime(2026, 3, 7, 23, 59)), '2026-03-07');
    });

    test('quotes commas, quotes and line breaks', () {
      expect(csvField('plain'), 'plain');
      expect(csvField('a,b'), '"a,b"');
      expect(csvField('say "hi"'), '"say ""hi"""');
      expect(csvField('two\nlines'), '"two\nlines"');
      expect(csvField(' padded'), '" padded"');
    });

    test('stops text from running as a spreadsheet formula', () {
      expect(csvField('=1+1'), "'=1+1");
      expect(csvField('+20'), "'+20");
      expect(csvField('-cmd'), "'-cmd");
      expect(csvField('@me'), "'@me");
      expect(csvField('\tTab'), "'\tTab");
      expect(csvField('-120.25', text: false), '-120.25');
    });
  });

  group('buildReportCsv', () {
    test('English: sections, exact numbers and every transaction', () async {
      final text = await csvFor('en', sample);
      final rows = parseCsv(text);

      expect(text, endsWith('\r\n'));
      expect(rows.first, ['FinTrack', 'Monthly report', 'November 2026']);
      expect(rows[1], ['Created on Dec 15, 2026 09:30']);
      expect(rowAfter(rows, 'Summary', skip: 0), ['Summary', 'Amount (EGP)']);
      expect(rowAfter(rows, 'Total income', skip: 0)[1], '4500.00');
      expect(rowAfter(rows, 'Total expenses', skip: 0)[1], '1620.35');
      expect(rowAfter(rows, 'Net income', skip: 0)[1], '2879.65');
      expect(rowAfter(rows, 'Savings rate (%)', skip: 0)[1], '64.0');

      final header = rowAfter(rows, 'Transactions');
      expect(header, ['Date', 'Type', 'Category', 'Wallet', 'Amount (EGP)']);
      final start = rows.indexOf(header) + 1;
      final transactions = rows.sublist(start);
      expect(transactions, hasLength(4));
      expect(transactions.first, [
        '2026-11-01',
        'Income',
        'Allowance',
        'CIB Card',
        '4500.00',
      ]);
      expect(transactions[2], [
        '2026-11-03',
        'Expense',
        'أكل وشرب',
        'Cash',
        '-120.25',
      ]);

      // The signed amounts add up to the net.
      final sum = transactions
          .map((r) => (double.parse(r[4]) * 100).round())
          .reduce((a, b) => a + b);
      expect(sum, 287965);
    });

    test('leaves out notes and other months', () async {
      final text = await csvFor('en', sample);

      expect(text, isNot(contains('secret note')));
      expect(text, isNot(contains('999')));
    });

    test('user text with commas, quotes and formulas parses back safely',
        () async {
      final rows = parseCsv(await csvFor('en', sample));
      final odd = rows.firstWhere((r) => r.first == '2026-11-04');

      expect(odd[2], '\'=HYPERLINK("http://x", "Food, \nDrinks")');
      expect(odd[3], "'@me");
      expect(odd[4], '-0.10');
    });

    test('Arabic labels, numbers still machine-readable', () async {
      final rows = parseCsv(await csvFor('ar', sample));

      expect(rows.first[1], 'التقرير الشهري');
      final header = rowAfter(rows, 'المعاملات');
      expect(header.last, 'المبلغ (EGP)');
      final last = rows.last;
      expect(last.first, '2026-11-04');
      expect(last.last, '-0.10');
    });

    test('a month with no expenses says so', () async {
      final rows = parseCsv(await csvFor('en', [sample.first]));

      expect(rowAfter(rows, 'Spending breakdown').single,
          'No expenses this month');
      expect(rowAfter(rows, 'Highest spending category', skip: 0)[1], '');
    });
  });
}
