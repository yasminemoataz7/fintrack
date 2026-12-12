import 'dart:async';

import 'package:fintrack/core/router/routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'goal_test_app.dart';

Future<void> pumpForm(
  WidgetTester tester, {
  String id = 'g-fund',
  ControlledGoalRepository? repo,
  Locale locale = const Locale('en'),
  Size logicalSize = phone,
}) =>
    pumpGoals(tester,
        repo: repo, locale: locale, logicalSize: logicalSize, at: Routes.addContribution(id));

Future<void> enterAmount(WidgetTester tester, String v) async {
  await tester.enterText(byKey('contribution-amount'), v);
}

Future<void> save(WidgetTester tester) async {
  await tester.tap(byKey('contribution-save'));
  await tester.pumpAndSettle();
}

void main() {
  group('normal state', () {
    testWidgets('shows the goal, an empty amount and today as the date', (tester) async {
      await pumpForm(tester);
      expect(find.text('Adding to Emergency fund'), findsOneWidget);
      expect(find.text('Dec 25, 2026'), findsOneWidget);
      expect(byKey('contribution-error'), findsNothing);
      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgets('submit from the detail screen: saves, returns, totals update', (tester) async {
      final repo = ControlledGoalRepository();
      await pumpGoalDetail(tester, 'g-fund', repo: repo);
      expect(find.text('EGP 750.00'), findsOneWidget);

      await tester.tap(byKey('goal-detail-add-contribution'));
      await tester.pumpAndSettle();
      await enterAmount(tester, '500.50');
      await save(tester);

      expect(byKey('contribution-amount'), findsNothing); // back on the detail screen
      expect(byKey('goal-detail-summary'), findsOneWidget);
      expect(find.text('EGP 1,250.50'), findsOneWidget);
      expect(find.text('EGP 1,749.50 to go'), findsOneWidget);
      expect(find.text('+EGP 500.50'), findsOneWidget);

      final added = (await repo.watchContributions().first).last;
      expect(added.goalId, 'g-fund');
      expect(added.amount, 500.5);
      expect(added.date, DateTime(2026, 12, 25));
    });

    testWidgets('opened directly (no screen behind) it lands on the goal detail', (tester) async {
      await pumpForm(tester);
      await enterAmount(tester, '100');
      await save(tester);
      expect(byKey('goal-detail-summary'), findsOneWidget);
      expect(find.text('EGP 850.00'), findsOneWidget);
    });

    testWidgets('a past date can be picked and is the one saved', (tester) async {
      final repo = ControlledGoalRepository();
      await pumpForm(tester, repo: repo);
      await enterAmount(tester, '40');
      await tester.tap(byKey('contribution-date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('20')); // the picker opens on today, Dec 2026
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Dec 20, 2026'), findsOneWidget);

      await save(tester);
      final added = (await repo.watchContributions().first).last;
      expect(added.date, DateTime(2026, 12, 20));
    });

    testWidgets('cancel leaves without saving', (tester) async {
      final repo = ControlledGoalRepository();
      await pumpGoalDetail(tester, 'g-fund', repo: repo);
      await tester.tap(byKey('goal-detail-add-contribution'));
      await tester.pumpAndSettle();
      await enterAmount(tester, '999');
      await tester.tap(byKey('contribution-cancel'));
      await tester.pumpAndSettle();

      expect(byKey('goal-detail-summary'), findsOneWidget);
      expect(await repo.watchContributions().first, hasLength(6)); // the seed only
    });

    testWidgets('renders in Arabic on a narrow phone and on a wide screen', (tester) async {
      await pumpForm(tester, locale: const Locale('ar'), logicalSize: const Size(320, 700));
      expect(find.text('المبلغ (جنيه)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('wide screen: the form stays a centred column', (tester) async {
      await pumpForm(tester, logicalSize: landscape);
      final box = tester.getRect(byKey('contribution-amount'));
      expect(box.width, lessThanOrEqualTo(640));
      expect(box.center.dx, closeTo(450, 1));
      expect(tester.takeException(), isNull);
    });
  });

  group('validation', () {
    Future<void> expectRejected(WidgetTester tester, String input, String message) async {
      final repo = ControlledGoalRepository();
      await pumpForm(tester, repo: repo);
      await enterAmount(tester, input);
      await save(tester);
      expect(find.text(message), findsOneWidget, reason: 'input "$input"');
      expect(byKey('contribution-amount'), findsOneWidget); // still on the form
      expect(await repo.watchContributions().first, hasLength(6));
    }

    testWidgets('empty', (t) => expectRejected(t, '', 'Enter an amount'));
    testWidgets('zero', (t) => expectRejected(t, '0', 'Amount must be more than 0'));
    testWidgets('negative', (t) => expectRejected(t, '-5', 'Use a number with up to 2 decimals'));
    testWidgets('not a number', (t) => expectRejected(t, 'abc', 'Use a number with up to 2 decimals'));
    testWidgets('three decimals', (t) => expectRejected(t, '1.234', 'Use a number with up to 2 decimals'));
    testWidgets('over the limit',
        (t) => expectRejected(t, '1000000.01', "That's too much for one contribution. Check the amount."));

    testWidgets('exactly the limit is accepted', (tester) async {
      final repo = ControlledGoalRepository();
      await pumpForm(tester, repo: repo);
      await enterAmount(tester, '1000000');
      await save(tester);
      expect(await repo.watchContributions().first, hasLength(7));
    });
  });

  group('submitting and error states', () {
    testWidgets('while saving: spinner, Save and Cancel are disabled, one save only', (tester) async {
      final repo = ControlledGoalRepository()..gate = Completer<void>();
      await pumpForm(tester, repo: repo);
      await enterAmount(tester, '75');
      await tester.tap(byKey('contribution-save'));
      await tester.pump();

      expect(find.descendant(of: byKey('contribution-save'), matching: find.byType(CircularProgressIndicator)),
          findsOneWidget);
      expect(tester.widget<FilledButton>(byKey('contribution-save')).onPressed, isNull);
      expect(tester.widget<TextButton>(byKey('contribution-cancel')).onPressed, isNull);

      repo.gate!.complete();
      await tester.pumpAndSettle();
      expect(byKey('goal-detail-summary'), findsOneWidget);
      expect(await repo.watchContributions().first, hasLength(7)); // added once
    });

    testWidgets('a failed save shows a friendly message, keeps the input, and can be retried',
        (tester) async {
      final repo = ControlledGoalRepository()..failNext = true;
      await pumpForm(tester, repo: repo);
      await enterAmount(tester, '75');
      await save(tester);

      expect(find.text("Couldn't save your contribution. Please try again."), findsOneWidget);
      expect(find.textContaining('network down'), findsNothing); // no raw exception
      expect(find.text('75'), findsOneWidget); // input kept
      expect(tester.widget<FilledButton>(byKey('contribution-save')).onPressed, isNotNull);

      await save(tester); // retry works
      expect(byKey('contribution-error'), findsNothing);
      expect(byKey('goal-detail-summary'), findsOneWidget);
      expect(await repo.watchContributions().first, hasLength(7));
    });

    testWidgets('a goal that no longer exists shows not-found, no form', (tester) async {
      await pumpForm(tester, id: 'nope');
      expect(byKey('contribution-not-found'), findsOneWidget);
      expect(byKey('contribution-amount'), findsNothing);
      await tester.tap(find.text('Back to goals'));
      await tester.pumpAndSettle();
      expect(byKey('goals-list'), findsOneWidget);
    });

    testWidgets('if the goal fails to load: error with Try again', (tester) async {
      await pumpGoals(tester,
          repo: FlakyGoalRepository(), at: Routes.addContribution('g-fund'));
      expect(byKey('contribution-load-error'), findsOneWidget);
      await tester.tap(byKey('contribution-load-retry'));
      await tester.pumpAndSettle();
      expect(byKey('contribution-amount'), findsOneWidget);
    });
  });
}
