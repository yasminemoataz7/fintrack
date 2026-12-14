import 'dart:async';

import 'package:drift/native.dart';
import 'package:fintrack/core/sync/drift/app_database.dart';
import 'package:fintrack/core/sync/drift/drift_local_store.dart';
import 'package:fintrack/core/sync/synced_table.dart';
import 'package:fintrack/features/budgets/data/budget_models.dart';
import 'package:fintrack/features/budgets/data/local_budget_repository.dart';
import 'package:fintrack/features/budgets/logic/budget_providers.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/data/forecast_models.dart';
import 'package:fintrack/features/reports/logic/forecast_providers.dart';
import 'package:fintrack/features/transactions/data/local_transaction_repository.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'package:fintrack/features/wallets/data/wallet_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const testUserId = 'forecast-test-user';
const testWalletId = 'forecast-test-wallet';

/// The pinned "now": the evening of 14 December 2026.
final asOf = DateTime(2026, 12, 14, 20);
final december = DateTime(2026, 12);

AppTransaction makeTransaction(
  String id,
  EntryType type,
  double amount,
  DateTime date,
  String categoryId,
) =>
    AppTransaction(
      id: id,
      walletId: testWalletId,
      type: type,
      amount: amount,
      occurredAt: date,
      categoryId: categoryId,
    );

/// The same three months as the Reports test account:
/// October 2,000, November 3,000 and December (so far) 2,500 EGP of expenses.
final history = [
  makeTransaction('oct-income', EntryType.income, 8000, DateTime(2026, 10, 1),
      'c-freelance'),
  makeTransaction('oct-groceries', EntryType.expense, 1200,
      DateTime(2026, 10, 5), 'c-groceries'),
  makeTransaction('oct-transport', EntryType.expense, 800,
      DateTime(2026, 10, 15), 'c-transport'),
  makeTransaction('nov-income', EntryType.income, 9000, DateTime(2026, 11, 1),
      'c-freelance'),
  makeTransaction('nov-groceries', EntryType.expense, 1500,
      DateTime(2026, 11, 5), 'c-groceries'),
  makeTransaction(
      'nov-food', EntryType.expense, 1000, DateTime(2026, 11, 10), 'c-food'),
  makeTransaction('nov-transport', EntryType.expense, 500,
      DateTime(2026, 11, 20), 'c-transport'),
  makeTransaction('dec-income', EntryType.income, 10000, DateTime(2026, 12, 14),
      'c-freelance'),
  makeTransaction('dec-groceries', EntryType.expense, 1000,
      DateTime(2026, 12, 14), 'c-groceries'),
  makeTransaction(
      'dec-food', EntryType.expense, 750, DateTime(2026, 12, 14), 'c-food'),
  makeTransaction('dec-transport', EntryType.expense, 500,
      DateTime(2026, 12, 14), 'c-transport'),
  makeTransaction('dec-shopping', EntryType.expense, 250,
      DateTime(2026, 12, 14), 'c-shopping'),
];

/// Waits until [provider] has data that passes [condition].
Future<T> waitFor<T>(
  ProviderContainer container,
  ProviderListenable<AsyncValue<T>> provider, {
  bool Function(T value)? condition,
}) async {
  final completer = Completer<T>();
  final subscription = container.listen<AsyncValue<T>>(
    provider,
    (previous, next) {
      if (completer.isCompleted) return;
      next.when(
        data: (value) {
          if (condition == null || condition(value)) {
            completer.complete(value);
          }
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
  group('Spending forecast with real SQLite', () {
    late DriftLocalStore local;
    late LocalTransactionRepository repository;
    late LocalBudgetRepository budgets;
    late ProviderContainer container;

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
      budgets = LocalBudgetRepository(table('budgets'));

      await wallets.save(
        const Wallet(
          id: testWalletId,
          name: 'Forecast Test Wallet',
          type: WalletType.cash,
          balance: 2000,
        ).toJson(),
      );

      for (final transaction in history) {
        await repository.add(transaction);
      }

      container = ProviderContainer(
        overrides: [
          transactionRepositoryProvider.overrideWithValue(repository),
          budgetRepositoryProvider.overrideWithValue(budgets),
          forecastClockProvider.overrideWithValue(() => asOf),
        ],
      );

      // Keep the autoDispose forecasts alive during each test.
      container.listen(currentMonthForecastProvider, (previous, next) {});
      container.listen(nextMonthForecastProvider, (previous, next) {});
    });

    tearDown(() async {
      container.dispose();
      await local.close();
    });

    test('forecasts this month and next month from stored records', () async {
      await budgets.addBudget(
        Budget(id: '', month: december, limitAmount: 3000),
      );

      final current = await waitFor(
        container,
        currentMonthForecastProvider,
        condition: (f) => f.budgetLimitInPiasters != null,
      );

      // No spending in the 14 days before today, so only today's 2,500.
      expect(current.status, ForecastStatus.inProgress);
      expect(current.spent, 2500);
      expect(current.dailyRateInPiasters, 0);
      expect(current.projected, 2500);
      expect(current.budgetDifference, -500);

      final next = await waitFor(container, nextMonthForecastProvider);

      expect(next.month, DateTime(2027, 1));
      expect(next.history.map((m) => m.amount), [2000, 3000]);
      expect(next.projected, 2500);
      expect(next.budgetDifferenceInPiasters, isNull);
    });

    test('recalculates when an expense is added and deleted', () async {
      await budgets.addBudget(
        Budget(id: '', month: december, limitAmount: 3000),
      );

      final extra = makeTransaction(
        'dec-extra',
        EntryType.expense,
        700,
        DateTime(2026, 12, 10),
        'c-food',
      );
      await repository.add(extra);

      // 700 over the last 14 days = 50 a day; 17 days left.
      final added = await waitFor(
        container,
        currentMonthForecastProvider,
        condition: (f) =>
            f.spentInPiasters == 320000 && f.budgetLimitInPiasters != null,
      );
      expect(added.dailyRate, 50);
      expect(added.projected, 3200 + 50 * 17);
      expect(added.budgetDifference, 1050);
      expect(added.isOverBudget, isTrue);

      await repository.delete(extra.id);

      final removed = await waitFor(
        container,
        currentMonthForecastProvider,
        condition: (f) => f.spentInPiasters == 250000,
      );
      expect(removed.projected, 2500);
      expect(removed.isOverBudget, isFalse);
    });

    test('follows budget changes', () async {
      final budget = await budgets.addBudget(
        Budget(id: '', month: december, limitAmount: 2000),
      );

      final over = await waitFor(
        container,
        currentMonthForecastProvider,
        condition: (f) => f.budgetLimitInPiasters == 200000,
      );
      expect(over.budgetDifference, 500);

      await budgets.updateBudget(budget.copyWith(limitAmount: 4000));

      final under = await waitFor(
        container,
        currentMonthForecastProvider,
        condition: (f) => f.budgetLimitInPiasters == 400000,
      );
      expect(under.budgetDifference, -1500);
    });
  });
}
