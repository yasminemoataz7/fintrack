import 'dart:async';

import 'package:fintrack/features/reports/data/report_models.dart';
import 'package:fintrack/features/reports/logic/chart_providers.dart';
import 'package:fintrack/features/reports/logic/report_providers.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/features/categories/data/category_models.dart';

import 'report_test_app.dart';

/// A controllable repository for testing live transaction updates.
class ReactiveComparisonRepository extends ReportTestRepository {
  final Map<DateTime, StreamController<List<AppTransaction>>> _controllers = {};

  DateTime _normalize(DateTime month) {
    return DateTime(month.year, month.month);
  }

  @override
  Stream<List<AppTransaction>> watchByMonth(DateTime month) {
    final normalized = _normalize(month);

    final controller = _controllers.putIfAbsent(
      normalized,
      () => StreamController<List<AppTransaction>>.broadcast(),
    );

    return controller.stream;
  }

  void emit(
    DateTime month,
    List<AppTransaction> transactions,
  ) {
    final normalized = _normalize(month);

    _controllers[normalized]!.add(transactions);
  }

  Future<void> close() async {
    for (final controller in _controllers.values) {
      await controller.close();
    }
  }
}

/// Waits for all six monthly transaction streams to load.
Future<List<MonthlyReport>> loadComparison(
  ProviderContainer container,
) async {
  final months = container.read(comparisonMonthsProvider);

  await Future.wait([
    for (final month in months)
      container.read(
        monthTransactionsProvider(month).future,
      ),
  ]);

  return container.read(monthlyComparisonProvider).requireValue;
}

