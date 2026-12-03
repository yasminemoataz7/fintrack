import 'package:fintrack/core/router/app_router.dart';
import 'package:fintrack/core/router/routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? go(String loc, {bool loading = false, bool signedIn = false, bool onboarded = false}) =>
      authRedirect(location: loc, loading: loading, signedIn: signedIn, onboardingDone: onboarded);

  String? go2(String loc, {required bool recovering}) => authRedirect(
        location: loc,
        loading: false,
        signedIn: true,
        onboardingDone: true,
        recoveringPassword: recovering,
      );

  test('loading → splash', () => expect(go(Routes.home, loading: true), Routes.splash));
  test('signed out → welcome', () => expect(go(Routes.home), Routes.welcome));
  test('signed out can open login', () => expect(go(Routes.login), isNull));
  test('signed out can open sign-up', () => expect(go(Routes.signUp), isNull));
  test('new user → onboarding', () => expect(go(Routes.home, signedIn: true), Routes.onboarding));
  test('onboarded user on login → home',
      () => expect(go(Routes.login, signedIn: true, onboarded: true), Routes.home));
  test('reset link → set new password screen',
      () => expect(go2(Routes.home, recovering: true), Routes.resetPassword));
  test('reset screen not reachable otherwise',
      () => expect(go(Routes.resetPassword, signedIn: true, onboarded: true), Routes.home));
  test('onboarded user stays on budgets',
      () => expect(go(Routes.budgets, signedIn: true, onboarded: true), isNull));
}
