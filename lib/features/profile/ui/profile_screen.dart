import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/settings/settings_providers.dart';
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
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text(t.signOut),
            onTap: () => ref.read(authServiceProvider).signOut(),
          ),
        ],
      ),
    );
  }
}
