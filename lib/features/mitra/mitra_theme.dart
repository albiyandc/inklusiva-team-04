import 'package:flutter/material.dart';

const mitraTeal = Color(0xFF006A60);
const mitraSurface = Color(0xFFF3F7F6);
const mitraPanel = Color(0xFFE9F2F0);

ThemeData mitraTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Roboto',
    scaffoldBackgroundColor: mitraSurface,
    colorScheme: const ColorScheme.light(
      primary: mitraTeal,
      secondaryContainer: Color(0xFFDFECE9),
      surface: mitraSurface,
      onSurface: Color(0xFF0F1716),
      error: Color(0xFFBA1A1A),
    ),
  );
  const label = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontWeight: FontWeight.w500,
    fontSize: 14,
    height: 20 / 14,
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineMedium: label.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        height: 34 / 28,
      ),
      titleLarge: label.copyWith(fontSize: 22, height: 28 / 22),
      titleMedium: label.copyWith(fontSize: 16, height: 22 / 16),
      labelLarge: label,
      labelMedium: label.copyWith(fontSize: 12, height: 16 / 12),
      bodyLarge: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 16,
        height: 1.5,
        letterSpacing: .25,
      ),
      bodyMedium: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 14,
        height: 20 / 14,
        letterSpacing: .15,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: label,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: label,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: mitraPanel,
      labelStyle: label,
      floatingLabelStyle: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF526461)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: mitraTeal, width: 2),
      ),
      errorMaxLines: 4,
    ),
  );
}
