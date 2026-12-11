import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The phone's shared_preferences, loaded in main() before the first frame
/// so the saved theme and language apply immediately. Null in tests (the
/// settings then start at their defaults and aren't saved).
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

const _kThemeMode = 'settings.themeMode';
const _kLocale = 'settings.locale';

/// Light / dark / system. Changed on the Settings screen (M4) and saved on
/// the phone by [settingsPersistenceProvider].
final themeModeProvider = StateProvider<ThemeMode>((ref) {
  final saved = ref.watch(sharedPreferencesProvider)?.getString(_kThemeMode);
  return ThemeMode.values.where((m) => m.name == saved).firstOrNull ?? ThemeMode.system;
});

/// null = follow the phone's language. Changed on the Settings screen (M4).
final localeProvider = StateProvider<Locale?>((ref) {
  final saved = ref.watch(sharedPreferencesProvider)?.getString(_kLocale);
  return (saved == 'en' || saved == 'ar') ? Locale(saved!) : null;
});

/// Saves theme and language whenever they change. Watched by the app.
final settingsPersistenceProvider = Provider<void>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  if (prefs == null) return;
  ref.listen<ThemeMode>(themeModeProvider, (_, mode) => prefs.setString(_kThemeMode, mode.name));
  ref.listen<Locale?>(localeProvider, (_, locale) {
    if (locale == null) {
      prefs.remove(_kLocale);
    } else {
      prefs.setString(_kLocale, locale.languageCode);
    }
  });
});
