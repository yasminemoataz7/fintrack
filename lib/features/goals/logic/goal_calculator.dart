// Savings-goal rules as plain functions (no Flutter, no Riverpod) so they are
// easy to unit-test.
import 'dart:math';

import '../data/goal_models.dart';

/// Average month length, used to turn days into months.
const daysPerMonth = 30.4375;

enum GoalStatus {
  /// Saved the full target.
  achieved,

  /// Saved at least what a steady saving schedule needs by today.
  onTrack,

  /// Saved less than that schedule needs by today (or the deadline passed).
  behind,

  /// No deadline, so there is no schedule to compare with.
  noDeadline,
}

double _cents(double v) => (v * 100).roundToDouble() / 100;

/// A goal plus how much has been saved and what it takes to finish on time.
class GoalProgress {
  const GoalProgress({
    required this.goal,
    required this.saved,
    required this.status,
    this.expectedByNow,
    this.requiredPerMonth,
    this.isOverdue = false,
  });

  final Goal goal;
  final double saved;
  final GoalStatus status;

  /// What a steady schedule from the goal's start date to its deadline would
  /// have saved by today. Null without a deadline.
  final double? expectedByNow;

  /// What to save per month to reach the target by the deadline. Null when the
  /// goal has no deadline or is already reached.
  final double? requiredPerMonth;

  /// The deadline has passed and the goal isn't reached.
  final bool isOverdue;

  double get target => goal.targetAmount;
  double get ratio => target <= 0 ? 0 : saved / target;

  /// Still to save (never negative).
  double get remaining => _cents(max(target - saved, 0));

  /// How far below the schedule the goal is (0 when on track).
  double get shortfall => _cents(max((expectedByNow ?? 0) - saved, 0));
}

/// saved     = sum of this goal's contributions
/// expected  = target × days since start / days from start to deadline
///             (start = the day the goal was created)
/// status    = achieved if saved ≥ target; noDeadline if there's no deadline;
///             onTrack if saved ≥ expected; otherwise behind
/// perMonth  = remaining / max(1, days to deadline / 30.4375)
GoalProgress progressForGoal(Goal goal, Iterable<GoalContribution> contributions, DateTime now) {
  final saved = _cents(
    contributions.where((c) => c.goalId == goal.id).fold(0.0, (sum, c) => sum + c.amount),
  );
  final target = goal.targetAmount;

  if (saved >= target) {
    return GoalProgress(goal: goal, saved: saved, status: GoalStatus.achieved);
  }
  final deadline = goal.deadline;
  if (deadline == null) {
    return GoalProgress(goal: goal, saved: saved, status: GoalStatus.noDeadline);
  }

  final today = dateOnly(now);
  final due = dateOnly(deadline);
  // A goal with no known start (or one "from the future") starts today.
  var start = goal.createdAt == null ? today : dateOnly(goal.createdAt!);
  if (start.isAfter(today)) start = today;

  final totalDays = due.difference(start).inDays;
  final elapsedDays = today.difference(start).inDays;
  final fraction = (!today.isBefore(due) || totalDays <= 0) ? 1.0 : elapsedDays / totalDays;
  final expected = _cents(target * fraction.clamp(0.0, 1.0));

  final daysLeft = max(due.difference(today).inDays, 0);
  final remaining = target - saved;
  return GoalProgress(
    goal: goal,
    saved: saved,
    status: saved >= expected ? GoalStatus.onTrack : GoalStatus.behind,
    expectedByNow: expected,
    requiredPerMonth: _cents(remaining / max(1.0, daysLeft / daysPerMonth)),
    isOverdue: today.isAfter(due),
  );
}

/// Everything the Goals list shows.
class GoalsOverview {
  const GoalsOverview({required this.goals});

  /// Needs attention first (see [buildGoalsOverview]).
  final List<GoalProgress> goals;

  bool get isEmpty => goals.isEmpty;
}

/// Order: behind, on track (nearest deadline first), no deadline, reached.
GoalsOverview buildGoalsOverview({
  required List<Goal> goals,
  required List<GoalContribution> contributions,
  required DateTime now,
}) {
  const order = {
    GoalStatus.behind: 0,
    GoalStatus.onTrack: 1,
    GoalStatus.noDeadline: 2,
    GoalStatus.achieved: 3,
  };
  final list = [for (final g in goals) progressForGoal(g, contributions, now)]
    ..sort((a, b) {
      final byStatus = order[a.status]!.compareTo(order[b.status]!);
      if (byStatus != 0) return byStatus;
      final da = a.goal.deadline, db = b.goal.deadline;
      if (da != null && db != null && da != db) return da.compareTo(db);
      return a.goal.name.toLowerCase().compareTo(b.goal.name.toLowerCase());
    });
  return GoalsOverview(goals: list);
}

/// One goal in detail: the same [GoalProgress] the list shows, plus the
/// contributions behind the saved amount.
class GoalDetail {
  const GoalDetail({required this.progress, required this.contributions});

  final GoalProgress progress;

  /// This goal's contributions, newest first.
  final List<GoalContribution> contributions;

  Goal get goal => progress.goal;
}

/// Reuses [progressForGoal], so the list and the detail never disagree.
GoalDetail buildGoalDetail({
  required Goal goal,
  required List<GoalContribution> contributions,
  required DateTime now,
}) {
  final mine = contributions.where((c) => c.goalId == goal.id).toList()
    // Newest first; same day → latest added (ids sort by creation in the mock).
    ..sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : b.id.compareTo(a.id);
    });
  return GoalDetail(progress: progressForGoal(goal, mine, now), contributions: mine);
}
