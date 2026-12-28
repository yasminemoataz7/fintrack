import 'package:fintrack/app.dart';
import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/settings/settings_providers.dart';
import 'package:fintrack/features/auth/data/auth_models.dart';
import 'package:fintrack/features/auth/data/mock_auth_service.dart';
import 'package:fintrack/features/auth/logic/auth_providers.dart';
import 'package:fintrack/features/auth/ui/welcome_screen.dart';
import 'package:fintrack/features/transactions/ui/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The mock gives everyone the same id. Here each email is its own account.
class _Accounts extends MockAuthService {
  _Accounts({super.startSignedIn});

  AppUser? _own(AppUser? u) => u == null ? null : AppUser(id: 'id-${u.email}', email: u.email, fullName: u.fullName);

  @override
  AppUser? get currentUser => _own(super.currentUser);

  @override
  Stream<AppUser?> authStateChanges() => super.authStateChanges().map(_own);
}

void main() {
  Future<SharedPreferences> open(WidgetTester tester, _Accounts auth, Map<String, Object> saved) async {
    // The phone itself is in Arabic, so English can only come from the app.
    tester.platformDispatcher.localesTestValue = const [Locale('ar')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    SharedPreferences.setMockInitialValues(saved);
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        useMocksProvider.overrideWithValue(true),
        authServiceProvider.overrideWithValue(auth),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const FinTrackApp(),
    ));
    await tester.pumpAndSettle();
    return prefs;
  }

  String language(WidgetTester tester, Type screen) =>
      Localizations.localeOf(tester.element(find.byType(screen))).languageCode;

  testWidgets('the app starts in English, even on an Arabic phone', (tester) async {
    await open(tester, _Accounts(), {});
    expect(language(tester, HomeScreen), 'en');
  });

  testWidgets('"same as phone" is remembered', (tester) async {
    await open(tester, _Accounts(), {'settings.locale': 'system'});
    expect(language(tester, HomeScreen), 'ar');
  });

  testWidgets('signing out goes back to English, for a new user too', (tester) async {
    final auth = _Accounts();
    final prefs = await open(tester, auth, {'settings.locale': 'ar', 'settings.themeMode': 'dark'});
    expect(language(tester, HomeScreen), 'ar');

    await auth.signOut();
    await tester.pumpAndSettle();
    expect(language(tester, WelcomeScreen), 'en');
    expect(prefs.getString('settings.locale'), 'en');
    expect(prefs.getString('settings.themeMode'), 'dark'); // only the language resets

    await auth.signInWithEmail(email: 'next@student.app', password: 'password1');
    await tester.pumpAndSettle();
    expect(language(tester, HomeScreen), 'en');
  });

  testWidgets('each account gets its own language back after signing in again', (tester) async {
    final auth = _Accounts(startSignedIn: false);
    await open(tester, auth, {});
    Future<void> signIn(String email) async {
      await auth.signInWithEmail(email: email, password: 'password1');
      await tester.pumpAndSettle();
    }

    Future<void> signOut() async {
      await auth.signOut();
      await tester.pumpAndSettle();
      expect(language(tester, WelcomeScreen), 'en'); // always English here
    }

    Future<void> choose(Locale? locale) async {
      ProviderScope.containerOf(tester.element(find.byType(HomeScreen)))
          .read(localeProvider.notifier)
          .state = locale;
      await tester.pumpAndSettle();
    }

    await signIn('rawan@student.app');
    expect(language(tester, HomeScreen), 'en'); // nothing chosen yet
    await choose(const Locale('ar'));
    await signOut();

    await signIn('roro@student.app');
    expect(language(tester, HomeScreen), 'en'); // not Rawan's Arabic
    await signOut();

    await signIn('rawan@student.app');
    expect(language(tester, HomeScreen), 'ar');
    await choose(const Locale('en')); // changing it back is remembered too
    await signOut();
    await signIn('rawan@student.app');
    expect(language(tester, HomeScreen), 'en');
    await choose(null); // same as the phone, which is in Arabic
    await signOut();
    await signIn('rawan@student.app');
    expect(language(tester, HomeScreen), 'ar');
  });

  testWidgets('a language chosen before this update is kept for the account', (tester) async {
    final auth = _Accounts();
    await open(tester, auth, {'settings.locale': 'ar'});
    final email = auth.currentUser!.email;
    await auth.signOut();
    await tester.pumpAndSettle();
    expect(language(tester, WelcomeScreen), 'en');
    await auth.signInWithEmail(email: email, password: 'password1');
    await tester.pumpAndSettle();
    expect(language(tester, HomeScreen), 'ar');
  });

  testWidgets('opening the app signed out ignores an old Arabic choice', (tester) async {
    await open(tester, _Accounts(startSignedIn: false), {'settings.locale': 'ar'});
    expect(language(tester, WelcomeScreen), 'en');
  });
}
