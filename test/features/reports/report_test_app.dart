import 'dart:async';

import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/theme/app_theme.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/logic/report_providers.dart';
import 'package:fintrack/features/reports/ui/reports_screen.dart';
import 'package:fintrack/features/transactions/data/mock_transaction_repository.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'package:fintrack/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime.now();

final currentMonth = DateTime(now.year, now.month);

final previousMonth = DateTime(now.year, now.month - 1);

final emptyMonth = DateTime(now.year, now.month - 2);

AppTransaction testTransaction({
  required String id,
  required EntryType type,
  required double amount,
  required DateTime date,
  String? categoryId,
}) {
  return AppTransaction(
    id: id,
    walletId: 'test-wallet',
    type: type,
    amount: amount,
    occurredAt: date,
    categoryId: categoryId,
  );
}

final reportTestTransactions = <AppTransaction>[
  testTransaction(
    id: 'income-1',
    type: EntryType.income,
    amount: 500,
    date: currentMonth,
    categoryId: 'c-tutoring',
  ),
  testTransaction(
    id: 'expense-1',
    type: EntryType.expense,
    amount: 320,
    date: currentMonth,
    categoryId: 'c-groceries',
  ),
  testTransaction(
    id: 'expense-2',
    type: EntryType.expense,
    amount: 150,
    date: currentMonth,
    categoryId: 'c-mobile',
  ),
  testTransaction(
    id: 'expense-3',
    type: EntryType.expense,
    amount: 120,
    date: currentMonth,
    categoryId: 'c-education',
  ),
  testTransaction(
    id: 'expense-4',
    type: EntryType.expense,
    amount: 95,
    date: currentMonth,
    categoryId: 'c-food',
  ),
  testTransaction(
    id: 'expense-5',
    type: EntryType.expense,
    amount: 60,
    date: currentMonth,
    categoryId: 'c-transport',
  ),
  testTransaction(
    id: 'previous-income',
    type: EntryType.income,
    amount: 3000,
    date: previousMonth,
    categoryId: 'c-tutoring',
  ),
  testTransaction(
    id: 'previous-expense',
    type: EntryType.expense,
    amount: 2085,
    date: previousMonth,
    categoryId: 'c-groceries',
  ),
];

const reportTestCategories = <String, Category>{
  'c-groceries': Category(
    id: 'c-groceries',
    name: 'Groceries',
    type: EntryType.expense,
    icon: 'local_grocery_store',
  ),
  'c-mobile': Category(
    id: 'c-mobile',
    name: 'Mobile & Internet',
    type: EntryType.expense,
    icon: 'phone_android',
  ),
  'c-education': Category(
    id: 'c-education',
    name: 'Education',
    type: EntryType.expense,
    icon: 'school',
  ),
  'c-food': Category(
    id: 'c-food',
    name: 'Food & Drinks',
    type: EntryType.expense,
    icon: 'restaurant',
  ),
  'c-transport': Category(
    id: 'c-transport',
    name: 'Transport',
    type: EntryType.expense,
    icon: 'directions_bus',
  ),
};

class ReportTestRepository extends MockTransactionRepository {
  ReportTestRepository({
    List<AppTransaction>? transactions,
  }) : transactions = List.of(
          transactions ?? reportTestTransactions,
        );

  final List<AppTransaction> transactions;

  @override
  Stream<List<AppTransaction>> watchByMonth(DateTime month) {
    final items = transactions.where((transaction) {
      final date = transaction.occurredAt;

      return date.year == month.year && date.month == month.month;
    }).toList();

    return Stream.value(items);
  }
}

class FlakyReportRepository extends ReportTestRepository {
  int watches = 0;

  final Map<DateTime, int> watchesByMonth = {};

  int watchesForMonth(DateTime month) {
    final normalized = DateTime(month.year, month.month);

    return watchesByMonth[normalized] ?? 0;
  }

  @override
  Stream<List<AppTransaction>> watchByMonth(DateTime month) {
    watches++;

    final normalized = DateTime(month.year, month.month);

    watchesByMonth[normalized] = (watchesByMonth[normalized] ?? 0) + 1;

    if (watches == 1) {
      return Stream.error(
        Exception('Test loading failure'),
      );
    }

    return super.watchByMonth(month);
  }
}

class SlowReportRepository extends ReportTestRepository {
  final controller = StreamController<List<AppTransaction>>.broadcast();

  @override
  Stream<List<AppTransaction>> watchByMonth(DateTime month) {
    return controller.stream;
  }

  Future<void> close() => controller.close();
}

Future<void> pumpReportsScreen(
  WidgetTester tester, {
  DateTime? month,
  MockTransactionRepository? repository,
  Map<String, Category>? categories,
  Locale locale = const Locale('en'),
  ThemeMode themeMode = ThemeMode.light,
  bool settle = true,
  Size logicalSize = const Size(390, 1600),
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = logicalSize * 3;

  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        useMocksProvider.overrideWithValue(true),
        selectedReportMonthProvider.overrideWith(
          (ref) => month ?? currentMonth,
        ),
        transactionRepositoryProvider.overrideWithValue(
          repository ?? ReportTestRepository(),
        ),
        categoriesByIdProvider.overrideWithValue(
          categories ?? reportTestCategories,
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const ReportsScreen(),
      ),
    ),
  );

  if (settle) {
    await tester.pumpAndSettle();
  }
}
