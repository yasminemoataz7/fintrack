import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/logic/auth_providers.dart';

/// The phone's shared_preferences, loaded in main() before the first frame
/// so the saved theme and language apply immediately. Null in tests (the
/// settings then start at their defaults and aren't saved).
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

const _kThemeMode = 'settings.themeMode';
const _kLocale = 'settings.locale';
const _kSystem = 'system';

/// The language before anyone chooses one, and again after signing out.
const defaultLocale = Locale('en');

/// Light / dark / system. Changed on the Settings screen (M4) and saved on
/// the phone by [settingsPersistenceProvider].
final themeModeProvider = StateProvider<ThemeMode>((ref) {
  final saved = ref.watch(sharedPreferencesProvider)?.getString(_kThemeMode);
  return ThemeMode.values.where((m) => m.name == saved).firstOrNull ?? ThemeMode.system;
});

/// null = follow the phone's language. English until the user picks another
/// one on the Settings screen (M4).
final localeProvider = StateProvider<Locale?>((ref) {
  final saved = ref.watch(sharedPreferencesProvider)?.getString(_kLocale);
  return switch (saved) {
    'en' || 'ar' => Locale(saved!),
    _kSystem => null,
    _ => defaultLocale,
  };
});

/// Saves theme and language whenever they change. Watched by the app.
final settingsPersistenceProvider = Provider<void>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  if (prefs == null) return;
  ref.listen<ThemeMode>(themeModeProvider, (_, mode) => prefs.setString(_kThemeMode, mode.name));
  ref.listen<Locale?>(localeProvider,
      (_, locale) => prefs.setString(_kLocale, locale?.languageCode ?? _kSystem));
  // The language belongs to the person who chose it: once they are signed out,
  // the sign-in screens and the next user start in the default language.
  ref.listen(authStateProvider, (_, auth) {
    if (auth.hasValue && auth.value == null) {
      ref.read(localeProvider.notifier).state = defaultLocale;
    }
  });
});
