import 'package:fintrack/features/reports/ui/charts/chart_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('calculateChartInterval', () {
    test('returns a safe interval when the amount is zero', () {
      expect(
        calculateChartInterval(0),
        1.0,
      );
    });

    test('returns a safe interval for negative amounts', () {
      expect(
        calculateChartInterval(-100),
        1.0,
      );
    });

    test('calculates interval for small financial amounts', () {
      expect(
        calculateChartInterval(320),
        100.0,
      );
    });

    test('calculates interval for moderate financial amounts', () {
      expect(
        calculateChartInterval(745),
        200.0,
      );
    });

    test('calculates interval for amounts in thousands', () {
      expect(
        calculateChartInterval(3000),
        1000.0,
      );
    });

    test('calculates interval for larger financial amounts', () {
      expect(
        calculateChartInterval(7500),
        2000.0,
      );
    });

    test('supports fractional financial amounts', () {
      expect(
        calculateChartInterval(0.50),
        closeTo(0.20, 0.000001),
      );
    });

    test('supports very large financial amounts', () {
      expect(
        calculateChartInterval(1000000),
        500000.0,
      );
    });
  });
}
