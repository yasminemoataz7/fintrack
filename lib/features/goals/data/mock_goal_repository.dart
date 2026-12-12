import '../../../core/data/in_memory_table.dart';
import 'goal_models.dart';
import 'goal_repository.dart';

/// In-memory goals for mock mode and tests. The seed has one goal in each
/// state (behind, on track, no deadline, reached) relative to [clock].
class MockGoalRepository implements GoalRepository {
  MockGoalRepository({DateTime Function()? clock, bool seed = true})
      : _clock = clock ?? DateTime.now {
    if (!seed) return;
    final now = dateOnly(_clock());
    DateTime daysFromNow(int d) => now.add(Duration(days: d));
    Goal g(String id, String name, double target, {int? deadlineDays, int createdDaysAgo = 90}) => Goal(
          id: id,
          name: name,
          targetAmount: target,
          deadline: deadlineDays == null ? null : daysFromNow(deadlineDays),
          createdAt: daysFromNow(-createdDaysAgo),
        );
    GoalContribution c(String id, String goalId, double amount, int daysAgo) => GoalContribution(
          id: id,
          goalId: goalId,
          amount: amount,
          date: daysFromNow(-daysAgo),
        );
    for (final goal in [
      g('g-laptop', 'Laptop', 12000, deadlineDays: 90),
      g('g-trip', 'Summer trip', 5000, deadlineDays: 90),
      g('g-fund', 'Emergency fund', 3000),
      g('g-phones', 'Headphones', 1500, deadlineDays: 21),
    ]) {
      _goals.insert(goal);
    }
    for (final contribution in [
      c('c-1', 'g-laptop', 4000, 60),
      c('c-2', 'g-laptop', 3000, 20),
      c('c-3', 'g-trip', 1000, 30),
      c('c-4', 'g-fund', 500, 45),
      c('c-5', 'g-fund', 250, 10),
      c('c-6', 'g-phones', 1500, 15),
    ]) {
      _contributions.insert(contribution);
    }
  }

  final DateTime Function() _clock;
  final _goals = InMemoryTable<Goal>();
  final _contributions = InMemoryTable<GoalContribution>();

  @override
  Stream<List<Goal>> watchGoals() => _goals.watch();

  @override
  Future<List<Goal>> getGoals() async => _goals.rows;

  @override
  Future<Goal> addGoal(Goal input) async {
    final goal = input.copyWith(id: mockId('g'), createdAt: _clock());
    _goals.insert(goal);
    return goal;
  }

  @override
  Future<Goal> updateGoal(Goal goal) async {
    if (goal.id.isEmpty) throw ArgumentError('updateGoal needs an id');
    final old = _goals.rows.firstWhere((g) => g.id == goal.id);
    final saved = goal.copyWith(createdAt: old.createdAt);
    _goals.replaceWhere((g) => g.id == goal.id, saved);
    return saved;
  }

  @override
  Future<void> deleteGoal(String id) async {
    _contributions.removeWhere((c) => c.goalId == id);
    _goals.removeWhere((g) => g.id == id);
  }

  @override
  Stream<List<GoalContribution>> watchContributions() => _contributions.watch();

  @override
  Future<GoalContribution> addContribution(GoalContribution input) async {
    final saved = input.copyWith(id: mockId('gc'));
    _contributions.insert(saved);
    return saved;
  }
}
