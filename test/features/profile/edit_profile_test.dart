import 'package:fintrack/app.dart';
import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/router/routes.dart';
import 'package:fintrack/core/theme/app_theme.dart';
import 'package:fintrack/core/validation/validators.dart';
import 'package:fintrack/features/auth/data/auth_models.dart';
import 'package:fintrack/features/auth/data/auth_service.dart';
import 'package:fintrack/features/auth/logic/auth_providers.dart';
import 'package:fintrack/features/profile/ui/edit_profile_screen.dart';
import 'package:fintrack/features/transactions/ui/home_screen.dart';
import 'package:fintrack/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

Finder byKey(String k) => find.byKey(Key(k));

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({this.saveError});

  final Object? saveError;
  int saves = 0;
  Profile profile = const Profile(
    id: 'u1',
    fullName: 'Rana Ali',
    university: 'Cairo University',
    phone: '+201012345678',
    monthlyAllowance: 3000,
    allowanceDay: 1,
    onboardingDone: true,
  );

  @override
  Future<Profile?> getMyProfile() async => profile;

  @override
  Future<void> updateMyProfile(Profile p) async {
    if (saveError != null) throw saveError!;
    saves++;
    profile = p;
  }

  @override
  Future<void> completeOnboarding(OnboardingAnswers answers) => throw UnimplementedError();
}

/// Opens Edit profile on top of a plain page, so saving can go back to it.
Future<void> pumpEditProfile(WidgetTester tester, FakeProfileRepository repo) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(400, 1200) * 3;
  addTearDown(tester.view.reset);

  final router = GoRouter(initialLocation: '/edit', routes: [
    GoRoute(
      path: '/',
      builder: (_, __) => const Scaffold(body: Text('profile page')),
      routes: [GoRoute(path: 'edit', builder: (_, __) => const EditProfileScreen())],
    ),
  ]);
  addTearDown(router.dispose);

  await tester.pumpWidget(ProviderScope(
    overrides: [
      useMocksProvider.overrideWithValue(true),
      profileRepositoryProvider.overrideWithValue(repo),
      myProfileProvider.overrideWith((ref) => repo.getMyProfile()),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      theme: AppTheme.light,
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    ),
  ));
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester) async {
  await tester.tap(byKey('profile-save'));
  await tester.pumpAndSettle();
}

void main() {
  late AppLocalizations t;
  setUpAll(() async => t = await AppLocalizations.delegate.load(const Locale('en')));

  testWidgets('saves the edited fields and keeps the phone number', (tester) async {
    final repo = FakeProfileRepository();
    await pumpEditProfile(tester, repo);
    await tester.enterText(byKey('profile-name'), '  Rana Adel ');
    await tester.enterText(byKey('profile-allowance'), '3500.50');
    await tester.enterText(byKey('profile-day'), '25');
    await save(tester);

    expect(find.text('profile page'), findsOneWidget);
    expect(repo.profile.fullName, 'Rana Adel');
    expect(repo.profile.monthlyAllowance, 3500.50);
    expect(repo.profile.allowanceDay, 25);
    expect(repo.profile.phone, '+201012345678');
  });

  // Uses the app's own router: it refreshes when the profile reloads, which
  // used to put Edit profile back on screen with the old values.
  testWidgets('in the real app, saving goes back to Profile with the new values', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 1800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [useMocksProvider.overrideWithValue(true)],
      child: const FinTrackApp(),
    ));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(HomeScreen))).go(Routes.profile);
    await tester.pumpAndSettle();

    await tester.tap(byKey('profile-edit'));
    await tester.pumpAndSettle();
    await tester.enterText(byKey('profile-day'), '25');
    await save(tester);
    expect(byKey('profile-save'), findsNothing);
    expect(find.text(t.profileSaved), findsOneWidget);
    expect(find.text(t.allowanceOnDay(25)), findsOneWidget);

    // Opening it again starts from the saved value.
    await tester.tap(byKey('profile-edit'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, '25'), findsOneWidget);
  });

  testWidgets('name and university are required', (tester) async {
    final repo = FakeProfileRepository();
    await pumpEditProfile(tester, repo);
    await tester.enterText(byKey('profile-name'), '  ');
    await tester.enterText(byKey('profile-university'), '');
    await save(tester);
    expect(find.text(t.fieldRequired), findsNWidgets(2));
    expect(repo.saves, 0);
  });

  testWidgets('allowance and allowance day are checked', (tester) async {
    final repo = FakeProfileRepository();
    await pumpEditProfile(tester, repo);
    for (final bad in ['', '0', '12.345', 'abc']) {
      await tester.enterText(byKey('profile-allowance'), bad);
      await save(tester);
      expect(find.text(t.invalidAmount), findsOneWidget, reason: 'allowance "$bad"');
    }
    await tester.enterText(byKey('profile-allowance'), '3000');
    for (final bad in ['0', '32', '-1']) {
      await tester.enterText(byKey('profile-day'), bad);
      await save(tester);
      expect(byKey('profile-save'), findsOneWidget, reason: 'day "$bad" stays on the form');
    }
    expect(repo.saves, 0);
  });

  testWidgets('a failed save shows a friendly error and stays on the form', (tester) async {
    await pumpEditProfile(tester, FakeProfileRepository(saveError: Exception('boom')));
    await save(tester);
    expect(find.text(t.budgetSaveError), findsOneWidget);
    expect(find.textContaining('boom'), findsNothing);
    expect(byKey('profile-save'), findsOneWidget);
  });

  // The phone is entered at sign-up; Edit profile has no phone field.
  group('Egyptian phone format', () {
    for (final ok in ['1012345678', '01112345678', '0121 234 5678', '015-1234-5678', '']) {
      test('accepts "$ok"', () => expect(Validators.egyptianPhone(ok), isNull));
    }
    for (final bad in ['12345', '01312345678', '010123456789', '0221234567', '01o12345678']) {
      test('rejects "$bad"', () => expect(Validators.egyptianPhone(bad), isNotNull));
    }
    test('is stored as +20…', () {
      expect(Validators.toEgyptE164('010 1234 5678'), '+201012345678');
      expect(Validators.toEgyptE164('1012345678'), '+201012345678');
    });
  });
}
