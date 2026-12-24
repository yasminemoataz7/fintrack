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

    group('forCategories (one chart)', () {
      test('gives every category its own colour while the palette lasts', () {
        final ids = [
          for (int i = 0; i < ReportChartColors.categoryPalette.length; i++)
            'category-$i',
        ];

        final colors = ReportChartColors.forCategories(ids);

        expect(colors.values.toSet().length, ids.length);
      });

      test('the mock categories that share a hashed colour get different ones', () {
        // With the hash alone, Rent & Housing and Transport were both pink,
        // and Entertainment and Subscriptions both teal.
        final colors = ReportChartColors.forCategories([
          'c-rent',
          'c-food',
          'c-health',
          'c-groceries',
          'c-transport',
          'c-fun',
          'c-mobile',
          'c-subs',
          'c-education',
        ]);

        expect(colors.values.toSet().length, 9);
      });

      test('the first category keeps its usual colour', () {
        final colors = ReportChartColors.forCategories(
          ['c-groceries', 'c-food'],
        );

        expect(
          colors['c-groceries'],
          ReportChartColors.forCategory('c-groceries'),
        );
      });

      test('uncategorized stays grey and repeats are ignored', () {
        final colors = ReportChartColors.forCategories(
          [null, 'c-food', 'c-food'],
        );

        expect(colors[null], ReportChartColors.uncategorized);
        expect(colors.length, 2);
      });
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
