import 'dart:async';

import 'auth_models.dart';
import 'auth_service.dart';

/// Fake auth: starts signed in as a demo user so other members can build
/// their screens before real auth is merged.
class MockAuthService implements AuthService {
  MockAuthService({bool startSignedIn = true})
      : _user = startSignedIn ? demoUser : null;

  static const demoUser = AppUser(
    id: '00000000-0000-0000-0000-000000000001',
    email: 'demo@fintrack.app',
    fullName: 'Demo Student',
  );

  AppUser? _user;
  final _changes = StreamController<AppUser?>.broadcast();

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> authStateChanges() async* {
    yield _user;
    yield* _changes.stream;
  }

  void _set(AppUser? u) {
    _user = u;
    _changes.add(u);
  }

  @override
  Future<void> signInWithEmail({required String email, required String password}) async {
    if (password.length < 8) throw const AuthFailure('Wrong email or password');
    _set(AppUser(id: demoUser.id, email: email, fullName: demoUser.fullName));
  }

  @override
  Future<SignUpResult> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  }) async {
    _set(AppUser(id: demoUser.id, email: email, fullName: fullName));
    return SignUpResult.signedIn;
  }

  @override
  Future<void> signInWithGoogle() async => _set(demoUser);

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Stream<void> passwordRecoveryEvents() => const Stream.empty();

  @override
  Future<void> updatePassword(String newPassword) async {}

  @override
  Future<void> signOut() async => _set(null);
}

class MockProfileRepository implements ProfileRepository {
  MockProfileRepository({bool onboardingDone = true})
      : _profile = Profile(
          id: MockAuthService.demoUser.id,
          fullName: MockAuthService.demoUser.fullName,
          university: 'Cairo University',
          monthlyAllowance: onboardingDone ? 3000 : null,
          allowanceDay: onboardingDone ? 1 : null,
          onboardingDone: onboardingDone,
        );

  Profile _profile;

  @override
  Future<Profile?> getMyProfile() async => _profile;

  @override
  Future<void> updateMyProfile(Profile profile) async => _profile = profile;

  @override
  Future<void> completeOnboarding(OnboardingAnswers a) async {
    _profile = _profile.copyWith(
      university: a.university,
      monthlyAllowance: a.monthlyAllowance,
      allowanceDay: a.allowanceDay,
      onboardingDone: true,
    );
  }
}
