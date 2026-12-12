import 'package:fintrack/app.dart';
import 'package:fintrack/core/providers.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/transactions/data/mock_transaction_repository.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/transactions/ui/transaction_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  AppTransaction tx({String? note, String? merchant, double amount = 50, DateTime? at}) =>
      AppTransaction(
        id: 't',
        walletId: 'w-cash',
        type: EntryType.expense,
        amount: amount,
        note: note,
        merchant: merchant,
        occurredAt: at ?? DateTime(2026, 12, 5, 12),
      );

  group('TransactionFilter', () {
    test('search ignores case and Arabic spelling variants', () {
      expect(const TransactionFilter(search: ' UBER ').matches(tx(note: 'Uber to campus')), isTrue);
      expect(const TransactionFilter(search: 'قهوه').matches(tx(note: 'قَهْوة')), isTrue);
      expect(const TransactionFilter(search: 'اوبر').matches(tx(merchant: 'أوبر')), isTrue);
      expect(const TransactionFilter(search: 'metro').matches(tx(note: 'Uber')), isFalse);
    });

    test('from is inclusive, to is exclusive', () {
      final f = TransactionFilter(from: DateTime(2026, 12, 5), to: DateTime(2026, 12, 6));
      expect(f.matches(tx(at: DateTime(2026, 12, 5))), isTrue);
      expect(f.matches(tx(at: DateTime(2026, 12, 5, 23, 59))), isTrue);
      expect(f.matches(tx(at: DateTime(2026, 12, 6))), isFalse);
    });

    test('amount limits are inclusive', () {
      const f = TransactionFilter(minAmount: 50, maxAmount: 100);
      expect(f.matches(tx(amount: 50)), isTrue);
      expect(f.matches(tx(amount: 100)), isTrue);
      expect(f.matches(tx(amount: 100.01)), isFalse);
    });

    test('copyWith can clear a value; activeCount counts ranges once', () {
      const f = TransactionFilter(walletId: 'w', minAmount: 1, maxAmount: 2, search: 'x');
      expect(f.activeCount, 2);
      final cleared = f.copyWith(walletId: () => null);
      expect(cleared.walletId, isNull);
      expect(cleared.search, 'x');
      expect(cleared.activeCount, 1);
    });
  });

  test('watchAll emits every transaction newest first, and again on change', () async {
    final repo = MockTransactionRepository();
    final before = await repo.watchAll().first;
    for (var i = 1; i < before.length; i++) {
      expect(before[i].occurredAt.isAfter(before[i - 1].occurredAt), isFalse);
    }
    final lengths = repo.watchAll().map((l) => l.length);
    final done = expectLater(lengths, emitsInOrder([before.length, before.length - 1]));
    await pumpEventQueue();
    await repo.delete(before.first.id);
    await done;
  });

  group('search screen', () {
    Future<void> openSearch(WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [useMocksProvider.overrideWithValue(true)],
          child: const FinTrackApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('home-search')));
      await tester.pumpAndSettle();
    }

    testWidgets('typing narrows the list', (tester) async {
      await openSearch(tester);
      await tester.enterText(find.byKey(const Key('tx-search')), 'uber');
      await tester.pumpAndSettle();
      expect(find.byType(TransactionTile), findsOneWidget);
      expect(find.text('Uber to campus'), findsOneWidget);
      expect(find.text('1 result'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('tx-search')), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No transactions match your search.'), findsOneWidget);
    });

    testWidgets('applies filters from the sheet, then clears them', (tester) async {
      await openSearch(tester);
      await tester.tap(find.byKey(const Key('open-filters')));
      await tester.pumpAndSettle();

      // Min above max is rejected and the sheet stays open.
      await tester.enterText(find.byKey(const Key('filter-min')), '500');
      await tester.enterText(find.byKey(const Key('filter-max')), '100');
      await tester.tap(find.byKey(const Key('apply-filters')));
      await tester.pumpAndSettle();
      expect(find.text('Min must not be more than max'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('filter-max')), '');
      await tester.tap(find.text('Income').last);
      await tester.tap(find.byKey(const Key('apply-filters')));
      await tester.pumpAndSettle();
      expect(find.text('Monthly allowance'), findsOneWidget);
      expect(find.text('Rent share'), findsNothing);
      expect(find.byType(InputChip), findsNWidgets(2));

      await tester.tap(find.text('Clear all'));
      await tester.pumpAndSettle();
      expect(find.byType(InputChip), findsNothing);
      expect(find.text('Talabat order'), findsOneWidget);
    });
  });
}
