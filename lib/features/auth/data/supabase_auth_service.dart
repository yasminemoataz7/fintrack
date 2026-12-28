import 'dart:async'; // Stream

import 'package:supabase_flutter/supabase_flutter.dart'; // SupabaseClient, User, AuthException, PostgrestException

import 'auth_models.dart'; // AppUser, Profile, OnboardingAnswers
import 'auth_service.dart'; // al contracts: AuthService, ProfileRepository, AuthFailure, SignUpResult



//da 3ndo al implementation bta3 al functions al fel auth_service. al file al wa7ed fel auth al byklm supabase
class SupabaseAuthService implements AuthService { //implements = mdy 3la al contract fa lazem a3ml kol functions
  SupabaseAuthService(this._client); //bakhod al connection bta3 supabase mn supabaseClientProvider

  final SupabaseClient _client; //al connection, private (_)

  /// Deep link Supabase sends users to reset.
  //al link al supabase by7oto fel emails (confirm we reset) 3shan lama ados 3leh yfta7 al app
  static const redirectUrl = 'io.fintrack.app://login-callback';

  //bt7wel al User bta3 supabase le AppUser bta3y, 3shan ba2y al app myb2ash 3arf supabase
  AppUser? _map(User? u) => u == null //lw mfesh user
      ? null //rg3 null
      : AppUser( //lw feh, a3ml AppUser
    id: u.id, //al id
    email: u.email ?? '', //al email, lw mfesh 7ot text fady
    fullName: u.userMetadata?['full_name'] as String? ?? //al esm mn data al sign up
        u.userMetadata?['name'] as String?, //lw mfesh full_name 5od name (kan lel google, shelnah)
  );

  @override  //btrg3 al user al signin dlw2ty
  AppUser? get currentUser => _map(_client.auth.currentUser); //get = bt2raha zy variable mn 8er ()

  @override
  Stream<AppUser?> authStateChanges() async* { //async* = function btb3t kaza value m3 al w2t (stream)
    // Session is restored from secure storage by supabase_flutter at startup.
    yield currentUser; //yield de to send one value: al user dlw2ty (lw kan 3aml sign in mn abl)
    yield* _client.auth.onAuthStateChange.map((s) => _map(s.session?.user)); //yield* = ab3t kol al gay mn stream supabase
    //de baa btb3t al user al gded kol ama 7d y3ml sign in aw sign out (null). authStateProvider byesm3ha
  }

  @override
  //de function al login, feha error handling b _guard, we btrmy AuthFailure. al screen howa al by3rdo fel snackbar
  Future<void> signInWithEmail({required String email, required String password}) =>
      _guard(() => _client.auth.signInWithPassword(email: email, password: password)); //supabase bt-check al password

