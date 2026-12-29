// shakl el app kolo: alwan, font, zarayer
import 'package:flutter/material.dart';

/// Brand colours.
class AppColors {
  AppColors._();

  static const mint = Color(0xFF22C38E);
  static const mintSoft = Color(0xFFE3F7EF);
  static const ink = Color(0xFF1E1E1E);
  static const grey = Color(0xFF8C8C8C);
  static const border = Color(0xFFE3E3E3);
  static const surfaceGrey = Color(0xFFF1F1F1);

  /// Budget at 80% or more (warning). Exceeded uses colorScheme.error.
  static const amber = Color(0xFFF5A524);

  static const darkBg = Color(0xFF111312);
  static const darkSurface = Color(0xFF1C1F1E);
  static const darkBorder = Color(0xFF2F3432);
}

class AppTheme {
  AppTheme._();

  /// The font for Arabic (declared under `fonts:` in pubspec.yaml). It also
  /// has its own digits and punctuation, so it is only used when the app is in
  /// Arabic. Everything else uses the platform font.
  static const fontFamilyFallback = ['NotoNaskhArabic'];
  static const radius = 12.0;

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  /// The same theme with the Arabic font.
  static ThemeData arabic(Brightness brightness) =>
      _build(brightness, fontFallback: fontFamilyFallback);

  static ThemeData _build(Brightness brightness, {List<String>? fontFallback}) {
    final isDark = brightness == Brightness.dark;// dark mode?
    final ink = isDark ? Colors.white : AppColors.ink;// lon el kalam
    final background = isDark ? AppColors.darkBg : Colors.white;// lon el khalfeya
    final field = isDark ? AppColors.darkSurface : Colors.white;// lon el khanat
    final border = isDark ? AppColors.darkBorder : AppColors.border;// lon el brawez
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));// zawaya medawara

    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.mint,
      brightness: brightness,
    ).copyWith(
      primary: AppColors.mint,
      onPrimary: Colors.white,
      surface: background,
      onSurface: ink,
    );

    OutlineInputBorder outline(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: color, width: width),
        );

    final buttonText = TextStyle(
      fontFamilyFallback: fontFallback,
      fontSize: 14,
      fontWeight: FontWeight.w500,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamilyFallback: fontFallback,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      inputDecorationTheme: InputDecorationTheme(// khanat el ketaba
        filled: true,
        fillColor: field,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        hintStyle: const TextStyle(color: AppColors.grey, fontSize: 13),
        prefixIconColor: AppColors.grey,
        suffixIconColor: AppColors.grey,
        border: outline(border),
        enabledBorder: outline(border),
        focusedBorder: outline(ink, 1.5),
        errorBorder: outline(scheme.error),
        focusedErrorBorder: outline(scheme.error, 1.5),
      ),
      // Primary button: black (white in dark mode), like the design.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ink,
          foregroundColor: background,
          minimumSize: const Size.fromHeight(52),
          shape: shape,
          textStyle: buttonText,
        ),
      ),
      // The floating "add" buttons are primary actions too: same colours.
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: ink,
        foregroundColor: background,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          minimumSize: const Size.fromHeight(52),
          shape: shape,
          side: BorderSide(color: border),
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: ink, textStyle: buttonText),
      ),
      dividerTheme: DividerThemeData(color: border),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: background,
        indicatorColor: AppColors.mint.withValues(alpha: 0.18),
      ),
    );
  }
}
