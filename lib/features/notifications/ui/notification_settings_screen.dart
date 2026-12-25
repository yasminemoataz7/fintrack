import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/error_snackbar.dart';
import '../../../core/widgets/load_error_view.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/logic/auth_providers.dart';
import '../data/notification_settings.dart';
import '../logic/notification_providers.dart';

/// Notification settings (M3): which budget alerts and reminders the student
/// wants. Each switch is saved the moment it changes. Route: /budgets/notifications.
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  /// On wide screens the list stays a centred column.
  static const maxContentWidth = 640.0;

  Future<void> _toggle(
      BuildContext context, WidgetRef ref, NotificationToggle which, bool on) async {
    final t = AppLocalizations.of(context);
    final result = await ref.read(notificationSettingsProvider.notifier).toggle(which, on);
    if (!context.mounted) return;
    switch (result) {
      case ToggleResult.saved:
        break;
      case ToggleResult.permissionDenied:
        showErrorSnackBar(context, t.notifPermissionDenied);
      case ToggleResult.failed:
        showErrorSnackBar(context, t.notifSaveError);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final settings = ref.watch(notificationSettingsProvider);
    final allowanceDay = ref.watch(myProfileProvider).valueOrNull?.allowanceDay;

    Widget tile(NotificationToggle which, String key, String title, String subtitle,
            NotificationSettings s) =>
        SwitchListTile(
          key: Key(key),
          title: Text(title),
          subtitle: Text(subtitle),
          value: s.valueOf(which),
          onChanged: (on) => _toggle(context, ref, which, on),
        );

    return Scaffold(
      appBar: AppBar(title: Text(t.notificationSettings)),
      body: settings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => LoadErrorView(
          key: const Key('notif-error'),
          message: t.notifLoadError,
          retryKey: const Key('notif-retry'),
          onRetry: () => ref.invalidate(notificationSettingsProvider),
        ),
        data: (s) => Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxContentWidth),
            child: ListView(
              key: const Key('notif-list'),
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                _Header(t.notifBudgetAlertsHeader),
                tile(NotificationToggle.budgetAlert80, 'notif-budget-80', t.notifBudget80,
                    t.notifBudget80Sub, s),
                tile(NotificationToggle.budgetAlert100, 'notif-budget-100', t.notifBudget100,
                    t.notifBudget100Sub, s),
                _Header(t.notifRemindersHeader),
                tile(
                  NotificationToggle.allowanceReminder,
                  'notif-allowance',
                  t.notifAllowance,
                  allowanceDay == null ? t.notifAllowanceNoDay : t.notifAllowanceOn(allowanceDay),
                  s,
                ),
                tile(NotificationToggle.billReminders, 'notif-bills', t.notifBills,
                    t.notifBillsSub, s),
                tile(NotificationToggle.settleUpReminders, 'notif-settle-up', t.notifSettleUp,
                    t.notifSettleUpSub, s),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(color: Theme.of(context).colorScheme.primary)),
      );
}
