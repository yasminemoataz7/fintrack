import 'package:fintrack/app.dart';
import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/settings/settings_providers.dart';
import 'package:fintrack/core/validation/validators.dart';
import 'package:fintrack/features/auth/data/mock_auth_service.dart';
import 'package:fintrack/features/auth/logic/auth_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('signed-in, onboarded user lands on Home', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [useMocksProvider.overrideWithValue(true)],
        child: const FinTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Hello, Demo Student'), findsOneWidget);
  });

  testWidgets('signed-out user sees Welcome', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          useMocksProvider.overrideWithValue(true),
          authServiceProvider.overrideWithValue(MockAuthService(startSignedIn: false)),
        ],
        child: const FinTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('welcome-next')), findsOneWidget);

    await tester.tap(find.byKey(const Key('welcome-next')));
    await tester.pumpAndSettle();
    expect(find.text('Create a strong password'), findsOneWidget);
  });

  testWidgets('new user is sent to onboarding', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          useMocksProvider.overrideWithValue(true),
          profileRepositoryProvider.overrideWithValue(MockProfileRepository(onboardingDone: false)),
        ],
        child: const FinTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Where do you study?'), findsOneWidget);
    expect(find.text('Step 1 of 4'), findsOneWidget);
  });

  testWidgets('field errors follow the app language', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          useMocksProvider.overrideWithValue(true),
          authServiceProvider.overrideWithValue(MockAuthService(startSignedIn: false)),
          localeProvider.overrideWith((ref) => const Locale('ar')),
        ],
        child: const FinTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(Validators.email(''), 'اكتب بريدك الإلكتروني');
    expect(Validators.required('', field: 'الاسم'), 'الاسم مطلوب');
  });
}
