import 'package:fintrack/app.dart';
import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/settings/settings_providers.dart';
import 'package:fintrack/core/theme/app_theme.dart';
import 'package:fintrack/features/transactions/ui/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every primary button is black, and white in dark mode', () {
    for (final (theme, color) in [(AppTheme.light, AppColors.ink), (AppTheme.dark, Colors.white)]) {
      expect(theme.filledButtonTheme.style!.backgroundColor!.resolve({}), color);
      expect(theme.floatingActionButtonTheme.backgroundColor, color);
      expect(theme.floatingActionButtonTheme.foregroundColor, theme.scaffoldBackgroundColor);
    }
  });

  Future<ThemeData> homeTheme(WidgetTester tester, Locale locale, ThemeMode mode) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        useMocksProvider.overrideWithValue(true),
        localeProvider.overrideWith((_) => locale),
        themeModeProvider.overrideWith((_) => mode),
      ],
      child: const FinTrackApp(),
    ));
    await tester.pumpAndSettle();
    return Theme.of(tester.element(find.byType(HomeScreen)));
  }

  testWidgets('English uses only the platform font, so digits match the letters', (tester) async {
    final theme = await homeTheme(tester, const Locale('en'), ThemeMode.light);
    expect(theme.textTheme.bodyMedium!.fontFamilyFallback, isNull);
  });

  testWidgets('Arabic uses the Arabic font and keeps dark mode', (tester) async {
    final theme = await homeTheme(tester, const Locale('ar'), ThemeMode.dark);
    expect(theme.textTheme.bodyMedium!.fontFamilyFallback, AppTheme.fontFamilyFallback);
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, AppTheme.dark.scaffoldBackgroundColor);
  });
}
