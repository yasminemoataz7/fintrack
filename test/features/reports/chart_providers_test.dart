import 'dart:async';

import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/data/report_models.dart';
import 'package:fintrack/features/reports/logic/chart_providers.dart';
import 'package:fintrack/features/reports/logic/report_providers.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'report_test_app.dart';

/// A controllable repository for testing live transaction updates.
class ReactiveComparisonRepository extends ReportTestRepository {
  final _controller = StreamController<List<AppTransaction>>.broadcast();

  @override
  Stream<List<AppTransaction>> watchAll() {
    return _controller.stream;
  }

  void emit(List<AppTransaction> transactions) {
    _controller.add(transactions);
  }

  Future<void> close() => _controller.close();
}

/// Waits until the comparison provider calculates its reports.
Future<List<MonthlyReport>> loadComparison(
  ProviderContainer container,
) async {
  final completer = Completer<List<MonthlyReport>>();

  final subscription = container.listen(
    monthlyComparisonProvider,
    (previous, next) {
      if (completer.isCompleted) return;

      next.when(
        data: (reports) {
          completer.complete(reports);
        },
        loading: () {},
        error: (error, stackTrace) {
          completer.completeError(error, stackTrace);
        },
      );
    },
    fireImmediately: true,
  );

  try {
    return await completer.future.timeout(
      const Duration(seconds: 5),
    );
  } finally {
    subscription.close();
  }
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

      container.listen(
        monthlyComparisonProvider,
        (previous, next) {},
      );

      final state = container.read(
        monthlyComparisonProvider,
      );

      expect(state.isLoading, isTrue);
    });

    test('returns an error when the shared stream fails', () async {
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

      final errorResult = Completer<Object>();

      final subscription = container.listen(
        monthlyComparisonProvider,
        (previous, next) {
          if (next.hasError && !errorResult.isCompleted) {
            errorResult.complete(next.error!);
          }
        },
        fireImmediately: true,
      );

      try {
        final error = await errorResult.future.timeout(
          const Duration(seconds: 5),
        );

        expect(error, isA<Exception>());

        expect(
          error.toString(),
          contains('Test loading failure'),
        );

        expect(
          container.read(monthlyComparisonProvider).hasError,
          isTrue,
        );

        expect(repository.watches, 1);
      } finally {
        subscription.close();
      }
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

      try {
        // Allow the shared stream to finish subscribing.
        await Future<void>.delayed(Duration.zero);

        // Publish the complete initial transaction list.
        repository.emit(
          List<AppTransaction>.of(reportTestTransactions),
        );

        final initialReports = await initialResult.future.timeout(
          const Duration(seconds: 5),
        );

        expect(
          initialReports.last.totalExpensesInPiasters,
          74500,
        );

        // Simulate adding an expense of EGP 100.
        repository.emit([
          ...reportTestTransactions,
          testTransaction(
            id: 'comparison-new-expense',
            type: EntryType.expense,
            amount: 100,
            date: currentMonth,
            categoryId: 'c-gaming',
          ),
        ]);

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
      } finally {
        subscription.close();
      }
    });
  });
}
