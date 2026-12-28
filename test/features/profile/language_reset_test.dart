import 'package:fintrack/app.dart';
import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/settings/settings_providers.dart';
import 'package:fintrack/features/auth/data/mock_auth_service.dart';
import 'package:fintrack/features/auth/logic/auth_providers.dart';
import 'package:fintrack/features/auth/ui/welcome_screen.dart';
import 'package:fintrack/features/transactions/ui/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SharedPreferences> open(WidgetTester tester, MockAuthService auth, Map<String, Object> saved) async {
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
    await open(tester, MockAuthService(), {});
    expect(language(tester, HomeScreen), 'en');
  });

  testWidgets('"same as phone" is remembered', (tester) async {
    await open(tester, MockAuthService(), {'settings.locale': 'system'});
    expect(language(tester, HomeScreen), 'ar');
  });

  testWidgets('signing out goes back to English, for the next user too', (tester) async {
    final auth = MockAuthService();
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

  testWidgets('opening the app signed out ignores an old Arabic choice', (tester) async {
    await open(tester, MockAuthService(startSignedIn: false), {'settings.locale': 'ar'});
    expect(language(tester, WelcomeScreen), 'en');
  });
}
