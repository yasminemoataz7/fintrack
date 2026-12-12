import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../../core/utils/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../budgets/logic/budget_calculator.dart';
import '../data/notification_service.dart';
import '../data/notification_settings.dart';
import '../data/notification_settings_repository.dart';
import 'notification_planner.dart';

/// Turns the planner's decisions into notifications: writes the text in the
/// student's language, hands it to the [NotificationService], and remembers
/// which budget alerts were already shown. Never throws: a failed
/// notification must not break the app.
class NotificationDispatcher {
  NotificationDispatcher({
    required this.service,
    required this.repository,
    required this.locale,
  });

  final NotificationService service;
  final NotificationSettingsRepository repository;

  /// The app's language right now (the phone's language if not chosen).
  final Locale Function() locale;

  Future<Set<String>>? _sentLoad;

  AppLocalizations get _t {
    final l = locale();
    final supported = AppLocalizations.supportedLocales.any((s) => s.languageCode == l.languageCode);
    return lookupAppLocalizations(supported ? Locale(l.languageCode) : const Locale('en'));
  }

  /// Shows the budget alerts that are due and not shown before.
  Future<void> sendBudgetNotices(BudgetOverview overview, NotificationSettings settings) async {
    if (!settings.budgetAlertsOn) return;
    try {
      final sent = await (_sentLoad ??= repository.loadSentAlerts());
      final notices = budgetNoticesToSend(
        alerts: overview.alerts,
        settings: settings,
        alreadySent: sent,
      );
      if (notices.isEmpty) return;
      // Marked before the awaits below, so a second call can't repeat them.
      sent.addAll(notices.map((n) => n.key));

      final t = _t;
      final tag = locale().toLanguageTag();
      String egp(num v) => formatEgp(v, locale: tag);
      for (final n in notices) {
        final p = n.progress;
        final name = p.budget.isOverall
            ? t.overallBudget
            : overview.categoriesById[p.budget.categoryId]?.name ?? t.deletedCategory;
        final exceeded = n.level == BudgetAlertLevel.exceeded;
        await service.show(
          id: budgetNoticeId(n.key),
          channel: NotificationChannel.budgetAlerts,
          title: exceeded
              ? t.notifBudgetExceededTitle(name)
              : t.notifBudgetWarningTitle(name, (p.ratio * 100).floor()),
          body: exceeded
              ? t.notifBudgetExceededBody(egp(-p.remaining))
              : t.notifBudgetWarningBody(egp(p.remaining)),
        );
      }
      await repository.saveSentAlerts(sent);
    } catch (e) {
      debugPrint('Budget notification failed: $e');
    }
  }

  /// Makes the scheduled allowance reminders match [settings]: none when the
  /// switch is off or the allowance day is unknown, otherwise the next few.
  Future<void> syncAllowanceReminders(
    NotificationSettings settings,
    int? allowanceDay,
    DateTime now,
  ) async {
    try {
      for (var i = 0; i < allowanceRemindersAhead; i++) {
        await service.cancel(allowanceReminderIdBase + i);
      }
      if (!settings.allowanceReminder || allowanceDay == null) return;

      final t = _t;
      final times = allowanceReminderTimes(now: now, allowanceDay: allowanceDay);
      for (var i = 0; i < times.length; i++) {
        await service.schedule(
          id: allowanceReminderIdBase + i,
          channel: NotificationChannel.reminders,
          title: t.notifAllowanceTitle,
          body: t.notifAllowanceBody,
          at: times[i],
        );
      }
    } catch (e) {
      debugPrint('Allowance reminder failed: $e');
    }
  }
}
