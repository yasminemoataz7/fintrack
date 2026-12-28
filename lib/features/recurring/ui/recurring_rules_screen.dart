import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/error_snackbar.dart';
import '../../../l10n/app_localizations.dart';
import '../../categories/data/category_models.dart';
import '../../categories/ui/category_icons.dart';
import '../../categories/ui/category_labels.dart';
import '../../transactions/logic/transaction_providers.dart';
import '../data/recurring_models.dart';
import '../logic/recurring_providers.dart';
import '../logic/recurring_schedule.dart';

String frequencyLabel(AppLocalizations t, RecurringFrequency f) => switch (f) {
      RecurringFrequency.daily => t.freqDaily,
      RecurringFrequency.weekly => t.freqWeekly,
      RecurringFrequency.monthly => t.freqMonthly,
      RecurringFrequency.yearly => t.freqYearly,
    };

/// All recurring rules, with a switch to pause or resume each one.
class RecurringRulesScreen extends ConsumerWidget {
  const RecurringRulesScreen({super.key});

  Future<void> _setActive(
    BuildContext context,
    WidgetRef ref,
    RecurringRule rule,
    bool active,
  ) async {
    try {
      if (active) {
        await ref.read(recurringRunnerProvider).resume(rule);
      } else {
        await ref.read(recurringRuleRepositoryProvider).save(rule.copyWith(isActive: false));
      }
    } catch (e) {
      if (context.mounted) showErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dates = MaterialLocalizations.of(context);
    final rules = ref.watch(recurringRulesProvider);
    final categories = ref.watch(categoriesByIdProvider);
    final today = dateOnly(DateTime.now());

    Widget tile(RecurringRule r) {
      final category = categories[r.categoryId];
      final overdue = r.isActive && dateOnly(r.nextRunAt).isBefore(today);
      final signed = r.type == EntryType.income ? r.amount : -r.amount;
      final status = !r.isActive
          ? t.paused
          : overdue
              ? t.ruleOverdue
              : t.nextOn(dates.formatMediumDate(r.nextRunAt));
      return ListTile(
        key: ValueKey(r.id),
        onTap: () => context.push(Routes.editRecurring(r.id)),
        leading: CircleAvatar(child: Icon(categoryIcon(category?.icon), size: 20)),
        title: Text(
          r.note ?? r.merchant ?? (category == null ? '' : categoryLabel(t, category)),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${formatEgp(signed, locale: locale)} · ${frequencyLabel(t, r.frequency)}'),
            Text(
              status,
              style: TextStyle(
                color: overdue ? Theme.of(context).colorScheme.error : AppColors.grey,
              ),
            ),
          ],
        ),
        trailing: Switch(
          value: r.isActive,
          onChanged: (v) => _setActive(context, ref, r, v),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(t.recurring)),
      floatingActionButton: FloatingActionButton(
        key: const Key('add-rule'),
        tooltip: t.addRecurring,
        onPressed: () => context.push(Routes.addRecurring),
        child: const Icon(Icons.add),
      ),
      body: rules.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (items) => items.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    t.noRecurringRules,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.grey),
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.only(bottom: 96),
                children: [for (final r in items) tile(r)],
              ),
      ),
    );
  }
}
