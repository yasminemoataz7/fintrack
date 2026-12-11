import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/settings/settings_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';

/// Settings (M4): theme and language. Both are saved on the phone and
/// applied straight away.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final mode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    Widget option({
      required Key key,
      required IconData icon,
      required String label,
      required bool selected,
      required VoidCallback onTap,
    }) =>
        ListTile(
          key: key,
          leading: Icon(icon),
          title: Text(label),
          trailing: selected ? const Icon(Icons.check_circle, color: AppColors.mint) : null,
          selected: selected,
          onTap: onTap,
        );

    void setMode(ThemeMode m) => ref.read(themeModeProvider.notifier).state = m;
    void setLocale(Locale? l) => ref.read(localeProvider.notifier).state = l;

    return Scaffold(
      appBar: AppBar(title: Text(t.settings)),
      body: ListView(
        children: [
          _Header(t.theme),
          option(
            key: const Key('theme-system'),
            icon: Icons.brightness_auto_outlined,
            label: t.themeSystem,
            selected: mode == ThemeMode.system,
            onTap: () => setMode(ThemeMode.system),
          ),
          option(
            key: const Key('theme-light'),
            icon: Icons.light_mode_outlined,
            label: t.themeLight,
            selected: mode == ThemeMode.light,
            onTap: () => setMode(ThemeMode.light),
          ),
          option(
            key: const Key('theme-dark'),
            icon: Icons.dark_mode_outlined,
            label: t.themeDark,
            selected: mode == ThemeMode.dark,
            onTap: () => setMode(ThemeMode.dark),
          ),
          const Divider(),
          _Header(t.language),
          option(
            key: const Key('lang-system'),
            icon: Icons.phone_android_outlined,
            label: t.languageSystem,
            selected: locale == null,
            onTap: () => setLocale(null),
          ),
          option(
            key: const Key('lang-en'),
            icon: Icons.translate,
            // Language names are shown in their own language on purpose.
            label: 'English',
            selected: locale?.languageCode == 'en',
            onTap: () => setLocale(const Locale('en')),
          ),
          option(
            key: const Key('lang-ar'),
            icon: Icons.translate,
            label: 'العربية',
            selected: locale?.languageCode == 'ar',
            onTap: () => setLocale(const Locale('ar')),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 4),
        child: Text(text,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.mint)),
      );
}
