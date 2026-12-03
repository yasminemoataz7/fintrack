import 'auth_models.dart';

/// CONTRACT (M1 → everyone). Agree in week 1; don't rename without telling
/// the team. Screens use this through `authServiceProvider`.
abstract class AuthService {
  /// Emits the current user (or null) now and on every sign-in / sign-out.
  Stream<AppUser?> authStateChanges();

  AppUser? get currentUser;

  Future<void> signInWithEmail({required String email, required String password});

  /// Returns [SignUpResult.confirmEmail] when Supabase requires the user to
  /// click the link in their email before they can log in.
  Future<SignUpResult> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  });

  Future<void> signInWithGoogle();

  Future<void> sendPasswordReset(String email);

  /// Emits when the user opens the password-reset link from their email.
  Stream<void> passwordRecoveryEvents();

  /// Sets a new password for the signed-in user (used after the reset link).
  Future<void> updatePassword(String newPassword);

  Future<void> signOut();
}

/// CONTRACT: the current user's row in `profiles` (used by onboarding,
/// safe-to-spend and settings).
abstract class ProfileRepository {
  Future<Profile?> getMyProfile();
  Future<void> updateMyProfile(Profile profile);

  /// Saves the onboarding answers and creates the first wallet in one step
  /// (Supabase function `complete_onboarding`, migration 003).
  Future<void> completeOnboarding(OnboardingAnswers answers);
}

enum SignUpResult { signedIn, confirmEmail }

/// Friendly error the UI can show directly.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}
