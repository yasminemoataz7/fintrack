import 'package:fintrack/core/providers.dart';
import 'package:fintrack/features/budgets/data/mock_budget_repository.dart';
import 'package:fintrack/features/budgets/logic/budget_providers.dart';
import 'package:fintrack/features/notifications/data/notification_service.dart';
import 'package:fintrack/features/notifications/data/notification_settings.dart';
import 'package:fintrack/features/notifications/data/notification_settings_repository.dart';
import 'package:fintrack/features/notifications/logic/notification_planner.dart';
import 'package:fintrack/features/notifications/logic/notification_providers.dart';
import 'package:fintrack/features/transactions/data/mock_transaction_repository.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'notification_test_app.dart' show now;

/// The part the app mounts once (notificationCoordinatorProvider): the switches
/// make real notifications happen, using this month's mock budgets.
void main() {
  late InMemoryNotificationService service;
  late MockNotificationSettingsRepository repo;
  late ProviderContainer container;

  setUp(() {
    service = InMemoryNotificationService();
    repo = MockNotificationSettingsRepository();
    container = ProviderContainer(overrides: [
      useMocksProvider.overrideWithValue(true),
      budgetClockProvider.overrideWithValue(() => now),
      transactionRepositoryProvider.overrideWithValue(MockTransactionRepository(now: now)),
      budgetRepositoryProvider.overrideWithValue(MockBudgetRepository(now: now)),
      notificationSettingsRepositoryProvider.overrideWith((ref) async => repo),
      notificationServiceProvider.overrideWithValue(service),
    ]);
    addTearDown(container.dispose);
  });

  /// Lets the providers load and the notifications go out.
  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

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
    await c.toggle(NotificationToggle.budgetAlert80, true);
    await c.toggle(NotificationToggle.budgetAlert100, true);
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

  test('bill reminders: the switch is stored, nothing is scheduled yet (needs M2 recurring rules)',
      () async {
    await start();
    await container.read(notificationSettingsProvider.notifier)
        .toggle(NotificationToggle.billReminders, true);
    await settle();
    expect((await repo.load()).billReminders, isTrue);
    expect(service.shown, isEmpty);
    expect(service.scheduled, isEmpty);
  });
}
