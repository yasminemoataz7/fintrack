import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:fintrack/core/sync/drift/app_database.dart';
import 'package:fintrack/core/sync/drift/drift_local_store.dart';
import 'package:fintrack/core/sync/synced_table.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/data/report_models.dart';
import 'package:fintrack/features/reports/logic/chart_providers.dart';
import 'package:fintrack/features/reports/logic/report_providers.dart';
import 'package:fintrack/features/transactions/data/local_transaction_repository.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'package:fintrack/features/wallets/data/wallet_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const testUserId = 'integration-test-user';
const testWalletId = 'integration-test-wallet';

final december = DateTime(2026, 12);
final november = DateTime(2026, 11);
final october = DateTime(2026, 10);

AppTransaction makeTransaction({
  required String id,
  required EntryType type,
  required double amount,
  required DateTime date,
  String? categoryId,
}) {
  return AppTransaction(
    id: id,
    walletId: testWalletId,
    type: type,
    amount: amount,
    occurredAt: date,
    categoryId: categoryId,
  );
}

/// Waits for the final calculated report.
Future<MonthlyReport> waitForDatabaseReport(
  ProviderContainer container, {
  required DateTime month,
  bool Function(MonthlyReport)? condition,
}) async {
  final completer = Completer<MonthlyReport>();

  final subscription = container.listen(
    monthlyReportProvider,
    (previous, next) {
      if (completer.isCompleted) return;

      next.when(
        data: (report) {
          if (report.month == month &&
              (condition == null || condition(report))) {
            completer.complete(report);
          }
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
      const Duration(seconds: 10),
    );
  } finally {
    subscription.close();
  }
}

/// Creates three months of historical financial records.
Future<void> seedHistoricalTransactions(
  LocalTransactionRepository repository,
) async {
  final items = [
    // October: Income 8000, Expenses 2000.
    makeTransaction(
      id: 'oct-income',
      type: EntryType.income,
      amount: 8000,
      date: DateTime(2026, 10, 1),
      categoryId: 'c-freelance',
    ),
    makeTransaction(
      id: 'oct-groceries',
      type: EntryType.expense,
      amount: 1200,
      date: DateTime(2026, 10, 5),
      categoryId: 'c-groceries',
    ),
    makeTransaction(
      id: 'oct-transport',
      type: EntryType.expense,
      amount: 800,
      date: DateTime(2026, 10, 15),
      categoryId: 'c-transport',
    ),

    // November: Income 9000, Expenses 3000.
    makeTransaction(
      id: 'nov-income',
      type: EntryType.income,
      amount: 9000,
      date: DateTime(2026, 11, 1),
      categoryId: 'c-freelance',
    ),
    makeTransaction(
      id: 'nov-groceries',
      type: EntryType.expense,
      amount: 1500,
      date: DateTime(2026, 11, 5),
      categoryId: 'c-groceries',
    ),
    makeTransaction(
      id: 'nov-food',
      type: EntryType.expense,
      amount: 1000,
      date: DateTime(2026, 11, 10),
      categoryId: 'c-food',
    ),
    makeTransaction(
      id: 'nov-transport',
      type: EntryType.expense,
      amount: 500,
      date: DateTime(2026, 11, 20),
      categoryId: 'c-transport',
    ),

    // December: Income 10000, Expenses 2500.
    makeTransaction(
      id: 'dec-income',
      type: EntryType.income,
      amount: 10000,
      date: DateTime(2026, 12, 14),
      categoryId: 'c-freelance',
    ),
    makeTransaction(
      id: 'dec-groceries',
      type: EntryType.expense,
      amount: 1000,
      date: DateTime(2026, 12, 14),
      categoryId: 'c-groceries',
    ),
    makeTransaction(
      id: 'dec-food',
      type: EntryType.expense,
      amount: 750,
      date: DateTime(2026, 12, 14),
      categoryId: 'c-food',
    ),
    makeTransaction(
      id: 'dec-transport',
      type: EntryType.expense,
      amount: 500,
      date: DateTime(2026, 12, 14),
      categoryId: 'c-transport',
    ),
    makeTransaction(
      id: 'dec-shopping',
      type: EntryType.expense,
      amount: 250,
      date: DateTime(2026, 12, 14),
      categoryId: 'c-shopping',
    ),
  ];

  for (final transaction in items) {
    await repository.add(transaction);
  }
}

/// Waits for the calculated six-month comparison.
Future<List<MonthlyReport>> waitForDatabaseComparison(
  ProviderContainer container, {
  bool Function(List<MonthlyReport>)? condition,
}) async {
  final completer = Completer<List<MonthlyReport>>();

  final subscription = container.listen(
    monthlyComparisonProvider,
    (previous, next) {
      if (completer.isCompleted) return;

      next.when(
        data: (reports) {
          if (condition == null || condition(reports)) {
            completer.complete(reports);
          }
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
      const Duration(seconds: 10),
    );
  } finally {
    subscription.close();
  }
}

void main() {
  // Tests 1–15 use isolated in-memory SQLite databases.
  group('Real SQLite report integration', () {
    late AppDatabase database;
    late DriftLocalStore local;
    late SyncedTable wallets;
    late SyncedTable transactions;
    late LocalTransactionRepository repository;
    late ProviderContainer container;

    setUp(() async {
      // Create a separate temporary SQLite database.
      database = AppDatabase(
        NativeDatabase.memory(),
      );

      local = DriftLocalStore(database);

      // Create the wallet table.
      wallets = SyncedTable(
        entity: 'wallets',
        local: local,
        currentUserId: () => testUserId,
      );

      // Create the transaction table.
      transactions = SyncedTable(
        entity: 'transactions',
        local: local,
        currentUserId: () => testUserId,
      );

      // Connect the real transaction repository.
      repository = LocalTransactionRepository(
        transactions: transactions,
        wallets: wallets,
      );

      // Create a valid opening wallet.
      const wallet = Wallet(
        id: testWalletId,
        name: 'Integration Test Wallet',
        type: WalletType.cash,
        balance: 2000,
      );

      await wallets.save(wallet.toJson());

      // Connect the real repository to Riverpod.
      container = ProviderContainer(
        overrides: [
          transactionRepositoryProvider.overrideWithValue(
            repository,
          ),
          selectedReportMonthProvider.overrideWith(
            (ref) => december,
          ),
        ],
      );

      // Keep the report provider alive during each test.
      container.listen(
        monthlyReportProvider,
        (previous, next) {},
      );
    });

    tearDown(() async {
      container.dispose();
      await local.close();
    });

    // TEST 1
    test('creates an isolated database and opening wallet', () async {
      final row = await wallets.get(testWalletId);

      expect(row, isNotNull);
      expect(row!['user_id'], testUserId);

      final wallet = Wallet.fromJson(row);

      expect(wallet.id, testWalletId);
      expect(wallet.balance, 2000);
      expect(wallet.type, WalletType.cash);

      expect(await repository.list(), isEmpty);
    });

    // TEST 2
    test('returns an empty report from real SQLite', () async {
      final report = await waitForDatabaseReport(
        container,
        month: december,
      );

      expect(report.isEmpty, isTrue);
      expect(report.totalIncomeInPiasters, 0);
      expect(report.totalExpensesInPiasters, 0);
      expect(report.netIncomeInPiasters, 0);
      expect(report.transactionCount, 0);
    });

    // TEST 3
    test('stores a real income and updates wallet balance', () async {
      await repository.add(
        makeTransaction(
          id: 'test-income',
          type: EntryType.income,
          amount: 10000,
          date: DateTime(2026, 12, 14),
          categoryId: 'c-freelance',
        ),
      );

      final saved = await repository.getById('test-income');

      expect(saved, isNotNull);
      expect(saved!.amount, 10000);
      expect(saved.type, EntryType.income);

      final wallet = Wallet.fromJson(
        (await wallets.get(testWalletId))!,
      );

      expect(wallet.balance, 12000);

      final report = await waitForDatabaseReport(
        container,
        month: december,
        condition: (report) => report.totalIncomeInPiasters == 1000000,
      );

      expect(report.totalIncome, 10000);
      expect(report.totalExpenses, 0);
      expect(report.netIncome, 10000);
      expect(report.transactionCount, 1);
    });

    // TEST 4
    test('calculates income and expenses from real SQLite', () async {
      await repository.add(
        makeTransaction(
          id: 'test-income',
          type: EntryType.income,
          amount: 10000,
          date: DateTime(2026, 12, 14),
          categoryId: 'c-freelance',
        ),
      );

      await repository.add(
        makeTransaction(
          id: 'test-groceries',
          type: EntryType.expense,
          amount: 1000,
          date: DateTime(2026, 12, 14),
          categoryId: 'c-groceries',
        ),
      );

      await repository.add(
        makeTransaction(
          id: 'test-food',
          type: EntryType.expense,
          amount: 750,
          date: DateTime(2026, 12, 14),
          categoryId: 'c-food',
        ),
      );

      final report = await waitForDatabaseReport(
        container,
        month: december,
        condition: (report) => report.transactionCount == 3,
      );

      expect(report.totalIncomeInPiasters, 1000000);
      expect(report.totalExpensesInPiasters, 175000);
      expect(report.netIncomeInPiasters, 825000);

      expect(report.incomeCount, 1);
      expect(report.expenseCount, 2);
      expect(report.transactionCount, 3);
      expect(report.averageExpense, 875);

      final wallet = Wallet.fromJson(
        (await wallets.get(testWalletId))!,
      );

      expect(wallet.balance, 10250);
      expect(await repository.list(), hasLength(3));
    });

    // TEST 5
    test('reacts to a newly added expense in real SQLite', () async {
      final initialReport = await waitForDatabaseReport(
        container,
        month: december,
      );

      expect(initialReport.isEmpty, isTrue);

      final updatedReportFuture = waitForDatabaseReport(
        container,
        month: december,
        condition: (report) => report.totalExpensesInPiasters == 30000,
      );

      await repository.add(
        makeTransaction(
          id: 'reactive-expense',
          type: EntryType.expense,
          amount: 300,
          date: DateTime(2026, 12, 14),
          categoryId: 'c-groceries',
        ),
      );

      final report = await updatedReportFuture;

      expect(report.totalExpenses, 300);
      expect(report.totalIncome, 0);
      expect(report.netIncome, -300);
      expect(report.transactionCount, 1);
      expect(report.averageExpense, 300);

      final wallet = Wallet.fromJson(
        (await wallets.get(testWalletId))!,
      );

      expect(wallet.balance, 1700);
    });

    // TEST 6
    test('reacts when an expense amount is edited', () async {
      await repository.add(
        makeTransaction(
          id: 'editable-expense',
          type: EntryType.expense,
          amount: 300,
          date: DateTime(2026, 12, 14),
          categoryId: 'c-shopping',
        ),
      );

      final initialReport = await waitForDatabaseReport(
        container,
        month: december,
        condition: (report) => report.totalExpensesInPiasters == 30000,
      );

      expect(initialReport.totalExpenses, 300);

      final updatedReportFuture = waitForDatabaseReport(
        container,
        month: december,
        condition: (report) => report.totalExpensesInPiasters == 50000,
      );

      await repository.update(
        makeTransaction(
          id: 'editable-expense',
          type: EntryType.expense,
          amount: 500,
          date: DateTime(2026, 12, 14),
          categoryId: 'c-shopping',
        ),
      );

      final report = await updatedReportFuture;

      expect(report.totalExpenses, 500);
      expect(report.netIncome, -500);
      expect(report.transactionCount, 1);
      expect(report.averageExpense, 500);

      final wallet = Wallet.fromJson(
        (await wallets.get(testWalletId))!,
      );

      expect(wallet.balance, 1500);
      expect(await repository.list(), hasLength(1));
    });

    // TEST 7
    test('excludes soft-deleted transactions from reports', () async {
      await repository.add(
        makeTransaction(
          id: 'deletable-expense',
          type: EntryType.expense,
          amount: 400,
          date: DateTime(2026, 12, 14),
          categoryId: 'c-food',
        ),
      );

      await waitForDatabaseReport(
        container,
        month: december,
        condition: (report) => report.totalExpensesInPiasters == 40000,
      );

      final updatedReportFuture = waitForDatabaseReport(
        container,
        month: december,
        condition: (report) => report.isEmpty,
      );

      await repository.delete('deletable-expense');

      final report = await updatedReportFuture;

      expect(report.totalExpenses, 0);
      expect(report.netIncome, 0);
      expect(report.transactionCount, 0);
      expect(report.isEmpty, isTrue);

      // The repository must hide the deleted transaction.
      expect(
        await repository.getById('deletable-expense'),
        isNull,
      );

      expect(await repository.list(), isEmpty);

      // The physical database row must still exist.
      final deletedRow = await local.getRow(
        'transactions',
        'deletable-expense',
      );

      expect(deletedRow, isNotNull);
      expect(deletedRow!['deleted_at'], isNotNull);

      final wallet = Wallet.fromJson(
        (await wallets.get(testWalletId))!,
      );

      expect(wallet.balance, 2000);
    });

    // TEST 8
    test('moves an edited transaction between report months', () async {
      await repository.add(
        makeTransaction(
          id: 'movable-expense',
          type: EntryType.expense,
          amount: 600,
          date: DateTime(2026, 12, 14),
          categoryId: 'c-transport',
        ),
      );

      await waitForDatabaseReport(
        container,
        month: december,
        condition: (report) => report.totalExpensesInPiasters == 60000,
      );

      final decemberUpdate = waitForDatabaseReport(
        container,
        month: december,
        condition: (report) => report.isEmpty,
      );

      // Move the same transaction from December to November.
      await repository.update(
        makeTransaction(
          id: 'movable-expense',
          type: EntryType.expense,
          amount: 600,
          date: DateTime(2026, 11, 20),
          categoryId: 'c-transport',
        ),
      );

      final decemberReport = await decemberUpdate;

      expect(decemberReport.totalExpenses, 0);
      expect(decemberReport.transactionCount, 0);

      container.read(selectedReportMonthProvider.notifier).state = november;

      final novemberReport = await waitForDatabaseReport(
        container,
        month: november,
        condition: (report) => report.totalExpensesInPiasters == 60000,
      );

      expect(novemberReport.totalExpenses, 600);
      expect(novemberReport.transactionCount, 1);

      // Moving a date must not change the wallet balance.
      final wallet = Wallet.fromJson(
        (await wallets.get(testWalletId))!,
      );

      expect(wallet.balance, 1400);
      expect(await repository.list(), hasLength(1));
    });

    // TEST 9
    test('preserves monetary precision through real SQLite', () async {
      final amounts = [0.10, 0.20, 12.35, 49.99];

      for (int i = 0; i < amounts.length; i++) {
        await repository.add(
          makeTransaction(
            id: 'precision-expense-$i',
            type: EntryType.expense,
            amount: amounts[i],
            date: DateTime(2026, 12, 14),
            categoryId: 'c-food',
          ),
        );
      }

      final report = await waitForDatabaseReport(
        container,
        month: december,
        condition: (report) => report.transactionCount == amounts.length,
      );

      // EGP 62.64 = exactly 6264 piasters.
      expect(report.totalExpensesInPiasters, 6264);
      expect(report.netIncomeInPiasters, -6264);
      expect(report.transactionCount, 4);

      expect(report.totalExpenses, closeTo(62.64, 0.000001));

      final wallet = Wallet.fromJson(
        (await wallets.get(testWalletId))!,
      );

      expect(wallet.balance, closeTo(1937.36, 0.000001));
    });

    // TEST 10
    test('calculates historical reports across three months', () async {
      await seedHistoricalTransactions(repository);

      final decemberReport = await waitForDatabaseReport(
        container,
        month: december,
        condition: (report) => report.transactionCount == 5,
      );

      expect(decemberReport.totalIncome, 10000);
      expect(decemberReport.totalExpenses, 2500);
      expect(decemberReport.netIncome, 7500);
      expect(decemberReport.averageExpense, 625);

      container.read(selectedReportMonthProvider.notifier).state = november;

      final novemberReport = await waitForDatabaseReport(
        container,
        month: november,
        condition: (report) => report.transactionCount == 4,
      );

      expect(novemberReport.totalIncome, 9000);
      expect(novemberReport.totalExpenses, 3000);
      expect(novemberReport.netIncome, 6000);
      expect(novemberReport.averageExpense, 1000);

      container.read(selectedReportMonthProvider.notifier).state = october;

      final octoberReport = await waitForDatabaseReport(
        container,
        month: october,
        condition: (report) => report.transactionCount == 3,
      );

      expect(octoberReport.totalIncome, 8000);
      expect(octoberReport.totalExpenses, 2000);
      expect(octoberReport.netIncome, 6000);
      expect(octoberReport.averageExpense, 1000);

      final september = DateTime(2026, 9);

      container.read(selectedReportMonthProvider.notifier).state = september;

      final septemberReport = await waitForDatabaseReport(
        container,
        month: september,
      );

      expect(septemberReport.isEmpty, isTrue);

      final wallet = Wallet.fromJson(
        (await wallets.get(testWalletId))!,
      );

      expect(wallet.balance, 21500);
      expect(await repository.list(), hasLength(12));
    });

    // TEST 11
    test('separates transactions at exact month boundaries', () async {
      await repository.add(
        makeTransaction(
          id: 'nov-last-second',
          type: EntryType.expense,
          amount: 100,
          date: DateTime(2026, 11, 30, 23, 59, 59),
          categoryId: 'c-food',
        ),
      );

      await repository.add(
        makeTransaction(
          id: 'dec-first-second',
          type: EntryType.expense,
          amount: 200,
          date: DateTime(2026, 12, 1, 0, 0, 0),
          categoryId: 'c-food',
        ),
      );

      final decemberReport = await waitForDatabaseReport(
        container,
        month: december,
        condition: (report) => report.totalExpensesInPiasters == 20000,
      );

      expect(decemberReport.transactionCount, 1);
      expect(decemberReport.totalExpenses, 200);

      container.read(selectedReportMonthProvider.notifier).state = november;

      final novemberReport = await waitForDatabaseReport(
        container,
        month: november,
        condition: (report) => report.totalExpensesInPiasters == 10000,
      );

      expect(novemberReport.transactionCount, 1);
      expect(novemberReport.totalExpenses, 100);
    });

    // TEST 12
    test('separates transactions across a year boundary', () async {
      final january = DateTime(2027, 1);

      await repository.add(
        makeTransaction(
          id: 'last-2026-expense',
          type: EntryType.expense,
          amount: 150,
          date: DateTime(2026, 12, 31, 23, 59, 59),
          categoryId: 'c-shopping',
        ),
      );

      await repository.add(
        makeTransaction(
          id: 'first-2027-expense',
          type: EntryType.expense,
          amount: 250,
          date: DateTime(2027, 1, 1, 0, 0, 0),
          categoryId: 'c-shopping',
        ),
      );

      final decemberReport = await waitForDatabaseReport(
        container,
        month: december,
        condition: (report) => report.totalExpensesInPiasters == 15000,
      );

      expect(decemberReport.transactionCount, 1);
      expect(decemberReport.totalExpenses, 150);

      container.read(selectedReportMonthProvider.notifier).state = january;

      final januaryReport = await waitForDatabaseReport(
        container,
        month: january,
        condition: (report) => report.totalExpensesInPiasters == 25000,
      );

      expect(januaryReport.transactionCount, 1);
      expect(januaryReport.totalExpenses, 250);
    });

    // TEST 13
    test('calculates six-month comparison using real SQLite', () async {
      await seedHistoricalTransactions(repository);

      final reports = await waitForDatabaseComparison(
        container,
        condition: (reports) =>
            reports.length == 6 && reports.last.transactionCount == 5,
      );

      expect(reports, hasLength(6));

      expect(
        reports.map((report) => report.month).toList(),
        [
          DateTime(2026, 7),
          DateTime(2026, 8),
          DateTime(2026, 9),
          october,
          november,
          december,
        ],
      );

      for (final report in reports.take(3)) {
        expect(report.isEmpty, isTrue);
        expect(report.totalIncomeInPiasters, 0);
        expect(report.totalExpensesInPiasters, 0);
      }

      expect(reports[3].totalIncome, 8000);
      expect(reports[3].totalExpenses, 2000);

      expect(reports[4].totalIncome, 9000);
      expect(reports[4].totalExpenses, 3000);

      expect(reports[5].totalIncome, 10000);
      expect(reports[5].totalExpenses, 2500);

      final totalIncome = reports.fold<int>(
        0,
        (sum, report) => sum + report.totalIncomeInPiasters,
      );

      final totalExpenses = reports.fold<int>(
        0,
        (sum, report) => sum + report.totalExpensesInPiasters,
      );

      expect(totalIncome, 2700000);
      expect(totalExpenses, 750000);
    });

    // TEST 14
    test('preserves records when report providers are recreated', () async {
      await seedHistoricalTransactions(repository);

      final originalReport = await waitForDatabaseReport(
        container,
        month: december,
        condition: (report) => report.transactionCount == 5,
      );

      final reopenedContainer = ProviderContainer(
        overrides: [
          transactionRepositoryProvider.overrideWithValue(
            repository,
          ),
          selectedReportMonthProvider.overrideWith(
            (ref) => december,
          ),
        ],
      );

      try {
        final reopenedReport = await waitForDatabaseReport(
          reopenedContainer,
          month: december,
        );

        expect(
          reopenedReport.totalIncomeInPiasters,
          originalReport.totalIncomeInPiasters,
        );

        expect(
          reopenedReport.totalExpensesInPiasters,
          originalReport.totalExpensesInPiasters,
        );

        expect(
          reopenedReport.netIncomeInPiasters,
          originalReport.netIncomeInPiasters,
        );

        expect(
          reopenedReport.transactionCount,
          originalReport.transactionCount,
        );

        expect(await repository.list(), hasLength(12));
      } finally {
        reopenedContainer.dispose();
      }
    });

    // TEST 15
    test('reports include local transactions pending synchronization',
        () async {
      await repository.add(
        makeTransaction(
          id: 'offline-expense',
          type: EntryType.expense,
          amount: 350,
          date: DateTime(2026, 12, 14),
          categoryId: 'c-food',
        ),
      );

      final pending = await local.pendingChanges();

      final transactionChanges = pending
          .where(
            (change) =>
                change.entity == 'transactions' &&
                change.rowId == 'offline-expense',
          )
          .toList();

      expect(transactionChanges, hasLength(1));

      expect(
        transactionChanges.single.payload['amount'],
        350,
      );

      final report = await waitForDatabaseReport(
        container,
        month: december,
        condition: (report) => report.totalExpensesInPiasters == 35000,
      );

      expect(report.totalExpenses, 350);
      expect(report.transactionCount, 1);
      expect(report.netIncome, -350);

      final wallet = Wallet.fromJson(
        (await wallets.get(testWalletId))!,
      );

      expect(wallet.balance, 1650);

      // Reports must not require uploading the transaction.
      expect(
        await repository.getById('offline-expense'),
        isNotNull,
      );

      expect(
        (await local.pendingChanges()).where(
          (change) =>
              change.entity == 'transactions' &&
              change.rowId == 'offline-expense',
        ),
        hasLength(1),
      );
    });
  });

  // The in-memory integration test group ends above.
  // Test 16 has its own independent database setup and cleanup.
  // This prevents unnecessary simultaneous AppDatabase instances.

  // TEST 16
  test(
    'preserves financial records after closing and reopening SQLite',
    () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'fintrack_reports_test_',
      );

      final databaseFile = File(
        '${temporaryDirectory.path}${Platform.pathSeparator}reports.sqlite',
      );

      AppDatabase? persistentDatabase;
      ProviderContainer? persistentContainer;

      try {
        // STEP 1: Create a real file-backed SQLite database.
        persistentDatabase = AppDatabase(
          NativeDatabase(databaseFile),
        );

        final firstLocal = DriftLocalStore(
          persistentDatabase,
        );

        final firstWallets = SyncedTable(
          entity: 'wallets',
          local: firstLocal,
          currentUserId: () => testUserId,
        );

        final firstTransactions = SyncedTable(
          entity: 'transactions',
          local: firstLocal,
          currentUserId: () => testUserId,
        );

        final firstRepository = LocalTransactionRepository(
          transactions: firstTransactions,
          wallets: firstWallets,
        );

        // STEP 2: Create an opening wallet.
        const wallet = Wallet(
          id: testWalletId,
          name: 'Persistent Test Wallet',
          type: WalletType.cash,
          balance: 2000,
        );

        await firstWallets.save(wallet.toJson());

        // STEP 3: Insert the historical dataset.
        await seedHistoricalTransactions(
          firstRepository,
        );

        // STEP 4: Create and soft-delete a temporary expense.
        await firstRepository.add(
          makeTransaction(
            id: 'persistent-deleted-expense',
            type: EntryType.expense,
            amount: 400,
            date: DateTime(2026, 12, 14),
            categoryId: 'c-shopping',
          ),
        );

        await firstRepository.delete(
          'persistent-deleted-expense',
        );

        expect(
          await firstRepository.list(),
          hasLength(12),
        );

        final originalPendingChanges = await firstLocal.pendingChanges();

        expect(originalPendingChanges, hasLength(14));

        // STEP 5: Completely close the SQLite database.
        await persistentDatabase.close();
        persistentDatabase = null;

        expect(await databaseFile.exists(), isTrue);

        // STEP 6: Reopen the same database file.
        persistentDatabase = AppDatabase(
          NativeDatabase(databaseFile),
        );

        final reopenedLocal = DriftLocalStore(
          persistentDatabase,
        );

        final reopenedWallets = SyncedTable(
          entity: 'wallets',
          local: reopenedLocal,
          currentUserId: () => testUserId,
        );

        final reopenedTransactions = SyncedTable(
          entity: 'transactions',
          local: reopenedLocal,
          currentUserId: () => testUserId,
        );

        final reopenedRepository = LocalTransactionRepository(
          transactions: reopenedTransactions,
          wallets: reopenedWallets,
        );

        // STEP 7: Verify persisted transaction records.
        expect(
          await reopenedRepository.list(),
          hasLength(12),
        );

        expect(
          await reopenedRepository.getById('dec-income'),
          isNotNull,
        );

        expect(
          await reopenedRepository.getById(
            'persistent-deleted-expense',
          ),
          isNull,
        );

        // Verify the physical soft-deleted record.
        final deletedRow = await reopenedLocal.getRow(
          'transactions',
          'persistent-deleted-expense',
        );

        expect(deletedRow, isNotNull);
        expect(deletedRow!['deleted_at'], isNotNull);

        // STEP 8: Verify persisted wallet balance.
        final reopenedWallet = Wallet.fromJson(
          (await reopenedWallets.get(testWalletId))!,
        );

        expect(reopenedWallet.balance, 21500);

        // STEP 9: Verify the synchronization queue survives.
        final reopenedPendingChanges = await reopenedLocal.pendingChanges();

        expect(
          reopenedPendingChanges.length,
          originalPendingChanges.length,
        );

        final deletionChanges = reopenedPendingChanges.where(
          (change) =>
              change.entity == 'transactions' &&
              change.rowId == 'persistent-deleted-expense',
        );

        expect(deletionChanges, hasLength(1));

        expect(
          deletionChanges.single.payload['deleted_at'],
          isNotNull,
        );

        // STEP 10: Create fresh Reports providers.
        persistentContainer = ProviderContainer(
          overrides: [
            transactionRepositoryProvider.overrideWithValue(
              reopenedRepository,
            ),
            selectedReportMonthProvider.overrideWith(
              (ref) => december,
            ),
          ],
        );

        persistentContainer.listen(
          monthlyReportProvider,
          (previous, next) {},
        );

        // STEP 11: Reconstruct the December report.
        final report = await waitForDatabaseReport(
          persistentContainer,
          month: december,
          condition: (report) => report.transactionCount == 5,
        );

        expect(report.totalIncome, 10000);
        expect(report.totalExpenses, 2500);
        expect(report.netIncome, 7500);
        expect(report.averageExpense, 625);
        expect(report.transactionCount, 5);

        // STEP 12: Verify historical comparison.
        final comparison = await waitForDatabaseComparison(
          persistentContainer,
          condition: (reports) =>
              reports.length == 6 && reports.last.transactionCount == 5,
        );

        expect(comparison[3].totalIncome, 8000);
        expect(comparison[3].totalExpenses, 2000);

        expect(comparison[4].totalIncome, 9000);
        expect(comparison[4].totalExpenses, 3000);

        expect(comparison[5].totalIncome, 10000);
        expect(comparison[5].totalExpenses, 2500);
      } finally {
        // Always release resources and remove temporary files.
        persistentContainer?.dispose();

        try {
          await persistentDatabase?.close();
        } finally {
          await temporaryDirectory.delete(recursive: true);
        }
      }
    },
  );
}
