import 'package:fintrack/app.dart';
import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/router/app_router.dart';
import 'package:fintrack/core/router/routes.dart';
import 'package:fintrack/core/settings/settings_providers.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/transactions/ui/transaction_tile.dart';
import 'package:fintrack/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Default categories are stored in English, so every screen has to translate
/// them itself when the app is in Arabic.
void main() {
  const food = Category(id: 'f', name: 'Food & Drinks', type: EntryType.expense, isDefault: true);

  Future<void> showTile(WidgetTester tester, Category category, {String? note}) => tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: TransactionTile(
              tx: AppTransaction(
                id: '1',
                walletId: 'w',
                type: EntryType.expense,
                amount: 80,
                occurredAt: DateTime(2026, 12, 28),
                categoryId: category.id,
                note: note,
              ),
              category: category,
              amount: '80',
              onTap: () {},
            ),
          ),
        ),
      );

  testWidgets('a row with no note shows the translated category once', (tester) async {
    await showTile(tester, food);
    expect(find.textContaining('طعام ومشروبات'), findsOneWidget);
    expect(find.textContaining('Food'), findsNothing);
  });

  testWidgets('a row with a note keeps the note and translates the category', (tester) async {
    await showTile(tester, food, note: 'Koshary');
    expect(find.text('Koshary'), findsOneWidget);
    expect(find.textContaining('طعام ومشروبات · '), findsOneWidget);
  });

  testWidgets("the user's own category stays as typed", (tester) async {
    await showTile(tester, const Category(id: 'x', name: 'Gym', type: EntryType.expense));
    expect(find.text('Gym'), findsOneWidget);
  });

  Future<void> open(WidgetTester tester, String route) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        useMocksProvider.overrideWithValue(true),
        localeProvider.overrideWith((ref) => const Locale('ar')),
      ],
      child: const FinTrackApp(),
    ));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(FinTrackApp)));
    container.read(routerProvider).go(route);
    await tester.pumpAndSettle();
  }

  for (final route in [Routes.addTransaction, Routes.addRecurring]) {
    testWidgets('the category choices are translated on $route', (tester) async {
      await open(tester, route);
      expect(find.widgetWithText(ChoiceChip, 'طعام ومشروبات'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Food & Drinks'), findsNothing);
    });
  }

  testWidgets('the search filter and its chip are translated', (tester) async {
    await open(tester, Routes.searchTransactions);
    await tester.tap(find.byKey(const Key('open-filters')));
    await tester.pumpAndSettle();
    final choice = find.widgetWithText(ChoiceChip, 'طعام ومشروبات');
    await tester.ensureVisible(choice);
    await tester.tap(choice);
    await tester.pumpAndSettle();
    await tester.tap(find.text(lookupAppLocalizations(const Locale('ar')).applyFilters));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'طعام ومشروبات'), findsOneWidget);
  });
}
