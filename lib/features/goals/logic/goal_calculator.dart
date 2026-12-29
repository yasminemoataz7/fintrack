// the saving goal and math
import 'dart:math';
import '../data/goal_models.dart';

/// motwst ayam el shhor
const daysPerMonth = 30.4375;

enum GoalStatus {
  // hwesht el mblgh kolo
  achieved,

  // mashy mazbot 7sb el gadwal.
  onTrack,

  // mt2khar aw el deadline 3ada
  behind,

  // mafish ma3ad, fa mafish gadwal
  noDeadline,
}

//ashan akhly el arkam 2 decimal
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

  final double? expectedByNow; // hwsht kam lhd el nhrda
  final double? requiredPerMonth;//mhtag ahwsh kam le akher el shr
  final bool isOverdue;

  double get target => goal.targetAmount;
  double get ratio => target <= 0 ? 0 : saved / target;
  double get remaining => _cents(max(target - saved, 0));//max ashan el rkm mytl3sh negative
  double get shortfall => _cents(max((expectedByNow ?? 0) - saved, 0)); //met2akhar be kam
}

/// saved     = sum of this goal's contributions
/// expected  = target × days since start / days from start to deadline
///             (start = the day the goal was created)
/// status    = achieved if saved ≥ target; noDeadline if there's no deadline;
///             onTrack if saved ≥ expected; otherwise behind
/// perMonth  = remaining / max(1, days to deadline / 30.4375)
GoalProgress progressForGoal(Goal goal, Iterable<GoalContribution> contributions, DateTime now) {
  //bshof el felos de l2nhy goal we a2hsb kol goal le wahdo
  final saved = _cents(
    //where ashan afilter
    contributions.where((c) => c.goalId == goal.id).fold(0.0, (sum, c) => sum + c.amount),
  );
  final target = goal.targetAmount; //bshof el hdf kam 
  if (saved >= target) {//lw hwsht akter mn el goal
    //hykon achieved we khlas
    return GoalProgress(goal: goal, saved: saved, status: GoalStatus.achieved);
  }
  final deadline = goal.deadline;// akher ma3ad lel goal
  if (deadline == null) {// lw mafish ma3ad
  // mesh han7seb gadwal
    return GoalProgress(goal: goal, saved: saved, status: GoalStatus.noDeadline);
  }

  // bngeeb el tawareekh: el naharda, el deadline, w bedayet el goal
  final today = dateOnly(now);
  final due = dateOnly(deadline);
  // A goal with no known start (or one "from the future") starts today.
  var start = goal.createdAt == null ? today : dateOnly(goal.createdAt!);
  if (start.isAfter(today)) start = today;

  final totalDays = due.difference(start).inDays;// modet el goal kolaha
  final elapsedDays = today.difference(start).inDays;// 3ada kam yom
  final fraction = (!today.isBefore(due) || totalDays <= 0) ? 1.0 : elapsedDays / totalDays;//bshof 3da kam
  final expected = _cents(target * fraction.clamp(0.0, 1.0));// el madrod akon hwsht kam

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
  required List<Goal> goals,// kol el ahdaf
  required List<GoalContribution> contributions,// kol el ahdaf
  required DateTime now,// date el naharda
}) {
  const order = {
    GoalStatus.behind: 0,// tarekh el naharda
    GoalStatus.onTrack: 1,// mashy mazbout
    GoalStatus.noDeadline: 2,// men gheir ma3ad
    GoalStatus.achieved: 3,// khelles: fel akher
  };
  final list = [for (final g in goals) progressForGoal(g, contributions, now)]//e7seb kol goal
    ..sort((a, b) {// ratabhom, etnen etnen
      final byStatus = order[a.status]!.compareTo(order[b.status]!);//ehh status el awel
      if (byStatus != 0) return byStatus;
      final da = a.goal.deadline, db = b.goal.deadline;// ma3ad kol wahed
      if (da != null && db != null && da != db) return da.compareTo(db);// el a2rab el awel
      return a.goal.name.toLowerCase().compareTo(b.goal.name.toLowerCase());
    });
  return GoalsOverview(goals: list);// el list gahza lel screen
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
