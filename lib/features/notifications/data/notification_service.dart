import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Which Android notification channel (the user can mute each one in the
/// phone's settings).
enum NotificationChannel { budgetAlerts, reminders }

/// CONTRACT (M3). Everything the app needs from the phone's notifications,
/// so screens and logic never touch flutter_local_notifications directly.
abstract class NotificationService {
  /// Asks the phone for permission (a no-op if already allowed).
  /// Returns whether notifications are allowed.
  Future<bool> requestPermission();

  /// Shows a notification now.
  Future<void> show({
    required int id,
    required NotificationChannel channel,
    required String title,
    required String body,
  });

  /// Shows a notification at [at] (device time). Replaces one with the same [id].
  Future<void> schedule({
    required int id,
    required NotificationChannel channel,
    required String title,
    required String body,
    required DateTime at,
  });

  Future<void> cancel(int id);
}

/// A notification that was shown or scheduled (for the in-memory service).
class SentNotification {
  const SentNotification({required this.id, required this.title, required this.body, this.at});

  final int id;
  final String title;
  final String body;

  /// Null = shown immediately.
  final DateTime? at;
}

/// Mock mode, tests, and platforms without local notifications (web, desktop).
/// Remembers what it was asked to do instead of showing it.
class InMemoryNotificationService implements NotificationService {
  InMemoryNotificationService({this.permissionGranted = true});

  bool permissionGranted;
  int permissionRequests = 0;
  final shown = <SentNotification>[];
  final scheduled = <int, SentNotification>{};

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permissionGranted;
  }

  @override
  Future<void> show({
    required int id,
    required NotificationChannel channel,
    required String title,
    required String body,
  }) async =>
      shown.add(SentNotification(id: id, title: title, body: body));

  @override
  Future<void> schedule({
    required int id,
    required NotificationChannel channel,
    required String title,
    required String body,
    required DateTime at,
  }) async =>
      scheduled[id] = SentNotification(id: id, title: title, body: body, at: at);

  @override
  Future<void> cancel(int id) async => scheduled.remove(id);
}

/// The real thing, on Android and iOS.
class LocalNotificationService implements NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;

  /// Initialises the plugin and the timezone database once, on first use.
  Future<void> _init() => _ready ??= _doInit();

  Future<void> _doInit() async {
    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation((await FlutterTimezone.getLocalTimezone()).identifier));
    } catch (_) {
      // FinTrack is for students in Egypt, so Cairo is the sensible fallback.
      tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Permission is asked from the settings screen, not at startup.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  NotificationDetails _details(NotificationChannel c) => NotificationDetails(
        android: switch (c) {
          NotificationChannel.budgetAlerts => const AndroidNotificationDetails(
              'budget_alerts', 'Budget alerts',
              importance: Importance.high, priority: Priority.high),
          NotificationChannel.reminders => const AndroidNotificationDetails(
              'reminders', 'Reminders',
              importance: Importance.defaultImportance),
        },
        iOS: const DarwinNotificationDetails(),
      );

  @override
  Future<bool> requestPermission() async {
    await _init();
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      return await ios?.requestPermissions(alert: true, badge: true, sound: true) ?? false;
    }
    final android =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> show({
    required int id,
    required NotificationChannel channel,
    required String title,
    required String body,
  }) async {
    await _init();
    await _plugin.show(id: id, title: title, body: body, notificationDetails: _details(channel));
  }

  @override
  Future<void> schedule({
    required int id,
    required NotificationChannel channel,
    required String title,
    required String body,
    required DateTime at,
  }) async {
    await _init();
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime(tz.local, at.year, at.month, at.day, at.hour, at.minute),
      notificationDetails: _details(channel),
      // Not exact: a reminder a few minutes late is fine, and exact alarms
      // would need an extra permission.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> cancel(int id) async {
    await _init();
    await _plugin.cancel(id: id);
  }
}
