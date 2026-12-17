import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers.dart';
import '../../../core/settings/settings_providers.dart';
import '../../auth/logic/auth_providers.dart';
import '../../budgets/data/budget_models.dart';
import '../../budgets/logic/budget_providers.dart';
import '../../categories/data/category_models.dart';
import '../../categories/logic/category_providers.dart';
import '../../recurring/logic/recurring_providers.dart';
import '../data/notification_service.dart';
import '../data/notification_settings.dart';
import '../data/notification_settings_repository.dart';
import 'notification_dispatcher.dart';

/// Mock mode / tests: in memory. Otherwise the phone's shared_preferences.
final notificationSettingsRepositoryProvider =
    FutureProvider<NotificationSettingsRepository>((ref) async {
  if (ref.watch(useMocksProvider)) return MockNotificationSettingsRepository();
  return LocalNotificationSettingsRepository(await SharedPreferences.getInstance());
});

/// Mock mode, tests and platforms without local notifications (web, desktop):
/// in memory. Otherwise the real plugin (Android, iOS).
final notificationServiceProvider = Provider<NotificationService>((ref) {
  final supported =
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
  if (ref.watch(useMocksProvider) || !supported) return InMemoryNotificationService();
  return LocalNotificationService();
});

/// Null until the settings storage is ready.
final notificationDispatcherProvider = Provider<NotificationDispatcher?>((ref) {
  final repo = ref.watch(notificationSettingsRepositoryProvider).valueOrNull;
  if (repo == null) return null;
  return NotificationDispatcher(
    service: ref.watch(notificationServiceProvider),
    repository: repo,
    // read, not watch: a language change shouldn't rebuild the dispatcher.
    locale: () => ref.read(localeProvider) ?? PlatformDispatcher.instance.locale,
  );
});

/// What happened when a switch was flipped.
enum ToggleResult { saved, permissionDenied, failed }

/// The four switches, saved as soon as they change.
class NotificationSettingsController extends AsyncNotifier<NotificationSettings> {
  @override
  Future<NotificationSettings> build() async =>
      (await ref.watch(notificationSettingsRepositoryProvider.future)).load();

  /// Turning a switch on first asks the phone for permission; if it says no,
  /// the switch stays off. If saving fails, the switch goes back.
  Future<ToggleResult> toggle(NotificationToggle which, bool on) async {
    final current = state.valueOrNull;
    if (current == null) return ToggleResult.failed;
    if (current.valueOf(which) == on) return ToggleResult.saved;

    if (on) {
      final allowed = await ref.read(notificationServiceProvider).requestPermission();
      if (!allowed) return ToggleResult.permissionDenied;
    }

    final next = current.withToggle(which, on);
    state = AsyncData(next); // the switch moves right away
    try {
      await (await ref.read(notificationSettingsRepositoryProvider.future)).save(next);
      return ToggleResult.saved;
    } catch (_) {
      state = AsyncData(current);
      return ToggleResult.failed;
    }
  }
}

final notificationSettingsProvider =
    AsyncNotifierProvider<NotificationSettingsController, NotificationSettings>(
        NotificationSettingsController.new);

/// Keeps the scheduled allowance reminders in step with the switch and the
/// student's allowance day.
final allowanceReminderSyncProvider = Provider<void>((ref) {
  final settings = ref.watch(notificationSettingsProvider).valueOrNull;
  final dispatcher = ref.watch(notificationDispatcherProvider);
  if (settings == null || dispatcher == null) return;
  final day = ref.watch(myProfileProvider).valueOrNull?.allowanceDay;
  final now = ref.watch(budgetClockProvider)();
  unawaited(dispatcher.syncAllowanceReminders(settings, day, now));
});

/// Shows a notification when this month's budgets cross 80% / 100%.
final budgetAlertWatcherProvider = Provider<void>((ref) {
  final settings = ref.watch(notificationSettingsProvider).valueOrNull;
  final dispatcher = ref.watch(notificationDispatcherProvider);
  if (settings == null || dispatcher == null || !settings.budgetAlertsOn) return;
  final now = ref.watch(budgetClockProvider)();
  final overview = ref.watch(budgetOverviewProvider(monthOf(now))).valueOrNull;
  if (overview == null) return;
  unawaited(dispatcher.sendBudgetNotices(overview, settings));
});

/// Keeps the scheduled bill reminders in step with the switch and M2's
/// recurring rules (re-planned whenever a rule is added, edited, paused,
/// deleted or moved on to its next date).
final billReminderSyncProvider = Provider<void>((ref) {
  final settings = ref.watch(notificationSettingsProvider).valueOrNull;
  final dispatcher = ref.watch(notificationDispatcherProvider);
  if (settings == null || dispatcher == null) return;
  final now = ref.watch(budgetClockProvider)();
  if (!settings.billReminders) {
    // Switch off: nothing to read, just clear what was scheduled.
    unawaited(dispatcher.syncBillReminders(settings, const [], const {}, now));
    return;
  }
  final rules = ref.watch(recurringRulesProvider).valueOrNull;
  if (rules == null) return; // still loading: keep what's scheduled for now
  final categories = ref.watch(categoriesProvider(EntryType.expense)).valueOrNull ?? const [];
  unawaited(dispatcher.syncBillReminders(
    settings,
    rules,
    {for (final c in categories) c.id: c},
    now,
  ));
});

/// Watched once by the app so the jobs above keep running.
final notificationCoordinatorProvider = Provider<void>((ref) {
  ref.watch(allowanceReminderSyncProvider);
  ref.watch(billReminderSyncProvider);
  ref.watch(budgetAlertWatcherProvider);
});
