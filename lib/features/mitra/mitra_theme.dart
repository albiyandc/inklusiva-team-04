import 'package:flutter/material.dart';
import 'motion/mitra_motion.dart';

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
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        ...base.pageTransitionsTheme.builders,
        for (final platform in TargetPlatform.values)
          if (platform != TargetPlatform.iOS &&
              platform != TargetPlatform.macOS)
            platform: const SurfaceTransitions(),
      },
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Color(0xFFA7F3D0),
      elevation: 0,
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: const Color(0xFFDFECE9),
      selectedColor: const Color(0xFFA7F3D0),
      side: BorderSide.none,
      shape: const StadiumBorder(),
      labelStyle: label.copyWith(color: const Color(0xFF0F1716)),
      secondaryLabelStyle: label.copyWith(color: const Color(0xFF003832)),
      checkmarkColor: const Color(0xFF003832),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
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
        minimumSize: const Size(48, 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        textStyle: label,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: mitraTeal),
        minimumSize: const Size(48, 48),
        textStyle: label,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      helperMaxLines: 4,
      filled: true,
      fillColor: mitraPanel,
      labelStyle: label,
      floatingLabelStyle: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFC4D5D1), width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: mitraTeal, width: 2),
      ),
      errorMaxLines: 4,
    ),
  );
}
