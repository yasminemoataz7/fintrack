import 'dart:async';

import 'package:fintrack/features/reports/logic/chart_providers.dart';
import 'package:fintrack/features/reports/logic/report_providers.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'report_test_app.dart';

class CountingReportRepository extends ReportTestRepository {
  int monthlyWatches = 0;
  int allWatches = 0;
  int activeSubscriptions = 0;
  int cancelledSubscriptions = 0;

  @override
  Stream<List<AppTransaction>> watchAll() {
    allWatches++;

    late StreamController<List<AppTransaction>> controller;

    controller = StreamController<List<AppTransaction>>(
      onListen: () {
        activeSubscriptions++;

        controller.add(
          List<AppTransaction>.of(transactions),
        );
      },
      onCancel: () {
        activeSubscriptions--;
        cancelledSubscriptions++;
        unawaited(controller.close());
      },
    );

    return controller.stream;
  }

  @override
  Stream<List<AppTransaction>> watchByMonth(DateTime month) {
    monthlyWatches++;

    return super.watchByMonth(month);
  }
}

ProviderContainer createContainer(
  CountingReportRepository repository,
) {
  return ProviderContainer(
    overrides: [
      selectedReportMonthProvider.overrideWith(
        (ref) => DateTime(2026, 12),
      ),
      transactionRepositoryProvider.overrideWithValue(
        repository,
      ),
    ],
  );
}

Future<void> loadReports(ProviderContainer container) async {
  await container.read(reportTransactionsProvider.future);

  expect(
    container.read(monthlyReportProvider).hasValue,
    isTrue,
  );

  expect(
    container.read(monthlyComparisonProvider).hasValue,
    isTrue,
  );
}

void main() {
  test('uses one shared stream during month navigation', () async {
    final repository = CountingReportRepository();

    final container = createContainer(repository);

    addTearDown(container.dispose);

    container.listen(
      monthlyReportProvider,
      (previous, next) {},
    );

    container.listen(
      monthlyComparisonProvider,
      (previous, next) {},
    );

    // December.
    await loadReports(container);

    expect(repository.allWatches, 1);
    expect(repository.monthlyWatches, 0);
    expect(repository.activeSubscriptions, 1);

    // November.
    container.read(selectedReportMonthProvider.notifier).state =
        DateTime(2026, 11);

    await loadReports(container);

    expect(repository.allWatches, 1);
    expect(repository.monthlyWatches, 0);
    expect(repository.activeSubscriptions, 1);

    // October.
    container.read(selectedReportMonthProvider.notifier).state =
        DateTime(2026, 10);

    await loadReports(container);

    expect(repository.allWatches, 1);
    expect(repository.monthlyWatches, 0);
    expect(repository.activeSubscriptions, 1);

    expect(
      container.read(monthlyReportProvider).requireValue.month,
      DateTime(2026, 10),
    );
  });

  test('releases shared stream when all listeners are removed', () async {
    final repository = CountingReportRepository();

    final container = createContainer(repository);

    addTearDown(container.dispose);

    final reportSubscription = container.listen(
      monthlyReportProvider,
      (previous, next) {},
    );

    final comparisonSubscription = container.listen(
      monthlyComparisonProvider,
      (previous, next) {},
    );

    await loadReports(container);

    expect(repository.activeSubscriptions, 1);

    // Removing one consumer must not cancel the shared stream.
    reportSubscription.close();

    await container.pump();

    expect(repository.activeSubscriptions, 1);

    // Removing the final consumer should allow disposal.
    comparisonSubscription.close();

    await container.pump();
    await container.pump();
    await container.pump();

    expect(repository.activeSubscriptions, 0);
    expect(repository.cancelledSubscriptions, 1);
    expect(repository.monthlyWatches, 0);
  });

  test('creates a fresh subscription when reports reopen', () async {
    final repository = CountingReportRepository();

    final container = createContainer(repository);

    addTearDown(container.dispose);

    final firstSubscription = container.listen(
      monthlyReportProvider,
      (previous, next) {},
    );

    await container.read(reportTransactionsProvider.future);

    expect(repository.allWatches, 1);
    expect(repository.activeSubscriptions, 1);

    firstSubscription.close();

    await container.pump();
    await container.pump();
    await container.pump();

    expect(repository.activeSubscriptions, 0);

    final secondSubscription = container.listen(
      monthlyReportProvider,
      (previous, next) {},
    );

    await container.read(reportTransactionsProvider.future);

    expect(repository.allWatches, 2);
    expect(repository.activeSubscriptions, 1);
    expect(repository.cancelledSubscriptions, 1);

    secondSubscription.close();
  });
}
