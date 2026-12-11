import 'package:fintrack/features/goals/data/goal_models.dart';
import 'package:fintrack/features/goals/logic/goal_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

final today = DateTime(2026, 12, 25, 14); // time of day must not matter

Goal goal({
  String id = 'g',
  double target = 12000,
  DateTime? deadline,
  DateTime? createdAt,
  String name = 'Laptop',
}) =>
    Goal(id: id, name: name, targetAmount: target, deadline: deadline, createdAt: createdAt);

GoalContribution put(double amount, {String goalId = 'g', int daysAgo = 1}) => GoalContribution(
      id: 'c$amount$daysAgo$goalId',
      goalId: goalId,
      amount: amount,
      date: DateTime(2026, 12, 25 - daysAgo),
    );

/// Created 90 days ago (Sep 26), due in 90 days (Mar 25): exactly halfway.
Goal halfway({double target = 12000}) =>
    goal(target: target, createdAt: DateTime(2026, 9, 26, 8), deadline: DateTime(2027, 3, 25));

void main() {
  group('saved + achieved + no deadline', () {
    test('saved adds up only this goal\'s contributions, rounded to piastres', () {
      final p = progressForGoal(
        goal(),
        [put(0.1), put(0.7), put(500, goalId: 'other')],
        today,
      );
      expect(p.saved, 0.8);
      expect(p.remaining, 11999.2);
    });

    test('saved ≥ target → achieved, even after the deadline', () {
      final p = progressForGoal(
        goal(target: 500, deadline: DateTime(2026, 12, 1), createdAt: DateTime(2026, 11, 1)),
        [put(300), put(200)],
        today,
      );
      expect(p.status, GoalStatus.achieved);
      expect(p.remaining, 0);
      expect(p.requiredPerMonth, isNull);
      expect(p.isOverdue, isFalse);
    });

    test('no deadline → no schedule, no monthly figure', () {
      final p = progressForGoal(goal(target: 3000), [put(750)], today);
      expect(p.status, GoalStatus.noDeadline);
      expect(p.remaining, 2250);
      expect(p.requiredPerMonth, isNull);
      expect(p.expectedByNow, isNull);
      expect(p.ratio, 0.25);
    });
  });

  group('on track / behind (straight-line schedule from creation to deadline)', () {
    test('halfway through the time, the schedule expects half the target', () {
      final p = progressForGoal(halfway(), const [], today);
      expect(p.expectedByNow, 6000);
    });

    test('exactly on schedule → on track', () {
      final p = progressForGoal(halfway(), [put(6000)], today);
      expect(p.status, GoalStatus.onTrack);
      expect(p.shortfall, 0);
    });

    test('one piastre short → behind, with the shortfall', () {
      final p = progressForGoal(halfway(), [put(5999.99)], today);
      expect(p.status, GoalStatus.behind);
      expect(p.shortfall, 0.01);
    });

    test('ahead of schedule → on track', () {
      expect(progressForGoal(halfway(), [put(7000)], today).status, GoalStatus.onTrack);
    });

    test('a goal created today with no savings yet is on track, not behind', () {
      final p = progressForGoal(
        goal(createdAt: DateTime(2026, 12, 25, 9), deadline: DateTime(2027, 6, 25)),
        const [],
        today,
      );
      expect(p.expectedByNow, 0);
      expect(p.status, GoalStatus.onTrack);
    });

    test('unknown start date → starts today', () {
      final p = progressForGoal(goal(deadline: DateTime(2027, 6, 25)), const [], today);
      expect(p.status, GoalStatus.onTrack);
    });
  });

  group('required saving per month', () {
    test('remaining / months left (days / 30.4375)', () {
      // 5000 left, 90 days → 5000 × 30.4375 / 90
      final p = progressForGoal(halfway(), [put(7000)], today);
      expect(p.requiredPerMonth, 1690.97);
    });

    test('less than a month left → the whole remaining amount', () {
      final p = progressForGoal(
        goal(target: 1000, createdAt: DateTime(2026, 12, 1), deadline: DateTime(2027, 1, 10)),
        [put(400)],
        today,
      );
      expect(p.requiredPerMonth, 600);
    });
  });

  group('deadline passed', () {
    final overdue = goal(
        target: 1000, createdAt: DateTime(2026, 10, 1), deadline: DateTime(2026, 12, 20));

    test('not reached → behind and overdue, needs everything that is left', () {
      final p = progressForGoal(overdue, [put(400)], today);
      expect(p.status, GoalStatus.behind);
      expect(p.isOverdue, isTrue);
      expect(p.requiredPerMonth, 600);
      expect(p.shortfall, 600);
    });

    test('on the deadline day itself it is due, not overdue', () {
      final p = progressForGoal(
        goal(target: 1000, createdAt: DateTime(2026, 10, 1), deadline: DateTime(2026, 12, 25)),
        [put(400)],
        today,
      );
      expect(p.isOverdue, isFalse);
      expect(p.status, GoalStatus.behind); // all of it is due now
    });
  });

  test('buildGoalsOverview: behind, on track (nearest deadline), no deadline, reached', () {
    final goals = [
      goal(id: 'done', name: 'Done', target: 100),
      goal(id: 'open', name: 'Open', target: 100),
      goal(id: 'late', name: 'Late', createdAt: DateTime(2026, 9, 26), deadline: DateTime(2027, 3, 25)),
      goal(id: 'soon', name: 'Soon', target: 100, createdAt: DateTime(2026, 12, 20), deadline: DateTime(2027, 1, 5)),
      goal(id: 'later', name: 'Later', target: 100, createdAt: DateTime(2026, 12, 20), deadline: DateTime(2027, 6, 5)),
    ];
    // 'soon' and 'later' have saved enough for their schedule; 'late' hasn't.
    final o = buildGoalsOverview(
      goals: goals,
      contributions: [put(100, goalId: 'done'), put(50, goalId: 'soon'), put(10, goalId: 'later')],
      now: today,
    );
    expect(o.goals.map((p) => p.goal.id), ['late', 'soon', 'later', 'open', 'done']);
    expect(o.isEmpty, isFalse);
    expect(buildGoalsOverview(goals: const [], contributions: const [], now: today).isEmpty, isTrue);
  });

  group('buildGoalDetail', () {
    test("uses the same progress as the list and keeps only this goal's contributions", () {
      final g = halfway();
      final all = [put(5000, daysAgo: 30), put(2000, daysAgo: 5), put(900, goalId: 'other')];
      final d = buildGoalDetail(goal: g, contributions: all, now: today);

      expect(d.contributions, hasLength(2));
      expect(d.goal, same(g));
      final fromList = buildGoalsOverview(goals: [g], contributions: all, now: today).goals.single;
      expect(d.progress.saved, fromList.saved);
      expect(d.progress.status, fromList.status);
      expect(d.progress.requiredPerMonth, fromList.requiredPerMonth);
    });

    test('contributions are newest first; same day → latest added first', () {
      final d = buildGoalDetail(
        goal: halfway(),
        contributions: [
          put(10, daysAgo: 20),
          put(30, daysAgo: 2),
          put(20, daysAgo: 2),
        ],
        now: today,
      );
      expect(d.contributions.map((c) => c.amount), [30, 20, 10].map((v) => v.toDouble()));
    });

    test('no contributions: saved 0 and an empty history', () {
      final d = buildGoalDetail(goal: halfway(), contributions: const [], now: today);
      expect(d.contributions, isEmpty);
      expect(d.progress.saved, 0);
    });
  });
}