void main() {
  group('comparisonMonthsProvider', () {
    test('generates exactly six months in chronological order', () {
      final container = ProviderContainer(
        overrides: [
          selectedReportMonthProvider.overrideWith(
            (ref) => DateTime(2026, 12),
          ),
        ],
      );

      addTearDown(container.dispose);

      final months = container.read(
        comparisonMonthsProvider,
      );

      expect(months, hasLength(6));

      expect(
        months,
        [
          DateTime(2026, 7),
          DateTime(2026, 8),
          DateTime(2026, 9),
          DateTime(2026, 10),
          DateTime(2026, 11),
          DateTime(2026, 12),
        ],
      );
    });

    test('handles year boundaries correctly', () {
      final container = ProviderContainer(
        overrides: [
          selectedReportMonthProvider.overrideWith(
            (ref) => DateTime(2027, 1),
          ),
        ],
      );

      addTearDown(container.dispose);

      final months = container.read(
        comparisonMonthsProvider,
      );

      expect(
        months,
        [
          DateTime(2026, 8),
          DateTime(2026, 9),
          DateTime(2026, 10),
          DateTime(2026, 11),
          DateTime(2026, 12),
          DateTime(2027, 1),
        ],
      );
    });

    test('updates when selected month changes', () {
      final container = ProviderContainer(
        overrides: [
          selectedReportMonthProvider.overrideWith(
            (ref) => DateTime(2026, 12),
          ),
        ],
      );

      addTearDown(container.dispose);

      final initial = container.read(
        comparisonMonthsProvider,
      );

      expect(initial.first, DateTime(2026, 7));
      expect(initial.last, DateTime(2026, 12));

      container.read(selectedReportMonthProvider.notifier).state =
          DateTime(2026, 11);

      final updated = container.read(
        comparisonMonthsProvider,
      );

      expect(updated, hasLength(6));
      expect(updated.first, DateTime(2026, 6));
      expect(updated.last, DateTime(2026, 11));
    });
  });

  group('monthlyComparisonProvider', () {
    test('calculates accurate monthly financial totals', () async {
      final container = ProviderContainer(
        overrides: [
          selectedReportMonthProvider.overrideWith(
            (ref) => currentMonth,
          ),
          transactionRepositoryProvider.overrideWithValue(
            ReportTestRepository(),
          ),
        ],
      );

      addTearDown(container.dispose);

      final reports = await loadComparison(container);

      expect(reports, hasLength(6));

      final current = reports.last;
      final previous = reports[4];

      expect(current.month, currentMonth);
      expect(current.totalIncomeInPiasters, 50000);
      expect(current.totalExpensesInPiasters, 74500);
      expect(current.netIncomeInPiasters, -24500);

      expect(previous.month, previousMonth);
      expect(previous.totalIncomeInPiasters, 300000);
      expect(previous.totalExpensesInPiasters, 208500);
      expect(previous.netIncomeInPiasters, 91500);
    });

    test('includes months without transactions', () async {
      final container = ProviderContainer(
        overrides: [
          selectedReportMonthProvider.overrideWith(
            (ref) => currentMonth,
          ),
          transactionRepositoryProvider.overrideWithValue(
            ReportTestRepository(),
          ),
        ],
      );

      addTearDown(container.dispose);

      final reports = await loadComparison(container);

      expect(reports, hasLength(6));

      for (final report in reports.take(4)) {
        expect(report.isEmpty, isTrue);
        expect(report.totalIncomeInPiasters, 0);
        expect(report.totalExpensesInPiasters, 0);
        expect(report.transactionCount, 0);
      }

      expect(reports[4].isEmpty, isFalse);
      expect(reports[5].isEmpty, isFalse);
    });

    test('returns loading while transactions are unavailable', () {
      final repository = ReactiveComparisonRepository();

      final container = ProviderContainer(
        overrides: [
          selectedReportMonthProvider.overrideWith(
            (ref) => currentMonth,
          ),
          transactionRepositoryProvider.overrideWithValue(
            repository,
          ),
        ],
      );

      addTearDown(() async {
        container.dispose();
        await repository.close();
      });

      final state = container.read(
        monthlyComparisonProvider,
      );

      expect(state.isLoading, isTrue);
    });

    test('returns an error when a monthly stream fails', () async {
      final repository = FlakyReportRepository();

      final container = ProviderContainer(
        overrides: [
          selectedReportMonthProvider.overrideWith(
            (ref) => currentMonth,
          ),
          transactionRepositoryProvider.overrideWithValue(
            repository,
          ),
        ],
      );

      addTearDown(container.dispose);

      final months = container.read(
        comparisonMonthsProvider,
      );

      container.read(monthlyComparisonProvider);

      await expectLater(
        container.read(
          monthTransactionsProvider(months.first).future,
        ),
        throwsA(isA<Exception>()),
      );

      final state = container.read(
        monthlyComparisonProvider,
      );

      expect(state.hasError, isTrue);

      expect(
        state.error.toString(),
        contains('Test loading failure'),
      );
    });

    test('updates automatically after transactions change', () async {
      final repository = ReactiveComparisonRepository();

      final container = ProviderContainer(
        overrides: [
          selectedReportMonthProvider.overrideWith(
            (ref) => currentMonth,
          ),
          transactionRepositoryProvider.overrideWithValue(
            repository,
          ),
        ],
      );

      addTearDown(() async {
        container.dispose();
        await repository.close();
      });

      final initialResult = Completer<List<MonthlyReport>>();
      final updatedResult = Completer<List<MonthlyReport>>();

      final subscription = container.listen(
        monthlyComparisonProvider,
        (previous, next) {
          next.whenData((reports) {
            if (!initialResult.isCompleted) {
              initialResult.complete(reports);
            }

            if (reports.last.totalExpensesInPiasters == 84500 &&
                !updatedResult.isCompleted) {
              updatedResult.complete(reports);
            }
          });
        },
        fireImmediately: true,
      );

      addTearDown(subscription.close);

      final months = container.read(
        comparisonMonthsProvider,
      );

      await Future<void>.delayed(Duration.zero);

      // Publish the initial transactions for all six months.
      for (final month in months) {
        repository.emit(
          month,
          reportTestTransactions.where((transaction) {
            final date = transaction.occurredAt;

            return date.year == month.year && date.month == month.month;
          }).toList(),
        );
      }

      final initialReports = await initialResult.future.timeout(
        const Duration(seconds: 5),
      );

      expect(
        initialReports.last.totalExpensesInPiasters,
        74500,
      );

      // Simulate adding an expense of EGP 100.
      repository.emit(
        currentMonth,
        [
          ...reportTestTransactions.where((transaction) {
            final date = transaction.occurredAt;

            return date.year == currentMonth.year &&
                date.month == currentMonth.month;
          }),
          testTransaction(
            id: 'comparison-new-expense',
            type: EntryType.expense,
            amount: 100,
            date: currentMonth,
            categoryId: 'c-gaming',
          ),
        ],
      );

      final updatedReports = await updatedResult.future.timeout(
        const Duration(seconds: 5),
      );

      expect(updatedReports, hasLength(6));

      expect(
        updatedReports.last.totalExpensesInPiasters,
        84500,
      );

      expect(
        updatedReports.last.totalIncomeInPiasters,
        50000,
      );

      expect(
        updatedReports.last.netIncomeInPiasters,
        -34500,
      );

      expect(
        updatedReports[4].totalExpensesInPiasters,
        208500,
      );
    });
  });
}
