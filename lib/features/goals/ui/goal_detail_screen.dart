import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../../core/widgets/error_snackbar.dart';
import '../../../core/widgets/load_error_view.dart';
import '../../../l10n/app_localizations.dart';
import '../data/goal_models.dart';
import '../logic/goal_calculator.dart';
import '../logic/goal_providers.dart';
import 'goal_editor_sheet.dart';
import 'goals_screen.dart';

/// One savings goal in detail (M3): saved vs. target, deadline, what to save
/// per month, on track or behind, and the contributions behind the saved
/// amount. Route: /budgets/goals/:goalId.
class GoalDetailScreen extends ConsumerWidget {
  const GoalDetailScreen({super.key, required this.goalId});

  final String goalId;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final ok = await confirmDelete(context,
        title: t.deleteGoalTitle, body: t.deleteGoalBody, keyPrefix: 'goal');
    if (!ok) return;
    try {
      await ref.read(goalRepositoryProvider).deleteGoal(goalId);
      if (context.mounted) _leave(context);
    } catch (_) {
      if (context.mounted) {
        showErrorSnackBar(context, AppLocalizations.of(context).budgetSaveError);
      }
    }
  }

  void _leave(BuildContext context) => context.canPop() ? context.pop() : context.go(Routes.goals);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final detail = ref.watch(goalDetailProvider(goalId));
    final d = detail.valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(d?.goal.name ?? t.goals, overflow: TextOverflow.ellipsis),
        actions: [
          if (d != null) ...[
            IconButton(
              key: const Key('goal-detail-edit'),
              tooltip: t.editGoal,
              icon: const Icon(Icons.edit_outlined),
              // Delete lives in the app bar here, so the sheet hides its own.
              onPressed: () => showGoalEditor(context, existing: d.goal, allowDelete: false),
            ),
            IconButton(
              key: const Key('goal-detail-delete'),
              tooltip: t.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, ref),
            ),
          ],
        ],
      ),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => LoadErrorView(
          key: const Key('goal-detail-error'),
          message: t.goalsLoadError,
          retryKey: const Key('goal-detail-retry'),
          onRetry: () => retryGoals(ref),
        ),
        data: (d) => d == null
            ? _NotFound(onBack: () => _leave(context))
            : _DetailBody(detail: d),
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.detail});

  final GoalDetail detail;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: GoalsScreen.maxContentWidth),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _SummaryCard(progress: detail.progress),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('goal-detail-add-contribution'),
              onPressed: () => context.push(Routes.addContribution(detail.goal.id)),
              icon: const Icon(Icons.add),
              label: Text(t.addContribution),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(t.contributionsTitle, style: Theme.of(context).textTheme.titleSmall),
            ),
            if (detail.contributions.isEmpty)
              Padding(
                key: const Key('goal-detail-no-contributions'),
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(t.goalNoContributions, textAlign: TextAlign.center),
              ),
            for (final c in detail.contributions) _ContributionTile(contribution: c),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.progress});

  final GoalProgress progress;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final textTheme = Theme.of(context).textTheme;
    final p = progress;
    // Same colour and wording as the list tile.
    final (color, status) = goalStatusLook(context, p);
    String egp(num v) => formatEgp(v, locale: locale);

    return Card(
      key: const Key('goal-detail-summary'),
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: BorderSide(color: Theme.of(context).dividerTheme.color ?? AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              egp(p.saved),
              key: const Key('goal-detail-saved'),
              style: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(t.goalDetailOf(egp(p.target)), key: const Key('goal-detail-target')),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: p.ratio.clamp(0.0, 1.0),
              minHeight: 10,
              color: color,
              backgroundColor: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(5),
            ),
            const SizedBox(height: 8),
            Text(status,
                key: const Key('goal-detail-status'),
                style: TextStyle(color: color, fontWeight: FontWeight.w600)),
            if (p.goal.deadline != null || p.requiredPerMonth != null) const Divider(height: 24),
            if (p.goal.deadline != null)
              _InfoRow(
                key: const Key('goal-detail-deadline'),
                label: t.goalRowDeadline,
                value: MaterialLocalizations.of(context).formatShortDate(p.goal.deadline!),
              ),
            if (p.requiredPerMonth != null)
              _InfoRow(
                key: const Key('goal-detail-per-month'),
                label: t.goalRowPerMonth,
                value: egp(p.requiredPerMonth!),
              ),
            if (p.expectedByNow != null)
              _InfoRow(
                key: const Key('goal-detail-expected'),
                label: t.goalRowExpected,
                value: egp(p.expectedByNow!),
              ),
          ],
        ),
      ),
    );
  }
}

/// Label on one side, value on the other; wraps on narrow phones.
class _InfoRow extends StatelessWidget {
  const _InfoRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _ContributionTile extends StatelessWidget {
  const _ContributionTile({required this.contribution});

  final GoalContribution contribution;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final c = contribution;
    return ListTile(
      key: Key('goal-contribution-${c.id}'),
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.savings_outlined),
      title: Text(MaterialLocalizations.of(context).formatShortDate(c.date)),
      trailing: Text('+${formatEgp(c.amount, locale: locale)}',
          style: const TextStyle(color: AppColors.mint, fontWeight: FontWeight.w600)),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Center(
      key: const Key('goal-detail-not-found'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 48),
            const SizedBox(height: 12),
            Text(t.goalNotFound, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onBack, child: Text(t.backToGoals)),
          ],
        ),
      ),
    );
  }
}
