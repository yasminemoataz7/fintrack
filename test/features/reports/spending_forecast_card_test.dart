import 'dart:async';

import 'package:fintrack/core/providers.dart';
import 'package:fintrack/features/budgets/data/budget_models.dart';
import 'package:fintrack/features/budgets/data/mock_budget_repository.dart';
import 'package:fintrack/features/budgets/logic/budget_providers.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/data/forecast_models.dart';
import 'package:fintrack/features/reports/logic/forecast_providers.dart';
import 'package:fintrack/features/reports/logic/report_providers.dart';
import 'package:fintrack/features/reports/ui/widgets/spending_forecast_card.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'report_test_app.dart';

/// The pinned "now" for every test in this file.
final asOf = DateTime(2026, 12, 15, 12);
final december = DateTime(2026, 12);

/// One 100 EGP expense at 10:00 on every day from [from] to [to].
List<AppTransaction> dailyExpenses(DateTime from, DateTime to) => [
      for (var d = from;
          !d.isAfter(to);
          d = DateTime(d.year, d.month, d.day + 1))
        testTransaction(
          id: 'f-${d.month}-${d.day}',
          type: EntryType.expense,
          amount: 100,
          date: DateTime(d.year, d.month, d.day, 10),
          categoryId: 'c-food',
        ),
    ];

MockBudgetRepository budgets({double? overall}) {
  final repository = MockBudgetRepository(seed: false);
  if (overall != null) {
    repository.addBudget(
      Budget(id: '', month: december, limitAmount: overall),
    );
  }
  return repository;
}

final cardFinder = find.byType(SpendingForecastCard);

Finder inCard(Finder finder) =>
    find.descendant(of: cardFinder, matching: finder);

Future<void> pumpForecast(
  WidgetTester tester, {
  required List<AppTransaction> transactions,
  MockBudgetRepository? budgetRepository,
  DateTime? month,
  Locale locale = const Locale('en'),
  ThemeMode themeMode = ThemeMode.light,
  List<Override> extra = const [],
}) async {
  await pumpReportsScreen(
    tester,
    month: month ?? december,
    repository: ReportTestRepository(transactions: transactions),
    locale: locale,
    themeMode: themeMode,
    overrides: [
      forecastClockProvider.overrideWithValue(() => asOf),
      budgetRepositoryProvider.overrideWithValue(
        budgetRepository ?? budgets(),
      ),
      ...extra,
    ],
  );
}

