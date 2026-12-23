import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/env.dart';
import 'core/settings/settings_providers.dart';
import 'core/utils/arabic_digits.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  useSameDigitsInArabicDates();
  await Env.load();

  if (!Env.useMocks) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
    );
  }

  // Saved theme + language (M4), read before the first frame so the app
  // never flashes the wrong theme.
  final prefs = await SharedPreferences.getInstance();

  runApp(ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    child: const FinTrackApp(),
  ));
}
