import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/load_error_view.dart';
import '../../../l10n/app_localizations.dart';
import '../data/goal_models.dart';
import '../logic/goal_providers.dart';

/// Most one contribution can be. Far above any student's saving, so it only
/// catches typos (an extra zero), and well inside the database's numeric(12,2).
const maxContributionAmount = 1000000.0;

/// Add money to a savings goal (M3): an amount and a date (today by default).
/// Route: /budgets/goals/:goalId/contribute.
class AddContributionScreen extends ConsumerStatefulWidget {
  const AddContributionScreen({super.key, required this.goalId});

  final String goalId;

  @override
  ConsumerState<AddContributionScreen> createState() => _AddContributionScreenState();
}

class _AddContributionScreenState extends ConsumerState<AddContributionScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  DateTime? _date; // null = today
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  DateTime get _today => dateOnly(ref.read(goalClockProvider)());

  String? _validateAmount(String? v) {
    final basic = Validators.amount(v);
    if (basic != null) return basic;
    if (double.parse(v!.trim()) > maxContributionAmount) {
      return AppLocalizations.of(context).contributionAmountTooBig;
    }
    return null;
  }

  /// A contribution is money already saved, so no future dates.
  Future<void> _pickDate() async {
    final today = _today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? today,
      firstDate: DateTime(today.year - 5, today.month, today.day),
      lastDate: today,
    );
    if (picked != null) setState(() => _date = dateOnly(picked));
  }

  void _leave() => context.canPop() ? context.pop() : context.go(Routes.goalDetail(widget.goalId));

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(goalRepositoryProvider).addContribution(GoalContribution(
            id: '',
            goalId: widget.goalId,
            amount: double.parse(_amount.text.trim()),
            date: _date ?? _today,
          ));
      if (mounted) _leave();
    } catch (_) {
      // Friendly message instead of the raw exception.
      if (mounted) setState(() => _error = AppLocalizations.of(context).contributionSaveError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final goal = ref.watch(goalDetailProvider(widget.goalId));

    return Scaffold(
      appBar: AppBar(title: Text(t.addContribution)),
      body: goal.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => LoadErrorView(
          key: const Key('contribution-load-error'),
          message: t.goalsLoadError,
          retryKey: const Key('contribution-load-retry'),
          onRetry: () => retryGoals(ref),
        ),
        // The goal was deleted (or the link is wrong): nothing to add to.
        data: (d) => d == null
            ? Center(
                key: const Key('contribution-not-found'),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(t.goalNotFound, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: () => context.go(Routes.goals),
                      child: Text(t.backToGoals),
                    ),
                  ]),
                ),
              )
            : Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(t.contributionTo(d.goal.name),
                              key: const Key('contribution-goal'),
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 20),
                          AppTextField(
                            key: const Key('contribution-amount'),
                            controller: _amount,
                            hint: t.contributionAmount,
                            icon: Icons.payments_outlined,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            textInputAction: TextInputAction.done,
                            validator: _validateAmount,
                            onSubmitted: (_) => _busy ? null : _submit(),
                          ),
                          const SizedBox(height: 12),
                          InkWell(
                            key: const Key('contribution-date'),
                            borderRadius: BorderRadius.circular(12),
                            onTap: _pickDate,
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: t.contributionDate,
                                prefixIcon: const Icon(Icons.event_outlined, size: 20),
                              ),
                              child: Text(MaterialLocalizations.of(context)
                                  .formatShortDate(_date ?? _today)),
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Text(_error!,
                                key: const Key('contribution-error'),
                                style: TextStyle(color: scheme.error),
                                textAlign: TextAlign.center),
                          ],
                          const SizedBox(height: 24),
                          FilledButton(
                            key: const Key('contribution-save'),
                            onPressed: _busy ? null : _submit,
                            child: _busy
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Text(t.save),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            key: const Key('contribution-cancel'),
                            onPressed: _busy ? null : _leave,
                            child: Text(t.cancel),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
