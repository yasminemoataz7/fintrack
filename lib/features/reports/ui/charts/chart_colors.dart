import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Shared colours used by the financial report charts.
class ReportChartColors {
  ReportChartColors._();

  static const Color income = AppColors.mint;

  static const Color expense = Color(0xFFDE7878);

  static const Color dailySpending = AppColors.mint;

  static const Color uncategorized = Color(0xFF8C8C8C);

  static const List<Color> categoryPalette = [
    AppColors.mint,
    Color(0xFF5798DB),
    Color(0xFF9274D0),
    Color(0xFFE5AC49),
    Color(0xFFDE7878),
    Color(0xFF2AA6A4),
    Color(0xFF6875D1),
    Color(0xFFD77BA8),
    Color(0xFFE58B42),
    Color(0xFF91A84D),
    Color(0xFF4AB5DC),
    Color(0xFF8493A5),
  ];

  /// Assigns a consistent colour using the category ID.
  static Color forCategory(String? categoryId) {
    if (categoryId == null || categoryId.isEmpty) {
      return uncategorized;
    }

    return categoryPalette[_paletteIndex(categoryId)];
  }

  /// Colours for the categories of one chart, all different from each
  /// other while the palette lasts.
  ///
  /// Each category starts from its usual [forCategory] colour. When an
  /// earlier category in [categoryIds] already has that colour, it takes the
  /// next free one in the palette. Pass the categories largest first, so the
  /// biggest slices keep their usual colour.
  static Map<String?, Color> forCategories(Iterable<String?> categoryIds) {
    final colors = <String?, Color>{};
    final used = <int>{};

    for (final id in categoryIds) {
      if (colors.containsKey(id)) {
        continue;
      }

      if (id == null || id.isEmpty) {
        colors[id] = uncategorized;
        continue;
      }

      var index = _paletteIndex(id);

      if (used.length < categoryPalette.length) {
        while (used.contains(index)) {
          index = (index + 1) % categoryPalette.length;
        }
      }

      used.add(index);
      colors[id] = categoryPalette[index];
    }

    return colors;
  }

  static int _paletteIndex(String categoryId) {
    int hash = 0;

    for (final codeUnit in categoryId.codeUnits) {
      hash = (hash * 31 + codeUnit) & 0x7FFFFFFF;
    }

    return hash % categoryPalette.length;
  }
}
