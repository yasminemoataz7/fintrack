import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/env.dart';

/// true = every repository provider hands out its mock implementation.
/// Overridden to true in tests.
final useMocksProvider = Provider<bool>((ref) => Env.useMocks);

/// The Supabase client. Only repositories may use this — screens never
/// call Supabase directly (see project plan, "Tech stack and architecture").
final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);
