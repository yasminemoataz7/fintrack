import 'income_allocation_models.dart';

/// CONTRACT (M3). M2's add-transaction flow may call [addAllocation] right
/// after an income is saved (see showIncomeDecision in the budgets UI).
abstract class IncomeAllocationRepository {
  /// Every decision; emits again whenever one changes.
  Stream<List<IncomeAllocation>> watchAllocations();

  Future<List<IncomeAllocation>> getAllocations();

  /// First decision for an income. Throws [DuplicateAllocationException] if
  /// that transaction already has one.
  Future<IncomeAllocation> addAllocation(IncomeAllocation allocation);

  /// Change an existing decision (same id).
  Future<IncomeAllocation> updateAllocation(IncomeAllocation allocation);
}

/// One decision per income transaction, in every implementation.
void ensureOneAllocationPerIncome(Iterable<IncomeAllocation> all, IncomeAllocation a) {
  if (all.any((x) => x.transactionId == a.transactionId && x.id != a.id)) {
    throw DuplicateAllocationException(a.transactionId);
  }
}
