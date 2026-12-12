import 'package:fintrack/features/budgets/data/budget_models.dart';
import 'package:fintrack/features/budgets/logic/budget_calculator.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/notifications/data/notification_service.dart';
import 'package:fintrack/features/notifications/data/notification_settings.dart';
import 'package:fintrack/features/notifications/data/notification_settings_repository.dart';
import 'package:fintrack/features/notifications/logic/notification_dispatcher.dart';
import 'package:fintrack/features/notifications/logic/notification_planner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final month = DateTime(2026, 12);

BudgetProgress progress(String id, double spent, {double limit = 100, String? category}) =>
    BudgetProgress(
      budget: Budget(id: id, categoryId: category, month: month, limitAmount: limit),
      spent: spent,
    );

BudgetOverview overview(List<BudgetProgress> all, {Map<String, Category> categories = const {}}) =>
    BudgetOverview(
      month: month,
      isCurrentMonth: true,
      overall: null,
      categoryBudgets: all,
      alerts: alertsFor(all),
      safeToSpend: null,
      categoriesById: categories,
      availableCategories: const [],
    );

const food = Category(id: 'food', name: 'Food', type: EntryType.expense, icon: 'restaurant');
const both = NotificationSettings(budgetAlert80: true, budgetAlert100: true);

void main() {
  late InMemoryNotificationService service;
  late MockNotificationSettingsRepository repo;
  var locale = const Locale('en');

  NotificationDispatcher dispatcher() =>
      NotificationDispatcher(service: service, repository: repo, locale: () => locale);

  setUp(() {
    service = InMemoryNotificationService();
    repo = MockNotificationSettingsRepository();
    locale = const Locale('en');
  });

  group('budget alerts', () {
    test('warning and exceeded notices say which budget and how much', () async {
      await dispatcher().sendBudgetNotices(
        overview([
          progress('b-food', 85, category: 'food'),
          progress('b-all', 130), // overall budget
        ], categories: {'food': food}),
        both,
      );
      final titles = service.shown.map((n) => n.title).toList();
      expect(titles, ['Overall budget budget used up', 'Food is at 85%']);
      expect(service.shown[0].body, "You're EGP 30.00 over this month.");
      expect(service.shown[1].body, 'EGP 15.00 left in this budget.');
    });

    test('the same alert is shown once, even if asked again and again', () async {
      final d = dispatcher();
      final o = overview([progress('b-food', 85, category: 'food')], categories: {'food': food});
      await Future.wait([d.sendBudgetNotices(o, both), d.sendBudgetNotices(o, both)]);
      await d.sendBudgetNotices(o, both);
      expect(service.shown, hasLength(1));
    });

    test('and once after a restart (sent alerts are stored)', () async {
      final o = overview([progress('b-food', 85, category: 'food')], categories: {'food': food});
      await dispatcher().sendBudgetNotices(o, both);
      await dispatcher().sendBudgetNotices(o, both); // a new dispatcher = a new app run
      expect(service.shown, hasLength(1));
    });

    test('going from 80% to 100% sends a second, different alert', () async {
      final d = dispatcher();
      await d.sendBudgetNotices(overview([progress('b', 85, category: 'food')], categories: {'food': food}), both);
      await d.sendBudgetNotices(overview([progress('b', 110, category: 'food')], categories: {'food': food}), both);
      expect(service.shown.map((n) => n.title), ['Food is at 85%', 'Food budget used up']);
    });

    test('with the switches off nothing is shown or remembered', () async {
      await dispatcher().sendBudgetNotices(
          overview([progress('b', 95, category: 'food')]), const NotificationSettings());
      expect(service.shown, isEmpty);
      expect(await repo.loadSentAlerts(), isEmpty);
    });

    test('a deleted category gets a neutral name', () async {
      await dispatcher().sendBudgetNotices(overview([progress('b', 95, category: 'gone')]), both);
      expect(service.shown.single.title, 'Deleted category is at 95%');
    });

    test('Arabic text when the app is in Arabic; unsupported languages fall back to English',
        () async {
      locale = const Locale('ar');
      await dispatcher().sendBudgetNotices(
          overview([progress('b', 85, category: 'food')], categories: {'food': food}), both);
      expect(service.shown.single.title, 'Food وصلت 85٪');

      locale = const Locale('fr');
      await dispatcher().sendBudgetNotices(
          overview([progress('c', 85, category: 'food')], categories: {'food': food}), both);
      expect(service.shown.last.title, 'Food is at 85%');
    });

    test('a failing notification service never throws', () async {
      final d = NotificationDispatcher(
          service: _ThrowingService(), repository: repo, locale: () => locale);
      await d.sendBudgetNotices(overview([progress('b', 95, category: 'food')]), both);
    });
  });

  group('allowance reminder', () {
    final today = DateTime(2026, 12, 25, 12);
    const on = NotificationSettings(allowanceReminder: true);

    test('schedules the next six allowance days at 9:00', () async {
      await dispatcher().syncAllowanceReminders(on, 1, today);
      expect(service.scheduled, hasLength(allowanceRemindersAhead));
      expect(service.scheduled[allowanceReminderIdBase]!.at, DateTime(2027, 1, 1, 9));
      expect(service.scheduled[allowanceReminderIdBase + 5]!.at, DateTime(2027, 6, 1, 9));
      expect(service.scheduled[allowanceReminderIdBase]!.title, "It's allowance day");
    });

    test('turning it off removes them all', () async {
      final d = dispatcher();
      await d.syncAllowanceReminders(on, 1, today);
      await d.syncAllowanceReminders(const NotificationSettings(), 1, today);
      expect(service.scheduled, isEmpty);
    });

    test('a changed allowance day replaces the old reminders (no duplicates)', () async {
      final d = dispatcher();
      await d.syncAllowanceReminders(on, 1, today);
      await d.syncAllowanceReminders(on, 10, today);
      expect(service.scheduled, hasLength(allowanceRemindersAhead));
      expect(service.scheduled[allowanceReminderIdBase]!.at, DateTime(2027, 1, 10, 9));
    });

    test('no allowance day known: nothing is scheduled', () async {
      await dispatcher().syncAllowanceReminders(on, null, today);
      expect(service.scheduled, isEmpty);
    });

    test('Arabic text', () async {
      locale = const Locale('ar');
      await dispatcher().syncAllowanceReminders(on, 1, today);
      expect(service.scheduled[allowanceReminderIdBase]!.title, 'النهارده يوم المصروف');
    });
  });
}

class _ThrowingService extends InMemoryNotificationService {
  @override
  Future<void> show({
    required int id,
    required NotificationChannel channel,
    required String title,
    required String body,
  }) async =>
      throw Exception('no permission');
}
