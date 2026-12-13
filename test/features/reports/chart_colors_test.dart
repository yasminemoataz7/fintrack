import 'package:fintrack/features/reports/ui/charts/chart_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ReportChartColors', () {
    test('assigns a consistent colour to the same category', () {
      const categoryId = 'c-groceries';

      final firstColor = ReportChartColors.forCategory(
        categoryId,
      );

      for (int i = 0; i < 10; i++) {
        expect(
          ReportChartColors.forCategory(categoryId),
          firstColor,
        );
      }
    });

    test('assigns a variety of colours to different categories', () {
      final colors = <Color>{
        for (int i = 0; i < 50; i++)
          ReportChartColors.forCategory('category-$i'),
      };

      expect(
        colors.length,
        greaterThan(1),
      );
    });

    test('uses uncategorized colour for a null category ID', () {
      expect(
        ReportChartColors.forCategory(null),
        ReportChartColors.uncategorized,
      );
    });

    test('uses uncategorized colour for an empty category ID', () {
      expect(
        ReportChartColors.forCategory(''),
        ReportChartColors.uncategorized,
      );
    });

    test('uses different colours for income and expenses', () {
      expect(
        ReportChartColors.income,
        isNot(ReportChartColors.expense),
      );
    });

    test('daily spending uses the same accent as income', () {
      expect(
        ReportChartColors.dailySpending,
        ReportChartColors.income,
      );
    });
  });
}
