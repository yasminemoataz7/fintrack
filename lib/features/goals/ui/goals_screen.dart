import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/load_error_view.dart';
import '../../../l10n/app_localizations.dart';
import '../logic/goal_calculator.dart';
import '../logic/goal_providers.dart';
import 'goal_editor_sheet.dart';

/// Savings goals list (M3): saved vs. target, deadline, what to save per
/// month, and whether the goal is on track or behind. Tapping a goal opens
/// its detail screen.
class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  /// On screens wider than this the list stays a centred column instead of
  /// stretching across the whole width (tablet or landscape).
  static const maxContentWidth = 640.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final overview = ref.watch(goalsOverviewProvider);
    final data = overview.valueOrNull;

    return Scaffold(
      appBar: AppBar(title: Text(t.goals)),
      floatingActionButton: data != null && !data.isEmpty
          ? FloatingActionButton.extended(
              key: const Key('goals-fab'),
              onPressed: () => showGoalEditor(context),
              icon: const Icon(Icons.add),
              label: Text(t.addGoal),
            )
          : null,
      body: overview.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => LoadErrorView(
          key: const Key('goals-error'),
          message: t.goalsLoadError,
          retryKey: const Key('goals-retry'),
          onRetry: () => retryGoals(ref),
        ),
        data: (o) => o.isEmpty
            ? _EmptyState(onAdd: () => showGoalEditor(context))
            : Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: maxContentWidth),
                  child: ListView.separated(
                    key: const Key('goals-list'),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: o.goals.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) => _GoalTile(
                      progress: o.goals[i],
                      onTap: () => context.push(Routes.goalDetail(o.goals[i].goal.id)),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Colour + short label for a goal's status.
(Color, String) goalStatusLook(BuildContext context, GoalProgress p) {
  final t = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toLanguageTag();
  String egp(num v) => formatEgp(v, locale: locale);
  final scheme = Theme.of(context).colorScheme;
  return switch (p.status) {
    GoalStatus.achieved => (AppColors.mint, t.goalReached),
    GoalStatus.onTrack => (AppColors.mint, t.goalOnTrack(egp(p.requiredPerMonth!))),
    GoalStatus.behind when p.isOverdue => (scheme.error, t.goalOverdue(egp(p.remaining))),
    GoalStatus.behind =>
      (AppColors.amber, t.goalBehind(egp(p.shortfall), egp(p.requiredPerMonth!))),
    GoalStatus.noDeadline => (scheme.onSurfaceVariant, t.goalToGo(egp(p.remaining))),
  };
}

class _GoalTile extends StatelessWidget {
  const _GoalTile({required this.progress, required this.onTap});

  final GoalProgress progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final p = progress;
    final (color, status) = goalStatusLook(context, p);
    String egp(num v) => formatEgp(v, locale: locale);

    return Card(
      key: Key('goal-tile-${p.goal.id}'),
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: BorderSide(color: Theme.of(context).dividerTheme.color ?? AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.savings_outlined, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(p.goal.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
              if (p.goal.deadline != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2, left: 28),
                  child: Text(
                    t.goalDue(MaterialLocalizations.of(context).formatShortDate(p.goal.deadline!)),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: p.ratio.clamp(0.0, 1.0),
                minHeight: 8,
                color: color,
                backgroundColor: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 6),
              // Wrap, not Row: on narrow phones the amounts move to the next
              // line instead of overflowing.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 2,
                children: [
                  Text(status, style: TextStyle(color: color, fontSize: 12)),
                  Text(t.goalSavedOf(egp(p.saved), egp(p.target)),
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Center(
      key: const Key('goals-empty'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.savings_outlined, size: 56, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(t.goalsEmptyTitle,
                style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text(t.goalsEmptyBody, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('goals-empty-add'),
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: Text(t.addGoal),
            ),
          ],
        ),
      ),
    );
  }
}
