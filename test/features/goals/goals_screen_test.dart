import 'package:fintrack/features/goals/data/goal_models.dart';
import 'package:fintrack/core/router/routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'goal_test_app.dart';

Future<void> fillGoal(WidgetTester tester, {required String name, required String target}) async {
  await tester.enterText(byKey('goal-name'), name);
  await tester.enterText(byKey('goal-target'), target);
}

void main() {
  group('phone landscape 800×360', () {
    const size = Size(800, 360);

    Future<void> scrollToEnd(WidgetTester tester) async {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    for (final locale in const [Locale('en'), Locale('ar')]) {
      testWidgets('list and goal sheet fit ($locale)', (tester) async {
        await pumpGoals(tester, logicalSize: size, locale: locale);
        await scrollToEnd(tester);
        await tester.tap(byKey('goals-fab'));
        await tester.pumpAndSettle();
        expect(byKey('goal-save'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('goal detail fits ($locale)', (tester) async {
        await pumpGoalDetail(tester, 'g-laptop', logicalSize: size, locale: locale);
        await scrollToEnd(tester);
      });

      testWidgets('add contribution fits ($locale)', (tester) async {
        await pumpGoals(tester,
            logicalSize: size, locale: locale, at: Routes.addContribution('g-fund'));
        expect(byKey('contribution-amount'), findsOneWidget);
        await scrollToEnd(tester);
      });
    }
  });

  group('normal state', () {
    testWidgets('shows every goal with saved, deadline and status', (tester) async {
      await pumpGoals(tester);

      expect(find.text('Savings goals'), findsOneWidget);
      for (final id in ['g-trip', 'g-laptop', 'g-fund', 'g-phones']) {
        expect(goalTile(id), findsOneWidget);
      }
      expect(find.text('EGP 7,000.00 of EGP 12,000.00'), findsOneWidget);
      expect(find.text('Due Mar 25, 2027'), findsNWidgets(2)); // laptop + trip
      expect(find.text('Due Jan 15, 2027'), findsOneWidget); // headphones
      // laptop: saved 7,000 ≥ 6,000 expected → on track; 5,000 left over 90 days
      expect(find.text('On track · save EGP 1,690.97 a month'), findsOneWidget);
      // trip: saved 1,000 vs 2,500 expected → behind by 1,500; 4,000 left
      expect(find.text('Behind by EGP 1,500.00 · save EGP 1,352.78 a month'), findsOneWidget);
      expect(find.text('EGP 2,250.00 to go'), findsOneWidget); // no deadline
      expect(find.text('Goal reached'), findsOneWidget);
      expect(byKey('goals-fab'), findsOneWidget);
    });

    testWidgets('needs attention first: behind, on track, no deadline, reached', (tester) async {
      await pumpGoals(tester);
      final y = [
        for (final id in ['g-trip', 'g-laptop', 'g-fund', 'g-phones'])
          tester.getTopLeft(goalTile(id)).dy,
      ];
      expect(y, orderedEquals([...y]..sort()));
    });

    testWidgets('a goal past its deadline says so', (tester) async {
      final repo = seeded();
      await repo.addGoal(Goal(
          id: '', name: 'Old', targetAmount: 500, deadline: DateTime(2026, 12, 20)));
      await pumpGoals(tester, repo: repo);
      expect(find.text('Deadline passed · EGP 500.00 to go'), findsOneWidget);
    });

    testWidgets('wide screen: the list stays a centred column', (tester) async {
      await pumpGoals(tester, logicalSize: landscape);
      final box = tester.getRect(goalTile('g-laptop'));
      expect(box.width, lessThanOrEqualTo(640));
      expect(box.center.dx, closeTo(450, 1)); // centred in 900
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders in Arabic', (tester) async {
      await pumpGoals(tester, locale: const Locale('ar'));
      expect(find.text('أهداف الادخار'), findsOneWidget);
      expect(find.text('وصلت للهدف'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('add', () {
    testWidgets('add a goal with a deadline', (tester) async {
      await pumpGoals(tester);
      await tester.tap(byKey('goals-fab'));
      await tester.pumpAndSettle();
      expect(find.text('New goal'), findsOneWidget);

      // Validation: nothing entered.
      await tester.tap(byKey('goal-save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a name'), findsOneWidget);
      expect(find.text('Enter an amount'), findsOneWidget);

      await fillGoal(tester, name: 'Camera', target: '2000');
      await tester.tap(byKey('goal-deadline'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('28')); // the picker opens on Jan 2027 (today + 30 days)
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Jan 28, 2027'), findsOneWidget);

      await tester.tap(byKey('goal-save'));
      await tester.pumpAndSettle();

      expect(find.text('New goal'), findsNothing);
      expect(find.text('Camera'), findsOneWidget);
      expect(find.text('EGP 0.00 of EGP 2,000.00'), findsOneWidget);
      // created today → on track; 2,000 over 34 days
      expect(find.text('On track · save EGP 1,790.44 a month'), findsOneWidget);
    });

    testWidgets('add a goal without a deadline', (tester) async {
      await pumpGoals(tester);
      await tester.tap(byKey('goals-fab'));
      await tester.pumpAndSettle();
      expect(find.text('No deadline'), findsOneWidget);
      await fillGoal(tester, name: 'Bike', target: '1500.50');
      await tester.tap(byKey('goal-save'));
      await tester.pumpAndSettle();
      expect(find.text('Bike'), findsOneWidget);
      expect(find.text('EGP 1,500.50 to go'), findsOneWidget);
    });

    testWidgets('tapping a goal opens its detail screen, not the editor', (tester) async {
      await pumpGoals(tester);
      await tester.tap(goalTile('g-fund'));
      await tester.pumpAndSettle();
      expect(byKey('goal-detail-summary'), findsOneWidget);
      expect(find.text('Edit goal'), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(goalTile('g-fund'), findsOneWidget);
    });
  });

  group('empty state', () {
    testWidgets('shows the empty message and no FAB', (tester) async {
      await pumpGoals(tester, repo: empty());
      expect(byKey('goals-empty'), findsOneWidget);
      expect(find.text('No savings goals yet'), findsOneWidget);
      expect(byKey('goals-fab'), findsNothing);
    });

    testWidgets('add the first goal from the empty state', (tester) async {
      await pumpGoals(tester, repo: empty());
      await tester.tap(byKey('goals-empty-add'));
      await tester.pumpAndSettle();
      await fillGoal(tester, name: 'Laptop', target: '12000');
      await tester.tap(byKey('goal-save'));
      await tester.pumpAndSettle();

      expect(byKey('goals-empty'), findsNothing);
      expect(find.text('Laptop'), findsOneWidget);
      expect(byKey('goals-fab'), findsOneWidget);
    });
  });

  group('error and loading states', () {
    testWidgets('error shows a message; Try again recovers', (tester) async {
      final repo = FlakyGoalRepository();
      await pumpGoals(tester, repo: repo);

      expect(byKey('goals-error'), findsOneWidget);
      expect(find.text("Couldn't load your goals."), findsOneWidget);
      expect(byKey('goals-fab'), findsNothing);

      await tester.tap(byKey('goals-retry'));
      await tester.pumpAndSettle();

      expect(repo.watches, 2);
      expect(byKey('goals-error'), findsNothing);
      expect(goalTile('g-laptop'), findsOneWidget);
    });

    testWidgets('loading shows a spinner', (tester) async {
      await pumpGoals(tester, repo: SlowGoalRepository(), settle: false);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(byKey('goals-empty'), findsNothing);
    });
  });
}
