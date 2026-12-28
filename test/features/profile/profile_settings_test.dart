import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/settings/settings_providers.dart';
import 'package:fintrack/core/theme/app_theme.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/categories/data/mock_category_repository.dart';
import 'package:fintrack/features/categories/logic/category_providers.dart';
import 'package:fintrack/features/categories/ui/category_icons.dart';
import 'package:fintrack/features/categories/ui/category_labels.dart';
import 'package:fintrack/features/profile/ui/categories_manager_screen.dart';
import 'package:fintrack/features/profile/ui/settings_screen.dart';
import 'package:fintrack/l10n/app_localizations.dart';
import 'package:fintrack/l10n/app_localizations_ar.dart';
import 'package:fintrack/l10n/app_localizations_en.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Finder byKey(String k) => find.byKey(Key(k));

/// Like the real app: theme + language come from the providers.
class _App extends ConsumerWidget {
  const _App(this.home);
  final Widget home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(settingsPersistenceProvider);
    return MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      locale: ref.watch(localeProvider) ?? const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home,
    );
  }
}

Future<void> pump(WidgetTester tester, Widget home,
    {SharedPreferences? prefs, MockCategoryRepository? categories, Locale? locale}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(400, 1600) * 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      if (locale != null) localeProvider.overrideWith((_) => locale),
      useMocksProvider.overrideWithValue(true),
      sharedPreferencesProvider.overrideWithValue(prefs),
      categoryRepositoryProvider.overrideWithValue(categories ?? MockCategoryRepository()),
    ],
    child: _App(home),
  ));
  await tester.pumpAndSettle();
}

