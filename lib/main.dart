import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/env.dart';
import 'core/settings/settings_providers.dart';
import 'core/utils/arabic_digits.dart';

//async msh btkhly al main y run gher ama ttcheck awel al if the tht
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); //Connects Flutter's engine to the platform.
  useSameDigitsInArabicDates();
  await Env.load(); //btakhod supabase url mn .env we tlwdo

  //ashan supabase tshtghl ama nbaa tfyeen al mocks bs
  //fe steps http:create url
  if (!Env.useMocks) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
    );
  }

  // Saved theme + language (M4), sharedprenfesc zy notes keda 3n akhet state f run mslan dark mode is on keda
  //ashan when you run again akher state tbaa saved
  // never flashes the wrong theme.
  final prefs = await SharedPreferences.getInstance();

  runApp(
      ProviderScope(//store the state of any providor
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],//ashan akhod al shared prefrences we ahoto fel providor bta3o
    child: const FinTrackApp(),
  ));
}