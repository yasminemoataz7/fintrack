import '../data/group_models.dart';

/// Money is worked out in whole piastres (1 EGP = 100) so splits always add
/// up exactly to the expense amount, with no floating-point drift.
int toPiastres(num egp) => (egp * 100).round();
double toEgp(int piastres) => piastres / 100;

/// Splits [total] piastres between [count] people as evenly as possible.
/// The first `total % count` people pay one piastre more, e.g.
/// 100.00 / 3 → 33.34, 33.33, 33.33.
List<int> splitEvenly(int total, int count) {
  if (count <= 0) return const [];
  final base = total ~/ count;
  final extra = total % count;
  return [for (var i = 0; i < count; i++) base + (i < extra ? 1 : 0)];
}

/// Why a split can't be saved yet.
enum SplitProblem {
  /// Nobody is selected to share the expense.
  noParticipants,

  /// Exact amounts don't add up to the expense amount.
  exactTotalMismatch,

  /// Percentages don't add up to 100%.
  percentTotalMismatch,
}

/// The splits to save, or the [problem] that stops saving.
class SplitResult {
  const SplitResult({required this.splits, this.problem, this.remaining = 0});

  final List<ExpenseSplit> splits;
  final SplitProblem? problem;

  /// Exact: EGP still to assign. Percentage: % still to assign.
  /// Negative = too much was assigned.
  final double remaining;

  bool get isValid => problem == null;
}

/// Works out each person's share of [amount].
///
/// - [SplitType.equal]: shared evenly between [participants].
/// - [SplitType.exact]: [values] holds each person's amount in EGP;
///   they must add up to [amount].
/// - [SplitType.percentage]: [values] holds each person's %; they must add
///   up to 100. Rounding left-overs go to the largest share, so the shares
///   still add up to [amount] exactly.
///
/// People with no value (or 0) in exact / percentage splits are left out.
SplitResult calculateSplits({
  required SplitType type,
  required double amount,
  List<String> participants = const [],
  Map<String, double> values = const {},
}) {
  final total = toPiastres(amount);

  switch (type) {
    case SplitType.equal:
      if (participants.isEmpty) {
        return const SplitResult(splits: [], problem: SplitProblem.noParticipants);
      }
      final shares = splitEvenly(total, participants.length);
      return SplitResult(splits: [
        for (var i = 0; i < participants.length; i++)
          ExpenseSplit(userId: participants[i], share: toEgp(shares[i])),
      ]);

    case SplitType.exact:
      final entries = values.entries.where((e) => toPiastres(e.value) > 0).toList();
      if (entries.isEmpty) {
        return SplitResult(
            splits: const [], problem: SplitProblem.noParticipants, remaining: amount);
      }
      final assigned = entries.fold<int>(0, (sum, e) => sum + toPiastres(e.value));
      final remaining = toEgp(total - assigned);
      final splits = [
        for (final e in entries) ExpenseSplit(userId: e.key, share: toEgp(toPiastres(e.value))),
      ];
      if (assigned != total) {
        return SplitResult(
            splits: splits, problem: SplitProblem.exactTotalMismatch, remaining: remaining);
      }
      return SplitResult(splits: splits);

    case SplitType.percentage:
      final entries = values.entries.where((e) => toPiastres(e.value) > 0).toList();
      if (entries.isEmpty) {
        return const SplitResult(
            splits: [], problem: SplitProblem.noParticipants, remaining: 100);
      }
      // Percentages are kept to 2 decimals, so compare in hundredths of a %.
      final percentHundredths = entries.fold<int>(0, (sum, e) => sum + toPiastres(e.value));
      final remaining = toEgp(10000 - percentHundredths);
      if (percentHundredths != 10000) {
        return SplitResult(
            splits: const [], problem: SplitProblem.percentTotalMismatch, remaining: remaining);
      }
      final shares = [for (final e in entries) (total * toPiastres(e.value) / 10000).round()];
      final diff = total - shares.fold<int>(0, (a, b) => a + b);
      if (diff != 0) {
        var largest = 0;
        for (var i = 1; i < shares.length; i++) {
          if (shares[i] > shares[largest]) largest = i;
        }
        shares[largest] += diff;
      }
      return SplitResult(splits: [
        for (var i = 0; i < entries.length; i++)
          ExpenseSplit(
            userId: entries[i].key,
            share: toEgp(shares[i]),
            percentage: toEgp(toPiastres(entries[i].value)),
          ),
      ]);
  }
}
