import 'goal_models.dart';

/// CONTRACT (M3). Don't change method names without telling the team.
/// M5's reports may read goals later.
abstract class GoalRepository {
  /// All goals; emits again whenever something changes.
  Stream<List<Goal>> watchGoals();

  Future<List<Goal>> getGoals();

  /// Insert a new goal; the repository gives it an id and its created date.
  Future<Goal> addGoal(Goal goal);

  /// Update an existing goal (same id). Keeps its created date.
  Future<Goal> updateGoal(Goal goal);

  /// Soft delete the goal and its contributions (synced as deleted_at).
  Future<void> deleteGoal(String id);

  /// Contributions of every goal, so a list can add them up in one pass.
  Stream<List<GoalContribution>> watchContributions();

  /// Used by the Add contribution screen (next M3 screen).
  Future<GoalContribution> addContribution(GoalContribution contribution);
}
