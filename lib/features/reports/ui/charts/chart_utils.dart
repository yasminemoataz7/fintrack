
import 'dart:math' as math;

/// Calculates a readable interval for a financial chart axis.
///
/// Uses rounded intervals based on multiples of 1, 2, 5 or 10.
double calculateChartInterval(double highestAmount) {
  if (highestAmount <= 0) {
    return 1;
  }

  final roughInterval = highestAmount / 4;

  final magnitude = math.pow(
    10,
    (math.log(roughInterval) / math.ln10).floor(),
  ).toDouble();

  final normalized = roughInterval / magnitude;

  if (normalized <= 1) return magnitude;
  if (normalized <= 2) return 2 * magnitude;
  if (normalized <= 5) return 5 * magnitude;

  return 10 * magnitude;
}
