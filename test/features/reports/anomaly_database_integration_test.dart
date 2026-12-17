import 'dart:async';

import 'package:drift/native.dart';
import 'package:fintrack/core/sync/drift/app_database.dart';
import 'package:fintrack/core/sync/drift/drift_local_store.dart';
import 'package:fintrack/core/sync/synced_table.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/data/anomaly_models.dart';
import 'package:fintrack/features/reports/logic/anomaly_providers.dart';
import 'package:fintrack/features/reports/logic/forecast_providers.dart';
import 'package:fintrack/features/reports/logic/report_providers.dart';
import 'package:fintrack/features/transactions/data/local_transaction_repository.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'package:fintrack/features/wallets/data/wallet_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const testUserId = 'anomaly-test-user';
const testWalletId = 'anomaly-test-wallet';

/// The pinned "now": the evening of 14 December 2026.
final asOf = DateTime(2026, 12, 14, 20);
final december = DateTime(2026, 12);

AppTransaction makeTransaction(
  String id,
  EntryType type,
  double amount,
  DateTime date,
) =>
    AppTransaction(
      id: id,
      walletId: testWalletId,
      type: type,
      amount: amount,
      occurredAt: date,
      categoryId: type == EntryType.income ? 'c-allowance' : 'c-food',
    );

/// Waits for an anomaly report that passes [condition].
Future<AnomalyReport> waitForAnomalies(
  ProviderContainer container,
  bool Function(AnomalyReport report) condition,
) async {
  final completer = Completer<AnomalyReport>();
  final subscription = container.listen(
    monthlyAnomaliesProvider,
    (previous, next) {
      if (completer.isCompleted) return;
      next.when(
        data: (report) {
          if (condition(report)) completer.complete(report);
        },
        loading: () {},
        error: completer.completeError,
      );
    },
    fireImmediately: true,
  );

  try {
    return await completer.future.timeout(const Duration(seconds: 10));
  } finally {
    subscription.close();
  }
}

void main() {
  group('Unusual spending with real SQLite', () {
    late DriftLocalStore local;
    late LocalTransactionRepository repository;
    late ProviderContainer container;

    final spike = makeTransaction(
      'dec-spike',
      EntryType.expense,
      450,
      DateTime(2026, 12, 10, 13),
    );

    setUp(() async {
      local = DriftLocalStore(AppDatabase(NativeDatabase.memory()));

      SyncedTable table(String entity) => SyncedTable(
            entity: entity,
            local: local,
            currentUserId: () => testUserId,
          );

      final wallets = table('wallets');
      repository = LocalTransactionRepository(
        transactions: table('transactions'),
        wallets: wallets,
      );

      await wallets.save(
        const Wallet(
          id: testWalletId,
          name: 'Anomaly Test Wallet',
          type: WalletType.cash,
          balance: 2000,
        ).toJson(),
      );

      // November: allowance, then 50 / 150 EGP on alternate days.
      await repository.add(
        makeTransaction(
            'nov-income', EntryType.income, 10000, DateTime(2026, 11, 1, 8)),
      );
      for (var day = 1; day <= 30; day++) {
        await repository.add(
          makeTransaction(
            'nov-$day',
            EntryType.expense,
            day.isOdd ? 50 : 150,
            DateTime(2026, 11, day, 10),
          ),
        );
      }
      await repository.add(spike);

      container = ProviderContainer(
        overrides: [
          transactionRepositoryProvider.overrideWithValue(repository),
          selectedReportMonthProvider.overrideWith((ref) => december),
          forecastClockProvider.overrideWithValue(() => asOf),
        ],
      );
      container.listen(monthlyAnomaliesProvider, (previous, next) {});
    });

    tearDown(() async {
      container.dispose();
      await local.close();
    });

    test('flags a stored unusual day', () async {
      final report = await waitForAnomalies(
        container,
        (r) => r.anomalies.isNotEmpty,
      );

      expect(report.evaluatedDays, 14);
      expect(report.anomalies.single.date, DateTime(2026, 12, 10));
      expect(report.anomalies.single.amount, 450);
      expect(report.anomalies.single.categories.single.categoryId, 'c-food');
    });

    test('clears the flag when the expense is edited down or deleted',
        () async {
      await waitForAnomalies(container, (r) => r.anomalies.isNotEmpty);

      await repository.update(
        makeTransaction(
          spike.id,
          EntryType.expense,
          180,
          spike.occurredAt,
        ),
      );
      final edited = await waitForAnomalies(container, (r) => r.isEmpty);
      expect(edited.hasEnoughData, isTrue);

      await repository.update(spike);
      await waitForAnomalies(container, (r) => r.anomalies.isNotEmpty);

      await repository.delete(spike.id);
      final deleted = await waitForAnomalies(container, (r) => r.isEmpty);
      expect(deleted.evaluatedDays, 14);
    });
  });
}
