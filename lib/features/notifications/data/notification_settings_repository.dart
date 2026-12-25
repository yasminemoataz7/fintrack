import 'package:shared_preferences/shared_preferences.dart';

import 'notification_settings.dart';

/// CONTRACT (M3). Where the notification switches are kept.
abstract class NotificationSettingsRepository {
  Future<NotificationSettings> load();
  Future<void> save(NotificationSettings settings);

  /// Budget alerts already shown (one per budget, month and level), so the
  /// same alert never fires twice.
  Future<Set<String>> loadSentAlerts();
  Future<void> saveSentAlerts(Set<String> keys);
}

/// Kept on the phone with shared_preferences. Notification permission is per
/// device, so these switches don't sync to Supabase.
class LocalNotificationSettingsRepository implements NotificationSettingsRepository {
  LocalNotificationSettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _kBudget80 = 'notif.budget80';
  static const _kBudget100 = 'notif.budget100';
  static const _kAllowance = 'notif.allowance';
  static const _kBills = 'notif.bills';
  static const _kSettleUp = 'notif.settleUp';
  static const _kSent = 'notif.sentAlerts';

  @override
  Future<NotificationSettings> load() async => NotificationSettings(
        budgetAlert80: _prefs.getBool(_kBudget80) ?? false,
        budgetAlert100: _prefs.getBool(_kBudget100) ?? false,
        allowanceReminder: _prefs.getBool(_kAllowance) ?? false,
        billReminders: _prefs.getBool(_kBills) ?? false,
        settleUpReminders: _prefs.getBool(_kSettleUp) ?? false,
      );

  @override
  Future<void> save(NotificationSettings s) async {
    final ok = await Future.wait([
      _prefs.setBool(_kBudget80, s.budgetAlert80),
      _prefs.setBool(_kBudget100, s.budgetAlert100),
      _prefs.setBool(_kAllowance, s.allowanceReminder),
      _prefs.setBool(_kBills, s.billReminders),
      _prefs.setBool(_kSettleUp, s.settleUpReminders),
    ]);
    if (ok.contains(false)) throw StateError('Could not save notification settings');
  }

  @override
  Future<Set<String>> loadSentAlerts() async => (_prefs.getStringList(_kSent) ?? const []).toSet();

  @override
  Future<void> saveSentAlerts(Set<String> keys) async {
    await _prefs.setStringList(_kSent, keys.toList());
  }
}

/// In memory, for mock mode and tests: forgets everything on restart.
class MockNotificationSettingsRepository implements NotificationSettingsRepository {
  NotificationSettings _settings = const NotificationSettings();
  Set<String> _sent = {};

  @override
  Future<NotificationSettings> load() async => _settings;

  @override
  Future<void> save(NotificationSettings settings) async => _settings = settings;

  @override
  Future<Set<String>> loadSentAlerts() async => {..._sent};

  @override
  Future<void> saveSentAlerts(Set<String> keys) async => _sent = {...keys};
}
