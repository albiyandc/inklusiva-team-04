import 'package:flutter/material.dart';

const appName = 'INKLUSIVA';

abstract final class BrandColors {
  static const green = Color(0xFF0D4C3E);
  static const greenDark = Color(0xFF09392E);
  static const gold = Color(0xFFE0A31A);
  static const goldHover = Color(0xFFC98F12);
  static const goldOnDark = Color(0xFFF2BC3A);
  static const goldSoft = Color(0xFFF7EED6);
  static const ink = Color(0xFF17322B);
  static const muted = Color(0xFF5A6962);
  static const cream = Color(0xFFFAF7F0);
  static const border = Color(0xFFD3DDD7);
  static const paleGreen = Color(0xFFE6F0EC);
  static const error = Color(0xFFA03124);
}

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Nunito Sans',
    scaffoldBackgroundColor: BrandColors.cream,
    colorScheme: const ColorScheme.light(
      primary: BrandColors.green,
      onPrimary: Colors.white,
      secondary: BrandColors.paleGreen,
      onSecondary: BrandColors.ink,
      tertiary: BrandColors.gold,
      onTertiary: BrandColors.ink,
      surface: BrandColors.cream,
      onSurface: BrandColors.ink,
      error: BrandColors.error,
      outline: BrandColors.border,
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme
        .copyWith(
          headlineLarge: const TextStyle(
            fontSize: 34,
            height: 1.2,
            fontWeight: FontWeight.w800,
          ),
          headlineMedium: const TextStyle(
            fontSize: 30,
            height: 1.25,
            fontWeight: FontWeight.w800,
          ),
          headlineSmall: const TextStyle(
            fontSize: 26,
            height: 1.25,
            fontWeight: FontWeight.w800,
          ),
          titleLarge: const TextStyle(
            fontSize: 20,
            height: 1.3,
            fontWeight: FontWeight.w700,
          ),
          titleMedium: const TextStyle(
            fontSize: 16,
            height: 1.5,
            fontWeight: FontWeight.w700,
          ),
          bodyLarge: const TextStyle(fontSize: 16, height: 1.5),
          bodyMedium: const TextStyle(fontSize: 14, height: 1.5),
          bodySmall: const TextStyle(fontSize: 13, height: 1.5),
        )
        .apply(
          fontFamily: 'Nunito Sans',
          bodyColor: BrandColors.ink,
          displayColor: BrandColors.green,
        ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      hintStyle: const TextStyle(
        color: BrandColors.muted,
        fontWeight: FontWeight.w400,
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: BrandColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: BrandColors.green, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: BrandColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: BrandColors.error, width: 2),
      ),
      errorMaxLines: 3,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return BrandColors.border;
          }
          if (states.contains(WidgetState.pressed) ||
              states.contains(WidgetState.hovered)) {
            return BrandColors.goldHover;
          }
          return BrandColors.gold;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return BrandColors.muted;
          }
          return BrandColors.ink;
        }),
        minimumSize: const WidgetStatePropertyAll(Size(48, 56)),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: 'Nunito Sans',
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        foregroundColor: BrandColors.green,
        side: const BorderSide(color: BrandColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(
          fontFamily: 'Nunito Sans',
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: BrandColors.green,
        textStyle: const TextStyle(
          fontFamily: 'Nunito Sans',
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
      side: const BorderSide(color: BrandColors.muted, width: 1.5),
    ),
    dividerTheme: const DividerThemeData(
      color: BrandColors.border,
      thickness: 1,
    ),
  );
}
