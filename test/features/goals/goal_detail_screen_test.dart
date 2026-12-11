import 'package:fintrack/features/goals/data/goal_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'goal_test_app.dart';

void main() {
  group('normal state', () {
    testWidgets('on track: saved, target, status, deadline, monthly figure, schedule', (tester) async {
      await pumpGoalDetail(tester, 'g-laptop');

      expect(find.text('Laptop'), findsOneWidget); // app bar title
      expect(find.text('EGP 7,000.00'), findsOneWidget);
      expect(find.text('of EGP 12,000.00'), findsOneWidget);
      expect(find.text('On track · save EGP 1,690.97 a month'), findsOneWidget);
      expect(find.descendant(of: byKey('goal-detail-deadline'), matching: find.text('Mar 25, 2027')),
          findsOneWidget);
      expect(find.descendant(of: byKey('goal-detail-per-month'), matching: find.text('EGP 1,690.97')),
          findsOneWidget);
      // 90 days into a 180-day schedule → half of 12,000
      expect(find.descendant(of: byKey('goal-detail-expected'), matching: find.text('EGP 6,000.00')),
          findsOneWidget);
    });

    testWidgets('behind: says by how much', (tester) async {
      await pumpGoalDetail(tester, 'g-trip');
      expect(find.text('Behind by EGP 1,500.00 · save EGP 1,352.78 a month'), findsOneWidget);
    });

    testWidgets('no deadline: no deadline, monthly or schedule rows', (tester) async {
      await pumpGoalDetail(tester, 'g-fund');
      expect(find.text('EGP 2,250.00 to go'), findsOneWidget);
      expect(byKey('goal-detail-deadline'), findsNothing);
      expect(byKey('goal-detail-per-month'), findsNothing);
      expect(byKey('goal-detail-expected'), findsNothing);
    });

    testWidgets('reached: says so and has no monthly figure', (tester) async {
      await pumpGoalDetail(tester, 'g-phones');
      expect(find.text('Goal reached'), findsOneWidget);
      expect(byKey('goal-detail-per-month'), findsNothing);
    });

    testWidgets('past deadline says so', (tester) async {
      final repo = seeded();
      final old = await repo.addGoal(
          Goal(id: '', name: 'Old', targetAmount: 500, deadline: DateTime(2026, 12, 20)));
      await pumpGoalDetail(tester, old.id, repo: repo);
      expect(find.text('Deadline passed · EGP 500.00 to go'), findsOneWidget);
    });

    testWidgets('lists the contributions, newest first', (tester) async {
      await pumpGoalDetail(tester, 'g-laptop');
      expect(find.text('Contributions'), findsOneWidget);
      expect(find.text('+EGP 3,000.00'), findsOneWidget); // 20 days ago: Dec 5
      expect(find.text('+EGP 4,000.00'), findsOneWidget); // 60 days ago: Oct 26
      expect(find.text('Dec 5, 2026'), findsOneWidget);
      expect(find.text('Oct 26, 2026'), findsOneWidget);
      expect(tester.getTopLeft(byKey('goal-contribution-c-2')).dy,
          lessThan(tester.getTopLeft(byKey('goal-contribution-c-1')).dy));
    });

    testWidgets("shows only this goal's contributions", (tester) async {
      await pumpGoalDetail(tester, 'g-trip');
      expect(byKey('goal-contribution-c-3'), findsOneWidget);
      expect(byKey('goal-contribution-c-1'), findsNothing);
    });

    testWidgets('wide screen: a centred column, no overflow', (tester) async {
      await pumpGoalDetail(tester, 'g-laptop', logicalSize: landscape);
      final box = tester.getRect(byKey('goal-detail-summary'));
      expect(box.width, lessThanOrEqualTo(640));
      expect(box.center.dx, closeTo(450, 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a narrow phone has no overflow', (tester) async {
      await pumpGoalDetail(tester, 'g-trip', logicalSize: const Size(320, 700));
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders in Arabic', (tester) async {
      await pumpGoalDetail(tester, 'g-laptop', locale: const Locale('ar'));
      expect(find.text('ضيف مبلغ'), findsOneWidget);
      expect(find.text('المبالغ اللي اتضافت'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('empty state', () {
    testWidgets('a goal with nothing saved explains how to start', (tester) async {
      final repo = empty();
      final g = await repo.addGoal(const Goal(id: '', name: 'Bike', targetAmount: 1500));
      await pumpGoalDetail(tester, g.id, repo: repo);

      expect(find.text('EGP 0.00'), findsOneWidget);
      expect(byKey('goal-detail-no-contributions'), findsOneWidget);
      expect(find.text('Nothing saved for this goal yet. Add your first contribution.'),
          findsOneWidget);
      expect(byKey('goal-detail-add-contribution'), findsOneWidget);
    });

    testWidgets('an unknown goal shows not-found and a way back', (tester) async {
      await pumpGoalDetail(tester, 'nope');
      expect(byKey('goal-detail-not-found'), findsOneWidget);
      expect(byKey('goal-detail-edit'), findsNothing);
      expect(find.text('Back to goals'), findsOneWidget);

      await tester.tap(find.text('Back to goals'));
      await tester.pumpAndSettle();
      expect(byKey('goals-list'), findsOneWidget);
    });
  });

  group('error and loading states', () {
    testWidgets('error shows a message; Try again recovers', (tester) async {
      await pumpGoalDetail(tester, 'g-laptop', repo: FlakyGoalRepository());
      expect(byKey('goal-detail-error'), findsOneWidget);
      expect(byKey('goal-detail-edit'), findsNothing);

      await tester.tap(byKey('goal-detail-retry'));
      await tester.pumpAndSettle();
      expect(byKey('goal-detail-error'), findsNothing);
      expect(find.text('EGP 7,000.00'), findsOneWidget);
    });

    testWidgets('loading shows a spinner', (tester) async {
      await pumpGoalDetail(tester, 'g-laptop', repo: SlowGoalRepository(), settle: false);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });

  group('actions', () {
    testWidgets('Add contribution opens the form', (tester) async {
      await pumpGoalDetail(tester, 'g-laptop');
      await tester.tap(byKey('goal-detail-add-contribution'));
      await tester.pumpAndSettle();
      expect(byKey('contribution-amount'), findsOneWidget);
      expect(find.text('Adding to Laptop'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(byKey('goal-detail-summary'), findsOneWidget);
    });

    testWidgets('edit: change the target; the figures follow', (tester) async {
      await pumpGoalDetail(tester, 'g-fund');
      await tester.tap(byKey('goal-detail-edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit goal'), findsOneWidget);
      expect(byKey('goal-delete'), findsNothing); // delete is in the app bar here
      await tester.enterText(byKey('goal-target'), '4000');
      await tester.tap(byKey('goal-save'));
      await tester.pumpAndSettle();
      expect(find.text('Edit goal'), findsNothing);
      expect(find.text('of EGP 4,000.00'), findsOneWidget);
      expect(find.text('EGP 3,250.00 to go'), findsOneWidget); // 4,000 − 750
    });

    testWidgets('edit: remove the deadline', (tester) async {
      await pumpGoalDetail(tester, 'g-trip');
      await tester.tap(byKey('goal-detail-edit'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('goal-deadline-clear'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('goal-save'));
      await tester.pumpAndSettle();
      expect(find.text('EGP 4,000.00 to go'), findsOneWidget);
      expect(byKey('goal-detail-deadline'), findsNothing);
    });

    testWidgets('delete asks first; cancel keeps the goal', (tester) async {
      final repo = seeded();
      await pumpGoalDetail(tester, 'g-fund', repo: repo);
      await tester.tap(byKey('goal-detail-delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this goal?'), findsOneWidget);

      await tester.tap(byKey('goal-delete-cancel'));
      await tester.pumpAndSettle();
      expect(byKey('goal-detail-summary'), findsOneWidget);
      expect(await repo.getGoals(), hasLength(4));
    });

    testWidgets('delete: confirm removes the goal and goes back to the list', (tester) async {
      final repo = seeded();
      await pumpGoals(tester, repo: repo);
      await tester.tap(goalTile('g-fund'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('goal-detail-delete'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('goal-delete-confirm'));
      await tester.pumpAndSettle();

      expect(byKey('goal-detail-summary'), findsNothing);
      expect(byKey('goals-list'), findsOneWidget);
      expect(goalTile('g-fund'), findsNothing);
      expect(goalTile('g-laptop'), findsOneWidget);
      final left = await repo.watchContributions().first;
      expect(left.where((c) => c.goalId == 'g-fund'), isEmpty);
    });

    testWidgets('delete opened directly (no list behind) lands on the list', (tester) async {
      await pumpGoalDetail(tester, 'g-fund');
      await tester.tap(byKey('goal-detail-delete'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('goal-delete-confirm'));
      await tester.pumpAndSettle();
      expect(byKey('goals-list'), findsOneWidget);
    });

    testWidgets('a new contribution shows up live', (tester) async {
      final repo = seeded();
      await pumpGoalDetail(tester, 'g-fund', repo: repo);
      await repo.addContribution(GoalContribution(
          id: '', goalId: 'g-fund', amount: 250, date: DateTime(2026, 12, 25)));
      await tester.pumpAndSettle();
      expect(find.text('EGP 1,000.00'), findsOneWidget);
      expect(find.text('EGP 2,000.00 to go'), findsOneWidget);
      expect(find.text('Dec 25, 2026'), findsOneWidget);
    });
  });
}