void main() {
  group('settings', () {
    testWidgets('dark mode and Arabic are applied and saved on the phone', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await pump(tester, const SettingsScreen(), prefs: prefs);

      await tester.tap(byKey('theme-dark'));
      await tester.pumpAndSettle();
      expect(Theme.of(tester.element(byKey('theme-dark'))).brightness, Brightness.dark);
      expect(prefs.getString('settings.themeMode'), 'dark');

      await tester.tap(byKey('lang-ar'));
      await tester.pumpAndSettle();
      expect(find.text('الإعدادات'), findsOneWidget);
      expect(prefs.getString('settings.locale'), 'ar');

      await tester.tap(byKey('lang-system'));
      await tester.pumpAndSettle();
      expect(prefs.getString('settings.locale'), 'system');
    });

    testWidgets('saved choices are loaded on start', (tester) async {
      SharedPreferences.setMockInitialValues({'settings.themeMode': 'dark', 'settings.locale': 'ar'});
      final prefs = await SharedPreferences.getInstance();
      await pump(tester, const SettingsScreen(), prefs: prefs);
      expect(find.text('الإعدادات'), findsOneWidget);
      expect(Theme.of(tester.element(byKey('theme-dark'))).brightness, Brightness.dark);
    });

    testWidgets('works without saved settings (tests, first run)', (tester) async {
      await pump(tester, const SettingsScreen());
      expect(find.text('Settings'), findsOneWidget);
      expect(find.descendant(of: byKey('theme-system'), matching: find.byIcon(Icons.check_circle)),
          findsOneWidget);
    });
  });

  group('category name validation', () {
    final t = AppLocalizationsEn();
    const existing = [
      Category(id: 'c1', name: 'Food & Drinks', type: EntryType.expense, isDefault: true),
      Category(id: 'c2', name: 'Gym', type: EntryType.expense),
    ];

    test('required, max 30 characters, no duplicates (any case)', () {
      expect(validateCategoryName(t, '  ', sameType: existing), t.categoryNameRequired);
      expect(validateCategoryName(t, 'x' * 31, sameType: existing), t.nameTooLong(30));
      expect(validateCategoryName(t, 'food & drinks', sameType: existing), t.categoryNameTaken);
      expect(validateCategoryName(t, 'Coffee', sameType: existing), isNull);
    });

    test('editing a category may keep its own name', () {
      expect(validateCategoryName(t, 'Gym', sameType: existing, editingId: 'c2'), isNull);
    });
  });

  group('categories manager', () {
    testWidgets('add a custom category, then delete it', (tester) async {
      final repo = MockCategoryRepository();
      await pump(tester, const CategoriesManagerScreen(), categories: repo);
      expect(find.text('Food & Drinks'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsWidgets); // defaults are locked

      await tester.tap(byKey('category-fab'));
      await tester.pumpAndSettle();
      await tester.enterText(byKey('category-name'), 'groceries'); // a default exists
      await tester.tap(byKey('category-save'));
      await tester.pumpAndSettle();
      expect(find.text('You already have a category with this name.'), findsOneWidget);

      await tester.enterText(byKey('category-name'), 'Coffee');
      await tester.tap(byKey('icon-local_cafe'));
      await tester.tap(byKey('category-save'));
      await tester.pumpAndSettle();

      final added = (await repo.getCategories()).firstWhere((c) => c.name == 'Coffee');
      expect(added.icon, 'local_cafe');
      expect(added.type, EntryType.expense);
      expect(byKey('category-${added.id}'), findsOneWidget);

      await tester.tap(byKey('category-delete-${added.id}'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('category-delete-confirm'));
      await tester.pumpAndSettle();
      expect(byKey('category-${added.id}'), findsNothing);
    });

    testWidgets('default names are translated, own names stay as typed', (tester) async {
      final repo = MockCategoryRepository();
      await repo.addCategory(name: 'Gym', type: EntryType.expense, icon: 'more_horiz');
      await pump(tester, const CategoriesManagerScreen(), categories: repo, locale: const Locale('ar'));
      expect(find.text('طعام ومشروبات'), findsOneWidget);
      expect(find.text('Food & Drinks'), findsNothing);
      expect(find.text('Gym'), findsOneWidget);
    });

    test('every default category and icon has its own text in both languages', () {
      final en = AppLocalizationsEn(), ar = AppLocalizationsAr();
      for (final c in defaultCategories) {
        expect(categoryLabel(en, c), c.name);
        expect(categoryLabel(ar, c), isNot(c.name), reason: c.name);
      }
      for (final icon in pickableCategoryIconNames) {
        expect(en.categoryIconName(icon), isNot('Icon'), reason: icon);
        expect(ar.categoryIconName(icon), isNot('أيقونة'), reason: icon);
      }
    });

    testWidgets('icons have names for screen readers', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, const CategoriesManagerScreen());
      await tester.tap(byKey('category-fab'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Coffee'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('income tab adds income categories', (tester) async {
      final repo = MockCategoryRepository();
      await pump(tester, const CategoriesManagerScreen(), categories: repo);
      await tester.tap(byKey('cat-tab-income'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('category-fab'));
      await tester.pumpAndSettle();
      await tester.enterText(byKey('category-name'), 'Scholarship');
      await tester.tap(byKey('category-save'));
      await tester.pumpAndSettle();
      final added = (await repo.getCategories()).firstWhere((c) => c.name == 'Scholarship');
      expect(added.type, EntryType.income);
    });

    testWidgets('cancelling the delete keeps the category', (tester) async {
      final repo = MockCategoryRepository();
      final gym = await repo.addCategory(name: 'Gym', type: EntryType.expense, icon: 'more_horiz');
      await pump(tester, const CategoriesManagerScreen(), categories: repo);

      await tester.tap(byKey('category-delete-${gym.id}'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this category?'), findsOneWidget);
      await tester.tap(byKey('category-delete-cancel'));
      await tester.pumpAndSettle();
      expect(byKey('category-${gym.id}'), findsOneWidget);
      expect((await repo.getCategories()).any((c) => c.id == gym.id), isTrue);
    });

    testWidgets('edit the name and icon of a custom category', (tester) async {
      final repo = MockCategoryRepository();
      final gym = await repo.addCategory(name: 'Gym', type: EntryType.expense, icon: 'more_horiz');
      await pump(tester, const CategoriesManagerScreen(), categories: repo);

      await tester.tap(byKey('category-${gym.id}'));
      await tester.pumpAndSettle();
      await tester.enterText(byKey('category-name'), 'Coffee');
      await tester.tap(byKey('icon-local_cafe'));
      await tester.tap(byKey('category-save'));
      await tester.pumpAndSettle();

      final saved = (await repo.getCategories()).firstWhere((c) => c.id == gym.id);
      expect((saved.name, saved.icon, saved.type), ('Coffee', 'local_cafe', EntryType.expense));
      expect(find.text('Coffee'), findsOneWidget);
    });

    testWidgets('default categories have no delete button and do not open the editor', (tester) async {
      final repo = MockCategoryRepository();
      await pump(tester, const CategoriesManagerScreen(), categories: repo);
      final food = (await repo.getCategories()).firstWhere((c) => c.name == 'Food & Drinks');
      expect(byKey('category-delete-${food.id}'), findsNothing);
      await tester.tap(byKey('category-${food.id}'));
      await tester.pumpAndSettle();
      expect(byKey('category-name'), findsNothing);
    });
  });
}
