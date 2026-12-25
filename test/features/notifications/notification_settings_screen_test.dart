import 'dart:async';

import 'package:fintrack/features/notifications/data/notification_service.dart';
import 'package:fintrack/features/notifications/data/notification_settings.dart';
import 'package:fintrack/features/notifications/data/notification_settings_repository.dart';
import 'package:fintrack/features/notifications/logic/notification_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../budgets/budget_test_app.dart' show NoAllowanceProfiles;
import 'notification_test_app.dart';

const switches = [
  ('notif-budget-80', NotificationToggle.budgetAlert80),
  ('notif-budget-100', NotificationToggle.budgetAlert100),
  ('notif-allowance', NotificationToggle.allowanceReminder),
  ('notif-bills', NotificationToggle.billReminders),
  ('notif-settle-up', NotificationToggle.settleUpReminders),
];

void main() {
  group('normal state', () {
    testWidgets('shows every switch, all off to begin with', (tester) async {
      await pumpSettings(tester);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Budget alerts'), findsOneWidget);
      expect(find.text('Reminders'), findsOneWidget);
      expect(find.text('At 80% of a budget'), findsOneWidget);
      expect(find.text('When a budget is used up'), findsOneWidget);
      expect(find.text('Allowance day'), findsOneWidget);
      expect(find.text('Bill reminders'), findsOneWidget);
      expect(find.text('Settle-up reminders'), findsOneWidget);
      for (final (key, _) in switches) {
        expect(isOn(tester, key), isFalse, reason: key);
      }
    });

    testWidgets('the allowance switch shows the allowance day from the profile', (tester) async {
      await pumpSettings(tester);
      expect(find.text('A reminder on day 1 of every month, in the morning.'), findsOneWidget);
    });

    testWidgets('without an allowance day it says where to add it', (tester) async {
      await pumpSettings(tester, profiles: NoAllowanceProfiles());
      expect(find.text('Add your allowance day in your profile to use this.'), findsOneWidget);
    });

    testWidgets('wide screen: a centred column, no overflow', (tester) async {
      await pumpSettings(tester, logicalSize: landscape);
      final box = tester.getRect(byKey('notif-budget-80'));
      expect(box.width, lessThanOrEqualTo(640));
      expect(box.center.dx, closeTo(450, 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders in Arabic on a narrow phone', (tester) async {
      await pumpSettings(tester, locale: const Locale('ar'), logicalSize: const Size(320, 700));
      expect(find.text('تنبيهات الميزانية'), findsOneWidget);
      expect(find.text('يوم المصروف'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('toggles on and off', () {
    for (final (key, toggle) in switches) {
      testWidgets('$key: on is saved, off is saved', (tester) async {
        final repo = MockNotificationSettingsRepository();
        await pumpSettings(tester, repo: repo);

        await tester.tap(byKey(key));
        await tester.pumpAndSettle();
        expect(isOn(tester, key), isTrue);
        expect((await repo.load()).valueOf(toggle), isTrue);
        // only that one switch changed
        for (final (other, otherToggle) in switches.where((s) => s.$1 != key)) {
          expect(isOn(tester, other), isFalse, reason: other);
          expect((await repo.load()).valueOf(otherToggle), isFalse);
        }

        await tester.tap(byKey(key));
        await tester.pumpAndSettle();
        expect(isOn(tester, key), isFalse);
        expect(await repo.load(), const NotificationSettings());
      });
    }

    testWidgets('several switches can be on together', (tester) async {
      final repo = MockNotificationSettingsRepository();
      await pumpSettings(tester, repo: repo);
      await tester.tap(byKey('notif-budget-80'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('notif-allowance'));
      await tester.pumpAndSettle();
      expect(await repo.load(),
          const NotificationSettings(budgetAlert80: true, allowanceReminder: true));
    });

    testWidgets('turning a switch on asks the phone for permission; turning it off does not',
        (tester) async {
      final service = InMemoryNotificationService();
      await pumpSettings(tester, service: service);
      await tester.tap(byKey('notif-budget-100'));
      await tester.pumpAndSettle();
      expect(service.permissionRequests, 1);
      await tester.tap(byKey('notif-budget-100'));
      await tester.pumpAndSettle();
      expect(service.permissionRequests, 1);
    });
  });

  group('saved state persists', () {
    testWidgets('the switches are still on after the app is restarted', (tester) async {
      SharedPreferences.setMockInitialValues({});
      Future<LocalNotificationSettingsRepository> storage() async =>
          LocalNotificationSettingsRepository(await SharedPreferences.getInstance());

      await pumpSettings(tester, repo: await storage(), scopeKey: 'first run');
      await tester.tap(byKey('notif-budget-80'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('notif-allowance'));
      await tester.pumpAndSettle();

      // "Restart": a brand-new app state reading the same phone storage.
      await tester.pumpWidget(const SizedBox());
      await pumpSettings(tester, repo: await storage(), scopeKey: 'second run');

      expect(isOn(tester, 'notif-budget-80'), isTrue);
      expect(isOn(tester, 'notif-allowance'), isTrue);
      expect(isOn(tester, 'notif-budget-100'), isFalse);
      expect(isOn(tester, 'notif-bills'), isFalse);
    });

    testWidgets('settings stored earlier are shown when the screen opens', (tester) async {
      SharedPreferences.setMockInitialValues({'notif.budget100': true, 'notif.bills': true});
      final repo = LocalNotificationSettingsRepository(await SharedPreferences.getInstance());
      await pumpSettings(tester, repo: repo);
      expect(isOn(tester, 'notif-budget-100'), isTrue);
      expect(isOn(tester, 'notif-bills'), isTrue);
      expect(isOn(tester, 'notif-budget-80'), isFalse);
    });
  });

  group('permission denied and save errors', () {
    testWidgets('permission denied: the switch stays off, nothing is saved, and it says why',
        (tester) async {
      final repo = MockNotificationSettingsRepository();
      await pumpSettings(tester,
          repo: repo, service: InMemoryNotificationService(permissionGranted: false));
      await tester.tap(byKey('notif-budget-80'));
      await tester.pumpAndSettle();

      expect(isOn(tester, 'notif-budget-80'), isFalse);
      expect(await repo.load(), const NotificationSettings());
      expect(find.textContaining('Notifications are turned off for FinTrack'), findsOneWidget);
    });

    testWidgets('a failed save puts the switch back with a friendly message', (tester) async {
      await pumpSettings(tester, repo: FailingSaveRepository());
      await tester.tap(byKey('notif-bills'));
      await tester.pumpAndSettle();

      expect(isOn(tester, 'notif-bills'), isFalse);
      expect(find.text("Couldn't save that. Please try again."), findsOneWidget);
      expect(find.textContaining('disk full'), findsNothing);
    });

    testWidgets('a switch can still be turned off when permission was later taken away',
        (tester) async {
      final service = InMemoryNotificationService();
      final repo = MockNotificationSettingsRepository();
      await repo.save(const NotificationSettings(budgetAlert80: true));
      await pumpSettings(tester, repo: repo, service: service);
      service.permissionGranted = false;
      await tester.tap(byKey('notif-budget-80'));
      await tester.pumpAndSettle();
      expect(isOn(tester, 'notif-budget-80'), isFalse);
      expect(await repo.load(), const NotificationSettings());
    });
  });

  group('error and loading states', () {
    testWidgets('error shows a message; Try again recovers', (tester) async {
      await pumpSettings(tester, repo: FlakyLoadRepository());
      expect(byKey('notif-error'), findsOneWidget);
      expect(find.text("Couldn't load your notification settings."), findsOneWidget);

      await tester.tap(byKey('notif-retry'));
      await tester.pumpAndSettle();
      expect(byKey('notif-error'), findsNothing);
      expect(byKey('notif-list'), findsOneWidget);
    });

    testWidgets('loading shows a spinner', (tester) async {
      await pumpSettings(tester, repo: _SlowRepository(), settle: false);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(byKey('notif-list'), findsNothing);
    });
  });

  group('controller', () {
    test('turning on a switch that is already on does nothing', () async {
      final service = InMemoryNotificationService();
      final container = ProviderContainer(overrides: [
        notificationSettingsRepositoryProvider
            .overrideWith((ref) async => MockNotificationSettingsRepository()),
        notificationServiceProvider.overrideWithValue(service),
      ]);
      addTearDown(container.dispose);
      await container.read(notificationSettingsProvider.future);
      final c = container.read(notificationSettingsProvider.notifier);
      expect(await c.toggle(NotificationToggle.billReminders, true), ToggleResult.saved);
      expect(await c.toggle(NotificationToggle.billReminders, true), ToggleResult.saved);
      expect(service.permissionRequests, 1);
    });
  });
}

/// Never finishes loading.
class _SlowRepository extends MockNotificationSettingsRepository {
  @override
  Future<NotificationSettings> load() => Completer<NotificationSettings>().future;
}
