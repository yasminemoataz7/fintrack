import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/sync/sync_providers.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/logic/auth_providers.dart';
import '../../transactions/logic/transaction_providers.dart';
import '../data/recurring_models.dart';
import '../data/recurring_rule_repository.dart';
import 'recurring_runner.dart';

final recurringRuleRepositoryProvider = Provider<RecurringRuleRepository>((ref) {
  if (ref.watch(useMocksProvider)) return MockRecurringRuleRepository();
  return LocalRecurringRuleRepository(ref.watch(syncedTableProvider('recurring_rules')));
});

/// All rules, the one due soonest first. M3's upcoming bills are the active
/// expense rules in this list.
final recurringRulesProvider = StreamProvider<List<RecurringRule>>(
  (ref) => ref.watch(recurringRuleRepositoryProvider).watchRules(),
);

final recurringRunnerProvider = Provider<RecurringRunner>(
  (ref) => RecurringRunner(
    rules: ref.watch(recurringRuleRepositoryProvider),
    transactions: ref.watch(transactionRepositoryProvider),
  ),
);

/// Creates due transactions on app start, after sign-in and when the app comes
/// back to the foreground. Watched once by FinTrackApp.
final recurringLifecycleProvider = Provider<void>((ref) {
  var signedIn = false;

  Future<void> runDue() async {
    if (!signedIn) return;
    try {
      // Download first, so the rules and what they already created are current.
      if (!ref.read(useMocksProvider)) await ref.read(syncServiceProvider).syncNow();
      if (signedIn) await ref.read(recurringRunnerProvider).run();
    } catch (_) {
      // Tried again on the next start or resume.
    }
  }

  final lifecycle = AppLifecycleListener(onResume: runDue);
  ref.onDispose(lifecycle.dispose);

  ref.listen<AsyncValue<AppUser?>>(
    authStateProvider,
    (previous, next) {
      final now = next.valueOrNull;
      signedIn = now != null;
      if (now != null && now.id != previous?.valueOrNull?.id) unawaited(runDue());
    },
    fireImmediately: true,
  );
});
