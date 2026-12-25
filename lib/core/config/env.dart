import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Reads settings from the `.env` file (see `.env.example`).
class Env {
  Env._();  //_ ashan ybaa priv we mfesh hd bra file yaarf yaamel mno object

  static Future<void> load() => dotenv.load(fileName: '.env');
//ashan supabase key and url mynf3sh anhom yb20 knwon fa da bynadehom mn .env we
  static String get supabaseUrl => dotenv.get('SUPABASE_URL');
  static String get supabaseAnonKey => dotenv.get('SUPABASE_ANON_KEY');

  /// When true the app runs entirely on mock repositories with a fake
  /// signed-in user, so members can work before the backend is ready.
  static bool get useMocks {
    if (!dotenv.isInitialized) return true; // e.g. in tests
    return dotenv.get('USE_MOCKS', fallback: 'false').toLowerCase() == 'true';
  }
}
