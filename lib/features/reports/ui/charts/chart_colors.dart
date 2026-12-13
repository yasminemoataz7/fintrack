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

    int hash = 0;

    for (final codeUnit in categoryId.codeUnits) {
      hash = (hash * 31 + codeUnit) & 0x7FFFFFFF;
    }

    return categoryPalette[hash % categoryPalette.length];
  }
}
