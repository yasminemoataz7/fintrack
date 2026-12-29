import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/sync/sync_providers.dart';
import '../data/goal_models.dart';
import '../data/goal_repository.dart';
import '../data/local_goal_repository.dart';
import '../data/mock_goal_repository.dart';
import 'goal_calculator.dart';

/// "Now". Tests override it to pin today's date.
final goalClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Mock in mock mode / tests; otherwise offline-first, synced to Supabase.
final goalRepositoryProvider = Provider<GoalRepository>((ref) {
  final clock = ref.watch(goalClockProvider);
  if (ref.watch(useMocksProvider)) return MockGoalRepository(clock: clock);
  return LocalGoalRepository(
    ref.watch(syncedTableProvider('goals')),
    ref.watch(syncedTableProvider('goal_contributions')),
    clock: clock,
  );
});

//list ahdaf bttghyar ma3 el wa2t
final goalsProvider = StreamProvider<List<Goal>>(//StreamProvider=data btygy dyman 
  (ref) => ref.watch(goalRepositoryProvider).watchGoals(),//bgyb el data mn el repo
);//watchGoals btb3t el goals bstmrar

// bygma3 el ahdaf w el felous elly et7atet fehom, w yeb3at lel screen GoalsOverview gahez
// lw wahed lsa by7amel -> loading, lw wahed fe error -> error
// felous el ahdaf el mamsou7a mabtet7esebsh
final goalContributionsProvider = StreamProvider<List<GoalContribution>>(
  (ref) => ref.watch(goalRepositoryProvider).watchContributions(),
);

/// Goals + contributions combined into what the list shows.
/// Loading if either is loading; error if either failed.
final goalsOverviewProvider = Provider<AsyncValue<GoalsOverview>>((ref) {
  final goals = ref.watch(goalsProvider);
  final contributions = ref.watch(goalContributionsProvider);

  for (final s in <AsyncValue<Object?>>[goals, contributions]) {
    if (s.hasError) return AsyncError(s.error!, s.stackTrace ?? StackTrace.current);
  }
  if (!goals.hasValue || !contributions.hasValue) return const AsyncLoading();

  final liveIds = {for (final g in goals.requireValue) g.id};
  return AsyncData(buildGoalsOverview(
    goals: goals.requireValue,
    // Contributions of a deleted goal never count.
    contributions: contributions.requireValue.where((c) => liveIds.contains(c.goalId)).toList(),
    now: ref.watch(goalClockProvider)(),
  ));
});

/// Reloads the screen's data after an error.
void retryGoals(WidgetRef ref) {
  ref.invalidate(goalsProvider);
  ref.invalidate(goalContributionsProvider);
}

/// One goal for the detail screen. Data(null) = no such goal (deleted, or a
/// bad link). Loading if either source is loading; error if either failed.
final goalDetailProvider = Provider.family<AsyncValue<GoalDetail?>, String>((ref, id) {
  final goals = ref.watch(goalsProvider);
  final contributions = ref.watch(goalContributionsProvider);

  for (final s in <AsyncValue<Object?>>[goals, contributions]) {
    if (s.hasError) return AsyncError(s.error!, s.stackTrace ?? StackTrace.current);
  }
  if (!goals.hasValue || !contributions.hasValue) return const AsyncLoading();

  final matches = goals.requireValue.where((g) => g.id == id);
  if (matches.isEmpty) return const AsyncData(null);
  return AsyncData(buildGoalDetail(
    goal: matches.first,
    contributions: contributions.requireValue,
    now: ref.watch(goalClockProvider)(),
  ));
});