void main() {
  group('SpendingForecastCard', () {
    testWidgets('shows the month-end estimate and the overspend',
        (tester) async {
      await pumpForecast(
        tester,
        transactions: dailyExpenses(DateTime(2026, 11, 1), asOf),
        budgetRepository: budgets(overall: 3000),
      );

      expect(cardFinder, findsOneWidget);

      // 1,500 spent + 100 a day × 16 days = 3,100; budget 3,000.
      expect(
        tester.widget<Text>(find.byKey(const Key('forecast-projected'))).data,
        'EGP 3,100.00',
      );
      expect(inCard(find.text('EGP 100.00 over budget')), findsOneWidget);
      expect(
        inCard(find.text('Spent so far: EGP 1,500.00 · 16 days left')),
        findsOneWidget,
      );
      expect(
        inCard(
          find.text(
            'Based on an average of EGP 100.00 a day over the last 14 days',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows money left when under budget', (tester) async {
      await pumpForecast(
        tester,
        transactions: dailyExpenses(DateTime(2026, 11, 1), asOf),
        budgetRepository: budgets(overall: 4000),
      );

      expect(inCard(find.text('EGP 900.00 under budget')), findsOneWidget);
    });

    testWidgets('hides the budget line without a budget', (tester) async {
      await pumpForecast(
        tester,
        transactions: dailyExpenses(DateTime(2026, 11, 1), asOf),
      );

      expect(find.byKey(const Key('forecast-projected')), findsOneWidget);
      expect(inCard(find.textContaining('budget')), findsNothing);
    });

    testWidgets('says when there is not enough history', (tester) async {
      await pumpForecast(
        tester,
        transactions: dailyExpenses(DateTime(2026, 12, 12), asOf),
      );

      expect(find.byKey(const Key('forecast-insufficient')), findsOneWidget);
      expect(find.byKey(const Key('forecast-projected')), findsNothing);
      expect(
        inCard(find.text('Spent so far: EGP 400.00 · 16 days left')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('forecast-next-insufficient')),
        findsOneWidget,
      );
    });

    testWidgets('forecasts next month from previous full months',
        (tester) async {
      // October 3,100 and November 3,000 → 3,050 for January.
      await pumpForecast(
        tester,
        transactions: dailyExpenses(DateTime(2026, 10, 1), asOf),
      );

      expect(inCard(find.text('Next month: January 2027')), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('forecast-next-projected')))
            .data,
        'EGP 3,050.00',
      );
      expect(inCard(find.text('Average of Oct, Nov')), findsOneWidget);
    });

    testWidgets('is shown only for the current month', (tester) async {
      await pumpForecast(
        tester,
        transactions: dailyExpenses(DateTime(2026, 10, 1), asOf),
        month: DateTime(2026, 11),
      );

      expect(cardFinder, findsNothing);
    });

    testWidgets('shows an error with retry when budgets fail', (tester) async {
      await pumpForecast(
        tester,
        transactions: dailyExpenses(DateTime(2026, 11, 1), asOf),
        extra: [
          overallBudgetLimitProvider.overrideWith(
            (ref, month) => AsyncError<double?>(
              Exception('budgets failed'),
              StackTrace.empty,
            ),
          ),
        ],
      );

      expect(find.byKey(const Key('forecast-retry')), findsOneWidget);
      expect(find.byKey(const Key('forecast-projected')), findsNothing);
    });

    testWidgets('renders in Arabic and dark mode', (tester) async {
      await pumpForecast(
        tester,
        transactions: dailyExpenses(DateTime(2026, 10, 1), asOf),
        budgetRepository: budgets(overall: 3000),
        locale: const Locale('ar'),
        themeMode: ThemeMode.dark,
      );

      expect(inCard(find.text('توقع الإنفاق')), findsOneWidget);
      expect(inCard(find.textContaining('فوق الميزانية')), findsOneWidget);
      expect(
        Directionality.of(tester.element(cardFinder)),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('forecast providers', () {
    test('share the single Reports transaction stream', () async {
      final repository = _CountingRepository(
        dailyExpenses(DateTime(2026, 11, 1), asOf),
      );
      final container = ProviderContainer(
        overrides: [
          useMocksProvider.overrideWithValue(true),
          selectedReportMonthProvider.overrideWith((ref) => december),
          forecastClockProvider.overrideWithValue(() => asOf),
          transactionRepositoryProvider.overrideWithValue(repository),
          budgetRepositoryProvider.overrideWithValue(budgets(overall: 3000)),
        ],
      );
      addTearDown(container.dispose);

      final done = Completer<SpendingForecastResult>();
      final subscriptions = [
        container.listen(monthlyReportProvider, (previous, next) {}),
        container.listen(nextMonthForecastProvider, (previous, next) {}),
        container.listen(
          currentMonthForecastProvider,
          (previous, next) {
            if (next.hasValue && !done.isCompleted) {
              done.complete(next.requireValue);
            }
          },
          fireImmediately: true,
        ),
      ];

      try {
        final current = await done.future.timeout(const Duration(seconds: 10));
        expect(current.projected, 3100);
        expect(current.budgetDifference, 100);
      } finally {
        for (final s in subscriptions) {
          s.close();
        }
      }
      expect(repository.allWatches, 1);
      expect(repository.monthWatches, 0);
    });
  });
}

class _CountingRepository extends ReportTestRepository {
  _CountingRepository(List<AppTransaction> transactions)
      : super(transactions: transactions);

  int allWatches = 0;
  int monthWatches = 0;

  @override
  Stream<List<AppTransaction>> watchAll() {
    allWatches++;
    return super.watchAll();
  }

  @override
  Stream<List<AppTransaction>> watchByMonth(DateTime month) {
    monthWatches++;
    return super.watchByMonth(month);
  }
}
