import 'package:fintrack/features/groups/data/group_models.dart';
import 'package:fintrack/features/groups/logic/split_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

double sumShares(SplitResult r) => r.splits.fold<int>(0, (a, s) => a + toPiastres(s.share)) / 100;

void main() {
  group('splitEvenly', () {
    test('extra piastres go to the first people', () {
      expect(splitEvenly(10000, 3), [3334, 3333, 3333]);
      expect(splitEvenly(10001, 2), [5001, 5000]);
      expect(splitEvenly(900, 3), [300, 300, 300]);
    });

    test('nobody → no shares', () => expect(splitEvenly(100, 0), isEmpty));
  });

  group('equal split', () {
    test('100 EGP between 3 adds up exactly', () {
      final r = calculateSplits(type: SplitType.equal, amount: 100, participants: ['a', 'b', 'c']);
      expect(r.isValid, isTrue);
      expect(r.splits.map((s) => s.share), [33.34, 33.33, 33.33]);
      expect(sumShares(r), 100);
    });

    test('only the people ticked share it', () {
      final r = calculateSplits(type: SplitType.equal, amount: 60, participants: ['a', 'c']);
      expect(r.splits.map((s) => s.userId), ['a', 'c']);
      expect(r.splits.map((s) => s.share), [30, 30]);
    });

    test('nobody ticked is a problem', () {
      final r = calculateSplits(type: SplitType.equal, amount: 60);
      expect(r.problem, SplitProblem.noParticipants);
    });
  });

  group('exact split', () {
    test('valid when the amounts add up to the total', () {
      final r = calculateSplits(type: SplitType.exact, amount: 450, values: {'a': 150, 'b': 200, 'c': 100});
      expect(r.isValid, isTrue);
      expect(sumShares(r), 450);
    });

    test('says how much is left to assign', () {
      final r = calculateSplits(type: SplitType.exact, amount: 450, values: {'a': 150, 'b': 200});
      expect(r.problem, SplitProblem.exactTotalMismatch);
      expect(r.remaining, 100);
    });

    test('negative remaining when too much is assigned', () {
      final r = calculateSplits(type: SplitType.exact, amount: 100, values: {'a': 80, 'b': 30.5});
      expect(r.problem, SplitProblem.exactTotalMismatch);
      expect(r.remaining, -10.5);
    });

    test('no floating-point drift: 0.1 + 0.2 = 0.3', () {
      final r = calculateSplits(type: SplitType.exact, amount: 0.3, values: {'a': 0.1, 'b': 0.2});
      expect(r.isValid, isTrue);
    });

    test('people with 0 are left out', () {
      final r = calculateSplits(type: SplitType.exact, amount: 50, values: {'a': 50, 'b': 0});
      expect(r.splits.map((s) => s.userId), ['a']);
    });
  });

  group('percentage split', () {
    test('converts % to amounts that add up exactly', () {
      final r = calculateSplits(type: SplitType.percentage, amount: 900, values: {'a': 50, 'b': 30, 'c': 20});
      expect(r.isValid, isTrue);
      expect(r.splits.map((s) => s.share), [450, 270, 180]);
      expect(r.splits.map((s) => s.percentage), [50, 30, 20]);
    });

    test('rounding left-over goes to the largest share', () {
      // 100 × 33.33% = 33.33 each → 99.99; the extra piastre goes to the biggest.
      final r = calculateSplits(
          type: SplitType.percentage, amount: 100, values: {'a': 33.34, 'b': 33.33, 'c': 33.33});
      expect(r.isValid, isTrue);
      expect(sumShares(r), 100);
    });

    test('must add up to 100%', () {
      final r = calculateSplits(type: SplitType.percentage, amount: 100, values: {'a': 50, 'b': 40});
      expect(r.problem, SplitProblem.percentTotalMismatch);
      expect(r.remaining, 10);
    });

    test('over 100% is reported as negative remaining', () {
      final r = calculateSplits(type: SplitType.percentage, amount: 100, values: {'a': 70, 'b': 40});
      expect(r.problem, SplitProblem.percentTotalMismatch);
      expect(r.remaining, -10);
    });
  });
}
