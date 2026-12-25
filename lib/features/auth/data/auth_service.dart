import 'auth_models.dart';


abstract class AuthService {
  Stream<AppUser?> authStateChanges();

  AppUser? get currentUser;

  Future<void> signInWithEmail({required String email, required String password});//login y3ny


  Future<SignUpResult> signUpWithEmail({//signup mnawel we gded
    required String email,
    required String password,
    required String fullName,
    String? phone,
  });

  Future<void> sendPasswordReset(String email);//bahot email al awza ytb3t aaleh link

  Stream<void> passwordRecoveryEvents();  //stream something that can be sent many times notify me ama hd ygelo resetlink

  Future<void> updatePassword(String newPassword);

  Future<void> signOut();
}

abstract class ProfileRepository {
  Future<Profile?> getMyProfile();//return the profile
  Future<void> updateMyProfile(Profile profile); //lw awza aghyr f profile

  Future<void> completeOnboarding(OnboardingAnswers answers);//b save the onboarding result to the profile
}

enum SignUpResult { signedIn, confirmEmail }
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}
