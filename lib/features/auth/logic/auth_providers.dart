import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../data/auth_models.dart';
import '../data/auth_service.dart';
import '../data/mock_auth_service.dart';
import '../data/supabase_auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  if (ref.watch(useMocksProvider)) return MockAuthService();
  return SupabaseAuthService(ref.watch(supabaseClientProvider));
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  if (ref.watch(useMocksProvider)) return MockProfileRepository();
  return SupabaseProfileRepository(ref.watch(supabaseClientProvider));
});

/// Current user; null when signed out.
final authStateProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authServiceProvider).authStateChanges(),
);

/// Current user's profile; reloads whenever the user changes.
/// Call `ref.invalidate(myProfileProvider)` after editing the profile.
final myProfileProvider = FutureProvider<Profile?>((ref) async {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) return null;
  return ref.watch(profileRepositoryProvider).getMyProfile();
});

/// true after the user opens the password-reset link; the router then shows
/// the "Set new password" screen until they save a new password.
class PasswordRecoveryNotifier extends Notifier<bool> {
  @override
  bool build() {
    final sub = ref
        .watch(authServiceProvider)
        .passwordRecoveryEvents()
        .listen((_) => state = true);
    ref.onDispose(sub.cancel);
    return false;
  }

  void finish() => state = false;
}

final passwordRecoveryProvider =
    NotifierProvider<PasswordRecoveryNotifier, bool>(PasswordRecoveryNotifier.new);
