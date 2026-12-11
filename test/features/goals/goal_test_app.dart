import 'dart:async';

import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/router/routes.dart';
import 'package:fintrack/core/theme/app_theme.dart';
import 'package:fintrack/features/goals/data/goal_models.dart';
import 'package:fintrack/features/goals/data/goal_repository.dart';
import 'package:fintrack/features/goals/data/mock_goal_repository.dart';
import 'package:fintrack/features/goals/logic/goal_providers.dart';
import 'package:fintrack/features/goals/ui/add_contribution_screen.dart';
import 'package:fintrack/features/goals/ui/goal_detail_screen.dart';
import 'package:fintrack/features/goals/ui/goals_screen.dart';
import 'package:fintrack/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

// Shared setup for the Savings goals widget tests.

/// Pinned "today". The mock seed (relative to this) is:
///  - Summer trip  5,000, due Mar 25 2027, saved 1,000 → behind
///  - Laptop      12,000, due Mar 25 2027, saved 7,000 → on track
///  - Emergency fund 3,000, no deadline,   saved   750
///  - Headphones   1,500, due Jan 15 2027, saved 1,500 → reached
/// Goals were created 90 days ago, so the schedule is 50% through.
final now = DateTime(2026, 12, 25, 12);

MockGoalRepository seeded() => MockGoalRepository(clock: () => now);
MockGoalRepository empty() => MockGoalRepository(clock: () => now, seed: false);

/// Each stream fails the first time it is watched, then works (for "Try again").
class FlakyGoalRepository extends MockGoalRepository {
  FlakyGoalRepository() : super(clock: () => now);
  int watches = 0;

  @override
  Stream<List<Goal>> watchGoals() {
    watches++;
    if (watches == 1) return Stream.error(Exception('network down'));
    return super.watchGoals();
  }
}

/// Never emits (for the loading state).
class SlowGoalRepository extends MockGoalRepository {
  SlowGoalRepository() : super(clock: () => now, seed: false);
  final _never = StreamController<List<Goal>>();

  @override
  Stream<List<Goal>> watchGoals() => _never.stream;
}

/// Saving a contribution can be held back ([gate]) or made to fail ([failNext]).
class ControlledGoalRepository extends MockGoalRepository {
  ControlledGoalRepository() : super(clock: () => now);
  Completer<void>? gate;
  bool failNext = false;

  @override
  Future<GoalContribution> addContribution(GoalContribution input) async {
    if (gate != null) await gate!.future;
    if (failNext) {
      failNext = false;
      throw Exception('network down');
    }
    return super.addContribution(input);
  }
}

/// A tall portrait phone (tall so every tile is built without scrolling).
const phone = Size(360, 2000);

/// A phone in landscape / small tablet: wider than the content column.
const landscape = Size(900, 1200);

Future<void> pumpGoals(
  WidgetTester tester, {
  GoalRepository? repo,
  Locale locale = const Locale('en'),
  bool settle = true,
  Size logicalSize = phone,
  String? at,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = logicalSize * 3;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: at ?? Routes.goals,
    routes: [
      GoRoute(
        path: Routes.goals,
        builder: (_, __) => const GoalsScreen(),
        routes: [
          GoRoute(
            path: ':goalId',
            builder: (_, state) => GoalDetailScreen(goalId: state.pathParameters['goalId']!),
            routes: [
              GoRoute(
                path: 'contribute',
                builder: (_, state) =>
                    AddContributionScreen(goalId: state.pathParameters['goalId']!),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(ProviderScope(
    overrides: [
      useMocksProvider.overrideWithValue(true),
      goalClockProvider.overrideWithValue(() => now),
      goalRepositoryProvider.overrideWithValue(repo ?? seeded()),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      theme: AppTheme.light,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    ),
  ));
  if (settle) await tester.pumpAndSettle();
}

/// Opens the detail screen of [id] directly.
Future<void> pumpGoalDetail(
  WidgetTester tester,
  String id, {
  GoalRepository? repo,
  Locale locale = const Locale('en'),
  bool settle = true,
  Size logicalSize = phone,
}) =>
    pumpGoals(tester,
        repo: repo, locale: locale, settle: settle, logicalSize: logicalSize, at: Routes.goalDetail(id));

Finder goalTile(String id) => find.byKey(Key('goal-tile-$id'));
Finder byKey(String key) => find.byKey(Key(key));
