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

/// The language of one account on this phone.
String _localeKeyOf(String userId) => '$_kLocale.$userId';

/// The language of the sign-in screens, and of an account that hasn't chosen
/// another one.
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
  return _toLocale(ref.watch(sharedPreferencesProvider)?.getString(_kLocale));
});

Locale? _toLocale(String? saved) => switch (saved) {
      'en' || 'ar' => Locale(saved!),
      _kSystem => null,
      _ => defaultLocale,
    };

String _toSaved(Locale? locale) => locale?.languageCode ?? _kSystem;

/// Saves theme and language whenever they change. Watched by the app.
final settingsPersistenceProvider = Provider<void>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  if (prefs == null) return;
  ref.listen<ThemeMode>(themeModeProvider, (_, mode) => prefs.setString(_kThemeMode, mode.name));
  ref.listen<Locale?>(localeProvider, (_, locale) {
    prefs.setString(_kLocale, _toSaved(locale));
    // Signed in: remember it as this account's language too.
    final user = ref.read(authStateProvider).valueOrNull;
    if (user != null) prefs.setString(_localeKeyOf(user.id), _toSaved(locale));
  });
  // The language belongs to the account that chose it: the sign-in screens are
  // in the default language, and signing in brings the account's own one back.
  ref.listen(authStateProvider, (before, auth) {
    if (!auth.hasValue) return;
    final locale = ref.read(localeProvider.notifier);
    final user = auth.value;
    if (user == null) {
      locale.state = defaultLocale;
      return;
    }
    if (before?.valueOrNull?.id == user.id) return; // still the same person
    final saved = prefs.getString(_localeKeyOf(user.id));
    if (saved == null && !(before?.hasValue ?? false)) {
      // The app opened already signed in, from before languages were saved per
      // account: the current language is the one this person chose.
      prefs.setString(_localeKeyOf(user.id), _toSaved(locale.state));
      return;
    }
    locale.state = _toLocale(saved);
  });
});
