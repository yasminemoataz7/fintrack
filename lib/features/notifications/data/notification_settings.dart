/// Which notifications the student wants (M3). All off until they opt in,
/// because the phone also has to give permission.
class NotificationSettings {
  const NotificationSettings({
    this.budgetAlert80 = false,
    this.budgetAlert100 = false,
    this.allowanceReminder = false,
    this.billReminders = false,
    this.settleUpReminders = false,
  });

  /// A budget reached 80% of its limit.
  final bool budgetAlert80;

  /// A budget reached 100% of its limit.
  final bool budgetAlert100;

  /// A reminder on the allowance day.
  final bool allowanceReminder;

  /// A reminder before a recurring bill is due.
  final bool billReminders;

  /// A weekly reminder while the student owes money in a group (M4).
  final bool settleUpReminders;

  bool get budgetAlertsOn => budgetAlert80 || budgetAlert100;

  bool valueOf(NotificationToggle t) => switch (t) {
        NotificationToggle.budgetAlert80 => budgetAlert80,
        NotificationToggle.budgetAlert100 => budgetAlert100,
        NotificationToggle.allowanceReminder => allowanceReminder,
        NotificationToggle.billReminders => billReminders,
        NotificationToggle.settleUpReminders => settleUpReminders,
      };

  NotificationSettings withToggle(NotificationToggle t, bool on) => NotificationSettings(
        budgetAlert80: t == NotificationToggle.budgetAlert80 ? on : budgetAlert80,
        budgetAlert100: t == NotificationToggle.budgetAlert100 ? on : budgetAlert100,
        allowanceReminder: t == NotificationToggle.allowanceReminder ? on : allowanceReminder,
        billReminders: t == NotificationToggle.billReminders ? on : billReminders,
        settleUpReminders: t == NotificationToggle.settleUpReminders ? on : settleUpReminders,
      );

  @override
  bool operator ==(Object other) =>
      other is NotificationSettings &&
      other.budgetAlert80 == budgetAlert80 &&
      other.budgetAlert100 == budgetAlert100 &&
      other.allowanceReminder == allowanceReminder &&
      other.billReminders == billReminders &&
      other.settleUpReminders == settleUpReminders;

  @override
  int get hashCode => Object.hash(
      budgetAlert80, budgetAlert100, allowanceReminder, billReminders, settleUpReminders);
}

/// The switches on the Notification settings screen.
enum NotificationToggle {
  budgetAlert80,
  budgetAlert100,
  allowanceReminder,
  billReminders,
  settleUpReminders,
}
