import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_models.dart';
import 'auth_service.dart';

class SupabaseAuthService implements AuthService {
  SupabaseAuthService(this._client);

  final SupabaseClient _client;

  /// Deep link Supabase sends users back to after Google sign-in / reset.
  /// Add it in Supabase → Authentication → URL Configuration → Redirect URLs.
  static const redirectUrl = 'io.fintrack.app://login-callback';

  AppUser? _map(User? u) => u == null
      ? null
      : AppUser(
          id: u.id,
          email: u.email ?? '',
          fullName: u.userMetadata?['full_name'] as String? ??
              u.userMetadata?['name'] as String?,
        );

  @override
  AppUser? get currentUser => _map(_client.auth.currentUser);

  @override
  Stream<AppUser?> authStateChanges() async* {
    // Session is restored from secure storage by supabase_flutter at startup.
    yield currentUser;
    yield* _client.auth.onAuthStateChange.map((s) => _map(s.session?.user));
  }

  @override
  Future<void> signInWithEmail({required String email, required String password}) =>
      _guard(() => _client.auth.signInWithPassword(email: email, password: password));

  @override
  Future<SignUpResult> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  }) async {
    try {
      final res = await _client.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: redirectUrl, // confirmation link opens the app
        data: {
          'full_name': fullName,
          if (phone != null) 'phone': phone,
        }, // read by the handle_new_user trigger
      );
      // With "Confirm email" ON, Supabase hides existing accounts by
      // returning a user with no identities instead of an error.
      final identities = res.user?.identities;
      if (identities != null && identities.isEmpty) {
        throw const AuthFailure('An account with this email already exists. Try logging in.');
      }
      return res.session == null ? SignUpResult.confirmEmail : SignUpResult.signedIn;
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw AuthFailure(e.message);
    } catch (_) {
      throw const AuthFailure('Something went wrong. Check your internet and try again.');
    }
  }

  @override
  Future<void> signInWithGoogle() => _guard(
        () => _client.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: redirectUrl,
        ),
      );

  @override
  Future<void> sendPasswordReset(String email) => _guard(
        () => _client.auth.resetPasswordForEmail(email, redirectTo: redirectUrl),
      );

  @override
  Stream<void> passwordRecoveryEvents() => _client.auth.onAuthStateChange
      .where((s) => s.event == AuthChangeEvent.passwordRecovery)
      .map((_) {});

  @override
  Future<void> updatePassword(String newPassword) => _guard(
        () => _client.auth.updateUser(UserAttributes(password: newPassword)),
      );

  @override
  Future<void> signOut() => _guard(() => _client.auth.signOut());

  Future<void> _guard(Future<Object?> Function() action) async {
    try {
      await action();
    } on AuthException catch (e) {
      throw AuthFailure(e.message);
    } catch (_) {
      throw const AuthFailure('Something went wrong. Check your internet and try again.');
    }
  }
}

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Profile?> getMyProfile() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return null;
    final row = await _client.from('profiles').select().eq('id', uid).maybeSingle();
    return row == null ? null : Profile.fromJson(row);
  }

  @override
  Future<void> completeOnboarding(OnboardingAnswers a) async {
    try {
      await _client.rpc('complete_onboarding', params: {
        'p_university': a.university,
        'p_monthly_allowance': a.monthlyAllowance,
        'p_allowance_day': a.allowanceDay,
        'p_wallet_name': a.walletName,
        'p_wallet_type': a.walletType.name,
        'p_wallet_balance': a.walletBalance,
      });
    } on PostgrestException catch (e) {
      throw AuthFailure('Could not save your details: ${e.message}');
    } catch (_) {
      throw const AuthFailure('Could not save your details. Check your internet and try again.');
    }
  }

  @override
  Future<void> updateMyProfile(Profile profile) async {
    await _client.from('profiles').update(profile.toJson()..remove('id')).eq('id', profile.id);
  }
}
