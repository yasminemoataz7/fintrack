import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/sync/local_store.dart';
import '../../../core/sync/sync_models.dart';
import '../../../core/sync/sync_providers.dart';
import '../../../core/sync/sync_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/error_snackbar.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/logic/auth_providers.dart';

/// Profile (M4): who you are, your allowance, and links to Edit profile,
/// Settings (theme + language), Categories, Notifications and sync.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  /// The longest that signing out waits for changes to upload.
  static const signOutSyncLimit = Duration(seconds: 10);

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t.signOutTitle),
        content: Text(t.signOutBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          TextButton(
              key: const Key('sign-out-confirm'),
              onPressed: () => Navigator.pop(c, true),
              child: Text(t.signOut)),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    // Upload any offline changes: signing out wipes the phone's copy.
    final sync = ref.read(syncServiceProvider);
    final store = ref.read(localStoreProvider);
    final auth = ref.read(authServiceProvider);
    final closeSpinner = _showSpinner(context, t.syncSyncing);
    final upload = _upload(sync, store);
    var timedOut = false;
    try {
      await upload.timeout(signOutSyncLimit, onTimeout: () => timedOut = true);
    } finally {
      closeSpinner();
    }
    final waiting = await store.watchPendingCount().first;
    if (!context.mounted) return;
    if (waiting > 0 && !await _confirmLosing(context, waiting)) return;
    if (timedOut) {
      // The slow sync is still running and could save rows after signing out
      // has wiped the phone. Wipe again when it ends, unless someone signed in.
      unawaited(upload.then((_) async {
        if (auth.currentUser == null) await store.clear();
      }));
    }
    try {
      await auth.signOut();
    } catch (_) {
      if (context.mounted) showErrorSnackBar(context, t.errGeneric);
    }
  }

  Future<void> _upload(SyncService sync, LocalStore store) async {
    final status = await sync.syncNow();
    if (status.state == SyncState.idle && await store.watchPendingCount().first > 0) {
      // That sync may have started before the newest change: try once more.
      await sync.syncNow();
    }
  }

  /// Shows a spinner that the user can't dismiss. Call the result to close it.
  VoidCallback _showSpinner(BuildContext context, String text) {
    final navigator = Navigator.of(context, rootNavigator: true);
    final route = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          key: const Key('sign-out-progress'),
          content: Row(children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 20),
            Expanded(child: Text(text)),
          ]),
        ),
      ),
    );
    navigator.push(route);
    return () {
      if (route.isActive) navigator.removeRoute(route);
    };
  }

  /// Some changes couldn't be uploaded (no internet, or the server refused
  /// them). True only if the user accepts losing them.
  Future<bool> _confirmLosing(BuildContext context, int count) async {
    final t = AppLocalizations.of(context);
    final leave = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t.signOutPendingTitle),
        content: Text(t.signOutPendingBody(count)),
        actions: [
          TextButton(
              key: const Key('sign-out-anyway'),
              onPressed: () => Navigator.pop(c, true),
              style: TextButton.styleFrom(foregroundColor: Theme.of(c).colorScheme.error),
              child: Text(t.signOutAnyway)),
          TextButton(
              key: const Key('sign-out-stay'),
              onPressed: () => Navigator.pop(c, false),
              child: Text(t.staySignedIn)),
        ],
      ),
    );
    return leave ?? false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final profile = ref.watch(myProfileProvider).valueOrNull;
    final email = ref.watch(authStateProvider).valueOrNull?.email;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final name = (profile?.fullName?.trim().isNotEmpty ?? false) ? profile!.fullName! : (email ?? '');

    return Scaffold(
      appBar: AppBar(title: Text(t.profile)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: AppColors.mintSoft,
                foregroundColor: AppColors.ink,
                child: Text(
                  name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name,
                      key: const Key('profile-header-name'),
                      style: Theme.of(context).textTheme.titleLarge,
                      overflow: TextOverflow.ellipsis),
                  if (profile?.university?.isNotEmpty ?? false) Text(profile!.university!),
                  if (email != null)
                    Text(email, style: Theme.of(context).textTheme.bodySmall, overflow: TextOverflow.ellipsis),
                ]),
              ),
            ]),
          ),
          if (profile?.monthlyAllowance != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Card(
                elevation: 0,
                color: Theme.of(context).brightness == Brightness.dark ? AppColors.darkSurface : AppColors.mintSoft,
                child: ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: Text(formatEgp(profile!.monthlyAllowance!, locale: locale)),
                  subtitle: Text(t.allowanceOnDay(profile.allowanceDay ?? 1)),
                ),
              ),
            ),
          _Section(t.account),
          ListTile(
            key: const Key('profile-edit'),
            leading: const Icon(Icons.edit_outlined),
            title: Text(t.editProfile),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.editProfile),
          ),
          ListTile(
            key: const Key('profile-categories'),
            leading: const Icon(Icons.category_outlined),
            title: Text(t.categoriesManager),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.categoriesManager),
          ),
          _Section(t.preferences),
          ListTile(
            key: const Key('profile-settings'),
            leading: const Icon(Icons.settings_outlined),
            title: Text(t.settings),
            subtitle: Text(t.settingsSubtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.settings),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: Text(t.notificationSettings),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.notificationSettings),
          ),
          const _SyncTile(),

          const Divider(),
          ListTile(
            key: const Key('profile-sign-out'),
            leading: Icon(Icons.logout, color: Theme.of(context).colorScheme.error),
            title: Text(t.signOut, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            onTap: () => _signOut(context, ref),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 20, 16, 4),
        child: Text(text, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.mint)),
      );
}

/// Shows whether offline changes are uploaded; tap to sync now.
class _SyncTile extends ConsumerWidget {
  const _SyncTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final status = ref.watch(syncStatusProvider).valueOrNull ?? SyncStatus.initial;
    final pending = ref.watch(pendingChangesCountProvider).valueOrNull ?? 0;

    final (IconData icon, Color color, String text) = switch (status.state) {
      SyncState.syncing => (Icons.sync, AppColors.mint, t.syncSyncing),
      SyncState.offline => (Icons.cloud_off_outlined, AppColors.grey, t.syncOffline),
      SyncState.error => (Icons.error_outline, Theme.of(context).colorScheme.error, t.syncError),
      SyncState.idle => pending > 0
          ? (Icons.cloud_upload_outlined, AppColors.grey, t.syncPending(pending))
          : (Icons.cloud_done_outlined, AppColors.mint, t.syncAllSaved),
    };

    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(t.syncNow),
      subtitle: Text(text),
      onTap: status.state == SyncState.syncing
          ? null
          : () => ref.read(syncServiceProvider).syncNow(),
    );
  }
}
