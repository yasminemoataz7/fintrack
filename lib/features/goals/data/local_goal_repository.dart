import '../../../core/sync/synced_table.dart';
import 'goal_models.dart';
import 'goal_repository.dart';

/// The real repository: offline-first on `SyncedTable('goals')` and
/// `SyncedTable('goal_contributions')`, synced to Supabase by M1's SyncService.
class LocalGoalRepository implements GoalRepository {
  LocalGoalRepository(this._goals, this._contributions, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final SyncedTable _goals;
  final SyncedTable _contributions;
  final DateTime Function() _clock;

  @override
  Stream<List<Goal>> watchGoals() => _goals.watchAll().map((rows) => rows.map(Goal.fromJson).toList());

  @override
  Future<List<Goal>> getGoals() async => (await _goals.getAll()).map(Goal.fromJson).toList();

  /// Empty id → SyncedTable generates a uuid. `created_at` is stamped here so
  /// the saving schedule has a start date even before the first sync.
  @override
  Future<Goal> addGoal(Goal goal) async {
    final saved = await _goals.save(goal.copyWith(id: '', createdAt: _clock()).toJson());
    return Goal.fromJson(saved);
  }

  @override
  Future<Goal> updateGoal(Goal goal) async {
    if (goal.id.isEmpty) throw ArgumentError('updateGoal needs an id');
    final old = (await getGoals()).where((g) => g.id == goal.id).firstOrNull;
    final saved = await _goals.save(goal.copyWith(createdAt: old?.createdAt).toJson());
    return Goal.fromJson(saved);
  }

  @override
  Future<void> deleteGoal(String id) async {
    for (final row in await _contributions.getAll()) {
      if (row['goal_id'] == id) await _contributions.delete(row['id'] as String);
    }
    await _goals.delete(id);
  }

  @override
  Stream<List<GoalContribution>> watchContributions() =>
      _contributions.watchAll().map((rows) => rows.map(GoalContribution.fromJson).toList());

  @override
  Future<GoalContribution> addContribution(GoalContribution contribution) async =>
      GoalContribution.fromJson(await _contributions.save(contribution.copyWith(id: '').toJson()));
}