  @override
  Future<SignUpResult> signUpWithEmail({ //htreturn either signin or check your email
    required String email,
    required String password,
    required String fullName,
    String? phone, //optional
  }) async {
    try {

      //supabase ht create account bel hagat de
      final res = await _client.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: redirectUrl, // confirmation link opens the app


        data: { //data zyada bttsave m3 al user
          'full_name': fullName, //al esm
          if (phone != null) 'phone': phone,//bahot phone lw mwgod bs
        }, // read by the handle_new_user trigger (fel schema.sql by3ml row fel profiles)
      );
      // With "Confirm email" ON, Supabase hides existing accounts by
      // returning a user with no identities instead of an error.
      if (res.user?.identities?.isEmpty ?? false) { //lw al identities fadya ybaa al email da mwgod abl keda
        throw const AuthFailure('An account with this email already exists. Try logging in.');
      }
      return res.session == null ? SignUpResult.confirmEmail : SignUpResult.signedIn;
      //no session (null) → the user must confirm the email first , a session → they're already signed in
    } on AuthFailure { //lw da al error bta3na (al email mwgod)
      rethrow; //b3to zy ma howa
    } on AuthException catch (e) { //supabase error fel auth (zy password 2osayar)
      throw AuthFailure(e.message); //a7welo le AuthFailure b message supabase
    } catch (_) { //ay error tany (mfesh net)
      throw const AuthFailure('Something went wrong. Check your internet and try again.');
    }
  }


  @override
  Future<void> sendPasswordReset(String email) => _guard( //supabase btb3t email al reset
        () => _client.auth.resetPasswordForEmail(email, redirectTo: redirectUrl), //al link yfta7 al app
  );

  @override
  Stream<void> passwordRecoveryEvents() => _client.auth.onAuthStateChange //kol al events bta3t al auth
      .where((s) => s.event == AuthChangeEvent.passwordRecovery) //ama byhsl ay event f hwar auth, hena baa akhleh ly al reset bs (lama yft7 al link)
      .map((_) {}); //msh 3ayza tafaseel, signal bs. PasswordRecoveryNotifier byesm3ha

  @override
  Future<void> updatePassword(String newPassword) => _guard( //save al password al gded (mn reset screen)
        () => _client.auth.updateUser(UserAttributes(password: newPassword)), //UserAttributes = a8yr eh fel user: al password
  );

  @override
  Future<void> signOut() => _guard(() => _client.auth.signOut()); //sign out, authStateChanges tb3t null we al router yro7 welcome



  //helper: ay call le supabase bt3dy menha 3shan al errors
  Future<void> _guard(Future<Object?> Function() action) async { //bt5od function (al call) 3shan tshaghalha gowa try
    try {
      await action(); //nfz al call
    } on AuthException catch (e) {//hena bshof al auth errors al bttl3 (zy password 8alat)
      throw AuthFailure(e.message); //a7welo le AuthFailure, al screen y3rdo fel snackbar
    } catch (_) {//hena ay error tany msh sbbo al auth (zy mfesh net)
      throw const AuthFailure('Something went wrong. Check your internet and try again.');
    }
  }
}

//al class al tany: by2ra we y7fz al profile fe table profiles
class SupabaseProfileRepository implements ProfileRepository { //mdy 3la contract ProfileRepository
  SupabaseProfileRepository(this._client); //nfs al connection

  final SupabaseClient _client;

  @override
  Future<Profile?> getMyProfile() async {  //return profile or null lw m3ndesh
    final uid = _client.auth.currentUser?.id; //id al user al signed in
    if (uid == null) return null; //mfesh 7d signed in, mfesh profile
    final row = await _client.from('profiles').select().eq('id', uid).maybeSingle();//.from ntro7 table profiles, .select kol al columns, .eq al row bta3y bs, maybeSingle row whda aw null
    return row == null ? null : Profile.fromJson(row); //fromJson: map -> Profile (lec 5). myProfileProvider bynadeha
  }
//its sent as a get req. we RLS fel database mtsm7sh a2ra profile 7d tany



  @override
  Future<void> completeOnboarding(OnboardingAnswers a) async {//ntsave answers bta3to
    try {
      //btnady al function al fel migration bta3ty (003)
      await _client.rpc('complete_onboarding', params: { //.rpc btcall al sql function (POST)
        'p_university': a.university, //al asamy nfs al inputs al fel sql
        'p_monthly_allowance': a.monthlyAllowance,
        'p_allowance_day': a.allowanceDay,
        'p_wallet_name': a.walletName,
        'p_wallet_type': a.walletType.name, //.name bt7wel al enum le text: WalletType.cash -> 'cash'
        'p_wallet_balance': a.walletBalance,
      }); //al sql bt7fz al profile we t3ml awel wallet fe transaction whda
    } on PostgrestException catch (e) { //error mn al database (msh auth), zy 'Not signed in' aw check rule
      throw AuthFailure('Could not save your details: ${e.message}'); //${} bt7ot message al database gowa al text
    } catch (_) { //ay error tany (mfesh net)
      throw const AuthFailure('Could not save your details. Check your internet and try again.');
    }
  }

  @override
  Future<void> updateMyProfile(Profile profile) async { //save al edits baa (edit profile screen bta3 Rawan)
    await _client.from('profiles').update(profile.toJson()..remove('id')).eq('id', profile.id); //toJson: Profile -> map, ..remove('id') 3shan al id mytghyrsh
    //.eq y3ny only row al 3ndo id=kza kza. mfesh try catch hena, al screen howa al by-catch
  }
}
