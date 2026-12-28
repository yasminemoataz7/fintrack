import 'package:fintrack/app.dart';
import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/router/routes.dart';
import 'package:fintrack/features/auth/data/mock_auth_service.dart';
import 'package:fintrack/features/auth/logic/auth_providers.dart';
import 'package:fintrack/features/auth/ui/sign_up_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// A phone turned sideways: an overflow here fails the test.
void main() {
  Future<void> pumpSideways(WidgetTester tester, {bool signedIn = true}) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          useMocksProvider.overrideWithValue(true),
          if (!signedIn)
            authServiceProvider.overrideWithValue(MockAuthService(startSignedIn: false)),
        ],
        child: const FinTrackApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openWallets(WidgetTester tester) async {
    GoRouter.of(tester.element(find.byType(NavigationBar))).push(Routes.wallets);
    await tester.pumpAndSettle();
  }

  testWidgets('Welcome fits and the arrow still works', (tester) async {
    await pumpSideways(tester, signedIn: false);

    final next = find.byKey(const Key('welcome-next'));
    await tester.ensureVisible(next);
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.pumpAndSettle();

    expect(find.byType(SignUpScreen), findsOneWidget);
  });

  testWidgets('Add wallet sheet fits, also with the keyboard open', (tester) async {
    await pumpSideways(tester);
    await openWallets(tester);

    await tester.tap(find.text('Add wallet'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 180);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save'));
  });

  testWidgets('Edit wallet sheet fits, down to Delete', (tester) async {
    await pumpSideways(tester);
    await openWallets(tester);

    // The first tile is the total; the second is a wallet.
    await tester.tap(find.byType(ListTile).at(1));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Delete'));
  });
}
