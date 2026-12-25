import 'package:fintrack/features/notifications/data/notification_settings.dart';
import 'package:fintrack/features/notifications/data/notification_settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The same contract tests run against the mock and the real (phone) storage.
void contractTests(String name, Future<NotificationSettingsRepository> Function() create) {
  group('$name repository', () {
    test('starts with everything off and no alerts sent', () async {
      final repo = await create();
      expect(await repo.load(), const NotificationSettings());
      expect(await repo.loadSentAlerts(), isEmpty);
    });

    test('saves and loads every switch', () async {
      final repo = await create();
      const s = NotificationSettings(
          budgetAlert80: true,
          budgetAlert100: false,
          allowanceReminder: true,
          billReminders: true,
          settleUpReminders: true);
      await repo.save(s);
      expect(await repo.load(), s);
    });

    test('switching one off keeps the others', () async {
      final repo = await create();
      await repo.save(const NotificationSettings(budgetAlert80: true, billReminders: true));
      await repo.save(const NotificationSettings(billReminders: true));
      expect(await repo.load(), const NotificationSettings(billReminders: true));
    });

    test('remembers which alerts were sent', () async {
      final repo = await create();
      await repo.saveSentAlerts({'b1:2026-12:warning', 'b2:2026-12:exceeded'});
      expect(await repo.loadSentAlerts(), {'b1:2026-12:warning', 'b2:2026-12:exceeded'});
    });
  });
}

void main() {
  contractTests('mock', () async => MockNotificationSettingsRepository());
  contractTests('local', () async {
    SharedPreferences.setMockInitialValues({});
    return LocalNotificationSettingsRepository(await SharedPreferences.getInstance());
  });

  group('local storage persists', () {
    test('a new repository on the same phone storage sees what was saved (an app restart)', () async {
      SharedPreferences.setMockInitialValues({});
      await LocalNotificationSettingsRepository(await SharedPreferences.getInstance())
          .save(const NotificationSettings(budgetAlert100: true, allowanceReminder: true));
      await LocalNotificationSettingsRepository(await SharedPreferences.getInstance())
          .saveSentAlerts({'x'});

      final reopened = LocalNotificationSettingsRepository(await SharedPreferences.getInstance());
      expect(await reopened.load(),
          const NotificationSettings(budgetAlert100: true, allowanceReminder: true));
      expect(await reopened.loadSentAlerts(), {'x'});
    });

    test('reads values stored under the documented keys', () async {
      SharedPreferences.setMockInitialValues({'notif.budget80': true, 'notif.bills': true, 'notif.settleUp': true});
      final repo = LocalNotificationSettingsRepository(await SharedPreferences.getInstance());
      expect(
          await repo.load(),
          const NotificationSettings(
              budgetAlert80: true, billReminders: true, settleUpReminders: true));
    });
  });
}
