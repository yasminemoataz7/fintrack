import 'package:fintrack/core/providers.dart';
import 'package:fintrack/features/budgets/data/mock_budget_repository.dart';
import 'package:fintrack/features/budgets/logic/budget_providers.dart';
import 'package:fintrack/features/notifications/data/notification_service.dart';
import 'package:fintrack/features/notifications/data/notification_settings.dart';
import 'package:fintrack/features/notifications/data/notification_settings_repository.dart';
import 'package:fintrack/features/notifications/logic/notification_planner.dart';
import 'package:fintrack/features/notifications/logic/notification_providers.dart';
import 'package:fintrack/features/recurring/data/recurring_models.dart';
import 'package:fintrack/features/recurring/data/recurring_rule_repository.dart';
import 'package:fintrack/features/recurring/logic/recurring_providers.dart';
import 'package:fintrack/features/transactions/data/mock_transaction_repository.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'notification_test_app.dart' show now;

/// The part the app mounts once (notificationCoordinatorProvider): the switches
/// make real notifications happen, using this month's mock budgets.
void main() {
  late InMemoryNotificationService service;
  late MockNotificationSettingsRepository repo;
  late MockRecurringRuleRepository rules;
  late ProviderContainer container;

  setUp(() {
    service = InMemoryNotificationService();
    repo = MockNotificationSettingsRepository();
    // Mock bills: Rent share EGP 2,000 due Jan 5, Vodafone recharge EGP 150
    // due Jan 15, both monthly.
    rules = MockRecurringRuleRepository(now: now);
    container = ProviderContainer(overrides: [
      useMocksProvider.overrideWithValue(true),
      budgetClockProvider.overrideWithValue(() => now),
      transactionRepositoryProvider.overrideWithValue(MockTransactionRepository(now: now)),
      budgetRepositoryProvider.overrideWithValue(MockBudgetRepository(now: now)),
      notificationSettingsRepositoryProvider.overrideWith((ref) async => repo),
      notificationServiceProvider.overrideWithValue(service),
      recurringRuleRepositoryProvider.overrideWithValue(rules),
    ]);
    addTearDown(container.dispose);
  });

  /// Lets the providers load and the notifications go out. Counts event-loop
  /// turns instead of waiting a fixed time, so a slow computer can't end it early.
  Future<void> settle() async {
    for (var i = 0; i < 100; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> start() async {
    container.listen(notificationCoordinatorProvider, (_, __) {});
    await container.read(notificationSettingsProvider.future);
    await settle();
  }

  test('nothing is shown or scheduled while every switch is off', () async {
    await start();
    expect(service.shown, isEmpty);
    expect(service.scheduled, isEmpty);
  });

  test('turning budget alerts on shows an alert for each budget at 80%+ (once)', () async {
    await start();
    final c = container.read(notificationSettingsProvider.notifier);
    // 100% first: with only 80% on, the exceeded budget is announced as a
    // warning, and again as exceeded once 100% is on.
    await c.toggle(NotificationToggle.budgetAlert100, true);
    await c.toggle(NotificationToggle.budgetAlert80, true);
    await settle();

    // Mobile 125% exceeded; Overall 94% and Groceries 91% warnings.
    expect(service.shown, hasLength(3));
    expect(service.shown.map((n) => n.title), contains(startsWith('Mobile')));
    expect(service.shown.where((n) => n.title.contains('used up')), hasLength(1));

    await settle();
    expect(service.shown, hasLength(3)); // nothing repeated
  });

  test('only the 100% switch: just the exceeded budget', () async {
    await start();
    await container.read(notificationSettingsProvider.notifier)
        .toggle(NotificationToggle.budgetAlert100, true);
    await settle();
    expect(service.shown, hasLength(1));
    expect(service.shown.single.title, contains('used up'));
  });

  test('the allowance switch schedules six reminders, and off removes them', () async {
    await start();
    final c = container.read(notificationSettingsProvider.notifier);
    await c.toggle(NotificationToggle.allowanceReminder, true);
    await settle();
    expect(service.scheduled, hasLength(allowanceRemindersAhead));
    expect(service.scheduled[allowanceReminderIdBase]!.at, DateTime(2027, 1, 1, 9));

    await c.toggle(NotificationToggle.allowanceReminder, false);
    await settle();
    expect(service.scheduled, isEmpty);
  });

  test('switches saved earlier take effect when the app starts', () async {
    await repo.save(const NotificationSettings(allowanceReminder: true));
    await start();
    expect(service.scheduled, hasLength(allowanceRemindersAhead));
  });

  group('bill reminders (from M2 recurring rules)', () {
    Future<void> turnOn() async {
      await container.read(notificationSettingsProvider.notifier)
          .toggle(NotificationToggle.billReminders, true);
      await settle();
    }

    Iterable<SentNotification> bills() => service.scheduled.entries
        .where((e) => e.key >= billReminderIdBase && e.key < billReminderIdBase + billRemindersMax)
        .map((e) => e.value);

    test('the switch schedules a reminder the day before each bill in the next 60 days', () async {
      await start();
      await turnOn();
      expect((await repo.load()).billReminders, isTrue);
      expect(service.shown, isEmpty);
      // Rent Jan 5 + Feb 5, Vodafone Jan 15 + Feb 15.
      expect(bills().map((n) => n.at), [
        DateTime(2027, 1, 4, 9),
        DateTime(2027, 1, 14, 9),
        DateTime(2027, 2, 4, 9),
        DateTime(2027, 2, 14, 9),
      ]);
      final first = service.scheduled[billReminderIdBase]!;
      expect(first.title, 'Rent share is due tomorrow');
      expect(first.body, contains('2,000'));
    });

    test('off removes them, and they never touch the allowance reminders', () async {
      await repo.save(const NotificationSettings(allowanceReminder: true, billReminders: true));
      await start();
      expect(bills(), hasLength(4));
      await container.read(notificationSettingsProvider.notifier)
          .toggle(NotificationToggle.billReminders, false);
      await settle();
      expect(bills(), isEmpty);
      expect(service.scheduled, hasLength(allowanceRemindersAhead));
    });

    test('pausing, adding or deleting a bill re-plans the reminders', () async {
      await start();
      await turnOn();
      final rent = (await rules.getById('r-rent'))!;
      await rules.save(rent.copyWith(isActive: false));
      await settle();
      expect(bills().map((n) => n.title), everyElement(startsWith('Vodafone')));
      expect(bills(), hasLength(2));

      final netflix = await rules.save(RecurringRule(
        id: '', // empty id = add
        walletId: 'w-bank',
        categoryId: 'c-mobile',
        type: EntryType.expense,
        amount: 120,
        merchant: 'Netflix',
        frequency: RecurringFrequency.monthly,
        nextRunAt: DateTime(2026, 12, 28, 12),
      ));
      await settle();
      expect(service.scheduled[billReminderIdBase]!.title, 'Netflix is due tomorrow');
      expect(service.scheduled[billReminderIdBase]!.at, DateTime(2026, 12, 27, 9));

      await rules.delete(netflix.id);
      await rules.delete('r-mobile');
      await settle();
      expect(bills(), isEmpty);
    });
  });
}
