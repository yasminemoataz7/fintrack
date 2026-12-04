import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/settings/settings_providers.dart';
import '../../../core/sync/sync_models.dart';
import '../../../core/sync/sync_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/logic/auth_providers.dart';

/// Owner: M4. Temporary version with sign-out, theme and language toggles
/// so everyone can test dark mode and Arabic from day one.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final profile = ref.watch(myProfileProvider).valueOrNull;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      appBar: AppBar(title: Text(t.profile)),
      body: ListView(
        children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(profile?.fullName ?? ''),
            subtitle: Text(profile?.university ?? ''),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode),
            title: const Text('Dark mode'),
            value: dark,
            onChanged: (v) =>
                ref.read(themeModeProvider.notifier).state = v ? ThemeMode.dark : ThemeMode.light,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.translate),
            title: const Text('العربية'),
            value: arabic,
            onChanged: (v) =>
                ref.read(localeProvider.notifier).state = Locale(v ? 'ar' : 'en'),
          ),
          const _SyncTile(),
          if (kDebugMode)
            ListTile(
              leading: const Icon(Icons.science_outlined),
              title: const Text('Offline test (developer)'),
              subtitle: const Text('Only visible in debug builds'),
              onTap: () => context.push(Routes.offlineTest),
            ),
          if (kDebugMode)
            ListTile(
              leading: const Icon(Icons.auto_awesome_outlined),
              title: const Text('Categorisation test (developer)'),
              subtitle: const Text('Only visible in debug builds'),
              onTap: () => context.push(Routes.categoriseTest),
            ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text(t.signOut),
            onTap: () async {
              // Upload any offline changes before the phone's copy is wiped.
              await ref.read(syncServiceProvider).syncNow();
              await ref.read(authServiceProvider).signOut();
            },
          ),
        ],
      ),
    );
  }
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
