import 'package:fintrack/core/providers.dart';
import 'package:fintrack/features/auth/logic/auth_providers.dart';
import 'package:fintrack/features/budgets/logic/budget_providers.dart';
import 'package:fintrack/features/groups/data/group_models.dart';
import 'package:fintrack/features/groups/data/mock_group_repository.dart';
import 'package:fintrack/features/groups/logic/group_providers.dart';
import 'package:fintrack/features/notifications/data/notification_service.dart';
import 'package:fintrack/features/notifications/data/notification_settings.dart';
import 'package:fintrack/features/notifications/data/notification_settings_repository.dart';
import 'package:fintrack/features/notifications/logic/notification_dispatcher.dart';
import 'package:fintrack/features/notifications/logic/notification_planner.dart';
import 'package:fintrack/features/notifications/logic/notification_providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'notification_test_app.dart' show now; // Friday 25 December 2026, 12:00

const on = NotificationSettings(settleUpReminders: true);

/// Settle-up reminders (M4): a weekly reminder while you owe money in a group.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('when', () {
    test('the next four Saturdays at 18:00', () {
      expect(settleUpReminderTimes(now: now), [
        DateTime(2026, 12, 26, 18),
        DateTime(2027, 1, 2, 18),
        DateTime(2027, 1, 9, 18),
        DateTime(2027, 1, 16, 18),
      ]);
    });

    test('on Saturday: today before 18:00, next week from 18:00 on', () {
      DateTime first(DateTime at) => settleUpReminderTimes(now: at).first;
      expect(first(DateTime(2026, 12, 26, 17, 59)), DateTime(2026, 12, 26, 18));
      expect(first(DateTime(2026, 12, 26, 18)), DateTime(2027, 1, 2, 18));
      expect(first(DateTime(2026, 12, 27, 9)), DateTime(2027, 1, 2, 18));
    });

    test('opening the app every day does not move the reminder', () {
      for (var day = 20; day <= 26; day++) {
        expect(settleUpReminderTimes(now: DateTime(2026, 12, day, 10)).first,
            DateTime(2026, 12, 26, 18));
      }
    });
  });

  group('text', () {
    late InMemoryNotificationService service;
    setUp(() => service = InMemoryNotificationService());

    GroupSummary debt(String name, double owed) => GroupSummary(
        group: Group(id: name, name: name, createdBy: 'x'), myBalance: -owed);

    Future<SentNotification> send(List<GroupSummary> debts, {String language = 'en'}) async {
      await NotificationDispatcher(
        service: service,
        repository: MockNotificationSettingsRepository(),
        locale: () => Locale(language),
      ).syncSettleUpReminders(on, debts, now);
      return service.scheduled[settleUpReminderIdBase]!;
    }

    test('one group: its name and the amount', () async {
      final n = await send([debt('Flat 12', 150.5)]);
      expect(n.title, 'Time to settle up');
      expect(n.body, 'You owe EGP 150.50 in Flat 12.');
    });

    test('several groups: the total', () async {
      final n = await send([debt('Flat 12', 0.1), debt('Dahab trip', 0.2)]);
      expect(n.body, 'You owe EGP 0.30 in your groups.');
    });

    test('Arabic', () async {
      final n = await send([debt('Flat 12', 150)], language: 'ar');
      expect(n.title, 'وقت تسوية الديون');
      expect(n.body, allOf(startsWith('عليك'), contains('Flat 12')));
    });
  });

  group('in the app', () {
    late InMemoryNotificationService service;
    late MockNotificationSettingsRepository repo;
    late _Groups groups;
    late ProviderContainer container;

    setUp(() {
      service = InMemoryNotificationService();
      repo = MockNotificationSettingsRepository();
      // Seeded: others owe me in "Flat 12", and "Dahab trip" is settled.
      groups = _Groups();
      container = ProviderContainer(overrides: [
        useMocksProvider.overrideWithValue(true),
        budgetClockProvider.overrideWithValue(() => now),
        notificationSettingsRepositoryProvider.overrideWith((ref) async => repo),
        notificationServiceProvider.overrideWithValue(service),
        groupRepositoryProvider.overrideWithValue(groups),
      ]);
      addTearDown(container.dispose);
    });

    Future<void> settle() async {
      for (var i = 0; i < 100; i++) {
        await Future<void>.delayed(Duration.zero);
      }
    }

    Future<void> start({bool switchOn = true}) async {
      if (switchOn) await repo.save(on);
      container.listen(settleUpReminderSyncProvider, (_, __) {});
      await container.read(notificationSettingsProvider.future);
      await settle();
    }

    /// Omar pays [amount] for me on the settled trip, so I owe him all of it.
    Future<SharedExpense> owe(double amount) async {
      final e = await groups.addExpense(SharedExpense(
        id: '',
        groupId: 'grp-trip',
        paidBy: 'u-omar',
        amount: amount,
        splitType: SplitType.exact,
        occurredAt: now,
        splits: [ExpenseSplit(userId: groups.currentUserId, share: amount)],
      ));
      await settle();
      return e;
    }

    test('nothing while I owe nothing, even if others owe me', () async {
      await start();
      expect(service.scheduled, isEmpty);
    });

    test('owing money schedules four; paying part updates them; paying all clears them', () async {
      await start();
      await owe(300);
      expect(service.scheduled, hasLength(settleUpRemindersAhead));
      expect(service.scheduled[settleUpReminderIdBase]!.body, 'You owe EGP 300.00 in Dahab trip.');

      Future<void> pay(double amount) async {
        await groups.addSettlement(Settlement(
          id: '',
          groupId: 'grp-trip',
          fromUser: groups.currentUserId,
          toUser: 'u-omar',
          amount: amount,
          settledAt: now,
        ));
        await settle();
      }

      await pay(100);
      expect(service.scheduled[settleUpReminderIdBase]!.body, contains('200.00'));
      await pay(200);
      expect(service.scheduled, isEmpty);
    });

    test('with the switch off the groups are never read', () async {
      await owe(300);
      await start(switchOn: false);
      expect(service.scheduled, isEmpty);
      expect(groups.reads, 0);
    });

    test('turning the switch on and off', () async {
      await owe(300);
      await start(switchOn: false);
      final c = container.read(notificationSettingsProvider.notifier);
      await c.toggle(NotificationToggle.settleUpReminders, true);
      await settle();
      expect(service.scheduled, hasLength(settleUpRemindersAhead));
      await c.toggle(NotificationToggle.settleUpReminders, false);
      await settle();
      expect(service.scheduled, isEmpty);
    });

    test('without internet the reminders already scheduled stay', () async {
      await service.schedule(
        id: settleUpReminderIdBase,
        channel: NotificationChannel.reminders,
        title: 'from last time',
        body: '',
        at: now,
      );
      groups.offline = true;
      await start();
      expect(service.scheduled[settleUpReminderIdBase]!.title, 'from last time');
    });

    test('coming back to the app loads what friends added', () async {
      groups.offline = true;
      await start();
      expect(service.scheduled, isEmpty);
      groups.offline = false;
      await owe(300);

      final binding = TestWidgetsFlutterBinding.instance;
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        binding.handleAppLifecycleStateChanged(s);
      }
      await settle();
      expect(service.scheduled, hasLength(settleUpRemindersAhead));
    });

    test('signing out clears them', () async {
      await start();
      await owe(300);
      expect(service.scheduled, isNotEmpty);
      await container.read(authServiceProvider).signOut();
      await settle();
      expect(service.scheduled, isEmpty);
    });
  });
}

/// Mock groups that can lose the internet.
class _Groups extends MockGroupRepository {
  _Groups() : super(clock: () => now);

  bool offline = false;
  int reads = 0;

  @override
  Stream<List<Group>> watchGroups() {
    reads++;
    if (offline) return Stream.error(const GroupFailure(GroupErrorCode.offline));
    return super.watchGroups();
  }
}
