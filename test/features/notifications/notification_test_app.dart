import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/router/routes.dart';
import 'package:fintrack/core/theme/app_theme.dart';
import 'package:fintrack/features/auth/data/auth_service.dart';
import 'package:fintrack/features/auth/logic/auth_providers.dart';
import 'package:fintrack/features/budgets/data/mock_budget_repository.dart';
import 'package:fintrack/features/budgets/logic/budget_providers.dart';
import 'package:fintrack/features/notifications/data/notification_service.dart';
import 'package:fintrack/features/notifications/data/notification_settings.dart';
import 'package:fintrack/features/notifications/data/notification_settings_repository.dart';
import 'package:fintrack/features/notifications/logic/notification_providers.dart';
import 'package:fintrack/features/notifications/ui/notification_settings_screen.dart';
import 'package:fintrack/features/transactions/data/mock_transaction_repository.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'package:fintrack/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

// Shared setup for the Notification settings tests.

/// Pinned "today" (the mock budgets and profile are relative to it; see
/// test/features/budgets/budget_test_app.dart). The mock profile's allowance
/// day is the 1st. This month: Mobile 125% (exceeded), Overall 94% and
/// Groceries 91% (warnings).
final now = DateTime(2026, 12, 25, 12);

/// Fails every save (to see the switch go back).
class FailingSaveRepository extends MockNotificationSettingsRepository {
  @override
  Future<void> save(NotificationSettings settings) async => throw Exception('disk full');
}

/// Fails the first load, then works (for "Try again").
class FlakyLoadRepository extends MockNotificationSettingsRepository {
  int loads = 0;

  @override
  Future<NotificationSettings> load() async {
    loads++;
    if (loads == 1) throw Exception('storage unavailable');
    return super.load();
  }
}

const phone = Size(360, 900);
const landscape = Size(900, 1200);

/// A [ProviderScope] with the notification pieces replaced. [scopeKey] lets a
/// test "restart the app" by pumping a fresh scope over the old one.
Widget notificationApp({
  required NotificationSettingsRepository repo,
  required NotificationService service,
  required GoRouter router,
  Locale locale = const Locale('en'),
  Object? scopeKey,
  ProfileRepository? profiles,
}) =>
    ProviderScope(
      key: ValueKey(scopeKey ?? 'app'),
      overrides: [
        useMocksProvider.overrideWithValue(true),
        budgetClockProvider.overrideWithValue(() => now),
        transactionRepositoryProvider.overrideWithValue(MockTransactionRepository(now: now)),
        budgetRepositoryProvider.overrideWithValue(MockBudgetRepository(now: now)),
        if (profiles != null) profileRepositoryProvider.overrideWithValue(profiles),
        notificationSettingsRepositoryProvider.overrideWith((ref) async => repo),
        notificationServiceProvider.overrideWithValue(service),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );

GoRouter settingsRouter() => GoRouter(
      initialLocation: Routes.notificationSettings,
      routes: [
        GoRoute(
          path: Routes.notificationSettings,
          builder: (_, __) => const NotificationSettingsScreen(),
        ),
      ],
    );

Future<void> pumpSettings(
  WidgetTester tester, {
  NotificationSettingsRepository? repo,
  NotificationService? service,
  Locale locale = const Locale('en'),
  Size logicalSize = phone,
  bool settle = true,
  Object? scopeKey,
  ProfileRepository? profiles,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = logicalSize * 3;
  addTearDown(tester.view.reset);
  final router = settingsRouter();
  addTearDown(router.dispose);
  await tester.pumpWidget(notificationApp(
    repo: repo ?? MockNotificationSettingsRepository(),
    service: service ?? InMemoryNotificationService(),
    router: router,
    locale: locale,
    scopeKey: scopeKey,
    profiles: profiles,
  ));
  if (settle) await tester.pumpAndSettle();
}

Finder byKey(String key) => find.byKey(Key(key));

/// Whether the switch with this key is on.
bool isOn(WidgetTester tester, String key) => tester.widget<SwitchListTile>(byKey(key)).value;
