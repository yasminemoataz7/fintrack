import 'package:fintrack/core/sync/in_memory_local_store.dart';
import 'package:fintrack/core/sync/synced_table.dart';
import 'package:fintrack/features/goals/data/goal_models.dart';
import 'package:fintrack/features/goals/data/goal_repository.dart';
import 'package:fintrack/features/goals/data/local_goal_repository.dart';
import 'package:fintrack/features/goals/data/mock_goal_repository.dart';
import 'package:flutter_test/flutter_test.dart';

final clock = DateTime(2026, 12, 25, 12);
final deadline = DateTime(2027, 3, 25);

Goal newGoal({String name = 'Laptop', double target = 12000, DateTime? due}) =>
    Goal(id: '', name: name, targetAmount: target, deadline: due);

GoalContribution contribution(String goalId, double amount) =>
    GoalContribution(id: '', goalId: goalId, amount: amount, date: DateTime(2026, 12, 20));

/// The same behaviour is expected from the mock and the real repository.
void contractTests(String name, GoalRepository Function() create) {
  group(name, () {
    late GoalRepository repo;
    setUp(() => repo = create());

    test('add gives the goal an id and a created date', () async {
      final saved = await repo.addGoal(newGoal(due: deadline));
      expect(saved.id, isNotEmpty);
      expect(saved.createdAt, clock);
      expect(saved.deadline, deadline);
      expect((await repo.getGoals()).single.name, 'Laptop');
    });

    test('add ignores a given id and created date', () async {
      final a = await repo.addGoal(
          Goal(id: 'x', name: 'A', targetAmount: 1, createdAt: DateTime(2000)));
      final b = await repo.addGoal(Goal(id: 'x', name: 'B', targetAmount: 1));
      expect(a.id, isNot(b.id));
      expect(a.createdAt, clock);
      expect(await repo.getGoals(), hasLength(2));
    });

    test('update keeps the id and the created date, and can clear the deadline', () async {
      final saved = await repo.addGoal(newGoal(due: deadline));
      await repo.updateGoal(saved.copyWith(
          name: 'Gaming laptop', targetAmount: 15000, clearDeadline: true));
      final goal = (await repo.getGoals()).single;
      expect(goal.id, saved.id);
      expect(goal.name, 'Gaming laptop');
      expect(goal.targetAmount, 15000);
      expect(goal.deadline, isNull);
      expect(goal.createdAt, clock);
    });

    test('update without an id is refused', () async {
      expect(() => repo.updateGoal(newGoal()), throwsArgumentError);
    });

    test('contributions are stored and emitted for every goal', () async {
      final a = await repo.addGoal(newGoal(name: 'A'));
      final b = await repo.addGoal(newGoal(name: 'B'));
      final saved = await repo.addContribution(contribution(a.id, 500));
      await repo.addContribution(contribution(b.id, 250));
      expect(saved.id, isNotEmpty);
      final all = await repo.watchContributions().first;
      expect(all.map((c) => c.amount), unorderedEquals([500, 250]));
    });

    test('delete removes the goal and its contributions, not other goals\'', () async {
      final a = await repo.addGoal(newGoal(name: 'A'));
      final b = await repo.addGoal(newGoal(name: 'B'));
      await repo.addContribution(contribution(a.id, 500));
      await repo.addContribution(contribution(b.id, 250));

      final goalCounts = <int>[];
      final sub = repo.watchGoals().listen((g) => goalCounts.add(g.length));
      await pumpEventQueue();
      await repo.deleteGoal(a.id);
      await pumpEventQueue();
      await sub.cancel();

      expect(goalCounts.first, 2);
      expect(goalCounts.last, 1);
      expect((await repo.getGoals()).single.id, b.id);
      final left = await repo.watchContributions().first;
      expect(left.single.goalId, b.id);
    });
  });
}

void main() {
  contractTests('MockGoalRepository', () => MockGoalRepository(clock: () => clock, seed: false));

  contractTests('LocalGoalRepository', () {
    final store = InMemoryLocalStore();
    SyncedTable table(String entity) =>
        SyncedTable(entity: entity, local: store, currentUserId: () => 'user-1');
    return LocalGoalRepository(table('goals'), table('goal_contributions'), clock: () => clock);
  });

  test('LocalGoalRepository saves Supabase column names and queues the rows', () async {
    final store = InMemoryLocalStore();
    SyncedTable table(String entity) =>
        SyncedTable(entity: entity, local: store, currentUserId: () => 'user-1');
    final repo =
        LocalGoalRepository(table('goals'), table('goal_contributions'), clock: () => clock);

    final goal = await repo.addGoal(newGoal(target: 12000.5, due: deadline));
    await repo.addContribution(contribution(goal.id, 500));

    final goalRow = (await store.getRows('goals')).single;
    expect(goalRow['user_id'], 'user-1');
    expect(goalRow['name'], 'Laptop');
    expect(goalRow['target_amount'], 12000.5);
    expect(goalRow['deadline'], '2027-03-25'); // a date, no time
    expect(goalRow['created_at'], isNotNull);

    final contributionRow = (await store.getRows('goal_contributions')).single;
    expect(contributionRow['goal_id'], goal.id);
    expect(contributionRow['amount'], 500);
    expect(contributionRow['date'], '2026-12-20');

    expect((await store.pendingChanges()).map((c) => c.entity),
        containsAll(['goals', 'goal_contributions']));
  });

  test('Goal.fromJson reads numeric sent as text, a null deadline and a timestamp', () {
    final g = Goal.fromJson({
      'id': 'x',
      'name': 'Trip',
      'target_amount': '2500.75',
      'deadline': null,
      'created_at': '2026-12-01T10:00:00+00:00',
    });
    expect(g.targetAmount, 2500.75);
    expect(g.deadline, isNull);
    expect(g.createdAt, isNotNull);
    expect(Goal.fromJson({'id': 'y', 'name': 'T', 'target_amount': 1, 'deadline': '2027-03-25'}).deadline,
        DateTime(2027, 3, 25));
  });

  test('mock seed has one goal in each state', () async {
    final repo = MockGoalRepository(clock: () => clock);
    expect((await repo.getGoals()).map((g) => g.id),
        ['g-laptop', 'g-trip', 'g-fund', 'g-phones']);
    expect(await repo.watchContributions().first, hasLength(6));
  });
}
