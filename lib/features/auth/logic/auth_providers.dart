import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../data/auth_models.dart';
import '../data/auth_service.dart';
import '../data/mock_auth_service.dart';
import '../data/supabase_auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) { //type bta3o authservice
  if (ref.watch(useMocksProvider)) return MockAuthService();//lw mock data hnreturn mockauth service
  return SupabaseAuthService(ref.watch(supabaseClientProvider)); //hena lw real data
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  if (ref.watch(useMocksProvider)) return MockProfileRepository();
  return SupabaseProfileRepository(ref.watch(supabaseClientProvider));//lw using real data it will get info mn profile table
});

/// Current user; null when signed out.
//stream rovidor for async data ,data keeps on changing
final authStateProvider = StreamProvider<AppUser?>( //btreturn stream al hwa value btkeep sending updates
  (ref) => ref.watch(authServiceProvider).authStateChanges(),//watch everytime the auth changes hd bykhosh aw bytl3
);

/// Current user's profile; reloads whenever the user changes.
/// Call `ref.invalidate(myProfileProvider)` after editing the profile.
/// hena future bygeeb answer once
final myProfileProvider = FutureProvider<Profile?>((ref) async {
  final user = await ref.watch(authStateProvider.future);//wait lw egaba akhtlft gebha tany
  if (user == null) return null;
  return ref.watch(profileRepositoryProvider).getMyProfile();//byroh ygeeb data mnsupabase we yegy
});

/// true after the user opens the password-reset link; the router then shows
/// the "Set new password" screen until they save a new password.
class PasswordRecoveryNotifier extends Notifier<bool> {
  @override
  bool build() {  //byswitch on and off
    final sub = ref
        .watch(authServiceProvider)
        .passwordRecoveryEvents()//sends signal kol ama hd yft7 reset pass link
        .listen((_) => state = true);  //kol ama signal tege turn switch on(state tbaa true )
    ref.onDispose(sub.cancel); //when we stop listing ndelete
    return false;
  }

  void finish() => state = false; //after saving the new pass the switch is turned off
}

final passwordRecoveryProvider = //hatet switch hena ashan ay hd ystkhdmo
    NotifierProvider<PasswordRecoveryNotifier, bool>(PasswordRecoveryNotifier.new);
