import 'dart:ui';

import 'package:flutter/foundation.dart' show debugPrint;

import '../../../core/utils/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../budgets/logic/budget_calculator.dart';
import '../../categories/data/category_models.dart';
import '../../categories/ui/category_labels.dart';
import '../../groups/logic/group_providers.dart';
import '../../recurring/data/recurring_models.dart';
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

  /// The bill reminder sync in progress; the next one waits for it, so two
  /// syncs never mix their cancels and schedules.
  Future<void> _billSync = Future.value();

  /// The same for settle-up reminders.
  Future<void> _settleUpSync = Future.value();

  AppLocalizations get _t {
    final l = locale();
    final supported = AppLocalizations.supportedLocales.any((s) => s.languageCode == l.languageCode);
    return lookupAppLocalizations(supported ? Locale(l.languageCode) : const Locale('en'));
  }

  /// bb3t notifications ll budget alerts that are due and not shown before.
  Future<void> sendBudgetNotices(BudgetOverview overview, NotificationSettings settings) async {
    if (!settings.budgetAlertsOn) return;// el switchs ma2fola: o2af
    try {
      final sent = await (_sentLoad ??= repository.loadSentAlerts());// hat elly etba3at abl kda
      final notices = budgetNoticesToSend(// es2al el planner file neb3at eh
        alerts: overview.alerts,// ehh el budgets elly wasalet 80% aw 100%
        settings: settings,// el switches bta3et el user (maftoo7 wla 2afel)
        alreadySent: sent,// el tanbehat de etb3tet abl kda
      );
      if (notices.isEmpty) return;// mfesh haga: o2af
      // Marked before the awaits below, so a second call can't repeat them.
      sent.addAll(notices.map((n) => n.key));// 3lm 3lehom ashan maytkrarosh

      final t = _t;
      final tag = locale().toLanguageTag();
      String egp(num v) => formatEgp(v, locale: tag);
      for (final n in notices) {// lef 3ala kol tanbeh
        final p = n.progress;
        final name = p.budget.isOverall// esm el budget
            ? t.overallBudget
            : switch (overview.categoriesById[p.budget.categoryId]) {
                final category? => categoryLabel(t, category),
                null => t.deletedCategory,
              };
        final exceeded = n.level == BudgetAlertLevel.exceeded;//bshof lw 3adet 100%?
        await service.show(// eb3ato delwa2ty
          id: budgetNoticeId(n.key), // rakam el notification |n.key= bywsf el notify
          channel: NotificationChannel.budgetAlerts,// no3 el notification |channel=android settings
          title: exceeded// el 3enwan 7asab el no3
              ? t.notifBudgetExceededTitle(name)
              : t.notifBudgetWarningTitle(name, (p.ratio * 100).floor()),
          body: exceeded// 3adet be kam, aw fadel kam
              ? t.notifBudgetExceededBody(egp(-p.remaining))
              : t.notifBudgetWarningBody(egp(p.remaining)),
        );
      }
      await repository.saveSentAlerts(sent);// e7faz elly etba3at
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

  /// Makes the scheduled bill reminders match [settings] and M2's recurring
  /// [rules]: none when the switch is off, otherwise one before each upcoming
  /// bill (see [billReminderTimes]). [categoriesById] names a bill that has no
  /// note or merchant.
  Future<void> syncBillReminders(
    NotificationSettings settings,
    List<RecurringRule> rules,
    Map<String, Category> categoriesById,
    DateTime now,
  ) =>
      _billSync = _billSync.then((_) => _syncBills(settings, rules, categoriesById, now));

  Future<void> _syncBills(
    NotificationSettings settings,
    List<RecurringRule> rules,
    Map<String, Category> categoriesById,
    DateTime now,
  ) async {
    try {
      for (var i = 0; i < billRemindersMax; i++) {
        await service.cancel(billReminderIdBase + i);
      }
      if (!settings.billReminders) return;

      final t = _t;
      final tag = locale().toLanguageTag();
      final reminders = billReminderTimes(now: now, rules: rules);
      for (var i = 0; i < reminders.length; i++) {
        final r = reminders[i];
        final name = _billName(t, r.rule, categoriesById) ?? t.notifBillFallbackName;
        await service.schedule(
          id: billReminderIdBase + i,
          channel: NotificationChannel.reminders,
          title: r.onDueDay ? t.notifBillTodayTitle(name) : t.notifBillTomorrowTitle(name),
          body: t.notifBillBody(formatEgp(r.rule.amount, locale: tag)),
          at: r.at,
        );
      }
    } catch (e) {
      debugPrint('Bill reminder failed: $e');
    }
  }

  /// Makes the scheduled settle-up reminders match [settings] and [debts], the
  /// groups the student owes money in: none when the switch is off or nothing
  /// is owed, otherwise one a week.
  Future<void> syncSettleUpReminders(
    NotificationSettings settings,
    List<GroupSummary> debts,
    DateTime now,
  ) =>
      _settleUpSync = _settleUpSync.then((_) => _syncSettleUp(settings, debts, now));

  Future<void> _syncSettleUp(
    NotificationSettings settings,
    List<GroupSummary> debts,
    DateTime now,
  ) async {
    try {
      for (var i = 0; i < settleUpRemindersAhead; i++) {
        await service.cancel(settleUpReminderIdBase + i);
      }
      if (!settings.settleUpReminders || debts.isEmpty) return;

      final t = _t;
      final owed = roundMoney(debts.fold<double>(0, (sum, d) => sum - d.myBalance));
      final amount = formatEgp(owed, locale: locale().toLanguageTag());
      final body = debts.length == 1
          ? t.notifSettleUpBodyOne(amount, debts.single.group.name)
          : t.notifSettleUpBodyMany(amount);
      final times = settleUpReminderTimes(now: now);
      for (var i = 0; i < times.length; i++) {
        await service.schedule(
          id: settleUpReminderIdBase + i,
          channel: NotificationChannel.reminders,
          title: t.notifSettleUpTitle,
          body: body,
          at: times[i],
        );
      }
    } catch (e) {
      debugPrint('Settle-up reminder failed: $e');
    }
  }

  static String? _billName(AppLocalizations t, RecurringRule r, Map<String, Category> categoriesById) {
    final category = categoriesById[r.categoryId];
    for (final s in [r.note, r.merchant, if (category != null) categoryLabel(t, category)]) {
      if (s != null && s.trim().isNotEmpty) return s.trim();
    }
    return null;
  }
}
