import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Reads settings from the `.env` file (see `.env.example`).
class Env {
  Env._();

  static Future<void> load() => dotenv.load(fileName: '.env');

  static String get supabaseUrl => dotenv.get('SUPABASE_URL');
  static String get supabaseAnonKey => dotenv.get('SUPABASE_ANON_KEY');

  /// When true the app runs entirely on mock repositories with a fake
  /// signed-in user, so members can work before the backend is ready.
  static bool get useMocks {
    if (!dotenv.isInitialized) return true; // e.g. in tests
    return dotenv.get('USE_MOCKS', fallback: 'false').toLowerCase() == 'true';
  }
}
